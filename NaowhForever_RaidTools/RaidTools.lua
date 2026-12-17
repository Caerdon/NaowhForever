-- RaidTools.lua: the Raid Tools module's settings (ns.RaidToolsSettings), its table (ns.RaidTools) and the helpers its files share.
local ns = _G.NaowhForever

local F = ns.FEATURES.raidTools

local INK = { r = 0.961, g = 0.965, b = 0.973 }

local S = ns.UI.ModuleSettings("raidTools", {
    enabled = F.enabled,
    ttsOn = true, ttsRate = 0, countVoice = "naowh", showSpellName = true, speechOnly = false,
    textFont = "", textFontSize = 34, textOutline = "THICKOUTLINE", textBackground = "none",
    textColor = { r = 1, g = 0.784, b = 0.239 }, textSpacing = 4, textGrow = "down", textIcon = true,
    textPos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 180 },
    barWidth = 320, barHeight = 34, barSpacing = 6, barGrow = "down", barFont = "", barFontSize = 16,
    barOutline = "OUTLINE", barTexture = "", barColor = { r = 0, g = 0.569, b = 0.929 }, barTextColor = INK,
    barBackColor = { r = 0.098, g = 0.106, b = 0.114, a = 0.9 },
    barPos = { point = "CENTER", relPoint = "CENTER", x = -360, y = -120 },
    iconSize = 56, iconSpacing = 6, iconGrow = "right", iconFont = "", iconFontSize = 13, iconTimerSize = 18,
    iconOutline = "OUTLINE", iconTimer = true, iconSwipe = true,
    iconPos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 40 },
    circleSize = 72, circleShape = "ring", circleFont = "", circleFontSize = 13, circleTimerSize = 22,
    circleOutline = "OUTLINE", circleColor = { r = 0, g = 0.569, b = 0.929 }, circleTimer = true, circleBack = true,
    circleBackColor = { r = 0.098, g = 0.106, b = 0.114, a = 0.6 },
    circlePos = { point = "CENTER", relPoint = "CENTER", x = 220, y = 60 },
    barTextX = 0, barTextY = 0, iconTextX = 0, iconTextY = 0, circleTextX = 0, circleTextY = 0, decimals = true,
    textDecimals = true, barDecimals = true, iconDecimals = true, circleDecimals = true,
    markerBar = F.markerBar, markerBarShow = "raid", markerBarSize = 26, markerBarSpacing = 4,
    markerBarButtons = true, markerBarPull = 10, markerBarBackground = "card",
    markerBarPos = { point = "CENTER", relPoint = "CENTER", x = -160, y = 340 },
    raidList = F.raidList, raidListOpen = "raid", raidListStored = false, raidListMissing = false,
    powerBar = F.powerBar, powerPos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 260 },
    shieldBar = F.shieldBar, shieldPos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 300 },
    probe = false,
})

local STANDALONE = "ForeverRaidTools"
local STANDALONE_ON = C_AddOns.DoesAddOnExist(STANDALONE) and C_AddOns.GetAddOnEnableState(STANDALONE) > 0
local TEXT_STANDALONE = "The separate NF Raid Tools addon is on, so Raid Tools here stays off. "
    .. "Disable NF Raid Tools in the AddOns list to use this one."
local TEXT_PREFIX = "Raid Tools: "
local NONE = {}

local talentTree

local GetSetting = S.Get

function S.Get(key)
    if key == "enabled" and STANDALONE_ON then return false end
    return GetSetting(key)
end

ns.RaidToolsSettings = S

local RT = {
    Settings = S,
    PAGE = "Raid Tools/Settings",
    LOOKS_PAGE = "Raid Tools/Reminder Looks",
    MARKERS_PAGE = "Raid Tools/Marker Bar",
    LIST_PAGE = "Raid Tools/Raid List",
    STANDALONE_ON = STANDALONE_ON,
    INK = INK,
}
ns.RaidTools = RT

local listeners = {}

function RT.On()
    return S.Get("enabled") == true
end

function RT.Listen(name, fn)
    listeners[name] = listeners[name] or {}
    table.insert(listeners[name], fn)
end

function RT.Fire(name, ...)
    local list = listeners[name]
    if not list then return end
    for i = 1, #list do list[i](...) end
end

function RT.Print(msg)
    ns.Print(TEXT_PREFIX .. msg)
end

function RT.Data()
    local account = ns.AccountSettings()
    local data = account.raidTools
    if type(data) ~= "table" then
        data = {}
        account.raidTools = data
    end
    if type(data.alerts) ~= "table" then data.alerts = {} end
    if type(data.nextID) ~= "number" then data.nextID = 1 end
    if type(data.raidLists) ~= "table" then data.raidLists = {} end
    if type(data.probe) ~= "table" then data.probe = {} end
    if type(data.packSeen) ~= "table" then data.packSeen = {} end
    if type(data.packUpdates) ~= "table" then data.packUpdates = {} end
    data.shared, data.moveHidden = nil, nil
    return data
end

function RT.BareName(name)
    return (name:gsub("%-.*$", "")):lower()
end

function RT.Roster()
    local roster = {}
    for i = 1, GetNumGroupMembers() do
        local full = GetUnitName("raid" .. i, true)
        local _, rank, subgroup = GetRaidRosterInfo(i)
        if full and not (issecretvalue and issecretvalue(full)) then
            full = RT.BareName(full)
            roster[#roster + 1] = { name = full, first = full:match("^%S+"), rank = rank, subgroup = subgroup, index = i }
        end
    end
    return roster
end

function RT.InRaidInstance()
    local _, instanceType = GetInstanceInfo()
    return instanceType == "raid"
end

function RT.CanLead()
    return UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")
end

-- Forever has one spec per class; its three talent trees are the talent tree's groups, in the class's tab order.
local function ReadTalentTree()
    local configID = C_ClassTalents.GetActiveConfigID()
    local config = configID and C_Traits.GetConfigInfo(configID)
    local treeID = config and config.treeIDs and config.treeIDs[1]
    if not treeID then return nil end
    local groups = C_Traits.GetGroupDisplayInfoByTreeID(treeID) or NONE
    local ids, spent = {}, {}
    for i, group in ipairs(groups) do ids[i] = group.groupID end
    for _, info in ipairs(C_Traits.GetGroupCurrencyInfo(configID, ids) or NONE) do
        local currency = info.currencyInfos and info.currencyInfos[1]
        spent[info.traitNodeGroupID] = currency and currency.spent or 0
    end
    local best, most = nil, 0
    for i, group in ipairs(groups) do
        local points = spent[group.groupID] or 0
        if points > most then best, most = i, points end
    end
    return best
end

-- Read out of combat and kept, since reminders ask for it on ENCOUNTER_START.
function RT.TalentTree()
    if talentTree == nil and not InCombatLockdown() then talentTree = ReadTalentTree() end
    return talentTree
end

local talentWatch = CreateFrame("Frame")
talentWatch:RegisterEvent("TRAIT_CONFIG_UPDATED")
talentWatch:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
talentWatch:RegisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED")
talentWatch:SetScript("OnEvent", function()
    talentTree = nil
    RT.TalentTree()
end)

local function OnLogin(self)
    self:UnregisterAllEvents()
    if S.Raw("decimals") == false and S.Raw("textDecimals") == nil then
        for _, kind in ipairs({ "text", "bar", "icon", "circle" }) do S.DB()[kind .. "Decimals"] = false end
    end
    if STANDALONE_ON and GetSetting("enabled") then RT.Print(TEXT_STANDALONE) end
    RT.Alerts.AskUpdates()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", OnLogin)
