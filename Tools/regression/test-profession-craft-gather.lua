-- Crafting Queue gathering plan: where each missing material is, counted once across the queue.
local inventory = {}
local bank = {}
local bankSlots = {}
local used = {}
local account = {}
local settings = { enabled = true, shoppingList = true, craftQueue = true, craftGather = true, shoppingVendor = false }
local qol = { enabled = true, altCounts = true }
local atBank, inCombat = false, false
local auctionCheaper = {}
local unnamed = {}
local bankEvents = { events = {} }
local settingChanged
local bankShown = false
local bankReads = 0

local function Wipe(t) for key in pairs(t) do t[key] = nil end return t end
local function Noop() end

local makes = {
    [1000] = { recipe = 100, made = 1, need = { [2000] = 1, [3000] = 2, [4000] = 1 } },
    [1001] = { recipe = 101, made = 1, need = { [3000] = 3 } },
    [2000] = { recipe = 200, made = 1, need = { [5000] = 2 } },
}
local reagents = {
    [100] = { { itemID = 2000, need = 1 }, { itemID = 3000, need = 2 }, { itemID = 4000, need = 1 } },
    [101] = { { itemID = 3000, need = 3 } },
    [200] = { { itemID = 5000, need = 2 } },
}
local outputs = { [100] = 1000, [101] = 1001, [200] = 2000 }

local ns = {
    L = function(text) return text end,
    Print = Noop,
    AccountSettings = function() return account end,
    CraftBagRoom = function(_, _, _, limit) return limit end,
    OnApply = Noop,
    QoLSettings = { Get = function(key) return qol[key] end },
    AltName = function() return "Me" end,
}
function ns.AltItems(name)
    local c = account.alts and account.alts[name]
    if c then return c.bags, c.bank, c.mail end
end
function ns.AltRealm()
    account.alts = account.alts or {}
    return account.alts
end
ns.Professions = {
    CharacterData = function(store)
        account[store] = account[store] or {}
        return account[store]
    end,
    Settings = { Get = function(key) return settings[key] end, OnChange = function(fn) settingChanged = fn end },
    C = { MAX_CRAFTS = 999, QUEUE_DELAY = 0 },
    State = {},
    Recipes = {
        Profession = function() return { id = 1 } end,
        Reagents = function(id) return reagents[id] or {} end,
        OutputItem = function(id) return outputs[id], 1 end,
        ItemCount = function(id) return inventory[id] or 0 end,
        BankCount = function(id) bankReads = bankReads + 1 return bank[id] or 0 end,
        ItemName = function(id) return not unnamed[id] and "Item " .. id or nil end,
        Owned = function() return {} end,
    },
    Shopping = {
        Makes = function() return makes end,
        Cheapest = function(item) return 1, item == 2000 end,
        List = function() return {} end,
        Have = function() return {} end,
        Trim = Noop,
        Redraw = Noop,
        Add = Noop,
        BuyFromVendor = function(id) return not auctionCheaper[id] end,
    },
    Vendors = {
        IsVendorItem = function(id) return id == 4000 end,
        Price = function() return 25 end,
    },
}

local env = setmetatable({
    NaowhForever = ns,
    C_Timer = { After = function(_, fn) fn() end },
    C_Spell = { GetSpellName = function(id) return "Recipe " .. id end, GetSpellTexture = function(id) return id end },
    C_TradeSkillUI = { GetRecipeInfo = function(id) return { recipeID = id, name = "Recipe " .. id, icon = id } end },
    C_PlayerInteractionManager = {
        IsInteractingWithNpcOfType = function(kind) return kind == "CharacterBanker" and atBank end,
    },
    C_Container = {
        GetContainerNumSlots = function(bag) return bankSlots[bag] and #bankSlots[bag] or 0 end,
        GetContainerItemInfo = function(bag, slot) return bankSlots[bag] and bankSlots[bag][slot] or nil end,
        UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot end,
    },
    Enum = {
        PlayerInteractionType = { Banker = "Banker", CharacterBanker = "CharacterBanker" },
        BagIndex = { CharacterBankTab_1 = 6, CharacterBankTab_9 = 14, AccountBankTab_1 = 15, AccountBankTab_9 = 23 },
    },
    ProfessionsFrame = { IsShown = function() return true end },
    BankFrame = { IsShown = function() return bankShown end },
    CreateFrame = function()
        function bankEvents.RegisterEvent(self, event) self.events[event] = true end
        function bankEvents.UnregisterAllEvents(self) Wipe(self.events) end
        function bankEvents.SetScript(self, _, fn) self.onEvent = fn end
        return bankEvents
    end,
    UnitGUID = function() return "Player-Me" end,
    InCombatLockdown = function() return inCombat end,
    hooksecurefunc = Noop,
    wipe = Wipe,
}, { __index = _G })
env._G = env
local Load = dofile("Tools/regression/load_files.lua")
Load({ "NaowhForever_Professions/CraftQueue.lua", "NaowhForever_Professions/Gather.lua" }, env)
local queue, gather = ns.Professions.CraftQueue, assert(ns.Professions.Gather)

local function Steps()
    local steps, alts = gather.Plan()
    local out = {}
    for _, step in ipairs(steps) do
        out[#out + 1] = step.kind .. ":" .. step.itemID .. "x" .. step.count .. (step.who and ("@" .. step.who) or "")
    end
    return table.concat(out, " "), alts, steps
end

inventory[5000], inventory[3000] = 1, 4
bank[5000] = 1
account.alts = {
    Me = { mail = { [5000] = 1 }, bags = { [5000] = 50 }, bank = { [5000] = 50 } },
    Alt = { class = "MAGE", bags = { [5000] = 1 }, mail = { [5000] = 5 } },
}
queue.Add({ recipeID = 100 }, 2)
queue.Add({ recipeID = 101 }, 1)
assert(queue.List().prerequisites[200] and queue.List().prerequisites[200].count == 2,
    "the queue did not plan the intermediate craft this test relies on")

local plan, alts, steps = Steps()
assert(alts, "alt data was not used with Alt Item Counts on")
assert(not plan:find(":2000x"), "an intermediate the queue crafts was listed as a material to gather: " .. plan)
assert(plan:find("bags:3000x4", 1, true) and plan:find("auction:3000x3", 1, true),
    "a material two queued crafts use was not counted once across both: " .. plan)
assert(plan:find("bags:5000x1", 1, true) and plan:find("bank:5000x1", 1, true),
    "the intermediate's own material was not taken from the bags, then the bank: " .. plan)
assert(plan:find("alt:5000x2@Alt", 1, true) and not plan:find("@Me", 1, true),
    "the rest did not come from the alt with the most before your own mailbox: " .. plan)
for _, step in ipairs(steps) do
    if step.who == "Alt" then
        assert(step.bags == 1 and step.bank == 0 and step.mail == 1, "an alt's step did not say where its items are")
    end
end
assert(plan:find("vendor:4000x2", 1, true), "a vendor material was not sent to a vendor: " .. plan)
local first, last = plan:match("^(%a+):"), plan:match("(%a+):%d+x%d+$")
assert(first == "bags" and last == "auction", "the steps were not ordered bags, bank, alts, vendor, auction: " .. plan)

account.alts.Alt.mail[5000] = 0
account.alts.Alt.bags[5000] = 0
plan = Steps()
assert(plan:find("alt:5000x1@Me", 1, true) and plan:find("auction:5000x1", 1, true),
    "your own mailbox did not cover what no alt had, with the rest on the auction house: " .. plan)

qol.altCounts = false
plan, alts = Steps()
assert(not alts and not plan:find("alt:", 1, true) and plan:find("auction:5000x2", 1, true),
    "alt data was read with Alt Item Counts off: " .. plan)
qol.altCounts = true

settings.shoppingVendor = true
auctionCheaper[4000] = true
plan = Steps()
assert(plan:find("auction:4000x2", 1, true), "a vendor material the Shopping List buys on the auction house was sent to a vendor")
auctionCheaper[4000] = nil

bank[2000] = 2
plan = Steps()
assert(plan:find("bank:2000x2", 1, true) and not plan:find(":5000x", 1, true),
    "an intermediate in the bank was still crafted from gathered materials: " .. plan)
bank[2000] = 1
plan = Steps()
assert(plan:find("bank:2000x1", 1, true) and plan:find("bags:5000x1", 1, true) and plan:find("bank:5000x1", 1, true)
    and not plan:find("alt:5000", 1, true), "one intermediate in the bank did not save one craft's materials: " .. plan)
bank[2000] = nil
account.alts.Alt.bags[2000] = 2
plan = Steps()
assert(plan:find("alt:2000x2@Alt", 1, true) and not plan:find(":5000x", 1, true),
    "an intermediate on an alt was still crafted from gathered materials: " .. plan)
account.alts.Alt.bags[2000] = nil

unnamed[3000] = true
gather.Plan()
assert(gather.Waiting(3000) and not gather.Waiting(4000), "a step without its item name was not waiting for it")
unnamed[3000] = nil
gather.Plan()
assert(not gather.Waiting(3000), "a step kept waiting after its item name loaded")

inventory[3000], inventory[4000], inventory[5000] = 9, 2, 4
local bagSteps
plan, alts, bagSteps = Steps()
assert(alts)
for _, step in ipairs(bagSteps) do
    assert(step.kind == "bags", "materials already in the bags still asked for a step: " .. plan)
end

bankSlots[6] = { { itemID = 5000, stackCount = 2 }, { itemID = 9999, stackCount = 5 } }
bankSlots[7] = { { itemID = 5000, stackCount = 3, isLocked = true }, { itemID = 5000, stackCount = 4 },
    { itemID = 5000, stackCount = 6 } }
assert(bankEvents.events.BANKFRAME_OPENED and bankEvents.events.BANKFRAME_CLOSED,
    "Gathering Plan did not watch the bank open and close")
gather.Take(5000, 5)
assert(#used == 0, "Take moved items while the bank was closed")
atBank, inCombat = true, true
bankEvents.onEvent(bankEvents, "BANKFRAME_OPENED")
gather.Take(5000, 5)
assert(#used == 0, "Take moved items in combat")
inCombat = false
gather.Take(5000, 5)
assert(table.concat(used, ",") == "6:1,7:2", "Take did not move whole unlocked stacks until the count was covered,"
    .. " at a banker that is not the plain Banker type: " .. table.concat(used, ","))
bankSlots[15] = { { itemID = 6000, stackCount = 1 } }
Wipe(used)
gather.Take(6000, 1)
assert(table.concat(used, ",") == "15:1", "Take did not reach the warband bank")
bankEvents.onEvent(bankEvents, "BANKFRAME_CLOSED")
Wipe(used)
gather.Take(5000, 5)
assert(#used == 0, "Take moved items after the bank closed")
settings.craftGather = false
settingChanged("craftGather")
assert(not next(bankEvents.events), "turning Gathering Plan off left the bank events registered")
bankShown = true
settings.craftGather = true
settingChanged("craftGather")
Wipe(used)
gather.Take(5000, 5)
assert(#used > 0, "turning Gathering Plan on with the bank already open did not show Take")
bankEvents.onEvent(bankEvents, "BANKFRAME_CLOSED")
bankShown = false

queue.Clear()
assert(#gather.Plan() == 0, "an empty queue still had gathering steps")

local function Inject(bucket, recipeID, output, need, count)
    queue.List()[bucket][recipeID] = { recipeID = recipeID, name = "Recipe " .. recipeID, output = output,
        made = 1, need = need, count = count }
end

Wipe(inventory)
Wipe(bank)
Wipe(account.alts)
Inject("crafts", 900, 9000, { [8002] = 2 }, 1)
Inject("prerequisites", 902, 8002, { [8001] = 1 }, 2)
Inject("prerequisites", 901, 8001, { [8000] = 1 }, 2)
plan = Steps()
assert(plan == "auction:8000x2", "a three-level chain did not gather its raw material: " .. plan)
bank[8002] = 1
plan = Steps()
assert(plan:find("bank:8002x1", 1, true) and plan:find("auction:8000x1", 1, true) and not plan:find(":8001x", 1, true),
    "a top intermediate in the bank did not save the crafts below it: " .. plan)
bank[8001] = 1
plan = Steps()
assert(plan:find("bank:8002x1", 1, true) and plan:find("bank:8001x1", 1, true) and not plan:find(":8000x", 1, true),
    "a middle intermediate in the bank did not save the raw material under it: " .. plan)
queue.Clear()

Wipe(bank)
bank[7000] = 1
Inject("prerequisites", 700, 7000, { [7001] = 1 }, 999)
Inject("prerequisites", 701, 7001, { [7000] = 1 }, 999)
bankReads = 0
gather.Plan()
assert(bankReads < 20, "a cyclic prerequisite pair was worked out again without a limit: " .. bankReads .. " bank reads")
queue.Clear()

print("Crafting queue gathering plan regression test: PASS")
