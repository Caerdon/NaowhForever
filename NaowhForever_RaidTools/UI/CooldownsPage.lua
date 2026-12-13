-- CooldownsPage.lua: the raid cooldowns' settings pages, declared as cards: the cooldown list and the spells it tracks, the Power Infusion and Innervate requests, Taunt Alerts and Interrupts with its kick block editor.
local ns = _G.NaowhForever

local T = ns.THEME
local RT = ns.RaidTools
local CD = RT.Cooldowns
local W = RT.UI
local Interrupts = CD.Interrupts

local Settings = ns.Shared and ns.Shared.Settings
if not Settings then return end

local TEXT_OFF_NAME = "Turned Off Here"
local TEXT_OFF = "The separate Progress Raid Tools addon is enabled, so this stays off here: the two share the same "
    .. "messages, macros and /prt. Disable Progress Raid Tools in the AddOns list and reload to use it."

if CD.STANDALONE_ON then
    for _, page in ipairs({ { CD.COOLDOWNS_PAGE, "cds" }, { CD.REQUESTS_PAGE, "pi" }, { CD.TAUNT_PAGE, "taunt" },
        { CD.INTERRUPT_PAGE, "interrupt" } }) do
        Settings.Page(page[1], CD.SettingsStore(page[2])):Info({ id = "standalone", name = TEXT_OFF_NAME, open = true,
            lines = { { text = TEXT_OFF } } })
    end
    return
end
local Group = Settings.Group

local ICON_SIZE, ICON_CROP = 16, 0.08
local SCALE_RANGE = { 0.5, 2, 0.05 }
local ICON_RANGE, SPACING_RANGE, ROWS_RANGE, TEXT_RANGE = { 16, 48, 1 }, { 0, 10, 1 }, { 5, 40, 1 }, { 8, 24, 1 }
local SHOW_TIME_RANGE = { 3, 30, 1 }
local TAUNT_TEXT_RANGE = { 12, 40, 1 }
local OFFSET_RANGE = { -200, 200, 1 }
local BOX_RANGE, NUMBER_RANGE, NAME_RANGE, GAP_RANGE = { 20, 200, 1 }, { 8, 120, 1 }, { 8, 60, 1 }, { 0, 40, 1 }
local EDIT_W, EDIT_H, EDIT_BOX_TOP, EDIT_BUTTON_W = 560, 420, 96, 120
local PAD, GAP = W.PAD, W.GAP
local MINUTE = 60

local function Choices(list, labels)
    local values = {}
    for i, value in ipairs(list) do values[value] = labels and labels[i] or value end
    return { values, list }
end

local SORT = Choices({ "Class", "Spell", "Player" })
local WATCH = Choices({ "Kick block", "My focus" }, { "Kick Block", "My Focus" })
local SIDES = Choices({ "Top", "Bottom", "Left", "Right" })
local SOUNDS = Choices(CD.Media.SOUND_NAMES)
local WHERE = Choices({ "raid", "group", "always" }, { "Raids", "Any Group", "Anywhere" })
local TAUNT_WHERE = Choices({ "party", "raid", "both" }, { "Groups", "Raids", "Groups & Raids" })

local OFF_WHY = "Turn on Raid Tools"
local UNAVAILABLE_WHY = "Your game client can't read cooldown timers exactly, so the list can't run"
local WARNING = ns.Shared.Style.RED_RGB
local TEXT_CDS_WARNING = "Raid Cooldowns will not work in restricted content (raid boss fights and battlegrounds). "
    .. "Other players in your group need this feature turned on to work."
local TEXT_SHARED = "Spells that buff other players, like Blessing of Protection or Innervate, can't be tied to who "
    .. "cast them. When two players have the same one, your own casts are always yours and the rest go to whoever "
    .. "had it ready. In a boss fight the game can hide these buffs, and then both show it as used."
local TEXT_REQUESTS_WARNING = "In restricted areas any whisper brings up the popup, since the addon can't read the message."
local TEXT_NOTE_TITLE = "Kick Block"
local TEXT_NOTE_HELP = "Paste it from intstart to intend. Start a line with Boss1: to Boss5: or Focus: to say what it "
    .. "kicks; lines without a label go in order, line 1 on Boss2. List a name twice for two kicks."
local TEXT_SAVE, TEXT_CANCEL = "Save", "Cancel"
local TEXT_YOURS = "Line %s, counting casts on %s: %s"
local TEXT_NOT_IN = "Your name is not in the kick block."
local TEXT_FROM = "Sent by %s, %s ago."
local TEXT_YOUR_LINE = "Your Line"
local TEXT_FOCUS, TEXT_BOSS = "your focus", "Boss"

local function SwitchWhy()
    if not RT.On() then return OFF_WHY end
end

local function Needs(store)
    return function() return CD.Settings()[store].enabled == true end
end

local function UseTarget(store, key)
    local name = CD.TargetName()
    if not name then return CD.Print("target a player first") end
    CD.SettingsStore(store).Set(key, name)
end

local function Icon(texture)
    return CreateTextureMarkup(texture, 64, 64, ICON_SIZE, ICON_SIZE, ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
end

local listPage = Settings.Page(CD.COOLDOWNS_PAGE, CD.SettingsStore("cds"))

listPage:Info({ id = "warning", name = "Where It Works", order = 1, open = true,
    lines = { { text = TEXT_CDS_WARNING, colour = WARNING }, { text = TEXT_SHARED } } })

listPage:Card({
    id = "list", name = "Raid Cooldowns", order = 10, switch = "enabled",
    switchWhy = function() return SwitchWhy() or (CD.CDUnavailable() and UNAVAILABLE_WHY or nil) end,
    help = "Defensives, externals, combat res, taunts and interrupts for everyone in the group, with their cooldowns.",
    rows = {
        { key = "sort", label = "Sort By", choice = SORT },
        { key = "showSelf", label = "Include My Own", toggle = true },
        { key = "showIn", label = "Show In", choice = WHERE },
        { key = "talents", label = "Read Talents", toggle = true,
          help = "Shortens a cooldown by the talents its caster has." },
        { key = "tooltip", label = "Spell Tooltips", toggle = true },
        { key = "clickWhisper", label = "Click to Request", toggle = true,
          help = "Click a spell to whisper that player for it." },
        { label = "Clear Every Timer", buttonText = "Reset", button = function() CD.CDReset() end },
        { label = "Show a Sample", buttonText = "Test", button = CD.Test },
    },
})

listPage:Card({
    id = "size", name = "Raid Cooldowns Size", order = 20,
    help = "How big the list is. Place it in the HUD Editor.",
    rows = {
        { key = "scale", label = "Scale", slider = SCALE_RANGE, needs = Needs("cds"), why = "Needs Raid Cooldowns" },
        { key = "size", label = "Icon Size", slider = ICON_RANGE, needs = Needs("cds"), why = "Needs Raid Cooldowns" },
        { key = "spacing", label = "Spacing", slider = SPACING_RANGE, needs = Needs("cds"), why = "Needs Raid Cooldowns" },
        { key = "rows", label = "Rows per Column", slider = ROWS_RANGE, needs = Needs("cds"),
          why = "Needs Raid Cooldowns" },
        { key = "textSize", label = "Text Size", slider = TEXT_RANGE, needs = Needs("cds"), why = "Needs Raid Cooldowns" },
        { key = "showTimer", label = "Show Timer", toggle = true, needs = Needs("cds"), why = "Needs Raid Cooldowns" },
    },
})

local spellRows = {}
for _, c in ipairs(CD.CDPicker.classes) do
    spellRows[#spellRows + 1] = Group(LOCALIZED_CLASS_NAMES_MALE[c.token])
    for _, spell in ipairs(c.spells) do
        spellRows[#spellRows + 1] = { key = spell.key, label = Icon(spell.icon) .. " " .. spell.name, toggle = true,
            needs = Needs("cds"), why = "Needs Raid Cooldowns" }
    end
end

Settings.Page(CD.SPELLS_PAGE, CD.CDPicker.store):Card({ id = "spells", name = "Cooldowns to Track", order = 1,
    help = "The spells the list tracks, by class.", rows = spellRows })

local requestPage = Settings.Page(CD.REQUESTS_PAGE, CD.SettingsStore("pi"))

requestPage:Info({ id = "warning", name = "In Restricted Areas", order = 1, open = true,
    lines = { { text = TEXT_REQUESTS_WARNING, colour = WARNING } } })

requestPage:Card({
    id = "pi", name = "Power Infusion Popup", order = 10, switch = "enabled", switchWhy = SwitchWhy,
    help = "A popup when someone whispers you for Power Infusion while it is ready.",
    rows = {
        { key = "target", label = "PI Target", text = true },
        { label = "Set From My Target", buttonText = "Target", button = function() UseTarget("pi", "target") end },
        { key = "sound", label = "Play a Sound", toggle = true },
        { key = "showTime", label = "Seconds on Screen", slider = SHOW_TIME_RANGE, unit = "s" },
    },
})

requestPage:Card({
    id = "piRequest", name = "Power Infusion Request", order = 20,
    help = "A \"PRT PI ME\" macro that whispers your priest for Power Infusion.",
    rows = {
        { key = "priest", label = "Priest to Whisper", text = true, needs = Needs("pi"), why = "Needs Power Infusion Popup" },
        { label = "Set From My Target", buttonText = "Target", button = function() UseTarget("pi", "priest") end,
          needs = Needs("pi"), why = "Needs Power Infusion Popup" },
    },
})

requestPage:Card({
    id = "innervate", name = "Innervate Popup", order = 30, switch = "enabled", switchWhy = SwitchWhy,
    store = CD.SettingsStore("innervate"),
    help = "A popup when someone whispers you for Innervate while it is ready.",
    rows = {
        { key = "target", label = "Innervate Target", text = true },
        { label = "Set From My Target", buttonText = "Target", button = function() UseTarget("innervate", "target") end },
        { key = "sound", label = "Play a Sound", toggle = true },
        { key = "showTime", label = "Seconds on Screen", slider = SHOW_TIME_RANGE, unit = "s" },
    },
})

requestPage:Card({
    id = "innervateRequest", name = "Innervate Request", order = 40, store = CD.SettingsStore("innervate"),
    help = "A \"PRT INN ME\" macro that whispers your druid for Innervate.",
    rows = {
        { key = "druid", label = "Druid to Whisper", text = true, needs = Needs("innervate"),
          why = "Needs Innervate Popup" },
        { label = "Set From My Target", buttonText = "Target", button = function() UseTarget("innervate", "druid") end,
          needs = Needs("innervate"), why = "Needs Innervate Popup" },
    },
})

Settings.Page(CD.TAUNT_PAGE, CD.SettingsStore("taunt")):Card({
    id = "taunt", name = "Taunt Alerts", switch = "enabled", switchWhy = SwitchWhy,
    help = "Counts down the seconds an AOE taunt holds the mobs. Other players' taunts need the Raid Cooldowns list on with Challenging Shout and Challenging Roar ticked. Place it in the HUD Editor.",
    rows = {
        { key = "textSize", label = "Text Size", slider = TAUNT_TEXT_RANGE },
        { key = "showIn", label = "Show In", choice = TAUNT_WHERE,
          help = "Groups means a party. Raids means inside a raid." },
        { key = "anyone", label = "Anyone's Taunt", toggle = true,
          help = "Plays the sound and words for anyone's AOE taunt, not only yours." },
        { key = "sound", label = "Sound", choice = SOUNDS },
        { key = "speak", label = "Say Words", toggle = true },
        { key = "speakText", label = "Words to Say", text = true, needs = "speak" },
        { key = "decimals", label = "Tenths of a Second", toggle = true,
          get = function() return RT.Settings.Get("decimals") end,
          set = function(v) RT.Settings.Set("decimals", v) end },
    },
})

local editDimmer, editBox

local function SaveNote()
    editDimmer:Hide()
    local S = CD.Settings().interrupt
    S.from = nil
    CD.SettingsStore("interrupt").Set("note", editBox:GetText())
end

local function EditNote()
    if not editDimmer then
        local panel
        editDimmer, panel = ns.MakeModal(EDIT_W, EDIT_H, "raidToolsKickBlock")
        local head = W.Label(panel, W.TITLE_SIZE, T.accent)
        head:SetPoint("TOPLEFT", PAD, -PAD)
        head:SetText(TEXT_NOTE_TITLE)
        local help = W.Label(panel, W.SMALL_SIZE + 1, T.muted)
        help:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -GAP)
        help:SetWidth(EDIT_W - PAD * 2)
        help:SetText(TEXT_NOTE_HELP)
        local scroll, box = ns.UI.SlimScroll(panel), CreateFrame("EditBox", nil, panel)
        scroll:SetPoint("TOPLEFT", PAD, -EDIT_BOX_TOP)
        scroll:SetPoint("BOTTOMRIGHT", -PAD * 2, PAD * 2 + W.BUTTON_HEIGHT)
        ns.Solid(scroll, "BACKGROUND", T.bg, 1):SetAllPoints()
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlight")
        box:SetWidth(EDIT_W - PAD * 4)
        box:SetScript("OnEscapePressed", function() editDimmer:Hide() end)
        scroll:SetScrollChild(box)
        editBox = box
        local save = W.Button(panel, TEXT_SAVE, true, SaveNote)
        save:SetWidth(EDIT_BUTTON_W)
        save:SetPoint("BOTTOMRIGHT", panel, "BOTTOM", -GAP, PAD)
        local cancel = W.Button(panel, TEXT_CANCEL, false, function() editDimmer:Hide() end)
        cancel:SetWidth(EDIT_BUTTON_W)
        cancel:SetPoint("BOTTOMLEFT", panel, "BOTTOM", GAP, PAD)
    end
    editBox:SetText(CD.Settings().interrupt.note)
    editDimmer:Show()
    editBox:SetFocus()
end

local function NoteLines()
    local S = CD.Settings().interrupt
    local r = Interrupts.Rotation()
    local yours = TEXT_NOT_IN
    if r then
        local unit = Interrupts.Unit(r)
        local on = unit == "focus" and TEXT_FOCUS or TEXT_BOSS .. unit:sub(5)
        yours = TEXT_YOURS:format(r.label or r.line, on, table.concat(r.names, " > "))
    end
    local lines = { { title = TEXT_YOUR_LINE, text = yours } }
    if S.from then
        lines[#lines + 1] = { text = TEXT_FROM:format(S.from, SecondsToTime(math.max(MINUTE, time() - S.fromAt), true)) }
    end
    return lines
end

local interruptPage = Settings.Page(CD.INTERRUPT_PAGE, CD.SettingsStore("interrupt"))
local INTERRUPTS_ON, NEEDS_INTERRUPTS = Needs("interrupt"), "Needs Interrupts"

interruptPage:Card({
    id = "interrupt", name = "Interrupts", order = 10, switch = "enabled", switchWhy = SwitchWhy,
    help = "Shows whose kick it is in raid boss fights. Place it in the HUD Editor.",
    rows = {
        { label = "Kick Block", buttonText = "Edit", button = EditNote },
        { label = "Send to the Raid", buttonText = "Send", button = function() Interrupts.Send() end,
          help = "Replaces the raid's kick block with yours; needs leader or assist." },
        { key = "watch", label = "Count Casts On", choice = WATCH },
        { key = "sound", label = "Sound on My Kick", choice = SOUNDS },
        { key = "speak", label = "Say Words on My Kick", toggle = true },
        { key = "speakText", label = "Words to Say", text = true, needs = "speak" },
        { key = "showBar", label = "Cast Bar on My Kick", toggle = true },
        { key = "showName", label = "Show the Kicker", toggle = true },
        { label = "Step Through My Line", buttonText = "Step", button = function() Interrupts.Step() end },
        { label = "Practice on My Focus", buttonText = "Practice", button = function() Interrupts.Practice() end,
          help = "Counts kicks on your focus anywhere; press again to stop." },
    },
})

interruptPage:Info({ id = "line", name = "Your Kick Line", order = 20, lines = NoteLines })

interruptPage:Card({
    id = "plate", name = "Interrupts on the Nameplate", order = 30,
    help = "Puts the box on your add's nameplate while it shows.",
    rows = {
        { key = "plate", label = "On the Nameplate", toggle = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "plateAnchor", label = "Side", choice = SIDES, needs = "plate" },
        { key = "plateX", label = "X Offset", slider = OFFSET_RANGE, needs = "plate" },
        { key = "plateY", label = "Y Offset", slider = OFFSET_RANGE, needs = "plate" },
    },
})

interruptPage:Card({
    id = "look", name = "Interrupts Look", order = 40,
    help = "The size, font and colours of the kick box.",
    rows = {
        Group("Size"),
        { key = "width", label = "Width", slider = BOX_RANGE, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "height", label = "Height", slider = BOX_RANGE, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "texture", label = "Texture", texture = "Flat", needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "border", label = "Black Border", toggle = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        Group("Text"),
        { key = "font", label = "Font", font = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "numberSize", label = "Number Size", slider = NUMBER_RANGE, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "nameSize", label = "Name Size", slider = NAME_RANGE, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "spacing", label = "Name Gap", slider = GAP_RANGE, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        Group("Colors"),
        { key = "nowBox", label = "My Kick Now", colour = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "nowText", label = "My Kick Now, Number", colour = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "nextBox", label = "My Kick Next", colour = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "nextText", label = "My Kick Next, Number", colour = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "idleBox", label = "Not My Kick", colour = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
        { key = "idleText", label = "Not My Kick, Number", colour = true, needs = INTERRUPTS_ON, why = NEEDS_INTERRUPTS },
    },
})
