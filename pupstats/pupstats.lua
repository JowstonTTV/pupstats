addon.name    = 'pupstats'
addon.author  = 'Jowston'
addon.version = '0.3'
addon.desc    = 'Always-on display of automaton attachment and maneuver mods'
addon.link    = ''

-- Install: Ashita\addons\pupstats\{pupstats.lua, PupData.lua, PupEngine.lua, PupView.lua}
-- Drag the display with the mouse (position is saved).
-- Commands: /pupstats                 show / hide
--           /pupstats print           print totals to chat
--           /pupstats mode [normal|compact]   switch layout (no argument toggles)
--           /pupstats sections        toggle Offense/Magic/Defense headings (normal mode)
--           /pupstats size <n>        font size (default 12)
--           /pupstats lock            lock / unlock dragging
--           /pupstats repair <pct>    your Repair Potency % from gear (default 0; scales oil regen)
--           /pupstats debug           print category/param of your own actions (to verify Repair detection)

require('common')
local chat     = require('chat')
local fonts    = require('fonts')
local settings = require('settings')

local base   = addon.path or ('%saddons\\pupstats\\'):format(AshitaCore:GetInstallPath())
local Data   = dofile(base .. 'PupData.lua')
local Engine = dofile(base .. 'PupEngine.lua')
local View   = dofile(base .. 'PupView.lua')

local PUP_JOB = 18

local defaults = T{
    font = T{
        visible = true, font_family = 'Consolas', font_height = 12, color = 0xFFFFFFFF,
        bold = false, position_x = 40, position_y = 240, locked = false,
        background = T{ visible = true, color = 0xC0101418 },
    },
    mode      = 'normal',
    repairPotency = 0,
    sections  = true,
}

local cfg     = settings.load(defaults)
local font    = nil
local state   = nil     -- latest parsed 0x044 PUP state
local result  = nil
local dirty   = true
local enabled = true    -- /pupstats toggle
local lastMnv = ''
local repair  = nil     -- { regen = HP/tick, expires = os.clock() }, set when Repair is used
local debug   = false
local nextPoll = 0
local nextTimer = 0

local function say(msg) print(chat.header(addon.name):append(chat.message(msg))) end

local function isPup()
    local ok, r = pcall(function()
        local p = AshitaCore:GetMemoryManager():GetPlayer()
        return p:GetMainJob() == PUP_JOB or p:GetSubJob() == PUP_JOB
    end)
    return ok and r
end

local function ownServerId()
    local ok, id = pcall(function() return AshitaCore:GetMemoryManager():GetParty():GetMemberServerId(0) end)
    return ok and id or nil
end

local function hasPet()
    local ok, r = pcall(function()
        local mm = AshitaCore:GetMemoryManager()
        local idx = mm:GetEntity():GetPetTargetIndex(mm:GetParty():GetMemberTargetIndex(0))
        return idx ~= nil and idx ~= 0
    end)
    return (not ok) or r      -- if the lookup fails, do not drop the timer
end

local function equippedAmmoId()
    local ok, id = pcall(function()
        local inv = AshitaCore:GetMemoryManager():GetInventory()
        local eq  = inv:GetEquippedItem(Data.Repair.ammoSlot)
        if eq == nil then return nil end
        local index     = bit.band(eq.Index, 0x00FF)
        local container = bit.rshift(bit.band(eq.Index, 0xFF00), 8)
        if index == 0 then return nil end
        local item = inv:GetContainerItem(container, index)
        return item and item.Id
    end)
    return ok and id or nil
end

local function onAction(d)
    local actor, category, param = Engine.parseActionHeader(d)
    if not actor or actor ~= ownServerId() then return end
    if debug and category == 6 then say(('own job ability: category %d param %d'):format(category, param)) end
    if category == 6 and param == Data.Repair.abilityId then
        local oil = Data.Repair.oils[equippedAmmoId() or 0]
        if oil then
            repair = { regen = oil.regen * (1 + (cfg.repairPotency or 0) / 100), expires = os.clock() + oil.duration }
            dirty = true
        elseif debug then
            say('Repair used but no known oil found in the ammo slot')
        end
    end
end

local function refresh()
    if state then
        if repair then
            local rem = math.ceil(repair.expires - os.clock())
            if rem <= 0 or not hasPet() then repair = nil else repair.remaining = rem end
        end
        state.repair = repair
        result = Engine.compute(Data, state)
    end
    if font then
        font.text = View.render(Data, result, state, { mode = cfg.mode, sections = cfg.sections })
    end
    dirty = false
end

settings.register('settings', 'pupstats_settings_update', function(s)
    if s ~= nil then cfg = s end
    if font ~= nil then font:apply(cfg.font) end
    dirty = true
    settings.save()
end)

ashita.events.register('load', 'pupstats_load', function()
    font = fonts.new(cfg.font)
    dirty = true
end)

ashita.events.register('unload', 'pupstats_unload', function()
    if font ~= nil then
        cfg.font.position_x, cfg.font.position_y = font.position_x, font.position_y
        font:destroy()
        font = nil
    end
    settings.save()
end)

ashita.events.register('packet_in', 'pupstats_in', function(e)
    if e.id == 0x028 then onAction(e.data); return end
    if e.id ~= 0x044 then return end
    local st = Engine.parsePacket(Data, e.data)
    if not st then return end
    st.maneuvers = state and state.maneuvers or {}
    st.overdrive, st.overload = state and state.overdrive, state and state.overload
    state = st
    dirty = true
end)

ashita.events.register('d3d_present', 'pupstats_present', function()
    if font == nil then return end

    local now = os.clock()
    if now >= nextPoll then
        nextPoll = now + 1

        -- maneuver counts
        if state then
            local ok, buffs = pcall(function() return AshitaCore:GetMemoryManager():GetPlayer():GetBuffs() end)
            if ok and buffs then
                local counts = Engine.maneuverCounts(Data, buffs)
                local od = Engine.hasBuff(buffs, Data.Buffs.Overdrive)
                local ol = Engine.hasBuff(buffs, Data.Buffs.Overload)
                local parts = {}
                for _, el in ipairs(Data.Elements) do if counts[el] then parts[#parts + 1] = el .. counts[el] end end
                local key = table.concat(parts, ',') .. (od and '|OD' or '') .. (ol and '|OL' or '')
                if key ~= lastMnv then
                    lastMnv = key
                    state.maneuvers, state.overdrive, state.overload = counts, od, ol
                    dirty = true
                end
            end
        end

        -- remember where the user dragged it
        if cfg.font.position_x ~= font.position_x or cfg.font.position_y ~= font.position_y then
            cfg.font.position_x, cfg.font.position_y = font.position_x, font.position_y
            settings.save()
        end
    end

    if repair and now >= nextTimer then nextTimer = now + 1; dirty = true end   -- countdown
    if dirty then refresh() end
    font.visible = enabled and isPup()
end)

ashita.events.register('command', 'pupstats_cmd', function(e)
    local args = e.command:args()
    if #args == 0 or args[1]:lower() ~= '/pupstats' then return end
    e.blocked = true

    local sub = (args[2] or ''):lower()
    if sub == '' then
        enabled = not enabled
    elseif sub == 'mode' then
        local m = (args[3] or ''):lower()
        if m ~= 'normal' and m ~= 'compact' then m = (cfg.mode == 'compact') and 'normal' or 'compact' end
        cfg.mode = m; dirty = true; settings.save()
        say('mode: ' .. m)
    elseif sub == 'repair' then
        local n = tonumber(args[3] or '')
        if n and n >= 0 and n <= 100 then cfg.repairPotency = n; settings.save(); say('repair potency ' .. n .. '%')
        else say('usage: /pupstats repair <0-100>') end
    elseif sub == 'debug' then
        debug = not debug
        say('debug ' .. (debug and 'on' or 'off'))
    elseif sub == 'sections' then
        cfg.sections = not cfg.sections; dirty = true; settings.save()
    elseif sub == 'size' then
        local n = tonumber(args[3] or '')
        if n and n >= 6 and n <= 40 then
            cfg.font.font_height = n
            if font then font.font_height = n end
            settings.save()
        else
            say('usage: /pupstats size <6-40>')
        end
    elseif sub == 'lock' then
        cfg.font.locked = not cfg.font.locked
        if font then font.locked = cfg.font.locked end
        settings.save()
        say('position ' .. (cfg.font.locked and 'locked' or 'unlocked'))
    elseif sub == 'print' then
        if not state then say('no PUP packet yet - zone, or change/resummon attachments'); return end
        refresh()
        say(('%s | %s head / %s frame'):format(state.name, result.headName or '?', result.frameName or '?'))
        for _, line in ipairs(Engine.format(result)) do say('  ' .. line) end
        for _, n in ipairs(result.notes) do say('  ! ' .. n) end
    else
        say('commands: (none)=show/hide, print, mode [normal|compact], sections, size <n>, lock, repair <pct>, debug')
    end
end)
