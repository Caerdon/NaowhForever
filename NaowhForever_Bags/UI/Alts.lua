-- Alts.lua: the Characters window: any character's bags, bank, keyring, mail or worn gear and any guild bank as last seen, in the same sections, a search across them all, and gold across characters (Bags.Alts).
local ns = _G.NaowhForever

local Shared = ns.Shared
local Parts, St = Shared.Parts, Shared.Style
local Inventory = Shared.Inventory
local B = ns.Bags
local S = B.Settings
local C = B.C
local Items, Categories, Saved = B.Items, B.Categories, B.Saved

local PAGE = "Bags/Settings"
local POSITION = "bagsAltsWindow"
local SPOT = { "CENTER", 0, 0 }
local HEADER, FOOTER = St.WINDOW_HEADER, St.WINDOW_FOOTER
local BUTTON_W, BUTTON_H = 70, 22
local PICK_W = 200
local HEIGHT = 560
local SCROLL_GAP = 4
local SECONDS = { 86400, 3600, 60 }
local UNITS = { ns.L("%dd ago"), ns.L("%dh ago"), ns.L("%dm ago") }
local TEXT_NOW = ns.L("just now")
local TEXT_TITLE = ns.L("Characters")
local TEXT_SEARCH = ns.L("Search everything")
local TEXT_PICK = ns.L("Pick a character")
local TEXT_NONE = ns.L("Nothing seen here yet. Open it once on that character with Bags on.")
local TEXT_FOUND = "%s  %s  %s"
local TEXT_GUILD = ns.L("Guild Bank: %s")
local TEXT_TAB = ns.L("Tab %d")
local TEXT_GOLD = ns.L("Gold")
local TEXT_TOTAL = ns.L("Total")
local PLACES = {
    { key = "bags", text = ns.L("Bags") }, { key = "bank", text = ns.L("Bank") },
    { key = "keyring", text = ns.L("Keyring") }, { key = "mail", text = ns.L("Mail") },
    { key = "worn", text = ns.L("Worn") },
}
local WIDTH = 2 * C.PAD + PICK_W + #PLACES * (BUTTON_W + C.BAR_GAP)

local window, scroll, content, picker, search, empty
local placeButtons, pool, headers = {}, {}, {}
local current, place, guildKey, matcher = nil, "bags", nil, nil
local shownButtons, shownHeaders = 0, 0

local Alts = {}
B.Alts = Alts

local function Ago(at)
    if not at then return "" end
    local gap = time() - at
    for i, unit in ipairs(SECONDS) do
        if gap >= unit then return UNITS[i]:format(math.floor(gap / unit)) end
    end
    return TEXT_NOW
end

local function Entries(list, out)
    if type(list) ~= "table" then return out end
    for key, value in pairs(list) do
        if type(value) == "table" then
            Entries(value, out)
        elseif type(value) == "string" and key ~= "size" then
            out[#out + 1] = value
        end
    end
    return out
end

local function GuildEntries(guild)
    local out = {}
    for _, tab in pairs(guild and guild.tabs or {}) do Entries(tab.items, out) end
    return out
end

local function ItemEnter(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(button.link)
    if button.where then GameTooltip:AddLine(button.where, 1, 1, 1) end
    GameTooltip:Show()
end

local function ItemClick(button)
    if IsModifiedClick("CHATLINK") then
        local _, link = C_Item.GetItemInfo(button.link)
        if link then ChatEdit_InsertLink(link) end
    end
end

local function Item()
    shownButtons = shownButtons + 1
    local button = pool[shownButtons]
    if not button then
        button = CreateFrame("ItemButton", nil, content)
        button:SetScript("OnEnter", ItemEnter)
        button:SetScript("OnLeave", GameTooltip_Hide)
        button:SetScript("OnClick", ItemClick)
        pool[shownButtons] = button
    end
    local size = S.Get("slotSize")
    button:SetSize(size, size)
    return button
end

local function Header(text, left, top)
    shownHeaders = shownHeaders + 1
    local label = headers[shownHeaders]
    if not label then
        label = ns.Font(content, St.SMALL_SIZE, nil, ns.THEME.muted)
        headers[shownHeaders] = label
    end
    label:SetText(text)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", content, "TOPLEFT", left, -top)
    label:Show()
end

local function Paint(button, f, count, where)
    button.link, button.where = f.link, where
    SetItemButtonTexture(button, C_Item.GetItemIconByID(f.id))
    SetItemButtonCount(button, count or 1)
    button:SetItemButtonQuality(f.quality, f.link)
    button:SetAlpha(matcher and not matcher(f) and C.DIM_ALPHA or 1)
    button:Show()
end

local function Facts(entries)
    local list = {}
    for _, entry in ipairs(entries) do
        local link, count = Saved.Split(entry)
        local f = link and Items.FromLink(link, count)
        if f then list[#list + 1] = f end
    end
    return list
end

local function Sections(list, top, where)
    local groups, step = {}, B.Grid.Step()
    local columns = math.max(1, math.floor((content:GetWidth() - 2 * C.PAD + S.Get("spacing")) / step))
    for _, f in ipairs(list) do
        local id = Categories.Of(f)
        groups[id] = groups[id] or {}
        table.insert(groups[id], f)
    end
    for _, cat in ipairs(Categories.Ordered()) do
        local group = groups[cat.id]
        if group then
            Header(Categories.Name(cat.id), C.PAD, top)
            top = top + C.LABEL_H
            for i, f in ipairs(group) do
                local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
                local button = Item()
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", content, "TOPLEFT", C.PAD + col * step, -(top + row * step))
                Paint(button, f, f.count, where)
            end
            top = top + math.ceil(#group / columns) * step + C.SECTION_GAP
        end
    end
    return top
end

local function Begin()
    shownButtons, shownHeaders = 0, 0
end

local function Finish(top)
    for i = shownButtons + 1, #pool do pool[i]:Hide() end
    for i = shownHeaders + 1, #headers do headers[i]:Hide() end
    content:SetHeight(math.max(1, top))
    if shownButtons == 0 then
        local known = guildKey and Saved.Guild(guildKey) or not guildKey and current and current.at and current.at["slots." .. place]
        empty:SetText(matcher and ns.L("No matches. Clear the search or try another item.")
            or known and ns.L("This location was empty at the last visit.") or TEXT_NONE)
    end
    empty:SetShown(shownButtons == 0)
end

local function Label(rec)
    local me = Inventory.Mine()
    if not rec.realm or (me and rec.realm == me.realm) then return rec.name end
    return rec.name .. " - " .. rec.realm
end

local function ShowOne()
    local top = C.PAD
    if guildKey then
        local guild = Saved.Guild(guildKey)
        for tab, data in pairs(guild and guild.tabs or {}) do
            local where = (data.name or TEXT_TAB:format(tab)) .. "  " .. Ago(guild.at)
            Header(where, C.PAD, top)
            top = Sections(Facts(Entries(data.items, {})), top + C.LABEL_H, where)
        end
        return top
    end
    local slots = current and current.slots
    return Sections(Facts(Entries(slots and slots[place], {})), top)
end

local function ShowAll()
    local top = C.PAD
    for _, rec in pairs(Inventory.Chars()) do
        if type(rec.slots) == "table" then
            for _, p in ipairs(PLACES) do
                local list = Facts(Entries(rec.slots[p.key], {}))
                local hits = {}
                for _, f in ipairs(list) do
                    if matcher(f) then hits[#hits + 1] = f end
                end
                if #hits > 0 then
                    local at = rec.at and rec.at["slots." .. p.key]
                    local where = TEXT_FOUND:format(Label(rec), p.text, Ago(at))
                    Header(where, C.PAD, top)
                    top = Sections(hits, top + C.LABEL_H, where)
                end
            end
        end
    end
    for key, guild in pairs(Inventory.Root().guilds) do
        local hits = {}
        for _, f in ipairs(Facts(GuildEntries(guild))) do
            if matcher(f) then hits[#hits + 1] = f end
        end
        if #hits > 0 then
            local where = TEXT_FOUND:format(TEXT_GUILD:format(key), "", Ago(guild.at))
            Header(where, C.PAD, top)
            top = Sections(hits, top + C.LABEL_H, where)
        end
    end
    return top
end

local function Draw()
    if not (window and window:IsShown()) then return end
    Begin()
    Finish(matcher and ShowAll() or ShowOne())
    for _, button in ipairs(placeButtons) do button:SetShown(guildKey == nil) end
    local name = guildKey and TEXT_GUILD:format(guildKey) or (current and Label(current)) or TEXT_PICK
    picker.label:SetText(name)
end

local function Pick(rec, guild)
    current, guildKey = rec, guild
    Draw()
end

local function FillPicker(root)
    local names = {}
    for _, rec in pairs(Inventory.Chars()) do
        if type(rec.slots) == "table" and rec.name then names[#names + 1] = rec end
    end
    table.sort(names, function(a, b) return Label(a) < Label(b) end)
    for _, rec in ipairs(names) do
        root:CreateRadio(Label(rec), function() return current == rec and not guildKey end,
            function() Pick(rec, nil) end)
    end
    local guilds = {}
    for key in pairs(Inventory.Root().guilds) do guilds[#guilds + 1] = key end
    table.sort(guilds)
    if #guilds > 0 then root:CreateDivider() end
    for _, key in ipairs(guilds) do
        root:CreateRadio(TEXT_GUILD:format(key), function() return guildKey == key end, function() Pick(nil, key) end)
    end
end

local function OpenPicker()
    ns.DropdownMenu(picker, FillPicker)
end

local function Searched(text)
    matcher = Shared.Search.Matcher(text)
    Draw()
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, POSITION, SPOT)
    window.backdrop:Paint(1)
    B.Themes.Paint(window)
    Parts.TitleBar(window, TEXT_TITLE, "", PAGE)
    Parts.FooterBrand(window, PAGE)
    picker = ns.Button(window, TEXT_PICK, PICK_W, BUTTON_H, OpenPicker)
    picker:SetPoint("TOPLEFT", C.PAD, -(HEADER + (C.TOOL_H - BUTTON_H) / 2))
    local left = picker
    for i, p in ipairs(PLACES) do
        local button = ns.Button(window, p.text, BUTTON_W, BUTTON_H, function()
            place = p.key
            Draw()
        end)
        button:SetPoint("LEFT", left, "RIGHT", C.BAR_GAP, 0)
        placeButtons[i], left = button, button
    end
    search = Parts.SearchBox(window, TEXT_SEARCH, Searched)
    search:SetHeight(St.SEARCH_H)
    search:SetPoint("TOPLEFT", C.PAD, -(HEADER + C.TOOL_H + (C.TOOL_H - St.SEARCH_H) / 2))
    search:SetPoint("RIGHT", window, "RIGHT", -C.PAD, 0)
    scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", 0, -(HEADER + 2 * C.TOOL_H))
    scroll:SetPoint("BOTTOMRIGHT", -St.SCROLLBAR - SCROLL_GAP, FOOTER)
    content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(WIDTH - St.SCROLLBAR - SCROLL_GAP)
    scroll:SetScrollChild(content)
    empty = ns.Font(window, St.TEXT_SIZE, nil, ns.THEME.muted)
    empty:SetPoint("TOP", scroll, "TOP", 0, -C.PAD * 2)
    empty:SetText(TEXT_NONE)
    window:HookScript("OnShow", Draw)
end

function Alts.Open(query)
    if not window then Build() end
    current = current or Inventory.Mine()
    window:SetScale(ns.UIScale(window) * S.Get("scale"))
    window:Show()
    if type(query) == "string" then
        search:SetText(query)
        if query == "" then search:SetFocus() end
    end
    Draw()
end

function Alts.Toggle()
    if window and window:IsShown() then return window:Hide() end
    Alts.Open()
end

local function Money(rec)
    return type(rec.money) == "number" and rec.money or nil
end

function Alts.GoldTip(owner)
    local me = Inventory.Mine()
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(TEXT_GOLD)
    local groups, order = {}, {}
    for _, rec in pairs(Inventory.Chars()) do
        local money = Money(rec)
        if money and rec.name then
            local key = (rec.realm or "") .. " " .. (rec.faction or "")
            if not groups[key] then
                groups[key] = { total = 0 }
                order[#order + 1] = key
            end
            table.insert(groups[key], rec)
            groups[key].total = groups[key].total + money
        end
    end
    table.sort(order)
    local all = 0
    for _, key in ipairs(order) do
        local group = groups[key]
        GameTooltip:AddDoubleLine(key, Parts.Coins(group.total))
        table.sort(group, function(a, b) return Money(a) > Money(b) end)
        for _, rec in ipairs(group) do
            local c = rec == me and ns.THEME.accent or ns.THEME.fg
            GameTooltip:AddDoubleLine("  " .. rec.name, Parts.Coins(Money(rec)), c.r, c.g, c.b, 1, 1, 1)
        end
        all = all + group.total
    end
    GameTooltip:AddDoubleLine(TEXT_TOTAL, Parts.Coins(all))
    GameTooltip:Show()
end

Saved.OnChange(function()
    if window and window:IsShown() then Draw() end
end)
