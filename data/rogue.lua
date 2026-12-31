-- WoW Forever (16001 / Camelot) Rogue spell, talent, and proc-variant definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks.

local _, ns = ...
if ns.GetPlayerClass() ~= "ROGUE" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Rogue = {}
ns.ClassModules.ROGUE = Rogue

-- Forever C_Traits node IDs for combat-relevant Rogue talents.
Rogue.talents = {
    -- Assassination
    improved_bleeds    = 105718, -- +6s Rupture duration, +9s Garrote duration
    lethality          = 105716, -- +10/20% crit damage bonus on combo builders (2.0x -> 2.2x)

    -- Combat
    improved_evis      = 105708, -- +7/13/20% Eviscerate damage
    improved_ss        = 105741, -- -3/5 Energy on Sinister Strike & Hemorrhage
    improved_backstab  = 105719, -- +10/20/30% Backstab crit; +5/10/15% Mutilate crit
    precision          = 105737, -- +1/2/3% melee hit (not in combat rating)
    evis_cost          = 108100, -- -15 Energy on Eviscerate
    aggression         = 105730, -- +10/20/30% Sinister Strike & Eviscerate damage
    dual_wield_spec    = 113635, -- +50/100% off-hand weapon damage
    mace_spec          = 105727, -- -3/6/9/12/15% target armor with 1H Mace

    -- Subtlety
    opportunity        = 105760, -- +4/8/12/16/20% Backstab, Mutilate, Ambush, Garrote damage
    dirty_deeds        = 105745, -- -10/20 Energy on Garrote
    improved_ambush    = 105749, -- +15/30/45% Ambush crit
    serrated_blades    = 105752, -- -3/6/9% target armor & +10/20/30% Rupture damage
}

local weapon_ranks = ns.MakeWeaponRanks

-- All obtainable evaluable Forever Rogue Energy abilities.
Rogue.spells = {
    {
        key = "sinister_strike",
        base_id = 1752,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = weapon_ranks(1.0, {
            { 1,  1752,  1, 45,  3 },
            { 2,  1757,  6, 45,  6 },
            { 3,  1758, 14, 45, 10 },
            { 4,  1759, 22, 45, 15 },
            { 5,  1760, 30, 45, 22 },
            { 6,  8621, 38, 45, 33 },
            { 7, 11293, 46, 45, 52 },
            { 8, 11294, 54, 45, 68 },
        }, { normalized = true }),
    },
    {
        key = "backstab",
        base_id = 53,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = weapon_ranks(1.5, {
            { 1,    53,  4, 60,  10 },
            { 2,  2589, 12, 60,  20 },
            { 3,  2590, 20, 60,  32 },
            { 4,  2591, 28, 60,  46 },
            { 5,  8721, 36, 60,  60 },
            { 6, 11279, 44, 60,  90 },
            { 7, 11280, 52, 60, 110 },
            { 8, 11281, 60, 60, 140 },
            { 9, 25300, 60, 60, 150 },
        }, { normalized = true }),
    },
    {
        key = "mutilate",
        base_id = 399956,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1,  399956, 40, 60, 44 },
                { 2, 1241582, 50, 60, 63 },
                { 3, 1241584, 60, 60, 88 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on live 1.60.1 WCL (4ZfB9baRrH1qMNv6, 致勝 至盜): MH + penalized OH normalized weapon + full flat each, +50% if poisoned.
                        { kind = "direct", school = SCHOOL.PHYSICAL, weapon_pct = 1.0, flat = r[5], normalized = true },
                        { kind = "direct", school = SCHOOL.PHYSICAL, weapon_pct = 1.0, flat = r[5], normalized = true, hand = "oh", full_oh = false },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "hemorrhage",
        base_id = 16511,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = {
            {
                rank = 1, id = 16511, lvl_req = 30, lvl_max = 60,
                cast_time = 0, cost = 35,
                components = {
                    {
                        kind = "direct", school = SCHOOL.PHYSICAL, normalized = true, flat = 0,
                        weapon_pct_fn = function(st) return st.mh_is_dagger and 2.10 or 1.45 end,
                    },
                },
            },
        },
    },
    {
        key = "ghostly_strike",
        base_id = 14278,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_cd = true,
        gcd = 1.0,
        ranks = {
            {
                rank = 1, id = 14278, lvl_req = 20, lvl_max = 60,
                cast_time = 0, cost = 40,
                components = {
                    {
                        kind = "direct", school = SCHOOL.PHYSICAL, normalized = true, flat = 0,
                        weapon_pct_fn = function(st) return st.mh_is_dagger and 1.80 or 1.25 end,
                    },
                },
            },
        },
    },
    {
        key = "ambush",
        base_id = 8676,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = weapon_ranks(2.5, {
            { 1,  8676, 18, 60,  28 },
            { 2,  8724, 26, 60,  40 },
            { 3,  8725, 34, 60,  50 },
            { 4, 11267, 42, 60,  74 },
            { 5, 11268, 50, 60,  92 },
            { 6, 11269, 58, 60, 116 },
        }, { normalized = true, no_active_defense = true }),
    },
    {
        key = "shank",
        base_id = 1329283,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_cd = true,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1, 1329283, 24, 5 },
                { 2, 1329549, 44, 5 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on live 1.60.1 raid log (Home): single off-hand hit at 50% of penalized OH swing, always hits.
                        { kind = "direct", school = SCHOOL.PHYSICAL, weapon_pct = 0.5, flat = 0, normalized = false, hand = "oh", full_oh = false, always_hit = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "riposte",
        base_id = 14251,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_cd = true,
        gcd = 1.0,
        ranks = weapon_ranks(1.5, {
            { 1, 14251, 20, 10, 0 },
        }, { normalized = false }),
    },
    {
        key = "gouge",
        base_id = 1776,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_cd = true,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1,  1776,  6, 45, 10 },
                { 2,  1777, 18, 45, 20 },
                { 3,  8629, 32, 45, 32 },
                { 4, 11285, 46, 45, 55 },
                { 5, 11286, 60, 45, 75 },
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
    {
        key = "garrote",
        base_id = 703,
        tab = "energy",
        power_type = POWER.ENERGY,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                { 1,   703, 14, 50,  28 },
                { 2,  8631, 22, 50,  40 },
                { 3,  8632, 30, 50,  55 },
                { 4,  8633, 38, 50,  70 },
                { 5, 11289, 46, 50,  87 },
                { 6, 11290, 54, 50, 109 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "periodic", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], ap_coef = 0.03, tick_time = 3.0, dur = 18.0, is_bleed = true, ignores_armor = true, no_active_defense = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "eviscerate",
        base_id = 2098,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_finisher = true,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, cost, min, max, per_cp }
                { 1,  2098,  1, 35,  1,   5,   6 },
                { 2,  6760,  8, 35,  3,  13,  12 },
                { 3,  6761, 16, 35,  6,  22,  21 },
                { 4,  6762, 24, 35, 11,  33,  34 },
                { 5,  8623, 32, 35, 17,  50,  50 },
                { 6,  8624, 40, 35, 25,  74,  79 },
                { 7, 11299, 48, 35, 38, 113, 122 },
                { 8, 11300, 56, 35, 54, 161, 168 },
                { 9, 31016, 60, 35, 60, 180, 189 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on live 1.60.1 raid log (Home): 0.03 * CP * AP scaling, mitigated by physical armor.
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[6], per_cp = r[7], per_cp_ap_coef = 0.03 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "rupture",
        base_id = 1943,
        tab = "energy",
        power_type = POWER.ENERGY,
        is_finisher = true,
        gcd = 1.0,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, cost, base_tick, per_cp_tick }
                { 1,  1943, 20, 25,  6, 1.39 },
                { 2,  8639, 28, 25,  8, 2.10 },
                { 3,  8640, 36, 25, 13, 2.80 },
                { 4, 11273, 44, 25, 19, 3.49 },
                { 5, 11274, 52, 25, 26, 4.89 },
                { 6, 11275, 60, 25, 41, 5.58 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        {
                            kind = "periodic", school = SCHOOL.PHYSICAL,
                            min = r[5], max = r[5], per_cp = r[6],
                            coef_by_cp = { 0.01, 0.02, 0.03, 0.03, 0.03 },
                            tick_time = 2.0, dur = 6.0, per_cp_dur = 2.0,
                            is_bleed = true, ignores_armor = true,
                        },
                    },
                }
            end
            return out
        end)(),
    },
}

local IMP_EVIS_PCT  = { 0.07, 0.13, 0.20 }
local IMP_SS_COST   = { 3, 5 }

local LETHALITY_SPELLS = {
    backstab = true, mutilate = true, ghostly_strike = true,
    sinister_strike = true, gouge = true, hemorrhage = true,
}

local OPPORTUNITY_DIRECT = {
    backstab = true, mutilate = true, ambush = true,
}

function Rogue.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Assassination
    if (t.improved_bleeds or 0) > 0 then
        if k == "rupture" then
            mods.extra_dur = mods.extra_dur + 6.0
        elseif k == "garrote" then
            mods.extra_dur = mods.extra_dur + 9.0
        end
    end

    local leth = t.lethality or 0
    if leth > 0 and LETHALITY_SPELLS[k] then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.10 * leth
    end

    -- Combat
    local iev = t.improved_evis or 0
    if iev > 0 and k == "eviscerate" then
        mods.direct_mul = mods.direct_mul * (1.0 + (IMP_EVIS_PCT[iev] or 0))
    end

    local iss = t.improved_ss or 0
    if iss > 0 and (k == "sinister_strike" or k == "hemorrhage") then
        mods.cost_flat = mods.cost_flat - (IMP_SS_COST[iss] or 0)
    end

    local ibs = t.improved_backstab or 0
    if ibs > 0 then
        if k == "backstab" then
            mods.crit_add = mods.crit_add + 0.10 * ibs
        elseif k == "mutilate" then
            mods.crit_add = mods.crit_add + 0.05 * ibs
        end
    end

    local prec = t.precision or 0
    if prec > 0 then
        mods.phys_hit_add = mods.phys_hit_add + 0.01 * prec
    end

    if (t.evis_cost or 0) > 0 and k == "eviscerate" then
        mods.cost_flat = mods.cost_flat - 15
    end

    local agg = t.aggression or 0
    if agg > 0 and (k == "sinister_strike" or k == "eviscerate") then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.10 * agg)
    end

    local dws = t.dual_wield_spec or 0
    if dws > 0 then
        mods.oh_mod = mods.oh_mod + 0.50 * dws
    end

    local ms = t.mace_spec or 0
    if ms > 0 and state.mh_subclass == 4 then
        mods.armor_pen_pct = mods.armor_pen_pct + 0.03 * ms
    end

    -- Subtlety
    local opp = t.opportunity or 0
    if opp > 0 then
        if OPPORTUNITY_DIRECT[k] then
            mods.direct_mul = mods.direct_mul * (1.0 + 0.04 * opp)
        elseif k == "garrote" then
            mods.periodic_mul = mods.periodic_mul * (1.0 + 0.04 * opp)
        end
    end

    local dd = t.dirty_deeds or 0
    if dd > 0 and k == "garrote" then
        mods.cost_flat = mods.cost_flat - 10 * dd
    end

    local iamb = t.improved_ambush or 0
    if iamb > 0 and k == "ambush" then
        mods.crit_add = mods.crit_add + 0.15 * iamb
    end

    local sb = t.serrated_blades or 0
    if sb > 0 then
        mods.armor_pen_pct = mods.armor_pen_pct + 0.03 * sb
        if k == "rupture" then
            mods.periodic_mul = mods.periodic_mul * (1.0 + 0.10 * sb)
        end
    end
end

Rogue.omitted_notes = {
    energy = "Relentless Strikes / Ruthlessness / Seal Fate refunds, Slice and Dice, Blade Flurry, Adrenaline Rush, Cold Blood, poisons, Hemorrhage debuff charges.",
}

function Rogue.GetTabNotes(tab_id, state)
    if tab_id ~= "energy" or not state then return nil end
    local out = {}
    if state.mh_is_dagger then
        out[#out + 1] = { text = "Dagger equipped: Hemorrhage (210%) & Ghostly Strike (180%) dagger scaling active." }
    end
    return out
end

Rogue.variants = {
    {
        id = "poisoned",
        tag = "Poison",
        label = "Poisoned Target (Mutilate)",
        description = "+50% Mutilate damage against a poisoned target.",
        applies_to = function(spell)
            return spell.key == "mutilate"
        end,
        apply = function(mods)
            mods.all_dmg_mul = mods.all_dmg_mul * 1.50
        end,
    },
}
