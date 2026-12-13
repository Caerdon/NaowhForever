-- LootConfirm.lua: Skip Bind on Pickup Confirmation, the will-bind prompt answered when you loot or roll.
local ns = _G.NaowhForever

local S = ns.QoLSettings

local events = CreateFrame("Frame")

local function OnEvent(_, event, id, rollType)
    if event == "LOOT_BIND_CONFIRM" then
        ConfirmLootSlot(id)
        StaticPopup_Hide("LOOT_BIND", id)
    else
        ConfirmLootRoll(id, rollType)
        StaticPopup_Hide("CONFIRM_LOOT_ROLL", id)
    end
end

local function Apply()
    events:UnregisterAllEvents()
    if not (S.Get("enabled") and S.Get("lootBindConfirm")) then return end
    events:RegisterEvent("LOOT_BIND_CONFIRM")
    events:RegisterEvent("CONFIRM_LOOT_ROLL")
end

events:SetScript("OnEvent", OnEvent)

hooksecurefunc(S, "Set", function(key)
    if key == "enabled" or key == "lootBindConfirm" then Apply() end
end)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
