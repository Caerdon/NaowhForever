-- SettingsPage.lua: Raid Tools' settings pages, declared as cards: placing the reminders, speech, the Encounter Power Bar, the Boss Shield Bar, the fight probe, the marker bar, the Raid List, and the four reminder looks the HUD Editor opens.
local ns = _G.NaowhForever

local RT = ns.RaidTools
local S = RT.Settings
local RaidList = RT.RaidList

local Settings = ns.Shared and ns.Shared.Settings
if not Settings then return end
local Group, Look = Settings.Group, Settings.Look

local OFF = "Turn on Raid Tools"
local SIZE_RANGE = { 8, 64, 1 }
local VOLUME_RANGE, RATE_RANGE = { 0, 100, 1 }, { -10, 10, 1 }
local SPACING_RANGE = { 0, 40, 1 }
local BAR_WIDTH_RANGE, BAR_HEIGHT_RANGE = { 120, 600, 1 }, { 14, 60, 1 }
local ICON_RANGE, CIRCLE_RANGE = { 24, 128, 1 }, { 32, 160, 1 }
local TEXT_ICON_RANGE = { 5, 80, 1 }
local MARKER_RANGE, MARKER_SPACING_RANGE = { 16, 48, 1 }, { 0, 16, 1 }
local PULL_RANGE = { 3, 30, 1 }
local TEXT_OFFSET_RANGE = { -100, 100, 1 }
local VOICE = { { naowh = "Naowh", tts = "Text-to-speech" }, { "naowh", "tts" } }
local GROW_LIST = { { down = "Down", up = "Up" }, { "down", "up" } }
local GROW_ICONS = { { right = "Right", left = "Left", down = "Down", up = "Up" }, { "right", "left", "down", "up" } }
local SHAPE = { { ring = "Ring", disc = "Disc" }, { "ring", "disc" } }
local NEEDS_LIST = "Needs Raid List"
local DIALOG_CVAR = "Sound_DialogVolume"
local TEXT_PROBE_TITLE = "Fight Probe"
local TEXT_PROBE_EMPTY = "Nothing recorded yet. Turn on the probe and pull a boss."
local TEXT_PROBE_CLEAR = "Clear every fight the probe has recorded?"
local NEEDS_POWER = "Needs Encounter Power Bar"
local NEEDS_SHIELD = "Needs Boss Shield Bar"
local TEXT_HUD = "HUD Editor"
local TEXT_SIZE_EDIT = "Size & Edit"
local TEXT_PLACE = "Reminder size and position are set in Size & Edit."
local TEXT_PLACE_DETAIL = "Opens the HUD Editor on just the reminders. Click one there, then Settings, for its look."
local ORDER = { speech = 10, power = 52, shield = 54, probe = 60 }

local function On() return RT.On() end
local function Needs(key) return function() return RT.On() and S.Get(key) == true end end

local function PlaceHeadline() return RT.On() and TEXT_PLACE or OFF end

local function SizeAndEdit()
    if RT.On() then ns.ShowReminderPlacement() end
end

local function TextLook(prefix, needs, why)
    return Look(prefix, { text = true, size = SIZE_RANGE, needs = needs or On, why = why or OFF })
end

local function Decimals(prefix, needs, why)
    return { key = prefix .. "Decimals", label = "Tenths of a Second", toggle = true, needs = needs or On,
        why = why or OFF, help = "Countdowns under 3 seconds show tenths, like 2.4." }
end

-- Unset, the icon keeps following the font size, as it did before it had a size of its own.
local function TextIconSize()
    return S.Get("textIconSize") or S.Get("textFontSize")
end

local function SetTextIconSize(v)
    S.Set("textIconSize", v)
end

local function DialogVolume()
    return math.floor((tonumber(GetCVar(DIALOG_CVAR)) or 1) * 100 + 0.5)
end

local function SetDialogVolume(v)
    SetCVar(DIALOG_CVAR, v / 100)
end

if not RT.STANDALONE_ON then
    local page = Settings.Page(RT.PAGE, S)

    local looks = Settings.Page(RT.LOOKS_PAGE, S)

    page:Window({ text = TEXT_SIZE_EDIT, open = SizeAndEdit, headline = PlaceHeadline, detail = TEXT_PLACE_DETAIL })

    page:Card({
        id = "speech", name = "Speech", order = ORDER.speech, switch = "ttsOn",
        help = "Reminders set to TTS read their words aloud as they come up.",
        rows = {
            { label = "Volume", slider = VOLUME_RANGE, get = DialogVolume, set = SetDialogVolume,
              needs = Needs("ttsOn"), why = "Needs Speech",
              help = "Speech plays on the game's Dialog channel, so this is Dialog in the game's Sound settings." },
            { key = "ttsRate", label = "Speed", slider = RATE_RANGE, needs = Needs("ttsOn"), why = "Needs Speech" },
            { key = "speechOnly", label = "Only Speech on Dialog", toggle = true, needs = Needs("ttsOn"), why = "Needs Speech",
              help = "Mutes the game's own sound files (voices, music, effects) so the Dialog channel carries only speech, "
                  .. "pings, the raid warning and ready check, and sounds from addon files; then turn Dialog up. "
                  .. "Muting runs in the background and can take up to a minute, and lasts until you close the game. "
                  .. "Turning it off also unmutes sounds other addons muted, until you reload." },
            { key = "countVoice", label = "Countdown Voice", choice = VOICE, needs = On, why = OFF,
              help = "Naowh needs NaowhUI_Media; without it the countdown is spoken." },
            { key = "showSpellName", label = "Spell Name When Blank", toggle = true, needs = On, why = OFF,
              help = "A reminder with no text of its own shows its spell's name." },
        },
    })

    looks:Card({
        id = "text", name = "Text Reminders",
        help = "Reminders shown as words in the middle of the screen.",
        rows = {
            { key = "textColor", label = "Color", colour = true, needs = On, why = OFF },
            { key = "textSpacing", label = "Spacing", slider = SPACING_RANGE, needs = On, why = OFF },
            { key = "textGrow", label = "Grow", choice = GROW_LIST, needs = On, why = OFF },
            { key = "textIcon", label = "Spell Icon", toggle = true, needs = On, why = OFF,
              help = "A reminder with a spell shows its icon before the words." },
            { label = "Icon Size", slider = TEXT_ICON_RANGE, get = TextIconSize, set = SetTextIconSize, needs = Needs("textIcon"),
              why = "Needs Spell Icon" },
            Decimals("text"),
            TextLook("text"),
            Look("text", { background = "card", needs = On, why = OFF }),
        },
    })

    looks:Card({
        id = "bar", name = "Bar Reminders",
        help = "Reminders shown as bars that empty as the moment comes.",
        rows = {
            Group("Size"),
            { key = "barWidth", label = "Width", slider = BAR_WIDTH_RANGE, needs = On, why = OFF },
            { key = "barHeight", label = "Height", slider = BAR_HEIGHT_RANGE, needs = On, why = OFF },
            { key = "barSpacing", label = "Spacing", slider = SPACING_RANGE, needs = On, why = OFF },
            { key = "barGrow", label = "Grow", choice = GROW_LIST, needs = On, why = OFF },
            { key = "barColor", label = "Bar Color", colour = true, needs = On, why = OFF },
            { key = "barTextColor", label = "Text Color", colour = true, needs = On, why = OFF },
            { key = "barBackColor", label = "Background", colour = "alpha", needs = On, why = OFF },
            Decimals("bar"),
            TextLook("bar"),
            { key = "barTextX", label = "Text X Offset", slider = TEXT_OFFSET_RANGE, needs = On, why = OFF },
            { key = "barTextY", label = "Text Y Offset", slider = TEXT_OFFSET_RANGE, needs = On, why = OFF },
            Look("bar", { bar = "Naowh Gradient", needs = On, why = OFF }),
        },
    })

    looks:Card({
        id = "icon", name = "Icon Reminders",
        help = "Reminders shown as the spell's icon with a cooldown swipe.",
        rows = {
            Group("Size"),
            { key = "iconSize", label = "Size", slider = ICON_RANGE, needs = On, why = OFF },
            { key = "iconSpacing", label = "Spacing", slider = SPACING_RANGE, needs = On, why = OFF },
            { key = "iconGrow", label = "Grow", choice = GROW_ICONS, needs = On, why = OFF },
            { key = "iconTimer", label = "Show Timer", toggle = true, needs = On, why = OFF },
            { key = "iconSwipe", label = "Show Swipe", toggle = true, needs = On, why = OFF },
            { key = "iconTimerSize", label = "Timer Size", slider = SIZE_RANGE, needs = Needs("iconTimer"),
              why = "Needs Show Timer" },
            Decimals("icon", Needs("iconTimer"), "Needs Show Timer"),
            TextLook("icon"),
            { key = "iconTextX", label = "Text X Offset", slider = TEXT_OFFSET_RANGE, needs = On, why = OFF },
            { key = "iconTextY", label = "Text Y Offset", slider = TEXT_OFFSET_RANGE, needs = On, why = OFF },
        },
    })

    looks:Card({
        id = "circle", name = "Circle Reminders",
        help = "Reminders shown as a ring that fills as the moment comes.",
        rows = {
            Group("Size"),
            { key = "circleSize", label = "Size", slider = CIRCLE_RANGE, needs = On, why = OFF },
            { key = "circleShape", label = "Shape", choice = SHAPE, needs = On, why = OFF },
            { key = "circleColor", label = "Color", colour = true, needs = On, why = OFF },
            { key = "circleBack", label = "Show Background", toggle = true, needs = On, why = OFF },
            { key = "circleBackColor", label = "Background", colour = "alpha", needs = Needs("circleBack"),
              why = "Needs Show Background" },
            { key = "circleTimer", label = "Show Timer", toggle = true, needs = On, why = OFF },
            { key = "circleTimerSize", label = "Timer Size", slider = SIZE_RANGE, needs = Needs("circleTimer"),
              why = "Needs Show Timer" },
            Decimals("circle", Needs("circleTimer"), "Needs Show Timer"),
            TextLook("circle"),
            { key = "circleTextX", label = "Text X Offset", slider = TEXT_OFFSET_RANGE, needs = On, why = OFF },
            { key = "circleTextY", label = "Text Y Offset", slider = TEXT_OFFSET_RANGE, needs = On, why = OFF },
        },
    })

    page:Card({
        id = "power", name = "Encounter Power Bar", order = ORDER.power, switch = "powerBar",
        help = "In raids, shows a boss fight's extra power bar in the Bar Reminders' look.",
        rows = {
            { label = "Place the Bar", buttonText = TEXT_HUD, button = function() ns.ShowReminderPlacement() end,
              needs = Needs("powerBar"), why = NEEDS_POWER },
        },
    })

    page:Card({
        id = "shield", name = "Boss Shield Bar", order = ORDER.shield, switch = "shieldBar",
        help = "In raids, shows a boss's shield as a bar that empties as you break it.",
        rows = {
            { label = "Place the Bar", buttonText = TEXT_HUD, button = function() ns.ShowReminderPlacement() end,
              needs = Needs("shieldBar"), why = NEEDS_SHIELD },
        },
    })

    page:Card({
        id = "probe", name = "Fight Probe", order = ORDER.probe, switch = "probe",
        help = "Records each boss fight: its encounter ID and name, then the yells, emotes, boss casts, "
            .. "boss shields and timeline events with their times from the pull. Send the log to Naowh so "
            .. "reminders can be built for that boss. Off unless you turn it on.",
        rows = {
            { label = "Recorded Fights", buttonText = "Show", needs = Needs("probe"), why = "Needs Fight Probe",
              button = function()
                  local text = RT.Probe.Text()
                  ns.ShowCopyBox(TEXT_PROBE_TITLE, text ~= "" and text or TEXT_PROBE_EMPTY)
              end },
            { label = "Clear the Log", buttonText = "Clear", needs = Needs("probe"), why = "Needs Fight Probe",
              button = function() ns.Confirm(TEXT_PROBE_CLEAR, RT.Probe.Clear) end },
        },
    })

    Settings.Page(RT.MARKERS_PAGE, S):Card({
        id = "markerBar", name = "Marker Bar", switch = "markerBar",
        help = "A bar of raid target and world markers, with Ready Check and Pull Timer buttons. In a raid it "
            .. "needs the leader or an assistant. Place it in the HUD Editor.",
        rows = {
            { key = "markerBarShow", label = "Show", choice = RT.Markers.SHOW, needs = Needs("markerBar"),
              why = "Needs Marker Bar" },
            { key = "markerBarSize", label = "Button Size", slider = MARKER_RANGE, needs = Needs("markerBar"),
              why = "Needs Marker Bar" },
            { key = "markerBarSpacing", label = "Spacing", slider = MARKER_SPACING_RANGE, needs = Needs("markerBar"),
              why = "Needs Marker Bar" },
            { key = "markerBarButtons", label = "Ready Check and Pull", toggle = true, needs = Needs("markerBar"),
              why = "Needs Marker Bar" },
            { key = "markerBarPull", label = "Pull Timer", slider = PULL_RANGE, unit = "s",
              needs = Needs("markerBarButtons"), why = "Needs Ready Check and Pull" },
            Look("markerBar", { background = "card", needs = Needs("markerBar"), why = "Needs Marker Bar" }),
        },
    })

    Settings.Page(RT.LIST_PAGE, S):Card({
        id = "raidList", name = "Raid List", switch = "raidList",
        help = "Named shopping lists of your raid consumables, counted in your bags and bank (/nf raidlist).",
        rows = {
            { key = "raidListOpen", label = "Open It", choice = RaidList.OPEN, needs = RaidList.On, why = NEEDS_LIST },
            { key = "raidListStored", label = "Yellow When in Bank or Mail", toggle = true, needs = RaidList.On,
              why = NEEDS_LIST, help = "Counts only your bags, and turns yellow when your bank and mail make up the rest." },
            { key = "raidListMissing", label = "Show Only Missing Items", toggle = true, needs = RaidList.On,
              why = NEEDS_LIST, help = "Hides the items you already have enough of." },
            { label = "Open the List", buttonText = "Open", button = RaidList.Show, needs = RaidList.On,
              why = NEEDS_LIST },
            { label = "Raid Ready", buttonText = "Open", button = function() ns.OpenRaidReady(false) end,
              needs = RaidList.On, why = NEEDS_LIST },
            { label = "Smart Shopping", buttonText = "Open", button = function() ns.OpenRaidReady(true) end,
              needs = RaidList.On, why = NEEDS_LIST },
            { label = "Put the Preset Back", buttonText = "Reset", button = RaidList.ResetToPreset,
              needs = RaidList.On, why = NEEDS_LIST },
            { label = "Share This List", buttonText = "Export", button = RaidList.Export, needs = RaidList.On,
              why = NEEDS_LIST },
            { label = "Use a Shared List", buttonText = "Import", button = RaidList.Import, needs = RaidList.On,
              why = NEEDS_LIST },
        },
    })
end
