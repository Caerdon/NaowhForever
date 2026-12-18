-- Spark.lua: an item's lowest price over the past two weeks as a small gold line, for Farm and the Professions recipe, there with no label and with what the recipe cost to craft each day beside it (Market.Spark).
local ns = _G.NaowhForever

local T = ns.THEME
local Market = ns.Market
local St = Market.Style
local C = Market.C
local History = Market.History

local THICK = 1.5
local LABEL_GAP = 4
local TEXT_DAYS = ns.L("Last 14 days")

local Spark = {}
Market.Spark = Spark

local function Span(series, lo, hi)
    for _, price in ipairs(series) do
        if price then lo, hi = math.min(lo or price, price), math.max(hi or price, price) end
    end
    return lo, hi
end

local function DrawPen(spark, pen, series, lo, span)
    local width, height = spark:GetSize()
    local step = width / (C.HISTORY_DAYS - 1)
    local c = pen.color
    local n, prevX, prevY = 0, nil, nil
    for i, price in ipairs(series) do
        if price then
            local x, y = (i - 1) * step, (price - lo) / span * height
            if prevX then
                n = n + 1
                local line = pen.lines[n]
                if not line then
                    line = spark:CreateLine(nil, "ARTWORK")
                    line:SetThickness(THICK)
                    pen.lines[n] = line
                end
                local tint = spark.median and (price < spark.median and St.HAVE_RGB or price > spark.median and St.RED_RGB) or c
                line:SetColorTexture(tint.r, tint.g, tint.b, 1)
                line:SetStartPoint("BOTTOMLEFT", spark, prevX, prevY)
                line:SetEndPoint("BOTTOMLEFT", spark, x, y)
                line:Show()
            end
            prevX, prevY = x, y
        end
    end
    for i = n + 1, #pen.lines do pen.lines[i]:Hide() end
end

local function Paint(spark, itemID, spell)
    local series, found, today = History.Series(itemID, spark.series)
    spark.today, spark.hoverDay = today, nil
    local costs, costFound = spark.costs, 0
    if costs then costs, costFound = Market.Crafts.CostSeries(itemID, costs, spell) end
    local lo, hi = Span(series)
    if costs then lo, hi = Span(costs, lo, hi) end
    local span = hi and hi > lo and hi - lo or 1
    if spark.median and lo then
        if not spark.reference then
            spark.reference = spark:CreateLine(nil, "BACKGROUND")
            spark.reference:SetThickness(1)
            spark.reference:SetColorTexture(1, 1, 1, 0.55)
        end
        local y = (spark.median - lo) / span * spark:GetHeight()
        spark.reference:SetStartPoint("BOTTOMLEFT", spark, 0, y)
        spark.reference:SetEndPoint("BOTTOMRIGHT", spark, 0, y)
        spark.reference:Show()
    elseif spark.reference then spark.reference:Hide() end
    DrawPen(spark, spark.pen, series, lo, span)
    if costs then DrawPen(spark, spark.costPen, costs, lo, span) end
    if spark.label then spark.label:SetShown(found > 1) end
    return found, costFound
end

function Spark.New(parent, width, height, bare, cost)
    local spark = CreateFrame("Frame", nil, parent)
    spark:SetSize(width, height)
    spark.lines, spark.series = {}, {}
    spark.pen = { lines = spark.lines, color = St.GOLD_RGB }
    if cost then spark.costs, spark.costPen = {}, { lines = {}, color = St.COST_RGB } end
    spark.Paint = Paint
    if bare then return spark end
    spark.label = ns.Font(parent, St.SMALL_SIZE, nil, T.muted)
    spark.label:SetPoint("BOTTOMLEFT", spark, "TOPLEFT", 0, LABEL_GAP)
    spark.label:SetText(TEXT_DAYS)
    return spark
end
