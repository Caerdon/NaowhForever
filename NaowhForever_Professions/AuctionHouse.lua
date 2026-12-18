-- AuctionHouse.lua: whether the auction house is open, the edge its side panels sit beside, searching it for an item, and Shift- or Ctrl-click on an item.
local ns = _G.NaowhForever

local P = ns.Professions
local S = P.Settings
local ItemName = P.Recipes.ItemName

local edge
local sides = {}

local function PointEdge()
    local window = ns.MarketAuctionWindow and ns.MarketAuctionWindow() or _G.AuctionHouseFrame
    edge:ClearAllPoints()
    edge:SetPoint("TOPLEFT", window, "TOPRIGHT")
end

local function Edge(panel)
    if not edge then
        edge = CreateFrame("Frame", nil, UIParent)
        edge:SetSize(1, 1)
    end
    PointEdge()
    if panel then sides[panel] = true end
    return edge
end

function ns.AuctionWindowChanged()
    if edge then PointEdge() end
end

function ns.AuctionSideRight()
    local right
    for panel in pairs(sides) do
        local _, relativeTo = panel:GetPoint()
        if panel:IsShown() and relativeTo == edge then
            local x = panel:GetRight() * panel:GetEffectiveScale()
            if not right or x > right then right = x end
        end
    end
    return right
end

local function AuctionHouseOpen()
    return ns.AuctionHouseShown() and _G.AuctionHouseFrame.SearchBar ~= nil
end

local function SearchAuctionHouse(name)
    if not (name and AuctionHouseOpen()) then return end
    local ah = _G.AuctionHouseFrame
    if ah.SetDisplayMode and _G.AuctionHouseFrameDisplayMode then
        pcall(ah.SetDisplayMode, ah, _G.AuctionHouseFrameDisplayMode.Buy)
    end
    ah.SearchBar:SetSearchText(name)
    ah.SearchBar:StartSearch()
end

local function TypingInChat()
    local box = ChatFrameUtil.GetActiveWindow()
    return box ~= nil and box:HasFocus()
end

local function ModifiedClick(itemID, link)
    if IsModifiedClick("CHATLINK") and S.Get("ahShiftClick") and AuctionHouseOpen() and not TypingInChat() then
        local name = ItemName(itemID)
        if name then return SearchAuctionHouse(name) end
    end
    HandleModifiedItemClick(link)
end

P.AH = {
    Open = AuctionHouseOpen,
    Edge = Edge,
    Search = SearchAuctionHouse,
    ModifiedClick = ModifiedClick,
}
