-- Insights.lua: compare selling outcomes with personal history and known recipes.
local ns = _G.NaowhForever
local Market = ns.Market
local Crafts, Sell, Resale = Market.Crafts, Market.Sell, Market.Resale
local Coins = ns.Shared.Parts.Coins
local MIN_SAMPLE, SLOW, PERCENT, PAGE_SIZE = 5, 0.5, 100, 40
local Insights = {}
Market.Insights = Insights
local report, margin, proven
local page, rows, visible = 1, {}, {}

local function Money(value)
    if not value then return "?" end
    return (value < 0 and "-" or "") .. Coins(math.abs(value))
end

local function Record(id)
    if Market.Ledger.On() then return Resale.Of(id) end
end

local function Rate(record)
    if record and record.sold + record.cancelled + record.expired >= MIN_SAMPLE then return Resale.Rate(record) end
end

function Insights.Quantity(count, record)
    local rate = Rate(record)
    if rate and rate < SLOW then return math.max(1, math.floor(count * rate)) end
    return count
end

function Insights.Timing(entry)
    if not entry.commodity or Market.Listings.state ~= "listed" then return "Advice" end
    local price, why, _, skipped = Sell.Suggest(entry)
    if not price or price <= 0 or why == "held" or why == "unpriced" or why == "stale" then return "Advice" end
    local base = Market.Decisions.Baseline(entry.itemID)
    local other = Market.Listings.Cheapest()
    if not base or not other then return "Advice" end
    if entry.vendor >= Market.AfterCut(price) then return "Hold", "Vendor pays as much as the suggested net price." end
    if skipped and skipped > 0 then return "Review", "The suggestion skips unusually low listings." end
    local delta = (price / base - 1) * PERCENT
    local detail = ("Suggested price %+.1f%% vs 14-day median %s"):format(delta, Coins(base))
    if price <= Market.Decisions.Target(base, 10) then return "Hold", detail end
    if price >= base then return "Sell now", detail end
    return "Review", detail
end

function Insights.Advice(button, redraw)
    local entry = Sell.Focus()
    if not entry then return end
    local id, key = entry.itemID, entry.key
    local record = Record(id)
    local rate = Rate(record)
    local paid = record and Resale.BuyPrice(record)
    local recipe = Crafts.Cost(id)
    local cost = recipe and recipe.cost and math.ceil(recipe.cost / recipe.made)
    local count, price = Sell.Quantity(entry), Sell.Price(entry)
    if not price or price <= 0 then return ns.Print("Wait for a price before reviewing advice.") end
    local net = Market.AfterCut(price * count)
    local amount = Insights.Quantity(count, record)
    local average = Market.History.Average(id, Market.C.HISTORY_DAYS)
    local suggested, _, _, ignored = Sell.Suggest(entry)
    local deposit = Market.Post.Deposit(entry, count, Sell.Duration())
    local function Same()
        local current = Sell.Focus()
        return current and current.key == key
    end
    local timing, reason = Insights.Timing(entry)
    ns.ContextMenu(button, function(_, root)
        if reason then root:CreateTitle(timing .. " - " .. reason) end
        root:CreateTitle("After cut   " .. Money(net) .. "    Deposit   " .. Money(deposit))
        root:CreateTitle("Suggested each   " .. Money(suggested) .. "    14 day average   " .. Money(average))
        if ignored and ignored > 0 then root:CreateTitle("Skipped unusually low stock   " .. ignored) end
        if entry.vendor * count >= net then root:CreateTitle("Vendor pays at least as much.") end
        if cost then root:CreateTitle("Craft cost each   " .. Money(cost) .. "    Profit   " .. Money(net - cost * count)) end
        if paid then root:CreateTitle("Paid each   " .. Money(paid) .. "    Resale gain   " .. Money(net - paid * count)) end
        if record then
            root:CreateTitle("Sold   " .. record.sold .. "    Average received   " .. Money(Resale.SellPrice(record)))
            root:CreateTitle("Expired   " .. record.expired .. "    Cancelled   " .. record.cancelled)
        end
        if rate then
            root:CreateTitle(("Your sell-through   %.0f%%"):format(rate * PERCENT))
        else
            root:CreateTitle("Need 5 resolved units in Ledger for quantity advice.")
        end
        if amount < count then
            root:CreateButton("Slow sales - try " .. amount, function()
                if Same() then Sell.SetQuantity(key, amount) redraw() end
            end)
        end
        root:CreateButton("Remember quantity " .. count, function()
            Market.HouseData("marketQuantities", true)[id] = count
        end)
        root:CreateButton("Use category default", function()
            Market.HouseData("marketQuantities", true)[id] = nil
            if Same() then Sell.SetQuantity(key, nil) redraw() end
        end)
    end, true)
end

local function Margin(row)
    return row.cost > 0 and row.profit / row.cost * PERCENT or 0
end

local function ByMargin(a, b)
    local x, y = Margin(a), Margin(b)
    if x == y then return a.output < b.output end
    return x > y
end

local function Add(id)
    local row = Crafts.Made(id)
    if not row then return end
    if Crafts.CanQueue(row) then return Crafts.Queue(row, 1) end
    local p = ns.Professions
    if not (p and p.On() and p.Settings.Get("shoppingList")) then return ns.Print("Enable the Professions Shopping List.") end
    p.Shopping.Add({ recipeID = row.recipe, need = row.need, name = ns.Shared.Items.Name(id) or tostring(id),
        icon = C_Item.GetItemIconByID(id) }, 1)
end

local function Draw(view)
    view:Clear()
    wipe(visible)
    Crafts.View(false, rows, "sell")
    for _, row in ipairs(rows) do
        local rate = Rate(Record(row.output))
        if row.profit and (not proven or rate and rate >= SLOW) then visible[#visible + 1] = row end
    end
    if margin then table.sort(visible, ByMargin) end
    local pages = math.max(1, math.ceil(#visible / PAGE_SIZE))
    page = math.min(page, pages)
    view:Add("metrics", "Sort", margin and "Return on cost" or "Net profit", "Personal sell-through",
        proven and "50% or more" or "Any", "Page", page .. " / " .. pages)
    view:Note("Per craft after the auction cut. Raw compares crafting with selling the materials. Bag counts exclude vendor parts.")
    if #visible == 0 then view:Note("No matching recipes. Check Professions, scan prices or clear the sales filter.") end
    for i = (page - 1) * PAGE_SIZE + 1, math.min(#visible, page * PAGE_SIZE) do
        local row = visible[i]
        local rate = Rate(Record(row.output))
        local meta = (row.who or "You") .. "   Bags " .. row.can .. "   Cost " .. Money(row.cost) .. "   Raw " .. Money(row.gain)
        if rate then meta = meta .. ("   Sold %.0f%%"):format(rate * PERCENT) end
        local result = Money(row.profit) .. (row.cost > 0 and ("   %.0f%%"):format(Margin(row)) or "")
        local line = view:Add("item", row.output, meta, result, nil, nil, Crafts.CanQueue(row) and "Queue" or "List",
            Add, "Add one craft and its missing materials")
        line.value:SetWidth(180)
    end
    view:Fit({})
end

function Insights.Open()
    if not report then
        report = ns.Shared.View.Report("marketProfits", "Crafting Profits", "Known recipes with auction sales as the best outlet",
            "The Market", Draw, {
                { "Refresh", function() Crafts.Read() report:Update() end },
                { "Profit / Return", function() margin = not margin page = 1 report:Update() end, 130 },
                { "Any / 50% sold", function() proven = not proven page = 1 report:Update() end, 140 },
                { "Previous", function() page = math.max(1, page - 1) report:Update() end },
                { "Next", function() page = page + 1 report:Update() end },
            }, nil, { width = 850, height = 540 })
    end
    Crafts.Read()
    report:Present()
end
