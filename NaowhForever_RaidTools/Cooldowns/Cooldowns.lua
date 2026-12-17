-- Cooldowns.lua: the raid cooldowns' table (RT.Cooldowns, CD): its five settings stores, the sounds and speech its alerts use, the messages its files pass, the HUD Editor's state and /prt.
local ns = _G.NaowhForever

local RT = ns.RaidTools
local UI = ns.UI
local F = ns.FEATURES

local STANDALONE = "ProgressRaidTools"
local STANDALONE_ON = C_AddOns.DoesAddOnExist(STANDALONE) and C_AddOns.GetAddOnEnableState(STANDALONE) > 0
local FLAT = "Interface\\Buttons\\WHITE8X8"
local BLACK = { r = 0, g = 0, b = 0 }
local NONE = "None"
local SOUNDS = {
    { "Raid warning", "RAID_WARNING" },
    { "Ready check", "READY_CHECK" },
    { "Alarm", "ALARM_CLOCK_WARNING_3" },
}
local TEXT_STANDALONE = "The separate Progress Raid Tools addon is on, so Raid Cooldowns here stays off. "
    .. "Disable it in the AddOns list to use this one."
local TEXT_HELP_OPEN = "/prt - open the Raid Cooldowns settings"
local TEXT_HELP_STATUS = "/prt status - print the current chat and addon restriction state"
local TEXT_HELP_TEST = "/prt test - show every display with a sample"
local TEXT_STATUS = "chat lockdown: %s, combat: %s"
local TEXT_RESTRICTION = "  restriction %s: %s"
local PAGE_NAME = "Raid Cooldowns"

local STORES = {
    cds = UI.ModuleSettings("raidCooldowns", { enabled = F.raidCooldowns.enabled,
        pos = { point = "TOPLEFT", relPoint = "CENTER", x = -420, y = 160 }, scale = 1, size = 24, spacing = 2,
        textSize = 12, rows = 20, showSelf = true, showIn = "raid", showTimer = true, tooltip = false,
        clickWhisper = true, talents = true, off = {}, order = {}, sort = "Class" }),
    pi = UI.ModuleSettings("raidPowerInfusion", { enabled = F.raidPowerInfusion.enabled, sound = true, showTime = 10,
        target = "", priest = "", pos = { point = "TOP", relPoint = "TOP", x = 0, y = -180 } }),
    innervate = UI.ModuleSettings("raidInnervate", { enabled = F.raidInnervate.enabled, sound = true, showTime = 10,
        target = "", druid = "", pos = { point = "TOP", relPoint = "TOP", x = 0, y = -280 } }),
    taunt = UI.ModuleSettings("raidTaunts", { enabled = F.raidTaunts.enabled, textSize = 26, speak = false,
        speakText = "Taunt", sound = NONE, anyone = true, showIn = "raid",
        pos = { point = "TOP", relPoint = "TOP", x = 0, y = -260 } }),
    interrupt = UI.ModuleSettings("raidInterrupts", { enabled = F.raidInterrupts.enabled, note = "",
        watch = "Kick block", plate = false, plateAnchor = "Top", plateX = 0, plateY = 0, sound = "Raid warning",
        speak = false, speakText = "Kick", showBar = false, showName = true, font = "", texture = "", width = 100,
        height = 100, numberSize = 60, nameSize = 30, spacing = 10, border = true,
        nowBox = { r = 0, g = 1, b = 0 }, nowText = { r = 1, g = 0, b = 0 },
        nextBox = { r = 1, g = 1, b = 0 }, nextText = { r = 1, g = 0, b = 0 },
        idleBox = { r = 1, g = 0, b = 0 }, idleText = { r = 1, g = 1, b = 1 },
        pos = { point = "CENTER", relPoint = "CENTER", x = -600, y = 400 } }),
}

local CD = {
    COOLDOWNS_PAGE = "Raid Tools/Raid Cooldowns",
    SPELLS_PAGE = "Raid Tools/Spells to Track",
    REQUESTS_PAGE = "Raid Tools/Requests",
    TAUNT_PAGE = "Raid Tools/Taunt Alerts",
    INTERRUPT_PAGE = "Raid Tools/Interrupts",
    STANDALONE_ON = STANDALONE_ON,
    commands = {},
    help = { TEXT_HELP_OPEN, TEXT_HELP_STATUS, TEXT_HELP_TEST },
    tests = {},
}
RT.Cooldowns = CD

local listeners = {}
local settings = {}
local waiting = {}
local ready, unlocked = false, false

local function Proxy(S)
    return setmetatable({}, {
        __index = function(_, key)
            local db = S.DB()
            local value = db[key]
            if value ~= nil then return value end
            value = S.Default(key)
            if type(value) == "table" then
                value = CopyTable(value)
                db[key] = value
            end
            return value
        end,
        __newindex = function(_, key, value) S.DB()[key] = value end,
    })
end

function CD.Listen(name, fn)
    listeners[name] = listeners[name] or {}
    table.insert(listeners[name], fn)
end

function CD.Fire(name, ...)
    local list = listeners[name]
    if not list then return end
    for i = 1, #list do list[i](...) end
end

function CD.Print(msg)
    RT.Print(msg)
end

function CD.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v)
end

function CD.Settings()
    return settings
end

function CD.ShowHere(where)
    if where == "always" then return true end
    if where == "group" then return IsInGroup() end
    local _, kind = IsInInstance()
    local inRaid = kind == "raid"
    local inParty = IsInGroup() and not IsInRaid()
    if where == "party" then return inParty end
    if where == "both" then return inParty or inRaid end
    return inRaid
end

function CD.SettingsStore(name)
    return STORES[name]
end

function CD.DB()
    return RT.Data()
end

function CD.OnReady(fn)
    if ready then fn() else waiting[#waiting + 1] = fn end
end

function CD.Test()
    for _, fn in ipairs(CD.tests) do fn() end
end

function CD.IsUnlocked(key)
    return ready and unlocked and settings[key].enabled == true
end

function CD.SavePosition(key)
    return function(pos) STORES[key].Set("pos", pos) end
end

function CD.Place(frame, key)
    local pos = settings[key].pos
    frame:ClearAllPoints()
    frame:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
end

function CD.Border(frame)
    return ns.Border(frame, BLACK)
end

local Media = { NONE = NONE, SOUND_NAMES = { NONE } }
CD.Media = Media
for i = 1, #SOUNDS do Media.SOUND_NAMES[#Media.SOUND_NAMES + 1] = SOUNDS[i][1] end

function Media.Point(position)
    return (position:upper():gsub(" ", ""))
end

function Media.Font(name)
    return UI.FontPath(name)
end

function Media.Texture(name)
    return UI.TexturePath(name, FLAT)
end

function Media.PlaySound(name)
    for i = 1, #SOUNDS do
        if SOUNDS[i][1] == name then
            PlaySound(SOUNDKIT[SOUNDS[i][2]], "Master")
            return
        end
    end
end

function Media.Speak(words)
    if type(words) ~= "string" or words == "" then return end
    local voices = C_VoiceChat.GetTtsVoices()
    local voice = voices and voices[1] and voices[1].voiceID
    if voice then pcall(C_VoiceChat.SpeakText, voice, words, 0, 100, true) end
end

local function AnyOn()
    for _, S in pairs(STORES) do
        if S.Get("enabled") then return true end
    end
    return false
end

local function Boot()
    if ready or STANDALONE_ON or not (RT.On() and AnyOn()) then return end
    ready = true
    for i = 1, #waiting do xpcall(waiting[i], geterrorhandler()) end
    waiting = nil
end

local function Status()
    CD.Print(TEXT_STATUS:format(tostring(C_ChatInfo.InChatMessagingLockdown()), tostring(InCombatLockdown())))
    for key, value in pairs(Enum.AddOnRestrictionType) do
        CD.Print(TEXT_RESTRICTION:format(key, tostring(C_RestrictedActions.IsAddOnRestrictionActive(value))))
    end
end

local function OnSlash(msg)
    local cmd, rest = msg:match("^(%S*)%s*(.-)%s*$")
    if cmd == "" then return ns.OpenOptionsWindow(PAGE_NAME) end
    local fn = CD.commands[cmd:lower()]
    if fn then return fn(rest) end
    for _, line in ipairs(CD.help) do CD.Print(line) end
end

local function SetUnlocked(on)
    unlocked = on
    CD.Fire("Unlocked")
end

for name, S in pairs(STORES) do
    settings[name] = Proxy(S)
    S.OnChange(function(key)
        if key == "enabled" then Boot() end
        CD.Fire("SettingsChanged", name, key)
    end)
end

CD.commands.status = Status
CD.commands.test = CD.Test

local function OnLogin(self)
    self:UnregisterAllEvents()
    if STANDALONE_ON then
        if AnyOn() then CD.Print(TEXT_STANDALONE) end
        return
    end
    SLASH_NAOWHFOREVERPRT1 = "/prt"
    SlashCmdList.NAOWHFOREVERPRT = OnSlash
    hooksecurefunc(ns, "ShowUnlockMode", function() SetUnlocked(true) end)
    hooksecurefunc(ns, "HideUnlockMode", function() SetUnlocked(false) end)
    hooksecurefunc(RT.Settings, "Set", function(key)
        if key == "enabled" then Boot() end
    end)
    ns.OnApply(Boot)
    Boot()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", OnLogin)
