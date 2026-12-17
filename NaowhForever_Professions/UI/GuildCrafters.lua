-- GuildCrafters.lua: the Guild Crafters window, its title bar button, and the guild crafters line on item tooltips.
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts = Shared.Parts

local P = ns.Professions
local W = P.State
local Style = P.Style
local GC = P.GuildCrafters
local TitleButtons = P.TitleButtons
local Hex = P.Text.Hex

local PAGE = "Professions/Settings"
local WINDOW_KEY = "guildCraftersWindow"
local WIDTH, HEIGHT = 520, 600
local HEADER, FOOTER, PAD = Style.WINDOW_HEADER, Style.WINDOW_FOOTER, Style.WINDOW_PAD
local INSET, SCROLLBAR = Style.CONTENT_INSET, Style.SCROLLBAR
local CARD = 6
local SCROLL_GAP = 4
local OPEN_W, OPEN_H, OPEN_ORDER = 60, 22, 11
local ROW_H, ROW_IN, ICON = 34, 6, 24
local NAME_GAP, LINE_GAP = 8, 1
local TIP_NAMES, ROW_NAMES = 5, 8
local NAME_JOIN = ", "
local NO_EVENTS = {}
local TEXT_TITLE = ns.L("Guild Crafters")
local TEXT_SUBTITLE = ns.L("The recipes your guildmates running Naowh Forever know.")
local TEXT_OPEN = ns.L("Guild")
local TIP_OPEN_HELP = ns.L("Lists who in your guild can make each recipe.")
local TEXT_SEARCH = ns.L("Search recipes")
local TEXT_REFRESH = ns.L("Refresh")
local TIP_REFRESH = ns.L("Asks your online guildmates for their recipes again.")
local TEXT_ASKED = ns.L("Asked your guild for their recipes.")
local TEXT_WAIT = ns.L("You asked a moment ago: try again in a minute.")
local TEXT_EMPTY = ns.L("No guildmate has shared a recipe yet. They need Naowh Forever with Guild Crafters on.")
local TEXT_NO_MATCH = ns.L("No recipe matches that.")
local TEXT_NO_GUILD = ns.L("You are not in a guild.")
local TEXT_TOOLTIP = ns.L("Guild crafters: %s")
local TEXT_MORE = ns.L("%s +%d more")
local TEXT_ONLINE = ns.L("Online names first; grey ones are offline.")

local window, scroll, view, kinds, opener
local query = ""
local found, recipes = {}, {}
local named = {}

local function Name(guid)
    local m = GC.Member(guid)
    local name = m and m.name or ""
    if GC.Online(guid) == false then return Hex(T.muted) .. name .. "|r" end
    local class = GC.Class(guid)
    local color = class and C_ClassColor.GetClassColor(class)
    return color and color:WrapTextInColorCode(name) or name
end

local function Names(list, most)
    wipe(named)
    for i = 1, math.min(#list, most) do named[i] = Name(list[i]) end
    local text = table.concat(named, NAME_JOIN)
    if #list > most then return TEXT_MORE:format(text, #list - most) end
    return text
end

local function OnItemTooltip(tooltip, data)
    if not GC.On() or tooltip:IsForbidden() then return end
    local item = data and data.id
    if not item or (issecretvalue and issecretvalue(item)) then return end
    GC.ForItem(item, found)
    if #found == 0 then return end
    tooltip:AddLine(TEXT_TOOLTIP:format(Names(found, TIP_NAMES)), T.accent.r, T.accent.g, T.accent.b, true)
end

local function RecipeName(r)
    return r.item and C_Item.GetItemNameByID(r.item) or C_Spell.GetSpellName(r.spell)
end

local function OnRowEnter(row)
    local e = row.entry
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip_SuppressAutomaticCompareItem(GameTooltip)
    if e.r.item then GameTooltip:SetItemByID(e.r.item) else GameTooltip:SetSpellByID(e.r.spell) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(TEXT_ONLINE, T.muted.r, T.muted.g, T.muted.b, true)
    GameTooltip:Show()
end

local function OnRowLeave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

local function Font(row, size, color)
    local fs = ns.Font(row, size, nil, color or T.fg)
    fs:SetWordWrap(false)
    fs:SetJustifyH("LEFT")
    return fs
end

local function NewRecipe(parent)
    local row = CreateFrame("Button", nil, parent)
    Parts.RowBands(row, 0)
    row.icon = Parts.ItemIcon(row, ICON)
    row.icon:SetPoint("LEFT", ROW_IN, 0)
    row.name = Font(row, Style.FONT)
    row.name:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", NAME_GAP, LINE_GAP)
    row.name:SetPoint("RIGHT", -ROW_IN, 0)
    row.sub = Font(row, Style.FONT_SMALL, T.muted)
    row.sub:SetPoint("TOPLEFT", row.icon, "RIGHT", NAME_GAP, -LINE_GAP)
    row.sub:SetPoint("RIGHT", -ROW_IN, 0)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", OnRowLeave)
    return row
end

local function SetRecipe(row, e, stripe)
    local r = e.r
    row.entry = e
    row.stripe:SetShown(stripe)
    row.hover:Hide()
    row.icon.texture:SetTexture(r.item and C_Item.GetItemIconByID(r.item) or C_Spell.GetSpellTexture(r.spell))
    row.name:SetText(e.name)
    row.sub:SetText(Names(GC.ForSpell(r.spell, found), ROW_NAMES))
    return ROW_H
end

local function ByProfession(a, b)
    if a.prof ~= b.prof then return a.prof < b.prof end
    return a.name < b.name
end

local function Collect()
    GC.Recipes(recipes)
    local n = 0
    for _, e in ipairs(recipes) do
        e.name = RecipeName(e.r) or ""
        local data = ns.RecipeData[e.line]
        e.prof = data and C_Spell.GetSpellName(data.skillSpell) or ""
        if query == "" or ns.Lower(e.name):find(query, 1, true) then
            n = n + 1
            recipes[n] = e
        end
    end
    for i = #recipes, n + 1, -1 do recipes[i] = nil end
    table.sort(recipes, ByProfession)
    return recipes
end

local Draw = {}

function Draw:Redraw()
    self:Clear()
    if not IsInGuild() then
        self:Note(TEXT_NO_GUILD)
        return self:Fit(NO_EVENTS)
    end
    local list = Collect()
    local last, count = nil, 0
    for _, e in ipairs(list) do
        if e.prof ~= last then
            last, count = e.prof, 0
            self:Section(e.prof)
        end
        count = count + 1
        self:Add("recipe", e, count % 2 == 0)
    end
    if #list == 0 then self:Note(query == "" and TEXT_EMPTY or TEXT_NO_MATCH) end
    self:Fit(NO_EVENTS)
end

local function Kinds()
    if kinds then return kinds end
    kinds = Shared.View.NewKinds()
    kinds.recipe = { New = NewRecipe, Set = SetRecipe }
    return kinds
end

local function OnSearch(text)
    query = ns.Lower(text:match("^%s*(.-)%s*$"))
    scroll:SetVerticalScroll(0)
    view:Redraw()
end

local function Refresh()
    ns.Print(GC.Refresh() and TEXT_ASKED or TEXT_WAIT)
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, WINDOW_KEY)
    window.backdrop:Card(CARD, HEADER + CARD, CARD, FOOTER + CARD)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, PAGE)
    Parts.FooterBrand(window, PAGE)
    local left, top = CARD + INSET, HEADER + CARD + PAD
    local refresh = ns.Button(window, TEXT_REFRESH, Style.FILTER_W, Style.SEARCH_H, Refresh)
    refresh:SetPoint("TOPRIGHT", -(CARD + INSET), -top)
    ns.Tooltip(refresh, TEXT_REFRESH, TIP_REFRESH)
    local search = Parts.SearchBox(window, TEXT_SEARCH, OnSearch)
    search:SetHeight(Style.SEARCH_H)
    search:SetPoint("TOPLEFT", left, -top)
    search:SetPoint("RIGHT", refresh, "LEFT", -Style.FILTER_GAP, 0)
    top = top + Style.SEARCH_H + PAD
    scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", left, -top)
    scroll:SetPoint("BOTTOMRIGHT", -(CARD + SCROLLBAR + SCROLL_GAP), FOOTER + CARD + PAD)
    view = Shared.View.New(scroll, Kinds(), Draw)
    view:SetWidth(WIDTH - left - CARD - SCROLLBAR - INSET)
    scroll:SetScrollChild(view)
end

function ns.OpenGuildCrafters()
    if not GC.On() then return end
    if not window then Build() end
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    view:Redraw()
end

function ns.ToggleGuildCrafters()
    if window and window:IsShown() then window:Hide() else ns.OpenGuildCrafters() end
end

local function PlaceOpener()
    local win = W.frame
    if not win then return end
    local on = GC.On()
    if not opener then
        if not on then return end
        opener = ns.Button(win, TEXT_OPEN, OPEN_W, OPEN_H, ns.ToggleGuildCrafters)
        ns.Tooltip(opener, TEXT_TITLE, TIP_OPEN_HELP)
        opener:Hide()
        TitleButtons.Add(opener, OPEN_ORDER)
    end
    opener:SetShown(on and true or false)
end

local hooked

local function OnCraftersChanged()
    if GC.On() and not hooked then
        hooked = true
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)
    end
    if not window or not window:IsShown() then return end
    if GC.On() then view:QueueRedraw() else window:Hide() end
end

hooksecurefunc(P.Window, "Render", PlaceOpener)
hooksecurefunc(P.Book, "Render", PlaceOpener)
GC.OnChange(OnCraftersChanged)
