-- Run with Lua 5.1 from the repository root: the Shopping List's make-or-buy planning. What was
-- bought counts at every level of an item's tree, a craft taken off takes its purchases along,
-- a recipe with a cooldown is never planned, and only your own profession's recipes are
-- recorded. The module's real planning file is loaded and run, with the files it reads.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local Load = dofile("Tools/regression/load_files.lua")

-- Items: ore smelts to bars, two ore a bar; a sword takes bars. Arcanite is a transmute.
local ORE, BAR, SWORD, THORIUM, CRYSTAL, ARCANITE, FLUX = 1, 2, 3, 4, 5, 6, 7
local account, prices, vendor, own = {}, {}, {}, true
local bags = {}
local builtIn = {}
local profSettings = {}
local recipes, cooldownBase, cooldownLeft, dayCooldown = {}, {}, {}, {}
local ALCHEMY, MINING, TAILORING = 171, 186, 197
local openProf, myLines = ALCHEMY, { ALCHEMY, MINING }
local playerName = "Grim"
local playerGUID = "Player-Grim"
local function CharacterData(store, create)
    account[store] = account[store] or {}
    local mine = account[store][playerGUID]
    if mine or not create then return mine end
    mine = {}
    account[store][playerGUID] = mine
    return mine, true, false
end
local function CopyTable(t)
    local copy = {}
    for k, v in pairs(t) do copy[k] = type(v) == "table" and CopyTable(v) or v end
    return copy
end
local env = {
    UnitName = function() return playerName end,
    UnitGUID = function() return playerGUID end,
    GetRealmName = function() return "Realm" end,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    CopyTable = CopyTable,
    C_Item = { GetItemNameByID = function(id) return "item" .. id end, RequestLoadItemDataByID = function() end },
    GetSpellBaseCooldown = function(id) return cooldownBase[id] or 0, 0 end,
    GetProfessions = function() local t = {} for i = 1, #myLines do t[i] = i end return unpack(t) end,
    GetProfessionInfo = function(i) return "prof", nil, 1, 300, 0, 0, myLines[i] end,
    C_TradeSkillUI = {
        GetAllRecipeIDs = function() local ids = {} for id in pairs(recipes) do ids[#ids + 1] = id end return ids end,
        GetRecipeInfo = function(id) return { learned = true } end,
        GetRecipeSchematic = function(id) return { outputItemID = recipes[id].output, quantityMin = 1 } end,
        GetRecipeCooldown = function(id) return cooldownLeft[id] or 0, dayCooldown[id] or false end,
        GetBaseProfessionInfo = function() return { professionID = openProf } end,
    },
    NaowhForever = { L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower,
        RealmName = function() return "Realm" end,
        Professions = { CharacterData = CharacterData,
            Settings = { Get = function(key) return profSettings[key] end },
            Recipes = { ItemCount = function(item) return bags[item] or 0 end } },
        AccountSettings = function() return account end,
        AuctionPrice = function(item) return prices[item] end,
        Print = function() end,
        ProfWindowAPI = {
            Owned = function() return {} end,
            IsVendorItem = function(item) return vendor[item] or false end,
            VendorPrice = function(item)
                local seen = account.profVendorPrices
                return seen and seen[item] or builtIn[item]
            end,
            Own = function() return own end,
            Reagents = function(id)
                local out = {}
                for item, per in pairs(recipes[id].need) do out[#out + 1] = { itemID = item, need = per } end
                return out
            end,
        },
    },
}
env._G = env
Load({ "NaowhForever_Professions/Constants.lua", "NaowhForever_Professions/Text.lua",
    "NaowhForever_Professions/Data/CooldownRecipes.lua", "NaowhForever_Professions/ShoppingPlan.lua" },
    setmetatable(env, { __index = _G }))
local SL = env.NaowhForever.Professions.Shopping

local function Reset()
    for k in pairs(account) do account[k] = nil end
    for k in pairs(prices) do prices[k] = nil end
    prices[ORE], prices[BAR], prices[SWORD] = 10, 100, 5000
    own = true
end
local function Learned(makes)
    local m = SL.Makes()
    for k in pairs(m) do m[k] = nil end
    for item, v in pairs(makes) do m[item] = v end
end
local SMELT = { recipe = 100, made = 1, need = { [ORE] = 2 } }
local function Craft(id, need, count) SL.List()[id] = { name = "c" .. id, count = count or 1, need = need } end
-- itemID -> qty to buy, and itemID -> qty made first.
local function Plan()
    local materials, made, _, vendorMaterials = SL.Materials()
    local buy, vendorBuy = {}, {}
    for _, m in ipairs(materials) do buy[m.item] = m.qty end
    for _, m in ipairs(vendorMaterials) do vendorBuy[m.item] = m.qty end
    return buy, made, vendorBuy
end
local function Only(t, item, qty)
    for k, v in pairs(t) do if k ~= item or v ~= qty then return false end end
    return t[item] == qty
end
local function Empty(t) return next(t) == nil end

Craft(9, { [ORE] = 1 })
playerName, playerGUID = "Alt", "Player-Alt"
check("another character starts with an empty Shopping List", Empty(SL.List()))
Craft(8, { [BAR] = 1 })
check("the second character has an independent Shopping List", SL.List()[8] and not SL.List()[9])
playerName, playerGUID = "Grim", "Player-Grim"
check("switching back restores the first character's Shopping List", SL.List()[9] and not SL.List()[8])
SL.Clear()

-- Making is cheaper: the ore is bought, the bars made first.
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
local buy, made = Plan()
check("cheaper to make: 40 ore bought", Only(buy, ORE, 40))
check("cheaper to make: 20 bars made first", Only(made, BAR, 20))

-- The ore is bought, then Buy is clicked on the bars: the ore still counts.
SL.Drop(ORE, 40)
SL.Keep()[BAR] = true
buy, made = Plan()
check("ore bought, bars then kept to buy: nothing left to buy", Empty(buy))
check("ore bought, bars then kept to buy: the bars are still made from it", Only(made, BAR, 20))

-- A new scan makes the bars cheaper to buy: the ore bought still counts.
SL.Keep()[BAR] = nil
prices[BAR] = 15
buy, made = Plan()
check("bars now cheaper to buy: nothing left to buy", Empty(buy))
check("bars now cheaper to buy: still made from the ore bought", Only(made, BAR, 20))

-- Part of the ore: what it makes is made, the rest of the bars bought.
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
prices[BAR] = 15
SL.Drop(ORE, 10)
buy, made = Plan()
check("10 ore bought, bars cheaper to buy: 15 bars bought", Only(buy, BAR, 15))
check("10 ore bought, bars cheaper to buy: 5 bars made from it", Only(made, BAR, 5))

-- Bars bought while kept, then Make clicked: the bars count, no ore is bought.
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
SL.Drop(BAR, 20)
buy, made = Plan()
check("bars bought, then made instead: nothing to buy", Empty(buy) and Empty(made))

-- A recipe whose parts are all from a vendor is never made out of nothing.
Reset(); Learned({ [BAR] = { recipe = 101, made = 1, need = { [FLUX] = 1 } } }); Craft(10, { [BAR] = 3 })
vendor[FLUX] = true; prices[BAR] = 1
buy = Plan()
check("vendor parts only: the bars are bought", Only(buy, BAR, 3))
vendor[FLUX] = nil

-- Vendor Items on Shopping List off (the default): vendor reagents stay off the list, as before.
Reset(); Learned({}); vendor[FLUX] = true
account.profVendorPrices = { [FLUX] = 40 }
recipes[10] = { need = { [FLUX] = 1 } }
check("off: a recipe with only vendor materials has nothing to add", not SL.HasNeeds(10))
recipes[10] = { need = { [FLUX] = 1, [ORE] = 2 } }
check("off: only the reagents vendors do not sell are added",
    SL.Add({ recipeID = 10, name = "c10" }, 1, nil, true) and SL.List()[10].need[FLUX] == nil)
local auctionBuy, _, vendorBuy = Plan()
check("off: nothing goes to Buy from Vendor", Only(auctionBuy, ORE, 2) and Empty(vendorBuy))
SL.Bought(ORE, 2)
check("off: buying the last auction material clears the list", Empty(SL.List()))
SL.AddItem(FLUX, 2)
auctionBuy, _, vendorBuy = Plan()
check("off: a manually added vendor item stays with the auction house",
    Only(auctionBuy, FLUX, 2) and Empty(vendorBuy))
check("off: a craft added with another character's saved materials leaves out vendor ones too",
    SL.Add({ recipeID = 30, name = "c30", need = { [FLUX] = 1, [BAR] = 3 } }, 1, nil, true)
    and SL.List()[30].need[BAR] == 3 and SL.List()[30].need[FLUX] == nil)
check("off: saved materials with something left to buy count as needs", SL.HasNeeds(30, { [BAR] = 3 }))
check("off: saved vendor-only materials leave nothing to add", not SL.HasNeeds(30, { [FLUX] = 1 }))
recipes[31] = { need = { [ORE] = 4 } }
check("off: a recipe this character can read uses its live materials over the saved ones",
    SL.Add({ recipeID = 31, name = "c31", need = { [ORE] = 1 } }, 1, nil, true) and SL.List()[31].need[ORE] == 4)
SL.Clear()
profSettings.shoppingVendor = true

-- Vendor materials stay out of the AH run unless a known AH price is strictly cheaper.
Reset(); Learned({}); vendor[FLUX] = true; prices[FLUX] = 100
account.profVendorPrices = { [FLUX] = 40 }
Craft(10, { [FLUX] = 3 })
auctionBuy, _, vendorBuy = Plan()
check("vendor cheaper: material is routed to the vendor", Empty(auctionBuy) and Only(vendorBuy, FLUX, 3))
prices[FLUX] = 30
auctionBuy, _, vendorBuy = Plan()
check("AH cheaper: material is routed to the auction house", Only(auctionBuy, FLUX, 3) and Empty(vendorBuy))
prices[FLUX] = 40
auctionBuy, _, vendorBuy = Plan()
check("equal prices: material stays with the vendor", Empty(auctionBuy) and Only(vendorBuy, FLUX, 3))
account.profVendorPrices = nil
auctionBuy, _, vendorBuy = Plan()
check("unknown vendor price: material stays with the vendor", Empty(auctionBuy) and Only(vendorBuy, FLUX, 3))
builtIn[FLUX] = 50
auctionBuy, _, vendorBuy = Plan()
check("a built-in vendor price routes like a seen one", Only(auctionBuy, FLUX, 3) and Empty(vendorBuy))
builtIn[FLUX] = nil
recipes[10] = { need = { [FLUX] = 1 } }
check("a recipe with only vendor materials can be added", SL.HasNeeds(10))
SL.Clear(); SL.AddItem(FLUX, 2)
auctionBuy, _, vendorBuy = Plan()
check("a manually added vendor item uses the same routing", Empty(auctionBuy) and Only(vendorBuy, FLUX, 2))

Reset(); Learned({}); vendor[FLUX] = true; prices[ORE] = 10
account.profVendorPrices = { [FLUX] = 5 }
Craft(20, { [ORE] = 2, [FLUX] = 1 })
SL.Bought(ORE, 2)
auctionBuy, _, vendorBuy = Plan()
check("buying the last AH material keeps vendor work on the list",
    SL.List()[20] ~= nil and Empty(auctionBuy) and Only(vendorBuy, FLUX, 1))
SL.Bought(FLUX, 1)
check("buying the final vendor material clears the completed list", Empty(SL.List()) and Empty(SL.Have()))
vendor[FLUX] = nil
profSettings.shoppingVendor = nil

-- A craft taken off takes its purchases along (the reviewer's case).
Reset(); Learned({}); Craft(10, { [ORE] = 20 }); Craft(11, { [THORIUM] = 5 })
SL.Drop(ORE, 20)
SL.List()[10] = nil
SL.Trim()
check("craft taken off: its ore is no longer counted", SL.Have()[ORE] == nil)
Craft(12, { [ORE] = 20 })
buy = Plan()
check("a later craft needing ore buys it", buy[ORE] == 20)

-- What the crafts left can use is kept.
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [ORE] = 20 }); Craft(11, { [BAR] = 5 })
SL.Drop(ORE, 30)
SL.List()[10] = nil
SL.Trim()
check("the craft left keeps the ore it can use, through its bars", SL.Have()[ORE] == 10)
SL.List()[11] = nil
SL.Trim()
check("an empty list keeps nothing", Empty(SL.Have()))

-- A recipe with a cooldown is never planned, however much cheaper.
Reset()
prices[THORIUM], prices[CRYSTAL], prices[ARCANITE] = 1, 1, 10000
Learned({ [ARCANITE] = { recipe = 17187, made = 1, need = { [THORIUM] = 1, [CRYSTAL] = 1 }, cooldown = true } })
Craft(10, { [ARCANITE] = 10 })
buy, made = Plan()
check("cooldown recipe: the arcanite is bought", Only(buy, ARCANITE, 10) and Empty(made))
SL.Drop(THORIUM, 10); SL.Drop(CRYSTAL, 10)
buy, made = Plan()
check("cooldown recipe: not even from parts bought", Only(buy, ARCANITE, 10) and Empty(made))

-- Whole crafts against what is needed (the reviewer's Bronze Bars): 50s a bar bought, 80s of
-- parts for a craft of 2. 3 bars: 2 crafts are 160s, buying is 150s. 4 bars: 160s against 200s.
Reset()
prices[BAR], prices[ORE] = 5000, 2000
Learned({ [BAR] = { recipe = 2659, made = 2, need = { [ORE] = 4 } } })
Craft(10, { [BAR] = 3 })
buy, made = Plan()
check("3 bars: buying them is cheaper than 2 whole crafts", Only(buy, BAR, 3) and Empty(made))
SL.List()[10] = nil; Craft(10, { [BAR] = 4 })
local materials, made4, plan = SL.Materials()
check("4 bars: 2 crafts made", Only(made4, BAR, 4) and materials[1].item == ORE and materials[1].qty == 8)
check("and it saves 40s, not per bar", plan.saves[BAR] == 4000 and plan.planned[BAR])

-- Make Your Own Reagents: what you know the recipe for is made, even when buying costs less.
profSettings.shoppingList, profSettings.makeReagents = true, true
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
prices[BAR] = 15
buy, made = Plan()
check("own reagents: the bars are made though buying them costs less", Only(buy, ORE, 40) and Only(made, BAR, 20))
local _, _, ownPlan = SL.Materials()
check("own reagents: the row's saving is the extra cost, below zero", ownPlan.saves[BAR] == -100)
SL.Keep()[BAR] = true
buy, made = Plan()
check("own reagents: Buy on the row still buys the bars", Only(buy, BAR, 20) and Empty(made))
_, _, ownPlan = SL.Materials()
check("own reagents: and Make is offered back", select(2, SL.Cheapest(BAR, ownPlan, 0, true)))
Reset()
prices[BAR], prices[ORE] = 5000, 2000
Learned({ [BAR] = { recipe = 2659, made = 2, need = { [ORE] = 4 } } })
Craft(10, { [BAR] = 3 })
buy, made = Plan()
check("own reagents: 3 bars are 2 whole crafts", Only(buy, ORE, 8) and Only(made, BAR, 4))
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 5 })
prices[ORE] = nil
buy, made = Plan()
check("own reagents: parts with no price are not planned", Only(buy, BAR, 5) and Empty(made))

-- Own reagents stop at twice the buy price (Futz0r): 90 Heavy Leather at 2s21c are bought, not made from
-- 5,400 Ruined Leather Scraps through Light and Medium, about 15g. Within it, the estimate says what making costs more.
local SCRAP, LIGHT, MEDIUM, HEAVY = 21, 22, 23, 24
Reset()
prices[SCRAP], prices[LIGHT], prices[MEDIUM], prices[HEAVY] = 28, 100, 400, 221
Learned({ [LIGHT] = { recipe = 300, made = 1, need = { [SCRAP] = 3 } },
    [MEDIUM] = { recipe = 301, made = 1, need = { [LIGHT] = 4 } },
    [HEAVY] = { recipe = 302, made = 1, need = { [MEDIUM] = 5 } } })
Craft(10, { [HEAVY] = 90 })
buy, made = Plan()
check("own reagents: a chain over twice the buy price is bought", Only(buy, HEAVY, 90) and Empty(made))
local leather = SL.Materials()
check("and the estimate has no extra cost", not SL.Estimate(leather, "unpriced"):find("more than buying", 1, true))
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
prices[BAR] = 15
local bars = SL.Materials()
check("own reagents within the cap: the estimate names the extra 1s",
    SL.Estimate(bars, "unpriced"):find(", ~1s more than buying", 1, true) ~= nil)
profSettings.makeReagents = false
check("made only where cheaper: no extra cost named",
    not SL.Estimate(SL.Materials(), "unpriced"):find("more than buying", 1, true))
profSettings.makeReagents = true

-- A walk cut short by the depth cap is not kept for the rest of the plan: Rugged Leather is five crafts
-- from Ruined Leather Scraps, so its walk buys Light Leather, and a later Thick Leather in the same plan
-- still makes its leather from scraps.
local THICK, RUGGED = 25, 26
Reset()
prices[SCRAP], prices[LIGHT], prices[MEDIUM], prices[HEAVY], prices[THICK], prices[RUGGED] = 1, 100, 1000, 10000, 100000, 10000000
Learned({ [LIGHT] = { recipe = 300, made = 1, need = { [SCRAP] = 3 } },
    [MEDIUM] = { recipe = 301, made = 1, need = { [LIGHT] = 4 } },
    [HEAVY] = { recipe = 302, made = 1, need = { [MEDIUM] = 5 } },
    [THICK] = { recipe = 303, made = 1, need = { [HEAVY] = 6 } },
    [RUGGED] = { recipe = 304, made = 1, need = { [THICK] = 6 } } })
for _, makeOwn in ipairs({ false, true }) do
    profSettings.makeReagents = makeOwn
    local walk = { cost = {}, make = {}, craft = {}, busy = {}, owned = {} }
    check("capped walk: Rugged Leather is made from bought Light Leather", SL.Cheapest(RUGGED, walk, 0) == 6 * 6 * 5 * 4 * 100)
    local thick, make = SL.Cheapest(THICK, walk, 0)
    check("capped walk: Thick Leather after it is still made from scraps", make and thick == 6 * 5 * 4 * 3)
    local light, lightMade = SL.Cheapest(LIGHT, walk, 0)
    check("capped walk: and Light Leather is made from scraps", lightMade and light == 3)
end
profSettings.makeReagents = true
Craft(10, { [RUGGED] = 1 })
local _, _, ruggedPlan = SL.Materials()
check("capped walk: a listed Rugged Leather still has its saving",
    ruggedPlan.planned[RUGGED] and ruggedPlan.saves[RUGGED] == 10000000 - 6 * 6 * 5 * 4 * 100)

-- Two items made from each other: one is made, its part bought, never round in a loop.
local LESSER, GREATER = 8, 9
local function Essences()
    Learned({ [GREATER] = { recipe = 200, made = 1, need = { [LESSER] = 3 } },
        [LESSER] = { recipe = 201, made = 3, need = { [GREATER] = 1 } } })
    prices[LESSER], prices[GREATER] = 10, 40
end
Reset(); Essences(); Craft(10, { [GREATER] = 1 })
buy, made = Plan()
check("own reagents: the greater is made from lesser bought", Only(buy, LESSER, 3) and Only(made, GREATER, 1))
Reset(); Essences(); Craft(10, { [LESSER] = 3 })
buy, made = Plan()
check("own reagents: the lesser are made from a greater bought", Only(buy, GREATER, 1) and Only(made, LESSER, 3))

profSettings.shoppingList = nil
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
prices[BAR] = 15
buy, made = Plan()
check("own reagents need the Shopping List on", Only(buy, BAR, 20) and Empty(made))
profSettings.makeReagents = nil

-- Learn: only your own profession, and what has a cooldown.
Reset(); Learned({})
for k in pairs(recipes) do recipes[k] = nil end
recipes[100] = { output = BAR, need = { [ORE] = 2 } }
recipes[17187] = { output = ARCANITE, need = { [THORIUM] = 1, [CRYSTAL] = 1 } }
recipes[99001] = { output = CRYSTAL, need = { [ORE] = 1 } }
recipes[99002] = { output = FLUX, need = { [ORE] = 3 } }
recipes[99003] = { output = SWORD, need = { [BAR] = 3 } }
own = false
SL.Learn()
check("another player's profession is not recorded", Empty(SL.Makes()))
own = true
cooldownLeft[99001] = 3600
dayCooldown[99002] = true
SL.Learn()
local makes = SL.Makes()
check("your own profession is recorded", makes[BAR] and makes[BAR].need[ORE] == 2 and not makes[BAR].cooldown)
check("Transmute: Arcanite is a cooldown recipe, though its spell reads 0", makes[ARCANITE].cooldown)
check("a cooldown running now marks the recipe", makes[CRYSTAL].cooldown)
check("a day cooldown marks the recipe", makes[FLUX].cooldown)
check("one without is not marked", not makes[SWORD].cooldown)
cooldownLeft[99001] = nil
SL.Learn()
check("a cooldown seen once is remembered when it is ready again", SL.Makes()[CRYSTAL].cooldown)

-- Recipes of a profession are forgotten once no longer known, or the profession is dropped.
recipes[99003] = nil
SL.Learn()
check("a recipe no longer known is forgotten", SL.Makes()[SWORD] == nil and SL.Makes()[BAR] ~= nil)
local tailoring = { recipe = 18560, made = 1, need = { [ORE] = 1 }, prof = TAILORING }
SL.Makes()[ARCANITE + 100] = tailoring
SL.Learn()
check("a profession you no longer have is forgotten", SL.Makes()[ARCANITE + 100] == nil)
SL.Makes()[ARCANITE + 100] = tailoring
SL.Makes()[ARCANITE + 101] = { recipe = 1, made = 1, need = { [ORE] = 1 } }
openProf = 999
SL.Learn()
check("not when the open profession's id is not among yours (ids that do not match)",
    SL.Makes()[ARCANITE + 100] ~= nil)
check("a recipe recorded before professions were kept stays", SL.Makes()[ARCANITE + 101] ~= nil)
openProf = ALCHEMY

-- Other items: always bought as they are, merged with a craft's need, kept when bought.
Reset(); Learned({ [BAR] = SMELT })
SL.AddItem(BAR, 5)
local buy2, made2 = Plan()
check("an item with a recipe is bought, not made", Only(buy2, BAR, 5) and Empty(made2))
SL.AddItem(BAR, 3)
buy2 = Plan()
check("adding it again adds to the amount", Only(buy2, BAR, 8))
SL.StepItem(BAR, -1)
buy2 = Plan()
check("one fewer takes one off", Only(buy2, BAR, 7))
SL.Drop(BAR, 7)
buy2 = Plan()
check("bought items are not asked for again", Empty(buy2))
SL.Trim()
check("and the purchase is kept", SL.Have()[BAR] == 7)
SL.RemoveItem(BAR)
check("removing an item drops its purchase", SL.Manual()[BAR] == nil and SL.Have()[BAR] == nil)
Reset(); Learned({ [BAR] = SMELT }); Craft(10, { [BAR] = 20 })
prices[BAR] = 15
SL.AddItem(ORE, 4)
buy2 = Plan()
check("another item joins a craft's materials", buy2[ORE] == 4 and buy2[BAR] == 20)
SL.Clear()
check("Clear empties the items too", next(SL.Manual()) == nil and next(SL.List()) == nil)
SL.AddItem(ORE, 100000)
check("an amount is capped", SL.Manual()[ORE] == env.NaowhForever.Professions.C.MAX_ITEMS)
local queueClears = 0
env.NaowhForever.Professions.Settings = { Get = function(key) return key == "craftQueue" end }
env.NaowhForever.Professions.CraftQueue = { Clear = function() queueClears = queueClears + 1 end }
SL.Clear()
check("Clear also empties the enabled Crafting Queue", queueClears == 1)

local queueRemoved
env.NaowhForever.Professions.CraftQueue.RemoveCraft = function(id) queueRemoved = id end
SL.List()[20] = { name = "c20", count = 3, need = { [ORE] = 1 }, queueCount = 2, fromQueue = false }
SL.Step(20, 1)
check("+ on a mixed row raises your own count and keeps the queue part",
    SL.List()[20].count == 4 and SL.List()[20].queueCount == 2)
SL.Step(20, -1)
SL.Step(20, -1)
check("- on a mixed row can take your own count to zero", SL.List()[20].count == 2 and SL.List()[20].fromQueue)
SL.Step(20, -1)
check("- never cuts into the queue part", SL.List()[20].count == 2 and SL.List()[20].queueCount == 2)
SL.Step(20, 1)
check("+ on a queue-only row adds your own craft", SL.List()[20].count == 3 and not SL.List()[20].fromQueue)
SL.Remove(20)
check("X takes the whole row off and hands its queue part to the queue",
    SL.List()[20] == nil and queueRemoved == 20)
queueRemoved = nil
SL.List()[21] = { name = "c21", count = 1, need = { [ORE] = 1 } }
SL.Step(21, -1)
SL.Remove(21)
check("rows without a queue part keep their old floor and never touch the queue",
    SL.List()[21] == nil and queueRemoved == nil)

-- Another character's list, read and bought for from this one. Its store is the same account table,
-- keyed by that character's GUID; a list saved before GUIDs is copied under its GUID on first use.
Reset(); Learned({})
local changes = 0
SL.OnChange(function() changes = changes + 1 end)
Craft(30, { [ORE] = 4 })
account.profShopping["Player-Bank"] = { [31] = { name = "c31", count = 2, need = { [BAR] = 3 } } }
account.profShopItems = { ["Player-Bank"] = { [SWORD] = 1 } }
local function Of(guid, name)
    local wanted = {}
    for _, m in ipairs((SL.MaterialsOf(guid, name))) do wanted[m.item] = m.qty end
    return wanted
end
check("an alt with a list has one", SL.HasList("Player-Bank", "Bank"))
check("an alt without one has none", not SL.HasList("Player-None", "None"))
local alt = Of("Player-Bank", "Bank")
check("an alt's list plans from its own crafts and items", alt[BAR] == 6 and alt[SWORD] == 1 and not alt[ORE])
check("and this character's list is still its own afterwards", Only(Plan(), ORE, 4))
changes = 0
SL.BoughtFor("Player-Bank", "Bank", BAR, 4)
check("buying for an alt counts on the alt's list", account.profShopHave["Player-Bank"][BAR] == 4
    and Of("Player-Bank", "Bank")[BAR] == 2)
check("and not on this character's", not (SL.Have()[BAR]) and Only(Plan(), ORE, 4))
check("this character's list is not told of the alt's", changes == 0)
SL.BoughtFor("Player-Bank", "Bank", BAR, 2)
SL.BoughtFor("Player-Bank", "Bank", SWORD, 1)
check("an alt's list bought in full is cleared", not SL.HasList("Player-Bank", "Bank")
    and next(account.profShopping["Player-Bank"]) == nil)
check("while this character's stays", SL.List()[30] ~= nil)

account.profShopping["Old-Realm"] = { [32] = { name = "c32", count = 1, need = { [ORE] = 5 } } }
check("a list saved before GUIDs is found by name and realm", SL.HasList("Player-Old", "Old")
    and Of("Player-Old", "Old")[ORE] == 5)
local copied = account.profShopping["Player-Old"]
check("it is copied under the alt's GUID and the saved one is kept", copied and copied[32].count == 1
    and copied ~= account.profShopping["Old-Realm"] and account.profShopping["Old-Realm"][32].count == 1)
check("without a name, an alt never takes a list saved by name", not SL.HasList("Player-Shared", nil)
    and next(Of("Player-Shared", nil)) == nil)
SL.BoughtFor("Player-Old", "Old", ORE, 2)
account.profShopping["Old-Realm"][32].count = 9
check("once copied, the GUID's list is the one read and bought for", account.profShopping["Player-Old"] == copied
    and Of("Player-Old", "Old")[ORE] == 3)
playerName, playerGUID = "Old", "Player-Old"
check("logging in on the alt shows its list with what was bought for it", SL.List()[32].count == 1
    and SL.Have()[ORE] == 2 and Only(Plan(), ORE, 3))
playerName, playerGUID = "Grim", "Player-Grim"

account.profShopping["Two-Realm"] = { [33] = { name = "c33", count = 1, need = { [BAR] = 7 } } }
account.profShopping["Player-Two"] = { [34] = { name = "c34", count = 1, need = { [ORE] = 2 } } }
local two = Of("Player-Two", "Two")
check("with a list under both its GUID and its name, only the GUID's is read", two[ORE] == 2 and not two[BAR])
account.profShopping["Player-Two"] = {}
check("even when the GUID's is empty", not SL.HasList("Player-Two", "Two") and next(Of("Player-Two", "Two")) == nil)
account.profShopping["Player-Two"] = { [34] = { name = "c34", count = 1, need = { [ORE] = 2 } } }
SL.BoughtFor("Player-Two", "Two", ORE, 50)
check("buying more than an alt needs clears its list and keeps no extra to count against the next",
    not SL.HasList("Player-Two", "Two") and next(Of("Player-Two", "Two")) == nil
    and account.profShopHave["Player-Two"][ORE] == nil)

account.profShopping["Player-Bad"] = { [35] = { name = "c35", count = 1 } }
check("an alt's list that cannot be planned says so", not pcall(SL.MaterialsOf, "Player-Bad", "Bad"))
check("and this character's list is still read and written as its own", SL.List()[30] ~= nil and SL.List()[35] == nil
    and Only(Plan(), ORE, 4))

-- Add to List leaves out what is already in your bags (Discord, 2026-12-07): Deviate Scale Belt, 10 Perfect
-- Deviate Scale and 10 Deviate Scale a craft, with 4 and 7 in bags.
local PERFECT, SCALE, BELT, CLOAK = 61, 62, 6466, 6467
local BELT_EACH, CLOAK_EACH = 10, 5
recipes[BELT] = { need = { [PERFECT] = BELT_EACH, [SCALE] = BELT_EACH } }
recipes[CLOAK] = { need = { [SCALE] = CLOAK_EACH } }
local said
SL.Clear(); Reset(); Learned({})
bags[PERFECT], bags[SCALE] = 4, 7
env.NaowhForever.Print = function(msg) said = msg end
check("belt: the craft goes on the list", SL.Add({ recipeID = BELT, name = "Belt" }, 1))
env.NaowhForever.Print = function() end
buy = Plan()
check("belt, 4 and 7 in bags: 6 and 3 to buy", buy[PERFECT] == 6 and buy[SCALE] == 3)
check("belt: the chat line names only what goes on the list",
    said:find("6x item61", 1, true) and said:find("3x item62", 1, true) and not said:find("10x", 1, true))
check("belt: the bags are claimed", SL.Uncounted(PERFECT) == 0 and SL.Uncounted(SCALE) == 0)
SL.Add({ recipeID = BELT, name = "Belt" }, 1, nil, true)
buy = Plan()
check("belt added again: the second craft needs all of its own", buy[PERFECT] == 16 and buy[SCALE] == 13)
SL.Step(BELT, -1)
buy = Plan()
check("stepped back to one craft: 6 and 3 again", buy[PERFECT] == 6 and buy[SCALE] == 3)
SL.Add({ recipeID = CLOAK, name = "Cloak" }, 1, nil, true)
buy = Plan()
check("another recipe sharing a reagent: the scales the belt claimed are not counted twice",
    buy[SCALE] == 3 + CLOAK_EACH and SL.List()[CLOAK].got == nil)
SL.Remove(CLOAK)
SL.Bought(SCALE, 1)
bags[SCALE] = bags[SCALE] + 1
buy = Plan()
check("one bought through the list: the list goes down by one, not two", buy[SCALE] == 2 and buy[PERFECT] == 6
    and SL.Uncounted(SCALE) == 0)
SL.Remove(BELT)
check("removed: nothing to buy and nothing left over", Empty(Plan()) and Empty(SL.Have()) and Empty(SL.List()))

SL.Clear(); Reset()
bags[PERFECT], bags[SCALE] = BELT_EACH, BELT_EACH
said = nil
env.NaowhForever.Print = function(msg) said = msg end
check("all in bags: the craft goes on the list with nothing to buy and no chat line",
    SL.Add({ recipeID = BELT, name = "Belt" }, 1) and SL.List()[BELT].count == 1 and Empty(Plan()) and said == nil)
env.NaowhForever.Print = function() end
SL.Step(BELT, 1)
check("all in bags, stepped up: the next craft needs all of its own", Plan()[PERFECT] == BELT_EACH
    and Plan()[SCALE] == BELT_EACH)
SL.Clear(); Reset()
bags[PERFECT], bags[SCALE] = 0, 15
SL.Add({ recipeID = BELT, name = "Belt" }, 2, nil, true)
SL.Step(BELT, -1)
buy = Plan()
check("stepped down below what the bags cover: no negative need, the spare scales freed",
    buy[PERFECT] == BELT_EACH and buy[SCALE] == nil and SL.List()[BELT].got[SCALE] == BELT_EACH
    and SL.Uncounted(SCALE) == 15 - BELT_EACH)
SL.Clear(); Reset()
bags[SCALE] = 7
SL.Add({ recipeID = CLOAK, name = "Cloak" }, 1, { [SCALE] = 2 }, true, true)
check("a claim passed in, as the Crafting Queue does, is kept as it is", Only(Plan(), SCALE, CLOAK_EACH - 2))
SL.Clear(); Reset()
for k in pairs(bags) do bags[k] = nil end

check("bulk deal adds a full tier", SL.AddToQuantity(ORE, 162) == 162 and Plan()[ORE] == 162)
check("same quote does not duplicate the tier", SL.AddToQuantity(ORE, 162) == 0 and Plan()[ORE] == 162)
SL.Bought(ORE, 12)
check("bulk deal respects prior purchases", SL.AddToQuantity(ORE, 162) == 12 and Plan()[ORE] == 162)
SL.Clear()
print(("test-shopping-list-plan: %d checks passed"):format(checks))
