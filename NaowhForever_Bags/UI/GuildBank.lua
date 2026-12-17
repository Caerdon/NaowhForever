-- GuildBank.lua: the guild bank in the bag window's style over the game's faded one: tabs with their access, search, click to deposit and withdraw, gold in and out, the tab and money log, a paced tab sort you can stop, and a saved copy for offline viewing (Bags.GuildBank).
local ns = _G.NaowhForever

local Shared = ns.Shared
local Parts, St = Shared.Parts, Shared.Style
local B = ns.Bags
local S = B.Settings
local C = B.C
local Items, Saved = B.Items, B.Saved

local PAGE = "Bags/Settings"
local POSITION = "bagsGuildWindow"
local SPOT = { "TOPLEFT", 60, -120 }
local HEADER, FOOTER = St.WINDOW_HEADER, St.WINDOW_FOOTER
local SLOTS = 98
local START_W, START_H = 400, 300
local COLUMNS = 14
local TAB_SIZE = 30
local BUTTON_W, BUTTON_H = 64, 22
local LOG_W = 260
local LOG_LINES = 25
local SORT_DELAY = 0.4
local GIVE_UP = 5
local STACK_SIZE = 8
local COPPER_PER_GOLD = 10000
local GOLD_LETTERS = 9
local SLOT_NAME = "NaowhForeverGuildSlot%d"
local PAD_KEYS = { PAD1 = "LeftButton", PAD3 = "RightButton" }
local PAD_HINTS = {
    { keys = { "DIRPAD" }, text = ns.L("Move") },
    { keys = { "PAD1" }, text = ns.L("Pick Up") },
    { keys = { "PAD3" }, text = ns.L("Take") },
    { keys = { "PADLSHOULDER", "PADRSHOULDER" }, text = ns.L("Tabs") },
    { keys = { "PAD2" }, text = ns.L("Back") },
}
local GUILD_BANKER = Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker
local TEXT_TITLE = ns.L("Guild Bank")
local TEXT_SORT = ns.L("Sort")
local TEXT_STOP = ns.L("Stop")
local TEXT_SORT_TIP = ns.L("Sorts this tab a slot at a time. Needs unlimited withdrawals on the tab.")
local TEXT_LOG = ns.L("Log")
local TEXT_LOG_TIP = ns.L("Shows who put in or took out items on this tab, and money.")
local TEXT_DEPOSIT = ns.L("Deposit")
local TEXT_DEPOSIT_TIP = ns.L("Puts gold into the guild bank.")
local TEXT_DEPOSIT_ASK = ns.L("How much gold to put in?")
local TEXT_WITHDRAW = ns.L("Withdraw")
local TEXT_WITHDRAW_TIP = ns.L("Takes gold out of the guild bank, up to what your rank allows today.")
local TEXT_WITHDRAW_ASK = ns.L("How much gold to take out? You can take %s.")
local TEXT_ITEMS = ns.L("Items on this tab")
local TEXT_MONEY_LOG = ns.L("Money")
local TEXT_ITEM_LINE = "%s %s %s%s  %s"
local TEXT_COUNT = " x%d"
local TEXT_MOVED = ns.L("moved")
local TEXT_ACCESS = "%s  -  %s"
local TEXT_LEFT = ns.L("%d withdrawals left today")
local TEXT_NO_LEFT = ns.L("no withdrawals left today")
local TEXT_UNLIMITED = ns.L("unlimited withdrawals")
local TEXT_DEPOSIT_ONLY = ns.L("deposit only")
local TEXT_NO_ACCESS = ns.L("You can't see this tab with your guild rank.")
local TEXT_NO_TABS = ns.L("Your guild hasn't bought a bank tab yet.")
local TEXT_NO_SORT = ns.L("You need unlimited withdrawals on this tab to sort it.")
local TEXT_LOG_LINE = "%s %s %s  %s"
local TEXT_MONEY = ns.L("%s in the bank")
local TEXT_TAB = ns.L("Tab %d")
local TEXT_DAYS = ns.L("%dd ago")
local TEXT_HOURS = ns.L("%dh ago")
local DAYS_PER_MONTH, DAYS_PER_YEAR = 30, 365
local LOG_WORDS = { deposit = ns.L("put in"), withdraw = ns.L("took"), repair = ns.L("repaired for"),
    withdrawForTab = ns.L("bought a tab for"), buyTab = ns.L("bought a tab for"), depositSummary = ns.L("put in") }
local EVENTS = { "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_ITEM_LOCK_CHANGED", "GUILDBANK_UPDATE_TABS",
    "GUILDBANK_UPDATE_MONEY", "GUILDBANKLOG_UPDATE" }

local window, grid, tabs, sortButton, logButton, depositButton, withdrawButton, log, listener, note
local buttons, tabButtons = {}, {}
local open, closing, queued, arrived = false, false, false, false
local sorting

local Guild = {}
B.GuildBank = Guild

local function Tab()
    return GetCurrentGuildBankTab() or 1
end

local function Link(slot)
    return GetGuildBankItemLink(Tab(), slot)
end

local function SlotEnter(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetGuildBankItem(Tab(), button:GetID())
    GameTooltip:Show()
end

local function SlotClick(button, mouse)
    local slot = button:GetID()
    if HandleModifiedItemClick(Link(slot)) then return end
    if mouse == "RightButton" then return AutoStoreGuildBankItem(Tab(), slot) end
    PickupGuildBankItem(Tab(), slot)
end

local function SlotDrag(button)
    PickupGuildBankItem(Tab(), button:GetID())
end

local function NewSlot(slot)
    local button = CreateFrame("ItemButton", SLOT_NAME:format(slot), grid)
    button:SetID(slot)
    button.padSecure, button.padHints = PAD_KEYS, PAD_HINTS
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", SlotClick)
    button:SetScript("OnEnter", SlotEnter)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("OnDragStart", SlotDrag)
    button:SetScript("OnReceiveDrag", SlotDrag)
    button.bg = button:CreateTexture(nil, "BACKGROUND")
    button.bg:SetAllPoints()
    return button
end

local function Save(tab, name, icon)
    local key = Saved.GuildKey()
    if not key then return end
    local items = {}
    for slot = 1, SLOTS do
        local link = GetGuildBankItemLink(tab, slot)
        if link then
            local _, count = GetGuildBankItemInfo(tab, slot)
            items[slot] = Saved.Entry(link, count)
        end
    end
    Saved.PutGuildTab(key, tab, { name = name, icon = icon, items = items })
    Saved.Guild(key, true).money = GetGuildBankMoney()
end

local function ShowTab(i)
    SetCurrentGuildBankTab(i)
    QueryGuildBankTab(i)
    Guild.Draw()
end

local function DrawTabs()
    local n = GetNumGuildBankTabs()
    for i = 1, n do
        local button = tabButtons[i]
        if not button then
            button = CreateFrame("Button", nil, tabs)
            button:SetSize(TAB_SIZE, TAB_SIZE)
            button.icon = button:CreateTexture(nil, "ARTWORK")
            button.icon:SetAllPoints()
            button.edge = CreateFrame("Frame", nil, button)
            button.edge:SetAllPoints()
            ns.Border(button.edge, ns.THEME.accent)
            button:SetScript("OnClick", function() ShowTab(i) end)
            button:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText((GetGuildBankTabInfo(i)) or TEXT_TAB:format(i))
                GameTooltip:Show()
            end)
            button:SetScript("OnLeave", GameTooltip_Hide)
            button:SetPoint("LEFT", tabs, "LEFT", (i - 1) * (TAB_SIZE + C.BAR_GAP), 0)
            tabButtons[i] = button
        end
        local _, icon, viewable = GetGuildBankTabInfo(i)
        button.icon:SetTexture(icon)
        button.icon:SetDesaturated(not viewable)
        button:SetEnabled(viewable == true)
        button.edge:SetShown(i == Tab())
        button:Show()
    end
    for i = n + 1, #tabButtons do tabButtons[i]:Hide() end
end

local function Page(dir)
    local n = GetNumGuildBankTabs() or 0
    local i = Tab()
    for _ = 1, n do
        i = (i - 1 + dir) % n + 1
        if select(3, GetGuildBankTabInfo(i)) then return ShowTab(i) end
    end
end

local function Access(name, canDeposit, left)
    local access
    if left and left > 0 then
        access = TEXT_LEFT:format(left)
    elseif left and left < 0 then
        access = TEXT_UNLIMITED
    elseif canDeposit then
        access = TEXT_DEPOSIT_ONLY
    else
        access = TEXT_NO_LEFT
    end
    return TEXT_ACCESS:format(name or TEXT_TAB:format(Tab()), access)
end

local function CanTake()
    local limit = GetGuildBankWithdrawMoney() or 0
    if not CanWithdrawGuildBankMoney() then return 0 end
    local money = GetGuildBankMoney() or 0
    if limit < 0 then return money end
    return math.min(limit, money)
end

function Guild.Draw()
    queued = false
    if not (window and window:IsShown()) then return end
    DrawTabs()
    local tab, step = Tab(), B.Grid.Step()
    local name, icon, viewable, canDeposit, _, left = GetGuildBankTabInfo(tab)
    local bought = GetNumGuildBankTabs() or 0
    window.subtitle:SetText(bought > 0 and viewable and Access(name, canDeposit, left) or "")
    note:SetText(bought == 0 and TEXT_NO_TABS or not viewable and TEXT_NO_ACCESS or "")
    withdrawButton:SetEnabled(CanTake() > 0)
    grid:SetShown(bought > 0 and viewable == true)
    for slot = 1, SLOTS do
        local button = buttons[slot] or NewSlot(slot)
        buttons[slot] = button
        B.Button.Size(button)
        B.Button.Theme(button)
        local col, row = (slot - 1) % COLUMNS, math.floor((slot - 1) / COLUMNS)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", grid, "TOPLEFT", col * step, -row * step)
        local texture, count, locked, _, quality = GetGuildBankItemInfo(tab, slot)
        SetItemButtonTexture(button, texture)
        SetItemButtonCount(button, count or 0)
        SetItemButtonDesaturated(button, locked)
        local link = texture and Link(slot)
        button:SetItemButtonQuality(quality, link)
        local f = link and B.matcher and Items.FromLink(link, count)
        button:SetAlpha(B.matcher and not (f and B.matcher(f)) and C.DIM_ALPHA or 1)
        button:Show()
    end
    local width = B.Grid.Width(COLUMNS)
    grid:SetSize(width, B.Grid.Height(SLOTS / COLUMNS))
    window:SetSize(width + 2 * C.PAD, HEADER + C.TOOL_H + grid:GetHeight() + 2 * C.PAD + FOOTER)
    window.note.text:SetText(TEXT_MONEY:format(Parts.Coins(GetGuildBankMoney())))
    window.note:SetWidth(math.max(1, math.ceil(window.note.text:GetStringWidth())))
    sortButton.label:SetText(sorting and TEXT_STOP or TEXT_SORT)
    if viewable and arrived then Save(tab, name, icon) end
    arrived = false
end

local function DrawSoon()
    if queued then return end
    queued = true
    C_Timer.After(0, Guild.Draw)
end

local function CanSort()
    local _, _, viewable, canDeposit, withdrawals = GetGuildBankTabInfo(Tab())
    return viewable and canDeposit and (withdrawals == nil or withdrawals < 0 or IsGuildLeader())
end

local function Order(a, b)
    if a.class ~= b.class then return a.class < b.class end
    if a.quality ~= b.quality then return a.quality > b.quality end
    if a.link ~= b.link then return a.link < b.link end
    return a.count > b.count
end

local function Plan(tab)
    local items, targets, have = {}, {}, {}
    for slot = 1, SLOTS do
        local link = GetGuildBankItemLink(tab, slot)
        have[slot] = link
        if link then
            local _, count, _, _, quality = GetGuildBankItemInfo(tab, slot)
            local _, _, _, _, _, class = C_Item.GetItemInfoInstant(link)
            items[#items + 1] = { link = link, count = count or 1, quality = quality or 0, class = class or 99 }
        end
    end
    table.sort(items, Order)
    for i, item in ipairs(items) do targets[i] = item.link end
    return targets, have
end

local function Locked(tab)
    for slot = 1, SLOTS do
        if select(3, GetGuildBankItemInfo(tab, slot)) then return true end
    end
    return GetCursorInfo() ~= nil
end

local function MergeOne(tab)
    local partial = {}
    for slot = 1, SLOTS do
        local link = GetGuildBankItemLink(tab, slot)
        if link then
            local _, count = GetGuildBankItemInfo(tab, slot)
            local max = select(STACK_SIZE, C_Item.GetItemInfo(link)) or 1
            if count < max then
                local into = partial[link]
                if into then
                    local room = max - select(2, GetGuildBankItemInfo(tab, into))
                    if count > room then
                        SplitGuildBankItem(tab, slot, room)
                    else
                        PickupGuildBankItem(tab, slot)
                    end
                    PickupGuildBankItem(tab, into)
                    return true
                end
                partial[link] = slot
            end
        end
    end
    return false
end

local function MoveOne(tab)
    local targets, have = Plan(tab)
    for slot = 1, SLOTS do
        local want = targets[slot]
        if have[slot] ~= want and want then
            for from = slot + 1, SLOTS do
                if have[from] == want and targets[from] ~= want then
                    PickupGuildBankItem(tab, from)
                    PickupGuildBankItem(tab, slot)
                    return true
                end
            end
        end
    end
    return false
end

local function SortStep()
    local job = sorting
    if not job or not open or InCombatLockdown() or Tab() ~= job.tab then
        sorting = nil
        return DrawSoon()
    end
    if Locked(job.tab) then
        if GetTime() - job.waited > GIVE_UP then
            sorting = nil
            return DrawSoon()
        end
        return C_Timer.After(SORT_DELAY, SortStep)
    end
    job.waited = GetTime()
    local moved
    if job.merging then
        moved = MergeOne(job.tab)
        if not moved then job.merging = false end
        moved = true
    else
        moved = MoveOne(job.tab)
    end
    if moved then return C_Timer.After(SORT_DELAY, SortStep) end
    sorting = nil
    DrawSoon()
end

local function Sort()
    if sorting then
        sorting = nil
        return DrawSoon()
    end
    if not CanSort() then return ns.Print(TEXT_NO_SORT) end
    sorting = { tab = Tab(), merging = true, waited = GetTime() }
    DrawSoon()
    SortStep()
end

local function LogWord(kind)
    return LOG_WORDS[kind] or kind or ""
end

local function Ago(years, months, days, hours)
    local total = (days or 0) + (months or 0) * DAYS_PER_MONTH + (years or 0) * DAYS_PER_YEAR
    return total > 0 and TEXT_DAYS:format(total) or TEXT_HOURS:format(hours or 0)
end

local function DrawLog()
    if not (log and log:IsShown()) then return end
    local lines = { TEXT_ITEMS }
    local tab = Tab()
    local items = GetNumGuildBankTransactions(tab) or 0
    for i = items, math.max(1, items - LOG_LINES + 1), -1 do
        local kind, name, link, count, _, _, years, months, days, hours = GetGuildBankTransaction(tab, i)
        local word = kind == "move" and TEXT_MOVED or LogWord(kind)
        local amount = (count or 1) > 1 and TEXT_COUNT:format(count) or ""
        lines[#lines + 1] = TEXT_ITEM_LINE:format(name or "?", word, link or "?", amount,
            Ago(years, months, days, hours))
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = TEXT_MONEY_LOG
    local n = GetNumGuildBankMoneyTransactions() or 0
    for i = n, math.max(1, n - LOG_LINES + 1), -1 do
        local kind, name, amount, years, months, days, hours = GetGuildBankMoneyTransaction(i)
        lines[#lines + 1] = TEXT_LOG_LINE:format(name or "?", LogWord(kind), Parts.Coins(amount or 0),
            Ago(years, months, days, hours))
    end
    log.text:SetText(table.concat(lines, "\n"))
    log:SetHeight(log.text:GetStringHeight() + 2 * C.PAD)
end

local function ToggleLog()
    if not log then
        log = CreateFrame("Frame", nil, window)
        log:SetPoint("TOPLEFT", window, "TOPRIGHT", C.BAR_GAP, 0)
        log:SetWidth(LOG_W)
        Parts.Backdrop(log):Paint(1)
        ns.Border(log, St.BORDER_RGB)
        log.text = ns.Font(log, St.SMALL_SIZE, nil, ns.THEME.fg)
        log.text:SetPoint("TOPLEFT", C.PAD, -C.PAD)
        log.text:SetWidth(LOG_W - 2 * C.PAD)
        log.text:SetJustifyH("LEFT")
        log:Hide()
    end
    log:SetShown(not log:IsShown())
    if log:IsShown() then
        QueryGuildBankLog(Tab())
        QueryGuildBankLog(MAX_GUILDBANK_TABS + 1)
        DrawLog()
    end
end

local function Gold(text)
    local gold = tonumber((text or ""):gsub("[%s,]", ""):match("[%d%.]+"))
    return gold and math.floor(gold * COPPER_PER_GOLD) or 0
end

local function Deposit()
    ns.PromptText(TEXT_DEPOSIT_ASK, "", GOLD_LETTERS, function(text)
        local copper = math.min(Gold(text), GetMoney())
        if copper > 0 then DepositGuildBankMoney(copper) end
    end)
end

local function Withdraw()
    local most = CanTake()
    if most <= 0 then return end
    ns.PromptText(TEXT_WITHDRAW_ASK:format(Parts.Coins(most)), "", GOLD_LETTERS, function(text)
        local copper = math.min(Gold(text), CanTake())
        if copper > 0 then WithdrawGuildBankMoney(copper) end
    end)
end

local function OnEvent(_, event)
    if event == "GUILDBANKLOG_UPDATE" then return DrawLog() end
    if event == "GUILDBANKBAGSLOTS_CHANGED" then
        arrived = true
        DrawLog()
    end
    DrawSoon()
end

local function TipEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.tipTitle)
    GameTooltip:AddLine(self.tipText, 1, 1, 1, true)
    GameTooltip:Show()
end

local function OnHide()
    window.events:UnregisterAllEvents()
    sorting = nil
    if log then log:Hide() end
    if open and not closing then CloseGuildBankFrame() end
end

local function OnShow()
    for _, name in ipairs(EVENTS) do window.events:RegisterEvent(name) end
    QueryGuildBankTab(Tab())
    Guild.Draw()
end

local function Build()
    window = Parts.Window(START_W, START_H, POSITION, SPOT)
    window.backdrop:Paint(1)
    B.Themes.Paint(window)
    local close = Parts.TitleBar(window, TEXT_TITLE, "", PAGE)
    sortButton = ns.Button(window, TEXT_SORT, BUTTON_W, BUTTON_H, Sort)
    sortButton:SetPoint("RIGHT", close, "LEFT", -St.BAR_GAP, 0)
    sortButton.tipTitle, sortButton.tipText = TEXT_SORT, TEXT_SORT_TIP
    sortButton:SetScript("OnEnter", TipEnter)
    sortButton:SetScript("OnLeave", GameTooltip_Hide)
    logButton = ns.Button(window, TEXT_LOG, BUTTON_W, BUTTON_H, ToggleLog)
    logButton:SetPoint("RIGHT", sortButton, "LEFT", -C.BAR_GAP, 0)
    logButton.tipTitle, logButton.tipText = TEXT_LOG, TEXT_LOG_TIP
    logButton:SetScript("OnEnter", TipEnter)
    logButton:SetScript("OnLeave", GameTooltip_Hide)
    withdrawButton = ns.Button(window, TEXT_WITHDRAW, BUTTON_W, BUTTON_H, Withdraw)
    withdrawButton:SetPoint("RIGHT", logButton, "LEFT", -C.BAR_GAP, 0)
    withdrawButton.tipTitle, withdrawButton.tipText = TEXT_WITHDRAW, TEXT_WITHDRAW_TIP
    withdrawButton:SetScript("OnEnter", TipEnter)
    withdrawButton:SetScript("OnLeave", GameTooltip_Hide)
    depositButton = ns.Button(window, TEXT_DEPOSIT, BUTTON_W, BUTTON_H, Deposit)
    depositButton:SetPoint("RIGHT", withdrawButton, "LEFT", -C.BAR_GAP, 0)
    depositButton.tipTitle, depositButton.tipText = TEXT_DEPOSIT, TEXT_DEPOSIT_TIP
    depositButton:SetScript("OnEnter", TipEnter)
    depositButton:SetScript("OnLeave", GameTooltip_Hide)
    window.subtitle:SetPoint("RIGHT", depositButton, "LEFT", -St.BAR_GAP, 0)
    Parts.FooterBrand(window, PAGE)
    window.note = Parts.FooterNote(window, "")
    window.padPage = Page
    tabs = CreateFrame("Frame", nil, window)
    tabs:SetHeight(TAB_SIZE)
    tabs:SetPoint("TOPLEFT", C.PAD, -(HEADER + (C.TOOL_H - TAB_SIZE) / 2))
    tabs:SetPoint("RIGHT", window, "RIGHT", -C.PAD, 0)
    grid = CreateFrame("Frame", nil, window)
    grid:SetPoint("TOPLEFT", C.PAD, -(HEADER + C.TOOL_H + C.PAD))
    note = ns.Font(window, St.TEXT_SIZE, nil, ns.THEME.muted)
    note:SetPoint("CENTER", grid, "CENTER")
    window.events = CreateFrame("Frame")
    window.events:SetScript("OnEvent", OnEvent)
    window:HookScript("OnShow", OnShow)
    window:HookScript("OnHide", OnHide)
end

local function Fade()
    if GuildBankFrame then B.Takeover.Fade(GuildBankFrame) end
end

local function OnInteraction(_, event, kind)
    if kind ~= GUILD_BANKER then return end
    if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        open = true
        if not window then Build() end
        window:SetScale(ns.UIScale(window) * S.Get("scale"))
        window:Show()
        C_Timer.After(0, Fade)
    else
        open = false
        if window then
            closing = true
            window:Hide()
            closing = false
        end
    end
end

function Guild.Apply(on)
    if on and GUILD_BANKER then
        if not listener then
            listener = CreateFrame("Frame")
            listener:SetScript("OnEvent", OnInteraction)
        end
        listener:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
        listener:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
    elseif listener then
        listener:UnregisterAllEvents()
        if window then window:Hide() end
    end
end

function Guild.Searched()
    if window and window:IsShown() then DrawSoon() end
end
