-- Purchase.lua: buying a listing from a click: an item at its buyout, a commodity at the price the game quotes, and the game's answer (ns.Market.Purchase).
local ns = _G.NaowhForever

local Market = ns.Market
local C = Market.C

local EVENTS = { "COMMODITY_PRICE_UPDATED", "COMMODITY_PRICE_UNAVAILABLE", "COMMODITY_PURCHASE_SUCCEEDED",
    "COMMODITY_PURCHASE_FAILED", "AUCTION_HOUSE_PURCHASE_COMPLETED", "AUCTION_HOUSE_SHOW_ERROR" }
local QUOTE_STATES = { quoting = true, quoted = true }

local buy = {}
local bought = {}
local events
local gen = 0

local Purchase = {}
Market.Purchase = Purchase

-- A quote still open is let go, as Blizzard's dialog does. A purchase that went through, or one confirmed and still
-- on its way, is not: cancelling it makes the server answer "Internal auction error".
local function End(keep)
    local cancel = buy.itemID and not keep
    if cancel and buy.state == "quoted" and C_AuctionHouse.GetQuoteDurationRemaining then
        cancel = C_AuctionHouse.GetQuoteDurationRemaining() > 0
    end
    buy.state = nil
    gen = gen + 1
    events:UnregisterAllEvents()
    if cancel then C_AuctionHouse.CancelCommoditiesPurchase() end
end

local function Done(ok, keep)
    if not buy.state then return end
    End(ok or keep)
    if ok then
        for _, fn in ipairs(bought) do fn(buy.itemID or buy.item, buy.quantity) end
    end
    local to = buy.owner or Purchase
    if to.onDone then to.onDone(ok, buy.quantity, keep) end
end

function Purchase.OnBought(fn)
    bought[#bought + 1] = fn
end

local function TimedOut(buyGen)
    if buyGen == gen then Done(false, buy.state == "buying") end
end

local function Begin(state)
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", Purchase.OnEvent)
    end
    for _, event in ipairs(EVENTS) do events:RegisterEvent(event) end
    buy.state = state
    gen = gen + 1
    local buyGen = gen
    C_Timer.After(C.BUY_TIMEOUT, function() TimedOut(buyGen) end)
end

function Purchase.OnEvent(_, event, a, b)
    local state = buy.state
    if event == "COMMODITY_PRICE_UPDATED" then
        if not QUOTE_STATES[state] then return end
        buy.state = "quoted"
        gen = gen + 1
        local to = buy.owner or Purchase
        if to.onQuote then to.onQuote(buy.itemID, buy.quantity, b) end
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        if state == "buying" and buy.itemID then Done(true) end
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
        if state == "buying" and a == buy.auctionID then Done(true) end
    elseif event == "AUCTION_HOUSE_SHOW_ERROR" then
        if state == "buying" then Done(false) end
    elseif buy.itemID then
        Done(false)
    end
end

function Purchase.Busy()
    return buy.state ~= nil
end

function Purchase.Quote(itemID, quantity, unitPrice, owner)
    if buy.state then return false end
    buy.itemID, buy.quantity, buy.auctionID, buy.item, buy.owner = itemID, quantity, nil, nil, owner
    Begin("quoting")
    C_AuctionHouse.StartCommoditiesPurchase(itemID, quantity, unitPrice)
    return true
end

function Purchase.Confirm(owner)
    if owner ~= buy.owner and (owner or buy.owner and buy.owner == Market.Cart) then return false end
    if buy.state ~= "quoted" then return false end
    Begin("buying")
    C_AuctionHouse.ConfirmCommoditiesPurchase(buy.itemID, buy.quantity)
    return true
end

function Purchase.Item(auctionID, price, item, owner, quantity)
    if buy.state then return false end
    buy.itemID, buy.quantity, buy.auctionID, buy.item, buy.owner = nil, quantity or 1, auctionID, item, owner
    Begin("buying")
    C_AuctionHouse.PlaceBid(auctionID, price)
    return true
end

function Purchase.Drop(owner, letExpire)
    if owner ~= buy.owner and (owner or buy.owner and buy.owner == Market.Cart) then return end
    if buy.state then End(letExpire and buy.state == "quoted") end
end
