-- Run with Lua 5.1 from the repository root: Raid Cooldowns reads each member's sensor for a shared
-- buff once a frame, however many owners of that buff read it. When combat hides who cast it, an owner
-- hears only its assigned target, and the first owner that does not share its cooldowns also hears every
-- member no other owner covers, so one hidden buff starts one owner, not all of them. A buff landing
-- wakes only the owners of a shared buff.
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
local assigned = {}
local env = {
    zone = { want = {}, lit = {}, owners = {}, mine = {} },
    JUST_CAST = 3,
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
        Assigned = function(caster, spell) return spell == 29166 and assigned[caster] or nil end,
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
    slots[i] = { index = i, unit = "raid" .. i, here = true, member = { guid = "G" .. i }, reads = 0,
        any = {}, tr = {}, zone = {}, zevt = Unit() }
end
local owners = { 2, 5, 9, 17, 30 }
for _, i in ipairs(owners) do slots[i].any[1], slots[i].tr[1] = "pi", {} end
slots[12].here = false
zone.want.pi = { id = 29166, filters = "pi" }
assigned.G9 = "G20"
slots[2].member.shares = true
zone.Aim()

local owned = {}
for _, i in ipairs(owners) do owned[i] = true end

local function Expected(s)
    local out = {}
    for i = 1, #slots do
        local h = slots[i].zone.pi
        local hears = (s.index == 9 and i == 20) or (s.index == 5 and not owned[i] and i ~= 20)
        if h and h.on and slots[i] ~= s and hears then out[#out + 1] = h.lit end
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
        check(label .. ": owner " .. i .. " reads the members it covers in order", Same(list, Expected(s)))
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
check("the same frame keeps the frame's readings", zone.Read(slots[5], slots[5].tr[1], "pi")[3] == false)
check("an owner that shares its cooldowns hears nobody else", zone.Read(slots[2], slots[2].tr[1], "pi").n == 0)
check("an assigned owner hears its target only", zone.Read(slots[9], slots[9].tr[1], "pi").n == 1)
check("no other owner hears another owner's own buff", zone.Read(slots[17], slots[17].tr[1], "pi").n == 0)

now = 2
ReadAll("next frame")
check("the next frame reads the sensors again", sensed == SLOTS - 1)

slots[7].here = false
zone.Aim()
ReadAll("after a roster change in the same frame")
check("a refresh drops the frame's readings", sensed == SLOTS - 2)

local t30 = slots[30].tr[1]
t30.primed = true
assigned.G30 = "G20"
now = 3
zone.Read(slots[30], t30, "pi")
check("a second owner on the same target hears nothing", zone.Read(slots[30], t30, "pi").n == 0)
check("an unchanged hearing set keeps the owner primed", t30.primed)
local t9 = slots[9].tr[1]
t9.primed = true
assigned.G9 = "G21"
now = 4
check("a new target is heard", zone.Read(slots[9], t9, "pi").n == 1)
check("a new target re-primes the owner", not t9.primed)
assigned.G9, assigned.G30 = "G20", nil
env.zone.mine.pi = 4
now = 5
check("right after your own cast the fallback owner hears nobody", zone.Read(slots[5], slots[5].tr[1], "pi").n == 0)
check("right after your own cast an assigned owner hears nobody", zone.Read(slots[9], slots[9].tr[1], "pi").n == 0)
now = 8
check("a few seconds later the fallback owner hears again", zone.Read(slots[5], slots[5].tr[1], "pi").n > 0)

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
