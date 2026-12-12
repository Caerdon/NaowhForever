-- Run with Lua 5.1 from the repository root: the Raid Tools reminder editor's Load tab. Ticking a class lists its
-- specs as tick boxes, and a tick box asks its value while it is still being made (as the real toggle does), so
-- the specs' first showing must not error and each spec tick box reads and writes its own spec.

local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function Check(ok, label) assert(ok, label); checks = checks + 1 end

local none = function() end

local Widget = {}
-- Anything not stubbed is a stand-in that can be called or indexed, so the editor's look can be built.
local Any = setmetatable({}, { __call = none })
getmetatable(Any).__index = function() return Any end
Widget.__index = function(_, key) return Widget[key] or Any end
function Widget:Show() self.shown = true end
function Widget:Hide() self.shown = false end
function Widget:SetShown(on) self.shown = on and true or false end
function Widget:IsShown() return self.shown == true end
function Widget:SetText(text) self.text = text end
function Widget:GetText() return rawget(self, "text") or "" end
function Widget:GetWidth() return 20 end
function Widget:HasFocus() return false end
local function NewWidget() return setmetatable({}, Widget) end
function Widget:CreateTexture() return NewWidget() end
function Widget:CreateFontString() return NewWidget() end

local toggles = {}
local env = setmetatable({}, { __index = _G })
env.CreateFrame = function() return NewWidget() end
env.RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1 } end })
local CLASSES = { { "Warrior", "WARRIOR" }, { "Paladin", "PALADIN" }, { "Hunter", "HUNTER" } }
env.GetClassInfo = function(id) local c = CLASSES[id]; if c then return c[1], c[2] end end
env.GetSpecializationInfoForClassID = function(classID, i) return classID * 100 + i, "Spec " .. classID .. i end
env.C_SpecializationInfo = { GetNumSpecializationsForClassID = function() return 3 end }
env.PlaySound = none
env.strtrim = function(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
local ns = { THEME = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1 } end }) }
ns.Tooltip, ns.SoundChoices = none, function() return {}, {}, {} end
ns.UI = {
    BuildToggleControl = function(_, _, get, set)
        local toggle = NewWidget()
        toggle.get, toggle.set = get, set
        toggle.value = get()
        toggle._refreshValue = function() toggle.value = get() end
        toggles[#toggles + 1] = toggle
        return toggle
    end,
    BuildDropdownControl = function() local d = NewWidget(); d._refreshValue = none; return d end,
    BuildColorSwatchControl = function() local d = NewWidget(); d._refreshValue = none; return d end,
}
local RT = {}
ns.RaidTools = RT
RT.UI = {
    PAGE_WIDTH = 940, PAD = 14, GAP = 6, BUTTON_HEIGHT = 24, LABEL_HEIGHT = 16,
    HEAD_SIZE = 20, BODY_SIZE = 13, SMALL_SIZE = 11,
    Label = function() return NewWidget() end,
    Button = function() return NewWidget() end,
    Field = function() local f = NewWidget(); f._refreshValue = none; return f end,
    Row = function() return NewWidget() end,
    Choose = none,
    TimesList = function() local l = NewWidget(); l._refreshValue = none; l.Set = none; return l end,
}
RT.Alerts = setmetatable({}, { __index = function() return none end })
RT.Alerts.Phases = function() return { 1 } end
RT.Alerts.Times = function() return {} end
RT.Display = setmetatable({}, { __index = function() return none end })
env.NaowhForever = ns
env._G = env
Load({ "NaowhForever_RaidTools/UI/Editor.lua" }, env)
local E = RT.Editor
E.BossName = function() return "Chillhowl" end
E.onChange = none
E.Build(NewWidget())

local alert = { id = 90, name = "Dodge Snowball", group = "", type = "Bar", boss = "Chillhowl", encounterID = 3491,
    roles = {}, classes = {}, specs = {}, names = "", phases = { 1 }, times = {}, ticks = {}, casts = "",
    trigger = "message", modKey = "1302770", emote = "", sound = "", say = "", text = "Snowball", lead = 3,
    countdown = 0, soundAfter = 0, castID = 0, enabled = true, tts = true }
E.Show(alert)
local before = #toggles
alert.classes.PALADIN = true
local ok, err = pcall(E.Show, alert)
Check(ok, "ticking a class shows its specs without an error: " .. tostring(err))
Check(#toggles == before + 3, "one tick box per spec of the class")
local paladinSpec = toggles[before + 2]
paladinSpec.set(true)
Check(alert.specs["202"] == true, "a spec's tick box sets its own spec")
paladinSpec._refreshValue()
Check(paladinSpec.value == true and toggles[before + 1].get() == false, "and reads it back, not another's")
alert.classes.WARRIOR = true
Check(pcall(E.Show, alert), "a second class's specs show too")
Check(#toggles == before + 6, "reusing the first class's tick boxes")

print(("test-raid-editor: %d checks passed"):format(checks))
