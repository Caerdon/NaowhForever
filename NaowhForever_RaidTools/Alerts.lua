-- Alerts.lua: boss reminders: stored per boss (by encounter ID, or by boss name until the raid data has its encounter), turned into reminders for the players they load for, matched to BigWigs and DBM bars and messages (custom ones also to the pull, boss casts and emotes), and read or written as text.
local ns = _G.NaowhForever

local RT = ns.RaidTools

local TYPES = { text = "Text", bar = "Bar", icon = "Icon", circle = "Circle" }
local MOD_TRIGGERS = { bar = true, message = true }
local TRIGGERS = { bar = true, message = true, pull = true, cast = true, emote = true }
local NEW_NAME = "New reminder"
local COPY_SUFFIX = " copy"
local TEXT_UPDATES = "%d boss reminders you changed have a newer version in the profile you imported. Your changes "
    .. "were kept: use the new versions instead?"
local TEXT_UPDATE = "A boss reminder you changed has a newer version in the profile you imported. Your change was "
    .. "kept: use the new version instead?"
local TEXT_USE_NEW, TEXT_KEEP_MINE = "Use New Versions", "Keep Mine"
local HASH_PRIME, HASH_MOD, HASH = 31, 4294967296, "%08x"
-- The log-fitted Hyjal and Barrow presets test builds seeded.
local OLD_PRESETS = "^Naowh#"
-- Fields of the removed per-phase times, long casts, debuff sounds, glows, taunts, list icons, presets, TTS At and
-- Stay Up After.
local RETIRED = { "phase", "ownTimes", "phaseTimes", "castLen", "auraSound", "glow", "glowColour", "taunt", "listIcon", "preset",
    "ttsTimer", "sticky" }

local encounterOf, renamed = {}, {}
local upgraded = false
for _, raid in ipairs(RT.Raids) do
    for _, boss in ipairs(raid.bosses) do
        if boss.encounter > 0 then encounterOf[boss.name] = boss.encounter end
        if boss.was then renamed[boss.was] = boss.name end
    end
end

local Alerts = {}
RT.Alerts = Alerts

local function Trim(s)
    return (s:match("^%s*(.-)%s*$"))
end

-- An edit box shows nothing at all when its text holds one broken UTF-8 character, so Export All came up empty.
local function WholeCharacters(run)
    local out, i = {}, 1
    while i <= #run do
        local b = run:byte(i)
        local n = b >= 245 and 1 or b >= 240 and 4 or b >= 224 and 3 or b >= 194 and 2 or 1
        local char = run:sub(i, i + n - 1)
        local second = char:byte(2) or 0
        if n > 1 and #char == n and not char:find("[\192-\255]", 2)
            and (b ~= 224 or second >= 160) and (b ~= 237 or second < 160)
            and (b ~= 240 or second >= 144) and (b ~= 244 or second < 144) then
            out[#out + 1] = char
            i = i + n
        else
            out[#out + 1] = "?"
            i = i + 1
        end
    end
    return table.concat(out)
end

local function Clean(value)
    return Trim((tostring(value):gsub("[\128-\255]+", WholeCharacters):gsub("[;\r\n]", " ")))
end

local function Set(text)
    local set = {}
    for word in (text or ""):gmatch("[^,%s]+") do set[word] = true end
    return set
end

local function SetText(set)
    local words = {}
    for word in pairs(set) do words[#words + 1] = Clean(word) end
    table.sort(words)
    return table.concat(words, ",")
end

local function Colour(text)
    local parts = {}
    for n in (text or ""):gmatch("%S+") do parts[#parts + 1] = tonumber(n) end
    if #parts < 3 then return nil end
    return { r = parts[1], g = parts[2], b = parts[3] }
end

function Alerts.Times(text)
    local times = {}
    for n in (text or ""):gmatch("[^,%s]+") do
        local m, s = n:match("^(%d+):(%d+%.?%d*)$")
        local time = m and m * 60 + s or tonumber(n)
        if time and time >= 0 then times[#times + 1] = time end
    end
    table.sort(times)
    return times
end

function Alerts.TimesText(times)
    return table.concat(times, ", ")
end

function Alerts.Phases(text)
    local phases, seen = {}, {}
    for _, n in ipairs(Alerts.Times(text)) do
        if n >= 1 and n == math.floor(n) and not seen[n] then
            seen[n] = true
            phases[#phases + 1] = n
        end
    end
    if #phases == 0 then phases[1] = 1 end
    return phases
end

function Alerts.New()
    return {
        name = NEW_NAME, group = "", enabled = true, encounterID = 0, boss = "",
        type = "Text", text = "", lead = 8, hideTimer = false, hideSwipe = false, ticks = {},
        barIcon = true,
        tts = true, say = "", countdown = 0, sound = "",
        roles = {}, classes = {}, specs = {}, names = "", onBoss = false, offBoss = false,
        trigger = "bar", casts = "", modKey = "", soundAfter = 0,
        custom = false, phases = { 1 }, times = {}, castID = 0, emote = "", backups = {},
    }
end

-- A reminder saved before the custom flag is custom when it has no spell. Only custom reminders keep the pull,
-- cast and emote triggers; an ability's goes to the boss mod: a boss cast one on the spell's message,
-- the rest on its bar, a pull one as early before the ability as it used to.
function Alerts.Upgrade(alert)
    if alert.custom == nil then alert.custom = alert.spellID == nil end
    alert.trigger = alert.trigger or "pull"
    if not (MOD_TRIGGERS[alert.trigger] or alert.custom and TRIGGERS[alert.trigger]) then
        if alert.trigger == "cast" then
            if (alert.modKey or "") == "" and (alert.castID or 0) > 0 then alert.modKey = tostring(alert.castID) end
            alert.trigger = "message"
        else
            if alert.trigger == "pull" and not alert.barLeft then alert.barLeft = alert.lead end
            alert.trigger = "bar"
        end
    end
    for _, key in ipairs(RETIRED) do alert[key] = nil end
    alert.boss = renamed[alert.boss] or alert.boss
    for key, value in pairs(Alerts.New()) do
        if alert[key] == nil then alert[key] = value end
    end
end

local function ColourText(c)
    return c and ("%s %s %s"):format(c.r, c.g, c.b) or ""
end

function Alerts.Line(alert)
    local parts = {
        "alert:" .. Clean(alert.name),
        "enc:" .. alert.encounterID,
        "boss:" .. Clean(alert.boss or ""),
        "on:" .. (alert.enabled and 1 or 0),
        "group:" .. Clean(alert.group),
        "type:" .. alert.type,
        "text:" .. Clean(alert.text),
        "spell:" .. (alert.spellID or ""),
        "lead:" .. alert.lead,
        "colour:" .. ColourText(alert.colour),
        "ink:" .. ColourText(alert.ink),
        "notimer:" .. (alert.hideTimer and 1 or 0),
        "noswipe:" .. (alert.hideSwipe and 1 or 0),
        "ticks:" .. table.concat(alert.ticks, ","),
        "baricon:" .. (alert.barIcon and 1 or 0),
        "tts:" .. (alert.tts and 1 or 0),
        "say:" .. Clean(alert.say),
        "count:" .. alert.countdown,
        "sound:" .. Clean(alert.sound),
        "roles:" .. SetText(alert.roles),
        "classes:" .. SetText(alert.classes),
        "specs:" .. SetText(alert.specs),
        "names:" .. Clean(alert.names),
        "onboss:" .. (alert.onBoss and 1 or 0),
        "offboss:" .. (alert.offBoss and 1 or 0),
        "when:" .. alert.trigger,
        "casts:" .. Clean(alert.casts),
        "modkey:" .. Clean(alert.modKey),
        "barleft:" .. (alert.barLeft or ""),
        "after:" .. alert.soundAfter,
        "custom:" .. (alert.custom and 1 or 0),
        "ph:" .. table.concat(alert.phases, ","),
        "times:" .. table.concat(alert.times, ","),
        "castid:" .. alert.castID,
        "emote:" .. Clean(alert.emote),
        "backup:" .. table.concat(alert.backups, ","),
    }
    return table.concat(parts, ";") .. ";"
end

-- Lines from before the boss mod triggers go through Upgrade like a saved reminder.
function Alerts.Parse(line)
    if not line:find("^%s*alert:") then return nil end
    local fields = {}
    for part in line:gmatch("[^;]+") do
        local key, value = part:match("^%s*(%a+)%s*:%s*(.-)%s*$")
        if key then fields[key] = value end
    end
    local alert = Alerts.New()
    alert.name = fields.alert ~= "" and fields.alert or NEW_NAME
    alert.group = fields.group or ""
    alert.enabled = fields.on ~= "0"
    alert.encounterID = tonumber(fields.enc) or 0
    alert.boss = renamed[fields.boss] or fields.boss or ""
    alert.type = TYPES[(fields.type or ""):lower()] or "Text"
    alert.text = fields.text or ""
    alert.spellID = tonumber(fields.spell)
    alert.lead = tonumber(fields.lead) or alert.lead
    alert.colour = Colour(fields.colour)
    alert.ink = Colour(fields.ink)
    alert.hideTimer = fields.notimer == "1"
    alert.hideSwipe = fields.noswipe == "1"
    alert.ticks = Alerts.Times(fields.ticks)
    alert.barIcon = fields.baricon ~= "0"
    alert.sound = fields.sound or ""
    alert.specs = Set(fields.specs)
    alert.tts = fields.tts ~= "0"
    alert.say = fields.say or ""
    alert.countdown = tonumber(fields.count) or 0
    alert.roles = Set(fields.roles)
    alert.classes = Set(fields.classes)
    alert.names = fields.names or ""
    alert.onBoss = fields.onboss == "1"
    alert.offBoss = fields.offboss == "1" and not alert.onBoss
    alert.trigger = fields.when
    alert.castID = tonumber(fields.castid) or 0
    alert.casts = fields.casts or ""
    alert.modKey = fields.modkey or ""
    alert.barLeft = tonumber(fields.barleft)
    alert.soundAfter = tonumber(fields.after) or 0
    if fields.custom then alert.custom = fields.custom == "1" else alert.custom = nil end
    alert.phases = Alerts.Phases(fields.ph)
    alert.times = Alerts.Times(fields.times)
    alert.emote = fields.emote or ""
    alert.backups = Alerts.Times(fields.backup)
    alert.pack = fields.pack ~= "" and fields.pack or nil
    Alerts.Upgrade(alert)
    return alert
end

function Alerts.Loads(alert, me)
    if next(alert.roles) then
        local role = me.role == "damager" and "dps" or me.role
        if not (alert.roles[role or ""] or alert.roles[me.range or ""]) then return false end
    end
    if next(alert.classes) and not alert.classes[me.class or ""] then return false end
    if alert.names:find("%S") then
        local found = false
        for name in alert.names:gmatch("[^,%s]+") do
            if name:lower() == me.name then found = true end
        end
        if not found then return false end
    end
    return true
end

function Alerts.Encounter(alert)
    if alert.encounterID ~= 0 then return alert.encounterID end
    return encounterOf[alert.boss or ""] or 0
end

function Alerts.IsFor(alert, boss)
    if alert.boss ~= nil and alert.boss ~= "" then return alert.boss == boss.name end
    return boss.encounter > 0 and alert.encounterID == boss.encounter
end

function Alerts.Reminder(alert, time, phase)
    local text = alert.text ~= "" and alert.text or nil
    if not (text or alert.spellID) then text = alert.name end
    return {
        time = time,
        phase = phase or alert.phases[1],
        text = text,
        spellID = alert.spellID,
        dur = alert.lead,
        hideTimer = alert.hideTimer,
        hideSwipe = alert.hideSwipe,
        ticks = alert.type == "Bar" and #alert.ticks > 0 and alert.ticks or nil,
        tts = alert.tts and (alert.say ~= "" and alert.say or true) or false,
        soundAfter = alert.soundAfter,
        countdown = alert.countdown,
        sound = alert.sound ~= "" and alert.sound or nil,
        colour = alert.colour,
        ink = alert.ink,
        display = alert.type,
        barIcon = alert.barIcon,
        onBoss = alert.onBoss or nil,
        offBoss = alert.offBoss or nil,
    }
end

-- Naowh's presets are gone: the copies they put in a player's reminders (keyed in raidTools.presets) go too, once.
local function DropPresets(db)
    local seeded = type(db.presets) == "table" and db.presets or {}
    db.presets = nil
    for i = #db.alerts, 1, -1 do
        local key = db.alerts[i].preset
        if key and (seeded[key] or key:find(OLD_PRESETS)) then table.remove(db.alerts, i) end
    end
end

function Alerts.List()
    local db = RT.Data()
    if not upgraded then
        upgraded = true
        DropPresets(db)
        for _, alert in ipairs(db.alerts) do Alerts.Upgrade(alert) end
    end
    if db.packLines then
        local batches = db.packLines
        db.packLines = nil
        for _, lines in ipairs(batches) do Alerts.MergePack(lines) end
    end
    return db.alerts
end

function Alerts.Add(alert)
    local db = RT.Data()
    alert.id = db.nextID
    db.nextID = db.nextID + 1
    table.insert(db.alerts, alert)
    return alert
end

function Alerts.Duplicate(alert)
    local copy = Alerts.Parse(Alerts.Line(alert))
    copy.name = alert.name .. COPY_SUFFIX
    return Alerts.Add(copy)
end

function Alerts.Remove(alert)
    local list = Alerts.List()
    for i = 1, #list do
        if list[i] == alert then
            table.remove(list, i)
            return
        end
    end
end

-- The boss mod key a reminder listens for: the one typed in, else its spell ID.
function Alerts.ModKey(alert)
    local key = Trim(alert.modKey)
    if key ~= "" then return key:lower() end
    return alert.spellID and tostring(alert.spellID) or nil
end

local function Fights(alert, encounterID, name, me)
    local match = encounterID ~= 0 and Alerts.Encounter(alert) == encounterID or alert.boss == name
    return alert.enabled and match and Alerts.Loads(alert, me)
end

local function Into(by, key, alert)
    by[key] = by[key] or {}
    table.insert(by[key], alert)
end

-- A fight's pull reminders for this player, one per phase and time.
function Alerts.For(encounterID, name, me)
    local reminders = {}
    local list = Alerts.List()
    for i = 1, #list do
        local alert = list[i]
        if alert.trigger == "pull" and Fights(alert, encounterID, name, me) then
            for _, phase in ipairs(alert.phases) do
                for _, time in ipairs(alert.times) do reminders[#reminders + 1] = Alerts.Reminder(alert, time, phase) end
            end
        end
    end
    return reminders
end

-- A fight's other reminders for this player: by boss mod key those on its bars and on its messages, by spell
-- ID those on boss casts, and those on emotes.
function Alerts.Watches(encounterID, name, me)
    local bars, messages, casts, emotes = {}, {}, {}, {}
    local list = Alerts.List()
    for i = 1, #list do
        local alert = list[i]
        if alert.trigger ~= "pull" and Fights(alert, encounterID, name, me) then
            local key = Alerts.ModKey(alert)
            if alert.trigger == "bar" and key then
                Into(bars, key, alert)
            elseif alert.trigger == "message" and key then
                Into(messages, key, alert)
            elseif alert.trigger == "cast" and alert.castID > 0 then
                Into(casts, alert.castID, alert)
            elseif alert.trigger == "emote" then
                emotes[#emotes + 1] = alert
            end
        end
    end
    return bars, messages, casts, emotes
end

function Alerts.CastMatches(rule, n)
    rule = Trim(rule or ""):lower()
    if rule == "" then return true end
    if rule == "odd" then return n % 2 == 1 end
    if rule == "even" then return n % 2 == 0 end
    for item in rule:gmatch("[^,%s]+") do
        local from = tonumber(item:match("^(%d+)%+$"))
        local low, high = item:match("^(%d+)%-(%d+)$")
        if from and n >= from then return true end
        if low and n >= tonumber(low) and n <= tonumber(high) then return true end
        if tonumber(item) == n then return true end
    end
    return false
end

-- Export and Import go through an edit box, which reads | as a code: a sound named with colour codes was shown
-- coloured and copied without them. Doubled, | shows and copies as itself.
function Alerts.Export(list)
    local lines = {}
    for i = 1, #list do lines[i] = Alerts.Line(list[i]) end
    return (table.concat(lines, "\n"):gsub("|", "||"))
end

function Alerts.Import(text)
    local have = {}
    for _, alert in ipairs(Alerts.List()) do have[Alerts.Line(alert)] = alert end
    local count, last = 0, nil
    for line in (text:gsub("||", "|") .. "\n"):gmatch("(.-)\r?\n") do
        local alert = Alerts.Parse(line)
        if alert then
            local key = Alerts.Line(alert)
            last = have[key]
            if not last then
                alert.pack = nil
                last = Alerts.Add(alert)
                have[key] = last
                count = count + 1
            end
        end
    end
    return count, last
end

-- Reminders shared in a profile carry a key, so importing a newer copy of the profile updates them in place. The
-- lines name the account that made them: only that account's own reminders leave when its newer copy drops them.
-- The name is a hash of the BattleTag, so it stays the same on another PC and after a wipe of the saved settings.
local function PackID()
    local db = RT.Data()
    local _, tag = BNGetInfo()
    if type(tag) == "string" and tag ~= "" and not (issecretvalue and issecretvalue(tag)) then
        local hash = 0
        for i = 1, #tag do hash = (hash * HASH_PRIME + tag:byte(i)) % HASH_MOD end
        db.packID = HASH:format(hash)
    elseif not db.packID then
        db.packID = ("%x%x"):format(time(), math.random(0, 0xFFFFFF))
    end
    return db.packID
end

function Alerts.PackLines()
    local own = PackID()
    local lines = { from = own }
    for _, alert in ipairs(Alerts.List()) do
        lines[#lines + 1] = Alerts.Line(alert) .. "pack:" .. (alert.pack or own .. "-" .. alert.id) .. ";"
    end
    return lines[1] and lines or nil
end

local function Source(key)
    return key:match("^(.*)%-%d+$") or key
end

-- In place, so the editor holding this reminder keeps editing the one in the list.
local function Replace(alert, shared)
    local id, pack = alert.id, alert.pack
    wipe(alert)
    for k, v in pairs(shared) do alert[k] = v end
    alert.id, alert.pack = id, pack
end

local function Unchanged(alert, seen)
    local line = seen[alert.pack]
    return line ~= nil and Alerts.Line(alert) == Alerts.Line(Alerts.Parse(line))
end

-- New ones are added and ones the player hasn't changed follow the profile, as does one it dropped; ones the player
-- changed or deleted stay that way (a changed one it dropped becomes theirs), and a changed one with a newer version
-- waits in packUpdates for the player.
-- packSeen keeps each one's latest version, for Restore.
-- The player's own ones come back only when missing, as their own under the same key, so the next export updates them.
function Alerts.MergePack(lines)
    local db, own = RT.Data(), PackID()
    local seen, incoming, byKey, sources, have, restore = db.packSeen, {}, {}, {}, {}, {}
    if type(lines.from) == "string" and lines.from ~= own then sources[lines.from] = true end
    for _, alert in ipairs(db.alerts) do have[alert.pack or own .. "-" .. alert.id] = true end
    for _, line in ipairs(lines) do
        local alert = type(line) == "string" and Alerts.Parse(line)
        if alert and alert.pack and alert.pack ~= own and Source(alert.pack) == own then
            if not have[alert.pack] then
                restore[#restore + 1] = alert
                have[alert.pack] = true
            end
        elseif alert and alert.pack and not byKey[alert.pack] and Source(alert.pack) ~= own then
            incoming[#incoming + 1] = alert
            byKey[alert.pack] = alert
        end
    end
    for _, alert in ipairs(restore) do
        db.nextID = math.max(db.nextID, tonumber(alert.pack:match("%d+$")) + 1)
        Alerts.Add(alert)
    end
    local mine = {}
    for i = #db.alerts, 1, -1 do
        local alert = db.alerts[i]
        local key = alert.pack
        if key then mine[key] = true end
        if key and not byKey[key] and sources[Source(key)] then
            if Unchanged(alert, seen) then
                table.remove(db.alerts, i)
            else
                alert.pack = nil
                db.packUpdates[key] = nil
            end
            seen[key] = nil
        end
    end
    for key in pairs(seen) do
        if not mine[key] and not byKey[key] and sources[Source(key)] then seen[key] = nil end
    end
    local at = {}
    for i, alert in ipairs(db.alerts) do
        if alert.pack then at[alert.pack] = i end
    end
    for _, alert in ipairs(incoming) do
        local i, line = at[alert.pack], Alerts.Line(alert)
        if i and Unchanged(db.alerts[i], seen) then
            Replace(db.alerts[i], alert)
        elseif i and seen[alert.pack] and seen[alert.pack] ~= line and Alerts.Line(db.alerts[i]) ~= line then
            db.packUpdates[alert.pack] = true
        elseif not i and not seen[alert.pack] then
            Alerts.Add(alert)
        end
        seen[alert.pack] = line
    end
end

function Alerts.Restorable(alert)
    return alert.pack ~= nil and RT.Data().packSeen[alert.pack] ~= nil and not Unchanged(alert, RT.Data().packSeen)
end

-- Back to the latest shared version, keeping its place in the list.
function Alerts.Restore(alert)
    local db = RT.Data()
    Replace(alert, Alerts.Parse(db.packSeen[alert.pack]))
    db.packUpdates[alert.pack] = nil
    return alert
end

function Alerts.Deleted()
    local db, have, keys = RT.Data(), {}, {}
    for _, alert in ipairs(Alerts.List()) do
        if alert.pack then have[alert.pack] = true end
    end
    for key in pairs(db.packSeen) do
        if not have[key] then keys[#keys + 1] = key end
    end
    table.sort(keys)
    return keys
end

function Alerts.RestoreDeleted()
    local db, last = RT.Data(), nil
    for _, key in ipairs(Alerts.Deleted()) do
        local alert = Alerts.Parse(db.packSeen[key])
        alert.pack = key
        last = Alerts.Add(alert)
    end
    return last
end

function Alerts.UseUpdates()
    local db = RT.Data()
    for _, alert in ipairs(Alerts.List()) do
        if alert.pack and db.packUpdates[alert.pack] then Alerts.Restore(alert) end
    end
    wipe(db.packUpdates)
end

-- Reminders the player changed that a newer shared version would have replaced: they choose which to keep.
function Alerts.AskUpdates()
    if not RT.On() then return end
    local db, have, n = RT.Data(), {}, 0
    for _, alert in ipairs(Alerts.List()) do
        if alert.pack then have[alert.pack] = true end
    end
    for key in pairs(db.packUpdates) do
        if have[key] then n = n + 1 else db.packUpdates[key] = nil end
    end
    if n == 0 then return end
    ns.Confirm(n == 1 and TEXT_UPDATE or TEXT_UPDATES:format(n), Alerts.UseUpdates, function() wipe(db.packUpdates) end,
        TEXT_USE_NEW, TEXT_KEEP_MINE)
end
