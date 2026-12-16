-- Bank.lua: what your bank held when you last had it open, read from the inventory store, and what it would fetch (Market.Bank).
local ns = _G.NaowhForever

local Market = ns.Market
local S = Market.Settings
local Worth = Market.Worth
local Inventory = ns.Shared.Inventory

local READER = "bagWorth"
local PLACE = "bank"
local WANT = { bank = true }

local items, bound = {}, {}
local visits, built = 0, -1

local Bank = {}
Market.Bank = Bank

local function On()
    return Market.PanelsOn() and S.Get("bagWorth") and S.Get("bagWorthBank")
end

local function Seen()
    local rec = Inventory.Mine()
    if not (rec and rec.at[PLACE]) then return end
    if built ~= visits then
        built = visits
        wipe(items)
        wipe(bound)
        local held, kept, none = rec.counts[PLACE] or {}, rec.bound[PLACE] or {}, rec.novalue[PLACE] or {}
        for id, count in pairs(held) do
            if not none[id] then
                local tied = kept[id] or 0
                if count > tied then items[id] = count - tied end
                if tied > 0 then bound[id] = tied end
            end
        end
    end
    return rec
end

local function OnStore(place)
    if place ~= PLACE then return end
    visits = visits + 1
    if Bank.onChange and On() then Bank.onChange() end
end

function Bank.Worth()
    if not On() then return end
    local rec = Seen()
    if not rec then return end
    local total = 0
    for id, count in pairs(items) do total = total + Worth.Each(id) * count end
    for id, count in pairs(bound) do total = total + Worth.Each(id, true) * count end
    return total, rec.at[PLACE]
end

function Bank.Items()
    if not On() or not Seen() then return end
    return items, bound, visits
end

local function Apply()
    Inventory.Want(READER, On() and WANT or nil)
end

Inventory.OnChange(OnStore)
S.OnChange(function(key)
    if key == "enabled" or key == "bagWorth" or key == "bagWorthBank" then Apply() end
end)
ns.OnApply(Apply)
