-- Commands.lua: /nf and each module's own command, the key binding names and the compartment entry.
local ns = _G.NaowhForever
local O = ns.Options

local MODULES, OpenModule, DisplayName = O.MODULES, O.OpenModule, O.DisplayName

local COMMAND_PREFIX = "/nf"
local SLASH_KEY = "NAOWHFOREVER"
local MODULE_ARGS = { bars = "ActionBarsCommand", gear = "GearSetsCommand", journal = "JournalCommand" }
local MODULE_KEYS = { instance = true, discovery = true, gear = true, bless = true, macros = true, bars = true,
    buffs = true, threat = true, pvp = true, market = true, lfg = true }
local NAMED_KEYS = { Journeys = "JOURNEYS", Professions = "PROFESSIONS", ["Consumable Bar"] = "CONSUMABLEBAR",
    ["Swing Timer"] = "SWINGTIMER" }
local WINDOW_KEYS = { scrap = { "ToggleScrapList", "Junk List", "Quality of Life" },
    find = { "ToggleFind", "Find", "Quality of Life" },
    disenchant = { "ToggleDisenchant", "Disenchant", "Professions" }, quiz = { "ToggleQuiz", "Quiz", "Quality of Life" },
    aim = { "ToggleAimTrainer", "Aim Trainer", "Quality of Life" },
    word = { "ToggleDailyWord", "Daily Word", "Quality of Life" },
    blocks = { "ToggleBlockDrop", "Block Drop", "Quality of Life" },
    efficiency = { "ToggleSpellEfficiencyReport", "Mana Efficiency", "Quality of Life" } }
local TOTEM_PAGES, TOTEMS_PER_PAGE = 3, 4
local TIP_TITLE = { r = 1, g = 0.82, b = 0 }
local TIP_TEXT = { r = 1, g = 1, b = 1 }
local TEXT_BRAND = "Naowh Forever"
local TEXT_CLICK = ns.L("Click to open settings.")
local TEXT_SWITCHED_OFF = ns.L("%s is switched off. Turn it on under Settings > Modules.")
local TEXT_OPEN = ns.L("Open %s")
local TEXT_HELP_TITLE = ns.L("Commands:")
local TEXT_HELP_MODULE = ns.L("%s%s: opens %s")
local TEXT_HELP_ALIAS = ns.L("%s%s or %s%s: opens %s")
local TEXT_HELP_BADGES = ns.L("/nf badges id: your badge claim code")
local TEXT_WAY_USAGE = ns.L("/nf way [zone or #mapID] <x> <y> [name], or /nf way here: a waypoint (also /way)")
local TEXT_WAY_NO_MAP = ns.L("You are not on a map that takes waypoints.")
local TEXT_WAY_NO_ZONE = ns.L("No zone called %s.")
local TEXT_WAYPOINT = ns.L("Waypoint")
local MAX_COORD = 100
local WAY_SLASH, WAY_KEY = "/way", "NAOWHFOREVERWAY"
local WAY_SPLIT = "%s*/[Ww][Aa][Yy]%s+"
local WAY_HERE = "here"
local HELP_LINES = {
    ns.L("/nf: opens the settings"),
    "/nf help: this list",
    ns.L("/nf move (or /nf hud): opens or closes the HUD Editor"),
    ns.L("/nf bars save, restore, test or delete <name>: your action bar sets; /nf bars list lists them"),
    ns.L("/nf ab <name>: imports a saved action bar set; /nf ab lists them"),
    ns.L("/nfgear equip, toggle or off <set>: puts a gear set on, swaps between two, or takes it off"),
    ns.L("/nf xp start, pause or reset: the XP ticker"),
    ns.L("/nf lockouts: your raid and dungeon lockouts"),
    ns.L("/nf windows reset: the game's windows back in their usual place and size"),
    ns.L("/nf run: shows or hides the Run Panel in a dungeon"),
    ns.L("/nf ranks: higher ranks to put on your bars"),
    ns.L("/nf trainer: a waypoint to your nearest class trainer"),
    ns.L("/nf palette <name>, scope, gradient, windows, list, on, off, apply or restore: colors EllesmereUI with your Naowh theme"),
    ns.L("/nf find <name>: find a town service, quest or rare, for a waypoint"),
    TEXT_WAY_USAGE,
    "/nf profrank: your professions' next ranks",
    ns.L("/nf junk: the Junk List"),
    ns.L("/nf characters: every character on your account"),
    ns.L("/nf checklist, /nf session, /nf materials, /nf prep, /nf combatprep"),
    ns.L("/nf next, /nf roadmap, /nf rep, /nf attune, /nf gaps"),
    ns.L("/nf search, /nf center, /nf optimize, /nf weekly, /nf gold, /nf analytics, /nf experience"),
    ns.L("/nf alts: Alt Dashboard"),
    ns.L("/nf upgrades: Upgrade Planner"),
    ns.L("/nf efficiency: Mana Efficiency, every rank of your mana spells"),
    ns.L("/nf shopping: the Professions Shopping List"),
    ns.L("/nf skillup <profession>: the Skill-up Plan to 300"),
    ns.L("/nf raidlist: the Raid List of raid consumables"),
    ns.L("/nf ready and /nf raidshop: Raid Ready and Smart Shopping"),
    ns.L("/nf perf: recent frame time and memory by addon"),
    ns.L("/nf sets: the Dungeon Journal's Item Sets"),
    ns.L("/nfdj <name>: opens that dungeon (short names such as brd work too), or searches the Dungeon Journal for it"),
    ns.L("/nf quiz: the WoW quiz"),
    ns.L("/nf word: the Daily Word"),
    ns.L("/nf blocks: Block Drop"),
    "/nf setup: the onboarding",
    ns.L("/nfquests (or /nfcompleto): the Quest List, in Discovery"),
}

function _G.NaowhForever_OnCompartmentClick()
    ns.ToggleOptionsWindow()
end

function _G.NaowhForever_OnCompartmentEnter(_, button)
    local title, text = ns.ThemeTint("accent", TIP_TITLE), ns.ThemeTint("fg", TIP_TEXT)
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(TEXT_BRAND, title.r, title.g, title.b)
    GameTooltip:AddLine(ns.L(TEXT_CLICK), text.r, text.g, text.b)
    GameTooltip:Show()
end

function _G.NaowhForever_OnCompartmentLeave()
    GameTooltip:Hide()
end

function _G.NaowhForever_ToggleHudEditor()
    if ns.IsUnlockModeActive() then ns.HideUnlockMode() else ns.ShowUnlockMode() end
end

local function Performance()
    if InCombatLockdown() then return ns.Print(ns.L("Check performance after combat.")) end
    local p, m = _G.C_AddOnProfiler, Enum.AddOnProfilerMetric
    if not (p and m and p.GetAddOnMetric and p.GetApplicationMetric and m.RecentAverageTime
        and m.PeakTime and m.CountTimeOver5Ms) then
        return ns.Print(ns.L("Profiler unavailable on this client."))
    end
    local frame = p.GetApplicationMetric(m.RecentAverageTime)
    local rows, total, memory = {}, 0, 0
    UpdateAddOnMemoryUsage()
    for i = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(i)
        if name and (name == "NaowhForever" or name:match("^NaowhForever_")) and C_AddOns.IsAddOnLoaded(i) then
            local avg = p.GetAddOnMetric(name, m.RecentAverageTime)
            local kb = GetAddOnMemoryUsage(i)
            if avg then
                total, memory = total + avg, memory + kb
                rows[#rows + 1] = { name = name, avg = avg, kb = kb }
            end
        end
    end
    if not (frame and frame > 0 and rows[1]) then return ns.Print(ns.L("No profiler samples yet.")) end
    table.sort(rows, function(a, b) return a.avg > b.avg end)
    ns.Print(ns.L("Recent average %.3f ms (%.2f%% of frame), %.1f MB"):format(total, 100 * total / frame, memory / 1024))
    for i = 1, math.min(5, #rows) do
        local row = rows[i]
        local peak = p.GetAddOnMetric(row.name, m.PeakTime)
        local spikes = p.GetAddOnMetric(row.name, m.CountTimeOver5Ms)
        ns.Print(ns.L("%s  %.3f ms  %.1f MB  peak %.2f ms  over 5 ms x%d"):format(
            row.name, row.avg, row.kb / 1024, peak or 0, spikes or 0))
    end
end

local function PrintHelp()
    ns.Print(TEXT_HELP_TITLE)
    for _, line in ipairs(HELP_LINES) do print(line) end
    for _, mod in ipairs(MODULES) do
        if mod.alias then
            print(TEXT_HELP_ALIAS:format(COMMAND_PREFIX, mod.command, COMMAND_PREFIX, mod.alias, DisplayName(mod)))
        elseif mod.command then
            print(TEXT_HELP_MODULE:format(COMMAND_PREFIX, mod.command, DisplayName(mod)))
        end
    end
    if ns.FEATURE_BADGES == ns.BADGES_LIVE then print(TEXT_HELP_BADGES) end
end

local function Coords(text)
    local x, y, title = text:match("^(%d+[.,]?%d*),?%s+(%d+[.,]?%d*)%s*(.-)$")
    if not x then x, y, title = text:match("^(%d+%.?%d*),(%d+%.?%d*)%s*(.-)$") end
    x, y = tonumber(((x or ""):gsub(",", "."))), tonumber(((y or ""):gsub(",", ".")))
    if not x or x > MAX_COORD or y > MAX_COORD then return nil end
    return x, y, title
end

local function WayStop(line)
    local word, rest = line:match("^(%S+)%s*(.-)$")
    if word:lower() == WAY_HERE then
        local map = C_Map.GetBestMapForUnit("player")
        local pos = map and C_Map.GetPlayerMapPosition(map, "player")
        if not pos then return nil, TEXT_WAY_NO_MAP end
        return { rest ~= "" and rest or TEXT_WAYPOINT, map, pos.x * MAX_COORD, pos.y * MAX_COORD }
    end
    local map
    local id, after = line:match("^#(%d+)%s+(.*)$")
    if id then
        map, line = tonumber(id), after
        if not C_Map.GetMapInfo(map) then return nil, TEXT_WAY_NO_ZONE:format("#" .. id) end
    else
        local zone, coords = line:match("^(%D-)%s*(%d.*)$")
        if zone and zone ~= "" then
            map, line = ns.Shared.Places.Zone(zone), coords
            if not map then return nil, TEXT_WAY_NO_ZONE:format(zone) end
        end
    end
    local x, y, title = Coords(line)
    if not x then return nil, TEXT_WAY_USAGE end
    map = map or C_Map.GetBestMapForUnit("player")
    if not map then return nil, TEXT_WAY_NO_MAP end
    return { title ~= "" and title or TEXT_WAYPOINT, map, x, y }
end

local function WayCommand(text)
    local stops = {}
    for line in (text:gsub(WAY_SPLIT, "\n") .. "\n"):gmatch("%s*(.-)%s*\n") do
        if line ~= "" then
            local stop, problem = WayStop(line)
            if not stop then return ns.Print(problem) end
            stops[#stops + 1] = stop
        end
    end
    if #stops == 0 then return ns.Print(TEXT_WAY_USAGE) end
    if #stops == 1 then return ns.PlaceWaypoint(unpack(stops[1])) end
    ns.PlaceWaypointRoute(TEXT_WAYPOINT, stops)
end

local function WayTaken()
    if hash_SlashCmdList[WAY_SLASH:upper()] then return true end
    for key in pairs(SlashCmdList) do
        local i = 1
        while _G["SLASH_" .. key .. i] do
            if _G["SLASH_" .. key .. i]:lower() == WAY_SLASH then return true end
            i = i + 1
        end
    end
    return false
end

local function AddWay(self)
    self:UnregisterAllEvents()
    if WayTaken() then return end
    _G["SLASH_" .. WAY_KEY .. "1"] = WAY_SLASH
    SlashCmdList[WAY_KEY] = WayCommand
end

BINDING_HEADER_NAOWHFOREVER = "Naowh Forever"
BINDING_NAME_NAOWHFOREVER_JOURNAL = ns.L("Open Dungeon Journal")
BINDING_NAME_NAOWHFOREVER_BOSSLOOT = ns.L("Boss Loot at Cursor")
BINDING_NAME_NAOWHFOREVER_RUNPANEL = ns.L("Show or Hide Run Panel")
BINDING_NAME_NAOWHFOREVER_BIS = ns.L("Open BiS List")
BINDING_NAME_NAOWHFOREVER_GROUPINSPECT = ns.L("Open Group Inspect")
BINDING_NAME_NAOWHFOREVER_COMPLETO = ns.L("Open Quest List")
BINDING_NAME_NAOWHFOREVER_BAGSPACE_PICKUP = ns.L("Pick Up Cheapest Item")
BINDING_NAME_NAOWHFOREVER_HUD = ns.L("Open or Close the HUD Editor")
BINDING_NAME_NAOWHFOREVER_TRAINING = ns.L("Open Training Planner")
_G["BINDING_NAME_CLICK NaowhForeverBlessNext:LeftButton"] = ns.L("Next Blessing")
_G["BINDING_NAME_CLICK NaowhForeverBlessNextGreater:LeftButton"] = ns.L("Next Greater Blessing")
_G["BINDING_NAME_CLICK NaowhForeverFoodBarFood:LeftButton"] = ns.L("Use Best Food")
_G["BINDING_NAME_CLICK NaowhForeverFoodBarDrink:LeftButton"] = ns.L("Use Best Drink")
_G["BINDING_NAME_CLICK NaowhForeverTrinket1:LeftButton"] = ns.L("Trinket 1")
_G["BINDING_NAME_CLICK NaowhForeverTrinket2:LeftButton"] = ns.L("Trinket 2")
_G["BINDING_NAME_CLICK NaowhForeverDisenchantAll:LeftButton"] = ns.L("Disenchant Next Item")
_G["BINDING_NAME_CLICK NaowhForeverCreate:LeftButton"] = ns.L("Create Selected Recipe")
_G["BINDING_NAME_CLICK NaowhForeverFish:LeftButton"] = ns.L("One-Key Fishing")
_G["BINDING_NAME_CLICK NaowhForeverOpenWrit:LeftButton"] = ns.L("Open Next Craftsman's Writ")
BINDING_NAME_NAOWHFOREVER_FISHING_GEAR = ns.L("Put Fishing Gear Back")
BINDING_NAME_NAOWHFOREVER_MARKET_CANCEL = ns.L("Cancel Next Undercut Auction")
BINDING_NAME_NAOWHFOREVER_SKIP_STOP = ns.L("Skip to Next Stop")
BINDING_HEADER_NAOWHFOREVER_TOTEMS = ns.L("Totem Bar")
_G["BINDING_NAME_CLICK MultiCastSummonSpellButton:LeftButton"] = ns.L("Call Totems")
_G["BINDING_NAME_CLICK MultiCastRecallSpellButton:LeftButton"] = ns.L("Totemic Recall")
for i = 1, TOTEM_PAGES * TOTEMS_PER_PAGE do
    _G["BINDING_NAME_CLICK MultiCastActionButton" .. i .. ":LeftButton"] =
        ns.L("Page %d, Totem %d", math.ceil(i / TOTEMS_PER_PAGE), (i - 1) % TOTEMS_PER_PAGE + 1)
end

local function SwitchedOff(name)
    return function() ns.Print(TEXT_SWITCHED_OFF:format(ns.L(name))) end
end
NaowhForever_ToggleJournal = SwitchedOff("Dungeon Journal")
NaowhForever_BossLoot = SwitchedOff("Dungeon Journal")
NaowhForever_ToggleRunPanel = SwitchedOff("Dungeon Journal")
NaowhForever_ToggleBis = SwitchedOff("BiS List")
NaowhForever_ToggleGroupInspect = SwitchedOff("Group Inspect")
NaowhForever_ToggleCompleto = SwitchedOff("Discovery")
NaowhForever_BagSpacePickUp = SwitchedOff("Quality of Life")
NaowhForever_FishingGearOff = SwitchedOff("Quality of Life")
NaowhForever_MarketCancelNext = SwitchedOff("The Market")
NaowhForever_ToggleTraining = SwitchedOff("Training Planner")

local wayWatch = CreateFrame("Frame")
wayWatch:RegisterEvent("PLAYER_LOGIN")
wayWatch:SetScript("OnEvent", AddWay)

SLASH_NAOWHFOREVERQUESTLIST1 = "/nfquests"
SLASH_NAOWHFOREVERQUESTLIST2 = "/nfcompleto"
SlashCmdList.NAOWHFOREVERQUESTLIST = function() NaowhForever_ToggleCompleto() end

SLASH_NAOWHFOREVER1 = "/naowh"
SLASH_NAOWHFOREVER2 = "/nao"
SLASH_NAOWHFOREVER3 = "/nf"
SlashCmdList["NAOWHFOREVER"] = function(msg)
    local cmd, arg = strtrim(msg or ""):lower():match("^(%S*)%s*(.-)$")
    if ns.Planning and ns.Planning.Command(cmd, arg) then return end
    if cmd == "help" or cmd == "?" then
        PrintHelp()
    elseif cmd == "move" or cmd == "hud" then
        NaowhForever_ToggleHudEditor()
    elseif cmd == "quiz" and ns.ToggleQuiz then
        ns.ToggleQuiz()
    elseif cmd == "word" and ns.ToggleDailyWord then
        ns.ToggleDailyWord()
    elseif cmd == "blocks" and ns.ToggleBlockDrop then
        ns.ToggleBlockDrop()
    elseif cmd == "xp" and ns.XPTickerCommand then
        ns.XPTickerCommand(arg)
    elseif cmd == "dungeon" and ns.ToggleJournalWindow then
        ns.ToggleJournalWindow()
    elseif cmd == "run" and ns.ToggleRunPanel then
        ns.ToggleRunPanel()
    elseif cmd == "group" and ns.ToggleGroupInspect then
        ns.ToggleGroupInspect()
    elseif cmd == "bars" and ns.ActionBarsCommand then
        ns.ActionBarsCommand(strtrim(msg):match("^%S+%s*(.-)$"))
    elseif cmd == "ab" and ns.ActionBarsImportCommand then
        ns.ActionBarsImportCommand(strtrim(msg):match("^%S+%s*(.-)$"))
    elseif cmd == "lifts" and ns.LiftsCommand then
        ns.LiftsCommand(arg)
    elseif cmd == "windows" and ns.MoveWindowsCommand then
        ns.MoveWindowsCommand(arg)
    elseif cmd == "palette" and ns.EUI and ns.EUI.Command then
        ns.EUI.Command(arg)
    elseif cmd == "lockouts" and ns.LockoutsCommand then
        ns.LockoutsCommand()
    elseif cmd == "ranks" and ns.TrainerRankCheck then
        ns.TrainerRankCheck()
    elseif cmd == "find" and ns.OpenFind then
        ns.OpenFind(arg)
    elseif cmd == "way" then
        WayCommand(strtrim(msg):match("^%S+%s*(.-)$"))
    elseif cmd == "trainer" and ns.Training then
        ns.Training.WaypointToTrainer()
    elseif cmd == "profrank" and ns.ProfessionRankCheck then
        ns.ProfessionRankCheck()
    elseif cmd == "recipes" and ns.RecipeFinderDebug then
        ns.RecipeFinderDebug()
    elseif cmd == "townaudit" and ns.TownAudit then
        ns.TownAudit()
    elseif cmd == "itemprobe" and ns.JournalItemProbe then
        ns.JournalItemProbe()
    elseif (cmd == "mappins" or cmd == "mapcheck") and ns.DungeonMapCommand then
        ns.DungeonMapCommand(cmd)
    elseif cmd == "groupfinder" and ns.GroupFinderCommand then
        ns.GroupFinderCommand(strtrim(msg):match("^%S+%s*(.-)$"))
    elseif cmd == "badges" and ns.BadgesCommand then
        ns.BadgesCommand(arg)
    elseif cmd == "disenchant" and ns.ToggleDisenchant then
        ns.ToggleDisenchant()
    elseif cmd == "alts" and ns.OpenAltDashboard then
        ns.OpenAltDashboard()
    elseif cmd == "upgrades" and ns.OpenUpgradePlanner then
        ns.OpenUpgradePlanner()
    elseif cmd == "characters" and ns.ToggleCharacters then
        ns.ToggleCharacters()
    elseif (cmd == "junk" or cmd == "scrap") and ns.ToggleScrapList then
        ns.ToggleScrapList()
    elseif cmd == "efficiency" and ns.ToggleSpellEfficiencyReport then
        ns.ToggleSpellEfficiencyReport()
    elseif cmd == "shopping" and ns.ToggleShoppingList then
        ns.ToggleShoppingList()
    elseif cmd == "skillup" and ns.ToggleSkillUpPlan then
        ns.ToggleSkillUpPlan(arg)
    elseif cmd == "perf" then
        Performance()
    elseif (cmd == "ready" or cmd == "raidshop" or cmd == "prep") and ns.OpenRaidReady then
        ns.OpenRaidReady(cmd ~= "ready")
    elseif cmd == "raidlist" and ns.ToggleRaidList then
        ns.ToggleRaidList()
    elseif cmd == "sets" and ns.OpenItemSets then
        ns.OpenItemSets()
    elseif (cmd == "setup" or cmd == "welcome") and ns.ShowSetup then
        ns.ShowSetup()
    else
        ns.ToggleOptionsWindow()
    end
end

local function AddModuleCommand(mod)
    local key = SLASH_KEY .. mod.command:upper()
    local slashes = { COMMAND_PREFIX .. mod.command }
    if mod.alias then slashes[#slashes + 1] = COMMAND_PREFIX .. mod.alias end
    if mod.bare then slashes[#slashes + 1] = "/" .. mod.command end
    -- The game reads SLASH_<key>1, 2, ... and stops at the first missing number.
    for i, slash in ipairs(slashes) do _G["SLASH_" .. key .. i] = slash end
    SlashCmdList[key] = function(msg)
        local run = MODULE_ARGS[mod.command]
        msg = strtrim(msg or "")
        if run and msg ~= "" and ns[run] then return ns[run](msg) end
        OpenModule(mod)
    end
end

for _, mod in ipairs(MODULES) do
    if mod.command then AddModuleCommand(mod) end
    if MODULE_KEYS[mod.command] then
        _G["BINDING_NAME_NAOWHFOREVER_" .. mod.command:upper()] = TEXT_OPEN:format(DisplayName(mod))
    end
    if NAMED_KEYS[mod.name] then
        _G["BINDING_NAME_NAOWHFOREVER_" .. NAMED_KEYS[mod.name]] = TEXT_OPEN:format(DisplayName(mod))
    end
end
BINDING_NAME_NAOWHFOREVER_TOPBAR = TEXT_OPEN:format(ns.L("Top Bar"))
for key, window in pairs(WINDOW_KEYS) do
    _G["BINDING_NAME_NAOWHFOREVER_" .. key:upper()] = TEXT_OPEN:format(ns.L(window[2]))
end

function _G.NaowhForever_ToggleModule(command)
    for _, mod in ipairs(MODULES) do
        if mod.command == command or mod.name == command then return OpenModule(mod) end
    end
end

function _G.NaowhForever_OpenTopBar()
    if not ns.TopBar then
        return ns.Print(TEXT_SWITCHED_OFF:format(ns.L("Top Bar")))
    end
    ns.OpenOptionsWindow("QoL/Interface")
end

function _G.NaowhForever_ToggleWindow(key)
    local window = WINDOW_KEYS[key]
    if ns[window[1]] then ns[window[1]]() else ns.Print(TEXT_SWITCHED_OFF:format(ns.L(window[3]))) end
end
