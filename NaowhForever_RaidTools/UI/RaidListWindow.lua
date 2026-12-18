-- RaidListWindow.lua: the Raid List window (/nf raidlist): your named lists, picked from the button at its top; how many of each consumable on the list you carry against how many you want, green once you have them, or only the ones you are missing; type or drop an item to add it, click a row to change its count, right-click to remove it, drag to move it; and the list's import and export.
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts, St = Shared.Parts, Shared.Style

local RT = ns.RaidTools
local S = RT.Settings
local RaidList = RT.RaidList

local WIDTH = 300
local HEADER, PAD, FOOTER, INSET = St.WINDOW_HEADER, St.WINDOW_PAD, St.WINDOW_FOOTER, St.CONTENT_INSET
local CARD_INSET = 6
local ROW_H, ICON, GAP = 24, 18, 6
local INPUT_H = St.SEARCH_H
local TOP = HEADER + PAD + INPUT_H + PAD
local VISIBLE_ROWS = 15
local SCROLL_ROOM = 12
local LAST_BAG = 5
local QUESTION_ICON = 134400
local HOVER_ALPHA = 0.05
local DRAG_ALPHA = 0.5
local GOOD, STORED, BAD = St.TIME_OK_RGB, St.TIME_LOW_RGB, St.RED_RGB
local NEED_LETTERS, ANY_LENGTH = 4, 0
local EVENTS = { "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "BANKFRAME_OPENED" }
local TEXT_TITLE = "Raid List"
local TEXT_SUBTITLE = "The consumables you want for raid night."
local TEXT_ITEM = "Item %d"
local TEXT_EMPTY = "Nothing on the list. Type an item below or drop one here."
local TEXT_ALL_SET = "You have everything on this list."
local TEXT_HIDDEN = "%s is on the list, hidden because you have enough."
local TEXT_ROW_HELP = "Click to change how many you want, right-click to remove it, drag to move it."
local TEXT_COUNT = "%d/%d"
local TEXT_STORED = "%d in your bank, %d in your mail."
local TEXT_HOW_MANY = "How many %s do you want?"
local TEXT_BAD_NEED = "Type how many you want, from 1 to 9999."
local TEXT_EXPORT = "Copy this to share your Raid List"
local TEXT_PASTE = "Paste a Raid List"
local TEXT_NOT_A_LIST = "That is not a Raid List."
local TEXT_REPLACE = "Replace your list %s with this one?"
local TEXT_LISTS = "Your Raid Lists"
local TEXT_LIST_HELP = "Click to pick, make, rename or share a list."
local TEXT_NEW, TEXT_RENAME, TEXT_DELETE = "New List", "Rename This List", "Delete This List"
local TEXT_SHARE, TEXT_USE_SHARED = "Share This List", "Use a Shared List"
local TEXT_MISSING = "Show Only Missing Items"
local TEXT_NAME_NEW = "Name your new list"
local TEXT_DELETE_ASK = "Delete the list %s?"
local TEXT_TAKEN = "You already have a list called %s."
local TEXT_FULL = "You have as many lists as you can keep. Delete one first."
local TEXT_INPUT = "Item ID or name, then Enter"
local TEXT_NOT_FOUND = "Couldn't find an item \"%s\". Type its item ID, or carry one in your bags and type its name."
local TEXT_OFF = "Turn on the Raid List in Raid Tools first."

local window, scroll, content, rows, input, empty, picker, shownList
local requested, queued = {}, false
local dragged, draggedEntry
local NewRow

local function Name(entry)
    if entry.name then return entry.name end
    local name = C_Item.GetItemNameByID(entry.item)
    if name then return name end
    if not requested[entry.item] then
        requested[entry.item] = true
        C_Item.RequestLoadItemDataByID(entry.item)
    end
    return TEXT_ITEM:format(entry.item)
end

local function Refresh()
    if not (window and window:IsShown()) then return end
    local lists, current = RaidList.Lists()
    picker.label:SetText(lists[current].name)
    local list, mail = lists[current].entries, RaidList.Mail()
    if list ~= shownList then
        shownList = list
        scroll:SetVerticalScroll(0)
    end
    local stored, missingOnly = S.Get("raidListStored"), S.Get("raidListMissing")
    local shown = 0
    for i, entry in ipairs(list) do
        local bags, bank, mailed = RaidList.Count(entry, mail)
        local need = RaidList.Need(entry)
        local have, colour
        if stored then
            have = bags
            colour = bags >= need and GOOD or bags + bank + mailed >= need and STORED or BAD
        else
            have = bags + bank
            colour = have >= need and GOOD or BAD
        end
        if not (missingOnly and colour == GOOD) then
            shown = shown + 1
            local row = rows[shown] or NewRow(shown)
            row.entry, row.index = entry, i
            row.icon:SetTexture(C_Item.GetItemIconByID(RaidList.Items(entry)[1]) or QUESTION_ICON)
            row.name:SetText(Name(entry))
            row.count:SetText(TEXT_COUNT:format(have, need))
            row.name:SetTextColor(colour.r, colour.g, colour.b)
            row.count:SetTextColor(colour.r, colour.g, colour.b)
            row:Show()
        end
    end
    for i = shown + 1, #rows do rows[i]:Hide() end
    empty:SetText(#list == 0 and TEXT_EMPTY or TEXT_ALL_SET)
    empty:SetShown(shown == 0)
    content:SetHeight(math.max(shown, 1) * ROW_H)
    window:SetHeight(TOP + math.min(math.max(shown, 1), VISIBLE_ROWS) * ROW_H + PAD + INPUT_H + PAD + FOOTER)
end

local function AskNeed(entry, need, onNeed)
    ns.PromptText(TEXT_HOW_MANY:format(Name(entry)), tostring(need), NEED_LETTERS, function(text)
        need = RaidList.ReadNeed(text)
        if need then onNeed(need) else RT.Print(TEXT_BAD_NEED) end
    end)
end

local function SayIfHidden(entry)
    if not S.Get("raidListMissing") then return end
    for _, row in ipairs(rows) do
        if row:IsShown() and row.entry == entry then return end
    end
    RT.Print(TEXT_HIDDEN:format(Name(entry)))
end

local function AddItem(id)
    AskNeed({ item = id }, 1, function(need)
        RaidList.Add(id, need)
        for _, entry in ipairs(RaidList.Entries()) do
            if entry.item == id then return SayIfHidden(entry) end
        end
    end)
end

local function AddFromCursor()
    local kind, id = GetCursorInfo()
    if kind ~= "item" then return end
    ClearCursor()
    AddItem(id)
end

local function FindItem(text)
    local id = tonumber(text) or tonumber(text:match("item:(%d+)"))
    if id then return C_Item.DoesItemExistByID(id) and id end
    id = C_Item.GetItemInfoInstant(text)
    if id then return id end
    local wanted = text:lower()
    for bag = 0, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local found = C_Container.GetContainerItemID(bag, slot)
            local name = found and C_Item.GetItemNameByID(found)
            if name and name:lower() == wanted then return found end
        end
    end
end

local function AddTyped(box)
    local text = strtrim(box:GetText())
    box:SetText("")
    if text == "" then return end
    local id = FindItem(text)
    if id then AddItem(id) else RT.Print(TEXT_NOT_FOUND:format(text)) end
end

local function RowEnter(row)
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if row.entry.items then
        GameTooltip:SetText(Name(row.entry), T.fg.r, T.fg.g, T.fg.b)
    else
        GameTooltip:SetItemByID(row.entry.item)
    end
    if S.Get("raidListStored") then
        local _, bank, mail = RaidList.Count(row.entry, RaidList.Mail())
        GameTooltip:AddLine(TEXT_STORED:format(bank, mail), T.fg.r, T.fg.g, T.fg.b, true)
    end
    GameTooltip:AddLine(TEXT_ROW_HELP, T.muted.r, T.muted.g, T.muted.b, true)
    GameTooltip:Show()
end

local function RowLeave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

local function RowClick(row, button)
    if dragged == row or row.dropped == GetTime() then return end
    local entry = row.entry
    if button == "RightButton" then return RaidList.Remove(row.index) end
    AskNeed(entry, RaidList.Need(entry), function(need)
        RaidList.SetNeed(entry, need)
        SayIfHidden(entry)
    end)
end

local function RowUnderCursor()
    local node = GetMouseFoci()[1]
    while node do
        if node.entry and node:GetParent() == content then return node end
        node = node:GetParent()
    end
end

local function RowDragStart(row)
    dragged, draggedEntry = row, row.entry
    row:SetAlpha(DRAG_ALPHA)
    GameTooltip:Hide()
end

local function EndDrag()
    if not dragged then return end
    dragged.dropped = GetTime()
    dragged:SetAlpha(1)
    dragged, draggedEntry = nil, nil
end

local function RowDragStop(row)
    if dragged ~= row then return end
    local entry = draggedEntry
    EndDrag()
    local target = RowUnderCursor()
    if not target then return end
    for i, listed in ipairs(RaidList.Entries()) do
        if listed == entry then return RaidList.Move(i, target.index) end
    end
end

function NewRow(i)
    local row = CreateFrame("Button", nil, content)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row:SetPoint("RIGHT")
    row:SetHeight(ROW_H)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:RegisterForDrag("LeftButton")
    row.hover = ns.Solid(row, "BACKGROUND", T.fg, HOVER_ALPHA)
    row.hover:SetAllPoints()
    row.hover:Hide()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("LEFT")
    row.icon:SetTexCoord(St.ICON_CROP, St.ICON_CROP_HIGH, St.ICON_CROP, St.ICON_CROP_HIGH)
    row.count = ns.Font(row, St.TEXT_SIZE)
    row.count:SetPoint("RIGHT")
    row.name = ns.Font(row, St.TEXT_SIZE)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", GAP, 0)
    row.name:SetPoint("RIGHT", row.count, "LEFT", -GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnClick", RowClick)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", RowLeave)
    row:SetScript("OnReceiveDrag", AddFromCursor)
    row:SetScript("OnDragStart", RowDragStart)
    row:SetScript("OnDragStop", RowDragStop)
    rows[i] = row
    return row
end

local function NewList()
    ns.PromptText(TEXT_NAME_NEW, "", RaidList.LIST_NAME_MAX, function(text)
        local name = RaidList.ReadName(text)
        if not name then return end
        if RaidList.Find(name) then return RT.Print(TEXT_TAKEN:format(name)) end
        if not RaidList.New(name) then RT.Print(TEXT_FULL) end
    end)
end

local function RenameList()
    local lists, current = RaidList.Lists()
    ns.PromptText(TEXT_RENAME, lists[current].name, RaidList.LIST_NAME_MAX, function(text)
        local name = RaidList.ReadName(text)
        if not name then return end
        local found = RaidList.Find(name)
        if found and found ~= current then return RT.Print(TEXT_TAKEN:format(name)) end
        RaidList.Rename(current, name)
    end)
end

local function DeleteList()
    local lists, current = RaidList.Lists()
    ns.Confirm(TEXT_DELETE_ASK:format(lists[current].name), function() RaidList.Delete(current) end)
end

local function MissingOnly()
    return S.Get("raidListMissing")
end

local function ToggleMissing()
    S.Set("raidListMissing", not S.Get("raidListMissing"))
end

local function ListMenu()
    local lists, current = RaidList.Lists()
    ns.DropdownMenu(picker, function(root)
        root:CreateTitle(TEXT_LISTS)
        for i, list in ipairs(lists) do
            root:CreateRadio(list.name, function() return i == current end, function() RaidList.Pick(i) end)
        end
        root:CreateDivider()
        root:CreateButton(ns.L("Raid Ready"), function() ns.OpenRaidReady(false) end)
        root:CreateButton(ns.L("Smart Shopping"), function() ns.OpenRaidReady(true) end)
        root:CreateDivider()
        root:CreateButton(TEXT_NEW, NewList)
        root:CreateButton(TEXT_RENAME, RenameList)
        root:CreateButton(TEXT_DELETE, DeleteList):SetEnabled(#lists > 1)
        root:CreateDivider()
        root:CreateCheckbox(TEXT_MISSING, MissingOnly, ToggleMissing)
        root:CreateDivider()
        root:CreateButton(TEXT_SHARE, RaidList.Export)
        root:CreateButton(TEXT_USE_SHARED, RaidList.Import)
    end)
end

local function PickerEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(TEXT_LIST_HELP, T.fg.r, T.fg.g, T.fg.b, 1, true)
    GameTooltip:Show()
end

local function DeferredRefresh()
    queued = false
    Refresh()
end

local function Changed(_, event, id, success)
    if event == "GET_ITEM_INFO_RECEIVED" then
        if not success or not requested[id] then return end
        requested[id] = nil
    end
    if queued then return end
    queued = true
    C_Timer.After(0, DeferredRefresh)
end

local function OnShow(self)
    wipe(requested)
    for _, event in ipairs(EVENTS) do self:RegisterEvent(event) end
    Refresh()
end

local function OnHide(self)
    EndDrag()
    self:UnregisterAllEvents()
end

local function Build()
    window = Parts.Window(WIDTH, HEADER + ROW_H + FOOTER, "raidListWindow")
    window.backdrop:Card(CARD_INSET, HEADER + CARD_INSET, CARD_INSET, FOOTER + CARD_INSET)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, RT.LIST_PAGE)
    Parts.FooterBrand(window, RT.LIST_PAGE)
    window:SetScript("OnReceiveDrag", AddFromCursor)
    window:SetScript("OnMouseUp", AddFromCursor)
    window:HookScript("OnShow", OnShow)
    window:HookScript("OnHide", OnHide)
    window:SetScript("OnEvent", Changed)

    picker = ns.Button(window, "", WIDTH, INPUT_H, ListMenu)
    picker:SetPoint("TOPLEFT", INSET, -(HEADER + PAD))
    picker:SetPoint("TOPRIGHT", -INSET, -(HEADER + PAD))
    picker:HookScript("OnEnter", PickerEnter)
    picker:HookScript("OnLeave", GameTooltip_Hide)

    scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", INSET, -TOP)
    scroll:SetPoint("BOTTOMRIGHT", -(INSET + SCROLL_ROOM), FOOTER + PAD + INPUT_H + PAD)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 2 * INSET - SCROLL_ROOM, ROW_H)
    scroll:SetScrollChild(content)
    rows = {}
    empty = ns.Font(window, St.SMALL_SIZE, nil, T.muted)
    empty:SetPoint("TOPLEFT", INSET, -(TOP + GAP))
    empty:SetPoint("RIGHT", -INSET, 0)
    empty:SetJustifyH("LEFT")

    input = ns.NewEditBox(window)
    input:SetPoint("BOTTOMLEFT", INSET, FOOTER + PAD)
    input:SetPoint("BOTTOMRIGHT", -INSET, FOOTER + PAD)
    input:SetHeight(INPUT_H)
    local hint = ns.Font(input, St.SMALL_SIZE, nil, T.muted)
    hint:SetPoint("LEFT", GAP, 0)
    hint:SetText(TEXT_INPUT)
    input:SetScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)
    input:SetScript("OnEnterPressed", AddTyped)
    input:SetScript("OnEscapePressed", input.ClearFocus)
end

function RaidList.Show()
    if not RaidList.On() then return RT.Print(TEXT_OFF) end
    if not window then Build() end
    window:SetScale(ns.UIScale(window))
    if window:IsShown() then Refresh() else window:Show() end
    window.backdrop:Paint(1)
end

function RaidList.Export()
    ns.ShowCopyBox(TEXT_EXPORT, RaidList.Encode())
end

function RaidList.Import()
    ns.PromptText(TEXT_PASTE, "", ANY_LENGTH, function(text)
        local entries, name = RaidList.Decode(text)
        if not entries then return RT.Print(TEXT_NOT_A_LIST) end
        local function Store()
            if not RaidList.Store(name, entries) then RT.Print(TEXT_FULL) end
        end
        if not RaidList.Find(name) then return Store() end
        ns.Confirm(TEXT_REPLACE:format(name), Store)
    end)
end

function ns.ToggleRaidList()
    if window and window:IsShown() then window:Hide() else RaidList.Show() end
end

local function OnSet(key)
    if window and (key == "enabled" or key == "raidList") and not RaidList.On() then window:Hide() end
    if key == "raidListStored" or key == "raidListMissing" then Refresh() end
end

ns.OnApply(function()
    if window and not RaidList.On() then window:Hide() else Refresh() end
end)
RT.Listen("RaidListChanged", Refresh)
hooksecurefunc(S, "Set", OnSet)
