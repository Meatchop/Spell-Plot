local ADDON_NAME, ns = ...

local initialized = false
local refresh_pending = false
local is_refreshing = false

local function is_secret(val)
    return _G.issecretvalue and _G.issecretvalue(val) or false
end

local function schedule_refresh()
    -- Strictly zero work in combat; keep the pre-combat snapshot frozen until out of combat.
    if ns.State.IsCombatRestricted() then
        return
    end
    ns.State.Invalidate()
    if not ns.UI.IsShown() then
        return
    end
    if is_refreshing or refresh_pending then
        return
    end
    refresh_pending = true
    C_Timer.After(0.15, function()
        refresh_pending = false
        if ns.State.IsCombatRestricted() or not ns.UI.IsShown() then
            return
        end
        is_refreshing = true
        local ok, err = pcall(ns.UI.Refresh, true)
        is_refreshing = false
        if not ok and geterrorhandler then
            geterrorhandler()(err)
        end
    end)
end

local function register_slash_commands()
    SLASH_SPELLPLOT1 = "/splot"
    SLASH_SPELLPLOT2 = "/spellplot"
    SlashCmdList["SPELLPLOT"] = function(msg)
        local cmd = strtrim(msg or ""):lower()
        if cmd == "heal" or cmd == "healing" then
            ns.db.active_tab = "heal"
            if not ns.UI.IsShown() then ns.UI.Toggle() else ns.UI.Refresh(false) end
        elseif cmd == "dmg" or cmd == "damage" then
            ns.db.active_tab = "damage"
            if not ns.UI.IsShown() then ns.UI.Toggle() else ns.UI.Refresh(false) end
        elseif cmd == "rage" then
            ns.db.active_tab = "rage"
            if not ns.UI.IsShown() then ns.UI.Toggle() else ns.UI.Refresh(false) end
        elseif cmd == "energy" then
            ns.db.active_tab = "energy"
            if not ns.UI.IsShown() then ns.UI.Toggle() else ns.UI.Refresh(false) end
        elseif cmd == "minimap" then
            ns.db.minimap_hide = not ns.db.minimap_hide
            ns.UI.UpdateMinimapButton()
            print("|cFF55CCFF[SpellPlot]|r Minimap button " .. (ns.db.minimap_hide and "hidden." or "shown."))
        elseif cmd == "refresh" then
            if ns.UI.IsShown() then ns.UI.Refresh(true) end
        elseif cmd == "reset" then
            ns.UI.ResetGeometry()
        else
            ns.UI.Toggle()
        end
    end
end

local function bootstrap()
    if initialized then
        return
    end
    initialized = true
    register_slash_commands()
    ns.UI.RegisterOptions()
    ns.UI.CreateMinimapButton()
    -- Capture an initial pre-combat snapshot cleanly at login
    if not ns.State.IsCombatRestricted() then
        ns.State.GetSnapshot(true)
    end
end

-- Keybinding & external toggle entry point
function SpellPlot_Toggle()
    ns.UI.Toggle()
end

-- Native WoW Forever Addon Compartment integration (zero LibDBIcon needed)
function SpellPlot_OnAddonCompartmentClick(_, buttonName)
    if buttonName == "RightButton" then
        if ns.UI.IsShown() then
            ns.UI.Refresh(true)
        else
            ns.UI.Toggle()
        end
    else
        ns.UI.Toggle()
    end
end

function SpellPlot_OnAddonCompartmentEnter(_, menuButtonFrame)
    GameTooltip:SetOwner(menuButtonFrame, "ANCHOR_LEFT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("SpellPlot", 0.95, 0.85, 0.45)
    GameTooltip:AddLine("Spell throughput vs. resource efficiency plot", 0.80, 0.84, 0.90)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cFFFFFFFFLeft-click:|r Toggle graph window", 0.72, 0.78, 0.86)
    GameTooltip:AddLine("|cFFFFFFFFRight-click:|r Force refresh", 0.72, 0.78, 0.86)
    GameTooltip:Show()
end

function SpellPlot_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end

-- Clean public API for future consumers
_G.SpellPlot = {
    GetSnapshot = function(force) return ns.State.GetSnapshot(force) end,
    BuildDataset = function(tab_id, targets, force) return ns.Data.BuildDataset(tab_id, targets, force) end,
    Toggle = SpellPlot_Toggle,
}

local function register_event_safe(frame, event_name)
    pcall(frame.RegisterEvent, frame, event_name)
end

local event_frame = CreateFrame("Frame")
for _, ev in ipairs({
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_SKILL_LINE",
    "PLAYER_EQUIPMENT_CHANGED",
    "PLAYER_TALENT_UPDATE",
    "CHARACTER_POINTS_CHANGED",
    "TRAIT_NODE_CHANGED",
    "TRAIT_CONFIG_UPDATED",
    "PLAYER_REGEN_ENABLED",
    "UPDATE_SHAPESHIFT_FORM",
    "UNIT_AURA",
    "UNIT_PET",
}) do
    register_event_safe(event_frame, ev)
end

event_frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if not is_secret(arg1) and arg1 == ADDON_NAME then
            ns.InitDB()
        end
    elseif event == "PLAYER_LOGIN" then
        bootstrap()
    elseif event == "PLAYER_ENTERING_WORLD" then
        bootstrap()
        schedule_refresh()
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Combat ended: refresh cached snapshot cleanly now that stats are readable again.
        if not ns.State.IsCombatRestricted() then
            ns.State.GetSnapshot(true)
            if ns.UI.IsShown() then
                schedule_refresh()
            end
        end
    elseif event == "UNIT_AURA" or event == "UNIT_PET" then
        -- Ignore all combat aura churn; only react to player's own pre-combat form/buff/pet changes.
        if not ns.State.IsCombatRestricted() and not is_secret(arg1) and arg1 == "player" then
            schedule_refresh()
        end
    else
        schedule_refresh()
    end
end)
