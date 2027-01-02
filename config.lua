local ADDON_NAME, ns = ...

ns.ADDON_NAME = ADDON_NAME
ns.VERSION = "1.0.0"
ns.ICON_TEXTURE = "Interface\\Icons\\Spell_Arcane_MindMastery"

-- Keybinding display strings
BINDING_HEADER_SPELLPLOT = "SpellPlot"
BINDING_NAME_SPELLPLOT_TOGGLE = "Toggle Spell Efficiency Graph"

-- WoW school indices matching GetSpellBonusDamage / GetSpellCritChance
ns.SCHOOL = {
    PHYSICAL = 1,
    HOLY     = 2,
    FIRE     = 3,
    NATURE   = 4,
    FROST    = 5,
    SHADOW   = 6,
    ARCANE   = 7,
}

-- WoW power type indices
ns.POWER = {
    MANA   = 0,
    RAGE   = 1,
    FOCUS  = 2,
    ENERGY = 3,
}

-- Tab definitions across resource types (Mana, Rage, Energy).
ns.TAB_DEFS = {
    heal = {
        id = "heal",
        label = "Healing",
        power_type = ns.POWER.MANA,
        resource_name = "Mana",
        cost_label = "Mana",
        is_heal = true,
        supports_overheal = true,
        x_label = "Heal per Second (HPS)",
        x_short = "HPS",
        y_label = "Heal per Mana (HPM)",
        y_short = "HPM",
        free_label = "Free (inf)",
        effect_word = "Heal",
    },
    damage = {
        id = "damage",
        label = "Damage",
        power_type = ns.POWER.MANA,
        resource_name = "Mana",
        cost_label = "Mana",
        is_heal = false,
        supports_overheal = false,
        x_label = "Damage per Second (DPS)",
        x_short = "DPS",
        y_label = "Damage per Mana (DPM)",
        y_short = "DPM",
        free_label = "Free (inf)",
        effect_word = "Damage",
    },
    rage = {
        id = "rage",
        label = "Rage",
        power_type = ns.POWER.RAGE,
        resource_name = "Rage",
        cost_label = "Rage",
        is_heal = false,
        supports_overheal = false,
        behind_target = false, -- Front-facing by default (parry + block active)
        x_label = "Damage per Second (DPS)",
        x_short = "DPS",
        y_label = "Damage per Rage (DPR)",
        y_short = "DPR",
        free_label = "Free (inf)",
        effect_word = "Damage",
    },
    energy = {
        id = "energy",
        label = "Energy",
        power_type = ns.POWER.ENERGY,
        resource_name = "Energy",
        cost_label = "Energy",
        is_heal = false,
        supports_overheal = false,
        behind_target = true, -- Behind target (no parry or block)
        combo_points = 5,
        x_label = "Damage per Second (DPS)",
        x_short = "DPS",
        y_label = "Damage per Energy (DPE)",
        y_short = "DPE",
        free_label = "Free (inf)",
        effect_word = "Damage",
    },
}

-- Tabs displayed per WoW class (extensible as new class modules are added).
ns.CLASS_TABS = {
    DRUID   = { "heal", "damage", "rage", "energy" },
    WARRIOR = { "rage" },
    ROGUE   = { "energy" },
    PRIEST  = { "heal", "damage" },
    PALADIN = { "heal", "damage" },
    SHAMAN  = { "heal", "damage" },
    MAGE    = { "damage" },
    WARLOCK = { "damage" },
    HUNTER  = { "damage" },
}

-- Registry populated by data/<class>.lua modules.
ns.ClassModules = {}

-- WoW Forever (16001 / Camelot) raid-wide target buff & debuff constants (verified on live 1.60.1 logs).
-- Amplify Magic Rank 4 (spell ID 10170): +225 Healing Power on target.
ns.AMPLIFY_MAGIC_HEAL_POWER = 225
-- Sunder Armor x5 (11597: -2250) + Faerie Fire (9907: -505) = -2755 armor; Full Shred (+CoR/Expose) = 0 armor.
ns.ARMOR_SHRED_SUNDER_FF    = 2755
-- Curse of the Elements Rank 4 (1311680): +10% ALL magic damage taken on WoW Forever (replaces Curse of Shadow).
ns.COE_MAGIC_DMG_MUL        = 1.10
-- Judgement of the Crusader Rank 6 (20303): +161 Holy Spell Power taken on target.
ns.JOTC_HOLY_SP             = 161
-- Hunter's Mark Rank 4 (14325): +90 Ranged Attack Power against target.
ns.HUNTERS_MARK_RAP         = 90

-- Default expected overhealing percentages keyed by base spell ID.
ns.DEFAULT_OVERHEAL = {
    -- Druid
    [5185]    = 20, -- Healing Touch
    [774]     = 25, -- Rejuvenation
    [8936]    = 25, -- Regrowth
    [408120]  = 50, -- Wild Growth
    [740]     = 40, -- Tranquility

    -- Priest
    [2050]    = 15, -- Lesser Heal
    [2054]    = 20, -- Heal
    [2060]    = 25, -- Greater Heal
    [2061]    = 15, -- Flash Heal
    [139]     = 25, -- Renew
    [596]     = 35, -- Prayer of Healing
    [401859]  = 15, -- Prayer of Mending
    [402174]  = 15, -- Penance
    [1277370] = 15, -- Divine Grace
    [1277462] = 20, -- Contingency Plan
    [15237]   = 40, -- Holy Nova
    [13908]   = 10, -- Desperate Prayer
    [17]      = 0,  -- Power Word: Shield

    -- Paladin
    [635]     = 25, -- Holy Light
    [19750]   = 15, -- Flash of Light
    [1311606] = 15, -- Holy Shock
    [1310911] = 35, -- Light's Vigil

    -- Shaman
    [331]     = 20, -- Healing Wave
    [8004]    = 15, -- Lesser Healing Wave
    [1064]    = 25, -- Chain Heal
    [408521]  = 25, -- Riptide
}

-- High-contrast palette for curves, dots, and legend labels on a dark plot well.
ns.PALETTE = {
    { 0.31, 0.76, 0.97 }, -- Sky Blue
    { 1.00, 0.84, 0.31 }, -- Warm Gold
    { 1.00, 0.43, 0.43 }, -- Coral Red
    { 0.36, 0.90, 0.54 }, -- Mint Green
    { 0.77, 0.55, 1.00 }, -- Soft Violet
    { 1.00, 0.62, 0.27 }, -- Tangerine
    { 0.24, 0.90, 0.82 }, -- Turquoise
    { 1.00, 0.44, 0.72 }, -- Hot Pink
    { 0.72, 0.95, 0.33 }, -- Lime
    { 0.49, 0.61, 1.00 }, -- Periwinkle
    { 1.00, 0.70, 0.54 }, -- Peach
    { 0.90, 0.45, 0.90 }, -- Orchid
    { 1.00, 0.94, 0.54 }, -- Pale Yellow
    { 0.47, 0.88, 0.71 }, -- Seafoam
    { 1.00, 0.56, 0.56 }, -- Salmon
    { 0.60, 0.84, 1.00 }, -- Ice Blue
}

ns.DEFAULTS = {
    active_tab = nil, -- auto-selected per class on first run
    aoe_targets = 1,  -- encounter target count for Damage/Rage/Energy tabs
    target_level_diff = 3, -- target level relative to player (0..3; 3 = +3 Boss)
    target_armor_mode = "none", -- "none" | "sunder_ff" | "full" (physical/hybrid tabs)
    with_amplify_magic = false, -- Healing tab: target has Amplify Magic (+225 Healing Power)
    target_debuffs = {          -- Raid-wide target debuffs (Damage tabs, filtered per class)
        coe = false,
        jotc = false,
        hunters_mark = false,
    },
    minimap_hide = false,
    minimap_angle = 220,
    width = 800,
    height = 540,
    point = nil, -- saved as { point, relativePoint, x, y }
    hidden_series = {
        heal = {},
        damage = {},
        rage = {},
        energy = {},
    },
    mana_weight = {
        heal = 0.50,
        damage = 0.50,
        rage = 0.50,
        energy = 0.50,
    },
    overheal_pct = {},  -- [oh_key (numeric base_id)] = 0..99
    spell_targets = {}, -- [base_id (numeric)] = 1..max_target (AoE Healing spells)
}

-- Session-only manual stat deltas (intentionally in-memory; resets cleanly on login / /reload).
local session_stat_deltas = {
    heal = {},
    damage = {},
    rage = {},
    energy = {},
}

-- Direct final-combat-stat deltas for hypothetical "what-if" sandbox testing.
-- Intentionally restricted to final combat stats (never primary attributes like Int/Agi/Str/Spi).
ns.STAT_DELTA_DEFS = {
    heal_power = {
        key = "heal_power",
        label = "Healing Power",
        short = "Heal",
        suffix = "",
        decimals = 0,
        min = -5000,
        max = 5000,
        desc = "Adds or subtracts flat Healing Power (e.g. +150 or -50).",
    },
    spell_power = {
        key = "spell_power",
        label = "Spell Power",
        short = "SP",
        suffix = "",
        decimals = 0,
        min = -5000,
        max = 5000,
        desc = "Adds or subtracts Spell Power across all spell schools (e.g. +150 or -50).",
    },
    attack_power = {
        key = "attack_power",
        label = "Attack Power",
        short = "AP",
        suffix = "",
        decimals = 0,
        min = -5000,
        max = 5000,
        desc = "Adds or subtracts Melee, Ranged, and Feral Attack Power (e.g. +200 or -100).",
    },
    crit = {
        key = "crit",
        label = "Crit Chance",
        short = "Crit",
        suffix = "%",
        decimals = 1,
        min = -100,
        max = 100,
        desc = "Adds or subtracts critical strike chance percentage (e.g. +10 or -3.5).",
    },
    hit = {
        key = "hit",
        label = "Hit Chance",
        short = "Hit",
        suffix = "%",
        decimals = 1,
        min = -100,
        max = 100,
        desc = "Adds or subtracts hit chance percentage (e.g. +3 or -2).",
    },
    haste = {
        key = "haste",
        label = "Haste",
        short = "Haste",
        suffix = "%",
        decimals = 1,
        min = -50,
        max = 200,
        desc = "Multiplicative cast, GCD, and swing speed adjustment (e.g. +15 for 15% haste).",
    },
}

-- Verified WoW Forever raid-wide target debuffs (filtered per class/tab so each tab stays compact).
ns.TARGET_DEBUFF_DEFS = {
    coe = {
        key = "coe",
        label = "Curse of Elements (+10%)",
        short = "CoE",
        title = "Curse of the Elements",
        desc = "Increases all magic damage taken by the target by 10% (all non-physical schools on WoW Forever).",
    },
    jotc = {
        key = "jotc",
        label = "Judgement of Crusader (+161)",
        short = "JotC",
        title = "Judgement of the Crusader",
        desc = "Adds +161 Holy Spell Power against the target (scales with each Holy spell's coefficient).",
    },
    hunters_mark = {
        key = "hunters_mark",
        label = "Hunter's Mark (+90 RAP)",
        short = "HM",
        title = "Hunter's Mark",
        desc = "Increases Ranged Attack Power against the target by 90 (applies to ranged shots only).",
    },
}

function ns.TabUsesTargetArmor(tab_id)
    if tab_id == "rage" or tab_id == "energy" then
        return true
    end
    if tab_id == "damage" then
        local cls = ns.GetPlayerClass()
        return (cls == "HUNTER" or cls == "SHAMAN")
    end
    return false
end

function ns.GetTabTargetDebuffDefs(tab_id)
    if tab_id ~= "damage" then
        return {}
    end
    local defs = ns.TARGET_DEBUFF_DEFS
    local cls = ns.GetPlayerClass()
    local out = { defs.coe }
    if cls == "PRIEST" or cls == "PALADIN" then
        out[#out + 1] = defs.jotc
    elseif cls == "HUNTER" then
        out[#out + 1] = defs.hunters_mark
    end
    return out
end

function ns.GetTabStatDeltaDefs(tab_id)
    local defs = ns.STAT_DELTA_DEFS
    if tab_id == "heal" then
        return { defs.heal_power, defs.crit, defs.haste }
    elseif tab_id == "rage" then
        return { defs.attack_power, defs.crit, defs.hit, defs.haste }
    elseif tab_id == "energy" then
        return { defs.attack_power, defs.crit, defs.hit }
    end
    -- Damage tab varies cleanly by class archetype
    local cls = ns.GetPlayerClass()
    if cls == "HUNTER" then
        return { defs.attack_power, defs.crit, defs.hit, defs.haste }
    elseif cls == "PALADIN" or cls == "SHAMAN" then
        return { defs.spell_power, defs.attack_power, defs.crit, defs.hit, defs.haste }
    end
    return { defs.spell_power, defs.crit, defs.hit, defs.haste }
end

local function copy_defaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then
                dst[k] = {}
            end
            copy_defaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

function ns.GetPlayerClass()
    local _, cls = UnitClass("player")
    return cls or "DRUID"
end

function ns.GetClassModule()
    return ns.ClassModules[ns.GetPlayerClass()]
end

function ns.GetClassTabs()
    local cls = ns.GetPlayerClass()
    local ids = ns.CLASS_TABS[cls] or { "heal", "damage" }
    local list = {}
    for _, id in ipairs(ids) do
        local def = ns.TAB_DEFS[id]
        if def then
            list[#list + 1] = def
        end
    end
    return list
end

function ns.ClampTargets(val)
    local n = math.floor((tonumber(val) or 1) + 0.5)
    if n < 1 then n = 1 end
    if n > 99 then n = 99 end
    return n
end

function ns.ClampOverheal(val)
    local n = math.floor((tonumber(val) or 0) + 0.5)
    if n < 0 then n = 0 end
    if n > 99 then n = 99 end
    return n
end

function ns.InitDB()
    if type(SpellPlotDB) ~= "table" then
        SpellPlotDB = {}
    end
    copy_defaults(SpellPlotDB, ns.DEFAULTS)

    SpellPlotDB.aoe_targets = ns.ClampTargets(SpellPlotDB.aoe_targets)
    SpellPlotDB.target_level_diff = ns.ClampTargetLevelDiff(SpellPlotDB.target_level_diff)
    SpellPlotDB.target_armor_mode = ns.NormalizeArmorMode(SpellPlotDB.target_armor_mode)
    -- Manual stat deltas are session-only; clear any legacy persisted table on login / reload.
    SpellPlotDB.stat_deltas = nil

    local class_tabs = ns.GetClassTabs()
    local tab_valid = false
    for _, t in ipairs(class_tabs) do
        if t.id == SpellPlotDB.active_tab then
            tab_valid = true
            break
        end
    end
    if not tab_valid and class_tabs[1] then
        SpellPlotDB.active_tab = class_tabs[1].id
    end

    ns.db = SpellPlotDB
end

function ns.GetTabDef(tab_id)
    local class_tabs = ns.GetClassTabs()
    local wanted = tab_id or (ns.db and ns.db.active_tab) or (class_tabs[1] and class_tabs[1].id)
    for _, tab in ipairs(class_tabs) do
        if tab.id == wanted then
            return tab
        end
    end
    return class_tabs[1] or ns.TAB_DEFS.heal
end

function ns.IsSeriesHidden(tab_id, series_key)
    if not ns.db or not ns.db.hidden_series then
        return false
    end
    local bucket = ns.db.hidden_series[tab_id]
    return bucket and bucket[series_key] == true or false
end

function ns.SetSeriesHidden(tab_id, series_key, hidden)
    if not ns.db then return end
    if type(ns.db.hidden_series[tab_id]) ~= "table" then
        ns.db.hidden_series[tab_id] = {}
    end
    ns.db.hidden_series[tab_id][series_key] = hidden and true or nil
end

function ns.GetManaWeight(tab_id)
    if not ns.db or type(ns.db.mana_weight) ~= "table" then
        return 0.50
    end
    local w = tonumber(ns.db.mana_weight[tab_id])
    if not w or w ~= w then
        return 0.50
    end
    if w < 0 then return 0 end
    if w > 1 then return 1 end
    return w
end

function ns.SetManaWeight(tab_id, weight)
    if not ns.db then return end
    if type(ns.db.mana_weight) ~= "table" then
        ns.db.mana_weight = {}
    end
    local w = tonumber(weight) or 0.50
    if w < 0 then w = 0 elseif w > 1 then w = 1 end
    ns.db.mana_weight[tab_id] = w
end

function ns.GetDefaultOverhealPct(oh_key)
    if not oh_key then return 0 end
    return ns.DEFAULT_OVERHEAL[oh_key] or 0
end

function ns.GetOverhealPct(oh_key)
    if not oh_key then return 0 end
    if ns.db and type(ns.db.overheal_pct) == "table" and ns.db.overheal_pct[oh_key] ~= nil then
        return ns.ClampOverheal(ns.db.overheal_pct[oh_key])
    end
    return ns.GetDefaultOverhealPct(oh_key)
end

function ns.SetOverhealPct(oh_key, pct)
    if not ns.db or not oh_key then return end
    if type(ns.db.overheal_pct) ~= "table" then
        ns.db.overheal_pct = {}
    end
    local clamped = ns.ClampOverheal(pct)
    if clamped == ns.GetDefaultOverhealPct(oh_key) then
        ns.db.overheal_pct[oh_key] = nil
    else
        ns.db.overheal_pct[oh_key] = clamped
    end
end

function ns.ResetAllOverhealToDefaults()
    if not ns.db then return end
    ns.db.overheal_pct = {}
end

function ns.GetDefaultSpellTargets(max_target)
    if not max_target or max_target <= 1 then
        return 1
    end
    if max_target == math.huge then
        return 5
    end
    return math.min(5, math.floor(max_target + 0.5))
end

function ns.ClampSpellTargets(val, max_target)
    local cap = 99
    if max_target and max_target ~= math.huge and max_target >= 1 then
        cap = math.min(99, math.floor(max_target + 0.5))
    end
    local n = math.floor((tonumber(val) or 1) + 0.5)
    if n < 1 then n = 1 end
    if n > cap then n = cap end
    return n
end

function ns.GetSpellTargets(base_id, max_target)
    if not base_id then
        return ns.GetDefaultSpellTargets(max_target)
    end
    if ns.db and type(ns.db.spell_targets) == "table" and ns.db.spell_targets[base_id] ~= nil then
        return ns.ClampSpellTargets(ns.db.spell_targets[base_id], max_target)
    end
    return ns.GetDefaultSpellTargets(max_target)
end

function ns.SetSpellTargets(base_id, count, max_target)
    if not ns.db or not base_id then return end
    if type(ns.db.spell_targets) ~= "table" then
        ns.db.spell_targets = {}
    end
    local clamped = ns.ClampSpellTargets(count, max_target)
    if clamped == ns.GetDefaultSpellTargets(max_target) then
        ns.db.spell_targets[base_id] = nil
    else
        ns.db.spell_targets[base_id] = clamped
    end
end

function ns.ResetAllSpellTargetsToDefaults()
    if not ns.db then return end
    ns.db.spell_targets = {}
end

function ns.GetWithAmplifyMagic()
    return (ns.db and ns.db.with_amplify_magic == true) or false
end

function ns.SetWithAmplifyMagic(enabled)
    if not ns.db then return end
    ns.db.with_amplify_magic = enabled and true or false
end

function ns.ClampTargetLevelDiff(val)
    if val == nil then
        return 3
    end
    local n = tonumber(val)
    if not n or n ~= n then
        return 3
    end
    n = math.floor(n + 0.5)
    if n < 0 then n = 0 end
    if n > 3 then n = 3 end
    return n
end

function ns.GetTargetLevelDiff()
    return ns.ClampTargetLevelDiff(ns.db and ns.db.target_level_diff)
end

function ns.SetTargetLevelDiff(diff)
    if not ns.db then return end
    ns.db.target_level_diff = ns.ClampTargetLevelDiff(diff)
end

function ns.NormalizeArmorMode(mode)
    if mode == "sunder_ff" or mode == "full" then
        return mode
    end
    return "none"
end

function ns.GetTargetArmorMode()
    return ns.NormalizeArmorMode(ns.db and ns.db.target_armor_mode)
end

function ns.SetTargetArmorMode(mode)
    if not ns.db then return end
    ns.db.target_armor_mode = ns.NormalizeArmorMode(mode)
end

function ns.FormatArmorModeMenu(mode, base_armor)
    local m = ns.NormalizeArmorMode(mode)
    local base = base_armor or 3731
    if m == "full" then
        return "Full Raid Shred (0 armor)"
    elseif m == "sunder_ff" then
        local rem = math.max(0, base - (ns.ARMOR_SHRED_SUNDER_FF or 2755))
        return string.format("Sunder + FF (%d armor)", rem)
    end
    return string.format("Unshredded (%d armor)", base)
end

function ns.FormatArmorModeShort(mode)
    local m = ns.NormalizeArmorMode(mode)
    if m == "full" then
        return "0 Armor"
    elseif m == "sunder_ff" then
        return "Sunder+FF"
    end
    return nil
end

function ns.GetTargetDebuff(key)
    if not ns.db or type(ns.db.target_debuffs) ~= "table" then
        return false
    end
    return ns.db.target_debuffs[key] == true
end

function ns.SetTargetDebuff(key, enabled)
    if not ns.db or not key then return end
    if type(ns.db.target_debuffs) ~= "table" then
        ns.db.target_debuffs = {}
    end
    ns.db.target_debuffs[key] = enabled and true or false
end

function ns.FormatActiveTargetDebuffs(tab_id, armor_mode)
    local parts = {}
    if ns.TabUsesTargetArmor(tab_id) then
        local am = ns.FormatArmorModeShort(armor_mode)
        if am then
            parts[#parts + 1] = am
        end
    end
    for _, def in ipairs(ns.GetTabTargetDebuffDefs(tab_id)) do
        if ns.GetTargetDebuff(def.key) then
            parts[#parts + 1] = def.short
        end
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, ", ")
end

function ns.FormatTargetLevelShort(diff, target_lvl)
    local d = ns.ClampTargetLevelDiff(diff)
    if d == 3 then
        return "+3 Boss"
    elseif d == 0 then
        return target_lvl and string.format("+0 (Lvl %d)", target_lvl) or "+0 (Same Lvl)"
    else
        return target_lvl and string.format("+%d (Lvl %d)", d, target_lvl) or string.format("+%d", d)
    end
end

function ns.FormatTargetLevelMenu(diff, player_lvl)
    local d = ns.ClampTargetLevelDiff(diff)
    local lvl = (player_lvl or 60) + d
    if d == 3 then
        return string.format("+3 Boss (Lvl %d)", lvl)
    elseif d == 0 then
        return string.format("Same Level (Lvl %d)", lvl)
    elseif d == 1 then
        return string.format("+1 Level (Lvl %d)", lvl)
    else
        return string.format("+%d Levels (Lvl %d)", d, lvl)
    end
end

function ns.ClampStatDelta(key, val)
    local def = ns.STAT_DELTA_DEFS[key]
    if not def then return 0 end
    local n = tonumber(val)
    if not n or n ~= n or n == math.huge or n == -math.huge then
        return 0
    end
    if def.decimals and def.decimals > 0 then
        local mult = 10 ^ def.decimals
        if n >= 0 then
            n = math.floor(n * mult + 0.5) / mult
        else
            n = math.ceil(n * mult - 0.5) / mult
        end
    else
        n = (n >= 0) and math.floor(n + 0.5) or math.ceil(n - 0.5)
    end
    if n < def.min then n = def.min end
    if n > def.max then n = def.max end
    if math.abs(n) < 1e-6 then n = 0 end
    return n
end

function ns.FormatStatDelta(key, val)
    local v = ns.ClampStatDelta(key, val)
    if v == 0 then
        return "0"
    end
    local def = ns.STAT_DELTA_DEFS[key]
    local sign = (v > 0) and "+" or ""
    if def and def.decimals and def.decimals > 0 and math.abs(v - math.floor(v + 0.5)) > 1e-6 then
        return string.format("%s%.1f", sign, v)
    end
    return string.format("%s%.0f", sign, v)
end

function ns.GetStatDelta(tab_id, key)
    local bucket = session_stat_deltas[tab_id]
    if type(bucket) ~= "table" or bucket[key] == nil then
        return 0
    end
    return ns.ClampStatDelta(key, bucket[key])
end

function ns.SetStatDelta(tab_id, key, val)
    if not tab_id or not key then return end
    if type(session_stat_deltas[tab_id]) ~= "table" then
        session_stat_deltas[tab_id] = {}
    end
    local clamped = ns.ClampStatDelta(key, val)
    session_stat_deltas[tab_id][key] = (clamped ~= 0) and clamped or nil
end

function ns.GetTabStatDeltas(tab_id)
    local out = {}
    for _, def in ipairs(ns.GetTabStatDeltaDefs(tab_id)) do
        local v = ns.GetStatDelta(tab_id, def.key)
        if v ~= 0 then
            out[def.key] = v
        end
    end
    return out
end

function ns.HasActiveStatDeltas(tab_id)
    for _, def in ipairs(ns.GetTabStatDeltaDefs(tab_id)) do
        if ns.GetStatDelta(tab_id, def.key) ~= 0 then
            return true
        end
    end
    return false
end

function ns.FormatActiveStatDeltas(tab_id)
    local parts = {}
    for _, def in ipairs(ns.GetTabStatDeltaDefs(tab_id)) do
        local v = ns.GetStatDelta(tab_id, def.key)
        if v ~= 0 then
            parts[#parts + 1] = ns.FormatStatDelta(def.key, v) .. def.suffix .. " " .. def.short
        end
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, ", ")
end

function ns.ResetTabStatDeltas(tab_id)
    if not tab_id then return end
    session_stat_deltas[tab_id] = {}
end

function ns.ResetAllStatDeltas()
    session_stat_deltas = { heal = {}, damage = {}, rage = {}, energy = {} }
end

-- Concise WoW Forever (1.60.1) raid buff & consumable quick-reference lines per stat delta.
function ns.GetStatBuffReferences(key, tab_id)
    local cls = ns.GetPlayerClass()
    if key == "heal_power" then
        return {
            { "Greater Cleric's Elixir", "+40" },
            { "Brilliant Wizard Oil", "+36 (+1% Crit)" },
            { "Brilliant Mana Oil", "+30" },
        }, "Amplify Magic (+225) is in Target Buffs above."
    elseif key == "spell_power" then
        return {
            { "Flask of Supreme Power", "+150" },
            { "Shadow / Fire Power Elixir", "+40 (school)" },
            { "Brilliant Wizard Oil", "+36 (+1% Crit)" },
            { "Greater Arcane Elixir", "+35" },
        }, nil
    elseif key == "attack_power" then
        return {
            { "Battle Shout (raid-wide)", "+115 Melee" },
            { "Blessing of Might", "+112 (+133 Imp.)" },
            { "Trueshot Aura", "+90" },
            { "Grizzly / Mongoose Elixir", "~+50 (+2% Crit)" },
            { "Winterfall Firewater", "+35" },
            { "Onyxia (dungeons/world)", "+140" },
        }, "World buffs are suppressed inside raids on Forever."
    elseif key == "crit" then
        local is_phys = (tab_id == "rage" or tab_id == "energy" or (tab_id == "damage" and cls == "HUNTER"))
        local is_hybrid = (tab_id == "damage" and (cls == "PALADIN" or cls == "SHAMAN"))
        if is_phys then
            return {
                { "Leader of the Pack (raid)", "+3%" },
                { "Flask of Natural Aggression", "+2% (in raids)" },
                { "Mongoose / Grizzly Elixir", "+2%" },
                { "Onyxia / Songflower", "+5% / +5% (non-raid)" },
            }, "World buffs are suppressed inside raids on Forever."
        elseif is_hybrid then
            return {
                { "Moonkin / Leader of Pack", "+3%" },
                { "Flask of Natural Aggression", "+2% (in raids)" },
                { "Elixir of Owl / Mongoose", "+2%" },
                { "Onyxia (non-raid)", "+10% Sp / +5% Ph" },
            }, "World buffs are suppressed inside raids on Forever."
        else
            return {
                { "Moonkin Aura (raid-wide)", "+3%" },
                { "Flask of Natural Aggression", "+2% (in raids)" },
                { "Elixir of the Owl", "+2%" },
                { "Brilliant Wizard Oil", "+1%" },
                { "Onyxia / Songflower", "+10% / +5% (non-raid)" },
            }, "World buffs are suppressed inside raids on Forever."
        end
    elseif key == "hit" then
        return {
            { "Forever Rating Ratio", "10 Rating = +1%" },
            { "Spell Boss Cap (+3)", "17% total" },
            { "Physical Boss Cap (+3)", "9% yellow" },
        }, nil
    elseif key == "haste" then
        return {
            { "Forever Rating Ratio", "10 Rating = +1%" },
            { "Might of SW / Warchief", "+15% (non-raid)" },
        }, "World buffs are suppressed inside raids on Forever."
    end
    return nil, nil
end

function ns.GetSpellNameSafe(spell_id)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spell_id)
    end
    if GetSpellInfo then
        return (GetSpellInfo(spell_id))
    end
    return tostring(spell_id)
end

function ns.GetSpellTextureSafe(spell_id)
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(spell_id)
    end
    if GetSpellInfo then
        return select(3, GetSpellInfo(spell_id))
    end
    return ns.ICON_TEXTURE
end

function ns.FormatNumber(val)
    if not val or val ~= val then
        return "0"
    end
    if val == math.huge or val == -math.huge then
        return "inf"
    end
    local abs_val = math.abs(val)
    if abs_val >= 10000 then
        return string.format("%.1fk", val / 1000)
    elseif abs_val >= 100 then
        return string.format("%.0f", val)
    elseif abs_val >= 10 then
        return string.format("%.1f", val)
    else
        return string.format("%.2f", val)
    end
end
