-- SkillUpPlanWindow.lua: the Skill-up Plan to 300 window, any crafting profession through every rank, its window open or not (ns.ToggleSkillUpPlan).
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts = Shared.Parts

local P = ns.Professions
local S = P.Settings
local W = P.State
local Plan = P.SkillUpPlan
local Style = P.Style
local Text = P.Text

local PAGE = "Professions/Settings"
local WINDOW_KEY = "skillUpPlanWindow"
local WIDTH, HEIGHT = 560, 620
local HEADER, FOOTER, PAD = Style.WINDOW_HEADER, Style.WINDOW_FOOTER, Style.WINDOW_PAD
local INSET, SCROLLBAR = Style.CONTENT_INSET, Style.SCROLLBAR
local CARD = 6
local SCROLL_GAP = 4
local PICK_W, OPTIONS_W, BUTTON_GAP = 160, 90, 6
local SUMMARY_GAP = 6
local ROW_H, ICON_SHRINK, TEXT_GAP, ROW_IN = Style.ROW_H, Style.ROW_ICON_SHRINK, 6, 4
local RANGE_W, CRAFTS_W, COST_W = 60, 44, 92
local NO_MAP = 0
local PROFESSION_SLOTS = 6
local CRAFTS = { 171, 164, 185, 333, 202, 129, 165, 197 }
local EVENTS = { "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED", "PLAYER_LEVEL_UP" }
local TEXT_TITLE = ns.L("Skill-up Plan to 300")
local TEXT_SUBTITLE = ns.L("The cheapest way through every rank, for any crafting profession.")
local TEXT_OPTIONS = ns.L("Options")
local TEXT_BUY = ns.L("Plan Recipes You Can Buy")
local TEXT_FROM = ns.L("From skill %d, cap %d, to %d")
local TEXT_NOT_LEARNED = ns.L("You do not have %s yet: learn it at a trainer, then follow the plan from 1.")
local TEXT_DONE = ns.L("You are at %d already.")
local TEXT_STUCK = ns.L("Nothing you can learn raises your skill past %d.")
local TEXT_NO_DATA = ns.L("The recipe data did not load. Turn on Naowh Forever: Professions Data in the AddOns list, then reload.")
local TEXT_STUCK_BUY = ns.L("Nothing you can learn or buy raises your skill past %d.")
local TEXT_TOTAL = ns.L("%d skill-ups: about %d crafts, %s")
local TEXT_TOTAL_UNPRICED = ns.L("%d skill-ups: about %d crafts")
local TEXT_VENDOR = ns.L("Costs count what each craft sells to a vendor for, not its auction house price.")
local TEXT_UNPRICED = ns.L("Some steps have no price yet; scan the auction house to plan by cost.")
local TEXT_TRAIN = ns.L("Train: %s")
local TEXT_TRAIN_AT = ns.L("Train at %d: %s")
local TEXT_BUY_STEP = ns.L("Buy: %s")
local TEXT_BUY_AT = ns.L("Buy at %d: %s")
local TEXT_RANK_TRAIN = ns.L("Train %s at level %d")
local TEXT_RANK_BOOK = ns.L("Read %s at level %d")
local TEXT_RANK_QUEST = ns.L("Quest for %s at level %d")
local TEXT_FROM_AH = ns.L("On the auction house for %s.")
local TEXT_RANGE = "%d-%d"
local TEXT_AT = "%d"
local TEXT_CRAFTS = "x%d"
local TEXT_UNKNOWN = "?"
local TEXT_WAYPOINT = ns.L("Click to set a waypoint.")
local TEXT_LEAVE_HINT = ns.L("Right-click to leave it out of the plan.")
local TEXT_LEAVE_OUT = ns.L("Leave Out of Plan")
local TEXT_LEFT_OUT = ns.L("Left Out (%d)")
local TEXT_LEFT_OUT_TITLE = ns.L("Left Out of the Plan")

local window, scroll, view, kinds, picker, options, summary, line
local where, slots, CRAFTING = {}, {}, {}
for _, id in ipairs(CRAFTS) do CRAFTING[id] = true end

local function On()
    return S.Get("enabled") and S.Get("skillUpPlanFull")
end

local function Name(id)
    local data = ns.RecipeData[id]
    return data and C_Spell.GetSpellName(data.skillSpell) or TEXT_UNKNOWN
end

local function Money(copper)
    if copper >= 0 then return Text.Money(copper) end
    return Text.Hex(Style.PROFIT_RGB) .. Text.Money(-copper, true) .. "|r"
end

local function Yours()
    slots[1], slots[2], slots[3], slots[4], slots[5], slots[6] = GetProfessions()
    for i = 1, PROFESSION_SLOTS do
        local id = slots[i] and select(P.C.SKILL_LINE_INDEX, GetProfessionInfo(slots[i]))
        if id and ns.RecipeData[id] and CRAFTING[id] then return id end
    end
    return CRAFTS[1]
end

local function Pick(text)
    text = text and ns.Lower(strtrim(text)) or ""
    if text ~= "" then
        for _, id in ipairs(CRAFTS) do
            if ns.Lower(Name(id)):find(text, 1, true) == 1 then return id end
        end
    end
    local open = W.frame and W.frame:IsShown() and P.Recipes.Own() and ns.RecipeFinder.Current()
    if open and CRAFTING[open] then return open end
    return line or Yours()
end

local function RecipeName(r)
    return C_Spell.GetSpellName(r.spell) or (r.item and C_Item.GetItemNameByID(r.item)) or TEXT_UNKNOWN
end

local function RankText(rank)
    local name = ns.ProfessionRank.Name(rank, Name(line))
    local level = ns.ProfessionRank.Level(rank) or 0
    local text = rank.item and TEXT_RANK_BOOK or rank.quest and TEXT_RANK_QUEST or TEXT_RANK_TRAIN
    return text:format(name, level), level > UnitLevel("player") and Style.RED_RGB or Style.RANK_RGB
end

local function StepText(step)
    local c = step.c
    local name = RecipeName(c.r)
    if c.known then return name, Style.DIFFICULTY_RGB[step.band] or T.fg end
    if c.bought then
        if step.trainAt then return TEXT_BUY_AT:format(step.trainAt, name), Style.VENDOR_RGB end
        return TEXT_BUY_STEP:format(name), Style.VENDOR_RGB
    end
    if step.trainAt then return TEXT_TRAIN_AT:format(step.trainAt, name), T.muted end
    return TEXT_TRAIN:format(name), Style.READY_RGB
end

local function Redraw()
    view:Redraw()
end

local function LeaveOut(row)
    Plan.LeaveOut(row.step.c.id)
    Redraw()
end

local function RowMenu(row, root)
    root:CreateTitle(RecipeName(row.step.c.r))
    root:CreateButton(TEXT_LEAVE_OUT, function() LeaveOut(row) end)
end

local function Where(step)
    where.data, where.skill, where.max = ns.RecipeData[line], window.plan.from, window.plan.to
    return ns.RecipeFinder.Describe(step.c.r, where)
end

local function Spot(step)
    if step.rank then return (ns.ProfessionRank.How(ns.RecipeData[line], step.rank)) end
    if step.c.known then return end
    for _, l in ipairs(Where(step)) do
        if l.npc and l.npc[P.C.NPC_MAP] > NO_MAP then return l.npc end
    end
end

local function OnRowClick(row, button)
    if not row.step then return end
    if button == "RightButton" then
        if row.step.c then ns.ContextMenu(row, RowMenu) end
        return
    end
    ns.ProfessionRank.Waypoint(Spot(row.step))
end

local function OnRowEnter(row)
    local step = row.step
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip_SuppressAutomaticCompareItem(GameTooltip)
    if step.rank then
        local npc, how = ns.ProfessionRank.How(ns.RecipeData[line], step.rank)
        GameTooltip:SetText(ns.ProfessionRank.Name(step.rank, Name(line)), T.accent.r, T.accent.g, T.accent.b)
        GameTooltip:AddLine(how, T.fg.r, T.fg.g, T.fg.b, true)
        if npc then GameTooltip:AddLine(npc[P.C.NPC_NAME], T.muted.r, T.muted.g, T.muted.b) end
    else
        local r = step.c.r
        if step.c.bought and r.recipe then GameTooltip:SetItemByID(r.recipe) else GameTooltip:SetSpellByID(r.spell) end
        if step.c.bought == "ah" then
            GameTooltip:AddLine(TEXT_FROM_AH:format(Money(step.c.train)), T.fg.r, T.fg.g, T.fg.b, true)
        elseif not step.c.known then
            for _, l in ipairs(Where(step)) do
                if l.para then GameTooltip:AddLine(" ") end
                GameTooltip:AddLine(l.text, T.fg.r, T.fg.g, T.fg.b, true)
            end
        end
    end
    GameTooltip:AddLine(" ")
    if Spot(step) then GameTooltip:AddLine(TEXT_WAYPOINT, T.accent.r, T.accent.g, T.accent.b) end
    if step.c then GameTooltip:AddLine(TEXT_LEAVE_HINT, T.muted.r, T.muted.g, T.muted.b) end
    GameTooltip:Show()
end

local function Column(row, width, anchor)
    local fs = ns.Font(row, Style.FONT, nil)
    fs:SetWidth(width)
    fs:SetJustifyH("RIGHT")
    if anchor then
        fs:SetPoint("RIGHT", anchor, "LEFT", -TEXT_GAP, 0)
    else
        fs:SetPoint("RIGHT", -ROW_IN, 0)
    end
    return fs
end

local function NewStep(parent)
    local row = CreateFrame("Button", nil, parent)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ns.Solid(row, "HIGHLIGHT", T.fg, Style.HIGHLIGHT_ALPHA):SetAllPoints()
    row.icon = P.Widgets.Crop(row:CreateTexture(nil, "ARTWORK"))
    row.icon:SetSize(ROW_H - ICON_SHRINK, ROW_H - ICON_SHRINK)
    row.icon:SetPoint("LEFT", ROW_IN, 0)
    row.cost = Column(row, COST_W)
    row.crafts = Column(row, CRAFTS_W, row.cost)
    row.range = Column(row, RANGE_W, row.crafts)
    row.name = ns.Font(row, Style.FONT, nil)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", TEXT_GAP, 0)
    row.name:SetPoint("RIGHT", row.range, "LEFT", -TEXT_GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function SetStep(row, step)
    row.step = step
    local text, color
    if step.rank then
        text, color = RankText(step.rank)
        row.icon:SetTexture(C_Spell.GetSpellTexture(ns.RecipeData[line].skillSpell))
        row.range:SetText(TEXT_AT:format(step.from))
        row.crafts:SetText("")
    else
        text, color = StepText(step)
        local r = step.c.r
        row.icon:SetTexture(r.item and C_Item.GetItemIconByID(r.item) or C_Spell.GetSpellTexture(r.spell))
        row.range:SetText(TEXT_RANGE:format(step.from, step.to))
        row.crafts:SetText(TEXT_CRAFTS:format(step.count))
    end
    row.name:SetText(text)
    P.Widgets.SetColor(row.name, color)
    row.cost:SetText(step.cost and Money(step.cost) or TEXT_UNKNOWN)
    P.Widgets.SetColor(row.cost, step.cost and T.fg or T.muted)
    return ROW_H
end

local function Summary(plan)
    local out = {}
    if not plan.has then out[#out + 1] = TEXT_NOT_LEARNED:format(Name(line)) end
    if plan.atCap then return TEXT_DONE:format(plan.to) end
    out[#out + 1] = TEXT_FROM:format(plan.from, plan.max, plan.to)
    if plan.reach < plan.to then
        out[#out + 1] = (S.Get("skillUpPlanBuy") and TEXT_STUCK_BUY or TEXT_STUCK):format(plan.reach)
    end
    local points = plan.reach - plan.from
    if plan.total then
        out[#out + 1] = TEXT_TOTAL:format(points, plan.crafts, Money(plan.total))
    else
        out[#out + 1] = TEXT_TOTAL_UNPRICED:format(points, plan.crafts)
    end
    return table.concat(out, "\n")
end

local Draw = {}

function Draw:Redraw()
    self:Clear()
    local plan = Plan.Full(line)
    window.plan = plan
    ns.SetButtonText(picker, Name(line))
    if not plan then
        summary:SetText(TEXT_NO_DATA)
        window.leftOut:Hide()
        self:Fit(EVENTS)
        return
    end
    summary:SetText(Summary(plan))
    for _, step in ipairs(plan.steps) do self:Add("step", step) end
    if #plan.steps > 0 then self:Note(plan.priced and TEXT_VENDOR or TEXT_VENDOR .. "\n" .. TEXT_UNPRICED) end
    for _, item in ipairs(plan.pending) do
        self.waitingFor[item] = true
        self.waiting = true
    end
    window.leftOut:SetShown(#plan.leftOut > 0)
    ns.SetButtonText(window.leftOut, TEXT_LEFT_OUT:format(#plan.leftOut))
    self:Fit(EVENTS)
end

local function Kinds()
    if kinds then return kinds end
    kinds = Shared.View.NewKinds()
    kinds.step = { New = NewStep, Set = SetStep }
    return kinds
end

local function Choose(id)
    line = id
    scroll:SetVerticalScroll(0)
    Redraw()
end

local function IsChosen(id)
    return id == line
end

local function PickMenu(_, root)
    for _, id in ipairs(CRAFTS) do root:CreateRadio(Name(id), IsChosen, Choose, id) end
end

local function IsOn(key)
    return S.Get(key) == true
end

local function Toggle(key)
    S.Set(key, not S.Get(key))
    Redraw()
end

local function OptionsMenu(_, root)
    root:CreateCheckbox(TEXT_BUY, IsOn, Toggle, "skillUpPlanBuy")
end

local function LeftOutMenu(_, root)
    root:CreateTitle(TEXT_LEFT_OUT_TITLE)
    for _, id in ipairs(window.plan.leftOut) do
        root:CreateButton(C_Spell.GetSpellName(id) or tostring(id), function()
            Plan.PutBack(id)
            Redraw()
        end)
    end
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, WINDOW_KEY)
    window.backdrop:Card(CARD, HEADER + CARD, CARD, FOOTER + CARD)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, PAGE)
    Parts.FooterBrand(window, PAGE)
    local left, top = CARD + INSET, HEADER + CARD + PAD
    picker = ns.Button(window, "", PICK_W, Style.SEARCH_H, function() ns.ContextMenu(picker, PickMenu) end)
    picker:SetPoint("TOPLEFT", left, -top)
    options = ns.Button(window, TEXT_OPTIONS, OPTIONS_W, Style.SEARCH_H, function()
        ns.ContextMenu(options, OptionsMenu)
    end)
    options:SetPoint("LEFT", picker, "RIGHT", BUTTON_GAP, 0)
    window.leftOut = ns.Button(window, TEXT_LEFT_OUT, OPTIONS_W, Style.SEARCH_H, function()
        ns.ContextMenu(window.leftOut, LeftOutMenu)
    end)
    window.leftOut:SetPoint("TOPRIGHT", -(CARD + INSET), -top)
    top = top + Style.SEARCH_H + SUMMARY_GAP
    summary = ns.Font(window, Style.FONT, nil, T.muted)
    summary:SetPoint("TOPLEFT", left, -top)
    summary:SetPoint("RIGHT", -(CARD + INSET), 0)
    summary:SetJustifyH("LEFT")
    scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -PAD)
    scroll:SetPoint("BOTTOMRIGHT", -(CARD + SCROLLBAR + SCROLL_GAP), FOOTER + CARD + PAD)
    view = Shared.View.New(scroll, Kinds(), Draw)
    view:SetWidth(WIDTH - left - CARD - SCROLLBAR - INSET)
    scroll:SetScrollChild(view)
end

function ns.OpenSkillUpPlan(text)
    if not On() then return end
    if not window then Build() end
    line = Pick(text)
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    scroll:SetVerticalScroll(0)
    Redraw()
end

function ns.ToggleSkillUpPlan(text)
    if window and window:IsShown() and (text or "") == "" then
        window:Hide()
    else
        ns.OpenSkillUpPlan(text)
    end
end

S.OnChange(function()
    if window and window:IsShown() and not On() then window:Hide() end
end)
