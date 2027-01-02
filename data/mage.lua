-- WoW Forever (16001 / Camelot) Mage spell, talent, and proc-variant definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks (e.g. if Clearcasting/PoM is held).

local _, ns = ...
if ns.GetPlayerClass() ~= "MAGE" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Mage = {}
ns.ClassModules.MAGE = Mage

-- Forever C_Traits node IDs for combat-relevant Mage talents.
Mage.talents = {
    -- Arcane
    arcane_impact         = 105807, -- +2/4/6% crit on Arcane Missiles, Arcane Wrath, Arcane Explosion, Arcane Blast
    arcane_mind           = 105800, -- +20/40/60/80/100% crit damage bonus on Arcane spells (1.5x -> 2.0x)
    arcane_instability    = 105799, -- +1/2/3% spell damage (crit is already in GetSpellCritChance)

    -- Fire
    incinerate            = 105796, -- +2/4/6/8/10% crit on Scorch, Fire Blast, Ice Lance, Arcane Blast
    improved_fireball     = 105795, -- -0.1s/pt cast on Fireball, Frostfire Bolt, Arcane Wrath
    ignite                = 105794, -- +8/16/24/32/40% of Fire direct crit damage as DoT
    improved_flamestrike  = 105791, -- +5/10/15% crit on Flamestrike
    master_of_elements    = 105785, -- 10/20/30% base mana refund on Fire & Frost spell crits
    critical_mass         = 105784, -- +2/4/6% Fire spell crit
    fire_power            = 105782, -- Proc variant: +1/2/3% per Fire DoT (up to 4 stacks) on Fire & Frostfire

    -- Frost
    improved_frostbolt    = 105779, -- -0.1s/pt cast on Frostbolt
    ice_shards            = 105777, -- +20/40/60/80/100% crit damage bonus on Frost & Frostfire spells (1.5x -> 2.0x)
    frost_channeling      = 105772, -- -5/10/15% mana cost on Frost & Frostfire spells
    shatter               = 105768, -- Proc variant: +17/33/50% crit vs Frozen targets
    improved_cone_of_cold = 105765, -- +12/23/35% Cone of Cold damage
}

local direct_ranks   = ns.MakeDirectRanks
local periodic_ranks = ns.MakePeriodicRanks

-- All obtainable evaluable Forever Mage damage spells.
Mage.spells = {
    {
        key = "fireball",
        base_id = 133,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, ct, cost, dmin, dmax, coef, pl, ptick, pdur }
                {  1,   133,  1,  5, 1.5,  30,  16,  24, 0.429, 0.2,  1, 4 },
                {  2,   143,  6, 10, 2.0,  45,  29,  43, 0.571, 0.3,  1, 6 },
                {  3,   145, 12, 16, 2.5,  65,  49,  67, 0.714, 0.7,  2, 6 },
                {  4,  3140, 18, 22, 3.0,  95,  73, 101, 0.857, 1.0,  3, 8 },
                {  5,  8400, 24, 28, 3.5, 140, 116, 156, 1.000, 1.6,  4, 8 },
                {  6,  8401, 30, 34, 3.5, 185, 148, 198, 1.000, 2.0,  6, 8 },
                {  7,  8402, 36, 40, 3.5, 220, 182, 240, 1.000, 2.6,  6, 8 },
                {  8, 10148, 42, 46, 3.5, 260, 231, 301, 1.000, 2.5,  8, 8 },
                {  9, 10149, 48, 52, 3.5, 305, 296, 382, 1.000, 2.7, 10, 8 },
                { 10, 10150, 54, 58, 3.5, 350, 371, 475, 1.000, 3.1, 12, 8 },
                { 11, 10151, 60, 64, 3.5, 395, 448, 572, 1.000, 3.4, 14, 8 },
                { 12, 25306, 60, 64, 3.5, 410, 480, 612, 1.000, 3.4, 15, 8 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = r[5], cost = r[6],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, min = r[7], max = r[8], coef = r[9], per_lvl = r[10] },
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[11], max = r[11], coef = 0, tick_time = 2.0, dur = r[12], triggers_on_crit_bonus = false },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "frostbolt",
        base_id = 116,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FROST, false, {
            {  1,   116,  4,  8, 1.5,  25,  18,  20, 0.407, 0.2 },
            {  2,   205,  8, 12, 1.8,  35,  27,  31, 0.489, 0.3 },
            {  3,   837, 14, 18, 2.2,  50,  43,  49, 0.597, 0.5 },
            {  4,  7322, 20, 24, 2.6,  65,  66,  74, 0.706, 0.8 },
            {  5,  8406, 26, 30, 3.0, 100,  99, 109, 0.814, 1.3 },
            {  6,  8407, 32, 36, 3.0, 130, 128, 140, 0.814, 1.7 },
            {  7,  8408, 38, 42, 3.0, 160, 173, 189, 0.814, 2.0 },
            {  8, 10179, 44, 48, 3.0, 195, 234, 254, 0.814, 2.3 },
            {  9, 10180, 50, 54, 3.0, 225, 295, 321, 0.814, 2.6 },
            { 10, 10181, 56, 60, 3.0, 260, 371, 401, 0.814, 2.9 },
            { 11, 25304, 60, 64, 3.0, 290, 457, 493, 0.814, 3.2 },
        }),
    },
    {
        key = "frostfire_bolt",
        base_id = 401502,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dmin, dmax, pl, ptick }
                { 1,  401502, 40, 48, 205,  92, 108, 1.3,  9 },
                { 2, 1237312, 50, 58, 285, 168, 196, 1.7, 13 },
                { 3, 1237313, 60, 68, 370, 270, 314, 2.1, 19 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 3.0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, school2 = SCHOOL.FROST, min = r[6], max = r[7], coef = 0.814, per_lvl = r[8] },
                        { kind = "periodic", school = SCHOOL.FIRE, school2 = SCHOOL.FROST, min = r[9], max = r[9], coef = 0, tick_time = 3.0, dur = 9.0, triggers_on_crit_bonus = false },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "scorch",
        base_id = 2948,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1,  2948, 22, 26, 1.5,  50,  40,  48, 0.429, 0.9 },
            { 2,  8444, 28, 32, 1.5,  65,  56,  68, 0.429, 1.1 },
            { 3,  8445, 34, 38, 1.5,  80,  70,  84, 0.429, 1.1 },
            { 4,  8446, 40, 44, 1.5, 100,  95, 113, 0.429, 1.3 },
            { 5, 10205, 46, 50, 1.5, 115, 119, 141, 0.429, 1.6 },
            { 6, 10206, 52, 56, 1.5, 135, 153, 183, 0.429, 1.7 },
            { 7, 10207, 58, 62, 1.5, 150, 183, 215, 0.429, 1.9 },
        }),
    },
    {
        key = "fire_blast",
        base_id = 2136,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1,  2136,  6, 11, 0,  40,  27,  35, 0.429, 0.7 },
            { 2,  2137, 14, 19, 0,  75,  56,  70, 0.429, 1.1 },
            { 3,  2138, 22, 27, 0, 115,  98, 120, 0.429, 1.5 },
            { 4,  8412, 30, 35, 0, 165, 162, 194, 0.429, 2.0 },
            { 5,  8413, 38, 43, 0, 220, 234, 280, 0.429, 2.4 },
            { 6, 10197, 46, 51, 0, 280, 330, 392, 0.429, 2.8 },
            { 7, 10199, 54, 59, 0, 340, 437, 517, 0.429, 3.3 },
        }),
    },
    {
        key = "pyroblast",
        base_id = 11366,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dmin, dmax, pl, ptick }
                { 1, 11366, 20, 24, 125, 105, 139, 1.7, 11 },
                { 2, 12505, 24, 30, 150, 129, 169, 1.9, 14 },
                { 3, 12522, 30, 36, 195, 186, 238, 2.3, 19 },
                { 4, 12523, 36, 42, 240, 239, 305, 2.7, 25 },
                { 5, 12524, 42, 48, 285, 305, 385, 3.0, 31 },
                { 6, 12525, 48, 54, 335, 388, 486, 3.3, 38 },
                { 7, 12526, 54, 60, 385, 475, 593, 3.8, 46 },
                { 8, 18809, 60, 66, 440, 577, 717, 5.1, 53 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 6.0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, min = r[6], max = r[7], coef = 1.000, per_lvl = r[8] },
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[9], max = r[9], coef = 0.150, tick_time = 3.0, dur = 12.0, triggers_on_crit_bonus = false },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "ice_lance",
        base_id = 1312002,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FROST, false, {
            { 1, 1312002, 20, 26, 0,  45,  26,  30, 0.115, 0.35 },
            { 2,  400640, 28, 32, 0,  55,  33,  39, 0.115, 0.40 },
            { 3, 1240044, 34, 40, 0,  70,  41,  49, 0.115, 0.50 },
            { 4, 1240045, 42, 48, 0, 105,  72,  86, 0.115, 0.70 },
            { 5, 1240046, 48, 56, 0, 120,  90, 106, 0.115, 0.70 },
            { 6, 1240047, 56, 64, 0, 160, 133, 157, 0.115, 0.90 },
        }),
    },
    {
        key = "arcane_blast",
        base_id = 400574,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        -- Fallback cost ~15% lvl-60 base mana; live API supplies exact mana cost.
        ranks = direct_ranks(SCHOOL.ARCANE, false, {
            { 1,  400574, 20, 28, 1.5, 191,  33,  39, 0.429, 0.6 },
            { 2, 1239696, 30, 38, 1.5, 191,  82,  96, 0.429, 0.9 },
            { 3, 1239697, 40, 48, 1.5, 191, 106, 124, 0.429, 1.1 },
            { 4, 1239699, 50, 58, 1.5, 191, 178, 206, 0.429, 1.5 },
            { 5, 1239700, 60, 68, 1.5, 191, 249, 289, 0.429, 1.8 },
        }),
    },
    {
        key = "arcane_wrath",
        base_id = 1326079,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.ARCANE, false, {
            { 1, 1326079, 25, 35, 3.5, 140, 129, 157, 1.000, 1.7 },
            { 2, 1326080, 36, 47, 3.5, 220, 201, 245, 1.000, 2.7 },
            { 3, 1326081, 48, 59, 3.5, 305, 321, 393, 1.000, 2.9 },
            { 4, 1326082, 60, 71, 3.5, 395, 483, 591, 1.000, 3.6 },
        }),
    },
    {
        key = "arcane_missiles",
        base_id = 5143,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, tick, dur, pl }
                { 1,  5143,  8, 12,  85,  27, 3, 0.2 },
                { 2,  5144, 16, 20, 140,  38, 4, 0.3 },
                { 3,  5145, 24, 28, 235,  53, 5, 0.5 },
                { 4,  8416, 32, 36, 320,  75, 5, 0.7 },
                { 5,  8417, 40, 44, 410, 107, 5, 0.8 },
                { 6, 10211, 48, 52, 500, 147, 5, 0.9 },
                { 7, 10212, 56, 60, 595, 193, 5, 1.0 },
                { 8, 25345, 56, 60, 655, 236, 5, 1.1 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, channel_dur = r[7], cost = r[5],
                    components = {
                        { kind = "periodic", school = SCHOOL.ARCANE, min = r[6], max = r[6], coef = 0.286, per_lvl = r[8], tick_time = 1.0, dur = r[7] },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "arcane_explosion",
        base_id = 1449,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.ARCANE, false, {
            { 1,  1449, 14, 19, 0,  75,  30,  34, 0.143, 0.4 },
            { 2,  8437, 22, 27, 0, 120,  52,  58, 0.143, 0.6 },
            { 3,  8438, 30, 35, 0, 185,  90,  98, 0.143, 0.9 },
            { 4,  8439, 38, 43, 0, 250, 129, 141, 0.143, 0.9 },
            { 5, 10201, 46, 51, 0, 315, 175, 191, 0.143, 1.1 },
            { 6, 10202, 54, 59, 0, 390, 232, 252, 0.143, 1.3 },
        }, { max_target = math.huge }),
    },
    {
        key = "cone_of_cold",
        base_id = 120,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FROST, false, {
            { 1,   120, 26, 31, 0, 210,  92, 102, 0.129, 0.8 },
            { 2,  8492, 34, 39, 0, 290, 137, 151, 0.129, 1.0 },
            { 3, 10159, 42, 47, 0, 380, 194, 214, 0.129, 1.2 },
            { 4, 10160, 50, 55, 0, 465, 254, 280, 0.129, 1.3 },
            { 5, 10161, 58, 63, 0, 555, 325, 355, 0.129, 1.5 },
        }, { max_target = math.huge }),
    },
    {
        key = "blast_wave",
        base_id = 11113,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1, 11113, 30, 36, 0, 215, 148, 178, 0.129, 1.0 },
            { 2, 13018, 36, 42, 0, 270, 193, 231, 0.129, 1.2 },
            { 3, 13019, 44, 50, 0, 355, 268, 318, 0.129, 1.4 },
            { 4, 13020, 52, 58, 0, 450, 356, 422, 0.129, 1.6 },
            { 5, 13021, 60, 66, 0, 545, 453, 533, 0.129, 1.9 },
        }, { max_target = math.huge }),
    },
    {
        key = "flamestrike",
        base_id = 2120,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dmin, dmax, pl, ptick }
                { 1,  2120, 16, 21, 195,  52,  68, 0.6, 11 },
                { 2,  2121, 24, 29, 330,  96, 122, 0.8, 21 },
                { 3,  8422, 32, 37, 490, 154, 192, 1.0, 33 },
                { 4,  8423, 40, 45, 650, 220, 272, 1.3, 47 },
                { 5, 10215, 48, 53, 815, 291, 359, 1.5, 64 },
                { 6, 10216, 56, 61, 990, 375, 459, 1.7, 83 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 3.0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, min = r[6], max = r[7], coef = 0.157, per_lvl = r[8], max_target = math.huge },
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[9], max = r[9], coef = 0.032, tick_time = 2.0, dur = 8.0, max_target = math.huge, triggers_on_crit_bonus = false },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "blizzard",
        base_id = 10,
        tab = "damage",
        power_type = POWER.MANA,
        is_channel = true,
        channel_dur = 8.0,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.FROST, false, 1.0, math.huge, {
            { 1,    10, 20, 25, 0,  320,  24, 0.042, 8, 0.1 },
            { 2,  6141, 28, 33, 0,  520,  42, 0.042, 8, 0.2 },
            { 3,  8427, 36, 41, 0,  720,  62, 0.042, 8, 0.2 },
            { 4, 10185, 44, 49, 0,  935,  87, 0.042, 8, 0.3 },
            { 5, 10186, 52, 57, 0, 1160, 114, 0.042, 8, 0.3 },
            { 6, 10187, 60, 65, 0, 1400, 146, 0.042, 8, 0.4 },
        }),
    },
    {
        key = "frost_nova",
        base_id = 122,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FROST, false, {
            { 1,   122, 10, 15, 0,  55, 19, 21, 0.029, 0.5 },
            { 2,   865, 26, 31, 0,  85, 32, 36, 0.029, 0.5 },
            { 3,  6131, 40, 45, 0, 115, 50, 56, 0.029, 0.5 },
            { 4, 10230, 54, 59, 0, 145, 69, 77, 0.029, 0.5 },
        }, { max_target = math.huge }),
    },
}

local IMP_COC_PCT    = { 0.12, 0.23, 0.35 }
local SHATTER_CRIT   = { 0.17, 0.33, 0.50 }
local FIRE_POWER_PCT = { 0.01, 0.02, 0.03 }

local ARCANE_SPELLS = {
    arcane_missiles = true, arcane_wrath = true,
    arcane_explosion = true, arcane_blast = true,
}

local FIRE_SPELLS = {
    fireball = true, frostfire_bolt = true, scorch = true,
    fire_blast = true, pyroblast = true, blast_wave = true, flamestrike = true,
}

local FROST_SPELLS = {
    frostbolt = true, frostfire_bolt = true, ice_lance = true,
    cone_of_cold = true, blizzard = true, frost_nova = true,
}

local INCINERATE_SPELLS = {
    scorch = true, fire_blast = true, ice_lance = true, arcane_blast = true,
}

function Mage.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Arcane Wrath gains 5% of max mana as bonus spell power
    if k == "arcane_wrath" and (state.max_mana or 0) > 0 then
        mods.extra_sp = mods.extra_sp + 0.05 * state.max_mana
    end

    -- Arcane
    local ai = t.arcane_impact or 0
    if ai > 0 and ARCANE_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.02 * ai
    end

    local am = t.arcane_mind or 0
    if am > 0 and ARCANE_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.20 * am
    end

    local ainst = t.arcane_instability or 0
    if ainst > 0 then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.01 * ainst)
    end

    -- Fire
    local inc = t.incinerate or 0
    if inc > 0 and INCINERATE_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.02 * inc
    end

    local ifb = t.improved_fireball or 0
    if ifb > 0 and (k == "fireball" or k == "frostfire_bolt" or k == "arcane_wrath") then
        mods.cast_flat = mods.cast_flat - 0.1 * ifb
    end

    local ign = t.ignite or 0
    if ign > 0 and FIRE_SPELLS[k] then
        mods.on_crit_bonus_pct = mods.on_crit_bonus_pct + 0.08 * ign
    end

    local ifs = t.improved_flamestrike or 0
    if ifs > 0 and k == "flamestrike" then
        mods.crit_add = mods.crit_add + 0.05 * ifs
    end

    local cm = t.critical_mass or 0
    if cm > 0 and FIRE_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.02 * cm
    end

    local moe = t.master_of_elements or 0
    if moe > 0 and (FIRE_SPELLS[k] or FROST_SPELLS[k]) then
        mods.crit_mana_refund_pct = mods.crit_mana_refund_pct + 0.10 * moe
    end

    -- Frost
    local ifrost = t.improved_frostbolt or 0
    if ifrost > 0 and k == "frostbolt" then
        mods.cast_flat = mods.cast_flat - 0.1 * ifrost
    end

    local is = t.ice_shards or 0
    if is > 0 and FROST_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.20 * is
    end

    local fc = t.frost_channeling or 0
    if fc > 0 and FROST_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.05 * fc)
    end

    local icoc = t.improved_cone_of_cold or 0
    if icoc > 0 and k == "cone_of_cold" then
        mods.direct_mul = mods.direct_mul * (1.0 + (IMP_COC_PCT[icoc] or 0))
    end
end

Mage.omitted_notes = {
    damage = "Clearcasting, Missile Barrage, Arcane Power, Combustion, PoM, Winter's Chill / Imp. Scorch stacks.",
}

function Mage.GetTabNotes(tab_id, state)
    if tab_id ~= "damage" or not state then return nil end
    local out = {}
    local t = state.talents or {}
    if (t.ignite or 0) > 0 then
        out[#out + 1] = { text = string.format("Ignite (+%d%% of Fire direct crits) is included in Fire expected damage.", t.ignite * 8) }
    end
    if (t.master_of_elements or 0) > 0 then
        out[#out + 1] = { text = string.format("Master of Elements (%d%% base mana refunded on Fire/Frost crits) is included in effective cost.", t.master_of_elements * 10) }
    end
    return (#out > 0) and out or nil
end

-- High-signal conditional proc variants that flip Mage spell priority.
Mage.variants = {
    {
        id = "ab_1",
        tag = "1 Stack",
        label = "Arcane Blast (1 Existing Stack)",
        description = "+5% Arcane damage and 2x mana cost (+100% per stack).",
        applies_to = function(spell) return spell.key == "arcane_blast" end,
        apply = function(mods)
            mods.all_dmg_mul = mods.all_dmg_mul * 1.05
            mods.variant_cost_mul = mods.variant_cost_mul * 2.0
        end,
    },
    {
        id = "ab_2",
        tag = "2 Stacks",
        label = "Arcane Blast (2 Existing Stacks)",
        description = "+10% Arcane damage and 3x mana cost (+100% per stack).",
        applies_to = function(spell) return spell.key == "arcane_blast" end,
        apply = function(mods)
            mods.all_dmg_mul = mods.all_dmg_mul * 1.10
            mods.variant_cost_mul = mods.variant_cost_mul * 3.0
        end,
    },
    {
        id = "ab_3",
        tag = "3 Stacks",
        label = "Arcane Blast (3 Existing Stacks)",
        description = "+15% Arcane damage and 4x mana cost (+100% per stack).",
        applies_to = function(spell) return spell.key == "arcane_blast" end,
        apply = function(mods)
            mods.all_dmg_mul = mods.all_dmg_mul * 1.15
            mods.variant_cost_mul = mods.variant_cost_mul * 4.0
        end,
    },
    {
        id = "ab_4",
        tag = "4 Stacks",
        label = "Arcane Blast (4 Existing Stacks)",
        description = "+20% Arcane damage and 5x mana cost (+100% per stack).",
        applies_to = function(spell) return spell.key == "arcane_blast" end,
        apply = function(mods)
            mods.all_dmg_mul = mods.all_dmg_mul * 1.20
            mods.variant_cost_mul = mods.variant_cost_mul * 5.0
        end,
    },
    {
        id = "frozen",
        tag = "Frozen",
        label = "Frozen Target (Shatter / Ice Lance)",
        description = "Shatter +crit bonus and Ice Lance 4x damage against a Frozen target.",
        applies_to = function(spell, state)
            if spell.key == "ice_lance" then
                return true
            end
            return ((state.talents and state.talents.shatter) or 0) > 0
        end,
        apply = function(mods, spell, state)
            local sh = (state.talents and state.talents.shatter) or 0
            if sh > 0 then
                mods.crit_add = mods.crit_add + (SHATTER_CRIT[sh] or 0)
            end
            if spell.key == "ice_lance" then
                mods.all_dmg_mul = mods.all_dmg_mul * 4.0
            end
        end,
    },
    {
        id = "fire_power_4",
        tag = "4 Fire",
        label = "Fire Power (4 Stacks)",
        description = "Fire & Frostfire spells with 4 Fire DoT/debuff stacks on target.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.fire_power) or 0) <= 0 then
                return false
            end
            return FIRE_SPELLS[spell.key] == true
        end,
        apply = function(mods, _, state)
            local fp = (state.talents and state.talents.fire_power) or 0
            if fp > 0 then
                mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 4.0 * (FIRE_POWER_PCT[fp] or 0))
            end
        end,
    },
}
