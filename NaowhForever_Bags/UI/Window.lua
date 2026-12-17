-- Window.lua: the bag window: a search box and bag bar, your bags as one grid or by category, the keyring beside it, vendor and bank actions, gold and free slots below.
local ns = _G.NaowhForever

local GetContainerNumFreeSlots = C_Container.GetContainerNumFreeSlots

local Shared = ns.Shared
local Parts, St = Shared.Parts, Shared.Style
local B = ns.Bags
local S = B.Settings
local C = B.C
local Grid, Button, Layout, BagBar = B.Grid, B.Button, B.Layout, B.BagBar
local Sorter, Mover = B.Sorter, B.Mover

local PAGE = "Bags/Settings"
local POSITION = "bagsWindow"
local SPOT = { "BOTTOMRIGHT", -90, 110 }
local HEADER, FOOTER = St.WINDOW_HEADER, St.WINDOW_FOOTER
local BUTTON_W, BUTTON_H = 64, 22
local ACTION_W = 120
local START_W, START_H = 400, 300
local NOTE_JOIN = "   "
local FLYOUT_GAP = 4
local SORT_KIND = "bags"
local TEXT_TITLE = ns.L("Bags")
local TEXT_SORT = ns.L("Sort")
local TEXT_SORT_TIP = ns.L("Merges stacks and puts your bags in order, special bags first.")
local TEXT_SORT_GAME = ns.L("Puts your bags in the game's order.")
local TEXT_SORT_LATER = ns.L("Can't sort in combat, with an item on your cursor, or with a vendor, mailbox or trade "
    .. "window open.")
local TEXT_UNDO_TIP = ns.L("Right-click to undo the last sort.")
local TEXT_BY_TYPE = ns.L("By Type")
local TEXT_BY_BAG = ns.L("By Bag")
local TEXT_VIEW_TIP = ns.L("Switches between one grid and category sections.")
local TEXT_ALTS = ns.L("Characters")
local TEXT_ALTS_TIP = ns.L("Every character's bags, bank, mail and gear as last seen, and your guild banks, to look through and search.")
local TEXT_SEARCH = ns.L("Search")
local TEXT_SEARCH_TIP = ns.L("Names, types, sections, quality, boe, quest, junk, locked, bis, set, ilvl>40; & and | "
    .. "to combine, ! to leave out.")
local TEXT_SELL_JUNK = ns.L("Sell Junk %s")
local TEXT_SELL = ns.L("Sell Matches")
local TEXT_DEPOSIT = ns.L("Deposit Matches")
local TEXT_ATTACH = ns.L("Attach Matches")
local TEXT_REAGENT = ns.L("Reagent Bag")
local TEXT_KEYRING = ns.L("Keyring")
local TEXT_FREE = ns.L("%d free")
local TEXT_STEPPED = ns.L("Bags steps aside while %s is loaded.")
local EVENTS = { "BAG_UPDATE", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "PLAYER_MONEY",
    "MERCHANT_SHOW", "MERCHANT_CLOSED", "QUEST_ACCEPTED", "QUEST_REMOVED", "BAG_NEW_ITEMS_UPDATED",
    "PLAYER_REGEN_ENABLED", "EQUIPMENT_SETS_CHANGED", "MAIL_SHOW", "MAIL_CLOSED", "BANKFRAME_OPENED",
    "BANKFRAME_CLOSED", "GET_ITEM_INFO_RECEIVED" }
local RELAYOUT_KEYS = { columns = true, reagentSection = true, keyringSection = true, categories = true,
    layout = true, foldEmpty = true, fillTopDown = true, markLevel = true, markBound = true, markJunk = true,
    markLock = true, catOrder = true, catHidden = true, catFolded = true, catNames = true, catCustom = true,
    catPins = true, catBreak = true, catSpots = true, sortOrder = true }
local RESIZE_KEYS = { slotSize = true, spacing = true }
local REAGENT_LIST, KEYRING_LIST = { C.REAGENT_BAG }, { C.KEYRING }
local ALL_BAGS = { C.REAGENT_BAG }
for i = #C.BAGS, 1, -1 do table.insert(ALL_BAGS, 1, C.BAGS[i]) end
local MINE = {}
for _, bag in ipairs(ALL_BAGS) do MINE[bag] = true end
MINE[C.KEYRING] = true

local window, content, events, search, bar, viewButton, flyout, flyoutView, view
local actions, sellJunk, moveMatches, firstTitleButton, titleNeed
local queued, relayout, sizes, dirty, barBags = false, false, {}, {}, {}
local only
local own, ownList = {}, {}

local Window = {}
B.Window = Window

local function Columns()
    return math.max(C.MIN_COLUMNS, math.min(C.MAX_COLUMNS, S.Get("columns")))
end

local function Free()
    local free = 0
    for _, bag in ipairs(ALL_BAGS) do free = free + (GetContainerNumFreeSlots(bag) or 0) end
    return free
end

local function Footer()
    local note = window.note
    note.text:SetText(Parts.Coins(GetMoney()) .. NOTE_JOIN .. TEXT_FREE:format(Free()))
    note:SetWidth(math.max(1, math.ceil(note.text:GetStringWidth())))
end

local function MoveText(where)
    if where == "vendor" then return TEXT_SELL end
    if where == "bank" then return TEXT_DEPOSIT end
    return TEXT_ATTACH
end

local function Actions()
    local where = Mover.Where()
    local junk = where == "vendor" and Mover.JunkValue(ALL_BAGS) or 0
    sellJunk:SetShown(junk > 0)
    if junk > 0 then sellJunk.label:SetText(TEXT_SELL_JUNK:format(Parts.Coins(junk))) end
    moveMatches:SetShown(where ~= nil and B.matcher ~= nil)
    if where then moveMatches.label:SetText(MoveText(where)) end
    local shown = sellJunk:IsShown() or moveMatches:IsShown()
    actions:SetShown(shown)
    return shown and C.TOOL_H or 0
end

local function TitleNeed()
    if titleNeed then return titleNeed end
    local left, right = window:GetLeft(), window:GetRight()
    local titleRight, buttonsLeft = window.title:GetRight(), firstTitleButton:GetLeft()
    if not (left and right and titleRight and buttonsLeft) then return C.TITLE_MIN_W end
    titleNeed = (titleRight - left) + C.TOOL_GAP + (right - buttonsLeft)
    return titleNeed
end

local function SizesChanged()
    local changed = false
    for bag in pairs(MINE) do
        local size = Grid.Size(bag)
        if sizes[bag] ~= size then sizes[bag], changed = size, true end
    end
    return changed
end

local function Painted()
    Shared.Bags.OwnUpdated(own)
end

local function LayoutFlyout()
    local size = Grid.Size(C.KEYRING)
    if not (flyout and flyout:IsShown()) or size == 0 then
        Grid.Hide(C.KEYRING)
        if flyout then flyout:Hide() end
        return
    end
    Layout.Reset(flyoutView)
    local top = Layout.Section(flyoutView, "keyring", TEXT_KEYRING, C.PAD)
    local h = Layout.Plain(flyoutView, KEYRING_LIST, C.KEYRING_COLUMNS, top)
    Layout.Done(flyoutView)
    flyout:SetSize(Grid.Width(C.KEYRING_COLUMNS) + 2 * C.PAD, top + h + C.PAD)
    Layout.Dim(flyoutView)
end

local function Draw(drawn)
    local columns = Columns()
    local top = C.PAD
    Layout.Reset(view)
    if S.Get("categories") then
        top = top + Layout.Categories(view, ALL_BAGS, columns, top, only, drawn)
    elseif only then
        top = top + Layout.Plain(view, ALL_BAGS, columns, top, only, drawn)
    else
        top = top + Layout.Plain(view, C.BAGS, columns, top, nil, drawn)
        if S.Get("reagentSection") and Grid.Size(C.REAGENT_BAG) > 0 then
            top = Layout.Section(view, "reagent", TEXT_REAGENT, top + C.SECTION_GAP)
            top = top + Layout.Plain(view, REAGENT_LIST, columns, top, nil, drawn)
        else
            Grid.Hide(C.REAGENT_BAG)
        end
    end
    Layout.Done(view)
    local width = math.max(Grid.Width(columns) + 2 * C.PAD, C.SEARCH_MIN_W + C.TOOL_GAP + BagBar.Width(barBags)
        + 2 * C.PAD, TitleNeed())
    content:SetSize(width, top + C.PAD)
    actions.was = Actions()
    window:SetSize(width, HEADER + C.TOOL_H + top + C.PAD + actions.was + FOOTER)
    Layout.Dim(view)
    BagBar.Paint(bar)
    LayoutFlyout()
    Footer()
    Painted()
end

local function BarBags()
    wipe(barBags)
    for _, bag in ipairs(ALL_BAGS) do barBags[#barBags + 1] = bag end
    if S.Get("keyringSection") and Grid.Size(C.KEYRING) > 0 then barBags[#barBags + 1] = C.KEYRING end
    return barBags
end

local function Relayout()
    SizesChanged()
    bar.only = only
    BagBar.Set(bar, BarBags())
    if not S.Get("keyringSection") then flyout:Hide() end
    Draw()
end

local function Redraw()
    queued = false
    if not (window and window:IsShown()) then return wipe(dirty) end
    if SizesChanged() or relayout then
        relayout = false
        wipe(dirty)
        return Relayout()
    end
    if S.Get("categories") then
        Draw(dirty)
    else
        for bag in pairs(dirty) do Grid.Redraw(bag) end
        Layout.Dim(view)
        if flyout:IsShown() then
            Grid.Redraw(C.KEYRING)
            Layout.Dim(flyoutView)
        end
        BagBar.Paint(bar)
        Footer()
        if Actions() ~= actions.was then Draw() else Painted() end
    end
    wipe(dirty)
end

local function RedrawSoon()
    if queued then return end
    queued = true
    C_Timer.After(0, Redraw)
end

local function MarkAll()
    for bag in pairs(MINE) do dirty[bag] = true end
end

local function Refresh()
    if not Window.IsShown() then return end
    MarkAll()
    relayout = true
    RedrawSoon()
end

local function Sorted()
    Refresh()
end

local function Sort()
    Sorter.Run(SORT_KIND, ALL_BAGS, Sorted)
end

local function SortClick(_, mouse)
    if mouse ~= "RightButton" then return Sort() end
    if Sorter.CanUndo(SORT_KIND) then Sorter.Undo(SORT_KIND, Sorted) end
end

local function OnEvent(_, event, bag, slot)
    if event == "BAG_UPDATE" then
        if MINE[bag] then dirty[bag] = true end
    elseif event == "ITEM_LOCK_CHANGED" then
        local button = bag and slot and Grid.At(bag, slot)
        if button then Button.Locked(button) end
    elseif event == "BAG_UPDATE_COOLDOWN" then
        Grid.Each(Button.Cooldown, MINE)
    elseif event == "PLAYER_MONEY" then
        Footer()
    elseif event == "BAG_UPDATE_DELAYED" then
        RedrawSoon()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if S.Get("categories") then Refresh() end
    else
        if event == "EQUIPMENT_SETS_CHANGED" then B.Items.SetsChanged() end
        Refresh()
    end
end

local function ClearNew(button, bag, slot)
    if C_NewItems.IsNewItem(bag, slot) then C_NewItems.RemoveNewItem(bag, slot) end
    button:UpdateNewItem()
end

local function OnShow()
    for _, name in ipairs(EVENTS) do events:RegisterEvent(name) end
    Relayout()
    if not titleNeed then
        relayout = true
        RedrawSoon()
    end
    if B.Dock then B.Dock.Attach(window) end
end

local function OnHide()
    events:UnregisterAllEvents()
    Grid.Each(ClearNew, MINE)
    B.focus = nil
    if only then
        only = nil
        relayout = true
    end
    if B.Dock then B.Dock.Detach() end
    if S.Get("autoSort") and not Sorter.Blocked() then Sorter.Run(SORT_KIND, ALL_BAGS) end
end

local function OnKey(self, key)
    if key == "ESCAPE" and B.Takeover.GameOpen() then
        if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
        return
    end
    ns.UI.CloseOnEscape(self, key)
end

local function TipEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.tipTitle)
    GameTooltip:AddLine(self.tipText(), 1, 1, 1, true)
    GameTooltip:Show()
end

local function SortEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(TEXT_SORT)
    local tip = S.Get("sorter") == "blizzard" and TEXT_SORT_GAME or TEXT_SORT_TIP
    GameTooltip:AddLine(Sorter.Blocked() and TEXT_SORT_LATER or tip, 1, 1, 1, true)
    if Sorter.CanUndo(SORT_KIND) then GameTooltip:AddLine(TEXT_UNDO_TIP, 1, 1, 1, true) end
    GameTooltip:Show()
end

local function ViewTip()
    return TEXT_VIEW_TIP
end

local function AltsTip()
    return TEXT_ALTS_TIP
end

local function OpenAlts()
    B.Alts.Toggle()
end

local function PaintViewButton()
    viewButton.label:SetText(S.Get("categories") and TEXT_BY_BAG or TEXT_BY_TYPE)
end

local function FlipView()
    S.Set("categories", not S.Get("categories"))
end

local function Searched(text)
    B.matcher = Shared.Search.Matcher(text)
    Layout.DimAll()
    if Window.IsShown() and Actions() ~= actions.was then Draw() end
    B.BankWindow.Searched()
    B.GuildBank.Searched()
end

local function Picked(bag, kind)
    if kind == "keyring" then
        flyout:SetShown(not flyout:IsShown())
        return LayoutFlyout()
    end
    only = only ~= bag and bag or nil
    bar.only = only
    Draw()
end

local function Filled()
    local list = {}
    for _, bag in ipairs(ALL_BAGS) do
        if Grid.Size(bag) > 0 then list[#list + 1] = bag end
    end
    return list
end

local function Page(dir)
    only = BagBar.Step(Filled(), only, dir)
    bar.only = only
    Draw()
end

local function Hovered(bag)
    B.focus = bag
    Layout.DimAll()
end

local function SearchEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(TEXT_SEARCH)
    GameTooltip:AddLine(TEXT_SEARCH_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end

local function SellJunk()
    Mover.Run(ALL_BAGS, Mover.Junk, Refresh)
end

local function MoveMatching()
    local matcher = B.matcher
    if matcher then Mover.Run(ALL_BAGS, matcher, Refresh) end
end

local function GoldEnter(self)
    if B.Alts then B.Alts.GoldTip(self) end
end

local function TitleButton(text, anchor, onClick, tipTitle, tipText)
    local button = ns.Button(window, text, BUTTON_W, BUTTON_H, onClick)
    button:SetPoint("RIGHT", anchor, "LEFT", -C.BAR_GAP, 0)
    button.tipTitle, button.tipText = tipTitle, tipText
    button:SetScript("OnEnter", TipEnter)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function BuildFlyout()
    flyout = CreateFrame("Frame", nil, window)
    flyout:SetPoint("TOPRIGHT", window, "TOPLEFT", -FLYOUT_GAP, 0)
    flyout:EnableMouse(true)
    Parts.Backdrop(flyout):Paint(1)
    ns.Border(flyout, St.BORDER_RGB)
    B.Themes.Paint(flyout)
    flyout:Hide()
    flyoutView = Layout.New(flyout)
end

local function BuildActions()
    actions = CreateFrame("Frame", nil, window)
    actions:SetHeight(C.TOOL_H)
    actions:SetPoint("BOTTOMLEFT", C.PAD, FOOTER)
    actions:SetPoint("BOTTOMRIGHT", -C.PAD, FOOTER)
    sellJunk = ns.Button(actions, "", ACTION_W * 2, BUTTON_H, SellJunk)
    sellJunk:SetPoint("LEFT")
    moveMatches = ns.Button(actions, TEXT_SELL, ACTION_W, BUTTON_H, MoveMatching)
    moveMatches:SetPoint("RIGHT")
    actions:Hide()
end

local function EnumerateOwn()
    wipe(ownList)
    for _, button in ipairs(Layout.Placed(view)) do ownList[#ownList + 1] = button end
    if flyout:IsShown() then
        for _, button in ipairs(Layout.Placed(flyoutView)) do ownList[#ownList + 1] = button end
    end
    return ipairs(ownList)
end

local function Build()
    window = Parts.Window(START_W, START_H, POSITION, SPOT)
    window.backdrop:Paint(1)
    B.Themes.Paint(window)
    window:SetScript("OnKeyDown", OnKey)
    window.padPage = Page
    window.padPassBack = B.Takeover.GameOpen
    local close = Parts.TitleBar(window, TEXT_TITLE, "", PAGE)
    local sort = TitleButton(TEXT_SORT, close, nil, TEXT_SORT)
    sort:SetPoint("RIGHT", close, "LEFT", -St.BAR_GAP, 0)
    sort:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    sort:SetScript("OnClick", SortClick)
    sort:SetScript("OnEnter", SortEnter)
    viewButton = TitleButton(TEXT_BY_TYPE, sort, FlipView, TEXT_BY_TYPE, ViewTip)
    local alts = TitleButton(TEXT_ALTS, viewButton, OpenAlts, TEXT_ALTS, AltsTip)
    firstTitleButton = alts
    window.subtitle:SetPoint("RIGHT", alts, "LEFT", -St.BAR_GAP, 0)
    Parts.FooterBrand(window, PAGE)
    window.note = Parts.FooterNote(window, "", GoldEnter)
    bar = BagBar.New(window, Picked, Hovered)
    bar:SetPoint("TOPRIGHT", window, "TOPRIGHT", -C.PAD, -(HEADER + (C.TOOL_H - C.BAR_SLOT) / 2))
    search = Parts.SearchBox(window, TEXT_SEARCH, Searched)
    search:SetHeight(St.SEARCH_H)
    search:SetPoint("TOPLEFT", window, "TOPLEFT", C.PAD, -(HEADER + (C.TOOL_H - St.SEARCH_H) / 2))
    search:SetPoint("RIGHT", bar, "LEFT", -C.TOOL_GAP, 0)
    search:HookScript("OnEnter", SearchEnter)
    search:HookScript("OnLeave", GameTooltip_Hide)
    search.padClick = search.SetFocus
    content = CreateFrame("Frame", nil, window)
    content:SetPoint("TOPLEFT", 0, -(HEADER + C.TOOL_H))
    view = Layout.New(content)
    BuildFlyout()
    BuildActions()
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", OnEvent)
    window:HookScript("OnShow", OnShow)
    window:HookScript("OnHide", OnHide)
    function own.IsShown() return window:IsShown() end
    own.EnumerateValidItems = EnumerateOwn
    Shared.Bags.AddOwn(own)
    PaintViewButton()
end

function Window.IsShown()
    return window ~= nil and window:IsShown()
end

function Window.Open()
    if not window then Build() end
    window:SetScale(ns.UIScale(window) * S.Get("scale"))
    window:Show()
end

function Window.Close()
    if window then window:Hide() end
end

function Window.Relayout()
    if window then PaintViewButton() end
    Refresh()
end

function Window.Frame()
    return window
end

function Window.Bags()
    return ALL_BAGS
end

function ns.ToggleBagsWindow()
    local other = B.Other()
    if other then return ns.Print(TEXT_STEPPED:format(other)) end
    if not B.On() then return end
    if Window.IsShown() then Window.Close() else Window.Open() end
end

Window.Refresh = Refresh
B.Lock.OnChange(Refresh)

S.OnChange(function(key)
    if RESIZE_KEYS[key] then
        Grid.Resize()
        Window.Relayout()
    elseif RELAYOUT_KEYS[key] then
        Window.Relayout()
    elseif key == "scale" and window then
        window:SetScale(ns.UIScale(window) * S.Get("scale"))
    end
end)
