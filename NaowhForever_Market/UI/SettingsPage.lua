-- SettingsPage.lua: The Market's settings page, declared as cards.
local ns = _G.NaowhForever

local Market = ns.Market
local S = Market.Settings
local Settings = ns.Shared.Settings

local ORDER_AUCTIONEER, ORDER_TABS, ORDER_SELLING, ORDER_AUCTIONS, ORDER_BAGS, ORDER_PRICES, ORDER_WATCH, ORDER_UPGRADES =
    5, 7, 10, 15, 20, 30, 40, 45
local ORDER_ORDERS, ORDER_SNIPER, ORDER_LEDGER, ORDER_KEYS = 47, 48, 50, 80
local TEXT_OFF = ns.L("Turn on The Market")
local TEXT_PROFESSIONS_OFF = "Turn on Professions"
local TEXT_NEEDS_TOOLTIP = ns.L("Needs Tooltip Lines")
local TEXT_NEEDS_BAG_WORTH = ns.L("Needs Bag Worth")
local TEXT_NEEDS_BEST = ns.L("Needs Best Way to Sell")
local TEXT_NEEDS_PERCENT = ns.L("Needs Undercut on Percent")
local TEXT_NEEDS_AMOUNT = ns.L("Needs Undercut on Fixed Amount")
local TEXT_NEEDS_ORDERS = ns.L("Needs Crates & Writs")
local TEXT_NEEDS_SNIPER = ns.L("Needs Sniper")
local MARGIN_RANGE = { 0, 100, 1 }
local UNDERCUT_PERCENT_RANGE = { 1, 50, 1 }
local UNDERCUT_AMOUNT_RANGE = { 1, 500, 1 }
local AHEAD_RANGE = { 0, 200, 1 }
local STEP_RANGE = { 0, 100, 5 }
local USUAL_RANGE = { 0, 200, 10 }
local SNIPER_RANGE = { 5, 100, 5 }
local DURATIONS = { Market.C.DURATION_LABELS, Market.C.DURATIONS }
local UNDERCUTS = { { match = "Match the Cheapest", step = "Smallest Step", silver = "One Silver",
    percent = "Percent", amount = "Fixed Amount" }, { "match", "step", "silver", "percent", "amount" } }
local STYLES = { { detailed = "Detailed", compact = "Compact" }, { "detailed", "compact" } }
local STACKS = { { each = "Each Item", stack = "Whole Stack", both = "Both" }, { "each", "stack", "both" } }
local QUANTITY_ALL = 0
local QUANTITIES = { { class = Enum.ItemClass.Tradegoods, key = "sellQuantityTrade" },
    { class = Enum.ItemClass.Consumable, key = "sellQuantityConsumable" },
    { class = Enum.ItemClass.Recipe, key = "sellQuantityRecipe" }, { key = "sellQuantityOther" } }
local TEXT_QUANTITY, TEXT_QUANTITY_JOIN = "%s %s", ", "
local TEXT_ALL, TEXT_OTHER = ns.L("All"), ns.L("Other Items")

local function On()
    return Market.On()
end

local function Why()
    return TEXT_OFF
end

local function PanelsOn()
    return Market.PanelsOn()
end

local function PanelsWhy()
    if not On() then return Why() end
    return ns.GamepadWhy()
end

local function BagWorthOn()
    return PanelsOn() and S.Get("bagWorth")
end

local function BagWorthWhy()
    if not PanelsOn() then return PanelsWhy() end
    return TEXT_NEEDS_BAG_WORTH
end

local function TooltipOn()
    return On() and S.Get("tooltip")
end

local function TooltipWhy()
    if not On() then return Why() end
    return TEXT_NEEDS_TOOLTIP
end

local function BestOn()
    return TooltipOn() and S.Get("tooltipBest")
end

local function BestWhy()
    if not TooltipOn() then return TooltipWhy() end
    return TEXT_NEEDS_BEST
end

local function PercentOn()
    return PanelsOn() and S.Get("undercut") == "percent"
end

local function PercentWhy()
    if not PanelsOn() then return PanelsWhy() end
    return TEXT_NEEDS_PERCENT
end

local function AmountOn()
    return PanelsOn() and S.Get("undercut") == "amount"
end

local function AmountWhy()
    if not PanelsOn() then return PanelsWhy() end
    return TEXT_NEEDS_AMOUNT
end

local function OrdersOn()
    return PanelsOn() and S.Get("cratesWrits")
end

local function OrdersWhy()
    if not PanelsOn() then return PanelsWhy() end
    return TEXT_NEEDS_ORDERS
end

local function SniperOn()
    return Market.Sniper.On()
end

local function SniperWhy()
    if not PanelsOn() then return PanelsWhy() end
    return TEXT_NEEDS_SNIPER
end

local function QuantityNote()
    local parts = {}
    for i, kind in ipairs(QUANTITIES) do
        local quantity = S.Get(kind.key)
        parts[i] = TEXT_QUANTITY:format(kind.class and C_Item.GetItemClassInfo(kind.class) or TEXT_OTHER,
            quantity == QUANTITY_ALL and TEXT_ALL or quantity)
    end
    return table.concat(parts, TEXT_QUANTITY_JOIN)
end

local function ResetQuantities()
    for _, kind in ipairs(QUANTITIES) do S.Set(kind.key, QUANTITY_ALL) end
end

local function ProfessionsOn()
    local P = ns.Professions
    return P ~= nil and P.On() == true
end

local function Deal(key)
    local deals = ns.ProfessionSettings
    return deals ~= nil and deals.Get(key) == true
end

local function DealsOn()
    return ProfessionsOn() and Deal("disenchantDeals")
end

local function DealTooltipsOn()
    return DealsOn() and Deal("disenchantDealsTooltip")
end

local function PriceRows()
    local rows = {}
    local deals = ns.ProfessionSettings
    if not deals then return rows end
    rows[#rows + 1] = { key = "disenchantDeals", label = "Disenchant Deals", toggle = true, store = deals,
        needs = ProfessionsOn, why = TEXT_PROFESSIONS_OFF,
        help = "Finds profitable or low-cost disenchant purchases from your last Scan Prices." }
    rows[#rows + 1] = { key = "disenchantDealsTooltip", label = "Detailed Deal Tooltips", toggle = true,
        store = deals, needs = DealsOn, why = "Needs Disenchant Deals",
        help = "Shows possible materials, expected value, required skill and profit on deal tooltips." }
    rows[#rows + 1] = { key = "disenchantDealsTooltipAllCharacters", label = "Show on All Characters",
        toggle = true, store = deals, needs = DealTooltipsOn, why = "Needs Detailed Deal Tooltips",
        help = "Shows detailed deal tooltips on characters without Enchanting." }
    rows[#rows + 1] = { key = "disenchantDealsTooltipAuctionOnly", label = "Only At Auction House",
        toggle = true, store = deals, needs = DealTooltipsOn, why = "Needs Detailed Deal Tooltips",
        help = "Only shows detailed deal tooltips while the auction house is open." }
    rows[#rows + 1] = { key = "disenchantDealsTooltipWorthOnly", label = "Only When Worth Disenchanting",
        toggle = true, store = deals, needs = DealTooltipsOn, why = "Needs Detailed Deal Tooltips",
        help = "Only shows detailed deal tooltips when disenchanting beats selling; Shift shows them anyway." }
    return rows
end

local function TabRow(page)
    return { key = "hiddenTabs", field = page.key, label = page.label, toggle = true, needs = On, why = Why,
        help = "Shows this tab in The Market, beside and over the auction house.",
        get = function() return not S.Get("hiddenTabs")[page.key] end,
        set = function(v)
            local hidden = {}
            for k in pairs(S.Get("hiddenTabs")) do hidden[k] = true end
            hidden[page.key] = not v or nil
            S.Set("hiddenTabs", hidden)
        end }
end

local function TabRows()
    local rows = {}
    for _, page in ipairs(Market.Window.AUCTION_PAGES) do rows[#rows + 1] = TabRow(page) end
    for _, page in ipairs(Market.Window.PAGES) do rows[#rows + 1] = TabRow(page) end
    return rows
end

local function DurationSummary(store)
    return ns.L(DURATIONS[1][store.Get("duration")] or DURATIONS[1][1])
end

local page = Settings.Page("The Market/Settings", S)

page:Card({
    id = "auctioneer", name = "At the Auctioneer", order = ORDER_AUCTIONEER,
    help = "How The Market shows at the auction house.",
    search = "full window replace blizzard auction house whole takeover open market tools cart profit filter import",
    rows = {
        { key = "marketTools", label = "Market Tools", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "Compare prices, restock saved carts and raid supplies, review reposts and track 90 days of scans. Reload after changing." },
        { key = "fullWindow", label = "Full Window", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "The Market opens as one big window in place of Blizzard's auction house." },
    },
})

page:Card({
    id = "tabs", name = "Tabs", order = ORDER_TABS,
    help = "Which of The Market's tabs show.",
    search = "hide tab buy sell auctions shopping farm price graph reagents ledger writs groups",
    rows = TabRows,
})

page:Card({
    id = "selling", name = "Selling", order = ORDER_SELLING,
    help = "How The Market posts your items at an auctioneer.",
    summary = DurationSummary,
    rows = {
        { key = "postKeys", label = "Post With Keys", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "Space posts the item in front of you, S skips it, Up and Down step its price." },
        { key = "duration", label = "Duration", choice = DURATIONS, needs = PanelsOn, why = PanelsWhy,
          help = "How long your auctions run." },
        { key = "undercut", label = "Undercut", choice = UNDERCUTS, needs = PanelsOn, why = PanelsWhy,
          help = "How far under the cheapest listing The Market prices your items." },
        { key = "undercutPercent", label = "Undercut Percent", slider = UNDERCUT_PERCENT_RANGE, unit = "%",
          needs = PercentOn, why = PercentWhy,
          help = "How many percent under the cheapest listing your price goes." },
        { key = "undercutAmount", label = "Undercut Amount", slider = UNDERCUT_AMOUNT_RANGE, unit = "s",
          scale = Market.C.SILVER, needs = AmountOn, why = AmountWhy,
          help = "How much under the cheapest listing your price goes." },
        { key = "askBadPost", label = "Ask Before a Bad Post", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "Asks before posting for less than a vendor pays, or far under the going price." },
        { key = "startingBid", label = "Starting Bid", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "Adds a Starting Bid box to Sell for items that are not commodities." },
        { label = "Default Quantity", button = ResetQuantities, buttonText = "Reset", note = QuantityNote,
          needs = PanelsOn, why = PanelsWhy, search = "stack amount how many post",
          help = "Puts how many Sell offers to post back to all you have, for every type of item." },
    },
})

page:Card({
    id = "auctions", name = "My Auctions", order = ORDER_AUCTIONS,
    help = "When one of your auctions counts as undercut.",
    search = "undercut cancel ahead cheaper tolerance",
    rows = {
        { key = "aheadAllowed", label = "Items Ahead Allowed", slider = AHEAD_RANGE, needs = PanelsOn, why = PanelsWhy,
          help = "An auction is undercut only when more than this many items are listed for less. Other sellers' "
              .. "stackable goods at your price count too, as the newest sells first." },
        { key = "mailCollect", label = "Collect Mail", toggle = true, needs = PanelsOn, why = PanelsWhy,
          search = "mailbox inbox open all take sold expired bought cancelled",
          help = "A Collect button beside your inbox takes all your mail, or only sold, bought or expired auctions." },
    },
})

page:Card({
    id = "bags", name = "Bags & Tooltips", order = ORDER_BAGS,
    help = "What your items are worth, away from the auction house too.",
    rows = {
        { key = "bagWorth", label = "Bag Worth", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "A card on your bags with what they would fetch at your last scan, and their five most "
              .. "valuable items, numbered on their slots." },
        { key = "bagWorthBank", label = "Include Bank", toggle = true, needs = BagWorthOn, why = BagWorthWhy,
          help = "Bag Worth also counts your bank, as it was when you last had it open." },
        { key = "tooltip", label = "Tooltip Lines", toggle = true, needs = On, why = Why,
          help = "Item tooltips show what your stack fetches, how its price moved over the past week, and "
              .. "what disenchanting it gives." },
        { key = "tooltipStyle", label = "Tooltip Style", choice = STYLES, needs = TooltipOn, why = TooltipWhy,
          help = "Compact keeps only the auction, vendor and disenchant prices, one line each." },
        { key = "tooltipStack", label = "Stack Prices", choice = STACKS, needs = TooltipOn, why = TooltipWhy,
          help = "On a stack in your bags, prices read for each item, the whole stack, or both." },
        { key = "tooltipShift", label = "Shift Swaps Stack Prices", toggle = true, needs = TooltipOn,
          why = TooltipWhy, search = "modifier hold each whole stack",
          help = "While Shift is held, a stack's tooltip swaps each item's price and the whole stack's." },
        { key = "tooltipOther", label = "Blackwater Price", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "neutral other house faction booty bay",
          help = "Item tooltips also show the price at the other auction house you can reach." },
        { key = "tooltipAverage", label = "Average Price", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "mean week 7 day history",
          help = "Item tooltips show the item's average lowest price over the past week." },
        { key = "tooltipCrafts", label = "Craft Costs", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "recipe pattern plan formula materials profit crafting cost",
          help = "Recipes and crafted items show what their materials cost and the profit at your last scan." },
        { key = "chartCost", label = "Craft Cost Line", toggle = true, needs = On, why = Why,
          search = "price graph chart crafting cost materials recipe history",
          help = "Price Graph and the item charts also draw what an item you can craft cost to make each day, "
              .. "from its reagents' prices that day." },
        { key = "tooltipBought", label = "Your Buy Price", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "ledger paid average bought purchase resale flip",
          help = "Item tooltips show what you paid for it on average at the auction house." },
        { key = "tooltipSellRate", label = "Your Sell Rate", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "ledger sell through sold expired cancelled percent",
          help = "Item tooltips show how much of it you put up that sold." },
        { key = "tooltipAuctions", label = "Your Sold and Expired", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "ledger auctions sold expired count",
          help = "Item tooltips show how many of your auctions of it sold and how many expired." },
        { key = "tooltipOrders", label = "Fills Crates and Writs", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "waylaid crate craftsman writ fills materials goods",
          help = "Materials name the Waylaid Crates and Craftsman's Writs they fill." },
        { key = "tooltipMail", label = "Mailbox Total", toggle = true, needs = TooltipOn, why = TooltipWhy,
          search = "mailbox inbox letter total value",
          help = "Hovering a mail in your inbox adds what its attachments would fetch at auction." },
        { key = "tooltipBest", label = "Best Way to Sell", toggle = true, needs = TooltipOn, why = TooltipWhy,
          help = "Says whether the auction house, a vendor or disenchanting pays you the most." },
        { key = "tooltipBestMargin", label = "Auction Margin", slider = MARGIN_RANGE, unit = "s",
          scale = Market.C.SILVER, needs = BestOn, why = BestWhy,
          help = "A vendor stays best unless the auction house pays more than this over it, per item." },
    },
})

page:Card({
    id = "prices", name = "Disenchant Deals", order = ORDER_PRICES,
    help = "Disenchant Deals, the same settings as on Professions.",
    search = "disenchant deals enchanting",
    rows = PriceRows,
})

page:Card({
    id = "watch", name = "Watch List", order = ORDER_WATCH,
    help = "Items you watch on the Buy tab beside the auction house, and when you hear about them.",
    search = "watch list price alert cheap below under",
    rows = {
        { key = "watchAlerts", label = "Watch Alerts", toggle = true, needs = On, why = Why,
          help = "A chat line after each scan for every watched item at or under your price." },
    },
})

page:Card({
    id = "upgrades", name = "Cheap Upgrades", order = ORDER_UPGRADES,
    help = "Gear on the auction house that beats what you wear, on the Buy tab beside it.",
    search = "upgrade gear cheap boe stat weights better armor weapon",
    rows = {
        { key = "cheapUpgrades", label = "Cheap Upgrades", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "An Upgrades list on Buy of the gear in your scans that beats yours, under your price." },
    },
})

page:Card({
    id = "orders", name = "Crates & Writs", order = ORDER_ORDERS,
    help = "What each Waylaid Crate and Craftsman's Writ costs to fill, and a plan to earn an amount, on the Buy tab.",
    search = "waylaid crate craftsman writ orders fill cost favor reputation plan shopping runs accept hand in zones map panel timer buy price",
    rows = {
        { key = "cratesWrits", label = "Crates & Writs", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "An Orders list on Buy: every crate and writ, least gold per Favor or rep first, with what you hold." },
        { key = "ordersHandIn", label = "Accept and Hand In", toggle = true, needs = OrdersOn, why = OrdersWhy,
          help = "Accepts a writ when you open it, and hands writs and sealed crates in when you talk to who takes them. "
              .. "Takes the camp's You're Hired! first, so the crates count toward it." },
        { key = "writPanel", label = "Writs to Hand In", toggle = true, needs = OrdersOn, why = OrdersWhy,
          help = "A small panel while you carry writs: what each still needs, its time left, your reputation, Open Next and Route." },
        { key = "shopperStep", label = "Buy Up To", slider = STEP_RANGE, unit = "%", needs = OrdersOn, why = OrdersWhy,
          help = "How far over the cheapest listing the plan's Buy button still buys." },
        { key = "shopperLimit", label = "Ask Above Usual", slider = USUAL_RANGE, unit = "%", needs = OrdersOn, why = OrdersWhy,
          help = "Asks for a second click when a price is this far over your scans." },
    },
})

page:Card({
    id = "sniper", name = "Sniper", order = ORDER_SNIPER,
    help = "Cheap listings found as they are listed, on the Buy tab beside the auction house.",
    search = "snipe sniper deal bargain cheap new listing flip vendor sell price profit market value median",
    rows = {
        { key = "sniper", label = "Sniper", toggle = true, needs = PanelsOn, why = PanelsWhy,
          help = "A Sniper view on Buy that keeps reading the auction house for cheap listings." },
        { key = "sniperPercent", label = "Up to Market Value", slider = SNIPER_RANGE, unit = "%",
          needs = SniperOn, why = SniperWhy,
          help = "Lists an item at or under this share of its median price." },
        { key = "sniperWatchOnly", label = "Watch List Only", toggle = true, needs = SniperOn, why = SniperWhy,
          help = "Lists only the items on your Watch List." },
        { key = "sniperVendor", label = "Vendor Flips", toggle = true, needs = SniperOn, why = SniperWhy,
          help = "Also lists items selling for less than a vendor pays for them." },
        { key = "sniperSound", label = "Sound on a Find", toggle = true, needs = SniperOn, why = SniperWhy,
          help = "Plays a sound when the Sniper finds a listing." },
    },
})

page:Card({
    id = "ledger", name = "Ledger", order = ORDER_LEDGER,
    help = "What you earn and spend, kept for The Market's Ledger tab.",
    search = "ledger gold sales purchases expenses income profit accounting history",
    rows = {
        { key = "ledger", label = "Record Gold", toggle = true, needs = On, why = Why,
          help = "Records what you sell, buy, earn and spend, and your gold, on every character." },
    },
})

page:Card({
    id = "keys", name = "Key Binding", order = ORDER_KEYS,
    help = "The Market's keys.",
    rows = {
        { label = "Open The Market", binding = "NAOWHFOREVER_MARKET",
          help = "Press this key to open The Market, and again to close it." },
        { label = "Cancel Next Undercut Auction", binding = "NAOWHFOREVER_MARKET_CANCEL",
          help = "On My Auctions, each press cancels your next undercut auction." },
    },
})
