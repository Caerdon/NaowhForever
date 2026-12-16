-- GoldPerHourCard.lua: the Gold per Hour Box as a card: the rate, the session's clock and zone, what it earned and from what (LF.Card).
local ns = _G.NaowhForever

local S = ns.QoLSettings
local T = ns.THEME
local Parts, St = ns.Shared.Parts, ns.Shared.Style
local LF = ns.LootFeed

local PAD, UNIT_GAP, SECTION_GAP, ROW_GAP, COL_GAP = 8, 4, 6, 3, 16
local CONTROL_GAP, CONTROLS_INSET = 2, 6
local HERO_GROW, ROW_SHRINK, ROW_MIN = 8, 1, 9
local DESCENT_SHARE = 0.2
local MIN_W_PER_SIZE, WIDTH_STEP = 14, 8
local RULE_H, STRIPE_H, STRIPE_TOP = 1, 3, 4
local COPPER_PER_SILVER = 100
local ROUND = 0.5
local KEY_STRIPE = 1
local CLOCK_HOURS, CLOCK_MINUTES = "%d:%02d:%02d", "%d:%02d"
local MINUTE, HOUR = ns.QoLConstants.SECONDS_PER_MINUTE, ns.QoLConstants.SECONDS_PER_HOUR
local DOT, NONE = St.PLACE_DOT, "--"
local ROWS = { "earned", "money", "vendor", "ah", "quest", "looted", "kills" }

local TEXT_UNIT = ns.L("per hour")
local TEXT_LABELS = { earned = ns.L("Earned"), money = ns.L("Money looted"), vendor = ns.L("Vendor"),
    ah = ns.L("Potential AH"), quest = ns.L("Quest rewards"), looted = ns.L("Items looted"), kills = ns.L("Mobs killed") }
local TEXT_PAUSED = ns.L("Paused")
local TEXT_WAITING = ns.L("Press play to start")
local TEXT_READY = ns.L("Starts with your next loot or kill")
local PLAY_TIP, PLAY_HINT = ns.L("Start"), ns.L("Starts counting loot now.")
local PAUSE_TIP, PAUSE_HINT = ns.L("Pause"), ns.L("Stops the clock and the loot count.")
local RESET_TIP, RESET_HINT = ns.L("Reset"), ns.L("Starts the session again from zero.")
local HOURLY_TIP, HOURLY_HINT = ns.L("Per Hour"), ns.L("Shows each amount per hour.")
local SESSION_TIP, SESSION_HINT = ns.L("Per Session"), ns.L("Shows each amount for the whole session.")

local worthBy, qualities = {}, {}

local Card = {}
LF.Card = Card

local function Higher(a, b)
    return a > b
end

local function Clock(seconds)
    seconds = math.floor(seconds)
    local h, m, s = math.floor(seconds / HOUR), math.floor(seconds % HOUR / MINUTE), seconds % MINUTE
    if h > 0 then return CLOCK_HOURS:format(h, m, s) end
    return CLOCK_MINUTES:format(m, s)
end

local function Rounded(copper)
    if copper < COPPER_PER_SILVER * COPPER_PER_SILVER then return copper end
    return math.floor(copper / COPPER_PER_SILVER) * COPPER_PER_SILVER
end

local function SetText(fs, text)
    if fs.drawn == text then return end
    fs.drawn = text
    fs:SetText(text)
end

local function Controls(f)
    f.controls:SetShown(f.state ~= "running" or f.box:IsMouseOver())
end

local function CardLeave(f)
    if not f.box:IsMouseOver() then Controls(f) end
end

local function Latch(button)
    local c = button.latched and T.accent or T.muted
    button.icon:SetVertexColor(c.r, c.g, c.b)
end

local function ButtonLeave(button)
    CardLeave(button.card)
    if button.latched then Latch(button) end
end

local function HourlyClicked()
    S.Set("lootFeedPerHour", not S.Get("lootFeedPerHour"))
end

local function NewText(f, color)
    local fs = ns.Font(f, ROW_MIN, nil, color)
    f.texts[#f.texts + 1] = fs
    return fs
end

local function NewButton(f, texture, tip, hint, onClick)
    local button = Parts.BarButton(f.controls, texture, tip, hint, onClick)
    button.card = f
    button:HookScript("OnLeave", ButtonLeave)
    return button
end

function Card.New(box, onToggle, onReset)
    local f = CreateFrame("Frame", nil, box)
    f:SetPoint("TOPLEFT")
    f.box, f.texts = box, {}
    f.backdrop = Parts.HudBackdrop(f)
    f.rate = NewText(f, LF.GPH_RGB)
    f.rate:SetPoint("TOPLEFT", PAD, -PAD)
    f.unit = NewText(f, T.muted)
    f.unit:SetText(TEXT_UNIT)
    f.status = NewText(f, T.muted)
    f.rule = ns.Solid(f, "ARTWORK", T.line, 1)
    f.rule:SetHeight(RULE_H)
    f.rows = {}
    for _, key in ipairs(ROWS) do
        local row = { label = NewText(f, T.muted), value = NewText(f, key == "earned" and LF.GPH_RGB or T.fg) }
        row.label:SetText(TEXT_LABELS[key])
        row.value:SetJustifyH("RIGHT")
        f.rows[key] = row
    end
    f.stripe = CreateFrame("Frame", nil, f)
    f.stripe:SetHeight(STRIPE_H)
    f.stripe.track = ns.Solid(f.stripe, "BACKGROUND", T.line, 1)
    f.stripe.track:SetAllPoints()
    f.stripe.parts = {}

    f.controls = CreateFrame("Frame", nil, f)
    f.toggle = NewButton(f, St.PLAY, PLAY_TIP, PLAY_HINT, onToggle)
    f.toggle:SetPoint("LEFT")
    f.reset = NewButton(f, St.RESET, RESET_TIP, RESET_HINT, onReset)
    f.reset:SetPoint("LEFT", f.toggle, "RIGHT", CONTROL_GAP, 0)
    f.hourly = NewButton(f, St.CLOCK, HOURLY_TIP, HOURLY_HINT, HourlyClicked)
    f.hourly:SetPoint("LEFT", f.reset, "RIGHT", CONTROL_GAP, 0)
    f.controls:SetSize(f.toggle:GetWidth() + f.reset:GetWidth() + f.hourly:GetWidth() + 2 * CONTROL_GAP,
        f.toggle:GetHeight())
    box:HookScript("OnEnter", function() Controls(f) end)
    box:HookScript("OnLeave", function() CardLeave(f) end)
    return f
end

function Card.Style(f)
    local font, size = ns.UI.FontPath(S.Get("lootFeedFont")), S.Get("lootFeedFontSize")
    local outline = S.Get("lootFeedOutline")
    local flags = Parts.HudFlags(outline)
    local mode = f.backdrop:SetMode(S.Get("lootFeedStyle") == "none" and "none" or "card")
    local small = math.max(ROW_MIN, size - ROW_SHRINK)
    local hero = size + HERO_GROW
    f.rate:SetFont(font, hero, flags)
    f.unit:SetFont(font, small, flags)
    f.unit:ClearAllPoints()
    f.unit:SetPoint("BOTTOMLEFT", f.rate, "BOTTOMRIGHT", UNIT_GAP, (hero - small) * DESCENT_SHARE)
    f.status:SetFont(font, small, flags)
    for _, row in pairs(f.rows) do
        row.label:SetFont(font, small, flags)
        row.value:SetFont(font, small, flags)
    end
    local shadow = outline == "" and mode
    for i = 1, #f.texts do Parts.HudText(f.texts[i], shadow) end
    f.stripe.track:SetShown(mode == "card")
    f.controls:ClearAllPoints()
    f.controls:SetPoint("RIGHT", f, "TOPRIGHT", -CONTROLS_INSET, -(PAD + hero / 2))
    f.minW = size * MIN_W_PER_SIZE
    f.arranged, f.fitW = nil, nil
end

local function Arrange(f, key)
    if f.arranged == key then return end
    f.arranged, f.fitW = key, nil
    local y = PAD + math.max(f.rate:GetStringHeight(), f.controls:GetHeight())
    f.status:ClearAllPoints()
    f.status:SetPoint("TOPLEFT", PAD, -y)
    y = y + f.status:GetStringHeight() + SECTION_GAP
    f.rule:ClearAllPoints()
    f.rule:SetPoint("TOPLEFT", PAD, -y)
    f.rule:SetPoint("TOPRIGHT", -PAD, -y)
    y = y + RULE_H + SECTION_GAP
    for _, name in ipairs(ROWS) do
        local row = f.rows[name]
        row.label:SetShown(row.on)
        row.value:SetShown(row.on)
        if row.on then
            row.label:ClearAllPoints()
            row.label:SetPoint("TOPLEFT", PAD, -y)
            row.value:ClearAllPoints()
            row.value:SetPoint("TOPRIGHT", -PAD, -y)
            y = y + row.label:GetStringHeight() + ROW_GAP
        end
    end
    f.stripe:SetShown(f.striped)
    if f.striped then
        f.stripe:ClearAllPoints()
        f.stripe:SetPoint("TOPLEFT", PAD, -(y + STRIPE_TOP))
        f.stripe:SetPoint("TOPRIGHT", -PAD, -(y + STRIPE_TOP))
        y = y + STRIPE_TOP + STRIPE_H
    end
    f.height = math.ceil(y + PAD - ROW_GAP)
end

local function Fit(f)
    local w = math.max(f.minW, f.rate:GetStringWidth() + UNIT_GAP + f.unit:GetStringWidth()
        + COL_GAP + f.controls:GetWidth(), f.status:GetStringWidth())
    for _, row in pairs(f.rows) do
        if row.on then w = math.max(w, row.label:GetStringWidth() + COL_GAP + row.value:GetStringWidth()) end
    end
    w = math.max(w, f.fitW or 0)
    f.fitW = w
    f:SetSize(math.ceil(w / WIDTH_STEP) * WIDTH_STEP + 2 * PAD, f.height)
    f.box:SetSize(f:GetSize())
end

local function Stripe(f, order)
    wipe(worthBy)
    wipe(qualities)
    local total = 0
    for _, entry in ipairs(order) do
        local quality = entry.quality
        if quality and entry.worth > 0 then
            if not worthBy[quality] then qualities[#qualities + 1] = quality end
            worthBy[quality] = (worthBy[quality] or 0) + entry.worth
            total = total + entry.worth
        end
    end
    table.sort(qualities, Higher)
    local stripe, parts = f.stripe, f.stripe.parts
    local width, x = f:GetWidth() - 2 * PAD, 0
    for i, quality in ipairs(qualities) do
        local part = parts[i] or stripe:CreateTexture(nil, "ARTWORK")
        parts[i] = part
        local r, g, b = C_Item.GetItemQualityColor(quality)
        part:SetColorTexture(r, g, b, 1)
        local w = i == #qualities and width - x
            or math.min(math.floor(width * worthBy[quality] / total + ROUND), width - x)
        part:ClearAllPoints()
        part:SetPoint("TOPLEFT", x, 0)
        part:SetSize(math.max(w, 1), STRIPE_H)
        part:Show()
        x = x + w
    end
    for i = #qualities + 1, #parts do parts[i]:Hide() end
end

local function Per(amount, elapsed, hourly)
    return hourly and LF.Rate(amount, elapsed) or amount
end

local function Row(f, name, value, shown)
    local row = f.rows[name]
    row.on = shown
    if shown then SetText(row.value, value) end
end

function Card.Paint(f, state, per, elapsed, value, session, zone)
    if f.state ~= state then
        f.state = state
        local running = state == "running"
        f.toggle.icon:SetTexture(running and St.PAUSE or St.PLAY)
        f.toggle.tip = running and PAUSE_TIP or PLAY_TIP
        f.toggle.hint = running and PAUSE_HINT or PLAY_HINT
        local c = running and LF.GPH_RGB or T.muted
        f.rate:SetTextColor(c.r, c.g, c.b)
    end
    SetText(f.rate, per > 0 and Parts.Coins(Rounded(per)) or NONE)
    local status
    if state == "waiting" then
        status = TEXT_WAITING
    elseif state == "ready" then
        status = TEXT_READY
    else
        local where = state == "paused" and TEXT_PAUSED or zone
        status = where and where ~= "" and where .. DOT .. Clock(elapsed) or Clock(elapsed)
    end
    SetText(f.status, status)
    local looted = 0
    for _, entry in ipairs(session.order) do looted = looted + entry.count end
    local hourly = S.Get("lootFeedPerHour")
    local button = f.hourly
    if button.latched ~= hourly then
        button.latched = hourly
        button.tip = hourly and SESSION_TIP or HOURLY_TIP
        button.hint = hourly and SESSION_HINT or HOURLY_HINT
        if button:IsMouseOver() then
            if GameTooltip:IsOwned(button) then button:GetScript("OnEnter")(button) end
        else
            Latch(button)
        end
    end
    local ah = value - session.money - session.quest - session.junk
    Row(f, "earned", Parts.Coins(value), not hourly)
    Row(f, "money", Parts.Coins(Per(session.money, elapsed, hourly)), true)
    Row(f, "vendor", Parts.Coins(Per(session.junk, elapsed, hourly)), true)
    Row(f, "ah", Parts.Coins(Per(ah, elapsed, hourly)), true)
    Row(f, "quest", Parts.Coins(Per(session.quest, elapsed, hourly)), session.quest > 0)
    Row(f, "looted", BreakUpLargeNumbers(Per(looted, elapsed, hourly)), looted > 0)
    Row(f, "kills", BreakUpLargeNumbers(Per(session.kills, elapsed, hourly)), session.kills > 0)
    f.striped = #session.order > 0
    local key = f.striped and KEY_STRIPE or 0
    for i, name in ipairs(ROWS) do
        if f.rows[name].on then key = key + 2 ^ i end
    end
    Arrange(f, key)
    Fit(f)
    if f.striped then Stripe(f, session.order) end
    Controls(f)
end
