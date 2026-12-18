-- Repost.lua: follow confirmed cancellations to the mailbox and prepare an exact item for manual posting.
local ns = _G.NaowhForever
local Market = ns.Market
local Repost = {}
Market.Repost = Repost

local STORE, KEEP, LIMIT = "marketReposts", 7, 100
local waiting, events, selected = {}, nil, nil

local function List(create)
    local rows = ns.Shared.CharacterData(STORE, create)
    if not rows then return {} end
    local cutoff = GetServerTime() - KEEP * Market.C.SECONDS_PER_DAY
    for i = #rows, 1, -1 do
        if rows[i].at < cutoff then table.remove(rows, i) end
    end
    return rows
end

local function Received(_, event, id)
    if event == "MAIL_SHOW" then
        if Market.Tools() and #List() > 0 then
            ns.Print("Repost list active. Collect cancelled auctions, then open Sell > Repost at the auctioneer.")
        end
        return
    end
    if event == "AUCTION_HOUSE_CLOSED" then wipe(waiting) return end
    local row = waiting[id]
    if not row then return end
    waiting[id] = nil
    local rows = List(true)
    if #rows >= LIMIT then table.remove(rows, 1) end
    rows[#rows + 1] = row
    if #rows == 1 then ns.Print("Cancellation confirmed. Collect the return from mail, then choose Repost in Sell.") end
end

function Repost.Track(auction)
    if not auction.price or not auction.itemID or not auction.quantity then return end
    local key = auction.commodity and auction.itemID or auction.link
    if not key then return end
    waiting[auction.auctionID] = { id = auction.itemID, key = key, price = auction.price,
        quantity = auction.quantity, at = GetServerTime(), auction = auction.auctionID }
end

local function Forget(row)
    local rows = List()
    for i, saved in ipairs(rows) do
        if saved == row then table.remove(rows, i) break end
    end
    if selected == row then selected = nil end
end

function Repost.TrackID(id, auctions)
    for _, auction in ipairs(auctions) do
        if auction.auctionID == id then return Repost.Track(auction) end
    end
    for i = 1, C_AuctionHouse.GetNumOwnedAuctions() do
        local info = C_AuctionHouse.GetOwnedAuctionInfo(i)
        if info and info.auctionID == id then
            local key = C_AuctionHouse.GetItemKeyInfo(info.itemKey)
            if key then Repost.Track({ auctionID = id, itemID = info.itemKey.itemID, commodity = key.isCommodity,
                link = info.itemLink, price = info.buyoutAmount, quantity = info.quantity }) end
            break
        end
    end
end

function Repost.Count()
    return #List()
end

function Repost.Posted(key, count)
    if not selected or key ~= selected.key then return end
    selected.quantity = selected.quantity - count
    if selected.quantity <= 0 then Forget(selected) end
    selected = nil
end

local function Prepare(row, redraw)
    local entry = Market.Bags.Get(row.key)
    if not entry or entry.itemID ~= row.id or entry.hidden or entry.held or entry.count < 1 then
        return ns.Print("Collect this exact item from mail and check selling rules first.")
    end
    local sell = Market.Sell
    selected = row
    sell.SetPrice(entry.key, 0)
    sell.SetQuantity(entry.key, math.min(row.quantity, entry.count))
    sell.Pick(entry.key)
    redraw()
    ns.Print("Previously " .. ns.Shared.Parts.Coins(row.price) .. " each. Review the new suggestion and quantity before posting.")
end

function Repost.Menu(button, redraw)
    ns.ContextMenu(button, function(_, root)
        root:CreateTitle("Collect cancelled mail, then review in Sell")
        for _, row in ipairs(List()) do
            local label = ns.Shared.Items.Name(row.id) or tostring(row.id)
            local sub = root:CreateButton(row.quantity .. " x " .. label .. "   " .. ns.Shared.Parts.Coins(row.price))
            if redraw then
                local entry = Market.Bags.Get(row.key)
                local ready = entry and entry.itemID == row.id and not entry.held and not entry.hidden
                sub:CreateButton(ready and "Review current price" or "Check mail or selling rules",
                    function() Prepare(row, redraw) end):SetEnabled(ready and true or false)
            end
            sub:CreateButton("Remove reminder", function() Forget(row) if redraw then redraw() end end)
        end
        if #List() == 0 then root:CreateTitle("No confirmed cancellations in the last week.") end
    end, true)
end

local function Apply()
    if not (Market.On() and Market.Tools()) then
        if events then events:UnregisterAllEvents() end
        wipe(waiting)
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", Received)
    end
    events:RegisterEvent("AUCTION_CANCELED")
    events:RegisterEvent("AUCTION_HOUSE_CLOSED")
    events:RegisterEvent("MAIL_SHOW")
end

ns.OnApply(Apply)
Market.Settings.OnChange(function(key)
    if key == "enabled" or key == "marketTools" then Apply() end
end)
Apply()
