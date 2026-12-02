-- PUP-Map.lua
-- Automaton action category map for PUP.lua HandleDefault.
--
-- Usage in PUP.lua:
--   local PupMap = gFunc.LoadFile('common\\PUP-Map.lua')
--   local category = PupMap[petAction.Name]    -- returns category string or nil
--   local readySet = sets['Ready_' .. category] -- matches a Ready_ set in PUP.lua
--
-- When the automaton uses a move that is NOT in this table, no gear
-- swap occurs. Add the move name and category when you observe it.
--
-- Source: github.com/phoenixffxi/Phoenix, branch beta, commit 014069e4, with the era
-- modules applied: modules/era/lua/actions/weaponskills/automaton.lua,
-- modules/era/sql/wotg/automaton.sql, modules/era/lua/globals/pets/automaton.lua,
-- plus sql/automaton_spells.sql, sql/automaton_abilities.sql, data/skills.yaml.
-- Items marked "derived" come from combining those files, not from a single line of source.
--
-- ============================================================
-- CATEGORIES: what gear stats each one favors
-- ============================================================
--   'Cure'            Pet: MND, Healing skill, Cure potency
--   'StatusRemoval'   Pet: MND  (Soulsoother head only)
--   'Buff'            Pet: Enhancing skill (Regen)
--   'DotEnfeeble'     Pet: INT  (Dia, Bio, Poison)
--   'Enfeeble'        Slow/Paralyze/Silence = MND; Blind = INT
--   'ElementalNuke'   Pet: MAB, Mag. Acc.
--   'DarkMagic'       Pet: INT, Dark Magic skill  (Spiritreaver head)
--   'PhysicalWS'      Pet: Accuracy, Attack
--   'RangedWS'        Pet: Rng. Acc., Rng. Atk.  (Sharpshot frame)
--   'DrainWS'         Cannibal Blade: damage comes from melee skill, not Attack
--   'Utility'         Attachment abilities with no gear stat benefit (Provoke, Shock Absorber, Replicator,
--                     Mana Converter, Eraser...). No Ready_Utility set is needed: PUP.lua skips the swap
--                     when the set does not exist, instead of falling back to a frame-based Ready_ set.
--   'BluntWS', 'MoraleWS', 'DefenseDebuffWS'  only used by moves that are unavailable here
--
-- ============================================================
-- FRAMES (Phoenix, ToAU era)
-- ============================================================
--   Harlequin : melee/ranged/magic rank B-; DEF +20%; no frame weaponskills
--   Valoredge : melee B+; DEF +50% (no shield block in this era);
--               WS String Clipper, Chimera Ripper, Cannibal Blade; Shield Bash
--   Sharpshot : melee C+, ranged B+; DEF +10%; WS Arcuballista, Daze, Ranged Attack
--   Stormwaker: melee C+, magic B+; no frame defense bonus; WS Slapstick, Knockout
--   Era max HP multiplier: Harlequin 0.705, Valoredge 0.74, Sharpshot 0.70, Stormwaker 0.69
--
-- HEADS
--   Valoredge  : +1 melee rank          (era)
--   Sharpshot  : +1 ranged rank         (era)
--   Stormwaker : +1 magic rank          (era)
--   Soulsoother / Spiritreaver : +2 magic ranks
--   Harlequin head: no skill bonus
--
-- SKILL AT LEVEL 75 (derived from rank caps A+ 276, A 269, B+ 256, B 250, B- 240, C+ 230)
--   Melee  : Valoredge frame + Valoredge head 269; Harlequin 240; others 230
--   Ranged : Sharpshot frame + Sharpshot head 269; Harlequin 240
--   Magic  : Stormwaker frame + Soulsoother/Spiritreaver head 276;
--            Stormwaker frame + Stormwaker head 269; Harlequin frame + Soulsoother/Spiritreaver 256;
--            Harlequin + Harlequin head 240. Valoredge/Sharpshot frames have no real magic skill.
--   MERITS (puppetutils.cpp CalculateAutomatonSkills, data/merits.yaml): the Automaton Skills merit
--   adds +2 skill per rank to automaton melee, ranged AND magic skill, on top of the rank caps above.
--   10 ranks count at level 75, so +20 at most (the era module renamed this merit "melee" but the core
--   code still adds it to all three skills). Gear can add more through the AUTO_*_SKILL mods.
--   Maximum skill with maxed merits: melee 289 (Valoredge+Valoredge), ranged 289 (Sharpshot+Sharpshot),
--   magic 296 (Stormwaker frame + Spiritreaver head), 276 (Harlequin frame + Spiritreaver head).
--   Spells and weaponskills that need more skill than that, or are disabled by the era SQL (skill 999),
--   are listed in the unavailable section at the end.
--
-- HEAD SPELL ACCESS (from sql/automaton_spells.sql with era SQL applied)
--   Cure I-IV  : every head except Spiritreaver
--   Dia, Slow, Paralyze, Silence, Blind, Poison, Bio : every head except Valoredge
--   Elemental I-III : Stormwaker + Spiritreaver. Tier IV: Spiritreaver only
--   Cure V, status removal, Regen I-III : Soulsoother only
--   Drain, Aspir, Absorb-INT : Spiritreaver only
--
-- MAGIC COOLDOWNS (seconds, era; global / per type)
--   Harlequin 30 / healing 20, enfeebling 20       Valoredge 45 / healing 30
--   Sharpshot 45 / healing 30, enfeebling 30       Stormwaker 25 / healing 15, enfeebling 30, elemental 30
--   Soulsoother 25 / healing 15, enfeebling 30, status removal 15
--   Spiritreaver 25 / enfeebling 45, elemental 15
--   Mana Booster and Mana Channeler change the global cooldown (see PUP-Attachments.lua).
--   Maneuver duration is a flat 60s in this era.
-- ============================================================


return T {

    -- ==========================================================
    -- HEALING MAGIC  (Pet: MND, Healing skill, Cure potency)
    -- ==========================================================
    ['Cure'] = 'Cure',                  -- heads: all but Spiritreaver; skill 12
    ['Cure II'] = 'Cure',               -- heads: all but Spiritreaver; skill 45
    ['Cure III'] = 'Cure',              -- heads: all but Spiritreaver; skill 81
    ['Cure IV'] = 'Cure',               -- heads: all but Spiritreaver; skill 147
    ['Cure V'] = 'Cure',                -- heads: Soulsoother; skill 207

    -- ==========================================================
    -- STATUS REMOVAL  (Soulsoother only)
    -- ==========================================================
    ['Poisona'] = 'StatusRemoval',      -- heads: Soulsoother; skill 27
    ['Paralyna'] = 'StatusRemoval',     -- heads: Soulsoother; skill 36
    ['Blindna'] = 'StatusRemoval',      -- heads: Soulsoother; skill 45
    ['Silena'] = 'StatusRemoval',       -- heads: Soulsoother; skill 60
    ['Stona'] = 'StatusRemoval',        -- heads: Soulsoother; skill 120
    ['Viruna'] = 'StatusRemoval',       -- heads: Soulsoother; skill 105
    ['Cursna'] = 'StatusRemoval',       -- heads: Soulsoother; skill 90

    -- ==========================================================
    -- BUFF  (Regen; Soulsoother only)
    -- ==========================================================
    ['Regen'] = 'Buff',                 -- heads: Soulsoother; skill 66
    ['Regen II'] = 'Buff',              -- heads: Soulsoother; skill 135
    ['Regen III'] = 'Buff',             -- heads: Soulsoother; skill 232

    -- ==========================================================
    -- DOT / ENFEEBLE
    -- ==========================================================
    ['Dia'] = 'DotEnfeeble',            -- heads: all but Valoredge; skill 0
    ['Dia II'] = 'DotEnfeeble',         -- heads: all but Valoredge; skill 96
    ['Slow'] = 'Enfeeble',              -- heads: all but Valoredge; skill 42
    ['Paralyze'] = 'Enfeeble',          -- heads: all but Valoredge; skill 21
    ['Silence'] = 'Enfeeble',           -- heads: all but Valoredge; skill 57
    ['Poison'] = 'DotEnfeeble',         -- heads: all but Valoredge; skill 18
    ['Bio'] = 'DotEnfeeble',            -- heads: all but Valoredge; skill 33
    ['Bio II'] = 'DotEnfeeble',         -- heads: all but Valoredge; skill 111
    ['Blind'] = 'Enfeeble',             -- heads: all but Valoredge; skill 27

    -- ==========================================================
    -- ELEMENTAL NUKES  (Pet: MAB, Mag. Acc.)  Stormwaker + Spiritreaver heads; tier IV Spiritreaver only
    -- ==========================================================
    ['Fire'] = 'ElementalNuke',         -- heads: Stormwaker/Spiritreaver; skill 60
    ['Fire II'] = 'ElementalNuke',      -- heads: Stormwaker/Spiritreaver; skill 153
    ['Fire III'] = 'ElementalNuke',     -- heads: Stormwaker/Spiritreaver; skill 251
    ['Fire IV'] = 'ElementalNuke',      -- heads: Spiritreaver; skill 281  (merits: Stormwaker frame + Spiritreaver head 276 + 3 ranks; Harlequin frame cannot reach)
    ['Blizzard'] = 'ElementalNuke',     -- heads: Stormwaker/Spiritreaver; skill 75
    ['Blizzard II'] = 'ElementalNuke',  -- heads: Stormwaker/Spiritreaver; skill 178
    ['Blizzard III'] = 'ElementalNuke', -- heads: Stormwaker/Spiritreaver; skill 256
    ['Blizzard IV'] = 'ElementalNuke',  -- heads: Spiritreaver; skill 286  (merits: Stormwaker frame + Spiritreaver head 276 + 5 ranks; Harlequin frame cannot reach)
    ['Aero'] = 'ElementalNuke',         -- heads: Stormwaker/Spiritreaver; skill 45
    ['Aero II'] = 'ElementalNuke',      -- heads: Stormwaker/Spiritreaver; skill 138
    ['Aero III'] = 'ElementalNuke',     -- heads: Stormwaker/Spiritreaver; skill 246
    ['Aero IV'] = 'ElementalNuke',      -- heads: Spiritreaver; skill 276  (Stormwaker frame + Spiritreaver head 276; Harlequin frame + Spiritreaver head 256 + 10 merit ranks)
    ['Stone'] = 'ElementalNuke',        -- heads: Stormwaker/Spiritreaver; skill 15
    ['Stone II'] = 'ElementalNuke',     -- heads: Stormwaker/Spiritreaver; skill 108
    ['Stone III'] = 'ElementalNuke',    -- heads: Stormwaker/Spiritreaver; skill 227
    ['Stone IV'] = 'ElementalNuke',     -- heads: Spiritreaver; skill 266  (Stormwaker frame + Spiritreaver head 276; Harlequin frame + Spiritreaver head 256 + 5 merit ranks)
    ['Thunder'] = 'ElementalNuke',      -- heads: Stormwaker/Spiritreaver; skill 90
    ['Thunder II'] = 'ElementalNuke',   -- heads: Stormwaker/Spiritreaver; skill 203
    ['Thunder III'] = 'ElementalNuke',  -- heads: Stormwaker/Spiritreaver; skill 261
    ['Thunder IV'] = 'ElementalNuke',   -- heads: Spiritreaver; skill 291  (merits: Stormwaker frame + Spiritreaver head 276 + 8 ranks; Harlequin frame cannot reach)
    ['Water'] = 'ElementalNuke',        -- heads: Stormwaker/Spiritreaver; skill 30
    ['Water II'] = 'ElementalNuke',     -- heads: Stormwaker/Spiritreaver; skill 123
    ['Water III'] = 'ElementalNuke',    -- heads: Stormwaker/Spiritreaver; skill 236
    ['Water IV'] = 'ElementalNuke',     -- heads: Spiritreaver; skill 271  (Stormwaker frame + Spiritreaver head 276; Harlequin frame + Spiritreaver head 256 + 8 merit ranks)

    -- ==========================================================
    -- DARK MAGIC  (Spiritreaver only)
    -- ==========================================================
    ['Drain'] = 'DarkMagic',            -- heads: Spiritreaver; skill 45
    ['Aspir'] = 'DarkMagic',            -- heads: Spiritreaver; skill 78
    ['Absorb-INT'] = 'DarkMagic',       -- heads: Spiritreaver; skill 120

    -- ==========================================================
    -- VALOREDGE FRAME WEAPON SKILLS  (melee, Automaton Melee skill)
    -- Move choice is weighted by the matching maneuver count on the master.
    -- Double Attack on the automaton adds extra hits (max 8 total).
    -- Flame Holder multiplies fTP (see PUP-Attachments.lua).
    -- ==========================================================

    -- String Clipper: 2 hits, slashing, STR 15% + DEX 15%, fTP 2.0 flat, attack x1.5,
    -- accuracy bonus 0/+50/+100 by TP. Chosen by Thunder maneuvers.
    ['String Clipper']  = 'PhysicalWS',

    -- Chimera Ripper: 1 hit, slashing, STR 30%, fTP 2.0/2.5/3.0, +100 accuracy.
    -- Chosen by Fire maneuvers.
    ['Chimera Ripper']  = 'PhysicalWS',

    -- Cannibal Blade: 1 hit, slashing, fTP 11/12.5/14, guaranteed first hit, base damage
    -- = melee skill / 9.2, no fSTR and no pDIF. Heals the automaton for damage dealt (not
    -- vs undead). Takes all TP. Chosen by Dark maneuvers.
    ['Cannibal Blade']  = 'DrainWS',

    -- ==========================================================
    -- STORMWAKER FRAME WEAPON SKILLS  (melee)
    -- Harlequin has no frame weaponskills on Phoenix.
    -- ==========================================================

    -- Slapstick: 3 hits, blunt, STR 20% + DEX 20%, fTP 1.0 flat, accuracy 0/+30/+50.
    -- Chosen by Thunder maneuvers.
    ['Slapstick'] = 'PhysicalWS',

    -- Knockout: 1 hit, blunt, AGI 40%, fTP 4.0/4.5/5.0, +50 accuracy, Evasion Down 20 for 30s.
    -- Chosen by Wind maneuvers.
    ['Knockout']  = 'PhysicalWS',

    -- ==========================================================
    -- SHARPSHOT FRAME WEAPON SKILLS  (ranged, Automaton Ranged skill)
    -- Cannot be parried, guarded or blocked.
    -- ==========================================================

    -- Arcuballista: 1 hit, piercing, DEX 30%, fTP 2.5/3.0/4.0, +100 accuracy.
    -- Chosen by Fire maneuvers.
    ['Arcuballista']    = 'RangedWS',

    -- Daze: 1 hit, piercing, DEX 30%, fTP 5.0/5.5/6.0, +150 accuracy, Stun 4s.
    -- Chosen by Thunder maneuvers.
    ['Daze']            = 'RangedWS',

    -- ==========================================================
    -- ABILITIES
    -- ==========================================================

    -- Shield Bash (Valoredge): Slow on target. With Hammermill equipped the guaranteed hit
    -- is removed (era). Slow tier depends on Earth maneuvers (see PUP-Attachments.lua).
    ['Shield Bash'] = 'PhysicalWS',


    -- ==========================================================
    -- ATTACHMENT / FRAME ABILITIES  (sql/automaton_abilities.sql, scripts/actions/abilities/pets/automaton)
    -- Only attachments that are obtainable on Phoenix (see PUP-Attachments.lua) are listed here.
    -- ==========================================================

    -- Ranged Attack (Sharpshot frame): 1 hit (2 with Double Shot), fTP 1.0, STR 50% + DEX 25%,
    -- cannot be parried, guarded or blocked.
    ['Ranged Attack'] = 'RangedWS',

    -- Provoke (Strobe / Strobe II): adds enmity, 30s recast. No gear benefit.
    ['Provoke'] = 'Utility',

    -- Shock Absorber: Stoneskin, 180s recast. Amount depends on automaton skill level and Earth
    -- maneuvers (script) - no gear benefit.
    ['Shock Absorber'] = 'Utility',

    -- Flashbulb: Flash on the target, 45s recast. Uses the magic hit rate with INT as the actor
    -- stat, so Pet: Mag. Acc. / INT helps landing it.
    ['Flashbulb'] = 'Enfeeble',

    -- Mana Converter: spends half of current HP for Refresh (HP/20 per tick, 30s), 180s recast.
    ['Mana Converter'] = 'Utility',

    -- Eraser: removes status effects from the automaton or its master. No roll, no gear benefit.
    ['Eraser'] = 'Utility',

    -- Replicator: Copy Image (3/7/10 shadows by Wind maneuvers), 60s recast. No gear benefit.
    ['Replicator'] = 'Utility',

    -- ==========================================================
    -- NOT AVAILABLE ON PHOENIX - kept so gear sets still trigger if the move ever appears
    -- ==========================================================
    -- Weapon skills disabled or unreachable:
    ['Bone Crusher']    = 'BluntWS',          -- Valoredge. DISABLED (mob_skill_param 999, WoTG-era removal). Era data: 3 hits, VIT 30%, fTP 1.5 (2.5 vs undead), Stun 4s
    ['Armor Piercer']   = 'RangedWS',         -- Sharpshot. DISABLED. Era data: ranged, DEX 30%, fTP 3.0/3.5/4.0, ignores 50% DEF
    ['Magic Mortar']    = 'MoraleWS',         -- Stormwaker. DISABLED. Era data: base dmg = missing HP, fTP 0.5/0.75/1.0 (Flame Holder multiplies base dmg)
    ['String Shredder'] = 'PhysicalWS',       -- Valoredge. Needs 324 melee skill; max reachable at 75 is 269, or 289 with maxed Automaton Skills merits (derived), still below 324. Base-repo data, no era override
    ['Armor Shatterer'] = 'DefenseDebuffWS',  -- Sharpshot. Needs 324 ranged skill; max reachable at 75 is 269, or 289 with maxed Automaton Skills merits (derived), still below 324. Base-repo data, no era override
    -- Attachment abilities whose attachment is not available on Phoenix:
    ['Barrage Turbine'] = 'RangedWS',   -- Barrage Turbine attachment. 4/6/9 ranged hits by Wind maneuvers, STR 50% + DEX 25%, 180s recast
    ['Heat Capacitor']  = 'Utility',    -- Heat Capacitor attachment. Gives TP by Fire maneuvers, 90s recast
    ['Disruptor']       = 'Utility',    -- Disruptor attachment. Dispels one effect, no roll, 60s recast
    ['Economizer']      = 'Utility',    -- Economizer attachment. Restores MP, 180s recast
    ['Reactive Shield'] = 'Utility',    -- Reactive Shield attachment. Blaze Spikes on the automaton, 60s recast
    ['Regulator']       = 'Utility',    -- Regulator attachment. Steals one beneficial effect, 60s recast

    -- Spells disabled by the era SQL (skill 999). Tier IV nukes that need merits are in the nuke section above.
    ['Cure VI'] = 'Cure',               -- DISABLED (skill 999)
    ['Protect'] = 'Buff',               -- DISABLED (skill 999)
    ['Protect II'] = 'Buff',            -- DISABLED (skill 999)
    ['Protect III'] = 'Buff',           -- DISABLED (skill 999)
    ['Protect IV'] = 'Buff',            -- DISABLED (skill 999)
    ['Protect V'] = 'Buff',             -- DISABLED (skill 999)
    ['Shell'] = 'Buff',                 -- DISABLED (skill 999)
    ['Shell II'] = 'Buff',              -- DISABLED (skill 999)
    ['Shell III'] = 'Buff',             -- DISABLED (skill 999)
    ['Shell IV'] = 'Buff',              -- DISABLED (skill 999)
    ['Shell V'] = 'Buff',               -- DISABLED (skill 999)
    ['Stoneskin'] = 'Buff',             -- DISABLED (skill 999)
    ['Haste'] = 'Buff',                 -- DISABLED (skill 999)
    ['Phalanx'] = 'Buff',               -- DISABLED (skill 999)
    ['Protectra V'] = 'Buff',           -- DISABLED (skill 999)
    ['Shellra V'] = 'Buff',             -- DISABLED (skill 999)
    ['Erase'] = 'StatusRemoval',        -- DISABLED (skill 999)
    ['Fire V'] = 'ElementalNuke',       -- DISABLED (skill 999)
    ['Blizzard V'] = 'ElementalNuke',   -- DISABLED (skill 999)
    ['Aero V'] = 'ElementalNuke',       -- DISABLED (skill 999)
    ['Stone V'] = 'ElementalNuke',      -- DISABLED (skill 999)
    ['Thunder V'] = 'ElementalNuke',    -- DISABLED (skill 999)
    ['Water V'] = 'ElementalNuke',      -- DISABLED (skill 999)
    ['Poison II'] = 'DotEnfeeble',      -- DISABLED (skill 999)
    ['Aspir II'] = 'DarkMagic',         -- DISABLED (skill 999)
    ['Dispel'] = 'Enfeeble',            -- DISABLED (skill 999)
    ['Dread Spikes'] = 'DarkMagic',     -- DISABLED (skill 999)
    ['Addle'] = 'Enfeeble',             -- DISABLED (skill 999)
    ['Regen IV'] = 'Buff',              -- DISABLED (skill 999)
    ['Haste II'] = 'Buff',              -- DISABLED (skill 999)
    ['Atomos'] = 'DarkMagic',           -- DISABLED (skill 999)

}
