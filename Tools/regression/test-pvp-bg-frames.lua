-- PvP Flag Carriers and Enemy Team: who holds each flag, the enemy team from the scoreboard and their
-- secure /targetexact rows. Loads NaowhForever_Combat/PvP/View/TargetRow.lua, Carriers.lua, EnemyTeam.lua
-- and the Battlegrounds settings page on stub frames; does not emulate taint, secret values or rendering.
-- From the repo root: lua5.1 Tools/regression/test-pvp-bg-frames.lua
local checks = 0
local function check(label, ok) assert(ok, label); checks = checks + 1 end

local SECRET = setmetatable({}, { __tostring = function() return "secret" end })

local function Protected(r, call)
    assert(not (r.locked and r.locked()), call .. " on a protected frame in combat")
end

local function Region()
    local r = { points = {}, shown = true }
    function r:ClearAllPoints() Protected(self, "ClearAllPoints"); self.points = {} end
    function r:SetPoint(...) Protected(self, "SetPoint"); self.points[#self.points + 1] = { ... } end
    function r:SetAllPoints() end
    function r:SetSize(w, h) Protected(self, "SetSize"); self.w, self.h = w, h end
    function r:SetWidth(w) self.w = w end
    function r:Show() Protected(self, "Show"); self.shown = true end
    function r:Hide() Protected(self, "Hide"); self.shown = false end
    function r:SetShown(v) Protected(self, "SetShown"); self.shown = v and true or false end
    function r:IsShown() return self.shown end
    function r:SetTexture(t) self.texture = t end
    function r:SetTexCoord() end
    function r:SetText(t) self.text = t end
    function r:SetTextColor(r_, g, b) self.color = { r = r_, g = g, b = b } end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    return r
end

local function Frame(template)
    local f = Region()
    f.events, f.attrs, f.template = {}, {}, template
    function f:SetScript(k, fn) self[k] = fn end
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterEvent(e) self.events[e] = nil end
    function f:UnregisterAllEvents() self.events = {} end
    function f:CreateTexture() return Region() end
    function f:RegisterForClicks() end
    function f:SetAttribute(k, v) Protected(self, "SetAttribute"); self.attrs[k] = v end
    return f
end

local function Load(opts)
    opts = opts or {}
    local settings = { enabled = false, bgFlags = false, bgFlagsPos = false, bgEnemies = false, bgEnemiesPos = false }
    local s = { built = {}, movers = {}, settings = settings, now = 100, combat = false, tickers = {}, timers = {},
        instance = opts.instance or "none", instanceID = opts.instanceID or 0, locale = opts.locale or "enUS",
        faction = "Alliance", group = {}, scores = {}, requests = 0 }
    local S = { Get = function(k) return settings[k] end }
    function S.Set(k, v) settings[k] = v end
    local P = { Settings = S, Style = { BORDER = 1, OUTLINE = "OUTLINE", HUD_CARD_ALPHA = 0.85,
        BORDER_RGB = {}, ICON_CROP = 0.08, ICON_CROP_HIGH = 0.92 } }
    function P.Enabled() return settings.enabled == true end
    function P.Readable(v) return v ~= nil and v ~= SECRET end
    function P.Needs(key) return function() return settings.enabled and settings[key] end end
    local THEME = { bg = {}, fg = { r = 1, g = 1, b = 1 }, muted = { r = 0.5, g = 0.5, b = 0.5 } }
    local ns = { L = dofile("Tools/regression/locale_stub.lua").L, PvP = P, PvPSettings = S, THEME = THEME,
        Apply = function() end, ShowUnlockMode = function() end, HideUnlockMode = function() end,
        Solid = function() return Region() end, Border = function() end,
        Font = function() return Region() end,
        Tooltip = function(f, title, body) f.tipTitle, f.tipBody = title, body end,
        UI = { AttachMover = function(holder, label, save, page, feature)
            local m = Frame()
            m.shown = false
            m.label, m.save, m.page, m.feature = label, save, page, feature
            s.movers[label] = m
            return m
        end },
        Shared = { Settings = { Page = function() return { Card = function(_, card)
            s.cards = s.cards or {}
            s.cards[card.id] = card
        end, Info = function() end } end } } }
    function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
    local env = setmetatable({ _G = { NaowhForever = ns }, UIParent = Frame(),
        GetTime = function() return s.now end,
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
        InCombatLockdown = function() return s.combat end,
        IsInInstance = function() return s.instance ~= "none", s.instance end,
        GetInstanceInfo = function() return "", s.instance, 0, "", 0, 0, false, s.instanceID end,
        GetLocale = function() return s.locale end,
        UnitFactionGroup = function() return s.faction end,
        GetNumGroupMembers = function() return #s.group end,
        UnitName = function(unit) local m = s.group[tonumber(unit:match("%d+"))]; return m and m.name end,
        UnitClass = function(unit) local m = s.group[tonumber(unit:match("%d+"))]; return m.class, m.class end,
        RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 } },
        GetNumBattlefieldScores = function() return #s.scores end,
        RequestBattlefieldScoreData = function() s.requests = s.requests + 1 end,
        C_PvP = { GetScoreInfo = function(i) return s.scores[i] end },
        C_Timer = { NewTimer = function(after, fn)
            local t = { after = after, fn = fn }
            function t.Cancel() t.cancelled = true end
            s.timers[#s.timers + 1] = t
            return t
        end, NewTicker = function(every, fn)
            local t = { every = every, fn = fn }
            function t.Cancel() t.cancelled = true end
            s.tickers[#s.tickers + 1] = t
            return t
        end },
        CreateFrame = function(_, _, parent, template)
            local f = Frame(template)
            f.parent = parent
            if template == "SecureActionButtonTemplate" then
                f.locked = function() return s.combat end
                if parent then parent.locked = f.locked end
            end
            s.built[#s.built + 1] = f
            return f
        end,
        hooksecurefunc = function(t, k, fn)
            local old = t[k]
            t[k] = function(...) local r = old(...); fn(...); return r end
        end }, { __index = _G })
    local files = { "NaowhForever_Combat/PvP/View/TargetRow.lua", "NaowhForever_Combat/PvP/Carriers.lua",
        "NaowhForever_Combat/PvP/EnemyTeam.lua", "NaowhForever_Combat/PvP/UI/BattlegroundsPage.lua" }
    for _, path in ipairs(files) do
        local chunk = assert(loadfile(path))
        setfenv(chunk, env)
        chunk()
    end
    s.flagEvents, s.flagBoot = s.built[1], s.built[2]
    s.teamEvents, s.teamBoot = s.built[3], s.built[4]
    s.flagBoot.OnEvent(s.flagBoot, "PLAYER_LOGIN")
    s.teamBoot.OnEvent(s.teamBoot, "PLAYER_LOGIN")
    s.S, s.ns, s.env = S, ns, env
    function s.Flag(event, ...) s.flagEvents.OnEvent(s.flagEvents, event, ...) end
    function s.Team(event, ...) s.teamEvents.OnEvent(s.teamEvents, event, ...) end
    function s.Secure()
        local list = {}
        for _, f in ipairs(s.built) do
            if f.template == "SecureActionButtonTemplate" then list[#list + 1] = f end
        end
        return list
    end
    return s
end

local function Holder(row) return row.parent end

do -- off: nothing built or listened to
    local s = Load({ instance = "pvp", instanceID = 489 })
    check("off: only the event and boot frames", #s.built == 4 and next(s.movers) == nil)
    check("off: no events", next(s.flagEvents.events) == nil and next(s.teamEvents.events) == nil)
    s.S.Set("enabled", true)
    check("PvP on, both off: still nothing", #s.built == 4 and next(s.flagEvents.events) == nil
        and next(s.teamEvents.events) == nil and #s.tickers == 0)
end

do -- Flag Carriers in Warsong Gulch
    local s = Load({ instance = "pvp", instanceID = 489 })
    s.group = { { name = "Glyadin", class = "WARRIOR" } }
    s.S.Set("enabled", true)
    s.S.Set("bgFlags", true)
    local rows = s.Secure()
    local alliance, horde = rows[1], rows[2]
    check("two secure macro rows on a shown holder", #rows == 2 and alliance.attrs.type1 == "macro"
        and Holder(alliance):IsShown())
    check("listens to the announcements", s.flagEvents.events.CHAT_MSG_BG_SYSTEM_HORDE
        and s.flagEvents.events.CHAT_MSG_BG_SYSTEM_ALLIANCE and s.flagEvents.events.PLAYER_ENTERING_WORLD)
    check("no carriers yet", alliance.text.text == "No carrier" and alliance.attrs.macrotext1 == nil)
    check("the mover is on the Battlegrounds page", s.movers["Flag Carriers"].feature == "PvP/Battlegrounds:flagCarriers")

    s.Flag("CHAT_MSG_BG_SYSTEM_ALLIANCE", "The Horde flag was picked up by Glyadin Skywolf!")
    check("a pickup names the carrier and aims the row at the first name", horde.text.text == "Glyadin Skywolf"
        and horde.attrs.macrotext1 == "/targetexact Glyadin")
    check("a friendly carrier is in class colour", horde.text.color.r == 0.78)
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was picked up by Orcman!")
    check("the other flag: an enemy carrier in plain text", alliance.text.text == "Orcman"
        and alliance.attrs.macrotext1 == "/targetexact Orcman" and alliance.text.color.r == 1)
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was dropped by Orcman!")
    check("dropped: the carrier goes", alliance.text.text == "No carrier" and alliance.attrs.macrotext1 == nil)
    s.Flag("CHAT_MSG_BG_SYSTEM_ALLIANCE", "Glyadin Skywolf captured the Horde flag!")
    check("captured: the carrier goes", horde.text.text == "No carrier")
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was picked up by Orcman!")
    s.Flag("CHAT_MSG_BG_SYSTEM_NEUTRAL", "The flags are now placed at their bases.")
    check("the flags placed: both clear", alliance.text.text == "No carrier" and horde.text.text == "No carrier")
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", SECRET)
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance has taken the mine!")
    check("secret and unrelated lines change nothing", alliance.text.text == "No carrier")

    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was picked up by Orcman!")
    s.combat = true
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was dropped by Orcman!")
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was picked up by Gruk!")
    check("in combat: the new carrier is shown greyed, the macro untouched",
        alliance.text.text == "Gruk" and alliance.text.color.r == 0.5
        and alliance.attrs.macrotext1 == "/targetexact Orcman"
        and alliance.tipBody:find("Leave combat", 1, true) and s.flagEvents.events.PLAYER_REGEN_ENABLED)
    s.combat = false
    s.Flag("PLAYER_REGEN_ENABLED")
    check("after combat: the row targets the new carrier", alliance.attrs.macrotext1 == "/targetexact Gruk"
        and alliance.text.color.r == 1 and not s.flagEvents.events.PLAYER_REGEN_ENABLED)

    s.combat = true
    s.ns.ShowUnlockMode()
    s.S.Set("bgFlagsPos", { point = "CENTER", relPoint = "CENTER", x = 1, y = 2 })
    s.Flag("CHAT_MSG_BG_SYSTEM_HORDE", "The Alliance Flag was dropped by Gruk!")
    check("a drop in combat keeps a tooltip naming the one a click still targets",
        alliance.text.text == "No carrier" and alliance.tipTitle == "Gruk"
        and alliance.tipBody:find("Leave combat", 1, true) and alliance.attrs.macrotext1 == "/targetexact Gruk")
    check("the HUD Editor and a move in combat touch nothing protected", not s.movers["Flag Carriers"].shown
        and #Holder(alliance).points == 1 and s.flagEvents.events.PLAYER_REGEN_ENABLED)
    s.combat = false
    s.Flag("PLAYER_REGEN_ENABLED")
    check("after combat: moved, the mover shown, the row cleared", Holder(alliance).points[1][4] == 1
        and s.movers["Flag Carriers"].shown and alliance.attrs.macrotext1 == nil and alliance.tipTitle == nil)
    s.ns.HideUnlockMode()
    s.S.Set("bgFlagsPos", false)

    s.instance, s.instanceID = "none", 0
    s.Flag("PLAYER_ENTERING_WORLD")
    check("leaving: hidden, carriers cleared, announcements dropped", not Holder(alliance):IsShown()
        and not s.flagEvents.events.CHAT_MSG_BG_SYSTEM_HORDE and alliance.attrs.macrotext1 == nil)
    s.ns.ShowUnlockMode()
    check("the HUD Editor shows it anywhere", Holder(alliance):IsShown() and s.movers["Flag Carriers"].shown)
    s.ns.HideUnlockMode()
    s.movers["Flag Carriers"].save({ point = "CENTER", relPoint = "CENTER", x = 5, y = 6 })
    check("dragged: saved", s.settings.bgFlagsPos.x == 5)
    s.cards.flagCarriers.rows[1].button()
    check("reset: the saved spot goes", s.settings.bgFlagsPos == false)
end

do -- Flag Carriers elsewhere, and toggled in combat
    local s = Load({ instance = "pvp", instanceID = 529 })
    s.S.Set("enabled", true)
    s.S.Set("bgFlags", true)
    check("Arathi Basin: built but hidden, announcements unheard", not Holder(s.Secure()[1]):IsShown()
        and not s.flagEvents.events.CHAT_MSG_BG_SYSTEM_HORDE)
    local g = Load({ instance = "pvp", instanceID = 489, locale = "deDE" })
    g.S.Set("enabled", true)
    g.S.Set("bgFlags", true)
    check("a German client: the English lines are not read", not Holder(g.Secure()[1]):IsShown()
        and not g.flagEvents.events.CHAT_MSG_BG_SYSTEM_HORDE)
    local c = Load({ instance = "pvp", instanceID = 489 })
    c.S.Set("enabled", true)
    c.combat = true
    c.S.Set("bgFlags", true)
    check("switched on in combat: nothing built until it ends", #c.Secure() == 0 and c.flagEvents.events.PLAYER_REGEN_ENABLED)
    c.combat = false
    c.Flag("PLAYER_REGEN_ENABLED")
    check("then built and shown", #c.Secure() == 2 and Holder(c.Secure()[1]):IsShown())
    c.S.Set("bgFlags", false)
    check("off: hidden and every event dropped", not Holder(c.Secure()[1]):IsShown() and next(c.flagEvents.events) == nil)
end

local function Score(name, faction, class)
    return { name = name, faction = faction, classToken = class }
end

do -- Enemy Team
    local s = Load({ instance = "pvp", instanceID = 529 })
    s.S.Set("enabled", true)
    s.S.Set("bgEnemies", true)
    local rows = s.Secure()
    check("fifteen secure rows, the first waiting", #rows == 15 and rows[1].text.text == "Waiting for the scoreboard"
        and rows[1]:IsShown() and not rows[2]:IsShown() and Holder(rows[1]):IsShown())
    check("asks for the scoreboard now and every ten seconds", s.requests == 1 and s.tickers[1].every == 10
        and s.teamEvents.events.UPDATE_BATTLEFIELD_SCORE)
    s.tickers[1].fn()
    check("the ticker wraps the request, which the client won't take as a callback",
        s.tickers[1].fn ~= s.env.RequestBattlefieldScoreData and s.requests == 2)
    s.scores = { Score("Zed", 0, "MAGE"), Score("Me", 1, "WARRIOR"), Score("Abe", 0, "WARRIOR"), Score("Odd", 0, SECRET) }
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    check("the Horde only, by name, each aimed", rows[1].text.text == "Abe" and rows[2].text.text == "Odd"
        and rows[3].text.text == "Zed" and not rows[4]:IsShown()
        and rows[1].attrs.macrotext1 == "/targetexact Abe" and rows[3].attrs.macrotext1 == "/targetexact Zed")
    check("class colour, plain when the class is unreadable", rows[3].text.color.r == 0.25 and rows[2].text.color.r == 1)

    s.scores[5] = Score("Bob", 0, "MAGE")
    s.now = 101
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    local catchUp = s.timers[#s.timers]
    check("read at most every two seconds, one catch-up read queued", rows[2].text.text == "Odd"
        and #s.timers == 1 and catchUp.after == 1)
    s.now = 102
    catchUp.fn()
    check("the catch-up read lists the newcomer", rows[2].text.text == "Bob" and rows[4].text.text == "Zed")
    s.now = 103
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    check("throttled again: another catch-up", #s.timers == 2)

    s.combat = true
    s.scores[6] = Score("Cal", 0, "MAGE")
    s.now = 106
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    check("a newcomer in combat waits: rows untouched", rows[3].text.text == "Odd" and rows[3].attrs.macrotext1 == "/targetexact Odd"
        and s.teamEvents.events.PLAYER_REGEN_ENABLED)
    s.combat = false
    s.Team("PLAYER_REGEN_ENABLED")
    check("after combat the list is redrawn", rows[3].text.text == "Cal" and rows[3].attrs.macrotext1 == "/targetexact Cal")

    s.scores = { Score(SECRET, SECRET, SECRET), Score("Abe", 0, "WARRIOR") }
    s.now = 110
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    check("secret names: one line saying so, no macros", rows[1].text.text == "Names hidden by the game until the match ends"
        and rows[1].attrs.macrotext1 == nil and not rows[2]:IsShown())

    s.combat = true
    s.S.Set("bgEnemiesPos", { point = "CENTER", relPoint = "CENTER", x = 3, y = 4 })
    check("a move in combat waits", #Holder(rows[1]).points == 1)
    s.combat = false
    s.Team("PLAYER_REGEN_ENABLED")
    check("and lands after it", Holder(rows[1]).points[1][4] == 3)

    s.instance = "none"
    s.Team("PLAYER_ENTERING_WORLD")
    check("leaving: hidden, requests stop", not Holder(rows[1]):IsShown() and s.tickers[1].cancelled
        and s.timers[2].cancelled
        and not s.teamEvents.events.UPDATE_BATTLEFIELD_SCORE)
    s.S.Set("bgEnemies", false)
    check("off: every event dropped", next(s.teamEvents.events) == nil)
end

do -- Enemy Team on a client with no way to ask for the scoreboard
    local s = Load({ instance = "pvp", instanceID = 529 })
    s.env.RequestBattlefieldScoreData = nil
    s.S.Set("enabled", true)
    s.S.Set("bgEnemies", true)
    local rows = s.Secure()
    check("no request, no ticker, still waiting for scores", #s.tickers == 0
        and rows[1].text.text == "Waiting for the scoreboard" and s.teamEvents.events.UPDATE_BATTLEFIELD_SCORE)
    s.scores = { Score("Abe", 0, "WARRIOR") }
    s.Team("UPDATE_BATTLEFIELD_SCORE")
    check("scores the game sends still list", rows[1].text.text == "Abe")
end

do -- the settings cards
    local s = Load()
    check("the Flag Carriers card's switch is bgFlags", s.cards.flagCarriers.switch == "bgFlags")
    check("the Enemy Team card's switch is bgEnemies", s.cards.enemyTeam.switch == "bgEnemies")
end

print("PASS pvp bg frames: " .. checks .. " checks")
