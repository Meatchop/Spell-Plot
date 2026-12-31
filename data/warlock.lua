-- WoW Forever (16001 / Camelot) Warlock spell, talent, and proc-variant definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks.

local _, ns = ...
if ns.GetPlayerClass() ~= "WARLOCK" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Warlock = {}
ns.ClassModules.WARLOCK = Warlock

-- Persistent pre-combat Warlock self-buffs / demon auras checked out of combat only.
Warlock.auras = {
    touch_of_shadow = 18789, -- Demonic Sacrifice ("Burning Shadow" on Forever): +15% Shadow damage
    fiery_wrath     = 18791, -- Demonic Sacrifice ("Touch of Fire" on Forever): +15% Fire damage
    soul_link       = 25228, -- Soul Link: +5% all damage while active with demon
    md_imp          = 23759, -- Master Demonologist (Imp): +2/4/6/8/10% Fire damage
    md_succubus     = 23761, -- Master Demonologist (Succubus): +2/4/6/8/10% Shadow damage
}

-- Forever C_Traits node IDs for combat-relevant Warlock talents.
Warlock.talents = {
    -- Affliction
    improved_corruption  = 105924, -- -0.4s/pt cast & +2/4/6/8/10% Corruption damage
    improved_drain       = 105920, -- +7/13/20% Drain Life & Drain Soul damage
    improved_boa         = 105919, -- +5/10% Bane of Agony damage
    pandemic             = 105917, -- +33/67/100% crit damage bonus on Affliction DoTs/channels
    malediction          = 110876, -- +1/2/3/4/5% Shadow spell crit
    soul_siphon          = 105911, -- Proc variant: +4/8/12% per Affliction DoT (up to 3) on drains & Wrack
    shadow_mastery       = 105910, -- +2/4/6/8/10% Shadow spell damage

    -- Demonology
    demonic_empower_sb   = 105897, -- +3/6% Shadow Bolt & Searing Pain damage
    master_demonologist  = 105891, -- +2/4/6/8/10% Fire (Imp) or Shadow (Succubus) damage while pet is active

    -- Destruction
    bane                 = 105888, -- -0.1s/pt SB/Immolate/Incinerate cast; -0.4s/pt Soul Fire/Hellfire
    cataclysm            = 105887, -- -3/6/10% Destruction spell mana cost
    improved_immolate    = 105886, -- +10/20/30/40/50% Immolate direct damage
    ruin                 = 105883, -- +20/40/60/80/100% Destruction crit damage bonus (1.5x -> 2.0x)
    emberstorm           = 105879, -- +3/7/10% Destruction damage & Searing Pain crit
    improved_conflagrate = 105877, -- +8/17/25% Conflagrate crit
}

local direct_ranks   = ns.MakeDirectRanks
local periodic_ranks = ns.MakePeriodicRanks

-- All obtainable evaluable Forever Warlock damage spells.
Warlock.spells = {
    {
        key = "shadow_bolt",
        base_id = 686,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.SHADOW, false, {
            {  1,   686,  1,  5, 1.7,  25,  11,  15, 0.486, 0.2 },
            {  2,   695,  6, 11, 2.2,  40,  20,  26, 0.629, 0.3 },
            {  3,   705, 12, 17, 2.8,  70,  37,  43, 0.800, 0.6 },
            {  4,  1088, 20, 25, 3.0, 110,  54,  62, 0.857, 0.8 },
            {  5,  1106, 28, 33, 3.0, 160,  73,  83, 0.857, 1.2 },
            {  6,  7641, 36, 41, 3.0, 210,  95, 107, 0.857, 1.2 },
            {  7, 11659, 44, 49, 3.0, 265, 133, 149, 0.857, 1.4 },
            {  8, 11660, 52, 57, 3.0, 315, 180, 202, 0.857, 1.6 },
            {  9, 11661, 60, 65, 3.0, 370, 237, 265, 0.857, 1.8 },
            { 10, 25307, 60, 65, 3.0, 380, 253, 283, 0.857, 1.9 },
        }),
    },
    {
        key = "corruption",
        base_id = 172,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 3.0, 1, {
            { 1,   172,  4,  9, 2.0,  35, 10, 0.200, 12 },
            { 2,  6222, 14, 19, 2.0,  55, 13, 0.200, 15 },
            { 3,  6223, 24, 29, 2.0, 100, 22, 0.200, 18 },
            { 4,  7648, 34, 39, 2.0, 160, 28, 0.200, 18 },
            { 5, 11671, 44, 49, 2.0, 225, 40, 0.200, 18 },
            { 6, 11672, 54, 59, 2.0, 290, 57, 0.200, 18 },
            { 7, 25311, 60, 65, 2.0, 340, 73, 0.200, 18 },
        }),
    },
    {
        key = "bane_of_agony",
        base_id = 980,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 2.0, 1, {
            { 1,   980,  8, 60, 0,  25,  6, 0.133, 24 },
            { 2,  1014, 18, 60, 0,  50, 10, 0.133, 24 },
            { 3,  6217, 28, 60, 0,  90, 14, 0.133, 24 },
            { 4, 11711, 38, 60, 0, 130, 21, 0.133, 24 },
            { 5, 11712, 48, 60, 0, 170, 33, 0.133, 24 },
            { 6, 11713, 58, 60, 0, 215, 46, 0.133, 24 },
        }),
    },
    {
        key = "bane_of_doom",
        base_id = 603,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 60.0, 1, {
            { 1, 603, 60, 60, 0, 300, 1742, 4.000, 60 },
        }),
    },
    {
        key = "siphon_life",
        base_id = 18265,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 3.0, 1, {
            { 1, 18265, 30, 38, 0, 150, 11, 0.050, 30 },
            { 2, 18879, 38, 48, 0, 205, 19, 0.050, 30 },
            { 3, 18880, 48, 58, 0, 285, 29, 0.050, 30 },
            { 4, 18881, 58, 68, 0, 365, 41, 0.050, 30 },
        }),
    },
    {
        key = "drain_life",
        base_id = 689,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 5.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 1.0, 1, {
            { 1,   689, 14, 19, 0,  55, 12, 0.100, 5 },
            { 2,   699, 22, 27, 0,  85, 17, 0.100, 5 },
            { 3,   709, 30, 35, 0, 135, 26, 0.100, 5 },
            { 4,  7651, 38, 43, 0, 185, 34, 0.100, 5 },
            { 5, 11699, 46, 51, 0, 240, 43, 0.100, 5 },
            { 6, 11700, 54, 59, 0, 300, 51, 0.100, 5 },
        }),
    },
    {
        key = "drain_soul",
        base_id = 1120,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 15.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 3.0, 1, {
            { 1,  1120, 10, 60, 0,  55, 17, 0.100, 15 },
            { 2,  8288, 24, 60, 0, 125, 34, 0.100, 15 },
            { 3,  8289, 38, 60, 0, 210, 54, 0.100, 15 },
            { 4, 11675, 52, 60, 0, 290, 84, 0.100, 15 },
        }),
    },
    {
        key = "wrack",
        base_id = 1316697,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 6.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 1.0, 1, {
            { 1, 1316697, 40, 60, 0, 200, 25, 0.2002, 6, 1.75 },
        }),
    },
    {
        key = "immolate",
        base_id = 348,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dval, dpl, ptick }
                { 1,   348,  1,  5,  25,   8, 0.7,  3 },
                { 2,   707, 10, 15,  45,  17, 0.8,  6 },
                { 3,  1094, 20, 25,  90,  32, 1.2, 12 },
                { 4,  2941, 30, 35, 155,  56, 1.5, 19 },
                { 5, 11665, 40, 45, 220,  72, 1.6, 25 },
                { 6, 11667, 50, 55, 295, 106, 1.9, 38 },
                { 7, 11668, 60, 65, 370, 146, 2.3, 52 },
                { 8, 25309, 60, 65, 380, 158, 2.3, 55 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 2.0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, min = r[6], max = r[6], coef = 0.200, per_lvl = r[7] },
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[8], max = r[8], coef = 0.130, tick_time = 3.0, dur = 15.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "incinerate",
        base_id = 412758,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1,  412758, 40, 49, 2.5, 205,  90, 104, 0.714, 1.1 },
            { 2, 1293812, 50, 59, 2.5, 265, 134, 156, 0.714, 1.3 },
            { 3, 1293813, 60, 69, 2.5, 325, 201, 233, 0.714, 1.4 },
        }),
    },
    {
        key = "conflagrate",
        base_id = 1293817,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1, 1293817, 25, 30, 0, 100,  84, 106, 0.429, 0.9 },
            { 2, 1293818, 32, 38, 0, 130, 107, 137, 0.429, 0.9 },
            { 3,   17962, 40, 46, 0, 165, 128, 164, 0.429, 1.0 },
            { 4,   18930, 48, 54, 0, 200, 172, 216, 0.429, 1.1 },
            { 5,   18931, 54, 60, 0, 230, 212, 266, 0.429, 1.2 },
            { 6,   18932, 60, 66, 0, 255, 251, 313, 0.429, 1.3 },
        }),
    },
    {
        key = "searing_pain",
        base_id = 5676,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1,  5676, 18, 24, 1.5,  45,  21,  25, 0.429, 0.6 },
            { 2, 17919, 26, 32, 1.5,  68,  30,  36, 0.429, 0.7 },
            { 3, 17920, 34, 40, 1.5,  91,  40,  48, 0.429, 0.8 },
            { 4, 17921, 42, 48, 1.5, 118,  56,  68, 0.429, 0.9 },
            { 5, 17922, 50, 56, 1.5, 141,  78,  92, 0.429, 1.0 },
            { 6, 17923, 58, 64, 1.5, 168, 105, 123, 0.429, 1.2 },
        }),
    },
    {
        key = "shadowburn",
        base_id = 17877,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.SHADOW, false, {
            { 1, 17877, 20, 24, 0, 105,  62,  70, 0.429, 0.9 },
            { 2, 18867, 24, 30, 0, 130,  75,  85, 0.429, 1.0 },
            { 3, 18868, 32, 38, 0, 190, 111, 125, 0.429, 1.3 },
            { 4, 18869, 40, 46, 0, 245, 139, 157, 0.429, 1.3 },
            { 5, 18870, 48, 54, 0, 305, 192, 214, 0.429, 1.6 },
            { 6, 18871, 56, 62, 0, 365, 251, 281, 0.429, 1.8 },
        }),
    },
    {
        key = "soul_fire",
        base_id = 6353,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1,  6353, 48, 54, 6.0, 305, 334, 420, 1.000, 1.7 },
            { 2, 17924, 56, 62, 6.0, 335, 383, 479, 1.000, 1.9 },
        }),
    },
    {
        key = "death_coil",
        base_id = 6789,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.SHADOW, false, {
            { 1,  6789, 42, 48, 0, 435, 272, 272, 0.214, 2.2 },
            { 2, 17925, 50, 56, 0, 525, 359, 359, 0.214, 2.6 },
            { 3, 17926, 58, 64, 0, 600, 454, 454, 0.214, 3.0 },
        }),
    },
    {
        key = "rain_of_fire",
        base_id = 5740,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 8.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.FIRE, false, 2.0, math.huge, {
            { 1,  5740, 20, 25, 0,  295,  40, 0.083, 8, 0.3 },
            { 2,  6219, 34, 39, 0,  605,  91, 0.083, 8, 0.4 },
            { 3, 11677, 46, 51, 0,  885, 149, 0.083, 8, 0.5 },
            { 4, 11678, 58, 63, 0, 1185, 220, 0.083, 8, 0.6 },
        }),
    },
    {
        key = "hellfire",
        base_id = 1949,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 15.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.FIRE, false, 1.0, math.huge, {
            { 1,  1949, 30, 40, 0,  645,  82, 0.022, 15, 0.4 },
            { 2, 11683, 42, 52, 0,  975, 137, 0.022, 15, 0.5 },
            { 3, 11684, 54, 64, 0, 1300, 206, 0.022, 15, 0.7 },
        }),
    },
}

local IMPROVED_DRAIN_PCT = { 0.07, 0.13, 0.20 }
local PANDEMIC_CRIT_MOD  = { 0.33, 0.67, 1.00 }
local SOUL_SIPHON_PCT    = { 0.04, 0.08, 0.12 }
local CATACLYSM_COST     = { 0.03, 0.06, 0.10 }
local EMBERSTORM_PCT     = { 0.03, 0.07, 0.10 }
local IMP_CONFLAG_CRIT   = { 0.08, 0.17, 0.25 }

local AFF_PERIODIC = {
    bane_of_doom = true, bane_of_agony = true, drain_soul = true,
    corruption = true, wrack = true, drain_life = true, siphon_life = true,
}

local SHADOW_SPELLS = {
    shadow_bolt = true, shadowburn = true, death_coil = true,
    bane_of_doom = true, bane_of_agony = true, drain_soul = true,
    corruption = true, wrack = true, drain_life = true, siphon_life = true,
}

local FIRE_SPELLS = {
    immolate = true, incinerate = true, conflagrate = true,
    searing_pain = true, soul_fire = true, rain_of_fire = true, hellfire = true,
}

local DESTRO_SPELLS = {
    hellfire = true, immolate = true, searing_pain = true, soul_fire = true,
    rain_of_fire = true, incinerate = true, conflagrate = true,
    shadowburn = true, shadow_bolt = true,
}

local EMBERSTORM_SPELLS = {
    immolate = true, searing_pain = true, soul_fire = true, rain_of_fire = true,
    incinerate = true, conflagrate = true, shadowburn = true, shadow_bolt = true,
}

local SOUL_SIPHON_SPELLS = {
    drain_life = true, drain_soul = true, wrack = true,
}

function Warlock.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Affliction
    local ic = t.improved_corruption or 0
    if ic > 0 and k == "corruption" then
        mods.cast_flat = mods.cast_flat - 0.4 * ic
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.02 * ic)
    end

    local id = t.improved_drain or 0
    if id > 0 and (k == "drain_life" or k == "drain_soul") then
        mods.periodic_mul = mods.periodic_mul * (1.0 + (IMPROVED_DRAIN_PCT[id] or 0))
    end

    local iboa = t.improved_boa or 0
    if iboa > 0 and k == "bane_of_agony" then
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.05 * iboa)
    end

    local pan = t.pandemic or 0
    if pan > 0 and AFF_PERIODIC[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + (PANDEMIC_CRIT_MOD[pan] or 0)
    end

    local mal = t.malediction or 0
    if mal > 0 and SHADOW_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.01 * mal
    end

    local sm = t.shadow_mastery or 0
    if sm > 0 and SHADOW_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * sm)
    end

    -- Demonology
    local desb = t.demonic_empower_sb or 0
    if desb > 0 and (k == "shadow_bolt" or k == "searing_pain") then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.03 * desb)
    end

    -- Destruction
    local bane = t.bane or 0
    if bane > 0 then
        if k == "shadow_bolt" or k == "immolate" or k == "incinerate" then
            mods.cast_flat = mods.cast_flat - 0.1 * bane
        elseif k == "soul_fire" or k == "hellfire" then
            mods.cast_flat = mods.cast_flat - 0.4 * bane
        end
    end

    local cat = t.cataclysm or 0
    if cat > 0 and DESTRO_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - (CATACLYSM_COST[cat] or 0))
    end

    local iim = t.improved_immolate or 0
    if iim > 0 and k == "immolate" then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.10 * iim)
    end

    local ruin = t.ruin or 0
    if ruin > 0 and DESTRO_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.20 * ruin
    end

    local emb = t.emberstorm or 0
    if emb > 0 then
        local ep = EMBERSTORM_PCT[emb] or 0
        if EMBERSTORM_SPELLS[k] then
            mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + ep)
        end
        if k == "searing_pain" then
            mods.crit_add = mods.crit_add + ep
        end
    end

    local iconf = t.improved_conflagrate or 0
    if iconf > 0 and k == "conflagrate" then
        mods.crit_add = mods.crit_add + (IMP_CONFLAG_CRIT[iconf] or 0)
    end

    -- Persistent pre-combat Demonic Sacrifice / Soul Link / Master Demonologist auras
    local a = state.auras or {}
    if a.touch_of_shadow and SHADOW_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.15
    end
    if a.fiery_wrath and FIRE_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.15
    end
    if a.soul_link then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.05
    end
    local md = t.master_demonologist or 0
    if md > 0 then
        if a.md_imp and FIRE_SPELLS[k] then
            mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * md)
        end
        if a.md_succubus and SHADOW_SPELLS[k] then
            mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * md)
        end
    end
end

Warlock.omitted_notes = {
    damage = "Improved Shadow Bolt uptime, Nightfall, Backlash, Curse debuffs, Amplify Curse, Demonic Brand pet charges, Life Tap.",
}

function Warlock.GetTabNotes(tab_id, state)
    if tab_id ~= "damage" or not state then return nil end
    local a = state.auras or {}
    local md = (state.talents and state.talents.master_demonologist) or 0
    local out = {}
    if a.touch_of_shadow then
        out[#out + 1] = { text = "Burning Shadow (Demonic Sacrifice) active: +15% Shadow damage." }
    end
    if a.fiery_wrath then
        out[#out + 1] = { text = "Touch of Fire (Demonic Sacrifice) active: +15% Fire damage." }
    end
    if a.soul_link then
        out[#out + 1] = { text = "Soul Link active: +5% all damage." }
    end
    if md > 0 and a.md_imp then
        out[#out + 1] = { text = string.format("Master Demonologist (Imp): +%d%% Fire damage.", md * 2) }
    elseif md > 0 and a.md_succubus then
        out[#out + 1] = { text = string.format("Master Demonologist (Succubus): +%d%% Shadow damage.", md * 2) }
    end
    return out
end

Warlock.variants = {
    {
        id = "soul_siphon_3",
        tag = "3 DoTs",
        label = "Soul Siphon (3 Affliction DoTs)",
        description = "Drain Life, Drain Soul & Wrack with max 3 Affliction DoTs active.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.soul_siphon) or 0) <= 0 then
                return false
            end
            return SOUL_SIPHON_SPELLS[spell.key] == true
        end,
        apply = function(mods, _, state)
            local ss = (state.talents and state.talents.soul_siphon) or 0
            if ss > 0 then
                mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 3.0 * (SOUL_SIPHON_PCT[ss] or 0))
            end
        end,
    },
}
