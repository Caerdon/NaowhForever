-- Movers.lua: the HUD Editor's movers: a plate over each element, bound to it, its marks, and on Forever Edit Mode's selection look.
local ns = _G.NaowhForever
local T = ns.THEME
local UI = ns.UI
local H = ns.HudEditor

local placement = H.placement
local Grouped, Bounds, IsLocked = H.Grouped, H.Bounds, H.IsLocked
local Queue, Moved, ReapplyAll = H.Queue, H.Moved, H.ReapplyAll
local StopDrag, Refresh, PickTarget = H.StopDrag, H.Refresh, H.PickTarget
local AnchorOf, Capture, Filtered = H.AnchorOf, H.Capture, H.Filtered

local C = H.C
local LOCK_BADGE, LOCK_INSET = 12, 4
local MOVER_RAISE = 20
local MOVER_TEXT_SIZE = 12

local function DressEditMode(h)
    h._editDressed = true
    ns.Shared.Parts.ForeverSelection(h)
    h._fill:Hide()
    h._strip:Hide()
    h._border._frame:Hide()
end

local function PaintEditMode(item)
    local h = item.handle
    if not h._editDressed then
        if not (placement.active and h._strip) then return end
        DressEditMode(h)
    end
    ns.Shared.Parts.PaintForeverSelection(h, item.selected or item.dragging, item.hovered)
end

local function PaintMarks(item)
    if ns.foreverSkin then PaintEditMode(item) end
    local h = item.handle
    if h._lock then
        if not h._lockSet then
            h._lock:SetTexture(ns.Shared.Style.LOCK, nil, nil, "TRILINEAR")
            h._lock:SetVertexColor(T.fg.r, T.fg.g, T.fg.b, 1)
            h._lockSet = true
        end
        h._lock:SetShown(IsLocked(item))
    end
end

-- A faded element keeps the alpha its module last asked for, per frame, to give back when it shows again. Which
-- frames are faded is kept apart from their alphas: an alpha can be a secret value (Pet Tracker's is the pet's
-- health), only ever handed back to SetAlpha, never compared.
local function HoldFade(item, frame, alpha)
    if item.fadeAlpha and item.faded[frame] and not item.fading then
        item.fadeAlpha[frame] = alpha
        item.fading = true
        frame:SetAlpha(0)
        item.fading = nil
    end
end

-- Alpha animations don't go through SetAlpha, so a blink would show through: one playing as it fades is paused,
-- and one its module starts while it is faded is paused again, both played on when it shows.
local function Pause(item, group)
    if not group:IsPlaying() then return end
    group:Pause()
    for _, held in ipairs(item.paused) do
        if held == group then return end
    end
    item.paused[#item.paused + 1] = group
end

local function HoldPlay(item, group)
    if item.fadeAlpha and not item.fading then Pause(item, group) end
end

local function Frames(item)
    local frames = { item.frame }
    if item.extras then
        for _, frame in ipairs(item.extras()) do frames[#frames + 1] = frame end
    end
    return frames
end

local function Hook(item, frame)
    item.hooked = item.hooked or {}
    local hooked = item.hooked
    if not hooked[frame] then
        hooked[frame] = true
        hooksecurefunc(frame, "SetAlpha", function(_, alpha) HoldFade(item, frame, alpha) end)
    end
    for _, group in ipairs({ frame:GetAnimationGroups() }) do
        if not hooked[group] then
            hooked[group] = true
            hooksecurefunc(group, "Play", function() HoldPlay(item, group) end)
        end
    end
end

local function Fade(item, faded)
    if faded == (item.fadeAlpha ~= nil) then return end
    if not faded then
        local kept, frames = item.fadeAlpha, item.faded
        item.fadeAlpha, item.faded = nil, nil
        for frame in pairs(frames) do frame:SetAlpha(kept[frame]) end
        for _, group in ipairs(item.paused) do
            if group:IsPaused() then group:Play() end
        end
        item.paused = nil
        return
    end
    item.fadeAlpha, item.faded, item.paused = {}, {}, {}
    item.fading = true
    for _, frame in ipairs(Frames(item)) do
        Hook(item, frame)
        item.faded[frame] = true
        item.fadeAlpha[frame] = frame:GetAlpha()
        for _, group in ipairs({ frame:GetAnimationGroups() }) do Pause(item, group) end
        frame:SetAlpha(0)
    end
    item.fading = nil
    if item.onFaded then item.onFaded() end
end

local function Register(item)
    local old = placement.byLabel[item.label]
    if old then
        Fade(old, false)
        for i, other in ipairs(placement.items) do
            if other == old then table.remove(placement.items, i); break end
        end
    end
    placement.items[#placement.items + 1] = item
    placement.byLabel[item.label] = item
end

local function WatchFrame(item, frame, handle, label)
    frame:HookScript("OnSizeChanged", function() Queue(label, "size") end)
    handle:HookScript("OnSizeChanged", function() Queue(label, "size") end)
    hooksecurefunc(frame, "SetPoint", function()
        if not item.dragging then Queue(label) end
    end)
    hooksecurefunc(frame, "StartSizing", function() item.sizing = true end)
    hooksecurefunc(frame, "StopMovingOrSizing", function()
        item.sizing = nil
        C_Timer.After(0, function() Moved(item) end)
    end)
end

local function Clicked(item, handle, button)
    if not placement.active or InCombatLockdown() or item.dragging or item.dragged or Filtered(item) then return end
    if button ~= "LeftButton" then return end
    if placement.picking then
        PickTarget(item)
    elseif IsShiftKeyDown() then
        UI.SelectMover(handle, true)
    elseif placement.selected == item and not Grouped() then
        UI.ClearMoverSelection()
    else
        UI.SelectMover(handle)
    end
end

local function HandleScripts(item, handle)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnEnter", function()
        if not placement.active or Filtered(item) then return end
        item.hovered = true
        Refresh(item)
    end)
    handle:SetScript("OnLeave", function()
        item.hovered = false
        Refresh(item)
    end)
    handle:SetScript("OnMouseDown", function() item.dragged = nil end)
    handle:SetScript("OnMouseUp", function(_, button) Clicked(item, handle, button) end)
    handle:SetScript("OnDragStart", function() UI.StartMoverDrag(handle) end)
    handle:SetScript("OnDragStop", function() UI.StopMoverDrag(handle) end)
    handle:HookScript("OnHide", function()
        StopDrag(item)
        item.hovered = false
        if placement.selected == item then UI.ClearMoverSelection() end
        H.RefreshPanel()
    end)
    handle:HookScript("OnShow", function() H.RefreshPanel() end)
end

function UI.BindMover(handle, frame, label, onMoved, page, feature, ownAnchor)
    local item = { handle = handle, frame = frame, label = label, save = onMoved, page = page, feature = feature,
        ownAnchor = ownAnchor }
    item.baseLevel = handle:GetFrameLevel()
    handle._placement = item
    Register(item)
    WatchFrame(item, frame, handle, label)
    Queue(label, "size")
    HandleScripts(item, handle)
    Refresh(item)
    Fade(item, Filtered(item))
end

function UI.AttachMover(frame, label, onMoved, page, feature, ownAnchor)
    local mover = CreateFrame("Frame", nil, frame)
    mover:SetAllPoints()
    mover:SetFrameLevel(frame:GetFrameLevel() + MOVER_RAISE)
    mover._fill = ns.Solid(mover, "BACKGROUND", T.bg, C.MOVER_FILL)
    mover._fill:SetAllPoints()
    local strip = ns.Solid(mover, "ARTWORK", T.accent, 1)
    strip:SetPoint("TOPLEFT")
    strip:SetPoint("TOPRIGHT")
    strip:SetHeight(C.MOVER_STRIP)
    mover._strip = strip
    mover._border = ns.Border(mover, C.BLACK)
    local text = ns.Shared.Parts.HudText(ns.Font(mover, MOVER_TEXT_SIZE))
    text:SetPoint("CENTER", mover, "CENTER")
    text:SetText(ns.L(label))
    mover.text = text
    mover._lock = mover:CreateTexture(nil, "OVERLAY")
    mover._lock:SetSize(LOCK_BADGE, LOCK_BADGE)
    mover._lock:SetPoint("TOPRIGHT", -LOCK_INSET, -LOCK_INSET)
    mover._lock:Hide()
    UI.BindMover(mover, frame, label, onMoved, page, feature, ownAnchor)
    mover:Hide()
    return mover
end

function UI.SetMoverChoices(mover, choices)
    mover._placement.choices = choices
end

function UI.SetMoverSettings(mover, open)
    mover._placement.openSettings = open
end

-- Frames shown with an element but not inside it (the alerts beside the Alerts mover) fade with it.
function UI.SetMoverExtras(mover, extras)
    mover._placement.extras = extras
end

function UI.SetMoverReminder(mover, onFaded)
    local item = mover._placement
    item.reminder, item.onFaded = true, onFaded
    Fade(item, Filtered(item))
end

function UI.SetMoverFollows(mover, follows)
    mover._placement.follows = follows
end

function UI.SetMoverGrow(mover, grow)
    local item = mover._placement
    if item.grow == grow then return end
    local info = item.grow and not item.ownAnchor and AnchorOf(item.label)
    item.grow = grow
    if info then Capture(item, info) end
end

function UI.CenterPosition(frame)
    local l, r, t, b, ratio = Bounds(frame)
    if not l then return end
    local x = ((l + r) / 2 - UIParent:GetWidth() / 2) / ratio
    local y = ((t + b) / 2 - UIParent:GetHeight() / 2) / ratio
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", x, y)
    return { point = "CENTER", relPoint = "CENTER", x = x, y = y }
end

local function OnApplied()
    local db = ns.UnlockModeSettings.DB()
    db.anchors, db.snap = nil, nil
    C_Timer.After(0, ReapplyAll)
end

local function OnWatchEvent(_, event)
    if event == "PLAYER_LOGIN" then
        ns.OnApply(OnApplied)
    elseif event == "PLAYER_ENTERING_WORLD" or placement.parked then
        placement.parked = nil
        C_Timer.After(0, ReapplyAll)
    end
end

H.PaintMarks, H.PaintEditMode, H.Fade = PaintMarks, PaintEditMode, Fade

local watch = CreateFrame("Frame")
watch:RegisterEvent("PLAYER_LOGIN")
watch:RegisterEvent("PLAYER_ENTERING_WORLD")
watch:RegisterEvent("PLAYER_REGEN_ENABLED")
watch:SetScript("OnEvent", OnWatchEvent)
