-- WoW Forever (16001 / Camelot) Druid spell, talent, and proc-variant definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the cost/cast_time values here serve as clean fallbacks (e.g. if Clearcasting/NS is active).
-- When a Forever hotfix changes a coefficient or base value, edit only the affected spell/talent below.

local _, ns = ...
if ns.GetPlayerClass() ~= "DRUID" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Druid = {}
ns.ClassModules.DRUID = Druid

Druid.form_hint_by_tab = {
    rage = "bear",
    energy = "cat",
}

-- Forever C_Traits node IDs for combat/healing-relevant Druid talents.
Druid.talents = {
    -- Balance
    starlight_wrath           = 104923, -- -0.1s/pt cast on Wrath & Starfire; -10%/pt Wrath cost
    genesis                   = 104924, -- +2%/pt HoTs, DoTs, Bleeds, Hurricane
    moonglow                  = 104925, -- -8/17/25% Balance mana cost
    moon_and_stars            = 104931, -- +5/10% Moonfire crit & dmg
    natures_reach             = 104929, -- +2/4% phys & spell hit (spell hit already in GetSpellHitModifier)
    improved_entangling_roots = 104926, -- +25/50/75% Entangling Roots dmg
    natures_splendor          = 104928, -- +3s Moonfire/Rejuv, +6s Regrowth, +2s Insect Swarm
    vengeance                 = 104932, -- +20%/pt Balance crit damage bonus (1.5x -> 2.0x at 5/5)
    natures_grace             = 104934, -- Proc variant: +10% cast haste for 3s
    eclipse                   = 104935, -- +7/13/20% Wrath crit; proc variant: -0.17/0.33/0.50s Starfire cast

    -- Feral
    ferocity                  = 104938, -- -1/pt cost on Maul, Swipe, Primal Bite, Claw, Rake
    feral_instinct            = 104940, -- +10/20/30% Swipe dmg
    brutal_impact             = 104941, -- +0.5/1.0s Pounce duration
    shredding_attacks         = 104945, -- -6/12/18 energy Shred, -1/2/3 rage Lacerate
    savage_fury               = 104948, -- +5/10% Shred, Rake, Maul, Claw, Swipe
    natural_instinct          = 104950, -- +10/20% Feral crit damage bonus (2.0x -> 2.2x at 2/2)
    rend_and_tear             = 104953, -- +3%/pt bleed ticks; proc variant: +3%/pt phys direct vs bleeding target

    -- Restoration
    naturalist                = 104922, -- -0.1s/pt HT & Wild Growth cast; +2%/pt all damage
    gift_of_nature            = 104916, -- +2%/pt healing (HT, Regrowth, Rejuv, Wild Growth, Tranquility)
    bloom                     = 104918, -- Passive: Rejuv & Regrowth end with 100% Spirit heal (can crit)
    tranquil_spirit           = 104915, -- -2%/pt HT & Tranquility mana cost
    improved_rejuvenation     = 104914, -- +5/10/15% Rejuvenation healing
    improved_regrowth         = 104913, -- +10%/pt Regrowth crit chance
}

-- Compact helpers so each rank is a single scannable line.
local function direct_spell_ranks(school, is_heal, rows)
    local out = {}
    for _, r in ipairs(rows) do
        -- { rank, id, lvl_req, lvl_max, cast_time, cost, min, max, coef, per_lvl }
        out[#out + 1] = {
            rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
            cast_time = r[5], cost = r[6],
            components = {
                {
                    kind = "direct", school = school, is_heal = is_heal,
                    min = r[7], max = r[8], coef = r[9], per_lvl = r[10] or 0,
                },
            },
        }
    end
    return out
end

local function periodic_spell_ranks(school, is_heal, tick_time, max_target, rows)
    local out = {}
    for _, r in ipairs(rows) do
        -- { rank, id, lvl_req, lvl_max, cast_time, cost, tick_min, coef, dur, per_lvl }
        out[#out + 1] = {
            rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
            cast_time = r[5], cost = r[6],
            components = {
                {
                    kind = "periodic", school = school, is_heal = is_heal,
                    min = r[7], max = r[7], coef = r[8], per_lvl = r[10] or 0,
                    tick_time = tick_time, dur = r[9],
                    max_target = max_target or 1,
                },
            },
        }
    end
    return out
end

local function weapon_pct_ranks(wpn_pct, no_active_defense, rows)
    local out = {}
    for _, r in ipairs(rows) do
        -- { rank, id, lvl_req, cost, flat }
        out[#out + 1] = {
            rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
            cast_time = 0, cost = r[4],
            components = {
                {
                    kind = "direct", school = SCHOOL.PHYSICAL,
                    weapon_pct = wpn_pct, flat = r[5],
                    no_active_defense = no_active_defense or false,
                },
            },
        }
    end
    return out
end

-- All 22 obtainable evaluable Forever Druid spells across Healing, Damage, Rage, and Energy.
Druid.spells = {
    -----------------------------------------------------------------------
    -- HEALING (Mana)
    -----------------------------------------------------------------------
    {
        key = "healing_touch",
        base_id = 5185,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_spell_ranks(SCHOOL.NATURE, true, {
            {  1,  5185,  1,  5, 1.5,  25,   37,   51, 0.429, 0.8 },
            {  2,  5186,  8, 13, 2.0,  55,   88,  112, 0.571, 1.3 },
            {  3,  5187, 14, 19, 2.5, 110,  179,  223, 0.714, 1.9 },
            {  4,  5188, 20, 25, 3.0, 190,  325,  399, 0.857, 2.7 },
            {  5,  5189, 26, 31, 3.5, 280,  493,  599, 1.000, 3.5 },
            {  6,  6778, 32, 37, 3.5, 350,  641,  773, 1.000, 4.0 },
            {  7,  8903, 38, 43, 3.5, 425,  818,  978, 1.000, 4.5 },
            {  8,  9758, 44, 49, 3.5, 520, 1071, 1275, 1.000, 5.2 },
            {  9,  9888, 50, 55, 3.5, 630, 1388, 1644, 1.000, 5.9 },
            { 10,  9889, 56, 61, 3.5, 755, 1762, 2078, 1.000, 6.6 },
            { 11, 25297, 60, 65, 3.5, 840, 2139, 2525, 1.000, 7.3 },
        }),
    },
    {
        key = "regrowth",
        base_id = 8936,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dmin, dmax, dper_lvl, ptick }
                { 1, 8936, 12, 17,  70,  80,   94, 1.8,  13 },
                { 2, 8938, 18, 23, 125, 153,  175, 2.5,  22 },
                { 3, 8939, 24, 29, 170, 219,  251, 3.1,  32 },
                { 4, 8940, 30, 35, 210, 292,  330, 3.6,  42 },
                { 5, 8941, 36, 41, 250, 370,  418, 4.1,  52 },
                { 6, 9750, 42, 47, 305, 474,  534, 4.7,  68 },
                { 7, 9856, 48, 53, 370, 608,  682, 5.3,  88 },
                { 8, 9857, 54, 59, 445, 771,  863, 6.0, 113 },
                { 9, 9858, 60, 65, 525, 965, 1077, 6.8, 142 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 2.0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.NATURE, is_heal = true, min = r[6], max = r[7], coef = 0.286, per_lvl = r[8] },
                        { kind = "periodic", school = SCHOOL.NATURE, is_heal = true, min = r[9], max = r[9], coef = 0.071, tick_time = 3.0, dur = 21.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "rejuvenation",
        base_id = 774,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = periodic_spell_ranks(SCHOOL.NATURE, true, 3.0, 1, {
            {  1,   774,  4,  9, 0,  25,   8, 0.200, 12 },
            {  2,  1058, 10, 15, 0,  40,  12, 0.200, 12 },
            {  3,  1430, 16, 21, 0,  75,  23, 0.200, 12 },
            {  4,  2090, 22, 27, 0, 105,  32, 0.200, 12 },
            {  5,  2091, 28, 33, 0, 135,  42, 0.200, 12 },
            {  6,  3627, 34, 39, 0, 160,  51, 0.200, 12 },
            {  7,  8910, 40, 45, 0, 195,  71, 0.200, 12 },
            {  8,  9839, 46, 51, 0, 235,  94, 0.200, 12 },
            {  9,  9840, 52, 57, 0, 280, 124, 0.200, 12 },
            { 10,  9841, 58, 63, 0, 335, 161, 0.200, 12 },
            { 11, 25299, 60, 65, 0, 360, 194, 0.200, 12 },
        }),
    },
    {
        key = "tranquility",
        base_id = 740,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_channel = true,
        channel_dur = 10.0,
        is_cd = true,
        gcd = 1.5,
        ranks = periodic_spell_ranks(SCHOOL.NATURE, true, 2.0, 5, {
            { 1,  740, 30, 36, 0, 375,  87, 0.067, 10, 0.6 },
            { 2, 8918, 40, 46, 0, 505, 129, 0.067, 10, 0.7 },
            { 3, 9862, 50, 56, 0, 695, 196, 0.067, 10, 0.9 },
            { 4, 9863, 60, 66, 0, 925, 285, 0.067, 10, 1.0 },
        }),
    },
    {
        key = "wild_growth",
        base_id = 408120,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = periodic_spell_ranks(SCHOOL.NATURE, true, 1.0, 5, {
            { 1,  408120, 40, 48, 3.0,  550, 40, 0.066, 7, 1.0 },
            { 2, 1238214, 50, 58, 3.0,  755, 60, 0.066, 7, 1.3 },
            { 3, 1238215, 60, 68, 3.0, 1050, 97, 0.066, 7, 1.6 },
        }),
    },

    -----------------------------------------------------------------------
    -- DAMAGE (Mana / Balance)
    -----------------------------------------------------------------------
    {
        key = "wrath",
        base_id = 5176,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_spell_ranks(SCHOOL.NATURE, false, {
            { 1, 5176,  1,  5, 1.5,  10, 14, 16, 0.429, 0.2 },
            { 2, 5177,  6, 12, 1.7,  20, 19, 23, 0.486, 0.3 },
            { 3, 5178, 14, 20, 2.0,  40, 28, 33, 0.571, 0.5 },
            { 4, 5179, 22, 28, 2.0,  50, 34, 40, 0.571, 0.6 },
            { 5, 5180, 30, 36, 2.0,  70, 42, 48, 0.571, 0.7 },
            { 6, 6780, 38, 44, 2.0,  80, 51, 57, 0.571, 0.9 },
            { 7, 8905, 46, 52, 2.0, 100, 64, 72, 0.571, 0.9 },
            { 8, 9912, 54, 60, 2.0, 120, 86, 96, 0.571, 1.0 },
        }),
    },
    {
        key = "starfire",
        base_id = 2912,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_spell_ranks(SCHOOL.ARCANE, false, {
            { 1,  2912, 20, 25, 3.5,  95, 102, 124, 1.000, 1.8 },
            { 2,  8949, 26, 32, 3.5, 135, 139, 169, 1.000, 2.1 },
            { 3,  8950, 34, 40, 3.5, 180, 183, 219, 1.000, 2.2 },
            { 4,  8951, 42, 48, 3.5, 230, 253, 301, 1.000, 2.5 },
            { 5,  9875, 50, 56, 3.5, 275, 341, 403, 1.000, 3.0 },
            { 6,  9876, 58, 64, 3.5, 315, 432, 510, 1.000, 3.2 },
            { 7, 25298, 60, 66, 3.5, 340, 490, 576, 1.000, 3.4 },
        }),
    },
    {
        key = "moonfire",
        base_id = 8921,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dmin, dmax, dper_lvl, ptick, pdur }
                {  1, 8921,  4,  9,  25,   7,   9, 0.5,  4,  9 },
                {  2, 8924, 10, 15,  50,  11,  15, 0.8,  6, 12 },
                {  3, 8925, 16, 21,  75,  20,  24, 1.0,  9, 12 },
                {  4, 8926, 22, 27, 105,  29,  35, 1.5, 13, 12 },
                {  5, 8927, 28, 33, 150,  43,  51, 1.5, 19, 12 },
                {  6, 8928, 34, 39, 190,  54,  64, 1.6, 23, 12 },
                {  7, 8929, 40, 45, 235,  67,  79, 1.7, 31, 12 },
                {  8, 9833, 46, 51, 280,  83,  99, 2.7, 39, 12 },
                {  9, 9834, 52, 57, 325, 102, 120, 2.1, 49, 12 },
                { 10, 9835, 58, 63, 375, 124, 146, 2.3, 60, 12 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.ARCANE, min = r[6], max = r[7], coef = 0.150, per_lvl = r[8] },
                        { kind = "periodic", school = SCHOOL.ARCANE, min = r[9], max = r[9], coef = 0.130, tick_time = 3.0, dur = r[10] },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "insect_swarm",
        base_id = 5570,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = periodic_spell_ranks(SCHOOL.NATURE, false, 2.0, 1, {
            { 1,  5570, 20, 60, 0,  45,  8, 0.158, 12 },
            { 2, 24974, 30, 60, 0,  85, 15, 0.158, 12 },
            { 3, 24975, 40, 60, 0, 100, 20, 0.158, 12 },
            { 4, 24976, 50, 60, 0, 140, 25, 0.158, 12 },
            { 5, 24977, 60, 60, 0, 160, 31, 0.158, 12 },
        }),
    },
    {
        key = "hurricane",
        base_id = 16914,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 10.0,
        gcd = 1.5,
        ranks = periodic_spell_ranks(SCHOOL.NATURE, false, 1.0, math.huge, {
            { 1, 16914, 40, 46, 0,  880,  68, 0.030, 10, 0.2 },
            { 2, 17401, 50, 56, 0, 1180,  98, 0.030, 10, 0.2 },
            { 3, 17402, 60, 66, 0, 1495, 132, 0.030, 10, 0.3 },
        }),
    },
    {
        key = "entangling_roots",
        base_id = 339,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = periodic_spell_ranks(SCHOOL.NATURE, false, 3.0, 1, {
            { 1,  339,  8, 60, 1.5,  50,  5, 0.060, 12 },
            { 2, 1062, 18, 60, 1.5,  65,  9, 0.060, 15 },
            { 3, 5195, 28, 60, 1.5,  80, 12, 0.060, 18 },
            { 4, 5196, 38, 60, 1.5,  95, 16, 0.060, 21 },
            { 5, 9852, 48, 60, 1.5, 110, 21, 0.060, 24 },
            { 6, 9853, 58, 60, 1.5, 125, 26, 0.060, 27 },
        }),
    },

    -----------------------------------------------------------------------
    -- RAGE (Bear)
    -----------------------------------------------------------------------
    {
        key = "maul",
        base_id = 6807,
        tab = "rage",
        power_type = POWER.RAGE,
        is_on_next_attack = true,
        gcd = 0,
        ranks = weapon_pct_ranks(1.0, false, {
            { 1, 6807, 10, 15,  18 },
            { 2, 6808, 18, 15,  27 },
            { 3, 6809, 26, 15,  37 },
            { 4, 8972, 34, 15,  49 },
            { 5, 9745, 42, 15,  71 },
            { 6, 9880, 50, 15, 101 },
            { 7, 9881, 58, 15, 128 },
        }),
    },
    {
        key = "swipe",
        base_id = 779,
        tab = "rage",
        power_type = POWER.RAGE,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1,  779, 16, 20, 18 },
                { 2,  780, 24, 20, 25 },
                { 3,  769, 34, 20, 36 },
                { 4, 9754, 44, 20, 60 },
                { 5, 9908, 54, 20, 83 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], max_target = 3 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "primal_bite",
        base_id = 407995,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_pct_ranks(1.0, false, {
            { 1,  407995, 40, 20, 42 },
            { 2, 1238069, 50, 20, 62 },
            { 3, 1238070, 60, 20, 77 },
        }),
    },
    {
        key = "lacerate",
        base_id = 1328617,
        tab = "rage",
        power_type = POWER.RAGE,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1, 1328617, 25, 15, 20,  4 },
                { 2, 1328616, 34, 15, 20,  6 },
                { 3,  414644, 42, 15, 20, 10 },
                { 4, 1235826, 50, 15, 20, 12 },
                { 5, 1235827, 58, 15, 20, 15 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on live 1.60.1 dungeon log (Konsul): direct hit deals 20% Bear paw weapon dmg per
                        -- resulting stack (20%..100% across 1..5 stacks), mitigated by armor; bleed has 0 AP scaling.
                        { kind = "direct",   school = SCHOOL.PHYSICAL, weapon_pct = 0.20, flat = 0, normalized = false },
                        { kind = "periodic", school = SCHOOL.PHYSICAL, min = r[6], max = r[6], tick_time = 3.0, dur = 15.0, is_bleed = true, ignores_armor = true },
                    },
                }
            end
            return out
        end)(),
    },

    -----------------------------------------------------------------------
    -- ENERGY (Cat)
    -----------------------------------------------------------------------
    {
        key = "claw",
        base_id = 1082,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = weapon_pct_ranks(1.4, false, {
            { 1, 1082, 20, 45,  27 },
            { 2, 3029, 28, 45,  39 },
            { 3, 5201, 38, 45,  57 },
            { 4, 9849, 48, 45,  88 },
            { 5, 9850, 58, 45, 115 },
        }),
    },
    {
        key = "shred",
        base_id = 5221,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = weapon_pct_ranks(2.0, false, {
            { 1, 5221, 20, 60, 22 },
            { 2, 6800, 30, 60, 32 },
            { 3, 8992, 38, 60, 44 },
            { 4, 9829, 46, 60, 64 },
            { 5, 9830, 54, 60, 80 },
        }),
    },
    {
        key = "ravage",
        base_id = 6785,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = weapon_pct_ranks(4.35, true, {
            { 1, 6785, 32, 60, 42 },
            { 2, 6787, 42, 60, 62 },
            { 3, 9866, 50, 60, 78 },
            { 4, 9867, 58, 60, 98 },
        }),
    },
    {
        key = "rake",
        base_id = 1822,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1, 1822, 24, 40, 27, 20 },
                { 2, 1823, 34, 40, 39, 26 },
                { 3, 1824, 44, 40, 56, 32 },
                { 4, 9904, 54, 40, 76, 42 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on 1.60.1 combat log: Rake direct ignores armor (bleed) and both
                        -- direct & periodic scale at ~0.065 * AP (3.2x higher than Vanilla's 0 / 0.02).
                        { kind = "direct",   school = SCHOOL.PHYSICAL, min = r[5], max = r[5], ap_coef = 0.065, is_bleed = true, ignores_armor = true },
                        { kind = "periodic", school = SCHOOL.PHYSICAL, min = r[6], max = r[6], ap_coef = 0.065, tick_time = 3.0, dur = 9.0, is_bleed = true, ignores_armor = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "pounce",
        base_id = 9005,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1, 9005, 36, 50, 19 },
                { 2, 9823, 46, 50, 25 },
                { 3, 9827, 56, 50, 31 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "periodic", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], tick_time = 3.0, dur = 18.0, is_bleed = true, ignores_armor = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "rip",
        base_id = 1079,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_finisher = true,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, cost, base_tick, per_cp_tick }
                { 1, 1079, 20, 30,  4,  5.5 },
                { 2, 9492, 28, 30,  5,  9.0 },
                { 3, 9493, 36, 30,  8, 10.5 },
                { 4, 9752, 44, 30, 10, 15.8 },
                { 5, 9894, 52, 30, 14, 22.5 },
                { 6, 9896, 60, 30, 19, 31.9 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on 1.60.1 combat logs across 1-CP (250 & 448 AP), 4-CP, and 5-CP:
                        -- AP coef caps at 4 CP (~0.0114/tick per CP -> ~0.0455/tick = ~27.3% total AP at 4-5 CP).
                        {
                            kind = "periodic", school = SCHOOL.PHYSICAL,
                            min = r[5], max = r[5], per_cp = r[6],
                            coef_by_cp = { 0.0114, 0.0228, 0.0341, 0.0455, 0.0455 },
                            tick_time = 2.0, dur = 12.0, is_bleed = true, ignores_armor = true,
                        },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "ferocious_bite",
        base_id = 1328618,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_finisher = true,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, cost, min, max, per_cp }
                { 1, 1328618, 24, 35, 11,  23,  30 },
                { 2,   22568, 32, 35, 17,  37,  45 },
                { 3,   22827, 40, 35, 25,  55,  74 },
                { 4,   22828, 48, 35, 37,  87, 115 },
                { 5,   22829, 56, 35, 56, 118, 160 },
                { 6,   31018, 60, 35, 65, 139, 181 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on live 1.60.1 WCL (h8fJLMNpF67Py9ax, Owl Bee): 0.03 * CP * AP scaling, mitigated by physical armor.
                        {
                            kind = "direct", school = SCHOOL.PHYSICAL,
                            min = r[5], max = r[6], per_cp = r[7], per_cp_ap_coef = 0.03,
                        },
                    },
                }
            end
            return out
        end)(),
    },
}

-- Talent lookup tables matching WoW Forever curves
local MOONGLOW_COST       = { 0.08, 0.17, 0.25 }
local ECLIPSE_WRATH_CRIT  = { 0.07, 0.13, 0.20 }
local ECLIPSE_CAST_FLAT   = { -0.17, -0.33, -0.50 }
local REND_AND_TEAR_PCT   = { 0.03, 0.06, 0.09, 0.12, 0.15 }

local BALANCE_SPELLS = {
    wrath = true, starfire = true, moonfire = true,
    insect_swarm = true, hurricane = true, entangling_roots = true,
}

local GENESIS_PERIODIC = {
    entangling_roots = true, tranquility = true, moonfire = true, rake = true,
    lacerate = true, insect_swarm = true, wild_growth = true, rejuvenation = true,
    pounce = true, rip = true, regrowth = true, hurricane = true,
}

local FERAL_SPELLS = {
    maul = true, swipe = true, primal_bite = true, lacerate = true,
    claw = true, shred = true, ravage = true, rake = true,
    pounce = true, rip = true, ferocious_bite = true,
}

local SAVAGE_FURY_DIRECT = {
    shred = true, rake = true, maul = true, claw = true, swipe = true,
}

local GIFT_DIRECT = {
    healing_touch = true, regrowth = true,
}

-- Verified against 1.60.1 combat log & spell 17104 aura mask:
-- Gift of Nature does NOT apply to Tranquility's periodic ticks (only Genesis does).
local GIFT_PERIODIC = {
    regrowth = true, rejuvenation = true, wild_growth = true,
}

-- Applies passive talents and persistent pre-combat form bonuses to a spell evaluation.
-- Distinct talent modifiers stack multiplicatively on WoW Forever (verified on 1.60.1 logs).
function Druid.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Balance talents
    local sw = t.starlight_wrath or 0
    if sw > 0 then
        if k == "wrath" or k == "starfire" then
            mods.cast_flat = mods.cast_flat - 0.1 * sw
        end
        if k == "wrath" then
            mods.cost_mul = mods.cost_mul * (1.0 - 0.10 * sw)
        end
    end

    local gen = t.genesis or 0
    if gen > 0 and GENESIS_PERIODIC[k] then
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.02 * gen)
    end

    local mg = t.moonglow or 0
    if mg > 0 and BALANCE_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - (MOONGLOW_COST[mg] or 0))
    end

    local mas = t.moon_and_stars or 0
    if mas > 0 and k == "moonfire" then
        mods.crit_add = mods.crit_add + 0.05 * mas
        mods.direct_mul = mods.direct_mul * (1.0 + 0.05 * mas)
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.05 * mas)
    end

    local nr = t.natures_reach or 0
    if nr > 0 then
        -- Spell hit from Nature's Reach is already included in GetSpellHitModifier(); phys hit is not.
        mods.phys_hit_add = mods.phys_hit_add + 0.02 * nr
    end

    local ier = t.improved_entangling_roots or 0
    if ier > 0 and k == "entangling_roots" then
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.25 * ier)
    end

    if (t.natures_splendor or 0) > 0 then
        if k == "moonfire" or k == "rejuvenation" then
            mods.extra_dur = mods.extra_dur + 3.0
        elseif k == "regrowth" then
            mods.extra_dur = mods.extra_dur + 6.0
        elseif k == "insect_swarm" then
            mods.extra_dur = mods.extra_dur + 2.0
        end
    end

    local veng = t.vengeance or 0
    if veng > 0 and BALANCE_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.20 * veng
    end

    local ecl = t.eclipse or 0
    if ecl > 0 and k == "wrath" then
        mods.crit_add = mods.crit_add + (ECLIPSE_WRATH_CRIT[ecl] or 0)
    end

    -- Feral talents
    local fero = t.ferocity or 0
    if fero > 0 and (k == "maul" or k == "swipe" or k == "primal_bite" or k == "claw" or k == "rake") then
        mods.cost_flat = mods.cost_flat - fero
    end

    local fi = t.feral_instinct or 0
    if fi > 0 and k == "swipe" then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.10 * fi)
    end

    local sa = t.shredding_attacks or 0
    if sa > 0 then
        if k == "shred" then
            mods.cost_flat = mods.cost_flat - 6 * sa
        elseif k == "lacerate" then
            mods.cost_flat = mods.cost_flat - sa
        end
    end

    local sf = t.savage_fury or 0
    if sf > 0 then
        if SAVAGE_FURY_DIRECT[k] then
            mods.direct_mul = mods.direct_mul * (1.0 + 0.05 * sf)
        end
        if k == "rake" then
            mods.periodic_mul = mods.periodic_mul * (1.0 + 0.05 * sf)
        end
    end

    local ni = t.natural_instinct or 0
    if ni > 0 and FERAL_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.10 * ni
    end

    local rt = t.rend_and_tear or 0
    if rt > 0 and FERAL_SPELLS[k] then
        -- Periodic bleeds of the ability itself always receive Rend and Tear;
        -- direct physical hits receive it via the explicit [Bleed] proc variant.
        local rt_mul = 1.0 + (REND_AND_TEAR_PCT[rt] or 0)
        mods.periodic_mul = mods.periodic_mul * rt_mul
    end

    -- Restoration talents
    local nat = t.naturalist or 0
    if nat > 0 then
        if k == "healing_touch" or k == "wild_growth" then
            mods.cast_flat = mods.cast_flat - 0.1 * nat
        end
        if not spell.is_heal then
            mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * nat)
        end
    end

    local gon = t.gift_of_nature or 0
    if gon > 0 then
        if GIFT_DIRECT[k] then
            mods.direct_mul = mods.direct_mul * (1.0 + 0.02 * gon)
        end
        if GIFT_PERIODIC[k] then
            mods.periodic_mul = mods.periodic_mul * (1.0 + 0.02 * gon)
        end
    end

    local ts = t.tranquil_spirit or 0
    if ts > 0 and (k == "healing_touch" or k == "tranquility") then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.02 * ts)
    end

    local irej = t.improved_rejuvenation or 0
    if irej > 0 and k == "rejuvenation" then
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.05 * irej)
    end

    local ireg = t.improved_regrowth or 0
    if ireg > 0 and k == "regrowth" then
        mods.crit_add = mods.crit_add + 0.10 * ireg
    end

    -- Bloom passive (spell 1328622): flat 100% Spirit final heal (can crit) on Rejuvenation & Regrowth.
    -- Verified on 1.60.1 combat log: unaffected by downranking and unaffected by Gift of Nature / Genesis.
    if (t.bloom or 0) > 0 and (k == "rejuvenation" or k == "regrowth") and (state.spirit or 0) > 0 then
        mods.extra_components = mods.extra_components or {}
        mods.extra_components[#mods.extra_components + 1] = {
            kind = "direct",
            school = SCHOOL.NATURE,
            is_heal = true,
            can_crit = true,
            ignores_mods = true,
            flat_fn = function(st) return st.spirit or 0 end,
        }
    end

    -- Persistent pre-combat forms / stances
    if state.in_moonkin and BALANCE_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.10
    end
    if state.has_tigers_fury and FERAL_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.15
    end
end

-- Concise per-tab list of intentionally omitted procs/mechanics for the "i" transparency tooltip.
Druid.omitted_notes = {
    heal   = "Omen of Clarity / Clearcasting, Nature's Swiftness, Swiftmend.",
    damage = "Omen of Clarity / Clearcasting.",
    rage   = "Omen of Clarity, Blood Frenzy rage refund, white-swing rage.",
    energy = "Omen of Clarity, Blood Frenzy, Ferocious Bite excess energy.",
}

function Druid.GetTabNotes(tab_id, state)
    local out = {}
    if tab_id == "heal" then
        out[#out + 1] = { text = "Tranquility ticks receive Genesis only (not Gift of Nature)." }
        if state and state.talents and (state.talents.bloom or 0) > 0 then
            out[#out + 1] = { text = "Bloom: flat 100% Spirit (can crit; ignores downranking & talent multipliers)." }
        end
    elseif tab_id == "rage" then
        out[#out + 1] = { text = "Maul uses Bear swing speed (2.5s) and full hit damage (not net over auto-attack)." }
        out[#out + 1] = { text = "Lacerate shown at 1 stack (20% Bear paw + 1x bleed; ramps to 100% paw & 5x bleed at 5 stacks)." }
        if state and not state.in_bear then
            out[#out + 1] = { text = "Unshifted: Bear AP & paw damage estimated from equipped weapon.", r = 1.0, g = 0.80, b = 0.45 }
        end
    elseif tab_id == "energy" then
        if state and not state.in_cat then
            out[#out + 1] = { text = "Unshifted: Cat AP & paw damage estimated from equipped weapon.", r = 1.0, g = 0.80, b = 0.45 }
        end
    end
    return out
end

-- High-signal, rank-flipping proc/condition variants (only shown when talented).
-- Universal/degenerate procs (like Clearcasting) are intentionally excluded.
Druid.variants = {
    {
        id = "ng",
        tag = "NG",
        label = "Nature's Grace",
        description = "+10% spell haste (reduces cast time & GCD) from Nature's Grace proc.",
        applies_to = function(spell, state)
            if (state.talents.natures_grace or 0) <= 0 then
                return false
            end
            return spell.power_type == POWER.MANA and not spell.is_channel
        end,
        apply = function(mods)
            mods.cast_haste_extra = mods.cast_haste_extra * 1.10
        end,
    },
    {
        id = "eclipse",
        tag = "Eclipse",
        label = "Eclipse (Starfire Cast Reduction)",
        description = "-0.17/0.33/0.50s Starfire cast time while holding an Eclipse charge.",
        applies_to = function(spell, state)
            if (state.talents.eclipse or 0) <= 0 then
                return false
            end
            return spell.key == "starfire"
        end,
        apply = function(mods, _, state)
            local ecl = (state.talents and state.talents.eclipse) or 0
            if ecl > 0 then
                mods.variant_cast_flat = mods.variant_cast_flat + (ECLIPSE_CAST_FLAT[ecl] or 0)
            end
        end,
    },
    {
        id = "bleed",
        tag = "Bleed",
        label = "Rend and Tear (Bleeding Target)",
        description = "Direct physical damage bonus against a bleeding target.",
        applies_to = function(spell, state)
            if (state.talents.rend_and_tear or 0) <= 0 then
                return false
            end
            -- Applies to Feral abilities that have a direct physical hit
            local k = spell.key
            return k == "maul" or k == "swipe" or k == "primal_bite" or k == "lacerate"
                or k == "claw" or k == "shred" or k == "ravage" or k == "rake"
                or k == "ferocious_bite"
        end,
        apply = function(mods, _, state)
            local pts = state.talents.rend_and_tear or 0
            local bonus = REND_AND_TEAR_PCT[pts] or 0
            mods.direct_mul = mods.direct_mul * (1.0 + bonus)
        end,
    },
}
