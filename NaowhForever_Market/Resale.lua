-- Resale.lua: each item's auction house record from the Ledger: what you paid and got for it on average, the profit on what you resold, and how much of what you put up sold (Market.Resale).
local ns = _G.NaowhForever

local GetItemInfoInstant = C_Item.GetItemInfoInstant

local Market = ns.Market
local Ledger = Market.Ledger

local listPool, indexPool, index, chars = {}, {}, {}, {}
local indexed

local Resale = {}
Market.Resale = Resale

local function ItemOf(item)
    if type(item) == "string" then return GetItemInfoInstant(item) or item end
    return item
end

local function Entry(out, list, pool, item)
    local entry = out[item]
    if entry then return entry end
    entry = pool[item] or {}
    pool[item] = entry
    entry.bought, entry.paid, entry.sold, entry.got = 0, 0, 0, 0
    entry.posted, entry.expired, entry.cancelled = 0, 0, 0
    out[item] = entry
    if list then list[#list + 1] = item end
    return entry
end

local function AddRow(entry, kind, qty, amount)
    if kind == "expired" then
        entry.expired = entry.expired + qty
    elseif kind == "cancelled" then
        entry.cancelled = entry.cancelled + qty
    elseif amount > 0 then
        entry.sold, entry.got = entry.sold + qty, entry.got + amount
    elseif amount < 0 then
        entry.bought, entry.paid = entry.bought + qty, entry.paid - amount
    end
end

local function Collect(from, out, list, pool)
    wipe(out)
    if list then wipe(list) end
    for _, char in ipairs(chars) do
        local data = char.data
        local at, kind, item, qty, amount = data.at, data.kind, data.item, data.qty, data.amount
        for i = #at, 1, -1 do
            if at[i] < from then break end
            local k = kind[i]
            if (k == "auction" or k == "expired" or k == "cancelled") and item[i] ~= 0 then
                AddRow(Entry(out, list, pool, ItemOf(item[i])), k, qty[i], amount[i])
            end
        end
        if data.posted then
            for posted, count in pairs(data.posted) do
                local entry = Entry(out, list, pool, posted)
                entry.posted = entry.posted + count
            end
        end
    end
    return out, list
end

function Resale.Items(picked, from, out, list)
    wipe(chars)
    for i, char in ipairs(picked) do chars[i] = char end
    return Collect(from, out, list, listPool)
end

function Resale.Days(itemID, first, last, out)
    wipe(out)
    Ledger.Characters(chars)
    for _, char in ipairs(chars) do
        local data = char.data
        for i = #data.at, 1, -1 do
            local day = math.floor(data.at[i] / Market.C.SECONDS_PER_DAY)
            if day < first then break end
            if day <= last and data.kind[i] == "auction" and ItemOf(data.item[i]) == itemID then
                local slot = day - first + 1
                local row = out[slot] or { bought = 0, sold = 0 }
                local key = data.amount[i] > 0 and "sold" or "bought"
                row[key] = row[key] + data.qty[i]
                out[slot] = row
            end
        end
    end
end

function Resale.Of(itemID)
    if indexed ~= Ledger.version then
        Ledger.Characters(chars)
        Collect(0, index, nil, indexPool)
        indexed = Ledger.version
    end
    return index[itemID]
end

function Resale.BuyPrice(entry)
    if entry.bought > 0 then return math.floor(entry.paid / entry.bought) end
end

function Resale.SellPrice(entry)
    if entry.sold > 0 then return math.floor(entry.got / entry.sold) end
end

function Resale.Profit(entry)
    if entry.bought > 0 and entry.sold > 0 then
        local n = math.min(entry.sold, entry.bought)
        return math.floor(n * entry.got / entry.sold) - math.floor(n * entry.paid / entry.bought)
    end
end

function Resale.Rate(entry)
    local ended = entry.sold + entry.expired + entry.cancelled
    if ended > 0 then return entry.sold / ended end
end
