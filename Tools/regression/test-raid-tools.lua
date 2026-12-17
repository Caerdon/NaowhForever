-- Run with Lua 5.1 from the repository root: Raid Tools' boss reminders. A reminder survives Export and
-- Import, pasted lines are added beside the ones already there unless identical to one, a boss with an
-- encounter ID matches by it, a boss without one matches by the name the fight starts under, the old addon being enabled
-- keeps the module off, the fight probe stays off until turned on, then logs a fight timed from its pull, and the
-- Raid List stays off until turned on, starts from a preset per character and opens once per raid or city, counts
-- against how many you want with bank and mail apart, and shares as a string.
-- Reminders fire on BigWigs and DBM bars and messages: a bar one when its bar has its seconds left, counted per
-- bar and cancelled with it. Custom ones also fire from the pull (later phases on BigWigs' stages), boss casts
-- counted once each, emotes by their words. Bar reminders also fire from the game's timeline, matched by duration,
-- and from backup times after the pull, and a cast two sources both see shows once. Older ability reminders and lines become boss mod
-- ones, and Naowh's presets leave. Reminders shared in a profile merge into a player's own: an unchanged one
-- follows a newer copy, an edited or deleted one stays that way.

local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function Check(ok, label) assert(ok, label); checks = checks + 1 end

local function Talents(env, frames, spent)
    local groups, infos = {}, {}
    for i, points in ipairs(spent) do
        groups[i] = { groupID = 100 + i }
        infos[i] = { traitNodeGroupID = 100 + i, currencyInfos = { { spent = points } } }
    end
    env.C_ClassTalents = { GetActiveConfigID = function() return 1 end }
    env.C_Traits = { GetConfigInfo = function() return { treeIDs = { 7 } } end,
        GetGroupDisplayInfoByTreeID = function() return groups end,
        GetGroupCurrencyInfo = function() return infos end }
    for _, frame in ipairs(frames) do
        if frame.events.TRAIT_CONFIG_UPDATED then frame.script(frame, "TRAIT_CONFIG_UPDATED") end
    end
end

local none = function() end

local fixtures = 0
local function Fixture(standalone, extra, shared)
    local saved, account, frames = {}, shared or {}, {}
    local env = setmetatable({}, { __index = _G })
    fixtures = fixtures + 1
    local battleTag = "Tester#" .. fixtures
    env.BNGetInfo = function() return nil, battleTag end
    env.C_AddOns = {
        DoesAddOnExist = function(name) return standalone and name == "ForeverRaidTools" end,
        GetAddOnEnableState = function() return standalone and 2 or 0 end,
    }
    env.CreateFrame = function()
        local frame = { events = {} }
        function frame:RegisterEvent(event) self.events[event] = true end
        function frame:UnregisterEvent(event) self.events[event] = nil end
        function frame:UnregisterAllEvents() self.events = {} end
        function frame:SetScript(_, fn) self.script = fn end
        frames[#frames + 1] = frame
        return frame
    end
    env.C_SpellBook = { IsSpellKnown = function() return false end }
    env.Enum = { EncounterTimelineEventSource = { Encounter = 0, Script = 1, EditMode = 2 },
        EncounterTimelineEventState = { Active = 0, Paused = 1, Finished = 2, Canceled = 3 } }
    env.InCombatLockdown = function() return false end
    env.time = os.time
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
    local applied = {}
    local ns = { Print = none, AccountSettings = function() return account end, saved = saved,
        OnApply = function(fn) applied[#applied + 1] = fn end,
        Apply = function() for _, fn in ipairs(applied) do fn() end end,
        CharKey = function() return "Tester-Realm" end, UsesMana = function() return true end }
    ns.UI = { ModuleSettings = function(key, defaults)
        assert(key == "raidTools", "Raid Tools' settings are its own")
        for k, v in pairs(defaults) do
            if saved[k] == nil then saved[k] = v end
        end
        return { Get = function(k) return saved[k] end, Set = function(k, v) saved[k] = v end }
    end }
    env.hooksecurefunc = function(t, key, hook)
        local original = t[key]
        t[key] = function(...)
            original(...)
            hook(...)
        end
    end
    env.NaowhForever = ns
    env._G = env
    local files = { "Core/Features.lua", "NaowhForever_RaidTools/RaidTools.lua", "NaowhForever_RaidTools/Data/Raids.lua",
        "NaowhForever_RaidTools/Alerts.lua" }
    for _, file in ipairs(extra or {}) do files[#files + 1] = file end
    Load(files, env)
    return ns.RaidTools, env, frames
end

local ME = { name = "tester", role = "dps", range = "ranged", class = "MAGE" }

local function Named(raids, key)
    for _, raid in ipairs(raids) do
        if raid.key == key then return raid end
    end
end

-- Export and Import
do
    local RT = Fixture(false)
    local Alerts = RT.Alerts
    local alert = Alerts.New()
    alert.name, alert.boss, alert.type, alert.text = "Breath", "Onyxia", "Bar", "Dodge {skull}"
    alert.ticks, alert.lead, alert.spellID, alert.classes = { 2, 4 }, 5, 18435, { MAGE = true }
    alert.barIcon = false
    Alerts.Add(alert)
    local text = Alerts.Export(Alerts.List())
    Check(text:find("^alert:"), "an exported reminder is one alert: line")
    local count, last = Alerts.Import(text .. "\nnot a reminder\n" .. text)
    Check(count == 0 and #Alerts.List() == 1 and last == alert, "a pasted reminder already there is skipped, as are other lines")
    alert.name = "Old Breath"
    count, last = Alerts.Import(text .. "\n" .. text)
    Check(count == 1 and #Alerts.List() == 2, "a new one is added beside the ones there, once however often the paste repeats it")
    Check(last.name == "Breath" and last.boss == "Onyxia" and last.type == "Bar" and last.text == "Dodge {skull}"
        and last.lead == 5 and last.spellID == 18435 and last.classes.MAGE, "an imported reminder keeps its settings")
    Check(table.concat(last.ticks, ",") == "2,4" and last.barIcon == false, "and its bar ticks and icon")
    Check(last.id ~= alert.id, "with an id of its own")
    alert.sound = "sm:|cff0091edMove -Naowh|r"
    text = Alerts.Export({ alert })
    Check(not text:gsub("||", ""):find("|", 1, true), "Export doubles every |, so the box shows colour codes as text")
    local _, back = Alerts.Import(text)
    Check(back.sound == alert.sound, "and Import reads a sound named with colour codes back whole")
    local broken = Alerts.New()
    broken.name, broken.text, broken.say = "Sch\195\182n \226\128\148 \240\159\146\128", "cut \195 off \255", "\237\160\128"
    broken.classes = { MAGE = true, ["WAR\195"] = true }
    local line = Alerts.Line(broken)
    Check(line:find("alert:Sch\195\182n \226\128\148 \240\159\146\128;", 1, true) and line:find("text:cut ? off ?;", 1, true)
        and line:find("say:???;", 1, true) and line:find("classes:MAGE,WAR?;", 1, true),
        "Export keeps whole characters and swaps a broken byte for ?")
end

-- Matching a boss
do
    local RT = Fixture(false)
    local Alerts = RT.Alerts
    local onyxia = Named(RT.Raids, "OnyxiasLair").bosses[1]
    local barrow = Named(RT.Raids, "BarrowDeeps").bosses
    Check(onyxia.encounter == 1084, "Onyxia has her encounter ID")
    Check(barrow[3].encounter == 3489 and barrow[4].encounter == 3483, "the Barrow Deeps bosses have their encounter IDs")
    local listed = true
    for _, boss in ipairs(barrow) do listed = listed and #boss.abilities > 0 end
    Check(listed, "every Barrow Deeps boss lists its abilities")
    local function Add(boss, encounterID, key)
        local alert = Alerts.New()
        alert.boss, alert.encounterID, alert.modKey = boss, encounterID, key
        return Alerts.Add(alert)
    end
    Add(onyxia.name, 1084, "10")
    Add(barrow[4].name, 0, "20")
    Add(barrow[3].name, 0, "30")
    local off = Add(barrow[4].name, 0, "40")
    off.enabled = false
    local function Keys(encounterID, name, me)
        local out = {}
        for key in pairs((Alerts.Watches(encounterID, name, me))) do out[#out + 1] = key end
        table.sort(out)
        return table.concat(out, ",")
    end
    Check(Keys(1084, "Onyxia", ME) == "10", "a boss with an encounter ID matches by it")
    Check(Keys(1084, "Someone Else", ME) == "10", "whatever name the fight starts under")
    Check(Keys(9999, barrow[4].name, ME) == "20", "a boss without one matches by name, and only its own")
    Check(Keys(0, nil, ME) == "", "an encounter with no ID or name matches nothing")
    local healer = { name = "tester", role = "healer", range = "ranged", class = "PRIEST" }
    local mage = Add(onyxia.name, 1084, "50")
    mage.classes = { MAGE = true }
    Check(Keys(1084, "Onyxia", healer) == "10", "a reminder for another class does not load")
    local plain = Add(onyxia.name, 1084, " ")
    plain.spellID = 17086
    local spelled = Add(onyxia.name, 1084, "Breath")
    spelled.spellID = 17087
    Check(Keys(1084, "Onyxia", ME) == "10,17086,50,breath", "a blank key listens for the spell ID, a typed one for itself")
end

-- A boss renamed in the raid data
do
    local RT = Fixture(false)
    local Alerts = RT.Alerts
    local saved = Alerts.New()
    saved.boss = "Anara Chillwind"
    table.insert(RT.Data().alerts, saved)
    Alerts.List()
    Check(saved.boss == "Priestess of the Eclipse", "a saved reminder moves to the boss's new name")
    Check(Alerts.Encounter(saved) == 3341, "and fights under its encounter")
    local _, imported = Alerts.Import("alert:Marks;boss:Elder Minderel;times:20;")
    Check(imported.boss == "The Restoration of Ala'ro", "so does one imported under the old name")
end

-- The old addon
do
    Check(Fixture(false).On(), "on by default")
    local RT = Fixture(true)
    Check(not RT.On() and RT.STANDALONE_ON, "with the old addon enabled, it stays off")
end

-- BigWigs and DBM bars and messages
do
    local pending, shown = {}, {}
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    local bigWigs, dbm = {}, {}
    env.BigWigsLoader = { RegisterMessage = function(_, message, fn) bigWigs[message] = fn end }
    env.DBM = { RegisterCallback = function(_, event, fn) dbm[event] = fn end }
    env.issecretvalue = function(v) return v == "secret" end
    env.GetTime = function() return 0 end
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    env.C_Timer = { NewTimer = function(delay, fn)
        local timer = { delay = delay, fn = fn }
        function timer:Cancel() self.cancelled = true end
        pending[#pending + 1] = timer
        return timer
    end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Onyxia's Lair", "raid" end
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "DAMAGER" end
    RT.Display = { Show = function(r, duration) shown[#shown + 1] = { r = r, duration = duration } end,
        Clear = none, Lock = none, IsUnlocked = none }
    local function Live()
        local delays = {}
        for _, timer in ipairs(pending) do
            if not timer.cancelled then delays[#delays + 1] = timer.delay end
        end
        table.sort(delays)
        return table.concat(delays, ",")
    end
    local function Reset()
        for i = #pending, 1, -1 do pending[i] = nil end
        for i = #shown, 1, -1 do shown[i] = nil end
    end
    local function Mod(trigger, key, extra)
        local alert = Alerts.New()
        alert.boss, alert.encounterID, alert.trigger, alert.modKey, alert.lead = "Onyxia", 1084, trigger, key, 3
        for k, v in pairs(extra or {}) do alert[k] = v end
        return Alerts.Add(alert)
    end
    local breath = Mod("bar", "17086", { barLeft = 5, soundAfter = 1.5 })
    Mod("bar", "18431", { casts = "2", barLeft = 2 })
    Mod("message", "", { spellID = 17087 })
    local back = Alerts.Parse(Alerts.Line(breath))
    Check(back.trigger == "bar" and back.modKey == "17086" and back.barLeft == 5 and back.soundAfter == 1.5,
        "a boss mod reminder reads back from its line")
    Check(Alerts.CastMatches("", 5) and Alerts.CastMatches("1, 3", 3) and not Alerts.CastMatches("1,3", 2)
        and Alerts.CastMatches("2-4", 4) and not Alerts.CastMatches("2-4", 5) and Alerts.CastMatches("3+", 7)
        and Alerts.CastMatches("odd", 1) and not Alerts.CastMatches("even", 1), "which ones reads lists, ranges and odd or even")

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    RT.Settings.Set("enabled", false)
    env.NaowhForever.saved.enabled = true
    env.NaowhForever.Apply()
    Check(events.events.ENCOUNTER_START, "a profile that turns Raid Tools on is heard without a reload")
    Check(bigWigs.BigWigs_Timer and bigWigs.BigWigs_StopBar and bigWigs.BigWigs_Message and dbm.DBM_TimerBegin,
        "with BigWigs and DBM loaded, it listens to both")
    local traced = {}
    RT.Listen("Trace", function(kind, a, b, c)
        traced[#traced + 1] = table.concat({ kind, tostring(a), tostring(b), tostring(c) }, " ")
    end)
    local onyxia = { IsEncounterID = function(_, id) return id == 1084 end }
    local other = { IsEncounterID = function() return false end }

    bigWigs.BigWigs_Timer("BigWigs_Timer", onyxia, 17086, 20, 20, "Deep Breath (1)")
    Check(#pending == 0 and #shown == 0, "outside a fight a bar fires nothing")
    events.script(events, "ENCOUNTER_START", 1084, "Onyxia")
    Check(Live() == "15", "a bar from just before the pull is played once the fight starts")
    Reset()
    events.script(events, "ENCOUNTER_START", 1084, "Onyxia")
    Check(Live() == "", "and only once")

    bigWigs.BigWigs_Timer("BigWigs_Timer", onyxia, 17086, 20, 20, "Deep Breath (1)")
    Check(Live() == "15", "a bar reminder comes up when its bar has its seconds left")
    bigWigs.BigWigs_Timer("BigWigs_Timer", onyxia, 17086, 30, 30, "Deep Breath (2)")
    Check(Live() == "25", "a restarted bar replaces the wait")
    bigWigs.BigWigs_StopBar("BigWigs_StopBar", onyxia, "Deep Breath (1)")
    Check(Live() == "25", "stopping the bar before it leaves the new one alone")
    bigWigs.BigWigs_PauseBar("BigWigs_PauseBar", onyxia, "Deep Breath (2)")
    Check(Live() == "", "a paused bar drops its waiting reminder")
    bigWigs.BigWigs_Timer("BigWigs_Timer", onyxia, 17086, 3, 3, "Deep Breath (3)")
    Check(#shown == 1 and shown[1].r.soundAfter == 1.5 and shown[1].duration == 3,
        "a bar shorter than its seconds left shows at once, for Stay Up For, with its sound delay")
    bigWigs.BigWigs_Timer("BigWigs_Timer", onyxia, "secret", "secret", 20, "secret")
    bigWigs.BigWigs_Timer("BigWigs_Timer", other, 17086, 2, 2, "Deep Breath")
    Check(#shown == 1, "a hidden bar and another boss's bar are skipped")
    Check(traced[1] == "bar 17086 20 no fight" and traced[#traced - 1] == "bar hidden nil nil"
        and traced[#traced] == "bar 17086 2 another boss", "and the probe is told why each was")
    bigWigs.BigWigs_Timer("BigWigs_Timer", onyxia, 17086, 20, 20, "Deep Breath (4)")
    bigWigs.BigWigs_StopBars("BigWigs_StopBars", onyxia)
    Check(Live() == "", "BigWigs stopping its bars drops every waiting reminder")

    Reset()
    dbm.DBM_TimerBegin("DBM_TimerBegin", "Timer18431cd", "Bellowing Roar", 30, nil, "cd", 18431)
    Check(Live() == "", "Which Ones skips the first DBM bar")
    dbm.DBM_TimerBegin("DBM_TimerBegin", "Timer18431cast", "Bellowing Roar", 2, nil, "cast", 18431)
    Check(Live() == "" and #shown == 0, "another DBM timer of the same spell keeps its own count")
    dbm.DBM_TimerBegin("DBM_TimerBegin", "Timer18431cd", "Bellowing Roar", 30, nil, "cd", 18431)
    Check(Live() == "28", "and the second fires at its seconds left")
    dbm.DBM_TimerStop("DBM_TimerStop", "Timer18431cd")
    Check(Live() == "", "a DBM bar stopped early drops its waiting reminder")

    Reset()
    bigWigs.BigWigs_Message("BigWigs_Message", onyxia, 17087, "Wing Buffet")
    bigWigs.BigWigs_Message("BigWigs_Message", other, 17087, "Wing Buffet")
    dbm.DBM_Announce("DBM_Announce", "Wing Buffet", nil, "spell", 17087)
    Check(#shown == 2, "a message from either boss mod fires its reminder at once, by the spell ID; not another boss's")
    events.script(events, "ENCOUNTER_END", 1084, "Onyxia")
    bigWigs.BigWigs_Message("BigWigs_Message", onyxia, 17087, "Wing Buffet")
    Check(#shown == 2, "after the fight, nothing fires")
end

-- The game's timeline and backup times, each cast shown once
do
    local pending, shown, now = {}, {}, 0
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    local bigWigs, state = {}, 0
    env.BigWigsLoader = { RegisterMessage = function(_, message, fn) bigWigs[message] = fn end }
    env.issecretvalue = function(v) return v == "secret" end
    env.issecrettable = function() return false end
    env.GetTime = function() return now end
    env.C_Timer = { NewTimer = function(delay, fn)
        local timer = { delay = delay, fn = fn }
        function timer:Cancel() self.cancelled = true end
        pending[#pending + 1] = timer
        return timer
    end, After = function(_, fn) fn() end }
    env.C_EncounterTimeline = { GetEventState = function() return state end }
    env.GetInstanceInfo = function() return "Onyxia's Lair", "raid" end
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "DAMAGER" end
    RT.Display = { Show = function(r, duration) shown[#shown + 1] = { r = r, duration = duration } end,
        Clear = none, Lock = none, IsUnlocked = none }
    local function Live()
        local delays = {}
        for _, timer in ipairs(pending) do
            if not timer.cancelled then delays[#delays + 1] = timer.delay end
        end
        table.sort(delays)
        return table.concat(delays, ",")
    end
    local function Run(at)
        now = at
        for _, timer in ipairs(pending) do
            if not timer.cancelled and not timer.ran and timer.at + timer.delay <= at then
                timer.ran = true
                timer.fn()
            end
        end
    end
    local function Stamp()
        for _, timer in ipairs(pending) do timer.at = timer.at or now end
    end
    local function Reset()
        for i = #pending, 1, -1 do pending[i] = nil end
        for i = #shown, 1, -1 do shown[i] = nil end
    end
    local alert = Alerts.New()
    alert.boss, alert.encounterID, alert.trigger, alert.modKey, alert.lead = "Onyxia", 1084, "bar", "17086", 3
    alert.barLeft, alert.backups = 5, { 22 }
    Alerts.Add(alert)
    Check(table.concat(Alerts.Parse(Alerts.Line(alert)).backups, ",") == "22", "a bar reminder's backup times read back")
    RT.TimelineDurations[1084] = { [17086] = { 20 } }

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    local function Fire(...) events.script(events, ...) end
    Fire("ENCOUNTER_START", 1084, "Onyxia")
    Stamp()
    Check(events.events.ENCOUNTER_TIMELINE_EVENT_ADDED and Live() == "19",
        "a fight with bar reminders listens to the timeline, and a backup time comes up Stay Up For before it")
    Fire("ENCOUNTER_TIMELINE_EVENT_ADDED", { id = 7, source = 1, spellID = 17086, duration = 20 })
    Fire("ENCOUNTER_TIMELINE_EVENT_ADDED", { id = 8, source = 0, spellID = "secret", duration = 40 })
    Check(Live() == "19", "the timeline's scripted events and ones of no known duration are skipped")
    Fire("ENCOUNTER_TIMELINE_EVENT_ADDED", { id = 9, source = 0, spellID = "secret", duration = 20.1 })
    Check(Live() == "15.1,19", "a hidden timeline event is matched to its ability by its duration")
    state = 3
    Fire("ENCOUNTER_TIMELINE_EVENT_STATE_CHANGED", 9)
    Check(Live() == "19", "and a cancelled one drops its waiting reminder")

    state = 0
    Fire("ENCOUNTER_TIMELINE_EVENT_ADDED", { id = 10, source = 0, spellID = 17086, duration = 20 })
    bigWigs.BigWigs_Timer("BigWigs_Timer", nil, 17086, 20, 20, "Deep Breath (1)")
    Stamp()
    Check(Live() == "15,19", "the timeline and a boss mod bar for the same cast wait once")
    Run(15)
    Check(#shown == 1, "and show once")
    Run(19)
    Check(#shown == 1, "and its backup time is not needed")
    Fire("ENCOUNTER_END", 1084, "Onyxia")
    Check(not events.events.ENCOUNTER_TIMELINE_EVENT_ADDED, "the timeline is left with the fight")

    Reset()
    now = 100
    Fire("ENCOUNTER_START", 1084, "Onyxia")
    Stamp()
    Run(119)
    Check(#shown == 1 and shown[1].duration == 3, "with no boss mod or timeline, the backup time shows it")
    Fire("ENCOUNTER_END", 1084, "Onyxia")

    Reset()
    now, alert.barLeft = 200, nil
    Fire("ENCOUNTER_START", 1084, "Onyxia")
    bigWigs.BigWigs_Timer("BigWigs_Timer", nil, 17086, 20, 20, "Deep Breath (1)")
    Stamp()
    Run(219)
    Check(#shown == 1, "a bar reminder up from the bar's start still covers its backup time at the cast")
    Fire("ENCOUNTER_END", 1084, "Onyxia")

    Reset()
    now = 300
    Fire("ENCOUNTER_START", 1084, "Onyxia")
    alert.barLeft = 5
    bigWigs.BigWigs_Timer("BigWigs_Timer", nil, 17086, 20, 20, "Deep Breath (1)")
    bigWigs.BigWigs_StopBar("BigWigs_StopBar", nil, "Deep Breath (1)")
    Stamp()
    Run(319)
    Check(#shown == 1, "a stopped bar leaves its cast to the backup time")
    Fire("ENCOUNTER_END", 1084, "Onyxia")
end

-- Custom reminders on the pull, with phases from BigWigs' stages
do
    local stageFn
    local pending, shown = {}, {}
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    env.BigWigsLoader = { RegisterMessage = function(_, message, fn)
        if message == "BigWigs_SetStage" then stageFn = fn end
    end }
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    env.C_Timer = { NewTimer = function(delay, fn)
        local timer = { delay = delay, fn = fn }
        function timer:Cancel() self.cancelled = true end
        pending[#pending + 1] = timer
        return timer
    end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Onyxia's Lair", "raid" end
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "DAMAGER" end
    RT.Display = { Show = function(r) shown[#shown + 1] = r end, Clear = none, Lock = none, IsUnlocked = none }
    local function Add(phases, time)
        local alert = Alerts.New()
        alert.boss, alert.encounterID, alert.phases, alert.times, alert.lead = "Onyxia", 1084, phases, { time }, 5
        alert.custom, alert.trigger = true, "pull"
        return Alerts.Add(alert)
    end
    Add({ 1 }, 30)
    Add({ 2 }, 10)
    Add({ 2, 3 }, 20)
    local function Live()
        local delays = {}
        for _, timer in ipairs(pending) do
            if not timer.cancelled then delays[#delays + 1] = timer.delay end
        end
        table.sort(delays)
        return table.concat(delays, ",")
    end
    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    RT.Settings.Set("enabled", true)
    local events = frames[#frames]
    Check(stageFn, "with BigWigs loaded, it listens for stage changes")
    local onyxia = { IsEncounterID = function(_, id) return id == 1084 end }
    local other = { IsEncounterID = function() return false end }
    stageFn("BigWigs_SetStage", onyxia, 2)
    Check(#pending == 0, "a stage change outside a fight schedules nothing")
    events.script(events, "ENCOUNTER_START", 1084, "Onyxia")
    Check(Live() == "25", "the pull schedules phase 1 only")
    stageFn("BigWigs_SetStage", onyxia, 1)
    Check(Live() == "25", "the stage the fight is already in changes nothing")
    stageFn("BigWigs_SetStage", other, 2)
    Check(Live() == "25", "another boss's stage changes nothing")
    stageFn("BigWigs_SetStage", onyxia, 2)
    Check(Live() == "5,15,25", "stage 2 schedules phase 2 from its start, and phase 1 keeps running")
    stageFn("BigWigs_SetStage", onyxia, 1.5)
    Check(Live() == "25", "leaving it cancels phase 2's timers")
    stageFn("BigWigs_SetStage", onyxia, 3)
    Check(Live() == "15,25", "stage 3 schedules phase 3's")
    events.script(events, "ENCOUNTER_END", 1084, "Onyxia")
    stageFn("BigWigs_SetStage", onyxia, 2)
    Check(table.concat(Alerts.Phases("2, 2, 1, x"), ",") == "1,2", "a phase typed twice counts once")
end

-- Custom reminders on boss casts and emotes
do
    local pending, shown, units = {}, {}, {}
    local now = 100
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    env.issecretvalue = function(v) return v == "secret" end
    env.GetTime = function() return now end
    env.strsplit = function(sep, text)
        local out = {}
        for part in (text .. sep):gmatch("(.-)" .. sep) do out[#out + 1] = part end
        return unpack(out)
    end
    env.UnitGUID = function(u) return units[u] end
    env.UnitClassification = function() return "elite" end
    env.C_Timer = { NewTimer = function(delay, fn)
        local timer = { delay = delay, fn = fn }
        function timer:Cancel() self.cancelled = true end
        pending[#pending + 1] = timer
        return timer
    end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Onyxia's Lair", "raid" end
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "DAMAGER" end
    RT.Display = { Show = function(r) shown[#shown + 1] = r end, Clear = none, Lock = none, IsUnlocked = none }

    local alert = Alerts.New()
    alert.boss, alert.encounterID, alert.trigger, alert.castID, alert.casts = "Onyxia", 1084, "cast", 18435, "2+"
    alert.text, alert.times, alert.lead, alert.emote, alert.custom = "Dodge", { 3 }, 4, "deep breath", true
    local copy = Alerts.Parse(Alerts.Line(alert))
    Check(copy.custom and copy.trigger == "cast" and copy.castID == 18435 and copy.casts == "2+"
        and copy.emote == "deep breath" and copy.times[1] == 3, "a custom cast reminder keeps its trigger through Export")
    Check(Alerts.Parse("alert:Old;enc:1084;").trigger == "pull", "an older line with no spell is a custom pull reminder")

    Alerts.Add(alert)
    local emote = Alerts.New()
    emote.boss, emote.encounterID, emote.trigger, emote.emote, emote.custom = "Onyxia", 1084, "emote", "Deep Breath", true
    Alerts.Add(emote)
    local pulled = Alerts.New()
    pulled.boss, pulled.encounterID, pulled.times, pulled.trigger, pulled.custom = "Onyxia", 1084, { 30 }, "pull", true
    Alerts.Add(pulled)
    Check(#Alerts.For(1084, "Onyxia", ME) == 1, "cast and emote reminders are not timed from the pull")

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    local function Fire(...) events.script(events, ...) end
    Check(not events.events.UNIT_SPELLCAST_START, "boss casts are not listened to outside a fight")
    Fire("ENCOUNTER_START", 1084, "Onyxia")
    Check(events.events.UNIT_SPELLCAST_START and events.events.CHAT_MSG_RAID_BOSS_EMOTE,
        "a fight with cast and emote reminders listens for them")
    local function Delays()
        local out = {}
        for _, timer in ipairs(pending) do
            if not timer.cancelled then out[#out + 1] = timer.delay end
        end
        table.sort(out)
        return table.concat(out, ",")
    end
    Check(Delays() == "22", "only the pull reminder is timed at the pull")
    Fire("UNIT_SPELLCAST_START", "boss1", "cast-1", 18435)
    Fire("UNIT_SPELLCAST_SUCCEEDED", "boss1", "cast-1", 18435)
    Check(Delays() == "22", "the first cast, counted once, is not one picked")
    Fire("UNIT_SPELLCAST_START", "raid4", "cast-2", 18435)
    Fire("UNIT_SPELLCAST_START", "boss1", "secret", "secret")
    Check(Delays() == "22", "a player's cast and a hidden one count for nothing")
    Fire("UNIT_SPELLCAST_START", "boss1", "cast-3", 18435)
    Check(Delays() == "3,22", "the second cast fires it, its trigger time after the cast")
    units.target = "Creature-0-1-2-3-10184-0000"
    units.nameplate3 = units.target
    units.nameplate5 = "Creature-0-1-2-3-12129-0000"
    units.raid4 = "Player-1-0000"
    Fire("UNIT_SPELLCAST_START", "target", "cast-4", 18435)
    Check(Delays() == "3,3,22", "with no boss1, the boss's cast on your target fires it")
    Fire("UNIT_SPELLCAST_START", "nameplate3", "cast-4", 18435)
    Fire("UNIT_SPELLCAST_SUCCEEDED", "target", "cast-4", 18435)
    Fire("UNIT_SPELLCAST_SUCCEEDED", "nameplate3", "cast-4", 18435)
    Check(Delays() == "3,3,22", "the same cast on its target and its nameplate counts once")
    Fire("UNIT_SPELLCAST_START", "nameplate3", "cast-5", 18435)
    Check(Delays() == "3,3,3,22", "the boss's cast on its nameplate alone fires it")
    Fire("UNIT_SPELLCAST_START", "nameplate5", "cast-6", 18435)
    Fire("UNIT_SPELLCAST_START", "raid4", "cast-7", 18435)
    Check(Delays() == "3,3,3,22", "an add's cast and a player's count for nothing")
    Fire("UNIT_SPELLCAST_START", "target", "cast-8", "secret")
    Fire("UNIT_SPELLCAST_SUCCEEDED", "nameplate3", "secret", "secret")
    Check(Delays() == "3,3,3,22", "a hidden spell does nothing")
    now = 110
    Fire("UNIT_SPELLCAST_START", "target", "secret", 18435)
    Fire("UNIT_SPELLCAST_START", "nameplate3", "secret", 18435)
    Check(Delays() == "3,3,3,3,22", "with its cast GUID hidden, one start on two units counts once")
    now = 112
    Fire("UNIT_SPELLCAST_SUCCEEDED", "target", "secret", 18435)
    Fire("UNIT_SPELLCAST_SUCCEEDED", "nameplate3", "secret", 18435)
    Check(Delays() == "3,3,3,3,22", "and its finish on either counts for nothing")
    now = 120
    Fire("UNIT_SPELLCAST_START", "target", "secret", 18435)
    Check(Delays() == "3,3,3,3,3,22", "while its next start counts")
    Fire("CHAT_MSG_RAID_BOSS_EMOTE", "Onyxia takes in a DEEP BREATH...", "Onyxia")
    Check(#shown == 1 and shown[1].text == "New reminder", "an emote with the words fires at once")
    Fire("ENCOUNTER_END", 1084, "Onyxia")
    Check(Delays() == "" and not events.events.UNIT_SPELLCAST_START, "the fight's end cancels them and stops listening")
end

-- Any emote
do
    local pending = {}
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    env.issecretvalue = function(v) return v == "secret" end
    env.C_Timer = { NewTimer = function(delay, fn)
        local timer = { delay = delay, fn = fn }
        function timer:Cancel() self.cancelled = true end
        pending[#pending + 1] = timer
        return timer
    end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Hyjal Summit", "raid" end
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "DAMAGER" end
    RT.Display = { Show = none, Clear = none, Lock = none, IsUnlocked = none }

    local long = Alerts.Parse("alert:Long;enc:3349;custom:1;when:long;castlen:10;")
    Check(long.trigger == "bar" and long.castLen == nil, "a long cast reminder, now removed, becomes a bar reminder")
    local yell = Alerts.New()
    yell.boss, yell.encounterID, yell.trigger, yell.casts, yell.times = "The Wild King", 3349, "emote", "2", { 4 }
    yell.custom = true
    Alerts.Add(yell)

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    local function Fire(...) events.script(events, ...) end
    local function Waiting(delay)
        for _, timer in ipairs(pending) do
            if not timer.cancelled and timer.delay == delay then return true end
        end
    end
    Fire("ENCOUNTER_START", 3349, "The Wild King")
    Check(not events.events.UNIT_SPELLCAST_START, "a fight with only emote reminders does not watch casts")
    Fire("CHAT_MSG_MONSTER_YELL", "secret", "secret")
    Check(not Waiting(4), "the first emote is not one picked")
    Fire("CHAT_MSG_MONSTER_YELL", "secret", "secret")
    Check(Waiting(4), "a blank emote text fires on any emote, even a hidden one")
    Fire("ENCOUNTER_END", 3349, "The Wild King")
    Check(not Waiting(4) and not events.events.CHAT_MSG_MONSTER_YELL, "the fight's end cancels them and stops listening")
end

-- Forever has one spec per class, so a Druid or Shaman is ranged by the talent tree with the most points.
do
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    env.UnitClass = function() return "Druid", "DRUID" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "DAMAGER" end
    Talents(env, frames, { 11, 30, 10 })
    Check(RT.Engine.Me().range == "melee", "a feral druid is melee")
    Talents(env, frames, { 31, 0, 20 })
    Check(RT.Engine.Me().range == "ranged", "a balance druid is ranged")
    Talents(env, frames, { 0, 11, 40 })
    Check(RT.Engine.Me().range == "ranged", "a resto druid is ranged without the healer role")
    env.InCombatLockdown = function() return true end
    Talents(env, frames, { 31, 0, 20 })
    Check(RT.Engine.Me().range == "melee", "talents are not read in combat")
    env.InCombatLockdown = function() return false end
    Check(RT.Engine.Me().range == "ranged", "but are once it ends")
    Talents(env, frames, {})
    Check(RT.Engine.Me().range == "melee", "and one with no talent points is melee")
end

-- Only While Tanking the Boss: checked as the reminder comes up, against a boss of the fight the player holds,
-- found on their target, focus, mouseover, a nameplate or what the group targets (Forever has no boss1).
do
    local shown, plates, units = {}, {}, {}
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    env.issecretvalue = function(v) return v == "secret" end
    env.C_Timer = { NewTimer = function(_, fn) return { fn = fn, Cancel = none } end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Hyjal Summit", "raid" end
    env.UnitClass = function() return "Warrior", "WARRIOR" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "TANK" end
    env.strsplit = function(sep, text)
        local out = {}
        for part in (text .. sep):gmatch("(.-)" .. sep) do out[#out + 1] = part end
        return unpack(out)
    end
    env.UnitExists = function(u) return units[u] ~= nil end
    env.UnitGUID = function(u) return units[u] and units[u].guid end
    env.UnitClassification = function(u) return units[u] and units[u].class or "normal" end
    env.UnitDetailedThreatSituation = function(_, u) return units[u] and units[u].tanking end
    env.UnitIsUnit = function(a, b)
        local unit = a:match("^(.+)target$")
        return b == "player" and unit ~= nil and units[unit] ~= nil and units[unit].onMe == true
    end
    env.C_NamePlate = { GetNamePlates = function() return plates end }
    env.IsInRaid = function() return true end
    env.GetNumGroupMembers = function() return 2 end
    env.GetNumSubgroupMembers = function() return 0 end
    RT.Display = { Show = function(r) shown[#shown + 1] = r end, Clear = none, Lock = none, IsUnlocked = none }

    local KING = "Creature-0-1-2-3-250079-0000"
    local tank = Alerts.New()
    tank.name, tank.boss, tank.encounterID, tank.trigger, tank.custom = "Taunt", "The Wild King", 3349, "emote", true
    tank.onBoss = true
    local back = Alerts.Parse(Alerts.Line(tank))
    Check(back.onBoss == true and Alerts.Parse("alert:Old;enc:3349;").onBoss == false,
        "Only While Tanking the Boss survives Export and Import, and older lines load without it")
    Alerts.Add(tank)
    local everyone = Alerts.New()
    everyone.boss, everyone.encounterID, everyone.trigger, everyone.custom = "The Wild King", 3349, "emote", true
    Alerts.Add(everyone)

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    local function Fire(...) events.script(events, ...) end
    local function Emote()
        for i = #shown, 1, -1 do shown[i] = nil end
        Fire("CHAT_MSG_RAID_BOSS_EMOTE", "The Wild King roars!", "The Wild King")
        local names = {}
        for _, r in ipairs(shown) do names[#names + 1] = r.text end
        table.sort(names)
        return table.concat(names, ",")
    end
    Fire("ENCOUNTER_START", 3349, "The Wild King")
    Check(Emote() == "New reminder", "with no boss in sight it stays down; the others still come up")
    units.target = { guid = KING, class = "elite", tanking = true }
    Check(Emote() == "New reminder,Taunt", "tanking the boss on your target brings it up")
    units.target.tanking = false
    Check(Emote() == "New reminder", "the other tank's turn on the boss keeps it down")
    units.target = nil
    units.nameplate3 = { guid = KING, class = "elite", tanking = true }
    plates[1] = { namePlateUnitToken = "nameplate3" }
    Check(Emote() == "New reminder,Taunt", "a boss found on its nameplate counts")
    units.nameplate3, plates[1] = nil, nil
    units.target = { guid = "Creature-0-1-2-3-12345-0000", class = "elite", tanking = true }
    Check(Emote() == "New reminder", "holding an add of the fight does not")
    units.target = nil
    units.raid2target = { guid = "secret", class = "worldboss", tanking = "secret", onMe = true }
    Check(Emote() == "New reminder,Taunt",
        "a hidden boss counts by its world boss skull, and hidden threat by the boss targeting you")
    units.raid2target.onMe = false
    Check(Emote() == "New reminder", "and not while it targets someone else")
    units.raid2target = { guid = KING, class = "elite", onMe = true }
    Check(Emote() == "New reminder", "off its threat table, the boss turning to you does not count")
end

-- Only While Off-Tanking the Boss: a tank whose boss is in sight and on someone else, the one to taunt on a swap.
do
    local shown, units = {}, {}
    local role = "TANK"
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    env.issecretvalue = function(v) return v == "secret" end
    env.C_Timer = { NewTimer = function(_, fn) return { fn = fn, Cancel = none } end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Hyjal Summit", "raid" end
    env.UnitClass = function() return "Warrior", "WARRIOR" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return role end
    local dead = false
    env.UnitIsDeadOrGhost = function() return dead end
    env.strsplit = function(sep, text)
        local out = {}
        for part in (text .. sep):gmatch("(.-)" .. sep) do out[#out + 1] = part end
        return unpack(out)
    end
    env.UnitExists = function(u) return units[u] ~= nil end
    env.UnitGUID = function(u) return units[u] and units[u].guid end
    env.UnitClassification = function(u) return units[u] and units[u].class or "normal" end
    env.UnitDetailedThreatSituation = function(_, u) return units[u] and units[u].tanking end
    env.UnitIsUnit = function(a, b)
        local unit = a:match("^(.+)target$")
        if not (b == "player" and unit and units[unit]) then return false end
        return units[unit].onMe
    end
    env.C_NamePlate = { GetNamePlates = function() return {} end }
    env.IsInRaid = function() return true end
    env.GetNumGroupMembers = function() return 2 end
    env.GetNumSubgroupMembers = function() return 0 end
    RT.Display = { Show = function(r) shown[#shown + 1] = r end, Clear = none, Lock = none, IsUnlocked = none }

    local KING = "Creature-0-1-2-3-250079-0000"
    local swap = Alerts.New()
    swap.name, swap.boss, swap.encounterID, swap.trigger, swap.custom = "Taunt", "The Wild King", 3349, "emote", true
    swap.offBoss = true
    local back = Alerts.Parse(Alerts.Line(swap))
    Check(back.offBoss == true and not back.onBoss and Alerts.Parse("alert:Old;enc:3349;").offBoss == false,
        "Only While Off-Tanking the Boss survives Export and Import, and older lines load without it")
    Check(Alerts.Parse("alert:Both;enc:3349;onboss:1;offboss:1;").offBoss == false,
        "a line with both kept as tanking the boss")
    Alerts.Add(swap)

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    local function Emote()
        for i = #shown, 1, -1 do shown[i] = nil end
        events.script(events, "CHAT_MSG_RAID_BOSS_EMOTE", "The Wild King roars!", "The Wild King")
        return #shown
    end
    events.script(events, "ENCOUNTER_START", 3349, "The Wild King")
    Check(Emote() == 0, "with no boss in sight it stays down")
    units.target = { guid = KING, class = "elite", tanking = false }
    Check(Emote() == 1, "a tank with the boss on someone else gets it")
    units.target.tanking = true
    Check(Emote() == 0, "not the tank holding the boss")
    units.target.tanking = false
    role = "DAMAGER"
    Check(Emote() == 0, "nor anyone without the tank role")
    role = "TANK"
    dead = true
    Check(Emote() == 0, "nor a dead tank")
    dead = false
    units.target = { guid = "Creature-0-1-2-3-12345-0000", class = "elite", tanking = false }
    Check(Emote() == 0, "an add of the fight is not the boss")
    units.target = nil
    units.raid2target = { guid = "secret", class = "worldboss", tanking = "secret", onMe = false }
    Check(Emote() == 1, "with threat hidden, the boss targeting someone else counts")
    units.raid2target.onMe = true
    Check(Emote() == 0, "and not while it targets you")
    units.raid2target.onMe = "secret"
    Check(Emote() == 0, "and with its target hidden too, it can't be told so it stays down")
end

-- A fight with two bosses (Sylvestris on Stormwraith): either one counts as the boss, and a skip says why.
do
    local shown, units, skipped = {}, {}, {}
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua" })
    local Alerts = RT.Alerts
    env.issecretvalue = function() return false end
    env.C_Timer = { NewTimer = function(_, fn) return { fn = fn, Cancel = none } end, After = function(_, fn) fn() end }
    env.GetInstanceInfo = function() return "Hyjal Summit", "raid" end
    env.UnitClass = function() return "Warrior", "WARRIOR" end
    env.UnitName = function() return "Tester" end
    env.UnitGroupRolesAssigned = function() return "TANK" end
    env.UnitIsDeadOrGhost = function() return false end
    env.strsplit = function(sep, text)
        local out = {}
        for part in (text .. sep):gmatch("(.-)" .. sep) do out[#out + 1] = part end
        return unpack(out)
    end
    env.UnitExists = function(u) return units[u] ~= nil end
    env.UnitGUID = function(u) return units[u] and units[u].guid end
    env.UnitClassification = function() return "elite" end
    env.UnitDetailedThreatSituation = function(_, u) return units[u] and units[u].tanking end
    env.UnitIsUnit = function() return false end
    env.C_NamePlate = { GetNamePlates = function() return {} end }
    env.IsInRaid = function() return true end
    env.GetNumGroupMembers = function() return 2 end
    env.GetNumSubgroupMembers = function() return 0 end
    RT.Display = { Show = function(r) shown[#shown + 1] = r.text end, Clear = none, Lock = none, IsUnlocked = none }
    RT.Listen("Trace", function(kind, _, why) if kind == "skipped" then skipped[#skipped + 1] = why end end)

    local MOUNT = "Creature-0-1-2-3-250071-0000"
    local hit = Alerts.New()
    hit.name, hit.boss, hit.encounterID, hit.trigger, hit.custom = "Hit", "Sylvestris Dusksong", 3340, "emote", true
    hit.onBoss = true
    Alerts.Add(hit)
    local taunt = Alerts.New()
    taunt.name, taunt.boss, taunt.encounterID, taunt.trigger, taunt.custom = "Taunt", "Sylvestris Dusksong", 3340, "emote", true
    taunt.offBoss = true
    Alerts.Add(taunt)

    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local events = frames[#frames]
    local function Emote()
        for i = #shown, 1, -1 do shown[i] = nil end
        for i = #skipped, 1, -1 do skipped[i] = nil end
        events.script(events, "CHAT_MSG_RAID_BOSS_EMOTE", "Sylvestris shouts!", "Sylvestris Dusksong")
        return table.concat(shown, ",")
    end
    events.script(events, "ENCOUNTER_START", 3340, "Sylvestris Dusksong")
    Check(Emote() == "" and skipped[1] == "no boss in sight" and skipped[2] == "no boss in sight",
        "with no boss in sight both stay down, and the probe says so")
    units.target = { guid = MOUNT, tanking = true }
    Check(Emote() == "Hit", "tanking the mount is tanking the boss")
    units.target.tanking = false
    Check(Emote() == "Taunt" and skipped[1] == "not tanking", "the mount on the other tank is the cue to taunt")
end

-- Older reminders, and Naowh's presets
do
    local RT = Fixture(false)
    local Alerts = RT.Alerts
    local pull = Alerts.Parse("alert:Old;enc:1084;spell:17086;lead:6;sticky:2;ph:1;times:30;glow:Tester;taunt:1;dsound:applied;")
    Check(not pull.custom and pull.trigger == "bar" and pull.barLeft == 6 and pull.glow == nil and pull.taunt == nil
        and pull.auraSound == nil and pull.sticky == nil,
        "an older pull line for an ability becomes a bar reminder coming up as early as it did")
    local cast = Alerts.Parse("alert:Cast;enc:1084;spell:18435;when:cast;castid:18435;casts:2+;")
    Check(cast.trigger == "message" and cast.modKey == "18435" and cast.casts == "2+",
        "an ability's boss cast one fires on the spell's message")
    Check(Alerts.Parse("alert:Yell;spell:17086;when:emote;emote:breath;").trigger == "bar", "and the rest on its bar")
    Check(Alerts.Parse("alert:Yell;when:emote;emote:breath;").trigger == "emote"
        and Alerts.Parse("alert:Yell;custom:0;when:emote;").trigger == "bar",
        "one with no spell is a custom reminder and keeps its trigger, unless its line says otherwise")
    Check(not Alerts.Line(pull):find("glow:") and not Alerts.Line(pull):find("pre:"), "lines leave the removed fields out")

    local data = RT.Data()
    local naowh, seeded, mine, own = Alerts.New(), Alerts.New(), Alerts.New(), Alerts.New()
    naowh.preset, seeded.preset, mine.preset = "Naowh#3337-roots", "Robin-Realm#4", "Tester-Realm#9"
    data.alerts = { naowh, seeded, mine, own }
    data.presets = { ["Robin-Realm#4"] = "alert:x;" }
    local fresh = Fixture(false, nil, { raidTools = data })
    local list = fresh.Alerts.List()
    Check(#list == 2 and list[1] == mine and list[2] == own and data.presets == nil and mine.preset == nil,
        "every reminder a preset put in leaves, the player's own stay")
end

-- Reminders shared in a profile
do
    local robinRT, robinEnv = Fixture(false)
    local robin = robinRT.Alerts
    local function Make(name, text)
        local alert = robin.New()
        alert.name, alert.boss, alert.text = name, "Onyxia", text
        return robin.Add(alert)
    end
    local breath, fear = Make("Breath", "Dodge"), Make("Fear", "Tremor")
    Make("Whelps", "AoE")
    local roar = Make("Roar", "Fear ward")
    local lines = robin.PackLines()
    Check(#lines == 4 and lines[1]:find(";pack:%x+%-1;$"), "each shared reminder carries its key")

    local playerRT, playerEnv = Fixture(false)
    local player = playerRT.Alerts
    local mine = player.New()
    mine.name = "My own"
    player.Add(mine)
    local db = player.List()
    player.MergePack(lines)
    Check(#db == 5 and db[1].name == "My own" and db[2].name == "Breath" and db[2].pack,
        "a profile's reminders are added next to the player's own")
    player.MergePack(lines)
    Check(#db == 5, "importing it again adds nothing")
    db[3].text = "My fear note"
    table.remove(db, 5)

    breath.text, fear.text, roar.text = "Dodge left", "Tremor now", "Ward up"
    Make("Tail", "Move")
    for i, alert in ipairs(robin.List()) do
        if alert.name == "Whelps" then table.remove(robin.List(), i) end
    end
    local breathRow, fearRow = db[2], db[3]
    player.MergePack(robin.PackLines())
    Check(db[2].text == "Dodge left" and db[2] == breathRow,
        "an unchanged one follows the newer copy, in the same table the editor may be holding")
    Check(db[3].text == "My fear note", "one the player edited keeps their edit")
    local names = {}
    for _, alert in ipairs(db) do names[#names + 1] = alert.name end
    Check(table.concat(names, ",") == "My own,Breath,Fear,Tail",
        "one the profile dropped goes, a deleted one stays gone, a new one is added")

    local data = playerRT.Data()
    Check(data.packUpdates[db[3].pack] and not data.packUpdates[db[2].pack],
        "an edited one with a newer version waits for the player")
    Check(player.Restorable(db[3]) and not player.Restorable(db[2]), "an edited one can go back to the shared one")
    local asked
    playerEnv.NaowhForever.Confirm = function(text, yes) asked = text; yes() end
    playerRT.Settings.Set("enabled", false)
    player.AskUpdates()
    Check(asked == nil, "with Raid Tools off, nobody is asked")
    playerRT.Settings.Set("enabled", true)
    player.AskUpdates()
    Check(asked and asked:find("^A boss reminder you changed has") and db[3].text == "Tremor now"
        and db[3] == fearRow and next(data.packUpdates) == nil, "asked, the player can take the newer version")
    asked = nil
    player.AskUpdates()
    Check(asked == nil, "and is asked once")
    Check(#player.Deleted() == 1, "the deleted one can come back")
    local back = player.RestoreDeleted()
    Check(back.name == "Roar" and back.text == "Ward up" and back.pack and #player.Deleted() == 0,
        "restored, it is the latest shared version")

    local kept = #db
    local pasted = table.concat(robin.PackLines(), "\n")
    Check(player.Import(pasted) == 0 and #db == kept, "pasting lines already there adds nothing")
    Check(player.Import((pasted:gsub("text:", "text:Changed ", 1))) == 1 and #db == kept + 1 and not db[#db].pack,
        "a changed one becomes the player's own copy")

    local robinsOwn = #robin.List()
    robin.MergePack(robin.PackLines())
    Check(#robin.List() == robinsOwn, "importing your own profile adds nothing")

    local other = Fixture(false).Alerts
    other.MergePack(robin.PackLines())
    local fromRobin = #other.List()
    local partial = player.PackLines()
    for i = #partial, 1, -1 do
        if not partial[i]:find("^alert:Breath;") or i > 2 then table.remove(partial, i) end
    end
    Check(#partial == 1 and not partial[1]:find(partial.from, 1, true), "passing on one of Robin's, with his key")
    other.MergePack(partial)
    Check(#other.List() == fromRobin, "a profile passing on only some of Robin's reminders removes none of his")

    local laptopRT, laptopEnv = Fixture(false)
    laptopEnv.BNGetInfo = robinEnv.BNGetInfo
    local laptop = laptopRT.Alerts
    laptop.MergePack(robin.PackLines())
    Check(#laptop.List() == robinsOwn and not laptop.Restorable(laptop.List()[1]),
        "on another PC, your own profile brings your reminders back as yours")
    laptop.MergePack(robin.PackLines())
    Check(#laptop.List() == robinsOwn, "and only once")
    local extra = laptop.New()
    extra.name = "Laptop"
    laptop.Add(extra)
    local keys, same = {}, true
    for _, line in ipairs(robin.PackLines()) do keys[line:match("pack:(.-);$")] = true end
    local fromLaptop = laptop.PackLines()
    for i = 1, #fromLaptop - 1 do same = same and keys[fromLaptop[i]:match("pack:(.-);$")] end
    Check(same and not keys[fromLaptop[#fromLaptop]:match("pack:(.-);$")] and fromLaptop.from == robin.PackLines().from,
        "exported from there, they keep their keys and a new one gets its own")
    other.MergePack(fromLaptop)
    Check(#other.List() == fromRobin + 1, "so a player gets the new one and no second copy of the rest")
    table.remove(laptop.List(), 1)
    other.MergePack(laptop.PackLines())
    Check(#other.List() == fromRobin, "and one dropped there leaves the player's list")

    breathRow.text, breath.text = "My dodge", "Dodge right"
    player.MergePack(robin.PackLines())
    Check(data.packUpdates[breathRow.pack], "an edited one waits on a newer version")
    for i, alert in ipairs(robin.List()) do
        if alert == breath then table.remove(robin.List(), i) end
    end
    player.MergePack(robin.PackLines())
    Check(db[2] == breathRow and breathRow.text == "My dodge" and not breathRow.pack and next(data.packUpdates) == nil
        and #player.Deleted() == 0, "when the profile then drops it, it becomes the player's own with nothing to offer")
end

-- The fight probe
do
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/Engine.lua", "NaowhForever_RaidTools/Probe.lua" })
    local now = 100
    env.GetTime = function() return now end
    env.date = os.date
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    env.GetInstanceInfo = function() return "Onyxia's Lair", "raid", 3, nil, nil, nil, nil, 249 end
    env.GetBuildInfo = function() return "1.16.1", "70800" end
    env.issecretvalue = function(v) return v == "secret" end
    env.issecrettable = function() return false end
    env.UnitExists = function(unit) return unit == "boss1" end
    env.UnitName = function(unit) return unit == "boss1" and "Onyxia" or "Someone" end
    env.UnitGUID = function() return "secret" end
    env.UnitClassification = function(unit) return unit == "target" and "worldboss" or "normal" end
    env.UnitHealth = function() return 6500 end
    env.UnitHealthMax = function() return 10000 end
    env.C_Spell = { GetSpellName = function(id) return id == 18435 and "Flame Breath" or "?" end }
    local boot, events = frames[#frames], nil
    boot.script(boot, "PLAYER_LOGIN")
    local made = #frames
    local function Fire(...) events.script(events, ...) end
    Check(RT.Settings.Get("probe") == false and #frames == made, "the probe is off by default and listens to nothing")
    RT.Settings.Set("probe", true)
    events = frames[made + 1]
    Check(events.events.ENCOUNTER_START and not events.events.CHAT_MSG_MONSTER_YELL,
        "turned on, it waits for a pull")
    Fire("CHAT_MSG_MONSTER_YELL", "too early", "Onyxia")
    Fire("ENCOUNTER_START", 1084, "Onyxia", 9, 40)
    Check(events.events.CHAT_MSG_MONSTER_YELL, "and listens to the fight once it starts")
    now = 112.5
    Fire("CHAT_MSG_MONSTER_YELL", "Learn your place, mortals!", "Onyxia")
    Fire("UNIT_SPELLCAST_SUCCEEDED", "boss1", "guid", 18435)
    Fire("UNIT_SPELLCAST_SUCCEEDED", "raid3", "guid", 740)
    Fire("UNIT_SPELLCAST_START", "boss1", "guid", "secret")
    Fire("UNIT_SPELLCAST_START", "target", "guid", 18435)
    Fire("UNIT_SPELLCAST_START", "nameplate2", "guid", 18435)
    now = 160
    Fire("ENCOUNTER_END", 1084, "Onyxia", 9, 40, 0)
    local lines = {}
    for line in (RT.Probe.Text() .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
    Check(#lines == 7 and lines[1]:find("ENCOUNTER_START id=1084 name=Onyxia difficulty=9 size=40 zone=Onyxia's Lair "
        .. "instance=249 client=1.16.1.70800", 1, true), "a fight starts with its encounter ID, name and zone: " .. lines[1])
    Check(lines[2] == "+0.0 boss boss1 Onyxia 65%" and lines[3] == "+12.5 yell Onyxia Learn your place, mortals! boss1 65%",
        "the bosses at the pull, then each yell timed from it")
    Check(lines[4] == "+12.5 cast boss1 Onyxia 18435 Flame Breath 65%"
        and lines[5] == "+12.5 cast start boss1 Onyxia <secret> <secret> 65%",
        "boss casts with their spell, a hidden one marked, and no one else's")
    Check(lines[6] == "+12.5 cast start target Someone 18435 Flame Breath 65%",
        "and the boss's casts on your target, with no boss1")
    Check(lines[7] == "+60.0 ENCOUNTER_END 1084 Onyxia wipe" and not events.events.CHAT_MSG_MONSTER_YELL,
        "the end, and nothing more is heard")
    RT.Settings.Set("probe", false)
    Check(next(events.events) == nil, "turned off, it listens to nothing")
    RT.Probe.Clear()
    Check(RT.Probe.Text() == "", "and Clear empties the log")
    RT.Fire("Trace", "bar", "17086", 20, "no fight")
    Check(RT.Probe.Text() == "", "off, it logs nothing of the reminders")
    RT.Settings.Set("probe", true)
    RT.Fire("Trace", "bar", "17086", 20, "no fight")
    now = 200
    Fire("ENCOUNTER_START", 1084, "Onyxia", 9, 40)
    RT.Fire("Trace", "engine", true, {}, { ["17086"] = { 1, 2 }, ["18431"] = { 1 } }, {})
    RT.Fire("Trace", "bar", "17086", 20, 1, { 1, 2 })
    RT.Fire("Trace", "bar", "18500", 30, 1)
    RT.Fire("Trace", "waiting", "Deep Breath", 15)
    lines = {}
    for line in (RT.Probe.Text() .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
    Check(lines[1] == "+? bar 17086 20 no fight" and lines[2]:find("bigwigs=false dbm=false", 1, true),
        "on, a bar with no fight is logged, and the pull says which boss mods are loaded")
    Check(lines[4] == "+0.0 reminders raid true pull 0 bars 17086x2,18431x1 messages ",
        "what the reminders loaded for the pull: " .. tostring(lines[4]))
    Check(lines[5] == "+0.0 bar 17086 20 1 reminders 2" and lines[6] == "+0.0 bar 18500 30 1"
        and lines[7] == "+0.0 waiting Deep Breath 15", "each bar with the reminders on its key, and each reminder set waiting")
end

do
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/RaidList.lua" })
    local List, S = RT.RaidList, RT.Settings
    local raid, shown = false, 0
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitGroupRolesAssigned = function() return "NONE" end
    Talents(env, frames, {})
    Check(#List.Entries() > 0 and RT.Data().raidLists["Tester-Realm"] == nil,
        "a preset built before talents are readable is not saved")
    Talents(env, frames, { 0, 31, 20 })
    env.IsInRaid = function() return raid end
    local resting = false
    env.IsResting = function() return resting end
    List.Show = function() shown = shown + 1 end
    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local made = #frames
    Check(S.Get("raidList") == false and #frames == made, "the Raid List is off by default and listens to nothing")
    S.Set("raidList", true)
    local events = frames[made + 1]
    Check(events.events.GROUP_ROSTER_UPDATE, "turned on, it waits to join a raid")
    raid = true
    events.script(events, "GROUP_ROSTER_UPDATE")
    events.script(events, "GROUP_ROSTER_UPDATE")
    Check(shown == 1, "and opens once on joining one")
    local entries = List.Entries()
    Check(entries[3].name == "Major Mana Potion" and entries[8].name == "Fire Power Elixir",
        "a fire mage's preset has mana potions and its school's elixir")
    local count = #entries
    List.Add(13457)
    Check(#List.Entries() == count, "an item already on the list is not added twice")
    List.Add(12345)
    Check(#List.Entries() == count + 1 and RT.Data().raidLists["Tester-Realm"].lists[1].entries == List.Entries(),
        "a new one is, saved for this character")
    List.ResetToPreset()
    Check(#List.Entries() == count, "and Reset puts the preset back")
    S.Set("raidListOpen", "city")
    Check(events.events.PLAYER_UPDATE_RESTING and not events.events.GROUP_ROSTER_UPDATE,
        "in a city or town, it waits to start resting instead of for a raid")
    resting = true
    events.script(events, "PLAYER_UPDATE_RESTING")
    events.script(events, "PLAYER_ENTERING_WORLD")
    Check(shown == 2, "and opens once on arriving")
    resting = false
    events.script(events, "PLAYER_UPDATE_RESTING")
    resting = true
    events.script(events, "PLAYER_UPDATE_RESTING")
    Check(shown == 3, "and again on the next arrival")
    env.NaowhForever.L = function(text) return text end
    for id = 90001, 90101 do List.Add(id, 1) end
    Check(#List.Entries() == 100, "the scrollable list stops at its sharing limit")
    List.Add(90001, 5)
    Check(#List.Entries() == 100 and List.Entries()[count + 1].need == 5, "existing lines still update at the limit")
    S.Set("raidListOpen", "time")
    Check(S.Get("raidListOpen") == "raid" and events.events.GROUP_ROSTER_UPDATE and shown == 3,
        "a saved day-and-time choice goes back to joining a raid")
    S.Set("raidList", false)
    Check(next(events.events) == nil, "turned off, it listens to nothing")
end

-- A cheap low-level quote must not crowd out the current character's usable preset.
do
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/RaidList.lua", "NaowhForever_RaidTools/RaidReady.lua" })
    local list = RT.RaidList
    local level = 60
    env.UnitClass = function() return "Paladin", "PALADIN" end
    env.UnitGroupRolesAssigned = function() return "NONE" end
    env.UnitLevel = function() return level end
    env.GetInventoryItemID = function() return 77 end
    Talents(env, frames, { 0, 0, 51 })
    local required = { [2454] = 1, [2457] = 1, [3239] = 1, [12643] = 35, [20452] = 45,
        [13931] = 35, [13452] = 46, [9206] = 38, [13510] = 50, [13511] = 50, [18262] = 50 }
    env.C_Item = {
        GetItemInfo = function(id) return "Test", nil, nil, 1, required[id] end,
        GetItemCount = function() return 0 end,
        GetItemInfoInstant = function() return 77, nil, nil, nil, nil, 2, 5 end,
    }
    env.NaowhForever.AuctionPrice = function(id) return required[id] end
    local lines = {}
    for _, entry in ipairs(list.Entries()) do
        local key = list.Group(entry)
        if key then lines[key] = entry end
    end
    local function Pick(entry, override)
        local choices = override and { [entry] = override }
        return RT.Ready.Plan({ entry }, nil, choices).lines[1].id
    end
    Check(Pick(lines.food) == 20452 and Pick(lines.flask) == 13510, "melee food and flask respect the current role")
    Check(Pick(lines.agility) == 13452 and Pick(lines.strength) == 9206, "stronger usable elixirs take priority")
    Check(Pick(lines.stones) == 12643, "the main hand limits stone choices")
    Check(Pick(lines.strength, "cheapest") == 2454 and Pick(lines.strength, 2454) == 2454, "manual overrides win")
    Check(Pick({ name = lines.strength.name, items = { 2454, 9206 } }) == 2454, "custom choices stay intact")
    level = 10
    Check(Pick(lines.strength) == 2454 and not Pick(lines.flask), "ineligible items are not recommended")
    level = 60
    Talents(env, frames, { 51, 0, 0 })
    Check(Pick(lines.food) == 13931 and Pick(lines.flask) == 13511, "changing talents updates shared categories")
    list.SetShopping("tree", 3)
    Check(list.Profile().detected == 1 and Pick(lines.food) == 20452, "tree overrides leave detection untouched")
    list.SetShopping("role", "tank")
    required[21023] = 55
    local prices = { [20452] = 20, [9206] = 15, [2454] = 1, [13453] = 70 }
    env.NaowhForever.AuctionPrice = function(id) return prices[id] end
    Check(Pick(lines.food) == 20452, "balanced picks the priced alternative")
    list.SetShopping("mode", 1)
    local meal = RT.Ready.Plan({ lines.food }).lines[1]
    Check(meal.id == 21023 and meal.alternative.id == 20452 and not meal.alternative.saving, "unknown price has no invented savings")
    prices[21023] = 80
    lines.food.need = 3
    meal = RT.Ready.Plan({ lines.food }).lines[1]
    Check(meal.cost == 240 and meal.alternative.saving == 180, "savings use the full needed quantity")
    required[13453] = 46
    Check(Pick(lines.strength) == 13453, "performance ranks the strongest tier")
    list.SetShopping("mode", 2)
    Check(Pick(lines.strength) == 9206, "balanced limits the tier drop")
    list.SetShopping("mode", 3)
    Check(Pick(lines.strength) == 2454, "budget selects the cheapest usable tier")
    list.SetShopping("tree", nil)
    Check(list.Profile().role == "healer" and not list.Profile().override, "return to detected role")
    Check(RT.Ready.Plan({ lines.strength }).lines[1].warning, "old role preset items are flagged after changing specs")
    local duplicates = RT.Ready.Plan({ { item = 13510 }, { item = 13511 }, { item = 13511 } })
    Check(duplicates.lines[2].warning and duplicates.lines[3].warning, "overlapping flasks and duplicate purchases flagged")
end

-- How many of each, the mail count and the shared list
do
    local RT, env, frames = Fixture(false, { "NaowhForever_RaidTools/RaidList.lua" })
    local List, S = RT.RaidList, RT.Settings
    env.UnitClass = function() return "Mage", "MAGE" end
    env.UnitGroupRolesAssigned = function() return "NONE" end
    Talents(env, frames, { 0, 31, 20 })
    local bags, bank = { [12345] = 2 }, { [12345] = 3 }
    env.C_Item = { GetItemCount = function(id, withBank) return (bags[id] or 0) + (withBank and bank[id] or 0) end }
    local inbox = { { [1] = { 12345, 4 }, [3] = { 13446, 5 } }, {} }
    env.ATTACHMENTS_MAX_RECEIVE = 12
    env.GetInboxNumItems = function() return #inbox end
    env.GetInboxItem = function(index, attachment)
        local item = inbox[index][attachment]
        if item then return "Item", item[1], 1, item[2] end
    end
    local vault = {}
    env.LibStub = function(name)
        if name == "LibSerialize" then
            return { Serialize = function(_, v) vault[#vault + 1] = v; return "S" .. #vault end,
                Deserialize = function(_, str)
                    local k = tonumber(str:match("^S(%d+)$"))
                    return k and vault[k] ~= nil, k and vault[k]
                end }
        end
        local same = function(_, v) return v end
        return { CompressDeflate = same, DecompressDeflate = same, EncodeForPrint = same, DecodeForPrint = same }
    end
    env.NaowhForever.Shared = { Decode = dofile("Tools/regression/load_decode.lua")(env, true) }
    local boot = frames[#frames]
    boot.script(boot, "PLAYER_LOGIN")
    local made = #frames
    S.Set("raidListOpen", "command")
    S.Set("raidList", true)
    Check(#frames == made and S.Get("raidListStored") == false, "opened only by command, with bank and mail apart off, it listens to nothing")
    S.Set("raidListStored", true)
    local events = frames[made + 1]
    Check(events and events.events.MAIL_INBOX_UPDATE, "Yellow When in Bank or Mail listens to the mailbox")
    Check(List.Need(List.Entries()[1]) == 1, "a preset line wants one")
    List.Add(12345, 6)
    local count = #List.Entries()
    local entry = List.Entries()[count]
    Check(List.Need(entry) == 6, "an added item keeps how many you want")
    events.script(events, "MAIL_INBOX_UPDATE")
    local carried, banked, mailed = List.Count(entry, List.Mail())
    Check(carried == 2 and banked == 3 and mailed == 4, "bags, bank and mail are counted apart")
    List.Add(12345, 8)
    Check(#List.Entries() == count and List.Need(entry) == 8, "adding it again changes how many, not the list")
    List.SetNeed(List.Entries()[1], 3)
    Check(List.Need(List.Entries()[1]) == 3, "and a line's count can be changed")
    local first, second, last = List.Entries()[1], List.Entries()[2], List.Entries()[count]
    List.Move(1, count)
    Check(List.Entries()[count] == first and List.Entries()[1] == second and #List.Entries() == count,
        "a line dragged down takes the place of the one it lands on")
    List.Move(count, 1)
    Check(List.Entries()[1] == first and List.Entries()[2] == second and List.Entries()[count] == last,
        "and dragged back up it is where it was")
    List.Move(1, count + 1)
    Check(List.Entries()[1] == first and #List.Entries() == count, "a move past the end does nothing")
    Check(List.ReadNeed("5") == 5 and not List.ReadNeed("0") and not List.ReadNeed("2.5") and not List.ReadNeed("x")
        and not List.ReadNeed("10000"), "a count is a whole number from 1 to 9999")
    local text = List.Encode()
    Check(text:find("^!NFRL1!"), "the shared list is marked as one")
    Check(List.Entries()[1].mail == nil and List.Entries()[1].need == 3, "the mail count stays out of the lines")
    local entries, name = List.Decode(text)
    Check(name == "Raid Night" and #entries == count and entries[1].name == List.Entries()[1].name and entries[1].need == 3
        and entries[count].item == 12345 and entries[count].need == 8, "and reads back line for line")
    Check(List.Decode("hello") == nil and List.Decode("!NFRL1!S999") == nil, "anything else is not a list")
    vault[#vault + 1] = { v = 1, entries = { { item = -1 }, { items = { 1, 2 } }, { item = 5, need = 0, name = "a|cff" },
        "line", { items = { 7, "x", 7 }, name = "Pots" } } }
    entries, name = List.Decode("!NFRL1!S" .. #vault)
    Check(name == "Shared List" and #entries == 2 and entries[1].item == 5 and entries[1].need == nil and entries[1].name == "acff"
        and entries[2].items[1] == 7 and #entries[2].items == 1, "a damaged line is dropped, a bad count or name cleaned")
    local saved = RT.Data().raidLists["Tester-Realm"]
    Check(List.Store("raid night", entries) and #saved.lists == 1 and List.Entries() == entries and saved.mail[13446] == 5,
        "an import with a list's name replaces its lines and keeps the mail count")
    Check(List.ReadName("  Full |cffConsume  ") == "Full cffConsume" and List.ReadName("   ") == nil
        and #List.ReadName(("x"):rep(40)) == List.LIST_NAME_MAX, "a list name is cleaned, trimmed and kept short")
    Check(List.New("Pug Raid") and #saved.lists == 2 and saved.current == 2 and #List.Entries() == count - 1,
        "a new list is picked and starts from the preset")
    List.Add(13457, 2)
    List.Pick(1)
    Check(List.Entries() == entries and List.Find("PUG RAID") == 2 and List.Find("Other") == nil,
        "each list keeps its own lines, found by name in any case")
    List.Rename(1, "Full Consume")
    Check(saved.lists[1].name == "Full Consume" and select(2, List.Lists()) == 1, "the picked list can be renamed")
    local long = {}
    for i = 1, 40 do long[i] = { item = i, need = 2 } end
    vault[#vault + 1] = { v = 1, name = "Long", entries = long }
    entries = List.Decode("!NFRL1!S" .. #vault)
    Check(#entries == 40 and entries[40].item == 40, "a long list is read whole")
    vault[#vault + 1] = { v = 1, name = "Tank Night", entries = { { item = 9 } } }
    entries, name = List.Decode("!NFRL1!S" .. #vault)
    Check(name == "Tank Night" and List.Store(name, entries) and #saved.lists == 3 and saved.current == 3
        and List.Entries()[1].item == 9, "an import with a new name is added as its own list")
    List.Delete(3)
    Check(#saved.lists == 2 and saved.current == 2 and saved.lists[2].name == "Pug Raid", "the picked list can be deleted")
    List.New("Spare")
    List.Pick(3)
    List.Delete(2)
    Check(#saved.lists == 2 and saved.current == 2 and saved.lists[2].name == "Spare",
        "deleting a list above the picked one keeps the same list picked")
    List.Delete(2)
    for i = 2, 10 do List.New("List " .. i) end
    Check(#saved.lists == 10 and not List.New("Eleven") and #saved.lists == 10, "ten lists at most")
    for _ = 1, 9 do List.Delete(#saved.lists) end
    List.Delete(1)
    Check(#saved.lists == 1 and saved.current == 1 and saved.lists[1].name == "Full Consume", "the last list is never deleted")
    RT.Data().raidLists["Old-Realm"] = { entries = { { item = 12345 } } }
    env.NaowhForever.CharKey = function() return "Old-Realm" end
    Check(List.Entries()[1].item == 12345 and RT.Data().raidLists["Old-Realm"].lists[1].name == "Raid Night"
        and RT.Data().raidLists["Old-Realm"].entries == nil, "a list saved before named lists moves into a first one")
    S.Set("raidListStored", false)
    Check(next(events.events) == nil, "turned off, the mailbox is not read")
end

print(("test-raid-tools: %d checks passed"):format(checks))
