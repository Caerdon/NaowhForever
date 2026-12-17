-- Loads the inventory store (Shared/Game/Inventory.lua) against stubbed bags and checks that it costs nothing
-- until something reads it, that the old Alt Item Counts and Bag Worth data read back the same through it, that
-- the old keys are left in place, and that a character's old name-only record merges into it on login.
-- Run from the repo root: lua Tools/regression/test-inventory.lua
local checks = 0
local function Check(label, ok) assert(ok, label); checks = checks + 1 end

local frames, timers = {}, {}
local function Frame()
    local w = { events = {} }
    function w:SetScript(_, fn) self.onEvent = fn end
    function w:RegisterEvent(e) self.events[e] = true end
    function w:UnregisterEvent(e) self.events[e] = nil end
    function w:UnregisterAllEvents() for k in pairs(self.events) do self.events[k] = nil end end
    frames[#frames + 1] = w
    return w
end

local BAGS = { [0] = { { itemID = 10, stackCount = 5 } }, [6] = { { itemID = 50, stackCount = 2, isBound = true } } }

local account = {
    alts = {
        ["Doom-Howl-Alliance"] = {
            Alt = { class = "MAGE", bags = { [10] = 2 }, bank = { [20] = 3 }, mail = { [30] = 1 } },
            You = { class = "DRUID", bags = { [10] = 9 }, bank = { [40] = 4 } },
            Empty = { class = "ROGUE", level = 10 },
        },
    },
    marketBank = { ["Player-9"] = { at = 100, items = { [60] = 4 }, bound = { [61] = 1 } } },
}
local untouched = account.alts["Doom-Howl-Alliance"].Alt.bags

local ns = { Shared = {}, AccountSettings = function() return account end,
    RealmName = function() return "Doom-Howl" end }
local env = setmetatable({
    _G = { NaowhForever = ns },
    CreateFrame = Frame,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    time = function() return 500 end,
    UnitGUID = function() return "Player-1" end,
    GetUnitName = function() return "You" end,
    UnitName = function() return "You" end,
    UnitFactionGroup = function() return "Alliance" end,
    UnitClass = function() return "Druid", "DRUID" end,
    BACKPACK_CONTAINER = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    Enum = { BagIndex = { CharacterBankTab_1 = 6, CharacterBankTab_9 = 14 } },
    C_Container = {
        GetContainerNumSlots = function(bag) return BAGS[bag] and #BAGS[bag] or 0 end,
        GetContainerItemID = function(bag, slot) return BAGS[bag][slot] and BAGS[bag][slot].itemID end,
        GetContainerItemInfo = function(bag, slot) return BAGS[bag][slot] end,
    },
    C_Item = { GetStackCount = function(at) return BAGS[at.bag][at.slot].stackCount end },
    ItemLocation = { CreateEmpty = function()
        return { SetBagAndSlot = function(self, bag, slot) self.bag, self.slot = bag, slot end }
    end },
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end },
}, { __index = _G })
local chunk = assert(loadfile("Shared/Game/Inventory.lua"))
setfenv(chunk, env)
chunk()
local Inventory = ns.Shared.Inventory

Check("loading the store makes no frame and touches no saved data", #frames == 0 and account.inventory == nil)

local chars = Inventory.Chars()
local alt = chars["legacy:Doom-Howl-Alliance:Alt"]
Check("an alt's old counts read back the same", Inventory.Count(alt, "bags", 10) == 2
    and Inventory.Count(alt, "bank", 20) == 3 and Inventory.Count(alt, "mail", 30) == 1)
Check("with its name, realm, faction and class", alt.name == "Alt" and alt.realm == "Doom-Howl"
    and alt.faction == "Alliance" and alt.class == "MAGE")
Check("copied, not shared", alt.counts.bags ~= untouched and untouched[10] == 2)
Check("a character with no counts is left out", chars["legacy:Doom-Howl-Alliance:Empty"] == nil)
Check("the old keys stay where they were", account.alts["Doom-Howl-Alliance"].Alt.bags[10] == 2
    and account.marketBank["Player-9"].items[60] == 4)

local banked = chars["Player-9"]
Check("Bag Worth's old bank reads back the same, bound items marked", banked.at.bank == 100
    and Inventory.Count(banked, "bank", 60) == 4 and Inventory.Count(banked, "bank", 61) == 1
    and banked.bound.bank[61] == 1)

local me = Inventory.Mine()
Check("logging in merges your old name-only record into your own", me == chars["Player-1"]
    and chars["legacy:Doom-Howl-Alliance:You"] == nil and Inventory.Count(me, "bank", 40) == 4)
Check("your own record knows who you are", me.name == "You" and me.realm == "Doom-Howl" and me.class == "DRUID")
Check("an alt is found by name on your realm and faction", Inventory.Find("Alt") == alt and Inventory.SameRealm(alt))

account.inventory.version = nil
account.marketBank["Player-1"] = { at = 1, items = { [70] = 1 }, bound = {} }
Inventory.Root()
Check("a second migration never overwrites a bank already seen", Inventory.Count(me, "bank", 70) == 0
    and Inventory.Count(me, "bank", 40) == 4)

Inventory.Want("test", { bags = true })
local events = frames[1]
Check("asked for the bags, it listens for bag updates and nothing else", #frames == 1
    and events.events.BAG_UPDATE_DELAYED and not events.events.BANKFRAME_OPENED)
Check("and counts them straight away", Inventory.Count(me, "bags", 10) == 5 and me.at.bags == 500)

Inventory.Want("bank", { bank = true })
events.onEvent(events, "BANKFRAME_OPENED")
Check("the bank is read when it opens", Inventory.Count(me, "bank", 50) == 2 and me.bound.bank[50] == 2)
BAGS[6][1].stackCount = 3
events.onEvent(events, "PLAYERBANKSLOTS_CHANGED")
events.onEvent(events, "BAG_UPDATE_DELAYED")
Check("a burst of bank changes waits a frame", #timers == 1 and Inventory.Count(me, "bank", 50) == 2)
timers[1]()
Check("then reads once", Inventory.Count(me, "bank", 50) == 3)
events.onEvent(events, "BANKFRAME_CLOSED")
Check("closing the bank stops listening for its changes but keeps the bags", events.events.BAG_UPDATE_DELAYED
    and not events.events.PLAYERBANKSLOTS_CHANGED)

local heard = {}
Inventory.OnChange(function(place) heard[#heard + 1] = place end)
Inventory.Put("mail", { [80] = 2 })
Check("mail handed in is kept and announced", Inventory.Count(me, "mail", 80) == 2 and heard[1] == "mail")

chars.remote = { name = "Alt", realm = "Other", faction = "Alliance" }
chars.horde = { name = "Alt", realm = "Doom-Howl", faction = "Horde" }
Inventory.Forget("Other-Alliance", "Alt")
Check("only the selected realm is removed", not chars.remote and Inventory.Find("Alt") == alt)
Inventory.Forget("Doom-Howl-Alliance", "Alt")
Check("the other faction stays", chars.horde ~= nil)
Check("forgetting an alt drops its record", chars["legacy:Doom-Howl-Alliance:Alt"] == nil)

events.onEvent(events, "BANKFRAME_OPENED")
BAGS[6][1].stackCount = 8
events.onEvent(events, "PLAYERBANKSLOTS_CHANGED")
events.onEvent(events, "BANKFRAME_CLOSED")
BAGS[6] = nil
timers[#timers]()
Check("closing before the timer preserves the last change", Inventory.Count(me, "bank", 50) == 8)
Inventory.Want("test", nil)
Inventory.Want("bank", nil)
Check("with no reader left, nothing is listened to", next(events.events) == nil)

print(("PASS inventory: %d checks"):format(checks))
