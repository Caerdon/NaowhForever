-- ShieldBar.lua: the Boss Shield Bar, a raid boss's damage absorb shown as a bar that starts full and empties as the raid breaks it, placed in the HUD Editor (RT.ShieldBar).
local ns = _G.NaowhForever

local UnitGetTotalAbsorbs, UnitGUID, UnitName = UnitGetTotalAbsorbs, UnitGUID, UnitName

local RT = ns.RaidTools
local S = RT.Settings
local Display = RT.Display

local SAMPLE_VALUE, SAMPLE_MAX = 60, 100
local TEXT_NAME = "Boss Shield"

local bar, events
local active, name, max, value, guid

local ShieldBar = {}
RT.ShieldBar = ShieldBar

local function On()
    return RT.On() and S.Get("shieldBar") == true
end

local function Draw()
    bar = bar or Display.PowerBar("Shield")
    bar:Style()
    bar:Show()
end

local function Reset()
    active, name, max, value, guid = false, nil, nil, nil, nil
end

function ShieldBar.Refresh()
    if On() and Display.IsUnlocked() then
        Draw()
        bar:Power(ns.L(TEXT_NAME), 0, SAMPLE_MAX, SAMPLE_VALUE)
    elseif On() and active then
        Draw()
        bar:Power(name, 0, max, value)
    elseif bar then
        bar:Hide()
    end
end

local function OnAbsorb(unit)
    if issecretvalue(unit) or not RT.Engine.IsBoss(unit) then return end
    local id = UnitGUID(unit)
    if issecretvalue(id) then id = nil end
    if active and guid and id and id ~= guid then return end
    local amount = UnitGetTotalAbsorbs(unit)
    if issecretvalue(amount) then
        if not active then
            active, max, guid = true, amount, id
            name = UnitName(unit)
        end
    elseif (amount or 0) <= 0 then
        Reset()
        return ShieldBar.Refresh()
    elseif not active or issecretvalue(value) or amount > value then
        active, max, guid = true, amount, id
        name = UnitName(unit)
    end
    value = amount
    ShieldBar.Refresh()
end

local function OnEvent(_, event, unit)
    if event == "UNIT_ABSORB_AMOUNT_CHANGED" then return OnAbsorb(unit) end
    Reset()
    if event == "ENCOUNTER_START" and RT.InRaidInstance() then
        events:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
    else
        events:UnregisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
    end
    ShieldBar.Refresh()
end

local function Apply()
    if not On() then
        if events then events:UnregisterAllEvents() end
        Reset()
        ShieldBar.Refresh()
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    events:RegisterEvent("ENCOUNTER_START")
    events:RegisterEvent("ENCOUNTER_END")
    ShieldBar.Refresh()
end

hooksecurefunc(S, "Set", function(key)
    if key == "enabled" or key == "shieldBar" then
        Apply()
    elseif key:find("^bar") and bar and bar:IsShown() then
        ShieldBar.Refresh()
    end
end)

RT.Listen("Unlocked", ShieldBar.Refresh)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
