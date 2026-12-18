-- Professions.lua: the Professions module's settings, its window's shared state and its public calls.
local ns = _G.NaowhForever

local F = ns.FEATURES.professions
local DATA_ADDON = "NaowhForever_ProfessionsData"

local S = ns.UI.ModuleSettings("professions", {
    enabled = F.enabled,
    skillThresholds = F.skillThresholds, skillUpChances = F.skillUpChances, sortSkillUps = false, sortProfit = false, sortROI = false,
    skillUpPlan = F.skillUpPlan, skillUpPlanLater = false, skillUpPlanBest = false,
    skillUpPlanFull = F.skillUpPlanFull, skillUpPlanBuy = false,
    learnedRecipeVendors = F.learnedRecipeVendors,
    learnList = F.learnList, learnTrainer = true, learnVendor = true, learnQuest = true, learnDrop = false,
    learnOtherFaction = false, learnFavor = true,
    recipeFinder = F.recipeFinder, rankAlert = F.rankAlert, bagReagents = F.bagReagents,
    bankReagents = F.bankReagents, vendorMaterials = F.vendorMaterials,
    craftOrders = F.craftOrders, orderTip = 10, altProfessions = F.altProfessions, altRecipeTooltip = false,
    craftTimer = F.craftTimer, craftTimerShowCastBar = F.craftTimerShowCastBar,
    craftTimerFont = "", craftTimerFontSize = 14, craftTimerOutline = "OUTLINE", craftTimerTexture = "",
    craftTimerBgAlpha = 0.9,
    shoppingList = F.shoppingList, shoppingListDock = F.shoppingListDock,
    craftQueue = F.craftQueue, craftGather = F.craftGather,
    shoppingVendor = F.shoppingVendor, shoppingVendorAuto = F.shoppingVendorAuto,
    makeReagents = F.makeReagents, reagentUses = F.reagentUses,
    trainFavorites = F.trainFavorites, favoritesOnTop = F.favoritesOnTop, searchFavoritesAH = F.searchFavoritesAH,
    manualPatternScan = F.manualPatternScan, favoriteVendorMarks = F.favoriteVendorMarks,
    gatherReminder = F.gatherReminder, gatherInInstances = false, gatherIconSize = 40, gatherFish = false,
    gatherFont = "", gatherFontSize = 13, gatherOutline = "OUTLINE",
    nodeIcons = F.nodeIcons, nodeToast = F.nodeToast,
    ahSearch = F.ahSearch, ahShiftClick = F.ahShiftClick, craftProfit = F.craftProfit,
    craftProfitList = F.craftProfitList, recipeAvailability = F.recipeAvailability,
    ownedAuctions = F.ownedAuctions,
    buyMaterials = F.buyMaterials, buyVendor = F.buyVendor,
    craftROI = F.craftROI, roiGreyBelow = 10, roiGreenFrom = 30, craftVendorPrices = false, craftHistory = F.craftHistory,
    disenchant = F.disenchant, disenchantDeals = F.disenchantDeals, disenchantDealsCollapsed = false, disenchantDealsTooltip = false,
    disenchantDealsTooltipAllCharacters = false, disenchantDealsTooltipAuctionOnly = false,
    disenchantDealsTooltipWorthOnly = false,
    tradeEnchants = F.tradeEnchants,
    guildCrafters = F.guildCrafters,
    filterMaterials = false, filterSkillUp = false, filterProfit = false,
    filterNotSelling = false, filterBoE = false, filterBoP = false, filterFavorite = false,
    filterFromTrainer = false, filterFromVendor = false, filterFromDrop = false, filterFromQuest = false, filterNoFavor = false,
})
ns.ProfessionSettings = S
ns.ProfBagChanges = 0

local P = {
    Settings = S,
    State = { offset = 0, query = "", linked = false, orders = false, stale = true, listChanged = false },
}
ns.Professions = P
ns.LoadOnFirstUse(ns, "RecipeData", DATA_ADDON, {})
ns.LoadOnFirstUse(P, "RecipeReagents", DATA_ADDON, {})

local function SplitTooltipCharacters()
    if S.Raw("disenchantDealsTooltipAllCharacters") ~= nil then return end
    local onlyEnchanters = S.Raw("disenchantDealsTooltipEnchanters")
    local all = S.Raw("disenchantDealsTooltip") == true
    if onlyEnchanters ~= nil then all = not onlyEnchanters end
    S.DB().disenchantDealsTooltipEnchanters = nil
    S.Set("disenchantDealsTooltipAllCharacters", all)
end

ns.OnApply(SplitTooltipCharacters)

local temporary = {}

local function LegacyKey()
    local name, realm = UnitName("player"), ns.RealmName()
    if not name or name == _G.UNKNOWNOBJECT or not realm then return end
    return name .. "-" .. realm
end

function P.CharacterData(store, create)
    local mine = ns.Shared.CharacterData(store)
    if mine then return mine, false, false end
    if not UnitGUID("player") then
        if not create then return end
        temporary[store] = temporary[store] or {}
        return temporary[store]
    end
    local all = ns.AccountSettings()[store]
    local legacyKey = LegacyKey()
    local legacy = type(all) == "table" and legacyKey and all[legacyKey]
    if type(legacy) ~= "table" and not create then return end
    mine = ns.Shared.CharacterData(store, true)
    if not mine then return end
    local migrated = type(legacy) == "table"
    if migrated then
        for key, value in pairs(CopyTable(legacy)) do mine[key] = value end
        all[legacyKey] = nil
    end
    return mine, true, migrated
end

function P.On()
    return S.Get("enabled")
end
