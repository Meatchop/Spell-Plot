-- WoW Forever (16001 / Camelot) Hunter spell and talent definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks.

local _, ns = ...
if ns.GetPlayerClass() ~= "HUNTER" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Hunter = {}
ns.ClassModules.HUNTER = Hunter

-- Forever C_Traits node IDs for combat-relevant Hunter talents.
Hunter.talents = {
    -- Beast Mastery
    focused_fire           = 104975, -- +1/2% all damage while pet is active
    ferocious_inspiration  = 104969, -- +3/6/9/12/15 flat base on Summon Hawk
    frenzy_hawk            = 104967, -- +2/4/6/8/10 flat base on Summon Hawk

    -- Marksmanship
    improved_serpent_sting = 110870, -- +6/13/20% Serpent Sting damage
    efficiency             = 105009, -- -3/6/9/12/15% mana cost on shots & melee abilities
    lone_wolf              = 105007, -- +15% all damage when no pet is active
    mortal_shots           = 105002, -- +6/12/18/24/30% ranged crit damage bonus (2.0x -> 2.3x)
    barrage                = 105001, -- +5/10/15% Multi-Shot, Aimed Shot, Volley damage
    ranged_weapon_spec     = 104998, -- +1/2/3/4/5% ranged damage with Bow/Gun/Crossbow

    -- Survival
    savage_strikes         = 104993, -- +2/4% crit on melee abilities
    clever_traps           = 104991, -- +15/30% Explosive Trap & Immolation Trap base damage
    surefooted             = 104987, -- +1/2/3% melee & ranged hit (spell hit in GetSpellHitModifier)
    trap_mastery           = 104988, -- +5/10% hit on Explosive Trap & Immolation Trap
    survival_crit_mod      = 110861, -- +6/12/18/24/30% melee crit damage bonus (2.0x -> 2.3x)
    resourcefulness        = 104983, -- -30/60% mana cost on Traps & melee abilities
}

local weapon_ranks = ns.MakeWeaponRanks

-- All obtainable evaluable Forever Hunter damage spells (Ranged, Traps, Melee).
Hunter.spells = {
    {
        key = "aimed_shot",
        base_id = 19434,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        uses_ranged_haste = true,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.0, {
            { 1, 19434, 20,  75,  40, 2.0 },
            { 2, 20900, 28, 115,  70, 2.0 },
            { 3, 20901, 36, 160, 115, 2.0 },
            { 4, 20902, 44, 210, 185, 2.0 },
            { 5, 20903, 52, 260, 260, 2.0 },
            { 6, 20904, 60, 310, 350, 2.0 },
        }, { is_ranged = true, normalized = true }),
    },
    {
        key = "sniper_shot",
        base_id = 1310687,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        uses_ranged_haste = true,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.0, {
            { 1, 1310687, 40, 365, 320, 4.0 },
            { 2, 1310785, 48, 365, 450, 4.0 },
            { 3, 1310786, 58, 365, 590, 4.0 },
        }, { is_ranged = true, normalized = true }),
    },
    {
        key = "multishot",
        base_id = 2643,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        is_cd = true,
        gcd = 1.5,
        -- Fallback cost ~13.9% lvl-60 base mana (1720); live API supplies exact mana cost.
        ranks = weapon_ranks(1.0, {
            { 1, 2643, 18, 239, 0 },
        }, { is_ranged = true, normalized = true, max_target = 3 }),
    },
    {
        key = "arcane_shot",
        base_id = 3044,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        is_cd = true,
        gcd = 1.5,
        -- Fallback cost ~11% lvl-60 base mana (1720); live API supplies exact mana cost.
        -- Hidden server-side 0.15 * RAP scaling verified on live 1.60.1 dungeon log (Death).
        ranks = ns.MakeDirectRanks(SCHOOL.ARCANE, false, {
            { 1,  3044,  6, 60, 0, 189,  18,  18, 0, 0 },
            { 2, 14281, 12, 60, 0, 189,  25,  25, 0, 0 },
            { 3, 14282, 20, 60, 0, 189,  35,  35, 0, 0 },
            { 4, 14283, 28, 60, 0, 189,  60,  60, 0, 0 },
            { 5, 14284, 36, 60, 0, 189,  84,  84, 0, 0 },
            { 6, 14285, 44, 60, 0, 189, 122, 122, 0, 0 },
            { 7, 14286, 52, 60, 0, 189, 154, 154, 0, 0 },
            { 8, 14287, 60, 60, 0, 189, 196, 196, 0, 0 },
        }, { is_ranged = true, ap_coef = 0.15 }),
    },
    {
        key = "serpent_sting",
        base_id = 1978,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        gcd = 1.5,
        -- Hidden server-side 0.06 * RAP per tick (0.30 * RAP over 5 ticks, 0% downranking) verified on Death (R1 & R8).
        ranks = ns.MakePeriodicRanks(SCHOOL.NATURE, false, 3.0, 1, {
            { 1,  1978,  4, 60, 0,  15,   3, 0, 15 },
            { 2, 13549, 10, 60, 0,  30,   7, 0, 15 },
            { 3, 13550, 18, 60, 0,  50,  14, 0, 15 },
            { 4, 13551, 26, 60, 0,  80,  26, 0, 15 },
            { 5, 13552, 34, 60, 0, 115,  40, 0, 15 },
            { 6, 13553, 42, 60, 0, 150,  58, 0, 15 },
            { 7, 13554, 50, 60, 0, 190,  75, 0, 15 },
            { 8, 13555, 58, 60, 0, 230, 100, 0, 15 },
            { 9, 25295, 60, 60, 0, 250, 135, 0, 15 },
        }, { is_ranged = true, ap_coef = 0.06 }),
    },
    {
        key = "volley",
        base_id = 1510,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        is_channel = true,
        channel_dur = 6.0,
        is_cd = true,
        gcd = 1.5,
        ranks = ns.MakePeriodicRanks(SCHOOL.ARCANE, false, 1.0, math.huge, {
            { 1,  1510, 40, 60, 0, 350,  70, 0, 6 },
            { 2, 14294, 50, 60, 0, 420,  91, 0, 6 },
            { 3, 14295, 58, 60, 0, 490, 112, 0, 6 },
        }, { is_ranged = true }),
    },
    {
        key = "scatter_shot",
        base_id = 19503,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(0.5, {
            { 1, 19503, 30, 138, 0 },
        }, { is_ranged = true, normalized = false }),
    },
    {
        key = "summon_hawk",
        base_id = 1293241,
        tab = "damage",
        power_type = POWER.MANA,
        is_ranged = true,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1, 1293241, 25, 189, 24 },
                { 2, 1293525, 36, 189, 35 },
                { 3, 1293526, 48, 189, 64 },
                { 4, 1293527, 60, 189, 81 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], ap_coef = 0.04, is_ranged = true, always_hit = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "explosive_trap",
        base_id = 13813,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1, 13813, 34, 40, 275, 100, 130, 0.8, 15 },
                { 2, 14316, 44, 50, 395, 139, 187, 1.0, 24 },
                { 3, 14317, 54, 60, 520, 201, 257, 1.2, 33 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, min = r[6], max = r[7], coef = 0, per_lvl = r[8], max_target = math.huge },
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[9], max = r[9], coef = 0, tick_time = 2.0, dur = 20.0, max_target = math.huge },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "immolation_trap",
        base_id = 13795,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = ns.MakePeriodicRanks(SCHOOL.FIRE, false, 3.0, 1, {
            { 1, 13795, 16, 22, 0,  50,  21, 0, 15 },
            { 2, 14302, 26, 32, 0,  90,  43, 0, 15 },
            { 3, 14303, 36, 42, 0, 135,  68, 0, 15 },
            { 4, 14304, 46, 52, 0, 190, 102, 0, 15 },
            { 5, 14305, 56, 62, 0, 245, 138, 0, 15 },
        }),
    },
    {
        key = "raptor_strike",
        base_id = 2973,
        tab = "damage",
        power_type = POWER.MANA,
        is_on_next_attack = true,
        is_cd = true,
        gcd = 0,
        ranks = weapon_ranks(1.0, {
            { 1,  2973,  1,  10,  5 },
            { 2, 14260,  8,  25, 11 },
            { 3, 14261, 16,  35, 21 },
            { 4, 14262, 24,  45, 30 },
            { 5, 14263, 32,  55, 35 },
            { 6, 14264, 40,  70, 40 },
            { 7, 14265, 48,  85, 55 },
            { 8, 14266, 56, 100, 70 },
        }, { normalized = false }),
    },
    {
        key = "mongoose_bite",
        base_id = 1495,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.0, {
            { 1,  1495, 16, 30, 15 },
            { 2, 14269, 30, 40, 22 },
            { 3, 14270, 44, 50, 37 },
            { 4, 14271, 58, 65, 57 },
        }, { normalized = true }),
    },
    {
        key = "counterattack",
        base_id = 19306,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(0.5, {
            { 1,   19306, 30, 30,  26 },
            { 2, 1242634, 30, 45,  40 },
            { 3,   20909, 42, 65,  70 },
            { 4,   20910, 54, 85, 110 },
        }, { normalized = true, no_active_defense = true }),
    },
    {
        key = "strider_kick",
        base_id = 1317257,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.0, {
            { 1, 1317257, 30, 100, 0 },
        }, { normalized = true }),
    },
    {
        key = "wing_clip",
        base_id = 2974,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1,  2974, 12, 40,  5 },
                { 2, 14267, 38, 60, 25 },
                { 3, 14268, 60, 80, 50 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[5] },
                    },
                }
            end
            return out
        end)(),
    },
}

local IMP_SERPENT_PCT  = { 0.06, 0.13, 0.20 }
local RANGED_SUBCLASS  = { [2] = true, [3] = true, [18] = true } -- Bow, Gun, Crossbow

local RANGED_SHOTS = {
    aimed_shot = true, sniper_shot = true, multishot = true,
    arcane_shot = true, serpent_sting = true, volley = true, scatter_shot = true,
}

local MELEE_SPELLS = {
    raptor_strike = true, mongoose_bite = true, counterattack = true,
    strider_kick = true, wing_clip = true,
}

local TRAP_SPELLS = {
    explosive_trap = true, immolation_trap = true,
}

local EFFICIENCY_SPELLS = {
    aimed_shot = true, sniper_shot = true, multishot = true,
    arcane_shot = true, serpent_sting = true, volley = true,
    scatter_shot = true, summon_hawk = true,
    raptor_strike = true, mongoose_bite = true, counterattack = true,
    strider_kick = true, wing_clip = true,
}

function Hunter.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Beast Mastery
    local ff = t.focused_fire or 0
    if ff > 0 and state.has_pet then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.01 * ff)
    end

    if k == "summon_hawk" then
        local fi = t.ferocious_inspiration or 0
        local fh = t.frenzy_hawk or 0
        if fi > 0 then mods.direct_flat = mods.direct_flat + 3 * fi end
        if fh > 0 then mods.direct_flat = mods.direct_flat + 2 * fh end
    end

    -- Marksmanship
    local iss = t.improved_serpent_sting or 0
    if iss > 0 and k == "serpent_sting" then
        mods.periodic_mul = mods.periodic_mul * (1.0 + (IMP_SERPENT_PCT[iss] or 0))
    end

    local eff = t.efficiency or 0
    if eff > 0 and EFFICIENCY_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.03 * eff)
    end

    if (t.lone_wolf or 0) > 0 and (not state.has_pet) then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.15
    end

    local ms = t.mortal_shots or 0
    if ms > 0 and RANGED_SHOTS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.06 * ms
    end

    local bar = t.barrage or 0
    if bar > 0 and (k == "multishot" or k == "aimed_shot" or k == "volley") then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.05 * bar)
    end

    local rws = t.ranged_weapon_spec or 0
    if rws > 0 and RANGED_SHOTS[k] and state.ranged_subclass and RANGED_SUBCLASS[state.ranged_subclass] then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.01 * rws)
    end

    -- Survival
    local ss = t.savage_strikes or 0
    if ss > 0 and MELEE_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.02 * ss
    end

    local ct = t.clever_traps or 0
    if ct > 0 and TRAP_SPELLS[k] then
        mods.base_mul = mods.base_mul * (1.0 + 0.15 * ct)
    end

    local sf = t.surefooted or 0
    if sf > 0 then
        mods.phys_hit_add = mods.phys_hit_add + 0.01 * sf
        mods.ranged_hit_add = mods.ranged_hit_add + 0.01 * sf
    end

    local tm = t.trap_mastery or 0
    if tm > 0 and TRAP_SPELLS[k] then
        mods.spell_hit_add = mods.spell_hit_add + 0.05 * tm
    end

    local scm = t.survival_crit_mod or 0
    if scm > 0 and MELEE_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.06 * scm
    end

    local res = t.resourcefulness or 0
    if res > 0 and (TRAP_SPELLS[k] or MELEE_SPELLS[k]) then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.30 * res)
    end
end

Hunter.omitted_notes = {
    damage = "Auto Shot weaving, Rapid Fire, Bestial Wrath, Imp. Aspect of the Hawk, Slaying bonuses, pet attacks.",
}

function Hunter.GetTabNotes(tab_id, state)
    if tab_id ~= "damage" or not state then return nil end
    local out = {}
    local diff = state.target_level_diff or ((state.target_level or 63) - (state.level or 60))
    local miss_pct = ns.Engine.GetPhysBaseMiss(diff) * 100
    local tgt_lbl = ns.FormatTargetLevelShort(diff, state.target_level)
    out[#out + 1] = { text = string.format("Physical shots/strikes use %s armor (%d) & %.1f%% base miss; Aimed/Sniper scale cast time with Ranged Haste.", tgt_lbl, state.target_armor or 3731, miss_pct) }
    local t = state.talents or {}
    if (t.lone_wolf or 0) > 0 and (not state.has_pet) then
        out[#out + 1] = { text = "Lone Wolf active (no pet): +15% all damage." }
    elseif (t.focused_fire or 0) > 0 and state.has_pet then
        out[#out + 1] = { text = string.format("Focused Fire active (pet out): +%d%% all damage.", t.focused_fire) }
    end
    return out
end

Hunter.variants = {}
