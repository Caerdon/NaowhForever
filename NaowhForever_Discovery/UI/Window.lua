-- Window.lua: Discovery's own window (/nfdiscovery): the Library Books, Sleeping Bag, Attunements, Field Journal, Quest List and Rares tabs.
local ns = _G.NaowhForever

local Discovery = ns.Discovery
local C = Discovery.C
local Library = Discovery.Library
local Bag = Discovery.Bag
local Attune = Discovery.Attune
local Field = Discovery.Field
local Style = Discovery.Style
local V = Discovery.View
local Shared = ns.Shared
local Parts = Shared.Parts

local WIDTH, HEIGHT = 760, 720
local CARD = 6
local TAB_MARGIN = 28
local SEARCH_W = 260
local TABS_TOP_GAP = 4
local SCROLL_TOP_GAP = 8
local SCROLL_GAP = 4
local PAGE = "Discovery/Library Books"
local EVENTS = { "BAG_UPDATE_DELAYED", "QUEST_TURNED_IN", "QUEST_ACCEPTED", "PLAYERBANKSLOTS_CHANGED" }
local CLASS_EVENTS = { "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "PLAYER_LEVEL_UP" }
local FILTERS = {
    { key = "books", label = "Library Books", tip = "Every book for your faction, a tick on those handed in." },
    { key = "bag", label = "Sleeping Bag", tip = "The Cozy Sleeping Bag's hidden quest chain, step by step." },
    { key = "attune", label = "Attunements", tip = "The quest chain for each dungeon key and attunement, step by step." },
    { key = "journal", label = "Field Journal", tip = "The fish you have caught, the herbs you have picked and the dishes you have cooked." },
    { key = "quests", label = "Quest List", tip = "Every quest of every zone, and where you are in each chain." },
    { key = "rares", label = "Rares", tip = "Every rare of every zone, and which of them you have killed." },
    { key = "history", label = "History", tip = "The quests you have taken, handed in and dropped, day by day." },
}
local QUEST_TABS = { quests = true, rares = true, history = true }
local PAGES = {
    { key = "fish", label = "Fish", tip = "Every fish you can catch, and where." },
    { key = "herbs", label = "Herbs", tip = "Every herb you can pick, and where it grows." },
    { key = "dishes", label = "Cooking", tip = "Every dish you can cook, and where to learn it." },
}
local ATTUNE_PAGES = {
    { key = "raids", label = "Raids", tip = "The quest chain for each raid attunement, step by step." },
    { key = "dungeons", label = "Dungeons", tip = "The quest chain for each dungeon key, step by step." },
    { key = "class", label = "Class", tip = "Your class's own quest chains and Tier 0.5, step by step." },
}
local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan" }
local GROUP_LATER, GROUP_DONE, GROUP_OTHER = "Later", "Done", "classOther"
local NO_EVENTS = {}
local TEXT_TITLE = ns.L("Discovery")
local TEXT_ABOUT = ns.L("Library books, the Sleeping Bag, a field journal, quests and rares to find around Azeroth.")
local TEXT_STEPS = ns.L("Steps")
local TEXT_OPTIONAL = ns.L("Optional")
local TEXT_NOT_FOUND = ns.L("Not found yet")
local TEXT_NOBODY = ns.L("Nobody has found this one on Forever yet.")
local TEXT_NO_BOOKS = ns.L("No books for your faction yet.")
local TEXT_SEPARATOR = "  -  "
local TEXT_FOR_FACTION = ns.L(" books for your faction")
local TEXT_SCHOOLS = "Schools of fish"
local TEXT_KEPT = ns.L("Kept for this character.")
local TEXT_KEY = "%s: %s"
local TEXT_STEP_OF = ns.L("Step %d of %d")
local TEXT_HAVE = ns.L("Done")
local TEXT_ITEM = ns.L("Item ")
local TEXT_OTHER_CLASS = ns.L("Other Class Quests")
local TEXT_ONE_OF = ns.L("One of these, whichever you are given:")
local TEXT_LATER = ns.L("Later")
local TEXT_FINISHED = ns.L("Finished")

local window, scroll, view, questScroll
local listTop, pagedTop
local filter = "books"
local page = "fish"
local attunePage = "raids"
local zones
local zoneBooks = {}
local rankCounts = {}
local opened, drawnOpen, toggles = {}, {}, {}
local nowList, laterList, doneList = {}, {}, {}

local Draw = {}

local function ZoneOrder()
    local order, seen = {}, {}
    for _, book in ipairs(ns.LibraryBooks) do
        for _, spot in ipairs(book.spots) do
            if not seen[spot[C.SPOT_MAP]] then
                seen[spot[C.SPOT_MAP]] = true
                order[#order + 1] = spot[C.SPOT_MAP]
            end
        end
    end
    return order
end

local function StepState(i, at)
    if not at or i < at then return "done" end
    if i == at then return "now" end
    return "later"
end

local function DrawBag(self)
    self:Add("bagHero")
    self:Space(Style.SECTION_GAP)
    local steps = Bag.Steps()
    local _, at = Bag.Current()
    self:Section(TEXT_STEPS, #steps)
    for i, step in ipairs(steps) do self:Add("step", step, i, StepState(i, at), i % 2 == 0) end
    local side = ns.SleepingBag.optional
    self:Section(TEXT_OPTIONAL)
    local sideDone = C_QuestLog.IsQuestFlaggedCompleted(side.done)
    self:Add("step", side, "", sideDone and "done" or "optional", false)
    self:Fit(EVENTS)
end

local function Toggle(key)
    local toggle = toggles[key]
    if not toggle then
        toggle = function()
            opened[key] = not drawnOpen[key]
            view:Redraw()
        end
        toggles[key] = toggle
    end
    return toggle
end

local function OpenSection(self, key, title, count, default)
    local open = opened[key]
    if open == nil then open = default end
    drawnOpen[key] = open
    self:SectionToggle(title, count, open, Toggle(key))
    return open
end

local function KeyLine(self, entry, at, total)
    local name = Attune.Title(entry)
    if not name then
        self.waitingFor[entry.item], self.waiting = true, true
        name = TEXT_ITEM .. entry.item
    end
    local have = at > total or Attune.Have(entry)
    return TEXT_KEY:format(name, have and TEXT_HAVE or TEXT_STEP_OF:format(at, total))
end

local function DrawKey(self, entry, open)
    local steps = Attune.Steps(entry)
    local at = Attune.At(entry)
    local rows = 0
    for _, step in ipairs(steps) do rows = rows + (type(step) == "table" and #step or 1) end
    if not OpenSection(self, entry, entry.dungeon, rows, open) then return end
    self:Note(KeyLine(self, entry, at, #steps))
    local n = 0
    for i, step in ipairs(steps) do
        if type(step) == "table" then
            self:Note(TEXT_ONE_OF)
            for _, id in ipairs(step) do
                n = n + 1
                self:Add("attune", id, i, Attune.State(id, i, at), n % 2 == 0)
            end
        else
            n = n + 1
            self:Add("attune", step, i, Attune.State(step, i, at), n % 2 == 0)
        end
    end
    self:Space(Style.SECTION_GAP)
end

local function DrawClassChain(self, chain, open)
    local first = chain.steps[1][1]
    local at, total = ns.Completo.Quests.ChainAt(chain)
    local rows = 0
    for _, step in ipairs(chain.steps) do rows = rows + #step end
    if not OpenSection(self, first, Attune.Name(first), rows, open) then return end
    self:Note(at > total and TEXT_HAVE or TEXT_STEP_OF:format(at, total))
    local n = 0
    for i, step in ipairs(chain.steps) do
        for _, id in ipairs(step) do
            n = n + 1
            self:Add("attune", id, i, Attune.ClassState(id, i, at), n % 2 == 0)
        end
    end
    self:Space(Style.SECTION_GAP)
end

local function IsKey(item)
    return item.dungeon ~= nil
end

local function LevelOrder(a, b)
    local levelA = IsKey(a) and Attune.Level(a) or a.level
    local levelB = IsKey(b) and Attune.Level(b) or b.level
    if levelA ~= levelB then return levelA < levelB end
    return (a.dungeon or a.name) < (b.dungeon or b.name)
end

local function PlaceKey(entry)
    local list = nowList
    if Attune.Finished(entry) then
        list = doneList
    elseif Attune.Unavailable(entry) or Attune.Ahead(Attune.Steps(entry)[1], Attune.At(entry)) then
        list = laterList
    end
    list[#list + 1] = entry
end

local function PlaceChain(chain)
    local at, total = ns.Completo.Quests.ChainAt(chain)
    local list = nowList
    if at > total then
        list = doneList
    elseif Attune.Ahead(chain.steps[1][1], at) then
        list = laterList
    end
    list[#list + 1] = chain
end

local function DrawList(self, list, open)
    for _, item in ipairs(list) do
        if IsKey(item) then DrawKey(self, item, open) else DrawClassChain(self, item, open) end
    end
end

local function DrawGroup(self, key, title, list)
    if #list == 0 then return end
    if OpenSection(self, attunePage .. key, title, #list, false) then DrawList(self, list, false) end
end

local function DrawLaterAndDone(self)
    DrawGroup(self, GROUP_LATER, TEXT_LATER, laterList)
    DrawGroup(self, GROUP_DONE, TEXT_FINISHED, doneList)
end

local function DrawClass(self)
    for _, entry in ipairs(ns.Attunements.list) do
        if entry.class then PlaceKey(entry) end
    end
    local chains, singles = Attune.ClassQuests()
    for _, chain in ipairs(chains) do PlaceChain(chain) end
    table.sort(nowList, LevelOrder)
    table.sort(laterList, LevelOrder)
    DrawList(self, nowList, true)
    if #singles > 0 and OpenSection(self, GROUP_OTHER, TEXT_OTHER_CLASS, #singles, true) then
        for j, id in ipairs(singles) do
            self:Add("attune", id, ns.Completo.Quests.Level(id), Attune.ClassState(id, 1, 1), j % 2 == 0)
        end
    end
    DrawLaterAndDone(self)
    self:Fit(CLASS_EVENTS)
end

local function DrawAttunements(self)
    wipe(nowList)
    wipe(laterList)
    wipe(doneList)
    if attunePage == "class" then return DrawClass(self) end
    local raids = attunePage == "raids"
    for _, entry in ipairs(ns.Attunements.list) do
        if not entry.class and (entry.raid == true) == raids then PlaceKey(entry) end
    end
    DrawList(self, nowList, true)
    DrawLaterAndDone(self)
    self:Fit(EVENTS)
end

local function GatherZone(mapID)
    wipe(zoneBooks)
    for _, book in ipairs(ns.LibraryBooks) do
        if Library.ForMe(book) then
            for _, spot in ipairs(book.spots) do
                if spot[C.SPOT_MAP] == mapID then
                    zoneBooks[#zoneBooks + 1] = book
                    zoneBooks[#zoneBooks + 1] = spot
                end
            end
        end
    end
    return #zoneBooks / 2
end

local function DrawZone(self, mapID)
    local n = GatherZone(mapID)
    if n == 0 then return 0 end
    self:Section(Library.ZoneName(mapID), n)
    for j = 1, n do
        local book, spot = zoneBooks[j * 2 - 1], zoneBooks[j * 2]
        local sub = Library.Where(spot) .. TEXT_SEPARATOR .. Library.TurnIn(book).name
        self:Add("book", book, spot, sub, j % 2 == 0)
    end
    return n
end

local function DrawUnplaced(self)
    local unplaced = 0
    for _, book in ipairs(ns.LibraryBooks) do
        if book.unplaced and Library.ForMe(book) then
            unplaced = unplaced + 1
            if unplaced == 1 then self:Section(TEXT_NOT_FOUND) end
            self:Add("book", book, nil, TEXT_NOBODY, unplaced % 2 == 0)
        end
    end
    return unplaced
end

local function DrawBooks(self)
    self:Add("hero")
    self:Space(Style.SECTION_GAP)
    local shown = 0
    for i = 1, #zones do shown = shown + DrawZone(self, zones[i]) end
    if shown + DrawUnplaced(self) == 0 then self:Note(TEXT_NO_BOOKS) end
    self:Fit(EVENTS)
end

local function CountRanks(entries)
    wipe(rankCounts)
    for _, entry in ipairs(entries) do
        local rank = Field.Rank(entry.skill) or 0
        rankCounts[rank] = (rankCounts[rank] or 0) + 1
    end
end

local function DrawJournal(self)
    self:Add("fieldHero", page)
    self:Space(Style.SECTION_GAP)
    local entries = Field.Entries(page)
    CountRanks(entries)
    local rank, n
    for _, entry in ipairs(entries) do
        local r = Field.Rank(entry.skill) or 0
        if r ~= rank then
            rank, n = r, 0
            self:Section(RANKS[r] or TEXT_SCHOOLS, rankCounts[r])
        end
        n = n + 1
        self:Add("field", page, entry, n % 2 == 0)
    end
    self:Fit(NO_EVENTS)
end

function Draw:Redraw()
    zones = zones or ZoneOrder()
    self:Clear()
    if filter == "bag" then return DrawBag(self) end
    if filter == "attune" then return DrawAttunements(self) end
    if filter == "journal" then return DrawJournal(self) end
    DrawBooks(self)
end

local function PaintNote()
    local text = TEXT_KEPT
    if filter ~= "journal" then
        local _, total = Library.Progress()
        text = total .. TEXT_FOR_FACTION
    end
    window.note.text:SetText(text)
    window.note:SetWidth(math.max(1, math.ceil(window.note.text:GetStringWidth())))
end

local function PlaceScroll(frame, top)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", CARD + Style.CONTENT_INSET, -top)
    frame:SetPoint("BOTTOMRIGHT", -(CARD + Style.SCROLLBAR + SCROLL_GAP), Style.WINDOW_FOOTER + CARD + Style.WINDOW_PAD)
end

local function ShowFilter(opening)
    local quests = QUEST_TABS[filter]
    scroll:SetShown(not quests)
    window.pages:SetShown(filter == "journal")
    window.attunePages:SetShown(filter == "attune")
    PlaceScroll(scroll, (filter == "journal" or filter == "attune") and pagedTop or listTop)
    if quests then
        ns.Completo.Tabs.Show(filter, opening)
    else
        ns.Completo.Tabs.Hide()
        PaintNote()
        view:Redraw()
    end
end

local function PickFilter(key)
    filter = key
    Parts.PaintTabs(window.filters, filter)
    scroll:SetVerticalScroll(0)
    ShowFilter(false)
end

local function PickPage(key)
    page = key
    Parts.PaintTabs(window.pages, page)
    scroll:SetVerticalScroll(0)
    view:Redraw()
end

local function PickAttunePage(key)
    attunePage = key
    Parts.PaintTabs(window.attunePages, attunePage)
    scroll:SetVerticalScroll(0)
    view:Redraw()
end

local function Build()
    local header, footer = Style.WINDOW_HEADER, Style.WINDOW_FOOTER
    window = Parts.Window(WIDTH, HEIGHT, "discoveryWindow")
    window.backdrop:Card(CARD, header + CARD, CARD, footer + CARD)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_ABOUT, PAGE)
    Parts.FooterBrand(window, PAGE)
    window.note = Parts.FooterNote(window, "")
    local left, top = CARD + Style.CONTENT_INSET, header + CARD + Style.WINDOW_PAD + TABS_TOP_GAP
    window.filters = Parts.Tabs(window, 1, FILTERS, PickFilter)
    Parts.FitTabs(window.filters, FILTERS, TAB_MARGIN, WIDTH - 2 * left)
    window.filters:SetPoint("TOPLEFT", left, -top)
    local width = WIDTH - left - CARD - Style.SCROLLBAR - Style.CONTENT_INSET
    local rowTop = top + Style.TAB_H + Style.TAB_GAP
    listTop = rowTop + SCROLL_TOP_GAP
    pagedTop = rowTop + Style.TAB_H + Style.TAB_GAP + SCROLL_TOP_GAP
    questScroll = ns.UI.SlimScroll(window)
    local search = ns.Completo.Tabs.Build(window, questScroll, width)
    search:SetSize(SEARCH_W, Style.SEARCH_H)
    search:SetPoint("LEFT", window, "TOPLEFT", left, -(rowTop + Style.TAB_H / 2))
    window.pages = Parts.Tabs(window, 1, PAGES, PickPage)
    Parts.FitTabs(window.pages, PAGES, TAB_MARGIN, WIDTH - 2 * left)
    window.pages:SetPoint("TOPLEFT", left, -rowTop)
    window.attunePages = Parts.Tabs(window, 1, ATTUNE_PAGES, PickAttunePage)
    Parts.FitTabs(window.attunePages, ATTUNE_PAGES, TAB_MARGIN, WIDTH - 2 * left)
    window.attunePages:SetPoint("TOPLEFT", left, -rowTop)
    scroll = ns.UI.SlimScroll(window)
    PlaceScroll(questScroll, pagedTop)
    view = Shared.View.New(scroll, V.Kinds, Draw)
    view:SetWidth(width)
    scroll:SetScrollChild(view)
end

local function Paint()
    window.backdrop:Paint(1)
    Parts.PaintTabs(window.filters, filter)
    Parts.PaintTabs(window.pages, page)
    Parts.PaintTabs(window.attunePages, attunePage)
    if QUEST_TABS[filter] then return end
    PaintNote()
end

local function IsShown()
    return window ~= nil and window:IsShown()
end

local function OnApply()
    if not IsShown() or QUEST_TABS[filter] then return end
    Paint()
    view:Redraw()
end

local function OnFieldChanged(changed)
    if IsShown() and filter == "journal" and (changed == nil or changed == page) then view:QueueRedraw() end
end

function ns.OpenDiscoveryWindow(tab)
    if tab then filter = tab end
    if not window then Build() end
    window:SetScale(ns.UIScale(window))
    window:Show()
    Paint()
    ShowFilter(true)
end

function ns.ToggleDiscoveryWindow(tab)
    if IsShown() and (not tab or tab == filter) then window:Hide() else ns.OpenDiscoveryWindow(tab) end
end

Field.OnChange(OnFieldChanged)
ns.OnApply(OnApply)
