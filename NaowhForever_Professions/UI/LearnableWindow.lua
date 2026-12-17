-- LearnableWindow.lua: the Recipes to Learn window, every recipe you can still learn across your professions, and its title bar button.
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts = Shared.Parts

local P = ns.Professions
local S = P.Settings
local W = P.State
local Style = P.Style
local Learnable = P.Learnable
local TitleButtons = P.TitleButtons
local Hex = P.Text.Hex

local PAGE = "Professions/Settings"
local WINDOW_KEY = "learnableWindow"
local WIDTH, HEIGHT = 520, 600
local HEADER, FOOTER, PAD = Style.WINDOW_HEADER, Style.WINDOW_FOOTER, Style.WINDOW_PAD
local INSET, SCROLLBAR = Style.CONTENT_INSET, Style.SCROLLBAR
local CARD = 6
local SCROLL_GAP = 4
local OPEN_W, OPEN_H, OPEN_ORDER = 80, 22, 10
local PROF_H, ROW_H, ROW_IN, ICON = 26, 34, 6, 24
local NAME_GAP, LINE_GAP, TAG_W = 8, 1, 120
local PROF_RISE = 4
local EVENTS = { "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP" }
local GROUP_NAMES = { ready = "Learnable now", soon = "Coming soon", later = "Needs more skill",
    rank = "Needs next rank", spec = "Needs a specialization", ignored = "Ignored" }
local GROUP_RGB = { ready = Style.READY_RGB, soon = T.accent, later = T.muted, rank = Style.RANK_RGB, spec = Style.SPEC_RGB,
    ignored = T.muted }
local TEXT_TITLE = ns.L("Recipes to Learn")
local TEXT_SUBTITLE = ns.L("Every recipe you can still learn, in all your professions.")
local TEXT_OPEN = ns.L("To Learn")
local TIP_OPEN_HELP = ns.L("Lists the recipes you can still learn in all your professions.")
local TEXT_SEARCH = ns.L("Search recipes")
local TEXT_FILTER, TEXT_FILTER_COUNT = ns.L("Filter"), ns.L("Filter (%d)")
local TEXT_SOURCES = ns.L("Sources")
local TEXT_OTHER_FACTION = ns.L("Other Faction")
local TEXT_FAVOR = ns.L("Merchant's Favor")
local TEXT_RESET = ns.L("Reset Filters")
local TEXT_IGNORE = ns.L("Ignore")
local TEXT_EMPTY = "None of your professions has recipes left to learn."
local TEXT_NO_MATCH = "No recipe matches that."
local TEXT_PROF = "%s  %s%d/%d|r"
local TEXT_RANK_READY = ns.L("%s can be trained now")
local TEXT_RANK_LEVEL = ns.L("%s at level %d")
local TEXT_RANK_SOON = ns.L("%s at skill %d")
local TEXT_SKILL = ns.L("skill %d")
local TEXT_SPEC_SKILL = ns.L("%s, skill %d")
local TEXT_SHORT = " %s(+%d)|r"
local TEXT_REQUIRES = ns.L("Requires %s %d")
local TEXT_REQUIRES_SPEC = ns.L("Requires %s")
local TEXT_YOURS = ns.L("You: %d/%d")
local TEXT_WAYPOINT = ns.L("Click to set a waypoint.")
local TEXT_OPTIONS = ns.L("Right-click for options.")

local window, scroll, view, kinds, filter, opener
local searching = false
local open = { ready = true, soon = true }

local function Font(row, size, color)
    local fs = ns.Font(row, size, nil, color or T.fg)
    fs:SetWordWrap(false)
    return fs
end

local function NewProf(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.name = Font(row, Style.FONT_LARGE, Style.GOLD_RGB)
    row.name:SetPoint("BOTTOMLEFT", ROW_IN, PROF_RISE)
    row.name:SetJustifyH("LEFT")
    row.rank = Font(row, Style.FONT_SMALL)
    row.rank:SetPoint("BOTTOMRIGHT", -ROW_IN, PROF_RISE)
    row.rank:SetPoint("LEFT", row.name, "RIGHT", NAME_GAP, 0)
    row.rank:SetJustifyH("RIGHT")
    return row
end

local function RankNotice(prof)
    local rank = prof.rank
    if not rank then return "", T.muted end
    local name = ns.ProfessionRank.Name(rank, prof.name)
    if prof.rankLevel then return TEXT_RANK_LEVEL:format(name, prof.rankLevel), Style.RANK_RGB end
    if prof.rankReady then return TEXT_RANK_READY:format(name), Style.READY_RGB end
    return TEXT_RANK_SOON:format(name, rank.skill), T.accent
end

local function SetProf(row, prof)
    row.name:SetText(TEXT_PROF:format(prof.name, Hex(T.muted), prof.skill, prof.cap))
    local text, color = RankNotice(prof)
    row.rank:SetText(text)
    row.rank:SetTextColor(color.r, color.g, color.b)
    return PROF_H
end

local function RowMenu(row, root)
    local r = row.entry.r
    root:CreateTitle(Learnable.Name(r) or "")
    root:CreateCheckbox(TEXT_IGNORE, function() return Learnable.IsIgnored(r.spell) end, function()
        Learnable.SetIgnored(r.spell, not Learnable.IsIgnored(r.spell))
        view:Redraw()
    end)
end

local function OnRecipeClick(row, button)
    if button == "RightButton" then
        ns.ContextMenu(row, RowMenu)
    else
        Learnable.Waypoint(row.entry)
    end
end

local function OnRecipeEnter(row)
    local e = row.entry
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip_SuppressAutomaticCompareItem(GameTooltip)
    if e.r.item then GameTooltip:SetItemByID(e.r.item) else GameTooltip:SetSpellByID(e.r.spell) end
    local c = GROUP_RGB[e.group]
    GameTooltip:AddLine(" ")
    if ns.RecipeFinder.NeedsSpec(e.r) then
        local red = Style.RED_RGB
        GameTooltip:AddLine(TEXT_REQUIRES_SPEC:format(ns.RecipeFinder.SpecName(e.r)), red.r, red.g, red.b)
    end
    GameTooltip:AddDoubleLine(TEXT_REQUIRES:format(e.prof.name, e.need), TEXT_YOURS:format(e.prof.skill, e.prof.cap),
        c.r, c.g, c.b, T.muted.r, T.muted.g, T.muted.b)
    for _, line in ipairs(Learnable.Where(e)) do
        if line.para then GameTooltip:AddLine(" ") end
        GameTooltip:AddLine(line.text, T.fg.r, T.fg.g, T.fg.b, true)
    end
    GameTooltip:AddLine(" ")
    if Learnable.Spot(e) then GameTooltip:AddLine(TEXT_WAYPOINT, T.accent.r, T.accent.g, T.accent.b) end
    GameTooltip:AddLine(TEXT_OPTIONS, T.muted.r, T.muted.g, T.muted.b)
    GameTooltip:Show()
end

local function OnRecipeLeave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

local function NewRecipe(parent)
    local row = CreateFrame("Button", nil, parent)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Parts.RowBands(row, 0)
    row.icon = Parts.ItemIcon(row, ICON)
    row.icon:SetPoint("LEFT", ROW_IN, 0)
    row.tag = Font(row, Style.FONT)
    row.tag:SetPoint("BOTTOMRIGHT", row, "RIGHT", -ROW_IN, LINE_GAP)
    row.tag:SetWidth(TAG_W)
    row.tag:SetJustifyH("RIGHT")
    row.cost = Font(row, Style.FONT_SMALL, T.muted)
    row.cost:SetPoint("TOPRIGHT", row, "RIGHT", -ROW_IN, -LINE_GAP)
    row.cost:SetWidth(TAG_W)
    row.cost:SetJustifyH("RIGHT")
    row.name = Font(row, Style.FONT)
    row.name:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", NAME_GAP, LINE_GAP)
    row.name:SetPoint("RIGHT", row.tag, "LEFT", -NAME_GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.sub = Font(row, Style.FONT_SMALL, T.muted)
    row.sub:SetPoint("TOPLEFT", row.icon, "RIGHT", NAME_GAP, -LINE_GAP)
    row.sub:SetPoint("RIGHT", row.cost, "LEFT", -NAME_GAP, 0)
    row.sub:SetJustifyH("LEFT")
    row:SetScript("OnClick", OnRecipeClick)
    row:SetScript("OnEnter", OnRecipeEnter)
    row:SetScript("OnLeave", OnRecipeLeave)
    return row
end

local function SetRecipe(row, e, stripe)
    local r = e.r
    row.entry = e
    row.stripe:SetShown(stripe)
    row.hover:Hide()
    row.icon.texture:SetTexture(r.item and C_Item.GetItemIconByID(r.item) or C_Spell.GetSpellTexture(r.spell))
    local c = GROUP_RGB[e.group]
    row.name:SetText(Learnable.Name(r) or "")
    row.name:SetTextColor(c.r, c.g, c.b)
    local short = e.need - e.prof.skill
    local skill = ns.RecipeFinder.NeedsSpec(r) and TEXT_SPEC_SKILL:format(ns.RecipeFinder.SpecName(r), e.need)
        or TEXT_SKILL:format(e.need)
    row.sub:SetText(skill .. (short > 0 and TEXT_SHORT:format(Hex(c), short) or ""))
    row.tag:SetText(ns.RecipeFinder.Tag(r))
    local cost = (r.source == "trainer") and ns.RecipeFinder.Cost(r)
    row.cost:SetText(cost and cost > 0 and Parts.Coins(cost, true) or "")
    return ROW_H
end

local function FiltersChanged()
    local n = 0
    for _, f in ipairs(Learnable.SOURCES) do
        if S.Get(f.key) ~= S.Default(f.key) then n = n + 1 end
    end
    if S.Get("learnOtherFaction") ~= S.Default("learnOtherFaction") then n = n + 1 end
    if S.Get("learnFavor") ~= S.Default("learnFavor") then n = n + 1 end
    return n
end

local Draw = {}

function Draw:Redraw()
    self:Clear()
    local groups, profs = Learnable.Collect()
    local any = false
    for _, key in ipairs(Learnable.GROUPS) do
        local list = groups[key]
        if #list > 0 then
            any = true
            self:SectionToggle(GROUP_NAMES[key], #list, open[key], self.toggles[key])
            if open[key] then
                local last
                for i, e in ipairs(list) do
                    if e.prof ~= last then
                        last = e.prof
                        self:Add("prof", e.prof)
                    end
                    self:Add("recipe", e, i % 2 == 0)
                end
            end
        end
    end
    if not any then self:Note((#profs > 0 and (searching or FiltersChanged() > 0)) and TEXT_NO_MATCH or TEXT_EMPTY) end
    self:Fit(EVENTS)
end

local function Kinds()
    if kinds then return kinds end
    kinds = Shared.View.NewKinds()
    kinds.prof = { New = NewProf, Set = SetProf }
    kinds.recipe = { New = NewRecipe, Set = SetRecipe }
    return kinds
end

local function Refilter()
    local n = FiltersChanged()
    ns.SetButtonText(filter, n > 0 and TEXT_FILTER_COUNT:format(n) or TEXT_FILTER)
    view:Redraw()
end

local function Toggle(key)
    S.Set(key, not S.Get(key))
    Refilter()
end

local function Reset()
    for _, f in ipairs(Learnable.SOURCES) do S.Set(f.key, S.Default(f.key)) end
    S.Set("learnOtherFaction", S.Default("learnOtherFaction"))
    S.Set("learnFavor", S.Default("learnFavor"))
    Refilter()
end

local function IsOn(key)
    return S.Get(key) == true
end

local function FilterMenu(_, root)
    root:CreateTitle(TEXT_SOURCES)
    for _, f in ipairs(Learnable.SOURCES) do root:CreateCheckbox(f.text, IsOn, Toggle, f.key) end
    root:CreateDivider()
    root:CreateCheckbox(TEXT_OTHER_FACTION, IsOn, Toggle, "learnOtherFaction")
    root:CreateCheckbox(TEXT_FAVOR, IsOn, Toggle, "learnFavor")
    root:CreateButton(TEXT_RESET, Reset)
end

local function OpenFilter()
    ns.ContextMenu(filter, FilterMenu)
end

local function OnSearch(text)
    Learnable.Search(text)
    searching = text:find("%S") ~= nil
    scroll:SetVerticalScroll(0)
    view:Redraw()
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, WINDOW_KEY)
    window.backdrop:Card(CARD, HEADER + CARD, CARD, FOOTER + CARD)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, PAGE)
    Parts.FooterBrand(window, PAGE)
    local left, top = CARD + INSET, HEADER + CARD + PAD
    filter = ns.Button(window, TEXT_FILTER, Style.FILTER_W, Style.SEARCH_H, OpenFilter)
    filter:SetPoint("TOPRIGHT", -(CARD + INSET), -top)
    local search = Parts.SearchBox(window, TEXT_SEARCH, OnSearch)
    search:SetHeight(Style.SEARCH_H)
    search:SetPoint("TOPLEFT", left, -top)
    search:SetPoint("RIGHT", filter, "LEFT", -Style.FILTER_GAP, 0)
    top = top + Style.SEARCH_H + PAD
    scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", left, -top)
    scroll:SetPoint("BOTTOMRIGHT", -(CARD + SCROLLBAR + SCROLL_GAP), FOOTER + CARD + PAD)
    view = Shared.View.New(scroll, Kinds(), Draw)
    view:SetWidth(WIDTH - left - CARD - SCROLLBAR - INSET)
    view.toggles = {}
    for _, key in ipairs(Learnable.GROUPS) do
        view.toggles[key] = function()
            open[key] = not open[key]
            view:Redraw()
        end
    end
    scroll:SetScrollChild(view)
end

function ns.OpenLearnable()
    if not Learnable.On() then return end
    if not window then Build() end
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    Refilter()
end

function ns.ToggleLearnable()
    if window and window:IsShown() then window:Hide() else ns.OpenLearnable() end
end

local function PlaceOpener()
    local win = W.frame
    if not win then return end
    local on = Learnable.On()
    if not opener then
        if not on then return end
        opener = ns.Button(win, TEXT_OPEN, OPEN_W, OPEN_H, ns.ToggleLearnable)
        ns.Tooltip(opener, TEXT_TITLE, TIP_OPEN_HELP)
        opener:Hide()
        TitleButtons.Add(opener, OPEN_ORDER)
    end
    opener:SetShown(on and true or false)
end

hooksecurefunc(P.Window, "Render", PlaceOpener)
hooksecurefunc(P.Book, "Render", PlaceOpener)

S.OnChange(function()
    if window and window:IsShown() and not Learnable.On() then window:Hide() end
end)
