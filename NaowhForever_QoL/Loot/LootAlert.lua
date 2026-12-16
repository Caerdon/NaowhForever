-- LootAlert.lua: Loot Alert, a toast, a chat line and a sound when one loot, an item stack or money, is worth at least the amount you set for its quality (LF.Alert).
local ns = _G.NaowhForever

local S = ns.QoLSettings
local LF = ns.LootFeed
local Parts = ns.Shared.Parts
local Sounds = ns.Shared.Sounds

local TOAST_NAME = "NaowhForeverLootAlert"
local POS_KEY = "lootFeedAlertPos"
local TOAST_W, TOAST_ICONS = 360, 1
local TOAST_SECONDS = 8
local DISMISS_W = 90
local COPPER_PER_GOLD = 10000
local EPIC = 4
local MINIMUMS = { [0] = "lootFeedAlertPoor", "lootFeedAlertCommon", "lootFeedAlertUncommon", "lootFeedAlertRare",
    "lootFeedAlertEpic" }
local FALLBACK_SOUND = "file:squirehorn"
local TEXT_WORTH = ns.L("Worth %s")
local TEXT_CHAT = ns.L("Loot Alert: %s, worth %s.")
local TEXT_DISMISS = ns.L("Dismiss")

local toast
local icons = {}

local function On()
    return LF.On() and S.Get("lootFeedAlert") == true
end

local function Dismiss()
    toast:Hide()
end

local function Chime()
    if S.Get("lootFeedAlertSound") then Sounds.Play(S.Get("lootFeedAlertSoundKey"), FALLBACK_SOUND) end
end

function LF.Alert(texture, name, quality, worth, link)
    local gold = S.Get(quality and MINIMUMS[math.min(quality, EPIC)] or "lootFeedAlertMoney")
    if gold == 0 or worth < gold * COPPER_PER_GOLD then return end
    if S.Get("lootFeedAlertChat") then ns.Print(TEXT_CHAT:format(link or name, Parts.Coins(worth))) end
    if not S.Get("lootFeedAlertToast") then
        Chime()
        return
    end
    if not toast then
        toast = Parts.Toast({ name = TOAST_NAME, width = TOAST_W, icons = TOAST_ICONS, store = S, posKey = POS_KEY,
            on = On, buttons = { { text = TEXT_DISMISS, width = DISMISS_W, click = Dismiss } } })
        toast:HookScript("OnShow", Chime)
    end
    local shown = toast:IsShown()
    if quality then
        local _, _, _, hex = C_Item.GetItemQualityColor(quality)
        name = "|c" .. hex .. name .. "|r"
    end
    icons[1] = texture
    Parts.FillToast(toast, name, TEXT_WORTH:format(Parts.Coins(worth)), icons)
    Parts.ShowToast(toast, TOAST_SECONDS)
    if shown then Chime() end
end
