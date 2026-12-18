-- Restock.lua: personal stock targets, reusable cart lists and Raid Ready shortages.
local ns = _G.NaowhForever
local Market = ns.Market
local Restock = {}
Market.Restock = Restock
local STORE, MAX_LISTS, MAX_NAME = "marketRestock", 20, 28
local active, raid, missing, repeatCart
local receipts = {}

local function Profiles()
    return ns.Shared.CharacterData(STORE, true)
end

local function Stock(id)
    local count = C_Item.GetItemCount(id, true)
    local inventory = ns.Shared.Inventory
    count = count + inventory.Count(inventory.Mine(), "mail", id)
    local receipt = receipts[id]
    if receipt then
        receipt.left = math.max(0, receipt.left - math.max(0, count - receipt.last))
        receipt.last = count
        if receipt.left == 0 then receipts[id] = nil end
    end
    return count + (receipt and receipt.left or 0)
end

local function Raid(includeSupplies)
    local rt = ns.RaidTools
    if not (rt and rt.Ready and rt.RaidList and rt.RaidList.On()) then return end
    local mail = rt.Settings.Get("raidListStored") and rt.RaidList.Mail()
    return rt.Ready.Plan(rt.RaidList.Entries(), mail, nil, nil, nil, includeSupplies), rt, mail
end

function Restock.Reset()
    if Restock.smart then Market.SmartRestock.Reset() end
    Restock.smart, Restock.plan = nil, nil
    active, raid, missing, repeatCart = nil, nil, nil, nil
end

function Restock.Source()
    return raid and "Raid supplies" or active and active.name or "Shopping List"
end

function Restock.Separate()
    return raid or active ~= nil
end

function Restock.Note()
    if Restock.smart and Restock.plan then
        local plan = Restock.plan
        return ("Smart Restock: %d to collect or in transit, %d rows need review. Only missing items are included."):format(
            plan.collect, plan.review)
    end
    if raid then
        if missing and missing > 0 then return missing .. " raid choices need review in Raid Ready." end
        return "Raid Ready shortages after available stock. Review choices before buying."
    end
    if repeatCart then return "Exact saved quantities. Owned items are not deducted." end
    if active then return "Targets count bags, bank and last known mail. Verify stored counts before buying." end
end

local function Supplies()
    local rows = {}
    if raid then
        local plan = Raid(true)
        return plan and plan.supplies or rows
    end
    if not active then return rows end
    local inv = ns.Shared.Inventory
    for id, need in pairs(active.targets) do
        local held = Stock(id)
        local bags = C_Item.GetItemCount(id)
        local bank = math.max(0, C_Item.GetItemCount(id, true) - bags)
        local mail = inv.Count(inv.Mine(), "mail", id)
        rows[#rows + 1] = { id = id, need = need, buy = math.max(0, need - held),
            bags = bags, bank = bank, mail = mail, transit = math.max(0, held - bags - bank - mail) }
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    return rows
end

function Restock.StartSmart()
    repeatCart = nil
    if not active and not raid then
        local rt = ns.RaidTools
        if rt and rt.Ready and rt.RaidList and rt.RaidList.On() and #rt.RaidList.Entries() > 0 then
            raid = true
        else
            active = Profiles()[1]
        end
    end
    Restock.smart = true
end

function Restock.Entries()
    if Restock.smart then
        Restock.plan = Market.SmartRestock.Build(Supplies())
        return Restock.plan.entries
    end
    local entries = {}
    if raid then
        local plan = Raid()
        missing = 0
        if not plan then missing = 1 return entries end
        for _, line in ipairs(plan.lines) do
            if line.buy > 0 then
                if line.id and not line.warning then
                    entries[#entries + 1] = { item = line.id, qty = line.buy, entry = line.entry }
                else
                    missing = missing + 1
                end
            end
        end
    elseif active then
        for id, target in pairs(active.targets) do
            local need = repeatCart and (repeatCart[id] or 0) or target - Stock(id)
            if need > 0 then entries[#entries + 1] = { item = id, qty = need } end
        end
        table.sort(entries, function(a, b) return a.item < b.item end)
    else
        return Market.Pages.shop.Entries()
    end
    return entries
end

function Restock.Bought(id, count, before, needed)
    if raid then
        local left = 0
        for _, entry in ipairs(Restock.Entries()) do
            if entry.item == id then left = left + entry.qty end
        end
        local remaining = math.min(count, left - (needed - count))
        if remaining > 0 then
            local _, rt, mail = Raid()
            if rt then rt.Ready.Bought(id, remaining, mail) end
        end
    end
    if repeatCart then repeatCart[id] = math.max(0, (repeatCart[id] or 0) - count) end
    local held = Stock(id)
    local pending = receipts[id] and receipts[id].left or 0
    receipts[id] = { left = count + pending, last = held - pending }
    if before and held > before then receipts[id].left = math.max(0, receipts[id].left - (held - before)) end
end

Restock.Stock = Stock

function Restock.Raid(refresh)
    if not Raid() then return ns.Print("Enable the Raid Tools supply list first.") end
    Restock.Reset()
    raid = true
    refresh()
end

function Restock.Save(name, targets)
    name = ns.Shared.Decode.Text(name, MAX_NAME)
    if not name or name == "" or not next(targets) then return false end
    local profiles = Profiles()
    if #profiles >= MAX_LISTS then return false end
    for _, profile in ipairs(profiles) do
        if ns.Lower(profile.name) == ns.Lower(name) then return false end
    end
    profiles[#profiles + 1] = { name = name, targets = targets }
    return true
end

local function Edit(profile, refresh, locked)
    ns.ContextMenu(UIParent, function(_, root)
        root:CreateTitle(profile.name .. " - stock targets")
        for id, target in pairs(profile.targets) do
            local name = ns.Shared.Items.Name(id) or tostring(id)
            root:CreateButton(name .. "   " .. target, function()
                ns.PromptText(name .. " target (0 removes)", tostring(target), 5, function(text)
                    local n = tonumber(text)
                    if locked() or not n or n < 0 or n ~= math.floor(n) then return end
                    profile.targets[id] = n > 0 and n or nil
                    if active == profile and repeatCart then Restock.Reset() end
                    refresh()
                end)
            end)
        end
        root:CreateButton("Delete profile", function()
            ns.Confirm("Delete " .. profile.name .. "?", function()
                if locked() then return end
                for i, saved in ipairs(Profiles()) do
                    if profile == saved then table.remove(Profiles(), i) break end
                end
                if active == profile then Restock.Reset() end
                refresh()
            end)
        end)
    end)
end

function Restock.Edit(refresh, locked)
    if active then return Edit(active, refresh, locked) end
    if ns.OpenRaidReady then return ns.OpenRaidReady(true) end
    ns.Print("Choose a saved profile or enable Raid Ready first.")
end

function Restock.Menu(button, targets, refresh, locked, preview)
    ns.ContextMenu(button, function(_, root)
        root:CreateTitle("Restock profiles")
        if not preview then
            root:CreateButton("Shopping List", function()
                if locked() then return end
                Restock.Reset()
                refresh()
            end)
        end
        root:CreateButton(preview and "Save Shopping List as profile" or "Save cart as profile", function()
            ns.PromptText("Name your restock profile", "", MAX_NAME, function(name)
                if locked() then return end
                if not Restock.Save(name, targets) then return ns.Print("Use a unique name and a non-empty cart. Limit 20 profiles.") end
                if preview then
                    Restock.Reset()
                    active = Profiles()[#Profiles()]
                    refresh()
                else
                    ns.Print("Saved. Choose a profile to restock shortages or repeat the cart.")
                end
            end)
        end)
        for _, profile in ipairs(Profiles()) do
            local sub = root:CreateButton(profile.name)
            sub:CreateButton("Restock missing items", function()
                if locked() then return end
                Restock.Reset()
                active = profile
                refresh()
            end)
            if not preview then
                sub:CreateButton("Repeat exact cart", function()
                    if locked() then return end
                    Restock.Reset()
                    active, repeatCart = profile, {}
                    for id, qty in pairs(profile.targets) do repeatCart[id] = qty end
                    refresh()
                end)
            end
            sub:CreateButton("Edit targets", function() Edit(profile, refresh, locked) end)
        end
        if ns.OpenRaidReady then root:CreateButton("Edit raid supplies", function() ns.OpenRaidReady(true) end) end
    end, true)
end
