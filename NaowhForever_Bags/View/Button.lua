-- Button.lua: one item button, made from the game's bag button so a click uses the item as the game's own would, with its marks, and which button an item was dragged from and to.
local ns = _G.NaowhForever

local GetContainerItemInfo = C_Container.GetContainerItemInfo
local GetContainerItemQuestInfo = C_Container.GetContainerItemQuestInfo

local B = ns.Bags
local S = B.Settings
local C = B.C
local T = ns.THEME
local St = ns.Shared.Style
local Items, Themes = B.Items, B.Themes

local TEMPLATE = "ContainerFrameItemButtonTemplate"
local NAME = "NaowhForeverBagsSlot%d_%d"
local SLOT_ALPHA = 0.6
local FREE_SIZE = 14
local MARK_LEVEL = 6
local TEXT_BOE = ns.L("BoE")
local PAD_KEYS = { PAD1 = "LeftButton", PAD3 = "RightButton" }
local PAD_HINTS = {
    { keys = { "DIRPAD" }, text = ns.L("Move") },
    { keys = { "PAD1" }, text = ns.L("Pick Up") },
    { keys = { "PAD3" }, text = ns.L("Use") },
    { keys = { "PAD4" }, text = ns.L("Menu") },
    { keys = { "PADLSHOULDER", "PADRSHOULDER" }, text = ns.L("Bags") },
    { keys = { "PAD2" }, text = ns.L("Back") },
}

local onMenu, onDrop, held

local Button = {}
B.Button = Button

local function Moved(button)
    local kind, itemID = GetCursorInfo()
    if kind == "item" then
        held = button.facts and button.facts.id == itemID and button or nil
        return
    end
    local from = held
    held = nil
    if from and from ~= button and onDrop and not IsModifierKeyDown() then onDrop(from, button) end
end

local function OnClick(button, mouse)
    if mouse == "RightButton" and IsAltKeyDown() and onMenu and button.facts then onMenu(button) end
    if mouse == "LeftButton" then Moved(button) end
end

local function PadMenu(button)
    if onMenu and button.facts then onMenu(button) end
end

function Button.OnMenu(fn)
    onMenu = fn
end

function Button.OnDrop(fn)
    onDrop = fn
end

local function Marks(button)
    local set = CreateFrame("Frame", nil, button)
    set:SetAllPoints()
    set:SetFrameLevel(button:GetFrameLevel() + MARK_LEVEL)
    set.level = ns.Font(set, C.MARK_SIZE, "OUTLINE", T.fg)
    set.level:SetPoint("BOTTOMRIGHT", -C.MARK_IN, C.MARK_IN)
    set.bind = ns.Font(set, C.MARK_SIZE, "OUTLINE", T.accent)
    set.bind:SetPoint("TOPLEFT", C.MARK_IN, -C.MARK_IN)
    set.bind:SetText(TEXT_BOE)
    set.junk = set:CreateTexture(nil, "OVERLAY")
    set.junk:SetAtlas(St.SCRAP_ATLAS)
    set.junk:SetSize(C.MARK_ICON, C.MARK_ICON)
    set.junk:SetPoint("TOPRIGHT", -C.MARK_IN, -C.MARK_IN)
    set.lock = set:CreateTexture(nil, "OVERLAY")
    set.lock:SetTexture(St.LOCK)
    set.lock:SetSize(C.MARK_ICON, C.MARK_ICON)
    set.lock:SetPoint("BOTTOMLEFT", C.MARK_IN, C.MARK_IN)
    return set
end

function Button.Theme(button)
    local c = Themes.Slot()
    button.bg:SetColorTexture(c.r, c.g, c.b, SLOT_ALPHA)
end

function Button.Size(button)
    local size = S.Get("slotSize")
    button:SetSize(size, size)
end

function Button.New(holder, bag, slot)
    local button = CreateFrame("ItemButton", NAME:format(bag, slot), holder, TEMPLATE)
    button:SetID(slot)
    button.bg = button:CreateTexture(nil, "BACKGROUND")
    button.bg:SetAllPoints()
    Button.Theme(button)
    button.padSecure, button.padHints, button.padMenu = PAD_KEYS, PAD_HINTS, PadMenu
    button.marks = Marks(button)
    button:HookScript("OnClick", OnClick)
    button:HookScript("OnDragStart", Moved)
    button:HookScript("OnReceiveDrag", Moved)
    Button.Size(button)
    return button
end

local function TheyDrawLevel()
    return ns.BiS ~= nil and ns.BiS.On() and ns.QoLSettings.Get("bisBagMarks") == true
end

local function TheyDrawJunk()
    return ns.ScrapMarker ~= nil and ns.ScrapMarker.On() and ns.QoLSettings.Get("scrapMarkerShow") == true
end

function Button.Mark(button, f)
    local set = button.marks
    if not f then return set:Hide() end
    set:Show()
    local level = S.Get("markLevel") and f.ilvl and f.ilvl > 1 and not TheyDrawLevel()
    set.level:SetText(level and f.ilvl or "")
    if level then
        local c = f.quality and ITEM_QUALITY_COLORS[f.quality] or T.fg
        set.level:SetTextColor(c.r, c.g, c.b)
    end
    set.bind:SetShown(S.Get("markBound") and f.boe == true)
    set.junk:SetShown(S.Get("markJunk") and f.junk == true and not TheyDrawJunk())
    set.lock:SetShown(S.Get("markLock") and f.locked == true)
end

function Button.Draw(button)
    local bag, slot = button:GetParent():GetID(), button:GetID()
    local info = GetContainerItemInfo(bag, slot)
    local quality = info and info.quality
    SetItemButtonTexture(button, info and info.iconFileID)
    SetItemButtonCount(button, info and info.stackCount or 0)
    SetItemButtonDesaturated(button, info and info.isLocked)
    button:SetItemButtonQuality(quality, info and info.hyperlink)
    button:UpdateCooldown(info ~= nil)
    button:UpdateNewItem(quality)
    button:UpdateJunkItem(quality, info and info.hasNoValue)
    local quest = info and GetContainerItemQuestInfo(bag, slot)
    button:UpdateQuestItem(quest and quest.isQuestItem, quest and quest.questID, quest and quest.isActive)
    button.facts = info and Items.Facts(bag, slot) or nil
    Button.Mark(button, button.facts)
    return info ~= nil
end

function Button.Free(button, n)
    local text = button.freeText
    if not n then
        if text then text:Hide() end
        return
    end
    if not text then
        text = ns.Font(button, FREE_SIZE, "OUTLINE", T.muted)
        text:SetPoint("CENTER")
        button.freeText = text
    end
    text:SetText(n)
    text:Show()
end

function Button.Dim(button, dim)
    button:SetAlpha(dim and (Themes.Dim() or C.DIM_ALPHA) or 1)
end

function Button.Cooldown(button)
    button:UpdateCooldown(button:HasItem())
end

function Button.Locked(button)
    local info = GetContainerItemInfo(button:GetParent():GetID(), button:GetID())
    SetItemButtonDesaturated(button, info and info.isLocked)
end
