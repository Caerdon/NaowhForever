-- Crafts.lua: what your characters' known recipes make, priced from your last scan at their best outlet, how many your bags can make, the same price for any recipe in the game, and what a craft cost to make each day of the price history (Market.Crafts).
local ns = _G.NaowhForever

local GetItemCount = C_Item.GetItemCount
local GetItemInfo = C_Item.GetItemInfo

local Market = ns.Market

local ROSTER = "marketCharacters"
local VENDOR_PRICE = 11
local ROUND = 0.5
local SELL, DISENCHANT, VENDOR = "sell", "disenchant", "vendor"
local TEXT_RECIPE = ns.L("Recipe %d")

local rows, spare, byOutput, byPart = {}, {}, {}, {}
local byPattern, byCraft
local quote = {}
local reagentDays = {}
local stale = true
local prices

local Crafts = { rows = rows }
Market.Crafts = Crafts

local function Shop()
    local P = ns.Professions
    return P and P.Shopping
end

local function Net(itemID)
    local scan = ns.AuctionPrice and ns.AuctionPrice(itemID)
    return scan and Market.AfterCut(scan)
end

local function Raw(itemID)
    return math.max(Net(itemID) or 0, select(VENDOR_PRICE, GetItemInfo(itemID)) or 0)
end

local function Disenchant(itemID)
    local P = ns.Professions
    local values = P and P.DisenchantValues
    if not (values and prices) then return end
    local _, _, quality, level, _, _, _, _, equip, _, _, classID = GetItemInfo(itemID)
    if not (quality and values.ItemTakes(itemID, classID, quality, equip)) then return end
    local gross = values.Expected(classID, quality, level, prices)
    return gross and values.AfterCut(gross)
end

local function Roster()
    local account = ns.AccountSettings()
    account[ROSTER] = account[ROSTER] or {}
    return account[ROSTER]
end

function Crafts.NoteMe()
    local guid = UnitGUID("player")
    if not guid then return end
    local name, surname = UnitFullName("player")
    local full = surname and surname ~= "" and name .. " " .. surname or name
    Roster()[guid] = { name = name, full = full, class = select(2, UnitClass("player")), house = Market.HouseKey() }
end

function Crafts.Outlet(sell, disenchant, vendor)
    local outlet, best
    if vendor and vendor > 0 then outlet, best = VENDOR, vendor end
    if sell and (not best or sell > best) then outlet, best = SELL, sell end
    if disenchant and (not best or disenchant > best) then outlet, best = DISENCHANT, disenchant end
    return outlet, best
end

local function AddRow(shop, guid, who, output, m)
    local sell, disenchant = Net(output), Disenchant(output)
    if not ((sell or disenchant) and type(m.need) == "table") then return end
    local outlet, each = Crafts.Outlet(sell, disenchant, select(VENDOR_PRICE, GetItemInfo(output)))
    local row = table.remove(spare) or {}
    row.guid, row.who, row.output, row.recipe, row.prof, row.need = guid, who, output, m.recipe, m.prof, m.need
    row.made = math.max(1, m.made or 1)
    row.outlet, row.sale = outlet, each * row.made
    local cost, raw, can, fromBags = 0, 0, math.huge, false
    for part, per in pairs(m.need) do
        local buy = shop.BuyPrice(part)
        cost = cost and buy and cost + buy * per or nil
        if shop.VendorPrice(part) then
            raw = raw + (buy or 0) * per
        else
            raw = raw + Raw(part) * per
            fromBags = true
            can = math.min(can, math.floor(GetItemCount(part) / per))
        end
    end
    row.cost, row.gain = cost, row.sale - raw
    row.profit = cost and row.sale - cost
    row.can = fromBags and can or 0
    rows[#rows + 1] = row
    if not byOutput[output] then byOutput[output] = row end
    if row.gain > 0 then
        for part in pairs(m.need) do
            local best = byPart[part]
            if not best or row.gain > best.gain then byPart[part] = row end
        end
    end
end

local function AddCharacter(shop, guid, who, makes, seen)
    for output, m in pairs(makes) do
        if not seen[output] then
            seen[output] = true
            AddRow(shop, guid, who, output, m)
        end
    end
end

function Crafts.Read()
    for i = #rows, 1, -1 do spare[#spare + 1] = table.remove(rows, i) end
    wipe(byOutput)
    wipe(byPart)
    stale = false
    prices = ns.AuctionPriceList and ns.AuctionPriceList()
    local shop = Shop()
    if not (shop and shop.MakesOf) then return false end
    local me, seen = UnitGUID("player"), {}
    AddCharacter(shop, me, nil, shop.Makes(), seen)
    local house = Market.HouseKey()
    for guid, alt in pairs(Roster()) do
        local makes = guid ~= me and alt.house == house and shop.MakesOf(guid)
        if makes then AddCharacter(shop, guid, alt.full or alt.name, makes, seen) end
    end
    return true
end

local function MoreFromBags(a, b)
    local x, y = math.max(0, a.gain) * a.can, math.max(0, b.gain) * b.can
    if x ~= y then return x > y end
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.output < b.output
end

local function MoreProfit(a, b)
    local x, y = a.profit or -math.huge, b.profit or -math.huge
    if x ~= y then return x > y end
    return a.output < b.output
end

function Crafts.View(fromBags, out, outlet)
    wipe(out)
    for _, row in ipairs(rows) do
        if (not fromBags or row.can > 0) and (not outlet or row.outlet == outlet) then out[#out + 1] = row end
    end
    table.sort(out, fromBags and MoreFromBags or MoreProfit)
    return out
end

local function MoreGain(a, b)
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.output < b.output
end

function Crafts.Total()
    local P = ns.Professions
    local shop = P and P.Shopping
    local order, left = {}, {}
    for _, row in ipairs(rows) do
        if row.can > 0 and row.gain > 0 then order[#order + 1] = row end
    end
    table.sort(order, MoreGain)
    local total, n = 0, 0
    for _, row in ipairs(order) do
        local make = math.huge
        for part, per in pairs(row.need) do
            if not shop.VendorPrice(part) then
                left[part] = left[part] or GetItemCount(part)
                make = math.min(make, math.floor(left[part] / per))
            end
        end
        if make > 0 then
            for part, per in pairs(row.need) do
                if left[part] then left[part] = left[part] - make * per end
            end
            total, n = total + row.gain * make, n + 1
        end
    end
    return total, n
end

local function Index(recipes, mats)
    byPattern, byCraft = {}, {}
    for prof, data in pairs(recipes) do
        for _, r in ipairs(data.recipes) do
            local need = mats[r.spell]
            if need then
                local e = { spell = r.spell, prof = prof, skill = data.skillSpell, output = r.item, made = need.made or 1,
                    need = need }
                if r.recipe then byPattern[r.recipe] = e end
                if r.item and not byCraft[r.item] then byCraft[r.item] = e end
            end
        end
    end
end

local function Quote(e)
    local shop = Shop()
    if not (e and shop) then return end
    local cost, need = 0, e.need
    for i = 1, #need, 2 do
        local buy = shop.BuyPrice(need[i])
        if not buy then
            cost = nil
            break
        end
        cost = cost + buy * need[i + 1]
    end
    local outlet, each
    if e.output then
        outlet, each = Crafts.Outlet(Net(e.output), Disenchant(e.output), select(VENDOR_PRICE, GetItemInfo(e.output)))
    end
    if not (cost or outlet) then return end
    quote.recipe, quote.prof, quote.skill, quote.output, quote.made = e.spell, e.prof, e.skill, e.output, e.made
    quote.cost = cost
    quote.outlet, quote.sale = outlet, outlet and each * e.made
    quote.profit = cost and quote.sale and quote.sale - cost
    return quote
end

local function Indexed()
    local recipes = ns.RecipeData
    local P = ns.Professions
    if not (recipes and P and P.RecipeReagents) then return false end
    if stale then Crafts.Read() end
    if not byPattern then Index(recipes, P.RecipeReagents) end
    return true
end

function Crafts.Teaches(itemID)
    if Indexed() then return Quote(byPattern[itemID]) end
end

function Crafts.Cost(itemID)
    if Indexed() then return Quote(byCraft[itemID]) end
end

local function Materials(itemID, spell)
    local P = ns.Professions
    local mats = spell and P and P.RecipeReagents
    local need = mats and mats[spell]
    if need then return need, need.made or 1 end
    local e = Indexed() and byCraft[itemID]
    if e then return e.need, e.made end
end

local function DayCost(each, vendor)
    if each and vendor then return math.min(each, vendor) end
    return each or vendor
end

function Crafts.CostSeries(itemID, out, spell, range)
    wipe(out)
    local shop = Shop()
    local need, made = Materials(itemID, spell)
    if not (shop and need and need[1]) then return out, 0 end
    local days = range or Market.C.HISTORY_DAYS
    for i = 1, days do out[i] = 0 end
    for k = 1, #need, 2 do
        local vendor = shop.VendorPrice(need[k])
        Market.History.Series(need[k], reagentDays, nil, days)
        for i = 1, days do
            local each = out[i] and DayCost(reagentDays[i], vendor)
            out[i] = each and out[i] + each * need[k + 1] or false
        end
    end
    local found = 0
    for i = 1, days do
        if out[i] then
            out[i] = math.floor(out[i] / made + ROUND)
            found = found + 1
        end
    end
    return out, found
end

function Crafts.Fresh()
    if stale then return Crafts.Read() end
    return Shop() ~= nil
end

function Crafts.Made(itemID)
    if stale then Crafts.Read() end
    return byOutput[itemID]
end

function Crafts.Into(itemID)
    if stale then Crafts.Read() end
    return byPart[itemID]
end

function Crafts.CanQueue(row)
    local P = ns.Professions
    return row.who == nil and P ~= nil and P.CraftQueue ~= nil and P.Settings.Get("craftQueue") == true
end

function Crafts.Queue(row, count)
    local P = ns.Professions
    if not (P and Crafts.CanQueue(row)) then return false end
    P.CraftQueue.AddWithShopping({ recipeID = row.recipe, name = C_Item.GetItemNameByID(row.output),
        icon = C_Item.GetItemIconByID(row.output), need = row.need, prof = row.prof }, count)
    return true
end

function Crafts.CanList(row)
    local P = ns.Professions
    return row.who ~= nil and P ~= nil and P.On() == true and P.Settings.Get("shoppingList") == true
        and P.Shopping.HasNeeds(row.recipe, row.need)
end

function Crafts.List(row)
    local P = ns.Professions
    if not (P and Crafts.CanList(row)) then return false end
    return P.Shopping.Add({ recipeID = row.recipe, need = row.need,
        name = C_Item.GetItemNameByID(row.output) or C_Spell.GetSpellName(row.recipe)
            or TEXT_RECIPE:format(row.recipe),
        icon = C_Item.GetItemIconByID(row.output) }, 1)
end

function Crafts.Changed()
    stale = true
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
    if Market.On() then Crafts.NoteMe() end
end)
