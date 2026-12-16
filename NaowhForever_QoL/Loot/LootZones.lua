-- LootZones.lua: Start in Farm Zones, the loot session starting or resuming as you enter a farm zone and pausing as you leave (LF.AddFarmZone).
local ns = _G.NaowhForever

local S = ns.QoLSettings
local LF = ns.LootFeed

local SEPARATOR = ", "
local OWN_KEYS = { enabled = true, lootFeed = true, lootFeedAutoStart = true, lootFeedZones = true }

local events, inside

local function On()
    return LF.On() and S.Get("lootFeedAutoStart") == true
end

local function Listed(zone)
    if not zone or zone == "" then return false end
    zone = zone:lower()
    for name in S.Get("lootFeedZones"):gmatch("[^,]+") do
        if strtrim(name):lower() == zone then return true end
    end
    return false
end

local function Check()
    local now = Listed(GetRealZoneText())
    if now == inside then return end
    local was = inside
    inside = now
    local _, _, _, running = LF.Session()
    if now and not running then
        LF.StartStop()
    elseif was and not now and running then
        LF.StartStop()
    end
end

local function Apply()
    if not On() then
        if events then events:UnregisterAllEvents() end
        inside = nil
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", Check)
    end
    events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
end

function LF.AddFarmZone()
    local zone = GetRealZoneText()
    if not zone or zone == "" or Listed(zone) then return end
    local zones = strtrim(S.Get("lootFeedZones"))
    S.Set("lootFeedZones", zones == "" and zone or zones .. SEPARATOR .. zone)
    ns.UI:RefreshPage(true)
end

hooksecurefunc(S, "Set", function(key)
    if not OWN_KEYS[key] then return end
    Apply()
    if On() then Check() end
end)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
