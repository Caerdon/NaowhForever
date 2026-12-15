-- Splits.lua: Speedrun Splits: a raid run timed from Start, each boss kill against your best split for it, and the bests a finished run keeps (J.Splits).
local ns = _G.NaowhForever

local J = ns.Journal
local S = J.Settings
local Kills = J.Kills
local Runs = J.Runs

local RUN_KEY, BEST_KEY = "journalSplitRun", "journalSplitBest"

local listeners = {}
local here

local function On()
    return S.Get("enabled") and S.Get("speedrunSplits")
end

local function Changed(kind)
    for i = 1, #listeners do listeners[i](kind) end
end

local function Current()
    local run = J.CharacterData(RUN_KEY)
    if run and run.dungeon then return run end
end

local function Finished(dungeon, kills)
    local any = false
    for _, wing in ipairs(dungeon.wings) do
        for _, boss in ipairs(wing.bosses) do
            if Runs.Counts(boss) then
                if not kills[boss.encounters[1]] then return false end
                any = true
            end
        end
    end
    return any
end

local function KeepBests(run)
    local bests = J.CharacterData(BEST_KEY, true)
    if not bests then return end
    local best = bests[run.dungeon]
    if type(best) ~= "table" then
        best = { kills = {} }
        bests[run.dungeon] = best
    end
    for id, at in pairs(run.kills) do
        if not best.kills[id] or at < best.kills[id] then best.kills[id] = at end
    end
    if run.done and (not best.done or run.done < best.done) then best.done = run.done end
end

local function End(run, at)
    run.ended = at
    if run.done then KeepBests(run) end
end

local function OnKill(boss, now, dungeon)
    if not On() then return end
    local run = Current()
    if not run or run.ended or dungeon.key ~= run.dungeon then return end
    local id = boss.encounters[1]
    if run.kills[id] or not Runs.Counts(boss) then return end
    run.kills[id] = now - run.start
    if Finished(dungeon, run.kills) then
        run.done = run.kills[id]
        End(run, run.done)
    end
    Changed()
end

local function OnRun(where, login)
    if not On() then return end
    here = where and where[1].raid and where[1] or nil
    local run = Current()
    if login and not here and run and not run.ended then End(run, time() - run.start) end
    Changed("place")
end

local Splits = {}
J.Splits = Splits

function Splits.On()
    return On()
end

function Splits.OnChange(fn)
    listeners[#listeners + 1] = fn
end

function Splits.Here()
    return here
end

function Splits.Run()
    local run = Current()
    if run and (not run.ended or not here or run.dungeon == here.key) then return run end
end

function Splits.Running()
    local run = Current()
    return run ~= nil and not run.ended
end

function Splits.Elapsed(run, now)
    return run.ended or (now or time()) - run.start
end

function Splits.Best(dungeonKey)
    local bests = J.CharacterData(BEST_KEY)
    local best = bests and bests[dungeonKey]
    if type(best) == "table" then return best end
end

function Splits.Start()
    if not here then return end
    local run = J.CharacterData(RUN_KEY, true)
    if not run then return end
    wipe(run)
    local best, vs = Splits.Best(here.key), { kills = {} }
    if best then
        vs.done = best.done
        for id, at in pairs(best.kills) do vs.kills[id] = at end
    end
    run.dungeon, run.start, run.kills, run.vs = here.key, time(), {}, vs
    Changed()
end

function Splits.Stop()
    local run = Current()
    if not run or run.ended then return end
    End(run, time() - run.start)
    Changed()
end

function Splits.Reset()
    local run = J.CharacterData(RUN_KEY)
    if run then wipe(run) end
    Changed()
end

local function Sync()
    if On() and IsLoggedIn() then
        OnRun(J.Current())
        return
    end
    here = nil
    Changed()
end

local function OnSettingChanged(key)
    if key == "enabled" or key == "speedrunSplits" then Sync() end
end

Kills.OnKill(OnKill)
Kills.OnRun(OnRun)
S.OnChange(OnSettingChanged)
ns.OnApply(Sync)
