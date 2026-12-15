-- ChestAlert.lua: Chest Alert: a toast and a sound the first time the soft interact target is each world chest.
local ns = _G.NaowhForever

local UnitGUID = UnitGUID

local G = ns.Glimmer
local S = G.Settings
local C = G.C
local Parts = ns.Shared.Parts
local Sounds = ns.Shared.Sounds

local TOAST_NAME = "NaowhForeverChestToast"
local POS_KEY = "chestAlertPos"
local TOAST_W, TOAST_ICONS = 360, 1
local TOAST_SECONDS = 10
local DISMISS_W = 90
local FALLBACK_SOUND = "file:squirehorn"
local OWN_KEYS = { enabled = true, chest = true, chestAlert = true }
local TEXT_LINE = ns.L("A chest is near you")
local TEXT_DISMISS = ns.L("Dismiss")

local events, toast
local told = {}
local icons = {}

local function On()
    return G.On() and S.Get("chest") and S.Get("chestAlert") and true or false
end

local function Dismiss()
    toast:Hide()
end

local function Chime()
    if S.Get("chestAlertSound") then Sounds.Play(S.Get("chestAlertSoundKey"), FALLBACK_SOUND) end
end

local function Alert(node)
    if not toast then
        toast = Parts.Toast({ name = TOAST_NAME, width = TOAST_W, icons = TOAST_ICONS, store = S, posKey = POS_KEY,
            on = On, buttons = { { text = TEXT_DISMISS, width = DISMISS_W, click = Dismiss } } })
        toast:HookScript("OnShow", Chime)
    end
    local shown = toast:IsShown()
    icons[1] = C_Spell.GetSpellTexture(C.ICON_SPELL.chest)
    Parts.FillToast(toast, ns.L(node[3]), TEXT_LINE, icons)
    Parts.ShowToast(toast, TOAST_SECONDS)
    if shown then Chime() end
end

local function OnEvent()
    if InCombatLockdown() or (S.Get("hideInstance") and IsInInstance()) then return end
    local guid = UnitGUID(C.UNIT)
    if not (guid and G.Plain(guid)) or told[guid] then return end
    local id = tonumber(guid:match(C.GUID_OBJECT))
    if not (id and ns.GlimmerWorldChests[id]) then return end
    local node = G.NODES[id]
    if not node then return end
    told[guid] = true
    Alert(node)
end

local function Apply()
    if not On() then
        if events then events:UnregisterAllEvents() end
        if toast then toast:Hide() end
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    events:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED")
end

local function OnSet(key)
    if OWN_KEYS[key] then C_Timer.After(0, Apply) end
end

hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
