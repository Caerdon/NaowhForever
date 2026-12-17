-- /nf help, /nf move and the module commands (Core/Commands.lua), loaded with the real module list.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"):gsub("\r\n", "\n"); f:close()
    return s
end

local function Fixture(badges)
    local s = { printed = {}, opened = {}, barArgs = {}, abArgs = {}, toggled = 0, unlock = false, frames = {} }
    local ns = {
        UI = {},
        FEATURE_BADGES = badges, BADGES_LIVE = 1,
        L = function(text, ...)
            if select("#", ...) > 0 then return text:format(...) end
            return text
        end,
        Print = function(msg) s.printed[#s.printed + 1] = msg end,
        ToggleOptionsWindow = function() s.toggled = s.toggled + 1 end,
        IsUnlockModeActive = function() return s.unlock end,
        ShowUnlockMode = function() s.unlock = true end,
        HideUnlockMode = function() s.unlock = false end,
        ActionBarsCommand = function(text) s.barArgs[#s.barArgs + 1] = text end,
        ActionBarsImportCommand = function(text) s.abArgs[#s.abArgs + 1] = text end,
    }
    local env = setmetatable({
        NaowhForever = ns,
        SlashCmdList = {},
        hash_SlashCmdList = {},
        CreateFrame = function()
            local f = { events = {} }
            function f:RegisterEvent(e) self.events[e] = true end
            function f:UnregisterAllEvents() self.events = {} end
            function f:SetScript(_, fn) self.onEvent = fn end
            s.frames[#s.frames + 1] = f
            return f
        end,
        print = function(msg) s.printed[#s.printed + 1] = msg end,
        strtrim = function(t) return (t:gsub("^%s+", ""):gsub("%s+$", "")) end,
    }, { __index = _G })
    env._G = env
    local function Load(path)
        local chunk = assert(loadstring(Read(path), path))
        setfenv(chunk, env)
        chunk()
    end
    Load("Core/Options/Modules.lua")
    ns.Options.OpenModule = function(mod) s.opened[#s.opened + 1] = mod.command or mod.name end
    Load("Core/Commands.lua")
    s.ns, s.env = ns, env
    function s.fire(event)
        for _, f in ipairs(s.frames) do
            if f.events[event] then f.onEvent(f, event) end
        end
    end
    return s
end

local function Printed(s, text)
    for _, line in ipairs(s.printed) do
        if line:find(text, 1, true) then return true end
    end
    return false
end

do
    local s = Fixture(0)
    local nf = s.env.SlashCmdList.NAOWHFOREVER
    nf("help")
    check("/nf help prints a list and leaves the window alone", #s.printed > 10 and s.toggled == 0)
    check("it names /nf move", Printed(s, "/nf move"))
    for _, word in ipairs({ "/nf bars", "/nf ab", "/nf xp", "/nf lockouts", "/nf ranks", "/nf trainer", "/nf profrank",
            "/nf junk", "/nf efficiency", "/nf quiz", "/nf setup", "/nf run" }) do
        check("it names " .. word, Printed(s, word))
    end
    for _, mod in ipairs(s.ns.Options.MODULES) do
        if mod.command then
            local name = "/nf" .. mod.command
            check("it names " .. name, Printed(s, name .. ":") or Printed(s, name .. " or"))
        end
    end
    check("an alias is on its module's line", Printed(s, "/nfjournal or /nfdj: opens Dungeon Journal"))
    check("it names /nfquests and its alias", Printed(s, "/nfquests (or /nfcompleto)"))
    check("no badge code before badges launch", not Printed(s, "badges"))
    local before = #s.printed
    nf(" ? ")
    check("/nf ? prints it too", #s.printed > before and s.toggled == 0)

    local before2 = #s.printed
    s.env.SlashCmdList.NAOWHFOREVERQUESTLIST()
    check("/nfquests with Discovery off says so, not nothing", #s.printed == before2 + 1
        and Printed(s, "Discovery is switched off"))
    check("both names are the Quest List's", s.env.SLASH_NAOWHFOREVERQUESTLIST1 == "/nfquests"
        and s.env.SLASH_NAOWHFOREVERQUESTLIST2 == "/nfcompleto")

    nf("move")
    check("/nf move opens the HUD Editor", s.unlock)
    nf("hud")
    check("/nf hud closes it again", not s.unlock)
    s.env.NaowhForever_ToggleHudEditor()
    check("its key binding opens it", s.unlock)

    local opened = 0
    s.ns.ToggleSpellEfficiencyReport = function() opened = opened + 1 end
    nf("efficiency")
    check("/nf efficiency opens the Mana Efficiency window", opened == 1 and s.toggled == 0)
    local junk = 0
    s.ns.ToggleScrapList = function() junk = junk + 1 end
    nf("junk")
    nf("scrap")
    check("/nf junk opens the Junk List, and /nf scrap still does", junk == 2 and s.toggled == 0)

    nf("run")
    check("/nf run without the Dungeon Journal loaded opens the window", s.toggled == 1)
    local runs = 0
    s.ns.ToggleRunPanel = function() runs = runs + 1 end
    nf("run")
    check("/nf run shows or hides the Run Panel", runs == 1 and s.toggled == 1)

    nf("nonsense")
    check("an unknown command still opens the window", s.toggled == 2)
end

do
    local s = Fixture(0)
    local placed = {}
    s.ns.PlaceWaypoint = function(title, map, x, y) placed[#placed + 1] = { title, map, x, y } end
    local map = 1429
    s.env.C_Map = { GetBestMapForUnit = function() return map end }
    local nf = s.env.SlashCmdList.NAOWHFOREVER
    nf("help")
    check("/nf help names /nf way", Printed(s, "/nf way"))
    nf("way 45.2 67.8")
    check("/nf way x y places a Waypoint on your map", placed[1][1] == "Waypoint" and placed[1][2] == 1429
        and placed[1][3] == 45.2 and placed[1][4] == 67.8)
    nf("WAY 45.2, 67.8 Big Tree")
    check("a comma between them and a name, kept as typed", placed[2][1] == "Big Tree" and placed[2][3] == 45.2
        and placed[2][4] == 67.8)
    nf("way 45,2 67,8")
    check("decimal commas are decimals", placed[3][3] == 45.2 and placed[3][4] == 67.8 and placed[3][1] == "Waypoint")
    local before = #s.printed
    for _, bad in ipairs({ "way", "way 45", "way abc", "way 101 5", "way 5 101" }) do nf(bad) end
    check("missing or out-of-range numbers print the usage and place nothing", #placed == 3
        and #s.printed == before + 5 and s.printed[#s.printed]:find("/nf way", 1, true))
    map = nil
    nf("way 10 10")
    check("no map here says so", #placed == 3 and s.printed[#s.printed]:find("not on a map", 1, true))
end

-- Zone names (any case) and #mapIDs, here, x,y with no space, and several /way lines in one go.
do
    local s = Fixture(0)
    local placed, routes = {}, {}
    s.ns.PlaceWaypoint = function(title, map, x, y) placed[#placed + 1] = { title, map, x, y } end
    s.ns.PlaceWaypointRoute = function(title, stops) routes[#routes + 1] = { title = title, stops = stops } end
    local shared = {}
    local placesEnv = setmetatable({ _G = { NaowhForever = { Shared = shared } }, Enum = { UIMapType = { Zone = 3 } },
        C_Map = {
            GetBestMapForUnit = function() return 1429 end,
            GetMapInfo = function(map)
                return ({ [1429] = { mapID = 1429, parentMapID = 1415 }, [1415] = { mapID = 1415, parentMapID = 947 },
                    [947] = { mapID = 947, parentMapID = 0 } })[map]
            end,
            GetMapChildrenInfo = function()
                return { { mapID = 1429, name = "Elwynn Forest" }, { mapID = 1453, name = "Stormwind City" } }
            end,
        } }, { __index = _G })
    for _, path in ipairs({ "Shared/Data/SameMaps.lua", "Shared/Game/Places.lua" }) do
        local chunk = assert(loadfile(path))
        setfenv(chunk, placesEnv)
        chunk()
    end
    s.ns.Shared = shared
    s.env.C_Map = {
        GetBestMapForUnit = function() return 1426 end,
        GetPlayerMapPosition = function() return { x = 0.4125, y = 0.655 } end,
        GetMapInfo = function(map) if map == 1453 then return { mapID = map } end end,
    }
    local nf = s.env.SlashCmdList.NAOWHFOREVER
    nf("way Elwynn Forest 45.2 67.8 Goldshire")
    check("a zone's name before the numbers puts it on that zone", placed[1][1] == "Goldshire" and placed[1][2] == 1429
        and placed[1][3] == 45.2 and placed[1][4] == 67.8)
    nf("way stormwind city 50 50")
    check("in any case", placed[2][2] == 1453 and placed[2][1] == "Waypoint")
    nf("way #1453 40 60 Bank")
    check("a #mapID works too", placed[3][2] == 1453 and placed[3][1] == "Bank" and placed[3][3] == 40)
    nf("way 45.2,67.8")
    check("x,y with no space is two numbers", placed[4][2] == 1426 and placed[4][3] == 45.2 and placed[4][4] == 67.8)
    nf("way here")
    check("here is where you stand", placed[5][2] == 1426 and math.abs(placed[5][3] - 41.25) < 0.001
        and math.abs(placed[5][4] - 65.5) < 0.001 and placed[5][1] == "Waypoint")
    nf("way HERE My Camp")
    check("with its name", placed[6][1] == "My Camp")
    local before = #s.printed
    nf("way #99999 40 60")
    nf("way Nowhere Land 40 60")
    check("an unknown map or zone says so and places nothing", #placed == 6 and #s.printed == before + 2
        and s.printed[before + 1] == "No zone called #99999." and s.printed[before + 2] == "No zone called Nowhere Land.")
    nf("way 10 20 Camp /way Elwynn Forest 30 40 Mine\n/way 50 60")
    local route = routes[1]
    check("several /way lines at once are one route", #placed == 6 and route and #route.stops == 3
        and route.stops[1][1] == "Camp" and route.stops[2][2] == 1429 and route.stops[2][1] == "Mine"
        and route.stops[3][3] == 50 and route.stops[3][2] == 1426)
    nf("way 10 20 /way 999 1")
    check("one bad line places none of them", #routes == 1 and #placed == 6
        and s.printed[#s.printed]:find("/nf way", 1, true))
end

-- /way is ours only when no other addon has it by login.
do
    local s = Fixture(0)
    check("nothing is taken before login", s.env.SLASH_NAOWHFOREVERWAY1 == nil)
    s.fire("PLAYER_LOGIN")
    check("then /way is ours", s.env.SLASH_NAOWHFOREVERWAY1 == "/way" and s.env.SlashCmdList.NAOWHFOREVERWAY ~= nil)
    local placed
    s.ns.PlaceWaypoint = function(title, map, x, y) placed = { title, map, x, y } end
    s.env.C_Map = { GetBestMapForUnit = function() return 1429 end }
    s.env.SlashCmdList.NAOWHFOREVERWAY("45 67")
    check("and places the waypoint as /nf way does", placed and placed[2] == 1429 and placed[3] == 45 and placed[4] == 67)
    local t = Fixture(0)
    t.env.SLASH_OTHERWAY1, t.env.SLASH_OTHERWAY2 = "/tt", "/WAY"
    t.env.SlashCmdList.OTHERWAY = function() end
    t.fire("PLAYER_LOGIN")
    check("another addon's /way is left alone", t.env.SlashCmdList.NAOWHFOREVERWAY == nil and t.env.SLASH_NAOWHFOREVERWAY1 == nil)
    local u = Fixture(0)
    u.env.hash_SlashCmdList["/WAY"] = function() end
    u.fire("PLAYER_LOGIN")
    check("even once the chat box has filed it away", u.env.SlashCmdList.NAOWHFOREVERWAY == nil)
end

do
    local s = Fixture(1)
    s.env.SlashCmdList.NAOWHFOREVER("help")
    check("with badges live, /nf help names /nf badges id", Printed(s, "/nf badges id"))
end

do
    local s = Fixture(0)
    local list = s.env.SlashCmdList
    list.NAOWHFOREVERBARS("  save Raid  ")
    check("/nfbars save Raid runs the bars command with its words", s.barArgs[1] == "save Raid" and #s.opened == 0)
    list.NAOWHFOREVERBARS("")
    check("/nfbars on its own opens the module", s.opened[1] == "bars" and #s.barArgs == 1)
    list.NAOWHFOREVERBIS("save Raid")
    check("other module commands ignore their words", s.opened[2] == "bis" and #s.barArgs == 1)
    local nf = list.NAOWHFOREVER
    nf("ab Raid")
    check("/nf ab Raid imports the set by its typed name", s.abArgs[1] == "Raid")
    nf("AB")
    check("/nf ab on its own passes no name", s.abArgs[2] == "")
    list.NAOWHFOREVERJOURNAL("")
    check("a module command opens its module", s.opened[3] == "journal")
    list.NAOWHFOREVERJOURNAL("brd")
    check("/nfdj brd without the Dungeon Journal loaded opens the module", s.opened[4] == "journal")
    local asked
    s.ns.JournalCommand = function(text) asked = text end
    list.NAOWHFOREVERJOURNAL(" sm cath ")
    check("/nfdj sm cath hands the Journal its words", asked == "sm cath" and #s.opened == 4)
    nf("help")
    check("/nf help names /nfdj with a dungeon", Printed(s, "/nfdj <name>"))
end

local bindings = Read("Bindings.xml")
check("a key binding for the HUD Editor",
    bindings:find('<Binding name="NAOWHFOREVER_HUD" category="BINDING_HEADER_NAOWHFOREVER">'
        .. "NaowhForever_ToggleHudEditor()</Binding>", 1, true))
check("with its name", Fixture(0).env.BINDING_NAME_NAOWHFOREVER_HUD ~= nil)
check("a key binding for the Run Panel",
    bindings:find('<Binding name="NAOWHFOREVER_RUNPANEL" category="BINDING_HEADER_NAOWHFOREVER">'
        .. "NaowhForever_ToggleRunPanel()</Binding>", 1, true))
do
    local t = Fixture(0)
    check("with its name", t.env.BINDING_NAME_NAOWHFOREVER_RUNPANEL ~= nil)
    t.env.NaowhForever_ToggleRunPanel()
    check("which says so while the Dungeon Journal is not loaded", t.printed[#t.printed]:find("Dungeon Journal", 1, true))
end
check("a key binding for the Training Planner",
    bindings:find('<Binding name="NAOWHFOREVER_TRAINING" category="BINDING_HEADER_NAOWHFOREVER">'
        .. "NaowhForever_ToggleTraining()</Binding>", 1, true))
do
    local t = Fixture(0)
    check("with its name", t.env.BINDING_NAME_NAOWHFOREVER_TRAINING ~= nil)
    t.env.NaowhForever_ToggleTraining()
    check("which says so while the Training Planner is not loaded", t.printed[#t.printed]:find("Training Planner", 1, true))
end
check("no key binding for the Damage Meter, which is not shipped", not bindings:find("DAMAGEMETER", 1, true))

local KEYED = { instance = "Instance Tracker", discovery = "Discovery", gear = "Gear & Trinkets", bless = "Blessings",
    macros = "Macros", bars = "Action Bars", buffs = "AuraBuffs", threat = "Threat Meter", pvp = "PvP",
    market = "The Market" }
do
    local t = Fixture(0)
    check("no key binding or command for the withdrawn Group Finder",
        not bindings:find("NAOWHFOREVER_LFG", 1, true) and t.env.SLASH_NAOWHFOREVERLFG1 == nil
        and t.env.BINDING_NAME_NAOWHFOREVER_LFG == nil)
end
-- A binding is named by the module's name in the options, which for these is a plainer one.
local SHOWN = { AuraBuffs = "Buff Reminders", Journeys = "Route Planner (Journeys)" }
for command, name in pairs(KEYED) do
    local key = "NAOWHFOREVER_" .. command:upper()
    check("a key binding for " .. name, bindings:find('<Binding name="' .. key
        .. '" category="BINDING_HEADER_NAOWHFOREVER">NaowhForever_ToggleModule("' .. command .. '")</Binding>', 1, true))
    local t = Fixture(0)
    check("with its name", t.env["BINDING_NAME_" .. key] == "Open " .. (SHOWN[name] or name))
    t.env.NaowhForever_ToggleModule(command)
    check("which opens its module", t.opened[#t.opened] == command)
end
do
    local t = Fixture(0)
    t.env.NaowhForever_ToggleModule("nonsense")
    check("an unknown command opens nothing", #t.opened == 0)
end

-- Modules with no slash command are bound by name.
local NAMED = { JOURNEYS = "Journeys", PROFESSIONS = "Professions", CONSUMABLEBAR = "Consumable Bar",
    SWINGTIMER = "Swing Timer" }
for key, name in pairs(NAMED) do
    check("a key binding for " .. name, bindings:find('<Binding name="NAOWHFOREVER_' .. key
        .. '" category="BINDING_HEADER_NAOWHFOREVER">NaowhForever_ToggleModule("' .. name .. '")</Binding>', 1, true))
    local t = Fixture(0)
    check("with its name", t.env["BINDING_NAME_NAOWHFOREVER_" .. key] == "Open " .. (SHOWN[name] or name))
    t.env.NaowhForever_ToggleModule(name)
    check("which opens its module", t.opened[#t.opened] == name)
end
for key in bindings:gmatch('<Binding name="(NAOWHFOREVER_[%w_]+)"[^>]*>NaowhForever_ToggleModule') do
    local id = key:match("^NAOWHFOREVER_(.+)$")
    check(key .. " is one of the keyed modules", KEYED[id:lower()] or NAMED[id])
end

-- The Top Bar has no tabs of its own: its key opens the QoL Interface page. Window features open their window.
do
    local t = Fixture(0)
    check("a key binding for the Top Bar", bindings:find('NAOWHFOREVER_TOPBAR" category="BINDING_HEADER_NAOWHFOREVER">'
        .. "NaowhForever_OpenTopBar()</Binding>", 1, true))
    check("with its name", t.env.BINDING_NAME_NAOWHFOREVER_TOPBAR == "Open Top Bar")
    local page
    t.ns.OpenOptionsWindow = function(name) page = name end
    t.ns.TopBar = nil
    t.env.NaowhForever_OpenTopBar()
    check("which says so while QoL, and the Top Bar in it, is not loaded", page == nil
        and t.printed[#t.printed]:find("Top Bar", 1, true))
    t.ns.TopBar = {}
    t.env.NaowhForever_OpenTopBar()
    check("and otherwise opens QoL > Interface", page == "QoL/Interface")
end
for key, window in pairs({ SCRAP = { "scrap", "ToggleScrapList", "Junk List", "Quality of Life" },
        DISENCHANT = { "disenchant", "ToggleDisenchant", "Disenchant", "Professions" },
        QUIZ = { "quiz", "ToggleQuiz", "Quiz", "Quality of Life" }, AIM = { "aim", "ToggleAimTrainer", "Aim Trainer", "Quality of Life" },
        EFFICIENCY = { "efficiency", "ToggleSpellEfficiencyReport", "Mana Efficiency", "Quality of Life" } }) do
    local t = Fixture(0)
    check("a key binding for the " .. window[3], bindings:find('NAOWHFOREVER_' .. key .. '" category="BINDING_HEADER_NAOWHFOREVER">'
        .. 'NaowhForever_ToggleWindow("' .. window[1] .. '")</Binding>', 1, true))
    check("with its name", t.env["BINDING_NAME_NAOWHFOREVER_" .. key] == "Open " .. window[3])
    t.env.NaowhForever_ToggleWindow(window[1])
    check("which names the addon that is off while it is not loaded",
        t.printed[#t.printed] == window[4] .. " is switched off. Turn it on under Settings > Modules.")
    local toggled = 0
    t.ns[window[2]] = function() toggled = toggled + 1 end
    t.env.NaowhForever_ToggleWindow(window[1])
    check("and otherwise toggles it", toggled == 1)
end

-- Forever's own bindings have no Totem Bar keys, so the totem bar's buttons are bound here by click.
do
    local t = Fixture(0)
    check("the totem keys have their own Key Bindings section", t.env.BINDING_HEADER_NAOWHFOREVER_TOTEMS == "Totem Bar")
    local totems = { MultiCastSummonSpellButton = "Call Totems", MultiCastRecallSpellButton = "Totemic Recall",
        MultiCastActionButton1 = "Page 1, Totem 1", MultiCastActionButton4 = "Page 1, Totem 4",
        MultiCastActionButton5 = "Page 2, Totem 1", MultiCastActionButton12 = "Page 3, Totem 4" }
    for button, name in pairs(totems) do
        check(button .. " is named " .. name, t.env["BINDING_NAME_CLICK " .. button .. ":LeftButton"] == name)
    end
    local bound = 0
    for button in bindings:gmatch('<Binding name="CLICK (MultiCast%w+):LeftButton" category="BINDING_HEADER_NAOWHFOREVER_TOTEMS"/>') do
        check("the " .. button .. " key has a name", t.env["BINDING_NAME_CLICK " .. button .. ":LeftButton"] ~= nil)
        bound = bound + 1
    end
    check("every totem bar button has a key: Call, Recall and three pages of four", bound == 14)
end

do
    local t = Fixture(0)
    local trinketBar = Read("NaowhForever_Combat/GearSets/UI/TrinketBar.lua")
    check("the Trinket Bar's slots are named for their keys",
        trinketBar:find('CreateFrame("Button", "NaowhForeverTrinket" .. i,', 1, true) ~= nil)
    for i = 1, 2 do
        local button = "NaowhForeverTrinket" .. i
        check("Trinket " .. i .. " has a key binding", bindings:find('<Binding name="CLICK ' .. button
            .. ':LeftButton" category="BINDING_HEADER_NAOWHFOREVER"/>', 1, true) ~= nil)
        check("named Trinket " .. i, t.env["BINDING_NAME_CLICK " .. button .. ":LeftButton"] == "Trinket " .. i)
    end
end

do
    local t = Fixture(0)
    local env, shop = t.env
    local run = env.SlashCmdList.NAOWHFOREVER
    t.ns.OpenRaidReady = function(open) shop = open end
    t.ns.OpenAltDashboard = function() shop = "alts" end
    t.ns.OpenUpgradePlanner = function() shop = "upgrades" end
    run("alts")
    check("opens the dashboard", shop == "alts")
    run("upgrades")
    check("opens the planner", shop == "upgrades")
    run("ready")
    check("ready opens the checks", shop == false)
    run("raidshop")
    check("raidshop opens shopping", shop == true)
    env.InCombatLockdown = function() return false end
    env.Enum = { AddOnProfilerMetric = { RecentAverageTime = 1, PeakTime = 2, CountTimeOver5Ms = 3 } }
    run("perf")
    check("missing profiler", Printed(t, "unavailable"))
    env.C_AddOnProfiler = {
        GetApplicationMetric = function() return 10 end,
        GetAddOnMetric = function(_, metric) return metric == 1 and 0.25 or 2 end,
    }
    env.C_AddOns = {
        GetNumAddOns = function() return 3 end, IsAddOnLoaded = function() return true end,
        GetAddOnInfo = function(i) return ({ "NaowhForever", "Other", "NaowhForever_RaidTools" })[i] end,
    }
    env.GetAddOnMemoryUsage = function() return 1024 end
    env.UpdateAddOnMemoryUsage = function() end
    run("perf")
    check("only this suite as a fraction of frame time", Printed(t, "0.500 ms (5.00% of frame), 2.0 MB"))
end

local toc = Read("NaowhForever.toc")
local s = Fixture(0)
for fn in toc:gmatch("## AddonCompartmentFunc%w*: (%S+)") do
    check("the compartment's " .. fn .. " is defined", type(s.env[fn]) == "function")
end
check("the compartment has a tooltip", toc:find("AddonCompartmentFuncOnEnter", 1, true))

print(("test-nf-commands: %d checks passed"):format(checks))
