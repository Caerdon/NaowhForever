-- Cart.lua: review grouped shopping needs and one live commodity quote at a time.
local ns = _G.NaowhForever
local Market = ns.Market
local Shopper, Purchase = Market.Shopper, Market.Purchase
local Coins = ns.Shared.Parts.Coins
local GOLD, QUOTE_TIME = 10000, 10
local Cart = {}
Market.Cart = Cart

local window, pending, budget, message, snapshot, items
local Restock, Decisions = Market.Restock, Market.Decisions
local limits, removed = {}, {}
local saved = 0
local Smart = Market.SmartRestock
local preview, actions
local REPORT_W, REPORT_H = 876, 510
local caps, spent, automatic = {}, 0, {}
local empty = {}

local function Needs()
    local ids, rows = {}, {}
    local entries = Restock.Entries()
    for _, entry in ipairs(entries) do
        local id = entry.item
        if not rows[id] then
            rows[id] = { need = 0 }
            ids[#ids + 1] = id
        end
        local row = rows[id]
        row.need = row.need + entry.qty
        row[#row + 1] = { owner = entry.owner, who = entry.who, qty = entry.qty }
    end
    for i = #ids, 1, -1 do
        local id = ids[i]
        local row = rows[id]
        row.original = row.need
        row.need = math.min(row.need, limits[id] or row.need)
        if removed[id] then
            rows[id] = nil
            table.remove(ids, i)
        end
    end
    return ids, rows
end

local function Refresh(changed, force)
    if pending or not window:IsShown() then return end
    items, snapshot = Needs()
    if preview then
        Smart.Estimate(Restock.plan)
    elseif #items > 0 then
        Shopper.CheckItems(items, changed, force)
    end
    window:Update()
end

local function Limit(id)
    if pending then return end
    local title = id and "Unit cap in gold" or "Cart budget in gold"
    local old = budget
    if id then old = caps[id] end
    ns.PromptText(title .. " (0 clears)", tostring((old or 0) / GOLD), 12, function(text)
        local amount = tonumber(text)
        if pending or not amount or amount < 0 or amount > 999999 then return end
        amount = math.floor(amount * GOLD + 0.5)
        if amount == 0 then amount = nil end
        if id then caps[id], automatic[id] = amount, nil else budget = amount end
        window:Update()
    end)
end

local function Release(order, reason, recheck)
    if pending ~= order or order.sent then return end
    pending, message = nil, reason
    -- On Forever, cancelling a live quote can trigger an internal auction error.
    -- Let declined and timed-out cart quotes expire without another request.
    Purchase.Drop(Cart, not recheck)
    if order.dialog then order.dialog:Hide() end
    -- A dismissal leaves the listings intact. Only requery when the quote or needs changed.
    if recheck then Refresh(order.id) elseif window:IsShown() then window:Update() end
end

local function Valid(order)
    local _, rows = Needs()
    local row = rows[order.id]
    if not row or row.need < order.count or #row ~= #order.row then return false end
    for i, part in ipairs(row) do
        if part.owner ~= order.row[i].owner or part.qty ~= order.row[i].qty then return false end
    end
    return window:IsShown() and order.cost <= GetMoney() and (not budget or spent + order.cost <= budget)
end

function Cart.onQuote(id, count, total)
    local order = pending
    if not order or order.sent then return end
    if order.quoted or order.id ~= id or count ~= order.count or not total or total > order.cost or not Valid(order) then
        return Release(order, "Price, budget or list changed. Review updated listings.", true)
    end
    order.quoted, order.cost = true, total
    local name = ns.Shared.Items.Name(id) or tostring(id)
    local danger = order.warning
    local warning = danger and danger .. ". " or Shopper.Risk(id, count) and "Above the usual price. " or ""
    local _, dialog = ns.Confirm(warning .. "Buy " .. count .. " x " .. name .. " for " .. Coins(total) .. "?", function()
        if order ~= pending or order.sent then return end
        if not Valid(order) then return Release(order, "Review the changed list or budget.", true) end
        order.sent = true
        Purchase.Confirm(Cart)
    end, function() Release(order, "Quote cancelled.") end)
    order.dialog = dialog
    C_Timer.After(QUOTE_TIME, function() Release(order, "Quote expired. Request a new price.") end)
end

function Cart.onDone(ok, count, uncertain)
    local order = pending
    if not order then return end
    if ok then
        spent = spent + order.cost
        local base = Decisions.Baseline(order.id)
        if base then saved = saved + base * count - order.cost end
        if limits[order.id] then
            limits[order.id] = math.max(0, limits[order.id] - count)
            if limits[order.id] == 0 then removed[order.id] = true end
        end
        Restock.Bought(order.id, count, order.stock, order.row.original)
        if Restock.Separate() then
            pending, message = nil, "Purchase complete. Stock targets updated."
            return Refresh(order.id)
        end
        local shop = ns.Professions and ns.Professions.Shopping
        if not shop then
            pending = nil
            return ns.Print("Purchase complete. Check your Shopping List.")
        end
        for _, part in ipairs(order.row) do
            local n = math.min(count, part.qty)
            if part.owner then shop.BoughtFor(part.owner, part.who, order.id, n) else shop.Bought(order.id, n) end
            count = count - n
            if count == 0 then break end
        end
        shop.Redraw()
        message = "Purchase complete. Review the remaining items."
    elseif uncertain then
        pending = nil
        message = "Purchase unconfirmed. Check mail and your balance before retrying."
        ns.Print(message)
        window:Hide()
        return
    else
        message = "Purchase failed. Review updated listings."
    end
    pending = nil
    Refresh(order.id)
end

local function Quote(id)
    if preview or pending or Purchase.Busy() or not window:IsShown() then return end
    local row = snapshot and snapshot[id]
    if not row then return Refresh() end
    local state, count, cost, _, _, _, lot = Shopper.State(id, row.need, caps[id])
    if state ~= "ready" or lot then return ns.Print("No eligible commodity quote. Check available stock and your cap.") end
    local order = { id = id, row = row, count = count, cost = cost, warning = Shopper.Warning(id) }
    if Restock.smart and not order.warning then
        local verdict, _, danger, _, tone = Decisions.Assess(id, cost / count)
        if danger or tone == "high" then order.warning = verdict end
    end
    if not Valid(order) then
        message = "Check your updated list, budget and available gold."
        return Refresh()
    end
    order.stock = Restock.Stock(id)
    pending = order
    if not Purchase.Quote(id, count, math.ceil(cost / count), Cart) then pending = nil end
    window:Update()
end

local function Locked()
    return pending ~= nil or not window:IsShown()
end

local function Restore()
    if Locked() then return end
    if preview then
        Restock.StartSmart()
        ns.SetButtonText(actions[6].button, Smart.compare and "Hide comparison" or "Compare Crafting")
    end
    wipe(limits)
    wipe(removed)
    message = nil
    Refresh()
end

local function Remove(id)
    if Locked() then return end
    removed[id] = true
    message = "Removed from this cart. Restore brings back the original list."
    Refresh()
end

local function Options(id)
    if Locked() then return end
    local row = snapshot[id]
    if not row then return end
    local menu
    menu = ns.ContextMenu(row.optionsButton, function(_, root)
        root:CreateTitle(ns.Shared.Items.Name(id) or tostring(id))
        root:CreateButton("Quote this item", function() Quote(id) end)
        root:CreateButton("Edit quantity", function()
            ns.PromptText("Buy up to " .. row.original .. " (0 removes)", tostring(row.need), 5, function(text)
                if Locked() or snapshot[id] ~= row then return end
                local qty = tonumber(text)
                if not qty or qty < 0 or qty ~= math.floor(qty) or qty > row.original then return ns.Print("Choose up to the listed need.") end
                if qty == 0 then return Remove(id) end
                limits[id] = qty
                Refresh()
            end)
        end)
        root:CreateButton("Set unit cap", function() Limit(id) end)
        root:CreateButton("Buy, craft or farm", function()
            local state, count, cost, _, _, _, lot = Shopper.State(id, row.need, caps[id])
            local priced = state == "ready" and not lot
            menu:Close()
            Decisions.Menu(row.optionsButton, id, priced and count or row.need, priced and cost or nil, Shopper.Warning(id), true)
        end)
        root:CreateButton("Remove from cart", function() Remove(id) end)
    end, true)
end

local function Profiles(button)
    if Locked() then return end
    local targets = {}
    if preview then
        for _, entry in ipairs(Market.Pages.shop.Entries()) do
            targets[entry.item] = (targets[entry.item] or 0) + entry.qty
        end
    else
        for id, row in pairs(snapshot) do targets[id] = row.need end
    end
    Restock.Menu(button, targets, Restore, Locked, preview)
end

local function AddTarget(id, price, quantity)
    if pending or (window and window:IsShown() and Restock.Separate()) then return ns.Print("Return to the Shopping List cart first.") end
    if caps[id] and not automatic[id] and caps[id] < price then return ns.Print("Your cart unit cap is below this price.") end
    local shop = ns.Professions and ns.Professions.Shopping
    if not (shop and shop.AddToQuantity) then return ns.Print("Enable Professions for Shopping List.") end
    local count = shop.AddToQuantity(id, quantity)
    if count == 0 then return ns.Print("Nothing added. Check existing needs, vendor sources and quantity limits.") end
    if not caps[id] or automatic[id] then caps[id], automatic[id] = price, true end
    removed[id], limits[id] = nil, nil
    Cart.Changed()
    ns.Print(("Added %d x %s. Cart unit cap: %s."):format(count, ns.Shared.Items.Name(id), Coins(caps[id])))
end

function Cart.Plan(id)
    local prof = ns.Professions
    if not (prof and prof.Shopping and prof.Shopping.AddToQuantity) then return ns.Print("Enable Professions for Shopping List.") end
    local max = prof.C.MAX_ITEMS
    local name = ns.Shared.Items.Name(id)
    ns.PromptText("Target quantity for " .. name .. " (1-" .. max .. ")", "1", 5, function(text)
        local need = tonumber(text)
        if not need or need < 1 or need > max or need ~= math.floor(need) then return ns.Print("Enter a whole quantity up to " .. max) end
        local cost, count, ceiling, tiers = Decisions.Plan(id, need)
        if not cost then return ns.Print("No available quote. Refresh the listings.") end
        local _, base, warning = Decisions.Assess(id, Decisions.Live(id))
        local diff = base and base * count - cost
        local note = diff and ("   " .. Coins(math.abs(diff)) .. (diff >= 0 and " below median" or " above median")) or ""
        local prompt = ("%s: %d/%d across %d price tiers for %s (max %s each).%s"):format(name, count, need, tiers, Coins(cost), Coins(ceiling), note)
        ns.Confirm((warning and warning .. ". " or "") .. prompt .. " Set cart target?", function()
            local now, available, top = Decisions.Plan(id, count)
            if available ~= count or now > cost or top > ceiling then return ns.Print("Listings changed. Plan the quantity again.") end
            AddTarget(id, top, count)
        end)
    end)
end

function Cart.AddDeal(id, price, quantity)
    if pending then return ns.Print("Finish the current quote first.") end
    if window and window:IsShown() and Restock.Separate() then return ns.Print("Return to the Shopping List cart first.") end
    local current, units, nextPrice, listed = Decisions.Live(id)
    local _, base, warning = Decisions.Assess(id, current, units, nextPrice, listed)
    if current ~= price or not units or units < quantity or warning or not Decisions.Bulk(base, current, units) then
        return ns.Print("Listings changed. Refresh prices before adding.")
    end
    AddTarget(id, price, quantity)
end

function Cart.StockText(id)
    local inventory = ns.Shared.Inventory
    local rec = inventory.Mine()
    local bags = C_Item.GetItemCount(id)
    local mail = inventory.Count(rec, "mail", id)
    local bank, alts = inventory.Count(rec, "bank", id), 0
    for _, other in pairs(inventory.Chars()) do
        if other ~= rec and inventory.SameRealm(other) then
            alts = alts + inventory.Count(other, "bags", id) + inventory.Count(other, "bank", id) + inventory.Count(other, "mail", id)
        end
    end
    return ("Bags %d   Bank %d   Mail %d   Alts %d   Total %d"):format(bags, bank, mail, alts, bags + bank + mail + alts)

end

local function Draw(view)
    if preview then return Smart.Draw(view, Restock.plan) end
    view:Clear()
    local ids, rows = items or empty, snapshot or empty
    local total, ready, first, savings, compared = 0, 0, nil, 0, 0
    local best, partial, reference, priced = nil, 0, 0, 0
    for _, id in ipairs(ids) do
        local row = rows[id]
        local state, count, cost, _, _, _, lot = Shopper.State(id, row.need, caps[id])
        row.deal = nil
        row.status = lot and "Review individually" or state == "stacks" and "Cap or stack limit" or state
        if state == "ready" and not lot then
            total, ready = total + cost, ready + 1
            local verdict, base = Decisions.Assess(id, cost / count)
            row.deal = Shopper.Warning(id) or verdict
            local gain = base and base * count - cost or 0
            if count < row.need then partial = partial + 1 end
            if base then
                savings, compared = savings + gain, compared + 1
                reference, priced = reference + base * count, priced + cost
            end
            row.status = count .. "/" .. row.need .. " for " .. Coins(cost)
            if cost <= GetMoney() and (not budget or spent + cost <= budget) and (not best or gain > best) then
                first, best = id, gain
            end
        end
    end
    view:Add("metrics", "Priced commodities", ready .. "/" .. #ids, "Available total", Coins(total),
        "Spent / budget", Coins(spent) .. " / " .. (budget and Coins(budget) or "Open"))
    local source = Restock.Source()
    local comparison = compared > 0 and ("   " .. Coins(math.abs(savings)) .. (savings >= 0 and " below" or " above")
        .. " median on " .. compared .. " items") or ""
    view:Note(source .. comparison)
    if compared > 0 then
        view:Note("Comparable quantities   " .. Coins(priced) .. " vs " .. Coins(reference) .. " median. Quote next prioritizes affordable savings.")
    end
    if partial > 0 or ready ~= #ids or compared < ready then
        view:Note(("Partial quotes: %d   Unpriced: %d   No median: %d. Savings cover comparable quantities only."):format(
            partial, #ids - ready, ready - compared))
    end
    local note = Restock.Note()
    if note then view:Note(note) end
    if saved ~= 0 then view:Note("Bought this visit   " .. Coins(math.abs(saved)) .. (saved > 0 and " below median" or " above median")) end
    view:Note(pending and "Waiting for purchase or confirmation." or message or "Each quote needs your approval. Gear stays in Shopping List.")
    for _, id in ipairs(ids) do
        local row = rows[id]
        local meta = (row.deal or row.need .. " needed") .. "   " .. (caps[id] and Coins(caps[id]) .. " max each" or "No unit cap")
        row.stock = row.stock or Cart.StockText(id)
        meta = meta .. "   " .. row.stock
        local line = view:Add("item", id, meta, row.status, Remove, "Remove from this cart", "Options", Options, "Quote, edit or compare")
        row.optionsButton = line.tag
        line.value:SetWidth(172)
        if id == first then line.name:SetText("> " .. (line.name:GetText() or "")) end
    end
    if #ids > 0 then view:Note("Bank, mail and alt counts are last seen. Verify stock before buying.") end
    if #ids == 0 and Restock.smart then
        view:Note("No eligible purchases. Review your targets and items set aside in Smart Restock.")
    elseif #ids == 0 then
        view:Note(next(removed) and "All items removed. Use Restore to undo." or Restock.Separate()
            and "No remaining purchases for this list." or "Right-click a commodity in Buy or choose a restock profile.")
    end
    window.nextItem = first
    view:Fit(empty)
end

local function Mode(on)
    preview = on
    window.nextItem = nil
    for _, action in ipairs(actions) do
        if action.button then
            local label = on and action.preview or action[1]
            if on and action == actions[6] and Smart.compare then label = "Hide comparison" end
            ns.SetButtonText(action.button, label)
        end
    end
end

local function ToggleSmart()
    if Locked() then return end
    if preview then
        Mode(false)
        Restock.Reset()
    else
        Mode(true)
    end
    Restore()
end

local function Prepare()
    if Locked() then return end
    if not preview then
        if window.nextItem then Quote(window.nextItem) else ns.Print("No affordable commodity ready.") end
        return
    end
    if not Restock.Separate() then return ns.Print("Choose a profile or set up raid supplies first.") end
    Mode(false)
    Restore()
end

local function Edit()
    if Locked() then return end
    if preview then Restock.Edit(Restore, Locked) else Limit() end
end

local function Compare()
    if Locked() then return end
    if not preview then return Restore() end
    Smart.compare = not Smart.compare
    ns.SetButtonText(actions[6].button, Smart.compare and "Hide comparison" or "Compare Crafting")
    Refresh()
end

local function Open(smart)
    if pending then return end
    if not window then
        actions = {
            { "Refresh", function() Refresh(nil, true) end, 78 },
            { "Budget", Edit, 102, preview = "Edit Targets", selected = false },
            { "Quote next", Prepare, 140, preview = "Restock Missing", selected = false },
            { "Restock raid", function() if not Locked() then Restock.Raid(Restore) end end, 110, preview = "Raid Ready", selected = false },
            { "Profiles", Profiles, 84 },
            { "Restore", Compare, 146, preview = "Compare Crafting", selected = false },
            { "Smart Restock", ToggleSmart, 120, preview = "Shopping Cart", selected = false },
        }
        window = ns.Shared.View.Report("marketCart", "Shopping Cart", "Current character and alts", "The Market", Draw, actions,
            nil, { width = REPORT_W, height = REPORT_H })
        Shopper.OnChange(function() window:Update() end)
        window:HookScript("OnHide", function()
            if pending then Release(pending) end
            items, snapshot = nil, nil
            Shopper.Stop()
        end)
    end
    if not window:IsShown() and not pending then
        wipe(limits)
        wipe(removed)
        Restock.Reset()
        spent, saved = 0, 0
        message = nil
    end
    if smart then
        Restock.StartSmart()
        wipe(removed)
        wipe(limits)
    elseif preview then
        Restock.Reset()
    end
    Mode(smart)
    if smart then
        items, snapshot = Needs()
        Smart.Estimate(Restock.plan)
    end
    window:Present()
    if not smart then Refresh() end
end

function Cart.Open()
    Open(false)
end

function Cart.Smart()
    Open(true)
end

function Cart.Changed()
    if window and window:IsShown() and not pending then Refresh() end
end

function Cart.Close()
    if window then window:Hide() end
end
