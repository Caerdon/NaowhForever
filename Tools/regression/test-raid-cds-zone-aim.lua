-- Run with Lua 5.1 from the repository root: Raid Cooldowns' zone.Aim gives a member a sensor for a
-- shared buff only when someone else in the group owns that buff, and gives each owner the list of
-- the other members watched for it, in slot order. The list must not change between two refreshes
-- of the same roster, or the owner's reads start over.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local f = assert(io.open("NaowhForever_RaidTools/Cooldowns/RaidCDs.lua", "rb"))
local source = f:read("*a"):gsub("\r\n", "\n")
f:close()
local first = assert(source:find("zone.Aim = function()", 1, true))
local last = assert(source:find("local function AimPair(s, j, def)", first, true))
local chunk = source:sub(first, last - 1)

local SLOTS, MAX, SIGS = 45, 8, { "a", "b", "c", "d" }
local env = {
    zone = { want = {}, lit = {}, owners = {} },
    slots = {},
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    MAX = MAX,
    InCombatLockdown = function() return false end,
    NewSensor = function() return {} end,
    Aim = function(h) h.on = not h.fail; return h.on end,
    Park = function(h) h.on = false end,
}
local fn = assert(loadstring(chunk))
setfenv(fn, setmetatable(env, { __index = _G }))
fn()
local zone, slots = env.zone, env.slots

local function Unit()
    return { RegisterUnitEvent = function() end, UnregisterEvent = function() end }
end

local function Roster(seed)
    math.randomseed(seed)
    for i = 1, SLOTS do
        local s = { unit = "raid" .. i, here = math.random() < 0.85, any = {}, tr = {}, zone = {}, zevt = Unit() }
        for j = 1, MAX do
            if math.random() < 0.15 then
                s.any[j] = SIGS[math.random(#SIGS)]
                if math.random() < 0.9 then s.tr[j] = {} end
            end
        end
        slots[i] = s
    end
    for i = SLOTS + 1, #slots do slots[i] = nil end
    zone.want = {}
    for _, sig in ipairs(SIGS) do
        if math.random() < 0.8 then zone.want[sig] = { filters = sig } end
    end
end

local function Need(i, sig)
    for k = 1, #slots do
        if k ~= i then
            for j = 1, MAX do
                if slots[k].any[j] == sig then return slots[i].here end
            end
        end
    end
    return false
end

local function Set(i, sig)
    local set = ""
    for k = 1, #slots do
        local h = slots[k].zone[sig]
        if k ~= i and h and h.on then set = set .. k .. "," end
    end
    return set
end

local function Verify(seed)
    for i, s in ipairs(slots) do
        local owner = false
        for sig in pairs(zone.want) do
            local h = s.zone[sig]
            check(seed .. ": slot " .. i .. " watched for " .. sig .. " only when another member owns it",
                (h and h.on or false) == (Need(i, sig) and not (h and h.fail) or false))
        end
        for j = 1, MAX do
            local sig, t = s.any[j], s.tr[j]
            if sig and t then
                owner = true
                check(seed .. ": slot " .. i .. " track " .. j .. " list", t.zset == Set(i, sig))
            end
        end
        check(seed .. ": slot " .. i .. " owner flag", s.zowner == owner)
    end
end

for seed = 1, 20 do
    Roster(seed)
    zone.Aim()
    Verify(seed)
    for _, s in ipairs(slots) do
        for j = 1, MAX do
            if s.tr[j] then s.tr[j].primed = true end
        end
    end
    zone.Aim()
    Verify(seed)
    for i, s in ipairs(slots) do
        for j = 1, MAX do
            local t = s.tr[j]
            if t and s.any[j] then check(seed .. ": slot " .. i .. " stays primed on the same roster", t.primed) end
        end
    end
end

Roster(99)
slots[3].zone.a = { fail = true }
zone.want.a = { filters = "a" }
slots[1].any[1], slots[1].tr[1] = "a", {}
slots[2].any[1], slots[2].tr[1] = "a", {}
slots[1].here, slots[2].here, slots[3].here = true, true, true
zone.Aim()
check("a sensor that will not aim is left out of the list", not slots[1].tr[1].zset:find("^3,") and not slots[1].tr[1].zset:find(",3,"))
check("an owner's list leaves itself out", slots[1].tr[1].zset:find("^2,") and not slots[1].tr[1].zset:find("^1,"))
Verify(99)

print("ok " .. checks .. " checks")
