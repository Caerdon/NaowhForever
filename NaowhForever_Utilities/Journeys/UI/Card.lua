-- Card.lua: the Journey card: the journey you are on, a line a step with the time each takes.
local ns = _G.NaowhForever

local T = ns.THEME
local Jy = ns.Journeys
local S = Jy.Settings
local Guide = Jy.Guide
local Parts = ns.Shared.Parts
local St = ns.Shared.Style

local MEDIA = "Interface\\AddOns\\NaowhForever_Utilities\\Journeys\\Media\\"
local COG = ns.UI.COGS_ICON
local CROSS = ns.MEDIA .. "cross"
local PLAY = ns.MEDIA .. "play"
local SETTINGS_PAGE = "Journeys/Settings"
local PLACE = { point = "RIGHT", relPoint = "RIGHT", x = -260, y = 40 }
local EDGE = { down = "TOP", up = "BOTTOM" }
local TOWARD = { down = 1, up = -1 }
local MOVER_GROW = { down = "DOWN", up = "UP" }
local SIDE = { TOPLEFT = "LEFT", TOP = "", TOPRIGHT = "RIGHT", LEFT = "LEFT", CENTER = "", RIGHT = "RIGHT",
    BOTTOMLEFT = "LEFT", BOTTOM = "", BOTTOMRIGHT = "RIGHT" }
local RISE = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 0, CENTER = 0, RIGHT = 0,
    BOTTOMLEFT = -1, BOTTOM = -1, BOTTOMRIGHT = -1 }
local MODE_ICON = { walk = "walk", fly = "fly", ship = "ship", tram = "tram", portal = "portal", hearth = "hearth",
    teleport = "teleport", lift = "lift" }
local CARD_W, PAD, HEADER_H, STRIP_H = 280, 12, 34, 2
local SEG_H, SEG_GAP, SEG_BELOW = 3, 3, 6
local CAST_GAP = 10
local ROW_H, ROW_ICON, ROW_GAP, EDGE_W = 30, 16, 9, 2
local FOOT = 4
local HEAD_LINE_LIFT = 2
local TITLE_SIZE, TOTAL_SIZE, ROW_SIZE, TIME_SIZE, WAIT_SIZE = 15, 16, 13, 12, 11
local BUTTON_GAP = 6
local CURRENT_SEG = 0.5
local HIGHLIGHT_ALPHA = 0.35
local MINUTE = 60
local PREVIEW_STEP = 0.15
local TEXT_TIME = "%d:%02d"
local TEXT_WAIT = ns.L("wait %s")
local TEXT_DEPARTS = ns.L("departs %s")
local DEPART_CLOCK = "%H:%M"
local TEXT_COG = ns.L("Journey settings")
local TEXT_CLOSE = ns.L("Stop the journey")
local TEXT_RESUME = ns.L("Resume the journey")
local TEXT_FORGET = ns.L("Close")
local TEXT_NAME = "Journey Card"

local card
local rows, segs = {}, {}
local segH = SEG_H
local preview, previewRows, previewTotal

local function On()
    return Jy.On() and S.Get("card")
end

local function Clock(seconds)
    seconds = math.floor(seconds + 0.5)
    return TEXT_TIME:format(math.floor(seconds / MINUTE), seconds % MINUTE)
end

local function SavePosition(point, relPoint, x, y)
    S.Set("cardPos", { point = point, relPoint = relPoint, x = x, y = y, h = card:GetHeight() })
end

local function Place()
    local pos = S.Get("cardPos")
    if type(pos) ~= "table" or type(pos.point) ~= "string" then pos = PLACE end
    local grow = S.Get("cardGrow")
    local point, y, edge = pos.point, pos.y, EDGE[grow]
    if edge then
        point = edge .. SIDE[pos.point]
        y = y + (TOWARD[grow] - RISE[pos.point]) * (pos.h or HEADER_H) / 2
    end
    card:ClearAllPoints()
    card:SetPoint(point, UIParent, pos.relPoint, pos.x, y)
    ns.UI.SetMoverGrow(card.mover, MOVER_GROW[grow])
end

local function DragStop(frame)
    frame:StopMovingOrSizing()
    local point, _, relPoint, x, y = frame:GetPoint(1)
    SavePosition(point, relPoint, x, y)
    Place()
end

local function Paint()
    card.backdrop.fill:SetAlpha(S.Get("cardAlpha") * St.HUD_CARD_ALPHA)
end

local function OpenSettings()
    ns.OpenOptionsWindow(SETTINGS_PAGE)
    ns.UI.GoToSetting(SETTINGS_PAGE, nil, SETTINGS_PAGE .. ":card")
end

local function Close()
    if Guide.Current() then return ns.ClearWaypoint() end
    Guide.Forget()
end

local function Header()
    local strip = ns.Solid(card, "ARTWORK", T.accent, 1)
    strip:SetPoint("TOPLEFT")
    strip:SetPoint("TOPRIGHT")
    strip:SetHeight(STRIP_H)
    if card.backdrop.art then strip:Hide() end
    if card.backdrop.art and segH == SEG_H then
        card.headLine = Parts.ForeverHeadLine(card)
        if card.headLine then
            card.headLine:SetPoint("TOPLEFT", PAD, -HEADER_H + HEAD_LINE_LIFT)
            card.headLine:SetPoint("TOPRIGHT", -PAD, -HEADER_H + HEAD_LINE_LIFT)
        end
    end
    card.close = Parts.IconButton(card, Close, CROSS, 0, TEXT_CLOSE)
    card.close:SetPoint("TOPRIGHT", -PAD / 2, -(HEADER_H - St.ACTION) / 2)
    card.cog = Parts.IconButton(card, OpenSettings, COG, 0, TEXT_COG)
    card.cog:SetPoint("RIGHT", card.close, "LEFT", -BUTTON_GAP, 0)
    card.resume = Parts.IconButton(card, Guide.Resume, PLAY, 0, TEXT_RESUME)
    card.resume:SetPoint("RIGHT", card.cog, "LEFT", -BUTTON_GAP, 0)
    card.resume:Hide()
    card.total = ns.Font(card, TOTAL_SIZE, nil, T.accent)
    card.total:SetPoint("RIGHT", card.cog, "LEFT", -BUTTON_GAP, 0)
    card.total:SetJustifyH("RIGHT")
    card.title = ns.Font(card, TITLE_SIZE)
    card.title:SetPoint("TOPLEFT", PAD, -(HEADER_H - TITLE_SIZE) / 2)
    card.title:SetPoint("RIGHT", card.total, "LEFT", -BUTTON_GAP, 0)
    card.title:SetJustifyH("LEFT")
    card.title:SetWordWrap(false)
end

local function CastSegment()
    local line = Parts.ProgressLine(card, St.FOREVER_CAST_BAR.h, true)
    if line.foreverArt then return { line = line } end
    line:Hide()
end

local function CastSteps()
    local first = CastSegment()
    if not first then return end
    segs[1] = first
    segH = St.FOREVER_CAST_BAR.h
end

local function Build()
    card = CreateFrame("Frame", nil, UIParent)
    card:SetSize(CARD_W, HEADER_H)
    card:SetFrameStrata("MEDIUM")
    card:SetClampedToScreen(true)
    card:EnableMouse(true)
    card:SetMovable(true)
    ns.AllowOffscreen(card)
    card:RegisterForDrag("LeftButton")
    card:SetScript("OnDragStart", card.StartMoving)
    card:SetScript("OnDragStop", DragStop)
    card.backdrop = Parts.HudBackdrop(card)
    if ns.foreverSkin then CastSteps() end
    Header()
    card.mover = ns.UI.AttachMover(card, TEXT_NAME, function(pos)
        SavePosition(pos.point, pos.relPoint, pos.x, pos.y)
    end, SETTINGS_PAGE, SETTINGS_PAGE .. ":card")
    card:SetScale(S.Get("cardScale"))
    Place()
    Paint()
    card:Hide()
end

local function Segment(i)
    local seg = segs[i]
    if seg then return seg end
    seg = segH ~= SEG_H and CastSegment()
        or { track = ns.Solid(card, "ARTWORK", T.line, 1), fill = ns.Solid(card, "OVERLAY", T.accent, 1) }
    segs[i] = seg
    return seg
end

local function PlaceCast(seg, i, width, lit)
    local line = seg.line
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + (i - 1) * (width + CAST_GAP), -HEADER_H)
    line:SetSize(width, segH)
    line:SetProgress(lit)
    line:Show()
end

local function PlaceFlat(seg, i, width, lit)
    seg.track:ClearAllPoints()
    seg.track:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + (i - 1) * (width + SEG_GAP), -HEADER_H)
    seg.track:SetSize(width, SEG_H)
    seg.track:Show()
    seg.fill:ClearAllPoints()
    seg.fill:SetPoint("TOPLEFT", seg.track, "TOPLEFT")
    seg.fill:SetSize(math.max(width * lit, 0.001), SEG_H)
    seg.fill:SetShown(lit > 0)
end

local function HideSegment(seg)
    if seg.line then return seg.line:Hide() end
    seg.track:Hide()
    seg.fill:Hide()
end

local function Segments(done, total)
    local gap = segH == SEG_H and SEG_GAP or CAST_GAP
    local width = (CARD_W - PAD * 2 - gap * (total - 1)) / total
    for i = 1, total do
        local seg = Segment(i)
        local lit = i <= done and 1 or i == done + 1 and CURRENT_SEG or 0
        if seg.line then PlaceCast(seg, i, width, lit) else PlaceFlat(seg, i, width, lit) end
    end
    for i = total + 1, #segs do HideSegment(segs[i]) end
end

local function Row(i)
    local row = rows[i]
    if row then return row end
    row = CreateFrame("Frame", nil, card)
    row:SetHeight(ROW_H)
    row.hi = ns.Solid(row, "BACKGROUND", T.line, HIGHLIGHT_ALPHA)
    row.hi:SetAllPoints()
    row.edge = ns.Solid(row, "ARTWORK", T.accent, 1)
    row.edge:SetPoint("TOPLEFT")
    row.edge:SetPoint("BOTTOMLEFT")
    row.edge:SetWidth(EDGE_W)
    if ns.foreverSkin then row.pick = Parts.ForeverRowPick(row) end
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_ICON, ROW_ICON)
    row.icon:SetPoint("LEFT", PAD, 0)
    row.time = ns.Font(row, TIME_SIZE)
    row.time:SetPoint("RIGHT", -PAD, 0)
    row.time:SetJustifyH("RIGHT")
    row.wait = ns.Font(row, WAIT_SIZE, nil, St.WARN_RGB)
    row.wait:SetJustifyH("RIGHT")
    row.text = ns.Font(row, ROW_SIZE)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    rows[i] = row
    return row
end

local function IconFor(leg)
    if leg.mode == "walk" and leg.kind == "goal" then return "goal" end
    return MODE_ICON[leg.mode] or "walk"
end

local function Fill(i, leg, current)
    local row = Row(i)
    local text = current and T.fg or T.muted
    local top = -(HEADER_H + segH + SEG_BELOW + (i - 1) * ROW_H)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", card, "TOPLEFT", 0, top)
    row:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, top)
    row.hi:SetShown(current and not row.pick)
    row.edge:SetShown(current and not row.pick)
    if row.pick then row.pick:SetShown(current) end
    local tint = current and T.accent or T.muted
    row.icon:SetTexture(MEDIA .. IconFor(leg))
    row.icon:SetVertexColor(tint.r, tint.g, tint.b)
    row.text:SetText(Guide.LegText(leg))
    row.text:SetTextColor(text.r, text.g, text.b)
    row.time:SetText(Clock(leg.seconds))
    row.time:SetTextColor(text.r, text.g, text.b)
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row.icon, "RIGHT", ROW_GAP, 0)
    row.wait:ClearAllPoints()
    if leg.departs or leg.wait and leg.wait > 0 then
        row.wait:SetText(leg.departs and TEXT_DEPARTS:format(date(DEPART_CLOCK, leg.departs))
            or TEXT_WAIT:format(Clock(leg.wait)))
        row.wait:SetPoint("RIGHT", row.time, "LEFT", -ROW_GAP, 0)
        row.wait:Show()
        row.text:SetPoint("RIGHT", row.wait, "LEFT", -ROW_GAP, 0)
    else
        row.wait:Hide()
        row.text:SetPoint("RIGHT", row.time, "LEFT", -ROW_GAP, 0)
    end
    row:Show()
end

local function Stopped(on)
    card.resume:SetShown(on)
    card.close.tip = on and TEXT_FORGET or TEXT_CLOSE
    card.total:ClearAllPoints()
    card.total:SetPoint("RIGHT", on and card.resume or card.cog, "LEFT", -BUTTON_GAP, 0)
    local text = on and T.muted or T.fg
    card.title:SetTextColor(text.r, text.g, text.b)
end

local function RenderStopped(journey)
    Stopped(true)
    card.title:SetText(journey.title)
    card.total:SetText("")
    for i = 1, #segs do HideSegment(segs[i]) end
    for i = 1, #rows do rows[i]:Hide() end
    card:SetHeight(HEADER_H)
end

local function Render(journey)
    Stopped(false)
    local legs = journey.plan and journey.plan.legs or {}
    local total = journey.done + #legs
    local shown = math.min(#legs, previewRows or #legs)
    card.title:SetText(journey.title)
    card.total:SetText(journey.plan and Clock(journey.plan.seconds) or "")
    Segments(journey.done, math.max(total, 1))
    for i = 1, shown do Fill(i, legs[i], i == 1) end
    for i = shown + 1, #rows do rows[i]:Hide() end
    card:SetHeight(HEADER_H + segH + SEG_BELOW + shown * ROW_H + FOOT)
end

local function Rides(journey)
    if not journey.plan then return false end
    for _, leg in ipairs(journey.plan.legs) do
        if leg.mode ~= "walk" then return true end
    end
    return false
end

local function Refresh()
    local journey = Guide.Current()
    local stopped = not journey and Guide.Stopped()
    if not (On() and (journey and Rides(journey) or stopped)) then
        if card and not card.mover:IsShown() then card:Hide() end
        return
    end
    if not card then Build() end
    if journey then Render(journey) else RenderStopped(stopped) end
    card:Show()
end

local function PreviewStep()
    previewRows = previewRows + 1
    if previewRows >= previewTotal then preview, previewRows = nil, nil end
    Refresh()
end

local function Preview()
    if preview then preview:Cancel() end
    preview, previewRows = nil, nil
    local journey = Guide.Current()
    previewTotal = journey and journey.plan and #journey.plan.legs or 0
    if not card:IsShown() or previewTotal == 0 then return end
    previewRows = 0
    Refresh()
    preview = C_Timer.NewTicker(PREVIEW_STEP, PreviewStep, previewTotal)
end

local function OnSet(key, value)
    if not card then return Refresh() end
    if key == "cardScale" then card:SetScale(value) end
    if key == "cardAlpha" then Paint() end
    if key == "cardGrow" then Place() end
    Refresh()
    if key == "cardGrow" then Preview() end
end

local function ShowMover()
    if not On() then return end
    if not card then Build() end
    card.mover:Show()
    card:Show()
end

local function HideMover()
    if not card then return end
    card.mover:Hide()
    Place()
    Refresh()
end

local function Apply()
    if card then Place() end
    Refresh()
end

Guide.OnChange(Refresh)
hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Apply)
hooksecurefunc(ns, "ShowUnlockMode", ShowMover)
hooksecurefunc(ns, "HideUnlockMode", HideMover)
