-- History.lua: each item's median price per day and how many were listed, from your fast scans and the release's prices, a rolling history per realm and faction, and the Uncommon or better items whose price moved most between the last two days (Market.History).
local ns = _G.NaowhForever

local GetItemQualityByID = C_Item.GetItemQualityByID

local Market = ns.Market
local C = Market.C

local STORE = "marketHistory"
local PERCENT = 100
local ENTRY = "%d:%.0f"
local COUNTED = "%d:%.0f:%d"
local SEP = ","
local NO_COUNTS = {}

local movers = { dropped = {}, rose = {}, price = {}, change = {} }
local moversOf, moversAt, sorting
local cold = {}
local averageOf, averageAt, averageItem, averageDays, average, averaged

local History = { retention = 90 }
Market.History = History

local function Day(when)
    return math.floor(when / C.SECONDS_PER_DAY)
end

local function House(create)
    local house = Market.HouseData(STORE, create)
    if house and not house.days then house.days = {} end
    if house and not house.listed then house.listed = {} end
    return house
end

local function Pack(day, listed)
    local parts = {}
    for id, price in pairs(day) do
        local count = listed and listed[id]
        parts[#parts + 1] = count and COUNTED:format(id, price, count) or ENTRY:format(id, price)
    end
    return SEP .. table.concat(parts, SEP) .. SEP
end

local function Price(house, d, itemID)
    local day = house.days[d]
    if type(day) == "table" then
        local listed = house.listed[d]
        return day[itemID], listed and listed[itemID]
    end
    if not day then return end
    local price, listed = day:match(SEP .. itemID .. ":(%d+):?(%d*)")
    return tonumber(price), tonumber(listed)
end

local function Today(house, at)
    house.at = at
    local today = Day(at)
    local days = Market.Tools and Market.Tools() and History.retention or C.HISTORY_DAYS
    for d, day in pairs(house.days) do
        if d <= today - days then
            if house.ranges then house.ranges[d] = nil end
            house.days[d], house.listed[d] = nil, nil
        elseif d < today and type(day) == "table" then
            house.days[d], house.listed[d] = Pack(day, house.listed[d]), nil
        end
    end
    local day, listed = house.days[today] or {}, house.listed[today] or {}
    house.days[today], house.listed[today] = day, listed
    return day, listed
end

function History.Record()
    local list = ns.AuctionMedianList
    if not list then return false end
    local prices, at = list()
    if not (prices and at) then return false end
    local house = House(true)
    local last = house.recorded or house.at
    if last and last >= at or house.at and Day(at) < Day(house.at) then return false end
    if Market.Decisions then Market.Decisions.Reset() end
    house.recorded = at
    local day, listed = Today(house, math.max(at, house.at or 0))
    local Listed = ns.AuctionListed
    local ranges
    if Market.Tools and Market.Tools() then
        house.ranges = house.ranges or {}
        local d = Day(house.at)
        ranges = house.ranges[d] or {}
        house.ranges[d] = ranges
    end
    for id, price in pairs(prices) do
        if ranges and day[id] and day[id] ~= price then
            local span = ranges[id] or { day[id], day[id] }
            span[1], span[2] = math.min(span[1], price), math.max(span[2], price)
            ranges[id] = span
        end
        day[id] = price
        listed[id] = Listed and Listed(id) or listed[id]
    end
    return true
end

local function Latest(house, itemID)
    local today = Day(house.at)
    return (Price(house, today, itemID)), today
end

function History.Change(itemID, days)
    local house = House()
    if not (house and house.at) then return end
    local now, today = Latest(house, itemID)
    if not now then return end
    for back = days, 1, -1 do
        local past = Price(house, today - back, itemID)
        if past and past > 0 then return (now - past) / past * PERCENT, back end
    end
end

function History.Average(itemID, days)
    local house = House()
    if not (house and house.at) then return end
    if averageOf ~= house or averageAt ~= house.at or averageItem ~= itemID or averageDays ~= days then
        local today, sum, found = Day(house.at), 0, 0
        for back = 0, days - 1 do
            local price = Price(house, today - back, itemID)
            if price then sum, found = sum + price, found + 1 end
        end
        averageOf, averageAt, averageItem, averageDays = house, house.at, itemID, days
        average, averaged = found > 0 and math.floor(sum / found + 0.5) or nil, found
    end
    if averaged >= C.AVERAGE_MIN_DAYS then return average, averaged end
end

function History.Range(itemID, day)
    local house = House()
    local ranges = house and house.ranges and house.ranges[day]
    return ranges and ranges[itemID]
end

function History.Series(itemID, out, listed, days)
    days = days or C.HISTORY_DAYS
    wipe(out)
    if listed then wipe(listed) end
    local house = House()
    if not (house and house.at) then return out, 0 end
    local today, found = Day(house.at), 0
    for i = 1, days do
        local price, count = Price(house, today - days + i, itemID)
        out[i] = price or false
        if listed then listed[i] = count or false end
        if price then found = found + 1 end
    end
    return out, found, today
end

local function Unpack(house, d)
    local day = house.days[d]
    if type(day) == "table" then return day, house.listed[d] or NO_COUNTS end
    local prices, listed = {}, {}
    for id, price, count in day:gmatch("(%d+):(%d+):?(%d*)") do
        id = tonumber(id)
        prices[id], listed[id] = tonumber(price), tonumber(count)
    end
    return prices, listed
end

local opportunities, scanTime, scanHouse
local TOP_DEALS = 12

function History.Opportunities()
    local house = House()
    local list = ns.AuctionPriceList
    if not list then return {} end
    if not (house and house.at) then return {} end
    local prices, at = list()
    if not (prices and at) then return {} end
    if opportunities and scanTime == at and scanHouse == house and opportunities.recorded == house.at then
        return opportunities, at
    end
    local days, today = {}, Day(house.at)
    for d = today - C.HISTORY_DAYS + 1, today do
        if house.days[d] then days[#days + 1] = Unpack(house, d) end
    end
    local results, sample = { recorded = house.at }, {}
    for id, price in pairs(prices) do
        local listed = ns.AuctionListed and ns.AuctionListed(id)
        if price > 0 and (not listed or listed >= C.MOVERS_MIN_LISTED) then
            wipe(sample)
            for _, day in ipairs(days) do
                local value = day[id]
                if value and value > 0 then sample[#sample + 1] = value end
            end
            if #sample >= C.AVERAGE_MIN_DAYS then
                table.sort(sample)
                local mid = math.floor((#sample + 1) / 2)
                local base = math.floor((sample[mid] + sample[#sample - mid + 1]) / 2)
                if price <= Market.Decisions.Target(base, 10) then
                    results[#results + 1] = { id = id, price = price, ratio = price / base }
                end
            end
        end
    end
    table.sort(results, function(a, b)
        if a.ratio == b.ratio then return a.id < b.id end
        return a.ratio < b.ratio
    end)
    for i = #results, TOP_DEALS + 1, -1 do results[i] = nil end
    opportunities, scanTime, scanHouse = results, at, house
    return results, at
end

function History.Averages(days)
    local house = House()
    local sums, counts = {}, {}
    if not (house and house.at) then return sums end
    local today = Day(house.at)
    for d = today - days + 1, today do
        if house.days[d] then
            for id, price in pairs((Unpack(house, d))) do
                sums[id], counts[id] = (sums[id] or 0) + price, (counts[id] or 0) + 1
            end
        end
    end
    for id, sum in pairs(sums) do
        sums[id] = counts[id] >= C.AVERAGE_MIN_DAYS and sum / counts[id] or nil
    end
    return sums
end

local function DayBefore(house, today)
    for back = 1, C.HISTORY_DAYS - 1 do
        if house.days[today - back] then return today - back end
    end
end

local function Thick(count)
    return not count or count >= C.MOVERS_MIN_LISTED
end

local function ByChange(a, b)
    if sorting[a] ~= sorting[b] then return sorting[a] < sorting[b] end
    return a < b
end

local function Keep(list, id, price, change)
    local quality = GetItemQualityByID(id)
    if not quality then
        cold[#cold + 1] = id
    elseif quality < Enum.ItemQuality.Uncommon then
        return
    end
    list[#list + 1] = id
    movers.price[id], movers.change[id] = price, change
end

local function FindMovers(house, today, before)
    local now, nowListed = Unpack(house, today)
    local past, pastListed = Unpack(house, before)
    local ids, changes = {}, {}
    for id, price in pairs(now) do
        local was = past[id]
        if was and was ~= price and math.min(was, price) >= C.MOVERS_MIN_PRICE and Thick(nowListed[id])
            and Thick(pastListed[id]) then
            ids[#ids + 1] = id
            changes[id] = (price - was) / was * PERCENT
        end
    end
    sorting = changes
    table.sort(ids, ByChange)
    sorting = nil
    for i = 1, #ids do
        local id = ids[i]
        if changes[id] > 0 or #movers.dropped >= C.MOVERS_TOP then break end
        Keep(movers.dropped, id, now[id], changes[id])
    end
    for i = #ids, 1, -1 do
        local id = ids[i]
        if changes[id] < 0 or #movers.rose >= C.MOVERS_TOP then break end
        Keep(movers.rose, id, now[id], changes[id])
    end
end

local function Warmed()
    for i = 1, #cold do
        local quality = GetItemQualityByID(cold[i])
        if quality and quality < Enum.ItemQuality.Uncommon then return true end
    end
    return false
end

function History.Movers()
    local house = House()
    if not (house and house.at) then return end
    local today = Day(house.at)
    local before = DayBefore(house, today)
    if not before then return end
    if moversOf ~= house or moversAt ~= house.at or Warmed() then
        moversOf, moversAt = house, house.at
        wipe(cold)
        wipe(movers.dropped)
        wipe(movers.rose)
        wipe(movers.price)
        wipe(movers.change)
        FindMovers(house, today, before)
    end
    return movers
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
    if Market.On() then History.Record() end
end)
