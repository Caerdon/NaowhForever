-- Run with Lua 5.1 from the repository root: Raid Tools' Boss Shield Bar. Off, it listens to nothing; on, it
-- listens for absorbs only during a raid boss fight, starts full when this fight's boss gains a shield, empties
-- with it and hides at zero. Secret amounts (tables here, so any comparison throws) are drawn, never compared,
-- and keep the bar up until the fight ends.

local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function Check(ok, label) assert(ok, label); checks = checks + 1 end

local none = function() end
local SECRET_MT = {}
local function Secret(v) return setmetatable({ v = v }, SECRET_MT) end

local function Fixture(settings)
    local saved, frames = {}, {}
    for k, v in pairs(settings or {}) do saved[k] = v end
    local world = { instanceType = "raid", absorbs = {}, guids = {}, names = {}, bosses = {} }
    local env = setmetatable({}, { __index = _G })
    env.C_AddOns = { DoesAddOnExist = function() return false end, GetAddOnEnableState = function() return 0 end }
    env.CreateFrame = function()
        local frame = { events = {} }
        function frame:RegisterEvent(event) self.events[event] = true end
        function frame:UnregisterEvent(event) self.events[event] = nil end
        function frame:UnregisterAllEvents() self.events = {} end
        function frame:SetScript(_, fn) self.script = fn end
        frames[#frames + 1] = frame
        return frame
    end
    env.GetInstanceInfo = function() return "Hyjal Summit", world.instanceType end
    env.C_InstanceEncounter = { IsEncounterInProgress = function() return world.inFight == true end }
    env.issecretvalue = function(v) return getmetatable(v) == SECRET_MT end
    env.UnitGetTotalAbsorbs = function(unit) return world.absorbs[unit] end
    env.UnitGUID = function(unit) return world.guids[unit] end
    env.UnitName = function(unit) return world.names[unit] end
    local account = {}
    local ns = { Print = none, OnApply = none, AccountSettings = function() return account end }
    function ns.L(key) return key end
    ns.UI = { ModuleSettings = function(_, defaults)
        for k, v in pairs(defaults) do
            if saved[k] == nil then saved[k] = v end
        end
        return { Get = function(k) return saved[k] end, Set = function(k, v) saved[k] = v end,
            Raw = function(k) return saved[k] end, DB = function() return saved end }
    end }
    env.hooksecurefunc = function(t, key, hook)
        local original = t[key]
        t[key] = function(...)
            original(...)
            hook(...)
        end
    end
    env.NaowhForever = ns
    env._G = env
    Load({ "Core/Features.lua", "NaowhForever_RaidTools/RaidTools.lua" }, env)
    local RT = ns.RaidTools
    local bar = { shown = false, styled = 0 }
    function bar:Style() self.styled = self.styled + 1 end
    function bar:Show() self.shown = true end
    function bar:Hide() self.shown = false end
    function bar:IsShown() return self.shown end
    function bar:Power(name, low, high, value) self.name, self.low, self.high, self.value = name, low, high, value end
    local kinds = {}
    RT.Display = {
        PowerBar = function(kind) kinds[#kinds + 1] = kind; return bar end,
        IsUnlocked = function() return world.unlocked == true end,
    }
    RT.Engine = { IsBoss = function(unit) return world.bosses[unit] == true end }
    Load({ "NaowhForever_RaidTools/View/ShieldBar.lua" }, env)
    RT.Alerts = { AskUpdates = none }
    for i = 1, #frames do
        local f = frames[i]
        if f.events.PLAYER_LOGIN then f.script(f, "PLAYER_LOGIN") end
    end
    local function Listening(event)
        for _, f in ipairs(frames) do
            if f.events[event] then return true end
        end
        return false
    end
    local function Fire(event, ...)
        for _, f in ipairs(frames) do
            if f.events[event] and event ~= "PLAYER_LOGIN" then f.script(f, event, ...) end
        end
    end
    local function Absorb(unit, amount)
        world.absorbs[unit] = amount
        Fire("UNIT_ABSORB_AMOUNT_CHANGED", unit)
    end
    return { RT = RT, world = world, bar = bar, kinds = kinds, Listening = Listening, Fire = Fire, Absorb = Absorb }
end

local function Boss(f, unit, guid, name)
    f.world.bosses[unit], f.world.guids[unit], f.world.names[unit] = true, guid, name
end

-- Off by default, and off it listens to nothing
do
    local f = Fixture()
    Check(f.RT.Settings.Get("shieldBar") == false, "the shield bar is off by default")
    Check(not f.Listening("ENCOUNTER_START") and not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"),
        "off, it registers no event")
    f = Fixture({ enabled = false, shieldBar = true })
    Check(not f.Listening("ENCOUNTER_START"), "with Raid Tools off, it registers nothing either")
end

-- Listens only during a raid boss fight
do
    local f = Fixture({ shieldBar = true })
    Check(f.Listening("ENCOUNTER_START") and f.Listening("ENCOUNTER_END"), "on, it waits for a boss fight")
    Check(not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "and not for absorbs before one")
    f.world.instanceType = "party"
    f.Fire("ENCOUNTER_START", 1, "Dungeon Boss")
    Check(not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "a fight outside a raid is not watched")
    f.world.instanceType = "raid"
    f.Fire("ENCOUNTER_START", 3337, "Bandalar")
    Check(f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "a raid boss fight listens for absorbs")
    f.Fire("ENCOUNTER_END", 3337, "Bandalar")
    Check(not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "and stops at the fight's end")
end

-- A readable shield
do
    local f = Fixture({ shieldBar = true })
    f.Fire("ENCOUNTER_START", 3337, "Bandalar")
    Boss(f, "target", "Creature-0-1-2-3-249790-0", "Bandalar")
    f.Absorb("target", 0)
    Check(not f.bar.shown, "a boss with no shield shows nothing")
    f.world.names.nameplate1 = "Add"
    f.Absorb("nameplate1", 4000)
    Check(not f.bar.shown, "a shield on something that is not the boss shows nothing")
    Boss(f, "raid3", "Player-1-2", "Healer")
    f.Absorb("raid3", 4000)
    Check(not f.bar.shown, "a raid member's absorb is never looked at")
    f.Absorb("target", 5000)
    Check(f.bar.shown and f.bar.name == "Bandalar" and f.bar.low == 0 and f.bar.high == 5000 and f.bar.value == 5000,
        "the boss's shield shows full, with the boss's name")
    Check(f.kinds[1] == "Shield", "on the shield bar's own spot")
    f.Absorb("target", 3000)
    Check(f.bar.high == 5000 and f.bar.value == 3000, "and empties as it is broken")
    Boss(f, "focus", "Creature-0-1-2-3-249791-0", "Other Boss")
    f.Absorb("focus", 9000)
    Check(f.bar.name == "Bandalar" and f.bar.value == 3000, "another boss's shield doesn't take over the bar")
    f.Absorb("target", 4000)
    Check(f.bar.high == 5000 and f.bar.value == 4000, "a shield regenerating doesn't reset the full mark")
    f.Absorb("target", 6000)
    Check(f.bar.high == 6000 and f.bar.value == 6000, "topped up past it, the full mark moves up")
    f.Absorb("target", 0)
    Check(not f.bar.shown, "a broken shield hides the bar")
    f.Absorb("target", 2000)
    Check(f.bar.shown and f.bar.high == 2000 and f.bar.value == 2000, "a new shield after it starts full")
    f.Absorb("target", 0)
    f.Absorb("focus", 9000)
    Check(f.bar.shown and f.bar.name == "Other Boss" and f.bar.high == 9000, "then the next boss's shield shows")
    f.Fire("ENCOUNTER_END", 3337, "Bandalar")
    Check(not f.bar.shown, "the fight's end hides it")
end

-- The look is set as the bar comes up, not on every absorb
do
    local f = Fixture({ shieldBar = true })
    f.Fire("ENCOUNTER_START", 3337, "Bandalar")
    Boss(f, "target", "Creature-0-1-2-3-249790-0", "Bandalar")
    f.Absorb("target", 5000)
    local styled = f.bar.styled
    Check(styled > 0, "the bar is styled as it comes up")
    f.Absorb("target", 4000)
    f.Absorb("target", 3000)
    Check(f.bar.styled == styled and f.bar.value == 3000, "later absorbs only move it")
    Boss(f, "nameplate2", "Creature-0-1-2-3-249790-0", "Bandalar")
    f.world.bosses.nameplate2 = false
    f.Absorb("nameplate2", 2500)
    Check(f.bar.value == 2500, "the shown boss on another unit moves it without a boss check")
    f.RT.Settings.Set("barHeight", 30)
    Check(f.bar.styled == styled + 1, "a Bar Reminders look change restyles it while shown")
    f.Absorb("target", 0)
    f.Absorb("target", 2000)
    Check(f.bar.styled == styled + 2, "shown again after hiding, it is styled again")
end

-- A secret shield
do
    local f = Fixture({ shieldBar = true })
    f.Fire("ENCOUNTER_START", 3337, "Bandalar")
    Boss(f, "target", Secret("guid"), Secret("Bandalar"))
    local full, half = Secret(5000), Secret(2500)
    f.Absorb("target", full)
    Check(f.bar.shown and f.bar.high == full and f.bar.value == full and f.bar.name == f.world.names.target,
        "a secret shield shows, its amount and name passed straight to the bar")
    f.Absorb("target", half)
    Check(f.bar.high == full and f.bar.value == half, "a later secret amount moves the bar, keeping the full mark")
    f.Absorb("target", Secret(0))
    Check(f.bar.shown, "a secret amount can't be read as zero, so the bar stays up")
    f.Absorb("target", 0)
    Check(not f.bar.shown, "a readable zero hides it")
    Boss(f, "focus", Secret("guid 2"), "Other Boss")
    f.world.names.target = "Bandalar"
    f.Absorb("target", Secret(7000))
    f.Absorb("focus", 0)
    Check(f.bar.shown and f.bar.value ~= 0, "with GUIDs hidden, another boss's zero doesn't hide the bar")
    f.Fire("ENCOUNTER_END", 3337, "Bandalar")
    Check(not f.bar.shown and not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "the fight's end hides it and stops listening")
    f.Absorb("target", Secret(7000))
    Check(not f.bar.shown, "absorbs after the fight show nothing")
end

-- Turned on or reloaded mid-fight
do
    local f = Fixture()
    f.world.inFight = true
    f.RT.Settings.Set("shieldBar", true)
    Check(f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "turned on mid-fight, it listens for absorbs at once")
    f = Fixture({ shieldBar = true })
    Check(not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED"), "out of a fight, a login doesn't")
end

-- HUD Editor sample and turning it off
do
    local f = Fixture({ shieldBar = true })
    f.world.unlocked = true
    f.RT.Fire("Unlocked", true)
    Check(f.bar.shown and f.bar.name == "Boss Shield" and f.bar.high == 100, "the HUD Editor shows a sample bar")
    f.world.unlocked = false
    f.RT.Fire("Unlocked", false)
    Check(not f.bar.shown, "and hides it on leaving")
    f.Fire("ENCOUNTER_START", 3337, "Bandalar")
    Boss(f, "target", "Creature-0-1-2-3-249790-0", "Bandalar")
    f.Absorb("target", 5000)
    f.RT.Settings.Set("shieldBar", false)
    Check(not f.bar.shown and not f.Listening("UNIT_ABSORB_AMOUNT_CHANGED") and not f.Listening("ENCOUNTER_START"),
        "turned off mid-shield, it hides and stops listening")
end

print(("test-raid-shield-bar: %d checks passed"):format(checks))
