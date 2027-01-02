local _, ns = ...

local Data = {}
ns.Data = Data

local math_abs  = math.abs
local math_huge = math.huge

local function is_finite_positive(n)
    return type(n) == "number" and n == n and n > 0 and n < math_huge
end

local function is_spell_known(spell_id)
    if IsSpellKnownOrOverridesKnown then
        if IsSpellKnownOrOverridesKnown(spell_id) then
            return true
        end
    elseif C_SpellBook and C_SpellBook.IsSpellKnown then
        if C_SpellBook.IsSpellKnown(spell_id) then
            return true
        end
    elseif IsSpellKnown then
        if IsSpellKnown(spell_id) then
            return true
        end
    end
    if IsPlayerSpell and IsPlayerSpell(spell_id) then
        return true
    end
    return false
end

local function build_series_for_spell(class_mod, spell, known_ranks, state, tab_def, target_n, variant, eval_opts)
    local is_variant = (variant ~= nil)
    local series_key = is_variant and (tostring(spell.base_id) .. ":" .. variant.id) or spell.base_id
    local oh_key = spell.base_id
    local base_name = ns.GetSpellNameSafe(known_ranks[#known_ranks].id)
        or ns.GetSpellNameSafe(spell.base_id)
        or spell.key
    local display_name = is_variant and (base_name .. " [" .. variant.tag .. "]") or base_name
    local icon = ns.GetSpellTextureSafe(known_ranks[#known_ranks].id) or ns.GetSpellTextureSafe(spell.base_id)

    local s = {
        series_key = series_key,
        base_id = series_key, -- used as highlight/toggle identity by plot & UI
        oh_key = oh_key,
        spell_base_id = spell.base_id,
        name = display_name,
        base_name = base_name,
        icon = icon,
        points = {},
        is_aoe = false,
        is_variant = is_variant,
        variant_label = is_variant and variant.label or nil,
        variant_desc = is_variant and variant.description or nil,
        hidden = ns.IsSeriesHidden(tab_def.id, series_key),
        overheal_pct = tab_def.supports_overheal and ns.GetOverhealPct(oh_key) or 0,
    }

    for _, rank in ipairs(known_ranks) do
        local eval = ns.Engine.Evaluate(class_mod, spell, rank, state, tab_def, target_n, variant, eval_opts)
        if is_finite_positive(eval.cast_time) and is_finite_positive(eval.raw_expected) then
            if eval.is_aoe then
                s.is_aoe = true
            end
            local pt = {
                spell_id = rank.id,
                base_id = series_key,
                oh_key = oh_key,
                name = display_name,
                icon = ns.GetSpellTextureSafe(rank.id) or icon,
                rank = rank.rank or 0,
                raw_expected = eval.raw_expected,
                expected = eval.raw_expected,
                expected_st = eval.expected_st,
                expected_direct_st = eval.expected_direct_st,
                expected_ot_st = eval.expected_ot_st,
                ot_duration = eval.ot_duration,
                cast_time = eval.cast_time,
                cost = eval.cost,
                is_free = eval.is_free,
                overheal_pct = 0,
                x = 0,
                y = 0,
                crit = eval.crit,
                hit = eval.hit,
                is_aoe = eval.is_aoe,
                is_unbounded_aoe = eval.is_unbounded_aoe,
                aoe_mult = eval.aoe_mult,
                aoe_targets_used = eval.aoe_targets_used,
                aoe_max_targets = eval.aoe_max_targets,
                is_cd = spell.is_cd or false,
                is_finisher = spell.is_finisher or false,
                is_on_next_attack = spell.is_on_next_attack or false,
                is_variant = is_variant,
                variant_label = is_variant and variant.label or nil,
                series = s,
            }
            s.points[#s.points + 1] = pt
        end
    end

    if #s.points == 0 then
        return nil
    end

    table.sort(s.points, function(a, b)
        if a.rank ~= b.rank then
            return a.rank < b.rank
        end
        return a.spell_id < b.spell_id
    end)

    return s
end

local function get_spell_max_target(spell)
    local max_t = 1
    if not spell or not spell.ranks then
        return max_t
    end
    for _, rank in ipairs(spell.ranks) do
        if rank.components then
            for _, comp in ipairs(rank.components) do
                local mt = comp.max_target or 1
                if mt == math_huge then
                    return math_huge
                elseif mt > max_t then
                    max_t = mt
                end
            end
        end
    end
    return max_t
end

function Data.BuildDataset(tab_id, aoe_targets, force_refresh)
    local tab_def = ns.GetTabDef(tab_id)
    local target_n = ns.ClampTargets(aoe_targets)
    local class_mod = ns.GetClassModule()

    local with_amp = (tab_def.is_heal == true) and ns.GetWithAmplifyMagic() or false
    local target_level_diff = tab_def.is_heal and 3 or ns.GetTargetLevelDiff()
    local uses_armor = ns.TabUsesTargetArmor(tab_def.id)
    local armor_mode = uses_armor and ns.GetTargetArmorMode() or "none"

    local with_coe, with_jotc, with_hm = false, false, false
    for _, def in ipairs(ns.GetTabTargetDebuffDefs(tab_def.id)) do
        if ns.GetTargetDebuff(def.key) then
            if def.key == "coe" then with_coe = true
            elseif def.key == "jotc" then with_jotc = true
            elseif def.key == "hunters_mark" then with_hm = true
            end
        end
    end

    local eval_opts = nil
    if with_amp or with_coe or with_jotc then
        eval_opts = {
            with_amplify_magic = with_amp,
            with_coe = with_coe,
            with_jotc = with_jotc,
        }
    end

    local stat_deltas = ns.GetTabStatDeltas(tab_def.id)
    local override_summary = ns.FormatActiveStatDeltas(tab_def.id)
    local debuff_summary = (not tab_def.is_heal) and ns.FormatActiveTargetDebuffs(tab_def.id, armor_mode) or nil

    local dataset = {
        tab_def = tab_def,
        aoe_targets = target_n,
        target_level_diff = target_level_diff,
        target_label_short = ns.FormatTargetLevelShort(target_level_diff, nil),
        uses_target_armor = uses_armor,
        target_armor_mode = armor_mode,
        target_debuff_summary = debuff_summary,
        with_amplify_magic = with_amp,
        has_stat_overrides = (override_summary ~= nil),
        stat_override_summary = override_summary,
        series = {},
        aoe_heal_spells = {},
        overheal_spells = {},
        total_points = 0,
        visible_points = 0,
        visible_free_points = 0,
        has_variants = false,
        has_aoe_spells = false,
        class_supported = (class_mod ~= nil),
        is_combat_cached = ns.State.IsCombatRestricted(),
    }

    if not class_mod then
        return dataset
    end

    local base_state = ns.State.GetSnapshot(force_refresh)
    if not base_state then
        return dataset
    end
    local target_opts = { armor_mode = armor_mode, hunters_mark = with_hm }
    local state = ns.State.ApplySettings(base_state, tab_def, target_level_diff, stat_deltas, target_opts)
    dataset.base_state = base_state
    dataset.state = state
    dataset.target_label_short = ns.FormatTargetLevelShort(target_level_diff, state.target_level)

    local series_list = dataset.series
    local variants = class_mod.variants or {}
    local max_target_by_base = {}
    local targets_by_base = {}

    for _, spell in ipairs(class_mod.spells) do
        if spell.tab == tab_def.id and spell.ranks then
            local known_ranks = {}
            for _, rank in ipairs(spell.ranks) do
                if is_spell_known(rank.id) then
                    known_ranks[#known_ranks + 1] = rank
                end
            end

            if #known_ranks > 0 then
                local max_t = get_spell_max_target(spell)
                if max_t > 1 then
                    dataset.has_aoe_spells = true
                end

                local spell_n
                if tab_def.is_heal then
                    spell_n = (max_t > 1) and ns.GetSpellTargets(spell.base_id, max_t) or 1
                else
                    spell_n = target_n
                end
                max_target_by_base[spell.base_id] = max_t
                targets_by_base[spell.base_id] = spell_n

                local base_series = build_series_for_spell(class_mod, spell, known_ranks, state, tab_def, spell_n, nil, eval_opts)
                if base_series then
                    series_list[#series_list + 1] = base_series
                end

                for _, variant in ipairs(variants) do
                    if variant.applies_to and variant.applies_to(spell, state) then
                        local var_series = build_series_for_spell(class_mod, spell, known_ranks, state, tab_def, spell_n, variant, eval_opts)
                        if var_series then
                            series_list[#series_list + 1] = var_series
                            dataset.has_variants = true
                        end
                    end
                end
            end
        end
    end

    -- Sort alphabetically by base spell name, placing each spell's proc variants right below its baseline.
    table.sort(series_list, function(a, b)
        if a.base_name ~= b.base_name then
            return a.base_name < b.base_name
        end
        if a.is_variant ~= b.is_variant then
            return not a.is_variant
        end
        return a.name < b.name
    end)

    local palette = ns.PALETTE
    local palette_len = #palette
    local seen_base = {}
    for idx, s in ipairs(series_list) do
        s.color = palette[((idx - 1) % palette_len) + 1]
        for _, pt in ipairs(s.points) do
            dataset.total_points = dataset.total_points + 1
            if not s.hidden then
                dataset.visible_points = dataset.visible_points + 1
                if pt.is_free then
                    dataset.visible_free_points = dataset.visible_free_points + 1
                end
            end
        end

        if not s.is_variant and not seen_base[s.spell_base_id] then
            seen_base[s.spell_base_id] = true
            local bid = s.spell_base_id
            local max_t = max_target_by_base[bid] or 1
            if tab_def.supports_overheal then
                dataset.overheal_spells[#dataset.overheal_spells + 1] = {
                    oh_key = s.oh_key,
                    name = s.base_name or s.name,
                    color = s.color,
                    overheal_pct = s.overheal_pct or 0,
                }
            end
            if tab_def.is_heal and max_t > 1 then
                dataset.aoe_heal_spells[#dataset.aoe_heal_spells + 1] = {
                    base_id = bid,
                    name = s.base_name or s.name,
                    color = s.color,
                    max_target = max_t,
                    targets = targets_by_base[bid] or ns.GetDefaultSpellTargets(max_t),
                }
            end
        end
    end

    Data.ApplyOverhealAndScores(dataset, ns.GetManaWeight(tab_def.id))
    return dataset
end

-- Applies per-spell overhealing percentages (Healing tab) and recomputes x/y + scores.
function Data.ApplyOverhealAndScores(dataset, mana_weight)
    if not dataset then return end
    local supports_oh = dataset.tab_def and dataset.tab_def.supports_overheal

    for _, s in ipairs(dataset.series) do
        local oh_pct = supports_oh and ns.GetOverhealPct(s.oh_key) or 0
        s.overheal_pct = oh_pct
        local eff_factor = 1.0 - (oh_pct / 100.0)

        for _, pt in ipairs(s.points) do
            pt.overheal_pct = oh_pct
            pt.expected = pt.raw_expected * eff_factor
            pt.x = pt.expected / pt.cast_time
            pt.y = pt.is_free and math_huge or (pt.expected / pt.cost)
        end
    end

    if dataset.overheal_spells then
        for _, entry in ipairs(dataset.overheal_spells) do
            entry.overheal_pct = supports_oh and ns.GetOverhealPct(entry.oh_key) or 0
        end
    end

    Data.ComputeScores(dataset, mana_weight)
end

-- Computes normalized throughput/resource scores across currently visible points
-- using mana_weight in [0, 1] (0 = 100% HPS/DPS, 1 = 100% HPM/DPM/DPR/DPE).
function Data.ComputeScores(dataset, mana_weight)
    if not dataset then return end
    local w = tonumber(mana_weight)
    if not w or w ~= w then
        w = ns.GetManaWeight(dataset.tab_def and dataset.tab_def.id or "heal")
    end
    if w < 0 then w = 0 elseif w > 1 then w = 1 end
    local vw = 1.0 - w
    local eps = 1e-6

    local max_x = 0
    local max_y = 0
    local visible = {}

    for _, s in ipairs(dataset.series) do
        s.best_pt = nil
        s.has_top = false
        for _, pt in ipairs(s.points) do
            pt.norm_x = 0
            pt.norm_y = 0
            pt.score = 0
            pt.score_rel = 0
            pt.pct_of_best = 0
            pt.rank_order = nil
            pt.is_top = false
            if not s.hidden then
                if pt.x > max_x then max_x = pt.x end
                if (not pt.is_free) and pt.y > max_y then
                    max_y = pt.y
                end
                visible[#visible + 1] = pt
            end
        end
    end

    local min_score, max_score = math_huge, -math_huge
    local min_finite_score, max_finite_score = math_huge, -math_huge
    local top_finite = nil

    for _, pt in ipairs(visible) do
        local nx = (max_x > 0) and (pt.x / max_x) or 0
        local ny = pt.is_free and 1.0 or ((max_y > 0) and (pt.y / max_y) or 0)
        local score = vw * nx + w * ny

        pt.norm_x = nx
        pt.norm_y = ny
        pt.score = score

        if score < min_score then min_score = score end
        if score > max_score then max_score = score end

        if not pt.is_free then
            if score < min_finite_score then min_finite_score = score end
            if score > max_finite_score then
                max_finite_score = score
                top_finite = pt
            end
        end

        local s = pt.series
        if s and (not s.best_pt or score > s.best_pt.score + eps) then
            s.best_pt = pt
        end
    end

    table.sort(visible, function(a, b)
        if math_abs(a.score - b.score) > eps then
            return a.score > b.score
        end
        if math_abs(a.x - b.x) > eps then
            return a.x > b.x
        end
        return a.spell_id < b.spell_id
    end)

    local top_point = visible[1]
    local span = (max_score > min_score) and (max_score - min_score) or 0

    for rank_idx, pt in ipairs(visible) do
        pt.rank_order = rank_idx
        pt.pct_of_best = (max_score > eps) and (pt.score / max_score) or 1.0
        if span > eps then
            pt.score_rel = (pt.score - min_score) / span
        else
            pt.score_rel = 1.0
        end
        if top_point and math_abs(pt.score - top_point.score) <= eps then
            pt.is_top = true
            if pt.series then
                pt.series.has_top = true
            end
        end
    end

    dataset.mana_weight = w
    dataset.max_x = max_x
    dataset.max_y = max_y
    dataset.min_score = (min_score < math_huge) and min_score or 0
    dataset.max_score = (max_score > -math_huge) and max_score or 0
    dataset.min_finite_score = (min_finite_score < math_huge) and min_finite_score or 0
    dataset.max_finite_score = (max_finite_score > -math_huge) and max_finite_score or 0
    dataset.top_point = top_point
    dataset.top_finite_point = top_finite
end
