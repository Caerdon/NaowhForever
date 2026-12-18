-- Top Bar data texts: each switch makes its broker data source, listens and joins the bar only while on, and the
-- readings for gold across characters, bag slots, durability and XP per hour. NaowhForever_QoL/TopBar/Readings.lua and
-- Texts.lua run on stubs with the real Constants.lua and Layout.lua. Run from the repo root.
local checks = 0
local function check(label, ok) assert(ok, label); checks = checks + 1 end

local defaults = { enabled = true, textGold = false, textBags = false, textDurability = false, textXP = false,
    layout = { left = {}, right = { "hearth" } } }
local db = {}
local listeners = {}
local S = {}
function S.DB() return db end
function S.Get(k) if db[k] == nil then return defaults[k] end return db[k] end
function S.Default(k) return defaults[k] end
function S.Set(k, v)
    db[k] = v
    for _, fn in ipairs(listeners) do fn(k, v) end
end
function S.OnChange(fn) listeners[#listeners + 1] = fn end

local launcher = { type = "launcher", icon = "bags" }
local objects = { NaowhForeverBags = launcher }
local ldb = {
    NewDataObject = function(_, name, obj)
        if objects[name] then return end
        objects[name] = obj
        return obj
    end,
    GetDataObjectByName = function(_, name) return objects[name] end,
}

local frames = {}
local function NewFrame()
    local f = { events = {} }
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetScript(_, fn) self.onEvent = fn end
    frames[#frames + 1] = f
    return f
end

local tickers = {}
local now = 1000
local money, xp, xpMax, level = 12345678, 100, 1000, 20
local bags = { [0] = { 4, 0, 16 }, { 2, 0, 10 }, { 20, 1, 20 } }
local durability = { [5] = { 30, 100 }, [7] = { 45, 60 } }

local reapply
local ns = {
    L = dofile("Tools/regression/locale_stub.lua").L,
    QoLConstants = { PERCENT = 100, ROUND = 0.5, SECONDS_PER_MINUTE = 60, SECONDS_PER_HOUR = 3600, THOUSAND = 1000,
        MILLION = 1000000, PLAIN_BAG = 0, WHITE_RGB = { r = 1, g = 1, b = 1 } },
    DataTexts = {},
    RealmName = function() return "Realm" end,
    OnApply = function(fn) reapply = fn end,
    TopBar = { Settings = S, LDB = function() return ldb end },
}
function ns.RegisterDataText(text) ns.DataTexts[#ns.DataTexts + 1] = text end
ns.TopBar.On = function() return S.Get("enabled") end
local characters = {}
ns.Characters = { List = function() return characters end }

local env = setmetatable({
    NaowhForever = ns,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    CreateFrame = NewFrame,
    IsLoggedIn = function() return true end,
    C_Timer = { NewTicker = function(every, fn)
        local t = { every = every, fn = fn }
        function t:Cancel() self.cancelled = true end
        tickers[#tickers + 1] = t
        return t
    end },
    C_Container = {
        GetContainerNumFreeSlots = function(bag) local b = bags[bag]; if b then return b[1], b[2] end return 0, 0 end,
        GetContainerNumSlots = function(bag) local b = bags[bag]; return b and b[3] or 0 end,
    },
    C_CurrencyInfo = { GetCoinTextureString = function(c) return "c" .. c end },
    BACKPACK_CONTAINER = 0, NUM_BAG_SLOTS = 4, INVSLOT_FIRST_EQUIPPED = 1, INVSLOT_LAST_EQUIPPED = 19,
    GetInventoryItemDurability = function(slot) local d = durability[slot]; if d then return d[1], d[2] end end,
    GetInventoryItemLink = function(_, slot) return "item" .. slot end,
    GetMoney = function() return money end,
    UnitName = function() return "Me" end,
    UnitGUID = function() return "me" end,
    UnitFactionGroup = function() return "Horde" end,
    UnitXP = function() return xp end,
    UnitXPMax = function() return xpMax end,
    UnitLevel = function() return level end,
    GetMaxPlayerLevel = function() return 60 end,
    GetTime = function() return now end,
    BreakUpLargeNumbers = tostring,
}, { __index = _G })
env._G = env
for _, path in ipairs({ "NaowhForever_QoL/TopBar/Constants.lua", "NaowhForever_QoL/TopBar/Layout.lua",
    "NaowhForever_QoL/TopBar/Readings.lua", "NaowhForever_QoL/TopBar/Texts.lua" }) do
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk()
end

local TB = ns.TopBar
local Texts = TB.Texts
local changed = {}
Texts.onText = function(key) changed[#changed + 1] = key end

local function Tip(name)
    local lines = {}
    local tip = { AddLine = function(_, t) lines[#lines + 1] = t end,
        AddDoubleLine = function(_, l, r) lines[#lines + 1] = l .. "=" .. r end }
    objects[name].OnTooltipShow(tip)
    return table.concat(lines, "|")
end

local function Right() return table.concat(TB.Layout.Saved().right, ",") end

check("four data texts register", #ns.DataTexts == 4)
local function Count(t) local n = 0; for _ in pairs(t) do n = n + 1 end return n end
check("all off: no brokers but the Bags launcher, no frames, no tickers", Count(objects) == 1 and #frames == 0 and #tickers == 0)
check("an off text is not offered", Texts.Off("ldb:NaowhForeverTextGold") and Texts.Text("ldb:NaowhForeverTextGold") == nil)
check("builtin keys are not data texts", not Texts.Off("hearth") and Texts.Text("hearth") == nil)

S.Set("textGold", true)
local gold = objects.NaowhForeverTextGold
check("Gold on: a data source broker", gold and gold.type == "data source" and gold.icon ~= nil)
check("it shows the gold, rounded to whole gold", gold.text == "c12340000")
check("it joins the right side of the bar", Right() == "hearth,ldb:NaowhForeverTextGold")
check("it listens for money", frames[1].events.PLAYER_MONEY)
check("and the bar hears of it", changed[#changed] == "ldb:NaowhForeverTextGold")
check("its text is offered", Texts.Text("ldb:NaowhForeverTextGold") == "c12340000" and not Texts.Off("ldb:NaowhForeverTextGold"))

characters = {
    { guid = "me", name = "Me", realm = "Realm", faction = "Horde", money = 1 },
    { guid = "alt", name = "Alt", realm = "Realm", faction = "Horde", money = 50000 },
    { guid = "far", name = "Far", realm = "Other", faction = "Horde", money = 70000 },
    { guid = "ally", name = "Ally", realm = "Realm", faction = "Alliance", money = 90000 },
}
money = 20000
frames[1].onEvent(frames[1], "PLAYER_MONEY")
check("gold adds up the characters on this realm and faction, yours read live", gold.text == "c70000")
check("its tooltip lists each, richest first, and the total",
    Tip("NaowhForeverTextGold") == "Gold|Alt=c50000|Me=c20000|Total=c70000")

S.Set("textGold", false)
check("Gold off: it stops listening", next(frames[1].events) == nil)
check("and blanks its broker for other displays", gold.text == "")
check("and leaves the bar", Right() == "hearth")
check("and is not offered", Texts.Off("ldb:NaowhForeverTextGold") and Texts.Text("ldb:NaowhForeverTextGold") == nil)
S.Set("textGold", true)
check("on again: one broker, one listener", #frames == 1 and frames[1].events.PLAYER_MONEY)

S.Set("textBags", true)
check("bag slots count plain bags only", objects.NaowhForeverTextBags.text == "6")
check("its tooltip says of how many", Tip("NaowhForeverTextBags") == "Bag Slots|Free Slots=6 of 26")
check("the Bags launcher keeps its name", objects.NaowhForeverBags == launcher)

S.Set("textDurability", true)
check("durability shows the most worn item", objects.NaowhForeverTextDurability.text == "30%")
check("and names it", Tip("NaowhForeverTextDurability") == "Durability|Lowest Item=item5")
durability = {}
frames[3].onEvent(frames[3], "UPDATE_INVENTORY_DURABILITY")
check("with nothing that wears, a dash", objects.NaowhForeverTextDurability.text == "--")

S.Set("textXP", true)
local xpText = objects.NaowhForeverTextXP
check("XP per hour starts at nothing", xpText.text == "0 xp/hr")
check("and refreshes on a ticker", #tickers == 1 and tickers[1].every == 5)
xp, now = 600, now + 1800
frames[4].onEvent(frames[4], "PLAYER_XP_UPDATE")
check("500 XP in half an hour is 1k an hour", xpText.text == "1.0k xp/hr")
xp, xpMax = 100, 1200
frames[4].onEvent(frames[4], "PLAYER_LEVEL_UP")
check("a level up counts the XP across it", xpText.text == "2.0k xp/hr")
S.Set("textXP", false)
check("XP off: its ticker stops", tickers[1].cancelled)
S.Set("textXP", true)
check("on again: a fresh session", xpText.text == "0 xp/hr" and #tickers == 2)
level = 60
tickers[2].fn()
check("at the level cap, a dash", xpText.text == "--")
check("and its ticker stops", tickers[2].cancelled)
S.Set("textXP", false)
S.Set("textXP", true)
check("switched on at the cap: no ticker", #tickers == 2)

S.Set("enabled", false)
check("Top Bar off: every text stops", next(frames[1].events) == nil and next(frames[2].events) == nil)
check("and none is offered", Texts.Text("ldb:NaowhForeverTextBags") == nil)

local function Left() return table.concat(TB.Layout.Saved().left, ",") end

db = { layoutMigrated = true, textGold = true, textBags = true, textDurability = true, layout = {
    left = { "ldb:NaowhForeverDurability", "friends" },
    right = { "hearth", "ldb:NaowhForeverGold", "ldb:NaowhForeverBags" } } }
reapply()
check("old keys: a text takes its old key's place", Left() == "ldb:NaowhForeverTextDurability,friends")
check("and the Bags launcher keeps its own, Bag Slots joins the right",
    Right() == "hearth,ldb:NaowhForeverTextGold,ldb:NaowhForeverBags,ldb:NaowhForeverTextBags")
check("once", db.textKeysMoved == true)
TB.Layout.Remove("ldb:NaowhForeverTextBags")
reapply()
check("a text taken off the bar after that stays off", Right() == "hearth,ldb:NaowhForeverTextGold,ldb:NaowhForeverBags")

objects.NaowhForeverBags = nil
db = { layoutMigrated = true, textBags = true, textXP = false,
    layout = { left = {}, right = { "ldb:NaowhForeverBags", "ldb:NaowhForeverXP", "hearth" } } }
reapply()
check("without the Bags launcher, Bag Slots takes its old key's place",
    Right() == "ldb:NaowhForeverTextBags,ldb:NaowhForeverXP,hearth")
check("a text that is off is left alone", TB.Layout.InLayoutOf(TB.Layout.Saved(), "ldb:NaowhForeverXP"))

print(("PASS top bar texts: %d checks"):format(checks))
