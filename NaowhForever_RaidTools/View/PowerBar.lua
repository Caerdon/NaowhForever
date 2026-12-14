-- PowerBar.lua: the Encounter Power Bar, a boss fight's extra power bar for the player shown as a bar placed in the HUD Editor, in raids only (RT.PowerBar).
local ns = _G.NaowhForever

local UnitPower, UnitPowerMax = UnitPower, UnitPowerMax

local RT = ns.RaidTools
local S = RT.Settings
local Display = RT.Display

local UNIT = "player"
local ALTERNATE = Enum.PowerType.Alternate
local ALTERNATE_TOKEN = "ALTERNATE"
local SAMPLE_VALUE, SAMPLE_MAX = 60, 100
local TEXT_NAME = "Encounter Power"

local bar, events
local name, low

local PowerBar = {}
RT.PowerBar = PowerBar

local function On()
    return RT.On() and S.Get("powerBar") == true
end

local function Paint()
    bar:Power(name, low, UnitPowerMax(UNIT, ALTERNATE), UnitPower(UNIT, ALTERNATE))
end

local function Draw()
    bar = bar or Display.PowerBar()
    bar:Style()
    bar:Show()
end

local function Listen(info)
    if not events then return end
    if info then
        events:RegisterUnitEvent("UNIT_POWER_UPDATE", UNIT)
        events:RegisterUnitEvent("UNIT_MAXPOWER", UNIT)
    else
        events:UnregisterEvent("UNIT_POWER_UPDATE")
        events:UnregisterEvent("UNIT_MAXPOWER")
    end
end

function PowerBar.Refresh()
    local info = On() and RT.InRaidInstance() and GetUnitPowerBarInfo(UNIT)
    local preview = On() and Display.IsUnlocked()
    Listen(info and not preview)
    if preview then
        Draw()
        bar:Power(ns.L(TEXT_NAME), 0, SAMPLE_MAX, SAMPLE_VALUE)
    elseif info then
        name, low = GetUnitPowerBarStrings(UNIT) or ns.L(TEXT_NAME), info.minPower
        Draw()
        Paint()
    elseif bar then
        bar:Hide()
    end
end

local function OnEvent(_, event, _, powerType)
    if event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" then
        if powerType == ALTERNATE_TOKEN then Paint() end
        return
    end
    PowerBar.Refresh()
end

local function Apply()
    if not On() then
        if events then events:UnregisterAllEvents() end
        PowerBar.Refresh()
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    events:RegisterUnitEvent("UNIT_POWER_BAR_SHOW", UNIT)
    events:RegisterUnitEvent("UNIT_POWER_BAR_HIDE", UNIT)
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    PowerBar.Refresh()
end

hooksecurefunc(S, "Set", function(key)
    if key == "enabled" or key == "powerBar" then
        Apply()
    elseif key:find("^bar") and bar and bar:IsShown() then
        PowerBar.Refresh()
    end
end)

RT.Listen("Unlocked", PowerBar.Refresh)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
