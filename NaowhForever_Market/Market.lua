-- Market.lua: The Market's settings and its module table (ns.Market).
local ns = _G.NaowhForever

local F = ns.FEATURES.market
local REALM_JOIN = "-"
local DURATION_CVAR = "auctionHouseDurationDropdown"
local UPGRADES_MAX = 100000
local DATA_ADDON = "NaowhForever_MarketData"

local S = ns.UI.ModuleSettings("market", { enabled = F.enabled,
    duration = tonumber(C_CVar.GetCVarDefault(DURATION_CVAR)), postKeys = false, askBadPost = true, fullWindow = false, marketTools = F.marketTools,
    bagWorth = false, bagWorthBank = false,
    aheadAllowed = 0,
    tooltip = true, tooltipStyle = "detailed", tooltipStack = "both", tooltipShift = false, tooltipBest = false, tooltipBestMargin = 0,
    tooltipOther = false, tooltipMail = false, tooltipAverage = false, tooltipCrafts = false, chartCost = F.chartCost, tooltipOrders = false,
    tooltipBought = false, tooltipSellRate = false, tooltipAuctions = false, mailCollect = F.mailCollect,
    farmHerbs = true, farmVeins = true, farmSkins = true, farmFish = true, farmLocked = false, farmPlan = false, farmLoopAll = false,
    sortRun = "", sortCrafts = "", sortMine = "", sortBuy = "", undercut = "match", undercutPercent = 5, undercutAmount = 100,
    startingBid = false, hiddenTabs = {}, watchAlerts = true, ledger = F.ledger, ledgerRange = "1m", ledgerView = "summary",
    ledgerCharacter = "", sortLedger = "", sortLedgerItems = "", cheapUpgrades = F.cheapUpgrades, cratesWrits = F.cratesWrits, sortOrders = "", goalCrates = 0, goalWrits = 0, planMode = "cheapest", ordersHandIn = false, writPanel = false, shopperStep = 20, shopperLimit = 50, writPanelPos = false, upgradesMax = UPGRADES_MAX, sortUpgrades = "",
    sniper = F.sniper, sniperPercent = 50, sniperWatchOnly = false, sniperVendor = false, sniperSound = false,
    ledgerKindSales = "", ledgerKindPurchases = "", ledgerKindOther = "", ledgerKindFailed = "",
    sellQuantityTrade = 0, sellQuantityConsumable = 0, sellQuantityRecipe = 0, sellQuantityOther = 0,
    sellNumberTrade = 20, sellNumberConsumable = 20, sellNumberRecipe = 20, sellNumberOther = 20 })
ns.MarketSettings = S

local Market = { Settings = S }
ns.Market = Market
ns.LoadOnFirstUse(ns, "MarketSkinningPacked", DATA_ADDON)
ns.LoadOnFirstUse(Market, "SKIN_CREATURES", DATA_ADDON, {})
ns.LoadOnFirstUse(Market, "SKIN_LOOT", DATA_ADDON, {})

function Market.Tools()
    return S.Get("marketTools")
end

function Market.On()
    return S.Get("enabled")
end

function Market.PanelsOn()
    return S.Get("enabled") and not ns.GamepadStandDown()
end

function Market.AfterCut(price)
    return math.floor(price * (1 - Market.C.AH_CUT))
end

function Market.HouseKey()
    return ns.RealmName() .. REALM_JOIN .. (UnitFactionGroup("player") or "")
end

function Market.HouseData(store, create)
    local account = ns.AccountSettings()
    local all = account[store]
    if not all then
        if not create then return end
        all = {}
        account[store] = all
    end
    local key = ns.AuctionHouseKey and ns.AuctionHouseKey() or Market.HouseKey()
    if not all[key] and create then all[key] = {} end
    return all[key]
end
