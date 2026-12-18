-- Dock.lua: The Market at Blizzard's auction house: its panel docked to the right with Buy, Sell, My Auctions and Shopping List, the Farm, Price Graph and Reagents tabs that dock The Market's window there instead, or with Full Window on, The Market's window in place of Blizzard's (Market.Dock).
local ns = _G.NaowhForever

local Market = ns.Market
local S = Market.Settings
local St = Market.Style
local Parts = ns.Shared.Parts

local AH_ADDON = "Blizzard_AuctionHouseUI"
local AH_TABS = "LibAHTab-1-0"
local DOCK_W, PAD = St.DOCK_W, St.DOCK_PAD
local DOCK_GAP, HEAD_H = 4, 34
local NEXT_FRAME = 0
local WATCH_H = 20
local TOOL_H, TOOL_GAP = 24, 4
local CART_SIZE, CART_GAP, CART_STROKE, WHEEL = 16, 6, 1.6, 3
local BASKET = { { 1, 6, 4, 6 }, { 4, 6, 6, -2 }, { 5, 3, 15, 3 }, { 15, 3, 13, -2 }, { 13, -2, 6, -2 } }
local tools, advanced, cart, add, browsing, compare
local function Selected()
    local house = _G.AuctionHouseFrame
    if house:GetDisplayMode() == AuctionHouseFrameDisplayMode.CommoditiesBuy and house.CommoditiesBuyFrame then
        local id = house.CommoditiesBuyFrame:GetItemID()
        if id and id > 0 then return id end
    end
end
local DRAG_BUTTON = "LeftButton"
local AH_STRATA = "HIGH"
local CLICKS = { "GLOBAL_MOUSE_DOWN", "GLOBAL_MOUSE_UP" }
local BACK_W, BACK_H, BACK_GAP = 120, 22, 4
local TEXT_TITLE = "The Market"
local TEXT_BACK_TIP = ns.L("The Market's full window, in place of Blizzard's.")
local TEXT_WATCH_ONE = ns.L("%d on your watch list is at or under your price")
local TEXT_WATCH_MANY = ns.L("%d on your watch list are at or under your price")
local PAGES = {
    { key = "buy", label = "Buy", tip = "Your watch list: the items you want, and when they are at or under your price." },
    { key = "sell", label = "Sell", tip = "Your bags, most valuable first, priced and posted." },
    { key = "mine", label = "My Auctions", tip = "Your auctions, and the ones someone is selling for less." },
    { key = "shop", label = "Shopping List", tip = "What your Shopping List and your alts' still need.", shopping = true },
}
local WINDOW_PAGES = { "farm", "prices", "reagents", "ledger", "writs", "groups" }

local BLIZZARD_PAGES = { Buy = "buy", ItemBuy = "buy", CommoditiesBuy = "buy", WoWTokenBuy = "buy",
    ItemSell = "sell", CommoditiesSell = "sell", WoWTokenSell = "sell", Auctions = "mine" }

local dock, body, tabs, events, ah, blizzardStrata, watchLine, row, back, clicks
local watched = {}
local shown = "buy"
local blizzardPage, docked
local closed, stepped = false, false

local Dock = {}
Market.Dock = Dock

local PaintWatch

local function Width(key)
    local wide = Market.Pages[key].DOCK_W
    if not wide then return DOCK_W end
    local room = (UIParent:GetRight() * UIParent:GetEffectiveScale() - ah:GetRight() * ah:GetEffectiveScale())
        / dock:GetEffectiveScale() - DOCK_GAP
    return room >= wide and wide or DOCK_W
end

local function StopBrowse()
    if not browsing then return end
    browsing = false
    Market.Browse.Detach()
    Market.Searches.Stop()
    ns.SetButtonText(advanced, "Advanced Filters")
end

local function ShowPage(key)
    StopBrowse()
    if shown ~= key then Market.Window.HidePage(shown) end
    shown = key
    dock:SetWidth(Width(key))
    Market.Tabs.Paint(tabs, key)
    Market.Window.ShowPageIn(body, key)
    PaintWatch()
end

local function PassKeysOn()
    if dock and not InCombatLockdown() then dock:SetPropagateKeyboardInput(true) end
end

local function OnKeyDown(self, key)
    local page = Market.Pages[shown]
    local action = not InCombatLockdown() and not IsModifierKeyDown() and page.KeyAction and page.KeyAction(key)
    if not action then return end
    self:SetPropagateKeyboardInput(false)
    action()
    C_Timer.After(NEXT_FRAME, PassKeysOn)
end

local function OnHidden()
    StopBrowse()
    Market.Window.HidePage(shown)
end

local function OpenWatch()
    Market.Pages.buy.ShowList()
    ShowPage("buy")
end

local function Filters()
    if browsing then return ShowPage("buy") end
    Market.Window.HidePage("buy")
    browsing = true
    ns.SetButtonText(advanced, "Back to Buy")
    Market.Browse.Attach(body)
    Market.Browse.OpenFilters()
    Dock.PaintDeal()
end

local function OpenCart()
    ShowPage("shop")
    Market.Cart.Open()
end

function Dock.PaintDeal()
    if not compare or shown ~= "buy" then return end
    local id = Selected()
    local buy = Market.Pages.buy
    if buy.SetDeal and not browsing then
        if id then
            if buy.SetDeal(id, Market.Decisions.Live(id)) then id = nil end
        else
            buy.SetDeal(nil)
        end
    end
    local hasCart = cart and cart:IsShown()
    local above = hasCart and cart or advanced
    compare:SetShown(id ~= nil)
    tools:SetHeight(TOOL_H + ((hasCart and 1 or 0) + (id and 1 or 0)) * (TOOL_H + TOOL_GAP))
    if not id then return end
    compare:ClearAllPoints()
    compare:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -TOOL_GAP)
    ns.SetButtonText(compare, Market.Decisions.Label(id, Market.Decisions.Live(id)))
end

local function Summary()
    if shown ~= "buy" or not dock:IsShown() then return end
    if cart and add:IsShown() then
        local label, empty = Market.Pages.shop.Summary()
        cart:SetShown(not empty)
        if not empty then ns.SetButtonText(cart, label) end
    end
    Dock.PaintDeal()
end

function PaintWatch()
    local n = shown ~= "buy" and Market.Watch.UnderCount() or 0
    watchLine:SetShown(n > 0)
    watchLine.text:SetText((n == 1 and TEXT_WATCH_ONE or TEXT_WATCH_MANY):format(n))
    local above = n > 0 and watchLine or tabs
    if tools then
        tools:SetShown(shown == "buy")
        if shown == "buy" then
            above = tools
            local shop = cart and Market.Window.Listed(PAGES[4])
            local width = DOCK_W - PAD * 2
            tools:SetHeight(shop and TOOL_H * 2 + TOOL_GAP or TOOL_H)
            advanced:SetWidth(shop and (width - TOOL_GAP) / 2 or width)
            if cart then
                add:SetShown(shop)
                cart:SetShown(shop)
            end
            Summary()
        end
    end
    body:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -PAD)
end

local Activate

local function Changed()
    if ns.AuctionWindowChanged then ns.AuctionWindowChanged() end
end

local function Close()
    closed = true
    dock:Hide()
    Changed()
end

local function HasShopping()
    local P = ns.Professions
    return P ~= nil and P.Shopping ~= nil
end

local function StyleCart(button)
    ns.PrimaryButton(button)
    local label = button.label
    local offset = (CART_SIZE + CART_GAP) / 2
    label:ClearAllPoints()
    label:SetPoint("CENTER", button, "CENTER", offset, 0)
    local left = -offset - label:GetStringWidth() / 2
    local r, g, b = label:GetTextColor()
    for _, edge in ipairs(BASKET) do
        local line = button:CreateLine(nil, "OVERLAY")
        line:SetThickness(CART_STROKE)
        line:SetColorTexture(r, g, b, 1)
        line:SetStartPoint("CENTER", button, left + edge[1], edge[2])
        line:SetEndPoint("CENTER", button, left + edge[3], edge[4])
    end
    for _, x in ipairs({ 7, 12 }) do
        local wheel = button:CreateTexture(nil, "OVERLAY")
        wheel:SetTexture(St.ROUND)
        wheel:SetVertexColor(r, g, b)
        wheel:SetSize(WHEEL, WHEEL)
        wheel:SetPoint("CENTER", button, "CENTER", left + x, -6)
    end
end

local function BuildTools()
    local width = DOCK_W - PAD * 2
    local shop = HasShopping()
    tools = CreateFrame("Frame", nil, dock)
    tools:SetPoint("TOPLEFT", tabs, "BOTTOMLEFT", 0, -PAD)
    tools:SetWidth(width)
    local size = shop and (width - TOOL_GAP) / 2 or width
    advanced = ns.Button(tools, "Advanced Filters", size, TOOL_H, Filters)
    advanced:SetPoint("TOPLEFT")
    if Market.Decisions then
        compare = ns.Button(tools, "Compare", width, TOOL_H, function()
            local id = Selected()
            if not id then return end
            local price, units, second, total = Market.Decisions.Live(id)
            local _, _, warning = Market.Decisions.Assess(id, price, units, second, total)
            Market.Decisions.Menu(compare, id, 1, price, warning, true)
        end)
        ns.Tooltip(compare, "Buy, craft or farm", "Compare one unit with known recipes and timed gathering runs.")
        tools:SetScript("OnShow", function(self) self:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED") end)
        tools:SetScript("OnHide", function(self) self:UnregisterAllEvents() end)
        tools:SetScript("OnEvent", function(_, _, id) if id == Selected() then Dock.PaintDeal() end end)
        tools:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
    end
    if shop then
        add = ns.Button(tools, "Add to Cart", size, TOOL_H, Market.Browse.AddSelected)
        add:SetPoint("TOPRIGHT")
        StyleCart(add)
        ns.Tooltip(add, "Add to Cart", "Open a commodity in Blizzard's Buy tab, then choose how many to add.")
        cart = ns.Button(tools, "Shopping Cart", width, TOOL_H, OpenCart)
        cart:SetPoint("TOPLEFT", advanced, "BOTTOMLEFT", 0, -TOOL_GAP)
        ns.Tooltip(cart, "Shopping Cart", "Estimated from scans. Open for live quotes, saved carts and raid restocking.")
        local p = ns.Professions
        if p and p.Shopping then p.Shopping.OnChange(Summary) end
    end
end

local function Build()
    dock = Parts.Panel(TEXT_TITLE, true)
    dock:SetToplevel(true)
    dock:SetWidth(DOCK_W)
    dock.backdrop:Paint(1)
    dock.close:SetScript("OnClick", Close)
    dock:SetScript("OnKeyDown", OnKeyDown)
    dock:HookScript("OnHide", OnHidden)
    dock:RegisterForDrag(DRAG_BUTTON)
    dock:SetScript("OnDragStart", Market.Move.Start)
    dock:SetScript("OnDragStop", Market.Move.Stop)
    local pages = {}
    for _, page in ipairs(PAGES) do
        if not page.shopping or HasShopping() then pages[#pages + 1] = page end
    end
    tabs = Market.Tabs.Build(dock, DOCK_W - PAD * 2, pages, ShowPage)
    tabs:SetPoint("TOPLEFT", PAD, -HEAD_H)
    if Market.Tools and Market.Tools() then BuildTools() end
    watchLine = CreateFrame("Button", nil, dock)
    watchLine:SetPoint("TOPLEFT", tabs, "BOTTOMLEFT", 0, -PAD)
    watchLine:SetPoint("RIGHT", -PAD, 0)
    watchLine:SetHeight(WATCH_H)
    watchLine.text = ns.Font(watchLine, St.TEXT_SIZE, nil, St.HAVE_RGB)
    watchLine.text:SetPoint("LEFT")
    watchLine:SetScript("OnClick", OpenWatch)
    body = CreateFrame("Frame", nil, dock)
    body:SetPoint("BOTTOMRIGHT", -PAD, PAD)
end

local function WindowPicked(key)
    docked = key
    Market.HouseTabs.Paint(row, key)
end

local function WindowClosed()
    docked, closed = nil, false
    Market.HouseTabs.Paint(row, nil)
    Activate()
end

local function TabClicked(key)
    if key == docked then return Market.Window.Hide() end
    docked = key
    if dock then dock:Hide() end
    Market.Window.DockTo(ah, key, DOCK_GAP, WindowPicked, WindowClosed)
    Changed()
    Dock.Place()
end

local function LastTab()
    local lib = LibStub and LibStub(AH_TABS, true)
    local added = lib and lib.internalState and lib.internalState.Tabs
    if added and #added > 0 then return added[#added] end
    return ah.AuctionsTab
end

local function StyleRow()
    if not (row and row:IsShown()) then return end
    Market.HouseTabs.Style(row, LastTab(), ah.Tabs)
    Market.HouseTabs.Paint(row, docked)
end

local function ShowRow()
    if not row then
        local pages = {}
        for i, key in ipairs(WINDOW_PAGES) do
            for _, page in ipairs(Market.Window.PAGES) do
                if page.key == key then pages[i] = page end
            end
        end
        if Market.Tools and Market.Tools() then pages = Market.Tabs.Grouped({}, pages) end
        row = Market.HouseTabs.New(ah, pages, TabClicked)
    end
    row:Show()
    StyleRow()
end

local function Uncover()
    Market.Window.Uncover()
    if ah then ah:SetAlpha(1) end
end

local function StepAside()
    stepped = true
    Activate()
end

local function Return()
    stepped = false
    Activate()
end

local function Cover()
    if docked then
        docked = nil
        Market.Window.Undock()
    end
    if dock then dock:Hide() end
    if row then row:Hide() end
    if back then back:Hide() end
    ah:SetAlpha(0)
    Market.Window.Cover(ah, StepAside)
    Changed()
end

local function ShowBack()
    if not S.Get("fullWindow") then
        if back then back:Hide() end
        return
    end
    if not back then
        back = ns.Button(ah, TEXT_TITLE, BACK_W, BACK_H, Return)
        back:SetPoint("BOTTOMRIGHT", ah, "TOPRIGHT", 0, BACK_GAP)
        ns.Tooltip(back, TEXT_TITLE, TEXT_BACK_TIP)
    end
    back:Show()
end

local function Lift()
    if not ah:IsShown() then return end
    ah:Raise()
    if dock and dock:IsShown() then dock:Raise() end
    local window = Market.Window.Docked()
    if window then window:Raise() end
end

local function Ours(frame)
    local window = Market.Window.Docked()
    while frame do
        if frame == ah or frame == dock or frame == window then return true end
        frame = frame:GetParent()
    end
    return false
end

local function OnClick()
    if Ours(GetMouseFoci()[1]) then C_Timer.After(NEXT_FRAME, Lift) end
end

local function Beside()
    local frame = GetUIPanel("right")
    if frame and frame:IsShown() then return frame end
end

local function Strata()
    return Beside() and blizzardStrata or AH_STRATA
end

local function MakeRoom(frame)
    if InCombatLockdown() and frame:IsProtected() then return end
    local point, relativeTo, relativePoint, _, y = frame:GetPoint()
    if point ~= "TOPLEFT" or relativeTo ~= UIParent or relativePoint ~= "TOPLEFT" then return end
    local scale = ah:GetEffectiveScale()
    local left, right, top, bottom = ah:GetLeft() * scale, ah:GetRight() * scale, ah:GetTop() * scale,
        ah:GetBottom() * scale
    local ours = Market.Window.Docked() or Dock.Shown() and dock
    if ours then right = math.max(right, ours:GetRight() * ours:GetEffectiveScale()) end
    local side = ns.AuctionSideRight and ns.AuctionSideRight()
    if side then right = math.max(right, side) end
    local own = frame:GetEffectiveScale()
    if frame:GetLeft() * own >= right or frame:GetRight() * own <= left or frame:GetBottom() * own >= top
        or frame:GetTop() * own <= bottom then
        return
    end
    local x = right / own + DOCK_GAP
    if x + frame:GetWidth() > UIParent:GetRight() * UIParent:GetEffectiveScale() / own then return end
    frame:SetPoint(point, relativeTo, relativePoint, x, y)
end

local function Listen(on)
    if not (clicks or on) then return end
    if not clicks then
        clicks = CreateFrame("Frame")
        clicks:SetScript("OnEvent", OnClick)
    end
    for _, event in ipairs(CLICKS) do
        if on then clicks:RegisterEvent(event) else clicks:UnregisterEvent(event) end
    end
end

function Activate()
    if not (Market.PanelsOn() and ah and ns.AuctionHouseShown()) then return end
    Listen(true)
    if S.Get("fullWindow") and not stepped then
        ah:SetFrameStrata(blizzardStrata)
        return Cover()
    end
    ah:SetFrameStrata(Strata())
    Uncover()
    ShowRow()
    ShowBack()
    if closed or docked then return end
    if not dock then Build() end
    dock:SetScale(ah:GetScale())
    dock:SetFrameStrata(ah:GetFrameStrata())
    dock:Raise()
    dock:ClearAllPoints()
    dock:SetPoint("TOPLEFT", ah, "TOPRIGHT", DOCK_GAP, 0)
    dock:SetPoint("BOTTOMLEFT", ah, "BOTTOMRIGHT", DOCK_GAP, 0)
    if not InCombatLockdown() then
        dock:EnableKeyboard(S.Get("postKeys"))
        dock:SetPropagateKeyboardInput(true)
    end
    dock:Show()
    ShowPage(shown)
    Changed()
end

local function Deactivate()
    Listen(false)
    Uncover()
    if dock then dock:Hide() end
    docked = nil
    Market.Window.Undock()
    if row then row:Hide() end
    if back then back:Hide() end
    if ah then ah:SetFrameStrata(blizzardStrata) end
    Changed()
end

local function OnBlizzardShow()
    closed = false
    Activate()
    C_Timer.After(NEXT_FRAME, StyleRow)
end

local function OnMoved()
    if ns.AuctionHouseShown() then return C_Timer.After(NEXT_FRAME, Activate) end
    Deactivate()
end

local function OnBlizzardHide()
    closed, stepped = false, false
    blizzardPage = nil
    Market.Move.Stop()
    Deactivate()
    Market.Sell.Reset()
end

function Dock.Shown()
    return dock ~= nil and dock:IsShown()
end

function Dock.Fit()
    if Dock.Shown() then dock:SetWidth(Width(shown)) end
end

function Dock.Place()
    if not (Market.PanelsOn() and ah and ns.AuctionHouseShown()) or Market.Window.Covering() then return end
    local strata = Strata()
    ah:SetFrameStrata(strata)
    if dock then dock:SetFrameStrata(strata) end
    local window = Market.Window.Docked()
    if window then window:SetFrameStrata(strata) end
    local beside = Beside()
    if not beside then return end
    if not watched[beside] then
        watched[beside] = true
        beside:HookScript("OnHide", Dock.Place)
    end
    MakeRoom(beside)
end

function Dock.AtAuction()
    return Dock.Shown() or docked ~= nil or Market.Window.Covering()
end

function Dock.ShowSell()
    if Market.Window.Covering() then return Market.Window.Open("sell") end
    if docked then Market.Window.Hide() end
    ShowPage("sell")
end

function Dock.Pick(location)
    if not Dock.AtAuction() then return end
    Dock.ShowSell()
    Market.Pages.sell.PickLocation(location)
end

function Dock.Refresh()
    if Market.Window.Covering() then return Market.Window.Refresh() end
    if not Dock.Shown() then return end
    PaintWatch()
    Market.Tabs.Paint(tabs, shown)
    if browsing then return Market.Browse.Draw() end
    local page = Market.Pages[shown]
    if page.Refresh then page.Refresh() else page.Show() end
end

function ns.MarketAuctionWindow()
    if Dock.Shown() then return dock end
    return Market.Window.Docked()
end

function ns.MarketAuctionTabs()
    if not (row and row:IsShown()) then return end
    for i = #row.buttons, 1, -1 do
        if row.buttons[i]:IsShown() then return row.buttons[i] end
    end
end

local function OnPostItem(_, location)
    if not (location:IsValid() and C_Item.DoesItemExist(location)) then return end
    if Dock.AtAuction() then C_Item.UnlockItem(location) end
    Dock.Pick(location)
end

local function PageOf(mode)
    for name, key in pairs(BLIZZARD_PAGES) do
        if AuctionHouseFrameDisplayMode[name] == mode then return key end
    end
end

local function OnDisplayMode()
    local key = PageOf(ah:GetDisplayMode())
    if Dock.Shown() then Dock.PaintDeal() end
    if not key or key == blizzardPage then return end
    if browsing and key == "buy" then
        blizzardPage = key
        return
    end
    blizzardPage = key
    if Dock.Shown() then
        ShowPage(key)
    else
        shown = key
    end
end

local function Hook()
    ah = _G.AuctionHouseFrame
    blizzardStrata = ah:GetFrameStrata()
    ah:HookScript("OnShow", OnBlizzardShow)
    ah:HookScript("OnHide", OnBlizzardHide)
    hooksecurefunc(ah, "SetPostItem", OnPostItem)
    hooksecurefunc(ah, "SetDisplayMode", OnDisplayMode)
    ns.OnAuctionHouseMoved(OnMoved)
    Market.Move.Hook(ah)
end

local function OnEvent(_, _, name)
    if name ~= AH_ADDON then return end
    events:UnregisterEvent("ADDON_LOADED")
    Hook()
end

local function Apply()
    if not Market.PanelsOn() then
        if events then events:UnregisterAllEvents() end
        closed = false
        return Deactivate()
    end
    if ah then return Activate() end
    if C_AddOns.IsAddOnLoaded(AH_ADDON) then
        Hook()
        return Activate()
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    events:RegisterEvent("ADDON_LOADED")
end

local function OnSetting(key)
    if key == "enabled" or key == "postKeys" or key == "fullWindow" then Apply() end
    if key == "cratesWrits" or key == "hiddenTabs" then StyleRow() end
    if key == "hiddenTabs" then Dock.Refresh() end
end

S.OnChange(OnSetting)
ns.OnApply(Apply)
Apply()
