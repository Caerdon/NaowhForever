-- SmartRestock.lua: compare supply targets with owned stock and the cost of buying or crafting the remainder.
local ns = _G.NaowhForever
local Market = ns.Market
local Inventory, Coins = ns.Shared.Inventory, ns.Shared.Parts.Coins
local Smart = { alts = true }
Market.SmartRestock = Smart

local PERCENT, VALUE_W = 100, 174
local PLACES = { "bags", "bank", "mail" }
local held = {}
local TRACK = { bags = true, bank = true }

local function Track()
    Inventory.Want("marketRestock", Market.PanelsOn() and Market.Tools() and TRACK or nil)
end

ns.OnApply(Track)
Market.Settings.OnChange(function(key)
    if key == "enabled" or key == "marketTools" then Track() end
end)

Inventory.OnChange(function()
    if Market.Restock.smart and Market.Cart then Market.Cart.Changed() end
end)

function Smart.Reset()
    wipe(held)
    Smart.compare = false
end

local function AltStock(id)
    local mine, total, names = Inventory.Mine(), 0, {}
    for _, rec in pairs(Inventory.Chars()) do
        if rec ~= mine and Inventory.SameRealm(rec) then
            local count = 0
            for _, place in ipairs(PLACES) do
                local bound = rec.bound and rec.bound[place]
                count = count + math.max(0, Inventory.Count(rec, place, id) - (bound and bound[id] or 0))
            end
            if count > 0 then
                total = total + count
                names[#names + 1] = (rec.name or "Alt") .. " x" .. count
            end
        end
    end
    table.sort(names)
    return { left = total, names = table.concat(names, ", ") }
end

local function Allocate(row, stock)
    local stored = row.collect and row.collect[1]
    local id = row.id or row.buy == 0 and (row.bagItem or stored and stored.id or row.ids and row.ids[1]) or nil
    row.item, row.alts, row.missing = id, 0, row.buy
    if row.buy == 0 or not id or row.warning or not Smart.alts then return end
    local pool = stock[id] or AltStock(id)
    stock[id] = pool
    row.alts = math.min(pool.left, row.buy)
    pool.left = pool.left - row.alts
    row.missing = row.buy - row.alts
    if row.alts > 0 then row.from = pool.names end
end

function Smart.Build(rows)
    local plan = { rows = rows, entries = {}, total = 0, packed = 0, covered = 0, review = 0, collect = 0 }
    local stock = {}
    for _, row in ipairs(rows) do
        Allocate(row, stock)
        plan.total = plan.total + row.need
        plan.packed = plan.packed + math.min(row.bags, row.need)
        plan.covered = plan.covered + row.need - row.missing
        if row.warning or not row.item then
            plan.review = plan.review + 1
        elseif row.missing > 0 and not held[row.item] then
            plan.entries[#plan.entries + 1] = { item = row.item, qty = row.missing, entry = row.entry }
        end
    end
    plan.collect = plan.covered - plan.packed
    return plan
end

function Smart.Estimate(plan)
    plan.cost, plan.savings, plan.unknown, plan.deferred = 0, 0, 0, 0
    for _, row in ipairs(plan.rows) do
        local id, need = row.item, row.missing
        if id and need > 0 and not row.warning then
            local price = ns.AuctionPrice and ns.AuctionPrice(id)
            row.cost = price and price > 0 and math.ceil(price * need) or nil
            row.alert, row.craft, row.maker, row.batches = nil, nil, nil, nil
            if row.cost then
                local verdict, _, warning, _, tone = Market.Decisions.Assess(id, price)
                if warning or tone == "high" then row.alert = verdict end
            end
            local recipe = Market.Crafts.Made(id)
            if recipe and recipe.cost and recipe.made > 0 then
                row.batches = math.ceil(need / recipe.made)
                row.craft, row.maker = math.ceil(recipe.cost * row.batches), recipe.who or "You"
            end
            if held[id] then
                plan.deferred = plan.deferred + need
            elseif row.cost then
                plan.cost = plan.cost + row.cost
                if row.craft and row.craft < row.cost then plan.savings = plan.savings + row.cost - row.craft end
            else
                plan.unknown = plan.unknown + 1
            end
        end
    end
end

local function Toggle(id)
    held[id] = not held[id] or nil
    Market.Cart.Changed()
end

local function Line(view, row)
    if not row.item then return view:Note("Check the item selection in Raid Ready.") end
    local meta = ("Target %d   Bags %d   Bank %d   Mail %d   Alts %d"):format(row.need, row.bags, row.bank, row.mail, row.alts)
    if row.transit > 0 then meta = meta .. "   Incoming " .. row.transit end
    local value, tag
    if row.warning then
        value = "Review"
    elseif row.missing == 0 then
        value = row.bags >= row.need and "Packed" or "Collect " .. (row.need - row.bags)
    else
        value = row.missing .. " needed   " .. (row.cost and Coins(row.cost) or "Unpriced")
        if held[row.item] then
            value, tag = "Set aside x" .. row.missing, "Buy instead"
        elseif row.craft then
            tag = "I'll craft"
        end
    end
    local item = view:Add("item", row.item, meta, value, nil, nil, tag, Toggle, "Toggle this item in the purchase list. Crafting is manual.")
    item.value:SetWidth(VALUE_W)
    if row.warning then view:Note(row.warning) end
    if row.from then view:Note("Collect " .. row.alts .. " from alts. Last seen on " .. row.from) end
    if row.alert then view:Note("Price warning - " .. row.alert .. " against recent scans.") end
    if row.craft and not row.warning then
        local gain = row.cost and row.cost - row.craft
        if Smart.compare or held[row.item] or gain and gain > 0 then
            local note = ("Craft with %s, %d batches for %s"):format(row.maker, row.batches, Coins(row.craft))
            if gain then
                note = note .. (gain > 0 and "   Craft to save " .. Coins(gain) or gain < 0 and "   Buy to save " .. Coins(-gain) or "   Same cost")
            end
            view:Note(note)
        end
    end
end

local function ToggleAlts()
    Smart.alts = not Smart.alts
    Market.Cart.Changed()
end

function Smart.Draw(view, plan)
    view:Clear()
    if not plan or plan.total == 0 then
        view:Section("Smart Restock")
        view:Note("Choose a profile, save your Shopping List as a profile, or set up supplies in Raid Ready.")
        view:Fit({})
        return
    end
    view:SectionLink("Smart Restock - " .. Market.Restock.Source(), Smart.alts and "Counting alts" or "Ignoring alts", ToggleAlts)
    local ready = math.floor(plan.packed * PERCENT / plan.total)
    view:Add("metrics", "Packed", ready .. "%", "Estimated purchases", Coins(plan.cost), "Potential crafting savings", Coins(plan.savings))
    view:Note(("%d/%d in bags. %d to collect or in transit. %d missing. %d set aside for crafting."):format(
        plan.packed, plan.total, plan.collect, plan.total - plan.covered, plan.deferred))
    if plan.unknown > 0 or plan.review > 0 then
        view:Note(("%d unpriced and %d flagged rows excluded from estimates. Flagged items stay out of the cart."):format(plan.unknown, plan.review))
    end
    view:Note("Estimates use scan prices. Verify saved bank, mail and alt counts. Restock Missing checks live prices before you buy.")
    if Smart.compare then view:Note("Crafting estimates use known recipes and whole batches. I'll craft leaves that supply out of the cart.") end
    view:Section("Still needed")
    for _, row in ipairs(plan.rows) do if row.missing > 0 or row.warning then Line(view, row) end end
    if plan.covered == plan.total and plan.review == 0 then view:Note("All targets are covered.") end
    if plan.covered > 0 then
        view:Section("Packed or available to collect")
        for _, row in ipairs(plan.rows) do if row.missing == 0 and not row.warning then Line(view, row) end end
    end
    view:Fit({})
end
