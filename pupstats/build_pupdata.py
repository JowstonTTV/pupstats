#!/usr/bin/env python3
"""Generate PupData.lua from the validated PUP-Attachments.lua + PUP-Map.lua.
Usage (all files in the same folder, run from that folder):
    python build_pupdata.py
or with explicit names:
    python build_pupdata.py [PUP-Attachments.lua] [PUP-Map.lua] [PupData.lua]
Defaults: PUP-Attachments.lua, PUP-Map.lua -> PupData.lua.
Item ids are built in (from Phoenix sql/item_puppet.sql), no sql file needed.
Requires: pip install lupa
"""
import os, re, sys
from lupa import LuaRuntime

args = [a for a in sys.argv[1:] if not a.lower().endswith('.sql')]   # old 4-argument form still accepted
att_path = args[0] if len(args) > 0 else 'PUP-Attachments.lua'
map_path = args[1] if len(args) > 1 else 'PUP-Map.lua'
out_path = args[2] if len(args) > 2 else 'PupData.lua'
for _p in (att_path, map_path):
    if not os.path.exists(_p):
        sys.exit(f'File not found: {_p}\nRun this from the folder that contains it, or pass the file names.')
lua = LuaRuntime(unpack_returned_tuples=True)

att_src = open(att_path, encoding='utf-8').read()
att = lua.execute(att_src)
amap = lua.execute(open(map_path, encoding='utf-8').read().replace('return T {', 'return {', 1))

# availability = position relative to the "NOT AVAILABLE ON PHOENIX" banner
cut = att_src.index('NOT AVAILABLE ON PHOENIX')
order = [(m.start(), m.group(1)) for m in re.finditer(r"^\s*\['([^']+)'\]\s*=\s*\{", att_src, re.M)]
available = {n for pos, n in order if pos < cut}

ITEM_PUPPET = {   # item id -> (sql name, slot 1=head 2=frame 3=attachment, element capacity bits)
    8193: ('harlequin_head', 1, 2236962),
    8194: ('valoredge_x-900_head', 1, 33698307),
    8195: ('sharpshot_z-500_head', 1, 35783427),
    8196: ('stormwaker_y-700_head', 1, 540025392),
    8197: ('soulsoother_c-1000_head', 1, 53486128),
    8198: ('spiritreaver_m-400_head', 1, 808460848),
    8224: ('harlequin_frame', 2, 858993459),
    8225: ('valoredge_x-900_frame', 2, 590562084),
    8226: ('sharpshot_z-500_frame', 2, 590623779),
    8227: ('stormwaker_y-700_frame', 2, 1127428674),
    8449: ('strobe', 3, 1),
    8450: ('tension_spring', 3, 1),
    8451: ('inhibitor', 3, 1),
    8452: ('tension_spring_ii', 3, 2),
    8453: ('attuner', 3, 2),
    8454: ('reactive_shield', 3, 1),
    8455: ('flame_holder', 3, 1),
    8456: ('heat_capacitor', 3, 1),
    8457: ('strobe_ii', 3, 2),
    8458: ('tension_spring_iii', 3, 3),
    8459: ('inhibitor_ii', 3, 2),
    8460: ('tension_spring_iv', 3, 4),
    8461: ('heat_capacitor_ii', 3, 2),
    8462: ('speedloader', 3, 1),
    8463: ('speedloader_ii', 3, 2),
    8464: ('ten._spring_v', 3, 5),
    8465: ('magniplug', 3, 1),
    8466: ('magniplug_ii', 3, 2),
    8481: ('mana_booster', 3, 32),
    8482: ('loudspeaker', 3, 16),
    8483: ('scanner', 3, 16),
    8484: ('loudspeaker_ii', 3, 32),
    8485: ('tactical_processor', 3, 16),
    8486: ('tranquilizer', 3, 16),
    8487: ('ice_maker', 3, 16),
    8488: ('power_cooler', 3, 32),
    8489: ('loudspeaker_iii', 3, 48),
    8490: ('tranquilizer_ii', 3, 32),
    8491: ('amplifier', 3, 32),
    8492: ('loudspeaker_iv', 3, 64),
    8493: ('tranquilizer_iii', 3, 48),
    8494: ('amplifier_ii', 3, 48),
    8495: ('loudspeaker_v', 3, 80),
    8496: ('tranquilizer_iv', 3, 64),
    8497: ('arcanoclutch', 3, 16),
    8498: ('arcanoclutch_ii', 3, 32),
    8513: ('accelerator', 3, 512),
    8514: ('scope', 3, 256),
    8515: ('pattern_reader', 3, 256),
    8516: ('accelerator_ii', 3, 768),
    8517: ('drum_magazine', 3, 512),
    8518: ('turbo_charger', 3, 512),
    8519: ('replicator', 3, 256),
    8520: ('barrage_turbine', 3, 512),
    8521: ('turbo_charger_ii', 3, 768),
    8522: ('accelerator_iii', 3, 1024),
    8523: ('scope_ii', 3, 512),
    8524: ('repeater', 3, 512),
    8525: ('accelerator_iv', 3, 1280),
    8526: ('scope_iii', 3, 768),
    8527: ('scope_iv', 3, 1024),
    8528: ('truesights', 3, 256),
    8545: ('shock_absorber', 3, 4096),
    8546: ('armor_plate', 3, 8192),
    8547: ('analyzer', 3, 4096),
    8548: ('armor_plate_ii', 3, 12288),
    8549: ('equalizer', 3, 8192),
    8550: ('schurzen', 3, 4096),
    8551: ('hammermill', 3, 4096),
    8552: ('barrier_module_ii', 3, 8192),
    8553: ('shock_absorber_ii', 3, 8192),
    8554: ('armor_plate_iii', 3, 16384),
    8555: ('barrier_module', 3, 4096),
    8556: ('armor_plate_iv', 3, 20480),
    8557: ('shock_absorber_iii', 3, 12288),
    8577: ('stabilizer', 3, 65536),
    8578: ('volt_gun', 3, 65536),
    8579: ('heat_seeker', 3, 65536),
    8580: ('stabilizer_ii', 3, 131072),
    8581: ('target_marker', 3, 131072),
    8582: ('dynamo', 3, 131072),
    8583: ('coiler', 3, 131072),
    8584: ('galvanizer', 3, 131072),
    8585: ('stabilizer_iii', 3, 196608),
    8586: ('coiler_ii', 3, 196608),
    8587: ('dynamo_ii', 3, 196608),
    8588: ('stabilizer_iv', 3, 262144),
    8589: ('dynamo_iii', 3, 262144),
    8590: ('stabilizer_v', 3, 327680),
    8609: ('mana_jammer', 3, 2097152),
    8610: ('heatsink', 3, 1048576),
    8611: ('stealth_screen', 3, 1048576),
    8612: ('mana_jammer_ii', 3, 3145728),
    8613: ('mana_channeler', 3, 2097152),
    8614: ('condenser', 3, 1048576),
    8615: ('steam_jacket', 3, 1048576),
    8616: ('percolator', 3, 1048576),
    8617: ('mana_jammer_iii', 3, 4194304),
    8618: ('stealth_screen_ii', 3, 2097152),
    8619: ('resister', 3, 1048576),
    8620: ('resister_ii', 3, 2097152),
    8621: ('mana_jammer_iv', 3, 5242880),
    8622: ('mana_channeler_ii', 3, 3145728),
    8641: ('auto-repair_kit', 3, 33554432),
    8642: ('flashbulb', 3, 33554432),
    8643: ('damage_gauge', 3, 16777216),
    8644: ('auto-repair_kit_ii', 3, 50331648),
    8645: ('eraser', 3, 33554432),
    8646: ('optic_fiber', 3, 16777216),
    8648: ('vivi-valve', 3, 33554432),
    8649: ('vivi-valve_ii', 3, 50331648),
    8650: ('auto-repair_kit_iii', 3, 67108864),
    8651: ('arcanic_cell', 3, 16777216),
    8652: ('arcanic_cell_ii', 3, 33554432),
    8653: ('auto-repair_kit_iv', 3, 83886080),
    8654: ('optic_fiber_ii', 3, 33554432),
    8655: ('damage_gauge_ii', 3, 33554432),
    8673: ('mana_tank', 3, 536870912),
    8674: ('mana_converter', 3, 536870912),
    8675: ('mana_conserver', 3, 268435456),
    8676: ('mana_tank_ii', 3, 805306368),
    8677: ('smoke_screen', 3, 536870912),
    8678: ('economizer', 3, 268435456),
    8680: ('disruptor', 3, 536870912),
    8681: ('mana_tank_iii', 3, 1073741824),
    8682: ('regulator', 3, 805306368),
    8683: ('mana_tank_iv', 3, 1342177280),
}

sql = ITEM_PUPPET

def norm(s): return re.sub(r'[^a-z0-9]', '', s.lower().replace('ten.', 'tension'))
by_norm = {norm(v[0]): k for k, v in sql.items() if v[1] == 3}

def py(v):
    if hasattr(v, 'keys'):
        return {(k if not isinstance(k, float) else int(k)): py(v[k]) for k in v.keys()}
    if isinstance(v, float) and v == int(v): return int(v)
    return v

def q(s): return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'
def lk(k): return f'[{k}]' if isinstance(k, int) else (k if re.fullmatch(r'[A-Za-z_]\w*', k) else f'[{q(k)}]')
def ser(v, ind=0):
    pad = '    ' * (ind + 1)
    if isinstance(v, dict):
        if all(isinstance(k, int) for k in v) and v and max(v) <= 3 and ind > 2:
            return '{ ' + ', '.join(f'[{k}]={ser(v[k])}' for k in sorted(v)) + ' }'
        return '{\n' + ''.join(f'{pad}{lk(k)} = {ser(v[k], ind + 1)},\n' for k in sorted(v, key=str)) + '    ' * ind + '}'
    if isinstance(v, list): return '{ ' + ', '.join(ser(x) for x in v) + ' }'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return repr(v)
    return q(v)

attachments = {}
for name in att.keys():
    e = py(att[name])
    iid = by_norm[norm(name)]
    mods = []
    for suffix in ('', '_1', '_2', '_3'):
        m = e.get('mod' + suffix)
        if not m: continue
        row = {'mod': m}
        if ('stats' + suffix) in e: row['stats'] = e['stats' + suffix]
        if e.get('optic_fiber_bonus' + suffix): row['optic'] = True
        mods.append(row)
    scripted = len(mods) == 1 and 'stats' not in mods[0] and mods[0]['mod'].startswith('Scripted')
    if scripted: mods = []
    entry = {'name': name, 'item': iid, 'element': e['element'], 'cost': e['cost'],
             'available': name in available, 'scripted': scripted, 'mods': mods,
             'stacks': bool(e.get('stacks_with_self')), 'effect': e['effect']}
    if e.get('era_override'): entry['era_override'] = True
    cap = re.search(r'capped at \+(\d+)', e['effect'])
    if cap and 'AI tick' in e['effect']:
        entry['ramp_cap'] = int(cap.group(1))   # stats are per AI tick and ramp up to this total
    for k in ('regen_base', 'regen_mult_pct', 'refresh_base', 'refresh_mult_pct',
              'hp_boost_by_frame', 'mp_boost_by_frame'):
        if k in e: entry[k] = e[k]
    attachments[iid & 0xFF if False else iid - 0x2100] = entry   # packet byte = item id - 0x2100

ELEMS = ['Fire', 'Ice', 'Wind', 'Earth', 'Thunder', 'Water', 'Light', 'Dark']
def caps(v): return {ELEMS[i]: (v >> (4 * i)) & 0xF for i in range(8)}
heads = {sql[i][2] and (i - 0x2000): None for i in ()}
def part(ids, slot):
    out = {}
    for i, (n, s, el) in sorted(sql.items()):
        if s == slot and i in ids:
            out[i - 0x2000] = {'name': n.split('_')[0].capitalize(), 'item': i, 'capacity': caps(el)}
    return out
heads = part(range(8193, 8199), 1)
frames = part(range(8224, 8228), 2)

actions = {str(k): amap[k] for k in amap.keys()}

hdr = '''-- PupData.lua  (GENERATED by build_pupdata.py - do not edit by hand)
-- Sources: PUP-Attachments.lua + PUP-Map.lua (validated against Phoenix) + sql/item_puppet.sql (ids).
--
-- Attachments[byte]: byte is exactly what the 0x044 PUP packet holds in attachment slots
--   0x0A..0x15 (12 slots, 0 = empty); byte = item id - 0x2100.
-- Heads/Frames[byte]: packet offsets 0x08 / 0x09 (byte = item id - 0x2000).
--   capacity = element capacity from base item_puppet.sql. NOT era-verified (attachment costs
--   in this file ARE era-validated and can differ from the sql), treat as informational.
-- ramp_cap: mods are gained per AI tick against one target, up to this total (Pattern Reader, Heat Seeker).
-- mods[i].stats[n] = value with n (0..3) maneuvers of the attachment's element active.
--   mods[i].optic = Optic Fiber can scale it. scripted = no stat table, see effect.
-- Available = obtainable on Phoenix; unavailable entries kept with available=false.
-- Packet 0x044 stat block (0x80, 7 x {u16 base, u16 maneuver bonus}): STR DEX VIT AGI INT MND CHR.
'''
fixed = '''
local M = {}

M.Elements = { 'Fire', 'Ice', 'Wind', 'Earth', 'Thunder', 'Water', 'Light', 'Dark' }

-- player buff id -> element (Fire 300 .. Dark 307)
M.ManeuverBuffs = { [300]='Fire', [301]='Ice', [302]='Wind', [303]='Earth', [304]='Thunder', [305]='Water', [306]='Light', [307]='Dark' }

-- other player buff ids (data/status_effects.yaml): overdrive 166, overload 299
M.Buffs = { Overdrive = 166, Overload = 299 }

-- Repair (JA id 137): oil in the ammo slot gives the automaton Regen, replacing any existing Regen.
-- Era values from modules/era/lua/globals/job_utils/puppetmaster.lua (no initial heal; pre-2015 oils):
-- regen HP per 3s tick, scaled by (1 + REPAIR_POTENCY%) from the master's gear (not readable client-side).
M.Repair = {
    abilityId = 137, tick = 3, ammoSlot = 3,
    oils = {
        [18731] = { name = 'Automaton Oil',    regen = 10, duration = 30 },
        [18732] = { name = 'Automaton Oil +1', regen = 20, duration = 60 },
        [18733] = { name = 'Automaton Oil +2', regen = 30, duration = 90 },
        [19185] = { name = 'Automaton Oil +3', regen = 40, duration = 120 },
    },
}

-- maneuver element -> automaton stat that rises (packet stat bonus). verified = seen in packet log.
M.ManeuverStat = {
    Earth = { stat = 'VIT', verified = true },  Wind  = { stat = 'AGI', verified = true },
    Light = { stat = 'CHR', verified = true },
    Fire = { stat = 'STR' }, Ice = { stat = 'INT' }, Thunder = { stat = 'DEX' }, Water = { stat = 'MND' },
    -- Dark: not yet observed
}

-- packet layout (offsets from packet start)
M.Packet = { id = 0x044, job = 0x12, head = 0x08, frame = 0x09, slots = 0x0A, slotCount = 12,
             name = 0x58, hp = 0x68, mp = 0x6C, stats = 0x80 }

-- Burden (from PUP-Attachments.lua header; decay/overload constants still TODO)
M.Burden = { perManeuver = { low = 14, high = 20 }, dark = { frameFlat = 8, other = 14 },
             note = 'high=20 if master stat is below the automaton stat, low=14 if 4+ above. Server-side; not in 0x044.' }
'''
with open(out_path, 'w', encoding='utf-8', newline='\n') as f:
    f.write(hdr + fixed)
    f.write('\nM.Heads = ' + ser(heads) + '\n')
    f.write('\nM.Frames = ' + ser(frames) + '\n')
    f.write('\nM.Attachments = ' + ser(attachments) + '\n')
    f.write('\n-- pet action name -> gear category (from PUP-Map.lua; unavailable moves kept)\nM.Actions = ' + ser(actions) + '\n')
    f.write('\nreturn M\n')
print('wrote', out_path, len(attachments), 'attachments,', sum(1 for a in attachments.values() if a['available']), 'available')
