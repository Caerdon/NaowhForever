-- RaidsPage.lua: the Raids pages: each raid's bosses and their abilities to make reminders for, and the list of every reminder (ns.BuildRaidToolsTab).
local ns = _G.NaowhForever

local T = ns.THEME
local UI = ns.UI
local RT = ns.RaidTools
local Alerts, Editor, W = RT.Alerts, RT.Editor, RT.UI
local PAD, GAP = W.PAD, W.GAP

local LIST_WIDTH = 260
local LIST_ROW, LIST_HEAD, GROUP_HEAD = 38, 24, 30
local ROW_GAP = 2
local SCROLL_ROOM = 14
local ROW_WIDTH = LIST_WIDTH - SCROLL_ROOM
local ROW_ICON = 22
local CHECK_X = 8
local NAME_ROOM = 40
local MAX_BOSSES = 16
local GRID = { cols = 3, portrait = 64, minH = 66, maxH = 120, gap = 12, top = 34, nameSize = 15, hover = 0.08 }
local CARD_WIDTH = (W.PAGE_WIDTH - PAD * 2 - GRID.gap * (GRID.cols - 1)) / GRID.cols
local TEXT_INSET = 9
-- The Dungeon Journal's boss portraits, 2:1, by encounter; Forever's own bosses have none.
local PORTRAITS = { [1084] = 1379025 }
local PORTRAIT_CROP = { 0, 0.7, 0.15, 0.85 }
local BOSS_ART = "Interface\\AddOns\\NaowhForever_RaidTools\\Media\\Bosses\\"
local FULL_CROP = { 0, 1, 0, 1 }
local IMPORT_W, IMPORT_H, IMPORT_BOX_TOP, IMPORT_BUTTON_W = 600, 380, 74, 120
local ALL = "all"

local TEXT_BACK = "< Bosses"
local TEXT_REMINDERS = "%d reminders"
local TEXT_NO_REMINDERS = "No reminders"
local TEXT_NO_ENCOUNTER = "No encounter ID for this boss yet: its reminders fire when a fight starts under this name."
local TEXT_NO_ABILITIES = "No abilities known for this boss yet. Press + Reminder to make your own."
local TEXT_ADD, TEXT_CUSTOM = "+", "+ Reminder"
local TEXT_ABILITY = "Spell %d"
local TEXT_ON_BAR, TEXT_ON_MESSAGE = "  on bar %s", "  on message %s"
local TEXT_ON = { pull = "  on pull %s", cast = "  on cast %s", emote = "  on emote" }
local TEXT_ADD_HELP = "+ makes a new reminder for this ability. Click a reminder under it to edit it, right-click it for more."
local TEXT_GROUP_HELP = "Tick to turn the whole group on or off."
local TEXT_PICK = "No boss reminders yet. Press Create to make one, or pick a raid on the left."
local TEXT_PICK_RAID = "Pick a boss to see its abilities."
local TEXT_PICK_ABILITY = "Press + next to an ability to make a reminder for it."
local TEXT_SEARCH = "SEARCH"
local TEXT_CREATE, TEXT_IMPORT, TEXT_EXPORT_ALL, TEXT_CANCEL = "Create", "Import", "Export all", "Cancel"
local TEXT_CONFIRM_DELETE = "Delete the reminder \"%s\"?"
local TEXT_OFF = "  -  off"
local TEXT_IMPORT_TITLE = "Import Boss Reminders"
local TEXT_IMPORT_HELP = "Paste boss reminder lines from another player. They are added next to the ones you already have."
local TEXT_EXPORT_TITLE = "Export Boss Reminders"
local TEXT_IMPORTED = "%d boss reminders imported."
local TEXT_RESTORE_DELETED, TEXT_RESTORE_TITLE = "Restore %d Deleted", "Restore Deleted"
local TEXT_RESTORE_HELP = "Brings back the reminders from an imported profile that you deleted."
-- The right-click menu's labels, and what Copy takes from each editor tab; a reminder's name, text and spell stay its own.
local MENU = {
    text = { duplicate = "Duplicate", copy = "Copy %s", paste = "Paste %s", ungroup = "Remove from group",
        restore = "Restore Shared Version", delete = "Delete" },
    order = { "Trigger", "Display", "Sound", "Load" },
    Trigger = { "trigger", "casts", "modKey", "barLeft", "lead", "phases", "times", "castID", "emote" },
    Display = { "type", "hideTimer", "hideSwipe", "ticks", "barIcon", "colour", "ink" },
    Sound = { "tts", "say", "soundAfter", "countdown", "sound" },
    Load = { "roles", "classes", "specs", "names" },
}

local page, right, empty, searchBox
local allPane, raidPane, bossView, abilityView, abilityBack, abilityTitle, abilityNote, abilityContent
local listContent
local bossCards, listRows, listHeads, entries, groupHeads = {}, {}, {}, {}, {}
local raid, boss, selected, copied
local importBox, importDimmer, restoreButton

local Render

local function Changed()
    Render()
end

local function BossAlerts(b)
    local list = {}
    for _, alert in ipairs(Alerts.List()) do
        if Alerts.IsFor(alert, b) then list[#list + 1] = alert end
    end
    return list
end

local function Delete(alert)
    ns.Confirm(TEXT_CONFIRM_DELETE:format(alert.name), function()
        Alerts.Remove(alert)
        if selected == alert then selected = not raid and Alerts.List()[1] or nil end
        Render()
    end)
end

local function Copy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = Copy(v) end
    return out
end

local function AlertMenu(owner, alert)
    Editor.Flush()
    ns.ContextMenu(owner, function(_, root)
        root:CreateButton(MENU.text.duplicate, function()
            selected = Alerts.Duplicate(alert)
            Render()
        end)
        for _, section in ipairs(MENU.order) do
            root:CreateButton(MENU.text.copy:format(section), function()
                copied = { section = section, values = {} }
                for _, key in ipairs(MENU[section]) do copied.values[key] = Copy(alert[key]) end
            end)
        end
        if copied then
            root:CreateButton(MENU.text.paste:format(copied.section), function()
                for _, key in ipairs(MENU[copied.section]) do alert[key] = Copy(copied.values[key]) end
                Alerts.Upgrade(alert)
                Changed()
            end)
        end
        if alert.group ~= "" then
            root:CreateButton(MENU.text.ungroup, function()
                alert.group = ""
                Render()
            end)
        end
        if Alerts.Restorable(alert) then
            root:CreateButton(MENU.text.restore, function()
                selected = Alerts.Restore(alert)
                Render()
            end)
        end
        root:CreateButton(MENU.text.delete, function() Delete(alert) end)
    end)
end

local function Select(alert)
    Editor.Flush()
    selected = alert
    Render()
end

local function NewListRow()
    local row = W.Row(CreateFrame("Button", nil, listContent))
    row:SetSize(ROW_WIDTH, LIST_ROW)
    row.name = W.Label(row, W.BODY_SIZE, T.fg)
    row.name:SetPoint("TOPLEFT", 10, -5)
    row.name:SetWidth(ROW_WIDTH - 20)
    row.name:SetWordWrap(false)
    row.sub = W.Label(row, W.SMALL_SIZE, T.muted)
    row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then return AlertMenu(self, self.alert) end
        Select(self.alert)
    end)
    return row
end

local function Sorted()
    local filter = searchBox:GetText():lower()
    local list = {}
    for _, alert in ipairs(Alerts.List()) do
        if filter == "" or alert.name:lower():find(filter, 1, true) then list[#list + 1] = alert end
    end
    table.sort(list, function(a, b)
        local ba, bb = Editor.BossName(a), Editor.BossName(b)
        if ba ~= bb then return ba < bb end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    return list
end

local function RenderList()
    local list = Sorted()
    local y, heads, lastBoss = 0, 0, nil
    for i, alert in ipairs(list) do
        local bossName = Editor.BossName(alert)
        if bossName ~= lastBoss then
            lastBoss = bossName
            heads = heads + 1
            local head = listHeads[heads] or W.Label(listContent, W.SMALL_SIZE, T.muted)
            listHeads[heads] = head
            head:ClearAllPoints()
            head:SetPoint("TOPLEFT", 4, -(y + 8))
            head:SetText(bossName:upper())
            head:Show()
            y = y + LIST_HEAD
        end
        local row = listRows[i] or NewListRow()
        listRows[i] = row
        row.alert = alert
        row.name:SetText(alert.name)
        local ink = alert.enabled and T.fg or T.muted
        row.name:SetTextColor(ink.r, ink.g, ink.b)
        row.sub:SetText(alert.type .. (alert.enabled and "" or TEXT_OFF))
        W.Mark(row, alert == selected)
        row:SetPoint("TOPLEFT", 0, -y)
        row:Show()
        y = y + LIST_ROW + ROW_GAP
    end
    for i = #list + 1, #listRows do listRows[i]:Hide() end
    for i = heads + 1, #listHeads do listHeads[i]:Hide() end
    listContent:SetHeight(math.max(1, y))
end

local function NewReminder(b, spellID)
    Editor.Flush()
    local alert = Alerts.New()
    alert.boss, alert.encounterID = b.name, b.encounter
    if spellID then
        alert.spellID = spellID
        alert.name = C_Spell.GetSpellName(spellID) or TEXT_ABILITY:format(spellID)
        if tContains(b.messageOnly or {}, spellID) then alert.trigger = "message" end
    else
        alert.custom = true
    end
    selected = Alerts.Add(alert)
    Render()
end

local function Entry(i)
    local row = entries[i]
    if row then return row end
    row = W.Row(CreateFrame("Button", nil, abilityContent))
    row:SetHeight(LIST_ROW)
    row:SetPoint("RIGHT")
    row.check = UI.BuildToggleControl(row, nil,
        function() return row.alert ~= nil and row.alert.enabled end,
        function(value)
            Editor.Flush()
            row.alert.enabled = value
            Render()
        end)
    row.check:SetPoint("LEFT", CHECK_X, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_ICON, ROW_ICON)
    row.name = W.Label(row, W.BODY_SIZE, T.fg)
    row.name:SetJustifyV("MIDDLE")
    row.name:SetWordWrap(false)
    row.add = W.Button(row, TEXT_ADD, false, function() NewReminder(boss, row.spellID) end)
    row.add:SetWidth(W.BUTTON_HEIGHT)
    row.add:SetPoint("RIGHT", -6, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if not self.alert then return end
        if button == "RightButton" then
            AlertMenu(self, self.alert)
        else
            Select(self.alert)
        end
    end)
    row:SetScript("OnEnter", function(self)
        if not self.spellID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(self.spellID)
        GameTooltip:AddLine(TEXT_ADD_HELP, T.muted.r, T.muted.g, T.muted.b, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    entries[i] = row
    return row
end

local function PlaceName(row, after)
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", after, "RIGHT", GAP, 0)
    row.name:SetPoint("RIGHT", -NAME_ROOM, 0)
end

local function TriggerText(alert)
    if alert.trigger == "pull" then return TEXT_ON.pull:format(Alerts.TimesText(alert.times)) end
    if alert.trigger == "cast" then return TEXT_ON.cast:format(alert.castID) end
    if TEXT_ON[alert.trigger] then return TEXT_ON[alert.trigger] end
    if alert.modKey == "" then return "" end
    return (alert.trigger == "bar" and TEXT_ON_BAR or TEXT_ON_MESSAGE):format(alert.modKey)
end

local function AbilityRow(i, y, spellID)
    local row = Entry(i)
    row.spellID, row.alert = spellID, nil
    row:SetPoint("TOPLEFT", 0, -y)
    row.check:Hide()
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", CHECK_X, 0)
    row.icon:SetTexture(C_Spell.GetSpellTexture(spellID))
    row.icon:Show()
    PlaceName(row, row.icon)
    row.name:SetText(C_Spell.GetSpellName(spellID) or TEXT_ABILITY:format(spellID))
    row.name:SetTextColor(T.fg.r, T.fg.g, T.fg.b)
    row.add:Show()
    W.Mark(row, false)
    row:Show()
end

local function ReminderRow(i, y, alert, indent)
    local row = Entry(i)
    row.spellID, row.alert = nil, alert
    row:SetPoint("TOPLEFT", indent and ROW_ICON + GAP * 2 or 0, -y)
    row.check:Show()
    row.check._refreshValue()
    row.icon:Hide()
    PlaceName(row, row.check)
    row.name:SetText(alert.name .. TriggerText(alert))
    local ink = alert.enabled and T.fg or T.muted
    row.name:SetTextColor(ink.r, ink.g, ink.b)
    row.add:Hide()
    W.Mark(row, alert == selected)
    row:Show()
end

local function GroupHead(i, y, name, list)
    local head = groupHeads[i]
    if not head then
        head = CreateFrame("Frame", nil, abilityContent)
        head.list = list
        head:SetHeight(GROUP_HEAD)
        head:SetPoint("RIGHT")
        head.check = UI.BuildToggleControl(head, nil,
            function()
                for _, alert in ipairs(head.list) do
                    if not alert.enabled then return false end
                end
                return true
            end,
            function(value)
                Editor.Flush()
                for _, alert in ipairs(head.list) do alert.enabled = value end
                Render()
            end)
        head.check:SetPoint("LEFT", CHECK_X, 0)
        head.check:HookScript("OnEnter", function(self) UI.ShowWidgetTooltip(self, TEXT_GROUP_HELP) end)
        head.check:HookScript("OnLeave", UI.HideWidgetTooltip)
        head.name = W.Label(head, W.SMALL_SIZE, T.muted)
        head.name:SetPoint("LEFT", head.check, "RIGHT", GAP, 0)
        head.name:SetPoint("RIGHT", -GAP, 0)
        head.name:SetWordWrap(false)
        groupHeads[i] = head
    end
    head.list = list
    head.check._refreshValue()
    head.name:SetText(name:upper())
    head:SetPoint("TOPLEFT", 0, -y)
    head:Show()
end

local function RenderAbilities()
    local known, mine, grouped, groups, custom = {}, {}, {}, {}, {}
    for _, id in ipairs(boss.abilities) do known[id] = true end
    for _, alert in ipairs(BossAlerts(boss)) do
        if alert.group ~= "" then
            if not grouped[alert.group] then
                grouped[alert.group] = {}
                groups[#groups + 1] = alert.group
            end
            table.insert(grouped[alert.group], alert)
        elseif alert.spellID and known[alert.spellID] then
            mine[alert.spellID] = mine[alert.spellID] or {}
            table.insert(mine[alert.spellID], alert)
        else
            custom[#custom + 1] = alert
        end
    end
    table.sort(groups)
    local i, h, y = 0, 0, 0
    for _, name in ipairs(groups) do
        h = h + 1
        GroupHead(h, y, name, grouped[name])
        y = y + GROUP_HEAD + ROW_GAP
        for _, alert in ipairs(grouped[name]) do
            i = i + 1
            ReminderRow(i, y, alert, true)
            y = y + LIST_ROW + ROW_GAP
        end
    end
    for _, id in ipairs(boss.abilities) do
        i = i + 1
        AbilityRow(i, y, id)
        y = y + LIST_ROW + ROW_GAP
        for _, alert in ipairs(mine[id] or {}) do
            i = i + 1
            ReminderRow(i, y, alert, true)
            y = y + LIST_ROW + ROW_GAP
        end
    end
    for _, alert in ipairs(custom) do
        i = i + 1
        ReminderRow(i, y, alert, false)
        y = y + LIST_ROW + ROW_GAP
    end
    for k = i + 1, #entries do entries[k]:Hide() end
    for k = h + 1, #groupHeads do groupHeads[k]:Hide() end
    abilityContent:SetHeight(math.max(1, y))
    abilityTitle:SetText(boss.name:upper())
    local notes = {}
    if boss.encounter == 0 then notes[#notes + 1] = TEXT_NO_ENCOUNTER end
    if #boss.abilities == 0 then notes[#notes + 1] = TEXT_NO_ABILITIES end
    abilityNote:SetText(table.concat(notes, "\n"))
end

local function PlaceCards(count)
    local cols, gap = GRID.cols, GRID.gap
    local lines = math.max(1, math.ceil(count / cols))
    local room = W.PAGE_HEIGHT - GRID.top - PAD - gap * (lines - 1)
    local h = math.max(GRID.minH, math.min(GRID.maxH, math.floor(room / lines)))
    local lastCount = count - (lines - 1) * cols
    for i = 1, count do
        local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
        local shift = line == lines - 1 and (cols - lastCount) * (CARD_WIDTH + gap) / 2 or 0
        local card = bossCards[i]
        card:SetSize(CARD_WIDTH, h)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", PAD + shift + col * (CARD_WIDTH + gap), -(GRID.top + line * (h + gap)))
    end
end

local function RenderRaid()
    local single = #raid.bosses == 1
    abilityBack:SetShown(not single)
    abilityTitle:ClearAllPoints()
    abilityTitle:SetPoint("LEFT", single and abilityView or abilityBack, single and "TOPLEFT" or "RIGHT",
        single and PAD or GAP, single and -PAD - W.BUTTON_HEIGHT / 2 or 0)
    bossView:SetShown(boss == nil)
    abilityView:SetShown(boss ~= nil)
    if boss then return RenderAbilities() end
    PlaceCards(math.min(#raid.bosses, MAX_BOSSES))
    for i = 1, MAX_BOSSES do
        local card, b = bossCards[i], raid.bosses[i]
        card:SetShown(b ~= nil)
        if b then
            card.boss = b
            card.name:SetText(b.name)
            local portrait, crop = PORTRAITS[b.encounter], PORTRAIT_CROP
            if not portrait and b.portrait then portrait, crop = BOSS_ART .. b.portrait, FULL_CROP end
            card.portrait:SetTexture(portrait)
            card.portrait:SetTexCoord(unpack(crop))
            card.portrait:SetShown(portrait ~= nil)
            card.text:SetPoint("LEFT", portrait and GRID.portrait * 2 or TEXT_INSET, 0)
            local n = #BossAlerts(b)
            card.sub:SetText(n > 0 and TEXT_REMINDERS:format(n) or TEXT_NO_REMINDERS)
        end
    end
end

function Render()
    if not page or not page:IsVisible() then return end
    allPane:SetShown(raid == nil)
    raidPane:SetShown(raid ~= nil)
    if raid and #raid.bosses == 1 then boss = raid.bosses[1] end
    local grid = raid ~= nil and boss == nil
    empty:ClearAllPoints()
    empty:SetPoint("TOPLEFT", grid and PAD or PAD * 2 + LIST_WIDTH, -PAD)
    empty:SetText(grid and TEXT_PICK_RAID or raid and TEXT_PICK_ABILITY or TEXT_PICK)
    if raid then RenderRaid() else RenderList() end
    local editing = selected ~= nil and not grid
    right:SetShown(editing)
    empty:SetShown(not editing)
    if editing then Editor.Show(selected) end
end

local function OpenImport()
    if not importDimmer then
        local panel
        importDimmer, panel = ns.MakeModal(IMPORT_W, IMPORT_H, "raidToolsImport")
        local head = W.Label(panel, W.TITLE_SIZE, T.accent)
        head:SetPoint("TOPLEFT", PAD, -PAD)
        head:SetText(TEXT_IMPORT_TITLE)
        local help = W.Label(panel, W.SMALL_SIZE + 1, T.muted)
        help:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -GAP)
        help:SetWidth(IMPORT_W - PAD * 2)
        help:SetText(TEXT_IMPORT_HELP)
        local scroll, box = UI.SlimScroll(panel), CreateFrame("EditBox", nil, panel)
        scroll:SetPoint("TOPLEFT", PAD, -IMPORT_BOX_TOP)
        scroll:SetPoint("BOTTOMRIGHT", -PAD * 2, PAD * 2 + W.BUTTON_HEIGHT)
        ns.Solid(scroll, "BACKGROUND", T.bg, 1):SetAllPoints()
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetFont(ns.UIFontPath(), W.BODY_SIZE, "")
        box:SetTextColor(T.fg.r, T.fg.g, T.fg.b, 1)
        box:SetWidth(IMPORT_W - PAD * 4)
        box:SetScript("OnEscapePressed", function() importDimmer:Hide() end)
        scroll:SetScrollChild(box)
        importBox = box
        local go = W.Button(panel, TEXT_IMPORT, true, function()
            importDimmer:Hide()
            local count, last = Alerts.Import(importBox:GetText())
            RT.Print(TEXT_IMPORTED:format(count))
            if last then selected = last end
            Render()
        end)
        go:SetWidth(IMPORT_BUTTON_W)
        go:SetPoint("BOTTOMRIGHT", panel, "BOTTOM", -GAP, PAD)
        local cancel = W.Button(panel, TEXT_CANCEL, false, function() importDimmer:Hide() end)
        cancel:SetWidth(IMPORT_BUTTON_W)
        cancel:SetPoint("BOTTOMLEFT", panel, "BOTTOM", GAP, PAD)
        restoreButton = W.Button(panel, "", false, function()
            importDimmer:Hide()
            selected = Alerts.RestoreDeleted() or selected
            Render()
        end)
        restoreButton:SetWidth(IMPORT_BUTTON_W)
        restoreButton:SetPoint("BOTTOMLEFT", PAD, PAD)
        ns.Tooltip(restoreButton, TEXT_RESTORE_TITLE, TEXT_RESTORE_HELP)
    end
    local deleted = #Alerts.Deleted()
    restoreButton.label:SetText(TEXT_RESTORE_DELETED:format(deleted))
    restoreButton:SetShown(deleted > 0)
    importBox:SetText("")
    importDimmer:Show()
    importBox:SetFocus()
end

local function BuildLeft()
    allPane = CreateFrame("Frame", nil, page)
    allPane:SetPoint("TOPLEFT")
    allPane:SetPoint("BOTTOMLEFT")
    allPane:SetWidth(PAD * 2 + LIST_WIDTH)
    local label = W.Label(allPane, W.SMALL_SIZE, T.muted)
    label:SetPoint("TOPLEFT", PAD, -PAD)
    label:SetText(TEXT_SEARCH)
    searchBox = W.Field(allPane, LIST_WIDTH)
    searchBox:SetPoint("TOPLEFT", PAD, -PAD - W.LABEL_HEIGHT)
    searchBox:SetScript("OnTextChanged", function() Render() end)
    local create = W.Button(allPane, TEXT_CREATE, true, function()
        Editor.Flush()
        local alert = Alerts.New()
        alert.custom = true
        selected = Alerts.Add(alert)
        Render()
    end)
    create:SetPoint("BOTTOMLEFT", PAD, PAD)
    local import = W.Button(allPane, TEXT_IMPORT, false, function()
        Editor.Flush()
        OpenImport()
    end)
    import:SetPoint("LEFT", create, "RIGHT", GAP, 0)
    local export = W.Button(allPane, TEXT_EXPORT_ALL, false, function()
        Editor.Flush()
        ns.ShowCopyBox(TEXT_EXPORT_TITLE, Alerts.Export(Alerts.List()))
    end)
    export:SetPoint("LEFT", import, "RIGHT", GAP, 0)
    local scroll
    scroll, listContent = W.Scroll(allPane, ROW_WIDTH)
    scroll:SetPoint("TOPLEFT", PAD, -PAD - W.LABEL_HEIGHT - W.BUTTON_HEIGHT - GAP * 2)
    scroll:SetPoint("BOTTOMLEFT", PAD, PAD + W.BUTTON_HEIGHT + GAP * 2)
    scroll:SetWidth(ROW_WIDTH)
end

local function BossCard(i)
    local card = W.Row(CreateFrame("Button", nil, bossView))
    card.portrait = card:CreateTexture(nil, "ARTWORK")
    card.portrait:SetSize(GRID.portrait * 2, GRID.portrait)
    card.portrait:SetPoint("LEFT", 1, 0)
    card.text = CreateFrame("Frame", nil, card)
    card.text:SetPoint("TOP")
    card.text:SetPoint("BOTTOMRIGHT", -TEXT_INSET, 0)
    local hover = ns.Solid(card, "HIGHLIGHT", T.fg, GRID.hover)
    hover:SetAllPoints()
    card.name = W.Label(card.text, GRID.nameSize, T.fg)
    card.name:SetPoint("LEFT", 0, 8)
    card.name:SetPoint("RIGHT")
    card.name:SetJustifyV("MIDDLE")
    card.name:SetWordWrap(false)
    card.sub = W.Label(card.text, W.SMALL_SIZE + 1, T.muted)
    card.sub:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
    card.sub:SetPoint("RIGHT")
    card.sub:SetWordWrap(false)
    card:SetScript("OnClick", function(self)
        Editor.Flush()
        boss = self.boss
        Render()
    end)
    bossCards[i] = card
end

local function BuildRaidPane()
    raidPane = CreateFrame("Frame", nil, page)
    raidPane:SetAllPoints()
    bossView = CreateFrame("Frame", nil, raidPane)
    bossView:SetAllPoints()
    for i = 1, MAX_BOSSES do BossCard(i) end

    abilityView = CreateFrame("Frame", nil, raidPane)
    abilityView:SetPoint("TOPLEFT")
    abilityView:SetPoint("BOTTOMLEFT")
    abilityView:SetWidth(PAD * 2 + LIST_WIDTH)
    abilityBack = W.Button(abilityView, TEXT_BACK, false, function()
        Editor.Flush()
        boss, selected = nil, nil
        Render()
    end)
    abilityBack:SetPoint("TOPLEFT", PAD, -PAD)
    abilityTitle = W.Label(abilityView, W.BODY_SIZE, T.fg)
    abilityTitle:SetWidth(LIST_WIDTH - abilityBack:GetWidth() - GAP)
    abilityTitle:SetWordWrap(false)
    abilityNote = W.Label(abilityView, W.SMALL_SIZE + 1, T.muted)
    abilityNote:SetPoint("TOPLEFT", PAD, -PAD - W.BUTTON_HEIGHT - GAP * 2)
    abilityNote:SetWidth(LIST_WIDTH)
    local custom = W.Button(abilityView, TEXT_CUSTOM, true, function() NewReminder(boss) end)
    custom:SetPoint("BOTTOMLEFT", PAD, PAD)
    local scroll
    scroll, abilityContent = W.Scroll(abilityView, ROW_WIDTH)
    scroll:SetPoint("TOPLEFT", abilityNote, "BOTTOMLEFT", 0, -GAP * 2)
    scroll:SetPoint("BOTTOMLEFT", PAD, PAD + W.BUTTON_HEIGHT + GAP * 2)
    scroll:SetWidth(ROW_WIDTH)
end

local function Build()
    page = CreateFrame("Frame")
    page:SetSize(W.PAGE_WIDTH, W.PAGE_HEIGHT)
    BuildLeft()
    BuildRaidPane()
    empty = W.Label(page, W.BODY_SIZE, T.muted)
    right = Editor.Build(page)
    right:SetPoint("TOPLEFT", PAD * 2 + LIST_WIDTH, -PAD)
    right:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    Editor.onChange = Changed
    Editor.onDelete = Delete
    page:SetScript("OnHide", Editor.Flush)
end

local function RaidFor(key)
    for _, r in ipairs(RT.Raids) do
        if r.key == key then return r end
    end
end

local function Host(parent)
    if page:GetParent() ~= parent then Editor.Flush() end
    page:SetParent(parent)
    page:ClearAllPoints()
    page:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, parent.raidToolsY)
    page:Show()
    local forRaid = parent.raidToolsKey ~= ALL and RaidFor(parent.raidToolsKey) or nil
    if raid ~= forRaid or not parent.raidToolsSeen then
        parent.raidToolsSeen = true
        raid, boss = forRaid, nil
        selected = not forRaid and Alerts.List()[1] or nil
    end
    Render()
end

function ns.BuildRaidToolsTab(parent, y, key)
    if not page then Build() end
    parent.raidToolsY, parent.raidToolsKey = y, key
    if not parent.raidToolsHooked then
        parent.raidToolsHooked = true
        parent:HookScript("OnShow", Host)
    end
    Host(parent)
    return y - W.PAGE_HEIGHT
end
