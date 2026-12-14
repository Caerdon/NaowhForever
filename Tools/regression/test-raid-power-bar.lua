-- Run with Lua 5.1 from the repository root: Raid Tools' Encounter Power Bar and the reminders' HUD Editor
-- movers. Off, the bar listens to nothing; it shows on UNIT_POWER_BAR_SHOW in a raid, follows the power and
-- hides on UNIT_POWER_BAR_HIDE. The HUD Editor shows a mover for each kind of reminder and the power bar (that
-- one following its switch), and a reminder mover's Settings opens its look card beside it.

local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function Check(ok, label) assert(ok, label); checks = checks + 1 end

local none = function() end

local Widget = {}
Widget.__index = function(_, key)
    return Widget[key] or none
end
function Widget:Show() self.shown = true end
function Widget:Hide() self.shown = false end
function Widget:SetShown(on) self.shown = on and true or false end
function Widget:IsShown() return self.shown == true end
function Widget:SetText(text) self.text = text end
function Widget:SetFormattedText(format, ...)
    self.text = format:format(...)
    self.sets = (rawget(self, "sets") or 0) + 1
end
function Widget:SetMinMaxValues() self.ranges = (rawget(self, "ranges") or 0) + 1 end
function Widget:SetValue(value) self.value = value end
function Widget:SetStatusBarColor(r, g, b) self.colour = { r, g, b } end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:RegisterUnitEvent(event, unit) self.events[event] = unit end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:UnregisterAllEvents() self.events = {} end
function Widget:SetScript(_, fn) self.script = fn end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:GetLeft() return rawget(self, "left") end
function Widget:GetRight() return rawget(self, "right") end
function Widget:GetWidth() return rawget(self, "width") end
function Widget:GetEffectiveScale() return 1 end

local function NewWidget(parent)
    return setmetatable({ events = {}, parent = parent }, Widget)
end
function Widget:CreateTexture() return NewWidget(self) end
function Widget:CreateFontString() return NewWidget(self) end

local function Fixture(settings, realDisplay)
    local saved, frames, printed, shown, sounds, movers, rendered = {}, {}, {}, {}, {}, {}, {}
    for k, v in pairs(settings or {}) do saved[k] = v end
    local world = { instanceType = "raid", role = "DAMAGER", power = 40, max = 100, difficulty = "25 Player (Heroic)" }
    local env = setmetatable({}, { __index = _G })
    env.C_AddOns = { DoesAddOnExist = function() return false end, GetAddOnEnableState = function() return 0 end }
    env.CreateFrame = function(_, _, parent)
        local frame = NewWidget(parent)
        frames[#frames + 1] = frame
        return frame
    end
    env.Enum = { PowerType = { Alternate = 10 } }
    env.GetInstanceInfo = function() return "Hyjal Summit", world.instanceType, 6, world.difficulty end
    env.IsInInstance = function() return world.instanceType ~= "none", world.instanceType end
    env.IsInGroup = function() return true end
    env.GetUnitPowerBarInfo = function(unit) assert(unit == "player"); return world.bar end
    env.GetUnitPowerBarStrings = function() return "Corruption" end
    env.UnitPower = function(unit, kind) assert(unit == "player" and kind == 10); return world.power end
    env.UnitPowerMax = function(unit, kind) assert(unit == "player" and kind == 10); return world.max end
    env.UnitGroupRolesAssigned = function() return world.role end
    env.SOUNDKIT = { RAID_WARNING = 8959 }
    env.PlaySound = function(id) sounds[#sounds + 1] = id end
    local account = {}
    local ns = { Print = function(msg) printed[#printed + 1] = msg end, OnApply = none,
        AccountSettings = function() return account end }
    function ns.L(key, ...)
        if select("#", ...) > 0 then return key:format(...) end
        return key
    end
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
    local bar = { shown = false }
    function bar:Style() end
    function bar:Show() self.shown = true end
    function bar:Hide() self.shown = false end
    function bar:IsShown() return self.shown end
    function bar:Power(name, low, high, value) self.name, self.low, self.high, self.value = name, low, high, value end
    if realDisplay then
        env.UIParent = NewWidget()
        env.UIParent.right = 1000
        env.C_Timer = { NewTicker = function() return { Cancel = none } end }
        env.GetTime = function() return world.now or 100 end
        env.C_Spell = { GetSpellName = function() return "Spell" end, GetSpellTexture = function() return 1 end }
        ns.THEME = { bg = { r = 0, g = 0, b = 0 }, accent = { r = 0, g = 0, b = 1 } }
        ns.MEDIA = ""
        ns.Shared = { Parts = { HudBackdrop = function() return NewWidget() end, HudFont = none }, Settings = {} }
        ns.Shared.Parts.SidePanel = function()
            local panel = NewWidget()
            panel.title, panel.view = NewWidget(), NewWidget()
            env.sidePanel = panel
            return panel
        end
        ns.Shared.Settings.Render = function(_, page, _, only)
            rendered[#rendered + 1] = { page = page, only = only }
            return 0
        end
        ns.UI.TexturePath = none
        ns.Border = none
        ns.UI.CONTENT_PAD = 0
        ns.UI.AttachMover = function(frame, label, onMoved, page, feature)
            local mover = NewWidget(frame)
            mover.label, mover.onMoved, mover.page, mover.feature = label, onMoved, page, feature
            movers[label] = mover
            return mover
        end
        ns.UI.SetMoverSettings = function(mover, open) mover.open = open end
        ns.UI.SetMoverReminder = function(mover, onFaded) mover.reminder, mover.onFaded = true, onFaded end
        ns.UI.MoverTag = function(mover) return mover.tag end
        ns.ShowUnlockMode, ns.HideUnlockMode = none, none
        Load({ "NaowhForever_RaidTools/View/Display.lua" }, env)
    else
        RT.Display = {
            PowerBar = function() return bar end,
            IsUnlocked = function() return world.unlocked == true end,
            Show = function(reminder, duration) shown[#shown + 1] = { text = reminder.text, duration = duration } end,
        }
    end
    Load({ "NaowhForever_RaidTools/View/PowerBar.lua" }, env)
    RT.Alerts = { AskUpdates = function() end }
    for i = 1, #frames do
        local f = frames[i]
        if f.events.PLAYER_LOGIN then f.script(f, "PLAYER_LOGIN") end
    end
    local function Listening(event)
        for _, f in ipairs(frames) do
            if f.events[event] then return f.events[event] end
        end
    end
    local function Fire(event, ...)
        for _, f in ipairs(frames) do
            if f.events[event] and event ~= "PLAYER_LOGIN" then f.script(f, event, ...) end
        end
    end
    return { RT = RT, ns = ns, world = world, bar = bar, printed = printed, shown = shown, sounds = sounds,
        movers = movers, rendered = rendered, env = env, frames = frames, Listening = Listening, Fire = Fire }
end

-- Off, nothing listens
do
    local f = Fixture({ enabled = false })
    Check(not f.Listening("UNIT_POWER_BAR_SHOW"), "with Raid Tools off, the power bar registers no event")
    Check(not f.bar.shown, "and nothing is shown")
    f = Fixture({ powerBar = false })
    Check(not f.Listening("UNIT_POWER_BAR_SHOW"), "with its switch off, nothing is registered either")
end

-- Defaults
do
    local f = Fixture()
    Check(f.RT.Settings.Get("powerBar") == true, "the power bar is on by default while Raid Tools is on")
    Check(f.Listening("UNIT_POWER_BAR_SHOW") == "player" and f.Listening("UNIT_POWER_BAR_HIDE") == "player",
        "the power bar listens for the player's bar only")
    Check(not f.Listening("UNIT_POWER_UPDATE"), "and not for power until a bar is up")
end

-- The power bar
do
    local f = Fixture()
    f.world.bar = { minPower = 0 }
    f.Fire("UNIT_POWER_BAR_SHOW", "player")
    Check(f.bar.shown and f.bar.name == "Corruption" and f.bar.low == 0 and f.bar.high == 100 and f.bar.value == 40,
        "UNIT_POWER_BAR_SHOW in a raid shows the bar with its name, value and max")
    Check(f.Listening("UNIT_POWER_UPDATE") == "player" and f.Listening("UNIT_MAXPOWER") == "player",
        "and listens for the player's power while it is up")
    f.world.power, f.world.max = 75, 120
    f.Fire("UNIT_POWER_UPDATE", "player", "ALTERNATE")
    Check(f.bar.value == 75 and f.bar.high == 120, "a power update repaints it")
    f.world.power, f.world.max = 90, 150
    f.Fire("UNIT_POWER_UPDATE", "player", "MANA")
    f.Fire("UNIT_MAXPOWER", "player", "MANA")
    Check(f.bar.value == 75 and f.bar.high == 120, "a mana update leaves it alone")
    f.Fire("UNIT_MAXPOWER", "player", "ALTERNATE")
    Check(f.bar.value == 90 and f.bar.high == 150, "a new alternate max repaints it")
    f.world.bar = nil
    f.Fire("UNIT_POWER_BAR_HIDE", "player")
    Check(not f.bar.shown, "UNIT_POWER_BAR_HIDE hides it")
    Check(not f.Listening("UNIT_POWER_UPDATE"), "and stops listening for power")
    f.world.instanceType = "party"
    f.world.bar = { minPower = 0 }
    f.Fire("UNIT_POWER_BAR_SHOW", "player")
    Check(not f.bar.shown, "outside a raid it stays hidden")
    f.world.instanceType = "raid"
    f.Fire("UNIT_POWER_BAR_SHOW", "player")
    Check(f.bar.shown, "back in a raid it shows")
    f.RT.Settings.Set("powerBar", false)
    Check(not f.bar.shown and not f.Listening("UNIT_POWER_BAR_SHOW") and not f.Listening("UNIT_POWER_UPDATE"),
        "turned off, it hides and stops listening")
end

-- The HUD Editor's movers
do
    local f = Fixture(nil, true)
    f.ns.ShowUnlockMode()
    local power, text = f.movers["Encounter Power Bar"], f.movers["Text Reminders"]
    Check(power and power.shown and text and text.shown and f.movers["Bar Reminders"].shown
        and f.movers["Icon Reminders"].shown and f.movers["Circle Reminders"].shown,
        "the HUD Editor shows a mover for each kind of reminder and the power bar")
    Check(power.reminder and text.reminder and f.movers["Bar Reminders"].reminder and f.movers["Icon Reminders"].reminder
        and f.movers["Circle Reminders"].reminder, "each goes in the HUD Editor's Reminders Only view, not the HUD")
    Check(f.RT.Display.IsUnlocked(), "and runs the sample reminders")
    f.RT.Settings.Set("powerBar", false)
    Check(not power.shown and text.shown, "turning the power bar off in the HUD Editor hides only its mover")
    f.RT.Settings.Set("powerBar", true)
    Check(power.shown, "and turning it back on brings the mover back")
    Check(power.page == f.RT.PAGE and power.feature == f.RT.PAGE .. ":power" and rawget(power, "open") == nil,
        "the power bar's Settings goes to its card")
    local shield = f.movers["Boss Shield Bar"]
    Check(shield and not shield.shown and shield.reminder, "the shield bar's mover waits for its switch, which starts off")
    f.RT.Settings.Set("shieldBar", true)
    Check(shield.shown and shield.feature == f.RT.PAGE .. ":shield" and rawget(shield, "open") == nil,
        "turned on, its mover shows and its Settings goes to its card")
    text.open()
    local r = f.rendered[#f.rendered]
    Check(text.page == f.RT.PAGE and r.page == f.RT.LOOKS_PAGE and r.only.cards[f.RT.LOOKS_PAGE .. ":text"],
        "a reminder mover's Settings opens its look card beside it")
    local side = f.env.sidePanel
    f.movers["Bar Reminders"].onFaded()
    Check(side:IsShown(), "another reminder fading out of view leaves its settings open")
    text.onFaded()
    Check(not side:IsShown(), "its own reminder fading out of view closes them")
    local anchor = text.parent
    anchor.left, anchor.right, side.width = 400, 500, 300
    text.tag = NewWidget()
    text.tag.shown, text.tag.left, text.tag.right = true, 330, 570
    text.open()
    Check(side.point[1] == "TOPLEFT" and side.point[2] == anchor and side.point[3] == "TOPRIGHT"
        and side.point[4] == 78, "its settings open beside the mover's tag, not over it")
    side:Hide()
    anchor.left, anchor.right, text.tag.left, text.tag.right = 800, 900, 730, 970
    text.open()
    Check(side.point[1] == "TOPRIGHT" and side.point[3] == "TOPLEFT" and side.point[4] == -78,
        "and on its left when the right has no room")
    text.onMoved({ point = "CENTER", relPoint = "CENTER", x = 12, y = 34 })
    Check(f.RT.Settings.Get("textPos").x == 12, "moving it saves its spot")
    f.ns.HideUnlockMode()
    Check(not power.shown and not shield.shown and not text.shown and not f.RT.Display.IsUnlocked(),
        "leaving the HUD Editor hides them")
end

-- A reminder sets its look as it starts, then each frame moves the bar and redraws the timer only on a new number
do
    local f = Fixture(nil, true)
    f.world.now = 100
    f.RT.Display.Show({ text = "Breath", display = "Bar" }, 10, true)
    local anchor = f.movers["Bar Reminders"].parent
    local bar
    for _, frame in ipairs(f.frames) do
        if frame.parent == anchor and rawget(frame, "fill") then bar = frame end
    end
    local OnUpdate = anchor.parent.script
    Check(bar.fill.ranges == 1 and bar.name.text == "Breath" and bar.time.text == "10" and bar.time.sets == 1,
        "a bar reminder starts with its look and timer")
    f.world.now = 100.5
    OnUpdate()
    Check(bar.fill.value == 9.5 and bar.fill.ranges == 1 and bar.time.sets == 1,
        "within the same second a frame only moves the bar")
    f.world.now = 101.5
    OnUpdate()
    Check(bar.time.text == "9" and bar.time.sets == 2, "a new second redraws the timer")
    f.RT.Settings.Set("barColor", { r = 1, g = 0, b = 0, a = 1 })
    Check(bar.fill.colour[1] == 1 and bar.fill.colour[2] == 0, "a colour change shows on the reminder at once")
    f.world.now = 100
    f.RT.Display.Clear()
    f.RT.Display.Show({ text = "Dodge", display = "Bar" }, 9, true)
    Check(bar.name.text == "Dodge" and bar.time.text == "9" and bar.time.sets == 3,
        "a pooled bar reused for the next reminder starts afresh")
end

print(("test-raid-power-bar: %d checks passed"):format(checks))
