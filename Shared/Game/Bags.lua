-- Bags.lua: the item buttons in your bags, the game's, NF Bags', EllesmereUI's, Baganator's and Bagnon's, for the marks modules paint on them (ns.Shared.Bags).
local ns = _G.NaowhForever

local ELLESMERE_ADDON = "EllesmereUIBags"
local ELLESMERE_WINDOWS = { "EUI_Bags", "EUI_BagsReagent" }
local BAGANATOR_ADDON = "Baganator"
local BAGNON_ADDON = "Bagnon"
local OTHER_BAG_ADDONS = { "Baganator", "Bagnon", "EllesmereUIBags", "BetterBags", "AdiBags", "ArkInventory" }
local UPDATE_METHOD = "UpdateItems"

local frames = {}
local painters = {}
local due = {}
local queued = false

local function Paint()
    queued = false
    for frame in pairs(due) do
        due[frame] = nil
        for i = 1, #painters do painters[i](frame) end
    end
end

local function Painted(frame)
    due[frame] = true
    if queued then return end
    queued = true
    C_Timer.After(0, Paint)
end

local function HookGameBags()
    local list = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    for i = 1, list and #list or 0 do frames[#frames + 1] = list[i] end
    frames[#frames + 1] = ContainerFrameCombinedBags
    for _, frame in ipairs(frames) do
        if frame[UPDATE_METHOD] then hooksecurefunc(frame, UPDATE_METHOD, Painted) end
    end
end

local Bags = {}
ns.Shared.Bags = Bags

function Bags.OnGameUpdate(painter)
    if ns.GamepadStandDown() then return end
    if #painters == 0 then HookGameBags() end
    painters[#painters + 1] = painter
end

function Bags.AddOwn(frame)
    frames[#frames + 1] = frame
end

function Bags.OwnUpdated(frame)
    if #painters > 0 then Painted(frame) end
end

function Bags.RepaintGame(painter)
    for _, frame in ipairs(frames) do
        if frame:IsShown() then painter(frame) end
    end
end

function Bags.Ellesmere()
    local bags = _G.EUI_Bags
    return C_AddOns.IsAddOnLoaded(ELLESMERE_ADDON) and bags and bags.RegisterItemOverlayIcon and bags or nil
end

function Bags.Baganator()
    local api = _G.Baganator and _G.Baganator.API
    return C_AddOns.IsAddOnLoaded(BAGANATOR_ADDON) and api and api.RegisterCornerWidget and api or nil
end

function Bags.Bagnon()
    local addon = _G.Bagnon
    return C_AddOns.IsAddOnLoaded(BAGNON_ADDON) and addon and addon.Item and addon.Item.UpdateSecondary and addon or nil
end

function Bags.OtherAddon()
    for _, name in ipairs(OTHER_BAG_ADDONS) do
        if C_AddOns.IsAddOnLoaded(name) then return name end
    end
end

function Bags.RefreshEllesmere()
    for _, name in ipairs(ELLESMERE_WINDOWS) do
        local frame = _G[name]
        -- The refresh fills EllesmereUI's secure item buttons; run from our code it taints them and their next use is blocked.
        if frame and frame.RefreshInventory and frame:IsVisible() then securecallfunction(frame.RefreshInventory, frame) end
    end
end
