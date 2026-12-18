-- Groups.lua: the Groups page: your groups, the picked one's posting rules and items, items to add from your bags, your scans or a link, and Post Group.
local ns = _G.NaowhForever

local T = ns.THEME
local Market = ns.Market
local St = Market.Style
local Parts = ns.Shared.Parts
local Items = ns.Shared.Items
local Groups, Finder, Worth, Sell = Market.Groups, Market.Finder, Market.Worth, Market.Sell

local COLUMN_W, LIST_W, PANE_GAP, GAP = 310, 280, 12, 8
local BUTTON_H, NEW_W, ADD_W = 24, 110, 60
local GROUPS_H, ROW_H, ROW_IN, MARK_W, SCROLL_IN = 170, 26, 8, 3, 4
local LABEL_H, FROM_W, PERCENT_W, COUNT_W, UNDER_W = 16, 142, 60, 60, 160
local PERCENT_LETTERS, COUNT_LETTERS, NAME_LETTERS = 4, 5, 32
local PRICES = { "floor", "normal", "ceiling" }
local FROMS = { "gold", "market", "average" }
local UNDERS = { "skip", "floor", "normal" }
local TEXT_NEW = ns.L("New Group")
local TEXT_NEW_ASK = ns.L("Name the new group")
local TEXT_RENAME = ns.L("Rename")
local TEXT_RENAME_ASK = ns.L("Rename %s")
local TEXT_DELETE = ns.L("Delete")
local TEXT_DELETE_ASK = ns.L("Delete the group %s? Its items are left in no group.")
local TEXT_TAKEN = ns.L("A group already has that name.")
local TEXT_POST = ns.L("Post Group")
local TEXT_POST_TIP = ns.L("Puts this group's items first in Sell's Up Next, priced by its rules.")
local TEXT_NO_GROUPS = ns.L("No groups yet.")
local TEXT_ITEMS = ns.L("%d items")
local TEXT_PICK_GROUP = ns.L("Make a group to add items to it.")
local TEXT_IN_GROUP = ns.L("%d in %s; right-click one to remove it")
local TEXT_GROUP_EMPTY = ns.L("Nothing in %s yet: click an item on the right to add it.")
local TEXT_REMOVE = ns.L("Remove from Group")
local TEXT_LINK = ns.L("Item link or ID")
local TEXT_ADD = ns.L("Add")
local TEXT_NOT_FOUND = ns.L("No item by that link or ID.")
local TEXT_FILTER = ns.L("Search by name")
local TEXT_BAGS = ns.L("In your bags; a click adds it to the group")
local TEXT_PRICES = { floor = ns.L("Floor Price"), normal = ns.L("Normal Price"), ceiling = ns.L("Ceiling Price") }
local TEXT_FROMS = { gold = ns.L("Gold"), market = ns.L("% of Market Value"),
    average = ns.L("%% of %d-Day Average"):format(Market.C.HISTORY_DAYS) }
local TEXT_UNDER = ns.L("Under the Floor")
local TEXT_UNDERS = { skip = ns.L("Don't Post"), floor = ns.L("Post at the Floor"), normal = ns.L("Post at Normal") }
local TEXT_KEEP = ns.L("Keep in Bags")
local TEXT_KEEP_TIP = ns.L("How many of each item stay in your bags.")
local TEXT_MOST = ns.L("Post at Most")
local TEXT_MOST_TIP = ns.L("The most of each item posted per visit; 0 is no limit.")
local TEXT_PERCENT = "%"
local TEXT_AGE = ns.L("Market Value from %s ago")
local TEXT_AGE_OLD = ns.L("Market Value from %s ago: Sell holds these items until you Scan Prices.")

local page, newButton, postButton, groupPane, groupList, rules, owned, adder, link
local priceRows, groupRows, scratch = {}, {}, {}
local picked
local hooked = false

local Page = {}
Market.Pages.groups = Page

local function Label(parent, text)
    local label = ns.Font(parent, St.SMALL_SIZE, nil, T.muted)
    label:SetText(text)
    return label
end

local function NumberBox(parent, width, letters, onTyped)
    local box = ns.NewEditBox(parent)
    box:SetSize(width, BUTTON_H)
    box:SetNumeric(true)
    box:SetMaxLetters(letters)
    box:SetJustifyH("CENTER")
    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput and picked then onTyped(tonumber(self:GetText()) or 0) end
    end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    return box
end

local function SetBox(box, value)
    if not box:HasFocus() then box:SetText(value) end
end

local function DrawRules()
    local rule = Groups.Get(picked)
    rules:SetShown(rule ~= nil)
    if not rule then return end
    for _, key in ipairs(PRICES) do
        local row, from = priceRows[key], rule[key .. "From"]
        ns.SetButtonText(row.from, TEXT_FROMS[from])
        row.money:SetShown(from == "gold")
        row.percent:SetShown(from ~= "gold")
        row.sign:SetShown(from ~= "gold")
        if from == "gold" then
            if not row.money:HasFocus() then row.money:SetAmount(rule[key]) end
        else
            SetBox(row.percent, rule[key])
        end
    end
    ns.SetButtonText(rules.under, TEXT_UNDERS[rule.under])
    SetBox(rules.keep, rule.keep)
    SetBox(rules.most, rule.most)
    local age = Groups.MarketAge(picked)
    rules.age:SetShown(age ~= nil)
    if not age then return end
    local stale = Groups.Stale(picked)
    local color = stale and St.WARN_RGB or T.muted
    rules.age:SetText((stale and TEXT_AGE_OLD or TEXT_AGE):format(ns.AuctionAge and ns.AuctionAge(age)))
    rules.age:SetTextColor(color.r, color.g, color.b)
end

local function Created(name)
    if not Groups.Create(name) then return ns.Print(TEXT_TAKEN) end
    picked = name
    Page.Draw()
end

local function NewClicked()
    ns.PromptText(TEXT_NEW_ASK, "", NAME_LETTERS, Created, TEXT_NEW)
end

local function Renamed(old, name)
    if name == old then return end
    if not Groups.Rename(old, name) then return ns.Print(TEXT_TAKEN) end
    picked = name
    Page.Draw()
end

local function Deleted(name)
    Groups.Delete(name)
    picked = nil
    Page.Draw()
end

local function GroupMenu(row, root)
    local name = row.name
    root:CreateButton(TEXT_RENAME, function()
        ns.PromptText(TEXT_RENAME_ASK:format(name), name, NAME_LETTERS, function(new) Renamed(name, new) end)
    end)
    root:CreateButton(TEXT_DELETE, function()
        ns.Confirm(TEXT_DELETE_ASK:format(name), function() Deleted(name) end)
    end)
end

local function GroupClicked(row, button)
    picked = row.name
    Page.Draw()
    if button == "RightButton" then ns.ContextMenu(row, GroupMenu) end
end

local function NewGroupRow()
    local row = CreateFrame("Button", nil, groupList)
    row:SetHeight(ROW_H)
    Parts.RowBands(row, 0)
    row.picked = ns.Solid(row, "BACKGROUND", T.accent, St.PICKED_FILL)
    row.picked:SetAllPoints()
    row.mark = ns.Solid(row, "ARTWORK", T.accent, 1)
    row.mark:SetPoint("TOPLEFT")
    row.mark:SetPoint("BOTTOMLEFT")
    row.mark:SetWidth(MARK_W)
    row.count = ns.Font(row, St.SMALL_SIZE, nil, T.muted)
    row.count:SetPoint("RIGHT", -ROW_IN, 0)
    row.label = ns.Font(row, St.TEXT_SIZE, nil, T.fg)
    row.label:SetPoint("LEFT", ROW_IN, 0)
    row.label:SetPoint("RIGHT", row.count, "LEFT", -GAP, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", GroupClicked)
    row:SetScript("OnEnter", function(self) self.hover:Show() end)
    row:SetScript("OnLeave", function(self) self.hover:Hide() end)
    return row
end

local function DrawGroups()
    local names = Groups.List()
    if not Groups.Get(picked) then picked = names[1] end
    for i, name in ipairs(names) do
        local row = groupRows[i] or NewGroupRow()
        groupRows[i] = row
        row.name = name
        row.label:SetText(name)
        row.count:SetText(TEXT_ITEMS:format(#Groups.Items(name, scratch)))
        row.stripe:SetShown(i % 2 == 0)
        row.picked:SetShown(name == picked)
        row.mark:SetShown(name == picked)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("RIGHT", groupList, "RIGHT")
        row:Show()
    end
    for i = #names + 1, #groupRows do groupRows[i]:Hide() end
    groupList:SetHeight(math.max(1, #names * ROW_H))
    groupPane.empty:SetShown(#names == 0)
end

local function FromGroup(found, text)
    if not picked then
        wipe(found)
        return TEXT_PICK_GROUP
    end
    Groups.Items(picked, found)
    local want = ns.Lower(text)
    for i = #found, 1, -1 do
        local name = Items.Name(found[i])
        owned.names[found[i]] = name
        if want ~= "" and not ns.Lower(name):find(want, 1, true) then table.remove(found, i) end
    end
    table.sort(found, owned.byName)
    if #found == 0 and want == "" then return TEXT_GROUP_EMPTY:format(picked) end
    return TEXT_IN_GROUP:format(#found, picked)
end

local function FromBags(found)
    wipe(found)
    for _, entry in ipairs(Worth.Read()) do found[#found + 1] = entry.itemID end
    return TEXT_BAGS
end

local function GroupNote(i)
    return Groups.Of(adder.found[i])
end

function Page.Draw()
    DrawGroups()
    DrawRules()
    Finder.Draw(owned)
    Finder.Draw(adder)
    St.Enable(postButton, picked ~= nil and Market.Dock.AtAuction() and #Groups.Items(picked, scratch) > 0)
end

local function Add(itemID)
    if not (picked and itemID) then return end
    Groups.Add(itemID, picked)
    Page.Draw()
end

local function RemoveMenu(_, root)
    root:CreateButton(TEXT_REMOVE, function(itemID)
        Groups.Remove(itemID)
        Page.Draw()
    end, owned.right)
end

local function OwnedRight(itemID)
    owned.right = itemID
    ns.ContextMenu(owned.frame, RemoveMenu)
end

local function AddLink()
    local text = strtrim(link:GetText() or "")
    local itemID = text ~= "" and C_Item.GetItemInfoInstant(tonumber(text) or text)
    if not itemID then return ns.Print(TEXT_NOT_FOUND) end
    link:SetText("")
    link:ClearFocus()
    Add(itemID)
end

local function OnInsertLink(text)
    if link:IsVisible() and link:HasFocus() then link:SetText(text) end
end

local function PostClicked()
    if not (picked and Market.Dock.AtAuction()) then return end
    Sell.PostGroup(picked)
    Market.Dock.ShowSell()
end

local function IsFrom(from, owner)
    return Groups.Get(picked)[owner.key .. "From"] == from
end

local function FromMenu(owner, root)
    for _, from in ipairs(FROMS) do
        root:CreateRadio(TEXT_FROMS[from], function() return IsFrom(from, owner) end, function()
            Groups.SetFrom(picked, owner.key, from)
            DrawRules()
        end)
    end
end

local function UnderMenu(owner, root)
    for _, under in ipairs(UNDERS) do
        root:CreateRadio(TEXT_UNDERS[under], function() return Groups.Get(picked).under == under end, function()
            Groups.Set(picked, "under", under)
            DrawRules()
        end)
    end
end

local function BuildPriceRow(key, above)
    local row = CreateFrame("Frame", nil, rules)
    row:SetPoint("TOPLEFT", above, above == rules and "TOPLEFT" or "BOTTOMLEFT", 0, above == rules and 0 or -GAP)
    row:SetPoint("RIGHT")
    row:SetHeight(LABEL_H + BUTTON_H)
    Label(row, TEXT_PRICES[key]):SetPoint("TOPLEFT")
    row.from = ns.Button(row, "", FROM_W, BUTTON_H, function() ns.ContextMenu(row.from, FromMenu, true) end)
    row.from.key = key
    row.from:SetPoint("BOTTOMLEFT")
    row.money = Parts.MoneyBox(row, function(_, amount)
        if picked then Groups.Set(picked, key, amount) end
    end)
    row.money:SetPoint("LEFT", row.from, "RIGHT", GAP, 0)
    row.percent = NumberBox(row, PERCENT_W, PERCENT_LETTERS, function(value) Groups.Set(picked, key, value) end)
    row.percent:SetPoint("LEFT", row.from, "RIGHT", GAP, 0)
    row.sign = Label(row, TEXT_PERCENT)
    row.sign:SetPoint("LEFT", row.percent, "RIGHT", GAP, 0)
    priceRows[key] = row
    return row
end

local function BuildCountRow(above, text, tip, key)
    local row = CreateFrame("Frame", nil, rules)
    row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -GAP)
    row:SetPoint("RIGHT")
    row:SetHeight(BUTTON_H)
    Label(row, text):SetPoint("LEFT")
    local box = NumberBox(row, COUNT_W, COUNT_LETTERS, function(value) Groups.Set(picked, key, value) end)
    box:SetPoint("RIGHT")
    ns.Tooltip(box, text, tip)
    rules[key] = box
    return row
end

local function BuildRules()
    rules = CreateFrame("Frame", nil, page)
    rules:SetPoint("TOPLEFT", groupPane, "BOTTOMLEFT", 0, -PANE_GAP)
    rules:SetPoint("RIGHT", groupPane)
    rules:SetPoint("BOTTOM")
    local above = rules
    for _, key in ipairs(PRICES) do above = BuildPriceRow(key, above) end
    local under = CreateFrame("Frame", nil, rules)
    under:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -GAP)
    under:SetPoint("RIGHT")
    under:SetHeight(BUTTON_H)
    Label(under, TEXT_UNDER):SetPoint("LEFT")
    rules.under = ns.Button(under, "", UNDER_W, BUTTON_H, function() ns.ContextMenu(rules.under, UnderMenu, true) end)
    rules.under:SetPoint("RIGHT")
    local most = BuildCountRow(BuildCountRow(under, TEXT_KEEP, TEXT_KEEP_TIP, "keep"), TEXT_MOST, TEXT_MOST_TIP, "most")
    rules.age = Label(rules, "")
    rules.age:SetPoint("TOPLEFT", most, "BOTTOMLEFT", 0, -GAP)
    rules.age:SetPoint("RIGHT")
    rules.age:SetJustifyH("LEFT")
end

local function BuildGroups()
    newButton = ns.Button(page, TEXT_NEW, NEW_W, BUTTON_H, NewClicked)
    newButton:SetPoint("TOPLEFT")
    postButton = ns.Button(page, TEXT_POST, COLUMN_W - NEW_W - GAP, BUTTON_H, PostClicked)
    ns.PrimaryButton(postButton)
    postButton:SetPoint("LEFT", newButton, "RIGHT", GAP, 0)
    ns.Tooltip(postButton, TEXT_POST, TEXT_POST_TIP)
    groupPane = CreateFrame("Frame", nil, page)
    groupPane:SetPoint("TOPLEFT", newButton, "BOTTOMLEFT", 0, -GAP)
    groupPane:SetSize(COLUMN_W, GROUPS_H)
    ns.Solid(groupPane, "BACKGROUND", T.fg, St.PANEL_FILL):SetAllPoints()
    ns.Border(groupPane, St.BORDER_RGB)
    local scroll = ns.UI.SlimScroll(groupPane)
    scroll:SetPoint("TOPLEFT")
    scroll:SetPoint("BOTTOMRIGHT", -(St.SCROLLBAR + SCROLL_IN), 0)
    groupList = CreateFrame("Frame", nil, scroll)
    groupList:SetSize(COLUMN_W - St.SCROLLBAR - SCROLL_IN, 1)
    scroll:SetScrollChild(groupList)
    groupPane.empty = Label(groupPane, TEXT_NO_GROUPS)
    groupPane.empty:SetPoint("CENTER")
end

local function BuildItems()
    local x = COLUMN_W + PANE_GAP
    link = ns.NewEditBox(page)
    link:SetPoint("TOPLEFT", x, 0)
    link:SetSize(LIST_W - ADD_W - GAP, BUTTON_H)
    link:SetScript("OnEnterPressed", AddLink)
    link:SetScript("OnEscapePressed", link.ClearFocus)
    ns.Tooltip(link, TEXT_LINK)
    local add = ns.Button(page, TEXT_ADD, ADD_W, BUTTON_H, AddLink)
    add:SetPoint("LEFT", link, "RIGHT", GAP, 0)
    owned = Finder.New(page, LIST_W, FromGroup, Page.Draw)
    owned.own, owned.onRight = true, OwnedRight
    owned.search.hint:SetText(TEXT_FILTER)
    owned.frame:SetPoint("TOPLEFT", link, "BOTTOMLEFT", 0, -GAP)
    owned.frame:SetPoint("BOTTOM")
    adder = Finder.New(page, LIST_W, FromBags, Page.Draw)
    adder.onPick, adder.side = Add, GroupNote
    adder.frame:SetPoint("TOPLEFT", x + LIST_W + PANE_GAP, 0)
    adder.frame:SetPoint("BOTTOM")
end

function Page.Build(parent)
    page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    BuildGroups()
    BuildRules()
    BuildItems()
end

function Page.Show()
    page:Show()
    if not hooked then
        hooked = true
        hooksecurefunc(ChatFrameUtil, "InsertLink", OnInsertLink)
    end
    Page.Draw()
end

function Page.Refresh()
    Page.Draw()
end

function Page.Hide()
    page:Hide()
end
