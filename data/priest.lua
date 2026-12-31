-- WoW Forever (16001 / Camelot) Priest spell, talent, and proc-variant definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Shadow Priest tooltips (Mind Blast R1-R9, Mind Flay R1-R6, SW:Pain, SW:Death,
-- Devouring Plague, Starshards, Power Word: Shield, Shadowform) verified against live 1.60.1 logs.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks (e.g. if Inner Focus is held).

local _, ns = ...
if ns.GetPlayerClass() ~= "PRIEST" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Priest = {}
ns.ClassModules.PRIEST = Priest

-- Persistent pre-combat Priest auras checked out of combat only.
Priest.auras = {
    shadowform = 15473, -- +10% Shadow dmg, -50% Shadow mana cost, +100% Shadow crit bonus
}

-- Forever C_Traits node IDs for combat/healing-relevant Priest talents.
Priest.talents = {
    -- Discipline
    power_in_light      = 110853, -- Proc variant: +2/4/6/8/10% Smite & Penance dmg when HF/SW:P active
    twin_disciplines    = 105849, -- +1/2/3/4/5% direct instants & periodic DoTs/HoTs/channels
    holy_precision      = 110852, -- +6/12/18% Holy spell hit (ability-scoped, not in GetSpellHitModifier)
    mental_agility      = 105842, -- -3/7/10% mana cost on instant spells
    improved_pws        = 105846, -- +7/14/20% Power Word: Shield base absorb
    soul_warding        = 105839, -- -60% Power Word: Shield mana cost
    renewed_hope        = 105835, -- Proc variant: +2/4/6/8/10% heal crit on targets with Weakened Soul
    divine_aegis        = 105840, -- +5/10/15% of crit direct heals (& Penance ticks) as absorb shield

    -- Holy
    improved_renew      = 105866, -- +5/10/15% Renew periodic healing
    holy_specialization = 110855, -- +1/2/3/4/5% crit on Holy spells
    divine_fury         = 105863, -- -0.1s/pt cast on Holy Fire, Heal, Smite, Greater Heal
    improved_healing    = 105858, -- -5/10/15% mana cost on Lesser Heal, Heal, Greater Heal, Penance, PoM
    searing_light       = 105857, -- +2/5% Holy damage
    spiritual_healing   = 105852, -- +3/7/10% healing (excl. Penance/Holy Nova per DBC mask)

    -- Shadow
    shadow_focus        = 110851, -- +1/2/3/4/5% Shadow spell hit (ability-scoped, not in GetSpellHitModifier)
    improved_swp        = 105830, -- +3/6s Shadow Word: Pain duration
    improved_mind_flay  = 105825, -- +18/35% per-tick geometric damage growth on Mind Flay
    devouring_contagion = 105819, -- -25/50% Devouring Plague mana cost
    early_demise        = 110854, -- Proc variant: +15/30% SW:Death crit below 20% target HP
    darkness            = 105818, -- +2/4/6/8/10% Shadow damage
}

local direct_ranks   = ns.MakeDirectRanks
local periodic_ranks = ns.MakePeriodicRanks

-- All obtainable evaluable Forever Priest spells across Healing and Damage.
Priest.spells = {
    -----------------------------------------------------------------------
    -- HEALING (Mana)
    -----------------------------------------------------------------------
    {
        key = "lesser_heal",
        base_id = 2050,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 2050,  1,  3, 1.5, 30,  46,  56, 0.429, 0.3 },
            { 2, 2052,  4,  9, 2.0, 45,  86, 102, 0.571, 0.7 },
            { 3, 2053, 10, 15, 2.5, 75, 151, 175, 0.714, 1.2 },
        }),
    },
    {
        key = "heal",
        base_id = 2054,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 2054, 16, 21, 3.0, 155, 250, 290, 0.857, 2.0 },
            { 2, 2055, 22, 27, 3.0, 205, 350, 400, 0.857, 2.9 },
            { 3, 6063, 28, 33, 3.0, 255, 490, 556, 0.857, 4.0 },
            { 4, 6064, 34, 39, 3.0, 305, 611, 691, 0.857, 4.5 },
        }),
    },
    {
        key = "greater_heal",
        base_id = 2060,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1,  2060, 40, 45, 3.0, 370,  794,  894, 0.857, 5.1 },
            { 2, 10963, 46, 51, 3.0, 455, 1036, 1162, 0.857, 5.8 },
            { 3, 10964, 52, 57, 3.0, 545, 1324, 1482, 0.857, 6.6 },
            { 4, 10965, 58, 63, 3.0, 655, 1685, 1879, 0.857, 7.5 },
            { 5, 25314, 60, 65, 3.0, 710, 1853, 2067, 0.857, 8.1 },
        }),
    },
    {
        key = "flash_heal",
        base_id = 2061,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1,  2061, 20, 25, 1.5, 125, 174, 214, 0.429, 1.9 },
            { 2,  9472, 26, 31, 1.5, 155, 225, 273, 0.429, 2.2 },
            { 3,  9473, 32, 37, 1.5, 185, 283, 341, 0.429, 2.5 },
            { 4,  9474, 38, 43, 1.5, 215, 349, 417, 0.429, 2.8 },
            { 5, 10915, 44, 49, 1.5, 265, 463, 551, 0.429, 3.3 },
            { 6, 10916, 50, 55, 1.5, 315, 589, 699, 0.429, 3.7 },
            { 7, 10917, 56, 61, 1.5, 380, 757, 893, 0.429, 4.2 },
        }),
    },
    {
        key = "renew",
        base_id = 139,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.HOLY, true, 3.0, 1, {
            {  1,   139,  8, 13, 0,  30,   9, 0.200, 15 },
            {  2,  6074, 14, 19, 0,  65,  15, 0.200, 15 },
            {  3,  6075, 20, 25, 0, 105,  25, 0.200, 15 },
            {  4,  6076, 26, 31, 0, 140,  32, 0.200, 15 },
            {  5,  6077, 32, 37, 0, 170,  41, 0.200, 15 },
            {  6,  6078, 38, 43, 0, 205,  54, 0.200, 15 },
            {  7, 10927, 44, 49, 0, 250,  74, 0.200, 15 },
            {  8, 10928, 50, 55, 0, 305, 102, 0.200, 15 },
            {  9, 10929, 56, 61, 0, 365, 134, 0.200, 15 },
            { 10, 25315, 60, 65, 0, 410, 166, 0.200, 15 },
        }, { triggers_on_crit_bonus = false }),
    },
    {
        key = "prayer_of_healing",
        base_id = 596,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1,   596, 30, 39, 3.0,  410, 172, 184, 0.286, 0.8 },
            { 2,   996, 40, 49, 3.0,  560, 257, 273, 0.286, 1.0 },
            { 3, 10960, 50, 59, 3.0,  770, 390, 412, 0.286, 1.3 },
            { 4, 10961, 60, 69, 3.0, 1030, 567, 599, 0.286, 1.5 },
            { 5, 25316, 60, 69, 3.0, 1070, 631, 667, 0.286, 1.6 },
        }, { max_target = 5 }),
    },
    {
        key = "prayer_of_mending",
        base_id = 401859,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1,  401859, 40, 60, 0, 210, 172, 172, 0.429, 0 },
            { 2, 1240826, 50, 60, 0, 305, 298, 298, 0.429, 0 },
            { 3, 1240827, 60, 60, 0, 390, 413, 413, 0.429, 0 },
        }, { max_target = 5 }),
    },
    {
        key = "penance_heal",
        base_id = 402174,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_channel = true,
        channel_dur = 2.0,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, tick_val, per_lvl }
                { 1,  402174, 30, 60, 150, 252, 0.87 },
                { 2, 1240720, 40, 60, 220, 400, 0.98 },
                { 3, 1240721, 50, 60, 270, 536, 1.27 },
                { 4, 1316995, 60, 60, 385, 850, 0.00 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        -- 1 immediate bolt + 2 channeled ticks over 2s (3 bolts total)
                        { kind = "direct",   school = SCHOOL.HOLY, is_heal = true, min = r[6], max = r[6], coef = 0.190, per_lvl = r[7] },
                        { kind = "periodic", school = SCHOOL.HOLY, is_heal = true, min = r[6], max = r[6], coef = 0.190, per_lvl = r[7], tick_time = 1.0, dur = 2.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "holy_nova_heal",
        base_id = 15237,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 15237, 20, 26, 0, 185,  47,  55, 0.107, 0.4 },
            { 2, 15430, 28, 34, 0, 290,  77,  87, 0.107, 0.5 },
            { 3, 15431, 36, 42, 0, 400, 108, 124, 0.107, 0.6 },
            { 4, 27799, 44, 50, 0, 520, 147, 171, 0.107, 0.7 },
            { 5, 27800, 52, 58, 0, 635, 221, 255, 0.107, 0.8 },
            { 6, 27801, 60, 66, 0, 750, 288, 334, 0.107, 0.9 },
        }, { max_target = 5 }),
    },
    {
        key = "power_word_shield",
        base_id = 17,
        tab = "heal",
        power_type = POWER.MANA,
        is_absorb = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            {  1,    17,  6, 11, 0,  45,  57,  57, 0.100, 1.0 },
            {  2,   592, 12, 17, 0,  80, 112, 112, 0.100, 1.6 },
            {  3,   600, 18, 23, 0, 130, 200, 200, 0.100, 2.1 },
            {  4,  3747, 24, 29, 0, 175, 294, 294, 0.100, 2.6 },
            {  5,  6065, 30, 35, 0, 210, 378, 378, 0.100, 3.0 },
            {  6,  6066, 36, 41, 0, 250, 478, 478, 0.100, 3.4 },
            {  7, 10898, 42, 47, 0, 300, 564, 564, 0.100, 3.6 },
            {  8, 10899, 48, 53, 0, 355, 680, 680, 0.100, 3.9 },
            {  9, 10900, 54, 59, 0, 425, 801, 801, 0.100, 4.2 },
            { 10, 10901, 60, 65, 0, 500, 928, 928, 0.100, 4.3 },
        }, { is_absorb = true, uses_heal_power = true, can_crit = false }),
    },
    {
        key = "contingency_plan",
        base_id = 1277462,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, absorb, hot_tick }
                { 1, 1277462, 20, 30, 155,  25 },
                { 2, 1277634, 30, 40, 290,  40 },
                { 3, 1277638, 40, 50, 467,  56 },
                { 4, 1277639, 50, 60, 596, 102 },
                { 5, 1277640, 60, 70, 926, 134 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = 0,
                    components = {
                        { kind = "direct",   school = SCHOOL.HOLY, is_absorb = true, uses_heal_power = true, min = r[5], max = r[5], coef = 0, can_crit = false },
                        { kind = "periodic", school = SCHOOL.HOLY, is_heal = true, min = r[6], max = r[6], coef = 0.200, tick_time = 3.0, dur = 15.0, triggers_on_crit_bonus = false },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "desperate_prayer",
        base_id = 13908,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 13908, 10, 16, 0, 0,  131,  167, 0.429, 2.4 },
            { 2, 19236, 18, 24, 0, 0,  247,  305, 0.429, 3.4 },
            { 3, 19238, 26, 32, 0, 0,  414,  502, 0.429, 4.5 },
            { 4, 19240, 34, 40, 0, 0,  540,  650, 0.429, 5.3 },
            { 5, 19241, 42, 48, 0, 0,  781,  931, 0.429, 6.4 },
            { 6, 19242, 50, 56, 0, 0, 1046, 1240, 0.429, 7.4 },
            { 7, 19243, 58, 64, 0, 0, 1269, 1497, 0.429, 8.2 },
        }),
    },
    {
        key = "divine_grace",
        base_id = 1277370,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 1277370, 10, 16, 0, 0,  131,  167, 0.429, 2.4 },
            { 2, 1277371, 18, 24, 0, 0,  247,  305, 0.429, 3.4 },
            { 3, 1277372, 26, 32, 0, 0,  414,  502, 0.429, 4.5 },
            { 4, 1277374, 34, 40, 0, 0,  540,  650, 0.429, 5.3 },
            { 5, 1277376, 42, 48, 0, 0,  781,  931, 0.429, 6.4 },
            { 6, 1277377, 50, 56, 0, 0, 1046, 1240, 0.429, 7.4 },
            { 7, 1277378, 58, 64, 0, 0, 1269, 1497, 0.429, 8.2 },
        }),
    },

    -----------------------------------------------------------------------
    -- DAMAGE (Mana: Shadow & Smite/Holy)
    -----------------------------------------------------------------------
    {
        key = "mind_blast",
        base_id = 8092,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.SHADOW, false, {
            { 1,  8092, 10, 15, 1.5,  50,  37,  41, 0.429, 0.6 },
            { 2,  8102, 16, 21, 1.5,  80,  65,  71, 0.429, 0.9 },
            { 3,  8103, 22, 27, 1.5, 110,  98, 104, 0.429, 1.1 },
            { 4,  8104, 28, 33, 1.5, 150, 147, 155, 0.429, 1.4 },
            { 5,  8105, 34, 39, 1.5, 185, 190, 202, 0.429, 1.6 },
            { 6,  8106, 40, 45, 1.5, 225, 250, 266, 0.429, 1.9 },
            { 7, 10945, 46, 51, 1.5, 265, 315, 333, 0.429, 2.1 },
            { 8, 10946, 52, 57, 1.5, 310, 394, 416, 0.429, 2.4 },
            { 9, 10947, 58, 63, 1.5, 350, 472, 498, 0.429, 2.6 },
        }),
    },
    {
        key = "mind_flay",
        base_id = 15407,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 3.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 1.0, 1, {
            { 1, 15407, 20, 28, 0,  45,  21, 0.167, 3 },
            { 2, 17311, 28, 36, 0,  70,  34, 0.167, 3 },
            { 3, 17312, 36, 44, 0, 100,  51, 0.167, 3 },
            { 4, 17313, 44, 52, 0, 135,  75, 0.167, 3 },
            { 5, 17314, 52, 60, 0, 165,  98, 0.167, 3 },
            { 6, 18807, 60, 68, 0, 205, 130, 0.167, 3 },
        }),
    },
    {
        key = "shadow_word_pain",
        base_id = 589,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 3.0, 1, {
            { 1,   589,  4, 60, 0,  25,   5, 0.200, 18 },
            { 2,   594, 10, 60, 0,  50,  10, 0.200, 18 },
            { 3,   970, 18, 60, 0,  95,  18, 0.200, 18 },
            { 4,   992, 26, 60, 0, 155,  30, 0.200, 18 },
            { 5,  2767, 34, 60, 0, 230,  48, 0.200, 18 },
            { 6, 10892, 42, 60, 0, 305,  71, 0.200, 18 },
            { 7, 10893, 50, 60, 0, 385,  97, 0.200, 18 },
            { 8, 10894, 58, 60, 0, 470, 127, 0.200, 18 },
        }),
    },
    {
        key = "shadow_word_death",
        base_id = 1309595,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.SHADOW, false, {
            { 1, 1309595, 32, 37, 0, 175, 286, 304, 0.429, 1.5 },
            { 2, 1309633, 40, 45, 0, 205, 359, 381, 0.429, 1.9 },
            { 3, 1309635, 48, 53, 0, 250, 391, 415, 0.429, 2.2 },
            { 4, 1309636, 56, 61, 0, 340, 434, 462, 0.429, 2.5 },
        }),
    },
    {
        key = "devouring_plague",
        base_id = 2944,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.SHADOW, false, 3.0, 1, {
            { 1,  2944, 20, 60, 0, 215,  16, 0.100, 24 },
            { 2, 19276, 28, 60, 0, 350,  29, 0.100, 24 },
            { 3, 19277, 36, 60, 0, 495,  43, 0.100, 24 },
            { 4, 19278, 44, 60, 0, 645,  61, 0.100, 24 },
            { 5, 19279, 52, 60, 0, 810,  82, 0.100, 24 },
            { 6, 19280, 60, 60, 0, 985, 106, 0.100, 24 },
        }),
    },
    {
        key = "starshards",
        base_id = 10797,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 6.0,
        is_cd = true,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.ARCANE, false, 1.0, 1, {
            { 1, 10797, 10, 16, 0,  50,  27, 0.167, 6 },
            { 2, 19296, 18, 24, 0,  85,  50, 0.167, 6 },
            { 3, 19299, 26, 32, 0, 140,  88, 0.167, 6 },
            { 4, 19302, 34, 40, 0, 190, 127, 0.167, 6 },
            { 5, 19303, 42, 48, 0, 245, 178, 0.167, 6 },
            { 6, 19304, 50, 56, 0, 300, 240, 0.167, 6 },
            { 7, 19305, 58, 64, 0, 350, 300, 0.167, 6 },
        }),
    },
    {
        key = "smite",
        base_id = 585,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1,   585,  1,  6, 1.5,  20,  13,  17, 0.429, 0.1 },
            { 2,   591,  6, 11, 2.0,  30,  24,  30, 0.571, 0.3 },
            { 3,   598, 14, 19, 2.5,  60,  42,  48, 0.714, 0.5 },
            { 4,   984, 22, 27, 2.5,  95,  56,  64, 0.714, 0.7 },
            { 5,  1004, 30, 35, 2.5, 140,  76,  86, 0.714, 1.0 },
            { 6,  6060, 38, 43, 2.5, 185,  88, 100, 0.714, 1.1 },
            { 7, 10933, 46, 51, 2.5, 230, 119, 133, 0.714, 1.1 },
            { 8, 10934, 54, 59, 2.5, 280, 160, 180, 0.714, 1.3 },
        }),
    },
    {
        key = "holy_fire",
        base_id = 14914,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dmin, dmax, dper_lvl, ptick }
                { 1, 14914, 20, 24,  85,  48,  60, 1.3,  4 },
                { 2, 15262, 24, 30,  95,  56,  70, 1.4,  5 },
                { 3, 15263, 30, 36, 125,  71,  89, 1.5,  6 },
                { 4, 15264, 36, 42, 145,  81, 103, 1.5,  7 },
                { 5, 15265, 42, 48, 170,  94, 118, 1.5,  9 },
                { 6, 15266, 48, 54, 200, 123, 155, 1.7, 10 },
                { 7, 15267, 54, 60, 230, 152, 194, 1.9, 13 },
                { 8, 15261, 60, 66, 255, 184, 232, 2.0, 15 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 3.5, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.HOLY, min = r[6], max = r[7], coef = 0.750, per_lvl = r[8] },
                        { kind = "periodic", school = SCHOOL.HOLY, min = r[9], max = r[9], coef = 0.050, tick_time = 2.0, dur = 10.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "penance_dmg",
        base_id = 402174,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 2.0,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1,  402174, 30, 60, 150, 42, 0.29 },
                { 2, 1240720, 40, 60, 220, 50, 0.33 },
                { 3, 1240721, 50, 60, 270, 68, 0.43 },
                { 4, 1316995, 60, 60, 385, 92, 0.00 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.HOLY, min = r[6], max = r[6], coef = 0.190, per_lvl = r[7] },
                        { kind = "periodic", school = SCHOOL.HOLY, min = r[6], max = r[6], coef = 0.190, per_lvl = r[7], tick_time = 1.0, dur = 2.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "holy_nova",
        base_id = 15237,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1, 15237, 20, 26, 0, 185,  25,  29, 0.107, 0.2 },
            { 2, 15430, 28, 34, 0, 290,  45,  53, 0.107, 0.4 },
            { 3, 15431, 36, 42, 0, 400,  70,  80, 0.107, 0.6 },
            { 4, 27799, 44, 50, 0, 520,  99, 113, 0.107, 0.8 },
            { 5, 27800, 52, 58, 0, 635, 133, 153, 0.107, 1.0 },
            { 6, 27801, 60, 66, 0, 750, 174, 200, 0.107, 1.2 },
        }, { max_target = math.huge }),
    },
    {
        key = "chastise",
        base_id = 1277331,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1, 1277331, 20, 29, 0,  50,  43,  49, 0.143, 0 },
            { 2, 1277332, 30, 39, 0, 100,  87,  99, 0.143, 0 },
            { 3, 1277333, 40, 49, 0, 135, 132, 148, 0.143, 0 },
            { 4, 1277334, 50, 59, 0, 180, 201, 227, 0.143, 0 },
            { 5, 1277335, 60, 69, 0, 225, 272, 306, 0.143, 0 },
        }),
    },
}

-- Talent lookup tables matching Forever curves
local MENTAL_AGILITY_COST   = { 0.03, 0.07, 0.10 }
local IMPROVED_PWS_BASE     = { 0.07, 0.14, 0.20 }
local DIVINE_AEGIS_PCT      = { 0.05, 0.10, 0.15 }
local SEARING_LIGHT_PCT     = { 0.02, 0.05 }
local SPIRITUAL_HEAL_PCT    = { 0.03, 0.07, 0.10 }
local IMPROVED_FLAY_GROWTH  = { 1.18, 1.35 }
local RENEWED_HOPE_CRIT     = { 0.02, 0.04, 0.06, 0.08, 0.10 }
local POWER_IN_LIGHT_PCT    = { 0.02, 0.04, 0.06, 0.08, 0.10 }
local EARLY_DEMISE_CRIT     = { 0.15, 0.30 }

local TWIN_DIRECT = {
    chastise = true, divine_grace = true, contingency_plan = true,
    penance_heal = true, penance_dmg = true, shadow_word_death = true,
    holy_nova_heal = true, holy_nova = true, desperate_prayer = true,
}

local TWIN_PERIODIC = {
    starshards = true, renew = true, contingency_plan = true,
    devouring_plague = true, mind_flay = true, shadow_word_pain = true,
    penance_heal = true, penance_dmg = true,
}

local HOLY_PRECISION_SPELLS = {
    chastise = true, holy_fire = true, penance_dmg = true,
    holy_nova = true, smite = true,
}

local MENTAL_AGILITY_SPELLS = {
    prayer_of_mending = true, chastise = true, holy_fire = true,
    renew = true, contingency_plan = true, devouring_plague = true,
    power_word_shield = true, holy_nova_heal = true, holy_nova = true,
    smite = true, shadow_word_pain = true,
}

local HOLY_SPEC_SPELLS = {
    prayer_of_mending = true, divine_grace = true, prayer_of_healing = true,
    holy_fire = true, renew = true, lesser_heal = true, flash_heal = true,
    heal = true, penance_heal = true, penance_dmg = true,
    holy_nova_heal = true, holy_nova = true, smite = true,
    greater_heal = true, desperate_prayer = true,
}

local IMPROVED_HEAL_COST = {
    prayer_of_mending = true, lesser_heal = true, heal = true,
    penance_heal = true, penance_dmg = true, greater_heal = true,
}

local SPIRITUAL_HEAL_DIRECT = {
    prayer_of_mending = true, divine_grace = true, prayer_of_healing = true,
    lesser_heal = true, contingency_plan = true, flash_heal = true,
    heal = true, greater_heal = true, desperate_prayer = true,
}

local SHADOW_SPELLS = {
    mind_blast = true, mind_flay = true, shadow_word_pain = true,
    shadow_word_death = true, devouring_plague = true,
}

local HOLY_DMG_SPELLS = {
    smite = true, holy_fire = true, penance_dmg = true,
    holy_nova = true, chastise = true,
}

local DIVINE_AEGIS_SPELLS = {
    lesser_heal = true, heal = true, greater_heal = true, flash_heal = true,
    prayer_of_healing = true, prayer_of_mending = true, penance_heal = true,
    holy_nova_heal = true, desperate_prayer = true, divine_grace = true,
}

local RENEWED_HOPE_SPELLS = {
    flash_heal = true, lesser_heal = true, heal = true,
    greater_heal = true, penance_heal = true,
}

function Priest.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Discipline
    local td = t.twin_disciplines or 0
    if td > 0 then
        if TWIN_DIRECT[k] then
            mods.direct_mul = mods.direct_mul * (1.0 + 0.01 * td)
        end
        if TWIN_PERIODIC[k] then
            mods.periodic_mul = mods.periodic_mul * (1.0 + 0.01 * td)
        end
    end

    local hp = t.holy_precision or 0
    if hp > 0 and HOLY_PRECISION_SPELLS[k] then
        mods.spell_hit_add = mods.spell_hit_add + 0.06 * hp
    end

    local ma = t.mental_agility or 0
    if ma > 0 and MENTAL_AGILITY_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - (MENTAL_AGILITY_COST[ma] or 0))
    end

    local ipws = t.improved_pws or 0
    if ipws > 0 and k == "power_word_shield" then
        mods.base_mul = mods.base_mul * (1.0 + (IMPROVED_PWS_BASE[ipws] or 0))
    end

    if (t.soul_warding or 0) > 0 and k == "power_word_shield" then
        mods.cost_mul = mods.cost_mul * 0.40
    end

    local da = t.divine_aegis or 0
    if da > 0 and DIVINE_AEGIS_SPELLS[k] then
        mods.on_crit_bonus_pct = mods.on_crit_bonus_pct + (DIVINE_AEGIS_PCT[da] or 0)
    end

    -- Holy
    local ir = t.improved_renew or 0
    if ir > 0 and k == "renew" then
        mods.periodic_mul = mods.periodic_mul * (1.0 + 0.05 * ir)
    end

    local hs = t.holy_specialization or 0
    if hs > 0 and HOLY_SPEC_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.01 * hs
    end

    local df = t.divine_fury or 0
    if df > 0 and (k == "holy_fire" or k == "heal" or k == "smite" or k == "greater_heal") then
        mods.cast_flat = mods.cast_flat - 0.1 * df
    end

    local ih = t.improved_healing or 0
    if ih > 0 and IMPROVED_HEAL_COST[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.05 * ih)
    end

    local sl = t.searing_light or 0
    if sl > 0 and HOLY_DMG_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + (SEARING_LIGHT_PCT[sl] or 0))
    end

    local sh = t.spiritual_healing or 0
    if sh > 0 then
        local sh_mul = 1.0 + (SPIRITUAL_HEAL_PCT[sh] or 0)
        if SPIRITUAL_HEAL_DIRECT[k] then
            mods.direct_mul = mods.direct_mul * sh_mul
        end
        if k == "renew" then
            mods.periodic_mul = mods.periodic_mul * sh_mul
        end
    end

    -- Shadow
    local sf = t.shadow_focus or 0
    if sf > 0 and SHADOW_SPELLS[k] then
        mods.spell_hit_add = mods.spell_hit_add + 0.01 * sf
    end

    local iswp = t.improved_swp or 0
    if iswp > 0 and k == "shadow_word_pain" then
        mods.extra_dur = mods.extra_dur + 3.0 * iswp
    end

    local imf = t.improved_mind_flay or 0
    if imf > 0 and k == "mind_flay" then
        mods.tick_growth = IMPROVED_FLAY_GROWTH[imf] or 1.0
    end

    local dc = t.devouring_contagion or 0
    if dc > 0 and k == "devouring_plague" then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.25 * dc)
    end

    local dark = t.darkness or 0
    if dark > 0 and SHADOW_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * dark)
    end

    -- Persistent pre-combat Shadowform aura
    if state.auras and state.auras.shadowform and SHADOW_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.10
        mods.cost_mul = mods.cost_mul * 0.50
        mods.crit_bonus_mod = mods.crit_bonus_mod + 1.0
    end
end

Priest.omitted_notes = {
    heal = "Inner Focus, Power Infusion, Inspiration, Surge of Light, Spirit of Redemption.",
    damage = "Shadow Weaving, Misery, Inner Focus, Power Infusion, Mana Burn, SW:Death backlash.",
}

function Priest.GetTabNotes(tab_id, state)
    local out = {}
    if tab_id == "heal" then
        out[#out + 1] = { text = "Power Word: Shield scales off +Heal (0.10 coef, no crit); Divine Aegis is included in expected crit value." }
    elseif tab_id == "damage" and state and state.auras and state.auras.shadowform then
        out[#out + 1] = { text = "Shadowform active: +10% Shadow dmg, -50% Shadow mana cost, 2.0x Shadow crits." }
    end
    return out
end

-- High-signal conditional proc variants that change spell/rank priority.
Priest.variants = {
    {
        id = "weakened_soul",
        tag = "WS",
        label = "Renewed Hope (Weakened Soul)",
        description = "+crit on direct heals & Penance on targets with Weakened Soul.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.renewed_hope) or 0) <= 0 then
                return false
            end
            return spell.tab == "heal" and RENEWED_HOPE_SPELLS[spell.key] == true
        end,
        apply = function(mods, _, state)
            local pts = (state.talents and state.talents.renewed_hope) or 0
            if pts > 0 then
                mods.crit_add = mods.crit_add + (RENEWED_HOPE_CRIT[pts] or 0)
            end
        end,
    },
    {
        id = "power_in_light",
        tag = "DoT",
        label = "Power in Light (HF/SW:P Active)",
        description = "+dmg on Smite & Penance while Holy Fire or Shadow Word: Pain is active.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.power_in_light) or 0) <= 0 then
                return false
            end
            return spell.tab == "damage" and (spell.key == "smite" or spell.key == "penance_dmg")
        end,
        apply = function(mods, _, state)
            local pts = (state.talents and state.talents.power_in_light) or 0
            if pts > 0 then
                mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + (POWER_IN_LIGHT_PCT[pts] or 0))
            end
        end,
    },
    {
        id = "early_demise",
        tag = "<20%",
        label = "Early Demise (<20% HP)",
        description = "+15/30% Shadow Word: Death crit below 20% target HP.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.early_demise) or 0) <= 0 then
                return false
            end
            return spell.tab == "damage" and spell.key == "shadow_word_death"
        end,
        apply = function(mods, _, state)
            local pts = (state.talents and state.talents.early_demise) or 0
            if pts > 0 then
                mods.crit_add = mods.crit_add + (EARLY_DEMISE_CRIT[pts] or 0)
            end
        end,
    },
}
