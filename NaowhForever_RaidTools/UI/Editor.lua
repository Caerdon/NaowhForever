-- Editor.lua: the reminder editor beside the Raids page's lists: its name, a live preview, and the Basics, Trigger, Display, Sound and Load tabs (ns.RaidTools.Editor).
local ns = _G.NaowhForever

local T = ns.THEME
local UI = ns.UI
local RT = ns.RaidTools
local Alerts, Display, W = RT.Alerts, RT.Display, RT.UI

local WIDTH = W.PAGE_WIDTH - W.PAD * 3 - 260
local COLUMNS = 4
local CELL_WIDTH = (WIDTH - W.GAP * (COLUMNS - 1)) / COLUMNS
local CELL_HEIGHT = W.LABEL_HEIGHT + W.BUTTON_HEIGHT + W.GAP * 2
local HEAD_TOP = W.HEAD_SIZE + W.BODY_SIZE + W.GAP * 4
local PREVIEW_HEIGHT = 90
local TIMES_WIDTH, TIMES_ROWS = 300, 5
local TILE_COLUMNS = 3
local LOAD_COLUMNS = 5
local LOAD_WIDTH = (WIDTH - W.GAP * (LOAD_COLUMNS - 1)) / LOAD_COLUMNS
local TOGGLE_STEP = 24
local TOGGLE_DROP = 4
local CLASS_IDS = 13
local SOUND_WIDTH = 200

local TABS = { "Basics", "Trigger", "Display", "Sound", "Load" }
local TYPES = { "Text", "Bar", "Icon", "Circle" }
local TRIGGERS = { { "bar", "BigWigs or DBM Bar" }, { "message", "BigWigs or DBM Message" }, { "pull", "Pull" },
    { "cast", "Boss Cast" }, { "emote", "Boss Emote or Yell" } }
local MOD_TRIGGERS = { bar = true, message = true }
local ROLES = { { "tank", "Tank" }, { "healer", "Healer" }, { "dps", "DPS" }, { "melee", "Melee" }, { "ranged", "Ranged" } }
local DEFAULT_COLOUR = { r = 1, g = 0.784, b = 0.239 }
local DEFAULT_INK = { r = 0.961, g = 0.965, b = 0.973 }
local NO_SOUND = ""

local TEXT_PREVIEW, TEXT_DELETE, TEXT_ENABLED, TEXT_PLAY = "Preview", "Delete", "Enabled", "Play"
local TEXT_PREVIEW_LABEL = "PREVIEW"
local TEXT_NO_SOUND = "None"
local TEXT_SUB = "%s  -  %s"
local TEXT_BOSS_ID = "Boss %s"
local TEXT_NO_BOSS = "No boss yet"
local TEXT_TRIGGER_HELP = "Fires on a BigWigs or DBM bar or message for its spell ID or key; blank uses the "
    .. "Display tab's spell ID. A bar reminder comes up when its bar has Seconds Left, or as the bar starts with "
    .. "none, and goes if the bar stops. Which ones: blank for all, or 1,3 or 2-4 or 3+ or odd or even."
local TEXT_PULL_TIMES = "TIMES: SECONDS FROM ITS PHASE'S START"
local TEXT_AFTER_TIMES = "TIMES: SECONDS AFTER IT (NONE: AT ONCE)"
local TEXT_OWN_HELP = {
    pull = "Comes up Show This Early before each time. Phase 1 starts at the pull; later phases start when "
        .. "BigWigs moves the boss to that stage, so they need BigWigs.",
    cast = "Comes up its times after a boss casts the spell, and stays for Stay Up For. Which ones: blank for all, "
        .. "or 1,3 or 2-4 or 3+ or odd or even.",
    emote = "Comes up its times after a boss emote or yell with the words. Blank words: any boss emote or yell, "
        .. "even a hidden one, picked by Which Ones.",
}
local TEXT_SOUND = "SOUND"
local TEXT_SOUND_HELP = "A sound plays instead of the spoken words, at the same moment: Play Sound After, "
    .. "counted from when the reminder comes up (0: at once)."
local TEXT_LOAD_HELP = "Leave a row unticked or empty and it does not limit who sees the reminder."
local TEXT_SPECS_HELP = "Tick a class to pick its specs."
local TEXT_ON_BOSS = "Only While Tanking the Boss"
local TEXT_ON_BOSS_HELP = "Comes up only if you're tanking the boss at that moment, so it follows a tank swap."

local E = {}
RT.Editor = E

local pane, title, sub, previewStrip
local tabButtons, tabFrames = {}, {}
local refresh, commits = {}, {}
local loadFrame, specTop, specNote, namesCell
local specChecks = {}
local tab = TABS[1]

local function Changed()
    E.onChange()
end

function E.Flush()
    for _, box in ipairs(commits) do
        box.Commit()
        box:ClearFocus()
    end
end

function E.BossName(alert)
    if alert.boss ~= "" then return alert.boss end
    return alert.encounterID ~= 0 and TEXT_BOSS_ID:format(alert.encounterID) or TEXT_NO_BOSS
end

local function Cell(parent, column, line, span, text)
    local x, y = column * (CELL_WIDTH + W.GAP), -line * CELL_HEIGHT
    local width = CELL_WIDTH * span + W.GAP * (span - 1)
    local label = W.Label(parent, W.SMALL_SIZE, T.muted)
    label:SetPoint("TOPLEFT", x, y)
    label:SetWidth(width)
    label:SetWordWrap(false)
    label:SetText(text)
    return x, y - W.LABEL_HEIGHT, width
end

local function TextCell(parent, column, line, span, text, get, set)
    local x, y, width = Cell(parent, column, line, span, text)
    local box = W.Field(parent, width)
    box:SetPoint("TOPLEFT", x, y)
    function box.Commit()
        if E.alert then set(E.alert, strtrim(box:GetText())) end
    end
    box:SetScript("OnEditFocusLost", function()
        box.Commit()
        Changed()
    end)
    commits[#commits + 1] = box
    refresh[#refresh + 1] = function(alert)
        if not box:HasFocus() then box:SetText(tostring(get(alert) or "")) end
    end
    return box
end

local function NumberCell(parent, column, line, text, key, fallback)
    return TextCell(parent, column, line, 1, text,
        function(alert) return alert[key] end,
        function(alert, value) alert[key] = tonumber(value) or fallback end)
end

local function CheckAt(parent, x, y, width, text, get, set)
    local toggle = UI.BuildToggleControl(parent, nil,
        function() return E.alert ~= nil and get(E.alert) end,
        function(value)
            E.Flush()
            set(E.alert, value)
            Changed()
        end)
    toggle:SetPoint("TOPLEFT", x, y)
    toggle.label = W.Label(parent, W.BODY_SIZE, T.fg)
    toggle.label:SetPoint("LEFT", toggle, "RIGHT", W.GAP + 2, 0)
    toggle.label:SetWidth(width - toggle:GetWidth() - W.GAP * 2)
    toggle.label:SetWordWrap(false)
    toggle.label:SetText(text)
    return toggle
end

local function ToggleCell(parent, column, line, span, text, get, set)
    local toggle = CheckAt(parent, column * (CELL_WIDTH + W.GAP), -line * CELL_HEIGHT - W.LABEL_HEIGHT - TOGGLE_DROP,
        CELL_WIDTH * span, text, get, set)
    refresh[#refresh + 1] = toggle._refreshValue
    return toggle
end

local function OwnColour(parent, column, line, text, key, fallback)
    ToggleCell(parent, column, line, 1, text,
        function(alert) return alert[key] ~= nil end,
        function(alert, value) alert[key] = value and (alert[key] or fallback) or nil end)
    local x, y = Cell(parent, column + 1, line, 1, "COLOUR")
    local swatch = UI.BuildColorSwatchControl(parent,
        function()
            local c = E.alert and E.alert[key] or fallback
            return c.r, c.g, c.b
        end,
        function(r, g, b)
            E.alert[key] = { r = r, g = g, b = b }
            Changed()
        end)
    swatch:SetPoint("TOPLEFT", x, y)
    refresh[#refresh + 1] = swatch._refreshValue
end

local function Help(parent, x, y, width, text)
    local label = W.Label(parent, W.SMALL_SIZE + 1, T.muted)
    label:SetPoint("TOPLEFT", x, y)
    label:SetWidth(width)
    label:SetText(text)
    return label
end

local function SoundPicker(parent, x, y)
    local paths, names, order = ns.SoundChoices()
    local values, keys = { [NO_SOUND] = TEXT_NO_SOUND }, { NO_SOUND }
    for _, key in ipairs(order) do
        if paths[key] then
            values[key] = names[key]
            keys[#keys + 1] = key
        end
    end
    local dropdown = UI.BuildDropdownControl(parent, SOUND_WIDTH, nil, values, keys,
        function() return E.alert and E.alert.sound or NO_SOUND end,
        function(value)
            E.alert.sound = value
            Changed()
        end)
    dropdown._search = true
    dropdown:SetPoint("TOPLEFT", x, y)
    refresh[#refresh + 1] = dropdown._refreshValue
    local play = W.Button(parent, TEXT_PLAY, false, function()
        if E.alert.sound ~= NO_SOUND then Display.PlaySound(E.alert.sound) end
    end)
    play:SetPoint("LEFT", dropdown, "RIGHT", W.GAP, 0)
end

local build = {}

function build.Basics(parent)
    local _, y = Cell(parent, 0, 0, 4, "SHOW AS")
    local tiles = {}
    for i, value in ipairs(TYPES) do
        local tile = W.Button(parent, value, false, function()
            E.Flush()
            E.alert.type = value
            Changed()
        end)
        tile:SetWidth(CELL_WIDTH)
        tile:SetPoint("TOPLEFT", (i - 1) * (CELL_WIDTH + W.GAP), y)
        tiles[value] = tile
    end
    refresh[#refresh + 1] = function(alert)
        for value, tile in pairs(tiles) do W.Choose(tile, value == alert.type) end
    end
    TextCell(parent, 0, 1, 4, "TEXT: BLANK SHOWS THE ABILITY'S NAME",
        function(alert) return alert.text end,
        function(alert, value) alert.text = value end)

    local top = -2 * CELL_HEIGHT
    local label = W.Label(parent, W.SMALL_SIZE, T.muted)
    label:SetPoint("TOPLEFT", 0, top)
    label:SetText(TEXT_SOUND)
    local speak = CheckAt(parent, 0, top - W.LABEL_HEIGHT - TOGGLE_DROP, WIDTH, "TTS",
        function(alert) return alert.tts end,
        function(alert, value) alert.tts = value end)
    refresh[#refresh + 1] = speak._refreshValue
    SoundPicker(parent, 0, top - W.LABEL_HEIGHT - W.BUTTON_HEIGHT - W.GAP)
    Help(parent, 0, top - W.LABEL_HEIGHT - (W.BUTTON_HEIGHT + W.GAP) * 2 - W.GAP, WIDTH, TEXT_SOUND_HELP)
end

local function WhichOnes(parent, column, line)
    TextCell(parent, column, line, 1, "WHICH ONES",
        function(alert) return alert.casts end,
        function(alert, value) alert.casts = value end)
end

local function Body(parent)
    local body = CreateFrame("Frame", nil, parent)
    body:SetSize(WIDTH, CELL_HEIGHT)
    return body
end

-- Ability reminders fire only on the boss mod; + Reminder ones may also use the pull, boss casts and emotes.
function build.Trigger(parent)
    local _, y = Cell(parent, 0, 0, 4, "WHEN IT FIRES")
    local tileWidth = (WIDTH - W.GAP * (TILE_COLUMNS - 1)) / TILE_COLUMNS
    local tiles = {}
    for i, trigger in ipairs(TRIGGERS) do
        local key = trigger[1]
        local tile = W.Button(parent, trigger[2], false, function()
            E.Flush()
            E.alert.trigger = key
            Changed()
        end)
        local column, row = (i - 1) % TILE_COLUMNS, math.floor((i - 1) / TILE_COLUMNS)
        tile:SetWidth(tileWidth)
        tile:SetPoint("TOPLEFT", column * (tileWidth + W.GAP), y - row * (W.BUTTON_HEIGHT + W.GAP))
        tiles[key] = tile
    end

    local bodies = { mod = Body(parent), pull = Body(parent), cast = Body(parent), emote = Body(parent) }
    local mod = bodies.mod
    TextCell(mod, 0, 0, 2, "BIGWIGS OR DBM: SPELL ID OR KEY",
        function(alert) return alert.modKey end,
        function(alert, value) alert.modKey = value end)
    TextCell(mod, 2, 0, 1, "BAR: SECONDS LEFT",
        function(alert) return alert.barLeft end,
        function(alert, value) alert.barLeft = tonumber(value) end)
    NumberCell(mod, 3, 0, "STAY UP FOR (S)", "lead", 8)
    WhichOnes(mod, 0, 1)
    Help(mod, 0, -2 * CELL_HEIGHT, WIDTH, TEXT_TRIGGER_HELP)

    TextCell(bodies.pull, 0, 0, 1, "PHASES",
        function(alert) return Alerts.TimesText(alert.phases) end,
        function(alert, value) alert.phases = Alerts.Phases(value) end)
    NumberCell(bodies.pull, 1, 0, "SHOW THIS EARLY (S)", "lead", 8)
    NumberCell(bodies.cast, 0, 0, "BOSS SPELL ID", "castID", 0)
    WhichOnes(bodies.cast, 1, 0)
    NumberCell(bodies.cast, 2, 0, "STAY UP FOR (S)", "lead", 8)
    TextCell(bodies.emote, 0, 0, 2, "EMOTE OR YELL WORDS",
        function(alert) return alert.emote end,
        function(alert, value) alert.emote = value end)
    WhichOnes(bodies.emote, 2, 0)
    NumberCell(bodies.emote, 3, 0, "STAY UP FOR (S)", "lead", 8)

    local times = CreateFrame("Frame", nil, parent)
    times:SetSize(WIDTH, 1)
    local heading = W.Label(times, W.SMALL_SIZE, T.muted)
    heading:SetPoint("TOPLEFT")
    local list = W.TimesList(times, TIMES_WIDTH, TIMES_ROWS)
    list:SetPoint("TOPLEFT", 0, -W.LABEL_HEIGHT)
    local help = Help(times, TIMES_WIDTH + W.GAP * 3, -W.LABEL_HEIGHT, WIDTH - TIMES_WIDTH - W.GAP * 3, "")

    refresh[#refresh + 1] = function(alert)
        local own = alert.custom
        for key, tile in pairs(tiles) do
            tile:SetShown(own or MOD_TRIGGERS[key] ~= nil)
            W.Choose(tile, key == alert.trigger)
        end
        local top = y - (own and 2 or 1) * (W.BUTTON_HEIGHT + W.GAP) - W.GAP
        local shown = MOD_TRIGGERS[alert.trigger] and "mod" or alert.trigger
        for key, body in pairs(bodies) do
            body:SetShown(key == shown)
            body:SetPoint("TOPLEFT", 0, top)
        end
        times:SetShown(shown ~= "mod")
        times:SetPoint("TOPLEFT", 0, top - CELL_HEIGHT)
        heading:SetText(alert.trigger == "pull" and TEXT_PULL_TIMES or TEXT_AFTER_TIMES)
        help:SetText(TEXT_OWN_HELP[alert.trigger] or "")
        list:Edit(alert.times, function(new)
            alert.times = new
            Changed()
        end)
    end
end

function build.Display(parent)
    TextCell(parent, 0, 0, 3, "TEXT: USE {SKULL} OR {CROSS} FOR MARKERS",
        function(alert) return alert.text end,
        function(alert, value) alert.text = value end)
    TextCell(parent, 3, 0, 1, "SPELL ID: ITS ICON AND NAME",
        function(alert) return alert.spellID end,
        function(alert, value) alert.spellID = tonumber(value) end)
    ToggleCell(parent, 0, 1, 1, "Hide the timer",
        function(alert) return alert.hideTimer end,
        function(alert, value) alert.hideTimer = value end)
    ToggleCell(parent, 1, 1, 2, "Hide the swipe (icons)",
        function(alert) return alert.hideSwipe end,
        function(alert, value) alert.hideSwipe = value end)
    OwnColour(parent, 0, 2, "Own colour", "colour", DEFAULT_COLOUR)
    OwnColour(parent, 2, 2, "Own text colour", "ink", DEFAULT_INK)
    TextCell(parent, 0, 3, 1, "BAR TICKS: SECONDS LEFT",
        function(alert) return Alerts.TimesText(alert.ticks) end,
        function(alert, value) alert.ticks = Alerts.Times(value) end)
    ToggleCell(parent, 1, 3, 2, "Icon on bars",
        function(alert) return alert.barIcon end,
        function(alert, value) alert.barIcon = value end)
end

function build.Sound(parent)
    ToggleCell(parent, 0, 0, 1, "TTS",
        function(alert) return alert.tts end,
        function(alert, value) alert.tts = value end)
    TextCell(parent, 1, 0, 3, "TTS TEXT: BLANK READS THE DISPLAY TEXT",
        function(alert) return alert.say end,
        function(alert, value) alert.say = value end)
    NumberCell(parent, 0, 1, "PLAY SOUND AFTER (S)", "soundAfter", 0)
    NumberCell(parent, 1, 1, "COUNT DOWN THE LAST (S)", "countdown", 0)
    local x, y = Cell(parent, 2, 1, 2, "OR PLAY A SOUND")
    SoundPicker(parent, x, y)
    Help(parent, 0, -2 * CELL_HEIGHT, WIDTH, TEXT_SOUND_HELP)
end

local function LoadCheck(parent, index, top, text, get, set)
    local column, row = (index - 1) % LOAD_COLUMNS, math.floor((index - 1) / LOAD_COLUMNS)
    local toggle = CheckAt(parent, column * (LOAD_WIDTH + W.GAP), top - row * TOGGLE_STEP, LOAD_WIDTH, text, get, set)
    refresh[#refresh + 1] = toggle._refreshValue
end

local function Rows(count)
    return math.ceil(count / LOAD_COLUMNS) * TOGGLE_STEP
end

local function ClassSpecs(classID)
    local specs = {}
    for i = 1, C_SpecializationInfo.GetNumSpecializationsForClassID(classID) do
        local id, name = GetSpecializationInfoForClassID(classID, i)
        if id then specs[#specs + 1] = { id = tostring(id), name = name } end
    end
    return specs
end

local function Heading(parent, y, text)
    local label = W.Label(parent, W.SMALL_SIZE, T.muted)
    label:SetPoint("TOPLEFT", 0, y)
    label:SetText(text)
end

function build.Load(parent)
    loadFrame = parent
    local y = 0
    Heading(parent, y, "ROLES")
    y = y - W.LABEL_HEIGHT
    for i, role in ipairs(ROLES) do
        local key = role[1]
        LoadCheck(parent, i, y, role[2],
            function(alert) return alert.roles[key] end,
            function(alert, value) alert.roles[key] = value or nil end)
    end
    y = y - Rows(#ROLES) - W.GAP
    local onBoss = CheckAt(parent, 0, y, WIDTH, TEXT_ON_BOSS,
        function(alert) return alert.onBoss end,
        function(alert, value) alert.onBoss = value end)
    refresh[#refresh + 1] = onBoss._refreshValue
    ns.Tooltip(onBoss, TEXT_ON_BOSS, TEXT_ON_BOSS_HELP)
    y = y - TOGGLE_STEP - W.GAP
    Heading(parent, y, "CLASSES")
    y = y - W.LABEL_HEIGHT
    local n = 0
    for id = 1, CLASS_IDS do
        local name, file = GetClassInfo(id)
        if name then
            n = n + 1
            LoadCheck(parent, n, y, name,
                function(alert) return alert.classes[file] end,
                function(alert, value)
                    alert.classes[file] = value or nil
                    if value then return end
                    for _, spec in ipairs(ClassSpecs(id)) do alert.specs[spec.id] = nil end
                end)
        end
    end
    y = y - Rows(n) - W.GAP
    Heading(parent, y, "SPECS")
    specTop = y - W.LABEL_HEIGHT
    specNote = Help(parent, 0, specTop, WIDTH, TEXT_SPECS_HELP)
    namesCell = CreateFrame("Frame", nil, parent)
    namesCell:SetSize(WIDTH, CELL_HEIGHT * 2)
    TextCell(namesCell, 0, 0, 4, "CHARACTER NAMES, SEPARATED BY COMMAS",
        function(alert) return alert.names end,
        function(alert, value) alert.names = value end)
    Help(namesCell, 0, -CELL_HEIGHT, WIDTH, TEXT_LOAD_HELP)
end

-- A tick box asks its value while it is being made, before it has a spec: none then.
local function SpecCheck(i)
    local check = specChecks[i]
    if check then return check end
    check = CheckAt(loadFrame, 0, 0, LOAD_WIDTH, "",
        function(alert) return check ~= nil and check.specID ~= nil and alert.specs[check.specID] == true end,
        function(alert, value) if check.specID then alert.specs[check.specID] = value or nil end end)
    specChecks[i] = check
    return check
end

local function LayoutSpecs(alert)
    local n = 0
    for id = 1, CLASS_IDS do
        local _, file = GetClassInfo(id)
        if file and alert.classes[file] then
            local colour = RAID_CLASS_COLORS[file]
            for _, spec in ipairs(ClassSpecs(id)) do
                n = n + 1
                local check = SpecCheck(n)
                check.specID = spec.id
                check:ClearAllPoints()
                check:SetPoint("TOPLEFT", ((n - 1) % LOAD_COLUMNS) * (LOAD_WIDTH + W.GAP),
                    specTop - math.floor((n - 1) / LOAD_COLUMNS) * TOGGLE_STEP)
                check.label:SetText(spec.name)
                check.label:SetTextColor(colour.r, colour.g, colour.b)
                check._refreshValue()
                check:Show()
                check.label:Show()
            end
        end
    end
    for i = n + 1, #specChecks do
        specChecks[i]:Hide()
        specChecks[i].label:Hide()
    end
    specNote:SetShown(n == 0)
    namesCell:SetPoint("TOPLEFT", 0, specTop - math.max(Rows(n), TOGGLE_STEP) - W.GAP)
end

local function BuildHead()
    title = W.Label(pane, W.HEAD_SIZE, T.fg)
    title:SetPoint("TOPLEFT")
    sub = W.Label(pane, W.BODY_SIZE, T.muted)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    local delete = W.Button(pane, TEXT_DELETE, false, function()
        E.Flush()
        E.onDelete(E.alert)
    end)
    delete:SetPoint("TOPRIGHT")
    local preview = W.Button(pane, TEXT_PREVIEW, false, function()
        E.Flush()
        Display.Show(Alerts.Reminder(E.alert), math.max(1, E.alert.lead))
    end)
    preview:SetPoint("RIGHT", delete, "LEFT", -W.GAP, 0)
    local enabled = W.Label(pane, W.BODY_SIZE, T.fg)
    enabled:SetPoint("RIGHT", preview, "LEFT", -W.GAP * 2, 0)
    enabled:SetText(TEXT_ENABLED)
    local toggle = UI.BuildToggleControl(pane, nil,
        function() return E.alert ~= nil and E.alert.enabled end,
        function(value)
            E.Flush()
            E.alert.enabled = value
            Changed()
        end)
    toggle:SetPoint("RIGHT", enabled, "LEFT", -W.GAP, 0)
    refresh[#refresh + 1] = toggle._refreshValue
end

local function BuildFields()
    local fields = CreateFrame("Frame", nil, pane)
    fields:SetPoint("TOPLEFT", 0, -HEAD_TOP)
    fields:SetSize(WIDTH, CELL_HEIGHT)
    TextCell(fields, 0, 0, 3, "REMINDER NAME",
        function(alert) return alert.name end,
        function(alert, value) alert.name = value ~= "" and value or alert.name end)
    TextCell(fields, 3, 0, 1, "BOSS ID",
        function(alert) return alert.encounterID ~= 0 and alert.encounterID or "" end,
        function(alert, value) alert.encounterID = tonumber(value) or 0 end)

    previewStrip = W.Row(CreateFrame("Frame", nil, pane))
    previewStrip:SetPoint("TOPLEFT", 0, -(HEAD_TOP + CELL_HEIGHT))
    previewStrip:SetSize(WIDTH, PREVIEW_HEIGHT)
    previewStrip:SetClipsChildren(true)
    previewStrip.back:SetColorTexture(T.bg.r, T.bg.g, T.bg.b, 1)
    local label = W.Label(previewStrip, W.SMALL_SIZE, T.muted)
    label:SetPoint("TOPLEFT", W.GAP + 2, -W.GAP)
    label:SetText(TEXT_PREVIEW_LABEL)

    local tabTop = HEAD_TOP + CELL_HEIGHT + PREVIEW_HEIGHT + W.GAP
    local previous
    for i, name in ipairs(TABS) do
        tabButtons[i] = W.Button(pane, name, false, function()
            E.Flush()
            tab = name
            Changed()
        end)
        if previous then
            tabButtons[i]:SetPoint("LEFT", previous, "RIGHT", W.GAP, 0)
        else
            tabButtons[i]:SetPoint("TOPLEFT", 0, -tabTop)
        end
        previous = tabButtons[i]
        tabFrames[i] = CreateFrame("Frame", nil, pane)
        tabFrames[i]:SetPoint("TOPLEFT", 0, -(tabTop + W.BUTTON_HEIGHT + W.GAP * 2))
        tabFrames[i]:SetPoint("BOTTOMRIGHT")
        build[name](tabFrames[i])
    end
end

function E.Build(parent)
    pane = CreateFrame("Frame", nil, parent)
    BuildHead()
    BuildFields()
    return pane
end

function E.Show(alert)
    E.alert = alert
    title:SetText(alert.name:upper())
    sub:SetText(TEXT_SUB:format(E.BossName(alert), alert.group ~= "" and alert.group or alert.type))
    for i, name in ipairs(TABS) do
        W.Choose(tabButtons[i], name == tab)
        tabFrames[i]:SetShown(name == tab)
    end
    for _, fill in ipairs(refresh) do fill(alert) end
    LayoutSpecs(alert)
    Display.Sample(previewStrip, Alerts.Reminder(alert), math.max(1, alert.lead))
end
