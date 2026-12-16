-- LavaJumps.lua: Lava Jumps, a bar counting down to the next lava tick with the window to jump in, and a grade for each jump.
local ns = _G.NaowhForever

local GetTime = GetTime
local IsFalling = IsFalling
local IsInInstance = IsInInstance

local S = ns.QoLSettings
local T = ns.THEME
local UI = ns.UI
local Parts = ns.Shared.Parts
local St = ns.Shared.Style

local WOUND = "WOUND"
local SCHOOL_FIRE = 4
local MIN_GAP, MAX_GAP = 0.5, 3
local SAME_GAP = 0.15
local TICK_GRACE = 0.25
local AIRTIME, MIN_AIRTIME, MAX_AIRTIME = 0.6, 0.3, 1.5
local PERFECT_SHARE = 0.5
local MS = 1000
local LATENCY_WORLD = 4
local GRADE_SHOW = 1.5
local WIDTH, BAR_H = 240, 10
local GRADE_SIZE, GRADE_GAP = 20, 4
local WINDOW_ALPHA = 0.35
local DEFAULT_Y = 120
local SAMPLE_SHARE, SAMPLE_INTERVAL = 0.6, 2
local MOVER_LABEL = "Lava Jumps"
local SETTINGS_PAGE, SETTINGS_CARD = "QoL/Travel", "QoL/Travel:lavaJumps"
local TEXT_PERFECT, TEXT_OK, TEXT_MISS = ns.L("PERFECT"), ns.L("OK"), ns.L("MISS")

local frame, line, zone, grade, unlocked
local anchor, interval, pendingGap
local jumpAt, wasFalling, gradedAt, credited
local airtime = AIRTIME
local events = CreateFrame("Frame")

local function On()
    return S.Get("enabled") and S.Get("lavaJumps")
end

local function Latency()
    local world = select(LATENCY_WORLD, GetNetStats())
    return (world or 0) / MS
end

local function ShowGrade(text, color)
    grade:SetText(text)
    grade:SetTextColor(color.r, color.g, color.b, 1)
    gradedAt = GetTime()
end

local function PlaceZone(span)
    local lead = Latency()
    local left = math.min(lead / span, 1) * WIDTH
    local right = math.min((lead + airtime) / span, 1) * WIDTH
    zone:ClearAllPoints()
    zone:SetPoint("TOPLEFT", line, "TOPLEFT", left, 0)
    zone:SetPoint("BOTTOMLEFT", line, "BOTTOMLEFT", left, 0)
    zone:SetWidth(math.max(right - left, 1))
end

local function ShowSample()
    line:SetValue(SAMPLE_SHARE)
    PlaceZone(SAMPLE_INTERVAL)
    frame:Show()
end

local function Stop()
    anchor, interval, pendingGap, jumpAt, gradedAt, credited = nil, nil, nil, nil, nil, nil
    wasFalling = false
    if not frame then return end
    frame:SetScript("OnUpdate", nil)
    line:Stop()
    grade:SetText("")
    if unlocked then ShowSample() else frame:Hide() end
end

local function Due()
    return anchor + interval
end

local function Dodged()
    local finish = Due() - Latency()
    if jumpAt > finish + TICK_GRACE or jumpAt < finish - airtime - TICK_GRACE then
        Stop()
        return
    end
    local middle = finish - airtime / 2
    if math.abs(jumpAt - middle) <= airtime * PERFECT_SHARE / 2 then
        ShowGrade(TEXT_PERFECT, S.Get("lavaJumpsPerfectColor"))
    else
        ShowGrade(TEXT_OK, S.Get("lavaJumpsOkColor"))
    end
    anchor = Due()
    jumpAt = nil
    credited = true
    line:Run(anchor, interval)
end

local function OnUpdate()
    local now = GetTime()
    local falling = IsFalling()
    if falling and not wasFalling then
        jumpAt = now
    elseif wasFalling and not falling and jumpAt then
        local flown = now - jumpAt
        if flown >= MIN_AIRTIME and flown <= MAX_AIRTIME then
            airtime = flown
            PlaceZone(interval)
        end
    end
    wasFalling = falling
    if gradedAt and now - gradedAt > GRADE_SHOW then
        grade:SetText("")
        gradedAt = nil
    end
    if now < Due() + TICK_GRACE then return end
    if jumpAt and jumpAt > anchor then
        Dodged()
    else
        Stop()
    end
end

local function Learn(gap)
    if not interval then
        if not gap or gap < MIN_GAP or gap > MAX_GAP then
            pendingGap = nil
        elseif pendingGap and math.abs(gap - pendingGap) <= SAME_GAP then
            interval = gap
            pendingGap = nil
        else
            pendingGap = gap
        end
        return
    end
    if math.abs(gap - interval) <= SAME_GAP then
        interval = gap
        pendingGap = nil
    elseif pendingGap and math.abs(gap - pendingGap) <= SAME_GAP and gap >= MIN_GAP and gap <= MAX_GAP then
        interval = gap
        pendingGap = nil
    else
        pendingGap = gap
    end
end

local function OnTick()
    local now = GetTime()
    local running = interval ~= nil
    if running and now - anchor < MIN_GAP then
        if not credited then return end
        ShowGrade(TEXT_MISS, S.Get("lavaJumpsMissColor"))
        anchor, jumpAt, credited = now, nil, nil
        line:Run(anchor, interval)
        return
    end
    if running and jumpAt and jumpAt > anchor then ShowGrade(TEXT_MISS, S.Get("lavaJumpsMissColor")) end
    Learn(anchor and now - anchor)
    anchor = now
    jumpAt, credited = nil, nil
    if not interval then return end
    line:Run(anchor, interval)
    PlaceZone(interval)
    if not running then
        wasFalling = IsFalling()
        frame:SetScript("OnUpdate", OnUpdate)
        frame:Show()
    end
end

local function OnEvent(_, event, _, action, _, _, school)
    if event == "UNIT_COMBAT" then
        if action ~= WOUND or school ~= SCHOOL_FIRE then return end
        local _, kind = IsInInstance()
        if kind == "party" or kind == "raid" then OnTick() end
    else
        Stop()
    end
end

events:SetScript("OnEvent", OnEvent)

local function SavePosition(pos)
    S.Set("lavaJumpsPos", pos)
end

local function Build()
    frame = CreateFrame("Frame", "NaowhForeverLavaJumps", UIParent)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:SetSize(WIDTH, BAR_H + GRADE_SIZE + GRADE_GAP)
    line = Parts.TimerLine(frame, BAR_H)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    ns.Border(line, St.BORDER_RGB)
    local over = CreateFrame("Frame", nil, line)
    over:SetAllPoints()
    zone = ns.Solid(over, "OVERLAY", T.fg, WINDOW_ALPHA)
    grade = ns.Font(frame, GRADE_SIZE, "OUTLINE")
    grade:SetPoint("BOTTOM", line, "TOP", 0, GRADE_GAP)
    frame.mover = UI.AttachMover(frame, MOVER_LABEL, SavePosition, SETTINGS_PAGE, SETTINGS_CARD)
    frame:Hide()
end

local function Place()
    local pos = S.Get("lavaJumpsPos")
    frame:ClearAllPoints()
    if pos then
        frame:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULT_Y)
    end
end

local function Apply()
    events:UnregisterAllEvents()
    Stop()
    if not On() then
        if frame then frame:Hide() end
        return
    end
    if not frame then Build() end
    Place()
    line:Paint(T.accent)
    frame.mover:SetShown(unlocked == true)
    if unlocked then ShowSample() end
    events:RegisterUnitEvent("UNIT_COMBAT", "player")
    events:RegisterEvent("PLAYER_DEAD")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
end

local function OnSettingChanged(key)
    if key == "enabled" or (key:find("^lavaJumps") and key ~= "lavaJumpsPos") then Apply() end
end

hooksecurefunc(S, "Set", OnSettingChanged)
ns.OnApply(Apply)
hooksecurefunc(ns, "ShowUnlockMode", function()
    unlocked = On() == true
    Apply()
end)
hooksecurefunc(ns, "HideUnlockMode", function()
    unlocked = false
    Apply()
end)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)

local Settings = ns.Shared.Settings
local Group = Settings.Group

Settings.Page("QoL/Travel", S):Card({
    id = "lavaJumps", name = "Lava Jumps", order = 40, switch = "lavaJumps",
    help = "A bar counting down to the next lava tick, and a grade for each jump over it.",
    rows = {
        Group("Colors"),
        { key = "lavaJumpsPerfectColor", label = "Perfect Color", colour = true },
        { key = "lavaJumpsOkColor", label = "OK Color", colour = true },
        { key = "lavaJumpsMissColor", label = "Miss Color", colour = true },
    },
})
