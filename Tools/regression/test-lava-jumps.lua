-- Loads LavaJumps.lua against stubbed frames and checks that it costs nothing while off, starts its
-- bar on the third lava tick in an instance, grades a jump over a tick as PERFECT or OK and a jump
-- into one as MISS, goes away when the ticks stop with no jump or a jump far from the window, and
-- ignores physical, nature, shadow, open-world, battleground and stray hits.
-- Run from the repo root: lua Tools/regression/test-lava-jumps.lua
local f = assert(io.open(arg[1] or "NaowhForever_QoL/Travel/LavaJumps.lua", "rb"))
local source = f:read("*a"); f:close()

local checks = 0
local function check(label, ok) assert(ok, label); checks = checks + 1 end

local function Noop() end
local Widget
local methods = {
    SetScript = function(self, k, fn) self.scripts[k] = fn end,
    RegisterEvent = function(self, e) self.events[e] = true end,
    RegisterUnitEvent = function(self, e) self.events[e] = true end,
    UnregisterAllEvents = function(self) for k in pairs(self.events) do self.events[k] = nil end end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    SetShown = function(self, v) self.shown = v and true or false end,
    IsShown = function(self) return self.shown end,
    SetText = function(self, text) self.text = text end,
    SetValue = function(self, v) self.value = v end,
    Run = function(self, start, duration) self.start, self.duration = start, duration end,
    Stop = function(self) self.start, self.duration = nil, nil end,
}
local meta = { __index = function(_, k)
    local m = methods[k]
    if m then return m end
    if type(k) == "string" and k:find("^%u") then return Noop end
end }
function Widget(kind, parent)
    return setmetatable({ kind = kind, parent = parent, shown = true, scripts = {}, events = {} }, meta)
end

local values = {
    enabled = true, lavaJumps = false, lavaJumpsPos = false,
    lavaJumpsPerfectColor = { r = 0, g = 1, b = 0 }, lavaJumpsOkColor = { r = 1, g = 1, b = 0 },
    lavaJumpsMissColor = { r = 1, g = 0, b = 0 },
}
local S = { Get = function(k) return values[k] end, Set = function(k, v) values[k] = v end }

local now, falling, instance = 1000, false, "party"
local frames, named = {}, {}
local line, grade
local ns = { L = dofile("Tools/regression/locale_stub.lua").L,
    QoLSettings = S, THEME = { fg = {}, accent = {} },
    Apply = Noop, ShowUnlockMode = Noop, HideUnlockMode = Noop,
    Border = Noop, Solid = function(parent) return Widget("Texture", parent) end,
    Font = function(parent) grade = Widget("FontString", parent) return grade end,
    UI = { AttachMover = function() return Widget("Mover") end },
    Shared = { Style = dofile("Tools/regression/shared_style.lua"),
        Parts = { TimerLine = function(parent) line = Widget("StatusBar", parent) return line end },
        Settings = { Group = function() return {} end, Page = function() return { Card = Noop } end } },
}
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
local env = setmetatable({
    _G = { NaowhForever = ns },
    UIParent = Widget("Frame"),
    CreateFrame = function(kind, name, parent)
        local w = Widget(kind, parent)
        frames[#frames + 1] = w
        if name then named[name] = w end
        return w
    end,
    hooksecurefunc = function(t, name, post)
        local orig = t[name]
        t[name] = function(...) orig(...); post(...) end
    end,
    GetTime = function() return now end,
    IsFalling = function() return falling end,
    IsInInstance = function() return instance ~= "none", instance end,
    GetNetStats = function() return 0, 0, 0, 100 end,
}, { __index = _G })
local chunk = assert(loadstring(source, "LavaJumps"))
setfenv(chunk, env)
chunk()

local boot, events
for _, w in ipairs(frames) do
    if w.events.PLAYER_LOGIN then boot = w end
end
boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
events = frames[1]

check("off by default: nothing listened to", next(events.events) == nil)
check("off by default: no bar built", named.NaowhForeverLavaJumps == nil)

S.Set("lavaJumps", true)
local bar = named.NaowhForeverLavaJumps
check("on: listens for hits on you", events.events.UNIT_COMBAT == true)
check("on: the bar waits for lava", bar and not bar.shown)

local function Fire(event, ...) events.scripts.OnEvent(events, event, ...) end
local function Tick() Fire("UNIT_COMBAT", "player", "WOUND", "", 0, 4) end
local function Step(seconds)
    local stop = now + seconds
    while now < stop do
        now = now + 0.02
        local update = bar.scripts.OnUpdate
        if update then update(bar, 0.02) end
    end
end

local function Nature() Fire("UNIT_COMBAT", "player", "WOUND", "", 0, 8) end
Nature()
now = now + 1
Nature()
now = now + 1
Nature()
check("poison and other nature ticks never start it", not bar.shown and bar.scripts.OnUpdate == nil)

instance = "none"
Tick()
now = now + 1
Tick()
now = now + 1
Tick()
check("fire outside an instance never starts it", not bar.shown and bar.scripts.OnUpdate == nil)
instance = "pvp"
Tick()
now = now + 2
Tick()
now = now + 2
Tick()
check("a fire damage over time tick in a battleground never starts it", not bar.shown and bar.scripts.OnUpdate == nil)
instance = "party"

now = now + 5
Tick()
now = now + 1
Tick()
now = now + 2
Tick()
check("uneven hits, like a caster's spells, never start it", not bar.shown and bar.scripts.OnUpdate == nil)

now = now + 5
Tick()
check("one tick: no interval yet", not bar.shown and bar.scripts.OnUpdate == nil)
now = now + 1
Tick()
check("two ticks: still waiting for the gap to repeat", not bar.shown and bar.scripts.OnUpdate == nil)
now = now + 1
Tick()
check("third tick a matching gap later: the bar counts down", bar.shown and bar.scripts.OnUpdate ~= nil)
check("counting to the next tick", line.start == now and math.abs(line.duration - 1) < 1e-9)

local started = line.start
now = now + 0.5
Fire("UNIT_COMBAT", "player", "WOUND", "", 0, 1)
check("a physical hit is not a tick", line.start == started)
Fire("UNIT_COMBAT", "player", "WOUND", "", 0, 32)
check("a shadow damage over time tick is not a lava tick", line.start == started)
Fire("UNIT_COMBAT", "player", "WOUND", "", 0, 8)
check("a nature tick is not a lava tick", line.start == started)
now = started

local due = line.start + line.duration
Step(due - 0.4 - now)
falling = true
Step(0.6)
falling = false
Step(due + 0.3 - now)
check("a jump in the middle of the window over a missing tick is PERFECT", grade.text == "PERFECT")
check("the countdown carries on from the dodged tick", line.start == due)

due = line.start + line.duration
Step(due - 0.68 - now)
falling = true
Step(0.6)
falling = false
Step(due + 0.3 - now)
check("a jump at the window's edge that clears the tick is OK", grade.text == "OK")

due = line.start + line.duration
Step(due - 0.2 - now)
falling = true
Step(0.2)
Tick()
falling = false
check("a jump the tick still lands through is a MISS", grade.text == "MISS")
check("the countdown restarts from the tick", line.start == now)

Step(2)
check("the grade fades", grade.text == "")
check("no tick and no jump: you left the lava", not bar.shown and bar.scripts.OnUpdate == nil)

Tick()
now = now + 1
Tick()
now = now + 1
Tick()
started = line.start
now = now + 0.3
Tick()
check("a stray hit just after a tick does not move the countdown", line.start == started
    and math.abs(line.duration - 1) < 1e-9 and grade.text == "")
now = started + 1.5
Tick()
check("one odd gap does not change the interval", math.abs(line.duration - 1) < 1e-9)
now = now + 1.5
Tick()
check("two gaps that agree do", math.abs(line.duration - 1.5) < 1e-9)

due = line.start + line.duration
Step(due - 0.4 - now)
falling = true
Step(0.6)
falling = false
Step(due + 0.3 - now)
check("graded PERFECT at first", grade.text == "PERFECT")
Tick()
check("the tick landing late turns it into a MISS", grade.text == "MISS" and line.start == now)

due = line.start + line.duration
Step(due - 1.4 - now)
falling = true
Step(0.6)
falling = false
Step(due + 0.3 - now)
check("a jump far from the window with no tick: you left the lava", not bar.shown
    and bar.scripts.OnUpdate == nil)

Tick()
now = now + 1
Tick()
now = now + 1
Tick()
check("after leaving, three steady ticks start it again", bar.shown)

Fire("PLAYER_DEAD")
check("dying clears it", not bar.shown and bar.scripts.OnUpdate == nil)

S.Set("lavaJumps", false)
check("off again: nothing listened to", next(events.events) == nil and not bar.shown)

print(("lava jumps: %d checks passed"):format(checks))
