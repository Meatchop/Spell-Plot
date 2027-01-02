local _, ns = ...

local UI = {}
ns.UI = UI

local WHITE_TEX   = "Interface\\Buttons\\WHITE8X8"
local MASK_CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"

local SIDE_PANEL_WIDTH   = 244
local SIDE_CONTENT_WIDTH = SIDE_PANEL_WIDTH - 30
local LEGEND_ROW_HEIGHT  = 23
local SETTING_ROW_HEIGHT = 24

local main_frame = nil
local minimap_btn = nil
local current_dataset = nil
local active_side_mode = "spells" -- "spells" | "settings"

local function play_native_sound(kit_key, fallback_id)
    if type(_G.PlaySound) ~= "function" then return end
    local id = (_G.SOUNDKIT and _G.SOUNDKIT[kit_key]) or fallback_id
    if id then pcall(_G.PlaySound, id) end
end

local function has_template(name)
    if _G.C_XMLUtil and type(_G.C_XMLUtil.GetTemplateInfo) == "function" then
        local ok, info = pcall(_G.C_XMLUtil.GetTemplateInfo, name)
        return ok and info ~= nil
    end
    return false
end

local function style_num_box(box, active_accent)
    if active_accent then
        box:SetTextColor(1.0, 0.82, 0.30)
    else
        box:SetTextColor(0.86, 0.88, 0.92)
    end
end

local function style_delta_box(box, val)
    if val and val > 0 then
        box:SetTextColor(0.45, 0.95, 0.58)
    elseif val and val < 0 then
        box:SetTextColor(1.00, 0.52, 0.45)
    else
        box:SetTextColor(0.76, 0.78, 0.82)
    end
end

local function create_num_input(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, height)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(2)
    box:SetJustifyH("CENTER")
    box:SetFontObject("GameFontHighlightSmall")
    box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    return box
end

local function create_signed_num_input(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, height)
    box:SetAutoFocus(false)
    box:SetNumeric(false)
    box:SetMaxLetters(6)
    box:SetJustifyH("CENTER")
    box:SetFontObject("GameFontHighlightSmall")
    box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    return box
end

local function create_color_dot(parent, size)
    local bg = parent:CreateTexture(nil, "ARTWORK", nil, 1)
    bg:SetSize(size, size)
    bg:SetTexture(WHITE_TEX)
    local mask_bg = parent:CreateMaskTexture()
    mask_bg:SetTexture(MASK_CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask_bg:SetAllPoints(bg)
    bg:AddMaskTexture(mask_bg)
    bg:SetVertexColor(0.05, 0.05, 0.07, 0.95)

    local dot = parent:CreateTexture(nil, "ARTWORK", nil, 2)
    dot:SetSize(size - 2, size - 2)
    dot:SetPoint("CENTER", bg, "CENTER", 0, 0)
    dot:SetTexture(WHITE_TEX)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(MASK_CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(dot)
    dot:AddMaskTexture(mask)

    return bg, dot
end

local function create_section_header(parent, title)
    local hdr = CreateFrame("Frame", nil, parent)
    hdr:SetHeight(18)

    local txt = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    txt:SetPoint("LEFT", hdr, "LEFT", 2, 1)
    txt:SetText(title)
    txt:SetTextColor(1.0, 0.82, 0.0)
    hdr.text = txt

    local line = hdr:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", hdr, "BOTTOMLEFT", 2, 0)
    line:SetPoint("BOTTOMRIGHT", hdr, "BOTTOMRIGHT", -2, 0)
    line:SetColorTexture(0.55, 0.46, 0.28, 0.55)
    hdr.line = line

    return hdr
end

local function create_legend_row(parent, idx)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(LEGEND_ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    if row.SetHighlightAtlas then
        pcall(row.SetHighlightAtlas, row, "search-highlight")
    else
        local hl_hover = row:CreateTexture(nil, "HIGHLIGHT")
        hl_hover:SetAllPoints()
        hl_hover:SetTexture("Interface\\Buttons\\UI-Listbox-Highlight")
        hl_hover:SetBlendMode("ADD")
        hl_hover:SetAlpha(0.35)
    end

    local hl = row:CreateTexture(nil, "BACKGROUND")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    hl:SetBlendMode("ADD")
    hl:SetVertexColor(1, 0.85, 0.35, 0.45)
    hl:Hide()
    row.hl = hl

    local dot_bg, dot = create_color_dot(row, 10)
    dot_bg:SetPoint("LEFT", row, "LEFT", 6, 0)
    row.dot_bg = dot_bg
    row.dot = dot

    local badge = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    badge:SetPoint("RIGHT", row, "RIGHT", -5, 0)
    badge:SetJustifyH("RIGHT")
    local font_path = badge:GetFont()
    if font_path then
        badge:SetFont(font_path, 10, "")
    end
    row.badge = badge

    local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", dot_bg, "RIGHT", 6, 0)
    name:SetPoint("RIGHT", badge, "LEFT", -6, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    row.name = name

    row.idx = idx
    return row
end

local function update_legend_highlight(frame, base_id)
    if not frame or not frame.legend_rows then return end
    for _, row in ipairs(frame.legend_rows) do
        if row:IsShown() and row.series then
            if base_id and row.series.base_id == base_id then
                row.hl:Show()
            else
                row.hl:Hide()
            end
        end
    end
end

local function format_legend_badge(s)
    if s.hidden then
        return tostring(#s.points)
    end
    local bp = s.best_pt
    if not bp then
        return tostring(#s.points)
    end
    local pct = math.floor((bp.pct_of_best or 0) * 100 + 0.5)
    local aoe_mark = s.is_aoe and "*" or ""
    if bp.rank and bp.rank > 0 then
        return string.format("R%d %d%%%s", bp.rank, pct, aoe_mark)
    end
    return string.format("%d%%%s", pct, aoe_mark)
end

local rebuild_legend
local rebuild_settings

local function clear_settings_focus(frame)
    if not frame then return end
    if frame.aoe_target_rows then
        for _, r in ipairs(frame.aoe_target_rows) do
            if r.box and r.box:HasFocus() then
                r.box:ClearFocus()
            end
        end
    end
    if frame.oh_setting_rows then
        for _, r in ipairs(frame.oh_setting_rows) do
            if r.box and r.box:HasFocus() then
                r.box:ClearFocus()
            end
        end
    end
    if frame.enc_targets_box and frame.enc_targets_box:HasFocus() then
        frame.enc_targets_box:ClearFocus()
    end
    if frame.stat_delta_rows then
        for _, r in ipairs(frame.stat_delta_rows) do
            if r.box and r.box:HasFocus() then
                r.box:ClearFocus()
            end
        end
    end
end

local function recount_visible(dataset)
    local vis, vis_free = 0, 0
    for _, ser in ipairs(dataset.series) do
        if not ser.hidden then
            for _, pt in ipairs(ser.points) do
                vis = vis + 1
                if pt.is_free then vis_free = vis_free + 1 end
            end
        end
    end
    dataset.visible_points = vis
    dataset.visible_free_points = vis_free
end

local function set_series_group_hidden(frame, hidden, variants_only)
    if not current_dataset then return end
    local tid = current_dataset.tab_def.id
    for _, s in ipairs(current_dataset.series) do
        if (not variants_only) or s.is_variant then
            s.hidden = hidden
            ns.SetSeriesHidden(tid, s.base_id, hidden)
        end
    end
    recount_visible(current_dataset)
    ns.Data.ComputeScores(current_dataset, ns.GetManaWeight(tid))
    if hidden then
        frame.plot:SetHighlightBaseID(nil)
    end
    rebuild_legend(frame, current_dataset)
    frame.plot:Render(current_dataset)
    UI.UpdateStatusBar()
end

local function reset_heal_settings(frame, zero_oh_only)
    if not current_dataset then return end
    clear_settings_focus(frame)
    if zero_oh_only then
        if current_dataset.overheal_spells then
            for _, entry in ipairs(current_dataset.overheal_spells) do
                ns.SetOverhealPct(entry.oh_key, 0)
            end
        end
        ns.Data.ApplyOverhealAndScores(current_dataset, ns.GetManaWeight(current_dataset.tab_def.id))
        rebuild_legend(frame, current_dataset)
        rebuild_settings(frame, current_dataset)
        frame.plot:Render(current_dataset)
        UI.UpdateStatusBar()
    else
        ns.ResetAllOverhealToDefaults()
        ns.ResetAllSpellTargetsToDefaults()
        UI.Refresh(false)
    end
end

local function open_spell_context_menu(frame, row, series)
    if not _G.MenuUtil or type(_G.MenuUtil.CreateContextMenu) ~= "function" then return end
    _G.MenuUtil.CreateContextMenu(row, function(_, root)
        root:CreateTitle(series.name)
        root:CreateCheckbox("Show on Chart",
            function() return not series.hidden end,
            function()
                local tid = current_dataset.tab_def.id
                series.hidden = not series.hidden
                ns.SetSeriesHidden(tid, series.base_id, series.hidden)
                recount_visible(current_dataset)
                ns.Data.ComputeScores(current_dataset, ns.GetManaWeight(tid))
                rebuild_legend(frame, current_dataset)
                frame.plot:Render(current_dataset)
                UI.UpdateStatusBar()
            end)

        root:CreateDivider()
        if current_dataset and current_dataset.has_variants then
            root:CreateButton("Show All Proc Variants", function() set_series_group_hidden(frame, false, true) end)
            root:CreateButton("Hide All Proc Variants", function() set_series_group_hidden(frame, true, true) end)
            root:CreateDivider()
        end
        root:CreateButton("Show All Spells", function() set_series_group_hidden(frame, false, false) end)
        root:CreateButton("Hide All Spells", function() set_series_group_hidden(frame, true, false) end)
    end)
end

rebuild_legend = function(frame, dataset)
    local rows = frame.legend_rows
    local content = frame.legend_content
    local show_oh = dataset.tab_def and dataset.tab_def.supports_overheal and true or false

    local count_series = #dataset.series
    for i = 1, count_series do
        local s = dataset.series[i]
        local row = rows[i]
        if not row then
            row = create_legend_row(content, i)

            row:SetScript("OnClick", function(self, button)
                if not self.series or not current_dataset then return end
                if button == "RightButton" then
                    open_spell_context_menu(frame, self, self.series)
                    return
                end

                play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
                local tid = current_dataset.tab_def.id
                local new_hidden = not self.series.hidden
                self.series.hidden = new_hidden
                ns.SetSeriesHidden(tid, self.series.base_id, new_hidden)

                recount_visible(current_dataset)
                ns.Data.ComputeScores(current_dataset, ns.GetManaWeight(tid))

                if new_hidden and frame.plot.highlighted_base_id == self.series.base_id then
                    frame.plot:SetHighlightBaseID(nil)
                end
                rebuild_legend(frame, current_dataset)
                frame.plot:Render(current_dataset)
                UI.UpdateStatusBar()
            end)

            row:SetScript("OnEnter", function(self)
                if not self.series then return end
                self.hl:Show()
                if not self.series.hidden then
                    frame.plot:SetHighlightBaseID(self.series.base_id)
                end
                GameTooltip:SetOwner(self, "ANCHOR_LEFT", -6, 0)
                GameTooltip:ClearLines()
                local c = self.series.color
                local icon_prefix = self.series.icon and ("|T" .. tostring(self.series.icon) .. ":16:16:0:0|t ") or ""
                GameTooltip:AddLine(icon_prefix .. self.series.name, c[1], c[2], c[3])
                if self.series.is_variant and self.series.variant_desc then
                    GameTooltip:AddLine(self.series.variant_desc, 0.65, 0.88, 1.0, true)
                end
                local rank_cnt = #self.series.points
                local rank_word = rank_cnt == 1 and "rank" or "ranks"
                local status = self.series.hidden and "|cFFFF5555Hidden|r" or "|cFF55EE88Visible|r"
                GameTooltip:AddDoubleLine(string.format("%d known %s", rank_cnt, rank_word), status, 0.8, 0.8, 0.8, 1, 1, 1)
                if (not self.series.hidden) and self.series.best_pt then
                    local bp = self.series.best_pt
                    local r_str = (bp.rank and bp.rank > 0) and ("Rank " .. bp.rank) or "Best"
                    GameTooltip:AddDoubleLine(
                        "Best at current ratio:",
                        string.format("%s (%.0f%% of #1)", r_str, (bp.pct_of_best or 1.0) * 100),
                        0.8, 0.8, 0.8, 1.0, 0.82, 0
                    )
                end
                if show_oh and (self.series.overheal_pct or 0) > 0 then
                    GameTooltip:AddDoubleLine("Overhealing:", string.format("%d%%", self.series.overheal_pct), 0.8, 0.8, 0.8, 1.0, 0.74, 0.34)
                end
                if self.series.is_aoe then
                    GameTooltip:AddLine("Multi-target / AoE spell", 0.65, 0.90, 0.65)
                end
                GameTooltip:AddLine("Left-click: Toggle  |  Right-click: Menu", 0.65, 0.65, 0.65)
                GameTooltip:Show()
            end)

            row:SetScript("OnLeave", function(self)
                self.hl:Hide()
                GameTooltip:Hide()
                frame.plot:SetHighlightBaseID(nil)
            end)

            rows[i] = row
        end

        row.series = s
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -((i - 1) * LEGEND_ROW_HEIGHT))
        row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -((i - 1) * LEGEND_ROW_HEIGHT))

        local c = s.color
        if s.hidden then
            row.dot:SetVertexColor(c[1] * 0.35, c[2] * 0.35, c[3] * 0.35, 0.55)
            row.name:SetTextColor(0.45, 0.47, 0.52)
            row.badge:SetTextColor(0.40, 0.42, 0.46)
        else
            row.dot:SetVertexColor(c[1], c[2], c[3], 1.0)
            row.name:SetTextColor(c[1], c[2], c[3])
            if s.has_top then
                row.badge:SetTextColor(1.0, 0.82, 0)
            else
                row.badge:SetTextColor(0.82, 0.82, 0.84)
            end
        end

        row.name:SetText(s.name)
        row.badge:SetText(format_legend_badge(s))
        row.hl:Hide()
        row:Show()
    end

    for i = count_series + 1, #rows do
        rows[i].series = nil
        rows[i]:Hide()
    end

    content:SetHeight(math.max(1, count_series * LEGEND_ROW_HEIGHT))
end

local function create_aoe_target_row(parent, frame)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(SETTING_ROW_HEIGHT)

    local dot_bg, dot = create_color_dot(row, 8)
    dot_bg:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.dot_bg = dot_bg
    row.dot = dot

    local suffix = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    suffix:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    suffix:SetWidth(24)
    suffix:SetJustifyH("LEFT")
    row.suffix = suffix

    local box = create_num_input(row, 32, 18)
    box:SetPoint("RIGHT", suffix, "LEFT", -3, 0)
    row.box = box

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", dot_bg, "RIGHT", 6, 0)
    label:SetPoint("RIGHT", box, "LEFT", -6, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    row.label = label

    local function apply_target_val(edit, raw_val, normalize_text)
        local entry = row.entry
        if not entry or not current_dataset then return end
        local clamped = ns.ClampSpellTargets(raw_val, entry.max_target)
        local prev = ns.GetSpellTargets(entry.base_id, entry.max_target)
        local def_n = ns.GetDefaultSpellTargets(entry.max_target)
        if normalize_text then
            edit:SetText(tostring(clamped))
        end
        style_num_box(edit, clamped ~= def_n)
        if clamped ~= prev then
            ns.SetSpellTargets(entry.base_id, clamped, entry.max_target)
            UI.Refresh(false)
        end
    end

    box:SetScript("OnTextChanged", function(self, userInput)
        if not userInput or not row.entry then return end
        local txt = self:GetText()
        if txt == "" then return end
        local num = tonumber(txt)
        if num and num >= 1 then
            apply_target_val(self, num, false)
        end
    end)
    box:SetScript("OnEnterPressed", function(self)
        if row.entry then
            local num = tonumber(self:GetText()) or ns.GetDefaultSpellTargets(row.entry.max_target)
            apply_target_val(self, num, true)
        end
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self)
        if row.entry then
            local cur = ns.GetSpellTargets(row.entry.base_id, row.entry.max_target)
            local def_n = ns.GetDefaultSpellTargets(row.entry.max_target)
            self:SetText(tostring(cur))
            style_num_box(self, cur ~= def_n)
        end
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", function(self)
        if row.entry then
            local num = tonumber(self:GetText()) or ns.GetSpellTargets(row.entry.base_id, row.entry.max_target)
            apply_target_val(self, num, true)
        end
    end)
    box:SetScript("OnEnter", function(self)
        local entry = row.entry
        if not entry then return end
        local def_n = ns.GetDefaultSpellTargets(entry.max_target)
        local cap_str = (entry.max_target == math.huge) and "1-99" or string.format("1-%d", entry.max_target)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT", -6, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Targets Hit — " .. entry.name, 1.0, 0.82, 0)
        GameTooltip:AddLine(
            string.format("Injured targets reached by %s (%s). Scales AoE healing independently from DPS tabs.", entry.name, cap_str),
            1, 1, 1, true
        )
        GameTooltip:AddLine(string.format("Default: %d", def_n), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    box:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return row
end

local function create_oh_setting_row(parent, frame)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(SETTING_ROW_HEIGHT)

    local dot_bg, dot = create_color_dot(row, 8)
    dot_bg:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.dot_bg = dot_bg
    row.dot = dot

    local pct_sign = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pct_sign:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    pct_sign:SetWidth(24)
    pct_sign:SetJustifyH("LEFT")
    pct_sign:SetText("%")
    row.pct_sign = pct_sign

    local box = create_num_input(row, 32, 18)
    box:SetPoint("RIGHT", pct_sign, "LEFT", -3, 0)
    row.box = box

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", dot_bg, "RIGHT", 6, 0)
    label:SetPoint("RIGHT", box, "LEFT", -6, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    row.label = label

    local function apply_oh_val(edit, pct, normalize_text)
        local entry = row.entry
        if not entry or not current_dataset then return end
        local prev = ns.GetOverhealPct(entry.oh_key)
        if normalize_text then
            edit:SetText(tostring(pct))
        end
        style_num_box(edit, pct > 0)
        if pct ~= prev then
            ns.SetOverhealPct(entry.oh_key, pct)
            ns.Data.ApplyOverhealAndScores(current_dataset, ns.GetManaWeight(current_dataset.tab_def.id))
            rebuild_legend(frame, current_dataset)
            frame.plot:Render(current_dataset)
            UI.UpdateStatusBar()
        end
    end

    box:SetScript("OnTextChanged", function(self, userInput)
        if not userInput or not row.entry then return end
        local txt = self:GetText()
        if txt == "" then
            apply_oh_val(self, 0, false)
            return
        end
        local num = tonumber(txt)
        if num then
            apply_oh_val(self, ns.ClampOverheal(num), false)
        end
    end)
    box:SetScript("OnEnterPressed", function(self)
        if row.entry then
            apply_oh_val(self, ns.ClampOverheal(tonumber(self:GetText()) or 0), true)
        end
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self)
        if row.entry then
            local cur = ns.GetOverhealPct(row.entry.oh_key)
            self:SetText(tostring(cur))
            style_num_box(self, cur > 0)
        end
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", function(self)
        if row.entry then
            apply_oh_val(self, ns.ClampOverheal(tonumber(self:GetText()) or 0), true)
        end
    end)
    box:SetScript("OnEnter", function(self)
        local entry = row.entry
        if not entry then return end
        local def_oh = ns.GetDefaultOverhealPct(entry.oh_key)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT", -6, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Expected Overhealing %", 1.0, 0.82, 0)
        GameTooltip:AddLine(
            string.format("Reduces effective HPS and HPM for %s by expected overhealing (0-99%%).", entry.name),
            1, 1, 1, true
        )
        if def_oh > 0 then
            GameTooltip:AddLine(string.format("Default: %d%%", def_oh), 0.7, 0.7, 0.7)
        end
        GameTooltip:Show()
    end)
    box:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return row
end

local function format_base_stat_for_tooltip(base_state, def, tab_def)
    if not base_state or not def then return nil end
    local k = def.key
    local tid = tab_def and tab_def.id or "damage"
    local cls = base_state.player_class or ns.GetPlayerClass()

    local function max_school(tbl)
        local best = 0
        if tbl then
            for s = 2, 7 do
                if (tbl[s] or 0) > best then best = tbl[s] end
            end
        end
        return best
    end

    if k == "heal_power" then
        return string.format("%.0f", base_state.healing_power or 0)
    elseif k == "spell_power" then
        return string.format("%.0f", max_school(base_state.spell_power))
    elseif k == "attack_power" then
        local ap = (tid == "rage") and (base_state.bear_ap or base_state.ap or 0)
            or (tid == "energy") and (base_state.cat_ap or base_state.ap or 0)
            or (cls == "HUNTER") and (base_state.rap or base_state.ap or 0)
            or (base_state.ap or 0)
        return string.format("%.0f", ap)
    elseif k == "crit" then
        local c = (tid == "heal" or (tid == "damage" and cls ~= "HUNTER")) and max_school(base_state.spell_crit)
            or (cls == "HUNTER" and tid == "damage") and (base_state.ranged_crit or 0)
            or (base_state.melee_crit or 0)
        return string.format("%.1f%%", c * 100)
    elseif k == "hit" then
        local h = (tid == "damage" and cls ~= "HUNTER") and (base_state.spell_hit or 0)
            or (cls == "HUNTER" and tid == "damage") and (base_state.ranged_hit or 0)
            or (base_state.melee_hit or 0)
        return string.format("%.1f%%", h * 100)
    elseif k == "haste" then
        local hs = (tid == "rage") and (base_state.melee_haste or 1.0)
            or (cls == "HUNTER" and tid == "damage") and (base_state.ranged_haste or 1.0)
            or (base_state.spell_haste or 1.0)
        return string.format("%.1f%%", (hs - 1.0) * 100)
    end
    return nil
end

local function create_stat_delta_row(parent, frame)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(SETTING_ROW_HEIGHT)
    row:EnableMouse(true)

    local suffix = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    suffix:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    suffix:SetWidth(14)
    suffix:SetJustifyH("LEFT")
    row.suffix = suffix

    local box = create_signed_num_input(row, 52, 18)
    box:SetPoint("RIGHT", suffix, "LEFT", -3, 0)
    row.box = box

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", row, "LEFT", 4, 0)
    label:SetPoint("RIGHT", box, "LEFT", -6, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    row.label = label

    local function show_stat_tooltip()
        local def = row.def
        if not def or not current_dataset then return end
        local tid = current_dataset.tab_def.id
        local cur = ns.GetStatDelta(tid, def.key)
        local base_str = format_base_stat_for_tooltip(current_dataset.base_state, def, current_dataset.tab_def)

        GameTooltip:SetOwner(row, "ANCHOR_LEFT", -6, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Stat Adjustment — " .. def.label, 1.0, 0.82, 0)
        GameTooltip:AddLine(def.desc, 1, 1, 1, true)
        if base_str then
            GameTooltip:AddDoubleLine("Pre-combat base:", base_str, 0.72, 0.76, 0.82, 0.90, 0.92, 0.96)
        end
        if cur ~= 0 then
            GameTooltip:AddDoubleLine("Active delta:", ns.FormatStatDelta(def.key, cur) .. def.suffix, 0.72, 0.76, 0.82, 1.0, 0.78, 0.30)
        end

        local refs, ref_note = ns.GetStatBuffReferences(def.key, tid)
        if refs and #refs > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Forever Buff Reference", 0.95, 0.86, 0.48)
            for _, entry in ipairs(refs) do
                GameTooltip:AddDoubleLine(entry[1], entry[2], 0.84, 0.87, 0.92, 0.58, 0.88, 1.0)
            end
            if ref_note then
                GameTooltip:AddLine(ref_note, 0.68, 0.72, 0.78, true)
            end
        end

        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(string.format("Session-only (resets on /reload) · Range: %d to +%d%s", def.min, def.max, def.suffix), 0.62, 0.62, 0.66, true)
        GameTooltip:Show()
    end

    local function apply_delta_val(edit, raw_val, normalize_text)
        local def = row.def
        if not def or not current_dataset then return end
        local tid = current_dataset.tab_def.id
        local clamped = ns.ClampStatDelta(def.key, raw_val)
        local prev = ns.GetStatDelta(tid, def.key)
        if normalize_text then
            edit:SetText(ns.FormatStatDelta(def.key, clamped))
        end
        style_delta_box(edit, clamped)
        if math.abs(clamped - prev) > 1e-6 then
            ns.SetStatDelta(tid, def.key, clamped)
            UI.Refresh(false)
        end
    end

    row:SetScript("OnEnter", function()
        show_stat_tooltip()
    end)
    row:SetScript("OnLeave", function()
        if not box:HasFocus() and not box:IsMouseOver() then
            GameTooltip:Hide()
        end
    end)
    row:SetScript("OnMouseUp", function()
        box:SetFocus()
    end)

    box:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
        show_stat_tooltip()
    end)
    box:SetScript("OnTextChanged", function(self, userInput)
        if not userInput or not row.def then return end
        local txt = strtrim(self:GetText() or "")
        if txt == "" then
            apply_delta_val(self, 0, false)
            if self:HasFocus() then show_stat_tooltip() end
            return
        end
        if txt == "-" or txt == "+" or txt == "." or txt == "-." or txt == "+." then
            if self:HasFocus() then show_stat_tooltip() end
            return
        end
        local num = tonumber(txt)
        if num then
            apply_delta_val(self, num, false)
            if self:HasFocus() then show_stat_tooltip() end
        end
    end)
    box:SetScript("OnEnterPressed", function(self)
        if row.def then
            local num = tonumber(strtrim(self:GetText() or "")) or 0
            apply_delta_val(self, num, true)
        end
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self)
        if row.def and current_dataset then
            local cur = ns.GetStatDelta(current_dataset.tab_def.id, row.def.key)
            self:SetText(ns.FormatStatDelta(row.def.key, cur))
            style_delta_box(self, cur)
        end
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", function(self)
        if row.def then
            local num = tonumber(strtrim(self:GetText() or "")) or 0
            apply_delta_val(self, num, true)
        end
        if row:IsMouseOver() or self:IsMouseOver() then
            show_stat_tooltip()
        elseif GameTooltip:GetOwner() == row then
            GameTooltip:Hide()
        end
    end)
    box:SetScript("OnEnter", function()
        show_stat_tooltip()
    end)
    box:SetScript("OnLeave", function(self)
        if not self:HasFocus() and not row:IsMouseOver() then
            GameTooltip:Hide()
        end
    end)

    return row
end

local function update_enc_targets_control(frame)
    if not frame then return end
    local n = ns.ClampTargets(ns.db.aoe_targets)
    local text = (n == 1) and "1 Target (Single)" or (tostring(n) .. " Targets")
    if frame.enc_targets_dropdown and frame.enc_targets_dropdown.OverrideText then
        frame.enc_targets_dropdown:OverrideText(text)
    elseif frame.enc_targets_dropdown and frame.enc_targets_dropdown.SetDefaultText then
        frame.enc_targets_dropdown:SetDefaultText(text)
    end
    if frame.enc_targets_box and not frame.enc_targets_box:HasFocus() then
        frame.enc_targets_box:SetText(tostring(n))
    end
end

local function update_target_level_control(frame, dataset)
    if not frame then return end
    local diff = ns.GetTargetLevelDiff()
    local plvl = (dataset and dataset.state and dataset.state.level) or 60
    local text = ns.FormatTargetLevelMenu(diff, plvl)
    if frame.tlvl_dropdown and frame.tlvl_dropdown.OverrideText then
        frame.tlvl_dropdown:OverrideText(text)
    elseif frame.tlvl_dropdown and frame.tlvl_dropdown.SetDefaultText then
        frame.tlvl_dropdown:SetDefaultText(text)
    end
    if frame.tlvl_cycle_btn then
        frame.tlvl_cycle_btn:SetText(text)
    end
end

local function update_target_armor_control(frame, dataset)
    if not frame then return end
    local mode = ns.GetTargetArmorMode()
    local base_arm = (dataset and dataset.state and (dataset.state.target_base_armor or dataset.state.target_armor)) or 3731
    local text = ns.FormatArmorModeMenu(mode, base_arm)
    if frame.tarm_dropdown and frame.tarm_dropdown.OverrideText then
        frame.tarm_dropdown:OverrideText(text)
    elseif frame.tarm_dropdown and frame.tarm_dropdown.SetDefaultText then
        frame.tarm_dropdown:SetDefaultText(text)
    end
    if frame.tarm_cycle_btn then
        frame.tarm_cycle_btn:SetText(text)
    end
end

local function create_target_debuff_row(parent, idx)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(SETTING_ROW_HEIGHT)

    local check = CreateFrame("CheckButton", "SpellPlotTargetDebuffCheck" .. idx, row, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("LEFT", row, "LEFT", 0, 0)
    if check.Text then
        check.Text:SetText("")
        check.Text:Hide()
    end
    check:SetHitRectInsets(0, -(SIDE_CONTENT_WIDTH - 26), 0, 0)

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", check, "RIGHT", 2, 0)
    label:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)

    check:SetScript("OnClick", function(self)
        local def = row.def
        if not def then return end
        local checked = self:GetChecked() and true or false
        play_native_sound(
            checked and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF",
            checked and 856 or 857
        )
        ns.SetTargetDebuff(def.key, checked)
        UI.Refresh(false)
    end)
    check:SetScript("OnEnter", function(self)
        local def = row.def
        if not def then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT", -6, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine(def.title or def.label, 1.0, 0.82, 0)
        GameTooltip:AddLine(def.desc, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    check:SetScript("OnLeave", function() GameTooltip:Hide() end)

    row.check = check
    row.label = label
    return row
end

local function layout_stat_adjustments(frame, content, dataset, y)
    local tab_def = dataset.tab_def
    local tid = tab_def.id
    local defs = ns.GetTabStatDeltaDefs(tid)
    local has_overrides = dataset.has_stat_overrides and true or false

    frame.set_stats_hdr:ClearAllPoints()
    frame.set_stats_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
    frame.set_stats_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
    frame.set_stats_hdr:Show()
    frame.set_stats_reset_btn:SetShown(has_overrides)
    y = y - 22

    for i, def in ipairs(defs) do
        local row = frame.stat_delta_rows[i]
        if not row then
            row = create_stat_delta_row(content, frame)
            frame.stat_delta_rows[i] = row
        end
        row.def = def
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)

        row.label:SetText(def.label)
        row.suffix:SetText(def.suffix or "")

        local cur = ns.GetStatDelta(tid, def.key)
        if not row.box:HasFocus() then
            row.box:SetText(ns.FormatStatDelta(def.key, cur))
            style_delta_box(row.box, cur)
        end

        row:Show()
        y = y - SETTING_ROW_HEIGHT
    end

    for i = #defs + 1, #frame.stat_delta_rows do
        frame.stat_delta_rows[i].def = nil
        frame.stat_delta_rows[i]:Hide()
    end

    return y - 10
end

rebuild_settings = function(frame, dataset)
    if not frame or not frame.settings_content or not dataset then return end
    local content = frame.settings_content
    local tab_def = dataset.tab_def
    local is_heal = tab_def and tab_def.is_heal and true or false
    local y = -4

    -- Hide sections belonging to the inactive tab mode without bouncing active controls (preserves EditBox focus)
    if not is_heal then
        frame.set_buffs_hdr:Hide()
        frame.set_amp_row:Hide()
        frame.set_aoe_heal_hdr:Hide()
        frame.set_oh_hdr:Hide()
        frame.set_heal_btns:Hide()
        for _, r in ipairs(frame.aoe_target_rows) do
            r.entry = nil
            r:Hide()
        end
        for _, r in ipairs(frame.oh_setting_rows) do
            r.entry = nil
            r:Hide()
        end
    else
        frame.set_enc_hdr:Hide()
        frame.set_enc_wrap:Hide()
        frame.set_enc_note:Hide()
        frame.set_tlvl_hdr:Hide()
        frame.set_tlvl_wrap:Hide()
        frame.set_tarm_wrap:Hide()
        frame.set_model_text:Hide()
        frame.set_tdebuffs_hdr:Hide()
        for _, r in ipairs(frame.tdebuff_rows) do
            r.def = nil
            r:Hide()
        end
    end

    if is_heal then
        -- 1. Target Buffs
        frame.set_buffs_hdr:ClearAllPoints()
        frame.set_buffs_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        frame.set_buffs_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
        frame.set_buffs_hdr:Show()
        y = y - 22

        local amp_on = ns.GetWithAmplifyMagic()
        frame.set_amp_check:SetChecked(amp_on)
        if amp_on then
            frame.set_amp_label:SetTextColor(0.58, 0.88, 1.0)
        else
            frame.set_amp_label:SetTextColor(0.86, 0.88, 0.92)
        end
        frame.set_amp_row:ClearAllPoints()
        frame.set_amp_row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        frame.set_amp_row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
        frame.set_amp_row:Show()
        y = y - 32

        -- 2. Stat Adjustments (+/- hypothetical deltas)
        y = layout_stat_adjustments(frame, content, dataset, y)

        -- 3. AoE Heal Targets (only shown when known AoE healing spells exist)
        local aoe_heals = dataset.aoe_heal_spells or {}
        if #aoe_heals > 0 then
            frame.set_aoe_heal_hdr:ClearAllPoints()
            frame.set_aoe_heal_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
            frame.set_aoe_heal_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
            frame.set_aoe_heal_hdr:Show()
            y = y - 22

            for i, entry in ipairs(aoe_heals) do
                local row = frame.aoe_target_rows[i]
                if not row then
                    row = create_aoe_target_row(content, frame)
                    frame.aoe_target_rows[i] = row
                end
                row.entry = entry
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
                row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)

                local c = entry.color or { 0.85, 0.85, 0.88 }
                row.dot:SetVertexColor(c[1], c[2], c[3], 1.0)
                row.label:SetText(entry.name)
                row.label:SetTextColor(c[1], c[2], c[3])
                row.suffix:SetText((entry.max_target == math.huge) and "tgt" or ("/" .. tostring(entry.max_target)))

                local cur = ns.GetSpellTargets(entry.base_id, entry.max_target)
                local def_n = ns.GetDefaultSpellTargets(entry.max_target)
                if not row.box:HasFocus() then
                    row.box:SetText(tostring(cur))
                    style_num_box(row.box, cur ~= def_n)
                end

                row:Show()
                y = y - SETTING_ROW_HEIGHT
            end
            y = y - 10
        else
            frame.set_aoe_heal_hdr:Hide()
        end
        for i = #aoe_heals + 1, #frame.aoe_target_rows do
            frame.aoe_target_rows[i].entry = nil
            frame.aoe_target_rows[i]:Hide()
        end

        -- 4. Overhealing %
        local oh_list = dataset.overheal_spells or {}
        if #oh_list > 0 then
            frame.set_oh_hdr:ClearAllPoints()
            frame.set_oh_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
            frame.set_oh_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
            frame.set_oh_hdr:Show()
            y = y - 22

            for i, entry in ipairs(oh_list) do
                local row = frame.oh_setting_rows[i]
                if not row then
                    row = create_oh_setting_row(content, frame)
                    frame.oh_setting_rows[i] = row
                end
                row.entry = entry
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
                row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)

                local c = entry.color or { 0.85, 0.85, 0.88 }
                row.dot:SetVertexColor(c[1], c[2], c[3], 1.0)
                row.label:SetText(entry.name)
                row.label:SetTextColor(c[1], c[2], c[3])

                local cur = ns.GetOverhealPct(entry.oh_key)
                if not row.box:HasFocus() then
                    row.box:SetText(tostring(cur))
                    style_num_box(row.box, cur > 0)
                end

                row:Show()
                y = y - SETTING_ROW_HEIGHT
            end

            y = y - 10
            frame.set_heal_btns:ClearAllPoints()
            frame.set_heal_btns:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
            frame.set_heal_btns:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
            frame.set_heal_btns:Show()
            y = y - 28
        else
            frame.set_oh_hdr:Hide()
            frame.set_heal_btns:Hide()
        end
        for i = #oh_list + 1, #frame.oh_setting_rows do
            frame.oh_setting_rows[i].entry = nil
            frame.oh_setting_rows[i]:Hide()
        end
    else
        -- 1. Encounter Targets
        frame.set_enc_hdr:ClearAllPoints()
        frame.set_enc_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        frame.set_enc_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
        frame.set_enc_hdr:Show()
        y = y - 24

        update_enc_targets_control(frame)
        frame.set_enc_wrap:ClearAllPoints()
        frame.set_enc_wrap:SetPoint("TOPLEFT", content, "TOPLEFT", 2, y)
        frame.set_enc_wrap:SetPoint("TOPRIGHT", content, "TOPRIGHT", -2, y)
        frame.set_enc_wrap:Show()
        y = y - 28

        if dataset.has_aoe_spells then
            frame.set_enc_note:SetText("All AoE abilities on this tab scale uniformly up to their target cap.")
        else
            frame.set_enc_note:SetText("No AoE abilities on this tab (single-target only).")
        end
        frame.set_enc_note:ClearAllPoints()
        frame.set_enc_note:SetPoint("TOPLEFT", content, "TOPLEFT", 4, y)
        frame.set_enc_note:SetPoint("TOPRIGHT", content, "TOPRIGHT", -4, y)
        frame.set_enc_note:Show()
        local note_h = math.max(24, math.ceil((frame.set_enc_note:GetStringHeight() or 24) + 0.5))
        y = y - note_h - 12

        -- 2. Target Level (+0 to +3 Boss) & optional Target Armor Shred + live model summary
        frame.set_tlvl_hdr.text:SetText(dataset.uses_target_armor and "Target Level & Armor" or "Target Level")
        frame.set_tlvl_hdr:ClearAllPoints()
        frame.set_tlvl_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        frame.set_tlvl_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
        frame.set_tlvl_hdr:Show()
        y = y - 24

        update_target_level_control(frame, dataset)
        frame.set_tlvl_wrap:ClearAllPoints()
        frame.set_tlvl_wrap:SetPoint("TOPLEFT", content, "TOPLEFT", 2, y)
        frame.set_tlvl_wrap:SetPoint("TOPRIGHT", content, "TOPRIGHT", -2, y)
        frame.set_tlvl_wrap:Show()
        y = y - 26

        if dataset.uses_target_armor then
            update_target_armor_control(frame, dataset)
            frame.set_tarm_wrap:ClearAllPoints()
            frame.set_tarm_wrap:SetPoint("TOPLEFT", content, "TOPLEFT", 2, y)
            frame.set_tarm_wrap:SetPoint("TOPRIGHT", content, "TOPRIGHT", -2, y)
            frame.set_tarm_wrap:Show()
            y = y - 26
        else
            frame.set_tarm_wrap:Hide()
        end

        local st = dataset.state
        local diff = dataset.target_level_diff or ns.GetTargetLevelDiff()
        local tarm = st and st.target_armor or 3731
        local spell_miss = math.floor(ns.Engine.GetSpellBaseMiss(diff) * 100 + 0.5)
        local phys_miss = ns.Engine.GetPhysBaseMiss(diff) * 100
        local gap = diff * 5
        local dodge_pct = (0.05 + gap * 0.001) * 100
        local parry_pct = ((gap >= 11) and 0.14 or (0.05 + gap * 0.001)) * 100
        local supp_pct = gap * 0.2
        local cls = (st and st.player_class) or ns.GetPlayerClass()
        local model_desc
        if tab_def.id == "damage" then
            if cls == "HUNTER" then
                model_desc = string.format("%d armor · %.1f%% base miss · %.1f%% crit supp.", tarm, phys_miss, supp_pct)
            elseif cls == "SHAMAN" then
                model_desc = string.format("%d%% spell / %.1f%% melee miss · %d armor", spell_miss, phys_miss, tarm)
            elseif cls == "PALADIN" then
                model_desc = string.format("%d%% spell / %.1f%% melee miss · Holy ignores armor", spell_miss, phys_miss)
            else
                model_desc = string.format("%d%% base spell miss · 0%% floor · 0 resist", spell_miss)
            end
        elseif tab_def.id == "rage" then
            model_desc = string.format("%d armor · Front: %.1f%% miss, %.1f%% dodge, %.1f%% parry", tarm, phys_miss, dodge_pct, parry_pct)
        elseif tab_def.id == "energy" then
            model_desc = string.format("%d armor · Behind: %.1f%% miss, %.1f%% dodge · %d CP", tarm, phys_miss, dodge_pct, tab_def.combo_points or 5)
        else
            model_desc = string.format("%d armor", tarm)
        end
        frame.set_model_text:SetText(model_desc)
        frame.set_model_text:ClearAllPoints()
        frame.set_model_text:SetPoint("TOPLEFT", content, "TOPLEFT", 4, y)
        frame.set_model_text:SetPoint("TOPRIGHT", content, "TOPRIGHT", -4, y)
        frame.set_model_text:Show()
        local model_h = math.max(24, math.ceil((frame.set_model_text:GetStringHeight() or 24) + 0.5))
        y = y - model_h - 12

        -- 3. Raid Target Debuffs (class-filtered; only Damage tabs)
        local debuff_defs = ns.GetTabTargetDebuffDefs(tab_def.id)
        if #debuff_defs > 0 then
            frame.set_tdebuffs_hdr:ClearAllPoints()
            frame.set_tdebuffs_hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
            frame.set_tdebuffs_hdr:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
            frame.set_tdebuffs_hdr:Show()
            y = y - 22

            for i, def in ipairs(debuff_defs) do
                local row = frame.tdebuff_rows[i]
                if not row then
                    row = create_target_debuff_row(content, i)
                    frame.tdebuff_rows[i] = row
                end
                row.def = def
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
                row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)

                local on = ns.GetTargetDebuff(def.key)
                row.check:SetChecked(on)
                row.label:SetText(def.label)
                if on then
                    row.label:SetTextColor(0.58, 0.88, 1.0)
                else
                    row.label:SetTextColor(0.86, 0.88, 0.92)
                end

                row:Show()
                y = y - SETTING_ROW_HEIGHT
            end
            y = y - 10
        else
            frame.set_tdebuffs_hdr:Hide()
        end
        for i = #debuff_defs + 1, #frame.tdebuff_rows do
            frame.tdebuff_rows[i].def = nil
            frame.tdebuff_rows[i]:Hide()
        end

        -- 4. Stat Adjustments (+/- hypothetical deltas)
        y = layout_stat_adjustments(frame, content, dataset, y)
    end

    content:SetHeight(math.max(1, -y + 8))
end

local function update_override_banner(frame, dataset)
    if not frame or not frame.override_banner or not frame.plot then return end
    local has_overrides = (dataset and dataset.has_stat_overrides and dataset.stat_override_summary) and true or false
    if has_overrides then
        frame.override_banner.text:SetText(
            "|TInterface\\DialogFrame\\UI-Dialog-Icon-AlertNew:14:14:0:0|t |cFFFFCA4AStat Overrides:|r " .. dataset.stat_override_summary
        )
        frame.override_banner:Show()
        frame.plot:ClearAllPoints()
        frame.plot:SetPoint("TOPLEFT", frame.override_banner, "BOTTOMLEFT", 0, -4)
        frame.plot:SetPoint("BOTTOMRIGHT", frame.side_panel, "BOTTOMLEFT", -6, 0)
    else
        frame.override_banner:Hide()
        frame.plot:ClearAllPoints()
        frame.plot:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -60)
        frame.plot:SetPoint("BOTTOMRIGHT", frame.side_panel, "BOTTOMLEFT", -6, 0)
    end
    if frame.settings_tab_btn and frame.settings_tab_btn.label then
        frame.settings_tab_btn.label:SetText(has_overrides and "Settings |cFFFFB830*|r" or "Settings")
    end
end

local function update_side_mode(frame)
    if not frame then return end
    local is_spells = (active_side_mode ~= "settings")

    frame.spells_view:SetShown(is_spells)
    frame.settings_view:SetShown(not is_spells)

    local function style_subtab(btn, active)
        if active then
            btn.bg:SetColorTexture(0.18, 0.15, 0.10, 0.72)
            btn.accent:Show()
            btn.label:SetTextColor(1.0, 0.82, 0.0)
        else
            btn.bg:SetColorTexture(0.0, 0.0, 0.0, 0.42)
            btn.accent:Hide()
            btn.label:SetTextColor(0.68, 0.70, 0.74)
        end
    end

    style_subtab(frame.spells_tab_btn, is_spells)
    style_subtab(frame.settings_tab_btn, not is_spells)
end

local function update_bottom_tabs(frame)
    local active_tab = ns.db.active_tab
    for _, tab in ipairs(frame.tab_buttons) do
        if tab.tab_id == active_tab then
            if PanelTemplates_SelectTab then PanelTemplates_SelectTab(tab) end
        else
            if PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(tab) end
        end
    end
end

local function show_assumptions_tooltip(btn)
    local tab_def = (current_dataset and current_dataset.tab_def) or ns.GetTabDef(ns.db and ns.db.active_tab)
    local state = (current_dataset and current_dataset.state) or ns.State.GetSnapshot(false)
    local class_mod = ns.GetClassModule()

    GameTooltip:SetOwner(btn, "ANCHOR_TOPLEFT", 0, 6)
    GameTooltip:ClearLines()
    GameTooltip:AddLine("Assumptions — " .. (tab_def and tab_def.label or "SpellPlot"), 1.0, 0.82, 0)

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Global", 0.95, 0.86, 0.48)
    GameTooltip:AddLine("• Pre-combat stats only (frozen in combat; no live combat procs).", 0.88, 0.90, 0.94, true)
    GameTooltip:AddLine("• Procs are never averaged in; rank-flipping procs appear as separate [Tag] curves.", 0.88, 0.90, 0.94, true)
    GameTooltip:AddLine("• Throughput = per execute time (max(cast, GCD), channel, or swing); DoTs/HoTs assume full duration.", 0.88, 0.90, 0.94, true)
    GameTooltip:AddLine("• Score % = slider-weighted blend of normalized X & Y, scaled so #1 = 100%.", 0.88, 0.90, 0.94, true)

    if tab_def then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(tab_def.label, 0.95, 0.86, 0.48)

        if tab_def.id == "heal" then
            GameTooltip:AddLine("• Downranking: -5% +Healing/lvl beyond 12 levels past rank max (10% floor).", 0.88, 0.90, 0.94, true)
            GameTooltip:AddLine("• Distinct healing talents stack multiplicatively.", 0.88, 0.90, 0.94, true)
        elseif tab_def.id == "damage" then
            local tlvl = state and state.target_level or 63
            local diff = (current_dataset and current_dataset.target_level_diff) or ns.GetTargetLevelDiff()
            local tgt_lbl = ns.FormatTargetLevelShort(diff, tlvl)
            local spell_miss = math.floor(ns.Engine.GetSpellBaseMiss(diff) * 100 + 0.5)
            local cls = (state and state.player_class) or ns.GetPlayerClass()
            if cls == "HUNTER" then
                GameTooltip:AddLine(string.format("• Target: %s (%d armor, %.1f%% base miss).", tgt_lbl, state and state.target_armor or 3731, ns.Engine.GetPhysBaseMiss(diff) * 100), 0.88, 0.90, 0.94, true)
            else
                GameTooltip:AddLine(string.format("• Target: %s (%d%% base spell miss, 0%% floor, 0 resist).", tgt_lbl, spell_miss), 0.88, 0.90, 0.94, true)
            end
        elseif tab_def.id == "rage" then
            local tlvl = state and state.target_level or 63
            local tarm = state and state.target_armor or 3731
            local diff = (current_dataset and current_dataset.target_level_diff) or ns.GetTargetLevelDiff()
            local tgt_lbl = ns.FormatTargetLevelShort(diff, tlvl)
            GameTooltip:AddLine(string.format("• Target: %s (%d armor, from front: Dodge/Parry/Block).", tgt_lbl, tarm), 0.88, 0.90, 0.94, true)
        elseif tab_def.id == "energy" then
            local tlvl = state and state.target_level or 63
            local tarm = state and state.target_armor or 3731
            local diff = (current_dataset and current_dataset.target_level_diff) or ns.GetTargetLevelDiff()
            local tgt_lbl = ns.FormatTargetLevelShort(diff, tlvl)
            GameTooltip:AddLine(string.format("• Target: %s (%d armor, from behind: Dodge only); finishers at %d CP.", tgt_lbl, tarm, tab_def.combo_points or 5), 0.88, 0.90, 0.94, true)
        end

        if current_dataset and current_dataset.target_debuff_summary then
            GameTooltip:AddLine("• Raid target debuffs: " .. current_dataset.target_debuff_summary .. ".", 0.58, 0.88, 1.0, true)
        end

        if current_dataset and current_dataset.has_stat_overrides and current_dataset.stat_override_summary then
            GameTooltip:AddLine("• Active stat overrides: " .. current_dataset.stat_override_summary .. " (hypothetical sandbox).", 1.0, 0.78, 0.30, true)
        end

        if class_mod and class_mod.GetTabNotes then
            local notes = class_mod.GetTabNotes(tab_def.id, state)
            if notes then
                for _, n in ipairs(notes) do
                    GameTooltip:AddLine("• " .. n.text, n.r or 0.88, n.g or 0.90, n.b or 0.94, true)
                end
            end
        end

        local omitted = class_mod and class_mod.omitted_notes and class_mod.omitted_notes[tab_def.id]
        if omitted then
            GameTooltip:AddLine("• Omitted: " .. omitted, 0.78, 0.74, 0.70, true)
        end
    end

    GameTooltip:Show()
end

function UI.UpdateStatusBar()
    if not main_frame or not current_dataset then return end
    local visible_series = 0
    for _, s in ipairs(current_dataset.series) do
        if not s.hidden and #s.points > 0 then
            visible_series = visible_series + 1
        end
    end

    local parts = {}
    if current_dataset.top_point then
        local tp = current_dataset.top_point
        local r_str = (tp.rank and tp.rank > 0) and (" R" .. tp.rank) or ""
        parts[#parts + 1] = string.format("|cFFFFD100Best (#1): %s%s|r", tp.name, r_str)
    end
    local rank_word = current_dataset.visible_points == 1 and "rank" or "ranks"
    local curve_word = visible_series == 1 and "curve" or "curves"
    parts[#parts + 1] = string.format("%d %s · %d %s", current_dataset.visible_points, rank_word, visible_series, curve_word)
    if current_dataset.tab_def and not current_dataset.tab_def.is_heal then
        if current_dataset.has_aoe_spells and (current_dataset.aoe_targets or 1) > 1 then
            parts[#parts + 1] = string.format("|cFF88E09A%d targets|r", current_dataset.aoe_targets)
        end
        local diff = current_dataset.target_level_diff or 3
        local tgt_lbl = current_dataset.target_label_short or "+3 Boss"
        if diff ~= 3 then
            parts[#parts + 1] = "|cFF88D8FFvs " .. tgt_lbl .. "|r"
        else
            parts[#parts + 1] = "vs " .. tgt_lbl
        end
        if current_dataset.target_debuff_summary then
            parts[#parts + 1] = "|cFF77CCFF+" .. current_dataset.target_debuff_summary .. "|r"
        end
    elseif current_dataset.with_amplify_magic then
        parts[#parts + 1] = string.format("|cFF77CCFF+Amp Magic (+%d)|r", ns.AMPLIFY_MAGIC_HEAL_POWER or 225)
    end
    if current_dataset.is_combat_cached then
        parts[#parts + 1] = "|cFF99BBCCPre-combat snapshot|r"
    end
    main_frame.status_text:SetText(table.concat(parts, "   ·   "))
end

function UI.Refresh(force_refresh)
    if not main_frame or not main_frame:IsShown() then
        return
    end
    local tab_def = ns.GetTabDef(ns.db.active_tab)
    ns.db.active_tab = tab_def.id

    current_dataset = ns.Data.BuildDataset(tab_def.id, ns.db.aoe_targets, force_refresh)

    local title_str = "Spell Efficiency — " .. tab_def.label
    if main_frame.SetTitle then
        main_frame:SetTitle(title_str)
    elseif main_frame.TitleText then
        main_frame.TitleText:SetText(title_str)
    end

    update_bottom_tabs(main_frame)
    update_side_mode(main_frame)
    update_override_banner(main_frame, current_dataset)
    rebuild_legend(main_frame, current_dataset)
    rebuild_settings(main_frame, current_dataset)
    main_frame.plot:Render(current_dataset)
    UI.UpdateStatusBar()
end

function UI.ResetGeometry()
    ns.db.point = nil
    ns.db.width = ns.DEFAULTS.width
    ns.db.height = ns.DEFAULTS.height
    local f = UI.Create()
    f:ClearAllPoints()
    f:SetSize(ns.db.width, ns.db.height)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    if f:IsShown() then
        UI.Refresh(false)
    end
end

function UI.Create()
    if main_frame then
        return main_frame
    end

    local shell_template = has_template("PortraitFrameTemplate") and "PortraitFrameTemplate" or "BasicFrameTemplateWithInset"
    local frame = CreateFrame("Frame", "SpellPlotFrame", UIParent, shell_template)
    frame:SetSize(ns.db.width or 800, ns.db.height or 540)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(640, 440, 1200, 840)
    elseif frame.SetMinResize then
        frame:SetMinResize(640, 440)
        frame:SetMaxResize(1200, 840)
    end

    if ns.db.point then
        frame:SetPoint(ns.db.point[1], UIParent, ns.db.point[2], ns.db.point[3], ns.db.point[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end

    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        ns.db.point = { p, rp, x, y }
    end)

    if frame.SetTitle then
        frame:SetTitle("Spell Efficiency")
    elseif frame.TitleText then
        frame.TitleText:SetText("Spell Efficiency")
    end
    if frame.SetPortraitToAsset then
        frame:SetPortraitToAsset(ns.ICON_TEXTURE)
    elseif frame.SetPortraitTextureRaw then
        frame:SetPortraitTextureRaw(ns.ICON_TEXTURE)
    end

    if _G.UIPanelWindows then
        _G.UIPanelWindows["SpellPlotFrame"] = { area = "left", pushable = 1, whileDead = 1 }
    end
    if _G.UISpecialFrames then
        table.insert(_G.UISpecialFrames, "SpellPlotFrame")
    end

    -- Top Header Band: clean full-width Priority Slider only
    local top_anchor_left = (shell_template == "PortraitFrameTemplate") and 62 or 12
    local slider_host = CreateFrame("Frame", nil, frame)
    slider_host:SetHeight(24)
    slider_host:SetPoint("TOPLEFT", frame, "TOPLEFT", top_anchor_left, -31)
    slider_host:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -31)
    frame.slider_host = slider_host

    -- Bottom Action Bar: Info ("i") icon + Status Summary (left) + Refresh (right)
    local refresh_btn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    refresh_btn:SetSize(78, 22)
    refresh_btn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -22, 8)
    refresh_btn:SetText("Refresh")
    refresh_btn:SetScript("OnClick", function()
        play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
        UI.Refresh(true)
    end)

    local info_btn = CreateFrame("Button", nil, frame)
    info_btn:SetSize(18, 18)
    info_btn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 10)
    local info_tex = info_btn:CreateTexture(nil, "ARTWORK")
    info_tex:SetAllPoints()
    info_tex:SetTexture("Interface\\FriendsFrame\\InformationIcon")
    local info_hl = info_btn:CreateTexture(nil, "HIGHLIGHT")
    info_hl:SetAllPoints()
    info_hl:SetTexture("Interface\\FriendsFrame\\InformationIcon")
    info_hl:SetBlendMode("ADD")
    info_hl:SetAlpha(0.45)
    info_btn:SetScript("OnEnter", function(self)
        show_assumptions_tooltip(self)
    end)
    info_btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    frame.info_btn = info_btn

    local status_text = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    status_text:SetPoint("LEFT", info_btn, "RIGHT", 6, 0)
    status_text:SetPoint("RIGHT", refresh_btn, "LEFT", -10, 0)
    status_text:SetJustifyH("LEFT")
    frame.status_text = status_text

    -- Right-Side Inset Panel: Spells | Settings Toggle
    local side_panel = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
    side_panel:SetWidth(SIDE_PANEL_WIDTH)
    side_panel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -60)
    side_panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 36)
    frame.side_panel = side_panel

    local subtab_bar = CreateFrame("Frame", nil, side_panel)
    subtab_bar:SetPoint("TOPLEFT", side_panel, "TOPLEFT", 3, -3)
    subtab_bar:SetPoint("TOPRIGHT", side_panel, "TOPRIGHT", -3, -3)
    subtab_bar:SetHeight(24)

    local function create_subtab_button(mode_key, title)
        local btn = CreateFrame("Button", nil, subtab_bar)
        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0.42)
        btn.bg = bg

        local hover = btn:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.08)

        local accent = btn:CreateTexture(nil, "OVERLAY")
        accent:SetHeight(2)
        accent:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
        accent:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
        accent:SetColorTexture(0.95, 0.78, 0.24, 0.92)
        accent:Hide()
        btn.accent = accent

        local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("CENTER", btn, "CENTER", 0, 1)
        lbl:SetText(title)
        btn.label = lbl

        btn:SetScript("OnClick", function()
            if active_side_mode ~= mode_key then
                clear_settings_focus(frame)
                play_native_sound("IG_CHARACTER_INFO_TAB", 841)
                active_side_mode = mode_key
                update_side_mode(frame)
                if mode_key == "settings" and current_dataset then
                    rebuild_settings(frame, current_dataset)
                end
            end
        end)
        return btn
    end

    local half_w = math.floor((SIDE_PANEL_WIDTH - 6) * 0.5)
    local spells_tab_btn = create_subtab_button("spells", "Spells")
    spells_tab_btn:SetPoint("TOPLEFT", subtab_bar, "TOPLEFT", 0, 0)
    spells_tab_btn:SetPoint("BOTTOMLEFT", subtab_bar, "BOTTOMLEFT", 0, 0)
    spells_tab_btn:SetWidth(half_w)
    frame.spells_tab_btn = spells_tab_btn

    local settings_tab_btn = create_subtab_button("settings", "Settings")
    settings_tab_btn:SetPoint("TOPLEFT", spells_tab_btn, "TOPRIGHT", 0, 0)
    settings_tab_btn:SetPoint("BOTTOMRIGHT", subtab_bar, "BOTTOMRIGHT", 0, 0)
    frame.settings_tab_btn = settings_tab_btn

    local subtab_mid = subtab_bar:CreateTexture(nil, "OVERLAY")
    subtab_mid:SetWidth(1)
    subtab_mid:SetPoint("TOP", spells_tab_btn, "TOPRIGHT", 0, -2)
    subtab_mid:SetPoint("BOTTOM", spells_tab_btn, "BOTTOMRIGHT", 0, 2)
    subtab_mid:SetColorTexture(0.45, 0.40, 0.30, 0.45)

    local subtab_line = side_panel:CreateTexture(nil, "OVERLAY")
    subtab_line:SetPoint("TOPLEFT", subtab_bar, "BOTTOMLEFT", 0, 0)
    subtab_line:SetPoint("TOPRIGHT", subtab_bar, "BOTTOMRIGHT", 0, 0)
    subtab_line:SetHeight(1)
    subtab_line:SetColorTexture(0.45, 0.40, 0.30, 0.60)

    -- View 1: Spells Legend
    local spells_view = CreateFrame("Frame", nil, side_panel)
    spells_view:SetPoint("TOPLEFT", side_panel, "TOPLEFT", 0, -28)
    spells_view:SetPoint("BOTTOMRIGHT", side_panel, "BOTTOMRIGHT", 0, 0)
    frame.spells_view = spells_view

    local col_bg = spells_view:CreateTexture(nil, "ARTWORK")
    col_bg:SetPoint("TOPLEFT", spells_view, "TOPLEFT", 3, 0)
    col_bg:SetPoint("TOPRIGHT", spells_view, "TOPRIGHT", -3, 0)
    col_bg:SetHeight(18)
    col_bg:SetColorTexture(0, 0, 0, 0.25)

    local col_line = spells_view:CreateTexture(nil, "OVERLAY")
    col_line:SetPoint("TOPLEFT", col_bg, "BOTTOMLEFT", 0, 0)
    col_line:SetPoint("TOPRIGHT", col_bg, "BOTTOMRIGHT", 0, 0)
    col_line:SetHeight(1)
    col_line:SetColorTexture(0.40, 0.36, 0.28, 0.40)

    local lh_spell = spells_view:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    lh_spell:SetPoint("LEFT", col_bg, "LEFT", 8, 0)
    lh_spell:SetText("Spell")

    local lh_best = spells_view:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    lh_best:SetPoint("RIGHT", col_bg, "RIGHT", -24, 0)
    lh_best:SetText("Best (% #1)")

    local legend_scroll = CreateFrame("ScrollFrame", "SpellPlotLegendScroll", spells_view, "UIPanelScrollFrameTemplate")
    legend_scroll:SetPoint("TOPLEFT", spells_view, "TOPLEFT", 4, -20)
    legend_scroll:SetPoint("BOTTOMRIGHT", spells_view, "BOTTOMRIGHT", -24, 6)

    local legend_content = CreateFrame("Frame", nil, legend_scroll)
    legend_content:SetWidth(SIDE_CONTENT_WIDTH)
    legend_content:SetHeight(1)
    legend_scroll:SetScrollChild(legend_content)
    frame.legend_content = legend_content
    frame.legend_rows = {}

    -- View 2: Live Settings Pane (updates the graph on the left in real time)
    local settings_view = CreateFrame("Frame", nil, side_panel)
    settings_view:SetPoint("TOPLEFT", side_panel, "TOPLEFT", 0, -28)
    settings_view:SetPoint("BOTTOMRIGHT", side_panel, "BOTTOMRIGHT", 0, 0)
    settings_view:Hide()
    frame.settings_view = settings_view

    local settings_scroll = CreateFrame("ScrollFrame", "SpellPlotSettingsScroll", settings_view, "UIPanelScrollFrameTemplate")
    settings_scroll:SetPoint("TOPLEFT", settings_view, "TOPLEFT", 4, -4)
    settings_scroll:SetPoint("BOTTOMRIGHT", settings_view, "BOTTOMRIGHT", -24, 6)

    local settings_content = CreateFrame("Frame", nil, settings_scroll)
    settings_content:SetWidth(SIDE_CONTENT_WIDTH)
    settings_content:SetHeight(1)
    settings_scroll:SetScrollChild(settings_content)
    frame.settings_content = settings_content

    -- Reusable Settings controls (Healing)
    frame.set_buffs_hdr = create_section_header(settings_content, "Target Buffs")

    local amp_row = CreateFrame("Frame", nil, settings_content)
    amp_row:SetHeight(24)
    local amp_check = CreateFrame("CheckButton", "SpellPlotAmpMagicCheck", amp_row, "UICheckButtonTemplate")
    amp_check:SetSize(24, 24)
    amp_check:SetPoint("LEFT", amp_row, "LEFT", 0, 0)
    if amp_check.Text then
        amp_check.Text:SetText("")
        amp_check.Text:Hide()
    end
    local amp_label = amp_row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    amp_label:SetPoint("LEFT", amp_check, "RIGHT", 2, 0)
    amp_label:SetPoint("RIGHT", amp_row, "RIGHT", -2, 0)
    amp_label:SetJustifyH("LEFT")
    amp_label:SetText(string.format("Amplify Magic (+%d)", ns.AMPLIFY_MAGIC_HEAL_POWER or 225))
    amp_check:SetHitRectInsets(0, -(SIDE_CONTENT_WIDTH - 26), 0, 0)
    amp_check:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        play_native_sound(
            checked and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF",
            checked and 856 or 857
        )
        ns.SetWithAmplifyMagic(checked)
        UI.Refresh(false)
    end)
    amp_check:SetScript("OnEnter", function(self)
        local bonus = ns.AMPLIFY_MAGIC_HEAL_POWER or 225
        GameTooltip:SetOwner(self, "ANCHOR_LEFT", -6, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine("With Amplify Magic", 1.0, 0.82, 0)
        GameTooltip:AddLine(
            string.format("Assumes your healing target has Amplify Magic (Rank 4): +%d Healing Power.", bonus),
            1, 1, 1, true
        )
        GameTooltip:AddLine(
            "Scales with each spell's coefficient and Forever downranking multiplier.",
            0.70, 0.74, 0.80, true
        )
        GameTooltip:Show()
    end)
    amp_check:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.set_amp_row = amp_row
    frame.set_amp_check = amp_check
    frame.set_amp_label = amp_label

    frame.set_aoe_heal_hdr = create_section_header(settings_content, "AoE Heal Targets")
    frame.aoe_target_rows = {}

    frame.set_oh_hdr = create_section_header(settings_content, "Overhealing %")
    frame.oh_setting_rows = {}

    local heal_btns = CreateFrame("Frame", nil, settings_content)
    heal_btns:SetHeight(24)
    local reset_def_btn = CreateFrame("Button", nil, heal_btns, "UIPanelButtonTemplate")
    reset_def_btn:SetSize(102, 22)
    reset_def_btn:SetPoint("LEFT", heal_btns, "LEFT", 2, 0)
    reset_def_btn:SetText("Defaults")
    reset_def_btn:SetScript("OnClick", function()
        play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
        reset_heal_settings(frame, false)
    end)

    local zero_oh_btn = CreateFrame("Button", nil, heal_btns, "UIPanelButtonTemplate")
    zero_oh_btn:SetSize(102, 22)
    zero_oh_btn:SetPoint("RIGHT", heal_btns, "RIGHT", -2, 0)
    zero_oh_btn:SetText("0% Overheal")
    zero_oh_btn:SetScript("OnClick", function()
        play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
        reset_heal_settings(frame, true)
    end)
    frame.set_heal_btns = heal_btns

    -- Reusable Settings controls (Damage / Rage / Energy)
    frame.set_enc_hdr = create_section_header(settings_content, "Encounter Targets")

    local enc_wrap = CreateFrame("Frame", nil, settings_content)
    enc_wrap:SetHeight(24)
    if has_template("WowStyle1DropdownTemplate") then
        local dd = CreateFrame("DropdownButton", "SpellPlotTargetsDropdown", enc_wrap, "WowStyle1DropdownTemplate")
        dd:SetPoint("LEFT", enc_wrap, "LEFT", 0, 0)
        dd:SetPoint("RIGHT", enc_wrap, "RIGHT", 0, 0)
        dd:SetHeight(22)
        dd:SetupMenu(function(_, root)
            root:CreateTitle("Encounter Targets")
            for _, count in ipairs({ 1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20 }) do
                local lbl = (count == 1) and "1 Target (Single)" or (tostring(count) .. " Targets")
                root:CreateRadio(lbl,
                    function() return ns.ClampTargets(ns.db.aoe_targets) == count end,
                    function()
                        ns.db.aoe_targets = count
                        update_enc_targets_control(frame)
                        UI.Refresh(false)
                    end)
            end
        end)
        frame.enc_targets_dropdown = dd
    else
        local lbl = enc_wrap:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", enc_wrap, "LEFT", 2, 0)
        lbl:SetText("Enemy Targets:")
        local box = create_num_input(enc_wrap, 38, 20)
        box:SetPoint("RIGHT", enc_wrap, "RIGHT", -2, 0)
        box:SetScript("OnEnterPressed", function(self)
            ns.db.aoe_targets = ns.ClampTargets(self:GetText())
            self:SetText(tostring(ns.db.aoe_targets))
            self:ClearFocus()
            UI.Refresh(false)
        end)
        box:SetScript("OnEscapePressed", function(self)
            self:SetText(tostring(ns.ClampTargets(ns.db.aoe_targets)))
            self:ClearFocus()
        end)
        frame.enc_targets_box = box
    end
    frame.set_enc_wrap = enc_wrap

    local enc_note = settings_content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    enc_note:SetJustifyH("LEFT")
    enc_note:SetWordWrap(true)
    frame.set_enc_note = enc_note

    frame.set_tlvl_hdr = create_section_header(settings_content, "Target Level")

    local tlvl_wrap = CreateFrame("Frame", nil, settings_content)
    tlvl_wrap:SetHeight(24)
    if has_template("WowStyle1DropdownTemplate") then
        local tdd = CreateFrame("DropdownButton", "SpellPlotTargetLevelDropdown", tlvl_wrap, "WowStyle1DropdownTemplate")
        tdd:SetPoint("LEFT", tlvl_wrap, "LEFT", 0, 0)
        tdd:SetPoint("RIGHT", tlvl_wrap, "RIGHT", 0, 0)
        tdd:SetHeight(22)
        tdd:SetupMenu(function(_, root)
            root:CreateTitle("Target Level (vs Player)")
            local plvl = (current_dataset and current_dataset.state and current_dataset.state.level) or 60
            for _, diff in ipairs({ 0, 1, 2, 3 }) do
                local lbl = ns.FormatTargetLevelMenu(diff, plvl)
                root:CreateRadio(lbl,
                    function() return ns.GetTargetLevelDiff() == diff end,
                    function()
                        ns.SetTargetLevelDiff(diff)
                        update_target_level_control(frame, current_dataset)
                        UI.Refresh(false)
                    end)
            end
        end)
        frame.tlvl_dropdown = tdd
    else
        local tbtn = CreateFrame("Button", nil, tlvl_wrap, "UIPanelButtonTemplate")
        tbtn:SetPoint("LEFT", tlvl_wrap, "LEFT", 0, 0)
        tbtn:SetPoint("RIGHT", tlvl_wrap, "RIGHT", 0, 0)
        tbtn:SetHeight(22)
        tbtn:SetScript("OnClick", function()
            play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
            local next_diff = (ns.GetTargetLevelDiff() + 1) % 4
            ns.SetTargetLevelDiff(next_diff)
            UI.Refresh(false)
        end)
        frame.tlvl_cycle_btn = tbtn
    end
    frame.set_tlvl_wrap = tlvl_wrap

    local tarm_wrap = CreateFrame("Frame", nil, settings_content)
    tarm_wrap:SetHeight(24)
    if has_template("WowStyle1DropdownTemplate") then
        local add = CreateFrame("DropdownButton", "SpellPlotTargetArmorDropdown", tarm_wrap, "WowStyle1DropdownTemplate")
        add:SetPoint("LEFT", tarm_wrap, "LEFT", 0, 0)
        add:SetPoint("RIGHT", tarm_wrap, "RIGHT", 0, 0)
        add:SetHeight(22)
        add:SetupMenu(function(_, root)
            root:CreateTitle("Target Armor Shred")
            local base_arm = (current_dataset and current_dataset.state and (current_dataset.state.target_base_armor or current_dataset.state.target_armor)) or 3731
            for _, mode in ipairs({ "none", "sunder_ff", "full" }) do
                local lbl = ns.FormatArmorModeMenu(mode, base_arm)
                root:CreateRadio(lbl,
                    function() return ns.GetTargetArmorMode() == mode end,
                    function()
                        ns.SetTargetArmorMode(mode)
                        update_target_armor_control(frame, current_dataset)
                        UI.Refresh(false)
                    end)
            end
        end)
        frame.tarm_dropdown = add
    else
        local abtn = CreateFrame("Button", nil, tarm_wrap, "UIPanelButtonTemplate")
        abtn:SetPoint("LEFT", tarm_wrap, "LEFT", 0, 0)
        abtn:SetPoint("RIGHT", tarm_wrap, "RIGHT", 0, 0)
        abtn:SetHeight(22)
        abtn:SetScript("OnClick", function()
            play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
            local cur = ns.GetTargetArmorMode()
            local nxt = (cur == "none") and "sunder_ff" or ((cur == "sunder_ff") and "full" or "none")
            ns.SetTargetArmorMode(nxt)
            UI.Refresh(false)
        end)
        frame.tarm_cycle_btn = abtn
    end
    frame.set_tarm_wrap = tarm_wrap

    local model_text = settings_content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    model_text:SetJustifyH("LEFT")
    model_text:SetWordWrap(true)
    frame.set_model_text = model_text

    frame.set_tdebuffs_hdr = create_section_header(settings_content, "Raid Target Debuffs")
    frame.tdebuff_rows = {}

    -- Shared Settings section: Manual Stat Adjustments (+/- final combat stats)
    local stats_hdr = create_section_header(settings_content, "Stat Adjustments")
    local stats_reset_btn = CreateFrame("Button", nil, stats_hdr)
    stats_reset_btn:SetSize(42, 16)
    stats_reset_btn:SetPoint("RIGHT", stats_hdr, "RIGHT", -2, 1)
    local stats_reset_lbl = stats_reset_btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stats_reset_lbl:SetAllPoints()
    stats_reset_lbl:SetJustifyH("RIGHT")
    stats_reset_lbl:SetText("Reset")
    stats_reset_lbl:SetTextColor(1.0, 0.74, 0.28)
    stats_reset_btn:SetScript("OnEnter", function()
        stats_reset_lbl:SetTextColor(1.0, 0.90, 0.55)
    end)
    stats_reset_btn:SetScript("OnLeave", function()
        stats_reset_lbl:SetTextColor(1.0, 0.74, 0.28)
    end)
    stats_reset_btn:SetScript("OnClick", function()
        if not current_dataset then return end
        clear_settings_focus(frame)
        play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_OFF", 857)
        ns.ResetTabStatDeltas(current_dataset.tab_def.id)
        UI.Refresh(false)
    end)
    stats_reset_btn:Hide()
    frame.set_stats_hdr = stats_hdr
    frame.set_stats_reset_btn = stats_reset_btn
    frame.stat_delta_rows = {}

    -- Active Stat Overrides Guardrail Banner (shown above plot whenever any delta != 0)
    local override_banner = CreateFrame("Frame", nil, frame)
    override_banner:SetHeight(24)
    override_banner:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -60)
    override_banner:SetPoint("TOPRIGHT", side_panel, "TOPLEFT", -6, 0)
    override_banner:EnableMouse(true)

    local ob_bg = override_banner:CreateTexture(nil, "BACKGROUND")
    ob_bg:SetAllPoints()
    ob_bg:SetColorTexture(0.26, 0.17, 0.03, 0.88)

    local ob_top = override_banner:CreateTexture(nil, "ARTWORK")
    ob_top:SetHeight(1)
    ob_top:SetPoint("TOPLEFT", override_banner, "TOPLEFT", 0, 0)
    ob_top:SetPoint("TOPRIGHT", override_banner, "TOPRIGHT", 0, 0)
    ob_top:SetColorTexture(0.95, 0.72, 0.20, 0.75)

    local ob_bot = override_banner:CreateTexture(nil, "ARTWORK")
    ob_bot:SetHeight(1)
    ob_bot:SetPoint("BOTTOMLEFT", override_banner, "BOTTOMLEFT", 0, 0)
    ob_bot:SetPoint("BOTTOMRIGHT", override_banner, "BOTTOMRIGHT", 0, 0)
    ob_bot:SetColorTexture(0.95, 0.72, 0.20, 0.75)

    local ob_reset = CreateFrame("Button", nil, override_banner, "UIPanelButtonTemplate")
    ob_reset:SetSize(54, 18)
    ob_reset:SetPoint("RIGHT", override_banner, "RIGHT", -4, 0)
    ob_reset:SetText("Reset")
    ob_reset:SetScript("OnClick", function()
        if not current_dataset then return end
        clear_settings_focus(frame)
        play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_OFF", 857)
        ns.ResetTabStatDeltas(current_dataset.tab_def.id)
        UI.Refresh(false)
    end)

    local ob_text = override_banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ob_text:SetPoint("LEFT", override_banner, "LEFT", 6, 0)
    ob_text:SetPoint("RIGHT", ob_reset, "LEFT", -6, 0)
    ob_text:SetJustifyH("LEFT")
    ob_text:SetWordWrap(false)
    override_banner.text = ob_text

    override_banner:SetScript("OnEnter", function(self)
        if not current_dataset or not current_dataset.stat_override_summary then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT", 0, -4)
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Hypothetical Stat Overrides Active", 1.0, 0.82, 0)
        GameTooltip:AddLine(current_dataset.stat_override_summary, 1.0, 0.92, 0.70, true)
        GameTooltip:AddLine("Chart values include your session-only stat adjustments from Settings (reset automatically on /reload). Click Reset to return to your actual pre-combat stats.", 0.82, 0.85, 0.90, true)
        GameTooltip:Show()
    end)
    override_banner:SetScript("OnLeave", function() GameTooltip:Hide() end)
    override_banner:Hide()
    frame.override_banner = override_banner

    -- Left-Side Scatter Plot Widget
    local plot = ns.Plot.Create(
        frame,
        function(hovered_base_id)
            update_legend_highlight(frame, hovered_base_id)
        end,
        function()
            if current_dataset then
                rebuild_legend(frame, current_dataset)
                UI.UpdateStatusBar()
            end
        end,
        slider_host
    )
    plot:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -60)
    plot:SetPoint("BOTTOMRIGHT", side_panel, "BOTTOMLEFT", -6, 0)
    frame.plot = plot

    -- Hanging Native Blizzard Bottom Tabs (only when the class has multiple tabs)
    frame.tab_buttons = {}
    local class_tabs = ns.GetClassTabs()
    if #class_tabs > 1 then
        local tab_tpl = has_template("PanelTabButtonTemplate") and "PanelTabButtonTemplate" or "CharacterFrameTabButtonTemplate"
        local prev_tab = nil
        for i, tab_def in ipairs(class_tabs) do
            local tab = CreateFrame("Button", "SpellPlotFrameTab" .. i, frame, tab_tpl)
            if i == 1 then
                tab:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, -30)
            else
                tab:SetPoint("LEFT", prev_tab, "RIGHT", 4, 0)
            end
            tab:SetClampedToScreen(true)
            if tab.Text then tab.Text:SetText(tab_def.label) else tab:SetText(tab_def.label) end
            tab.tab_id = tab_def.id
            tab:SetScript("OnClick", function()
                if ns.db.active_tab ~= tab_def.id then
                    clear_settings_focus(frame)
                    play_native_sound("IG_CHARACTER_INFO_TAB", 841)
                    ns.db.active_tab = tab_def.id
                    frame.plot:SetHighlightBaseID(nil)
                    UI.Refresh(false)
                end
            end)
            frame.tab_buttons[#frame.tab_buttons + 1] = tab
            prev_tab = tab
        end
    end

    -- Native Resize Grip
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        ns.db.width = math.floor(frame:GetWidth() + 0.5)
        ns.db.height = math.floor(frame:GetHeight() + 0.5)
        if current_dataset then
            frame.plot:Render(current_dataset)
        end
    end)

    frame:SetScript("OnShow", function()
        play_native_sound("IG_CHARACTER_INFO_OPEN", 839)
        UI.Refresh(true)
    end)

    frame:SetScript("OnHide", function()
        clear_settings_focus(frame)
        play_native_sound("IG_CHARACTER_INFO_CLOSE", 840)
        GameTooltip:Hide()
    end)

    update_side_mode(frame)
    frame:Hide()
    main_frame = frame
    return frame
end

function UI.Toggle()
    local frame = UI.Create()
    if InCombatLockdown and InCombatLockdown() then
        if frame:IsShown() then frame:Hide() else frame:Show() end
    elseif frame:IsShown() then
        if type(_G.HideUIPanel) == "function" then pcall(_G.HideUIPanel, frame) else frame:Hide() end
    else
        if type(_G.ShowUIPanel) == "function" and not ns.db.point then
            pcall(_G.ShowUIPanel, frame)
        else
            frame:Show()
        end
    end
end

function UI.IsShown()
    return main_frame ~= nil and main_frame:IsShown()
end

local function position_minimap_button(btn, angle_deg)
    local rad = math.rad(angle_deg or 220)
    local radius = (Minimap and Minimap:GetWidth() and (Minimap:GetWidth() * 0.5 + 10)) or 80
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

function UI.UpdateMinimapButton()
    if not minimap_btn or not ns.db then
        return
    end
    if ns.db.minimap_hide then
        minimap_btn:Hide()
    else
        minimap_btn:Show()
    end
end

-- Standalone native-styled minimap button (compatible with MinimapButtonButton auto-collection).
function UI.CreateMinimapButton()
    if minimap_btn or not _G.Minimap then
        return minimap_btn
    end

    local btn = CreateFrame("Button", "SpellPlotMinimapButton", _G.Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    if btn.SetFixedFrameStrata then btn:SetFixedFrameStrata(true) end
    btn:SetFrameLevel(8)
    if btn.SetFixedFrameLevel then btn:SetFixedFrameLevel(true) end
    btn:EnableMouse(true)
    btn:SetMovable(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("CENTER", btn, "CENTER", 0, 0)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
    icon:SetTexture(ns.ICON_TEXTURE)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local mask = btn:CreateMaskTexture()
    mask:SetTexture(MASK_CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    btn:SetScript("OnMouseDown", function(self)
        self.icon:SetPoint("CENTER", self, "CENTER", 1, -1)
    end)
    btn:SetScript("OnMouseUp", function(self)
        self.icon:SetPoint("CENTER", self, "CENTER", 0, 0)
    end)

    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if UI.IsShown() then
                play_native_sound("IG_MAINMENU_OPTION_CHECKBOX_ON", 856)
                UI.Refresh(true)
            else
                UI.Toggle()
            end
        else
            UI.Toggle()
        end
    end)

    btn:SetScript("OnDragStart", function(self)
        self.is_dragging = true
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function(f)
            local mx, my = _G.Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = _G.Minimap:GetEffectiveScale()
            if mx and my and cx and cy and scale and scale > 0 then
                local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
                if ns.db then
                    ns.db.minimap_angle = angle
                end
                position_minimap_button(f, angle)
            end
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self.is_dragging = false
        self:SetScript("OnUpdate", nil)
        self.icon:SetPoint("CENTER", self, "CENTER", 0, 0)
    end)

    btn:SetScript("OnEnter", function(self)
        if self.is_dragging then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("SpellPlot", 1.0, 0.82, 0)
        GameTooltip:AddLine("Spell throughput vs. resource efficiency plot", 0.82, 0.85, 0.90)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cFFFFFFFFLeft-click:|r Toggle graph window", 0.72, 0.78, 0.86)
        GameTooltip:AddLine("|cFFFFFFFFRight-click:|r Force refresh", 0.72, 0.78, 0.86)
        GameTooltip:AddLine("|cFFFFFFFFDrag:|r Move button", 0.72, 0.78, 0.86)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    position_minimap_button(btn, ns.db and ns.db.minimap_angle or 220)
    minimap_btn = btn
    UI.UpdateMinimapButton()
    return btn
end

-- Native Blizzard Options panel under Game Menu -> Options -> AddOns -> SpellPlot
function UI.RegisterOptions()
    if not _G.Settings or not _G.Settings.RegisterCanvasLayoutCategory then
        return
    end
    local panel = CreateFrame("Frame")
    panel.name = "SpellPlot"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("SpellPlot")

    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetWidth(520)
    desc:SetJustifyH("LEFT")
    desc:SetText(
        "Standalone spell throughput vs. resource efficiency graph for WoW Forever.\n" ..
        "Evaluates strictly from pre-combat character stats against a configurable target level (default +3 Boss, zero in-combat work).\n\n" ..
        "Slash commands: /splot, /splot heal, /splot dmg, /splot rage, /splot energy, /splot minimap, /splot refresh, /splot reset"
    )

    local open_btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open_btn:SetSize(160, 24)
    open_btn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -18)
    open_btn:SetText("Toggle Graph Window")
    open_btn:SetScript("OnClick", function()
        UI.Toggle()
    end)

    local reset_pos_btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset_pos_btn:SetSize(180, 24)
    reset_pos_btn:SetPoint("LEFT", open_btn, "RIGHT", 10, 0)
    reset_pos_btn:SetText("Reset Window Position")
    reset_pos_btn:SetScript("OnClick", function()
        UI.ResetGeometry()
    end)

    local reset_heal_btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset_heal_btn:SetSize(180, 24)
    reset_heal_btn:SetPoint("TOPLEFT", open_btn, "BOTTOMLEFT", 0, -10)
    reset_heal_btn:SetText("Reset Healing Defaults")
    reset_heal_btn:SetScript("OnClick", function()
        ns.ResetAllOverhealToDefaults()
        ns.ResetAllSpellTargetsToDefaults()
        if UI.IsShown() then
            UI.Refresh(false)
        end
    end)

    local reset_stats_btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset_stats_btn:SetSize(180, 24)
    reset_stats_btn:SetPoint("LEFT", reset_heal_btn, "RIGHT", 10, 0)
    reset_stats_btn:SetText("Reset Stat Overrides")
    reset_stats_btn:SetScript("OnClick", function()
        ns.ResetAllStatDeltas()
        if UI.IsShown() then
            UI.Refresh(false)
        end
    end)

    local mm_check = CreateFrame("CheckButton", "SpellPlotOptionsMinimapCheck", panel, "UICheckButtonTemplate")
    mm_check:SetSize(24, 24)
    mm_check:SetPoint("TOPLEFT", reset_heal_btn, "BOTTOMLEFT", -2, -14)
    if mm_check.Text then
        mm_check.Text:SetText("Show Minimap Button")
        mm_check.Text:SetFontObject("GameFontHighlight")
    end
    mm_check:SetScript("OnShow", function(self)
        self:SetChecked(not (ns.db and ns.db.minimap_hide))
    end)
    mm_check:SetScript("OnClick", function(self)
        local show = self:GetChecked() and true or false
        play_native_sound(
            show and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF",
            show and 856 or 857
        )
        if ns.db then
            ns.db.minimap_hide = not show
        end
        UI.UpdateMinimapButton()
    end)

    local category = _G.Settings.RegisterCanvasLayoutCategory(panel, panel.name, panel.name)
    _G.Settings.RegisterAddOnCategory(category)
end
