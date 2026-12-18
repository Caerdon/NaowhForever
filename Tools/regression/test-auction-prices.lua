-- Run with Lua 5.1 from the repository root: shared replication results, the page by page scan, settings lifecycle,
-- crate prices and the release's prices.
local Load = dofile("Tools/regression/load_files.lua")
local checks = 0
local function Check(label, value) assert(value, label); checks = checks + 1 end
local function Noop() end

local GEAR_FIRST = 500
local held, heldBank = {}, {}

local function Setup(buttonOn, captureOn, withFrame, cratesOn, tooltipOn, feed, region)
    local values = { ahPrices = buttonOn, ahCapture = captureOn, ahCrates = cratesOn, ahTooltip = tooltipOn,
        ahAutoScanMinutes = 15 }
    local account, registered, timers, messages, posts = {}, {}, {}, {}, {}
    local now, requests, refreshes, total = 10000, 0, 0, 1001
    local allInfo = true
    local replicateHooks, reloads = 0, 0
    local browses, mores, ready, full, rows, query = 0, 0, true, false, {}, nil
    local loads, skew, faction = 0, 0, "Alliance"
    local npc, decodes, territory = nil, 0, "contested"
    local card, button
    local active = 0
    local ahShown = true
    local listings, links = {}, {}
    local frame = {}
    function frame:RegisterEvent(event) registered[event] = true end
    function frame:UnregisterEvent(event) registered[event] = nil end
    function frame:SetScript(_, fn) self.handler = fn end
    local S = { Get = function(key) return values[key] end,
        Set = function(key, value) values[key] = value end }
    local ns = {
        QoLSettings = S,
        QoLConstants = { SECONDS_PER_MINUTE = 60, SECONDS_PER_HOUR = 3600,
            SECONDS_PER_DAY = 86400, PERCENT = 100, WHITE_RGB = { r = 1, g = 1, b = 1 } },
        L = function(text) return text end,
        Color = function(_, text) return text end,
        AccountSettings = function() return account end,
        ConfirmReload = function() reloads = reloads + 1 end,
        GamepadStandDown = function() return false end,
        AuctionHouseShown = function() return ahShown end,
        Print = function(text) messages[#messages + 1] = text end,
        ProfWindowRefresh = function() refreshes = refreshes + 1 end,
        Apply = Noop,
        THEME = { accent = { r = 0, g = 0.57, b = 0.93 } },
        Tooltip = Noop,
        Font = function() return { SetPoint = Noop, SetText = Noop } end,
        Solid = function()
            return { SetPoint = Noop, SetHeight = Noop, SetWidth = function(self, w) self.width = w end,
                SetShown = function(self, show) self.shown = show end }
        end,
        Button = function(_, _, width, _, click)
            button = { click = click, GetWidth = function() return width end, label = { SetText = function(self, text) self.text = text end },
                ClearAllPoints = Noop, SetPoint = function(self, ...) self.at = { ... } end,
                SetShown = function(self, on) self.shown = on end }
            return button
        end,
        Shared = { Settings = { Page = function()
            return { Card = function(_, spec) card = spec end }
        end }, Items = { Name = function(id) return "item" .. id end } },
    }
    ns.RealmName = function() return "Realm" end
    function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
    local env = setmetatable({
        NaowhForever = ns,
        AuctionHouseFrame = withFrame and { AuctionsTab = {} } or nil,
        CreateFrame = function() return frame end,
        GetRealmName = function() return "Realm" end,
        GetCurrentRegion = function() return region or 1 end,
        C_AddOns = { LoadAddOn = function(name)
            if name == "NaowhForever_AuctionData" then
                loads = loads + 1
                ns.AuctionFeed = feed
            end
        end },
        UnitFactionGroup = function(unit)
            if unit == "npc" then return npc or nil end
            return faction
        end,
        UnitExists = function() return npc ~= nil end,
        C_PvP = { GetZonePVPInfo = function() return territory end },
        time = function() return now + skew end,
        GetServerTime = function() return now end,
        GetTime = function() return now end,
        -- Lua 5.1's tonumber with a base stops at 2^32 - 1 on Windows, as strtoul does there.
        tonumber = function(text, base)
            if base then decodes = decodes + 1 end
            local n = tonumber(text, base)
            if base and n and n > 4294967295 then return 4294967295 end
            return n
        end,
        BreakUpLargeNumbers = tostring,
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
        C_CurrencyInfo = { GetCoinTextureString = function(amount) return amount .. "c" end },
        C_Timer = {
            After = function(delay, fn) timers[#timers + 1] = { delay = delay, fn = fn } end,
            NewTicker = function()
                active = active + 1
                return { Cancel = function() active = active - 1 end }
            end,
        },
        C_AuctionHouse = {
            ReplicateItems = function() requests = requests + 1 end,
            IsThrottledMessageSystemReady = function() return ready end,
            SendBrowseQuery = function(sent)
                browses = browses + 1
                query = sent
            end,
            SearchForFavorites = Noop,
            SearchForItemKeys = Noop,
            RequestMoreBrowseResults = function() mores = mores + 1 end,
            HasFullBrowseResults = function() return full end,
            GetBrowseResults = function() return rows end,
            GetNumReplicateItems = function() return total end,
            GetReplicateItemLink = function(i) return links[i] end,
            GetItemKeyInfo = function(key) return key.name and { itemName = key.name } or nil end,
            GetItemKeySampleLink = function() end,
            GetReplicateItemInfo = function(i)
                local listing = listings[i]
                if listing then
                    return nil, nil, listing[2], nil, nil, nil, nil, nil, nil, listing[3],
                        nil, nil, nil, nil, nil, nil, listing[1], allInfo
                end
                local count, buyout, id = 2, 101, 10
                if i == 1 then buyout = 99 end
                if i == 2 then count = 0 end
                if i == 3 then buyout = 0 end
                if i == 1000 then id, buyout = 20, 200 end
                return nil, nil, count, nil, nil, nil, nil, nil, nil, buyout,
                    nil, nil, nil, nil, nil, nil, id, allInfo
            end,
        },
        hooksecurefunc = function(target, key, hook)
            if key == "ReplicateItems" then replicateHooks = replicateHooks + 1 end
            local original = target[key]
            target[key] = function(...)
                original(...)
                hook(...)
            end
        end,
        TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) posts[#posts + 1] = fn end },
        TooltipUtil = { GetDisplayedItem = function(tooltip) return nil, tooltip.link end },
        C_Item = { GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, id >= GEAR_FIRST and 4 or 7 end,
            GetItemCount = function(id, bank) return (held[id] or 0) + (bank and heldBank[id] or 0) end },
        Enum = { ItemClass = { Weapon = 2, Armor = 4 }, TooltipDataType = { Item = 0 }, AuctionHouseSortOrder = { Price = 0, Name = 1 },
            AuctionHouseFilter = { PoorQuality = 2, CommonQuality = 3, UncommonQuality = 4, RareQuality = 5,
                EpicQuality = 6, LegendaryQuality = 7 } },
    }, { __index = _G })
    env._G = env
    Load({ "NaowhForever_QoL/Loot/WaylaidCratesData.lua", "NaowhForever_QoL/Loot/WritRequestsData.lua",
        "NaowhForever_QoL/Loot/VendorSoldData.lua",
        "NaowhForever_QoL/Loot/AuctionPrices.lua" }, env)
    local t = { ns = ns, settings = S, messages = messages, card = card, frame = env.AuctionHouseFrame, env = env }
    function t.Fire(event, ...)
        if registered[event] then frame.handler(frame, event, ...) end
    end
    function t.Browses() return browses end
    function t.Mores() return mores end
    function t.Query() return query end
    function t.Ready(value) ready = value end
    function t.Paging() return registered.AUCTION_HOUSE_BROWSE_RESULTS_UPDATED end
    function t.Page(page, whole, added)
        full = whole
        if not added then
            rows = page
            return t.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
        end
        for _, row in ipairs(page) do rows[#rows + 1] = row end
        t.Fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", page)
    end
    function t.ExternalScan() env.C_AuctionHouse.ReplicateItems() end
    function t.Listening() return registered.REPLICATE_ITEM_LIST_UPDATE end
    function t.Requests() return requests end
    function t.Refreshes() return refreshes end
    function t.Button() return button end
    function t.Active() return active end
    function t.Reloads() return reloads end
    function t.ReplicateHooks() return replicateHooks end
    function t.Flush() for _ = 1, 20 do t.Run(0) end end
    function t.AllInfo(value) allInfo = value end
    function t.Listing(i, id, count, buyout, link) listings[i], links[i] = { id, count, buyout }, link end
    function t.Total(value) total = value end
    function t.Advance(seconds) now = now + seconds end
    function t.PostCalls() return #posts end
    function t.Loads() return loads end
    function t.Now() return now end
    function t.Clock(seconds) skew = seconds end
    function t.Faction(value) faction = value end
    function t.AhShown(value) ahShown = value end
    function t.Npc(value) npc = value end
    function t.Territory(value) territory = value end
    function t.Decodes() return decodes end
    function t.House(key) return account.ahPrices and account.ahPrices[key] end
    function t.PricedAt(key, prices, ago)
        account.ahPrices = account.ahPrices or {}
        account.ahPrices[key] = { prices = prices, time = now - ago }
    end
    function t.Profile(key, value) values[key] = value end
    function t.Priced(prices, ago, listed)
        account.ahPrices = { ["Realm-Alliance"] = { prices = prices, listed = listed, time = now - ago } }
    end
    function t.Tooltip(id, link)
        local tooltip = { lines = {}, link = link }
        function tooltip:AddDoubleLine(left, right, r, g, b)
            self.lines[#self.lines + 1] = { left = left, right = right, r = r, g = g, b = b }
        end
        for _, post in ipairs(posts) do post(tooltip, { id = id }) end
        return tooltip.lines
    end
    function t.Run(delay)
        local pending = timers
        timers = {}
        for _, timer in ipairs(pending) do
            if timer.delay == delay then timer.fn() else timers[#timers + 1] = timer end
        end
    end
    return t
end

local t = Setup(true, true, true)
t.Fire("AUCTION_HOUSE_SHOW")
Check("enabled capture hooks once but opening does not listen or request", not t.Listening()
    and t.Requests() == 0 and t.ReplicateHooks() == 1)
t.AllInfo(false)
t.ExternalScan()
Check("external request arms results", t.Listening())
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
Check("reading unsubscribes immediately", not t.Listening())
t.Button().click()
Check("click during read does not request", t.Requests() == 1)
t.Flush()
Check("capture finishes without waiting on unused item data", t.Refreshes() == 1 and #t.messages == 1 and not t.Listening())
local prices, when = t.ns.AuctionPriceList()
Check("minimum unit prices preserved", prices[10] == 49 and prices[20] == 100 and when == 10000)
Check("and how many auctions listed each at a price, a stack counting once",
    t.ns.AuctionListed(10) == 998 and t.ns.AuctionListed(20) == 1)
for _ = 1, 100 do t.Fire("REPLICATE_ITEM_LIST_UPDATE"); t.Flush() end
Check("late Auctionator cache events do not repeat completion", t.Refreshes() == 1 and #t.messages == 1 and t.ns.AuctionScanTime() == when)
t.Button().click()
Check("capture retains cooldown", t.Requests() == 1 and #t.messages == 2)
Check("so the click reads page by page instead", t.Browses() == 1 and t.Paging()
    and t.messages[2]:find("page by page", 1, true))
t.Advance(901)
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("next external request captures in same visit", t.Refreshes() == 2 and not t.Listening())
Check("and takes over from the page by page scan", not t.Paging())
t.Advance(901)
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
t.Run(60)
Check("manual request completes once and stale timeout is ignored", t.Refreshes() == 3 and not t.Listening())
t.Advance(901)
local printed = #t.messages
t.ExternalScan()
t.Run(60)
Check("external unanswered request times out silently and keeps listening", #t.messages == printed and t.Listening())
t.Total(0)
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
Check("empty capture preserves prices silently", t.ns.AuctionPrice(10) == 49 and #t.messages == printed and not t.Listening())
t.Total(1001)
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Fire("AUCTION_HOUSE_CLOSED")
t.Flush()
Check("closing cancels unfinished batches silently", t.Refreshes() == 3 and #t.messages == printed and not t.Listening())
t.ExternalScan()
Check("closed house does not arm capture", not t.Listening())
t.Fire("AUCTION_HOUSE_SHOW")
Check("but a scan asked for as the house opens, by an addon whose handler ran first, is captured", t.Listening())
t.Fire("AUCTION_HOUSE_CLOSED")
t.ExternalScan()
t.Advance(1)
t.Fire("AUCTION_HOUSE_SHOW")
Check("one asked for earlier, with the house closed, is not", not t.Listening())
t.Fire("AUCTION_HOUSE_CLOSED")

t = Setup(true, false, true)
t.Fire("AUCTION_HOUSE_SHOW")
Check("capture defaults install no hook", t.ReplicateHooks() == 0)
t.ExternalScan()
Check("button alone ignores external scans", not t.Listening())
t.Button().click()
Check("manual scan requests and listens", t.Requests() == 2 and t.Listening())
Check("and asks you to wait in chat", t.messages[#t.messages] == "Naowh AH: please wait while the auction house scan completes.")
t.Run(60)
Check("manual unanswered request reports timeout and keeps listening", t.messages[#t.messages]:find("no answer", 1, true) and t.Listening())
Check("and reads page by page instead of giving up", t.Browses() == 1 and t.Paging()
    and t.messages[#t.messages]:find("page by page", 1, true))
printed = #t.messages
t.Button().click()
Check("a click while it pages asks for nothing more", t.Requests() == 2 and t.Browses() == 1 and #t.messages == printed)
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("answer after the timeout is still read", t.Refreshes() == 1 and t.ns.AuctionScanTime() and not t.Listening())
Check("in place of the pages", not t.Paging())
t.Advance(901)
t.Button().click()
t.Run(60)
printed = #t.messages
t.Fire("AUCTION_HOUSE_CLOSED")
Check("closing after a timeout stops listening, and says the page by page scan stopped", #t.messages == printed + 1
    and t.messages[#t.messages] == "Naowh AH: scan stopped: the auction house closed."
    and not t.Listening() and not t.Paging())
t.Fire("AUCTION_HOUSE_SHOW")
t.Advance(901)
printed = #t.messages
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Run(60)
t.Flush()
Check("timeout during a read neither stops it nor reports no answer", t.Refreshes() == 2
    and #t.messages == printed + 2 and not t.messages[#t.messages]:find("no answer", 1, true))

t = Setup(false, false, true)
t.Fire("AUCTION_HOUSE_SHOW")
Check("disabled defaults install no hook", t.ReplicateHooks() == 0 and not t.Listening())
Check("Auction Prices is a card of its own, placed on Auction House", t.card.id == "auctionPrices" and t.card.into == nil)
Check("crate prices sit under the item price", t.card.rows[2].key == "ahTooltip" and t.card.rows[3].key == "ahCrates")
Check("and writ prices under them", t.card.rows[4].key == "ahWrits")
Check("and the vendor line under those", t.card.rows[5].key == "ahVendor")
local capture = t.card.rows[6]
Check("capture row always shown", capture.key == "ahCapture" and capture.label == "Capture Other Addons' Scans" and capture.hidden == nil)
t.settings.Set("ahCapture", true)
Check("first enable installs hook without arming results", t.ReplicateHooks() == 1 and not t.Listening() and not t.Button())
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.settings.Set("ahCapture", false)
t.Flush()
Check("disable during read lets it finish", t.Refreshes() == 1 and not t.Listening())
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("installed hook ignores requests after disabling", t.Refreshes() == 1 and not t.Listening())
t.settings.Set("ahCapture", true)
Check("reenabling does not install duplicate hooks", t.ReplicateHooks() == 1)
t.Advance(901)
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("capture works without building the hidden button", t.Refreshes() == 2 and not t.Button())
t.settings.Set("ahPrices", true)
Check("showing starts one timer", t.Button().shown and t.Active() == 1)
t.settings.Set("ahPrices", false)
Check("hiding cancels it", not t.Button().shown and t.Active() == 0)
t.settings.Set("ahCapture", false)
Check("toggling never asks for a reload", t.Reloads() == 0)

t = Setup(true, true, false)
t.Fire("AUCTION_HOUSE_SHOW")
t.ExternalScan()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("capture works without visual AH frame", t.Refreshes() == 1)

local HERBS, PEACEBLOOM, SILVERLEAF, EARTHROOT = 248682, 2447, 765, 2449
local function Headers(lines)
    local n = 0
    for _, line in ipairs(lines) do
        if line.left == "Market Price" then n = n + 1 end
    end
    return n
end

t = Setup(true, false, true)
Check("both tooltip options off install no tooltip hook", t.PostCalls() == 0)
t.Priced({ [HERBS] = 50, [PEACEBLOOM] = 10, [SILVERLEAF] = 8, [EARTHROOT] = 20 }, 300)
t.settings.Set("ahCrates", true)
t.settings.Set("ahCrates", false)
t.settings.Set("ahCrates", true)
t.settings.Set("ahTooltip", true)
t.ns.Apply()
Check("either option hooks the one item tooltip post-call, once", t.PostCalls() == 1)
local lines = t.Tooltip(HERBS)
Check("with both on, a priced crate has one header: its own price", #lines == 4 and Headers(lines) == 1
    and lines[1].right == "50c |cff808080each, 5m ago|r")
Check("and its priced bundles under it", lines[2].left == "20 item2447" and lines[2].right == "200c"
    and lines[4].left == "10 item2449")
Check("the cheapest bundle is marked in the accent and in words", lines[3].left == "20 item765"
    and lines[3].right == "160c cheapest" and lines[3].b == 0.93 and lines[2].b == 1 and lines[4].b == 1)
t.settings.Set("ahTooltip", false)
lines = t.Tooltip(HERBS)
Check("crate prices alone head the bundles with the scan's age", #lines == 4 and Headers(lines) == 1
    and lines[1].right == "Last scan 5m ago" and lines[3].right == "160c cheapest")
Check("an item that is no crate gets nothing from crate prices alone", #t.Tooltip(PEACEBLOOM) == 0)
held[PEACEBLOOM], heldBank[PEACEBLOOM] = 4, 3
lines = t.Tooltip(HERBS)
Check("a bundle you hold any of says how many, bank too, its price still the whole bundle's",
    lines[2].left == "20 item2447 have 7" and lines[2].right == "200c" and lines[3].left == "20 item765")
held[PEACEBLOOM], heldBank[PEACEBLOOM] = nil, nil
t.settings.Set("ahTooltip", true)
t.settings.Set("ahCrates", false)
lines = t.Tooltip(HERBS)
Check("the item price alone leaves the bundles off", #lines == 1 and lines[1].right == "50c |cff808080each, 5m ago|r")
lines = t.Tooltip(PEACEBLOOM)
Check("the item price alone still prices any item", #lines == 1 and lines[1].right == "10c |cff808080each, 5m ago|r")
t.settings.Set("ahTooltip", false)
Check("the hook stays inert once both are off", t.PostCalls() == 1 and #t.Tooltip(HERBS) == 0)
t.settings.Set("ahCrates", true)
t.Priced({ [HERBS] = 50 }, 300)
Check("a crate none of whose bundles is priced gets nothing from crate prices alone", #t.Tooltip(HERBS) == 0)

t = Setup(true, false, true, true)
Check("crate prices on at load hook the tooltip", t.PostCalls() == 1 and #t.Tooltip(HERBS) == 0)
t = Setup(true, false, true, nil, true)
Check("the item price on at load hooks the tooltip", t.PostCalls() == 1)
t = Setup(true, false, true)
t.Profile("ahTooltip", true)
t.ns.Apply()
Check("a profile with the item price on hooks it on apply", t.PostCalls() == 1)

t = Setup(true, false, true, true, true)
t.Priced({ [HERBS] = 50, [PEACEBLOOM] = 10, [SILVERLEAF] = 8, [EARTHROOT] = 20 }, 300)
local asked
t.ns.Market = { ShowsPrice = function(_, id) asked = id; return true end }
Check("the item price is left to The Market while its lines show it", #t.Tooltip(PEACEBLOOM) == 0
    and asked == PEACEBLOOM)
lines = t.Tooltip(HERBS)
Check("a crate's bundles stay, headed by the prices' age", #lines == 4 and lines[1].right == "Last scan 5m ago")
t.ns.Market.ShowsPrice = function() return false end
lines = t.Tooltip(PEACEBLOOM)
Check("otherwise the item price shows as before", #lines == 1 and lines[1].right == "10c |cff808080each, 5m ago|r")

local WRIT, FIREWATER = 264124, 246948
t = Setup(true, false, true)
t.Priced({ [WRIT] = 30, [FIREWATER] = 250 }, 300)
t.settings.Set("ahWrits", true)
Check("writ prices alone hook the item tooltip", t.PostCalls() == 1)
lines = t.Tooltip(WRIT)
Check("a writ shows the item it asks for and what one costs, headed by the prices' age", #lines == 2
    and Headers(lines) == 1 and lines[1].right == "Last scan 5m ago"
    and lines[2].left == "Requested: item246948" and lines[2].right == "250c")
t.settings.Set("ahTooltip", true)
lines = t.Tooltip(WRIT)
Check("with the item price on, the writ's own price heads it", #lines == 2
    and lines[1].right == "30c |cff808080each, 5m ago|r" and lines[2].right == "250c")
Check("an item that is no writ gets no requested line", #t.Tooltip(FIREWATER) == 1)
held[FIREWATER] = 1
Check("a requested item you hold says so", t.Tooltip(WRIT)[2].left == "Requested: item246948 have 1")
held[FIREWATER] = nil
t.settings.Set("ahTooltip", false)
t.settings.Set("ahWrits", false)
Check("writ prices off leave the writ alone", #t.Tooltip(WRIT) == 0)
t.settings.Set("ahWrits", true)
t.Priced({ [WRIT] = 30 }, 300)
Check("a writ whose item has no price gets nothing from writ prices alone", #t.Tooltip(WRIT) == 0)
t = Setup(true, false, true)
t.Profile("ahWrits", true)
t.ns.Apply()
Check("a profile with writ prices on hooks it on apply", t.PostCalls() == 1)

local function Base36(n)
    local digits, text = "0123456789abcdefghijklmnopqrstuvwxyz", ""
    repeat
        local d = n % 36
        text = digits:sub(d + 1, d + 1) .. text
        n = (n - d) / 36
    until n == 0
    return text
end

local function Encode(each, listed)
    local ids, parts, last = {}, {}, 0
    for id in pairs(each) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local part = Base36(id - last) .. ":" .. Base36(each[id])
        if listed and listed[id] then part = part .. ":" .. Base36(listed[id]) end
        parts[#parts + 1] = part
        last = id
    end
    return table.concat(parts, ",")
end

local FEED_TIME = 10000 - 3600
local function Middles(houses)
    local all, out = {}, {}
    for _, house in pairs(houses) do
        if next(house[2]) then
            local f = all[house[1]] or {}
            all[house[1]] = f
            for item, price in pairs(house[2]) do
                f[item] = f[item] or {}
                f[item][#f[item] + 1] = price
            end
        end
    end
    for faction, items in pairs(all) do
        local middle, listed = {}, {}
        for item, list in pairs(items) do
            table.sort(list)
            middle[item] = list[math.ceil(#list / 2)]
        end
        for _, house in pairs(houses) do
            if house[1] == faction then
                for item, count in pairs(house[3] or {}) do
                    if house[2][item] == middle[item] and count > (listed[item] or 0) then listed[item] = count end
                end
            end
        end
        out[faction] = Encode(middle, listed)
    end
    return out
end

local function Feed(houses)
    local region = {}
    for id, house in pairs(houses) do region[id] = { faction = house[1], prices = Encode(house[2], house[3]) } end
    return { time = FEED_TIME, regions = { [1] = region }, middles = { [1] = Middles(houses) } }
end

local WAILING = {}
for i = 1, 25 do WAILING[1000 + i] = 100 + i end
local OTHER = {}
for i = 1, 25 do OTHER[1000 + i] = 500 + i end
local houses = {
    [110] = { "Alliance", { [10] = 40, [11] = 7, [1001] = 101 } },
    [111] = { "Alliance", WAILING },
    [113] = { "Horde", { [10] = 1, [11] = 1 } },
    [119] = { "Alliance", { [10] = 60, [11] = 9 } },
    [112] = { "Alliance", {} },
}
houses[111][2][10] = 50
houses[111][2][11] = 8

t = Setup(true, false, true, nil, nil, Feed(houses))
Check("nothing loads the release's prices until a price is asked for", t.Loads() == 0)
local price, at = t.ns.AuctionPrice(10)
Check("with no scan of your own, an item's price is the middle of your faction's houses", t.Loads() == 1
    and price == 50 and at == FEED_TIME)
Check("the other faction's house and an empty house never count", t.ns.AuctionPrice(11) == 8)
Check("the release's prices load once", t.Loads() == 1)
Check("and the middle is read from the release, never by decoding every house", t.Decodes() == 2 * 27)
Check("and are let go once read", t.ns.AuctionFeed == nil)
Check("their time stands for the scan time, and the summary names them", t.ns.AuctionScanTime() == FEED_TIME
    and t.ns.AuctionScanSummary() == "Prices from 1h ago: 27 items priced.")
local list, listAt = t.ns.AuctionPriceList()
Check("and the price list is theirs", list[10] == 50 and listAt == FEED_TIME)

t = Setup(true, false, true, nil, nil, Feed(houses))
t.Priced({ [10] = 999, [12] = 30 }, 7200)
Check("a scan of your own that matches no house beats their middle, however old", t.ns.AuctionPrice(10) == 999
    and t.ns.AuctionScanTime() == t.Now() - 7200 and t.ns.AuctionScanSummary() == "Last scan 2h ago: 2 items priced.")
Check("which still prices what the scan does not list", t.ns.AuctionPrice(11) == 8)
list, listAt = t.ns.AuctionPriceList()
Check("and the price list holds both the same way", list[10] == 999 and list[11] == 8 and list[12] == 30
    and listAt == FEED_TIME)
Check("the same list comes back until a price changes", t.ns.AuctionPriceList() == list)
t.Priced({ [10] = 999 }, 60)
Check("a newer scan of your own wins", t.ns.AuctionPrice(10) == 999 and t.ns.AuctionScanTime() == t.Now() - 60)
Check("and makes a new list", t.ns.AuctionPriceList() ~= list)

local scan = {}
for id, each in pairs(WAILING) do scan[id] = each end
scan[10], scan[12] = 55, 30
t = Setup(true, false, true, nil, nil, Feed(houses))
t.Priced(scan, 7200)
Check("a scan of your own finds your house among the faction's, whose newer prices win",
    t.ns.AuctionPrice(10) == 50 and t.ns.AuctionPrice(1001) == 101 and t.ns.AuctionScanTime() == FEED_TIME)
list = t.ns.AuctionPriceList()
Check("and the price list keeps what only your scan has", list[10] == 50 and list[12] == 30)
for id, each in pairs(OTHER) do scan[id] = each end
houses[119][2] = OTHER
houses[119][2][10] = 70
t = Setup(true, false, true, nil, nil, Feed(houses))
t.Priced(scan, 7200)
Check("the house that matches the most of your prices is yours", t.ns.AuctionPrice(10) == 70)

t = Setup(true, false, true, nil, true, Feed(houses))
lines = t.Tooltip(1001)
Check("the item price tooltip shows the release's price and its age", #lines == 1
    and lines[1].right == "101c |cff808080each, 1h ago|r")

t = Setup(true, false, true, nil, nil, Feed(houses), 3)
Check("another region's prices are never used", t.ns.AuctionPrice(10) == nil and t.ns.AuctionScanTime() == nil)

t = Setup(true, false, true, nil, nil, { time = 0, regions = {} })
Check("the placeholder prices nothing", t.ns.AuctionPrice(10) == nil and t.Loads() == 1)

local older = Feed(houses)
older.middles = nil
t = Setup(true, false, true, nil, nil, older)
Check("prices built before the middles price nothing until your house is found, without an error",
    t.ns.AuctionPrice(10) == nil and t.Loads() == 1)

t = Setup(true, false, true, nil, nil, Feed(houses))
t.Faction(nil)
Check("before your faction is known nothing loads", t.ns.AuctionPrice(10) == nil and t.Loads() == 0)
t.Faction("Alliance")
Check("and the release's prices load once it is", t.ns.AuctionPrice(10) == 50 and t.Loads() == 1)

t = Setup(true, false, true)
t.Priced({ [10] = 77 }, 60)
t.Faction(nil)
Check("a price asked for before your faction is known finds none", t.ns.AuctionPrice(10) == nil)
t.Faction("Alliance")
Check("and the realm alone is not kept as your house: your scan's price reads once it is known",
    t.ns.AuctionPrice(10) == 77)

t = Setup(true, false, true, nil, nil, Feed({ [110] = { "Alliance", { [10] = 5000000000 } } }))
Check("a price past 32 bits reads whole on Windows", t.ns.AuctionPrice(10) == 5000000000)

t = Setup(true, false, true, true, nil, Feed({ [110] = { "Alliance", { [PEACEBLOOM] = 10, [SILVERLEAF] = 8 } } }))
lines = t.Tooltip(HERBS)
Check("crate prices alone from the release name them, not a scan", Headers(lines) == 1
    and lines[1].right == "Prices from 1h ago")

t = Setup(true, false, true, nil, nil, Feed({
    [110] = { "Alliance", { [10] = 40, [11] = 7 }, { [10] = 3 } },
    [111] = { "Alliance", { [10] = 50 }, { [10] = 12 } },
    [119] = { "Alliance", { [10] = 60, [11] = 9 }, { [10] = 30 } },
}))
Check("how many are listed comes from the house whose price is the middle",
    t.ns.AuctionPrice(10) == 50 and t.ns.AuctionListed(10) == 12)
Check("an entry from a release built before the counts still prices, and lists none",
    t.ns.AuctionPrice(11) == 7 and t.ns.AuctionListed(11) == nil)
Check("an item nobody sells lists none", t.ns.AuctionListed(12) == nil and t.ns.AuctionListed(nil) == nil)

local wailingListed = {}
for i = 1, 25 do wailingListed[1000 + i] = i end
local counted = { [111] = { "Alliance", WAILING, wailingListed }, [119] = { "Alliance", OTHER } }
scan = {}
for id, each in pairs(WAILING) do scan[id] = each end
scan[12] = 30
t = Setup(true, false, true, nil, nil, Feed(counted))
t.Priced(scan, 7200, { [12] = 4 })
Check("once your house is found, its newer count is the one read", t.ns.AuctionListed(1003) == 3)
Check("what only your scan prices takes your scan's count", t.ns.AuctionListed(12) == 4)
t.Priced(scan, 60)
Check("a newer scan of your own from before the counts lists none", t.ns.AuctionPrice(1003) == scan[1003]
    and t.ns.AuctionListed(1003) == nil)

t = Setup(true, false, true)
t.Clock(-3 * 3600)
t.Fire("AUCTION_HOUSE_SHOW")
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("a scan carries the realm's time, so a PC clock hours off still compares right with the release's",
    t.ns.AuctionScanTime() == t.Now())

t = Setup(true, false, true)
local changed = 0
t.ns.AuctionPricesChanged = function() changed = changed + 1 end
t.Fire("AUCTION_HOUSE_SHOW")
t.Button().click()
Check("Prices for Other Addons hears nothing before a scan finishes", changed == 0)
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("and hears once when it does", changed == 1)

t = Setup(true, false, true)
local marketTab = {}
local marketShown = true
t.ns.MarketAuctionTabs = function() if marketShown then return marketTab end end
t.Fire("AUCTION_HOUSE_SHOW")
Check("Scan Prices follows The Market's tabs on the auction house", t.Button().at[2] == marketTab)
marketShown = false
t.Run(0)
Check("and Blizzard's Auctions tab without them", t.Button().at[2] == t.frame.AuctionsTab)

local function Row(id, each, quantity, suffix)
    return { itemKey = { itemID = id, itemLevel = 0, itemSuffix = suffix or 0 }, minPrice = each,
        totalQuantity = quantity, containsOwnerItem = false }
end

do
    local p = Setup(true, false, true)
    local progress = {}
    p.ns.MarketScanProgress = function() progress[#progress + 1] = p.ns.AuctionScanProgress() end
    p.Fire("AUCTION_HOUSE_SHOW")
    p.Total(4000)
    local b = p.Button()
    b.click()
    Check("fast scan begins at zero", b.label.text == "Scanning 0%" and progress[1] == 0)
    p.Fire("REPLICATE_ITEM_LIST_UPDATE")
    Check("first thousand of four thousand", b.label.text == "Scanning 25%" and b.scanFill.shown and b.scanFill.width == 30)
    p.Run(0)
    Check("both windows see halfway", progress[3] == 50 and b.scanFill.width == 60)
    p.Run(0)
    Check("not complete while listings remain", progress[4] == 75 and not p.ns.AuctionScanTime())
    p.Run(0)
    Check("one hundred only after saving", b.label.text == "Scanning 100%" and b.scanFill.width == 120 and p.ns.AuctionScanTime())
    b.click()
    p.Run(2)
    Check("old completion timer leaves restart alone", p.ns.AuctionScanProgress() == 0 and not b.scanFill.shown)
    p.Page({ Row(10, 99, 1) }, false)
    local estimate, label, detail = p.ns.AuctionScanProgress()
    Check("page estimates are marked and show received count", estimate > 0 and estimate < 100
        and label:find("~") and detail == "1 item")
    p.Page({ Row(20, 20, 3) }, true, true)
    Check("last page completes", p.ns.AuctionScanProgress() == 100)
    p.Run(2)
    Check("idle scan button returns", not p.ns.AuctionScanProgress() and b.label.text == "Scan Prices" and not b.scanFill.shown)
    b.click()
    p.Page({ Row(10, 15, 3) }, false)
    p.Fire("AUCTION_HOUSE_CLOSED")
    Check("closing clears partial progress", not p.ns.AuctionScanProgress() and not b.scanFill.shown)
    p = Setup(true, false, true)
    p.Profile("ahPagedOnly", true)
    p.Fire("AUCTION_HOUSE_SHOW")
    p.Button().click()
    p.Page({ Row(10, 100, 1), Row(20, 50, 2) }, false)
    Check("first scan without baseline shows actual count", select(3, p.ns.AuctionScanProgress()) == "2 items")
    p.Run(30)
    Check("a timeout never displays success", not p.ns.AuctionScanProgress() and p.Button().label.text == "Scan Prices")
end

local function Paged()
    local p = Setup(true, false, true)
    p.Fire("AUCTION_HOUSE_SHOW")
    p.Button().click()
    p.Fire("REPLICATE_ITEM_LIST_UPDATE")
    p.Flush()
    return p
end

t = Paged()
local fastAt = t.Now()
t.Advance(120)
printed = #t.messages
t.Button().click()
Check("inside the fast scan's 15 minutes, Scan Prices reads page by page and says so", t.Requests() == 1
    and t.Browses() == 1 and #t.messages == printed + 1
    and t.messages[#t.messages] == "Naowh AH: the fast scan is free again in 13m, so this one reads the auction house page by page.")
asked = t.Query()
Check("it asks for everything: no name, every quality, cheapest first", asked.searchString == ""
    and #asked.filters == 6 and #asked.sorts == 2 and asked.itemClassFilters == nil and asked.minLevel == nil)
t.Page({ Row(10, 300, 5), Row(20, 0, 1) }, false)
Check("a page that is not the last asks for the next", t.Mores() == 1 and t.Refreshes() == 1)
t.Ready(false)
t.Page({ Row(10, 250, 2, 588), Row(30, 70, 40) }, false, true)
Check("but waits while the auction house throttles", t.Mores() == 1)
t.Ready(true)
t.Fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
Check("and goes on when it is ready", t.Mores() == 2)
t.Fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
Check("once", t.Mores() == 2)
t.Advance(30)
t.Page({ Row(40, 9, 1) }, true, true)
t.Flush()
Check("the last page ends it", t.Refreshes() == 2 and not t.Paging() and t.Mores() == 2)
Check("and leaves the auction house's list the scan's", t.ns.AuctionScanBrowsed())
Check("with each item's lowest price across its variants", t.ns.AuctionPrice(10) == 250 and t.ns.AuctionPrice(30) == 70
    and t.ns.AuctionPrice(40) == 9)
Check("how many are up for sale", t.ns.AuctionListed(10) == 7 and t.ns.AuctionListed(30) == 40)
Check("and nothing for a row without a price, or an item no longer listed", t.ns.AuctionPrice(20) == nil
    and t.ns.AuctionPrice(15) == nil)
Check("it is the last scan", t.ns.AuctionScanTime() == t.Now()
    and t.messages[#t.messages] == "Naowh AH: Last scan 1m ago: 3 items priced.")
t.Run(30)
Check("no page's timeout outlives it", t.messages[#t.messages] == "Naowh AH: Last scan 1m ago: 3 items priced.")
t.Button().click()
Check("it does not use up the fast scan: the next click still pages", t.Browses() == 2 and t.Requests() == 1)
t.Page({}, true)
Check("an empty answer says so and keeps the prices", t.messages[#t.messages]
    == "Naowh AH: The auction house returned no listings. Try again in a moment."
    and t.ns.AuctionPrice(30) == 70 and not t.Paging())
t.Advance(901 - (t.Now() - fastAt))
t.Button().click()
Check("and the fast scan is back 15 minutes after the last one", t.Requests() == 2 and t.Browses() == 2)

t = Paged()
t.Button().click()
t.Page({ Row(10, 300, 5) }, false)
Check("while it pages, the auction house's list is the scan's", t.ns.AuctionScanBrowsed())
t.env.C_AuctionHouse.SendBrowseQuery({ searchString = "linen" })
Check("a search of your own takes the list, so the scan stops and says so", not t.Paging()
    and t.messages[#t.messages] == "Naowh AH: scan stopped: another search took its place.")
Check("and the list is no longer the scan's", not t.ns.AuctionScanBrowsed())
t.Page({ Row(10, 1, 1) }, true)
t.Flush()
Check("and its results are not read as a scan", t.Refreshes() == 1 and t.ns.AuctionPrice(10) == 49)
t.Button().click()
t.env.C_AuctionHouse.SearchForFavorites({})
Check("a favourites search does the same", not t.Paging())
t.Button().click()
t.env.C_AuctionHouse.SearchForItemKeys({}, {})
Check("and a search for a set of items", not t.Paging() and not t.ns.AuctionScanBrowsed())

t = Paged()
t.Button().click()
t.Page({ Row(10, 300, 5) }, false)
t.Run(30)
Check("a page that never comes ends it with a reason", not t.Paging()
    and t.messages[#t.messages] == "Naowh AH: scan stopped: no answer from the auction house. Try again in a moment.")
t.Button().click()
t.Fire("AUCTION_HOUSE_BROWSE_FAILURE")
Check("so does the auction house failing", not t.Paging() and t.messages[#t.messages]:find("no answer", 1, true))
t.Button().click()
t.Page({ Row(10, 300, 5) }, false)
printed = #t.messages
t.Fire("AUCTION_HOUSE_CLOSED")
t.Run(30)
Check("leaving the auctioneer stops it, once", not t.Paging() and #t.messages == printed + 1
    and t.messages[#t.messages] == "Naowh AH: scan stopped: the auction house closed.")
Check("and a scan that stopped wrote nothing", t.ns.AuctionPrice(10) == 49 and t.Refreshes() == 1)

t = Paged()
t.Ready(false)
t.Button().click()
Check("a throttled auction house is not asked yet", t.Browses() == 0 and t.Paging())
t.Page({ Row(10, 1, 1) }, true)
t.Flush()
Check("and a list that came before the question is no answer", t.Refreshes() == 1 and t.Paging())
t.Ready(true)
t.Fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
Check("the question goes when it is ready", t.Browses() == 1)

t = Setup(true, false, true)
Check("Scan on Opening and its age follow the capture row", t.card.rows[7].key == "ahAutoScan"
    and t.card.rows[8].key == "ahAutoScanMinutes" and t.card.rows[8].needs() == false)
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("off, opening the auction house scans nothing", t.Requests() == 0 and t.Browses() == 0)
t.settings.Set("ahAutoScan", true)
Check("on, its age row is free", t.card.rows[8].needs() == true)
t.Fire("AUCTION_HOUSE_SHOW")
Check("on, opening waits a moment", t.Requests() == 0)
t.Run(1)
Check("then scans with no scan yet, and says so", t.Requests() == 1
    and t.messages[#t.messages] == "Naowh AH: please wait while the auction house scan completes.")
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
t.Fire("AUCTION_HOUSE_CLOSED")
t.Advance(600)
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("a scan younger than its minutes is left alone", t.Requests() == 1 and t.Browses() == 0)
t.Fire("AUCTION_HOUSE_CLOSED")
t.Advance(300)
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("an older one is scanned again", t.Requests() == 2)
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
t.Fire("AUCTION_HOUSE_CLOSED")
t.settings.Set("ahAutoScanMinutes", 5)
t.Advance(400)
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("inside the fast scan's 15 minutes it pages", t.Requests() == 2 and t.Browses() == 1)
t.Fire("AUCTION_HOUSE_CLOSED")
t.Advance(901)
t.Fire("AUCTION_HOUSE_SHOW")
t.Fire("AUCTION_HOUSE_CLOSED")
t.Run(1)
Check("closing before the moment is up scans nothing", t.Requests() == 2 and t.Browses() == 1)
t.Advance(1200)
t.AhShown(false)
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("behind another addon's own auction window it scans nothing", t.Requests() == 2 and t.Browses() == 1)
t.AhShown(true)
t.Fire("AUCTION_HOUSE_CLOSED")
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("and on Blizzard's own window it scans", t.Requests() == 3)

t = Setup(true, false, true)
Check("Page by Page Only follows the age row", t.card.rows[9].key == "ahPagedOnly")
t.settings.Set("ahPagedOnly", true)
t.Fire("AUCTION_HOUSE_SHOW")
t.Button().click()
Check("on, a click with the fast scan free pages straight away", t.Requests() == 0 and t.Browses() == 1
    and t.Paging() and t.messages[#t.messages] == "Naowh AH: reading the auction house page by page.")
t.Fire("AUCTION_HOUSE_CLOSED")
t.settings.Set("ahAutoScan", true)
t.Fire("AUCTION_HOUSE_SHOW")
t.Run(1)
Check("and so does Scan on Opening", t.Requests() == 0 and t.Browses() == 2)

local BAY = {}
for i = 1, 25 do BAY[2000 + i] = 300 + i end
BAY[10] = 120
local realm = {
    [110] = { "Alliance", { [10] = 40, [11] = 7 } },
    [113] = { "Horde", { [10] = 1 } },
    [120] = { "Blackwater", { [10] = 80, [11] = 12 } },
    [121] = { "Blackwater", BAY },
    [122] = { "Blackwater", { [10] = 100 } },
    [123] = { "Blackwater", {} },
}
t = Setup(true, false, true, nil, nil, Feed(realm))
Check("the other house you can reach is the realm's Blackwater house", t.ns.AuctionOtherHouse() == "Blackwater"
    and t.ns.AuctionHouseKey() == "Realm-Alliance")
local there, thereAt, known = t.ns.AuctionOtherPrice(10)
Check("its price is the middle of the region's Blackwater houses until one is known to be this realm's",
    there == 100 and thereAt == FEED_TIME and known == false)
Check("your own house still reads its own price", t.ns.AuctionPrice(10) == 40 and t.ns.AuctionPrice(11) == 7)
Check("an item no Blackwater house lists has no price there", t.ns.AuctionOtherPrice(1001) == nil
    and t.ns.AuctionOtherPrice(nil) == nil)
local decodes = t.Decodes()
Check("reading one house never throws away the other's decoded prices", t.ns.AuctionPrice(10) == 40
    and t.ns.AuctionOtherPrice(11) == 12 and t.ns.AuctionPrice(11) == 7 and t.Decodes() == decodes)

t.Npc("Alliance")
t.Fire("AUCTION_HOUSE_SHOW")
Check("at your faction's auctioneer nothing changes", t.ns.AuctionHouseKey() == "Realm-Alliance"
    and t.ns.AuctionPrice(10) == 40 and t.ns.AuctionOtherPrice(10) == 100)
t.Fire("AUCTION_HOUSE_CLOSED")
t.Npc(false)
t.Territory("friendly")
t.Fire("AUCTION_HOUSE_SHOW")
Check("an auctioneer who reads as neither faction in your faction's own territory is still your faction's",
    t.ns.AuctionHouseKey() == "Realm-Alliance" and t.ns.AuctionOtherHouse() == "Blackwater"
    and t.ns.AuctionPrice(10) == 40)
t.Fire("AUCTION_HOUSE_CLOSED")
t.Territory("contested")
t.Fire("AUCTION_HOUSE_SHOW")
Check("at an auctioneer of neither faction the house is Blackwater, and the other one your faction's",
    t.ns.AuctionHouseKey() == "Realm-Blackwater" and t.ns.AuctionOtherHouse() == "Alliance"
    and t.ns.AuctionPrice(10) == 100 and t.ns.AuctionOtherPrice(10) == 40)
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("a scan there is kept as Blackwater's and never as your faction's", t.House("Realm-Blackwater").prices[10] == 49
    and t.House("Realm-Alliance") == nil and t.ns.AuctionPrice(10) == 49)
t.Fire("AUCTION_HOUSE_CLOSED")
there, thereAt, known = t.ns.AuctionOtherPrice(10)
Check("away from it your faction's house is yours again, and Blackwater reads your scan there, a house now known",
    t.ns.AuctionHouseKey() == "Realm-Alliance" and t.ns.AuctionPrice(10) == 40 and there == 49
    and thereAt == t.Now() and known == true)
Check("which still leaves the release's middle for what the scan does not list", t.ns.AuctionOtherPrice(11) == 12)

local bay = {}
for id, each in pairs(BAY) do bay[id] = each end
bay[10] = 119
t = Setup(true, false, true, nil, nil, Feed(realm))
t.PricedAt("Realm-Blackwater", bay, 7200)
there, thereAt = t.ns.AuctionOtherPrice(10)
Check("a scan at Blackwater finds this realm's Blackwater house, whose newer price is then read",
    there == 120 and thereAt == FEED_TIME)
Check("and your faction's house is found on its own, from your scans there", t.ns.AuctionPrice(10) == 40)

t = Setup(true, false, true)
Check("with no release prices and no scan there, the other house prices nothing",
    t.ns.AuctionOtherPrice(10) == nil and t.ns.AuctionOtherHouse() == "Blackwater")
t = Setup(true, false, true)
t.Faction(nil)
Check("before your faction is known there is no other house", t.ns.AuctionOtherHouse() == nil
    and t.ns.AuctionOtherPrice(10) == nil)

t = Setup(true, false, true, nil, true)
t.Priced({ [10] = 49, [20] = 70 }, 7200)
local tsmAsked = {}
local tsm = { GetCustomPriceValue = function(source, item)
    tsmAsked[#tsmAsked + 1] = source .. " " .. item
    if item == "i:10" then return 555 end
    return nil, "no price"
end }
local tsmRow
for _, row in ipairs(t.card.rows) do if row.key == "ahTsm" then tsmRow = row end end
Check("TSM Prices sits just above Prices From, and is unavailable without TSM",
    tsmRow == t.card.rows[#t.card.rows - 2] and t.card.rows[#t.card.rows - 1].key == "ahSource"
    and tsmRow.needs() == false)
t.env.TSM_API = tsm
Check("with TSM loaded it is free, and off it asks TSM nothing", tsmRow.needs() == true
    and t.ns.AuctionPrice(10) == 49 and #tsmAsked == 0)
t.settings.Set("ahTsm", true)
local tsmPrice, tsmAt = t.ns.AuctionPrice(10)
Check("on, an item TSM prices is its lowest buyout, with no age", tsmPrice == 555 and tsmAt == nil
    and tsmAsked[1] == "dbminbuyout i:10")
Check("an item TSM has no price for keeps the scan's", t.ns.AuctionPrice(20) == 70)
Check("and asks for TSM's market value when it has no lowest buyout", tsmAsked[#tsmAsked] == "dbmarket i:20")
lines = t.Tooltip(10)
Check("its tooltip line says TSM in place of an age", #lines == 1 and lines[1].right == "555c |cff808080each, TSM|r")
lines = t.Tooltip(20)
Check("and a scanned one keeps its age", #lines == 1 and lines[1].right == "70c |cff808080each, 2h ago|r")
tsm.GetCustomPriceValue = function() error("TSM failed") end
Check("an error inside TSM falls back to the scan", t.ns.AuctionPrice(10) == 49)
t.env.TSM_API = nil
Check("and TSM gone again is the scan", t.ns.AuctionPrice(10) == 49)
t = Setup(true, false, true, nil, true)
t.env.TSM_API = { GetCustomPriceValue = function() return 555 end }
t.settings.Set("ahTsm", true)
lines = t.Tooltip(10)
Check("with no scan at all a TSM price still shows", #lines == 1 and lines[1].right == "555c |cff808080each, TSM|r")

t = Setup(true, false, true)
t.Priced({ [10] = 49 }, 7200)
local noAtrRow
for _, row in ipairs(t.card.rows) do if row.key == "ahAuctionator" then noAtrRow = row end end
Check("Auctionator Prices is unavailable without an addon answering its API",
    noAtrRow and noAtrRow.needs() == false)
t.settings.Set("ahAuctionator", true)
Check("a stored on without a provider falls back to the scan", t.ns.AuctionPrice(10) == 49)
t.env.Auctionator = 1
Check("a stray Auctionator global is not a provider", noAtrRow.needs() == false
    and t.ns.AuctionPrice(10) == 49)
t.env.Auctionator = nil

t = Setup(true, false, true, nil, true)
t.Priced({ [10] = 49, [20] = 70 }, 7200)
local atrAsked, atrUpdates = {}, {}
t.env.Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, itemID)
        atrAsked[#atrAsked + 1] = caller .. " " .. itemID
        if itemID == 10 then return 444 end
    end,
    RegisterForDBUpdate = function(caller, callback) atrUpdates[#atrUpdates + 1] = { caller, callback } end,
} } }
local marketRefreshes, profRefreshes = 0, 0
t.ns.MarketRefresh = function() marketRefreshes = marketRefreshes + 1 end
t.ns.ProfWindowRefresh = function() profRefreshes = profRefreshes + 1 end
local atrRow
for _, row in ipairs(t.card.rows) do if row.key == "ahAuctionator" then atrRow = row end end
Check("Auctionator Prices is free while an addon answers Auctionator's price API",
    atrRow and atrRow.needs() == true)
t.settings.Set("ahAuctionator", false)
Check("off it asks the provider nothing", t.ns.AuctionPrice(10) == 49 and #atrAsked == 0
    and #atrUpdates == 0)
t.settings.Set("ahAuctionator", true)
local atrPrice, atrAt = t.ns.AuctionPrice(10)
Check("on, an item Auctionator prices is its price, with no age", atrPrice == 444 and atrAt == nil
    and atrAsked[1] == "NaowhForever 10")
Check("an item Auctionator has no price for keeps the scan's", t.ns.AuctionPrice(20) == 70)
Check("the first price asked registers once for Auctionator's database updates", #atrUpdates == 1
    and atrUpdates[1][1] == "NaowhForever")
local mediansChanged = 0
t.ns.MarketMediansChanged = function() mediansChanged = mediansChanged + 1 end
marketRefreshes, profRefreshes = 0, 0
atrUpdates[1][2]()
Check("an Auctionator update refreshes The Market and Professions", marketRefreshes == 1 and profRefreshes == 1)
Check("but tells it of no new medians, so Sell's holds stay", mediansChanged == 0)
lines = t.Tooltip(10)
Check("its tooltip line says Auctionator in place of an age", #lines == 1
    and lines[1].right == "444c |cff808080each, Auctionator|r")
t.env.TSM_API = { GetCustomPriceValue = function() return 555 end }
t.settings.Set("ahTsm", true)
lines = t.Tooltip(10)
Check("with TSM Prices on too, TSM's price comes first", t.ns.AuctionPrice(10) == 555
    and lines[1].right == "555c |cff808080each, TSM|r")
t.env.TSM_API.GetCustomPriceValue = function() return nil, "no price" end
lines = t.Tooltip(10)
Check("and an item TSM has no price for is Auctionator's, labelled Auctionator",
    lines[1].right == "444c |cff808080each, Auctionator|r")
t.env.TSM_API = nil
t.settings.Set("ahTsm", false)
t.settings.Set("ahAuctionator", false)
marketRefreshes, profRefreshes = 0, 0
atrUpdates[1][2]()
Check("with Auctionator Prices off an update refreshes nothing", marketRefreshes == 0 and profRefreshes == 0)
t.settings.Set("ahAuctionator", true)
t.ns.AuctionPrice(10)
Check("turning it back on does not register again", #atrUpdates == 1)
local askedBefore = #atrAsked
t.ns.PriceShareOwned = function() return true end
t.settings.Set("ahAuctionator", false)
Check("Prices for Other Addons' own stand-in is not an Auctionator price source",
    atrRow.needs() == false and t.ns.AuctionPrice(10) == 49 and #atrAsked == askedBefore)
t.settings.Set("ahAuctionator", true)
Check("even with Auctionator Prices on it is not asked", t.ns.AuctionPrice(10) == 49
    and #atrAsked == askedBefore)
t.ns.PriceShareOwned = nil
t.env.Auctionator.API.v1.GetAuctionPriceByItemID = function() error("Auctionator failed") end
Check("an error inside Auctionator falls back to the scan", t.ns.AuctionPrice(10) == 49)

t = Setup(true, false, true, nil, true)
t.Priced({ [10] = 49, [20] = 70, [30] = 90 }, 7200)
local atrUpdate
t.env.Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(_, itemID)
        if itemID == 10 or itemID == 30 then return 444 end
    end,
    RegisterForDBUpdate = function(_, callback) atrUpdate = callback end,
} } }
t.env.TSM_API = { GetCustomPriceValue = function(source, item)
    if item == "i:10" or item == "i:20" then return source == "dbminbuyout" and 555 or nil end
    if item == "i:30" and source == "dbmarket" then return 333 end
end }
t.settings.Set("ahTsm", true)
t.settings.Set("ahAuctionator", true)
local srcRow
for _, row in ipairs(t.card.rows) do if row.key == "ahSource" then srcRow = row end end
Check("Prices From needs both Auctionator Prices and TSM Prices", srcRow and srcRow.needs[1] == "ahAuctionator"
    and srcRow.needs[2] == "ahTsm" and srcRow.choice[2][1] == "auto")
Check("TSM First, the default's value, is how it always worked", t.ns.AuctionPrice(10) == 555)
Check("an item with only a TSM market value takes it ahead of Auctionator's", t.ns.AuctionPrice(30) == 333)
local srcProf, srcMarket, srcChanged = 0, 0, 0
t.ns.ProfWindowRefresh = function() srcProf = srcProf + 1 end
t.ns.MarketRefresh = function() srcMarket = srcMarket + 1 end
t.ns.AuctionPricesChanged = function() srcChanged = srcChanged + 1 end
t.settings.Set("ahSource", "auctionator")
Check("changing Prices From refreshes Professions, The Market and the price listeners", srcProf == 1
    and srcMarket == 1 and srcChanged == 1)
Check("Auctionator First takes Auctionator's price", t.ns.AuctionPrice(10) == 444)
Check("and TSM's for an item Auctionator has no price for", t.ns.AuctionPrice(20) == 555)
lines = t.Tooltip(20)
Check("labelled TSM", lines[1].right == "555c |cff808080each, TSM|r")
lines = t.Tooltip(10)
Check("Auctionator's is labelled Auctionator", lines[1].right == "444c |cff808080each, Auctionator|r")
t.settings.Set("ahSource", "auto")
Check("Auto with no Auctionator scan seen is TSM first", t.ns.AuctionPrice(10) == 555)
t.Fire("AUCTION_HOUSE_SHOW")
Check("opening the auction house registers for Auctionator's updates", atrUpdate ~= nil)
atrUpdate()
Check("after an Auctionator scan Auto is Auctionator first", t.ns.AuctionPrice(10) == 444
    and t.ns.AuctionPrice(20) == 555)
t.Advance(3599)
Check("for the rest of the hour", t.ns.AuctionPrice(10) == 444)
t.Advance(1)
Check("and TSM first once the scan is an hour old", t.ns.AuctionPrice(10) == 555)
t.settings.Set("ahAuctionator", false)
atrUpdate()
t.settings.Set("ahAuctionator", true)
Check("an update while Auctionator Prices is off is not counted as a scan", t.ns.AuctionPrice(10) == 555)

t = Setup(true, false, true, nil, true)
t.Priced({ [10] = 49, [20] = 70, [30] = 90 }, 7200)
local guildRow = t.card.rows[#t.card.rows]
Check("Guild Price Data is the card's last row and unavailable without the guild price addon",
    guildRow.key == "ahGuild" and guildRow.needs() == false)
t.settings.Set("ahGuild", true)
Check("a stored on without the addon falls back to the scan", t.ns.AuctionPrice(10) == 49)
t.env.GoonbergTerminal = { ValuePrice = function() return 1 end }
Check("a global without its price methods is not a source", guildRow.needs() == false
    and t.ns.AuctionPrice(10) == 49)
local guildAsked = {}
local guildHome, guildNeutral = { [10] = 333.6, [20] = 222 }, { [10] = 111 }
t.env.GoonbergTerminal = {
    Market = function(_, which) return which == "neutral" and guildNeutral or guildHome end,
    ValuePrice = function(self, itemID, market)
        guildAsked[#guildAsked + 1] = itemID
        if self == t.env.GoonbergTerminal then return market[itemID] end
    end,
}
t.settings.Set("ahGuild", false)
Check("with the addon loaded it is free, and off it asks nothing", guildRow.needs() == true
    and t.ns.AuctionPrice(10) == 49 and #guildAsked == 0)
local guildRefreshes = 0
t.ns.MarketRefresh = function() guildRefreshes = guildRefreshes + 1 end
t.settings.Set("ahGuild", true)
Check("turning it on refreshes The Market", guildRefreshes == 1)
local guildPrice, guildAt = t.ns.AuctionPrice(10)
Check("on, an item the guild prices is its price in whole copper, with no age", guildPrice == 333
    and guildAt == nil)
Check("an item the guild has no price for keeps the scan's", t.ns.AuctionPrice(30) == 90)
lines = t.Tooltip(10)
Check("its tooltip line says guild in place of an age", #lines == 1
    and lines[1].right == "333c |cff808080each, guild|r")
t.env.TSM_API = { GetCustomPriceValue = function(_, item) if item == "i:10" then return 555 end end }
t.settings.Set("ahTsm", true)
Check("TSM's price comes before the guild's", t.ns.AuctionPrice(10) == 555)
Check("and the guild's before the old scan for an item TSM has no price for", t.ns.AuctionPrice(20) == 222)
t.env.TSM_API = nil
t.Advance(-6900)
Check("a scan of your own under an hour old comes before the guild's", t.ns.AuctionPrice(10) == 49)
t.Advance(6900)
t.Npc(false)
t.Territory("contested")
t.Fire("AUCTION_HOUSE_SHOW")
Check("at a neutral auction house it asks for the guild's neutral prices", t.ns.AuctionPrice(10) == 111)
t.Fire("AUCTION_HOUSE_CLOSED")
Check("and away from it for your faction's again", t.ns.AuctionPrice(10) == 333)
t.env.GoonbergTerminal.ValuePrice = function() return "333" end
Check("an answer that is not a number is no price", t.ns.AuctionPrice(10) == 49)
t.env.GoonbergTerminal.ValuePrice = function() error("guild prices failed") end
Check("an error inside the addon falls back to the scan", t.ns.AuctionPrice(10) == 49)

t = Setup(true, false, true, nil, true)
t.Priced({ [10] = 49, [20] = 70 }, 300)
t.env.TSM_API = { GetCustomPriceValue = function() return 555 end }
t.settings.Set("ahTsm", true)
Check("a scan of your own under an hour old comes before TSM's price", t.ns.AuctionPrice(10) == 49)
lines = t.Tooltip(10)
Check("and the tooltip gives the scan's age", lines[1].right == "49c |cff808080each, 5m ago|r")
t.Advance(3300)
Check("TSM's comes first again once the scan is an hour old", t.ns.AuctionPrice(10) == 555)
t.ns.AuctionSeen(10, 40, 3, true)
t.ns.AuctionSeenDone()
Check("and a price from listings you just looked at comes before it", t.ns.AuctionPrice(10) == 40
    and t.ns.AuctionPrice(20) == 555)
t.env.Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function() return 444 end,
    RegisterForDBUpdate = function(_, callback) atrUpdate = callback end,
} } }
t.settings.Set("ahAuctionator", true)
t.settings.Set("ahSource", "auctionator")
t.Fire("AUCTION_HOUSE_SHOW")
atrUpdate()
Check("nor does Auctionator's, even just after its scan", t.ns.AuctionPrice(10) == 40
    and t.ns.AuctionPrice(20) == 444)

local THREAD, THREAD_AT_VENDOR, LINEN = 4291, "500c", 2589
t = Setup(true, false, true)
t.Priced({ [THREAD] = 519 }, 300)
t.settings.Set("ahVendor", true)
Check("the vendor line alone hooks the item tooltip", t.PostCalls() == 1)
lines = t.Tooltip(THREAD)
Check("an item vendors sell says so, with what one costs there", #lines == 1
    and lines[1].left == "Sold by Vendors" and lines[1].right == THREAD_AT_VENDOR)
Check("an item no vendor sells gets no line", #t.Tooltip(LINEN) == 0)
t.settings.Set("ahTooltip", true)
lines = t.Tooltip(THREAD)
Check("it sits under the item's auction price", #lines == 2 and lines[1].left == "Market Price"
    and lines[1].right == "519c |cff808080each, 5m ago|r" and lines[2].right == THREAD_AT_VENDOR)
t.settings.Set("ahVendor", false)
Check("and goes when it is turned off", #t.Tooltip(THREAD) == 1)

local BELT = 501
local BEAR = "|cff1eff00|Hitem:501::::::7::60|h[Belt of the Bear]|h|r"
local BEAR_TOO = "|cff1eff00|Hitem:501::::::7:12345:60|h[Belt of the Bear]|h|r"
local MONKEY = "|cff1eff00|Hitem:501::::::8::60|h[Belt of the Monkey]|h|r"
local EAGLE = "|cff1eff00|Hitem:501::::::9::60|h[Belt of the Eagle]|h|r"
local PLAIN = "|cff1eff00|Hitem:501::::::::60|h[Belt]|h|r"
t = Setup(true, false, true, false, true)
t.Fire("AUCTION_HOUSE_SHOW")
t.Listing(4, BELT, 1, 900, BEAR)
t.Listing(5, BELT, 1, 400, MONKEY)
t.Listing(6, BELT, 1, 1000, BEAR_TOO)
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("a fast scan still prices gear at its cheapest variant", t.ns.AuctionPrice(BELT) == 400)
Check("and each random suffix at its own lowest, by the link", t.ns.AuctionPrice(BELT, BEAR) == 900
    and t.ns.AuctionPrice(BELT, BEAR_TOO) == 900 and t.ns.AuctionPrice(BELT, MONKEY) == 400)
Check("a suffix price is dated by the scan", select(2, t.ns.AuctionPrice(BELT, BEAR)) == t.Now())
Check("a suffix the scan did not see, or a link without one, takes the item's price",
    t.ns.AuctionPrice(BELT, EAGLE) == 400 and t.ns.AuctionPrice(BELT, PLAIN) == 400)
Check("only a suffix link has a suffix price", t.ns.AuctionSuffixPrice(BELT, BEAR) == 900
    and t.ns.AuctionSuffixPrice(BELT, PLAIN) == nil and t.ns.AuctionSuffixPrice(BELT, EAGLE) == nil)
Check("non-gear keeps no suffix table", t.House("Realm-Alliance").suffixes[10] == nil)
local _, suffixLinks = t.ns.AuctionSuffixes(BELT)
Check("each variant keeps its item link to be weighed", suffixLinks["Belt of the Monkey"] == "item:501::::::8::60"
    and suffixLinks["Belt of the Bear"]:find("^item:501::::::7:") ~= nil)
lines = t.Tooltip(BELT, BEAR)
Check("the tooltip shows the hovered variant's price", lines[1].right:find("^900c") ~= nil)
lines = t.Tooltip(BELT, MONKEY)
Check("and another variant's own", lines[1].right:find("^400c") ~= nil)
local BEAR_KEY, EAGLE_KEY = { itemID = BELT, itemSuffix = 7 }, { itemID = BELT, itemSuffix = 9 }
t.ns.AuctionSeenSuffix(BELT, "Belt of the Bear", 950, nil, BEAR_KEY)
t.ns.AuctionSeenDone()
Check("a higher sighting of one variant does not raise it", t.ns.AuctionPrice(BELT, BEAR) == 900)
t.Advance(60)
t.ns.AuctionSeenSuffix(BELT, "Belt of the Bear", 950, true, BEAR_KEY)
t.ns.AuctionSeenDone()
Check("a sighting of the whole variant replaces it, dated on its own", t.ns.AuctionPrice(BELT, BEAR) == 950
    and select(2, t.ns.AuctionPrice(BELT, BEAR)) == t.Now() and t.ns.AuctionScanTime() == t.Now() - 60)
t.ns.AuctionSeenSuffix(BELT, "Belt of the Eagle", 700, nil, EAGLE_KEY)
t.ns.AuctionSeenDone()
Check("and a variant seen first is kept", t.ns.AuctionPrice(BELT, EAGLE) == 700)
_, suffixLinks = t.ns.AuctionSuffixes(BELT)
Check("with a link made from its key", suffixLinks["Belt of the Eagle"] == "item:501::::::9")
t.Listing(4, nil, 0, 0)
t.Listing(5, nil, 0, 0)
t.Listing(6, nil, 0, 0)
t.Advance(901)
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("a scan with no suffixed gear forgets the old ones", t.House("Realm-Alliance").suffixes == nil
    and t.House("Realm-Alliance").suffixSeen == nil and t.ns.AuctionPrice(BELT, BEAR) == nil)

t = Paged()
t.Button().click()
local bear, monkey = Row(BELT, 300, 1, 7), Row(BELT, 200, 2, 8)
bear.itemKey.name, monkey.itemKey.name = "Belt of the Bear", "Belt of the Monkey"
t.Page({ bear, monkey, Row(BELT, 250, 1, 9) }, true)
t.Flush()
Check("a page by page scan keeps each suffix it can name", t.ns.AuctionPrice(BELT, BEAR) == 300
    and t.ns.AuctionPrice(BELT, MONKEY) == 200 and t.ns.AuctionPrice(BELT, EAGLE) == 200)

t = Setup(true, false, true)
t.Fire("AUCTION_HOUSE_SHOW")
t.Total(6)
t.Listing(0, 10, 1, 20)
t.Listing(1, 10, 2, 100)
t.Listing(2, 10, 3, 210)
t.Listing(3, 10, 1, 900)
t.Listing(4, 20, 2, 60)
t.Listing(5, 20, 2, 80)
local newMedians = 0
t.ns.MarketMediansChanged = function() newMedians = newMedians + 1 end
t.Button().click()
t.Fire("REPLICATE_ITEM_LIST_UPDATE")
t.Flush()
Check("a finished fast scan tells The Market its medians are new", newMedians == 1)
local medians, mediansAt = t.ns.AuctionMedianList()
Check("a fast scan keeps each item's median, by quantity, past one cheap single", t.ns.AuctionPrice(10) == 20
    and medians[10] == 70 and mediansAt == t.Now())
Check("the lower of two middles", medians[20] == 30)
t.Advance(120)
t.Button().click()
t.Page({ Row(10, 5, 1) }, true)
t.Flush()
Check("a page by page scan, which has only the lowest, leaves the medians", t.ns.AuctionPrice(10) == 5
    and t.ns.AuctionMedianList()[10] == 70 and select(2, t.ns.AuctionMedianList()) == mediansAt
    and newMedians == 1)

local MEDIAN_FEED = { time = FEED_TIME, regions = { [1] = { [110] = { faction = "Alliance", prices = "a:z::1e,1:7:3" } } },
    middles = { [1] = { Alliance = "a:z::1e,1:7:3" } } }
t = Setup(true, false, true, nil, nil, MEDIAN_FEED)
medians, mediansAt = t.ns.AuctionMedianList()
Check("the release's prices carry a median after an empty count", medians[10] == 50 and mediansAt == FEED_TIME
    and t.ns.AuctionPrice(10) == 35 and t.ns.AuctionListed(10) == nil)
Check("and a count with no median as before", medians[11] == nil and t.ns.AuctionListed(11) == 3)
t.ns.Market = {}
Load({ "NaowhForever_Market/Constants.lua", "NaowhForever_Market/Groups.lua" }, t.env)
local Groups = t.ns.Market.Groups
Groups.Create("Herbs")
Check("a group's Market Value is as old as the release's prices", Groups.MarketAge("Herbs", 10) == t.Now() - FEED_TIME
    and Groups.Stale("Herbs", 10) == nil)
t.Advance(8 * 86400)
Check("and grows stale with them", Groups.Stale("Herbs", 10) == math.floor((t.Now() - FEED_TIME) / 86400))
t.Priced({ [10] = 40 }, 7200)
t.House("Realm-Alliance").medians, t.House("Realm-Alliance").medianTime = { [10] = 45 }, t.Now() - 7200
Check("your own fast scan's medians come first, as its prices do", t.ns.AuctionMedianList()[10] == 45)

print("auction prices: " .. checks .. " checks passed")
