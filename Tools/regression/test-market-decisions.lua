-- Price comparisons, saved targets and confirmed repost reminders in both layouts.
local checks = 0
local function Check(label, ok)
    assert(ok, label)
    checks = checks + 1
end
local function Clear(t) for k in pairs(t) do t[k] = nil end end
local function Idle() end
local saved, menus, times, counts = {}, {}, {}, {}
local now, event, loads, prompt = 1000000, nil, 0, ""
local ns = {
    Lower = string.lower, OnApply = Idle, Print = Idle,
    Shared = {
        CharacterData = function(key, create)
            if create and not saved[key] then saved[key] = {} end
            return saved[key]
        end,
        Items = { Name = tostring }, Parts = { Coins = tostring },
        Decode = { Text = function(s) return s end },
        Inventory = { Mine = Idle, Count = function() return 0 end },
    },
    PromptText = function(_, _, _, callback) callback(prompt) end,
    Confirm = function(_, callback) callback() end,
}
local root = {}
function root:CreateTitle() end
function root:CreateButton(label, callback)
    menus[label] = callback
    return self
end
function root:SetEnabled() end
local toggleOwner
function ns.ContextMenu(owner, fill, toggle) toggleOwner = toggle and owner; fill(nil, root) end
local m = {
    C = { AVERAGE_MIN_DAYS = 3, RUN_MIN = 300, SECONDS_PER_DAY = 86400, MAX_ROWS = 50 },
    Settings = { OnChange = Idle }, On = function() return true end, Tools = function() return true end,
    History = { Series = function(id)
        loads = loads + 1
        if id == 4 then return {} end
        if id == 3 then return { 530, 540, 550 } end
        if id == 1 then return { 100, false, 90, 110, 100, 99999 } end
        return { 110, 120 }
    end },
    HouseData = function() return times end,
    Crafts = { Made = function() return { made = 3, cost = 150 } end },
    Runs = {
        List = function() return { { map = 1, start = 0, last = 3600, items = { [1] = 60 } },
            { map = 2, start = 0, last = 1, items = { [1] = 5000 } } } end,
        Hours = function() return 1 end,
    },
}
ns.Market = m
local env = setmetatable({
    NaowhForever = ns, wipe = Clear, GetServerTime = function() return now end,
    C_Item = { GetItemCount = function(id) return counts[id] or 0 end },
    C_Map = { GetMapInfo = function() return { name = "Vale" } end },
    C_AuctionHouse = {
        GetNumCommoditySearchResults = function() return 3 end,
        GetCommoditySearchResultInfo = function(_, i)
            return { unitPrice = i * 50, quantity = i == 3 and 100 or 1, numOwnerItems = i == 1 and 1 or 0 }
        end,
    },
    CreateFrame = function() return { RegisterEvent = Idle, SetScript = function(_, _, fn) event = fn end } end,
}, { __index = _G })
env._G = env
for _, file in ipairs({ "Decisions", "Restock", "Repost" }) do
    setfenv(assert(loadfile("NaowhForever_Market/" .. file .. ".lua")), env)()
end
local d, r, p = m.Decisions, m.Restock, m.Repost
Check("a single extreme scan cannot skew the median", d.Baseline(1) == 100)
Check("discount against recorded days", d.Assess(1, 80) == "Great Deal  -20%" and loads == 1)
for amount, rating in pairs({ [81] = "Good Price", [90] = "Good Price", [91] = "Typical Price",
    [109] = "Typical Price", [110] = "Expensive", [124] = "Expensive", [125] = "Overpriced" }) do
    Check("price band at " .. amount, d.Assess(1, amount):find(rating, 1, true))
end
Check("short samples do not get a buy recommendation", d.Assess(2, 80) == "Limited history")
Check("thin stock", d.Assess(1, 100, 1, nil, 1) == "Thin market")
Check("price spike", d.Assess(1, 160) == "Price spike")
local price, units, second, total = d.Live(1)
Check("own stock excluded and cheap bait flagged", price == 100 and d.Assess(1, price, units, second, total):find("bait"))
d.Reset()
Check("a fresh scan invalidates cached baselines", d.Baseline(1) == 100 and loads == 3)
local best, craft, farm = d.Compare(1, 4, 400)
Check("round up recipe batches and ignore short runs", best == "Craft" and craft:find("300") and farm:find("4 min"))
times.gold = 0.1
Check("farm wins when time value is lower", d.Compare(1, 4, 400) == "Farm")
Check("buy wins at a lower actual quote", d.Compare(1, 4, 20) == "Buy")
local function CardTest()
    local plots, clicks = 0, 0
    local function Widget()
        return { SetPoint = Idle, SetSize = Idle, SetHeight = Idle, EnableMouse = Idle, HookScript = Idle,
            SetScript = function(self, key, fn) self[key] = fn end, SetWidth = Idle, SetWordWrap = Idle, SetJustifyH = Idle,
            SetAllPoints = Idle, SetTextColor = Idle, Hide = Idle, SetTexture = Idle,
            SetText = function(self, text) self.text = text end,
            SetShown = function(self, visible) self.shown = visible end }
    end
    env.CreateFrame, env.C_Item.GetItemIconByID = Widget, tostring
    local loaded, callback = {}, nil
    env.C_Item.GetItemNameByID = function(id) return loaded[id] end
    env.C_Item.IsItemDataCachedByID = env.C_Item.GetItemNameByID
    env.C_Item.GetItemInfoInstant = Idle
    env.C_AuctionHouse.MakeItemKey = function(id) return { itemID = id } end
    env.C_AuctionHouse.GetItemKeyInfo = function(key)
        if key.itemID == 3 then return { itemName = "Runecloth" } end
    end
    ns.Shared.Items.OnLoaded = function(_, fn) callback = fn end
    ns.THEME, ns.Font, ns.Solid, ns.Border = { fg = {} }, Widget, Widget, Idle
    ns.Button = function(_, _, _, _, click) local w = Widget(); w.click = click; return w end
    ns.PrimaryButton = Idle
    ns.SetButtonText = Widget().SetText
    ns.Shared.Parts.ItemIcon = function() return { texture = Widget(), SetPoint = Idle } end
    m.Style, m.Watch = { HAVE_RGB = {}, RED_RGB = {} }, { Target = Idle }
    m.Cart = { StockText = function() return "Bags 3" end }
    m.Spark = { New = function()
        local w = Widget()
        w.Paint = function() plots = plots + 1 end
        return w
    end }
    setfenv(assert(loadfile("NaowhForever_Market/View/PriceCard.lua")), env)()
    local card = m.PriceCard.New({}, 360, function() clicks = clicks + 1 end)
    card.id, card.price = 3, 473
    m.PriceCard.Paint(card)
    Check("Runecloth card preserves copper", card.current.text == "473" and card.median.text == "540"
        and card.verdict.text == "Good Price  -12%" and card.stock.text == "Bags 3")
    Check("auction name before item cache", card.name.text == "Runecloth")
    local match, live = m.PriceCard.Match(card, "runecloth")
    Check("exact recent uses selected icon ID and live price", match == 3 and live == 473)
    Check("partial query has no guessed item", m.PriceCard.Match(card, "rune") == nil)
    local earlier = callback
    card.id = 4
    earlier()
    Check("old callback ignored after switching", clicks == 0)
    m.PriceCard.Paint(card)
    loaded[4] = "Morning Glory Dew"
    callback()
    Check("cold item requests a redraw", clicks == 1)
    m.PriceCard.Paint(card)
    Check("loaded item replaces temporary text", card.name.text == loaded[4])
    clicks, card.id, loaded[3] = 0, 3, "Runecloth"
    m.PriceCard.Paint(card)
    local plot, tip = card.spark, {}
    env.GetCursorPosition = function() return 144 end
    env.date, m.C.HISTORY_DAYS = os.date, 14
    env.GameTooltip = { SetOwner = Idle, SetText = function(_, s) tip.day = s end,
        AddLine = function(_, s, red) if red then tip.value = s end end, Show = Idle, IsOwned = Idle }
    plot.GetWidth = env.GetCursorPosition
    plot.GetEffectiveScale = function() return 1 end
    plot.GetLeft = function() return 0 end
    plot.today, plot.series = 14, { [14] = 540 }
    plot.OnEnter(plot)
    Check("graph shows the hovered price and date", tip.day == "Jan 15, 1970" and tip.value == "540")
    env.GetCursorPosition = function() return 0 end
    plot.OnUpdate(plot)
    Check("missing day is explicit", tip.value == "No scan")
    plot.OnLeave(plot)
    Check("graph polling ends on leave", not plot.OnUpdate)
    plot.today = nil
    local watched
    m.Dock = { Refresh = Idle }
    m.Watch.Set = function(id, target) watched = { id, target }; return true end
    card.watch.click()
    Check("Watch Price toggles on the actual button", toggleOwner == card.watch)
    menus["15% below median   459"]()
    Check("one click watches at 15 percent below median", watched[1] == 3 and watched[2] == 459)
    card.watch.click()
    menus["Custom price / manage watch"]()
    m.PriceCard.Paint(card)
    Check("alert editor reuses the same history", clicks == 1 and card.editing and plots == 1)
    m.Decisions.Reset()
    m.PriceCard.Paint(card)
    Check("a new scan redraws the graph", plots == 2)
    m.Crafts.Made = Idle
    card.compare.click()
    m.PriceCard.Paint(card)
    Check("raw materials show unit savings inline", card.expanded and not card.editing and card.lines[1].text:find("67"))
    local totalCost, savings = d.Bulk(540, 486, 162)
    Check("Runecloth bulk totals", totalCost == 78732 and savings == 8748)
    Check("skip marginal deals", not d.Bulk(540, 487, 162))
    Check("watch presets round down", d.Target(540, 10) == 486 and d.Target(540, 15) == 459 and d.Target(541, 20) == 432)
    local added = 0
    ns.Professions = { C = { MAX_ITEMS = 9999 }, Shopping = { AddToQuantity = function(id, quantity)
        if id == 3 then added = added + quantity end
        return quantity
    end } }
    local oldCart = m.Cart
    setfenv(assert(loadfile("NaowhForever_Market/UI/Cart.lua")), env)()
    local inv = ns.Shared.Inventory
    local mine, alt, other = {}, {}, {}
    ns.Shared.Inventory = {
        Mine = function() return mine end, Chars = function() return { mine, alt, other } end,
        SameRealm = function(rec) return rec ~= other end,
        Count = function(_, place) return place == "mail" and 3 or 1 end,
    }
    Check("mail and same-realm alts included once", m.Cart.StockText(3) == "Bags 0   Bank 1   Mail 3   Alts 5   Total 9")
    ns.Shared.Inventory = inv
    m.Cart.StockText = oldCart.StockText
    local auctionHouse = env.C_AuctionHouse
    local livePrice = 487
    env.C_AuctionHouse = {
        GetNumCommoditySearchResults = function() return 1 end,
        GetCommoditySearchResultInfo = function() return { unitPrice = livePrice, quantity = 172, numOwnerItems = 10 } end,
    }
    card.price, card.units = 486, 162
    m.PriceCard.Paint(card)
    Check("offer shows total and savings", card.bulk.shown and card.summary.text:find("78732") and card.summary.text:find("8748"))
    card.add.click()
    Check("changed price blocks stale add", added == 0)
    livePrice = 486
    card.add.click()
    Check("only available third party stock is added", added == 162)
    card.units, card.second, card.total = 1, 1000, 400
    m.PriceCard.Paint(card)
    Check("bait warnings suppress bulk actions", not card.bulk.shown)
    local offers = { { unitPrice = 480, quantity = 100, numOwnerItems = 3 },
        { unitPrice = 488, quantity = 138 }, { unitPrice = 489, quantity = 448 } }
    env.C_AuctionHouse.GetNumCommoditySearchResults = function() return #offers end
    env.C_AuctionHouse.GetCommoditySearchResultInfo = function(_, i) return offers[i] end
    local planCost, filled, ceiling, tiers = d.Plan(3, 200)
    Check("plan uses only the cheapest needed units across tiers", planCost == 96824 and filled == 200 and ceiling == 488 and tiers == 2)
    Check("short supply is explicit", select(2, d.Plan(3, 900)) == 683)
    Check("fractional quantity rejected", not d.Plan(3, 2.5))
    prompt = "200"
    m.Cart.Plan(3)
    Check("accepted plan adds the selected target", added == 362)
    local confirm = ns.Confirm
    ns.Confirm = function(_, accept) offers[2].unitPrice = 489; accept() end
    m.Cart.Plan(3)
    Check("plan refuses a higher price on review", added == 362)
    ns.Confirm, prompt = confirm, ""
    env.C_AuctionHouse, ns.Professions = auctionHouse, nil
    card.id, card.price = 4, nil
    m.PriceCard.Paint(card)
    Check("no stale graph or quote", not card.spark.shown and card.current.text == "Waiting...")
end
CardTest()
Check("save named targets without overwriting", r.Save("Raid", { [1] = 20 }) and not r.Save("raid", { [1] = 50 }))
r.Menu({}, {}, Idle, function() return false end)
counts[1] = 7
menus["Restock missing items"]()
Check("restock only shortages", r.Entries()[1].qty == 13)
r.Bought(1, 5, 7, 13)
Check("in transit counts until stock arrives", r.Entries()[1].qty == 8)
counts[1] = 12
Check("arrived stock is not counted twice", r.Entries()[1].qty == 8)
menus["Repeat exact cart"]()
Check("saved cart can also repeat exact quantities", r.Entries()[1].qty == 20)
r.Bought(1, 4, 12, 20)
Check("partial repeat leaves the saved target unchanged", r.Entries()[1].qty == 16 and saved.marketRestock[1].targets[1] == 20)
local transit = 0
ns.RaidTools = { Settings = { Get = function() return false end }, RaidList = { Entries = Idle, On = m.On },
    Ready = { Plan = function() return { lines = { { id = 2, buy = 10 - transit }, { id = 3, buy = 5, warning = "review" } } } end,
        Bought = function(_, n) transit = transit + n end } }
r.Raid(Idle)
Check("raid mode excludes flagged ingredients", #r.Entries() == 1 and r.Entries()[1].item == 2)
r.Bought(2, 3, 0, 10)
Check("raid purchase gets credited without raid window", transit == 3)
transit = 6
r.Bought(2, 3, 0, 7)
Check("already credited raid purchases are not duplicated", transit == 6)
local auction = { itemID = 1, auctionID = 30, quantity = 8, commodity = true, price = 900 }
p.TrackID(30, { auction })
event(nil, "AUCTION_CANCELED", 29)
Check("unconfirmed cancellation stays out of repost list", p.Count() == 0)
event(nil, "AUCTION_CANCELED", 30)
event(nil, "AUCTION_CANCELED", 30)
Check("confirmed cancellation appears once", p.Count() == 1)
local picked, qty, manual
m.Bags = { Get = function() return { itemID = 1, key = 1, count = 3 } end }
m.Sell = { Pick = function(k) picked = k end, SetQuantity = function(_, n) qty = n end,
    SetPrice = function(_, n) manual = n end }
p.Menu({}, Idle)
menus["Review current price"]()
Check("review uses fresh price and is limited by inventory", picked == 1 and manual == 0 and qty == 3)
p.Posted(2, 8)
p.Posted(1, 3)
Check("other posts ignored and partial post retained", p.Count() == 1 and saved.marketReposts[1].quantity == 5)
now = now + 8 * 86400
Check("old reminders expire", p.Count() == 0)
print(checks .. " market decision checks passed")
