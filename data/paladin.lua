-- WoW Forever (16001 / Camelot) Paladin spell, talent, and proc-variant definitions.
-- Seeded from Forever build 1.60.1.71619.
-- Cost, cast time, and learned status are read live from WoW APIs out of combat;
-- the values below serve as clean fallbacks.

local _, ns = ...
if ns.GetPlayerClass() ~= "PALADIN" then
    return
end

local SCHOOL = ns.SCHOOL
local POWER  = ns.POWER

local Paladin = {}
ns.ClassModules.PALADIN = Paladin

-- Persistent pre-combat Paladin auras checked out of combat only.
Paladin.auras = {
    sanctity_aura = 20218, -- +10% Holy damage
}

-- Forever C_Traits node IDs for combat/healing-relevant Paladin talents.
Paladin.talents = {
    -- Holy
    healing_light        = 105333, -- +4/8/12% Holy Light, Flash of Light, Holy Shock healing
    illumination         = 105329, -- 20/40/60/80/100% chance on HL/FoL/HS heal crit to refund 70% base mana
    purifying_power      = 105704, -- -20/40% mana cost on Hammer of Wrath, Holy Wrath, Consecration, Exorcism
    guided_by_light      = 105324, -- +4/8% hit on Holy damage spells & Holy Strike (ability-scoped, not in sheet)
    infusion_of_light    = 110873, -- Proc variant: -0.5/1.0s Holy Light cast time for 15s after HS/FoL crit
    boundless_light      = 113631, -- Proc variant: +15/30% Holy Shock heal crit when target lacks Oath of Light
    holy_power_crit_mod  = 105321, -- +10/20/30/40/50% Holy healing crit bonus (1.5x -> 1.75x at 5/5)

    -- Protection
    precision            = 105638, -- +1/2/3% melee hit (spell hit is already in GetSpellHitModifier)

    -- Retribution
    benediction          = 105706, -- -2/4/6/8/10% mana cost on Holy Strike, Holy Shock, Consecration, Exorcism
    improved_holy_strike = 105700, -- +20% Holy Strike damage
    two_handed_spec      = 105697, -- +2/4/6% physical & spell damage with a 2H weapon equipped
    sheath_of_light      = 110882, -- -0.2s/pt cast on Hammer of Wrath (Int->SP is already in GetSpellBonusDamage)
}

local direct_ranks   = ns.MakeDirectRanks
local periodic_ranks = ns.MakePeriodicRanks

-- All obtainable evaluable Forever Paladin spells across Healing and Damage.
Paladin.spells = {
    -----------------------------------------------------------------------
    -- HEALING (Mana)
    -----------------------------------------------------------------------
    {
        key = "holy_light",
        base_id = 635,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1,   635,  1,  5, 2.5,  35,   39,   47, 0.714, 0.8 },
            { 2,   639,  6, 11, 2.5,  60,   76,   90, 0.714, 1.1 },
            { 3,   647, 14, 19, 2.5, 110,  142,  168, 0.714, 1.7 },
            { 4,  1026, 22, 27, 2.5, 190,  267,  307, 0.714, 2.4 },
            { 5,  1042, 30, 35, 2.5, 275,  425,  479, 0.714, 3.1 },
            { 6,  3472, 38, 43, 2.5, 365,  610,  682, 0.714, 3.8 },
            { 7, 10328, 46, 51, 2.5, 465,  850,  948, 0.714, 4.6 },
            { 8, 10329, 54, 59, 2.5, 580, 1151, 1283, 0.714, 5.2 },
            { 9, 25292, 60, 65, 2.5, 660, 1495, 1665, 0.714, 5.8 },
        }),
    },
    {
        key = "flash_of_light",
        base_id = 19750,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 19750, 20, 25, 1.5,  35,  43,  49, 0.429, 1.0 },
            { 2, 19939, 26, 31, 1.5,  50,  62,  70, 0.429, 1.3 },
            { 3, 19940, 34, 39, 1.5,  70,  95, 107, 0.429, 1.6 },
            { 4, 19941, 42, 47, 1.5,  90, 142, 160, 0.429, 1.9 },
            { 5, 19942, 50, 55, 1.5, 115, 210, 236, 0.429, 2.2 },
            { 6, 19943, 58, 63, 1.5, 140, 286, 320, 0.429, 2.6 },
        }),
    },
    {
        key = "holy_shock_heal",
        base_id = 1311606,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 1311606, 30, 60, 0, 160, 264, 284, 0.429, 0 },
            { 2,   20473, 40, 60, 0, 225, 360, 388, 0.429, 0 },
            { 3,   20929, 48, 60, 0, 275, 531, 573, 0.429, 0 },
            { 4,   20930, 56, 60, 0, 325, 738, 798, 0.429, 0 },
        }),
    },
    {
        key = "lights_vigil",
        base_id = 1310911,
        tab = "heal",
        power_type = POWER.MANA,
        is_heal = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, true, {
            { 1, 1310911, 40, 49, 1.5,  585, 315, 333, 0.143, 1.2 },
            { 2, 1311590, 50, 59, 1.5,  800, 473, 501, 0.143, 1.5 },
            { 3, 1311595, 60, 69, 1.5, 1070, 684, 724, 0.143, 1.8 },
        }, { max_target = 5 }),
    },

    -----------------------------------------------------------------------
    -- DAMAGE (Mana: Retribution / Protection / Shockadin)
    -----------------------------------------------------------------------
    {
        key = "holy_strike",
        base_id = 679,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = (function()
            local rows = {
                -- { rank, id, lvl_req, lvl_max, cost, wpct, fmin, fmax }
                { 1,   679,  6, 11,  5, 0.25, 11,  14 },
                { 2,   678, 12, 17,  9, 0.29, 15,  19 },
                { 3,  1866, 20, 25, 12, 0.32, 17,  21 },
                { 4,   680, 28, 33, 14, 0.36, 21,  27 },
                { 5,  2495, 36, 41, 16, 0.39, 27,  35 },
                { 6,  5569, 44, 49, 17, 0.43, 46,  60 },
                { 7, 10332, 52, 57, 19, 0.46, 60,  77 },
                { 8, 10333, 60, 65, 20, 0.50, 81, 105 },
            }
            local out = {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
                    cast_time = 0, cost = r[5],
                    components = {
                        -- Holy melee strike: uses normalized MH weapon + melee hit/crit, ignores armor
                        {
                            kind = "direct", school = SCHOOL.HOLY,
                            is_melee = true, normalized = true,
                            weapon_pct = r[6], flat_min = r[7], flat_max = r[8],
                        },
                    },
                }
            end
            return out
        end)(),
    },
    {
        key = "exorcism",
        base_id = 879,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1,   879, 20, 25, 0,  85,  74,  84, 0.429, 1.2 },
            { 2,  5614, 28, 33, 0, 135, 132, 150, 0.429, 1.6 },
            { 3,  5615, 36, 41, 0, 180, 190, 214, 0.429, 2.0 },
            { 4, 10312, 44, 49, 0, 235, 274, 308, 0.429, 2.4 },
            { 5, 10313, 52, 57, 0, 285, 363, 405, 0.429, 2.8 },
            { 6, 10314, 60, 65, 0, 345, 475, 529, 0.429, 3.2 },
        }),
    },
    {
        key = "consecration",
        base_id = 26573,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = periodic_ranks(SCHOOL.HOLY, false, 1.0, math.huge, {
            { 1, 26573, 20, 60, 0, 135,  6, 0.042, 8 },
            { 2, 20116, 30, 60, 0, 235, 10, 0.042, 8 },
            { 3, 20922, 40, 60, 0, 320, 17, 0.042, 8 },
            { 4, 20923, 50, 60, 0, 435, 28, 0.042, 8 },
            { 5, 20924, 60, 60, 0, 565, 39, 0.042, 8 },
        }),
    },
    {
        key = "hammer_of_wrath",
        base_id = 24275,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.0,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1, 24275, 44, 49, 1.0, 295, 274, 302, 0.429, 2.4 },
            { 2, 24274, 52, 57, 1.0, 360, 369, 407, 0.429, 2.7 },
            { 3, 24239, 60, 65, 1.0, 425, 474, 522, 0.429, 3.1 },
        }),
    },
    {
        key = "holy_wrath",
        base_id = 2812,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1,  2812, 50, 54, 2.0, 645, 362, 428, 0.190, 1.6 },
            { 2, 10318, 60, 64, 2.0, 805, 490, 576, 0.190, 1.9 },
        }, { max_target = math.huge }),
    },
    {
        key = "holy_shock_dmg",
        base_id = 1311606,
        tab = "damage",
        power_type = POWER.MANA,
        is_cd = true,
        gcd = 1.5,
        ranks = direct_ranks(SCHOOL.HOLY, false, {
            { 1, 1311606, 30, 60, 0, 160, 129, 139, 0.429, 0 },
            { 2,   20473, 40, 60, 0, 225, 175, 189, 0.429, 0 },
            { 3,   20929, 48, 60, 0, 275, 248, 268, 0.429, 0 },
            { 4,   20930, 56, 60, 0, 325, 334, 362, 0.429, 0 },
        }),
    },
}

local PURIFYING_SPELLS = {
    hammer_of_wrath = true, holy_wrath = true, consecration = true, exorcism = true,
}

local GUIDED_SPELLS = {
    holy_shock_dmg = true, holy_wrath = true, consecration = true,
    holy_strike = true, exorcism = true,
}

local BENEDICTION_SPELLS = {
    holy_strike = true, holy_shock_heal = true, holy_shock_dmg = true,
    consecration = true, exorcism = true,
}

local ILLUMINATION_CHANCE = { 0.20, 0.40, 0.60, 0.80, 1.00 }
local INFUSION_CAST_FLAT  = { -0.50, -1.00 }
local BOUNDLESS_CRIT      = { 0.15, 0.30 }

function Paladin.ApplyModifiers(mods, spell, state)
    local t = state.talents or {}
    local k = spell.key

    -- Holy
    local is_single_heal = (k == "holy_light" or k == "flash_of_light" or k == "holy_shock_heal")
    local hl = t.healing_light or 0
    if hl > 0 and is_single_heal then
        mods.direct_mul = mods.direct_mul * (1.0 + 0.04 * hl)
    end

    local illum = t.illumination or 0
    if illum > 0 and is_single_heal then
        mods.crit_mana_refund_pct = mods.crit_mana_refund_pct + (ILLUMINATION_CHANCE[illum] or 0) * 0.70
    end

    local pp = t.purifying_power or 0
    if pp > 0 and PURIFYING_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.20 * pp)
    end

    local gbl = t.guided_by_light or 0
    if gbl > 0 and GUIDED_SPELLS[k] then
        if k == "holy_strike" then
            mods.phys_hit_add = mods.phys_hit_add + 0.04 * gbl
        else
            mods.spell_hit_add = mods.spell_hit_add + 0.04 * gbl
        end
    end

    local hpcm = t.holy_power_crit_mod or 0
    if hpcm > 0 and spell.is_heal then
        mods.crit_bonus_mod = mods.crit_bonus_mod + 0.10 * hpcm
    end

    -- Protection
    local prec = t.precision or 0
    if prec > 0 then
        mods.phys_hit_add = mods.phys_hit_add + 0.01 * prec
    end

    -- Retribution
    local ben = t.benediction or 0
    if ben > 0 and BENEDICTION_SPELLS[k] then
        mods.cost_mul = mods.cost_mul * (1.0 - 0.02 * ben)
    end

    if (t.improved_holy_strike or 0) > 0 and k == "holy_strike" then
        mods.direct_mul = mods.direct_mul * 1.20
    end

    local ths = t.two_handed_spec or 0
    if ths > 0 and state.mh_is_2h and (not spell.is_heal) then
        mods.all_dmg_mul = mods.all_dmg_mul * (1.0 + 0.02 * ths)
    end

    local sol = t.sheath_of_light or 0
    if sol > 0 and k == "hammer_of_wrath" then
        mods.cast_flat = mods.cast_flat - 0.2 * sol
    end

    -- Persistent pre-combat Sanctity Aura
    if state.auras and state.auras.sanctity_aura and (not spell.is_heal) then
        mods.all_dmg_mul = mods.all_dmg_mul * 1.10
    end
end

Paladin.omitted_notes = {
    heal = "Divine Favor, Lay on Hands, Oath/Blessing of Light target buff, Seal procs.",
    damage = "Seals & Judgement (seal-dependent), Vengeance stacks, Retribution Aura, Holy Shield, Templar's Bulwark.",
}

function Paladin.GetTabNotes(tab_id, state)
    if not state then return nil end
    if tab_id == "heal" then
        local illum = (state.talents and state.talents.illumination) or 0
        if illum > 0 then
            local ch = math.floor((ILLUMINATION_CHANCE[illum] or 0) * 100 + 0.5)
            return { { text = string.format("Illumination (%d%% chance for 70%% base mana on crit) is included in HL/FoL/HS effective cost.", ch) } }
        end
    elseif tab_id == "damage" and state.auras and state.auras.sanctity_aura then
        return { { text = "Sanctity Aura active: +10% Holy damage." } }
    end
    return nil
end

Paladin.variants = {
    {
        id = "infusion_of_light",
        tag = "Infusion",
        label = "Infusion of Light (-0.5/1.0s Holy Light)",
        description = "Reduces Holy Light cast time by 0.5/1.0s for 15s after a Holy Shock or Flash of Light crit.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.infusion_of_light) or 0) <= 0 then
                return false
            end
            return spell.tab == "heal" and spell.key == "holy_light"
        end,
        apply = function(mods, _, state)
            local iol = (state.talents and state.talents.infusion_of_light) or 0
            if iol > 0 then
                mods.variant_cast_flat = mods.variant_cast_flat + (INFUSION_CAST_FLAT[iol] or 0)
            end
        end,
    },
    {
        id = "boundless_light",
        tag = "No Oath",
        label = "Boundless Light (No Oath of Light)",
        description = "+15/30% Holy Shock heal crit when target lacks Oath of Light.",
        applies_to = function(spell, state)
            if ((state.talents and state.talents.boundless_light) or 0) <= 0 then
                return false
            end
            return spell.tab == "heal" and spell.key == "holy_shock_heal"
        end,
        apply = function(mods, _, state)
            local bl = (state.talents and state.talents.boundless_light) or 0
            if bl > 0 then
                mods.crit_add = mods.crit_add + (BOUNDLESS_CRIT[bl] or 0)
            end
        end,
    },
}
