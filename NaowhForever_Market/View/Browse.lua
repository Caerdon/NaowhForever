-- Browse.lua: the full window's own auction house search beside Buy and Shopping List: a name and a category, what it finds, and the listings of what you pick with Buy on them (Market.Browse).
local ns = _G.NaowhForever

local T = ns.THEME
local Market = ns.Market
local St = Market.Style
local Parts = ns.Shared.Parts
local Items = ns.Shared.Items
local Results, Listings, Columns, Searches = Market.Results, Market.Listings, Market.Columns, Market.Searches

local GAP, PANE_GAP, SECTION_GAP, SUB_GAP = St.GAP, 12, 10, 4
local CATEGORY_W, COLUMNS_H = 200, 16
local ROW_H, ROW_ICON, ROW_IN, ICON_GAP = 28, 20, 8, 8
local LOWEST_W, LISTED_W, SCROLL_IN, MORE_ROWS = 120, 70, 4, 10
local NAME_SIZE, NAME_H, LISTED_H, CHART_W = 15, 22, 110, 280
local DETAIL_H = NAME_H + SUB_GAP + LISTED_H
local ALL = "all"
local PATH_JOIN = "."
local NEXT_FRAME = 0
local TOKEN_FLAG = "WOW_TOKEN_FLAG"
local TEXT_SEARCH = ns.L("Search the auction house")
local TEXT_HINT = ns.L("Type a name and press Enter, or pick a category.")
local TEXT_SEARCHING = ns.L("Searching")
local TEXT_NOTHING = ns.L("Nothing found.")
local TEXT_ALL_CATEGORIES = ns.L("All Categories")
local TEXT_ALL = ns.L("All")
local TEXT_PATH = ns.L("%s / %s")
local TEXT_ITEM, TEXT_LOWEST, TEXT_LISTED = ns.L("Item"), ns.L("Lowest"), ns.L("Listed")
local TEXT_PICK = ns.L("Pick an item to see its listings.")

local pane, search, picker, sorter, scroll, list, note, detail, nameText, pickNote, listPane, chart, events
local rows, results = {}, {}
local labels = { [ALL] = TEXT_ALL_CATEGORIES }
local picked = {}
local compare
local COMPARE_H = 24
local FILTER_W, GOLD = 86, 10000
local filter, averages, filterButton = {}, nil, nil
local category = ALL
local active, queued, compact = false, false, false
local COMPACT_CATEGORY = 134

local Browse = {}
Market.Browse = Browse

local function KeyLook(itemKey)
    local info = C_AuctionHouse.GetItemKeyInfo(itemKey)
    if not info then return Items.Name(itemKey.itemID), T.fg, nil end
    return info.itemName, ITEM_QUALITY_COLORS[info.quality] or T.fg, info.iconFileID
end

local function SameKey(a, b)
    return a ~= nil and b ~= nil and a.itemID == b.itemID and a.itemLevel == b.itemLevel
        and a.itemSuffix == b.itemSuffix and a.battlePetSpeciesID == b.battlePetSpeciesID
end

local function Focus()
    if picked.itemID then return picked end
end

local function Want()
    local info = C_AuctionHouse.GetItemKeyInfo(picked.itemKey)
    picked.waiting = info == nil
    if not info then return Listings.Want(nil) end
    picked.commodity = info.isCommodity
    Listings.Want(picked)
end

local function RowEnter(row)
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip_SuppressAutomaticCompareItem(GameTooltip)
    local key = row.itemKey
    local link = C_AuctionHouse.GetItemKeySampleLink(key)
    if link then
        GameTooltip:SetHyperlink(link)
    else
        GameTooltip:SetItemKey(key.itemID, key.itemLevel, key.itemSuffix, C_AuctionHouse.GetItemKeyRequiredLevel(key))
    end
    if filterButton and ns.Professions and ns.Professions.Shopping then
        GameTooltip:AddLine("Right-click a commodity to add it to Shopping List.")
    end
    GameTooltip:Show()
end

local function RowLeave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

function Browse.AddToCart(key)
    local shop = ns.Professions and ns.Professions.Shopping
    if not shop then return ns.Print("Enable Professions for Shopping List.") end
    local info = key and C_AuctionHouse.GetItemKeyInfo(key)
    if not (info and info.isCommodity) then return ns.Print("Select a commodity in Blizzard's Buy tab first.") end
    local id = key.itemID
    local name = info.itemName or Items.Name(id) or tostring(id)
    ns.PromptText("Add to cart - " .. name, "1", 5, function(text)
        local count = tonumber(text)
        if not count or count < 1 or count ~= math.floor(count) then return ns.Print("Enter a positive whole quantity.") end
        shop.AddItem(id, count)
    end)
end

function Browse.AddSelected()
    local ah = _G.AuctionHouseFrame
    local frame = ah.CommoditiesBuyFrame
    local id = ah:GetDisplayMode() == AuctionHouseFrameDisplayMode.CommoditiesBuy and frame and frame:GetItemID()
    Browse.AddToCart(id and id > 0 and C_AuctionHouse.MakeItemKey(id) or nil)
end

local function RowClicked(row, button)
    if IsModifiedClick() then
        local key = row.itemKey
        local link = C_AuctionHouse.GetItemKeySampleLink(key) or select(2, C_Item.GetItemInfo(key.itemID))
        if link then HandleModifiedItemClick(link) end
        return
    end
    if button == "RightButton" then return Browse.AddToCart(row.itemKey) end
    if compact then
        if not C_AuctionHouse.GetItemKeyInfo(row.itemKey) then return ns.Print("Item details are loading. Try again shortly.") end
        return _G.AuctionHouseFrame:SelectBrowseResult(row.result)
    end
    Browse.Pick(row.itemKey)
end

local function NewRow()
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(ROW_H)
    Parts.RowBands(row, 0)
    row.picked = ns.Solid(row, "BACKGROUND", T.accent, St.PICKED_FILL)
    row.picked:SetAllPoints()
    row.icon = Parts.ItemIcon(row, ROW_ICON)
    row.icon:SetPoint("LEFT", ROW_IN, 0)
    row.listed = ns.Font(row, St.TEXT_SIZE, nil, T.muted)
    row.listed:SetPoint("RIGHT", -ROW_IN, 0)
    row.listed:SetWidth(LISTED_W)
    row.listed:SetJustifyH("RIGHT")
    row.lowest = ns.Font(row, St.TEXT_SIZE, nil, T.fg)
    row.lowest:SetPoint("RIGHT", row.listed, "LEFT", -GAP, 0)
    row.lowest:SetWidth(LOWEST_W)
    row.lowest:SetJustifyH("RIGHT")
    row.name = ns.Font(row, St.TEXT_SIZE, nil, T.fg)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", ICON_GAP, 0)
    row.name:SetPoint("RIGHT", row.lowest, "LEFT", -GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    if filterButton then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    row:SetScript("OnClick", RowClicked)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", RowLeave)
    return row
end

local function PaintRow(row, i)
    local result = results[i]
    local name, color, icon = KeyLook(result.itemKey)
    local moved = row.itemKey ~= result.itemKey
    row.itemKey, row.result = result.itemKey, result
    row.stripe:SetShown(i % 2 == 0)
    row.picked:SetShown(not compact and SameKey(picked.itemKey, result.itemKey))
    row.icon.texture:SetTexture(icon or C_Item.GetItemIconByID(result.itemKey.itemID))
    row.name:SetTextColor(color.r, color.g, color.b)
    row.name:SetText(name)
    row.lowest:SetText(Parts.Coins(result.minPrice))
    row.listed:SetText(BreakUpLargeNumbers(result.totalQuantity))
    if moved and GameTooltip:IsOwned(row) then RowEnter(row) end
end

local function DrawRows()
    local first = math.floor(scroll:GetVerticalScroll() / ROW_H) + 1
    local last = math.min(#results, first + math.ceil(scroll:GetHeight() / ROW_H))
    local used = 0
    for i = first, last do
        used = used + 1
        local row = rows[used] or NewRow()
        rows[used] = row
        PaintRow(row, i)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("RIGHT", list, "RIGHT")
        row:Show()
    end
    for i = used + 1, #rows do rows[i]:Hide() end
end

local function Matches(result)
    local key, price = result.itemKey, result.minPrice or 0
    local id = key.itemID
    if filter.low and price < filter.low or filter.high and (price == 0 or price > filter.high) then return false end
    if filter.average and (not averages[id] or price <= 0 or price >= averages[id]) then return false end
    if filter.upgrade and (Market.Upgrades.gains[id] or 0) <= 0 then return false end
    if filter.watched and not Market.Watch.Target(id) then return false end
    if filter.slot and select(4, C_Item.GetItemInfoInstant(id)) ~= filter.slot then return false end
    if filter.vendor then
        local vendor = select(11, C_Item.GetItemInfo(C_AuctionHouse.GetItemKeySampleLink(key) or id))
        if not vendor or price <= 0 or price >= vendor then return false end
    end
    return true
end

local function DrawResults()
    wipe(results)
    for _, result in ipairs(Results.list) do
        if not filterButton or Matches(result) then results[#results + 1] = result end
    end
    Columns.Sort(sorter, results)
    list:SetHeight(math.max(1, #results * ROW_H))
    DrawRows()
    note:SetShown(#results == 0)
    note:SetText(Results.searching and TEXT_SEARCHING or Results.searched and TEXT_NOTHING or TEXT_HINT)
end

local showDeal
local function DrawPicked()
    if compact then return end
    local on = picked.itemID ~= nil
    pickNote:SetShown(not on)
    nameText:SetShown(on)
    listPane:SetShown(on)
    chart:SetShown(on)
    if compare then
        local show = on and picked.commodity
        local verdict, base, _, price, units, second, listed
        if show then
            verdict, base, _, price, units, second, listed = Market.Decisions.Book(picked.itemID, Listings.rows, Listings.count)
        end
        if showDeal and showDeal(show and picked.itemID or nil, price, units, second, listed) then show = false end
        compare:SetShown(show and true or false)
        detail:SetHeight(DETAIL_H + (show and COMPARE_H + SUB_GAP or 0))
        listPane:SetPoint("TOPLEFT", 0, -(NAME_H + SUB_GAP + (show and COMPARE_H + SUB_GAP or 0)))
        if show then
            local label = price and verdict or "Waiting for live prices"
            ns.SetButtonText(compare, label .. (base and "   Median " .. Parts.Coins(base) or "") .. "   >")
        end
    end
    if not on then return end
    local name, color = KeyLook(picked.itemKey)
    nameText:SetTextColor(color.r, color.g, color.b)
    nameText:SetText(picked.variant or name)
    listPane:SetHeight(listPane:Paint(picked))
    chart:Paint(picked.itemID)
end

function Browse.Draw()
    if not active then return end
    DrawResults()
    DrawPicked()
end

local function Run()
    local text = search:GetText() or ""
    if text == "" and category == ALL then return end
    local path
    if category ~= ALL then
        path = {}
        for index in category:gmatch("%d+") do path[#path + 1] = tonumber(index) end
    end
    Results.Sent()
    Searches.Run({ text = text, cat = path, min = filter.min, max = filter.max, quality = filter.quality,
        exact = filter.exact, usable = filter.usable })
    scroll:SetVerticalScroll(0)
    Browse.Draw()
end

local function IsCategory(key)
    return category == key
end

local function PickCategory(key)
    category = key
    picker._refreshLabel()
    Run()
end

local function GetCategory()
    return category
end

local function AddCategory(menu, c, key, label)
    labels[key] = label
    if not c.subCategories then
        menu:CreateRadio(c.name, IsCategory, PickCategory, key)
        return
    end
    local sub = menu:CreateButton(c.name)
    sub:CreateRadio(TEXT_ALL, IsCategory, PickCategory, key)
    sub:CreateDivider()
    for i, child in ipairs(c.subCategories) do
        AddCategory(sub, child, key .. PATH_JOIN .. i, TEXT_PATH:format(c.name, child.name))
    end
end

local function FillCategories(menu)
    menu:CreateRadio(TEXT_ALL_CATEGORIES, IsCategory, PickCategory, ALL)
    menu:CreateDivider()
    for i, c in ipairs(AuctionCategories) do
        if not c:HasFlag(TOKEN_FLAG) then AddCategory(menu, c, tostring(i), c.name) end
    end
end

local function Scrolled(_, offset)
    DrawRows()
    if offset >= scroll:GetVerticalScrollRange() - MORE_ROWS * ROW_H then Results.More() end
end

local function Later()
    queued = false
    if not active then return end
    if filter.vendor or Columns.Current(sorter) == "item" then return Browse.Draw() end
    DrawRows()
    DrawPicked()
end

local function OnEvent(_, _, itemID)
    if not compact and picked.waiting and itemID == picked.itemID then Want() end
    if queued then return end
    queued = true
    C_Timer.After(NEXT_FRAME, Later)
end

local function Refilter()
    ns.SetButtonText(filterButton, next(filter) and "Filters *" or "Filters")
    if not active then return end
    if (search:GetText() or "") == "" and category == ALL then return Browse.Draw() end
    Run()
end

local function RefreshUpgrades()
    if not filter.upgrade or not active then return end
    local why = Market.Upgrades.Find(RefreshUpgrades)
    if why then ns.Print("Upgrade filter needs a price scan and active stat weights.") end
    Browse.Draw()
end

local function FilterMenu(_, root)
    local function Toggle(key, label)
        root:CreateCheckbox(label, function() return filter[key] end, function()
            filter[key] = not filter[key] or nil
            if key == "average" then averages = filter.average and Market.History.Averages(Market.C.HISTORY_DAYS) or nil end
            if key == "upgrade" then RefreshUpgrades() end
            Refilter()
        end)
    end
    local function Number(key, label, multiplier, maximum)
        local old = (filter[key] or 0) / multiplier
        root:CreateButton(label .. (old > 0 and "   " .. old or ""), function()
            ns.PromptText(label .. " (0 clears)", tostring(old), 12, function(text)
                local n = tonumber(text)
                if not n or n < 0 or n > maximum then return end
                n = math.floor(n * multiplier + 0.5)
                if n == 0 then n = nil end
                local other = ({ low = "high", high = "low", min = "max", max = "min" })[key]
                if n and filter[other] and ((key == "low" or key == "min") and n > filter[other]
                    or (key == "high" or key == "max") and n < filter[other]) then return ns.Print("Minimum exceeds maximum.") end
                filter[key] = n
                Refilter()
            end)
        end)
    end
    Toggle("exact", "Exact match")
    Toggle("usable", "Usable only")
    Number("low", "Min gold", GOLD, 999999)
    Number("high", "Max gold", GOLD, 999999)
    Number("min", "Min level", 1, 999)
    Number("max", "Max level", 1, 999)
    local quality = root:CreateButton("Quality")
    for q = 0, 5 do
        quality:CreateRadio(_G["ITEM_QUALITY" .. q .. "_DESC"] or tostring(q),
            function() return filter.quality and filter.quality[1] == q end, function() filter.quality = { q } Refilter() end)
    end
    local slot = root:CreateButton("Equipment slot")
    for _, key in ipairs({ "HEAD", "NECK", "SHOULDER", "CLOAK", "CHEST", "ROBE", "WRIST", "HAND", "WAIST", "LEGS",
        "FEET", "FINGER", "TRINKET", "WEAPON", "2HWEAPON", "WEAPONMAINHAND", "WEAPONOFFHAND", "SHIELD", "HOLDABLE", "RANGED" }) do
        local equip = "INVTYPE_" .. key
        slot:CreateRadio(_G[equip] or key, function() return filter.slot == equip end, function() filter.slot = equip Refilter() end)
    end
    Toggle("watched", "Watch list")
    Toggle("upgrade", "Potential upgrades from scan")
    Toggle("average", "Below 14 day average")
    Toggle("vendor", "Below vendor value")
    root:CreateButton("Load more results", Results.More)
    root:CreateButton("Clear filters", function() wipe(filter) averages = nil Refilter() end)
end

function Browse.OpenFilters()
    if active and filterButton then ns.ContextMenu(filterButton, FilterMenu, true) end
end

local function BuildResults()
    search = Parts.SearchBox(pane, TEXT_SEARCH)
    search:SetHeight(St.SEARCH_H)
    search:SetPoint("TOPLEFT")
    if Market.Tools and Market.Tools() then
        filterButton = ns.Button(pane, "Filters", FILTER_W, St.SEARCH_H, Browse.OpenFilters)
    end
    search:HookScript("OnEnterPressed", Run)
    picker = ns.UI.BuildDropdownControl(pane, CATEGORY_W, nil, labels, nil, GetCategory)
    picker._menuFill = FillCategories
    picker:SetPoint("TOPRIGHT")
    picker._refreshLabel()
    local head = CreateFrame("Frame", nil, pane)
    head:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -SECTION_GAP)
    head:SetPoint("RIGHT", -(St.SCROLLBAR + SCROLL_IN), 0)
    head:SetHeight(COLUMNS_H)
    sorter = Columns.New(head, Market.Settings, "sortBuy", "lowest", Browse.Draw)
    Columns.Add(sorter, { key = "item", text = TEXT_ITEM, left = ROW_IN + ROW_ICON + ICON_GAP, up = true,
        value = function(result) return ns.Lower((KeyLook(result.itemKey)) or "") end })
    Columns.Add(sorter, { key = "lowest", text = TEXT_LOWEST, right = ROW_IN + LISTED_W + GAP, width = LOWEST_W,
        up = true, value = function(result) return result.minPrice end })
    Columns.Add(sorter, { key = "listed", text = TEXT_LISTED, right = ROW_IN, width = LISTED_W,
        value = function(result) return result.totalQuantity end })
    local frame = CreateFrame("Frame", nil, pane)
    frame:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -SUB_GAP)
    frame:SetPoint("BOTTOMRIGHT", detail, "TOPRIGHT", 0, SECTION_GAP)
    ns.Solid(frame, "BACKGROUND", T.fg, St.PANEL_FILL):SetAllPoints()
    ns.Border(frame, St.BORDER_RGB)
    scroll = ns.UI.SlimScroll(frame)
    scroll:SetPoint("TOPLEFT")
    scroll:SetPoint("BOTTOMRIGHT", -(St.SCROLLBAR + SCROLL_IN), 0)
    list = CreateFrame("Frame", nil, scroll)
    list:SetHeight(1)
    scroll:SetScrollChild(list)
    scroll:HookScript("OnSizeChanged", function(_, width)
        list:SetWidth(width)
        DrawRows()
    end)
    scroll:HookScript("OnVerticalScroll", Scrolled)
    note = ns.Font(frame, St.TEXT_SIZE, nil, T.muted)
    note:SetPoint("TOP", 0, -SECTION_GAP)
end

local function BuildDetail()
    detail = CreateFrame("Frame", nil, pane)
    detail:SetPoint("BOTTOMLEFT")
    detail:SetPoint("BOTTOMRIGHT")
    detail:SetHeight(DETAIL_H)
    nameText = ns.Font(detail, NAME_SIZE, nil, T.fg, true)
    chart = Market.Chart.New(detail)
    chart:SetPoint("TOPRIGHT")
    chart:SetSize(CHART_W, DETAIL_H)
    nameText:SetPoint("TOPLEFT")
    nameText:SetPoint("RIGHT", chart, "LEFT", -PANE_GAP, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    pickNote = ns.Font(detail, St.TEXT_SIZE, nil, T.muted)
    pickNote:SetPoint("TOPLEFT")
    pickNote:SetText(TEXT_PICK)
    if Market.Decisions and Market.Tools() then
        compare = ns.Button(detail, "Compare", 1, COMPARE_H, function()
            if not picked.itemID then return end
            local _, _, warning, price = Market.Decisions.Book(picked.itemID, Listings.rows, Listings.count)
            Market.Decisions.Menu(compare, picked.itemID, 1, price, warning, true)
        end)
        compare:SetPoint("TOPLEFT", 0, -(NAME_H + SUB_GAP))
        compare:SetPoint("RIGHT", chart, "LEFT", -PANE_GAP, 0)
        ns.Tooltip(compare, "Buy, craft or farm", "Compare one unit with known recipes and timed gathering runs.")
    end
    listPane = Market.Listed.New(detail, Browse.Draw, Focus)
    listPane:SetPoint("TOPLEFT", 0, -(NAME_H + SUB_GAP))
    listPane:SetPoint("RIGHT", chart, "LEFT", -PANE_GAP, 0)
end

local function Linked(_, text)
    if not active then return end
    search:SetText(text)
    Run()
end

local function Build()
    pane = CreateFrame("Frame")
    BuildDetail()
    BuildResults()
    hooksecurefunc(_G.AuctionHouseFrame, "SetSearchText", Linked)
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", OnEvent)
end

function Browse.Pick(itemKey, owner, who, variant)
    if not SameKey(picked.itemKey, itemKey) or picked.owner ~= owner or picked.variant ~= variant then
        listPane:Close()
        wipe(picked)
        picked.key, picked.itemKey, picked.itemID, picked.link = itemKey.itemID, itemKey, itemKey.itemID, itemKey.itemID
        picked.owner, picked.who, picked.variant = owner, who, variant
        Want()
    end
    Browse.Draw()
end

function Browse.PickItem(itemID, owner, who, variant)
    Browse.Pick(C_AuctionHouse.MakeItemKey(itemID), owner, who, variant)
end

local function Layout(column)
    compact = not column
    detail:SetShown(not compact)
    detail:SetHeight(compact and 1 or DETAIL_H)
    local width = compact and COMPACT_CATEGORY or CATEGORY_W
    picker:SetWidth(width)
    if filterButton then
        filterButton:ClearAllPoints()
        filterButton:SetPoint("TOPRIGHT", -(width + GAP), 0)
        width = width + FILTER_W + GAP
    end
    search:SetPoint("TOPRIGHT", -(width + GAP), 0)
    if compact then pane:SetPoint("TOPLEFT") else pane:SetPoint("TOPLEFT", column, "TOPRIGHT", PANE_GAP, 0) end
    pane:SetPoint("BOTTOMRIGHT")
end

function Browse.Attach(page, column, bought, deal)
    if active and compact ~= (not column) then Browse.Detach() end
    if not pane then Build() end
    showDeal = deal
    pane:SetParent(page)
    pane:ClearAllPoints()
    Layout(column)
    pane:Show()
    if not compact then
        listPane.bought = bought
        Market.Listed.Use(listPane)
    end
    if not active then
        active = true
        Results.Start()
        if compact then
            local current = Searches.Current()
            search:SetText(current and current.text or "")
            category = current and current.cat and table.concat(current.cat, PATH_JOIN) or ALL
            if category ~= ALL then labels[category] = Searches.CategoryName(current) or TEXT_ALL_CATEGORIES end
            picker._refreshLabel()
            Results.Sync()
        end
        if not compact then Listings.Start() end
        events:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
        if filterButton then events:RegisterEvent("GET_ITEM_INFO_RECEIVED") end
        if not compact and picked.itemID then Want() end
    end
    Results.onChange = Browse.Draw
    if not compact then Listings.onChange = Browse.Draw end
    Browse.Draw()
end

function Browse.Detach()
    if not active then return end
    active, showDeal = false, nil
    pane:Hide()
    if not compact then
        listPane:Close()
        Listings.Stop()
    end
    Results.Stop()
    events:UnregisterAllEvents()
end
