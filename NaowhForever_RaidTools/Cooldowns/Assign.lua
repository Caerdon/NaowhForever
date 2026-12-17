-- Assign.lua: shares each player's Power Infusion and Innervate target with the group, so the raid cooldown list can credit a buff that lands on that target to the player who set it.
local ns = _G.NaowhForever

local CD = ns.RaidTools.Cooldowns

local PREFIX = "ProgressRT"
local PROTOCOL = "A1"
local SEND_DELAY = 3

local assigned = {}
local sendTimer, pending, shared

function CD.Assigned(caster, spell)
    local set = assigned[caster]
    return set and set[spell]
end

local function Channel()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
    return nil
end

local function GroupGUID(name)
    name = name:lower()
    local kind, count = "party", GetNumGroupMembers() - 1
    if IsInRaid() then kind, count = "raid", GetNumGroupMembers() end
    for i = 1, count do
        local unit = kind .. i
        local short, full = UnitName(unit), GetUnitName(unit, true)
        if CD.IsSecret(short) or CD.IsSecret(full) then return nil, true end
        if (short and short:lower() == name) or (full and full:lower() == name) then
            local guid = UnitGUID(unit)
            if CD.IsSecret(guid) then return nil, true end
            return guid
        end
    end
    return nil
end

local function Send()
    sendTimer = nil
    local channel = Channel()
    if not channel then return end
    local me = UnitGUID("player")
    if C_ChatInfo.InChatMessagingLockdown() or CD.IsSecret(me) then
        pending = true
        return
    end
    local parts = { PROTOCOL, me }
    for _, r in ipairs(CD.REQUESTS) do
        local target = CD.Settings()[r.store].target
        if target ~= "" and C_SpellBook.IsSpellKnown(r.spell) then
            local guid, hidden = GroupGUID(target)
            if hidden then
                pending = true
                return
            end
            if guid then parts[#parts + 1] = r.spell .. "=" .. guid end
        end
    end
    pending = nil
    if #parts == 2 and not shared then return end
    shared = #parts > 2
    C_ChatInfo.SendAddonMessage(PREFIX, table.concat(parts, ";"), channel)
end

local function SendSoon()
    if sendTimer or not Channel() then return end
    sendTimer = C_Timer.NewTimer(SEND_DELAY, Send)
end

local roster = {}
local incomplete

local function CurrentUnit(guid)
    local unit = roster[guid]
    if not unit then return end
    local current = UnitGUID(unit)
    if not CD.IsSecret(current) and current == guid then return unit end
end

local function AddMember(unit)
    local guid = UnitGUID(unit)
    if CD.IsSecret(guid) or not guid then
        incomplete = true
        return
    end
    roster[guid] = unit
end

local function RefreshRoster()
    wipe(roster)
    incomplete = nil
    if not IsInGroup() then
        wipe(assigned)
        return
    end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do AddMember("raid" .. i) end
    else
        AddMember("player")
        for i = 1, GetNumSubgroupMembers() do AddMember("party" .. i) end
    end
    if incomplete then return end
    for caster, set in pairs(assigned) do
        for spell, guid in pairs(set) do
            if not roster[guid] then set[spell] = nil end
        end
        if not roster[caster] or not next(set) then assigned[caster] = nil end
    end
end

local function Supported(spell)
    for _, request in ipairs(CD.REQUESTS) do
        if request.spell == spell then return true end
    end
    return false
end

local function Receive(text, channel, sender)
    if CD.IsSecret(text) or CD.IsSecret(channel) or CD.IsSecret(sender) then return end
    if not sender or not channel or channel ~= Channel() then return end
    local protocol, caster, rest = text:match("^([^;]+);([^;]+);?(.*)$")
    if protocol ~= PROTOCOL then return end
    local unit = CurrentUnit(caster)
    if not unit then return end
    local full = GetUnitName(unit, true)
    if CD.IsSecret(full) or not full or full ~= Ambiguate(sender, "none") then return end
    local set = {}
    for entry in rest:gmatch("[^;]+") do
        local id, guid = entry:match("^(%d+)=(.+)$")
        local spell = tonumber(id)
        if not Supported(spell) or not CurrentUnit(guid) then return end
        set[spell] = guid
    end
    assigned[caster] = next(set) and set or nil
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event == "CHAT_MSG_ADDON" then
        if not CD.IsSecret(prefix) and prefix == PREFIX then Receive(text, channel, sender) end
    elseif event == "PLAYER_REGEN_ENABLED" or event == "ENCOUNTER_END" then
        RefreshRoster()
        if pending then SendSoon() end
    else
        RefreshRoster()
        SendSoon()
    end
end)

CD.OnReady(function()
    RefreshRoster()
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    events:RegisterEvent("CHAT_MSG_ADDON")
    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("ENCOUNTER_END")
end)

CD.Listen("SettingsChanged", function(store, key)
    if key ~= "target" then return end
    for _, r in ipairs(CD.REQUESTS) do
        if r.store == store then SendSoon() end
    end
end)

CD.commands.assign = function()
    local count = 0
    for caster, set in pairs(assigned) do
        for spell, target in pairs(set) do
            count = count + 1
            local _, _, _, _, _, from = GetPlayerInfoByGUID(caster)
            local _, _, _, _, _, to = GetPlayerInfoByGUID(target)
            CD.Print(("%s: %s on %s"):format(from or caster, C_Spell.GetSpellName(spell) or spell, to or target))
        end
    end
    if count == 0 then CD.Print("no targets shared by the group yet") end
end
CD.help[#CD.help + 1] = "/prt assign - list the PI and Innervate targets the group has shared"
