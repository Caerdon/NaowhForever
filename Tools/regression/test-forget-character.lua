-- Run with Lua 5.1 from the repository root: Forget a Character on the Profiles page (ns.ForgetCharacter in
-- Core/Core.lua) removes the character from the profile records and from every account store keyed by its
-- "Name-Realm" or its GUID, and from the Alts roster, and leaves every other character alone.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local core = assert(io.open("Core/Core.lua", "rb")):read("*a"):gsub("\r\n", "\n")
local first = assert(core:find("function ns.ForgetCharacter", 1, true))
local last = assert(core:find("function ns.MarkSeen", first, true))

local GONE, KEPT, ME = "Xxawdqwd Ashfall-Realm 7", "Kreyn-Realm 7", "Die Dudu-Realm 3"
local GONE_GUID, KEPT_GUID = "Player-7-0000AAAA", "Player-7-0000BBBB"

local sv = {
    charActive = { [GONE] = "Raid", [KEPT] = "Raid", [ME] = "Default" },
    charSeen = { [GONE] = 1, [KEPT] = 2 },
    charGuid = { [GONE] = GONE_GUID, [KEPT] = KEPT_GUID },
    charAsk = { [GONE] = true },
    account = {
        inventory = { chars = { [GONE_GUID] = {}, [KEPT_GUID] = {},
            ["legacy:Realm 7-Horde:Xxawdqwd Ashfall"] = {}, ["legacy:Realm 3-Horde:Xxawdqwd Ashfall"] = {} } },
        characters = { [GONE_GUID] = { name = "Xxawdqwd Ashfall" }, [KEPT_GUID] = { name = "Kreyn" } },
        profLinks = { [GONE_GUID] = {}, [KEPT_GUID] = {} },
        bisActive = { [GONE] = 3, [KEPT] = 4 },
        alts = {
            ["Realm 7-Horde"] = { ["Xxawdqwd Ashfall"] = { level = 10 } },
            ["Realm 7-Alliance"] = { ["Xxawdqwd Ashfall"] = {}, Kreyn = {} },
            ["Realm 3-Horde"] = { ["Xxawdqwd Ashfall"] = {} },
        },
        scrapItems = { [6948] = true },
        windowScale = 100,
    },
}

local changed = 0
local ns = { AccountSettings = function() return sv.account end,
    Characters = { onChange = function() changed = changed + 1 end }, Market = { Ledger = { version = 4 } } }
local chunk = assert(loadstring(core:sub(first, last - 1)))
local MY_GUID = "Player-3-0000CCCC"
setfenv(chunk, setmetatable({ ns = ns, DB = function() return sv end, UnitGUID = function() return MY_GUID end },
    { __index = _G }))
chunk()

ns.ForgetCharacter(GONE)
local inventory = sv.account.inventory.chars
check("nested inventory respects realm and GUID", not inventory[GONE_GUID] and inventory[KEPT_GUID]
    and not inventory["legacy:Realm 7-Horde:Xxawdqwd Ashfall"] and inventory["legacy:Realm 3-Horde:Xxawdqwd Ashfall"])
check("gone from the profile records", sv.charActive[GONE] == nil and sv.charSeen[GONE] == nil
    and sv.charGuid[GONE] == nil and sv.charAsk[GONE] == nil)
check("gone from stores keyed by GUID", sv.account.characters[GONE_GUID] == nil and sv.account.profLinks[GONE_GUID] == nil)
check("gone from stores keyed by name", sv.account.bisActive[GONE] == nil)
check("gone from the Alts roster on its realm, an emptied realm dropped",
    sv.account.alts["Realm 7-Horde"] == nil and sv.account.alts["Realm 7-Alliance"]["Xxawdqwd Ashfall"] == nil)
check("a same name on another realm is kept", sv.account.alts["Realm 3-Horde"]["Xxawdqwd Ashfall"] ~= nil)
check("every other character kept", sv.charActive[KEPT] == "Raid" and sv.charActive[ME] == "Default"
    and sv.charGuid[KEPT] == KEPT_GUID and sv.account.characters[KEPT_GUID] and sv.account.profLinks[KEPT_GUID]
    and sv.account.bisActive[KEPT] == 4 and sv.account.alts["Realm 7-Alliance"].Kreyn)
check("other account data untouched", sv.account.scrapItems[6948] and sv.account.windowScale == 100)
check("an open Characters window is told", changed == 1)
check("the Ledger's tooltip index is built again", ns.Market.Ledger.version == 5)

sv.charGuid[KEPT] = nil
ns.ForgetCharacter(KEPT)
check("a character with no GUID recorded is still forgotten by name",
    sv.charActive[KEPT] == nil and sv.account.bisActive[KEPT] == nil and sv.account.alts["Realm 7-Alliance"] == nil)
check("its GUID data stays, as nothing links it", sv.account.characters[KEPT_GUID] ~= nil)

-- A renamed character: its old name's record still carries the live character's GUID.
local OLD, NEW, LIVE_GUID = "Oldname-Realm 7", "Newname-Realm 7", "Player-7-0000DDDD"
sv.charActive[OLD], sv.charActive[NEW] = "Raid", "Raid"
sv.charGuid[OLD], sv.charGuid[NEW] = LIVE_GUID, LIVE_GUID
sv.account.characters[LIVE_GUID] = { name = "Newname" }
sv.account.mailMarks = { [LIVE_GUID] = { [6948] = true } }
inventory[LIVE_GUID] = {}
ns.ForgetCharacter(OLD)
check("a shared GUID keeps inventory", inventory[LIVE_GUID])
check("a stale name's record goes", sv.charActive[OLD] == nil and sv.charGuid[OLD] == nil)
check("but not the data of the character that still has its GUID",
    sv.account.characters[LIVE_GUID] and sv.account.mailMarks[LIVE_GUID] and sv.charGuid[NEW] == LIVE_GUID)
local STALE = "Mename-Realm 3"
sv.charActive[STALE], sv.charGuid[STALE] = "Default", MY_GUID
sv.account.characters[MY_GUID] = { name = "Die Dudu" }
ns.ForgetCharacter(STALE)
check("an old record of the character you are on never takes its data", sv.account.characters[MY_GUID] ~= nil
    and sv.charActive[STALE] == nil)

sv.account.alts["Realm 7-East-Horde"] = { Kreyn = {} }
sv.account.alts["Realm 7-Horde"] = { Kreyn = {} }
sv.charActive[KEPT] = "Raid"
ns.ForgetCharacter(KEPT)
check("the Alts roster match is the realm exactly", sv.account.alts["Realm 7-East-Horde"].Kreyn
    and sv.account.alts["Realm 7-Horde"] == nil)

print(checks .. " forget-character checks passed")
