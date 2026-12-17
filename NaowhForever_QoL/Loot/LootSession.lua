-- LootSession.lua: the Loot Session window: this session's breakdown and every item the Loot Feed counted, and the farm history.
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts, St, View = Shared.Parts, Shared.Style, Shared.View
local LF = ns.LootFeed

local GetItemInfoInstant = C_Item.GetItemInfoInstant

local PAGE = "QoL/Loot & Items"
local WIDTH, HEIGHT = 520, 560
local HEADER, PAD, FOOTER, SCROLLBAR = St.WINDOW_HEADER, St.WINDOW_PAD, St.WINDOW_FOOTER, St.SCROLLBAR
local INSET = St.CONTENT_INSET
local TAB_H, TAB_GAP, TAB_MARGIN = St.TAB_H, St.TAB_GAP, 28
local BOTTOM_H = 58
local BUTTON_W, BUTTON_H = 90, 24
local RESET_INSTANCES_W = 120
local SUMMARY_GAP = 8
local CHAT_LIMIT = 255
local CARD_INSET = 6
local SCROLL_GAP = 4
local VIEW_SPARE = 8
local SUMMARY_SIZE = 12
local LINE_H = 20
local LABEL_W = 170
local DAY_FORMAT, DAY_KEY = "%a %d %b %Y", "%Y-%m-%d"
local EVENTS = {}

local TEXT_TITLE = ns.L("Loot Session")
local TEXT_SUBTITLE = ns.L("What this session earned, and every session you kept.")
local TEXT_SESSION_TAB, TEXT_HISTORY_TAB = ns.L("Session"), ns.L("History")
local TEXT_EMPTY = ns.L("Nothing looted this session yet.")
local TEXT_LOOTED = ns.L("%d looted")
local TEXT_SESSION = ns.L("%s in %s this session.")
local TEXT_STOPPED = ns.L("Stopped.")
local TEXT_START, TEXT_STOP = ns.L("Start"), ns.L("Stop")
local TEXT_RESET = ns.L("Reset")
local TEXT_RESET_ASK = ns.L("Start the loot session again from zero?")
local TEXT_CLEAR = ns.L("Clear")
local TEXT_CLEAR_ASK = ns.L("Clear this character's farm history?")
local TEXT_BREAKDOWN, TEXT_BY_QUALITY, TEXT_ITEMS, TEXT_MOBS = "Breakdown", "By Quality", "Items", "Mobs"
local TEXT_ALL_TIME, TEXT_BY_DAY, TEXT_BY_ZONE = "All Time", "By Day", "By Zone"
local TEXT_PER_HOUR = ns.L("Gold per hour")
local TEXT_MONEY = ns.L("Money looted")
local TEXT_QUEST = ns.L("Quest rewards")
local TEXT_VENDOR = ns.L("Vendor")
local TEXT_AH = ns.L("Potential AH")
local TEXT_PER_SESSION_TAB, TEXT_PER_HOUR_TAB = ns.L("Per Session"), ns.L("Per Hour")
local TEXT_KILLS = ns.L("Mobs killed")
local TEXT_ITEMS_LOOTED = ns.L("Items looted")
local TEXT_SESSIONS = ns.L("Sessions")
local TEXT_TIME = ns.L("Time farmed")
local TEXT_EARNED = ns.L("Earned")
local TEXT_COUNT = ns.L("%d items")
local TEXT_ROLLUP = ns.L("%s, %s per hour")
local TEXT_ZONE_ROLLUP = ns.L("%d sessions, %s, %s per hour")
local TEXT_NO_ZONE = ns.L("Unknown zone")
local TEXT_HISTORY_OFF = ns.L("Turn on Keep Farm History in the Loot Feed's settings to keep each session here.")
local TEXT_HISTORY_EMPTY = ns.L("No sessions kept yet. A session is kept here once you reset it or log out.")
local TEXT_REPORT = ns.L("Report")
local TEXT_REPORT_TITLE = ns.L("Report Loot Session")
local TEXT_REPORT_LINE = ns.L("Loot session: %s in %s, %s per hour. Money %s, vendor %s, potential AH %s, quest %s, %d kills.")
local TEXT_REPORT_BEST, TEXT_REPORT_ITEM = ns.L(" Best: %s"), "%s x%d"
local TEXT_RESET_INSTANCES = ns.L("Reset Instances")
local TEXT_RESET_INSTANCES_TIP = ns.L("Resets your dungeons. Everyone has to be outside, and in a group only the leader can reset.")
local TEXT_INSTANCES_HOUR = ns.L("%d of %d new instances this hour on this account.")
local TEXT_PRICES_TAB = ns.L("Prices")
local TEXT_PRICES_HELP = ns.L("Drop an item here, or right-click one on the Session tab, to set your own price for it or to ignore it. "
    .. "A price you set replaces the auction and vendor price, and an ignored item is left out of gold per hour.")
local TEXT_PRICES_EMPTY = ns.L("No prices set and no items ignored yet.")
local TEXT_RIGHT_CLICK = ns.L("Right-click an item to set its price or ignore it.")
local TEXT_YOUR_PRICES, TEXT_IGNORED = "Your Prices", "Ignored"
local TEXT_EACH, TEXT_IGNORED_SINCE = ns.L("each"), ns.L("since %s")
local TEXT_SET_PRICE, TEXT_CLEAR_PRICE = ns.L("Set Price"), ns.L("Clear Price")
local TEXT_IGNORE, TEXT_UNIGNORE = ns.L("Ignore"), ns.L("Stop Ignoring")
local TEXT_PRICE_ASK = ns.L("Price for %s, each")
local TEXT_PRICE_HELP = ns.L("Gold, like 12.5, or 12g 50s.")
local TEXT_PRICE_EACH = ns.L("%s each")
local PRICE_LETTERS = 20
local IGNORED_DATE = "%d %b"

local window, view, summary, startStop, reset, clear, tabs, modeTabs, report, resetInstances
local shown = "session"
local qualityCount, qualityWorth, qualityOrder, rollups, rollupOrder, mobOrder = {}, {}, {}, {}, {}, {}

local TABS = {
    { key = "session", label = TEXT_SESSION_TAB },
    { key = "history", label = TEXT_HISTORY_TAB },
    { key = "prices", label = TEXT_PRICES_TAB },
}

local MODES = {
    { key = "session", label = TEXT_PER_SESSION_TAB },
    { key = "hour", label = TEXT_PER_HOUR_TAB },
}

local function ByWorth(a, b)
    return a.worth > b.worth
end

local function ByValue(a, b)
    return a.value > b.value
end

local function ByNewest(a, b)
    return a.at > b.at
end

local function Higher(a, b)
    return a > b
end

local PerHour = LF.Rate

local function Per(amount, elapsed, hourly)
    return hourly and PerHour(amount, elapsed) or amount
end

local function NewLine(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.label = ns.Font(row, St.TEXT_SIZE, nil, T.fg)
    row.label:SetPoint("LEFT", St.INDENT, 0)
    row.label:SetWidth(LABEL_W)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.value = ns.Font(row, St.TEXT_SIZE, nil, T.fg)
    row.value:SetPoint("RIGHT", 0, 0)
    row.value:SetJustifyH("RIGHT")
    row.meta = ns.Font(row, St.SMALL_SIZE, nil, T.muted)
    row.meta:SetPoint("LEFT", row.label, "RIGHT", St.GAP, 0)
    row.meta:SetPoint("RIGHT", row.value, "LEFT", -St.GAP, 0)
    row.meta:SetJustifyH("LEFT")
    row.meta:SetWordWrap(false)
    return row
end

local function SetLine(row, label, value, meta, hex)
    row.label:SetText(hex and "|c" .. hex .. label .. "|r" or label)
    row.value:SetText(value)
    row.meta:SetText(meta or "")
    return LINE_H
end

local kinds = View.NewKinds()
kinds.line = { New = NewLine, Set = SetLine }

local function DrawQualities(order)
    wipe(qualityCount)
    wipe(qualityWorth)
    for _, entry in ipairs(order) do
        local quality = entry.quality or select(3, C_Item.GetItemInfo(entry.link))
        if quality then
            qualityCount[quality] = (qualityCount[quality] or 0) + entry.count
            qualityWorth[quality] = (qualityWorth[quality] or 0) + entry.worth
        end
    end
    wipe(qualityOrder)
    for quality in pairs(qualityCount) do qualityOrder[#qualityOrder + 1] = quality end
    if #qualityOrder == 0 then return end
    table.sort(qualityOrder, Higher)
    view:Section(TEXT_BY_QUALITY)
    for _, quality in ipairs(qualityOrder) do
        local _, _, _, hex = C_Item.GetItemQualityColor(quality)
        view:Add("line", _G["ITEM_QUALITY" .. quality .. "_DESC"], Parts.Coins(qualityWorth[quality]),
            TEXT_COUNT:format(qualityCount[quality]), hex)
    end
end

local function DrawMobs(mobs, elapsed, hourly)
    wipe(mobOrder)
    for name in pairs(mobs) do mobOrder[#mobOrder + 1] = name end
    if #mobOrder == 0 then return end
    table.sort(mobOrder, function(a, b) return mobs[a] > mobs[b] or mobs[a] == mobs[b] and a < b end)
    view:Section(TEXT_MOBS, #mobOrder)
    for _, name in ipairs(mobOrder) do view:Add("line", name, Per(mobs[name], elapsed, hourly)) end
end

local function DrawSession()
    local order, value, elapsed, running, session = LF.Session()
    local items = 0
    for _, entry in ipairs(order) do items = items + entry.count end
    local hourly = ns.QoLSettings.Get("lootFeedPerHour")
    if elapsed >= 1 or value > 0 then
        view:Section(TEXT_BREAKDOWN)
        local ah = value - session.money - session.quest - session.junk
        view:Add("line", hourly and TEXT_PER_HOUR or TEXT_EARNED, Parts.Coins(Per(value, elapsed, hourly)))
        view:Add("line", TEXT_MONEY, Parts.Coins(Per(session.money, elapsed, hourly)))
        view:Add("line", TEXT_VENDOR, Parts.Coins(Per(session.junk, elapsed, hourly)))
        view:Add("line", TEXT_AH, Parts.Coins(Per(ah, elapsed, hourly)))
        view:Add("line", TEXT_QUEST, Parts.Coins(Per(session.quest, elapsed, hourly)))
        view:Add("line", TEXT_ITEMS_LOOTED, Per(items, elapsed, hourly))
        view:Add("line", TEXT_KILLS, Per(session.kills, elapsed, hourly))
        DrawQualities(order)
    end
    DrawMobs(session.mobs, elapsed, hourly)
    table.sort(order, ByWorth)
    if #order > 0 then view:Section(TEXT_ITEMS, #order) end
    for _, entry in ipairs(order) do
        view:Add("priced", (GetItemInfoInstant(entry.link)), TEXT_LOOTED:format(entry.count), Parts.Coins(entry.worth, true))
    end
    if #order == 0 then view:Note(TEXT_EMPTY) else view:Note(TEXT_RIGHT_CLICK) end
    local text = elapsed >= 1 and TEXT_SESSION:format(Parts.Coins(value), SecondsToTime(elapsed)) or ""
    summary:SetText(session.paused and strtrim(text .. " " .. TEXT_STOPPED) or text)
    startStop.label:SetText(running and TEXT_STOP or TEXT_START)
end

local function Rollup(key, label, record)
    local rollup = rollups[key]
    if not rollup then
        rollup = { label = label, at = record.at, value = 0, time = 0, sessions = 0 }
        rollups[key] = rollup
        rollupOrder[#rollupOrder + 1] = rollup
    end
    rollup.value, rollup.time = rollup.value + record.value, rollup.time + record.time
    rollup.sessions = rollup.sessions + 1
    if record.at > rollup.at then rollup.at = record.at end
end

local function DrawRollups(title, list, byZone)
    wipe(rollups)
    wipe(rollupOrder)
    for _, record in ipairs(list) do
        if byZone then
            local zone = record.zone or TEXT_NO_ZONE
            Rollup(zone, zone, record)
        else
            Rollup(date(DAY_KEY, record.at), date(DAY_FORMAT, record.at), record)
        end
    end
    table.sort(rollupOrder, byZone and ByValue or ByNewest)
    view:Section(title, #rollupOrder)
    for _, rollup in ipairs(rollupOrder) do
        local rate, spent = Parts.Coins(PerHour(rollup.value, rollup.time), true), SecondsToTime(rollup.time)
        local meta = byZone and TEXT_ZONE_ROLLUP:format(rollup.sessions, spent, rate) or TEXT_ROLLUP:format(spent, rate)
        view:Add("line", rollup.label, Parts.Coins(rollup.value), meta)
    end
end

local function DrawHistory()
    local history = LF.History()
    local kept = history and #history.list > 0
    if not ns.QoLSettings.Get("lootFeedHistory") then view:Note(TEXT_HISTORY_OFF) end
    if not kept then
        view:Note(TEXT_HISTORY_EMPTY)
    else
        local totals = history.totals
        view:Section(TEXT_ALL_TIME)
        view:Add("line", TEXT_SESSIONS, totals.sessions)
        view:Add("line", TEXT_TIME, SecondsToTime(totals.time))
        view:Add("line", TEXT_EARNED, Parts.Coins(totals.value))
        view:Add("line", TEXT_PER_HOUR, Parts.Coins(PerHour(totals.value, totals.time)))
        view:Add("line", TEXT_MONEY, Parts.Coins(totals.money))
        view:Add("line", TEXT_VENDOR, Parts.Coins(totals.junk or 0))
        view:Add("line", TEXT_AH, Parts.Coins(totals.value - totals.money - totals.quest - (totals.junk or 0)))
        view:Add("line", TEXT_QUEST, Parts.Coins(totals.quest))
        view:Add("line", TEXT_ITEMS_LOOTED, totals.items)
        view:Add("line", TEXT_KILLS, totals.kills)
        if totals.mobs then DrawMobs(totals.mobs, totals.time, false) end
        DrawRollups(TEXT_BY_DAY, history.list, false)
        DrawRollups(TEXT_BY_ZONE, history.list, true)
    end
    summary:SetText("")
    clear:SetShown(kept and true or false)
end

local function ParsePrice(text)
    text = text:lower()
    local gold, silver, copper = text:match("(%d+)%s*g"), text:match("(%d+)%s*s"), text:match("(%d+)%s*c")
    if gold or silver or copper then
        return (tonumber(gold) or 0) * 10000 + (tonumber(silver) or 0) * 100 + (tonumber(copper) or 0)
    end
    local amount = tonumber(text)
    if amount and amount >= 0 then return math.floor(amount * 10000 + 0.5) end
end

local function PriceTyped(text)
    local copper = ParsePrice(text)
    return copper and TEXT_PRICE_EACH:format(Parts.Coins(copper)) or TEXT_PRICE_HELP
end

local function SetPrice(itemID, copper)
    LF.SetPrice(itemID, copper)
    view:QueueRedraw()
end

local function SetIgnored(itemID, ignored)
    LF.SetIgnored(itemID, ignored)
    view:QueueRedraw()
end

local function ClearPrice(itemID)
    SetPrice(itemID, nil)
end

local function Unignore(itemID)
    SetIgnored(itemID, false)
end

local function AskPrice(itemID)
    local price = LF.Price(itemID)
    local name = C_Item.GetItemNameByID(itemID) or ""
    ns.PromptText(TEXT_PRICE_ASK:format(name), price and ("%g"):format(price / 10000) or "", PRICE_LETTERS,
        function(text)
            local copper = ParsePrice(text)
            if copper then SetPrice(itemID, copper) end
        end, nil, nil, PriceTyped)
end

local function PriceMenu(owner, itemID)
    ns.ContextMenu(owner, function(_, root)
        root:CreateTitle(C_Item.GetItemNameByID(itemID) or "")
        root:CreateButton(TEXT_SET_PRICE, function() AskPrice(itemID) end)
        if LF.Price(itemID) then root:CreateButton(TEXT_CLEAR_PRICE, function() ClearPrice(itemID) end) end
        if LF.IsIgnored(itemID) then
            root:CreateButton(TEXT_UNIGNORE, function() Unignore(itemID) end)
        else
            root:CreateButton(TEXT_IGNORE, function() SetIgnored(itemID, true) end)
        end
    end)
end

local function ItemMenu(row, button)
    if button == "RightButton" then PriceMenu(row, row.itemID) end
end

local function Drop()
    if shown ~= "prices" then return end
    local kind, itemID = GetCursorInfo()
    if kind ~= "item" or not itemID then return end
    ClearCursor()
    PriceMenu(window, itemID)
end

local function DropClick()
    if GetCursorInfo() then Drop() end
end

local function NewPricedItem(parent)
    local row = kinds.item.New(parent)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:HookScript("OnClick", ItemMenu)
    return row
end

kinds.priced = { New = NewPricedItem, Set = kinds.item.Set }

local function DrawPrices()
    local prices, ignored = LF.Prices()
    view:Note(TEXT_PRICES_HELP)
    local priced, skipped = {}, {}
    for itemID in pairs(prices) do priced[#priced + 1] = itemID end
    for itemID in pairs(ignored) do skipped[#skipped + 1] = itemID end
    table.sort(priced)
    table.sort(skipped)
    if #priced > 0 then view:Section(TEXT_YOUR_PRICES, #priced) end
    for _, itemID in ipairs(priced) do
        view:Add("priced", itemID, TEXT_EACH, Parts.Coins(prices[itemID]), ClearPrice, TEXT_CLEAR_PRICE)
    end
    if #skipped > 0 then view:Section(TEXT_IGNORED, #skipped) end
    for _, itemID in ipairs(skipped) do
        view:Add("priced", itemID, TEXT_IGNORED_SINCE:format(date(IGNORED_DATE, ignored[itemID])), "", Unignore,
            TEXT_UNIGNORE)
    end
    if #priced == 0 and #skipped == 0 then view:Note(TEXT_PRICES_EMPTY) end
    summary:SetText("")
    clear:Hide()
end

local Draw = {}

function Draw:Redraw()
    self:Clear()
    local onSession = shown == "session"
    modeTabs:SetShown(onSession)
    startStop:SetShown(onSession)
    reset:SetShown(onSession)
    report:SetShown(onSession)
    if onSession then
        Parts.PaintTabs(modeTabs, ns.QoLSettings.Get("lootFeedPerHour") and "hour" or "session")
        clear:Hide()
        DrawSession()
    elseif shown == "history" then
        DrawHistory()
    else
        DrawPrices()
    end
    self:Fit(EVENTS)
end

local function ResetClicked()
    ns.Confirm(TEXT_RESET_ASK, ns.ResetLootFeedSession)
end

local function ClearClicked()
    ns.Confirm(TEXT_CLEAR_ASK, LF.ClearHistory)
end

local function ChatCoins(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
    if gold > 0 then return ("%dg %ds"):format(gold, silver) end
    if silver > 0 then return ("%ds %dc"):format(silver, copper % 100) end
    return ("%dc"):format(copper % 100)
end

local function ReportText()
    local order, value, elapsed, _, session = LF.Session()
    local ah = value - session.money - session.quest - session.junk
    local text = TEXT_REPORT_LINE:format(ChatCoins(value), SecondsToTime(elapsed),
        ChatCoins(PerHour(value, elapsed)), ChatCoins(session.money), ChatCoins(session.junk),
        ChatCoins(ah), ChatCoins(session.quest), session.kills)
    table.sort(order, ByWorth)
    local best
    for _, entry in ipairs(order) do
        local item = TEXT_REPORT_ITEM:format(entry.link, entry.count)
        local longer = best and best .. ", " .. item or item
        if #text + #TEXT_REPORT_BEST:format(longer) > CHAT_LIMIT then break end
        best = longer
    end
    return best and text .. TEXT_REPORT_BEST:format(best) or text
end

local function ReportClicked()
    local text = ReportText()
    Parts.ShareMenu(report, TEXT_REPORT_TITLE, text, TEXT_REPORT_TITLE, text)
end

local function InstancesTip()
    local IT = ns.InstanceTracker
    if not (IT and IT.Enabled()) then return TEXT_RESET_INSTANCES_TIP end
    local count, cap = IT.Hour()
    return TEXT_RESET_INSTANCES_TIP .. "\n\n" .. TEXT_INSTANCES_HOUR:format(count, cap)
end

local function PickTab(key)
    shown = key
    Parts.PaintTabs(tabs, key)
    view:Redraw()
end

local function PickMode(key)
    ns.QoLSettings.Set("lootFeedPerHour", key == "hour")
    view:Redraw()
end

local function OnSessionChange(history)
    if window and window:IsShown() and (history or shown == "session") then view:QueueRedraw() end
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, "lootSessionWindow")
    window.backdrop:Card(CARD_INSET, HEADER + CARD_INSET, CARD_INSET, FOOTER + CARD_INSET)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, PAGE)
    Parts.FooterBrand(window, PAGE)
    window:SetScript("OnReceiveDrag", Drop)
    window:SetScript("OnMouseUp", DropClick)

    tabs = Parts.Tabs(window, 1, TABS, PickTab)
    Parts.FitTabs(tabs, TABS, TAB_MARGIN, WIDTH - 2 * INSET)
    tabs:SetPoint("TOPLEFT", INSET, -(HEADER + PAD))
    Parts.PaintTabs(tabs, shown)
    modeTabs = Parts.Tabs(window, 1, MODES, PickMode)
    Parts.FitTabs(modeTabs, MODES, TAB_MARGIN, WIDTH - 2 * INSET)
    modeTabs:SetPoint("TOPRIGHT", -INSET, -(HEADER + PAD))

    reset = ns.Button(window, TEXT_RESET, BUTTON_W, BUTTON_H, ResetClicked)
    reset:SetPoint("BOTTOMRIGHT", -INSET, FOOTER + PAD)
    clear = ns.Button(window, TEXT_CLEAR, BUTTON_W, BUTTON_H, ClearClicked)
    clear:SetPoint("BOTTOMRIGHT", -INSET, FOOTER + PAD)
    startStop = ns.Button(window, TEXT_START, BUTTON_W, BUTTON_H, LF.StartStop)
    startStop:SetPoint("RIGHT", reset, "LEFT", -PAD, 0)
    ns.AccentBorder(startStop)
    report = ns.Button(window, TEXT_REPORT, BUTTON_W, BUTTON_H, ReportClicked)
    report:SetPoint("BOTTOMLEFT", INSET, FOOTER + PAD)
    resetInstances = ns.Button(window, TEXT_RESET_INSTANCES, RESET_INSTANCES_W, BUTTON_H, ResetInstances)
    resetInstances:SetPoint("LEFT", report, "RIGHT", PAD, 0)
    ns.Tooltip(resetInstances, TEXT_RESET_INSTANCES, InstancesTip)
    summary = ns.Font(window, SUMMARY_SIZE, nil, T.muted)
    summary:SetPoint("BOTTOMLEFT", INSET, FOOTER + PAD + BUTTON_H + SUMMARY_GAP)
    summary:SetPoint("RIGHT", -INSET, 0)
    summary:SetJustifyH("LEFT")

    local scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", INSET, -(HEADER + PAD + TAB_H + TAB_GAP))
    scroll:SetPoint("BOTTOMRIGHT", -SCROLLBAR - SCROLL_GAP, FOOTER + PAD + BOTTOM_H)
    view = View.New(scroll, kinds, Draw)
    view:SetWidth(WIDTH - INSET - SCROLLBAR - PAD - VIEW_SPARE)
    view.onDrop = Drop
    scroll:SetScrollChild(view)
    LF.OnSessionChange = OnSessionChange
end

function ns.OpenLootSession()
    if not window then Build() end
    if window:IsShown() then
        window:Hide()
        return
    end
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    view:Redraw()
end
