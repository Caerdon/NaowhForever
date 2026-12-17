-- CharactersWindow.lua: the Characters window (/nf characters): every character on your account as you last left it, and its settings cards.
local ns = _G.NaowhForever

local T = ns.THEME
local S = ns.QoLSettings
local Shared = ns.Shared
local Parts, St, View = Shared.Parts, Shared.Style, Shared.View
local Characters = ns.Characters

local PAGE = "QoL/Loot & Items"
local LEDGER = "marketLedger"
local PROF_LINKS = "profLinks"
local WIDTH, HEIGHT = 620, 600
local HEADER, PAD, FOOTER, SCROLLBAR = St.WINDOW_HEADER, St.WINDOW_PAD, St.WINDOW_FOOTER, St.SCROLLBAR
local INSET = St.CONTENT_INSET
local ICON, GAP, HOVER = St.ICON, St.GAP, St.HOVER
local TEXT_SIZE, SMALL_SIZE = St.TEXT_SIZE, St.SMALL_SIZE
local CARD_INSET = 6
local TOP_DROP = 4
local SCROLL_GAP = 4
local VIEW_SPARE = 8
local SECTION_SPACE = 8
local TEXT_GAP = 8
local LINE_GAP = 2
local ROW_PAD = 6
local VALUE_W = 120
local PERCENT = 100
local WEEK = 7 * ns.QoLConstants.SECONDS_PER_DAY
local EXALTED = 8
local CLASS_ICON = "Interface\\Icons\\ClassIcon_"
local STANDING_LABEL = "FACTION_STANDING_LABEL"
local REALM_JOIN = "-"
local JOIN, LINE = ", ", "\n"
local ITEM_EVENTS, NO_EVENTS = { "GET_ITEM_INFO_RECEIVED" }, {}

local TEXT_TITLE = ns.L("Characters")
local TEXT_SUBTITLE = ns.L("Every character on your account, as you last left it.")
local TEXT_TURNED_ON = ns.L("Characters turned on. Log in on each character once to add it.")
local TEXT_NONE = ns.L("No characters saved yet. Each one is added the next time you log in on it.")
local TEXT_ONLINE = ns.L("Playing now")
local TEXT_LEVEL = ns.L("Level %d")
local TEXT_TO_NEXT = ns.L("%d%% to %d")
local TEXT_RESTED = ns.L("Rested %d%%")
local TEXT_PROFESSIONS = ns.L("Professions: ")
local TEXT_SKILL = ns.L("%s %d/%d")
local TEXT_READY = ns.L("%s ready")
local TEXT_COOLDOWN = ns.L("%s in %s")
local TEXT_GEAR = ns.L("Item level %d")
local TEXT_SCORE = ns.L("Gear Score %s")
local TEXT_BAGS = ns.L("Bags %d of %d free")
local TEXT_BANK = ns.L("Bank %d of %d free")
local TEXT_MAIL = ns.L("%d in the mailbox")
local TEXT_REPUTATION = ns.L("Reputation: ")
local TEXT_STANDING = ns.L("%s %s %s/%s")
local TEXT_WEEK = ns.L("%s%s this week")
local TEXT_TOTAL = ns.L("%s on %d characters")
local TEXT_OPEN_PROFESSION = ns.L("Open %s")
local TEXT_PLAYING = ns.L("The character you are playing.")
local TEXT_FORGET = ns.L("Forget This Character")
local TEXT_FORGET_ASK = ns.L("Forget %s on %s? It comes back the next time you log in on it with Characters on.")
local TEXT_SAVED = ns.L("%d saved")
local TEXT_PLAN = ns.L("Plan Gear in the BiS List")
local TEXT_CANNOT_PLAN = ns.L("Turn on Plan for Other Characters in the BiS List's Stat Weights, then log in on %s once.")
local PLUS, MINUS = "+", "-"

local window, view, total
local now, waiting
local lines, parts, labels = {}, {}, {}

local function StandingLabel(reaction)
    local label = labels[reaction]
    if not label then
        label = GetText(STANDING_LABEL .. reaction, UnitSex("player")) or tostring(reaction)
        labels[reaction] = label
    end
    return label
end

local function Add(text)
    if text then parts[#parts + 1] = text end
end

local function Flush(prefix)
    if #parts > 0 then lines[#lines + 1] = (prefix or "") .. table.concat(parts, JOIN) end
    wipe(parts)
end

local function LevelLine(c)
    Add(TEXT_LEVEL:format(c.level or 0))
    if not c.maxed and c.xpMax and c.xpMax > 0 then
        Add(TEXT_TO_NEXT:format(math.floor((c.xp or 0) / c.xpMax * PERCENT), (c.level or 0) + 1))
        local rested = Characters.Rested(c, now)
        if rested and rested > 0 then Add(TEXT_RESTED:format(math.floor(rested * PERCENT))) end
    end
    Flush()
end

local function ProfessionLine(c)
    for _, prof in ipairs(c.profs or {}) do Add(TEXT_SKILL:format(prof.name, prof.rank or 0, prof.max or 0)) end
    for _, cd in pairs(c.cooldowns or {}) do
        if cd.ready <= now then
            Add(TEXT_READY:format(cd.name))
        else
            Add(TEXT_COOLDOWN:format(cd.name, SecondsToTime(cd.ready - now, true)))
        end
    end
    Flush(TEXT_PROFESSIONS)
end

local function GearLine(c)
    if c.ilvl then Add(TEXT_GEAR:format(c.ilvl)) end
    local Score = ns.NaowhScore
    if Score and Score.Links and c.gear and next(c.gear) then
        local score, complete = Score.Links(c.gear)
        waiting = waiting or not complete
        Add(TEXT_SCORE:format(Score.Colored(score, c.level)))
    end
    Flush()
end

local function Roster(c)
    local realm = (ns.AccountSettings().alts or {})[c.realm .. REALM_JOIN .. (c.faction or "")]
    return realm and realm[c.name]
end

local function BagsLine(c)
    if c.bagsTotal then Add(TEXT_BAGS:format(c.bagsFree or 0, c.bagsTotal)) end
    if c.bankTotal then Add(TEXT_BANK:format(c.bankFree or 0, c.bankTotal)) end
    local roster = Roster(c)
    if roster and (roster.mailCount or 0) > 0 then Add(TEXT_MAIL:format(roster.mailCount)) end
    Flush()
end

local function RepLine(c)
    for _, rep in pairs(c.reps or {}) do
        local label = StandingLabel(rep.reaction)
        if rep.reaction >= EXALTED then
            Add(rep.name .. " " .. label)
        else
            Add(TEXT_STANDING:format(rep.name, label, BreakUpLargeNumbers(rep.value), BreakUpLargeNumbers(rep.span)))
        end
    end
    Flush(TEXT_REPUTATION)
end

local function WeekChange(c)
    local all = ns.AccountSettings()[LEDGER]
    local data = type(all) == "table" and c.guid and all[c.guid]
    if not (data and data.goldAt and c.money) then return nil end
    local since = now - WEEK
    for i = #data.goldAt, 1, -1 do
        if data.goldAt[i] <= since then return c.money - data.gold[i] end
    end
end

local function Details(c)
    wipe(lines)
    LevelLine(c)
    ProfessionLine(c)
    GearLine(c)
    BagsLine(c)
    RepLine(c)
    local change = WeekChange(c)
    if change and change ~= 0 then
        lines[#lines + 1] = TEXT_WEEK:format(change > 0 and PLUS or MINUS, Parts.Coins(math.abs(change), true))
    end
    return table.concat(lines, LINE)
end

local function Links(c)
    local all = ns.AccountSettings()[PROF_LINKS]
    local saved = type(all) == "table" and c.guid and all[c.guid]
    return saved and saved.links
end

local function OpenProfession(alts, c, saved)
    alts.Open({ guid = c.guid, who = c.name, class = c.class, prof = saved.name, link = saved.link })
end

local function AskForget(c)
    ns.Confirm(TEXT_FORGET_ASK:format(c.name, c.realm), function() Characters.ForgetGUID(c.guid) end)
end

local function PlanGear(plan, c)
    if not plan(c.guid) then ns.Print(TEXT_CANNOT_PLAN:format(c.name)) end
end

local function FillMenu(row, root)
    local c = row.char
    root:CreateTitle(ns.ClassColoredName(c.name, c.class))
    if c.guid == UnitGUID("player") then
        root:CreateTitle(TEXT_PLAYING, WHITE_FONT_COLOR)
        return
    end
    local alts = ns.Professions and ns.Professions.Alts
    for _, saved in pairs(alts and alts.On() and Links(c) or {}) do
        root:CreateButton(TEXT_OPEN_PROFESSION:format(saved.name), function() OpenProfession(alts, c, saved) end)
    end
    local plan = ns.PlanGearFor
    if plan then root:CreateButton(TEXT_PLAN, function() PlanGear(plan, c) end) end
    root:CreateButton(TEXT_FORGET, function() AskForget(c) end)
end

local function RowClicked(row)
    ns.ContextMenu(row, function(_, root) FillMenu(row, root) end)
end

local function RowEnter(row) row.hover:Show() end
local function RowLeave(row) row.hover:Hide() end

local function NewRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row.hover = ns.Solid(row, "BACKGROUND", T.fg, HOVER)
    row.hover:SetAllPoints()
    row.hover:Hide()
    local icon = Parts.ItemIcon(row, ICON)
    icon:SetPoint("TOPLEFT", 0, -ROW_PAD)
    row.icon = icon.texture
    row.value = ns.Font(row, TEXT_SIZE, nil, T.fg)
    row.value:SetWidth(VALUE_W)
    row.value:SetPoint("TOPRIGHT", -GAP, -ROW_PAD)
    row.value:SetJustifyH("RIGHT")
    row.when = ns.Font(row, SMALL_SIZE, nil, T.muted)
    row.when:SetWidth(VALUE_W)
    row.when:SetPoint("TOPRIGHT", row.value, "BOTTOMRIGHT", 0, -LINE_GAP)
    row.when:SetJustifyH("RIGHT")
    row.name = ns.Font(row, TEXT_SIZE, nil, T.fg)
    row.name:SetPoint("TOPLEFT", icon, "TOPRIGHT", TEXT_GAP, 0)
    row.name:SetPoint("RIGHT", row.value, "LEFT", -GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.meta = ns.Font(row, SMALL_SIZE, nil, T.muted)
    row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -LINE_GAP)
    row.meta:SetPoint("RIGHT", row.when, "LEFT", -GAP, 0)
    row.meta:SetJustifyH("LEFT")
    row.meta:SetWordWrap(true)
    row:SetScript("OnClick", RowClicked)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", RowLeave)
    return row
end

local function SetRow(row, c)
    row.char = c
    row.hover:Hide()
    row.icon:SetTexture(CLASS_ICON .. (c.class or ""):lower():gsub("^%l", string.upper))
    row.name:SetText(ns.ClassColoredName(c.name, c.class))
    row.value:SetText(Parts.Coins(c.money or 0, true))
    row.when:SetText(c.guid == UnitGUID("player") and TEXT_ONLINE or c.seen and Shared.Ago(c.seen) or "")
    row.meta:SetText(Details(c))
    return math.ceil(row.name:GetStringHeight() + LINE_GAP + row.meta:GetStringHeight()) + ROW_PAD * 2
end

local kinds = View.NewKinds()
kinds.character = { New = NewRow, Set = SetRow }

local Draw = {}

function Draw:Redraw()
    self:Clear()
    now, waiting = time(), false
    local list = Characters.List()
    self:SectionLink("Account", "Alt Dashboard", ns.OpenAltDashboard)
    local realm, money, count = nil, 0, 0
    for _, c in ipairs(list) do
        if c.realm ~= realm then
            if realm then self:Space(SECTION_SPACE) end
            realm = c.realm
            self:Section(realm)
        end
        self:Add("character", c)
        money, count = money + (c.money or 0), count + 1
    end
    if count == 0 then self:Note(TEXT_NONE) end
    total.text:SetText(TEXT_TOTAL:format(Parts.Coins(money, true), count))
    total:SetWidth(math.max(1, math.ceil(total.text:GetStringWidth())))
    self:Fit(waiting and ITEM_EVENTS or NO_EVENTS)
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, "charactersWindow")
    window.backdrop:Card(CARD_INSET, HEADER + CARD_INSET, CARD_INSET, FOOTER + CARD_INSET)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, PAGE)
    Parts.FooterBrand(window, PAGE)
    total = Parts.FooterNote(window, "")
    local top = HEADER + PAD + TOP_DROP
    local scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", INSET, -top)
    scroll:SetPoint("BOTTOMRIGHT", -SCROLLBAR - SCROLL_GAP, FOOTER + PAD)
    view = View.New(scroll, kinds, Draw)
    view:SetWidth(WIDTH - INSET - SCROLLBAR - PAD - VIEW_SPARE)
    scroll:SetScrollChild(view)
    Characters.onChange = function()
        if window:IsShown() then view:QueueRedraw() end
    end
end

function ns.OpenCharacters()
    if not Characters.On() then
        S.Set("characters", true)
        ns.Print(TEXT_TURNED_ON)
    end
    if not window then Build() end
    window:SetScale(ns.UIScale(window))
    window:Show()
    window.backdrop:Paint(1)
    view:Redraw()
end

function ns.ToggleCharacters()
    if window and window:IsShown() then window:Hide() else ns.OpenCharacters() end
end

local function OpenFromCard()
    ns.OpenCharacters()
end

local function Saved()
    return TEXT_SAVED:format(#Characters.List())
end

local page = Shared.Settings.Page(PAGE, S)

page:Card({
    id = "characters", name = "Characters", order = 45, switch = "characters",
    help = "Keeps each character's level, gold, gear and more for the Characters window.",
    summary = Saved,
})

page:Window({
    order = 46,
    text = "Open Characters",
    open = OpenFromCard,
    headline = "Characters",
    detail = "Every character on your account: level, rested, gold, professions, gear, reputations and bags.",
})
