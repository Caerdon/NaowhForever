-- MapPins.lua: every spot herbs and veins grow, chests spawn and the herbs and veins you have gathered, on the world
-- map, and noting each one as you gather it.
local ns = _G.NaowhForever

local T = ns.THEME
local G = ns.Glimmer
local S = G.Settings
local C, St = G.C, G.Style
local Spots, Target = G.Spots, G.Target
local OpenMap = ns.Shared.OpenMap

local TEMPLATE = "NaowhForeverGatheredPinTemplate"
local PIN_SCALE = 0.5
local PERCENT = 100
local LOOT_SOURCE_STRIDE = 2
local CELLS = 1000
local EMPTY = {}
local SPAWN_EVENTS = { "SKILL_LINES_CHANGED", "PLAYER_REGEN_ENABLED" }
local OWN_KEYS = { enabled = true, gatheredPins = true, spawnPins = true, gatheredPinSize = true, ore = true,
    herb = true, myProfessions = true, skillColors = true, oreColor = true, herbColor = true, chestSpots = true,
    chest = true, chestColor = true }
local TEXT_LINE = "%s (%d)"
local TEXT_COUNT = ns.L("Gathered %d times, last %s.")
local TEXT_WAYPOINT = ns.L("Click for a waypoint (again to remove it).")

local provider = CreateFromMixins(MapCanvasDataProviderMixin)
local added, events, lastGUID, pinSize
local spots, colors, icons, near = {}, {}, {}, {}

NaowhForeverGatheredPinMixin = CreateFromMixins(MapCanvasPinMixin)

function NaowhForeverGatheredPinMixin:ApplyCurrentScale()
    ns.Shared.ScalePin(self, PIN_SCALE)
end

local function Gathered()
    return G.On() and S.Get("gatheredPins")
end

local function Spawns()
    return G.On() and S.Get("spawnPins")
end

local function On()
    return Gathered() or Spawns() or Spots.Chests()
end

local function Redraw()
    if added and WorldMapFrame:IsShown() then provider:RefreshAllData() end
end

local function RingColor(id, kind)
    local c = colors[id]
    if not c then
        local tier = S.Get("skillColors") and Spots.Tier(id)
        c = tier and St.TIER_RGB[tier] or S.Get(kind .. "Color")
        colors[id] = c
    end
    return c
end

local function Icon(kind)
    local icon = icons[kind]
    if not icon then
        icon = C_Spell.GetSpellTexture(C.ICON_SPELL[kind])
        icons[kind] = icon
    end
    return icon
end

function NaowhForeverGatheredPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self.Icon:SetTexCoord(St.ICON_CROP, St.ICON_CROP_HIGH, St.ICON_CROP, St.ICON_CROP_HIGH)
end

function NaowhForeverGatheredPinMixin:CheckMouseButtonPassthrough() end

function NaowhForeverGatheredPinMixin:OnAcquired(id, spotX, spotY, x, y, mapID, entry)
    ns.Shared.PinClicks(self)
    local node = G.NODES[id]
    self.id, self.spotX, self.spotY, self.entry, self.node, self.mapID = id, spotX, spotY, entry, node, mapID
    self:SetSize(pinSize, pinSize)
    self.Icon:SetTexture(Icon(node[1]))
    local c = RingColor(id, node[1])
    self.Ring:SetVertexColor(c.r, c.g, c.b)
    self:SetPosition(x, y)
    self:ApplyCurrentScale()
end

function NaowhForeverGatheredPinMixin:OnMouseEnter()
    local entry, node = self.entry, self.node
    local m, soft = T.muted, T.accentSoft
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local name = ns.L(node[3])
    GameTooltip:SetText(node[1] == "chest" and name or TEXT_LINE:format(name, node[2]), 1, 1, 1)
    local tier = Spots.Tier(self.id)
    if tier then
        local c = St.TIER_RGB[tier]
        GameTooltip:AddLine(Target.TierText(node[1], node[2], tier), c.r, c.g, c.b)
    end
    if entry then GameTooltip:AddLine(TEXT_COUNT:format(entry.count, ns.Shared.Ago(entry.last)), m.r, m.g, m.b) end
    GameTooltip:AddLine(TEXT_WAYPOINT, soft.r, soft.g, soft.b)
    GameTooltip:Show()
end

function NaowhForeverGatheredPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

function NaowhForeverGatheredPinMixin:OnClick(button)
    if button ~= "LeftButton" then return end
    ns.ToggleWaypoint(ns.L(self.node[3]), self.mapID, self.spotX * PERCENT / C.SPOT_SCALE,
        self.spotY * PERCENT / C.SPOT_SCALE)
end

local function Cell(id, cellX, cellY)
    return (id * CELLS + cellX) * CELLS + cellY
end

local function NoteGathered(entry)
    local key = Cell(entry.id, math.floor(entry.x / C.SNAP), math.floor(entry.y / C.SNAP))
    local list = near[key]
    if not list then
        list = {}
        near[key] = list
    end
    list[#list + 1] = entry
end

local function NearGathered(id, x, y)
    local cellX, cellY = math.floor(x / C.SNAP), math.floor(y / C.SNAP)
    for dx = -1, 1 do
        for dy = -1, 1 do
            for _, entry in ipairs(near[Cell(id, cellX + dx, cellY + dy)] or EMPTY) do
                if (entry.x - x) ^ 2 + (entry.y - y) ^ 2 <= C.SNAP * C.SNAP then return true end
            end
        end
    end
    return false
end

local function AddGathered(map, mapID)
    for _, entry in pairs(Spots.Gathered(mapID) or EMPTY) do
        local node = G.NODES[entry.id]
        local x, y
        if node and S.Get(node[1]) then x, y = OpenMap.Spot(map, mapID, entry.x / C.SPOT_SCALE, entry.y / C.SPOT_SCALE) end
        if x then
            OpenMap.PlacePin(provider, map, mapID, x, y, TEMPLATE, entry.id, entry.x, entry.y, x, y, mapID, entry)
            NoteGathered(entry)
        end
    end
end

local function AddSpawns(map, mapID, gather, chests)
    local anyGathered = next(near) ~= nil
    for i = 1, Spots.ForMap(mapID, spots, gather, chests) do
        local at = i * 3
        local id, spotX, spotY = spots[at - 2], spots[at - 1], spots[at]
        local x, y = OpenMap.Spot(map, mapID, spotX / C.SPOT_SCALE, spotY / C.SPOT_SCALE)
        if x and not (anyGathered and NearGathered(id, spotX, spotY)) then
            OpenMap.PlacePin(provider, map, mapID, x, y, TEMPLATE, id, spotX, spotY, x, y, mapID)
        end
    end
end

function provider:RemoveAllData()
    OpenMap.ForgetPins(self)
    self:GetMap():RemoveAllPinsByTemplate(TEMPLATE)
end

function provider:RefreshAllData(_, entering)
    if not entering then self:RemoveAllData() end
    if not On() then return end
    wipe(colors)
    pinSize = S.Get("gatheredPinSize")
    local map = self:GetMap()
    local gathered = Gathered()
    local gather = Spawns() and (Spots.Wanted("ore") or Spots.Wanted("herb"))
    local chests = Spots.Chests()
    local spawns = (gather or chests) and Spots.Load()
    for _, mapID in ipairs(OpenMap.PinMaps(self, entering)) do
        wipe(near)
        if gathered then AddGathered(map, mapID) end
        if spawns then AddSpawns(map, mapID, gather, chests) end
    end
end

local function GatheredSource(...)
    for i = 1, select("#", ...), LOOT_SOURCE_STRIDE do
        local guid = select(i, ...)
        if G.Plain(guid) and type(guid) == "string" then
            local id = tonumber(guid:match(C.GUID_OBJECT))
            local node = id and G.NODES[id]
            if node and (node[1] == "ore" or node[1] == "herb") then return guid, id end
        end
    end
end

local function OnLoot()
    for slot = 1, GetNumLootItems() do
        local guid, id = GatheredSource(GetLootSourceInfo(slot))
        if guid then
            if guid ~= lastGUID then
                lastGUID = guid
                if Spots.Record(id) then Redraw() end
            end
            return
        end
    end
end

local function OnEvent(_, event)
    if event == "LOOT_READY" then
        OnLoot()
    elseif event ~= "PLAYER_REGEN_ENABLED" or not ns.GlimmerSpots then
        Redraw()
    end
end

local function Apply()
    if On() then
        if not added then
            OpenMap.AddPinProvider(WorldMapFrame, provider, On)
            added = true
        end
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", OnEvent)
        end
    end
    if events then
        events:UnregisterAllEvents()
        if Gathered() then events:RegisterEvent("LOOT_READY") end
        if Spawns() or Spots.Chests() then
            for _, event in ipairs(SPAWN_EVENTS) do events:RegisterEvent(event) end
        end
    end
    Redraw()
end

local function OnSet(key)
    if OWN_KEYS[key] then C_Timer.After(0, Apply) end
end

hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
