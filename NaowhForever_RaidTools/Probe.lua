-- Probe.lua: the fight probe, off unless turned on: logs each boss fight's ID and name, its yells, emotes, boss casts, shields and timeline events, and what the reminders did with each boss mod bar and message, timed from the pull (RT.Probe).
local ns = _G.NaowhForever

local RT = ns.RaidTools
local S = RT.Settings

local MAX_LINES = 3000
local BOSS_UNIT = "^boss%d$"
local SHIELD_EVERY = 1
local SHIELD_UNITS = { "^target$", "^focus$", "^nameplate%d+$", "^boss%d$" }
local SECRET = "<secret>"
local NO_PULL = "+?"
local FIGHT_EVENTS = {
    "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_RAID_BOSS_EMOTE",
    "CHAT_MSG_RAID_BOSS_WHISPER", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_CHANNEL_START",
    "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "ENCOUNTER_TIMELINE_EVENT_ADDED", "ENCOUNTER_TIMELINE_EVENT_STATE_CHANGED",
    "UNIT_ABSORB_AMOUNT_CHANGED",
}
local CHAT_KIND = {
    CHAT_MSG_MONSTER_YELL = "yell", CHAT_MSG_MONSTER_EMOTE = "emote", CHAT_MSG_MONSTER_SAY = "say",
    CHAT_MSG_RAID_BOSS_EMOTE = "boss emote", CHAT_MSG_RAID_BOSS_WHISPER = "boss whisper",
}
local CAST_KIND = {
    UNIT_SPELLCAST_START = "cast start", UNIT_SPELLCAST_SUCCEEDED = "cast", UNIT_SPELLCAST_CHANNEL_START = "channel",
}

local Probe = {}
RT.Probe = Probe

local events
local pulled, listening
local shieldSeen = {}

local function Show(v)
    if issecretvalue(v) then return SECRET end
    return tostring(v)
end

local function Add(line)
    local log = RT.Data().probe
    log[#log + 1] = line
    if #log > MAX_LINES then table.remove(log, 1) end
end

local function Log(...)
    local parts = { pulled and ("+%.1f"):format(GetTime() - pulled) or NO_PULL }
    for i = 1, select("#", ...) do parts[#parts + 1] = Show((select(i, ...))) end
    Add(table.concat(parts, " "))
end

local function Health(unit)
    local hp, max = UnitHealth(unit), UnitHealthMax(unit)
    if issecretvalue(hp) or issecretvalue(max) or not max or max == 0 then return SECRET end
    return ("%d%%"):format(hp / max * 100)
end

local function Bosses()
    for i = 1, 5 do
        local unit = "boss" .. i
        if UnitExists(unit) then Log("boss", unit, UnitName(unit), Health(unit)) end
    end
end

local function ShieldUnit(unit)
    for _, pattern in ipairs(SHIELD_UNITS) do
        if unit:match(pattern) then return true end
    end
    return false
end

local function Fight(on)
    for _, event in ipairs(FIGHT_EVENTS) do
        if on then events:RegisterEvent(event) else events:UnregisterEvent(event) end
    end
end

local function OnEvent(_, event, ...)
    if event == "ENCOUNTER_START" then
        local encounterID, name, difficulty, size = ...
        local zone, _, _, _, _, _, _, instanceID = GetInstanceInfo()
        local version, build = GetBuildInfo()
        pulled = GetTime()
        Add(("== %s ENCOUNTER_START id=%s name=%s difficulty=%s size=%s zone=%s instance=%s client=%s.%s "
            .. "bigwigs=%s dbm=%s"):format(
            date("%Y-%m-%d %H:%M:%S"), Show(encounterID), Show(name), Show(difficulty), Show(size), Show(zone),
            Show(instanceID), version, build, tostring(BigWigsLoader ~= nil), tostring(DBM ~= nil)))
        wipe(shieldSeen)
        Fight(true)
        Bosses()
    elseif not pulled then
        return
    elseif event == "ENCOUNTER_END" then
        local encounterID, name, _, _, success = ...
        Log("ENCOUNTER_END", encounterID, name, success == 1 and "kill" or "wipe")
        Fight(false)
        pulled = nil
    elseif CHAT_KIND[event] then
        local text, source = ...
        Log(CHAT_KIND[event], source, text, "boss1", Health("boss1"))
    elseif CAST_KIND[event] then
        local unit, _, spellID = ...
        if issecretvalue(unit) or not (unit:match(BOSS_UNIT) or RT.Engine.IsBoss(unit)) then return end
        local name = not issecretvalue(spellID) and C_Spell.GetSpellName(spellID) or SECRET
        Log(CAST_KIND[event], unit, UnitName(unit), spellID, name, Health(unit))
    elseif event == "UNIT_ABSORB_AMOUNT_CHANGED" then
        local unit = ...
        if issecretvalue(unit) or not ShieldUnit(unit) then return end
        local now, amount = GetTime(), UnitGetTotalAbsorbs(unit)
        local broken = not issecretvalue(amount) and (amount or 0) <= 0
        if not broken and shieldSeen[unit] and now - shieldSeen[unit] < SHIELD_EVERY then return end
        shieldSeen[unit] = now
        Log("shield", unit, UnitName(unit), RT.Engine.IsBoss(unit) and "boss" or "not boss", amount)
    elseif event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
        Bosses()
    elseif event == "ENCOUNTER_TIMELINE_EVENT_ADDED" then
        local info = ...
        if issecrettable(info) then
            Log("timeline", SECRET)
        else
            Log("timeline", info.id, "source", info.source, info.spellID, info.spellName, "duration", info.duration)
        end
    elseif event == "ENCOUNTER_TIMELINE_EVENT_STATE_CHANGED" then
        local id = ...
        Log("timeline", id, "state", C_EncounterTimeline.GetEventState(id))
    end
end

local function Keys(by)
    local keys = {}
    for key, list in pairs(by or {}) do keys[#keys + 1] = key .. "x" .. #list end
    table.sort(keys)
    return table.concat(keys, ",")
end

-- What the reminders made of the pull, and of each boss mod bar and message: a bar's last value is another boss,
-- no fight, or which one of its kind it is, then how many reminders wait on its key.
local function Trace(kind, ...)
    if not listening or not pulled and not RT.InRaidInstance() then return end
    local a, b, c, d = ...
    if kind == "engine" then
        Log("reminders", "raid", a, "pull", b and #b or 0, "bars", Keys(c), "messages", Keys(d))
    elseif kind == "bar" and type(d) == "table" then
        Log("bar", a, b, c, "reminders", #d)
    else
        Log(kind, ...)
    end
end

RT.Listen("Trace", Trace)

local function Apply()
    local on = RT.On() and S.Get("probe") == true
    listening = on
    if not on then
        if events then events:UnregisterAllEvents() end
        pulled = nil
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    events:RegisterEvent("ENCOUNTER_START")
    events:RegisterEvent("ENCOUNTER_END")
end

function Probe.Text()
    return table.concat(RT.Data().probe, "\n")
end

function Probe.Clear()
    wipe(RT.Data().probe)
end

hooksecurefunc(S, "Set", function(key)
    if key == "enabled" or key == "probe" then Apply() end
end)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
