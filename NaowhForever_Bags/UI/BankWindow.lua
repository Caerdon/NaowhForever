-- BankWindow.lua: the bank in the bag window's style over the game's faded bank: bank bags on a bar, one grid or by category, deposit and withdraw tools, the account bank when the server allows it.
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
local POSITION = "bagsBankWindow"
local SPOT = { "TOPLEFT", 60, -120 }
local HEADER, FOOTER = St.WINDOW_HEADER, St.WINDOW_FOOTER
local BUTTON_W, BUTTON_H = 64, 22
local ACTION_W = 118
local SORT_KIND = "bank"
local TRADE = { [Enum.ItemClass.Tradegoods] = true, [Enum.ItemClass.Reagent] = true }
local START_W, START_H = 400, 300
local CHARACTER, ACCOUNT = Enum.BankType.Character, Enum.BankType.Account
local TEXT_TITLE = ns.L("Bank")
local TEXT_ACCOUNT_TITLE = ns.L("Account Bank")
local TEXT_SORT = ns.L("Sort")
local TEXT_SORT_TIP = ns.L("Merges stacks and puts your bank in order, special bags first.")
local TEXT_SORT_GAME = ns.L("Puts your bank in the game's order.")
local TEXT_SORT_LATER = ns.L("Can't sort in combat or with an item on your cursor.")
local TEXT_UNDO_TIP = ns.L("Right-click to undo the last sort.")
local TEXT_WITHDRAW = ns.L("Withdraw Matches")
local TEXT_QUEST = ns.L("Withdraw Quest Items")
local TEXT_TRADE = ns.L("Deposit Trade Goods")
local TEXT_GROUPS = ns.L("Bank by Group")
local TEXT_ACCOUNT = ns.L("Account")
local TEXT_CHARACTER = ns.L("Bank")
local TEXT_ACCOUNT_TIP = ns.L("Switches between your bank and the account bank.")
local TEXT_FREE = ns.L("%d free")
local EVENTS = { "BAG_UPDATE", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "PLAYERBANKSLOTS_CHANGED",
    "BANK_TABS_CHANGED", "BAG_UPDATE_COOLDOWN" }

local window, content, events, bar, sortButton, typeButton, view, listener
local actions, withdraw, quests, trade, groups
local own = {}
local bankOpen, closing, bankType = false, false, CHARACTER
local queued, relayout, only = false, false, nil
local bags, bought, mine, dirty, filled = {}, {}, {}, {}, {}

local Bank = {}
B.BankWindow = Bank

local function Columns()
    return math.max(C.MIN_COLUMNS, math.min(C.MAX_COLUMNS, S.Get("columns")))
end

local function AccountOpen()
    return C_Bank.CanViewBank(ACCOUNT) == true
end

local function ReadBags()
    wipe(bags)
    wipe(bought)
    wipe(mine)
    local first = bankType == ACCOUNT and C.ACCOUNT_BAGS or C.BANK_BAGS
    local tabs = C_Bank.FetchPurchasedBankTabData(bankType) or {}
    for _, tab in ipairs(tabs) do bought[tab.ID] = true end
    local max = math.min(#first, C_Bank.FetchMaxNumBankTabs(bankType) or #first)
    for i = 1, max do
        local bag = first[i]
        if bankType == CHARACTER or bought[bag] then
            bags[#bags + 1] = bag
            mine[bag] = true
        end
    end
end

local function Filled()
    local list = wipe(filled)
    for _, bag in ipairs(bags) do
        if Grid.Size(bag) > 0 then list[#list + 1] = bag end
    end
    return list
end

local function Footer()
    local free = 0
    for _, bag in ipairs(bags) do free = free + (GetContainerNumFreeSlots(bag) or 0) end
    local note = window.note
    note.text:SetText(TEXT_FREE:format(free))
    note:SetWidth(math.max(1, math.ceil(note.text:GetStringWidth())))
end

local function Draw(drawn)
    local columns = Columns()
    local top = C.PAD
    local list = Filled()
    Layout.Reset(view)
    for _, bag in ipairs(C.BANK_BAGS) do
        if not mine[bag] then Grid.Hide(bag) end
    end
    for _, bag in ipairs(C.ACCOUNT_BAGS) do
        if not mine[bag] then Grid.Hide(bag) end
    end
    if S.Get("categories") then
        top = top + Layout.Categories(view, list, columns, top, only, drawn)
    else
        top = top + Layout.Plain(view, list, columns, top, only, drawn)
    end
    Layout.Done(view)
    local width = math.max(Grid.Width(columns), BagBar.Width(bags), 4 * (ACTION_W + C.BAR_GAP)) + 2 * C.PAD
    content:SetSize(width, top + C.PAD)
    window:SetSize(width, HEADER + C.TOOL_H + top + C.PAD + C.TOOL_H + FOOTER)
    Layout.Dim(view)
    BagBar.Paint(bar)
    Footer()
    withdraw:SetEnabled(B.matcher ~= nil)
    groups:SetShown(ns.BankGroups ~= nil and ns.BankGroups.On())
    ns.Shared.Bags.OwnUpdated(own)
end

local function Relayout()
    ReadBags()
    if only and not mine[only] then only = nil end
    bar.only = only
    BagBar.Set(bar, bags, bought)
    window.title:SetText(bankType == ACCOUNT and TEXT_ACCOUNT_TITLE or TEXT_TITLE)
    typeButton.label:SetText(bankType == ACCOUNT and TEXT_CHARACTER or TEXT_ACCOUNT)
    typeButton:SetShown(AccountOpen())
    Draw()
end

local function Redraw()
    queued = false
    if not (window and window:IsShown()) then return wipe(dirty) end
    if relayout then
        relayout = false
        wipe(dirty)
        return Relayout()
    end
    Draw(dirty)
    wipe(dirty)
end

local function RedrawSoon()
    if queued then return end
    queued = true
    C_Timer.After(0, Redraw)
end

local function OnEvent(_, event, bag, slot)
    if event == "BAG_UPDATE" then
        if mine[bag] then dirty[bag] = true end
    elseif event == "ITEM_LOCK_CHANGED" then
        local button = bag and slot and Grid.At(bag, slot)
        if button then Button.Locked(button) end
    elseif event == "BAG_UPDATE_COOLDOWN" then
        Grid.Each(Button.Cooldown, mine)
    elseif event == "BAG_UPDATE_DELAYED" then
        RedrawSoon()
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        dirty[Enum.BagIndex.CharacterBankTab_1] = true
        RedrawSoon()
    else
        relayout = true
        RedrawSoon()
    end
end

local function SortBlocked()
    return InCombatLockdown() or GetCursorInfo() ~= nil
end

local function Refresh()
    relayout = true
    RedrawSoon()
end

local function Sort()
    if SortBlocked() then return end
    if bankType == ACCOUNT then return C_Container.SortBank(bankType) end
    Sorter.Run(SORT_KIND, bags, Refresh)
end

local function CanUndo()
    return bankType == CHARACTER and Sorter.CanUndo(SORT_KIND)
end

local function SortClick(_, mouse)
    if mouse ~= "RightButton" then return Sort() end
    if CanUndo() then Sorter.Undo(SORT_KIND, Refresh) end
end

local function Withdraw()
    if B.matcher then Mover.Run(bags, B.matcher, Refresh) end
end

local function Quest(f)
    return f.quest == true
end

local function WithdrawQuests()
    Mover.Run(bags, Quest, Refresh)
end

local function Trade(f)
    return TRADE[f.classID] == true and not f.bound
end

local function DepositTrade()
    Mover.Run(B.Window.Bags(), Trade, Refresh)
end

local function Groups()
    if ns.BankGroups then ns.BankGroups.Show() end
end

local function FlipType()
    bankType = bankType == ACCOUNT and CHARACTER or ACCOUNT
    only = nil
    Relayout()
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
    local game = bankType == ACCOUNT or S.Get("sorter") == "blizzard"
    GameTooltip:AddLine(SortBlocked() and TEXT_SORT_LATER or game and TEXT_SORT_GAME or TEXT_SORT_TIP, 1, 1, 1, true)
    if CanUndo() then GameTooltip:AddLine(TEXT_UNDO_TIP, 1, 1, 1, true) end
    GameTooltip:Show()
end

local function AccountTip()
    return TEXT_ACCOUNT_TIP
end

local function Picked(bag)
    only = only ~= bag and bag or nil
    bar.only = only
    Draw()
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

local function OnShow()
    for _, name in ipairs(EVENTS) do events:RegisterEvent(name) end
    Relayout()
end

local function OnHide()
    events:UnregisterAllEvents()
    B.focus = nil
    only = nil
    if bankOpen and not closing then C_Bank.CloseBankFrame() end
end

local function Build()
    window = Parts.Window(START_W, START_H, POSITION, SPOT)
    window.backdrop:Paint(1)
    B.Themes.Paint(window)
    local close = Parts.TitleBar(window, TEXT_TITLE, "", PAGE)
    sortButton = ns.Button(window, TEXT_SORT, BUTTON_W, BUTTON_H)
    sortButton:SetPoint("RIGHT", close, "LEFT", -St.BAR_GAP, 0)
    sortButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    sortButton:SetScript("OnClick", SortClick)
    sortButton:SetScript("OnEnter", SortEnter)
    sortButton:SetScript("OnLeave", GameTooltip_Hide)
    typeButton = ns.Button(window, TEXT_ACCOUNT, BUTTON_W, BUTTON_H, FlipType)
    typeButton:SetPoint("RIGHT", sortButton, "LEFT", -C.BAR_GAP, 0)
    typeButton.tipTitle, typeButton.tipText = TEXT_ACCOUNT, AccountTip
    typeButton:SetScript("OnEnter", TipEnter)
    typeButton:SetScript("OnLeave", GameTooltip_Hide)
    window.subtitle:SetPoint("RIGHT", typeButton, "LEFT", -St.BAR_GAP, 0)
    Parts.FooterBrand(window, PAGE)
    window.note = Parts.FooterNote(window, "")
    window.padPage = Page
    bar = BagBar.New(window, Picked, Hovered)
    bar:SetPoint("TOPRIGHT", window, "TOPRIGHT", -C.PAD, -(HEADER + (C.TOOL_H - C.BAR_SLOT) / 2))
    content = CreateFrame("Frame", nil, window)
    content:SetPoint("TOPLEFT", 0, -(HEADER + C.TOOL_H))
    view = Layout.New(content)
    actions = CreateFrame("Frame", nil, window)
    actions:SetHeight(C.TOOL_H)
    actions:SetPoint("BOTTOMLEFT", C.PAD, FOOTER)
    actions:SetPoint("BOTTOMRIGHT", -C.PAD, FOOTER)
    quests = ns.Button(actions, TEXT_QUEST, ACTION_W, BUTTON_H, WithdrawQuests)
    quests:SetPoint("LEFT")
    withdraw = ns.Button(actions, TEXT_WITHDRAW, ACTION_W, BUTTON_H, Withdraw)
    withdraw:SetPoint("LEFT", quests, "RIGHT", C.BAR_GAP, 0)
    trade = ns.Button(actions, TEXT_TRADE, ACTION_W, BUTTON_H, DepositTrade)
    trade:SetPoint("LEFT", withdraw, "RIGHT", C.BAR_GAP, 0)
    groups = ns.Button(actions, TEXT_GROUPS, ACTION_W, BUTTON_H, Groups)
    groups:SetPoint("LEFT", trade, "RIGHT", C.BAR_GAP, 0)
    function own.IsShown() return window:IsShown() end
    function own.EnumerateValidItems() return ipairs(Layout.Placed(view)) end
    ns.Shared.Bags.AddOwn(own)
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", OnEvent)
    window:HookScript("OnShow", OnShow)
    window:HookScript("OnHide", OnHide)
end

local function Open()
    if not window then Build() end
    bankType = CHARACTER
    window:SetScale(ns.UIScale(window) * S.Get("scale"))
    window:Show()
end

local function Shut()
    if not window then return end
    closing = true
    window:Hide()
    closing = false
end

local function OnBank(_, event)
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        Open()
    else
        bankOpen = false
        Shut()
    end
end

function Bank.Apply(on)
    if on then
        if not listener then
            listener = CreateFrame("Frame")
            listener:SetScript("OnEvent", OnBank)
        end
        listener:RegisterEvent("BANKFRAME_OPENED")
        listener:RegisterEvent("BANKFRAME_CLOSED")
    elseif listener then
        listener:UnregisterAllEvents()
        Shut()
    end
end

function Bank.Relayout()
    if window and window:IsShown() then Relayout() end
end

function Bank.IsOpen()
    return bankOpen and window ~= nil and window:IsShown()
end

function Bank.Searched()
    if window and window:IsShown() then withdraw:SetEnabled(B.matcher ~= nil) end
end

S.OnChange(function(key)
    if key == "scale" and window then window:SetScale(ns.UIScale(window) * S.Get("scale")) end
    if key ~= "enabled" and key ~= "bank" and key ~= "scale" and key ~= "dock" then Bank.Relayout() end
end)
B.Lock.OnChange(Bank.Relayout)
