-- Engine.lua: fires a boss's reminders from whichever source has the ability first: a BigWigs or DBM bar or message, the game's own encounter timeline, or the reminder's backup seconds from the pull; custom ones also from the pull (later phases from BigWigs' stages), boss casts and emotes. Each cast shows once; cancelled when its bar stops or pauses, or the fight ends.
local ns = _G.NaowhForever

local RT = ns.RaidTools
local S = RT.Settings

local RANGED_CLASS = { HUNTER = true, MAGE = true, WARLOCK = true, PRIEST = true }
local RANGED_TREE = { DRUID = { [1] = true, [3] = true }, SHAMAN = { [1] = true, [3] = true }, PALADIN = { [1] = true } }
local MIN_SHOW = 1
local EARLY = 5
local BOSS_UNIT = "^boss%d$"
local CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_SUCCEEDED" }
local EMOTE_EVENTS = { "CHAT_MSG_RAID_BOSS_EMOTE", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_EMOTE" }
local CAST_START = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true }
local NPC_KINDS = { Creature = true, Vehicle = true }
local WORLD_BOSS = "worldboss"
local LOOK_AT = { "target", "focus", "mouseover" }
local TIMELINE_EVENTS = { "ENCOUNTER_TIMELINE_EVENT_ADDED", "ENCOUNTER_TIMELINE_EVENT_STATE_CHANGED" }
local ENCOUNTER_SOURCE = Enum.EncounterTimelineEventSource.Encounter
local TIMELINE_STOPS = { [Enum.EncounterTimelineEventState.Canceled] = true,
    [Enum.EncounterTimelineEventState.Paused] = true }
local DURATION_SLACK = 0.25
local SAME_CAST = 5
local TOKEN_SLACK = 0.3

local fightID, stage
local fight, bars, messages, casts, emotes
local counts, fired, waiting, early = {}, {}, {}, {}
local timers, stageTimers, backups = {}, {}, {}
local due, shownAt, shownBy = {}, {}, {}
local timelineAbilities = {}
local castSeen, startSeen, castAt = {}, {}, {}
local bossNpcs = {}
local events

local Engine = {}
RT.Engine = Engine

function Engine.Me()
    local _, classFile = UnitClass("player")
    local role = UnitGroupRolesAssigned("player")
    local range = "melee"
    if role == "HEALER" or RANGED_CLASS[classFile]
        or (role ~= "TANK" and RANGED_TREE[classFile] and RANGED_TREE[classFile][RT.TalentTree()]) then
        range = "ranged"
    end
    return {
        name = UnitName("player"):lower(),
        role = role and role ~= "NONE" and role:lower() or nil,
        range = range,
        class = classFile,
    }
end

local function Readable(value)
    return value ~= nil and not issecretvalue(value)
end

-- Forever has no boss1 units, so a boss is found where the player can see it: their target, focus or mouseover,
-- a nameplate, or what the group targets. It is this fight's boss by its NPC ID, or by its world boss skull when
-- the ID can't be read or the raid data has none. Held: tanking it, or with threat hidden, its target.
local function BossesOf(encounterID)
    wipe(bossNpcs)
    for _, raid in ipairs(RT.Raids) do
        for _, boss in ipairs(raid.bosses) do
            if boss.encounter == encounterID then
                if boss.npc then bossNpcs[boss.npc] = true end
                for _, npc in ipairs(boss.npcs or {}) do bossNpcs[npc] = true end
            end
        end
    end
end

function Engine.IsBoss(unit)
    local guid = UnitGUID(unit)
    if Readable(guid) then
        local kind, _, _, _, _, entry = strsplit("-", guid)
        if NPC_KINDS[kind] and bossNpcs[tonumber(entry)] then return true end
    end
    local class = UnitClassification(unit)
    return Readable(class) and class == WORLD_BOSS
end

-- nil: no boss of the fight here, or who it's on can't be told; otherwise whether the player holds it.
local function Holds(unit)
    local exists = UnitExists(unit)
    if not (Readable(exists) and exists and Engine.IsBoss(unit)) then return nil end
    local tanking = UnitDetailedThreatSituation("player", unit)
    if not issecretvalue(tanking) then return tanking == true end
    local onMe = UnitIsUnit(unit .. "target", "player")
    if not Readable(onMe) then return nil end
    return onMe == true
end

-- true: the player holds a boss of the fight; false: one is in sight but nobody has it on the player; nil: none seen.
function Engine.BossOnMe()
    local seen = nil
    local function Look(unit)
        local held = Holds(unit)
        if held ~= nil then seen = seen or held end
        return held == true
    end
    for _, unit in ipairs(LOOK_AT) do
        if Look(unit) then return true end
    end
    for _, plate in ipairs(C_NamePlate and C_NamePlate.GetNamePlates() or {}) do
        if plate.namePlateUnitToken and Look(plate.namePlateUnitToken) then return true end
    end
    local raid = IsInRaid()
    local prefix = raid and "raid" or "party"
    for i = 1, raid and GetNumGroupMembers() or GetNumSubgroupMembers() do
        if Look(prefix .. i .. "target") then return true end
    end
    return seen
end

function Engine.HasBoss()
    return Engine.BossOnMe() == true
end

-- A living tank (by group role) with the boss in sight and on someone else: the one who should taunt on a swap.
function Engine.OffTanking()
    local role = UnitGroupRolesAssigned("player")
    if not (Readable(role) and role == "TANK") then return false end
    local dead = UnitIsDeadOrGhost("player")
    if not Readable(dead) or dead then return false end
    return Engine.BossOnMe() == false
end

-- Checked as it comes up, not at the pull, so a tank swap moves the reminder to whoever has the boss then.
local function Show(reminder, duration)
    local label = reminder.text or reminder.spellID
    if (reminder.onBoss or reminder.offBoss) and Engine.BossOnMe() == nil then
        return RT.Fire("Trace", "skipped", label, "no boss in sight")
    end
    if reminder.onBoss and not Engine.HasBoss() then return RT.Fire("Trace", "skipped", label, "not tanking") end
    if reminder.offBoss and not Engine.OffTanking() then return RT.Fire("Trace", "skipped", label, "not off-tanking") end
    RT.Fire("Trace", "shown", label, duration)
    RT.Display.Show(reminder, duration)
end

local function Cancel(list)
    for i = 1, #list do list[i]:Cancel() end
    wipe(list)
end

local function Count(key)
    counts[key] = (counts[key] or 0) + 1
    return counts[key]
end

-- Two sources for one cast (a boss mod and the timeline, or either and a backup time) show it once.
local function ShowAlert(alert, reminder, duration, source)
    if source then
        local now = GetTime()
        if shownBy[alert] and shownBy[alert] ~= source and now - shownAt[alert] <= SAME_CAST then
            return RT.Fire("Trace", "skipped", alert.name, "already up")
        end
        shownAt[alert], shownBy[alert] = now, source
    end
    Show(reminder, duration)
end

local function Fire(alert, delay, list, source)
    local reminder = RT.Alerts.Reminder(alert)
    local duration = math.max(MIN_SHOW, alert.lead + math.min(delay, 0))
    if delay <= 0 then
        ShowAlert(alert, reminder, duration, source)
        return
    end
    RT.Fire("Trace", "waiting", alert.name, delay)
    list[#list + 1] = C_Timer.NewTimer(delay, function() ShowAlert(alert, reminder, duration, source) end)
end

-- A backup time comes up Stay Up For before it, unless a boss mod or the timeline already has that cast.
local function Backup(alert, time)
    local lead = math.min(alert.lead, time)
    backups[#backups + 1] = C_Timer.NewTimer(time - lead, function()
        local now = GetTime()
        local near = due[alert] and math.abs(due[alert] - (now + lead)) <= SAME_CAST
            or shownAt[alert] and now - shownAt[alert] <= SAME_CAST
        if near then return RT.Fire("Trace", "skipped", alert.name, "backup not needed") end
        RT.Fire("Trace", "backup", alert.name, time)
        ShowAlert(alert, RT.Alerts.Reminder(alert), math.max(lead, MIN_SHOW), "backup")
    end)
end

local function ScheduleBackups(lists)
    local seen = {}
    for _, by in ipairs(lists) do
        for _, list in pairs(by) do
            for _, alert in ipairs(list) do
                if not seen[alert] then
                    seen[alert] = true
                    for _, time in ipairs(alert.backups) do Backup(alert, time) end
                end
            end
        end
    end
end

-- A cast or emote reminder comes up at each of its times after it, or at once with none.
local function FireTimes(alert)
    local times = #alert.times > 0 and alert.times or { 0 }
    for _, time in ipairs(times) do Fire(alert, time, timers) end
end

local function Schedule(reminders, phase, list)
    for i = 1, #reminders do
        local r = reminders[i]
        if r.phase == phase then
            local lead = math.min(r.dur, r.time)
            list[#list + 1] = C_Timer.NewTimer(r.time - lead, function() Show(r, math.max(lead, MIN_SHOW)) end)
        end
    end
end

-- A restarted bar replaces what its reminder still has waiting; stopping or pausing the bar takes that with it.
local function StartBar(bar)
    if bar.module and fightID ~= 0 and not bar.module:IsEncounterID(fightID) then
        return RT.Fire("Trace", "bar", bar.keys[1], bar.length, "another boss")
    end
    local elapsed = GetTime() - bar.at
    local n = Count("bar:" .. bar.count)
    RT.Fire("Trace", "bar", bar.keys[1], bar.length, n, bars[bar.keys[1]] or bar.keys[2] and bars[bar.keys[2]])
    for _, key in ipairs(bar.keys) do
        for _, alert in ipairs(bars[key] or {}) do
            if RT.Alerts.CastMatches(alert.casts, n) then
                if fired[alert] then Cancel(fired[alert]) end
                local list = {}
                fired[alert] = list
                waiting[bar.stop] = waiting[bar.stop] or {}
                table.insert(waiting[bar.stop], list)
                local wait = alert.barLeft and math.max(bar.length - alert.barLeft, 0) or 0
                due[alert] = bar.at + bar.length
                Fire(alert, wait - elapsed, list, bar.count:match("^%a+"))
            end
        end
    end
end

-- Boss mods can start a fight's first bars before this addon sees ENCOUNTER_START (the same event, or an engage
-- from a yell or combat), so bars wait a frame, and ones from before the fight are kept a few seconds for its start.
local function OnModBar(keys, count, stop, length, module)
    local bar = { keys = keys, count = count, stop = stop, length = length, module = module, at = GetTime() }
    C_Timer.After(0, function()
        if bars then return StartBar(bar) end
        RT.Fire("Trace", "bar", keys[1], length, "no fight")
        while early[1] and bar.at - early[1].at > EARLY do table.remove(early, 1) end
        early[#early + 1] = bar
    end)
end

local function ReplayEarly()
    if not early[1] then return end
    local now = GetTime()
    for _, bar in ipairs(early) do
        if now - bar.at <= EARLY then StartBar(bar) end
    end
    wipe(early)
end

local function OnModBarStop(stop)
    C_Timer.After(0, function()
        for _, list in ipairs(waiting[stop] or {}) do
            for alert, own in pairs(fired) do
                if own == list then due[alert] = nil end
            end
            Cancel(list)
        end
        waiting[stop] = nil
    end)
end

local function OnModMessage(key, module)
    C_Timer.After(0, function()
        if not messages then return RT.Fire("Trace", "message", key, "no fight") end
        if module and fightID ~= 0 and not module:IsEncounterID(fightID) then
            return RT.Fire("Trace", "message", key, "another boss")
        end
        key = key:lower()
        local list = messages[key]
        if not list then return RT.Fire("Trace", "message", key, "no reminder") end
        local n = Count("message:" .. key)
        RT.Fire("Trace", "message", key, n)
        for _, alert in ipairs(list) do
            if RT.Alerts.CastMatches(alert.casts, n) then
                due[alert] = GetTime()
                Fire(alert, 0, nil, "message")
            end
        end
    end)
end

-- BigWigs_Timer comes for every bar, shown in BigWigs or not. A BigWigs bar counts by its key (its text carries the
-- cast count), a DBM bar by its timer ID, so a spell's cast and cooldown timers count apart.
local function OnBigWigsTimer(_, module, key, length, _, text)
    if not (Readable(key) and Readable(length)) then return RT.Fire("Trace", "bar", "hidden") end
    key = tostring(key):lower()
    OnModBar({ key }, "bw:" .. key, "bw:" .. (Readable(text) and text or key), length, module)
end

local function OnBigWigsStop(_, _, text)
    if Readable(text) then OnModBarStop("bw:" .. text) end
end

local function OnBigWigsStopAll()
    C_Timer.After(0, function()
        for _, lists in pairs(waiting) do
            for _, list in ipairs(lists) do Cancel(list) end
        end
        wipe(waiting)
    end)
end

local function OnBigWigsMessage(_, module, key)
    if not Readable(key) then return RT.Fire("Trace", "message", "hidden") end
    OnModMessage(tostring(key), module)
end

-- The game's own timeline: in a boss fight an event's spell is hidden but its duration is not, so it is matched to
-- the ability the raid data has that duration for. Events scripted by addons (boss mods) are left out.
local function OnTimelineAdded(info)
    if issecrettable(info) then return RT.Fire("Trace", "timeline", "hidden") end
    if info.source ~= ENCOUNTER_SOURCE then return end
    local key = Readable(info.spellID) and tostring(info.spellID)
    if not key then
        for _, entry in ipairs(timelineAbilities) do
            if math.abs(entry.duration - info.duration) <= DURATION_SLACK then key = entry.key end
        end
    end
    if not key then return RT.Fire("Trace", "timeline", info.duration, "no ability") end
    OnModBar({ key }, "tl:" .. key, "tl:" .. info.id, info.duration)
end

local function OnTimelineState(id)
    if TIMELINE_STOPS[C_EncounterTimeline.GetEventState(id)] then OnModBarStop("tl:" .. id) end
end

local function TimelineAbilities(encounterID)
    wipe(timelineAbilities)
    for key, durations in pairs(RT.TimelineDurations[encounterID] or {}) do
        for _, duration in ipairs(durations) do
            timelineAbilities[#timelineAbilities + 1] = { key = tostring(key), duration = duration }
        end
    end
end

local function OnDBMTimer(_, id, _, length, _, _, spellID)
    if not (Readable(id) and Readable(length)) then return end
    local keys = { tostring(id):lower() }
    if Readable(spellID) then keys[2] = tostring(spellID) end
    OnModBar(keys, "dbm:" .. id, "dbm:" .. id, length)
end

local function OnDBMStop(_, id)
    if Readable(id) then OnModBarStop("dbm:" .. id) end
end

local function OnDBMAnnounce(_, _, _, _, spellID)
    if Readable(spellID) then OnModMessage(tostring(spellID)) end
end

local function Watch(on)
    for _, event in ipairs(CAST_EVENTS) do
        if on and next(casts) then events:RegisterEvent(event) else events:UnregisterEvent(event) end
    end
    for _, event in ipairs(EMOTE_EVENTS) do
        if on and #emotes > 0 then events:RegisterEvent(event) else events:UnregisterEvent(event) end
    end
    for _, event in ipairs(TIMELINE_EVENTS) do
        if on and next(bars) then events:RegisterEvent(event) else events:UnregisterEvent(event) end
    end
end

-- A cast counts once, at its start or, for an instant one, as it succeeds, however many of the boss's units show it.
local function Counted(event, spellID, castGUID)
    if Readable(castGUID) then
        if castSeen[castGUID] then return false end
        castSeen[castGUID] = true
        return true
    end
    if CAST_START[event] then
        startSeen[spellID] = true
    elseif startSeen[spellID] then
        return false
    end
    local now, last = GetTime(), castAt[spellID]
    castAt[spellID] = now
    return not last or now - last > TOKEN_SLACK
end

local function OnCast(event, unit, castGUID, spellID)
    if issecretvalue(spellID) then return end
    local list = casts[spellID]
    if not list or issecretvalue(unit) or not (unit:match(BOSS_UNIT) or Engine.IsBoss(unit))
        or not Counted(event, spellID, castGUID) then
        return
    end
    local n = Count("cast:" .. spellID)
    for _, alert in ipairs(list) do
        if RT.Alerts.CastMatches(alert.casts, n) then FireTimes(alert) end
    end
end

local function OnEmote(text)
    local hidden = issecretvalue(text)
    if not hidden then text = text:lower() end
    local n = Count("emote")
    for _, alert in ipairs(emotes) do
        if alert.emote:find("%S") then
            if not hidden and text:find(alert.emote:lower(), 1, true) then FireTimes(alert) end
        elseif RT.Alerts.CastMatches(alert.casts, n) then
            FireTimes(alert)
        end
    end
end

function Engine.Stop()
    Cancel(timers)
    Cancel(stageTimers)
    Cancel(backups)
    for _, list in pairs(fired) do Cancel(list) end
    fight, bars, messages, casts, emotes = nil, nil, nil, nil, nil
    wipe(counts)
    wipe(fired)
    wipe(due)
    wipe(shownAt)
    wipe(shownBy)
    wipe(waiting)
    wipe(castSeen)
    wipe(startSeen)
    wipe(castAt)
    if events then Watch(false) end
    RT.Display.Clear()
end

local function OnEvent(_, event, ...)
    if event == "ENCOUNTER_START" then
        local encounterID, encounterName = ...
        if RT.Display.IsUnlocked() then ns.HideUnlockMode() end
        Engine.Stop()
        local inRaid = RT.InRaidInstance()
        if inRaid then
            local me = Engine.Me()
            fightID, stage = encounterID, 1
            BossesOf(encounterID)
            fight = RT.Alerts.For(encounterID, encounterName, me)
            bars, messages, casts, emotes = RT.Alerts.Watches(encounterID, encounterName, me)
            TimelineAbilities(encounterID)
            Schedule(fight, 1, timers)
            ScheduleBackups({ bars, messages })
            Watch(true)
        end
        -- A frame later, so the fight probe has logged the pull before what the reminders made of it.
        C_Timer.After(0, function()
            RT.Fire("Trace", "engine", inRaid, fight, bars, messages)
            if bars then ReplayEarly() end
        end)
    elseif event == "ENCOUNTER_END" then
        Engine.Stop()
    elseif event == "ENCOUNTER_TIMELINE_EVENT_ADDED" then
        if bars then OnTimelineAdded((...)) end
    elseif event == "ENCOUNTER_TIMELINE_EVENT_STATE_CHANGED" then
        OnTimelineState((...))
    elseif CAST_START[event] or event == "UNIT_SPELLCAST_SUCCEEDED" then
        if casts then OnCast(event, ...) end
    elseif emotes then
        OnEmote((...))
    end
end

local function OnStage(_, module, newStage)
    if not fight or newStage == stage then return end
    if fightID ~= 0 and not module:IsEncounterID(fightID) then return end
    stage = newStage
    Cancel(stageTimers)
    if stage > 1 then Schedule(fight, stage, stageTimers) end
end

local function Apply()
    if not RT.On() then
        if events then
            events:UnregisterAllEvents()
            Engine.Stop()
        end
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    events:RegisterEvent("ENCOUNTER_START")
    events:RegisterEvent("ENCOUNTER_END")
end

local function OnSet(key)
    if key == "enabled" then Apply() end
end

hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
    if BigWigsLoader then
        BigWigsLoader.RegisterMessage(Engine, "BigWigs_Timer", OnBigWigsTimer)
        BigWigsLoader.RegisterMessage(Engine, "BigWigs_StopBar", OnBigWigsStop)
        BigWigsLoader.RegisterMessage(Engine, "BigWigs_PauseBar", OnBigWigsStop)
        BigWigsLoader.RegisterMessage(Engine, "BigWigs_StopBars", OnBigWigsStopAll)
        BigWigsLoader.RegisterMessage(Engine, "BigWigs_Message", OnBigWigsMessage)
        BigWigsLoader.RegisterMessage(Engine, "BigWigs_SetStage", OnStage)
    end
    if DBM then
        DBM:RegisterCallback("DBM_TimerBegin", OnDBMTimer)
        DBM:RegisterCallback("DBM_TimerStop", OnDBMStop)
        DBM:RegisterCallback("DBM_Announce", OnDBMAnnounce)
    end
    Apply()
end)
