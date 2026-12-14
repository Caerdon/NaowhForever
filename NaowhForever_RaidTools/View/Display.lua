-- Display.lua: the reminders on screen (text, bars, icons, circles), their speech and sounds, and their movers in the HUD Editor.
local ns = _G.NaowhForever

local GetTime = GetTime
local ceil = math.ceil

local UI = ns.UI
local Parts = ns.Shared.Parts
local Settings = ns.Shared.Settings
local RT = ns.RaidTools
local S = RT.Settings

local MARKER = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_%d:0|t"
local MARKERS = { star = 1, circle = 2, diamond = 3, triangle = 4, moon = 5, square = 6, cross = 7, skull = 8 }
local BAR_TEXTURE = ns.MEDIA .. "NaowhGradient.tga"
local SHAPES = { ring = ns.MEDIA .. "circle_ring.tga", disc = ns.MEDIA .. "circle_mask.tga" }
local BLACK = { r = 0, g = 0, b = 0 }
local SOUND_CHANNEL = "Master"
local FULL_VOLUME = 100
local NAOWH_NUMBER = "Interface\\AddOns\\NaowhUI_Media\\Shared\\Sounds\\%d%s.ogg"
local NAOWH_MEDIA = "NaowhUI_Media"
local ASIAN = { koKR = true, zhCN = true, zhTW = true }
local NAOWH_COUNT_MAX = 10

local TEXT_WIDTH = 400
local BAR_INSET = 10
local ICON_CROP = 0.08
local TEXT_ICON_GAP = 6
local NAME_GAP = 3
local DECIMALS_UNDER = 3
local TICK_WIDTH, TICK_ALPHA = 2, 0.8
local PREVIEW_LOOP = 8
local EDIT_HEIGHT, EDIT_PANEL_GAP = 420, 8
local POWER_TEXT = "%d / %d"
local TIMER, TEXT_TIMER = "%s", " %s"
local POWER_CARD = RT.PAGE .. ":power"
local SHIELD_CARD = RT.PAGE .. ":shield"

local KINDS = { "Text", "Bar", "Icon", "Circle" }
local MOVERS = { "Text", "Bar", "Icon", "Circle", "Power", "Shield" }
local PREFIX = { Text = "text", Bar = "bar", Icon = "icon", Circle = "circle", Power = "power", Shield = "shield" }
local MOVER_LABEL = { Text = "Text Reminders", Bar = "Bar Reminders", Icon = "Icon Reminders",
    Circle = "Circle Reminders", Power = "Encounter Power Bar", Shield = "Boss Shield Bar" }
local MOVER_SWITCH = { Power = "powerBar", Shield = "shieldBar" }
local PREVIEW = {
    { text = "Personals", display = "Text", spellID = 871 },
    { text = "Stack on {cross}", display = "Text", offset = 1.5 },
    { text = "Breath", display = "Bar" },
    { text = "Dodge", display = "Bar", offset = 2 },
    { text = "Shield Wall", display = "Icon", spellID = 871 },
    { text = "Barkskin", display = "Icon", spellID = 22812, offset = 2 },
    { text = "Soak", display = "Circle" },
}
local SAMPLE = {
    Text = { textFontSize = 24, textIconSize = 24 },
    Bar = { barWidth = 300, barHeight = 24, barFontSize = 13 },
    Icon = { iconSize = 44, iconFontSize = 12, iconTimerSize = 16 },
    Circle = { circleSize = 56, circleFontSize = 12, circleTimerSize = 16 },
}

local root
local anchors, pools, active = {}, {}, {}
local unlocked = false
local previewTimer, editPanel

local Display = {}
RT.Display = Display

local function Plain(text)
    return (text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("{.-}", ""))
end

local function Marked(text)
    return (text:gsub("{(%w+)}", function(name)
        local index = MARKERS[name] or tonumber(name:match("^rt([1-8])$"))
        if index then return MARKER:format(index) end
    end))
end

local function Speak(text)
    if not S.Get("ttsOn") or text == "" then return end
    local voices = C_VoiceChat.GetTtsVoices()
    local voice = voices and voices[1] and voices[1].voiceID
    if not voice then return end
    C_VoiceChat.SpeakText(voice, text, S.Get("ttsRate"), FULL_VOLUME, true)
end

local function Count(n)
    if S.Get("countVoice") == "naowh" and n <= NAOWH_COUNT_MAX and C_AddOns.IsAddOnLoaded(NAOWH_MEDIA) then
        PlaySoundFile(NAOWH_NUMBER:format(n, ASIAN[GetLocale()] and "Asia" or ""), SOUND_CHANNEL)
    else
        Speak(tostring(n))
    end
end

local function Remaining(seconds, hide, decimals)
    if hide then return "" end
    if seconds <= 0 then return "0" end
    if seconds < DECIMALS_UNDER and decimals then return ("%.1f"):format(seconds) end
    return tostring(ceil(seconds))
end

local function SetTimer(f, text, format)
    if text == f.timer then return end
    f.timer = text
    f.time:SetFormattedText(format, text)
end

local function SoundPath(key)
    return key and UI.SoundPathFor(key)
end

function Display.PlaySound(key)
    UI._PlayLSMSound(SoundPath(key))
end

local function Get(style, key)
    local v = style and style[key]
    if v == nil then return S.Get(key) end
    return v
end

local build = {}

function build.Text(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.label = f:CreateFontString(nil, "OVERLAY")
    f.label:SetPoint("CENTER")
    f.time = f:CreateFontString(nil, "OVERLAY")
    f.time:SetPoint("LEFT", f.label, "RIGHT")
    -- Not inline in the words: a taller inline icon drops the words below the timer's line.
    f.icon = f:CreateTexture(nil, "OVERLAY")
    f.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    f.icon:SetPoint("RIGHT", f.label, "LEFT", -TEXT_ICON_GAP, 0)
    f.back = Parts.HudBackdrop(f)
    function f:Style(style)
        local size = Get(style, "textFontSize")
        self.iconSize = Get(style, "textIcon") and (Get(style, "textIconSize") or size)
        local height = math.max(size, self.iconSize or 0)
        self:SetSize(TEXT_WIDTH, height)
        Parts.HudFont(self.label, Get(style, "textFont"), size, Get(style, "textOutline"), Get(style, "textBackground"))
        Parts.HudFont(self.time, Get(style, "textFont"), size, Get(style, "textOutline"), Get(style, "textBackground"))
        self.back:SetMode(Get(style, "textBackground"))
        self.stepY = height + Get(style, "textSpacing")
        if self.iconSize then self.icon:SetSize(self.iconSize, self.iconSize) end
        self.placed = false
    end
    function f:Start(item, style)
        self.placed, self.timer = false, nil
        self.label:SetText(item.text)
        local c = item.ink or item.colour or Get(style, "textColor")
        self.label:SetTextColor(c.r, c.g, c.b, c.a or 1)
        self.time:SetTextColor(c.r, c.g, c.b, c.a or 1)
    end
    function f:Paint(item, left, style)
        if not self.placed then
            self.placed = true
            local shown = self.iconSize and item.icon and true or false
            self.icon:SetShown(shown)
            if shown then self.icon:SetTexture(item.icon) end
            self.label:SetPoint("CENTER", shown and (self.iconSize + TEXT_ICON_GAP) / 2 or 0, 0)
        end
        SetTimer(self, Remaining(left, item.hideTimer, Get(style, "textDecimals")), TEXT_TIMER)
    end
    return f
end

function build.Bar(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.back:SetAllPoints()
    ns.Border(f, BLACK)
    f.fill = CreateFrame("StatusBar", nil, f)
    f.fill:SetPoint("TOPLEFT")
    f.fill:SetPoint("BOTTOMRIGHT")
    f.spell = f:CreateTexture(nil, "ARTWORK")
    f.spell:SetPoint("TOPLEFT")
    f.spell:SetPoint("BOTTOMLEFT")
    f.spell:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    f.spell:Hide()
    f.name = f.fill:CreateFontString(nil, "OVERLAY")
    f.time = f.fill:CreateFontString(nil, "OVERLAY")
    f.time:SetPoint("RIGHT", -BAR_INSET, 0)
    f.ticks = {}
    function f:Style(style)
        local width = Get(style, "barWidth")
        self.barWidth, self.barHeight = width, Get(style, "barHeight")
        self.backColour = Get(style, "barBackColor")
        self:SetSize(width, Get(style, "barHeight"))
        self.fill:SetStatusBarTexture(UI.TexturePath(Get(style, "barTexture"), BAR_TEXTURE))
        local font, size, outline = Get(style, "barFont"), Get(style, "barFontSize"), Get(style, "barOutline")
        Parts.HudFont(self.name, font, size, outline)
        Parts.HudFont(self.time, font, size, outline)
        self.name:ClearAllPoints()
        self.name:SetPoint("LEFT", BAR_INSET + Get(style, "barTextX"), Get(style, "barTextY"))
        self.stepY = Get(style, "barHeight") + Get(style, "barSpacing")
    end
    function f:Start(item, style)
        local c = item.colour or Get(style, "barColor")
        local ink = item.ink or Get(style, "barTextColor")
        local back = self.backColour
        self.back:SetColorTexture(back.r, back.g, back.b, back.a or 1)
        self.fill:SetStatusBarColor(c.r, c.g, c.b, c.a or 1)
        self.fill:SetMinMaxValues(0, item.duration)
        self.name:SetTextColor(ink.r, ink.g, ink.b)
        self.time:SetTextColor(ink.r, ink.g, ink.b)
        self.name:SetText(item.text)
        self.timer = nil
        local iconWidth = item.icon and item.barIcon and self.barHeight or 0
        self.spell:SetShown(iconWidth > 0)
        if iconWidth > 0 then
            self.spell:SetTexture(item.icon)
            self.spell:SetWidth(iconWidth)
        end
        self.fill:SetPoint("TOPLEFT", iconWidth, 0)
        self.fillWidth = self.barWidth - iconWidth
        local ticks = item.ticks or {}
        for i = 1, math.max(#ticks, #self.ticks) do
            local tick = self.ticks[i]
            if not tick and ticks[i] then
                tick = self.fill:CreateTexture(nil, "OVERLAY")
                tick:SetColorTexture(1, 1, 1, TICK_ALPHA)
                tick:SetWidth(TICK_WIDTH)
                self.ticks[i] = tick
            end
            local at = ticks[i]
            tick:SetShown(at ~= nil and at < item.duration)
            if at then
                local x = self.fillWidth * at / item.duration
                tick:ClearAllPoints()
                tick:SetPoint("TOP", self.fill, "TOPLEFT", x, 0)
                tick:SetPoint("BOTTOM", self.fill, "BOTTOMLEFT", x, 0)
            end
        end
    end
    function f:Paint(item, left, style)
        self.fill:SetValue(left)
        SetTimer(self, Remaining(left, item.hideTimer, Get(style, "barDecimals")), TIMER)
    end
    function f:Power(name, low, high, value)
        local c, ink, back = S.Get("barColor"), S.Get("barTextColor"), S.Get("barBackColor")
        self.back:SetColorTexture(back.r, back.g, back.b, back.a or 1)
        self.fill:SetStatusBarColor(c.r, c.g, c.b, c.a or 1)
        self.fill:SetMinMaxValues(low, high)
        self.fill:SetValue(value)
        self.name:SetTextColor(ink.r, ink.g, ink.b)
        self.time:SetTextColor(ink.r, ink.g, ink.b)
        self.name:SetText(name)
        self.time:SetFormattedText(POWER_TEXT, value, high)
    end
    return f
end

function build.Icon(parent)
    local f = CreateFrame("Frame", nil, parent)
    ns.Border(f, BLACK)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    f.swipe = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    f.swipe:SetAllPoints()
    f.swipe:SetHideCountdownNumbers(true)
    f.time = f.swipe:CreateFontString(nil, "OVERLAY")
    f.time:SetPoint("CENTER")
    f.name = f:CreateFontString(nil, "OVERLAY")
    function f:Style(style)
        local size = Get(style, "iconSize")
        self.name:ClearAllPoints()
        self.name:SetPoint("TOP", self, "BOTTOM", Get(style, "iconTextX"), Get(style, "iconTextY") - NAME_GAP)
        self:SetSize(size, size)
        local font, outline = Get(style, "iconFont"), Get(style, "iconOutline")
        Parts.HudFont(self.name, font, Get(style, "iconFontSize"), outline)
        Parts.HudFont(self.time, font, Get(style, "iconTimerSize"), outline)
        self.name:SetTextColor(RT.INK.r, RT.INK.g, RT.INK.b)
        self.time:SetShown(Get(style, "iconTimer"))
        self.showSwipe = Get(style, "iconSwipe")
        self.stepX = size + Get(style, "iconSpacing")
        self.stepY = size + Get(style, "iconSpacing") + Get(style, "iconFontSize") + NAME_GAP
    end
    function f:Start(item)
        self.icon:SetTexture(item.icon or QUESTION_MARK_ICON)
        self.swipe:SetDrawSwipe(self.showSwipe and not item.hideSwipe)
        self.swipe:SetCooldown(item.expires - item.duration, item.duration)
        self.name:SetText(item.text)
        if item.ink then self.name:SetTextColor(item.ink.r, item.ink.g, item.ink.b) end
        self.timer = nil
    end
    function f:Paint(item, left, style)
        SetTimer(self, Remaining(left, item.hideTimer, Get(style, "iconDecimals")), TIMER)
    end
    return f
end

function build.Circle(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.back:SetAllPoints()
    f.swipe = CreateFrame("Cooldown", nil, f)
    f.swipe:SetAllPoints()
    f.swipe:SetHideCountdownNumbers(true)
    f.swipe:SetDrawEdge(false)
    f.swipe:SetDrawBling(false)
    f.time = f.swipe:CreateFontString(nil, "OVERLAY")
    f.time:SetPoint("CENTER")
    f.name = f:CreateFontString(nil, "OVERLAY")
    function f:Style(style)
        self.name:ClearAllPoints()
        self.name:SetPoint("TOP", self, "BOTTOM", Get(style, "circleTextX"), Get(style, "circleTextY") - NAME_GAP)
        local size, shape = Get(style, "circleSize"), SHAPES[Get(style, "circleShape")] or SHAPES.ring
        self:SetSize(size, size)
        self.back:SetTexture(shape)
        local back = Get(style, "circleBackColor")
        self.back:SetVertexColor(back.r, back.g, back.b, back.a or 1)
        self.back:SetShown(Get(style, "circleBack"))
        self.swipe:SetSwipeTexture(shape)
        self.stepX, self.stepY = 0, 0
        local font, outline = Get(style, "circleFont"), Get(style, "circleOutline")
        Parts.HudFont(self.name, font, Get(style, "circleFontSize"), outline)
        Parts.HudFont(self.time, font, Get(style, "circleTimerSize"), outline)
        self.name:SetTextColor(RT.INK.r, RT.INK.g, RT.INK.b)
        self.time:SetShown(Get(style, "circleTimer"))
    end
    function f:Start(item, style)
        self.swipe:SetCooldown(item.expires - item.duration, item.duration)
        self.name:SetText(item.text)
        if item.ink then self.name:SetTextColor(item.ink.r, item.ink.g, item.ink.b) end
        local c = item.colour or Get(style, "circleColor")
        self.swipe:SetSwipeColor(c.r, c.g, c.b)
        self.timer = nil
    end
    function f:Paint(item, left, style)
        SetTimer(self, Remaining(left, item.hideTimer, Get(style, "circleDecimals")), TIMER)
    end
    return f
end

local function Grow(kind)
    return S.Get(PREFIX[kind] .. "Grow") or "down"
end

local function Place(kind)
    local anchor, list, grow = anchors[kind], active[kind], Grow(kind)
    for i = 1, #list do
        local f = list[i].frame
        local n = i - 1
        f:ClearAllPoints()
        if grow == "right" then
            f:SetPoint("TOPLEFT", anchor, "TOPLEFT", n * f.stepX, 0)
        elseif grow == "left" then
            f:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -n * f.stepX, 0)
        elseif grow == "up" then
            f:SetPoint("BOTTOM", anchor, "BOTTOM", 0, n * f.stepY)
        else
            f:SetPoint("TOP", anchor, "TOP", 0, -n * f.stepY)
        end
    end
end

local function Release(kind, index)
    local item = table.remove(active[kind], index)
    item.frame:Hide()
    table.insert(pools[kind], item.frame)
    Place(kind)
end

local function Busy()
    for i = 1, #KINDS do
        if #active[KINDS[i]] > 0 then return true end
    end
    return false
end

local function OnUpdate()
    local now = GetTime()
    for k = 1, #KINDS do
        local kind = KINDS[k]
        local list = active[kind]
        for i = #list, 1, -1 do
            local item = list[i]
            local left = item.expires - now
            -- Before the release, so a Play Sound After as long as the reminder still plays as it goes.
            if item.speakAt and left <= item.speakAt then
                item.speakAt = nil
                if item.sound then UI._PlayLSMSound(item.sound) else Speak(item.speech) end
            end
            if left <= 0 then
                Release(kind, i)
            else
                if item.countdown and left > 0 and left <= item.countdown then
                    local n = ceil(left)
                    if n ~= item.counted then
                        item.counted = n
                        Count(n)
                    end
                end
                item.frame:Paint(item, left)
            end
        end
    end
    if not Busy() then root:SetScript("OnUpdate", nil) end
end

local function AnchorSize(kind)
    if kind == "Text" then return TEXT_WIDTH, S.Get("textFontSize") end
    if kind == "Bar" or kind == "Power" or kind == "Shield" then return S.Get("barWidth"), S.Get("barHeight") end
    local size = S.Get(PREFIX[kind] .. "Size")
    return size, size
end

local function PlaceAnchor(kind)
    local anchor, pos = anchors[kind], S.Get(PREFIX[kind] .. "Pos")
    anchor:SetSize(AnchorSize(kind))
    anchor:ClearAllPoints()
    anchor:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
end

local function CloseEdit(kind)
    if editPanel and editPanel.kind == kind then editPanel:Hide() end
end

local function Build()
    if root then return end
    root = CreateFrame("Frame", nil, UIParent)
    root:SetFrameStrata("HIGH")
    for _, kind in ipairs(MOVERS) do
        local anchor = CreateFrame("Frame", nil, root)
        anchor:SetMovable(true)
        anchor:SetClampedToScreen(true)
        local key = PREFIX[kind] .. "Pos"
        local function Save(pos) S.Set(key, pos) end
        if kind == "Power" then
            anchor.mover = UI.AttachMover(anchor, MOVER_LABEL[kind], Save, RT.PAGE, POWER_CARD)
        elseif kind == "Shield" then
            anchor.mover = UI.AttachMover(anchor, MOVER_LABEL[kind], Save, RT.PAGE, SHIELD_CARD)
        else
            anchor.mover = UI.AttachMover(anchor, MOVER_LABEL[kind], Save, RT.PAGE)
            UI.SetMoverSettings(anchor.mover, function() Display.Edit(kind) end)
        end
        UI.SetMoverReminder(anchor.mover, function() CloseEdit(kind) end)
        anchors[kind], pools[kind], active[kind] = anchor, {}, {}
        PlaceAnchor(kind)
    end
end

local function Item(reminder, duration, quiet)
    local hasSpell = reminder.spellID ~= nil
    local spellName = hasSpell and C_Spell.GetSpellName(reminder.spellID)
    local shown = reminder.text or (S.Get("showSpellName") and spellName) or ""
    local item = {
        kind = reminder.display or (hasSpell and "Icon") or "Text",
        text = Marked(shown),
        icon = hasSpell and C_Spell.GetSpellTexture(reminder.spellID) or nil,
        duration = duration,
        expires = GetTime() + duration,
        hideTimer = reminder.hideTimer,
        hideSwipe = reminder.hideSwipe,
        ticks = reminder.ticks,
        barIcon = reminder.barIcon,
        colour = reminder.colour,
        ink = reminder.ink,
    }
    if quiet then return item end
    local tts = reminder.tts
    item.sound = SoundPath(reminder.sound)
    if tts or item.sound then
        item.speech = type(tts) == "string" and tts or Plain(reminder.text or spellName or "")
        item.speakAt = math.max(duration - (reminder.soundAfter or 0), 0)
    end
    if (reminder.countdown or 0) > 0 then item.countdown = reminder.countdown end
    return item
end

function Display.Show(reminder, duration, quiet)
    Build()
    local item = Item(reminder, duration, quiet)
    local kind = item.kind
    if kind == "Circle" and active.Circle[1] then Release(kind, 1) end
    local frame = table.remove(pools[kind]) or build[kind](anchors[kind])
    item.frame = frame
    table.insert(active[kind], item)
    frame:Style()
    frame:Start(item)
    frame:Paint(item, duration)
    frame:Show()
    Place(kind)
    root:SetScript("OnUpdate", OnUpdate)
end

function Display.PowerBar(kind)
    Build()
    local f = build.Bar(anchors[kind or "Power"])
    f:SetPoint("CENTER")
    return f
end

function Display.Clear()
    if not root then return end
    for _, kind in ipairs(KINDS) do
        for i = #active[kind], 1, -1 do Release(kind, i) end
    end
end

local function Restyle()
    if not root then return end
    for _, kind in ipairs(MOVERS) do
        PlaceAnchor(kind)
        for i = 1, #active[kind] do
            local item = active[kind][i]
            item.frame:Style()
            item.frame:Start(item)
        end
        Place(kind)
    end
end

function Display.Sample(holder, reminder, duration)
    holder.frames = holder.frames or {}
    local function Restart()
        local item = Item(reminder, duration, true)
        local kind = item.kind
        for k, frame in pairs(holder.frames) do frame:SetShown(k == kind) end
        local frame = holder.frames[kind] or build[kind](holder)
        holder.frames[kind] = frame
        item.frame = frame
        frame:Style(SAMPLE[kind])
        frame:Start(item, SAMPLE[kind])
        frame:ClearAllPoints()
        local below = (kind == "Icon" or kind == "Circle") and (frame.name:GetStringHeight() + NAME_GAP) / 2 or 0
        frame:SetPoint("CENTER", 0, below)
        frame:Show()
        holder.sample = item
    end
    Restart()
    holder:SetScript("OnUpdate", function()
        local item = holder.sample
        local left = item.expires - GetTime()
        if left <= 0 then return Restart() end
        item.frame:Paint(item, math.max(left, 0), SAMPLE[item.kind])
    end)
end

function Display.Anchor(kind)
    Build()
    return anchors[kind]
end

local function Preview()
    Display.Clear()
    for _, sample in ipairs(PREVIEW) do Display.Show(sample, PREVIEW_LOOP - (sample.offset or 0), true) end
end

local function ShowMovers()
    for _, kind in ipairs(MOVERS) do
        local switch = MOVER_SWITCH[kind]
        anchors[kind].mover:SetShown(unlocked and (not switch or S.Get(switch) == true))
    end
end

local function EditView(scroll)
    local holder = CreateFrame("Frame", nil, scroll)
    holder:SetHeight(1)
    return holder
end

local function Opaque()
    return 1
end

local function Span(frame)
    local left, right, scale = frame:GetLeft(), frame:GetRight(), frame:GetEffectiveScale()
    if left and right then return left * scale, right * scale end
end

local function PlaceEdit(anchor)
    editPanel:ClearAllPoints()
    local scale = editPanel:GetEffectiveScale()
    local anchorLeft, anchorRight = Span(anchor)
    if not anchorLeft then
        editPanel:SetPoint("TOPLEFT", anchor, "TOPRIGHT", EDIT_PANEL_GAP, 0)
        return
    end
    local left, right = anchorLeft, anchorRight
    local tag = UI.MoverTag(anchor.mover)
    if tag then
        local tagLeft, tagRight = Span(tag)
        if tagLeft then left, right = math.min(left, tagLeft), math.max(right, tagRight) end
    end
    local gap, width = EDIT_PANEL_GAP * scale, editPanel:GetWidth() * scale
    local screen = UIParent:GetRight() * UIParent:GetEffectiveScale()
    if right + gap + width <= screen or left - gap - width < 0 then
        editPanel:SetPoint("TOPLEFT", anchor, "TOPRIGHT", (right - anchorRight + gap) / scale, 0)
    else
        editPanel:SetPoint("TOPRIGHT", anchor, "TOPLEFT", (left - anchorLeft - gap) / scale, 0)
    end
end

function Display.Edit(kind)
    if not editPanel then
        editPanel = Parts.SidePanel({}, EditView, Opaque)
        editPanel:SetFrameStrata("FULLSCREEN_DIALOG")
    end
    if editPanel:IsShown() and editPanel.kind == kind then return editPanel:Hide() end
    editPanel.kind = kind
    editPanel.title:SetText(MOVER_LABEL[kind])
    local holder = editPanel.view
    local only = { all = {}, cards = { [RT.LOOKS_PAGE .. ":" .. PREFIX[kind]] = true } }
    holder:SetHeight(Settings.Render(holder, RT.LOOKS_PAGE, function(h) holder:SetHeight(h + UI.CONTENT_PAD) end,
        only))
    editPanel:SetHeight(EDIT_HEIGHT)
    PlaceEdit(anchors[kind])
    editPanel:Show()
end

function Display.IsUnlocked()
    return unlocked
end

local function Unlock()
    if unlocked or not RT.On() then return end
    Build()
    unlocked = true
    ShowMovers()
    Preview()
    previewTimer = C_Timer.NewTicker(PREVIEW_LOOP, Preview)
    RT.Fire("Unlocked", true)
end

function Display.Lock()
    if not unlocked then return end
    unlocked = false
    previewTimer:Cancel()
    ShowMovers()
    if editPanel then editPanel:Hide() end
    Display.Clear()
    RT.Fire("Unlocked", false)
end

local function OnSet(key)
    if key == "enabled" and not RT.On() then
        Display.Lock()
        Display.Clear()
    elseif key == "powerBar" or key == "shieldBar" then
        if unlocked then ShowMovers() end
    elseif key:find("^text") or key:find("^bar") or key:find("^icon") or key:find("^circle")
        or key:find("^power") or key:find("^shield") then
        Restyle()
    end
end

hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Restyle)
hooksecurefunc(ns, "ShowUnlockMode", Unlock)
hooksecurefunc(ns, "HideUnlockMode", function() Display.Lock() end)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if RT.On() then Build() end
end)
