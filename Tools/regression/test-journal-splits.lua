-- Run with Lua 5.1 from the repository root: Speedrun Splits (NaowhForever_DungeonJournal/Splits.lua, on the real
-- Kills.lua, Team.lua and Runs.lua). A run starts only from Start inside a raid; each counted boss's first kill is a
-- split from Start, another raid's kill is not; killing every counted boss ends it and keeps its total as the best;
-- Stop keeps faster splits but no total; a run is compared against the bests from when it started; Reset keeps
-- nothing; and nothing happens while it is off.
local count = 0
local function Case(name, fn) fn(); count = count + 1; print("PASS " .. name) end

local SECRET = {}
local ONYXIA_MAP, HYJAL_MAP, DEADMINES_MAP = 249, 2981, 36

local Frame = {}
local methods = {}
Frame.__index = function(_, key) return methods[key] or function() end end

function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:UnregisterAllEvents() self.events = {} end

local function Dungeons()
    return {
        { key = "HyjalSummit", name = "Hyjal Summit", instance = HYJAL_MAP, raid = 20, wings = { { bosses = {
            { npc = 1, name = "Bandalar", encounters = { 3337 } },
            { npc = 2, name = "Ancient of Decay", encounters = { 3344 } },
            { npc = 3, name = "Shared Fight", encounters = { 3344 }, with = "Ancient of Decay" },
            { npc = 4, name = "Rare", rare = true, encounters = { 9 } },
            { npc = 5, name = "The Wild King", encounters = { 3349 } },
        } } } },
        { key = "OnyxiasLair", name = "Onyxia's Lair", instance = ONYXIA_MAP, raid = 40, wings = { { bosses = {
            { npc = 10184, name = "Onyxia", encounters = { 1084 } },
        } } } },
        { key = "Deadmines", name = "The Deadmines", instance = DEADMINES_MAP, wings = { { bosses = {
            { npc = 6, name = "Rhahk'Zor", encounters = { 1 } },
        } } } },
    }
end

local function Fixture(opts)
    opts = opts or {}
    local seen = { frames = {}, now = 1000, here = nil, account = {} }
    local values = { enabled = true, runPanel = false, speedrunSplits = opts.on ~= false }
    local listeners, applied = {}, {}
    local S = {
        Get = function(key) return values[key] end,
        Set = function(key, value)
            values[key] = value
            for _, fn in ipairs(listeners) do fn(key, value) end
        end,
        OnChange = function(fn) listeners[#listeners + 1] = fn end,
    }
    local dungeons = Dungeons()
    local byKey = {}
    for _, dungeon in ipairs(dungeons) do byKey[dungeon.key] = dungeon end
    local ns = { L = dofile("Tools/regression/locale_stub.lua").L,
        Print = function() end,
        AccountSettings = function() return {} end,
        Shared = { LayerOf = function() end, Items = { YourLoot = function() end } },
        Journal = {
            Settings = S,
            C = { SECONDS_PER_MINUTE = 60, ROUND_HALF = 0.5 },
            View = { Parts = { FightLength = function(s) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end } },
            Looted = { OnAdd = function() end },
            Dungeons = function() return dungeons end,
            Get = function(key) return byKey[key] end,
            Current = function() if seen.here then return { byKey[seen.here] } end end,
            Boss = function() end,
            NpcID = function() end,
            RedrawDungeonMaps = function() end,
            CharacterData = function(key, create)
                local mine = seen.account[key]
                if mine == nil and create then
                    mine = {}
                    seen.account[key] = mine
                end
                return mine
            end,
        },
    }
    local J = ns.Journal
    function J.Numbered(boss)
        return not (boss.rare or boss.optional or boss.quest or boss.chest or boss.trash)
    end
    local env = setmetatable({
        _G = { NaowhForever = ns },
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
        CreateFrame = function()
            local f = setmetatable({ scripts = {}, events = {} }, Frame)
            seen.frames[#seen.frames + 1] = f
            return f
        end,
        issecretvalue = function(v) return v == SECRET end,
        time = function() return seen.now end,
        GetTime = function() return seen.now end,
        IsLoggedIn = function() return true end,
        GetInstanceInfo = function()
            local dungeon = seen.here and byKey[seen.here]
            return "", "raid", 1, "", 40, 0, false, dungeon and dungeon.instance or 0
        end,
        UnitXP = function() return 0 end,
        UnitXPMax = function() return 1 end,
        UnitName = function() return "Glyadin" end,
        UnitGUID = function() end,
        UnitClass = function() return "Paladin", "PALADIN" end,
        UnitGroupRolesAssigned = function() return "NONE" end,
        IsInRaid = function() return false end,
        GetNumSubgroupMembers = function() return 0 end,
        INSTANCE_RESET_SUCCESS = "%s has been reset.",
    }, { __index = _G })
    function ns.OnApply(fn) applied[#applied + 1] = fn end
    for _, path in ipairs({ "Team.lua", "Kills.lua", "Runs.lua", "Splits.lua" }) do
        local chunk = assert(loadfile("NaowhForever_DungeonJournal/" .. path))
        setfenv(chunk, env)
        chunk()
    end
    for _, fn in ipairs(applied) do fn() end

    function seen.Fire(event, ...)
        for _, f in ipairs(seen.frames) do
            if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
        end
    end
    function seen.Enter(key)
        seen.here = key
        seen.Fire("PLAYER_ENTERING_WORLD", false, false)
    end
    function seen.Kill(encounterID, after, success)
        seen.now = seen.now + (after or 0)
        seen.Fire("ENCOUNTER_START", encounterID)
        seen.Fire("ENCOUNTER_END", encounterID, "", 1, 5, success or 1)
    end
    seen.S, seen.Splits = S, J.Splits
    return seen
end

Case("Start works only inside a raid", function()
    local w = Fixture()
    w.Splits.Start()
    assert(w.Splits.Run() == nil, "not outside")
    w.Enter("Deadmines")
    w.Splits.Start()
    assert(w.Splits.Here() == nil and w.Splits.Run() == nil, "not in a dungeon")
    w.Enter("HyjalSummit")
    assert(w.Splits.Here().key == "HyjalSummit", "a raid is where you are")
    w.Splits.Start()
    local run = w.Splits.Run()
    assert(run and run.dungeon == "HyjalSummit" and run.start == 1000 and w.Splits.Running(), "a run from Start")
end)

Case("each counted boss's first kill is a split from Start; others are not", function()
    local w = Fixture()
    w.Enter("HyjalSummit")
    w.now = w.now + 500
    w.Splits.Start()
    w.Kill(3337, 120)
    w.Kill(3337, 30, 0)
    w.Kill(9, 10)
    w.Kill(1084, 10)
    local run = w.Splits.Run()
    assert(run.kills[3337] == 120, "a split counts from Start, not from the door")
    assert(run.kills[9] == nil and run.kills[1084] == nil, "no rare, no other raid's boss")
    w.Kill(3337, 10)
    assert(run.kills[3337] == 120, "a second kill keeps the first split")
    assert(w.Splits.Elapsed(run) == 180 and not run.ended, "still running")
end)

Case("killing every counted boss ends the run and keeps it as the best", function()
    local w = Fixture()
    w.Enter("HyjalSummit")
    w.Splits.Start()
    w.Kill(3337, 100)
    w.Kill(3349, 200)
    w.Kill(3344, 300)
    local run = w.Splits.Run()
    assert(run.done == 600 and run.ended == 600 and not w.Splits.Running(), "the run ends at the last kill")
    w.now = w.now + 50
    assert(w.Splits.Elapsed(run) == 600, "and its time stops there")
    local best = w.Splits.Best("HyjalSummit")
    assert(best.done == 600 and best.kills[3337] == 100 and best.kills[3349] == 300 and best.kills[3344] == 600,
        "the total and every split are kept")
end)

Case("Stop keeps no bests, and a run is compared with the bests at its Start", function()
    local w = Fixture()
    w.Enter("HyjalSummit")
    w.Splits.Start()
    w.Kill(3337, 100)
    w.Kill(3349, 200)
    w.Kill(3344, 300)
    w.Splits.Start()
    w.Kill(3337, 80)
    w.Kill(3349, 400)
    local run = w.Splits.Run()
    assert(run.vs.kills[3337] == 100 and run.vs.done == 600, "compared with the bests from before it")
    w.Splits.Stop()
    assert(run.ended == 480 and not run.done and not w.Splits.Running(), "Stop ends it unfinished")
    local best = w.Splits.Best("HyjalSummit")
    assert(best.kills[3337] == 100 and best.kills[3349] == 300 and best.done == 600,
        "a stopped run's faster split is not kept")
    assert(run.vs.kills[3337] == 100, "the run still shows against what it started with")
end)

Case("Reset keeps nothing", function()
    local w = Fixture()
    w.Enter("OnyxiasLair")
    w.Splits.Start()
    w.Kill(1084, 0)
    w.Splits.Reset()
    w.Splits.Start()
    w.Kill(1084, 0, 0)
    w.Splits.Reset()
    assert(w.Splits.Run() == nil, "no run after Reset")
    assert(w.Splits.Best("OnyxiasLair").done == 0, "only the finished run set a best")
    w.Enter("HyjalSummit")
    w.Splits.Start()
    w.Kill(3337, 60)
    w.Splits.Reset()
    assert(w.Splits.Best("HyjalSummit") == nil, "a reset run keeps no split")
end)

Case("a finished run shows only in its own raid", function()
    local w = Fixture()
    w.Enter("OnyxiasLair")
    w.Splits.Start()
    w.Kill(1084, 30)
    assert(w.Splits.Run() and w.Splits.Run().done == 30, "the finished run shows in its raid")
    w.Enter("HyjalSummit")
    assert(w.Splits.Run() == nil, "not in another one")
end)

Case("logging in outside a raid ends a run left going", function()
    local w = Fixture()
    w.Enter("HyjalSummit")
    w.Splits.Start()
    w.Kill(3337, 60)
    w.now = w.now + 40
    w.here = nil
    w.Fire("PLAYER_ENTERING_WORLD", true, false)
    local run = w.account.journalSplitRun
    assert(run.ended == 100 and not w.Splits.Running(), "ended at login")
    assert(w.Splits.Best("HyjalSummit") == nil, "and keeps no bests")
end)

Case("the run carries on outside the raid", function()
    local w = Fixture()
    w.Enter("HyjalSummit")
    w.Splits.Start()
    w.Enter(nil)
    assert(w.Splits.Here() == nil and w.Splits.Running(), "still running outside")
    w.Enter("HyjalSummit")
    w.Kill(3337, 90)
    assert(w.Splits.Run().kills[3337] == 90, "and splits on coming back")
end)

Case("nothing happens while it is off", function()
    local w = Fixture({ on = false })
    w.Enter("HyjalSummit")
    assert(w.Splits.Here() == nil, "no raid noted")
    w.Splits.Start()
    w.Kill(3337, 10)
    assert(w.account.journalSplitRun == nil and w.account.journalSplitBest == nil, "nothing kept")
    w.S.Set("speedrunSplits", true)
    assert(w.Splits.Here() and w.Splits.Here().key == "HyjalSummit", "turned on inside a raid, it knows where you are")
end)

print(("%d cases passed"):format(count))
