-- Bags.lua: Bag Marks, the slot marks on your bags' items, the game's, EllesmereUI's, Baganator's or Bagnon's.
local ns = _G.NaowhForever

local GetContainerItemID = C_Container.GetContainerItemID
local GetContainerItemLink = C_Container.GetContainerItemLink
local GetDetailedItemLevelInfo = C_Item.GetDetailedItemLevelInfo
local GetItemQualityByID = C_Item.GetItemQualityByID
local GetTime = GetTime

local S = ns.QoLSettings
local B = ns.BiS
local Shared = ns.Shared
local Items, Parts, Bags = Shared.Items, Shared.Parts, Shared.Bags
local SW = ns.StatWeights

local OVERLAY = "NaowhForever"
local WIDGET = "NaowhForeverBagMarks"
local TEXT_BAGANATOR = ns.L("Naowh Forever Marks")
local BAGANATOR_CORNER = { corner = "top_left", priority = 1 }
local PLAIN_QUALITY = 1
local PLAIN_LEVEL_RGB = { r = 1, g = 0.82, b = 0 }
local BIND_GAP = 1
local RANK_GAP = 2
local FOREVER_KIND = B.C.FOREVER_KIND
local SETTINGS = { enabled = true, bis = true, bisBagMarks = true, bisSetMarks = true }

local sets = {}
local ellesmere = {}
local held = {}
local bagnon = {}
local baganator, bagnonHooked
local installed, registered = false, false
local weights, power, readAt
local setItems, setWatch

local function On()
    return B.On() and S.Get("bisBagMarks") == true
end

local function Marks(button, over)
    local set = sets[button]
    if not set then
        set = Parts.ItemMarks(over, button:GetHeight())
        sets[button] = set
    end
    return set
end

local function Weights()
    local now = GetTime()
    if now ~= readAt then
        readAt = now
        local key = SW.ActiveSpec()
        weights = key and SW.For(key)
        power = weights and SW.Power(weights)
    end
    return weights, power
end

local function InSet(id)
    if not S.Get("bisSetMarks") then return false end
    if not setItems then
        setItems = {}
        for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
            for _, item in pairs(C_EquipmentSet.GetItemIDs(setID)) do
                if item > 0 then setItems[item] = true end
            end
        end
    end
    return setItems[id] == true
end

local function PaintLevel(set, id)
    local quality = GetItemQualityByID(id)
    local c = quality and quality > PLAIN_QUALITY and ITEM_QUALITY_COLORS[quality] or PLAIN_LEVEL_RGB
    set.level:SetTextColor(c.r, c.g, c.b)
end

local function Paint(set, id, link)
    if not id then
        set:Hide()
        return false
    end
    set:Show()
    local gear = Items.SlotsFor(id) ~= nil
    local level = gear and GetDetailedItemLevelInfo(link or id) or nil
    local upgrade = gear and SW.BestGain(id, link, Weights()) ~= nil
    local shown = Parts.PaintItemMarks(set, level, ns.IsBisItem(id), Parts.IsForever(FOREVER_KIND, id), upgrade,
        gear and InSet(id))
    if shown then PaintLevel(set, id) end
    return shown
end

local function Place(set, width, bind, arrow)
    local left = Parts.MARK_IN + (bind and bind:GetStringWidth() + BIND_GAP or 0)
    local right = Parts.MARK_IN + (arrow and arrow:GetWidth() or 0)
    local fits = left + set.rank:GetStringWidth() + RANK_GAP + set.level:GetStringWidth() + right <= width
    local line = set.rank:GetStringHeight()
    local topLeft = set.forever:IsShown() or (set.gearMark ~= nil and set.gearMark:IsShown())
    local liftLevel = not fits and topLeft and not bind and not arrow and not set.up:IsShown()
    set.level:ClearAllPoints()
    if arrow then
        set.level:SetPoint("RIGHT", arrow, "LEFT")
    else
        set.level:SetPoint("BOTTOMRIGHT", -Parts.MARK_IN, Parts.MARK_IN + (liftLevel and line or 0))
    end
    set.rank:ClearAllPoints()
    if fits and bind then
        set.rank:SetPoint("LEFT", bind, "RIGHT", BIND_GAP, 0)
    else
        set.rank:SetPoint("BOTTOMLEFT", Parts.MARK_IN, Parts.MARK_IN + ((fits or liftLevel) and 0 or line))
    end
end

local function GameBag(frame)
    if not On() then return end
    for _, button in frame:EnumerateValidItems() do
        local bag, slot = button:GetBagID(), button:GetID()
        local id = GetContainerItemID(bag, slot)
        local set = sets[button] or (id and Marks(button, button))
        if set then
            Paint(set, id, id and GetContainerItemLink(bag, slot))
            Place(set, button:GetWidth())
        end
    end
end

local function Corners(set, button)
    local bind = button.BindTypeText
    local word = bind and bind:GetText()
    local arrow = button.UpgradeIcon
    Place(set, button:GetWidth(), word and word ~= "" and bind or nil, arrow and arrow:IsShown() and arrow or nil)
end

local function TheirLevel(button, alpha)
    if button.ItemLevelText then button.ItemLevelText:SetAlpha(alpha) end
end

local function EllesmereSlot(button, data)
    local info = data.info
    local id = info and info.itemID
    local set = sets[button]
    if not set then
        if not id then return end
        set = Marks(button, button._textOverlay or button)
        ellesmere[button] = true
    end
    local shown = Paint(set, id, data.itemLink)
    if not id then return end
    Corners(set, button)
    TheirLevel(button, shown and 0 or 1)
end

local function BaganatorInit(button)
    local anchor = CreateFrame("Frame", nil, button)
    held[anchor] = button
    Marks(button, anchor):SetAllPoints(button)
    anchor:Hide()
    return anchor
end

local function BaganatorSlot(anchor, details)
    local set = sets[held[anchor]]
    if not set or not On() then
        if set then set:Hide() end
        anchor:Hide()
        return false
    end
    local id = details and details.itemID
    Paint(set, id, id and details.itemLink)
    Place(set, held[anchor]:GetWidth())
    anchor:SetShown(id ~= nil)
    return false
end

local function BagnonSlot(button)
    if not On() then return end
    local info = button.info
    local id = info and info.itemID
    local set = sets[button]
    if not set then
        if not id then return end
        set = Marks(button, button)
        bagnon[button] = true
    end
    Paint(set, id, info.hyperlink)
    Place(set, button:GetWidth())
end

local function RepaintBagnon()
    for button in pairs(bagnon) do
        if button:GetParent().frame == button.frame and button:IsVisible() then BagnonSlot(button) end
    end
end

local function RefreshBaganator()
    if baganator then baganator.RequestItemButtonsRefresh() end
end

local function Repaint()
    Bags.RepaintGame(GameBag)
    if registered then Bags.RefreshEllesmere() end
    RefreshBaganator()
    RepaintBagnon()
end

local function ListChanged()
    if On() then Repaint() end
end

local function Install()
    installed = true
    Bags.OnGameUpdate(GameBag)
    B.OnListChange(ListChanged)
end

local function Release()
    for button, set in pairs(sets) do
        set:Hide()
        if ellesmere[button] then TheirLevel(button, 1) end
    end
    RefreshBaganator()
end

local function RegisterBaganator(on)
    if baganator or not on then return end
    local api = Bags.Baganator()
    if not api then return end
    baganator = api
    api.RegisterCornerWidget(TEXT_BAGANATOR, WIDGET, BaganatorSlot, BaganatorInit, BAGANATOR_CORNER, true)
end

local function HookBagnon(on)
    if bagnonHooked or not on then return end
    local addon = Bags.Bagnon()
    if not addon then return end
    bagnonHooked = true
    hooksecurefunc(addon.Item, "UpdateSecondary", BagnonSlot)
end

local function Register(on)
    local bags = Bags.Ellesmere()
    if not bags or on == registered then return end
    registered = on
    if on then
        bags.RegisterItemOverlayIcon(OVERLAY, EllesmereSlot)
    else
        bags.UnregisterItemOverlayIcon(OVERLAY)
    end
end

local function SetsChanged()
    setItems = nil
    if On() then Repaint() end
end

local function WatchSets(on)
    if on and not setWatch then
        setWatch = CreateFrame("Frame")
        setWatch:SetScript("OnEvent", SetsChanged)
    end
    if not setWatch then return end
    setItems = nil
    if on then
        setWatch:RegisterEvent("EQUIPMENT_SETS_CHANGED")
    else
        setWatch:UnregisterAllEvents()
    end
end

local function Apply()
    local on = On()
    if on and not installed then Install() end
    WatchSets(on and S.Get("bisSetMarks") == true)
    if not installed then return end
    Register(on)
    RegisterBaganator(on)
    HookBagnon(on)
    if on then return Repaint() end
    Release()
end

local function OnSetting(key)
    if SETTINGS[key] then Apply() end
end

S.OnChange(OnSetting)
ns.OnApply(Apply)
