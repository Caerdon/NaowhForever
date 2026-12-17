-- Alts.lua: the Alts button on the profession window's title bar, its menu of your other characters' professions, and the window that lists an alt's recipes.
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts = Shared.Parts

local P = ns.Professions
local S = P.Settings
local W = P.State
local R = P.Recipes
local Style = P.Style
local Alts = P.Alts
local Learnable = P.Learnable
local Shopping = P.Shopping
local TitleButtons = P.TitleButtons
local Hex = P.Text.Hex

local PAGE = "Professions/Settings"
local WINDOW_KEY = "altRecipesWindow"
local WIDTH, HEIGHT = 460, 560
local HEADER, FOOTER, PAD = Style.WINDOW_HEADER, Style.WINDOW_FOOTER, Style.WINDOW_PAD
local INSET, SCROLLBAR = Style.CONTENT_INSET, Style.SCROLLBAR
local CARD = 6
local SCROLL_GAP = 4
local OPEN_W, OPEN_H, OPEN_ORDER = 60, 22, 6
local ROW_H, ROW_IN, ICON = 34, 6, 24
local NAME_GAP, LINE_GAP, TAG_W = 8, 1, 90
local GROUP_NAMES = { known = ns.L("Known"), ready = ns.L("Learnable now"), later = ns.L("Needs more skill"),
    rank = ns.L("Needs next rank") }
local GROUP_RGB = { known = T.fg, ready = Style.READY_RGB, later = T.muted, rank = Style.RANK_RGB }
local TEXT_OPEN = ns.L("Alts")
local TEXT_TITLE = ns.L("Your Alts' Professions")
local TIP_OPEN_HELP = ns.L("Lists the recipes of another of your characters on this realm.")
local TEXT_ENTRY = "%s - %s"
local TEXT_WINDOW_TITLE = ns.L("%s's %s")
local TEXT_AS_OF = ns.L("Skill %d/%d, as of when %s last opened it.")
local TEXT_SEARCH = ns.L("Search recipes")
local TEXT_NOT_SAVED = ns.L("Log in to %s and open %s once to list its recipes.")
local TEXT_NO_MATCH = ns.L("No recipe matches that.")
local TEXT_SKILL = ns.L("skill %d")
local TEXT_SHORT = " %s(+%d)|r"
local TEXT_REAGENTS = ns.L("Reagents:")
local TEXT_REAGENT = "%d x %s"
local TEXT_ITEM = ns.L("Item %d")
local TEXT_RECIPE = ns.L("Recipe %d")
local TEXT_REQUIRES = ns.L("Requires %s %d")
local TEXT_THEIRS = "%s: %d/%d"
local TEXT_ADD = ns.L("Add to List")
local TEXT_ADD_HELP = ns.L("Right-click to put its materials on your Shopping List.")
local EVENTS = {}

local opener, window, scroll, view, kinds, search
local shownGUID, shownID
local open = { known = true, ready = true }

local function Who(alt)
    if ns.ClassColoredName then return ns.ClassColoredName(alt.who, alt.class) end
    return alt.who
end

local function Font(row, size, color)
    local fs = ns.Font(row, size, nil, color or T.fg)
    fs:SetWordWrap(false)
    return fs
end

local function Shown()
    return Alts.Find(shownGUID, shownID)
end

local function Need(r)
    local mats = P.RecipeReagents[r.spell]
    if not mats then return end
    local need = {}
    for i = 1, #mats, 2 do need[mats[i]] = mats[i + 1] end
    return need
end

local function CanList(r)
    return S.Get("shoppingList") and Shopping.HasNeeds(r.spell, Need(r))
end

local function AddToList(r)
    Shopping.Add({ recipeID = r.spell, need = Need(r), name = Learnable.Name(r) or TEXT_RECIPE:format(r.spell),
        icon = r.item and C_Item.GetItemIconByID(r.item) or C_Spell.GetSpellTexture(r.spell) }, 1)
    ns.OpenShoppingList()
end

local function RowMenu(row, root)
    local r = row.entry.r
    root:CreateTitle(Learnable.Name(r) or "")
    root:CreateButton(TEXT_ADD, function() AddToList(r) end)
end

local function OnRecipeClick(row, button)
    local e = row.entry
    if button == "RightButton" and e.group == "known" and CanList(e.r) then ns.ContextMenu(row, RowMenu) end
end

local function AddReagents(r)
    local mats = P.RecipeReagents[r.spell]
    if not mats then return end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(TEXT_REAGENTS, Style.GOLD_RGB.r, Style.GOLD_RGB.g, Style.GOLD_RGB.b)
    for i = 1, #mats, 2 do
        local item = mats[i]
        GameTooltip:AddLine(TEXT_REAGENT:format(mats[i + 1], R.ItemName(item) or TEXT_ITEM:format(item)),
            T.fg.r, T.fg.g, T.fg.b)
    end
end

local function AddWhere(e)
    local alt, saved = Shown()
    if not alt then return end
    local c = GROUP_RGB[e.group]
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(TEXT_REQUIRES:format(saved.name, e.need), TEXT_THEIRS:format(alt.name, saved.skill,
        saved.max), c.r, c.g, c.b, T.muted.r, T.muted.g, T.muted.b)
    for _, line in ipairs(Alts.Where(saved, e)) do
        if line.para then GameTooltip:AddLine(" ") end
        GameTooltip:AddLine(line.text, T.fg.r, T.fg.g, T.fg.b, true)
    end
end

local function OnRecipeEnter(row)
    local e = row.entry
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip_SuppressAutomaticCompareItem(GameTooltip)
    if e.r.item then GameTooltip:SetItemByID(e.r.item) else GameTooltip:SetSpellByID(e.r.spell) end
    AddReagents(e.r)
    if e.group ~= "known" then
        AddWhere(e)
    elseif CanList(e.r) then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(TEXT_ADD_HELP, T.muted.r, T.muted.g, T.muted.b)
    end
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
    row.tag:SetPoint("RIGHT", -ROW_IN, 0)
    row.tag:SetWidth(TAG_W)
    row.tag:SetJustifyH("RIGHT")
    row.name = Font(row, Style.FONT)
    row.name:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", NAME_GAP, LINE_GAP)
    row.name:SetPoint("RIGHT", row.tag, "LEFT", -NAME_GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.sub = Font(row, Style.FONT_SMALL, T.muted)
    row.sub:SetPoint("TOPLEFT", row.icon, "RIGHT", NAME_GAP, -LINE_GAP)
    row.sub:SetPoint("RIGHT", row.tag, "LEFT", -NAME_GAP, 0)
    row.sub:SetJustifyH("LEFT")
    row:SetScript("OnClick", OnRecipeClick)
    row:SetScript("OnEnter", OnRecipeEnter)
    row:SetScript("OnLeave", OnRecipeLeave)
    return row
end

local function SetRecipe(row, e, stripe, skill)
    local r = e.r
    row.entry = e
    row.stripe:SetShown(stripe)
    row.hover:Hide()
    row.icon.texture:SetTexture(r.item and C_Item.GetItemIconByID(r.item) or C_Spell.GetSpellTexture(r.spell))
    local c = GROUP_RGB[e.group]
    row.name:SetText(Learnable.Name(r) or "")
    row.name:SetTextColor(c.r, c.g, c.b)
    local short = e.need - skill
    if e.need == 0 then
        row.sub:SetText("")
    elseif e.group == "known" or short <= 0 then
        row.sub:SetText(TEXT_SKILL:format(e.need))
    else
        row.sub:SetText(TEXT_SKILL:format(e.need) .. TEXT_SHORT:format(Hex(c), short))
    end
    row.tag:SetText(e.group == "known" and "" or ns.RecipeFinder.Tag(r))
    return ROW_H
end

local Draw = {}

function Draw:Redraw()
    self:Clear()
    local alt, saved = Shown()
    if not alt then
        window:Hide()
        return
    end
    window.title:SetText(TEXT_WINDOW_TITLE:format(alt.name, saved.name))
    local groups, listed = Alts.Collect(saved)
    window.subtitle:SetText(listed and TEXT_AS_OF:format(saved.skill, saved.max, alt.name) or "")
    if not listed then
        self:Note(TEXT_NOT_SAVED:format(alt.name, saved.name))
        self:Fit(EVENTS)
        return
    end
    local any = false
    for _, key in ipairs(Alts.GROUPS) do
        local list = groups[key]
        if #list > 0 then
            any = true
            self:SectionToggle(GROUP_NAMES[key], #list, open[key], self.toggles[key])
            if open[key] then
                for i, e in ipairs(list) do self:Add("recipe", e, i % 2 == 0, saved.skill) end
            end
        end
    end
    if not any then self:Note(TEXT_NO_MATCH) end
    self:Fit(EVENTS)
end

local function Kinds()
    if kinds then return kinds end
    kinds = Shared.View.NewKinds()
    kinds.recipe = { New = NewRecipe, Set = SetRecipe }
    return kinds
end

local function OnSearch(text)
    Alts.Search(text)
    scroll:SetVerticalScroll(0)
    view:Redraw()
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, WINDOW_KEY)
    window.backdrop:Card(CARD, HEADER + CARD, CARD, FOOTER + CARD)
    Parts.TitleBar(window, TEXT_TITLE, "", PAGE)
    Parts.FooterBrand(window, PAGE)
    local left, top = CARD + INSET, HEADER + CARD + PAD
    search = Parts.SearchBox(window, TEXT_SEARCH, OnSearch)
    search:SetHeight(Style.SEARCH_H)
    search:SetPoint("TOPLEFT", left, -top)
    search:SetPoint("RIGHT", -(CARD + INSET), 0)
    top = top + Style.SEARCH_H + PAD
    scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", left, -top)
    scroll:SetPoint("BOTTOMRIGHT", -(CARD + SCROLLBAR + SCROLL_GAP), FOOTER + CARD + PAD)
    view = Shared.View.New(scroll, Kinds(), Draw)
    view:SetWidth(WIDTH - left - CARD - SCROLLBAR - INSET)
    view.toggles = {}
    for _, key in ipairs(Alts.GROUPS) do
        view.toggles[key] = function()
            open[key] = not open[key]
            view:Redraw()
        end
    end
    scroll:SetScrollChild(view)
end

local function OpenAlt(alt)
    if not Alts.On() then return end
    if not window then Build() end
    if alt.guid ~= shownGUID or alt.id ~= shownID then
        shownGUID, shownID = alt.guid, alt.id
        search:SetText("")
        Alts.Search("")
        scroll:SetVerticalScroll(0)
    end
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    view:Redraw()
end

local function Fill(_, root)
    root:CreateTitle(TEXT_TITLE)
    for _, alt in ipairs(Alts.List()) do
        root:CreateButton(TEXT_ENTRY:format(Who(alt), alt.prof), function() OpenAlt(alt) end)
    end
end

local function OpenMenu()
    ns.ContextMenu(opener, Fill)
end

local function PlaceOpener()
    local win = W.frame
    if not win then return end
    local on = Alts.On() and Alts.Any()
    if not opener then
        if not on then return end
        opener = ns.Button(win, TEXT_OPEN, OPEN_W, OPEN_H, OpenMenu)
        ns.Tooltip(opener, TEXT_TITLE, TIP_OPEN_HELP)
        opener:Hide()
        TitleButtons.Add(opener, OPEN_ORDER)
    end
    opener:SetShown(on)
end

hooksecurefunc(P.Window, "Render", PlaceOpener)
hooksecurefunc(P.Book, "Render", PlaceOpener)

S.OnChange(function()
    if window and window:IsShown() and not Alts.On() then window:Hide() end
end)
