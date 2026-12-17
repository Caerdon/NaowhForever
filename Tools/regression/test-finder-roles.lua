-- Run with Lua 5.1 from the repository root: Group Finder Roles.
-- Off it builds and hooks nothing. On, the Group Finder gets a Groups and a Players tab over a list of
-- our own: the game's list is only faded, never read into or written to, so nothing the add-on does
-- reaches the Group Finder's own state (writing into its data provider made the game block its
-- C_LFGList.Search). The open tab's listings that miss the role picks or are delisted are left out.
-- Players match any role they signed up with; groups are counted against what their size holds
-- (UBRS: 2 tanks). Rows are compact, take our clicks (select, or our invite menu on right-click),
-- and the Group Finder's other parts can read our selection. Our own Group Invite and Send Message
-- buttons cover the game's, which only see the game's selection; nothing of ours opens the chat box. In chat messaging
-- lockdown our list and button go and the game's come back.
local NOTHING = function() end
local frames = {}
local lockdown = false
local timers = {}

local function Region()
    local r = { shown = true }
    function r:SetPoint() end
    function r:ClearAllPoints() end
    function r:SetSize() end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetTextColor(red) self.red = red end
    function r:GetStringWidth() return 40 end
    function r:GetUnboundedStringWidth() return self.full or 40 end
    function r:SetAllPoints() end
    function r:SetAtlas(a) self.atlas = a end
    function r:SetDesaturated(d) self.desaturated = d end
    function r:SetAlpha(a) self.alpha = a end
    function r:SetJustifyH(j) self.justify = j end
    function r:SetEnabled(on) self.enabled = on and true or false end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:SetShown(s) self.shown = s and true or false end
    function r:IsShown() return self.shown end
    function r:IsVisible() return self.shown end
    function r:GetEffectiveScale() return 1 end
    function r:GetScale() return 1 end
    function r:GetWidth() return 20 end
    return r
end

local function Frame()
    local f = Region()
    f.scripts, f.events = {}, {}
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterEvent(e) self.events[e] = nil end
    function f:UnregisterAllEvents() self.events = {} end
    function f:RegisterForClicks() end
    function f:SetFrameLevel() end
    function f:GetFrameLevel() return 1 end
    function f:EnableMouse() end
    function f:CreateTexture() return Region() end
    function f:GetRegions() end
    function f:GetChildren() end
    function f:SetFrameStrata() end
    function f:HookScript(name, fn) self.hooked = self.hooked or {} self.hooked[name] = fn end
    frames[#frames + 1] = f
    return f
end

local function Row()
    local entry = Frame()
    entry.events = { LFG_LIST_SEARCH_RESULT_UPDATED = true }
    entry.scripts.OnClick = function() error("the game's own row click ran") end
    entry.NameSoloOffsetX, entry.NameSoloOffsetY, entry.NameGroupOffsetX, entry.NameGroupOffsetY = 5, 0, 0, 0
    for _, key in ipairs({ "Name", "PartyIcon", "Level", "ClassIcon", "DiscordIcon", "NewPlayerFriendlyIcon",
        "ActivityName", "PlaystyleLabel", "Highlight", "Selected" }) do
        entry[key] = Region()
    end
    entry.Highlight.shown, entry.Selected.shown = false, false
    entry.PartyIcon.GetPoint = function() return "TOPLEFT", entry, "TOPLEFT", 8, -14 end
    entry.DataDisplay = Frame()
    entry.DataDisplay.showDelistButton = true
    entry.over = false
    entry.IsMouseOver = function(self) return self.over end
    entry.GetLeft = function() return 0 end
    entry.GetRight = function() return 445 end
    entry.GetWidth = function() return 445 end
    entry.Name.GetLeft = function() return 27 end
    entry.Name.full = 500
    return entry
end

local listings = {
    [1] = { hasSelf = true, numMembers = 1, roles = { tank = true } },
    [2] = { numMembers = 1, roles = { healer = true, dps = true }, class = "PRIEST" },
    [3] = { numMembers = 1, roles = { dps = true }, class = "MAGE" },
    [4] = { numMembers = 9, act = 1, counts = { TANK = 2, HEALER = 1, DAMAGER = 6, TANK_REMAINING = 1 } },
    [5] = { numMembers = 9, act = 1, counts = { TANK = 1, HEALER = 2, DAMAGER = 6, HEALER_REMAINING = 1 } },
    [6] = { numMembers = 3, act = 3, counts = { TANK = 1, HEALER = 0, DAMAGER = 2 } },
    [7] = { numMembers = 2, act = 2, isDelisted = true, counts = { TANK = 0, HEALER = 0, DAMAGER = 2 } },
}
local activities = {
    [1] = { fullName = "Upper Blackrock Spire", maxNumPlayers = 10, mapID = 229 },
    [2] = { fullName = "Scholomance", maxNumPlayers = 5, mapID = 289 },
    [3] = { fullName = "Lower Blackrock Spire", maxNumPlayers = 5, mapID = 229 },
}

local touched = {}
local function Guarded(fields)
    return setmetatable({}, {
        __index = function(_, key)
            if fields[key] ~= nil then return fields[key] end
            touched[#touched + 1] = key
            error("the add-on reached into the game's list: " .. tostring(key), 2)
        end,
        __newindex = function(_, key) error("the add-on wrote the game's list: " .. tostring(key), 2) end,
    })
end

local blizzAlpha = { box = 1, bar = 1 }
local menus = {}
local invited = {}
local inGroup, leading = false, false
local blizzardRefreshes = 0
local resultHooks = {}
local finder = Frame()
finder.results, finder.totalResults, finder.searching, finder.searchFailed = { 1, 2, 3, 4, 5, 6, 7 }, 7, false, false
finder.CategoryDropdown, finder.NoResultsFound = Frame(), Region()
finder.ActivityDropdown = { selectedValues = {} }
function finder.ActivityDropdown:ValueIsSelected(id)
    for _, v in ipairs(self.selectedValues) do if v == id then return true end end
    return false
end
finder.ScrollBox = Guarded({
    AnchorOffsetLeft = 7, AnchorOffsetTop = -112, AnchorOffsetRight = -6, AnchorOffsetBottom = 40, ScrollBarWidth = 16,
    GetFrameLevel = function() return 3 end,
    SetAlpha = function(_, a) blizzAlpha.box = a end,
})
finder.ScrollBar = Guarded({ SetAlpha = function(_, a) blizzAlpha.bar = a end })
finder.GroupInviteButton = Guarded({ SetAlpha = function(_, a) blizzAlpha.invite = a end })
finder.SendMessageButton = Guarded({ SetAlpha = function(_, a) blizzAlpha.message = a end })
function finder:CreateSearchEntryMenu() error("the add-on opened the game's row menu") end
local fromGame = false
function finder.UpdateResults()
    assert(fromGame, "the add-on called the Group Finder's refresh")
    blizzardRefreshes = blizzardRefreshes + 1
    for _, fn in ipairs(resultHooks) do fn(finder) end
end

local box
local covers = {}
local function ScrollFrame(template)
    local f = Frame()
    if template == "UIPanelButtonTemplate" then
        function f:SetAllPoints(game) self.over = game end
        covers[#covers + 1] = f
        return f
    end
    if template ~= "WowScrollBoxList" then return f end
    box = f
    f.rows, f.pool = {}, {}
    function f:SetDataProvider(data)
        self.data = data
        for _, entry in ipairs(self.rows) do self.pool[#self.pool + 1] = entry end
        self.rows = {}
        for i, item in ipairs(data.items) do
            local entry = table.remove(self.pool) or Row()
            self.rows[i] = entry
            self.view.init(entry, item)
        end
    end
    function f:ForEachFrame(fn) for _, entry in ipairs(self.rows) do fn(entry) end end
    function f:EnumerateFrames() return ipairs(self.rows) end
    return f
end

local settings = { enabled = true }
local setHooks, applyHooks = {}, {}
local S = { Get = function(k) return settings[k] end }
function S.Set(k, v)
    settings[k] = v
    for _, fn in ipairs(setHooks) do fn(k, v) end
end
local card
local tips = {}
local prompts, whispers, printed = {}, {}, {}
local tabBar
local zoneRows = 0
local ns = { GamepadStandDown = function() return false end, GamepadWhy = NOTHING,
    QoLSettings = S,
    Apply = NOTHING,
    THEME = { muted = {}, accent = { r = 1, g = 1, b = 1 }, line = { r = 0, g = 0, b = 0 } },
    L = function(key, ...) if select("#", ...) > 0 then return key:format(...) end return key end,
    Font = function() return Region() end,
    DialogSurface = function() end,
    Solid = function() return Region() end,
    Border = function() return { SetColor = NOTHING } end,
    Tooltip = function(frame, title, body) tips[#tips + 1] = { frame = frame, title = title, body = body } end,
    ChatZonesFinderRow = function() zoneRows = zoneRows + 1 end,
    ContextMenu = function(owner, generator)
        local menu = { owner = owner, buttons = {} }
        local root = {}
        function root:CreateTitle(text) menu.title = text end
        function root:CreateButton(text, fn)
            local button = { text = text, fn = fn }
            button.SetEnabled = function(_, on) button.enabled = on end
            menu.buttons[#menu.buttons + 1] = button
            return button
        end
        generator(owner, root)
        menus[#menus + 1] = menu
    end,
    PromptText = function(title, text, maxLetters, onAccept, acceptText)
        prompts[#prompts + 1] = { title = title, text = text, max = maxLetters, accept = onAccept, button = acceptText }
    end,
    Print = function(text) printed[#printed + 1] = text end,
    Shared = {
        Parts = {
            Press = NOTHING,
            Tip = function() return true end,
            Tabs = function(_, _, items, onPick)
                tabBar = Frame()
                tabBar.items, tabBar.onPick = items, onPick
                return tabBar
            end,
            SetTabs = NOTHING,
            PaintTabs = function(bar, shown) bar.shownTab = shown end,
        },
        Style = { SMALL_SIZE = 11, TEXT_SIZE = 12, TAB_H = 22 },
        Settings = { Page = function() return { Card = function(_, c) card = c end } end },
    },
}
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
local color = { r = 1, g = 1, b = 1 }
local tooltip = setmetatable({}, { __index = function() return NOTHING end })
local env = setmetatable({
    NaowhForever = ns,
    CreateFrame = function(_, _, _, template) return ScrollFrame(template) end,
    UnitClass = function() return "Warrior", "WARRIOR" end,
    issecretvalue = function() return false end,
    issecrettable = function() return false end,
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end },
    C_ChatInfo = { InChatMessagingLockdown = function() return lockdown end,
        SendChatMessage = function(text, kind, _, to) whispers[#whispers + 1] = { text = text, kind = kind, to = to } end },
    C_LFGList = {
        GetSearchResultInfo = function(id)
            local l = listings[id]
            return l and { numMembers = l.numMembers, hasSelf = l.hasSelf, isDelisted = l.isDelisted,
                activityIDs = { l.act or 1 }, leaderName = "Leader" .. id, comment = "" }
        end,
        GetSearchResultLeaderInfo = function(id) return { lfgRoles = listings[id].roles, classFilename = listings[id].class } end,
        GetSearchResultPlayerInfo = function() return nil end,
        GetSearchResultMemberCounts = function(id) return listings[id].counts or {} end,
        GetActivityInfoTable = function(act) return activities[act] end,
        GetActiveEntryInfo = function() return nil end,
    },
    Enum = {
        LFGEntryVoiceMode = { Discord = 1 },
        AddOnRestrictionType = { Chat = 5 },
        AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 },
    },
    CreateDataProvider = function()
        local data = { items = {} }
        function data:Insert(item) self.items[#self.items + 1] = item end
        function data:GetSize() return #self.items end
        return data
    end,
    CreateScrollBoxListLinearView = function()
        local view = {}
        function view:SetElementExtent(h) self.extent = h end
        function view:SetElementInitializer(template, fn) self.template, self.init = template, fn end
        return view
    end,
    ScrollUtil = {
        InitScrollBoxListWithScrollBar = function(scrollBox, _, view) scrollBox.view = view end,
        AddManagedScrollBarVisibilityBehavior = NOTHING,
    },
    CreateAnchor = NOTHING,
    ScrollBoxConstants = { RetainScrollPosition = true },
    LFGUtil_GetActivityInfoName = function(a) return a and a.fullName end,
    LFGBrowseUtil_GetBestDisplayTypeForActivityIDs = function() return 1, 5 end,
    LFGBrowseGroupDataDisplay_Update = function(display, _, _, _, _, _, _, _, hasSelf)
        display.delist = display.showDelistButton and hasSelf
    end,
    GetGeneralPlaystyleString = function() return "" end,
    tContains = function(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end,
    RAID_CLASS_COLORS = {}, NORMAL_FONT_COLOR = color, GRAY_FONT_COLOR = color, BRIGHTBLUE_FONT_COLOR = color,
    LIGHTGREEN_FONT_COLOR = color, LIGHTGRAY_FONT_COLOR = color, LEVEL_ABBR = "Lvl",
    GameTooltip = tooltip,
    PlaySound = NOTHING,
    GROUP_INVITE = "Invite", SEND_MESSAGE = "Send Message",
    ChatFrameUtil = { SendTell = function() error("the add-on opened the chat box") end },
    IsInGroup = function() return inGroup end,
    UnitIsGroupLeader = function() return leading end,
    UnitIsGroupAssistant = function() return false end,
    C_PartyInfo = { InviteUnit = function(name) invited[#invited + 1] = name end },
    SOUNDKIT = {},
    hooksecurefunc = function(t, name, fn)
        if t == S then setHooks[#setHooks + 1] = fn
        elseif t == ns then applyHooks[#applyHooks + 1] = fn
        elseif t == finder and name == "UpdateResults" then resultHooks[#resultHooks + 1] = fn
        else error("unexpected hook " .. tostring(name)) end
    end,
}, { __index = _G })
env._G = env
env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
local function Game()
    fromGame = true
    finder:UpdateResults()
    fromGame = false
end
local chunk = assert(loadfile("NaowhForever_QoL/Questing/FinderRoles.lua"))
local first = #frames
setfenv(chunk, env)
chunk()
local events, boot = frames[first + 1], frames[first + 2]
local changed = 0
local was = ns.FinderRolesChanged
ns.FinderRolesChanged = function() changed = changed + 1 was() end
local drawn = {}
ns.FinderRolesRowDrawn = function(entry) drawn[entry] = true end

local function RunTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end

local function Shown()
    local ids = {}
    for _, item in ipairs(box.data.items) do ids[#ids + 1] = item.resultID end
    return table.concat(ids, " ")
end

local function RowOf(id)
    for _, entry in ipairs(box.rows) do
        if entry.resultID == id then return entry end
    end
end

local count = 0
local function Case(name, fn) fn(); count = count + 1; print("PASS " .. name) end

Case("the card is on Questing & Group, one short sentence", function()
    assert(card and card.switch == "finderRoles")
    assert(#card.help < 100 and not card.help:find("%. "), "help is one sentence under 100 characters")
end)

Case("off by default: nothing built, hooked or listened to", function()
    boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
    assert(next(events.events) == nil)
    assert(#resultHooks == 0 and box == nil)
    assert(blizzardRefreshes == 0)
end)

Case("on before the Group Finder loads: waits for it", function()
    S.Set("finderRoles", true)
    assert(events.events.ADDON_LOADED and #resultHooks == 0)
    assert(events.events.LFG_LIST_SEARCH_RESULT_UPDATED and events.events.ADDON_RESTRICTION_STATE_CHANGED)
end)

Case("the Group Finder loads: one hook on its results, our list over its list, tabs open on Groups", function()
    env.LFGBrowseFrame = finder
    events.scripts.OnEvent(events, "ADDON_LOADED")
    assert(not events.events.ADDON_LOADED)
    assert(#resultHooks == 1 and box and box.view.extent < 72, "compact rows in a view of our own")
    assert(box.view.template == "LFGBrowseNestedSearchEntryTemplate")
    assert(#tips == 16 and tips[1].title == "Tank" and tips[1].body == "Show players who signed up as Tank.")
    assert(tabBar and #tabBar.items == 2 and tabBar.shownTab == "groups")
    assert(blizzAlpha.box == 0 and blizzAlpha.bar == 0, "the game's list is faded under ours")
    assert(#covers == 2 and covers[1].over == finder.GroupInviteButton and covers[2].over == finder.SendMessageButton)
    assert(blizzAlpha.invite == 0 and blizzAlpha.message == 0, "the game's Group Invite and Send Message are faded under ours")
end)

Case("Groups tab: groups only, players and delisted groups left out, the game's list untouched", function()
    Game()
    assert(Shown() == "1 4 5 6", "got " .. Shown())
    assert(#touched == 0)
end)

Case("Groups need Tank: UBRS holds 2 tanks, a 5-player dungeon 1, LBRS on the same map 1", function()
    S.Set("finderNeedTank", true)
    assert(Shown() == "1 5", "got " .. Shown())
    S.Set("finderNeedTank", false)
end)

Case("Groups need Healer: UBRS holds 2 healers", function()
    S.Set("finderNeedHealer", true)
    assert(Shown() == "1 4 6", "got " .. Shown())
    S.Set("finderNeedHealer", false)
end)

Case("Players tab: players only, your own listing stays", function()
    tabBar.onPick("players")
    assert(tabBar.shownTab == "players")
    assert(Shown() == "1 2 3", "got " .. Shown())
end)

Case("a player listed as Healer and Damage shows under both, not under Tank", function()
    S.Set("finderRolesHealer", true)
    assert(Shown() == "1 2", "got " .. Shown())
    S.Set("finderRolesHealer", false)
    S.Set("finderRolesDps", true)
    assert(Shown() == "1 2 3", "got " .. Shown())
    S.Set("finderRolesDps", false)
    S.Set("finderRolesTank", true)
    assert(Shown() == "1", "got " .. Shown())
end)

local function ClassButton(class)
    local classes
    for _, f in ipairs(frames) do
        if f.buttons and f.classes then classes = f.classes end
    end
    for _, button in ipairs(classes.buttons) do
        if button.class == class then return button, classes end
    end
end

Case("classes: one click shows only that class, the next hides it, the next clears it", function()
    S.Set("finderRolesTank", false)
    local mage, popup = ClassButton("MAGE")
    assert(#popup.buttons == 9 and #tips == 16, "9 class buttons and a Classes button, each with a tooltip")
    mage.scripts.OnClick(mage)
    assert(Shown() == "1 3", "got " .. Shown())
    mage.scripts.OnClick(mage)
    assert(Shown() == "1 2", "got " .. Shown())
    assert(mage.cross.shown, "a hidden class is crossed out")
    mage.scripts.OnClick(mage)
    assert(Shown() == "1 2 3", "got " .. Shown())
end)

Case("classes and roles both have to match; a player of unknown class stays", function()
    S.Set("finderClassPRIEST", 1)
    S.Set("finderRolesDps", true)
    assert(Shown() == "1 2", "got " .. Shown())
    listings[3].class = nil
    Game()
    assert(Shown() == "1 2 3", "got " .. Shown())
    listings[3].class = "MAGE"
    S.Set("finderRolesDps", false)
    S.Set("finderClassPRIEST", 0)
    S.Set("finderRolesTank", true)
end)

Case("every listing filtered: the hint says the picks did it", function()
    listings[1].hasSelf, listings[1].roles = false, { dps = true }
    Game()
    local hint
    for _, f in ipairs(frames) do
        if f.buttons and f.hint then hint = f.hint end
    end
    assert(hint and hint.shown and hint.text == "Your Group Finder Roles picks hide every listing.")
    listings[1].hasSelf, listings[1].roles = true, { tank = true }
    S.Set("finderRolesTank", false)
    local _, popup = ClassButton("MAGE")
    popup:Show()
    tabBar.onPick("groups")
    assert(not popup.shown, "the class picker closes on the Groups tab")
    assert(not hint.shown)
    S.Set("finderClassMAGE", 1)
    assert(Shown() == "1 4 5 6", "class picks leave groups alone")
    S.Set("finderClassMAGE", 0)
end)

Case("our rows: compact, the game's row scripts and events off, no delist button, decorated", function()
    local entry = RowOf(4)
    assert(entry.height and entry.height < 72, "the frame is as tall as its slot")
    assert(entry.Name.width and entry.Name.width < 445 - 27, "the name stops inside the row")
    assert(next(entry.events) == nil, "the template's result event is unregistered")
    assert(entry.scripts.OnEvent == nil)
    assert(not RowOf(1).DataDisplay.delist, "your own listing has no delist button on our row")
    assert(entry.Name.text == "Leader4" and entry.ActivityName.text == "Upper Blackrock Spire")
    assert(drawn[entry] and zoneRows > 0, "the Group Finder and Chat Zones decorate our rows")
end)

Case("left-click selects a row for the Group Finder's panel, again clears it", function()
    local entry = RowOf(5)
    local before = changed
    entry.scripts.OnClick(entry, "LeftButton")
    assert(select(2, ns.FinderRolesSelected()) == 5 and entry.Selected.shown)
    assert(changed > before, "the panel is told")
    S.Set("finderNeedTank", S.Get("finderNeedTank"))
    assert(select(2, ns.FinderRolesSelected()) == 5 and RowOf(5).Selected.shown, "a pick change keeps the pick")
    RowOf(5).scripts.OnClick(RowOf(5), "LeftButton")
    assert(select(2, ns.FinderRolesSelected()) == nil)
end)

Case("new results clear the pick, as the game's own list does", function()
    RowOf(5).scripts.OnClick(RowOf(5), "LeftButton")
    Game()
    assert(select(2, ns.FinderRolesSelected()) == nil and not RowOf(5).Selected.shown)
end)

Case("listings outside the activity filter are dimmed, not left out", function()
    finder.ActivityDropdown.selectedValues = { 3 }
    Game()
    assert(Shown() == "1 4 5 6", "got " .. Shown())
    assert(RowOf(4).Name.red == 0.3 and RowOf(6).Name.red == 1)
    finder.ActivityDropdown.selectedValues = {}
    Game()
end)

Case("right-click opens our menu: Whisper, Group Invite for a player, never chat; your own listing takes no clicks", function()
    local group = RowOf(6)
    local extra
    local itemsHook = ns.FinderRolesMenuItems
    ns.FinderRolesMenuItems = function(root, id) extra = id root:CreateButton("Apply", NOTHING) end
    group.scripts.OnClick(group, "RightButton")
    ns.FinderRolesMenuItems = itemsHook
    local menu = menus[#menus]
    assert(menu.title == "Leader6" and #menu.buttons == 2 and menu.buttons[1].text == "Whisper"
        and menu.buttons[2].text == "Apply" and extra == 6, "a group offers Whisper and the Group Finder's items, no invite")
    menu.buttons[1].fn()
    local prompt = prompts[#prompts]
    assert(prompt.title == "Whisper Leader6" and prompt.max == 255 and prompt.button == "Send")
    prompt.accept("hi, room for a healer?")
    local sent = whispers[#whispers]
    assert(sent.text == "hi, room for a healer?" and sent.kind == "WHISPER" and sent.to == "Leader6",
        "the whisper is sent straight to the leader, not through the chat box")
    lockdown = true
    prompt.accept("later")
    lockdown = false
    assert(#whispers == 1 and #printed == 1, "chat lockdown: nothing sent, the player is told")
    tabBar.onPick("players")
    local player = RowOf(2)
    local told
    local menuHook = ns.FinderRolesMenu
    ns.FinderRolesMenu = function(id) told = id end
    player.scripts.OnClick(player, "RightButton")
    ns.FinderRolesMenu = menuHook
    menu = menus[#menus]
    assert(menu.owner == player and menu.title == "Leader2" and told == 2, "the Group Finder is told which listing the menu is for")
    assert(#menu.buttons == 2 and menu.buttons[1].text == "Whisper" and menu.buttons[2].text == "Invite"
        and menu.buttons[2].enabled, "a player can be whispered and invited")
    menu.buttons[2].fn()
    assert(invited[#invited] == "Leader2")
    inGroup = true
    player.scripts.OnClick(player, "RightButton")
    assert(not menus[#menus].buttons[2].enabled, "only a leader or assistant invites")
    leading = true
    player.scripts.OnClick(player, "RightButton")
    assert(menus[#menus].buttons[2].enabled)
    inGroup, leading = false, false
    tabBar.onPick("groups")
    local opened = #menus
    local mine = RowOf(1)
    mine.scripts.OnClick(mine, "LeftButton")
    mine.scripts.OnClick(mine, "RightButton")
    assert(select(2, ns.FinderRolesSelected()) == nil and #menus == opened)
end)

Case("our Group Invite acts on our pick and follows the group", function()
    local invite = covers[1]
    assert(not invite.enabled, "nothing picked, nothing to invite")
    RowOf(6).scripts.OnClick(RowOf(6), "LeftButton")
    assert(not invite.enabled, "a group is not invited")
    tabBar.onPick("players")
    RowOf(3).scripts.OnClick(RowOf(3), "LeftButton")
    assert(invite.enabled)
    local told
    local menuHook = ns.FinderRolesMenu
    ns.FinderRolesMenu = function(id) told = id end
    invite.scripts.OnClick(invite)
    ns.FinderRolesMenu = menuHook
    assert(invited[#invited] == "Leader3" and told == 3, "the Group Finder hears which listing was invited")
    inGroup = true
    events.scripts.OnEvent(events, "GROUP_ROSTER_UPDATE")
    assert(not invite.enabled, "joining a group as a member turns it off")
    leading = true
    events.scripts.OnEvent(events, "PARTY_LEADER_CHANGED")
    assert(invite.enabled, "and leading it turns it back on")
    inGroup, leading = false, false
    listings[3].numMembers = 2
    events.scripts.OnEvent(events, "LFG_LIST_SEARCH_RESULT_UPDATED", 3)
    assert(not invite.enabled, "the picked player forming a group turns it off")
    listings[3].numMembers = 1
    Game()
    assert(not invite.enabled, "new results clear the pick")
    tabBar.onPick("groups")
end)

Case("our Send Message whispers our pick's leader through the prompt, never the chat box", function()
    local message = covers[2]
    assert(not message.enabled, "nothing picked, nobody to message")
    RowOf(6).scripts.OnClick(RowOf(6), "LeftButton")
    assert(message.enabled, "a group's leader can be messaged")
    local sent = #whispers
    message.scripts.OnClick(message)
    local prompt = prompts[#prompts]
    assert(prompt.title == "Whisper Leader6" and prompt.button == "Send")
    prompt.accept("room for a mage?")
    assert(#whispers == sent + 1 and whispers[#whispers].to == "Leader6" and whispers[#whispers].kind == "WHISPER")
    RowOf(6).scripts.OnClick(RowOf(6), "LeftButton")
    assert(not message.enabled, "clearing the pick turns it off")
end)

Case("hover washes only the row under the mouse", function()
    local entry = RowOf(4)
    entry.scripts.OnEnter(entry)
    assert(entry.Highlight.shown)
    entry.scripts.OnLeave(entry)
    assert(not entry.Highlight.shown)
end)

Case("a group that delists while shown leaves our list without the game's refresh", function()
    local before = blizzardRefreshes
    listings[5].isDelisted = true
    events.scripts.OnEvent(events, "LFG_LIST_SEARCH_RESULT_UPDATED", 5)
    RunTimers()
    assert(Shown() == "1 4 6", "got " .. Shown())
    assert(blizzardRefreshes == before)
    listings[5].isDelisted = nil
    Game()
end)

Case("chat lockdown: our list goes, the game's list comes back, and returns after", function()
    RowOf(4).scripts.OnClick(RowOf(4), "LeftButton")
    events.scripts.OnEvent(events, "ADDON_RESTRICTION_STATE_CHANGED", 5, 1)
    assert(blizzAlpha.box == 1 and blizzAlpha.bar == 1 and blizzAlpha.invite == 1 and blizzAlpha.message == 1)
    assert(ns.FinderRolesSelected() == false and select(2, ns.FinderRolesSelected()) == nil)
    events.scripts.OnEvent(events, "ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
    assert(blizzAlpha.box == 0 and ns.FinderRolesSelected())
    lockdown = true
    Game()
    assert(blizzAlpha.box == 1 and not ns.FinderRolesSelected(), "the lockdown check covers a redraw too")
    lockdown = false
    Game()
    assert(Shown() == "1 4 5 6", "got " .. Shown())
end)

Case("EllesmereUI's Group Finder list on: ours stands aside and says why, and is back after it goes off", function()
    local theirs = { on = true }
    function theirs.Enabled() return theirs.on end
    env.EllesmereUI = { _ModuleNS = { EllesmereUIGroupFinder = theirs } }
    boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
    assert(blizzAlpha.box == 1 and blizzAlpha.bar == 1 and blizzAlpha.invite == 1 and blizzAlpha.message == 1)
    assert(not ns.FinderRolesSelected() and next(events.events) == nil)
    assert(card.switchWhy() == "EllesmereUI's Group Finder list is in use: switch it off there to use this one")
    theirs.on = false
    boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
    assert(blizzAlpha.box == 0 and blizzAlpha.invite == 0 and ns.FinderRolesSelected())
    assert(events.events.LFG_LIST_SEARCH_RESULT_UPDATED and card.switchWhy() == nil)
    env.EllesmereUI = nil
end)

Case("switched off: our list goes, the game's list is as it was, events dropped", function()
    S.Set("finderRoles", false)
    assert(blizzAlpha.box == 1 and blizzAlpha.bar == 1)
    assert(not ns.FinderRolesSelected())
    assert(next(events.events) == nil)
    assert(#touched == 0, "the game's list was never read or written past its fade")
    for _, fn in ipairs(applyHooks) do fn() end
end)

print(count .. " finder-roles checks passed")
