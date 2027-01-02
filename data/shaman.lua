-- WoW Forever (16001 / Camelot) Shaman spell and talent definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks (e.g. if Clearcasting/NS is held).

local _, ns = ...
if ns.GetPlayerClass() ~= "SHAMAN" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Shaman = {}
ns.ClassModules.SHAMAN = Shaman

-- Forever C_Traits node IDs for combat/healing-relevant Shaman talents.
Shaman.talents = {
    -- Elemental
    convection           = 104773, -- -2/4/6/8/10% mana cost on Shocks, Lightning Bolt, Chain Lightning
    concussion           = 104772, -- +1/2/3/4/5% Lightning Bolt, Chain Lightning, Earth Shock damage
    lightning_mastery    = 104771, -- -0.17/0.33/0.50s cast on Lightning Bolt & Chain Lightning
    call_of_flame        = 104770, -- +5/10/15% Fire Nova, Flame Shock, Searing/Magma Totem dmg; +3/6/9s Flame Shock dur
    improved_fire_totems = 104764, -- +10/20% Fire Nova dmg; +10/20s Magma Totem duration
    call_of_thunder      = 104760, -- +5% crit & -50% mana cost on Lightning Bolt & Chain Lightning
    lightning_overload   = 104759, -- 10/20/30% chance on LB/CL for free 50%-dmg extra bolt (+5/10/15% expected dmg)
    elemental_fury       = 104766, -- +20/40/60/80/100% crit damage bonus on Elemental spells (1.5x -> 2.0x)

    -- Enhancement
    focused_shocks       = 104749, -- -45% Shock mana cost

    -- Restoration
    improved_hw          = 104739, -- -0.1s/pt cast on Healing Wave
    tidal_focus          = 104729, -- -2/4/6/8/10% healing mana cost; +1/2/3/4/5% phys hit (spell hit in GetSpellHitModifier)
    totemic_focus        = 104735, -- -5/10/15/20/25% totem mana cost
    tidal_mastery        = 104738, -- +1/2/3/4/5% crit on Chain Heal, Riptide, Lesser Healing Wave, Healing Wave
    healing_way          = 104727, -- +8/17/25% Healing Wave healing
    purification         = 104725, -- +2/4/6/8/10% healing; -0.1s/pt cast on Chain Heal & Healing Wave
    riptide              = 104724, -- Unlocks Riptide & +50% Chain Heal synergy on Riptide targets
}

local direct_ranks   = ns.MakeDirectRanks
local periodic_ranks = ns.MakePeriodicRanks

-- All obtainable evaluable Forever Shaman spells across Healing and Damage.
Shaman.spells = {
    -----------------------------------------------------------------------
    -- HEALING (Mana)
    -----------------------------------------------------------------------
    {
        key = "healing_wave",
        base_id = 331,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.NATURE, true, {
            {  1,   331,  1,  5, 1.5,  25,   34,   44, 0.429, 0.7 },
            {  2,   332,  6, 11, 2.0,  45,   64,   78, 0.571, 1.0 },
            {  3,   547, 12, 17, 2.5,  80,  119,  143, 0.714, 1.5 },
            {  4,   913, 18, 23, 3.0, 155,  235,  277, 0.857, 2.3 },
            {  5,   939, 24, 29, 3.0, 200,  315,  369, 0.857, 2.7 },
            {  6,   959, 32, 37, 3.0, 265,  448,  520, 0.857, 3.3 },
            {  7,  8005, 40, 45, 3.0, 340,  636,  734, 0.857, 3.9 },
            {  8, 10395, 48, 53, 3.0, 440,  905, 1039, 0.857, 4.7 },
            {  9, 10396, 56, 61, 3.0, 560, 1255, 1433, 0.857, 5.5 },
            { 10, 25357, 60, 65, 3.0, 620, 1508, 1722, 0.857, 5.5 },
        }),
    },
    {
        key = "lesser_healing_wave",
        base_id = 8004,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.NATURE, true, {
            { 1,  8004, 20, 25, 1.5, 105, 142, 164, 0.429, 1.7 },
            { 2,  8008, 28, 33, 1.5, 145, 210, 238, 0.429, 2.1 },
            { 3,  8010, 36, 41, 1.5, 185, 285, 323, 0.429, 2.5 },
            { 4, 10466, 44, 49, 1.5, 235, 401, 451, 0.429, 3.0 },
            { 5, 10467, 52, 57, 1.5, 305, 574, 642, 0.429, 3.6 },
            { 6, 10468, 60, 65, 1.5, 380, 775, 865, 0.429, 4.2 },
        }),
    },
    {
        key = "chain_heal",
        base_id = 1064,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        -- Jumps up to 3 targets with 50% falloff per jump (1 + 0.5 + 0.25 = 1.75x at 3 targets)
        ranks = direct_ranks(SCHOOL.NATURE, true, {
            { 1,  1064, 40, 45, 2.5, 260, 233, 269, 0.714, 2.5 },
            { 2, 10622, 46, 51, 2.5, 315, 312, 358, 0.714, 2.8 },
            { 3, 10623, 54, 59, 2.5, 405, 458, 522, 0.714, 3.3 },
        }, { max_target = 3, falloff = 0.5 }),
    },
    {
        key = "riptide",
        base_id = 408521,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, val, pl }
                { 1,  408521, 40, 48, 150,  89, 0.0 },
                { 2, 1239242, 50, 58, 180, 115, 0.0 },
                { 3, 1239243, 60, 68, 230, 161, 3.7 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        -- Verified on live 1.60.1 WCL (h8fJLMNpF67Py9ax, Ticklmy Totems): purely 6 HoT ticks over 18s (zero direct heal), 0.200/tick coef.
                        { kind = "periodic", school = SCHOOL.NATURE, is_heal = true, min = r[6], max = r[6], coef = 0.200, per_lvl = r[7], tick_time = 3.0, dur = 18.0 },
                    },
                }
            end
            return out
        end)(),
    },

    -----------------------------------------------------------------------
    -- DAMAGE (Mana: Elemental & Enhancement)
    -----------------------------------------------------------------------
    {
        key = "lightning_bolt",
        base_id = 403,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.NATURE, false, {
            {  1,   403,  1,  6, 1.5,  15,  15,  17, 0.429, 0.1 },
            {  2,   529,  8, 13, 2.0,  30,  28,  32, 0.571, 0.1 },
            {  3,   548, 14, 19, 2.5,  45,  48,  56, 0.714, 0.3 },
            {  4,   915, 20, 25, 2.5,  60,  68,  78, 0.714, 0.5 },
            {  5,   943, 26, 31, 2.5,  85, 102, 116, 0.714, 0.7 },
            {  6,  6041, 32, 37, 2.5, 110, 139, 157, 0.714, 1.0 },
            {  7, 10391, 38, 43, 2.5, 135, 183, 205, 0.714, 1.0 },
            {  8, 10392, 44, 49, 2.5, 160, 226, 254, 0.714, 1.5 },
            {  9, 15207, 50, 55, 2.5, 190, 278, 312, 0.714, 1.6 },
            { 10, 15208, 56, 61, 2.5, 220, 334, 372, 0.714, 2.1 },
        }),
    },
    {
        key = "chain_lightning",
        base_id = 421,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        -- Jumps up to 3 targets with 70% falloff per jump (1 + 0.7 + 0.49 = 2.19x at 3 targets)
        ranks = direct_ranks(SCHOOL.NATURE, false, {
            { 1,   421, 32, 37, 2.5, 245, 201, 229, 0.714, 1.4 },
            { 2,   930, 40, 45, 2.5, 360, 328, 368, 0.714, 2.2 },
            { 3,  2860, 48, 53, 2.5, 425, 403, 453, 0.714, 2.7 },
            { 4, 10605, 56, 61, 2.5, 495, 482, 538, 0.714, 3.3 },
        }, { max_target = 3, falloff = 0.7 }),
    },
    {
        key = "earth_shock",
        base_id = 8042,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.NATURE, false, {
            { 1,  8042,  4,  9, 0,  30,  19,  21, 0.386, 0.5 },
            { 2,  8044,  8, 13, 0,  50,  35,  37, 0.386, 0.7 },
            { 3,  8045, 14, 19, 0,  85,  65,  69, 0.386, 0.9 },
            { 4,  8046, 24, 29, 0, 145, 126, 134, 0.386, 1.1 },
            { 5, 10412, 36, 41, 0, 240, 235, 249, 0.386, 1.3 },
            { 6, 10413, 48, 53, 0, 345, 372, 394, 0.386, 1.6 },
            { 7, 10414, 60, 65, 0, 450, 517, 545, 0.386, 3.4 },
        }),
    },
    {
        key = "flame_shock",
        base_id = 8050,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, dval, pl, ptick }
                { 1,  8050, 10, 15,  55,  25, 0.8,  7 },
                { 2,  8052, 18, 23,  95,  51, 1.0, 12 },
                { 3,  8053, 28, 33, 160,  95, 1.2, 24 },
                { 4, 10447, 40, 45, 250, 164, 1.4, 42 },
                { 5, 10448, 52, 57, 345, 245, 1.7, 64 },
                { 6, 29228, 60, 67, 410, 292, 3.8, 80 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        { kind = "direct",   school = SCHOOL.FIRE, min = r[6], max = r[6], coef = 0.214, per_lvl = r[7] },
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[8], max = r[8], coef = 0.100, tick_time = 3.0, dur = 12.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "frost_shock",
        base_id = 8056,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FROST, false, {
            { 1,  8056, 20, 25, 0, 115,  95, 101, 0.386, 0.9 },
            { 2,  8058, 34, 39, 0, 225, 215, 229, 0.386, 1.3 },
            { 3, 10472, 46, 51, 0, 325, 345, 365, 0.386, 1.5 },
            { 4, 10473, 58, 63, 0, 430, 492, 520, 0.386, 1.8 },
        }),
    },
    {
        key = "fire_nova",
        base_id = 408341,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.FIRE, false, {
            { 1, 408341, 12, 60, 0,  65,  30,  36, 0.143, 0.4 },
            { 2, 408342, 22, 60, 0, 120,  51,  59, 0.143, 0.6 },
            { 3, 408343, 32, 60, 0, 210, 122, 138, 0.143, 0.9 },
            { 4, 408344, 42, 60, 0, 290, 168, 190, 0.143, 1.1 },
            { 5, 408345, 52, 60, 0, 375, 226, 252, 0.143, 1.3 },
        }, { max_target = math.huge }),
    },
    {
        key = "magma_totem",
        base_id = 8190,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.0,
        ranks = periodic_ranks(SCHOOL.FIRE, false, 2.0, math.huge, {
            { 1,  8190, 26, 60, 0, 230, 20, 0.033, 20 },
            { 2, 10585, 36, 60, 0, 360, 35, 0.033, 20 },
            { 3, 10586, 46, 60, 0, 500, 52, 0.033, 20 },
            { 4, 10587, 56, 60, 0, 650, 73, 0.033, 20 },
        }),
    },
    {
        key = "searing_totem",
        base_id = 3599,
        tab = "damage",
        power_type = POWER.MANA,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1,  3599, 10,  25,  9, 11, 30 },
                { 2,  6363, 20,  45, 13, 17, 35 },
                { 3,  6364, 30,  75, 19, 25, 40 },
                { 4,  6365, 40, 110, 26, 34, 45 },
                { 5, 10437, 50, 145, 33, 45, 50 },
                { 6, 10438, 60, 170, 40, 54, 55 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "periodic", school = SCHOOL.FIRE, min = r[5], max = r[6], coef = 0.017, tick_time = 2.2, dur = r[7] },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "stormstrike",
        base_id = 17364,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        -- Fallback cost ~8% lvl-60 base mana; live API supplies exact mana cost.
        ranks = ns.MakeWeaponRanks(1.0, {
            { 1, 17364, 40, 122, 0 },
        }, { normalized = true }),
    },
}

local LIGHTNING_MASTERY_CAST = { 0.17, 0.33, 0.50 }
local HEALING_WAY_PCT        = { 0.08, 0.17, 0.25 }

local HEAL_SPELLS = {
    healing_wave = true, lesser_healing_wave = true, chain_heal = true, riptide = true,
}

local CONVECTION_SPELLS = {
    lightning_bolt = true, chain_lightning = true,
    earth_shock = true, flame_shock = true, frost_shock = true,
}

local SHOCK_SPELLS = {
    earth_shock = true, flame_shock = true, frost_shock = true,
}

local ELEMENTAL_FURY_SPELLS = {
    lightning_bolt = true, chain_lightning = true,
    earth_shock = true, flame_shock = true, frost_shock = true,
    fire_nova = true, magma_totem = true, searing_totem = true,
}

local CALL_OF_FLAME_SPELLS = {
    flame_shock = true, fire_nova = true, magma_totem = true, searing_totem = true,
}

function Shaman.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Elemental
    local conv = t.convection or 0
    if conv > 0 and CONVECTION_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.02 * conv)
    end

    local conc = t.concussion or 0
    if conc > 0 and (k == "lightning_bolt" or k == "chain_lightning" or k == "earth_shock") then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.01 * conc)
    end

    local lm = t.lightning_mastery or 0
    if lm > 0 and (k == "lightning_bolt" or k == "chain_lightning") then
        mods.cast_flat = mods.cast_flat - (LIGHTNING_MASTERY_CAST[lm] or 0)
    end

    local cof = t.call_of_flame or 0
    if cof > 0 and CALL_OF_FLAME_SPELLS[k] then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.05 * cof)
        if k == "flame_shock" then
            mods.extra_dur = mods.extra_dur + 3.0 * cof
        end
    end

    local ift = t.improved_fire_totems or 0
    if ift > 0 then
        if k == "fire_nova" then
            mods.direct_mul = mods.direct_mul * (1.0 + 0.10 * ift)
        elseif k == "magma_totem" then
            mods.extra_dur = mods.extra_dur + 10.0 * ift
        end
    end

    if (t.call_of_thunder or 0) > 0 and (k == "lightning_bolt" or k == "chain_lightning") then
        mods.crit_add = mods.crit_add + 0.05
        mods.cost_mul = mods.cost_mul * 0.50
    end

    local lo = t.lightning_overload or 0
    if lo > 0 and (k == "lightning_bolt" or k == "chain_lightning") then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.05 * lo)
    end

    local ef = t.elemental_fury or 0
    if ef > 0 and ELEMENTAL_FURY_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.20 * ef
    end

    -- Enhancement
    if (t.focused_shocks or 0) > 0 and SHOCK_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * 0.55
    end

    -- Restoration
    local ihw = t.improved_hw or 0
    if ihw > 0 and k == "healing_wave" then
        mods.cast_flat = mods.cast_flat - 0.1 * ihw
    end

    local tf = t.tidal_focus or 0
    if tf > 0 then
        if HEAL_SPELLS[k] then
            mods.cost_mul = mods.cost_mul * (1.0 - 0.02 * tf)
        end
        mods.phys_hit_add = mods.phys_hit_add + 0.01 * tf
    end

    local totf = t.totemic_focus or 0
    if totf > 0 and (k == "magma_totem" or k == "searing_totem") then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.05 * totf)
    end

    local tm = t.tidal_mastery or 0
    if tm > 0 and HEAL_SPELLS[k] then
        mods.crit_add = mods.crit_add + 0.01 * tm
    end

    local hw = t.healing_way or 0
    if hw > 0 and k == "healing_wave" then
        mods.direct_mul = mods.direct_mul * (1.0 + (HEALING_WAY_PCT[hw] or 0))
    end

    local pur = t.purification or 0
    if pur > 0 and HEAL_SPELLS[k] then
        local pm = 1.0 + 0.02 * pur
        mods.direct_mul = mods.direct_mul * pm
        mods.periodic_mul = mods.periodic_mul * pm
        if k == "healing_wave" or k == "chain_heal" then
            mods.cast_flat = mods.cast_flat - 0.1 * pur
        end
    end
end

Shaman.omitted_notes = {
    heal = "Nature's Swiftness, Ancestral Healing, Water Shield crit mana refunds, Healing Stream Totem (5-min passive).",
    damage = "Elemental Focus (Clearcasting), Elemental Mastery, Stormstrike debuff, weapon imbues, Lightning Shield.",
}

function Shaman.GetTabNotes(tab_id, state)
    if tab_id == "heal" then
        return { { text = "Chain Heal uses 50% falloff per jump across up to 3 targets." } }
    elseif tab_id == "damage" then
        local out = { { text = "Chain Lightning uses 30% falloff per jump across up to 3 targets." } }
        local lo = (state and state.talents and state.talents.lightning_overload) or 0
        if lo > 0 then
            out[#out + 1] = { text = string.format("Lightning Overload (%d%% chance for 50%%-dmg bolt -> +%d%% expected dmg) is included on LB/CL.", lo * 10, lo * 5) }
        end
        return out
    end
    return nil
end

Shaman.variants = {
    {
        id = "riptide_ch",
        tag = "Riptide",
        label = "Chain Heal on Riptide Target (+50%)",
        description = "+50% Chain Heal healing across all 3 hops on a target with Riptide (does not consume Riptide).",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.riptide) or 0) <= 0 then
                return false
            end
            return spell.key == "chain_heal"
        end,
        apply = function(mods)
            mods.direct_mul = mods.direct_mul * 1.50
        end,
    },
}
