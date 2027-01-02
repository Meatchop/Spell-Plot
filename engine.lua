local _, ns = ...

local Engine = {}
ns.Engine = Engine

local math_min = math.min
local math_max = math.max
local math_floor = math.floor

local SCHOOL = ns.SCHOOL

-- WoW Forever healing downranking penalty (verified against 1.60.1 combat logs):
-- Full SP coefficient while (player_lvl - rank.lvl_max) <= 12;
-- -5% per level beyond 12, floored at 10%. Damage spells have no downrank penalty.
local function heal_downrank_mul(player_lvl, spell_lvl_max)
    local gap = player_lvl - (spell_lvl_max or player_lvl)
    if gap <= 12 then
        return 1.0
    end
    return math_max(0.10, 1.0 - 0.05 * (gap - 12))
end

-- Classic/Forever armor damage reduction formula.
local function armor_dr(armor, attacker_lvl)
    if not armor or armor <= 0 then
        return 0.0
    end
    local denom = armor + 400.0 + 85.0 * (attacker_lvl + 4.5 * math_max(0, attacker_lvl - 59))
    return math_max(0.0, math_min(0.75, armor / denom))
end

-- Classic/Forever base spell miss by (target_level - player_level):
-- +0: 4%, +1: 5%, +2: 6%, +3 Boss: 17% (0% hit-cap floor on WoW Forever).
local function spell_base_miss(lvl_diff)
    local d = lvl_diff or 3
    if d <= 0 then
        return math_max(0.01, 0.04 + d * 0.01)
    elseif d == 1 then
        return 0.05
    elseif d == 2 then
        return 0.06
    else
        return math_min(0.99, 0.17 + (d - 3) * 0.11)
    end
end

local function phys_base_miss(lvl_diff)
    local gap = (lvl_diff or 3) * 5
    if gap >= 11 then
        return 0.05 + gap * 0.002 + (gap - 10) * 0.002
    end
    return math_max(0.0, 0.05 + gap * 0.001)
end

function Engine.GetSpellBaseMiss(lvl_diff)
    return spell_base_miss(lvl_diff)
end

function Engine.GetPhysBaseMiss(lvl_diff)
    return phys_base_miss(lvl_diff)
end

-- Geometric sum for multi-target scaling across a component's target range [min_target, max_target].
-- Single-target (N=1) and multi-target (N>1) both run through the exact same function.
local function component_target_multiplier(comp, target_count, extra_jumps)
    local t_min = comp.min_target or 1
    local t_max = comp.max_target or 1
    if extra_jumps and extra_jumps ~= 0 and t_max ~= math.huge then
        t_max = math_max(1, t_max + extra_jumps)
    end
    local hits = math_max(0, math_min(target_count, t_max) - t_min + 1)
    if hits <= 0 then
        return 0.0, 0
    end
    local falloff = comp.falloff or 1.0
    if falloff == 1.0 then
        return hits, hits
    end
    local total = 0.0
    local term = 1.0
    for _ = 1, hits do
        total = total + term
        term = term * falloff
    end
    return total, hits
end

-- Resolves per-spell modifiers from class talents, active pre-combat forms, and optional proc variant state.
local function collect_modifiers(class_mod, spell, state, variant)
    local mods = {
        direct_mul = 1.0,
        periodic_mul = 1.0,
        all_dmg_mul = 1.0,
        base_mul = 1.0,
        direct_flat = 0.0,
        periodic_flat = 0.0,
        extra_sp = 0.0,
        extra_coef = 0.0,
        crit_add = 0.0,
        crit_bonus_mod = 0.0, -- fractional increase to crit bonus (e.g. 1.0 turns 1.5x -> 2.0x; 0.2 turns 2.0x -> 2.2x)
        on_crit_bonus_pct = 0.0, -- extra fraction of crit value triggered on crit (e.g. Mage Ignite 0.40, Priest Divine Aegis 0.15)
        crit_mana_refund_pct = 0.0, -- expected fraction of base mana refunded on crit (e.g. Illumination, Master of Elements)
        cast_flat = 0.0,
        variant_cast_flat = 0.0, -- proc-variant flat cast delta applied even when live API cast_time is present
        gcd_flat = 0.0,
        cast_haste_extra = 1.0,
        cost_mul = 1.0,
        variant_cost_mul = 1.0, -- proc-variant cost multiplier applied after live/fallback cost (e.g. Arcane Blast stacks)
        cost_flat = 0.0,
        extra_dur = 0.0,
        extra_jumps = 0,
        tick_growth = 1.0,    -- geometric per-tick multiplier (e.g. Improved Mind Flay 1.18 / 1.35)
        oh_mod = 0.0,         -- Dual Wield Specialization OH bonus (e.g. +0.25 -> 0.5 * 1.25 = 0.625)
        armor_pen_pct = 0.0,  -- fractional target armor reduction (e.g. Warrior/Rogue Mace Spec, Serrated Blades)
        phys_hit_add = 0.0,
        ranged_hit_add = 0.0,
        spell_hit_add = 0.0,
        extra_components = nil,
    }

    if class_mod and class_mod.ApplyModifiers then
        class_mod.ApplyModifiers(mods, spell, state, variant)
    end

    if variant and variant.apply then
        variant.apply(mods, spell, state)
    end

    return mods
end

local function read_school_stat(tbl, s1, s2)
    if not tbl then return 0 end
    local v1 = tbl[s1] or 0
    if s2 then
        local v2 = tbl[s2] or 0
        if v2 > v1 then return v2 end
    end
    return v1
end

-- Evaluates one damage/heal component at both N=1 (single target) and N=aoe_targets.
local function eval_component(class_mod, comp, spell, rank, state, tab_def, mods, aoe_targets, opts)
    local is_absorb = comp.is_absorb or spell.is_absorb or false
    local is_heal = (not is_absorb) and (comp.is_heal or spell.is_heal or false)
    local is_ranged = comp.is_ranged or spell.is_ranged or false
    local is_phys = (comp.school == SCHOOL.PHYSICAL)
    local is_melee = comp.is_melee or (not is_ranged and (is_phys or comp.weapon_pct ~= nil or comp.weapon_pct_fn ~= nil))
    local is_periodic = (comp.kind == "periodic")
    local cp = spell.is_finisher and (tab_def.combo_points or 5) or 0

    -- Skip OH weapon components cleanly when not dual-wielding
    if comp.hand == "oh" and not state.has_oh_weapon then
        return {
            kind = comp.kind, expected_st = 0, expected_n = 0,
            crit = 0, hit = 1, dur = 0,
            max_target = comp.max_target or 1, min_target = comp.min_target or 1, hits_n = 0,
        }
    end

    -- Determine form AP & weapon base for physical/weapon abilities
    local form_hint = spell.form_hint
        or (class_mod and class_mod.form_hint_by_tab and class_mod.form_hint_by_tab[tab_def.id])
        or tab_def.form_hint
    local ap = is_ranged and (state.rap or state.ap or 0) or (state.ap or 0)
    local wpn_base, ap_speed
    local hand_scale = 1.0
    if form_hint == "bear" then
        ap = state.bear_ap or ap
        wpn_base = state.bear_paw_base or 0
        ap_speed = state.bear_speed or 2.5
    elseif form_hint == "cat" then
        ap = state.cat_ap or ap
        wpn_base = state.cat_paw_base or 0
        ap_speed = state.cat_speed or 1.0
    elseif is_ranged then
        wpn_base = state.ranged_base_avg or 0
        ap_speed = (comp.normalized == false) and (state.ranged_speed or 2.8) or (state.ranged_norm_speed or 2.8)
    elseif comp.hand == "oh" then
        wpn_base = state.oh_base_avg or 0
        ap_speed = comp.normalized and (state.oh_norm_speed or 2.4) or (state.oh_speed or 2.0)
        hand_scale = comp.full_oh and 1.0 or (0.5 * (1.0 + (mods.oh_mod or 0)))
    else
        wpn_base = state.mh_base_avg or 0
        ap_speed = comp.normalized and (state.mh_norm_speed or 2.4) or (state.mh_speed or 2.0)
    end

    -- 1. Base min/max value (per hit or per tick)
    local lvl_req = rank.lvl_req or 1
    local lvl_max = rank.lvl_max or state.level
    local lvl_gain = math_max(0, math_min(state.level - lvl_req, lvl_max - lvl_req))

    local eff_wpn_pct = comp.weapon_pct_fn and comp.weapon_pct_fn(state, spell, rank) or comp.weapon_pct
    local base_min, base_max
    if comp.flat_fn then
        local v = comp.flat_fn(state, spell, rank, mods)
        base_min, base_max = v, v
    elseif eff_wpn_pct then
        local flat_min = ((comp.flat_min or comp.flat or 0) + (comp.per_lvl or 0) * lvl_gain + (is_periodic and mods.periodic_flat or mods.direct_flat)) * mods.base_mul
        local flat_max = ((comp.flat_max or comp.flat or 0) + (comp.per_lvl or 0) * lvl_gain + (is_periodic and mods.periodic_flat or mods.direct_flat)) * mods.base_mul
        local flat = 0.5 * (flat_min + flat_max)
        local wpn_plus_ap = (wpn_base + (ap * ap_speed / 14.0)) * hand_scale
        local hit
        if comp.flat_after_pct then
            hit = wpn_plus_ap * eff_wpn_pct + flat
        else
            hit = (flat + wpn_plus_ap) * eff_wpn_pct
        end
        if comp.ap_coef and comp.ap_coef ~= 0 then
            hit = hit + ap * comp.ap_coef
        end
        base_min, base_max = hit, hit
    else
        local per_lvl_add = (comp.per_lvl or 0) * lvl_gain
        base_min = (comp.min or 0) + per_lvl_add
        base_max = (comp.max or comp.min or 0) + per_lvl_add

        if cp > 0 and comp.per_cp then
            base_min = base_min + comp.per_cp * cp
            base_max = base_max + comp.per_cp * cp
        end

        local flat_mod = is_periodic and mods.periodic_flat or mods.direct_flat
        base_min = (base_min + flat_mod) * mods.base_mul
        base_max = (base_max + flat_mod) * mods.base_mul

        -- Spell Power / Healing Power / Attack Power / Block Value scaling
        if is_heal then
            local coef = ((comp.coef or 0) + mods.extra_coef) * heal_downrank_mul(state.level, lvl_max)
            local eff_hp = (state.healing_power or 0) + mods.extra_sp
                + ((opts and opts.with_amplify_magic) and (ns.AMPLIFY_MAGIC_HEAL_POWER or 225) or 0)
            local bonus = eff_hp * coef
            base_min = base_min + bonus
            base_max = base_max + bonus
        elseif is_absorb then
            local coef = ((comp.coef or 0) + mods.extra_coef) * heal_downrank_mul(state.level, lvl_max)
            local sp_val
            if comp.uses_heal_power then
                sp_val = (state.healing_power or 0) + mods.extra_sp
            else
                sp_val = read_school_stat(state.spell_power, comp.school, comp.school2) + mods.extra_sp
            end
            local bonus = sp_val * coef
            base_min = base_min + bonus
            base_max = base_max + bonus
        elseif comp.block_value_coef then
            local bonus = (state.block_value or 0) * comp.block_value_coef
            base_min = base_min + bonus
            base_max = base_max + bonus
        elseif is_phys or is_ranged then
            local cp_ap = (cp > 0 and comp.coef_by_cp and comp.coef_by_cp[cp]) or ((comp.per_cp_ap_coef or 0) * cp)
            local ap_coef = (comp.ap_coef or 0) + cp_ap
            local bonus = ap * ap_coef
            if (not is_phys) and comp.coef and comp.coef ~= 0 then
                bonus = bonus + (read_school_stat(state.spell_power, comp.school, comp.school2) + mods.extra_sp) * comp.coef
            end
            base_min = base_min + bonus
            base_max = base_max + bonus
        else
            local sp = read_school_stat(state.spell_power, comp.school, comp.school2) + mods.extra_sp
            if (not is_heal) and (not is_absorb) and comp.school == SCHOOL.HOLY and opts and opts.with_jotc then
                sp = sp + (ns.JOTC_HOLY_SP or 161)
            end
            local bonus = sp * ((comp.coef or 0) + mods.extra_coef)
            base_min = base_min + bonus
            base_max = base_max + bonus
        end
    end

    -- 2. Multiplicative modifiers (talents, forms, armor mitigation, raid target vulnerabilities)
    local comp_mul = 1.0
    if not comp.ignores_mods then
        comp_mul = is_periodic and mods.periodic_mul or mods.direct_mul
        if (not is_heal) and (not is_absorb) then
            comp_mul = comp_mul * mods.all_dmg_mul
        end
    end

    local mit = 1.0
    if (not is_heal) and (not is_absorb) and is_phys and (not comp.ignores_armor) and (not comp.is_bleed) then
        local eff_armor = (state.target_armor or 0) * math_max(0.0, 1.0 - (mods.armor_pen_pct or 0))
        mit = 1.0 - armor_dr(eff_armor, state.level)
    end

    local target_dmg_mul = 1.0
    if (not is_heal) and (not is_absorb) and (not is_phys) and opts and opts.with_coe then
        target_dmg_mul = target_dmg_mul * (ns.COE_MAGIC_DMG_MUL or 1.10)
    end

    local avg_hit = 0.5 * (base_min + base_max) * comp_mul * mit * target_dmg_mul

    -- 3. Attack table (2-roll for spells & physical yellow abilities vs selected target level)
    local hit_chance, crit_chance, crit_mult
    local block_reduction = 0.0

    if is_absorb then
        hit_chance = 1.0
        crit_chance = 0.0
        crit_mult = 1.0
    elseif is_heal then
        hit_chance = 1.0
        crit_chance = (comp.can_crit == false) and 0.0
            or math_max(0.0, math_min(1.0, read_school_stat(state.spell_crit, comp.school, comp.school2) + mods.crit_add))
        crit_mult = 1.0 + 0.5 * (1.0 + mods.crit_bonus_mod)
    elseif is_ranged then
        local gap = state.target_defense - (state.level * 5)
        local base_miss = (gap >= 11) and (0.05 + gap * 0.002 + (gap - 10) * 0.002) or math_max(0.0, 0.05 + gap * 0.001)
        local miss = comp.always_hit and 0.0 or math_max(0.0, math_min(1.0, base_miss - ((state.ranged_hit or 0) + mods.ranged_hit_add)))
        hit_chance = math_max(0.0, 1.0 - miss)
        if comp.can_crit == false then
            crit_chance = 0.0
        else
            local suppression = math_max(0, gap) * 0.002
            crit_chance = math_max(0.0, math_min(1.0, (state.ranged_crit or 0) - suppression + mods.crit_add))
        end
        crit_mult = 1.0 + 1.0 * (1.0 + mods.crit_bonus_mod)
    elseif is_melee then
        -- Weapon/Feral attack skill vs target defense (gap = 0..15 across +0..+3 Boss)
        local gap = state.target_defense - (state.level * 5)
        local base_miss = (gap >= 11) and (0.05 + gap * 0.002 + (gap - 10) * 0.002) or math_max(0.0, 0.05 + gap * 0.001)
        local miss = comp.always_hit and 0.0 or math_max(0.0, math_min(1.0, base_miss - ((state.melee_hit or 0) + mods.phys_hit_add)))

        local dodge = 0.0
        local parry = 0.0
        local block = 0.0
        if (not comp.no_active_defense) and (not comp.always_hit) then
            dodge = math_max(0.0, 0.05 + math_max(0, gap) * 0.001 - (state.expertise or 0))
            if not tab_def.behind_target then
                local base_parry = (gap >= 11) and 0.14 or (0.05 + math_max(0, gap) * 0.001)
                parry = math_max(0.0, base_parry - (state.expertise or 0))
                if is_phys and (not comp.ignores_armor) and (not comp.is_bleed) then
                    block = 0.05
                end
            end
        end

        hit_chance = math_max(0.0, 1.0 - miss - dodge - parry)
        if comp.can_crit == false then
            crit_chance = 0.0
        else
            local suppression = math_max(0, gap) * 0.002
            crit_chance = math_max(0.0, math_min(1.0, (state.melee_crit or 0) - suppression + mods.crit_add))
        end
        crit_mult = 1.0 + 1.0 * (1.0 + mods.crit_bonus_mod)
        block_reduction = block * (state.target_block_value or 0)
    else
        -- Spell damage vs selected target level (4%/5%/6%/17% base miss, 0% floor on WoW Forever)
        local lvl_diff = (state.target_level or ((state.level or 60) + 3)) - (state.level or 60)
        local base_miss = spell_base_miss(lvl_diff)
        local miss = comp.always_hit and 0.0 or math_max(0.0, math_min(0.99, base_miss - ((state.spell_hit or 0) + mods.spell_hit_add)))
        hit_chance = 1.0 - miss
        crit_chance = (comp.can_crit == false) and 0.0
            or math_max(0.0, math_min(1.0, read_school_stat(state.spell_crit, comp.school, comp.school2) + mods.crit_add))
        crit_mult = 1.0 + 0.5 * (1.0 + mods.crit_bonus_mod)
    end

    -- 4. Tick count for periodic components
    local ticks = 1
    local dur = 0
    if is_periodic then
        local tick_time = comp.tick_time or 3.0
        local cp_dur = (cp > 0 and comp.per_cp_dur) and (comp.per_cp_dur * cp) or 0
        dur = (comp.dur or tick_time) + cp_dur + (comp.affected_by_extra_dur ~= false and mods.extra_dur or 0)
        ticks = math_max(1, math_floor(dur / tick_time + 0.5))
    end

    -- Optional geometric per-tick growth (e.g., Priest Improved Mind Flay)
    local growth_mult = 1.0
    if is_periodic and mods.tick_growth and mods.tick_growth > 1.0001 and ticks > 1 then
        local g = mods.tick_growth
        growth_mult = (g ^ ticks - 1.0) / ((g - 1.0) * ticks)
    end

    -- Expected single-target value for this component (including deterministic on-crit bonuses like Ignite / Divine Aegis)
    local on_crit_extra = (not comp.ignores_mods and comp.triggers_on_crit_bonus ~= false) and (mods.on_crit_bonus_pct or 0) or 0
    local eff_crit_mult = crit_mult * (1.0 + on_crit_extra)
    local expected_per_hit
    if comp.on_crit_only then
        expected_per_hit = hit_chance * crit_chance * avg_hit
    else
        expected_per_hit = hit_chance * (avg_hit * growth_mult * (1.0 + crit_chance * (eff_crit_mult - 1.0)) - block_reduction)
    end
    if expected_per_hit < 0 then expected_per_hit = 0 end
    local single_hit_total = expected_per_hit * ticks

    -- Scale cleanly by target count N (same formula for N=1 and N=aoe_targets)
    local extra_j = (not comp.ignores_mods) and mods.extra_jumps or 0
    local mult_st = component_target_multiplier(comp, 1, extra_j)
    local mult_n, hits_n = component_target_multiplier(comp, aoe_targets, extra_j)
    local eff_max_t = comp.max_target or 1
    if eff_max_t ~= math.huge and extra_j ~= 0 then
        eff_max_t = math_max(1, eff_max_t + extra_j)
    end

    return {
        kind = comp.kind,
        expected_st = single_hit_total * mult_st,
        expected_n = single_hit_total * mult_n,
        crit = crit_chance,
        hit = hit_chance,
        dur = dur,
        max_target = eff_max_t,
        min_target = comp.min_target or 1,
        hits_n = hits_n,
    }
end

-- Pure spell rank evaluation: zero global state, zero averaged procs, zero until-OOM.
function Engine.Evaluate(class_mod, spell, rank, state, tab_def, aoe_targets, variant, opts)
    local mods = collect_modifiers(class_mod, spell, state, variant)
    local live = state.live_spells and state.live_spells[rank.id]

    -- 1. Cost: prefer live WoW API cost (auto-tracks hotfixes & talents), fall back to rank table + static talent mods
    local cost
    if live and live.cost ~= nil and (live.cost > 0 or (rank.cost or 0) == 0) then
        cost = live.cost
    else
        cost = math_max(0, math_floor(((rank.cost or 0) + mods.cost_flat) * mods.cost_mul + 0.5))
    end
    if mods.variant_cost_mul and mods.variant_cost_mul ~= 1.0 then
        cost = math_max(0, math_floor(cost * mods.variant_cost_mul + 0.5))
    end
    if variant and variant.cost_override ~= nil then
        cost = variant.cost_override
    end

    -- 2. Execute time (DPET denominator):
    --    * Channels: full channel duration
    --    * On-next-attack melee (Maul, Heroic Strike, Cleave, Raptor Strike): swing speed / melee haste
    --    * Casted / Instant: max(hasted_cast_time, hasted_gcd)
    local exec_time
    local is_mana = (spell.power_type == ns.POWER.MANA)

    if spell.is_channel then
        exec_time = spell.channel_dur or rank.channel_dur or 10.0
    elseif spell.is_on_next_attack then
        local form_hint = spell.form_hint
            or (class_mod and class_mod.form_hint_by_tab and class_mod.form_hint_by_tab[tab_def.id])
            or tab_def.form_hint
        local swing_base = (form_hint == "cat") and (state.cat_speed or 1.0)
            or (form_hint == "bear") and (state.bear_speed or 2.5)
            or (state.mh_speed or 2.0)
        exec_time = swing_base / math_max(0.1, state.melee_haste or 1.0)
    elseif spell.uses_ranged_haste then
        local base_gcd = spell.gcd or 1.5
        local rh = math_max(0.1, (state.ranged_haste or 1.0) * mods.cast_haste_extra)
        local raw_cast = math_max(0, (rank.cast_time or 0) + mods.cast_flat)
        local eff_cast = raw_cast / rh
        exec_time = math_max(eff_cast, base_gcd)
    else
        local base_gcd = math_max(1.0, (spell.gcd or 1.5) + (mods.gcd_flat or 0))
        local extra_haste = mods.cast_haste_extra * (state.haste_delta_mul or 1.0)
        local total_spell_haste = (state.spell_haste or 1.0) * extra_haste
        local eff_gcd = is_mana and math_max(1.0, base_gcd / total_spell_haste) or base_gcd

        local eff_cast
        local raw_base_cast = math_max(0, (rank.cast_time or 0) + mods.cast_flat)
        if live and live.cast_time ~= nil and (live.cast_time > 0 or (rank.cast_time or 0) == 0) then
            -- Live API castTime already includes base spell_haste and static cast-time talents;
            -- apply any proc-variant flat cast delta (scaled by live haste) and extra haste.
            local live_cast = live.cast_time
            if mods.variant_cast_flat ~= 0 then
                local live_haste = (live_cast > 0 and raw_base_cast > 0) and (raw_base_cast / live_cast) or (state.spell_haste or 1.0)
                if live_haste < 0.1 then live_haste = 1.0 end
                live_cast = math_max(0, live_cast + mods.variant_cast_flat / live_haste)
            end
            eff_cast = live_cast / extra_haste
        else
            local raw_cast = math_max(0, raw_base_cast + (mods.variant_cast_flat or 0))
            eff_cast = is_mana and (raw_cast / total_spell_haste) or raw_cast
        end

        exec_time = math_max(eff_cast, eff_gcd)
    end

    -- 3. Evaluate all components cleanly
    local total_st = 0.0
    local total_n = 0.0
    local direct_st = 0.0
    local ot_st = 0.0
    local max_dur = 0.0
    local primary_crit = 0.0
    local primary_hit = 1.0
    local is_aoe = false
    local is_unbounded = false
    local max_targets = 1
    local used_targets = 1

    local function process_comp(comp)
        local res = eval_component(class_mod, comp, spell, rank, state, tab_def, mods, aoe_targets, opts)
        total_st = total_st + res.expected_st
        total_n = total_n + res.expected_n
        if res.kind == "periodic" then
            ot_st = ot_st + res.expected_st
            if res.dur > max_dur then max_dur = res.dur end
        else
            direct_st = direct_st + res.expected_st
        end
        if primary_crit == 0 and res.crit > 0 then
            primary_crit = res.crit
        end
        primary_hit = res.hit

        if res.max_target == math.huge then
            is_aoe = true
            is_unbounded = true
            max_targets = nil
            used_targets = math_max(used_targets, res.hits_n)
        elseif res.max_target > 1 then
            is_aoe = true
            if not is_unbounded then
                max_targets = math_max(max_targets, res.max_target)
            end
            used_targets = math_max(used_targets, res.hits_n)
        end
    end

    for _, comp in ipairs(rank.components) do
        process_comp(comp)
    end
    if mods.extra_components then
        for _, comp in ipairs(mods.extra_components) do
            process_comp(comp)
        end
    end

    -- Expected deterministic crit mana refunds (e.g., Paladin Illumination, Mage Master of Elements)
    if cost > 0 and mods.crit_mana_refund_pct and mods.crit_mana_refund_pct > 0 and primary_crit > 0 then
        local base_mana = (rank.cost and rank.cost > 0) and rank.cost or cost
        local refund = base_mana * primary_hit * primary_crit * mods.crit_mana_refund_pct
        cost = math_max(0, cost - refund)
    end

    local aoe_mult = (total_st > 0) and (total_n / total_st) or 1.0

    return {
        expected_st = total_st,
        raw_expected = total_n,
        expected_direct_st = direct_st,
        expected_ot_st = ot_st,
        ot_duration = max_dur,
        cast_time = exec_time,
        cost = cost,
        is_free = (cost <= 0),
        crit = primary_crit,
        hit = primary_hit,
        is_aoe = is_aoe,
        is_unbounded_aoe = is_unbounded,
        aoe_mult = aoe_mult,
        aoe_targets_used = used_targets,
        aoe_max_targets = is_unbounded and nil or max_targets,
    }
end

-- Shared compact rank-table builders for class modules (keeps hotfix edits scannable).
function ns.MakeDirectRanks(school, is_heal, rows, extra)
    local out = {}
    for _, r in ipairs(rows) do
        -- { rank, id, lvl_req, lvl_max, cast_time, cost, min, max, coef, per_lvl }
        local comp = {
            kind = "direct",
            school = school,
            is_heal = is_heal or false,
            min = r[7],
            max = r[8],
            coef = r[9] or 0,
            per_lvl = r[10] or 0,
        }
        if extra then
            for k, v in pairs(extra) do comp[k] = v end
        end
        out[#out + 1] = {
            rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
            cast_time = r[5], cost = r[6],
            components = { comp },
        }
    end
    return out
end

function ns.MakePeriodicRanks(school, is_heal, tick_time, max_target, rows, extra)
    local out = {}
    for _, r in ipairs(rows) do
        -- { rank, id, lvl_req, lvl_max, cast_time, cost, tick_min, coef, dur, per_lvl }
        local comp = {
            kind = "periodic",
            school = school,
            is_heal = is_heal or false,
            min = r[7],
            max = r[7],
            coef = r[8] or 0,
            per_lvl = r[10] or 0,
            tick_time = tick_time,
            dur = r[9],
            max_target = max_target or 1,
        }
        if extra then
            for k, v in pairs(extra) do comp[k] = v end
        end
        out[#out + 1] = {
            rank = r[1], id = r[2], lvl_req = r[3], lvl_max = r[4],
            cast_time = r[5], cost = r[6],
            components = { comp },
        }
    end
    return out
end

function ns.MakeWeaponRanks(wpn_pct, rows, extra)
    local out = {}
    for _, r in ipairs(rows) do
        -- { rank, id, lvl_req, cost, flat, cast_time }
        local comp = {
            kind = "direct",
            school = SCHOOL.PHYSICAL,
            weapon_pct = wpn_pct,
            flat = r[5] or 0,
        }
        if extra then
            for k, v in pairs(extra) do comp[k] = v end
        end
        out[#out + 1] = {
            rank = r[1], id = r[2], lvl_req = r[3], lvl_max = 60,
            cast_time = r[6] or 0, cost = r[4],
            components = { comp },
        }
    end
    return out
end
