-- The last bank update must survive a close before the bag timer fires.
local rec, onEvent, delayed, count, reads = {}, nil, nil, 2, 0
local function noop() end
local env = setmetatable({
    NaowhForever = {
        Bags = { C = { BAGS = { 0 }, REAGENT_BAG = 5, KEYRING = -2, BANK_BAGS = { 6 } } },
        Shared = { Inventory = { Mine = function() return rec end } },
    },
    C_Container = {
        GetContainerNumSlots = function(bag)
            reads = reads + 1
            return bag == 6 and 1 or 0
        end,
        GetContainerItemInfo = function() return { hyperlink = "item:50", stackCount = count } end,
    },
    CreateFrame = function()
        return {
            SetScript = function(_, _, fn) onEvent = fn end,
            RegisterEvent = noop, UnregisterAllEvents = noop,
        }
    end,
    GetMoney = function() return 0 end,
    IsInGuild = function() return false end,
    GetInventoryItemLink = noop,
    time = os.time,
    C_Timer = { After = function(_, fn) delayed = fn end },
}, { __index = _G })
env._G = env
setfenv(assert(loadfile("NaowhForever_Bags/Rules/Saved.lua")), env)()
local saved = env.NaowhForever.Bags.Saved
saved.Apply(true)
onEvent(nil, "BANKFRAME_OPENED")
count = 8
onEvent(nil, "BAG_UPDATE_DELAYED")
onEvent(nil, "BANKFRAME_CLOSED")
delayed()
assert(rec.slots.bank[6][1] == "item:50;8")
onEvent(nil, "BANKFRAME_OPENED")
onEvent(nil, "BAG_UPDATE_DELAYED")
saved.Apply(false)
reads = 0
delayed()
assert(reads == 0)
saved.Apply(true)
count = 0
onEvent(nil, "BAG_UPDATE_DELAYED")
delayed()
assert(rec.slots.bank[6][1] == "item:50;8")
print("Bags bank close passed")
