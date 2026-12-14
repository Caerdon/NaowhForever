-- Run with Lua 5.1 from the repository root: Mute Sounds. Every toggle starts off and mutes nothing; on, it mutes
-- its own files once, off unmutes only those, and QoL off unmutes everything it muted.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"):gsub("\r\n", "\n"); f:close()
    return s
end

local function Run(path, env)
    local fn = assert(loadstring(Read(path), path))
    setfenv(fn, env)
    fn()
end

local function Hook(owner, name, after)
    local before = owner[name]
    owner[name] = function(...)
        before(...)
        after(...)
    end
end

local stub = {}
local featuresEnv = setmetatable({ NaowhForever = stub }, { __index = _G })
featuresEnv._G = featuresEnv
Run("Core/Features.lua", featuresEnv)
local F = stub.FEATURES.qol

local values = { enabled = true }
local S = {}
function S.Get(key) return values[key] end
function S.Set(key, value) values[key] = value end

local card
local ns = {
    QoLSettings = S,
    Apply = function() end,
    Shared = { Settings = { Page = function(page) return { Card = function(_, c) card = c; card.page = page end } end } },
}
function ns.OnApply(fn) Hook(ns, "Apply", fn) end

local muted, mutes, unmutes = {}, 0, 0
local env = setmetatable({
    NaowhForever = ns,
    CreateFrame = function()
        return { RegisterEvent = function() end, SetScript = function() end }
    end,
    hooksecurefunc = Hook,
    MuteSoundFile = function(id) muted[id] = true; mutes = mutes + 1 end,
    UnmuteSoundFile = function(id) muted[id] = nil; unmutes = unmutes + 1 end,
}, { __index = _G })
env._G = env
Run("NaowhForever_QoL/Interface/MuteSoundsData.lua", env)
Run("NaowhForever_QoL/Interface/MuteSounds.lua", env)
local FILES = ns.MuteSoundFiles

local function Count()
    local n = 0
    for _ in pairs(muted) do n = n + 1 end
    return n
end

check("the card is on QoL Interface with a row per sound", card.page == "QoL/Interface" and #card.rows == 5)
for _, row in ipairs(card.rows) do
    check(row.key .. " has its files", FILES[row.key] and #FILES[row.key] > 0)
    check(row.key .. " is off by default", F[row.key] == false)
    values[row.key] = F[row.key]
end
local seen = {}
for key, files in pairs(FILES) do
    for _, id in ipairs(files) do
        check(key .. " " .. id .. " is a whole file ID listed once", id % 1 == 0 and id > 0 and not seen[id])
        seen[id] = true
    end
end

ns.Apply()
check("off, nothing is muted or unmuted", mutes == 0 and unmutes == 0)

S.Set("muteAuctionHouse", true)
check("a toggle mutes its own files", Count() == #FILES.muteAuctionHouse and muted[FILES.muteAuctionHouse[1]])
ns.Apply()
check("applying again mutes nothing twice", mutes == #FILES.muteAuctionHouse)
S.Set("muteChicken", true)
check("a second toggle adds its files", Count() == #FILES.muteAuctionHouse + #FILES.muteChicken)
S.Set("muteAuctionHouse", false)
check("turning one off unmutes only its files", Count() == #FILES.muteChicken
    and unmutes == #FILES.muteAuctionHouse and not muted[FILES.muteAuctionHouse[1]])
S.Set("muteFizzle", false)
check("turning off one that was never on unmutes nothing", unmutes == #FILES.muteAuctionHouse)
S.Set("enabled", false)
check("QoL off unmutes everything it muted", Count() == 0)
S.Set("enabled", true)
check("and QoL back on mutes it again", Count() == #FILES.muteChicken)

print(("mute sounds: %d checks passed"):format(checks))
