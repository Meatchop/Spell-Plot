-- WoW Forever (16001 / Camelot) Warrior spell, talent, and stance definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks.

local _, ns = ...
if ns.GetPlayerClass() ~= "WARRIOR" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Warrior = {}
ns.ClassModules.WARRIOR = Warrior

-- Forever C_Traits node IDs for combat-relevant Warrior talents.
Warrior.talents = {
    -- Arms
    improved_heroic_strike = 105958, -- -1/2/3 Rage on Heroic Strike
    improved_rend          = 105956, -- +12/23/35% Rend bleed damage
    improved_overpower     = 105952, -- +25/50% Overpower crit
    deep_wounds            = 105950, -- +20/40/60% weapon avg damage bleed on melee crit
    two_handed_spec        = 105948, -- +2/4/6% physical damage with a 2H weapon equipped
    impale                 = 105947, -- +10/20% crit damage bonus on yellow abilities (2.0x -> 2.2x)
    mace_spec              = 105944, -- -3/6/9/12/15% target armor with 1H/2H Mace or Staff
    improved_slam          = 110858, -- -0.25/0.50s Slam cast time & GCD

    -- Fury
    dual_wield_spec        = 105933, -- +5/10/15/20/25% off-hand weapon damage
    improved_execute       = 105932, -- -3/5 Rage on Execute

    -- Protection
    improved_revenge       = 105969, -- +20/40/60% Revenge damage
    improved_thunder_clap  = 105972, -- -2/4/6 Rage on Thunder Clap
    focused_rage           = 105961, -- -1/2/3 Rage on all Rage abilities
    one_handed_spec        = 105962, -- +2/4/6/8/10% physical damage with a Shield equipped
}

local weapon_ranks = ns.MakeWeaponRanks

-- All obtainable evaluable Forever Warrior Rage abilities.
Warrior.spells = {
    {
        key = "heroic_strike",
        base_id = 78,
        tab = "rage",
        power_type = POWER.RAGE,
        is_on_next_attack = true,
        gcd = 0,
        ranks = weapon_ranks(1.0, {
            { 1,    78,  1, 15,  11 },
            { 2,   284,  8, 15,  21 },
            { 3,   285, 16, 15,  32 },
            { 4,  1608, 24, 15,  44 },
            { 5, 11564, 32, 15,  58 },
            { 6, 11565, 40, 15,  80 },
            { 7, 11566, 48, 15, 111 },
            { 8, 11567, 56, 15, 138 },
            { 9, 25286, 60, 15, 157 },
        }, { normalized = false }),
    },
    {
        key = "cleave",
        base_id = 845,
        tab = "rage",
        power_type = POWER.RAGE,
        is_on_next_attack = true,
        gcd = 0,
        ranks = weapon_ranks(1.0, {
            { 1,   845, 20, 20,  5 },
            { 2,  7369, 30, 20, 10 },
            { 3, 11608, 40, 20, 18 },
            { 4, 11609, 50, 20, 32 },
            { 5, 20569, 60, 20, 50 },
        }, { normalized = false, max_target = 2 }),
    },
    {
        key = "mortal_strike",
        base_id = 12294,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.5, {
            { 1, 12294, 40, 30,  85 },
            { 2, 21551, 48, 30, 110 },
            { 3, 21552, 54, 30, 135 },
            { 4, 21553, 60, 30, 160 },
        }, { normalized = true }),
    },
    {
        key = "bloodthirst",
        base_id = 23881,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1, 23881, 40, 30, 30 },
                { 2, 23892, 48, 30, 37 },
                { 3, 23893, 54, 30, 43 },
                { 4, 23894, 60, 30, 48 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], ap_coef = 0.45 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "whirlwind",
        base_id = 1680,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = {
            {
                rank = 1, id = 1680, lvl_req = 36, lvl_max = 60,
                cast_time = 0, cost = 25,
                components = {
                    -- Hits up to 4 targets with MH (plus OH when dual-wielding)
                    { kind = "direct", school = SCHOOL.PHYSICAL, weapon_pct = 1.0, flat = 0, normalized = true, max_target = 4 },
                    { kind = "direct", school = SCHOOL.PHYSICAL, weapon_pct = 1.0, flat = 0, normalized = true, hand = "oh", max_target = 4 },
                },
            },
        },
    },
    {
        key = "slam",
        base_id = 1240193,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.0, {
            { 1, 1240193, 20, 15, 16, 1.5 },
            { 2,    1464, 30, 15, 32, 1.5 },
            { 3,    8820, 38, 15, 43, 1.5 },
            { 4,   11604, 46, 15, 68, 1.5 },
            { 5,   11605, 54, 15, 87, 1.5 },
        }, { normalized = false }),
    },
    {
        key = "overpower",
        base_id = 7384,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(1.0, {
            { 1,  7384, 12, 5,  5 },
            { 2,  7887, 28, 5, 15 },
            { 3, 11584, 44, 5, 25 },
            { 4, 11585, 60, 5, 35 },
        }, { normalized = true, no_active_defense = true }),
    },
    {
        key = "revenge",
        base_id = 6572,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1,  6572, 14, 5,  20,  24 },
                { 2,  6574, 24, 5,  31,  37 },
                { 3,  7379, 34, 5,  43,  53 },
                { 4, 11600, 44, 5,  73,  91 },
                { 5, 11601, 54, 5, 109, 133 },
                { 6, 25288, 60, 5, 138, 168 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[6], ap_coef = 0.25 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "shield_slam",
        base_id = 23922,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1, 23922, 40, 20, 421, 439 },
                { 2, 23923, 48, 20, 494, 516 },
                { 3, 23924, 54, 20, 567, 593 },
                { 4, 23925, 60, 20, 640, 670 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[6], block_value_coef = 1.0 },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "execute",
        base_id = 5308,
        tab = "rage",
        power_type = POWER.RAGE,
        gcd = 1.5,
        -- Evaluated at base 15 Rage cost (minimum threshold); extra rage dump adds 3/6/9/10/10 per Rage.
        ranks = (function()
            local rows = {
                { 1,  5308, 24, 15, 125 },
                { 2, 20658, 32, 15, 200 },
                { 3, 20660, 40, 15, 325 },
                { 4, 20661, 48, 15, 450 },
                { 5, 20662, 56, 15, 600 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], always_hit = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "rend",
        base_id = 772,
        tab = "rage",
        power_type = POWER.RAGE,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1,   772,  4, 10,  5,  9 },
                { 2,  6546, 10, 10,  7, 12 },
                { 3,  6547, 20, 10,  9, 15 },
                { 4,  6548, 30, 10, 11, 18 },
                { 5, 11572, 40, 10, 14, 21 },
                { 6, 11573, 50, 10, 18, 21 },
                { 7, 11574, 60, 10, 21, 21 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        -- Verified on live 1.60.1 WCL (YaFMBAL2fnVg9T4G, Bob Bober & h8fJLMNpF67Py9ax, Jagdpanzer Abrams):
                        -- hidden 0.02 * AP per tick (0.14 * AP over 7 ticks), dynamic AP, ignores armor, 2.20x Impale crit.
                        { kind = "periodic", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], ap_coef = 0.02, tick_time = 3.0, dur = r[6], is_bleed = true, ignores_armor = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "thunder_clap",
        base_id = 6343,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1,  6343,  6, 20,  10 },
                { 2,  8198, 18, 20,  23 },
                { 3,  8204, 28, 20,  37 },
                { 4,  8205, 38, 20,  55 },
                { 5, 11580, 48, 20,  82 },
                { 6, 11581, 58, 20, 103 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
                    cast_time = 0, cost = r[4],
                    components = {
                        { kind = "direct", school = SCHOOL.PHYSICAL, min = r[5], max = r[5], max_target = 4, no_active_defense = true },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "spearing_strike",
        base_id = 1310222,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = weapon_ranks(0.75, {
            { 1, 1310222, 1, 0, 0 },
        }, { normalized = true }),
    },
    {
        key = "victory_rush",
        base_id = 402927,
        tab = "rage",
        power_type = POWER.RAGE,
        is_cd = true,
        gcd = 1.5,
        ranks = {
            {
                rank = 1, id = 402927, lvl_req = 20, lvl_max = 60,
                cast_time = 0, cost = 0,
                components = {
                    -- Verified on live 1.60.1 WCL (h8fJLMNpF67Py9ax, Frank Zetank & Jagdpanzer Abrams): pure 0.15 * AP, mitigated by armor.
                    { kind = "direct", school = SCHOOL.PHYSICAL, min = 0, max = 0, ap_coef = 0.15 },
                },
            },
        },
    },
    {
        key = "hamstring",
        base_id = 1715,
        tab = "rage",
        power_type = POWER.RAGE,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                { 1, 1715,  8, 10,  5 },
                { 2, 7372, 32, 10, 18 },
                { 3, 7373, 54, 10, 45 },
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

local IMP_REND_PCT      = { 0.12, 0.23, 0.35 }
local IMP_EXECUTE_COST  = { 3, 5 }
local MACE_SUBCLASSES   = { [4] = true, [5] = true, [10] = true } -- 1H Mace, 2H Mace, Staff

local DEEP_WOUNDS_SPELLS = {
    heroic_strike = true, cleave = true, mortal_strike = true, bloodthirst = true,
    whirlwind = true, slam = true, overpower = true, revenge = true,
    shield_slam = true, execute = true, spearing_strike = true, victory_rush = true,
    hamstring = true,
}

function Warrior.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Arms
    local ihs = t.improved_heroic_strike or 0
    if ihs > 0 and k == "heroic_strike" then
        mods.cost_flat = mods.cost_flat - ihs
    end

    local ir = t.improved_rend or 0
    if ir > 0 and k == "rend" then
        mods.periodic_mul = mods.periodic_mul * (1.0 + (IMP_REND_PCT[ir] or 0))
    end

    local iop = t.improved_overpower or 0
    if iop > 0 and k == "overpower" then
        mods.crit_add = mods.crit_add + 0.25 * iop
    end

    local ths = t.two_handed_spec or 0
    if ths > 0 and state.mh_is_2h then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * ths)
    end

    local imp = t.impale or 0
    if imp > 0 then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.10 * imp
    end

    local ms = t.mace_spec or 0
    if ms > 0 and state.mh_subclass and MACE_SUBCLASSES[state.mh_subclass] then
        mods.armor_pen_pct = mods.armor_pen_pct + 0.03 * ms
    end

    local islm = t.improved_slam or 0
    if islm > 0 and k == "slam" then
        mods.cast_flat = mods.cast_flat - 0.25 * islm
        mods.gcd_flat = mods.gcd_flat - 0.25 * islm
    end

    -- Fury
    local dws = t.dual_wield_spec or 0
    if dws > 0 then
        mods.oh_mod = mods.oh_mod + 0.05 * dws
    end

    local iex = t.improved_execute or 0
    if iex > 0 and k == "execute" then
        mods.cost_flat = mods.cost_flat - (IMP_EXECUTE_COST[iex] or 0)
    end

    -- Protection
    local irev = t.improved_revenge or 0
    if irev > 0 and k == "revenge" then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.20 * irev)
    end

    local itc = t.improved_thunder_clap or 0
    if itc > 0 and k == "thunder_clap" then
        mods.cost_flat = mods.cost_flat - 2 * itc
    end

    local fr = t.focused_rage or 0
    if fr > 0 and k ~= "spearing_strike" and k ~= "victory_rush" then
        mods.cost_flat = mods.cost_flat - fr
    end

    local ohs = t.one_handed_spec or 0
    if ohs > 0 and state.has_shield then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * ohs)
    end

    -- Active Stance: Defensive Stance (shapeshift form 2) reduces damage dealt by 10%
    if state.shapeshift_form == 2 then
        mods.all_dmg_mul = mods.all_dmg_mul * 0.90
    end

    -- Deep Wounds passive: triggers on melee crits for 20/40/60% of base MH weapon avg over 12s (0 AP scaling).
    -- Verified on live 1.60.1 WCL (h8fJLMNpF67Py9ax, Jagdpanzer Abrams & Frank Zetank): Crusader (+220 AP) does not scale DW.
    local dw = t.deep_wounds or 0
    if dw > 0 and DEEP_WOUNDS_SPELLS[k] then
        local dw_share = 0.20 * dw
        mods.extra_components = mods.extra_components or {}
        mods.extra_components[#mods.extra_components + 1] = {
            kind = "periodic",
            school = SCHOOL.PHYSICAL,
            on_crit_only = true,
            is_bleed = true,
            ignores_armor = true,
            ignores_mods = true,
            tick_time = 12.0,
            dur = 12.0,
            flat_fn = function(st)
                return dw_share * (st.mh_base_avg or 0)
            end,
        }
    end
end

Warrior.omitted_notes = {
    rage = "Unbridled Wrath rage refunds, Flurry, Enrage, Death Wish, Recklessness, Sweeping Strikes, white-swing opportunity cost on HS/Cleave.",
}

function Warrior.GetTabNotes(tab_id, state)
    if tab_id ~= "rage" or not state then return nil end
    local out = {}
    out[#out + 1] = { text = "Heroic Strike / Cleave use MH swing speed & total hit damage; Execute evaluates at base 15 Rage." }
    if state.shapeshift_form == 2 then
        out[#out + 1] = { text = "Defensive Stance active: -10% damage dealt.", r = 1.0, g = 0.80, b = 0.45 }
    end
    if state.has_oh_weapon then
        out[#out + 1] = { text = "Dual-wielding detected: Whirlwind includes off-hand hit." }
    end
    if state.talents and (state.talents.deep_wounds or 0) > 0 then
        out[#out + 1] = { text = string.format("Deep Wounds (%d%% base MH weapon avg on melee crit) is included.", state.talents.deep_wounds * 20) }
    end
    return out
end

Warrior.variants = {}
