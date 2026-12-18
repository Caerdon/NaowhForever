-- Decisions.lua: compare current prices with scan medians, known recipes and timed gathering runs.
local ns = _G.NaowhForever
local Market = ns.Market
local C = Market.C
local Coins = ns.Shared.Parts.Coins
local Decisions = {}
Market.Decisions = Decisions

local DAYS, CACHE_SIZE = 14, 512
local SPIKE, BAIT, THIN = 1.5, 1.5, 5
local GREAT, GOOD, HIGH, OVER = -20, -10, 10, 25
local GOLD, MINUTES, PERCENT = 10000, 60, 100
local samples, cache, cached = {}, {}, 0
Decisions.revision = 0

function Decisions.Reset()
    Decisions.revision = Decisions.revision + 1
    wipe(cache)
    cached = 0
end

function Decisions.Baseline(id)
    local item = cache[id]
    if not item then
        if cached >= CACHE_SIZE then Decisions.Reset() end
        local series = Market.History.Series(id, {}, nil, DAYS)
        wipe(samples)
        for _, value in ipairs(series) do
            if value and value > 0 then samples[#samples + 1] = value end
        end
        item = { days = #samples }
        if item.days >= C.AVERAGE_MIN_DAYS then
            table.sort(samples)
            local middle = math.floor((item.days + 1) / 2)
            item.price = math.floor((samples[middle] + samples[item.days - middle + 1]) / 2)
        end
        cache[id], cached = item, cached + 1
    end
    return item.price, item.days
end

function Decisions.Assess(id, price, units, nextPrice, listed)
    local base, days = Decisions.Baseline(id)
    local danger
    if units and units > 0 and units < THIN and nextPrice and price and nextPrice >= price * BAIT then
        danger = "Possible bait - steep jump after " .. units
    elseif base and price and price >= base * SPIKE then
        danger = "Price spike"
    elseif listed and listed > 0 and listed < THIN then
        danger = "Thin market"
    end
    local verdict, tone = "Limited history", nil
    if not price or price <= 0 then
        verdict = "No current price"
    elseif base and base > 0 then
        local delta = math.floor((price - base) * PERCENT / base + 0.5)
        if delta <= GREAT then verdict, tone = "Great Deal", "good"
        elseif delta <= GOOD then verdict, tone = "Good Price", "good"
        elseif delta >= OVER then verdict, tone = "Overpriced", "high"
        elseif delta >= HIGH then verdict, tone = "Expensive", "high"
        else verdict = "Typical Price" end
        verdict = ("%s  %+d%%"):format(verdict, delta)
    end
    return danger or verdict, base, danger, days, tone
end

function Decisions.Book(id, rows, count)
    local first, units, second, listed = nil, nil, nil, 0
    for i = 1, count do
        local row = rows[i]
        local n = row.quantity - (row.own or 0)
        if n > 0 then
            listed = listed + n
            if not first then first, units = row.price, n
            elseif not second then second = row.price end
        end
    end
    local verdict, base, danger = Decisions.Assess(id, first, units, second, listed)
    return verdict, base, danger, first, units, second, listed
end

function Decisions.Live(id)
    local first, units, second, total = nil, nil, nil, 0
    for i = 1, math.min(C_AuctionHouse.GetNumCommoditySearchResults(id), C.MAX_ROWS) do
        local row = C_AuctionHouse.GetCommoditySearchResultInfo(id, i)
        local n = row and row.quantity - (row.numOwnerItems or 0) or 0
        if n > 0 then
            total = total + n
            if not first then first, units = row.unitPrice, n
            elseif not second then second = row.unitPrice end
            if second and total >= THIN then break end
        end
    end
    return first, units, second, total
end

function Decisions.Plan(id, need)
    if not need or need < 1 or need ~= math.floor(need) then return end
    local cost, filled, tiers, ceiling = 0, 0, 0, nil
    for i = 1, math.min(C_AuctionHouse.GetNumCommoditySearchResults(id), C.MAX_ROWS) do
        local row = C_AuctionHouse.GetCommoditySearchResultInfo(id, i)
        if not row or not row.unitPrice or row.unitPrice <= 0 then return end
        local n = math.min(need - filled, row.quantity - (row.numOwnerItems or 0))
        if n > 0 then
            if ceiling and row.unitPrice < ceiling then return end
            if ceiling ~= row.unitPrice then tiers = tiers + 1 end
            ceiling = row.unitPrice
            filled, cost = filled + n, cost + n * ceiling
            if filled == need then break end
        end
    end
    if filled > 0 then return cost, filled, ceiling, tiers end
end

function Decisions.Bulk(base, price, units)
    if not (base and price and price > 0 and units and units > 0) then return end
    if price * PERCENT > base * (PERCENT + GOOD) then return end
    return units * price, units * (base - price)
end

function Decisions.Target(base, discount)
    return math.floor(base * (PERCENT - discount) / PERCENT)
end

local function Rate(id)
    local maps = {}
    for _, run in ipairs(Market.Runs.List()) do
        if run.map and run.last - run.start >= C.RUN_MIN then
            local zone = maps[run.map] or { count = 0, hours = 0 }
            maps[run.map] = zone
            zone.count = zone.count + (run.items[id] or 0)
            zone.hours = zone.hours + Market.Runs.Hours(run)
        end
    end
    local best, map = 0, nil
    for key, zone in pairs(maps) do
        local rate = zone.count / zone.hours
        if rate > best then best, map = rate, key end
    end
    return best, map
end

function Decisions.Compare(id, qty, cost)
    local best, value = cost and "Buy" or nil, cost
    local recipe = Market.Crafts.Made(id)
    local craft, farm
    if recipe and recipe.cost then
        local batches = math.ceil(qty / recipe.made)
        local amount = recipe.cost * batches
        craft = ("%s x%d   %s"):format(recipe.who or "You", batches, Coins(amount))
        if not value or amount < value then best, value = "Craft", amount end
    end
    local rate, map = Rate(id)
    local settings = Market.HouseData("marketTimeValue")
    local hourly = settings and settings.gold
    if map then
        local info = C_Map.GetMapInfo(map)
        local hours = qty / rate
        farm = ("~%d min in %s"):format(math.ceil(hours * MINUTES), info and info.name or tostring(map))
        if hourly then
            local amount = math.ceil(hours * hourly * GOLD)
            farm = farm .. "   Time worth " .. Coins(amount)
            if not value or amount < value then best = "Farm" end
        end
    end
    return best, craft, farm, hourly
end

function Decisions.Label(id, price, units, second, total)
    local verdict, base = Decisions.Assess(id, price, units, second, total)
    if not price then return "Waiting for live prices" end
    local suffix = base and "   Median " .. Coins(base) or ""
    return verdict .. suffix .. "   >"
end

function Decisions.SetRate(redraw)
    local settings = Market.HouseData("marketTimeValue")
    ns.PromptText("Gold per hour (0 excludes farming from cost comparison)", tostring(settings and settings.gold or 0), 8, function(text)
        local gold = tonumber(text)
        if gold and gold >= 0 and gold < 1000000 then
            Market.HouseData("marketTimeValue", true).gold = gold > 0 and gold or nil
            if redraw then redraw() end
        end
    end)
end

function Decisions.Menu(owner, id, qty, cost, warning, toggle)
    local verdict, base, _, days = Decisions.Assess(id, cost and cost / qty)
    local best, craft, farm, hourly = Decisions.Compare(id, qty, cost)
    ns.ContextMenu(owner, function(_, root)
        root:CreateTitle((ns.Shared.Items.Name(id) or tostring(id)) .. " x" .. qty)
        root:CreateTitle(warning or verdict)
        if base then root:CreateTitle(("Median per unit (%d/%d days)   %s"):format(days, DAYS, Coins(base))) end
        root:CreateTitle("Buy   " .. (cost and Coins(cost) or "Waiting for listings"))
        if craft then root:CreateTitle("Craft   " .. craft) end
        if farm then root:CreateTitle("Farm   " .. farm) end
        if best and (craft or (farm and hourly)) then root:CreateTitle("Lowest estimated cost   " .. best) end
        if farm then root:CreateButton("Value my time in gold per hour", function() Decisions.SetRate() end) end
    end, toggle)
end
