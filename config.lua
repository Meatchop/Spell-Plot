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

-- WoW Forever (16001 / Camelot) Amplify Magic Rank 4 (spell ID 10170): +225 Healing Power on target.
-- (R1=45, R2=90, R3=150, R4=225; Magic Attunement +50% is baked into base values on Forever.)
ns.AMPLIFY_MAGIC_HEAL_POWER = 225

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
    with_amplify_magic = false, -- Healing tab: target has Amplify Magic (+225 Healing Power)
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
