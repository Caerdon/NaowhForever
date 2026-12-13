-- Entries.lua: what the recipe list holds: your recipes by category, then the unlearned ones by what they need.
local ns = _G.NaowhForever

local P = ns.Professions
local R = P.Recipes
local S = P.Settings
local W = P.State
local Filters = P.Filters
local SkillUps = P.SkillUps
local Prices = P.Prices
local Favorites = P.Favorites

local OTHER_ORDER = 999
local TEXT_OTHER = OTHER or ns.L("Other")

local FAVORITES = { name = ns.L("Favorites"), key = "profFavoritesCollapsed", closed = false }
local LEARNED = { name = ns.L("Learned"), key = "profLearnedCollapsed", closed = false }
local UNLEARNED = { name = ns.L("Unlearned"), key = "profUnlearnedCollapsed", closed = false }
local BEST = { name = ns.L("Best for Skill-ups"), key = LEARNED.key, closed = false }
local PROFIT = { name = ns.L("Highest Profit"), key = LEARNED.key, closed = false }
local ROI = { name = ns.L("Highest ROI"), key = LEARNED.key, closed = false }
local FREE_ROI = math.huge
local UNLEARNED_GROUPS = {
    { status = "ready", name = ns.L("Learnable now"), key = "profUnlearnedReadyCollapsed", closed = false, sub = true },
    { status = "later", name = ns.L("Needs more skill"), key = "profUnlearnedLaterCollapsed", closed = true, sub = true },
    { status = "rank", name = ns.L("Needs next rank"), key = "profUnlearnedRankCollapsed", closed = true, sub = true },
    { status = "spec", name = ns.L("Needs a specialization"), key = "profUnlearnedSpecCollapsed", closed = true, sub = true },
}

local EMPTY = {}
local categories, entries, unlearned = {}, {}, EMPTY
local collapsed = {}
local catPool, byID, learned, entryPool = {}, {}, {}, {}
local shown, shownUnlearned, inGroup, status = {}, {}, {}, {}
local favs, pinned = {}, {}
local chanceOf, costOf, profitOf, roiOf, rankOf = {}, {}, {}, {}, {}
local skillNow, rankBy
local recipeCount = 0

local function ByOrder(a, b)
    if a.order ~= b.order then return a.order < b.order end
    return a.name < b.name
end

local function BySkillUp(a, b)
    local ca, cb = costOf[a], costOf[b]
    if ca and cb then
        if ca ~= cb then return ca < cb end
    elseif ca or cb then
        return ca ~= nil
    end
    local pa, pb = chanceOf[a] or -1, chanceOf[b] or -1
    if pa ~= pb then return pa > pb end
    return a.recipeID < b.recipeID
end

local function ByProfit(a, b)
    local pa, pb = profitOf[a], profitOf[b]
    if pa and pb then
        if pa ~= pb then return pa > pb end
    elseif pa or pb then
        return pa ~= false
    end
    local na, nb = a.name or "", b.name or ""
    if na ~= nb then return na < nb end
    return a.recipeID < b.recipeID
end

local function ByROI(a, b)
    local ra, rb = roiOf[a], roiOf[b]
    if ra and rb then
        if ra ~= rb then return ra > rb end
    elseif ra or rb then
        return ra ~= false
    end
    local na, nb = a.name or "", b.name or ""
    if na ~= nb then return na < nb end
    return a.recipeID < b.recipeID
end

local function ByRank(a, b)
    local ra, rb = rankOf[a], rankOf[b]
    if ra and rb then
        if ra ~= rb then return ra > rb end
    elseif ra or rb then
        return ra ~= false
    end
    local na, nb = C_Spell.GetSpellName(a.spell) or "", C_Spell.GetSpellName(b.spell) or ""
    if na ~= nb then return na < nb end
    return a.spell < b.spell
end

local function Category(catID, used)
    local ci = catID > 0 and C_TradeSkillUI.GetCategoryInfo(catID)
    local cat = catPool[used]
    if not cat then
        cat = { recipes = {}, sub = true }
        catPool[used] = cat
    end
    cat.id, cat.name, cat.order = catID, ci and ci.name or TEXT_OTHER, ci and ci.uiOrder or OTHER_ORDER
    wipe(cat.recipes)
    byID[catID] = cat
    categories[#categories + 1] = cat
    return cat
end

local function Collect()
    wipe(categories)
    wipe(byID)
    wipe(learned)
    local used = 0
    local ids = C_TradeSkillUI.GetAllRecipeIDs() or EMPTY
    recipeCount = #ids
    for _, id in ipairs(ids) do
        local info = C_TradeSkillUI.GetRecipeInfo(id)
        if info then
            learned[id] = info.learned and true or false
            info.numAvailable = nil
        end
        if info and info.learned then
            local catID = info.categoryID or 0
            local cat = byID[catID]
            if not cat then
                used = used + 1
                cat = Category(catID, used)
            end
            cat.recipes[#cat.recipes + 1] = info
        end
    end
    table.sort(categories, ByOrder)
    unlearned = not W.linked and ns.RecipeFinder and ns.RecipeFinder.Unlearned(learned) or EMPTY
end

local function GroupClosed(group)
    local v = S.Get(group.key)
    if v == nil then return group.closed end
    return v
end

local function IsCollapsed(cat)
    if W.query ~= "" then return false end
    if cat.key then return GroupClosed(cat) end
    return collapsed[cat.name]
end

local function Toggle(cat)
    if cat.key then
        S.Set(cat.key, not GroupClosed(cat))
    else
        collapsed[cat.name] = not collapsed[cat.name] or nil
    end
end

local function Matches(info)
    if W.query == "" or (info.name and info.name:lower():find(W.query, 1, true)) then return true end
    for _, r in ipairs(R.Reagents(info.recipeID)) do
        local name = R.ItemName(r.itemID)
        if name and name:lower():find(W.query, 1, true) then return true end
    end
    return false
end

local function MatchesUnlearned(r)
    if W.query == "" or (C_Spell.GetSpellName(r.spell) or ""):lower():find(W.query, 1, true) then return true end
    local mats = P.RecipeReagents[r.spell]
    if not mats then return false end
    for i = 1, #mats, 2 do
        local name = R.ItemName(mats[i])
        if name and name:lower():find(W.query, 1, true) then return true end
    end
    return false
end

local function Add(kind, value)
    local n = #entries + 1
    local e = entryPool[n]
    if not e then
        e = {}
        entryPool[n] = e
    end
    e.cat, e.recipe, e.unlearned = nil, nil, nil
    e[kind] = value
    entries[n] = e
end

local function PinFavorites()
    return S.Get("favoritesOnTop") and not W.linked
end

local function AddFavorites()
    FAVORITES.count = #favs
    if #favs == 0 then return end
    Add("cat", FAVORITES)
    local open = not IsCollapsed(FAVORITES)
    local first, found
    for _, info in ipairs(favs) do
        first = first or info.recipeID
        if info.recipeID == W.selectedID then found = true end
        if open then Add("recipe", info) end
    end
    return first, found
end

local function PinLearned()
    for _, cat in ipairs(categories) do
        for _, info in ipairs(cat.recipes) do
            if Favorites.Is(info) and Matches(info) and Filters.Passes(info) then
                favs[#favs + 1] = info
                pinned[info] = true
            end
        end
    end
end

local function AddLearned()
    if PinFavorites() then PinLearned() end
    local first, found = AddFavorites()
    local learnedAt, learnedCount = #entries + 1, 0
    Add("cat", LEARNED)
    local learnedOpen = not IsCollapsed(LEARNED)
    for _, cat in ipairs(categories) do
        wipe(shown)
        for _, info in ipairs(cat.recipes) do
            if not pinned[info] and Matches(info) and Filters.Passes(info) then shown[#shown + 1] = info end
        end
        if #shown > 0 then
            learnedCount = learnedCount + #shown
            if learnedOpen then Add("cat", cat) end
            local open = learnedOpen and not IsCollapsed(cat)
            for _, info in ipairs(shown) do
                first = first or info.recipeID
                if info.recipeID == W.selectedID then found = true end
                if open then Add("recipe", info) end
            end
        end
    end
    LEARNED.count = learnedCount
    if learnedCount == 0 then entries[learnedAt] = nil end
    return first, found
end

local function SortSkillUps()
    return S.Get("skillUpChances") and Filters.Get("sortSkillUps") and not W.linked
end

local function SortProfit()
    return S.Get("craftProfit") and S.Get("craftProfitList") and not W.linked and Filters.Get("sortProfit") and Prices.ProfitShown()
end

local function SortROI()
    return S.Get("craftProfit") and S.Get("craftProfitList") and S.Get("craftROI") and not W.linked
        and Filters.Get("sortROI") and Prices.ProfitShown()
end

local function KeepSkillUp(info)
    local chance = SkillUps.ForRecipe(info, skillNow)
    if chance == 0 then return false end
    chanceOf[info] = chance
    costOf[info] = SkillUps.CostPerPoint(info.recipeID, chance)
    return true
end

local function ProfitValue(id, output, made)
    return Prices.RecipeProfit(id, output, made) or false
end

local function ROIValue(id, output, made)
    local roi = Prices.RecipeROI(id, output, made)
    if not roi and (Prices.RecipeProfit(id, output, made) or 0) > 0 then roi = FREE_ROI end
    return roi or false
end

local function KeepProfit(info)
    profitOf[info] = ProfitValue(info.recipeID, R.OutputItem(info.recipeID))
    return true
end

local function KeepROI(info)
    roiOf[info] = ROIValue(info.recipeID, R.OutputItem(info.recipeID))
    return true
end

local function RankUnlearned(r)
    local read, made = R.OutputItem(r.spell)
    rankOf[r] = rankBy(r.spell, r.item or read, made)
end

local function AddSorted(head, Keep, By)
    local pin = PinFavorites()
    wipe(shown)
    for _, cat in ipairs(categories) do
        for _, info in ipairs(cat.recipes) do
            if Matches(info) and Filters.Passes(info) and Keep(info) then
                if pin and Favorites.Is(info) then
                    favs[#favs + 1] = info
                else
                    shown[#shown + 1] = info
                end
            end
        end
    end
    table.sort(favs, By)
    table.sort(shown, By)
    local first, found = AddFavorites()
    local at = #entries + 1
    Add("cat", head)
    head.count = #shown
    local open = not IsCollapsed(head)
    for _, info in ipairs(shown) do
        first = first or info.recipeID
        if info.recipeID == W.selectedID then found = true end
        if open then Add("recipe", info) end
    end
    if #shown == 0 then entries[at] = nil end
    return first, found
end

local function AddBest()
    wipe(chanceOf)
    wipe(costOf)
    skillNow = SkillUps.Skill()
    return AddSorted(BEST, KeepSkillUp, BySkillUp)
end

local function AddByProfit()
    wipe(profitOf)
    return AddSorted(PROFIT, KeepProfit, ByProfit)
end

local function AddByROI()
    wipe(roiOf)
    return AddSorted(ROI, KeepROI, ByROI)
end

local function AddGroup(group, open)
    local found = false
    wipe(inGroup)
    for _, r in ipairs(shownUnlearned) do
        if status[r] == group.status then inGroup[#inGroup + 1] = r end
    end
    if rankBy then table.sort(inGroup, ByRank) end
    group.count = #inGroup
    if open and #inGroup > 0 then Add("cat", group) end
    local groupOpen = open and not IsCollapsed(group)
    for _, r in ipairs(inGroup) do
        if r == W.selectedUnlearned then found = true end
        if groupOpen then Add("unlearned", r) end
    end
    return found
end

local function AddUnlearned()
    local found = false
    wipe(shownUnlearned)
    for _, r in ipairs(unlearned) do
        if MatchesUnlearned(r) and Filters.Passes(nil, r) then
            shownUnlearned[#shownUnlearned + 1] = r
            status[r] = ns.RecipeFinder.Status(r)
            if rankBy then RankUnlearned(r) end
        end
    end
    if #shownUnlearned == 0 then return false end
    UNLEARNED.count = #shownUnlearned
    Add("cat", UNLEARNED)
    local open = not IsCollapsed(UNLEARNED)
    for _, group in ipairs(UNLEARNED_GROUPS) do
        if AddGroup(group, open) then found = true end
    end
    return found
end

local function Build()
    wipe(entries)
    wipe(favs)
    wipe(pinned)
    wipe(rankOf)
    rankBy = nil
    local first, found
    if SortROI() then
        rankBy = ROIValue
        first, found = AddByROI()
    elseif SortProfit() then
        rankBy = ProfitValue
        first, found = AddByProfit()
    elseif SortSkillUps() then
        first, found = AddBest()
    else
        first, found = AddLearned()
    end
    local foundUnlearned = AddUnlearned()
    if not foundUnlearned then W.selectedUnlearned = nil end
    if not found then W.selectedID = first end
end

local function Count()
    return recipeCount
end

local function Learned()
    return categories
end

local function Unlearned()
    return unlearned
end

P.Entries = {
    list = entries,
    Collect = Collect,
    Build = Build,
    IsCollapsed = IsCollapsed,
    Toggle = Toggle,
    Count = Count,
    Learned = Learned,
    Unlearned = Unlearned,
}
