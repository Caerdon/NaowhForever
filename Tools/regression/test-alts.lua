-- Loads Alts.lua and the inventory store it reads against stubbed bags and tooltips and checks the Alt Item Counts
-- lines (who holds the item and where, most first, nothing when it is only in the bags you
-- look at), the bag count kept for this character, and what a tooltip refresh and a bag scan
-- cost: an item tooltip in the bags is redrawn several times a second while hovered. Also the mail scan's
-- count of letters waiting: unread, or with items or money attached.
-- Run from the repo root: lua Tools/regression/test-alts.lua
local f = assert(io.open(arg[1] or "NaowhForever_QoL/Loot/Alts.lua", "rb"))
local source = f:read("*a"); f:close()
f = assert(io.open("Shared/Game/Inventory.lua", "rb"))
local storeSource = f:read("*a"); f:close()

local checks = 0
local function check(label, ok) assert(ok, label); checks = checks + 1 end
local Measure = dofile("Tools/regression/measure.lua")(check)

local function Noop() end
local frames = {}
local function Frame()
    local w = { scripts = {}, events = {} }
    function w:SetScript(k, fn) self.scripts[k] = fn end
    function w:RegisterEvent(e) self.events[e] = true end
    function w:UnregisterEvent(e) self.events[e] = nil end
    function w:UnregisterAllEvents() for k in pairs(self.events) do self.events[k] = nil end end
    frames[#frames + 1] = w
    return w
end

local values = { enabled = true, altCounts = true }
local S = { Get = function(k) return values[k] end, Set = function(k, v) values[k] = v end }

-- bag -> slot -> the item info the client hands back, made once.
local BAGS = {
    [0] = { { itemID = 10, stackCount = 5 }, { itemID = 30, stackCount = 7 }, false, { itemID = 10 } },
}
BAGS[0][4].stackCount = nil

local account = { alts = { ["Realm-Alliance"] = {
    Alt = { class = "MAGE", bags = { [10] = 2 }, mail = { [10] = 1 } },
    Third = { class = "ROGUE", bags = { [20] = 4 } },
    ["Third Other"] = { class = "ROGUE", full = true },
    You = { class = "PALADIN", bank = { [10] = 3 } },
} } }

-- letter -> money, items attached, read, as GetInboxHeaderInfo hands them back.
local INBOX = { { 0, 0, false }, { 0, 2, true }, { 500, 0, true }, { 0, 0, true }, { 0, 0, true } }
local timers = {}

local post
local ns = { L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower,
    QoLSettings = S, Apply = Noop, QoLConstants = dofile("Tools/regression/qol_constants.lua"),
    AccountSettings = function() return account end,
    Color = function() return "|cff0091edNaowh|r" end,
    Shared = {},
}
ns.RealmName = function() return "Realm" end
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
local COLORS = {}
for class, hex in pairs({ PALADIN = "|cfff58cba", MAGE = "|cff69ccf0", ROGUE = "|cfffff569" }) do
    COLORS[class] = { WrapTextInColorCode = function(_, text) return hex .. text .. "|r" end }
end
local env = setmetatable({
    _G = { NaowhForever = ns },
    CreateFrame = Frame,
    hooksecurefunc = function(t, name, hook)
        local orig = t[name]
        t[name] = function(...) orig(...); hook(...) end
    end,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    GetRealmName = function() return "Realm" end,
    UnitFactionGroup = function() return "Alliance" end,
    UnitName = function() return "You" end,
    UnitGUID = function() return "Player-1" end,
    GetUnitName = function() return "You Surname" end,
    UnitClass = function() return "Paladin", "PALADIN" end,
    UnitLevel = function() return 20 end,
    GetMoney = function() return 1234 end,
    BACKPACK_CONTAINER = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4,
    Enum = { TooltipDataType = { Item = 0 }, BagIndex = { CharacterBankTab_1 = 6, CharacterBankTab_9 = 14 } },
    select = select,
    C_Container = {
        GetContainerNumSlots = function(bag) return BAGS[bag] and #BAGS[bag] or 0 end,
        GetContainerItemInfo = function(bag, slot) return BAGS[bag][slot] or nil end,
        GetContainerItemID = function(bag, slot) return BAGS[bag][slot] and BAGS[bag][slot].itemID or nil end,
    },
    ItemLocation = { CreateEmpty = function()
        return { SetBagAndSlot = function(self, bag, slot) self.bag, self.slot = bag, slot end }
    end },
    C_Item = { GetStackCount = function(at) return BAGS[at.bag][at.slot].stackCount or 1 end },
    C_ClassColor = { GetClassColor = function(class) return COLORS[class] end },
    TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) post = fn end },
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end },
    time = function() return 1000000 end,
    GetInboxNumItems = function() return #INBOX, #INBOX end,
    GetInboxHeaderInfo = function(i)
        local letter = INBOX[i]
        return nil, nil, "Sender", "Subject", letter[1], 0, 10, letter[2], letter[3]
    end,
    GetInboxItem = function(i, a)
        if a <= INBOX[i][2] then return "Item", 70, nil, 1 end
    end,
}, { __index = _G })
local function Load(text, name)
    local chunk = assert(loadstring(text, name))
    setfenv(chunk, env)
    chunk()
end
Load(storeSource, "Inventory")
Load(source, "Alts")

local events, boot
for _, w in ipairs(frames) do
    if w.events.PLAYER_LOGIN then boot = w end
end
boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
local roster
for _, w in ipairs(frames) do
    if w.events.BAG_UPDATE_DELAYED then events = w end
    if w.events.PLAYER_MONEY then roster = w end
end
check("bag scan listens once Alt Item Counts is on", events ~= nil)
local function RunTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end

local realm = account.alts["Realm-Alliance"]
local you = realm["You Surname"]
local store = account.inventory.chars
local held = store["Player-1"].counts
check("you are kept by your whole name, moved from your first name", you and held.bank[10] == 3 and realm.You == nil)
check("and marked as saved by your whole name", you.full == true)
check("the old counts are left where they were", realm.Alt.bags[10] == 2 and you.bank[10] == 3)
check("and your first name's copy in the store is merged into you", store["legacy:Realm-Alliance:You"] == nil
    and store["legacy:Realm-Alliance:Alt"].counts.mail[10] == 1)
check("your bags counted, stacks added up", held.bags[10] == 6 and held.bags[30] == 7)
local kept = held.bags
BAGS[0][2] = false
events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED")
check("an item gone from the bags is gone from the count", held.bags[30] == nil and held.bags[10] == 6)
check("the count is kept in the same table", held.bags == kept)
you.other = true
events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED")
check("a name added as another account's is yours once you log in on it", you.other == nil)

local tip = { n = 0, left = {}, right = {} }
function tip:AddDoubleLine(l, r)
    self.n = self.n + 1
    self.left[self.n], self.right[self.n] = l, r
end
local data = { id = 0 }
local function Lines(id)
    tip.n, data.id = 0, id
    post(tip, data)
    local out = {}
    for i = 1, tip.n do out[i] = tip.left[i] .. " = " .. tostring(tip.right[i]) end
    return table.concat(out, " | ")
end

check("held by you and an alt, most first", Lines(10) == "Total owned = 12"
    .. " |   |cfff58cbaYou Surname|r = 6 bags, 3 bank |   |cff69ccf0Alt|r = 2 bags, 1 mail")
check("held only by an alt", Lines(20) == "Total owned = 4 |   |cfffff569Third|r = 4 bags")
BAGS[0][2] = { itemID = 30, stackCount = 7 }
events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED")
check("only in the bags you look at: no lines", Lines(30) == "")
check("nobody has it: no lines", Lines(40) == "")

local listed, full = {}, {}
for _, alt in ipairs(ns.AltList()) do full[alt.name] = alt.full end
check("the list says which alts were saved by their whole name", full["Third Other"] == true and full.Third == false)

realm["Bank Alt"] = { other = true, full = true }
local added = {}
for _, alt in ipairs(ns.AltList()) do added[alt.name] = alt.other end
check("the list says which names were added from another account", added["Bank Alt"] == true and added.Alt == false)
realm["Bank Alt"] = nil

for _, alt in ipairs(ns.AltList()) do listed[#listed + 1] = alt.name end
table.sort(listed)
check("the Alts list leaves you out by your whole name", table.concat(listed, ",") == "Alt,Third,Third Other")

do
    local other = { alts = { ["Realm-Alliance"] = { You = { class = "MAGE", money = 5 } } } }
    ns.AccountSettings = function() return other end
    local before = #frames
    local was, first = ns.Shared.Inventory, { BankCount = ns.BankCount, AltItems = ns.AltItems }
    Load(storeSource, "Inventory")
    Load(source, "Alts")
    ns.Shared.Inventory, ns.BankCount, ns.AltItems = was, first.BankCount, first.AltItems
    for i = before + 1, #frames do
        if frames[i].events.PLAYER_LOGIN then frames[i].scripts.OnEvent(frames[i], "PLAYER_LOGIN") end
    end
    local saved = other.alts["Realm-Alliance"]
    check("a first name saved by another class is not taken over", saved.You.class == "MAGE"
        and saved["You Surname"].class == "PALADIN" and saved["You Surname"].money == 1234)
    ns.AccountSettings = function() return account end
end

values.lootFeed, values.lootFeedBank = true, true
S.Set("altCounts", false)
check("the Loot Feed's Count Bank Items watches the bank", events.events.BANKFRAME_OPENED == true
    and roster.events.PLAYER_MONEY == nil)
BAGS[6] = { { itemID = 50, stackCount = 4 }, false, { itemID = 50, stackCount = 2 } }
events.scripts.OnEvent(events, "BANKFRAME_OPENED")
check("the bank is saved when it opens", held.bank[50] == 6 and held.bank[10] == nil)
check("and handed to the Loot Feed", ns.BankCount(50) == 6 and ns.BankCount(40) == 0)
BAGS[0][2] = false
events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED")
check("without Alt Item Counts the bags are not scanned", held.bags[30] == 7)
RunTimers()
BAGS[0][2] = { itemID = 30, stackCount = 7 }
BAGS[6][3] = false
events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED")
RunTimers()
check("the bank follows while it is open", ns.BankCount(50) == 4)
events.scripts.OnEvent(events, "BANKFRAME_CLOSED")
S.Set("lootFeedBank", false)
check("with neither on, nothing is listened to", next(events.events) == nil and next(roster.events) == nil)
S.Set("altCounts", true)

S.Set("mailAlts", true)
roster.scripts.OnEvent(roster, "MAIL_INBOX_UPDATE")
timers[#timers]()
check("the mail scan keeps every letter and the ones waiting: unread, or with items or money",
    you.mailCount == 5 and you.mailWaiting == 3 and held.mail[70] == 2)

Measure("an item tooltip refresh", 0.05, function() tip.n, data.id = 0, 10; post(tip, data) end)
Measure("a bag scan", 0.05, function() events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED") end)

print(("PASS alts: %d checks"):format(checks))
