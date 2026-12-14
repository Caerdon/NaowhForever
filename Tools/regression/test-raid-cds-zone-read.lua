-- Run with Lua 5.1 from the repository root: Raid Cooldowns reads each member's sensor for a shared
-- buff once a frame, however many owners of that buff read it, and each owner still gets every other
-- member's reading in slot order. A buff landing wakes only the owners of a shared buff.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local f = assert(io.open("NaowhForever_RaidTools/Cooldowns/RaidCDs.lua", "rb"))
local source = f:read("*a"):gsub("\r\n", "\n")
f:close()
local function Slice(from, to)
    local first = assert(source:find(from, 1, true))
    local last = assert(source:find(to, first, true))
    return source:sub(first, last - 1)
end
local chunk = Slice("zone.Read = function(s, t, sig)", "local function ZoneLit(o, sig)")
    .. Slice("zone.Churn = function(info)", "local function AimPair(s, j, def)")

local SLOTS, MAX = 40, 8
local now, sensed, woke = 1, 0, 0
local env = {
    zone = { want = {}, lit = {}, owners = {} },
    slots = {},
    MAX = MAX,
    READS_AFTER = 2,
    GetTime = function() return now end,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    InCombatLockdown = function() return false end,
    NewSensor = function() return {} end,
    Aim = function(h) h.on = true; return true end,
    Park = function(h) h.on = false end,
    Wake = function() woke = woke + 1 end,
    CD = {
        SensorLit = function(h) sensed = sensed + 1; return h.lit end,
        AuraPayloadChurns = function(info) return info end,
    },
}
local fn = assert(loadstring(chunk))
setfenv(fn, setmetatable(env, { __index = _G }))
fn()
local zone, slots = env.zone, env.slots

local function Unit()
    return { RegisterUnitEvent = function() end, UnregisterEvent = function() end }
end

for i = 1, SLOTS do
    slots[i] = { index = i, unit = "raid" .. i, here = true, member = {}, reads = 0,
        any = {}, tr = {}, zone = {}, zevt = Unit() }
end
local owners = { 2, 5, 9, 17, 30 }
for _, i in ipairs(owners) do slots[i].any[1], slots[i].tr[1] = "pi", {} end
slots[12].here = false
zone.want.pi = { filters = "pi" }
zone.Aim()

local function Expected(s)
    local out = {}
    for i = 1, #slots do
        local h = slots[i].zone.pi
        if h and h.on and slots[i] ~= s then out[#out + 1] = h.lit end
    end
    return out
end

local function Same(list, want)
    if list.n ~= #want then return false end
    for i = 1, #want do
        if list[i] ~= want[i] then return false end
    end
    return true
end

local function ReadAll(label)
    sensed = 0
    for _, i in ipairs(owners) do
        local s = slots[i]
        local list = zone.Read(s, s.tr[1], "pi")
        check(label .. ": owner " .. i .. " reads every other member in order", Same(list, Expected(s)))
    end
end

for i = 1, SLOTS do
    if slots[i].zone.pi then slots[i].zone.pi.lit = i % 3 == 0 end
end
ReadAll("first frame")
check("one sensor read per member a frame, not one per owner: " .. sensed, sensed == SLOTS - 1)

slots[4].zone.pi.lit = true
sensed = 0
zone.Read(slots[5], slots[5].tr[1], "pi")
check("a second read in the same frame reads no sensor", sensed == 0)
check("the same frame keeps the frame's readings", zone.Read(slots[2], slots[2].tr[1], "pi")[3] == false)

now = 2
ReadAll("next frame")
check("the next frame reads the sensors again", sensed == SLOTS - 1)

slots[7].here = false
zone.Aim()
ReadAll("after a roster change in the same frame")
check("a refresh drops the frame's readings", sensed == SLOTS - 2)

check("the owners are listed for the buff's wake-up", #zone.owners == #owners)
woke = 0
zone.Churn(true)
local awake = 0
for i = 1, SLOTS do
    if slots[i].reads == env.READS_AFTER then awake = awake + 1 end
end
check("a shared buff landing wakes its owners only", awake == #owners and woke == 1)
for i = 1, SLOTS do slots[i].reads = 0 end
zone.Churn(false)
check("an aura change that is not a buff wakes nobody", slots[2].reads == 0 and woke == 1)

print("ok " .. checks .. " checks")
