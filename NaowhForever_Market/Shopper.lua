-- Shopper.lua: buying a plan's shopping list at the auction house: each item's live listings, the next buy within a step of the cheapest, a second click when its price looks wrong, and the buy itself (Market.Shopper).
local ns = _G.NaowhForever

local GetTime, GetMoney = GetTime, GetMoney

local Market = ns.Market
local C = Market.C
local S = Market.Settings
local Plan, Purchase = Market.Plan, Market.Purchase

local PERCENT = 100
local TRIES = 3
local ARM_DELAY = 1
local COMMODITY_SORTS = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
local ITEM_SORTS = { { sortOrder = Enum.AuctionHouseSortOrder.Buyout, reverseSort = false } }
local EVENTS = { "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY", "ITEM_KEY_ITEM_INFO_RECEIVED", "AUCTION_HOUSE_CLOSED", "PLAYER_MONEY" }

local offers, queue, listeners, list = {}, {}, {}, {}
local events, asking, armed, buying, quoted
local gen = 0

local Shopper = {}
Market.Shopper = Shopper

local function Changed()
    for _, fn in ipairs(listeners) do fn() end
end

function Shopper.OnChange(fn)
    listeners[#listeners + 1] = fn
end

local function Price(item)
    return ns.AuctionPrice and ns.AuctionPrice(item)
end

local function Ceiling(base)
    return base * (1 + S.Get("shopperStep") / PERCENT)
end

local function Kind(offer)
    if offer.commodity == nil then
        local info = C_AuctionHouse.GetItemKeyInfo(offer.key)
        if info then offer.commodity = info.isCommodity end
    end
    return offer.commodity
end

local function ByPrice(a, b)
    return a.price < b.price
end

local function Store(offer, lots)
    offer.lots, offer.state, offer.at = lots, nil, GetTime()
    offer.warning = nil
    Changed()
end

local Pump

local function Queue(offer)
    offer.state = "queued"
    queue[#queue + 1] = offer.item
end

local function Retry(offer)
    offer.tries = offer.tries + 1
    if offer.tries < TRIES then return Queue(offer) end
    offers[offer.item] = nil
end

local function TimedOut(searchGen)
    if searchGen ~= gen or not asking then return end
    local offer = asking
    asking = nil
    Retry(offer)
    Pump()
end

function Pump()
    while not asking and queue[1] and C_AuctionHouse.IsThrottledMessageSystemReady() do
        local offer = offers[table.remove(queue, 1)]
        if offer and offer.state == "queued" then
            local commodity = Kind(offer)
            if commodity == nil then
                offer.state = "waiting"
            else
                offer.state = "searching"
                asking = offer
                gen = gen + 1
                local searchGen = gen
                C_AuctionHouse.SendSearchQuery(offer.key, commodity and COMMODITY_SORTS or ITEM_SORTS, true)
                C_Timer.After(C.SEARCH_TIMEOUT, function() TimedOut(searchGen) end)
            end
        end
    end
    Changed()
end

local function ReadCommodities(itemID)
    local lots = {}
    for i = 1, math.min(C_AuctionHouse.GetNumCommoditySearchResults(itemID), C.MAX_ROWS) do
        local result = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
        local others = result and result.quantity - (result.numOwnerItems or 0) or 0
        if others > 0 then lots[#lots + 1] = { price = result.unitPrice, quantity = others } end
    end
    return lots
end

local function ReadItems(itemKey)
    local lots = {}
    for i = 1, math.min(C_AuctionHouse.GetNumItemSearchResults(itemKey), C.MAX_ROWS) do
        local result = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
        if result and result.buyoutAmount and result.quantity > 0 and not result.containsOwnerItem then
            lots[#lots + 1] = { price = result.buyoutAmount / result.quantity, quantity = result.quantity,
                cost = result.buyoutAmount, auctionID = result.auctionID }
        end
    end
    table.sort(lots, ByPrice)
    return lots
end

local function Answered(offer)
    if asking ~= offer then return end
    asking = nil
    Pump()
end

local function OnEvent(_, event, arg)
    if event == "AUCTION_HOUSE_CLOSED" then return Shopper.Stop() end
    if event == "PLAYER_MONEY" then return Changed() end
    if event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        if queue[1] and not asking then Pump() end
        return
    end
    if event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
        local offer = offers[arg]
        if offer and offer.state == "waiting" then
            Queue(offer)
            Pump()
        end
        return
    end
    local item = event == "COMMODITY_SEARCH_RESULTS_UPDATED" and arg or arg.itemID
    local offer = offers[item]
    if not (offer and offer.state == "searching") then return end
    if offer.commodity then
        if event ~= "COMMODITY_SEARCH_RESULTS_UPDATED" then return end
        Store(offer, ReadCommodities(item))
    else
        if event ~= "ITEM_SEARCH_RESULTS_UPDATED" then return end
        Store(offer, ReadItems(arg))
    end
    Answered(offer)
end

local function Start()
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    for _, event in ipairs(EVENTS) do events:RegisterEvent(event) end
end

local function Want(item)
    local offer = offers[item]
    if not offer then
        offer = { item = item, key = C_AuctionHouse.MakeItemKey(item), tries = 0 }
        offers[item] = offer
    end
    if offer.state then return end
    offer.tries = 0
    Queue(offer)
end

local function Base(offer, need)
    for _, lot in ipairs(offer.lots) do
        if offer.commodity or lot.quantity <= need then return lot.price end
    end
end

local function Fill(offer, need, cap)
    local base = Base(offer, need)
    if not base then return 0, 0, 0, 0 end
    local ceiling = math.min(cap or math.huge, Ceiling(base))
    local count, cost, first = 0, 0, nil
    for _, lot in ipairs(offer.lots) do
        if count >= need or lot.price > ceiling then break end
        if offer.commodity then
            local take = math.min(need - count, lot.quantity)
            count, cost = count + take, cost + take * lot.price
        elseif lot.quantity <= need - count then
            first = first or lot
            count, cost = count + lot.quantity, cost + lot.cost
        end
    end
    if offer.commodity then return count, cost, count, cost end
    if first then return first.quantity, first.cost, count, cost, first end
    return 0, 0, 0, 0
end

-- "unknown", "checking", "unsure", "none", "stacks" (only in stacks bigger than the need) or "ready"; then the next buy's count and cost, the whole need's, how many are
-- listed at any price, and the auction the next buy takes when it is not a commodity.
function Shopper.State(item, need, cap)
    local offer = offers[item]
    if not offer then return "unknown" end
    if offer.state then return "checking" end
    if offer.unsure then return "unsure" end
    local listed = 0
    for _, lot in ipairs(offer.lots) do listed = listed + lot.quantity end
    if listed == 0 then return "none", 0, 0, 0, 0, 0 end
    local count, cost, all, total, lot = Fill(offer, need, cap)
    if count == 0 then return "stacks", 0, 0, 0, 0, listed end
    return "ready", count, cost, all, total, listed, lot
end

function Shopper.Risk(item, need)
    local offer = offers[item]
    local base = offer and offer.lots and Base(offer, need)
    if not base then return end
    offer.seen = offer.seen or base
    local limit, usual = S.Get("shopperLimit"), Price(item)
    if limit > 0 and usual and not offer.accepted and base > usual * (1 + limit / PERCENT) then
        return "usual", usual
    end
    if offer.missed and base > offer.seen then return "missed", offer.seen end
    if offer.seen and base > Ceiling(offer.seen) then return "raised", offer.seen end
end

function Shopper.Armed(item)
    return armed ~= nil and armed.item == item
end

function Shopper.Ready()
    return armed ~= nil and GetTime() - armed.at >= ARM_DELAY
end

local function Listed(plan, item)
    if not plan.buy[item] then return true end
    local left = Plan.Left(plan, item)
    if left == 0 then return true end
    local state = Shopper.State(item, left)
    return state == "ready" or state == "unsure" or state == "unknown"
end

function Shopper.Held(plan, item)
    if plan.kind ~= "writs" then return 0 end
    local held = 0
    for _, order in ipairs(plan.orders) do
        if order.id == item and not Listed(plan, order.goods) then
            held = held + (order.buyID or 1)
        elseif order.goods == item and not Listed(plan, order.id) then
            held = held + (order.buyGoods or order.count)
        end
    end
    return held
end

-- "quoted", "busy", "check" (with how many are unchecked), "buy" (with the item, count, cost and auction),
-- "checking", "poor", "done" (what is left is not listed or waits for its pair) or "empty".
function Shopper.Step(plan)
    if quoted then return "quoted", quoted.item, quoted.count, quoted.total end
    if buying or Purchase.Busy() then return "busy" end
    Plan.ToBuy(plan, list)
    local unknown, checking, poor = 0, false, false
    local money = GetMoney()
    local pick, count, cost, lot
    for _, item in ipairs(list) do
        local left = Plan.Left(plan, item)
        local need = left - Shopper.Held(plan, item)
        local state, n, price, _, _, _, auction = Shopper.State(item, need > 0 and need or left)
        if state == "unknown" then
            unknown = unknown + 1
        elseif state == "checking" then
            checking = true
        elseif state == "ready" and need > 0 then
            if price > money then
                poor = true
            elseif not pick then
                pick, count, cost, lot = item, n, price, auction
            end
        end
    end
    if unknown > 0 then return "check", unknown end
    if pick then return "buy", pick, count, cost, lot end
    if checking then return "checking" end
    if poor then return "poor" end
    return list[1] and "done" or "empty"
end

function Shopper.Totals(plan)
    Plan.ToBuy(plan, list)
    local cost, missing = 0, 0
    for _, item in ipairs(list) do
        local need = Plan.Left(plan, item) - Shopper.Held(plan, item)
        if need > 0 then
            local state, _, _, _, total = Shopper.State(item, need)
            if state == "ready" then cost = cost + total elseif state == "none" then missing = missing + 1 end
        end
    end
    return cost, missing
end

local FRESH_SECONDS = 15

function Shopper.Warning(item)
    local offer = offers[item]
    if not (offer and offer.commodity and offer.lots and Market.Decisions) then return end
    if offer.warning == nil then
        local _, _, warning = Market.Decisions.Book(item, offer.lots, #offer.lots)
        offer.warning = warning or false
    end
    return offer.warning or nil
end

function Shopper.CheckItems(items, changed, force)
    Start()
    for _, item in ipairs(items) do
        local offer = offers[item]
        if not offer or not offer.state and (force or changed == item or not offer.at or GetTime() - offer.at >= FRESH_SECONDS) then
            if offer then offer.lots, offer.unsure = nil, nil end
            Want(item)
        end
    end
    Pump()
end

function Shopper.Check(plan)
    Start()
    Plan.ToBuy(plan, list)
    for _, item in ipairs(list) do
        local offer = offers[item]
        if not (offer and (offer.lots or offer.state)) then Want(item) end
    end
    Pump()
end

function Shopper.Recheck(item)
    if quoted and quoted.item == item then
        quoted, buying = nil, nil
        Purchase.Drop()
    end
    if buying and buying.item == item then return end
    Start()
    local offer = offers[item]
    if offer then offer.lots, offer.unsure = nil, nil end
    Want(item)
    Pump()
end

local function Take(offer, bought)
    local lots = offer.lots
    if not lots then return end
    if bought.lot then
        for i, lot in ipairs(lots) do
            if lot == bought.lot then return table.remove(lots, i) end
        end
        return
    end
    local left = bought.count
    while left > 0 and lots[1] do
        local take = math.min(left, lots[1].quantity)
        lots[1].quantity, left = lots[1].quantity - take, left - take
        if lots[1].quantity == 0 then table.remove(lots, 1) end
    end
end

local owner = {}

function owner.onQuote(itemID, count, total)
    if not (buying and buying.item == itemID) or total > GetMoney() then
        buying = nil
        Purchase.Drop()
        return Changed()
    end
    if total <= buying.cost then
        Purchase.Confirm()
        return
    end
    quoted = { item = itemID, count = count, total = total, cost = buying.cost }
    armed = { item = itemID, at = GetTime() }
    C_Timer.After(ARM_DELAY, Changed)
    Changed()
end

function owner.onDone(ok, _, sent)
    local bought = buying
    buying, quoted, armed = nil, nil, nil
    if not bought then return Changed() end
    local offer = offers[bought.item]
    if sent and offer then
        offer.unsure = true
        Changed()
    elseif ok and offer then
        Take(offer, bought)
        Changed()
    else
        if offer then offer.missed = true end
        Shopper.Recheck(bought.item)
    end
end

function Shopper.Quoted()
    return quoted
end

function Shopper.Buy(plan)
    local step, item, count, cost, lot = Shopper.Step(plan)
    if step == "check" then return Shopper.Check(plan) end
    if step == "quoted" then
        if not Shopper.Ready() then return end
        quoted, armed = nil, nil
        Purchase.Confirm()
        return Changed()
    end
    if step ~= "buy" then return end
    local offer = offers[item]
    local risk = Shopper.Risk(item, Plan.Left(plan, item))
    if risk then
        if not Shopper.Armed(item) then
            armed = { item = item, at = GetTime() }
            C_Timer.After(ARM_DELAY, Changed)
            return Changed()
        end
        if not Shopper.Ready() then return end
        offer.accepted = true
    end
    armed = nil
    offer.seen, offer.missed = Base(offer, Plan.Left(plan, item)), nil
    buying = { item = item, count = count, cost = cost, lot = lot }
    local started
    if offer.commodity then
        started = Purchase.Quote(item, count, math.ceil(cost / count), owner)
    else
        started = Purchase.Item(lot.auctionID, lot.cost, item, owner, lot.quantity)
    end
    if not started then buying = nil end
    Changed()
end

function Shopper.Stop()
    if quoted then Purchase.Drop() end
    if events then events:UnregisterAllEvents() end
    wipe(offers)
    wipe(queue)
    asking, armed, buying, quoted = nil, nil, nil, nil
    gen = gen + 1
    Changed()
end

Plan.OnChange(function()
    if not Plan.Current() and next(offers) then Shopper.Stop() end
end)
