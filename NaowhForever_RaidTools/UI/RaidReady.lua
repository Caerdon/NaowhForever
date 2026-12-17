-- RaidReady.lua: read-only preparation and shopping views of the selected Raid List.
local ns = _G.NaowhForever
local RT, T = ns.RaidTools, ns.THEME
local List, Ready, W = RT.RaidList, RT.Ready, RT.UI
local Parts, St = ns.Shared.Parts, ns.Shared.Style
local WIDTH, ROW, LIMIT = 650, 47, 9
local MIN_ROW = 41
local lineCount = 0
local LIST_WIDTH = 140
local PAD, GAP, BUTTON = W.PAD, W.GAP, W.BUTTON_HEIGHT
local TOP = St.WINDOW_HEADER + PAD + BUTTON + GAP + BUTTON + GAP
local CARD_HEIGHT = 44
local CARD_TOP = TOP + GAP
local SHOP_PAD = GAP + CARD_HEIGHT + GAP * 2
local HEIGHT = TOP + SHOP_PAD + LIMIT * ROW + PAD * 2 + BUTTON + St.WINDOW_FOOTER
local EVENTS = { "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
local CHECK_EVENTS = { "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "QUEST_TURNED_IN",
    "GROUP_ROSTER_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED", "TRAIT_CONFIG_UPDATED" }
local window, summary, status, readyTab, shopTab, toList, previous, following
local cards, progress, modeButton, roleButton, marketButton, nextBuy = {}
local rows, requested, picks, sent = {}, {}, {}, {}
local preview, proposal, saveButton, optimizeButton
local requestedPurchase, wanted
local shopping, queued, page = false, false, 1

local function Request(id)
    if requested[id] then return end
    requested[id] = true
    C_Item.RequestLoadItemDataByID(id)
end

local function ItemName(id, fallback)
    local name = C_Item.GetItemNameByID(id)
    if name then return name end
    if requested[id] == "failed" then return fallback or ns.L("Name unavailable") end
    Request(id)
    return fallback or ns.L("Loading item name...")
end

local RED = { r = 1, g = 0.49, b = 0.43 }
local GREEN = { r = 0.42, g = 0.91, b = 0.63 }
local readyFill, snapshot
local raidButton, passedButton
local showPassed = true

local function PaintHeader(plan, list, pages, score)
    local p = plan.profile
    local suffix = pages > 1 and ("    %d/%d"):format(page, pages) or ""
    optimizeButton:SetShown(shopping)
    modeButton:SetShown(shopping)
    roleButton:SetShown(shopping)
    summary:SetShown(not shopping)
    readyFill:SetShown(not shopping and score.complete)
    raidButton:SetShown(not shopping)
    passedButton:SetShown(not shopping and score.completed > 0)
    if shopping then
        local spec = ns.L(p.names[p.tree or p.detected] or "Unknown")
        local role = ns.L(List.roles[p.role])
        local auto = ns.L(p.names[p.detected] or "Unknown") .. " / " .. ns.L(List.roles[p.autoRole])
        modeButton.label:SetText(ns.L(List.modes[p.mode]))
        roleButton.label:SetText(spec .. " / " .. role)
        window.subtitle:SetText(list.name .. "    " .. ns.L("Detected") .. "  " .. auto .. suffix)
        cards[1].value:SetText(plan.packed .. "/" .. plan.count)
        cards[2].value:SetText(tostring(#plan.lines))
        cards[3].value:SetText(Parts.Coins(plan.total))
        cards[4].value:SetText(tostring(plan.unknown))
    else
        window.subtitle:SetText(list.name .. suffix)
        raidButton.label:SetText(ns.L("Raid: %s"):format(ns.L(List.TargetRaid() or "General")))
        passedButton.label:SetText(ns.L(showPassed and "Hide passed (%d)" or "Show passed (%d)"):format(score.completed))
        local colour = score.complete and GREEN or St.TIME_LOW_RGB
        summary:SetTextColor(colour.r, colour.g, colour.b)
        summary:SetText(score.complete and ns.L("Ready to Raid") or score.missing > 0 and ns.L("Needs attention")
            or ns.L("Checks incomplete"))
        cards[1].value:SetText(score.percent)
        cards[2].value:SetText(tostring(score.missing))
        cards[3].value:SetText(plan.packed .. "/" .. plan.count)
        cards[4].value:SetText(tostring(score.unknown))
    end
end

local function Place(place)
    if place == "transit" then return ns.L("In transit") end
    return place == "bank" and ns.L("Bank") or ns.L("Mail")
end

local function Destination(line)
    if line.empty then return "Raid List" end
    if line.name == ns.L("Consumables") then return "Smart Shopping" end
    if line.name == ns.L("Interrupts") then return "Interrupts", "Raid Tools > Interrupts" end
    if line.buffCheck then return "Buff Reminders", "Buffs & Consumables > Buff Reminders" end
    if line.name == ns.L("Equipment") then return "Gear Sets", "Character & Gear > Gear Sets" end
    if line.name == ns.L("Enchants") then return "Enchanting", "Crafting & Market > Enchanting" end
    if line.attunement then return "Attunement Tracker" end
end

local function Draw(row, line)
    local colour, title, value, detail, icon, quality
    if shopping then
        local entry = line.entry
        title = entry.name and ns.L(entry.name) or ItemName(entry.item)
        detail = ns.L("Bags %d/%d    Bank %d    Mail %d"):format(line.bags, line.need, line.bank, line.mail)
        local stock = line.collect and line.collect[1]
        colour, value = St.TIME_LOW_RGB, stock and ns.L("Collect %d from %s"):format(stock.count,
            Place(stock.place)) or ns.L("Collect")
        local id = line.id or (stock and stock.id) or entry.item
        if id then
            icon = C_Item.GetItemIconByID(id) or 134400
            quality = ns.Shared.Items.QualityColor(id)
        end
        if line.buy > 0 and not line.id then
            value = ns.L("No usable match")
            detail = ns.L("Check level or item data. Right-click to choose.")
        elseif line.buy > 0 then
            title = ns.L("Buy %d  %s"):format(line.buy, ItemName(line.id, entry.name and ns.L(entry.name)))
            if entry.name then
                local picked = picks[entry]
                local mode = picked == "cheapest" and "Lowest known price" or picked and "Manual"
                detail = ns.L(entry.name) .. (mode and "    " .. ns.L(mode) or "") .. "    " .. detail
            end
            value = line.cost and Parts.Coins(line.cost) or ns.L("No price")
            if line.alternative then
                local alt = line.alternative
                local info = alt.saving and ns.L("Save %s"):format(Parts.Coins(alt.saving))
                    or ns.L("Alternative %s"):format(Parts.Coins(alt.cost))
                detail = info .. "    " .. detail
            end
            if line.saved and line.saved > 0 then
                detail = ns.L("Saving %s"):format(Parts.Coins(line.saved)) .. "    " .. detail
            end
            if line.warning then detail = ns.L("Review") .. "    " .. detail end
            colour = line.warning and St.TIME_LOW_RGB or T.fg
        elseif stock then
            if stock.place == "transit" then value = ns.L("%d in transit"):format(stock.count) end
            title = ItemName(stock.id, title)
        end
    else
        local label = Destination(line)
        local unknown = line.value == ns.L("Unavailable")
        title, detail = line.name, line.value
        value = label and ns.L(label) .. " >" or ""
        if not line.ok and not unknown and line.name == ns.L("Lowest durability") then
            detail = detail .. "    " .. ns.L("Repair at a vendor.")
        end
        colour = T.accent
        local info = line.severity == "info"
        local recommended = line.severity == "recommended"
        if not line.ok then
            if recommended then title = ns.L("%s (recommended)"):format(title)
            elseif info and not line.buffCheck then title = ns.L("%s (optional)"):format(title) end
        end
        quality = line.ok and GREEN or (unknown or info) and T.muted or recommended and St.TIME_LOW_RGB
            or RED
        icon = line.ok and "Interface\\RaidFrame\\ReadyCheck-Ready"
            or (unknown or info or recommended) and "Interface\\RaidFrame\\ReadyCheck-Waiting" or "Interface\\RaidFrame\\ReadyCheck-NotReady"
    end
    row.icon:SetTexture(icon)
    local size = shopping and 31 or 19
    row.icon:SetSize(size, size)
    row.icon:SetPoint("LEFT", shopping and 5 or 11, 1)
    local tint = quality or T.fg
    row.title:SetTextColor(tint.r, tint.g, tint.b)
    row.line = line
    row.title:SetText(title)
    row.value:SetText(value)
    row.value:SetTextColor(colour.r, colour.g, colour.b)
    row.detail:SetText(detail or "")
    row.title:SetPoint("LEFT", 43, detail and 9 or 0)
    local width = row:GetWidth()
    local amount = shopping and 160 or 196
    row.title:SetWidth(width - amount - 64)
    row.value:SetWidth(amount)
    row.detail:SetWidth(width - 50 - (not shopping and value ~= "" and amount or 0))
    row:Show()
end

local function LayoutRows(count)
    local offset = TOP + SHOP_PAD
    local bottom = St.WINDOW_FOOTER + PAD + BUTTON + GAP
    local room = window:GetHeight() - offset - bottom
    local capacity = math.max(1, math.min(#rows, math.floor(room / MIN_ROW)))
    local step = math.max(MIN_ROW, math.min(ROW, math.floor(room / math.max(1, math.min(count, capacity)))))
    progress:SetPoint("TOPLEFT", PAD, -offset + 5)
    for i, row in ipairs(rows) do
        row:SetPoint("TOPLEFT", PAD, -offset - step * (i - 1))
        row:SetHeight(step)
        if i > capacity then row:Hide() end
    end
    return capacity
end

local function Refresh(auraOnly)
    if not (window and window:IsShown()) then return end
    if not List.On() then return window:Hide() end
    for _, row in ipairs(rows) do row:Hide() end
    previous:Hide()
    following:Hide()
    if InCombatLockdown() then
        if preview then preview:Hide() end
        optimizeButton:Hide()
        marketButton:Hide()
        toList:Hide()
        modeButton:Hide()
        roleButton:Hide()
        summary:SetShown(true)
        snapshot = nil
        raidButton:Hide()
        passedButton:Hide()
        readyFill:Hide()
        summary:SetTextColor(T.fg.r, T.fg.g, T.fg.b)
        summary:SetText(ns.L("Checks resume after combat."))
        for _, card in ipairs(cards) do card.value:SetText("-") end
        progress:Hide()
        status:SetText("")
        return
    end
    local lists, current = List.Lists()
    local list = lists[current]
    local plan, lines, score
    if auraOnly == true and not shopping and snapshot and snapshot.entries == list.entries then
        plan = snapshot.plan
    else
        local mail = shopping and RT.Settings.Get("raidListStored") and List.Mail()
        plan = Ready.Plan(list.entries, mail, picks, not shopping, Request)
        snapshot = not shopping and { entries = list.entries, plan = plan, checks = Ready.Checks(plan) } or nil
    end
    if shopping then lines = plan.lines
    else
        lines, score = Ready.Assess(snapshot.checks)
        if not showPassed then
            for i = #lines, #lines - score.completed + 1, -1 do lines[i] = nil end
        end
    end
    nextBuy, wanted = nil, nil
    if shopping then
        local sorted = {}
        for _, line in ipairs(lines) do
            if line.buy > 0 then
                sorted[#sorted + 1] = line
                if requestedPurchase == line.entry then wanted = line end
                if line.id and not line.warning and not nextBuy then nextBuy = line end
            end
        end
        for _, line in ipairs(lines) do
            if line.buy == 0 then sorted[#sorted + 1] = line end
        end
        lines = sorted
    end
    lineCount = #lines
    local capacity = LayoutRows(lineCount)
    local pages = math.max(1, math.ceil(#lines / capacity))
    page = math.min(page, pages)
    previous:SetShown(page > 1)
    following:SetShown(page < pages)
    PaintHeader(plan, list, pages, score)
    if preview and preview:IsShown() then preview:Update() end
    marketButton:SetShown(shopping and nextBuy ~= nil and ns.Market and ns.Market.PanelsOn() and ns.Market.Window.Covering() or false)
    local numerator = shopping and plan.packed or score.passed
    local denominator = shopping and plan.count or score.known
    progress:SetShown(numerator > 0)
    progress:SetSize(math.max(1, (window:GetWidth() - PAD * 2) * numerator / math.max(1, denominator)), 3)
    local hint = score and ns.L("%d/%d known requirements passed. Warnings: %d"):format(score.passed, score.known, score.warnings)
    if shopping then
        hint = ns.L("Click for prices. Right-click to change the pick.")
        if #lines == 0 then hint = ns.L("Everything is packed.") end
        if plan.count == 0 then hint = ns.L("Add items to your Raid List first.") end
    end
    local canSend = shopping and ns.OpenShoppingList ~= nil
    toList:SetShown(canSend)
    status:SetPoint("BOTTOMLEFT", PAD + (canSend and toList:GetWidth() + GAP or 0), PAD + St.WINDOW_FOOTER + GAP)
    status:SetWidth(window:GetWidth() - PAD * 2 - 158 - (canSend and toList:GetWidth() + GAP or 0))
    status:SetText(hint)
    for i, row in ipairs(rows) do
        local line = i <= capacity and lines[(page - 1) * capacity + i]
        if line then Draw(row, line) end
    end
end

local buffsOnly
local function Deferred()
    queued = false
    if buffsOnly and snapshot and window:IsShown() and not shopping and not InCombatLockdown() then
        for i, check in ipairs(snapshot.checks) do
            if check.buffCheck then
                local buffs = Ready.BuffCheck(check.role)
                buffs.role = check.role
                if buffs.ok == check.ok and buffs.value == check.value then return end
                buffs.buffCheck = true
                snapshot.checks[i] = buffs
                break
            end
        end
    end
    Refresh(buffsOnly)
end

local function Changed(_, event, id, success)
    if not (window and window:IsShown()) then return end
    if event == "AUCTION_HOUSE_CLOSED" then requestedPurchase, wanted = nil, nil end
    if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
        if not requested[id] then return end
        if success == false then
            if requested[id] == "failed" then return end
            requested[id] = "failed"
        elseif C_Item.GetItemNameByID(id) then
            requested[id] = nil
        else
            -- The item data event can precede the localized name.
            return
        end
    end
    if queued then
        if event ~= "UNIT_AURA" then buffsOnly = false end
        return
    end
    buffsOnly = event == "UNIT_AURA"
    queued = true
    C_Timer.After(0, Deferred)
end

local function Watch()
    window:UnregisterAllEvents()
    for _, event in ipairs(EVENTS) do window:RegisterEvent(event) end
    if shopping then
        window:RegisterEvent("AUCTION_HOUSE_SHOW")
        window:RegisterEvent("AUCTION_HOUSE_CLOSED")
        window:RegisterEvent("PLAYER_LEVEL_UP")
        window:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        window:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
        window:RegisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED")
        window:RegisterEvent("TRAIT_CONFIG_UPDATED")
        window:RegisterEvent("GROUP_ROSTER_UPDATE")
    elseif not InCombatLockdown() then
        for _, event in ipairs(CHECK_EVENTS) do window:RegisterEvent(event) end
        window:RegisterUnitEvent("UNIT_AURA", "player")
    end
end

local function LayoutCards(width)
    local x = PAD
    for i, card in ipairs(cards) do
        local w = math.floor((width - 12) * (shopping and (i == 3 and 0.4 or 0.2) or 0.25))
        card.box:SetPoint("TOPLEFT", x, -CARD_TOP)
        card.box:SetSize(w, CARD_HEIGHT)
        card.value:SetPoint("TOPLEFT", x, -CARD_TOP - 4)
        card.caption:SetPoint("TOPLEFT", x, -CARD_TOP - 24)
        card.value:SetWidth(w)
        card.caption:SetWidth(w)
        x = x + w + 4
    end
end

local function Select(shop)
    if preview then preview:Hide() end
    requestedPurchase, wanted = nil, nil
    shopping, page = shop, 1
    LayoutCards(window:GetWidth() - PAD * 2)
    for _, card in ipairs(cards) do
        card.caption:SetText(ns.L(shopping and card.shop or card.ready))
    end
    window.title:SetText(ns.L(shop and "Smart Shopping" or "Raid Ready"))
    if not shop then marketButton:Hide() end
    W.Choose(readyTab, not shop)
    W.Choose(shopTab, shop)
    Watch()
    Refresh()
end

local function Click(row, button)
    if InCombatLockdown() then return end
    if not shopping then
        local label, pageName = Destination(row.line)
        if pageName then ns.OpenOptionsWindow(pageName)
        elseif label == "Raid List" then List.Show()
        elseif label == "Smart Shopping" then Select(true)
        elseif label and ns.OpenAttunementPlanner then ns.OpenAttunementPlanner() end
        return
    end
    local line = row.line
    if line.buy == 0 then return end
    if button == "RightButton" then
        ns.DropdownMenu(row, function(root)
            local entry = line.entry
            local grouped = List.Group(entry)
            if grouped then
                root:CreateRadio(ns.L("Use shopping profile"), function() return picks[entry] == nil end,
                    function() picks[entry] = nil; Refresh() end)
            end
            root:CreateRadio(ns.L("Lowest known price"), function()
                return picks[entry] == "cheapest" or (not grouped and not picks[entry])
            end, function() picks[entry] = "cheapest"; Refresh() end)
            for _, id in ipairs(line.ids) do
                local price = ns.AuctionPrice and ns.AuctionPrice(id)
                local label = ItemName(id) .. "    " .. (price and price > 0 and Parts.Coins(math.ceil(price * line.buy)) or ns.L("No price"))
                if line.alternative and line.alternative.id == id then label = ns.L("Alternative") .. "    " .. label end
                root:CreateRadio(label, function() return picks[entry] == id end,
                    function() picks[entry] = id; Refresh() end)
            end
        end)
    elseif not line.id then return
    elseif ns.Market and ns.Market.PanelsOn() then
        if ns.MarketSearchItem and ns.Market.Window.Covering() then
            requestedPurchase, wanted = line.entry, line
            ns.MarketSearchItem(line.id)
        elseif ns.MarketShowPrices then
            ns.MarketShowPrices(line.id)
        end
    else
        RT.Print(ns.L("Enable The Market to open item prices."))
    end
end

local function ToShoppingList()
    local P = ns.Professions
    local open = ns.OpenShoppingList
    if InCombatLockdown() or not P or not open then return end
    if not (P.Settings.Get("enabled") and P.Settings.Get("shoppingList")) then return open() end
    local lists, current = List.Lists()
    local mail = RT.Settings.Get("raidListStored") and List.Mail()
    local plan = Ready.Plan(lists[current].entries, mail, picks)
    local quantities, added = {}, 0
    for _, line in ipairs(plan.lines) do
        if line.buy > 0 and line.id then quantities[line.id] = (quantities[line.id] or 0) + line.buy end
    end
    for id in pairs(sent) do
        if not quantities[id] then P.Shopping.SetItem(id, 0) end
    end
    wipe(sent)
    local bought = P.Shopping.Have()
    for id, count in pairs(quantities) do
        P.Shopping.SetItem(id, count + (bought[id] or 0))
        sent[id] = true
        added = added + 1
    end
    if added == 0 then return RT.Print(ns.L("Nothing to buy: everything is packed or waiting in your bank or mail.")) end
    RT.Print(ns.L("Put %d items on the Shopping List."):format(added))
    open()
end

local function Enter(row)
    local line = row.line
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.title:GetText())
    if shopping then
        if line.id then GameTooltip:AddLine(ns.L("Item %d"):format(line.id)) end
        GameTooltip:AddLine(row.detail:GetText(), 1, 1, 1, true)
        for _, item in ipairs(line.collect or {}) do
            local place = Place(item.place)
            GameTooltip:AddLine(("%s  %d x %s"):format(place, item.count, ItemName(item.id)), 1, 1, 1, true)
        end
        if line.warning then GameTooltip:AddLine(ns.L(line.warning), 1, 0.72, 0.35, true) end
        local alt = line.alternative
        if alt then
            GameTooltip:AddLine(ns.L("Alternative") .. "  " .. ItemName(alt.id) .. "    " .. Parts.Coins(alt.cost), 0.4, 1, 0.8, true)
            if alt.saving then GameTooltip:AddLine(ns.L("Save %s"):format(Parts.Coins(alt.saving))) end
        end
        if line.upgrade then
            GameTooltip:AddLine(ns.L("Performance pick") .. "  " .. ItemName(line.upgrade.id), 1, 1, 1, true)
        end
        if line.price then GameTooltip:AddLine(ns.L("Unit estimate") .. " " .. Parts.Coins(line.price)) end
        if line.id then
            GameTooltip:AddLine(ns.L("Click for Market. Right-click to choose an item."), 1, 1, 1, true)
            GameTooltip:AddLine(ns.L("Estimates use saved prices. Check live listings before buying."), 1, 1, 1, true)
        end
        if RT.Settings.Get("raidListStored") then
            GameTooltip:AddLine(ns.L("Mail is from your last inbox visit."), 1, 1, 1, true)
        else
            GameTooltip:AddLine(ns.L("Mail excluded. Enable Yellow When in Bank or Mail to count it."), 1, 1, 1, true)
        end
    else
        GameTooltip:AddLine(line.value, 1, 1, 1, true)
        local label = Destination(line)
        if label then GameTooltip:AddLine(ns.L("Open %s"):format(ns.L(label))) end
    end
    GameTooltip:Show()
end

local function Leave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

local function RaidMenu()
    if InCombatLockdown() then return end
    ns.DropdownMenu(raidButton, function(root)
        root:CreateTitle(ns.L("Select raid"))
        local function Option(name)
            root:CreateRadio(ns.L(name or "General"), function() return List.TargetRaid() == name end, function()
                if InCombatLockdown() then return end
                List.SetTargetRaid(name)
                page = 1
                Refresh()
            end)
        end
        Option(nil)
        for _, raid in ipairs(RT.Raids) do Option(raid.name) end
    end)
end

local function ProfileMenu(button)
    if InCombatLockdown() then return end
    local p = List.Profile()
    ns.DropdownMenu(button, function(root)
        root:CreateTitle(ns.L("Shopping profile"))
        for i, name in ipairs(List.modes) do
            root:CreateRadio(ns.L(name), function() return p.mode == i end, function()
                List.SetShopping("mode", i)
                Refresh()
            end)
        end
    end)
end

local function RoleMenu(button)
    if InCombatLockdown() then return end
    local p = List.Profile()
    ns.DropdownMenu(button, function(root)
        local function Set(key, value)
            List.SetShopping(key, value)
            Refresh()
        end
        root:CreateTitle(ns.L("Specialization"))
        root:CreateRadio(ns.L("Auto") .. " - " .. ns.L(p.names[p.detected] or "Unknown"),
            function() return not p.tree end, function() Set("tree") end)
        for i, name in ipairs(p.names) do
            root:CreateRadio(ns.L(name), function() return p.tree == i end, function() Set("tree", i) end)
        end
        root:CreateTitle(ns.L("Shopping role"))
        root:CreateRadio(ns.L("Use specialization"), function() return not p.override end, function() Set("role") end)
        for _, role in ipairs({ "strength", "agility", "caster", "healer", "tank" }) do
            root:CreateRadio(ns.L(List.roles[role]), function() return p.override == role end, function() Set("role", role) end)
        end
    end)
end

local function Card(i, label, ready)
    local cell = ns.Solid(window, "BACKGROUND", T.accent, 0.09)
    Parts.Tint(cell, T.accent, 0.16, 0.055)
    local value = ns.Font(window, 15, nil, T.fg, true)
    local caption = ns.Font(window, W.SMALL_SIZE, nil, T.muted)
    caption:SetText(ns.L(label))
    for _, text in ipairs({ value, caption }) do
        text:SetJustifyH("CENTER")
        text:SetWordWrap(false)
    end
    cards[i] = { shop = label, ready = ready, box = cell, value = value, caption = caption }
end

local function Layout()
    local width = window:GetWidth() - PAD * 2
    LayoutRows(lineCount)
    summary:SetWidth(width - 152 - GAP * 2)
    LayoutCards(width)
    status:SetWidth(width - 158)
    for _, row in ipairs(rows) do row:SetWidth(width) end
end

function ns.RaidShoppingWanted(id)
    if shopping and window and window:IsShown() and wanted and wanted.id == id and not wanted.warning then
        return wanted.buy
    end
end

local function Bought(id, count)
    if not List.On() or InCombatLockdown() then return end
    local relevant = false
    for _, entry in ipairs(List.Entries()) do
        for _, item in ipairs(List.Items(entry)) do
            if item == id then relevant = true; break end
        end
        if relevant then break end
    end
    if not relevant then return end
    wanted = nil
    Ready.Bought(id, count, RT.Settings.Get("raidListStored") and List.Mail())
    if shopping then Changed() end
end

local skipped = {}
local selectionRole, selectionTree
local reasons = {
    health = "Adds health to help absorb incoming damage.",
    armor = "Adds armor to reduce physical damage.",
    protectionScroll = "Adds armor for physical damage mitigation.",
    strength = "Favors Strength for melee damage.",
    strengthScroll = "Adds Strength for melee attacks.",
    agility = "Adds Agility for physical attacks and defense.",
    agilityScroll = "Adds Agility for physical attacks.",
    attackPower = "Boosts physical attack power.",
    intellect = "Adds Intellect for a larger mana pool.",
    intellectScroll = "Adds Intellect for a larger mana pool.",
    healingElixir = "Improves healing output.",
    mageblood = "Restores mana during longer fights.",
    manaOil = "Favors mana recovery while healing.",
    wizardOil = "Adds a weapon buff for spellcasting.",
    stones = "Matches a physical weapon buff to your main hand.",
    spell = "Improves spell damage.",
}

local function Reason(change)
    if not change.new then return ns.L("Outside the selected spec's preset.") end
    return ns.L(reasons[List.Group(change.new)] or "Boosts the damage school used by this spec.")
end

local function ItemEnter(cell)
    if cell.itemID and not InCombatLockdown() then
        GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(cell.itemID)
        GameTooltip:Show()
    end
end

local function ItemLeave(cell)
    if GameTooltip:IsOwned(cell) then GameTooltip:Hide() end
end

local function ToggleChange(button)
    if InCombatLockdown() then return end
    local index = button.index
    skipped[index] = not skipped[index] or nil
    button.view:Redraw()
end

local function Comparison(view)
    local row = CreateFrame("Frame", nil, view)
    local toggle = CreateFrame("Button", nil, row)
    row.toggle, toggle.view = toggle, view
    toggle:SetPoint("TOPLEFT", 0, -17)
    toggle:SetSize(28, 28)
    toggle:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    toggle:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
    toggle.tick = toggle:CreateTexture(nil, "ARTWORK")
    toggle.tick:SetAllPoints()
    toggle.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    toggle:SetScript("OnClick", ToggleChange)
    row.arrow = row:CreateTexture(nil, "ARTWORK")
    row.arrow:SetTexture(ns.MEDIA .. "chevron.tga")
    row.arrow:SetSize(16, 16)
    row.arrow:SetVertexColor(T.accent.r, T.accent.g, T.accent.b)
    row.reason = W.Label(row, W.SMALL_SIZE, T.muted)
    row.reason:SetPoint("TOPLEFT", 33, -65)
    row.reason:SetPoint("TOPRIGHT", -3, -65)
    row.reason:SetWordWrap(false)
    for i = 1, 2 do
        local cell = CreateFrame("Frame", nil, row)
        cell:SetPoint("TOPLEFT", i == 1 and row or row[1], i == 1 and "TOPLEFT" or "TOPRIGHT", i == 1 and 30 or 26, 0)
        if i == 1 then row.arrow:SetPoint("LEFT", cell, "RIGHT", 5, 0) end
        cell:EnableMouse(true)
        cell:SetScript("OnEnter", ItemEnter)
        cell:SetScript("OnLeave", ItemLeave)
        cell:SetScript("OnHide", ItemLeave)
        cell:SetHeight(62)
        ns.Solid(cell, "BACKGROUND", i == 1 and T.fg or T.accent, i == 1 and 0.04 or 0.1):SetAllPoints()
        cell.icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon:SetPoint("LEFT", 7, 0)
        cell.icon:SetSize(30, 30)
        for j = 1, 3 do
            local text = W.Label(cell, j == 1 and W.BODY_SIZE or W.SMALL_SIZE,
                j == 1 and (i == 1 and T.fg or T.accent) or T.muted)
            text:SetPoint("TOPLEFT", 44, -5 - (j - 1) * 18)
            text:SetPoint("TOPRIGHT", -4, -5 - (j - 1) * 18)
            text:SetWordWrap(false)
            cell[j] = text
        end
        row[i] = cell
    end
    return row
end

local function PaintSide(cell, entry, line, packed, empty)
    local stock = line and line.collect and line.collect[1]
    local id = line and line.id or stock and stock.id or packed or entry and entry.item
    cell.itemID = id
    cell.icon:SetShown(id ~= nil)
    if id then cell.icon:SetTexture(C_Item.GetItemIconByID(id) or 134400) end
    cell[1]:SetText(entry and ("%d x %s"):format(List.Need(entry), ns.L(entry.name)) or ns.L(empty))
    cell[2]:SetText(id and ItemName(id) or "")
    local cost = ""
    if entry then
        if not line then cost = ns.L("Packed")
        elseif line.buy == 0 then cost = ns.L("Collect")
        elseif not line.id then cost = ns.L("No usable match")
        else cost = ns.L("Buy %d  %s"):format(line.buy, line.cost and Parts.Coins(line.cost) or ns.L("No price")) end
    end
    cell[3]:SetText(cost)
end

local function PaintComparison(row, change, before, after, oldPacked, newPacked)
    local width = math.floor((row:GetWidth() - 60) / 2)
    row.toggle.index = change.index
    row.toggle.tick:SetShown(change.accepted)
    row[2]:SetAlpha(change.accepted and 1 or 0.48)
    row.arrow:SetAlpha(change.accepted and 1 or 0.3)
    row.reason:SetText(change.accepted and Reason(change) or ns.L("Skipped. This change will stay out of the copy."))
    row[1]:SetWidth(width)
    row[2]:SetWidth(width)
    PaintSide(row[1], change.old, before, oldPacked, "New addition")
    PaintSide(row[2], change.new, after, newPacked, "Removed from copy")
    return 84
end

local function Index(plan)
    local lines = {}
    for _, line in ipairs(plan.lines) do lines[line.entry] = line end
    return lines
end

local function SuccessCard(view)
    local row = CreateFrame("Frame", nil, view)
    local fill = ns.Solid(row, "BACKGROUND", GREEN, 0.12)
    Parts.Tint(fill, GREEN, 0.18, 0.05)
    fill:SetPoint("TOPLEFT")
    fill:SetPoint("BOTTOMRIGHT", 0, 5)
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    icon:SetSize(29, 29)
    icon:SetPoint("LEFT", 12, 2)
    local title = W.Label(row, 17, GREEN)
    title:SetPoint("TOPLEFT", 52, -8)
    title:SetText(ns.L("Your list is optimized"))
    row.detail = W.Label(row, W.SMALL_SIZE, T.fg)
    row.detail:SetPoint("TOPLEFT", 52, -30)
    row.detail:SetPoint("TOPRIGHT", -8, -30)
    row.detail:SetWordWrap(false)
    return row
end

local function PaintSuccess(row, name)
    row.detail:SetText(ns.L("Matches %s. No changes needed."):format(name))
    return 58
end

local function SupplyPair(view)
    local row = CreateFrame("Frame", nil, view)
    for i = 1, 2 do
        local cell = CreateFrame("Frame", nil, row)
        cell:SetPoint("TOPLEFT", i == 1 and row or row[1], i == 1 and "TOPLEFT" or "TOPRIGHT", i == 1 and 0 or 6, 0)
        cell:SetHeight(33)
        ns.Solid(cell, "BACKGROUND", T.fg, 0.045):SetAllPoints()
        cell.icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon:SetSize(26, 26)
        cell.icon:SetPoint("LEFT", 4, 0)
        cell.nameText = W.Label(cell, 12, T.fg)
        cell.detail = W.Label(cell, W.SMALL_SIZE, T.muted)
        for j, label in ipairs({ cell.nameText, cell.detail }) do
            local y = j == 1 and -2 or -17
            label:SetPoint("TOPLEFT", 36, y)
            label:SetPoint("TOPRIGHT", -4, y)
            label:SetWordWrap(false)
        end
        cell:EnableMouse(true)
        cell:SetScript("OnEnter", ItemEnter)
        cell:SetScript("OnLeave", ItemLeave)
        cell:SetScript("OnHide", ItemLeave)
        row[i] = cell
    end
    return row
end

local function Supply(cell, entry, line, packed)
    cell:SetShown(entry ~= nil)
    if not entry then return end
    local stock = line and line.collect and line.collect[1]
    local id = packed or line and line.id or stock and stock.id or entry.item
    cell.itemID = id
    cell.icon:SetTexture(id and C_Item.GetItemIconByID(id) or 134400)
    local fallback = entry.name and ns.L(entry.name) or ns.L("Unknown")
    cell.nameText:SetText(id and ItemName(id, fallback) or fallback)
    local text
    if not line then
        text = ns.Color(GREEN, ns.L("%d/%d packed"):format(List.Need(entry), List.Need(entry)))
    elseif line.buy > 0 then
        text = line.id and ns.L("Buy %d  %s"):format(line.buy, line.cost and Parts.Coins(line.cost) or ns.L("No price"))
            or ns.L("No usable match")
        if line.warning then text = ns.L("Review") .. "    " .. text end
    else
        text = ns.L("Collect")
    end
    if line and stock then
        for _, item in ipairs(line.collect) do
            text = text .. ("    %s %d"):format(Place(item.place), item.count)
        end
    end
    cell.detail:SetText(text)
end

local function PaintPair(row, entries, index, lines, packed)
    local width = math.floor((row:GetWidth() - 6) / 2)
    for i = 1, 2 do
        local entry = entries[index + i - 1]
        row[i]:SetWidth(width)
        Supply(row[i], entry, lines[entry], packed[entry])
    end
    return 36
end

local function Optimized(view, name, entries, plan)
    view:Add("success", name)
    view:Add("metrics", "Packed", plan.packed .. "/" .. plan.count, "Remaining", #plan.lines,
        plan.unknown > 0 and "Priced subtotal" or "Estimate", Parts.Coins(plan.total))
    if plan.unknown > 0 then view:Note(ns.L("Unpriced lines: %d"):format(plan.unknown)) end
    view:Section("Current consumables")
    local lines = Index(plan)
    for i = 1, #entries, 2 do view:Add("supplies", entries, i, lines, plan.packedItems) end
end

local function DrawPreview(view)
    view:Clear()
    proposal = nil
    if InCombatLockdown() or not List.On() then return end
    local lists, current = List.Lists()
    local list = lists[current]
    local mail = RT.Settings.Get("raidListStored") and List.Mail()
    local before = Ready.Plan(list.entries, mail, picks, false, Request)
    local p = before.profile
    local tree = p.tree or p.detected
    if p.role ~= selectionRole or tree ~= selectionTree then
        wipe(skipped)
        selectionRole, selectionTree = p.role, tree
    end
    local result = List.Optimize(list.entries, p, skipped)
    local spec = ns.L(p.names[p.tree or p.detected] or "Unknown")
    local name = spec .. " - " .. ns.L(List.roles[p.role])
    preview.subtitle:SetText(list.name .. "    /    " .. name .. "    /    " .. ns.L(List.modes[p.mode]))
    saveButton:SetShown(#result.changes > 0)
    if #result.changes == 0 then
        saveButton:SetEnabled(false)
        Optimized(view, name, list.entries, before)
        view:Fit({})
        return
    end
    local after = Ready.Plan(result.entries, mail, nil, false, Request)
    local diff = before.total - after.total
    local partial = before.unknown > 0 or after.unknown > 0
    local amount = Parts.Coins(math.abs(diff))
    if not partial and diff ~= 0 then amount = ns.Color(diff > 0 and GREEN or RED, amount) end
    view:Add("metrics", "Current estimate", Parts.Coins(before.total), "Selected estimate", Parts.Coins(after.total),
        partial and "Unpriced lines" or diff < 0 and "Extra cost" or "Savings",
        partial and (before.unknown .. " / " .. after.unknown) or amount)
    if partial then view:Note("Estimates exclude unpriced items. Counts show current / selected.") end
    if next(picks) then view:Note("The copy uses your shopping profile. Temporary item picks apply only to the current estimate.") end
    view:Note(ns.L("%d/%d changes selected. Your original stays in Raid List."):format(result.selected, #result.changes))
    if result.full then view:Note("The copy exceeds 100 entries. Shorten the source list first.")
    elseif not List.CanAddList() then view:Note("You have as many lists as you can keep. Delete one first.")
    elseif result.selected > 0 then
        result.name = name
        result.source = list
        result.profile = p
        proposal = result
    end
    view:Section("Current list     /     Optimized copy")
    local old, new = Index(before), Index(after)
    local all = next(skipped) and Ready.Plan(result.suggested, mail, nil, false, Request)
    local suggested = all and Index(all)
    for _, change in ipairs(result.changes) do
        local prices = change.accepted and new or suggested
        local packed = change.accepted and after.packedItems or all.packedItems
        view:Add("comparison", change, old[change.old], prices[change.new],
            before.packedItems[change.old], packed[change.new])
    end
    saveButton:SetEnabled(proposal ~= nil)
    saveButton:SetAlpha(proposal and 1 or 0.45)
    view:Fit({})
end

local function SaveCopy()
    if not proposal or InCombatLockdown() then return end
    local selection = proposal
    ns.PromptText("Name your new list", selection.name, List.LIST_NAME_MAX, function(text)
        if InCombatLockdown() or not preview:IsShown() or not List.On() then return end
        local lists, current = List.Lists()
        local p, old = List.Profile(), selection.profile
        if lists[current] ~= selection.source or p.role ~= old.role or p.mode ~= old.mode
            or (p.tree or p.detected) ~= (old.tree or old.detected) then
            preview:Present()
            return RT.Print(ns.L("Shopping settings changed. Review the updated copy."))
        end
        local name = List.ReadName(text)
        if not name then return RT.Print(ns.L("Enter a list name.")) end
        if List.Find(name) then return RT.Print(ns.L("That name is already in use. Choose another.")) end
        if not List.New(name, selection.entries) then
            return RT.Print(ns.L("You have as many lists as you can keep. Delete one first."))
        end
        preview:Hide()
    end, "Save new list")
end

local function Optimize()
    if not shopping or InCombatLockdown() or not List.On() then return end
    if not preview then
        local kinds = ns.Shared.View.NewKinds()
        kinds.success = { New = SuccessCard, Set = PaintSuccess }
        kinds.supplies = { New = SupplyPair, Set = PaintPair }
        kinds.comparison = { New = Comparison, Set = PaintComparison }
        preview = ns.Shared.View.Report("raidShoppingPreview", "Optimize for My Spec", "Smart Shopping", RT.LIST_PAGE,
            DrawPreview, { { "Cancel", function() preview:Hide() end } }, kinds, { width = 688, height = 516 })
        saveButton = ns.Button(preview, "Save new list", 148, BUTTON, SaveCopy)
        ns.PrimaryButton(saveButton)
        saveButton:SetPoint("TOPRIGHT", -St.CONTENT_INSET, -St.WINDOW_HEADER - St.CONTENT_INSET)
        preview:HookScript("OnHide", function() proposal = nil; wipe(skipped) end)
    end
    wipe(skipped)
    preview:Present()
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, "raidReadyWindow", nil, true)
    window.backdrop:Card(GAP, St.WINDOW_HEADER + GAP, GAP, St.WINDOW_FOOTER + GAP)
    Parts.TitleBar(window, "Raid Ready", "Your current Raid List", RT.LIST_PAGE)
    Parts.FooterBrand(window, RT.LIST_PAGE)
    readyTab = W.Button(window, "Raid Ready", false, function() Select(false) end)
    readyTab:SetPoint("TOPLEFT", PAD, -St.WINDOW_HEADER - PAD)
    shopTab = W.Button(window, "Smart Shopping", false, function() Select(true) end)
    shopTab:SetPoint("LEFT", readyTab, "RIGHT", GAP, 0)
    raidButton = ns.Button(window, "Select raid", 202, BUTTON, RaidMenu)
    raidButton:SetPoint("LEFT", shopTab, "RIGHT", GAP, 0)
    passedButton = ns.Button(window, "Passed checks", 152, BUTTON, function()
        showPassed, page = not showPassed, 1
        Refresh()
    end)
    passedButton:SetPoint("TOPRIGHT", -PAD, -TOP + BUTTON)
    optimizeButton = ns.Button(window, "Optimize for My Spec", 178, BUTTON, Optimize)
    optimizeButton:SetPoint("LEFT", shopTab, "RIGHT", GAP, 0)
    local edit = W.Button(window, "Raid List", false, List.Show)
    edit:SetPoint("TOPRIGHT", -PAD, -St.WINDOW_HEADER - PAD)
    readyFill = ns.Solid(window, "BACKGROUND", GREEN, 0.14)
    Parts.Tint(readyFill, GREEN, 0.22, 0.05)
    readyFill:SetPoint("TOPLEFT", PAD, -TOP + BUTTON)
    readyFill:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -PAD, -TOP)
    readyFill:Hide()
    summary = W.Label(window, W.BODY_SIZE, T.accent)
    summary:SetPoint("TOPLEFT", PAD + GAP, -TOP + BUTTON - 4)
    modeButton = ns.Button(window, "Balanced", 150, BUTTON, function() ProfileMenu(modeButton) end)
    modeButton:SetPoint("TOPLEFT", PAD, -TOP + BUTTON)
    roleButton = ns.Button(window, "Specialization", 212, BUTTON, function() RoleMenu(roleButton) end)
    roleButton:SetPoint("LEFT", modeButton, "RIGHT", GAP, 0)
    marketButton = ns.Button(window, "Search next", 116, BUTTON, function()
        if nextBuy and shopping and ns.Market and ns.Market.Window.Covering() then
            Click({ line = nextBuy }, "LeftButton")
        end
    end)
    marketButton:SetPoint("TOPRIGHT", -PAD, -TOP + BUTTON)
    Card(1, "Packed", "Raid readiness")
    Card(2, "Remaining", "Required fixes")
    Card(3, "Estimate", "Raid supplies packed")
    Card(4, "Unpriced", "Unavailable")
    progress = ns.Solid(window, "ARTWORK", T.accent, 1)
    summary:SetWordWrap(false)
    for i = 1, 20 do
        local row = CreateFrame("Button", nil, window)
        rows[i] = row
        row:SetSize(WIDTH - PAD * 2, ROW)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local band = ns.Solid(row, "BACKGROUND", T.accent, i % 2 == 0 and 0.045 or 0.085)
        band:SetPoint("TOPLEFT")
        band:SetPoint("BOTTOMRIGHT", 0, 2)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetPoint("LEFT", 5, 1)
        row.icon:SetSize(31, 31)
        row.hover = ns.Solid(row, "BACKGROUND", T.accent, 0.19)
        row.hover:SetAllPoints()
        row.hover:Hide()
        row.title = ns.Font(row, W.BODY_SIZE)
        row.title:SetJustifyH("LEFT")
        row.title:SetWordWrap(false)
        row.value = ns.Font(row, W.BODY_SIZE)
        row.value:SetPoint("RIGHT", -7, 1)
        row.value:SetJustifyH("RIGHT")
        row.value:SetWordWrap(false)
        row.detail = W.Label(row, W.SMALL_SIZE, T.muted)
        row.detail:SetPoint("BOTTOMLEFT", 43, GAP + 1)
        row.detail:SetWidth(WIDTH - PAD * 2)
        row.detail:SetWordWrap(false)
        row:SetScript("OnEnter", Enter)
        row:SetScript("OnLeave", Leave)
        row:SetScript("OnClick", Click)
    end
    local bottom = PAD + St.WINDOW_FOOTER
    toList = ns.Button(window, "Add to Shopping List", LIST_WIDTH, BUTTON, ToShoppingList)
    toList:SetPoint("BOTTOMLEFT", PAD, bottom)
    local refresh = W.Button(window, "Refresh", false, Refresh)
    refresh:SetPoint("BOTTOMRIGHT", -PAD, bottom)
    following = ns.Button(window, ">", BUTTON, BUTTON, function() page = page + 1; Refresh() end)
    following:SetPoint("RIGHT", refresh, "LEFT", -GAP, 0)
    previous = ns.Button(window, "<", BUTTON, BUTTON, function() page = math.max(1, page - 1); Refresh() end)
    previous:SetPoint("RIGHT", following, "LEFT", -GAP, 0)
    status = ns.Font(window, W.SMALL_SIZE, nil, T.muted)
    status:SetPoint("BOTTOMLEFT", PAD, bottom + GAP)
    Parts.Resizable(window, "raidReady", 540, HEIGHT - 5 * ROW, Layout, Refresh,
        function() window:SetSize(WIDTH, HEIGHT) end)
    Layout()
    status:SetJustifyH("LEFT")
    if ns.Market and ns.Market.Purchase then ns.Market.Purchase.OnBought(Bought) end
    if ns.AuctionPricesChanged then
        hooksecurefunc(ns, "AuctionPricesChanged", function()
            if shopping then Changed() end
        end)
    end
    window:SetScript("OnEvent", function(self, event, ...)
        if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then Watch() end
        Changed(self, event, ...)
    end)
    window:HookScript("OnHide", function(self)
        self:UnregisterAllEvents()
        if preview then preview:Hide() end
        snapshot, requestedPurchase, wanted = nil, nil, nil
        wipe(requested)
        wipe(picks)
    end)
end

function ns.OpenRaidReady(shop)
    if not List.On() then return RT.Print(ns.L("Turn on the Raid List in Raid Tools first.")) end
    if not window then Build() end
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    Select(shop == true)
end

local function Reset()
    if preview then preview:Hide() end
    wipe(picks)
    page = 1
    Refresh()
end

RT.Listen("RaidListChanged", Reset)
RT.Cooldowns.Listen("SettingsChanged", function(store, key)
    if not shopping and store == "interrupt" and (key == "note" or key == "enabled") then Changed() end
end)
RT.Settings.OnChange(function(key)
    if key == "enabled" or key == "raidList" or key == "raidListStored" then Refresh() end
end)
ns.OnApply(Reset)
