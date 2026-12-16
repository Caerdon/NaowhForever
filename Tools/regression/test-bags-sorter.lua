-- Loads the Bags module's sorter (NaowhForever_Bags/Rules/Sorter.lua) against fake bags whose pickups move items at
-- once (two part stacks too big to join trade places, as in game), and checks: part stacks merge or fill; a herb bag
-- takes herbs first and never anything it refuses; the rest lands in order with empty slots last; the reagent bag
-- only takes crafting reagents; ignored bags and locked items are left alone, as is an item the game holds locked;
-- ties in an order fall back to type then name; a move the game keeps refusing stops it with the item named; it
-- refuses in combat; Undo puts it back.
-- Run from the repo root: lua Tools/regression/test-bags-sorter.lua
local checks = 0
local function Check(label, ok) assert(ok, label); checks = checks + 1 end

local HERB_FAMILY = 32
local ITEMS = {
    [2447] = { name = "Peacebloom", stack = 20, family = HERB_FAMILY, class = 7, quality = 1 },
    [118] = { name = "Minor Healing Potion", stack = 5, family = 0, class = 0, quality = 1 },
    [2488] = { name = "Gladius", stack = 1, family = 0, class = 2, quality = 2 },
    [4865] = { name = "Ruined Pelt", stack = 10, family = 0, class = 15, quality = 0, reagent = true },
}
local REAGENT_BAG = 3
local bags = { [0] = { size = 4, family = 0 }, [1] = { size = 4, family = 0 }, [2] = { size = 2, family = HERB_FAMILY },
    [REAGENT_BAG] = { size = 2, family = 0 } }
local cursor, combat, charData, account = nil, false, {}, {}
local function Link(id) return "item:" .. id end
local function IdOf(link) return tonumber(link:match("item:(%d+)")) end
local function Put(bag, slot, id, count) bags[bag][slot] = id and { id = id, count = count } or nil end

local function Pickup(bag, slot)
    local here = bags[bag][slot]
    if not cursor then
        if here and not bags[bag].refuse then cursor, bags[bag][slot] = { id = here.id, count = here.count, bag = bag, slot = slot }, nil end
        return
    end
    local held = cursor
    if bags[bag].refuse then
        Put(held.bag, held.slot, held.id, held.count)
        cursor = nil
        return
    end
    if here and here.id == held.id and here.count + held.count <= ITEMS[held.id].stack then
        here.count = here.count + held.count
        cursor = nil
        return
    end
    if held.split then
        cursor = nil
        local source = bags[held.bag][held.slot]
        source.count = source.count + held.count
        return
    end
    bags[bag][slot] = { id = held.id, count = held.count }
    if here then Put(held.bag, held.slot, here.id, here.count) end
    cursor = nil
end

local function Split(bag, slot, amount)
    local here = bags[bag][slot]
    if cursor or not here or amount >= here.count then return end
    here.count = here.count - amount
    cursor = { id = here.id, count = amount, bag = bag, slot = slot, split = true }
end

local ticker, printed, frame
local values = {}
local ns = {
    L = function(s) return s end,
    AccountSettings = function() return account end,
    Print = function(text) printed = text end,
    UI = { ModuleSettings = function(_, defaults)
        return { Get = function(k) if values[k] == nil then return defaults[k] end return values[k] end,
            Raw = function(k) return values[k] end, DB = function() return values end,
            Set = function(k, v) values[k] = v end, OnChange = function() end }
    end },
    FEATURES = { bags = { enabled = true } },
    Shared = { Bags = {}, CharacterData = function() return charData end },
}
local env = setmetatable({
    _G = { NaowhForever = ns },
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    bit = { band = function(a, b) return (a % (2 * b) >= b) and b or 0 end },
    C_Container = {
        GetContainerNumSlots = function(bag) return bags[bag] and bags[bag].size or 0 end,
        GetContainerNumFreeSlots = function(bag) return 0, bags[bag].family end,
        GetContainerItemInfo = function(bag, slot)
            local item = bags[bag][slot]
            return item and { itemID = item.id, hyperlink = Link(item.id), stackCount = item.count,
                quality = ITEMS[item.id].quality, itemName = ITEMS[item.id].name, isLocked = item.stuck == true }
        end,
        PickupContainerItem = Pickup,
        SplitContainerItem = Split,
        SortBags = function() end,
    },
    C_Item = {
        GetItemInfo = function(link)
            local item = ITEMS[tonumber(link) or IdOf(link)]
            return item.name, link, item.quality, 1, 1, "", "", item.stack, "", 0, 1, 0, 0, 0, 0, nil, item.reagent == true
        end,
        GetItemInfoInstant = function(id) return id, "", "", "", 0, ITEMS[id].class, 0 end,
        GetItemFamily = function(id) return ITEMS[id].family end,
        GetDetailedItemLevelInfo = function() return 1 end,
    },
    C_Timer = { NewTicker = function(_, fn)
        ticker = { fn = fn, Cancel = function(self) self.cancelled = true end }
        return ticker
    end },
    CreateFrame = function()
        frame = { SetScript = function(self, _, fn) self.onEvent = fn end, RegisterEvent = function() end,
            UnregisterAllEvents = function() end }
        return frame
    end,
    InCombatLockdown = function() return combat end,
    GetCursorInfo = function() return cursor and "item" or nil end,
    ClearCursor = function() cursor = nil end,
    geterrorhandler = function() return error end,
    Enum = { BagIndex = { ReagentBag = REAGENT_BAG }, ItemClass = { Weapon = 2, Armor = 4 } },
    GetTime = function() return 0 end,
}, { __index = _G })
local function Load(path)
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk()
end
Load("NaowhForever_Bags/Bags.lua")
Load("NaowhForever_Bags/Constants.lua")
Load("NaowhForever_Bags/Rules/Lock.lua")
local Sorter
Load("NaowhForever_Bags/Rules/Sorter.lua")
Sorter = ns.Bags.Sorter

local function Run()
    for _ = 1, 200 do
        if not ticker or ticker.cancelled then return end
        ticker.fn()
        frame.onEvent(frame, "BAG_UPDATE_DELAYED")
    end
end
local function At(bag, slot)
    local item = bags[bag][slot]
    return item and item.id, item and item.count
end

Put(0, 1, 4865, 3); Put(0, 2, 2447, 5); Put(0, 3, 118, 2); Put(0, 4, 2488, 1)
Put(1, 1, 118, 2); Put(1, 2, 2447, 4); Put(1, 3, 4865, 1)
local before = {}
for bag = 0, 2 do for slot = 1, bags[bag].size do before[#before + 1] = At(bag, slot) or false end end

combat = true
Sorter.Run("bags", { 0, 1, 2 })
Check("it refuses in combat", ticker == nil and not Sorter.Running())
combat = false

local done = false
Sorter.Run("bags", { 0, 1, 2 }, function() done = true end)
Run()
Check("it finishes and calls back", done and not Sorter.Running())
local herbs, potions = 0, 0
for bag = 0, 2 do
    for slot = 1, bags[bag].size do
        local id, count = At(bag, slot)
        if id == 2447 then herbs = herbs + 1 end
        if id == 118 then potions = potions + 1; Check("potions merged to one stack of 4", count == 4) end
    end
end
Check("herb and potion stacks merged", herbs == 1 and potions == 1)
Check("the herb bag took the herbs", At(2, 1) == 2447 and At(2, 2) == nil)
Check("and nothing it refuses", not (At(2, 1) and ITEMS[At(2, 1)].family ~= HERB_FAMILY))
Check("the rest is in order by type, empty slots last", At(0, 1) == 118 and At(0, 2) == 2488 and At(0, 3) == 4865
    and At(0, 4) == nil and At(1, 1) == nil)
Check("Undo is kept", Sorter.CanUndo("bags"))

Sorter.Undo("bags")
Run()
Check("Undo puts items back where it can", At(0, 4) == 2488 and At(0, 1) == 4865 and not Sorter.CanUndo("bags"))

Sorter.SetIgnored(1, true)
Put(1, 4, 2488, 1)
Sorter.Run("bags", { 0, 1, 2 })
Run()
Check("an ignored bag is left alone", At(1, 4) == 2488 and Sorter.Ignored(1))

Sorter.SetIgnored(1, false)
for bag = 0, 2 do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
Put(0, 4, 4865, 1); Put(1, 1, 2488, 1); Put(1, 2, 118, 1)
ns.Bags.Lock.Set(4865, true)
Sorter.Run("bags", { 0, 1, 2 })
Run()
Check("a locked item is never moved, and the rest sort around it", At(0, 4) == 4865 and At(0, 1) == 118
    and At(0, 2) == 2488 and At(1, 1) == nil)

ns.Bags.Lock.Set(4865, false)
for bag = 0, REAGENT_BAG do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
Put(0, 1, 4865, 6); Put(1, 1, 4865, 8)
Sorter.Run("bags", { 0, 1 })
Run()
Check("two part stacks too big to join fill one up instead of trading places", not Sorter.Running()
    and At(0, 1) == 4865 and select(2, At(0, 1)) == 10 and At(0, 2) == 4865 and select(2, At(0, 2)) == 4)

for bag = 0, REAGENT_BAG do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
for slot = 1, 4 do Put(0, slot, slot == 1 and 4865 or 118, 1); Put(1, slot, 2488, 1) end
Sorter.Run("bags", { 0, 1, REAGENT_BAG })
Run()
local reagentOnly = true
for slot = 1, bags[REAGENT_BAG].size do
    local id = At(REAGENT_BAG, slot)
    if id and not ITEMS[id].reagent then reagentOnly = false end
end
Check("the reagent bag only takes crafting reagents", reagentOnly and At(REAGENT_BAG, 1) == 4865 and cursor == nil
    and not Sorter.Running())

for bag = 0, REAGENT_BAG do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
Put(0, 1, 2488, 1); Put(0, 2, 118, 1); Put(0, 4, 118, 1)
bags[0][1].stuck = true
Sorter.Run("bags", { 0, 1 })
Run()
Check("an item the game holds locked is left alone, and the rest still sort", not Sorter.Running()
    and At(0, 1) == 2488 and At(0, 2) == 118 and bags[0][2].count == 2 and At(0, 4) == nil)

for bag = 0, REAGENT_BAG do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
bags[0].refuse = true
Put(1, 1, 2488, 1)
Sorter.Run("bags", { 0, 1 })
Run()
bags[0].refuse = nil
Check("a move the game keeps refusing stops the sort and names the item", not Sorter.Running() and At(1, 1) == 2488
    and printed and printed:find("item:2488", 1, true) ~= nil)

for bag = 0, REAGENT_BAG do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
Put(0, 1, 118, 5); Put(0, 3, 2447, 20); Put(1, 2, 4865, 10); Put(1, 3, 118, 5); Put(1, 4, 2488, 1)
values.sortOrder = "quality"
Sorter.Run("bags", { 0, 1 })
Run()
values.sortOrder = nil
Check("quality ties fall back to type, so stacks of one item sit together", At(0, 1) == 2488 and At(0, 2) == 118
    and At(0, 3) == 118 and At(0, 4) == 2447 and At(1, 1) == 4865 and At(1, 2) == nil)

for bag = 0, REAGENT_BAG do for slot = 1, bags[bag].size do Put(bag, slot, nil) end end
Put(0, 1, 118, 3); Put(0, 2, 118, 5)
Sorter.Run("bags", { 0, 1 })
Run()
Check("stacks of one item go biggest first", select(2, At(0, 1)) == 5 and select(2, At(0, 2)) == 3)

print(("PASS bags sorter: %d checks"):format(checks))
