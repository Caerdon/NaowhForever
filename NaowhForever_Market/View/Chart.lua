-- Chart.lua: an item's median price each day over the past two weeks as a chart you can hover for the day's price and how many were listed, with what it cost to craft each day when Craft Cost Line is on, for Price Graph, and in the full window Sell, Buy and Shopping List, or any amount over time, for the Ledger's gold (Market.Chart).
local ns = _G.NaowhForever

local T = ns.THEME
local Market = ns.Market
local St = Market.Style
local C = Market.C
local Parts = ns.Shared.Parts
local History = Market.History
local S = Market.Settings

local HEAD_H, IN, GAP = 24, 10, 6
local PLOT_LEFT, PLOT_RIGHT, PLOT_BOTTOM = 76, 14, 20
local LINE_THICK, GRID_ALPHA, DOT = 2, 0.35, 5
local GRID_LINES = 2
local GOLD = 10000
local TEXT_TITLE = ns.L("Median price each day")
local TEXT_TITLE_COST = ns.L("Median price and craft cost each day")
local TEXT_NONE = ns.L("Its prices show here after scans on two days.")
local TEXT_TODAY = ns.L("Today")
local TEXT_YESTERDAY = ns.L("Yesterday")
local TEXT_AGO = ns.L("%d days ago")
local TEXT_DAY = ns.L("Since yesterday")
local TEXT_DAYS = ns.L("Over %d days")
local TEXT_CHANGE = "%s  %+.0f%%"
local TEXT_LISTED = ns.L("%s listed")
local TEXT_COST = ns.L("Craft cost: %s")
local TEXT_MARGIN = ns.L("Profit after the cut: %s")

local Chart = {}
Market.Chart = Chart

local function Axis(copper)
    if copper >= GOLD then copper = math.floor(copper / C.SILVER + 0.5) * C.SILVER end
    return Parts.Coins(copper)
end

local function DayText(chart, i)
    local ago = math.floor(GetServerTime() / C.SECONDS_PER_DAY) - (chart.today - chart.count + i)
    if ago <= 0 then return TEXT_TODAY end
    if ago == 1 then return TEXT_YESTERDAY end
    return TEXT_AGO:format(ago)
end

local function X(chart, i)
    return (i - 1) * chart.plot:GetWidth() / (chart.count - 1)
end

local function Y(chart, price)
    local height = chart.plot:GetHeight()
    if chart.hi == chart.lo then return height / 2 end
    return (price - chart.lo) / (chart.hi - chart.lo) * height
end

local function Segment(chart, pen, n)
    local line = pen.lines[n]
    if not line then
        local c = pen.color
        line = chart.plot:CreateLine(nil, "ARTWORK")
        line:SetThickness(LINE_THICK)
        line:SetColorTexture(c.r, c.g, c.b, 1)
        pen.lines[n] = line
    end
    line:Show()
    return line
end

local function Dot(chart, pen, n)
    local dot = pen.dots[n]
    if not dot then
        local c = pen.color
        dot = chart.plot:CreateTexture(nil, "OVERLAY")
        dot:SetSize(DOT, DOT)
        dot:SetTexture(St.ROUND)
        dot:SetVertexColor(c.r, c.g, c.b, 1)
        pen.dots[n] = dot
    end
    dot:Show()
    return dot
end

local function DrawGrid(chart)
    local plot, flat = chart.plot, chart.hi == chart.lo
    for i = 0, GRID_LINES do
        local line, label = chart.grid[i], chart.prices[i]
        local shown = not flat or i == GRID_LINES / 2
        line:SetShown(shown)
        label:SetShown(shown)
        if shown then
            local price = chart.lo + (chart.hi - chart.lo) * i / GRID_LINES
            local y = Y(chart, price)
            line:SetStartPoint("BOTTOMLEFT", plot, 0, y)
            line:SetEndPoint("BOTTOMRIGHT", plot, 0, y)
            label:ClearAllPoints()
            label:SetPoint("RIGHT", plot, "BOTTOMLEFT", -GAP, y)
            label:SetText(Axis(math.floor(price + 0.5)))
        end
    end
end

local function DrawPen(chart, pen, series)
    local plot = chart.plot
    local n, prevX, prevY = 0, nil, nil
    for i, price in ipairs(series) do
        if price then
            local x, y = X(chart, i), Y(chart, price)
            n = n + 1
            local dot = Dot(chart, pen, n)
            dot:ClearAllPoints()
            dot:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
            if prevX then
                local line = Segment(chart, pen, n - 1)
                line:SetStartPoint("BOTTOMLEFT", plot, prevX, prevY)
                line:SetEndPoint("BOTTOMLEFT", plot, x, y)
            end
            prevX, prevY = x, y
        end
    end
    for i = math.max(n, 1), #pen.lines do pen.lines[i]:Hide() end
    for i = n + 1, #pen.dots do pen.dots[i]:Hide() end
end

local function DrawLine(chart)
    DrawPen(chart, chart.pen, chart.series)
    DrawPen(chart, chart.costPen, chart.cost)
    local n = 0
    for i in pairs(chart.trades) do
        n = n + 1
        local mark = Dot(chart, chart.tradePen, n)
        mark:ClearAllPoints()
        mark:SetPoint("CENTER", chart.plot, "BOTTOMLEFT", X(chart, i), DOT)
    end
    for i = n + 1, #chart.tradePen.dots do chart.tradePen.dots[i]:Hide() end
end

local function Span(series, lo, hi)
    for _, price in ipairs(series) do
        if price then lo, hi = math.min(lo or price, price), math.max(hi or price, price) end
    end
    return lo, hi
end

local function Draw(chart, found, costFound)
    local drawn = found > 1 or (costFound or 0) > 1
    chart.plot:SetShown(drawn)
    chart.note:SetShown(not drawn)
    chart.status:SetText("")
    chart.head:SetText((costFound or 0) > 1 and TEXT_TITLE_COST or chart.title)
    if not drawn then
        chart.lo = nil
        return false
    end
    chart.at = nil
    chart.lo, chart.hi = Span(chart.cost, Span(chart.series))
    DrawGrid(chart)
    DrawLine(chart)
    chart.first:SetText(chart.label(chart, 1))
    chart.last:SetText(chart.label(chart, chart.count))
    return true
end

local function PaintCost(chart, itemID)
    if not S.Get("chartCost") then
        wipe(chart.cost)
        return 0
    end
    local _, found = Market.Crafts.CostSeries(itemID, chart.cost, nil, chart.days)
    return found
end

local function Paint(chart, itemID)
    chart.item, chart.count, chart.label = itemID, chart.days or C.HISTORY_DAYS, DayText
    local _, found, today = History.Series(itemID, chart.series, chart.listed, chart.days)
    chart.today = today
    if today and Market.Tools and Market.Tools() and Market.Ledger and Market.Ledger.On() then
        if chart.tradeItem ~= itemID or chart.tradeDay ~= today or chart.tradeDays ~= chart.count
            or chart.tradeVersion ~= Market.Ledger.version then
            Market.Resale.Days(itemID, today - chart.count + 1, today, chart.trades)
            chart.tradeItem, chart.tradeDay, chart.tradeDays, chart.tradeVersion = itemID, today, chart.count, Market.Ledger.version
        end
    else
        wipe(chart.trades)
        chart.tradeItem = nil
    end
    if not Draw(chart, found, PaintCost(chart, itemID)) then return end
    local change, days = History.Change(itemID, C.CHANGE_DAYS)
    if not change then return end
    local tint = change >= 0 and St.HAVE_RGB or St.RED_RGB
    chart.status:SetTextColor(tint.r, tint.g, tint.b)
    chart.status:SetText(TEXT_CHANGE:format(days == 1 and TEXT_DAY or TEXT_DAYS:format(days), change))
end

function Chart.PaintSeries(chart, series, label, status, tint)
    chart.item, chart.count, chart.label = nil, #series, label
    wipe(chart.trades)
    chart.tradeItem = nil
    wipe(chart.listed)
    wipe(chart.series)
    wipe(chart.cost)
    local found = 0
    for i, value in ipairs(series) do
        chart.series[i] = value
        if value then found = found + 1 end
    end
    if not Draw(chart, found) or not status then return end
    tint = tint or T.muted
    chart.status:SetTextColor(tint.r, tint.g, tint.b)
    chart.status:SetText(status)
end

local function Nearest(chart, x)
    local want = x / chart.plot:GetWidth() * (chart.count - 1) + 1
    local pick, gap
    for i = 1, chart.count do
        local off = math.abs(i - want)
        if (chart.series[i] or chart.cost[i] or chart.trades[i]) and (not gap or off < gap) then pick, gap = i, off end
    end
    return pick
end

local function AddCost(chart, i)
    local cost, price = chart.cost[i], chart.series[i]
    if not cost then return end
    GameTooltip:AddLine(TEXT_COST:format(Parts.Coins(cost)), chart.costPen.color.r, chart.costPen.color.g,
        chart.costPen.color.b)
    if not price then return end
    local margin = Market.AfterCut(price) - cost
    local tint = margin >= 0 and St.HAVE_RGB or St.RED_RGB
    local text = Parts.Coins(math.abs(margin))
    GameTooltip:AddLine(TEXT_MARGIN:format(margin < 0 and "-" .. text or text), tint.r, tint.g, tint.b)
end

local function PlotUpdate(plot)
    local chart = plot.chart
    local i = Nearest(chart, GetCursorPosition() / plot:GetEffectiveScale() - plot:GetLeft())
    if i == chart.at then return end
    chart.at = i
    chart.cursor:ClearAllPoints()
    chart.cursor:SetPoint("TOP", plot, "TOPLEFT", X(chart, i), 0)
    chart.cursor:SetPoint("BOTTOM", plot, "BOTTOMLEFT", X(chart, i), 0)
    chart.cursor:Show()
    GameTooltip:SetOwner(plot, "ANCHOR_CURSOR")
    GameTooltip:SetText(chart.label(chart, i), 1, 1, 1)
    if chart.series[i] then GameTooltip:AddLine(Parts.Coins(chart.series[i]), 1, 1, 1) end
    if chart.item and chart.today and History.Range then
        local span = History.Range(chart.item, chart.today - chart.count + i)
        if span then GameTooltip:AddLine("Scan range  " .. Parts.Coins(span[1]) .. " - " .. Parts.Coins(span[2])) end
    end
    local listed = chart.listed[i]
    if listed then GameTooltip:AddLine(TEXT_LISTED:format(BreakUpLargeNumbers(listed)), T.muted.r, T.muted.g, T.muted.b) end
    local trade = chart.trades[i]
    if trade then GameTooltip:AddLine(("Ledger   Bought %d   Sold %d"):format(trade.bought, trade.sold)) end
    AddCost(chart, i)
    GameTooltip:Show()
end

local function PlotEnter(plot)
    plot:SetScript("OnUpdate", PlotUpdate)
end

local function PlotLeave(plot)
    plot:SetScript("OnUpdate", nil)
    plot.chart.at = nil
    plot.chart.cursor:Hide()
    if GameTooltip:IsOwned(plot) then GameTooltip:Hide() end
end

function Chart.New(parent, title, none)
    local chart = CreateFrame("Frame", nil, parent)
    ns.Solid(chart, "BACKGROUND", T.fg, St.PANEL_FILL):SetAllPoints()
    ns.Border(chart, St.BORDER_RGB)
    local head = ns.Font(chart, St.SMALL_SIZE, nil, T.muted)
    head:SetPoint("TOPLEFT", IN, -(HEAD_H - St.SMALL_SIZE) / 2)
    chart.head, chart.title = head, title or TEXT_TITLE
    head:SetText(chart.title)
    head:SetJustifyH("LEFT")
    head:SetWordWrap(false)
    chart.status = ns.Font(chart, St.SMALL_SIZE, nil, T.muted)
    chart.status:SetPoint("TOPRIGHT", -IN, -(HEAD_H - St.SMALL_SIZE) / 2)
    head:SetPoint("TOPRIGHT", chart.status, "TOPLEFT", -GAP, 0)
    chart.note = ns.Font(chart, St.TEXT_SIZE, nil, T.muted)
    chart.note:SetPoint("LEFT", IN, -HEAD_H / 2)
    chart.note:SetPoint("RIGHT", -IN, -HEAD_H / 2)
    chart.note:SetText(none or TEXT_NONE)
    local plot = CreateFrame("Frame", nil, chart)
    plot:SetPoint("TOPLEFT", PLOT_LEFT, -HEAD_H)
    plot:SetPoint("BOTTOMRIGHT", -PLOT_RIGHT, PLOT_BOTTOM)
    plot.chart, chart.plot = chart, plot
    chart.series, chart.cost, chart.grid, chart.prices = {}, {}, {}, {}
    chart.pen = { lines = {}, dots = {}, color = St.GOLD_RGB }
    chart.costPen = { lines = {}, dots = {}, color = St.COST_RGB }
    chart.days = C.HISTORY_DAYS
    chart.count, chart.label = C.HISTORY_DAYS, DayText
    chart.listed, chart.trades = {}, {}
    chart.tradePen = { dots = {}, color = T.accent }
    for i = 0, GRID_LINES do
        local line = plot:CreateLine(nil, "BACKGROUND")
        line:SetThickness(1)
        line:SetColorTexture(T.line.r, T.line.g, T.line.b, GRID_ALPHA)
        chart.grid[i] = line
        chart.prices[i] = ns.Font(plot, St.SMALL_SIZE, nil, T.muted)
    end
    chart.first = ns.Font(plot, St.SMALL_SIZE, nil, T.muted)
    chart.first:SetPoint("TOPLEFT", plot, "BOTTOMLEFT", 0, -GAP)
    chart.last = ns.Font(plot, St.SMALL_SIZE, nil, T.muted)
    chart.last:SetPoint("TOPRIGHT", plot, "BOTTOMRIGHT", 0, -GAP)
    chart.cursor = ns.Solid(plot, "ARTWORK", T.accentSoft, GRID_ALPHA)
    chart.cursor:SetWidth(1)
    chart.cursor:Hide()
    plot:EnableMouse(true)
    plot:SetScript("OnEnter", PlotEnter)
    plot:SetScript("OnLeave", PlotLeave)
    plot:SetScript("OnHide", PlotLeave)
    plot:SetScript("OnSizeChanged", function()
        if chart.item then return Paint(chart, chart.item) end
        if chart.lo then
            DrawGrid(chart)
            DrawLine(chart)
        end
    end)
    chart.Paint = Paint
    return chart
end
