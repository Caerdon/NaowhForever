-- RaidReady.lua: read-only preparation and shopping views of the selected Raid List.
local ns = _G.NaowhForever
local RT, T = ns.RaidTools, ns.THEME
local List, Ready, W = RT.RaidList, RT.Ready, RT.UI
local Parts, St = ns.Shared.Parts, ns.Shared.Style
local WIDTH, ROW, LIMIT = 490, 40, 9
local LIST_WIDTH = 140
local PAD, GAP, BUTTON = W.PAD, W.GAP, W.BUTTON_HEIGHT
local TOP = St.WINDOW_HEADER + PAD + BUTTON + GAP + BUTTON + GAP
local HEIGHT = TOP + LIMIT * ROW + PAD * 2 + BUTTON + St.WINDOW_FOOTER
local EVENTS = { "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "GET_ITEM_INFO_RECEIVED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
local CHECK_EVENTS = { "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "QUEST_TURNED_IN",
    "GROUP_ROSTER_UPDATE" }
local window, summary, status, readyTab, shopTab, toList, previous, following
local rows, requested, picks, sent = {}, {}, {}, {}
local shopping, queued, page = false, false, 1

local function ItemName(id)
    local name = C_Item.GetItemNameByID(id)
    if name then return name end
    if not requested[id] then
        requested[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
    return ns.L("Item %d"):format(id)
end

local function Draw(row, line)
    local colour, title, value, detail
    if shopping then
        local entry = line.entry
        title = entry.name and ns.L(entry.name) or ItemName(entry.item)
        detail = ns.L("Bags %d/%d    Bank %d    Mail %d"):format(line.bags, line.need, line.bank, line.mail)
        colour, value = St.TIME_LOW_RGB, ns.L("Collect")
        if line.buy > 0 then
            title = ns.L("Buy %d  %s"):format(line.buy, ItemName(line.id))
            if entry.name then detail = ns.L(entry.name) .. "    " .. detail end
            value = line.cost and Parts.Coins(line.cost) or ns.L("No price")
            colour = T.fg
        end
    else
        title, value = line.name, line.value
        colour = line.ok and St.TIME_OK_RGB or St.TIME_LOW_RGB
    end
    row.line = line
    row.title:SetText(title)
    row.value:SetText(value)
    row.value:SetTextColor(colour.r, colour.g, colour.b)
    row.detail:SetText(detail or "")
    row.title:SetPoint("LEFT", 0, detail and 8 or 0)
    row:Show()
end

local buffRow

local function Refresh()
    if not (window and window:IsShown()) then return end
    if not List.On() then return window:Hide() end
    for _, row in ipairs(rows) do row:Hide() end
    previous:Hide()
    following:Hide()
    if InCombatLockdown() then
        summary:SetText(ns.L("Checks resume after combat."))
        status:SetText("")
        return
    end
    local lists, current = List.Lists()
    local list = lists[current]
    local mail = RT.Settings.Get("raidListStored") and List.Mail()
    local plan = Ready.Plan(list.entries, mail, picks, not shopping)
    buffRow = nil
    local lines = shopping and plan.lines or Ready.Checks(plan)
    local pages = math.max(1, math.ceil(#lines / LIMIT))
    page = math.min(page, pages)
    previous:SetShown(page > 1)
    following:SetShown(page < pages)
    local text = list.name
    if shopping then
        text = text .. "    " .. ns.L("Estimate") .. " " .. Parts.Coins(plan.total)
        if plan.unknown > 0 then text = text .. ns.L(" + %d unpriced"):format(plan.unknown) end
    end
    if pages > 1 then text = text .. ("    %d/%d"):format(page, pages) end
    summary:SetText(text)
    local hint = ns.L("Hover for details. Click Consumables to shop.")
    if shopping then
        hint = ns.L("Click for Market. Right-click to choose an item.")
        if #lines == 0 then hint = ns.L("Everything is packed.") end
        if plan.count == 0 then hint = ns.L("Add items to your Raid List first.") end
    end
    status:SetText(hint)
    for i, row in ipairs(rows) do
        local line = lines[(page - 1) * LIMIT + i]
        if line then
            Draw(row, line)
            if line.buffCheck then buffRow = row end
        end
    end
end

local buffsOnly
local function Deferred()
    queued = false
    if buffsOnly and buffRow and window:IsShown() and not shopping and not InCombatLockdown() then
        Draw(buffRow, Ready.BuffCheck())
    else
        Refresh()
    end
end

local function Changed(_, event, id, success)
    if not (window and window:IsShown()) then return end
    if event == "GET_ITEM_INFO_RECEIVED" then
        if not (success and requested[id]) then return end
        requested[id] = nil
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
    if not shopping and not InCombatLockdown() then
        for _, event in ipairs(CHECK_EVENTS) do window:RegisterEvent(event) end
        window:RegisterUnitEvent("UNIT_AURA", "player")
    end
end

local function Select(shop)
    shopping, page = shop, 1
    W.Choose(readyTab, not shop)
    W.Choose(shopTab, shop)
    toList:SetShown(shop and ns.OpenShoppingList ~= nil)
    Watch()
    Refresh()
end

local function Click(row, button)
    if InCombatLockdown() then return end
    if not shopping then
        if page == 1 and row == rows[1] then Select(true) end
        return
    end
    local line = row.line
    if not line.id then return end
    if button == "RightButton" then
        ns.DropdownMenu(row, function(root)
            local entry = line.entry
            root:CreateRadio(ns.L("Lowest known price"), function() return not picks[entry] end,
                function() picks[entry] = nil; Refresh() end)
            for _, id in ipairs(line.ids) do
                root:CreateRadio(ItemName(id), function() return picks[entry] == id end,
                    function() picks[entry] = id; Refresh() end)
            end
        end)
    elseif ns.Market and ns.Market.PanelsOn() then
        if ns.MarketSearchItem and ns.Market.Window.Covering() then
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
    local wanted, added = {}, 0
    for _, line in ipairs(plan.lines) do
        if line.buy > 0 then wanted[line.id] = (wanted[line.id] or 0) + line.buy end
    end
    for id in pairs(sent) do
        if not wanted[id] then P.Shopping.SetItem(id, 0) end
    end
    wipe(sent)
    local bought = P.Shopping.Have()
    for id, count in pairs(wanted) do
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
        GameTooltip:AddLine(row.detail:GetText(), 1, 1, 1, true)
        for _, item in ipairs(line.collect or {}) do
            local place = item.place == "bank" and ns.L("Bank") or ns.L("Mail")
            GameTooltip:AddLine(("%s  %d x %s"):format(place, item.count, ItemName(item.id)), 1, 1, 1, true)
        end
        if line.price then GameTooltip:AddLine(ns.L("Unit estimate") .. " " .. Parts.Coins(line.price)) end
        GameTooltip:AddLine(ns.L("Estimates use saved prices. Check live listings before buying."), 1, 1, 1, true)
        if RT.Settings.Get("raidListStored") then
            GameTooltip:AddLine(ns.L("Mail is from your last inbox visit."), 1, 1, 1, true)
        else
            GameTooltip:AddLine(ns.L("Mail excluded. Enable Yellow When in Bank or Mail to count it."), 1, 1, 1, true)
        end
    else
        GameTooltip:AddLine(line.value, 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function Leave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, "raidReadyWindow")
    window.backdrop:Card(GAP, St.WINDOW_HEADER + GAP, GAP, St.WINDOW_FOOTER + GAP)
    Parts.TitleBar(window, "Raid Ready", "Your current Raid List", RT.LIST_PAGE)
    Parts.FooterBrand(window, RT.LIST_PAGE)
    readyTab = W.Button(window, "Raid Ready", false, function() Select(false) end)
    readyTab:SetPoint("TOPLEFT", PAD, -St.WINDOW_HEADER - PAD)
    shopTab = W.Button(window, "Smart Shopping", false, function() Select(true) end)
    shopTab:SetPoint("LEFT", readyTab, "RIGHT", GAP, 0)
    local edit = W.Button(window, "Raid List", false, List.Show)
    edit:SetPoint("TOPRIGHT", -PAD, -St.WINDOW_HEADER - PAD)
    toList = ns.Button(window, ns.L("Add to Shopping List"), LIST_WIDTH, BUTTON, ToShoppingList)
    toList:SetPoint("RIGHT", edit, "LEFT", -GAP, 0)
    summary = W.Label(window, W.BODY_SIZE, T.accent)
    summary:SetPoint("TOPLEFT", PAD, -TOP + BUTTON)
    summary:SetWidth(WIDTH - PAD * 2)
    summary:SetWordWrap(false)
    for i = 1, LIMIT do
        local row = CreateFrame("Button", nil, window)
        rows[i] = row
        row:SetPoint("TOPLEFT", PAD, -TOP - ROW * (i - 1))
        row:SetSize(WIDTH - PAD * 2, ROW)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row.hover = ns.Solid(row, "BACKGROUND", T.fg, 0.05)
        row.hover:SetAllPoints()
        row.hover:Hide()
        row.title = ns.Font(row, W.BODY_SIZE)
        row.title:SetWidth(220)
        row.title:SetJustifyH("LEFT")
        row.title:SetWordWrap(false)
        row.value = ns.Font(row, W.BODY_SIZE)
        row.value:SetPoint("RIGHT")
        row.value:SetWidth(230)
        row.value:SetJustifyH("RIGHT")
        row.value:SetWordWrap(false)
        row.detail = W.Label(row, W.SMALL_SIZE, T.muted)
        row.detail:SetPoint("BOTTOMLEFT", 0, GAP)
        row.detail:SetWidth(WIDTH - PAD * 2)
        row.detail:SetWordWrap(false)
        row:SetScript("OnEnter", Enter)
        row:SetScript("OnLeave", Leave)
        row:SetScript("OnClick", Click)
    end
    local bottom = PAD + St.WINDOW_FOOTER
    local refresh = W.Button(window, "Refresh", false, Refresh)
    refresh:SetPoint("BOTTOMRIGHT", -PAD, bottom)
    following = ns.Button(window, ">", BUTTON, BUTTON, function() page = page + 1; Refresh() end)
    following:SetPoint("RIGHT", refresh, "LEFT", -GAP, 0)
    previous = ns.Button(window, "<", BUTTON, BUTTON, function() page = math.max(1, page - 1); Refresh() end)
    previous:SetPoint("RIGHT", following, "LEFT", -GAP, 0)
    status = ns.Font(window, W.SMALL_SIZE, nil, T.muted)
    status:SetPoint("BOTTOMLEFT", PAD, bottom + GAP)
    status:SetWidth(310)
    status:SetJustifyH("LEFT")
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
        buffRow = nil
        wipe(requested)
        wipe(picks)
    end)
end

function ns.OpenRaidReady(shop)
    if not List.On() then return RT.Print(ns.L("Turn on the Raid List in Raid Tools first.")) end
    if not window then Build() end
    window:SetScale(ns.UIScale())
    window:Show()
    window.backdrop:Paint(1)
    Select(shop == true)
end

local function Reset()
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
