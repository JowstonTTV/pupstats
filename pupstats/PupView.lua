-- PupView.lua
-- Turns an Engine result into the text shown in the always-on display.
-- Pure Lua (no Ashita calls). Uses Ashita font color tags: |cAARRGGBB| ... |r
-- Monospace font expected (columns are padded with spaces).

local View = {}

local W        = 30   -- total columns
local LABEL_W  = 21

local C = {
    title = 'FFFFFFFF', sub = 'FF8A8A8A', label = 'FFC8C8C8', value = 'FFF2D27A',
    rule = 'FF4A4A4A', section = 'FF7FA6C9', dim = 'FF6A6A6A', warn = 'FFE08A5A',
}
local ELEMENT = {
    Fire = 'FFFF7359', Ice = 'FF99D9FF', Wind = 'FF99FFB3', Earth = 'FFD9B366',
    Thunder = 'FFFFE666', Water = 'FF7399FF', Light = 'FFFFFFD9', Dark = 'FFBF8CE6',
}
local STAT_ELEMENT = { STR = 'Fire', DEX = 'Thunder', VIT = 'Earth', AGI = 'Wind', INT = 'Ice', MND = 'Water', CHR = 'Light' }
local STAT_ORDER  = { 'STR', 'DEX', 'VIT', 'AGI', 'INT', 'MND', 'CHR' }

local function tag(color, text) return '|c' .. color .. '|' .. text .. '|r' end

-- display label for ugly data names
local SHORT = {
    ['Global magic cooldown (negative = shorter)'] = 'Magic cooldown',
    ['Healing cooldown reduction (s)']             = 'Heal cooldown (s)',
    ['Heal-priority HP% threshold']                = 'Heal priority HP%',
    ['Magic Burst Damage % (uncapped)']            = 'Magic Burst Dmg %',
    ['Melee Weapon Damage Rating']                 = 'Melee Dmg Rating',
    ['Ranged Weapon Damage Rating']                = 'Ranged Dmg Rating',
    ['WS fTP multiplier % (applied only when above 0)'] = 'WS fTP',
    ['Burden decay per tick']                      = 'Burden decay / tick',
    ['AI decision delay reduction']                = 'AI delay reduction',
    ['Combat skill-up rate %']                     = 'Skill-up rate %',
    ['Steam Jacket damage reduction %']            = 'Steam Jacket %',
    ['Volt Gun potency bonus %']                   = 'Volt Gun potency %',
    ['Shield Bash cooldown reduction']             = 'Bash cooldown',
    ['Analyzer (skills remembered)']               = 'Analyzer',
    ['Scan resists (on/off)']                      = 'Scan resists',
    ['Schurzen (on/off)']                          = 'Schurzen',
    ['Magic Attack Bonus']                         = 'Magic Atk Bonus',
    ['MAB coefficient bonus %']                    = 'MAB coefficient %',
    ['Physical Damage Taken %']                    = 'Phys. Dmg Taken %',
    ['Critical Hit Rate %']                        = 'Crit Rate %',
    ['Automaton WS target Defense ignored % (vs higher-level targets)'] = 'WS Def ignore %',
    ['Blink shadows granted']                      = 'Blink shadows',
    ['Status effects removed']                     = 'Erase count',
    ['Activates when automaton MP% is at or below'] = 'Convert at MP%',
}
local ON_OFF = { ['Scan resists (on/off)'] = true, ['Schurzen (on/off)'] = true }
local FTP    = 'WS fTP multiplier % (applied only when above 0)'

local SECTIONS = {
    { 'Offense', { 'Attack %', 'Ranged Attack %', 'Accuracy', 'Ranged Accuracy', 'Store TP', 'Double Attack %',
        'Double Shot %', 'Critical Hit Rate %', 'Counter %', 'Gear Haste %', 'Ranged Delay Reduction',
        'Ranged Damage %', 'Melee Weapon Damage Rating', 'Ranged Weapon Damage Rating', FTP,
        'Skillchain Damage Bonus', 'Volt Gun potency bonus %', 'Enmity' } },
    { 'Magic', { 'Magic Attack Bonus', 'Magic Accuracy', 'MAB coefficient bonus %', 'Flat Magic Damage',
        'Magic Burst Damage % (uncapped)', 'Elemental Celerity', 'Magic Haste %',
        'Global magic cooldown (negative = shorter)', 'MP Cost Reduction %', 'Conserve MP %',
        'Cure Potency %', 'Healing cooldown reduction (s)', 'Heal-priority HP% threshold',
        'Occult Acumen', 'Max MP %', 'Refresh / tick' } },
    { 'Defense', { 'Defense %', 'Evasion', 'Magic Defense Bonus', 'Physical Damage Taken %', 'Status Resistance',
        'Shield Block Rate', 'Shield Bash damage', 'Shield Bash Slow %', 'Shield Bash cooldown reduction',
        'Steam Jacket damage reduction %', 'Max HP %', 'Regen / tick' } },
}

local function pad(s, n)  return s .. string.rep(' ', math.max(0, n - #s)) end
local function lpad(s, n) return string.rep(' ', math.max(0, n - #s)) .. s end

local function num(v)
    if v == math.floor(v) then return ('%+d'):format(v) end
    local t = ('%+.2f'):format(v):gsub('0+$', ''):gsub('%.$', '')
    return t
end

local function row(mod, v)
    local text = SHORT[mod] or mod:gsub(' %(.*%)$', '')
    local val
    if ON_OFF[mod] then
        val = 'on'
    elseif mod == FTP then
        val = ('x%.2f'):format(v / 100)
    elseif text:sub(-2) == ' %' then
        text = text:sub(1, -3)
        val = num(v) .. '%'
    else
        val = num(v)
    end
    return tag(C.label, pad(text, LABEL_W)) .. tag(C.value, lpad(val, W - LABEL_W))
end

local ABBR = {
    ['Attack %']='Atk', ['Ranged Attack %']='RAtk', ['Accuracy']='Acc', ['Ranged Accuracy']='RAcc', ['Store TP']='STP',
    ['Double Attack %']='DA', ['Double Shot %']='DS', ['Critical Hit Rate %']='Crit', ['Counter %']='Ctr',
    ['Gear Haste %']='Haste', ['Ranged Delay Reduction']='RDly', ['Ranged Damage %']='RDmg',
    ['Melee Weapon Damage Rating']='MDR', ['Ranged Weapon Damage Rating']='RDR', [FTP]='fTP',
    ['Skillchain Damage Bonus']='SC', ['Volt Gun potency bonus %']='Volt', ['Enmity']='Enm',
    ['Magic Attack Bonus']='MAB', ['Magic Accuracy']='MAcc', ['MAB coefficient bonus %']='MABc',
    ['Flat Magic Damage']='MDmg', ['Magic Burst Damage % (uncapped)']='MBD', ['Elemental Celerity']='Cel',
    ['Magic Haste %']='MHaste', ['Global magic cooldown (negative = shorter)']='MCD', ['MP Cost Reduction %']='MPc',
    ['Conserve MP %']='ConMP', ['Cure Potency %']='Cure', ['Healing cooldown reduction (s)']='HCD',
    ['Heal-priority HP% threshold']='HealHP', ['Occult Acumen']='OA', ['Max MP %']='MP', ['Refresh / tick']='Ref',
    ['Defense %']='Def', ['Evasion']='Eva', ['Magic Defense Bonus']='MDef', ['Physical Damage Taken %']='PDT',
    ['Status Resistance']='StRes', ['Shield Block Rate']='Blk', ['Shield Bash damage']='BashD',
    ['Shield Bash Slow %']='BashS', ['Shield Bash cooldown reduction']='BashCD', ['Steam Jacket damage reduction %']='Steam',
    ['Max HP %']='HP', ['Regen / tick']='Rgn', ['Burden decay per tick']='Burden/t', ['Overload threshold']='OvThr',
    ['AI decision delay reduction']='AI', ['Combat skill-up rate %']='Skill', ['Analyzer (skills remembered)']='Anlz',
    ['Equalizer strength']='Eq', ['Automaton WS target Defense ignored % (vs higher-level targets)']='DefIgn', ['Blink shadows granted']='Blink', ['Status effects removed']='Erase', ['Activates when automaton MP% is at or below']='ConvMP', ['Scan resists (on/off)']='Scan', ['Schurzen (on/off)']='Schz',
}
local COMPACT_W = 34

local function rampList(res)
    local list = {}
    for mod in pairs(res.ramp or {}) do list[#list + 1] = mod end
    table.sort(list)
    return list
end

local function ordered(res)
    local list, used = {}, {}
    for _, s in ipairs(SECTIONS) do
        for _, mod in ipairs(s[2]) do
            if res.mods[mod] ~= nil then list[#list + 1] = mod; used[mod] = true end
        end
    end
    local other = {}
    for mod in pairs(res.mods) do if not used[mod] then other[#other + 1] = mod end end
    table.sort(other)
    for _, mod in ipairs(other) do list[#list + 1] = mod end
    return list
end

local function statusTags(state)
    local t = {}
    if state.overdrive then t[#t + 1] = tag(C.warn, 'OD') end
    if state.overload  then t[#t + 1] = tag('FFFF4D4D', 'OVERLOAD') end
    return table.concat(t, ' ')
end

local function maneuverLine(Data, state)
    local m = {}
    for _, el in ipairs(Data.Elements) do
        local n = state.maneuvers and state.maneuvers[el]
        if n then m[#m + 1] = tag(ELEMENT[el], ('%s %d'):format(el, n)) end
    end
    return m
end

local function statLine(res)
    local ms = {}
    for _, stat in ipairs(STAT_ORDER) do
        local b = res.maneuverBonus[stat]
        if b then ms[#ms + 1] = tag(ELEMENT[STAT_ELEMENT[stat]], ('%s%+d'):format(stat, b)) end
    end
    return ms
end

-- compact: no name, no headings, mods flow in wrapped "Abbr +v" tokens
local function renderCompact(Data, res, state)
    local out = {}
    local head = tag(C.sub, ('%s/%s'):format(res.headName or '?', res.frameName or '?'))
    local st = statusTags(state)
    out[#out + 1] = head .. (st ~= '' and ('  ' .. st) or '')

    local m = maneuverLine(Data, state)
    local line = #m > 0 and table.concat(m, ' ') or tag(C.dim, '-')
    local ms = statLine(res)
    if #ms > 0 then line = line .. '  ' .. table.concat(ms, ' ') end
    out[#out + 1] = line

    local cur, curLen = {}, 0
    local function flush() if #cur > 0 then out[#out + 1] = table.concat(cur, '  '); cur, curLen = {}, 0 end end
    for _, mod in ipairs(ordered(res)) do
        local v = res.mods[mod]
        local base = mod:gsub(' %(.*%)$', '')
        local label = ABBR[mod] or base:sub(1, 6)
        local val
        if ON_OFF[mod] then val = 'on'
        elseif mod == FTP then val = ('x%.2f'):format(v / 100)
        elseif base:sub(-2) == ' %' then val = num(v) .. '%'
        else val = num(v) end
        local plain = label .. ' ' .. val
        if curLen > 0 and curLen + 2 + #plain > COMPACT_W then flush() end
        cur[#cur + 1] = tag(C.label, label) .. ' ' .. tag(C.value, val)
        curLen = curLen + (curLen > 0 and 2 or 0) + #plain
        if mod == 'Regen / tick' and res.repair then
            local oil = ('(oil %ds)'):format(res.repair.remaining or 0)
            cur[#cur] = cur[#cur] .. ' ' .. tag(C.dim, oil)
            curLen = curLen + 1 + #oil
        end
    end
    for _, mod in ipairs(rampList(res)) do
        local r = res.ramp[mod]
        local base = mod:gsub(' %(.*%)$', '')
        local label = (ABBR[mod] or base:sub(1, 6)) .. '/t'
        local val = num(r.perTick)
        local plain = label .. ' ' .. val
        if curLen > 0 and curLen + 2 + #plain > COMPACT_W then flush() end
        cur[#cur + 1] = tag(C.label, label) .. ' ' .. tag(C.value, val)
        curLen = curLen + (curLen > 0 and 2 or 0) + #plain
    end
    flush()
    if res.scriptedList then out[#out + 1] = tag(C.dim, 'Scripted: ' .. table.concat(res.scriptedList, ', ')) end
    return table.concat(out, '\n')
end

-- minimal mode data: icon rows for an imgui renderer (no text layout here)
local function fl(hex)
    local a = tonumber(hex:sub(1, 2), 16) / 255
    local r = tonumber(hex:sub(3, 4), 16) / 255
    local g = tonumber(hex:sub(5, 6), 16) / 255
    local b = tonumber(hex:sub(7, 8), 16) / 255
    return { r, g, b, a }
end

-- icon, main mod, optional secondary { mod, prefix }, tint
local MIN_ROWS = {
    { 'atk',   'Attack %',          nil,                           'FFFF7359' },
    { 'ratk',  'Ranged Attack %',   nil,                           'FFFF7359' },
    { 'acc',   'Accuracy',          nil,                           'FFF2D27A' },
    { 'racc',  'Ranged Accuracy',   nil,                           'FFF2D27A' },
    { 'da',    'Double Attack %',   nil,                           'FFFF7359' },
    { 'crit',  'Critical Hit Rate %', nil,                         'FFFF7359' },
    { 'stp',   'Store TP',          nil,                           'FFFFE666' },
    { 'haste', 'Gear Haste %',      { 'Magic Haste %', 'm' },      'FF99FFB3' },
    { 'magic', 'Magic Attack Bonus', nil,                          'FFBF8CE6' },
    { 'macc',  'Magic Accuracy',    nil,                           'FFBF8CE6' },
    { 'def',   'Defense %',         nil,                           'FF99D9FF' },
    { 'eva',   'Evasion',           nil,                           'FF99D9FF' },
    { 'hp',    'Max HP %',          nil,                           'FF7FE08A' },
    { 'regen', 'Regen / tick',      nil,                           'FF7FE08A' },
    { 'mp',    'Max MP %',          nil,                           'FF7399FF' },
}

local function minVal(mod, v)
    if mod:sub(-2) == ' %' then return num(v) .. '%' end
    return num(v)
end

-- returns nil until data exists; else { head = {{text,color}}, rows = {{icon,text,color}} }
function View.minimal(Data, res, state)
    if not res or not state then return nil end
    local head = {}
    if state.overdrive then head[#head + 1] = { 'OD', fl(C.warn) } end
    if state.overload  then head[#head + 1] = { 'OVERLOAD', fl('FFFF4D4D') } end
    for _, el in ipairs(Data.Elements) do
        local n = state.maneuvers and state.maneuvers[el]
        if n then head[#head + 1] = { ('%s %d'):format(el, n), fl(ELEMENT[el]) } end
    end
    for _, stat in ipairs(STAT_ORDER) do
        local b = res.maneuverBonus[stat]
        if b then head[#head + 1] = { ('%s%+d'):format(stat, b), fl(ELEMENT[STAT_ELEMENT[stat]]) } end
    end
    local rows = {}
    for _, r in ipairs(MIN_ROWS) do
        local main = res.mods[r[2]]
        local sec  = r[3] and res.mods[r[3][1]]
        if main ~= nil or sec ~= nil then
            local t = main ~= nil and minVal(r[2], main) or ''
            if sec ~= nil then
                t = t .. (t ~= '' and ' ' or '') .. r[3][2] .. minVal(r[3][1], sec)
            end
            if r[1] == 'regen' then
                t = t .. '/t'
                if res.repair then t = t .. (' (oil %ds)'):format(res.repair.remaining or 0) end
            end
            rows[#rows + 1] = { r[1], t, fl(r[4]) }
        end
    end
    return { head = head, rows = rows }
end

-- opts: mode ('normal'|'compact'), sections (bool, headings in normal mode)
function View.render(Data, res, state, opts)
    opts = opts or {}
    if res and state and opts.mode == 'compact' then return renderCompact(Data, res, state) end
    local rule = tag(C.rule, string.rep('-', W))
    local out = {}

    if not res or not state then
        return tag(C.title, 'PUP Stats') .. '\n' .. tag(C.dim, 'waiting for automaton data...')
    end

    local st = statusTags(state)
    out[#out + 1] = tag(C.title, state.name or 'Automaton') .. (st ~= '' and ('  ' .. st) or '')
    out[#out + 1] = tag(C.sub, ('%s head / %s frame'):format(res.headName or '?', res.frameName or '?'))
    out[#out + 1] = rule

    -- maneuvers
    local m = {}
    for _, el in ipairs(Data.Elements) do
        local n = state.maneuvers and state.maneuvers[el]
        if n then m[#m + 1] = tag(ELEMENT[el], ('%s %d'):format(el, n)) end
    end
    out[#out + 1] = #m > 0 and table.concat(m, '  ') or tag(C.dim, 'no maneuvers')

    -- maneuver stat bonuses (separate from attachments)
    local ms = {}
    for _, stat in ipairs(STAT_ORDER) do
        local b = res.maneuverBonus[stat]
        if b then ms[#ms + 1] = tag(ELEMENT[STAT_ELEMENT[stat]], ('%s%+d'):format(stat, b)) end
    end
    if #ms > 0 then out[#out + 1] = table.concat(ms, ' ') end
    out[#out + 1] = rule

    -- attachment mods, grouped
    local used, any = {}, false
    local function section(title, mods)
        local rows = {}
        for _, mod in ipairs(mods) do
            if res.mods[mod] ~= nil then
                rows[#rows + 1] = row(mod, res.mods[mod]); used[mod] = true
                if mod == 'Regen / tick' and res.repair then
                    local note = ('incl. oil %s  %ds'):format(num(res.repair.regen), res.repair.remaining or 0)
                    rows[#rows + 1] = tag(C.dim, '  ' .. note)
                end
            end
        end
        if #rows == 0 then return end
        if opts.sections ~= false then out[#out + 1] = tag(C.section, title) end
        for _, r in ipairs(rows) do out[#out + 1] = r end
        any = true
    end
    for _, s in ipairs(SECTIONS) do section(s[1], s[2]) end
    local other = {}
    for mod in pairs(res.mods) do if not used[mod] then other[#other + 1] = mod end end
    table.sort(other)
    section('Utility', other)

    local ramps = rampList(res)
    if #ramps > 0 then
        if opts.sections ~= false then out[#out + 1] = tag(C.section, 'Per tick (builds up)') end
        for _, mod in ipairs(ramps) do
            local r = res.ramp[mod]
            local text = (SHORT[mod] or mod:gsub(' %(.*%)$', '')) .. ' <=' .. r.cap
            out[#out + 1] = tag(C.label, pad(text, LABEL_W)) .. tag(C.value, lpad(num(r.perTick) .. '/t', W - LABEL_W))
        end
        any = true
    end
    if res.scriptedList then
        out[#out + 1] = tag(C.dim, 'Scripted: ' .. table.concat(res.scriptedList, ', '))
        any = true
    end
    if not any then out[#out + 1] = tag(C.dim, 'no attachment effects') end
    return table.concat(out, '\n')
end

return View
