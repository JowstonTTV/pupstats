-- PupEngine.lua
-- Pure-Lua engine for PUP Stats (no Ashita calls, LuaJIT/5.1 safe).
-- Works on PupData.lua (pass the loaded table as `Data`).
--
--   local Data   = dofile(path .. 'PupData.lua')
--   local Engine = dofile(path .. 'PupEngine.lua')
--   local st     = Engine.parsePacket(Data, e.data)            -- 0x044 job 0x12 packet string
--   st.maneuvers = Engine.maneuverCounts(Data, buffs)           -- player buff ids (0..31)
--   local res    = Engine.compute(Data, st)
--   for _, line in ipairs(Engine.format(res)) do print(line) end
--
-- state table:
--   head, frame        packet bytes (Data.Heads / Data.Frames keys)
--   slots              array[1..12] of attachment bytes (0 = empty)
--   maneuvers          { Fire = n, Ice = n, ... }  (counts)
--   overdrive          true = any element with >=1 maneuver counts as 3 (assumption, see notes)
--   maxHP, maxMP       automaton max HP/MP (for regen/refresh); optional
--   stats              { STR = {base=, bonus=}, ... } from the packet; optional
--
-- result table:
--   mods[name] = total, breakdown[name] = { {name=, value=}, ... }, attachments[],
--   maneuverBonus[stat], maneuverSource, notes[]

local Engine = {}

local OPTIC_MOD  = 'Optic Fiber boost % to flagged mods'
local STAT_ORDER = { 'STR', 'DEX', 'VIT', 'AGI', 'INT', 'MND', 'CHR' }

-- mods that do not add up when several attachments are equipped (value taken = max, flagged in notes)
local MAX_RULE = {
    ['WS fTP multiplier % (applied only when above 0)'] = true,
    ['Scan resists (on/off)'] = true,
    ['Schurzen (on/off)'] = true,
}

----------------------------------------------------------------------
-- packet / buff helpers
----------------------------------------------------------------------
local function u8(d, off)  return d:byte(off + 1) or 0 end
local function u16(d, off) return u8(d, off) + u8(d, off + 1) * 256 end

-- d = packet data string (e.data). Returns nil if not the PUP 0x044 variant.
function Engine.parsePacket(Data, d)
    local P = Data.Packet
    if not d or #d < P.stats + 28 or u8(d, 4) ~= P.job then return nil end
    local st = { head = u8(d, P.head), frame = u8(d, P.frame), slots = {}, stats = {} }
    for i = 1, P.slotCount do st.slots[i] = u8(d, P.slots + i - 1) end
    local len = 16
    for i = 1, 16 do if u8(d, P.name + i - 1) == 0 then len = i - 1; break end end
    st.name = d:sub(P.name + 1, P.name + len)
    st.hp, st.maxHP = u16(d, P.hp), u16(d, P.hp + 2)
    st.mp, st.maxMP = u16(d, P.mp), u16(d, P.mp + 2)
    for i, stat in ipairs(STAT_ORDER) do
        local off = P.stats + (i - 1) * 4
        st.stats[stat] = { base = u16(d, off), bonus = u16(d, off + 2) }
    end
    return st
end

-- buffs: indexable 0..31 of player buff ids
function Engine.maneuverCounts(Data, buffs)
    local counts = {}
    for i = 0, 31 do
        local el = Data.ManeuverBuffs[buffs[i]]
        if el then counts[el] = (counts[el] or 0) + 1 end
    end
    return counts
end

-- 0x028 action packet header: actor id (u32 @5), then bit fields (LSB-first stream):
-- target count 10 bits @72, category 4 bits @82, param 16 bits @86
local function bits(d, start, n)
    local v = 0
    for i = 0, n - 1 do
        local pos = start + i
        local byte = d:byte(math.floor(pos / 8) + 1) or 0
        if math.floor(byte / 2 ^ (pos % 8)) % 2 == 1 then v = v + 2 ^ i end
    end
    return v
end

-- returns actorId, category, param (nil if packet too short)
function Engine.parseActionHeader(d)
    if not d or #d < 14 then return nil end
    local actor = u8(d, 5) + u8(d, 6) * 256 + u8(d, 7) * 65536 + u8(d, 8) * 16777216
    return actor, bits(d, 82, 4), bits(d, 86, 16)
end

function Engine.hasBuff(buffs, id)
    for i = 0, 31 do if buffs[i] == id then return true end end
    return false
end

----------------------------------------------------------------------
-- compute
----------------------------------------------------------------------
function Engine.compute(Data, st)
    local res = {
        mods = {}, breakdown = {}, attachments = {}, ramp = {},
        maneuverBonus = {}, notes = {},
    }
    local head, frame = Data.Heads[st.head or 0], Data.Frames[st.frame or 0]
    res.headName, res.frameName = head and head.name, frame and frame.name
    local frameName = res.frameName
    local maneuvers = st.maneuvers or {}

    -- maneuver count (0..3) that applies to an element
    local function eff(el)
        local n = maneuvers[el] or 0
        if n > 3 then n = 3 end
        if st.overdrive and n > 0 then n = 3 end
        return n
    end

    local function add(mod, value, source)
        if value == nil or value == 0 then return end
        if MAX_RULE[mod] then
            if res.mods[mod] == nil or value > res.mods[mod] then res.mods[mod] = value end
        else
            res.mods[mod] = (res.mods[mod] or 0) + value
        end
        local b = res.breakdown[mod]
        if not b then b = {}; res.breakdown[mod] = b end
        b[#b + 1] = { name = source, value = value }
    end

    -- equipped list (duplicates only count if the attachment stacks with itself)
    local equipped, seen = {}, {}
    for i = 1, #(st.slots or {}) do
        local byte = st.slots[i]
        if byte and byte ~= 0 then
            local a = Data.Attachments[byte]
            if not a then
                res.notes[#res.notes + 1] = ('unknown attachment byte 0x%02X in slot %d'):format(byte, i)
            elseif seen[byte] and not a.stacks then
                res.notes[#res.notes + 1] = a.name .. ' does not stack with itself; duplicate ignored'
            else
                seen[byte] = true
                equipped[#equipped + 1] = a
                if not a.available then
                    res.notes[#res.notes + 1] = a.name .. ' is not available on Phoenix (data only)'
                end
            end
        end
    end

    -- Optic Fiber boost applies to flagged mods: floor(value * (1 + boost/100))
    local boost = 0
    for _, a in ipairs(equipped) do
        for _, row in ipairs(a.mods) do
            if row.mod == OPTIC_MOD and row.stats then boost = boost + (row.stats[eff('Light')] or 0) end
        end
    end
    res.opticBoost = boost

    for _, a in ipairs(equipped) do
        local n = eff(a.element)
        res.attachments[#res.attachments + 1] = { name = a.name, element = a.element, count = n, cost = a.cost, scripted = a.scripted }

        for _, row in ipairs(a.mods) do
            if row.stats and row.mod ~= OPTIC_MOD then
                local v = row.stats[n]
                if a.ramp_cap then
                    -- per-AI-tick gain that builds up to a cap: kept separate from flat mods
                    if v and v ~= 0 then
                        local r = res.ramp[row.mod] or { perTick = 0, cap = 0 }
                        r.perTick, r.cap = r.perTick + v, r.cap + a.ramp_cap
                        res.ramp[row.mod] = r
                    end
                else
                    if v and v ~= 0 and row.optic and boost > 0 then v = math.floor(v * (1 + boost / 100)) end
                    add(row.mod, v, a.name)
                end
            end
        end

        -- special-shape mods
        if a.hp_boost_by_frame and frameName then add('Max HP %', a.hp_boost_by_frame[frameName], a.name) end
        if a.mp_boost_by_frame and frameName then add('Max MP %', a.mp_boost_by_frame[frameName], a.name) end
        if a.regen_base then
            local v = a.regen_base[n] or 0
            if st.maxHP and a.regen_mult_pct then v = v + st.maxHP * (a.regen_mult_pct[n] or 0) / 100 end
            add('Regen / tick', v, a.name)
            if not st.maxHP then res.notes[#res.notes + 1] = 'max HP unknown: regen shows flat part only' end
        end
        if a.refresh_base then
            local v = a.refresh_base[n] or 0
            if st.maxMP and a.refresh_mult_pct then v = v + st.maxMP * (a.refresh_mult_pct[n] or 0) / 100 end
            add('Refresh / tick', v, a.name)
        end
        if a.scripted then res.scriptedList = res.scriptedList or {}; res.scriptedList[#res.scriptedList + 1] = a.name .. ' (' .. n .. ')' end
    end

    -- Repair oil regen (pet status effect, tracked by the addon from the master's ability use)
    if st.repair and st.repair.regen and st.repair.regen > 0 then
        add('Regen / tick', st.repair.regen, 'Repair (oil)')
        res.repair = { regen = st.repair.regen, remaining = st.repair.remaining }
    end

    -- maneuver stat layer (separate from attachments)
    if st.stats then
        res.maneuverSource = 'packet'
        for _, stat in ipairs(STAT_ORDER) do
            local s = st.stats[stat]
            if s and s.bonus ~= 0 then res.maneuverBonus[stat] = s.bonus end
        end
    else
        res.maneuverSource = 'estimated (+1 per maneuver)'
        for el, n in pairs(maneuvers) do
            local ms = Data.ManeuverStat[el]
            if ms then res.maneuverBonus[ms.stat] = (res.maneuverBonus[ms.stat] or 0) + n end
        end
    end

    if res.mods['WS fTP multiplier % (applied only when above 0)'] then
        res.notes[#res.notes + 1] = 'fTP multiplier: stacking of several holders unverified, showing the highest'
    end
    if st.overdrive then res.notes[#res.notes + 1] = 'Overdrive assumed: elements with 1+ maneuvers count as 3' end
    return res
end

----------------------------------------------------------------------
-- text output
----------------------------------------------------------------------
local function num(v)
    if v == math.floor(v) then return ('%d'):format(v) end
    local t = ('%.2f'):format(v):gsub('0+$', ''):gsub('%.$', '')
    return t
end

function Engine.format(res)
    local lines = {}
    local names = {}
    for mod in pairs(res.mods) do names[#names + 1] = mod end
    table.sort(names)
    for _, mod in ipairs(names) do
        local v = res.mods[mod]
        local label = mod:gsub(' %(.*%)$', '')
        lines[#lines + 1] = ('%s %s%s'):format(label, v > 0 and '+' or '', num(v))
    end
    if res.scriptedList then lines[#lines + 1] = 'Scripted: ' .. table.concat(res.scriptedList, ', ') end

    local mb = {}
    for _, stat in ipairs(STAT_ORDER) do
        if res.maneuverBonus[stat] then mb[#mb + 1] = ('%s+%d'):format(stat, res.maneuverBonus[stat]) end
    end
    if #mb > 0 then lines[#lines + 1] = 'Maneuver stats: ' .. table.concat(mb, ' ') end
    return lines
end

return Engine
