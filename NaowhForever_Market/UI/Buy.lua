-- Buy.lua: the Buy page: your watch list with any item in your scans to add to it, your saved searches, the gear in your scans that beats yours, or what each Waylaid Crate and Craftsman's Writ costs to fill and per Favor or reputation with a plan to earn an amount, its shopping list bought from one button, and its runs, the Sniper's cheap listings as they are listed, and in the full window the auction house's own search beside them.
local ns = _G.NaowhForever

local T = ns.THEME
local Market = ns.Market
local St = Market.Style
local Parts = ns.Shared.Parts
local Items = ns.Shared.Items
local Finder, Watch, Upgrades, Columns, Orders = Market.Finder, Market.Watch, Market.Upgrades, Market.Columns, Market.Orders
local Plan, Route, Shopper, Sniper = Market.Plan, Market.Route, Market.Shopper, Market.Sniper

local HEAD_H, HEAD_ICON, NAME_SIZE, NAME_GAP, SUB_GAP, GAP = 40, 32, 15, 8, 3, 10
local BUTTON_W, BUTTON_H = 86, 24
local TEXT_LIST = ns.L("Watch List: %d, %d at or under your price")
local TEXT_EMPTY = ns.L("Nothing on your watch list. Search an item to watch it.")
local TEXT_SCAN_SUB = ns.L("Your last scan: %s each")
local TEXT_NO_SCAN_SUB = ns.L("Not in your scans yet")
local TEXT_UP_TO = ns.L("Up to This Price")
local TEXT_NO_UPGRADES = ns.L("No upgrades at or under your price in your scans.")
local TEXT_NO_WEIGHTS = ns.L("Turn on the BiS List to weigh gear for upgrades.")
local TEXT_GAIN = "%s  +%.1f%%  %s"
local TEXT_LEVEL = ns.L("Level %d")
local TEXT_SORT = ns.L("Sort By")
local TEXT_SORT_LEVEL = ns.L("Level")
local TEXT_SORT_GAIN = ns.L("Gain")
local TEXT_ORDERS_SEARCH = ns.L("Search by name")
local TEXT_FOUND = ns.L("%d found")
local TEXT_ORDERS_FOUND = ns.L("%d found; a click searches for the cheapest goods to fill one")
local TEXT_NO_ORDERS = ns.L("Turn on Quality of Life")
local TEXT_ORDER_NOTE = "%d/%d  %s"
local TEXT_ORDER_READY = ns.L("Ready")
local TEXT_ORDER_EACH = ns.L("%d Favor  %s each")
local TEXT_ORDER_EACH_REP = ns.L("%d rep  %s each")
local TEXT_GOAL = ns.L("Favor to Earn (you have %d)")
local TEXT_GOAL_REP = ns.L("Reputation to Earn")
local TEXT_ESTIMATE = ns.L("about %s")
local TEXT_SORT_COST = ns.L("Cost")
local TEXT_SORT_FAVOR = ns.L("Per Favor")
local TEXT_SORT_REP = ns.L("Per Rep")
local TEXT_PLAN = ns.L("Plan")
local TEXT_CLEAR_PLAN = ns.L("Clear Plan")
local TEXT_RUNS = ns.L("Runs")
local TEXT_ROUTE = ns.L("Route")
local TEXT_BACK = ns.L("Back")
local TEXT_PLAN_WRITS = ns.L("%d writs for %d rep; %s left to buy")
local TEXT_PLAN_CRATES = ns.L("%d crates for %d Favor; %s left to buy")
local TEXT_PLAN_HAND = ns.L("%d left to hand in; a click marks where on your map")
local TEXT_PLAN_POUCHES = ns.L("%s; Coin Pouches about %s")
local TEXT_NO_PLAN = ns.L("Nothing to plan: scan the auction house or set an amount to earn.")
local TEXT_LEFT_NOTE = "x%d  %s"
local TEXT_NO_RUNS = ns.L("No runs yet: make a plan and hand it in.")
local TEXT_RUN_REP = ns.L("Last run: %d rep in %d min, spent %s, Coin Pouches %s")
local TEXT_RUN_FAVOR = ns.L("Last run: %d Favor in %d min, spent %s")
local TEXT_RUN_ROW_REP = ns.L("%d rep  %s  pouch %s")
local TEXT_RUN_ROW_FAVOR = ns.L("%d Favor  %s")
local TEXT_UNPAID = "-"
local TEXT_PARTIAL = "%s+"
local TEXT_SOME_NOTE = "x%d/%d  %s"
local TEXT_CHECKING = ns.L("checking")
local TEXT_NONE_LISTED = ns.L("none listed")
local TEXT_STACKS = ns.L("only in bigger stacks")
local TEXT_UNSURE = ns.L("not confirmed: check your mail")
local TEXT_WAITS_WRIT = ns.L("waits for its writ")
local TEXT_WAITS_GOODS = ns.L("waits for its goods")
local TEXT_SHOP_CHECK = ns.L("Check Prices (%d)")
local TEXT_SHOP_BUY = ns.L("Buy %s x%d for %s")
local TEXT_SHOP_CONFIRM = ns.L("Confirm: %s x%d for %s")
local TEXT_SHOP_CHECKING = ns.L("Checking prices")
local TEXT_SHOP_BUYING = ns.L("Buying")
local TEXT_SHOP_POOR = ns.L("Not enough gold for the next buy")
local TEXT_SHOP_DONE = ns.L("Bought all that is listed at a good price")
local TEXT_SHOP_EMPTY = ns.L("Nothing left to buy")
local TEXT_SHOP_TOTAL = ns.L("%s for the rest at today's prices")
local TEXT_SHOP_MISSING = ns.L("%d not listed")
local TEXT_SHOP_SHORT = ns.L("%s short")
local TEXT_SHOP_USUAL = ns.L("Over its usual %s: click again to buy")
local TEXT_SHOP_RAISED = ns.L("Up from %s when you first saw it: click again to buy")
local TEXT_SHOP_MISSED = ns.L("Up from %s, the price you clicked: click again to buy")
local TEXT_SHOP_QUOTE = ns.L("The game asks %s, more than %s: click again to buy")
local NOTE_JOIN = "; "
local PRICE_CODE = { under = St.HAVE_CODE, near = St.WARN_CODE, over = St.RED_CODE }
local COLOR_END = "|r"
local MINUTE = 60
local PLAN_W, RUNS_W, MODES_W, ROUTE_W = 86, 64, 150, 64
local GOAL_W, GOAL_LETTERS = 70, 6
local SORT_EACH_W = 64
local MONEY_LABEL_H = 16
local SORT_W = 44
local SHOP_NOTE_H = 16
local WIDTH = St.DOCK_W - St.DOCK_PAD * 2
local VIEWS = {
    { key = "watch", label = "Watch List", tip = "Your watch list: the items you want, and when they are at or under your price." },
    { key = "searches", label = "Searches", tip = "Your saved searches, run in the auction house's own Buy tab." },
}
local UPGRADES_VIEW = { key = "upgrades", label = "Upgrades",
    tip = "Gear in your scans that beats what you wear, at or under your price." }
local ORDERS_VIEW = { key = "orders", label = "Orders",
    tip = "Waylaid Crates and Craftsman's Writs, best value first, from your scans." }
local SNIPER_VIEW = { key = "sniper", label = "Sniper",
    tip = "Listings well under their usual price, or under what a vendor pays, as they are listed." }
local KINDS = {
    { key = "crates", label = "Waylaid Crates" },
    { key = "writs", label = "Craftsman's Writs" },
}
local MODES = {
    { key = "cheapest", label = "Cheapest", tip = "The least gold for the amount." },
    { key = "fastest", label = "Fastest", tip = "Fewer zones to visit, without paying much more." },
}

local page, column, views, head, watch, finder, searches, upgrades, gear, sorter, orders, kinds, bags, orderSorter, sniper
local modes, planButton, runsButton, routeButton, showRuns, noPlan, shop
local card, inspecting
local view = "watch"
local kind = "crates"
local watched = {}
local planRows, runRows = {}, {}
local shownViews = {}
local notes = {}
local stale = true
local tabsShown

local Page = {}
Market.Pages.buy = Page

local function FromList(found)
    wipe(found)
    for _, id in ipairs(Watch.Items(watched)) do found[#found + 1] = id end
    if #found == 0 then
        if Market.Tools and Market.Tools() then return "Search for an item to watch its price." end
        return TEXT_EMPTY
    end
    return TEXT_LIST:format(#found, Watch.UnderCount())
end

local function DrawHead(itemID)
    head:SetShown(itemID ~= nil)
    Finder.PaintWatch(watch, itemID)
    if not itemID then return end
    head.icon.texture:SetTexture(C_Item.GetItemIconByID(itemID))
    local color = Items.QualityColor(itemID) or T.fg
    head.name:SetTextColor(color.r, color.g, color.b)
    head.name:SetText(Items.Name(itemID))
    local scan = Finder.Scan(itemID)
    head.sub:SetText(scan and TEXT_SCAN_SUB:format(Parts.Coins(scan)) or TEXT_NO_SCAN_SUB)
end

local function GainNote(i)
    local id = upgrades.found[i]
    local price = Upgrades.Price(id)
    return TEXT_GAIN:format(TEXT_LEVEL:format(Upgrades.levels[id] or 0), Upgrades.gains[id] or 0,
        price and Parts.Coins(price) or "")
end

local function UpgradeOrder()
    local key, up = Columns.Current(sorter)
    local order = key == "level" and Upgrades.ByLevel or Upgrades.Order
    if not up then return order end
    return function(a, b) return order(b, a) end
end

local function DrawUpgrades()
    if stale then
        stale = false
        upgrades.none = Upgrades.Find(Page.Stale) == "weights" and TEXT_NO_WEIGHTS or TEXT_NO_UPGRADES
    end
    if not upgrades.money:HasFocus() then upgrades.money:SetAmount(Market.Settings.Get("upgradesMax")) end
    upgrades.order = UpgradeOrder()
    Finder.Draw(upgrades)
end

local function GoalKey()
    return kind == "writs" and "goalWrits" or "goalCrates"
end

local function DrawGoal(found)
    local box = orders.goal
    box.label:SetText(kind == "writs" and TEXT_GOAL_REP or TEXT_GOAL:format(Orders.Favor()))
    local goal = Market.Settings.Get(GoalKey())
    if not box:HasFocus() then box:SetText(goal > 0 and tostring(goal) or "") end
    local best = goal > 0 and Orders.Best(found)
    box.estimate:SetText(best and TEXT_ESTIMATE:format(Parts.Coins(math.ceil(goal * best))) or "")
end

local function FromPlan(found, plan)
    local total, unpriced = Plan.ToBuy(plan, found)
    wipe(planRows)
    local buying, reward = #found, 0
    for _, order in ipairs(plan.orders) do
        found[#found + 1] = order.id
        planRows[#found] = order
        reward = reward + order.reward
    end
    local text = TEXT_PLAN_HAND:format(#plan.orders)
    if buying > 0 then
        text = (kind == "writs" and TEXT_PLAN_WRITS or TEXT_PLAN_CRATES):format(#plan.orders, reward,
            unpriced and TEXT_PARTIAL:format(Parts.Coins(total)) or Parts.Coins(total))
    end
    local pouches = Plan.Pouches(plan)
    if pouches then text = TEXT_PLAN_POUCHES:format(text, Parts.Coins(pouches)) end
    return text
end

local function FromRuns(found)
    wipe(found)
    wipe(runRows)
    local last
    for _, run in ipairs(Plan.Runs()) do
        if run.kind == kind then
            last = last or run
            for _, done in ipairs(run.done) do
                found[#found + 1] = done.id
                runRows[#found] = done
            end
        end
    end
    if not last then return TEXT_NO_RUNS end
    local minutes = math.floor((last.ended - last.began) / MINUTE + 0.5)
    if kind == "writs" then
        return TEXT_RUN_REP:format(last.reward, minutes, Parts.Coins(last.spent), Parts.Coins(last.pouch))
    end
    return TEXT_RUN_FAVOR:format(last.reward, minutes, Parts.Coins(last.spent))
end

local function PaintPlanBox(plan)
    modes:SetShown(kind == "writs" and not plan)
    routeButton:SetShown(plan ~= nil and not showRuns)
    Parts.PaintTabs(modes, Market.Settings.Get("planMode"))
    planButton:SetText(plan and TEXT_CLEAR_PLAN or TEXT_PLAN)
    runsButton:SetText(showRuns and TEXT_BACK or TEXT_RUNS)
end

local function FromOrders(found, text)
    local key, up = Columns.Current(orderSorter)
    local listed = Orders.Find(kind, found, orders.names, text, key, up)
    DrawGoal(found)
    local plan = Plan.Current(kind)
    PaintPlanBox(plan)
    if not listed then return TEXT_NO_ORDERS end
    if showRuns then return FromRuns(found) end
    if plan then return FromPlan(found, plan) end
    if noPlan then return TEXT_NO_PLAN end
    if #found == 0 then return TEXT_FOUND:format(0) end
    return TEXT_ORDERS_FOUND:format(#found)
end

local function Spot(order)
    local who = order.who
    if kind == "crates" then who = Plan.Collector() end
    return who and Market.ORDER_NPCS[who]
end

local function LiveNote(plan, item, left)
    local held = Shopper.Held(plan, item)
    local state, _, _, all, total = Shopper.State(item, held < left and left - held or left)
    if state == "checking" then return TEXT_LEFT_NOTE:format(left, TEXT_CHECKING) end
    if state == "unsure" then return TEXT_LEFT_NOTE:format(left, TEXT_UNSURE) end
    if state == "none" then return TEXT_LEFT_NOTE:format(left, TEXT_NONE_LISTED) end
    if state == "stacks" then return TEXT_LEFT_NOTE:format(left, TEXT_STACKS) end
    if state ~= "ready" then return end
    if held >= left then
        return TEXT_LEFT_NOTE:format(left, Market.WRIT_REP[item] and TEXT_WAITS_GOODS or TEXT_WAITS_WRIT)
    end
    local risk = Shopper.Risk(item, left)
    left = left - held
    local quote = Shopper.Quoted()
    if quote and quote.item ~= item then quote = nil end
    if quote then all, total = quote.count, quote.total end
    local coins = Parts.Coins(total)
    local code = total > GetMoney() and St.RED_CODE or (quote or risk) and St.WARN_CODE
    if code then coins = code .. coins .. COLOR_END end
    if all < left then return TEXT_SOME_NOTE:format(all, left, coins) end
    return TEXT_LEFT_NOTE:format(left, coins)
end

local function PlanNote(plan, i)
    local order = planRows[i]
    if order then
        local spot = Spot(order)
        return spot and spot[4] or ""
    end
    local item = orders.found[i]
    local live = LiveNote(plan, item, Plan.Left(plan, item))
    if live then return live end
    local now, against = Plan.Against(plan, item)
    local price = TEXT_NO_SCAN_SUB
    if now then price = against and PRICE_CODE[against] .. Parts.Coins(now) .. COLOR_END or Parts.Coins(now) end
    return TEXT_LEFT_NOTE:format(Plan.Left(plan, item), price)
end

local function RunNote(i)
    local done = runRows[i]
    if kind ~= "writs" then return TEXT_RUN_ROW_FAVOR:format(done.reward, Parts.Coins(done.cost)) end
    return TEXT_RUN_ROW_REP:format(done.reward, Parts.Coins(done.cost),
        done.paid and Parts.Coins(done.paid) or TEXT_UNPAID)
end

local function OrderNote(i)
    if showRuns then return RunNote(i) end
    local plan = Plan.Current(kind)
    if plan then return PlanNote(plan, i) end
    local id = orders.found[i]
    local cost = Orders.costs[id]
    if not cost then return TEXT_NO_SCAN_SUB end
    if cost == 0 then return TEXT_ORDER_READY end
    local each = Orders.each[id]
    if each and Columns.Current(orderSorter) == "each" then
        return (kind == "writs" and TEXT_ORDER_EACH_REP or TEXT_ORDER_EACH):format(Orders.rewards[id],
            Parts.Coins(math.ceil(each)))
    end
    return TEXT_ORDER_NOTE:format(Orders.have[id], Orders.need[id], Parts.Coins(cost))
end

local function ShopText(step, item, count, cost)
    if step == "check" then return TEXT_SHOP_CHECK:format(item), true end
    if step == "quoted" then return TEXT_SHOP_CONFIRM:format(Items.Name(item), count, Parts.Coins(cost)), Shopper.Ready() end
    if step == "buy" then
        if Shopper.Armed(item) then
            return TEXT_SHOP_CONFIRM:format(Items.Name(item), count, Parts.Coins(cost)), Shopper.Ready()
        end
        return TEXT_SHOP_BUY:format(Items.Name(item), count, Parts.Coins(cost)), true
    end
    if step == "busy" then return TEXT_SHOP_BUYING, false end
    if step == "checking" then return TEXT_SHOP_CHECKING, false end
    if step == "poor" then return TEXT_SHOP_POOR, false end
    if step == "done" then return TEXT_SHOP_DONE, false end
    return TEXT_SHOP_EMPTY, false
end

local function ShopNote(plan, step, item)
    if step == "quoted" then
        local quote = Shopper.Quoted()
        return TEXT_SHOP_QUOTE:format(Parts.Coins(quote.total), Parts.Coins(quote.cost))
    end
    if step == "buy" and Shopper.Armed(item) then
        local risk, against = Shopper.Risk(item, Plan.Left(plan, item))
        if risk == "usual" then return TEXT_SHOP_USUAL:format(Parts.Coins(against)) end
        if risk == "raised" then return TEXT_SHOP_RAISED:format(Parts.Coins(against)) end
        if risk == "missed" then return TEXT_SHOP_MISSED:format(Parts.Coins(against)) end
    end
    wipe(notes)
    local cost, missing = Shopper.Totals(plan)
    if cost > 0 then notes[#notes + 1] = TEXT_SHOP_TOTAL:format(Parts.Coins(cost)) end
    if missing > 0 then notes[#notes + 1] = TEXT_SHOP_MISSING:format(missing) end
    if cost > GetMoney() then notes[#notes + 1] = TEXT_SHOP_SHORT:format(Parts.Coins(cost - GetMoney())) end
    return table.concat(notes, NOTE_JOIN)
end

local function DrawShop()
    local plan = not showRuns and ns.AuctionHouseShown() and Plan.Current(kind)
    shop:SetShown(plan ~= nil and plan ~= false)
    if not plan then return orders.frame:SetPoint("BOTTOMRIGHT") end
    orders.frame:SetPoint("BOTTOMRIGHT", shop, "TOPRIGHT", 0, GAP)
    local step, item, count, cost = Shopper.Step(plan)
    local text, on = ShopText(step, item, count, cost)
    shop.button:SetText(text)
    St.Enable(shop.button, on)
    shop.note:SetText(ShopNote(plan, step, item))
end

local suggestions, frequent, seen = {}, {}, {}
local purchaseVersion
local SUGGESTIONS, SUGGEST_H = 3, 28

local function OpenItem(id)
    if Market.Window.Covering() then Market.Browse.PickItem(id)
    else Market.Searches.Run({ text = Items.Name(id) }) end
end

local function Opportunities(_, root)
    local rows, at = Market.History.Opportunities()
    root:CreateTitle("Opportunities - verify live prices")
    if at then root:CreateTitle("Scan " .. date("%b %d %H:%M", at) .. " vs 14-day median") end
    if #rows == 0 then root:CreateTitle("No discounts of 10%+ with enough history.") end
    for _, row in ipairs(rows) do
        local name = Items.Name(row.id)
        root:CreateButton(("%s   %s   -%.0f%%"):format(name, Parts.Coins(row.price), (1 - row.ratio) * 100),
            function() OpenItem(row.id) end)
    end
end

local function Suggest(index, prefix, name, search, id)
    local row = suggestions[index]
    if not row then
        row = ns.Button(finder.list, "", WIDTH - St.SCROLLBAR - GAP, BUTTON_H, function()
            if row.search then Market.Searches.Run(row.search)
            else OpenItem(row.id) end
        end)
        row.icon = Parts.ItemIcon(row, 18)
        row.icon:SetPoint("LEFT", GAP, 0)
        row.price = ns.Font(row, St.SMALL_SIZE, nil, T.muted)
        row.price:SetPoint("RIGHT", -GAP, 0)
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row.icon, "RIGHT", GAP, 0)
        row.label:SetPoint("RIGHT", row.price, "LEFT", -GAP, 0)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        row:SetPoint("TOPLEFT", 0, -(index - 1) * SUGGEST_H)
        suggestions[index] = row
    end
    row.search, row.id = search, id
    local match, price = Market.PriceCard.Match(card, name)
    match = id or match
    price = price or (match and Finder.Scan(match))
    row.icon.texture:SetTexture(match and C_Item.GetItemIconByID(match) or "Interface\\Icons\\INV_Misc_Spyglass_03")
    row.price:SetText(price and Parts.Coins(price) or "")
    ns.SetButtonText(row, prefix .. "   " .. name)
    row:Show()
end

local function Suggestions()
    local n = 0
    if #finder.found == 0 and finder.search:GetText() == "" then
        wipe(seen)
        local ledger = Market.Ledger
        if purchaseVersion ~= ledger.version then
            ledger.Frequent(frequent)
            purchaseVersion = ledger.version
        end
        for _, search in ipairs(Market.Searches.Recent()) do
            local name = search.text
            if name and name ~= "" and not seen[ns.Lower(name)] then
                seen[ns.Lower(name)] = true
                n = n + 1
                Suggest(n, "Recent", name, search)
                if n == SUGGESTIONS then break end
            end
        end
        local recent = n
        for _, id in ipairs(frequent) do
            local name = C_Item.GetItemNameByID(id)
            if name and not seen[ns.Lower(name)] then
                n = n + 1
                Suggest(n, "Often bought", name, nil, id)
                if n == recent + SUGGESTIONS then break end
            end
        end
        if n > 0 then
            finder.note:SetText("Select a suggestion to search the auction house.")
            finder.list:SetHeight(n * SUGGEST_H)
        end
    end
    for i = n + 1, #suggestions do suggestions[i]:Hide() end
end

local function LayoutWatch()
    local active = card and card.id and not inspecting
    local anchor = views
    if card then card:SetShown(active and true or false) end
    if active then
        head:Hide()
        Market.PriceCard.Paint(card)
        Finder.PaintWatch(watch, card.editing and card.id or nil)
        anchor = card
    else
        DrawHead(finder.picked)
        if finder.picked then anchor = head end
    end
    watch:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -GAP)
    finder.frame:SetPoint("TOPLEFT", watch:IsShown() and watch or anchor, "BOTTOMLEFT", 0, -GAP)
    return active and true or false
end

function Page.SetDeal(id, price, units, second, total)
    if not card then return false end
    local changed = card.id ~= id or card.price ~= price
    if card.id ~= id then
        card.editing, card.expanded, inspecting = false, false, false
        if watch.itemID then
            for _, box in ipairs(watch.money.boxes) do box:ClearFocus() end
        end
    end
    card.id, card.price, card.units, card.second, card.total = id, price, units, second, total
    if view == "watch" then
        local visible = LayoutWatch()
        if changed then Suggestions() end
        return visible
    end
    return false
end

function Page.Draw()
    if view == "upgrades" then return DrawUpgrades() end
    if view == "orders" then
        Finder.Draw(orders)
        return DrawShop()
    end
    if view == "sniper" then return Market.SniperView.Draw() end
    if view ~= "watch" then return Market.SearchView.Draw() end
    Finder.Draw(finder)
    LayoutWatch()
    if card then Suggestions() end
end

function Page.Stale()
    stale = true
    if view == "upgrades" and page:IsShown() then Page.Draw() end
end

local function BuildHead()
    head = CreateFrame("Frame", nil, column)
    head:SetPoint("TOPLEFT", views, "BOTTOMLEFT", 0, -GAP)
    head:SetPoint("RIGHT")
    head:SetHeight(HEAD_H)
    head.icon = Parts.ItemIcon(head, HEAD_ICON)
    head.icon:SetPoint("LEFT")
    head.name = ns.Font(head, NAME_SIZE, nil, T.fg, true)
    head.name:SetPoint("TOPLEFT", head.icon, "TOPRIGHT", NAME_GAP, 0)
    head.name:SetPoint("RIGHT")
    head.name:SetJustifyH("LEFT")
    head.name:SetWordWrap(false)
    head.sub = ns.Font(head, St.SMALL_SIZE, nil, T.muted)
    head.sub:SetPoint("TOPLEFT", head.name, "BOTTOMLEFT", 0, -SUB_GAP)
    watch = Finder.Watch(column, BUTTON_W, BUTTON_H, Page.Draw)
    watch:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -GAP)
    watch:SetPoint("RIGHT")
end

local function Picked(itemID)
    if card then inspecting = card.id and card.id ~= itemID end
    if Market.Window.Covering() then return Market.Browse.PickItem(itemID) end
    local name = Items.Name(itemID)
    if name then Market.Searches.Run({ text = name }) end
end

local function PickedUpgrade(itemID)
    local variant = Upgrades.Variant(itemID)
    if variant and Market.Window.Covering() then return Market.Browse.PickItem(itemID, nil, nil, variant) end
    Picked(itemID)
end

function ns.MarketSearchItem(itemID)
    if Market.Window.Covering() then Market.Window.Open("buy") end
    Picked(itemID)
end

local function MaxChanged(_, amount)
    if not (amount and amount > 0) then return end
    Market.Settings.Set("upgradesMax", amount)
    Page.Stale()
end

local function BuildUpgrades()
    local box = CreateFrame("Frame", nil, column)
    box:SetPoint("TOPLEFT", views, "BOTTOMLEFT", 0, -GAP)
    box:SetPoint("RIGHT")
    box:SetHeight(MONEY_LABEL_H + BUTTON_H)
    local label = ns.Font(box, St.SMALL_SIZE, nil, T.muted)
    label:SetPoint("TOPLEFT")
    label:SetText(TEXT_UP_TO)
    if ns.StatWeights then ns.StatWeights.PlanButton(box):SetPoint("LEFT", label, "RIGHT", GAP, 0) end
    upgrades = Finder.New(column, WIDTH, nil, Page.Draw)
    upgrades.box, upgrades.side, upgrades.onPick, upgrades.variant = box, GainNote, PickedUpgrade, Upgrades.Variant
    upgrades.money = Parts.MoneyBox(box, MaxChanged)
    upgrades.money:SetPoint("TOPLEFT", 0, -MONEY_LABEL_H)
    local sortLabel = ns.Font(box, St.SMALL_SIZE, nil, T.muted)
    sortLabel:SetPoint("TOPRIGHT")
    sortLabel:SetText(TEXT_SORT)
    local sorts = CreateFrame("Frame", nil, box)
    sorts:SetPoint("BOTTOMLEFT")
    sorts:SetPoint("BOTTOMRIGHT")
    sorts:SetHeight(BUTTON_H)
    sorter = Columns.New(sorts, Market.Settings, "sortUpgrades", "gain", Page.Draw)
    Columns.Add(sorter, { key = "gain", text = TEXT_SORT_GAIN, right = 0, width = SORT_W })
    Columns.Add(sorter, { key = "level", text = TEXT_SORT_LEVEL, right = SORT_W + GAP, width = SORT_W })
    upgrades.only = Upgrades.gains
    upgrades.frame:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -GAP)
    upgrades.frame:SetPoint("BOTTOMRIGHT")
    gear = CreateFrame("Frame")
    gear:SetScript("OnEvent", Page.Stale)
    if ns.StatWeights then ns.StatWeights.OnChange(Page.Stale) end
end

local function OrderPicked(itemID, index)
    if showRuns then return end
    if Plan.Current(kind) then
        local order = planRows[index]
        if not order then return Picked(itemID) end
        local spot = Spot(order)
        if spot then ns.PlaceWaypoint(spot[4], spot[1], spot[2], spot[3]) end
        return
    end
    local item = Orders.goods[itemID]
    if item then Picked(item) end
end

local function ResetList()
    orders.picked, orders.at = nil, nil
    orders.scroll:SetVerticalScroll(0)
    Page.Draw()
end

local function PlanClicked()
    showRuns, noPlan = false, false
    if Plan.Current(kind) then
        Plan.Clear()
    else
        noPlan = not Plan.Make(kind, Market.Settings.Get(GoalKey()), Market.Settings.Get("planMode"))
    end
    ResetList()
end

local function RouteClicked()
    local plan = Plan.Current(kind)
    if plan then Route.Start(plan) end
end

local function ShopClicked()
    local plan = Plan.Current(kind)
    if plan then Shopper.Buy(plan) end
end

local function OrderRight(itemID, index)
    if not showRuns and Plan.Current(kind) and not planRows[index] then Shopper.Recheck(itemID) end
end

local function BuildShop()
    shop = CreateFrame("Frame", nil, column)
    shop:SetPoint("BOTTOMLEFT")
    shop:SetPoint("BOTTOMRIGHT")
    shop:SetHeight(SHOP_NOTE_H + BUTTON_H + GAP)
    shop.button = ns.Button(shop, "", WIDTH, BUTTON_H, ShopClicked)
    ns.PrimaryButton(shop.button)
    shop.button:SetPoint("BOTTOMLEFT")
    shop.note = ns.Font(shop, St.SMALL_SIZE, nil, T.muted)
    shop.note:SetPoint("TOPLEFT")
    shop.note:SetPoint("RIGHT")
    shop.note:SetJustifyH("LEFT")
    shop.note:SetWordWrap(false)
    shop:Hide()
end

local function RunsClicked()
    showRuns, noPlan = not showRuns, false
    ResetList()
end

local function ModePicked(key)
    Market.Settings.Set("planMode", key)
    Page.Draw()
end

local function ShowKind(key)
    kind, noPlan = key, false
    Parts.PaintTabs(kinds, key)
    Columns.SetText(orderSorter, "each", key == "writs" and TEXT_SORT_REP or TEXT_SORT_FAVOR)
    ResetList()
end

local function GoalTyped(box, typed)
    if not typed then return end
    noPlan = false
    Market.Settings.Set(GoalKey(), tonumber(box:GetText()) or 0)
    Page.Draw()
end

local function BuildGoal(box)
    local goal = ns.NewEditBox(box)
    goal:SetSize(GOAL_W, BUTTON_H)
    goal:SetPoint("TOPLEFT", 0, -MONEY_LABEL_H)
    goal:SetNumeric(true)
    goal:SetMaxLetters(GOAL_LETTERS)
    goal:SetScript("OnTextChanged", GoalTyped)
    goal:SetScript("OnEnterPressed", goal.ClearFocus)
    goal:SetScript("OnEscapePressed", goal.ClearFocus)
    goal.label = ns.Font(box, St.SMALL_SIZE, nil, T.muted)
    goal.label:SetPoint("TOPLEFT")
    goal.estimate = ns.Font(box, St.TEXT_SIZE, nil, T.fg)
    goal.estimate:SetPoint("LEFT", goal, "RIGHT", GAP, 0)
    return goal
end

local function BuildOrders()
    kinds = Parts.Tabs(column, WIDTH, KINDS, ShowKind, true)
    kinds:SetPoint("TOPLEFT", views, "BOTTOMLEFT", 0, -GAP)
    Parts.PaintTabs(kinds, kind)
    local box = CreateFrame("Frame", nil, column)
    box:SetPoint("TOPLEFT", kinds, "BOTTOMLEFT", 0, -GAP)
    box:SetPoint("RIGHT")
    box:SetHeight(MONEY_LABEL_H + BUTTON_H * 2 + GAP)
    local sortLabel = ns.Font(box, St.SMALL_SIZE, nil, T.muted)
    sortLabel:SetPoint("TOPRIGHT")
    sortLabel:SetText(TEXT_SORT)
    local sorts = CreateFrame("Frame", nil, box)
    sorts:SetPoint("TOPLEFT", 0, -MONEY_LABEL_H)
    sorts:SetPoint("TOPRIGHT", 0, -MONEY_LABEL_H)
    sorts:SetHeight(BUTTON_H)
    planButton = ns.Button(box, TEXT_PLAN, PLAN_W, BUTTON_H, PlanClicked)
    planButton:SetPoint("BOTTOMRIGHT")
    runsButton = ns.Button(box, TEXT_RUNS, RUNS_W, BUTTON_H, RunsClicked)
    runsButton:SetPoint("RIGHT", planButton, "LEFT", -GAP, 0)
    routeButton = ns.Button(box, TEXT_ROUTE, ROUTE_W, BUTTON_H, RouteClicked)
    routeButton:SetPoint("BOTTOMLEFT")
    modes = Parts.Tabs(box, MODES_W, MODES, ModePicked, true, true)
    modes:SetPoint("BOTTOMLEFT")
    orderSorter = Columns.New(sorts, Market.Settings, "sortOrders", "each", Page.Draw)
    Columns.Add(orderSorter, { key = "each", text = TEXT_SORT_FAVOR, up = true, right = 0, width = SORT_EACH_W })
    Columns.Add(orderSorter, { key = "cost", text = TEXT_SORT_COST, up = true, right = SORT_EACH_W + GAP,
        width = SORT_W })
    orders = Finder.New(column, WIDTH, FromOrders, Page.Draw)
    orders.own, orders.side, orders.onPick, orders.box = true, OrderNote, OrderPicked, box
    orders.onRight = OrderRight
    orders.goal = BuildGoal(box)
    orders.search.hint:SetText(TEXT_ORDERS_SEARCH)
    orders.frame:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -GAP)
    orders.frame:SetPoint("BOTTOMRIGHT")
    BuildShop()
    bags = CreateFrame("Frame")
    bags:SetScript("OnEvent", Page.Draw)
    local function Redraw()
        if page:IsShown() and view == "orders" then Page.Draw() end
    end
    Plan.OnChange(Redraw)
    Shopper.OnChange(Redraw)
end

local function ShowView(key)
    view = key
    Parts.PaintTabs(views, key)
    local watching, upgrading = key == "watch", key == "upgrades"
    if card then
        card:Hide()
        if Market.Window.Covering() then Market.Browse.Draw() else Market.Dock.PaintDeal() end
    end
    if not watching then
        head:Hide()
        watch:Hide()
    end
    finder.frame:SetShown(watching)
    if key == "searches" and not searches then
        searches = Market.SearchView.Build(column, WIDTH)
        searches:SetPoint("TOPLEFT", views, "BOTTOMLEFT", 0, -GAP)
        searches:SetPoint("BOTTOMRIGHT")
    end
    if searches then searches:SetShown(key == "searches") end
    if key == "sniper" and not sniper then
        sniper = Market.SniperView.Build(column, WIDTH)
        sniper:SetPoint("TOPLEFT", views, "BOTTOMLEFT", 0, -GAP)
        sniper:SetPoint("BOTTOMRIGHT")
    end
    if sniper then sniper:SetShown(key == "sniper") end
    if upgrading and not upgrades then BuildUpgrades() end
    if upgrades then
        upgrades.box:SetShown(upgrading)
        upgrades.frame:SetShown(upgrading)
        if upgrading then
            stale = true
            gear:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        else
            gear:UnregisterAllEvents()
        end
    end
    local ordering = key == "orders"
    if ordering and not orders then BuildOrders() end
    if orders then
        kinds:SetShown(ordering)
        orders.box:SetShown(ordering)
        orders.frame:SetShown(ordering)
        if not ordering then shop:Hide() end
        if ordering then
            bags:RegisterEvent("BAG_UPDATE_DELAYED")
            bags:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
        else
            bags:UnregisterAllEvents()
        end
    end
    Page.Draw()
end

local function ViewList()
    wipe(shownViews)
    shownViews[1], shownViews[2] = VIEWS[1], VIEWS[2]
    if Upgrades.On() then shownViews[#shownViews + 1] = UPGRADES_VIEW end
    if Orders.On() then shownViews[#shownViews + 1] = ORDERS_VIEW end
    if Sniper.On() then shownViews[#shownViews + 1] = SNIPER_VIEW end
    return shownViews
end

local function ViewsKey()
    return (Upgrades.On() and "u" or "") .. (Orders.On() and "o" or "") .. (Sniper.On() and "s" or "")
end

local function SyncViews()
    local key = ViewsKey()
    if key == tabsShown then return end
    tabsShown = key
    Parts.SetTabs(views, ViewList())
    if (view == "upgrades" and not Upgrades.On()) or (view == "orders" and not Orders.On())
        or (view == "sniper" and not Sniper.On()) then ShowView("watch") end
end

function Page.Build(parent)
    page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    column = CreateFrame("Frame", nil, page)
    column:SetPoint("TOPLEFT")
    column:SetPoint("BOTTOMLEFT")
    column:SetWidth(WIDTH)
    tabsShown = ViewsKey()
    views = Parts.Tabs(column, WIDTH, ViewList(), ShowView, true)
    views:SetPoint("TOPLEFT")
    Parts.PaintTabs(views, view)
    BuildHead()
    if Market.PriceCard and Market.Tools() then
        card = Market.PriceCard.New(column, WIDTH, Page.Draw)
        card:SetPoint("TOPLEFT", views, "BOTTOMLEFT", 0, -GAP)
    end
    finder = Finder.New(column, WIDTH, FromList, Page.Draw, true)
    if card then
        local deals
        local half = (WIDTH - GAP) / 2
        deals = ns.Button(finder.frame, "Opportunities", half, St.SEARCH_H, function() ns.ContextMenu(deals, Opportunities, true) end)
        deals:SetPoint("TOPLEFT")
        local smart = ns.Button(finder.frame, "Smart Restock", half, St.SEARCH_H, Market.Cart.Smart)
        smart:SetPoint("TOPRIGHT")
        ns.Tooltip(smart, "Smart Restock", "Review raid supplies or saved stock targets before buying missing items.")
        finder.search:ClearAllPoints()
        finder.search:SetPoint("TOPLEFT", deals, "BOTTOMLEFT", 0, -GAP)
    end
    finder.onPick = Picked
    finder.frame:SetPoint("TOPLEFT", watch, "BOTTOMLEFT", 0, -GAP)
    finder.frame:SetPoint("BOTTOMRIGHT")
    Market.Searches.Watch()
end

function Page.Show()
    page:Show()
    SyncViews()
    if view == "upgrades" then
        stale = true
        gear:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    end
    if view == "orders" then
        bags:RegisterEvent("BAG_UPDATE_DELAYED")
        bags:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    end
    if Market.Window.Covering() then
        Market.Browse.Attach(page, column, nil, card and Page.SetDeal)
    else
        Market.Browse.Detach()
    end
    Page.Draw()
end

function Page.Refresh()
    SyncViews()
    stale = true
    Page.Draw()
end

function Page.ShowList()
    if not finder then return end
    if view ~= "watch" then ShowView("watch") end
    Finder.Reset(finder)
end

function Page.Hide()
    if Market.Cart then Market.Cart.Close() end
    if card then card.id, card.editing, card.expanded, inspecting = nil, false, false, false end
    page:Hide()
    Shopper.Stop()
    if gear then gear:UnregisterAllEvents() end
    if bags then bags:UnregisterAllEvents() end
    Market.Searches.Stop()
    Market.Browse.Detach()
end
