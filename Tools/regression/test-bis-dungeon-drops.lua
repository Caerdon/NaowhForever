-- BiS picker: below the spec's ranking it offers every dungeon drop for the slot that the
-- player's class can use and the ranking leaves out, near the player's level unless Show
-- All is on, highest required level first. What drops where is the Dungeon Journal's, so an
-- item's source is the Journal's boss and dungeon, and wowsrc's wording only for the rest.
local Load = dofile("Tools/regression/load_files.lua")
local TocFiles = dofile("Tools/regression/toc_files.lua")
local RULES = { "Shared/Shared.lua", "Shared/Data/Replaced.lua", "Shared/Style.lua", "Shared/Game/Items.lua", "Shared/Game/Gear.lua", "NaowhForever_BiS/BiS/BiS.lua", "NaowhForever_BiS/BiS/Constants.lua", "NaowhForever_BiS/BiS/Rankings.lua",
    "NaowhForever_BiS/BiS/Sources.lua" }
local SEP = " \194\183 "

local CLASS_IDS = { WARRIOR = 1, ROGUE = 4, SHAMAN = 7, MAGE = 8 }
local DUAL_WIELD = { WARRIOR = true, ROGUE = true, HUNTER = true }

local EQUIP = {
    [1] = "INVTYPE_HEAD", [2] = "INVTYPE_HEAD", [3] = "INVTYPE_HEAD", [4] = "INVTYPE_HEAD",
    [5] = "INVTYPE_HEAD", [6] = "INVTYPE_CLOAK", [7] = "INVTYPE_SHIELD", [8] = "INVTYPE_RELIC",
    [9] = "INVTYPE_WEAPON", [10] = "INVTYPE_WEAPONMAINHAND", [11] = "INVTYPE_RANGEDRIGHT",
    [12] = "INVTYPE_FINGER", [13] = "INVTYPE_HEAD", [14] = "INVTYPE_2HWEAPON",
    [20] = "INVTYPE_HEAD", [21] = "INVTYPE_HEAD", [22] = "INVTYPE_HEAD",
}
for id = 41, 49 do EQUIP[id] = "INVTYPE_HEAD" end

-- [itemID] = { class, subclass, item level, required level, quality }, as the Journal's
-- Data/Items.lua, and the dungeon that drops it.
local FACTS = {
    [1] = { 4, 1, 20, 15, 3 }, [2] = { 4, 2, 30, 25, 3 }, [3] = { 4, 3, 45, 40, 3 }, [4] = { 4, 3, 35, 30, 3 },
    [5] = { 4, 4, 50, 45, 3 }, [6] = { 4, 0, 25, 20, 3 }, [7] = { 4, 6, 25, 20, 3 }, [8] = { 4, 8, 55, 50, 3 },
    [9] = { 2, 15, 25, 20, 3 }, [10] = { 2, 4, 25, 20, 3 }, [11] = { 2, 19, 25, 20, 3 }, [12] = { 4, 0, 25, 20, 3 },
    [13] = { 4, 2, 32, 25, 3 }, [14] = { 2, 6, 40, 35, 3 },
}

-- A dungeon a boss, its loot; and Trash Place's trash drops item 1 likelier than its boss.
local function Dungeons()
    local dungeons = {}
    for id = 1, 14 do
        dungeons[#dungeons + 1] = { name = "Place " .. id, english = "Place " .. id,
            wings = { { bosses = { { name = "Boss " .. id, loot = { id }, chance = { 10 } } } } } }
    end
    dungeons[#dungeons + 1] = { name = "Trash Place", english = "Trash Place", wings = { { bosses = {
        { name = "Trash", trash = true, loot = { 1 }, chance = { 50 } },
    } } } }
    return dungeons
end

local function Env(ns, class, level, dualWield)
    return setmetatable({
        _G = { NaowhForever = ns },
        UnitClass = function() return class, class, CLASS_IDS[class] end,
        UnitLevel = function() return level end,
        CanDualWield = function()
            if dualWield ~= nil then return dualWield end
            return DUAL_WIELD[class] == true
        end,
        UnitFactionGroup = function() return "Alliance" end,
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
        C_Item = {
            GetItemInfoInstant = function(id)
                if EQUIP[id] then return id, "", "", EQUIP[id] end
            end,
            GetItemInfo = function() return nil end,
            GetItemNameByID = function(id) return "Item " .. id end,
        },
    }, { __index = _G })
end

-- With journal false, the Journal has not loaded.
local function Fixture(class, level, sources, journal, dualWield)
    local list = Dungeons()
    local settings = { bisPvP = true }
    local ns = { LoadOnFirstUse = function() end, L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower, BiSData = { sources = sources or {}, specs = {} }, BiSLeveling = { specs = {}, sources = {} }, BiSCrafts = {}, BiSClassQuests = {}, BiSWorldDrops = {}, BiSQuestLevels = {}, BiSSpots = {}, BiSOtherSide = {}, BiSSellerSide = {}, QoLSettings = { Get = function(key) return settings[key] end },
        Journal = journal ~= false and { Items = FACTS, Dungeons = function() return list end } or nil }
    local env = Env(ns, class, level, dualWield)
    ns.StatWeights = dofile("Tools/regression/plan_stub.lua")(env)
    Load(RULES, env)
    ns.Shared.ItemFacts = FACTS
    local R = ns.BiS.Rankings
    return { Usable = R.Usable, DungeonDrops = R.DungeonDrops, R = R, ns = ns, settings = settings, env = env }
end

local count = 0
local function Case(name, fn) fn(); count = count + 1; print("PASS " .. name) end

local function Can(class, id) return Fixture(class, 30).Usable(class, FACTS[id]) end

Case("armor slots offer only the class's armor type", function()
    assert(Can("MAGE", 1) and not Can("MAGE", 2) and not Can("MAGE", 3))
    assert(Can("ROGUE", 2) and not Can("ROGUE", 1) and not Can("ROGUE", 3))
    assert(Can("PRIEST", 1) and Can("WARLOCK", 1) and Can("DRUID", 2))
end)

Case("hunters and shamans wear mail from 40, warriors and paladins plate", function()
    for _, class in ipairs({ "HUNTER", "SHAMAN" }) do
        assert(Can(class, 2) and Can(class, 13), class .. " leather before 40")
        assert(Can(class, 3) and not Can(class, 4), class .. " mail from 40 only")
    end
    for _, class in ipairs({ "WARRIOR", "PALADIN" }) do
        assert(Can(class, 4) and not Can(class, 3), class .. " mail before 40 only")
        assert(Can(class, 5) and not Can(class, 2), class .. " plate from 40")
    end
end)

Case("cloaks and rings are for everyone, shields and relics are not", function()
    for _, class in ipairs({ "MAGE", "ROGUE", "WARRIOR", "DRUID" }) do
        assert(Can(class, 6) and Can(class, 12), class)
    end
    assert(Can("WARRIOR", 7) and Can("PALADIN", 7) and Can("SHAMAN", 7))
    assert(not Can("MAGE", 7) and not Can("ROGUE", 7) and not Can("DRUID", 7))
    assert(Can("DRUID", 8) and not Can("SHAMAN", 8) and not Can("PALADIN", 8))
end)

Case("weapons follow the class's weapon skills", function()
    assert(Can("MAGE", 9) and Can("MAGE", 11) and not Can("MAGE", 10) and not Can("MAGE", 14))
    assert(Can("PRIEST", 10) and Can("PRIEST", 11))
    assert(Can("ROGUE", 9) and Can("ROGUE", 10) and not Can("ROGUE", 11) and not Can("ROGUE", 14))
    assert(not Can("SHAMAN", 14) and Can("DRUID", 14) and Can("WARRIOR", 14) and Can("HUNTER", 14) and Can("PALADIN", 14))
    assert(not Can("PALADIN", 9) and not Can("WARRIOR", 11) and not Can("HUNTER", 10))
    local usable = Fixture("ROGUE", 30).Usable
    assert(usable("ROGUE", { 2, 0, 25, 20, 3 }) and not usable("ROGUE", { 2, 1, 25, 20, 3 }), "rogues wield one-hand axes only")
    assert(not usable("HUNTER", { 2, 16, 25, 20, 3 }) and usable("ROGUE", { 2, 16, 25, 20, 3 })
        and usable("WARRIOR", { 2, 16, 25, 20, 3 }), "hunters get no thrown weapons, rogues and warriors do")
end)

local function List(t) return table.concat(t, ",") end

Case("the list is the slot's usable drops, highest required level first", function()
    local m = Fixture("HUNTER", 40)
    assert(List(m.DungeonDrops(1, {}, false)) == "3,13,2", List(m.DungeonDrops(1, {}, false)))
    m = Fixture("WARRIOR", 40)
    assert(List(m.DungeonDrops(1, {}, false)) == "5,4")
end)

Case("items in the ranking are left out", function()
    local m = Fixture("HUNTER", 40)
    assert(List(m.DungeonDrops(1, { 13, 99 }, false)) == "3,2")
end)

Case("near keeps drops within 10 levels of yours", function()
    local m = Fixture("HUNTER", 35)
    assert(List(m.DungeonDrops(1, {}, true)) == "3,13,2")
    m = Fixture("HUNTER", 50)
    assert(List(m.DungeonDrops(1, {}, true)) == "3")
    m = Fixture("HUNTER", 10)
    assert(List(m.DungeonDrops(1, {}, true)) == "" and List(m.DungeonDrops(1, {}, false)) == "3,13,2")
end)

Case("a drop is offered in every slot it fits", function()
    local m = Fixture("ROGUE", 20)
    assert(List(m.DungeonDrops(16, {}, true)) == "9,10", "one-hand and main-hand")
    assert(List(m.DungeonDrops(17, {}, true)) == "9", "one-hand in the off hand")
    assert(List(m.DungeonDrops(11, {}, true)) == "12" and List(m.DungeonDrops(12, {}, true)) == "12")
    assert(List(m.DungeonDrops(15, {}, true)) == "6")
    m = Fixture("WARRIOR", 20)
    assert(List(m.DungeonDrops(17, {}, true)) == "7,9")
    m = Fixture("WARRIOR", 20, nil, nil, false)
    assert(List(m.DungeonDrops(17, {}, true)) == "7", "no weapon in the off hand before Dual Wield")
end)

Case("only classes that dual wield get weapons in the off hand", function()
    local m = Fixture("PRIEST", 20)
    assert(List(m.DungeonDrops(16, {}, true)) == "9,10")
    assert(List(m.DungeonDrops(17, {}, true)) == "")
    m = Fixture("PALADIN", 20)
    assert(List(m.DungeonDrops(17, {}, true)) == "7", "a shield, no weapon")
end)

Case("crafted gear is offered as drops are, with its profession for a source", function()
    local m = Fixture("ROGUE", 50)
    m.ns.BiSCrafts = { [20] = { 4, 2, 57, 52, 3, "Leatherworking" .. SEP .. "Crafted" },
        [21] = { 4, 1, 20, 15, 3, "Tailoring" .. SEP .. "Crafted" } }
    assert(List(m.R.Crafts(1, {}, true)) == "20", List(m.R.Crafts(1, {}, true)))
    assert(List(m.R.Crafts(1, { 20 }, false)) == "", "a ranked craft is left out")
    assert(m.ns.BiSSource(20) == "Leatherworking" .. SEP .. "Crafted")
    assert(m.R.ReqLevel(20) == 52, "its level is known before the client loads it")
    m = Fixture("ROGUE", 30)
    m.ns.BiSCrafts = { [20] = { 4, 2, 57, 52, 3, "Leatherworking" .. SEP .. "Crafted" } }
    assert(List(m.R.Crafts(1, {}, true)) == "" and List(m.R.Crafts(1, {}, false)) == "20")
    m = Fixture("ROGUE", 30)
    m.ns.BiSCrafts = { [2] = { 4, 2, 30, 25, 3, "Leatherworking" .. SEP .. "Crafted" } }
    assert(List(m.R.Crafts(1, {}, false)) == "", "a craft that also drops is listed with the drops only")
end)

Case("class quest rewards are offered to their class and side, the quest for a source", function()
    local m = Fixture("ROGUE", 50)
    m.ns.BiSClassQuests = { [20] = { 4, 2, 57, 52, 3, "Rogue Quest" .. SEP .. "Quest", 8, 500 },
        [21] = { 4, 2, 50, 45, 3, "Warrior Quest" .. SEP .. "Quest", 1, 501 },
        [22] = { 4, 2, 50, 45, 3, "Horde Quest" .. SEP .. "Quest (Horde)", 8, 502 } }
    assert(List(m.R.ClassQuests(1, {}, true)) == "20", List(m.R.ClassQuests(1, {}, true)))
    assert(List(m.R.ClassQuests(1, { 20 }, false)) == "", "a ranked reward is left out")
    assert(m.ns.BiSSource(20) == "Rogue Quest" .. SEP .. "Quest")
    assert(m.R.ReqLevel(20) == 52, "its level is known before the client loads it")
    local kind, quest = m.ns.BiS.Sources.Of(20)
    assert(kind == "quest" and quest == 500, "its source opens the quest")
    m = Fixture("ROGUE", 30)
    m.ns.BiSClassQuests = { [2] = { 4, 2, 30, 25, 3, "Rogue Quest" .. SEP .. "Quest", 8, 500 } }
    assert(List(m.R.ClassQuests(1, {}, false)) == "", "a dungeon drop is listed with the drops only")
end)

Case("world drops are offered as drops are, with World drop for a source", function()
    local m = Fixture("ROGUE", 50)
    m.ns.BiSWorldDrops = { [20] = { 4, 2, 57, 52, 4 }, [21] = { 4, 1, 20, 15, 3 } }
    assert(List(m.R.WorldDrops(1, {}, true)) == "20", List(m.R.WorldDrops(1, {}, true)))
    assert(List(m.R.WorldDrops(1, { 20 }, false)) == "", "a ranked world drop is left out")
    assert(m.ns.BiSSource(20) == "World drop")
    assert(m.R.ReqLevel(20) == 52, "its level is known before the client loads it")
    m = Fixture("ROGUE", 30)
    m.ns.BiSWorldDrops = { [2] = { 4, 2, 30, 25, 3 }, [20] = { 4, 2, 57, 52, 4 } }
    m.ns.BiSCrafts = { [20] = { 4, 2, 57, 52, 4, "Leatherworking" .. SEP .. "Crafted" } }
    assert(List(m.R.WorldDrops(1, {}, false)) == "", "a dungeon drop or craft is listed there only")
end)

Case("gear with no required level waits for the level of the quest that rewards it", function()
    local m = Fixture("ROGUE", 16)
    m.ns.BiSWorldDrops = { [20] = { 4, 2, 53, 0, 3 } }
    m.ns.BiSQuestLevels = { [20] = 45 }
    assert(m.R.ReqLevel(20) == 45)
    assert(List(m.R.WorldDrops(1, {}, true)) == "", "not near a level 16")
    m = Fixture("ROGUE", 45)
    m.ns.BiSWorldDrops = { [20] = { 4, 2, 53, 0, 3 } }
    m.ns.BiSQuestLevels = { [20] = 45 }
    assert(List(m.R.WorldDrops(1, {}, true)) == "20")
end)

Case("an item's source is the Journal's boss and dungeon, a boss before trash", function()
    local m = Fixture("MAGE", 20)
    assert(m.ns.BiSSource(2) == "Boss 2" .. SEP .. "Place 2")
    assert(m.ns.BiSSource(1) == "Boss 1" .. SEP .. "Place 1", m.ns.BiSSource(1))
end)

Case("in another language a drop's place stays the English one, and shows the Journal's name", function()
    local m = Fixture("MAGE", 20)
    m.ns.Journal.Dungeons()[1].name = "Lugar 1"
    m.ns.Journal.PlaceName = function(english) return english == "Place 1" and "Lugar 1" or english end
    assert(m.ns.BiSSource(1) == "Boss 1" .. SEP .. "Place 1", m.ns.BiSSource(1))
    assert(m.R.PlaceName("Place 1") == "Lugar 1" and m.R.PlaceName("Crafted") == "Crafted")
    assert(Fixture("MAGE", 20, nil, false).R.PlaceName("Place 1") == "Place 1")
end)

Case("the Journal's wording wins over wowsrc's; wowsrc's for what drops nowhere", function()
    local m = Fixture("MAGE", 20, { [2] = "Boss 2" .. SEP .. "Old Name", [99] = "Crafted" })
    assert(m.ns.BiSSource(2) == "Boss 2" .. SEP .. "Place 2" and m.ns.BiSSource(99) == "Crafted")
    assert(m.ns.BiSSource(100) == nil)
end)

Case("a vendor of the other side gives way to your side's vendor of the same piece", function()
    local m = Fixture("MAGE", 20, { [30] = "Mokvar" .. SEP .. "Orgrimmar", [31] = "Mokvar" .. SEP .. "Orgrimmar" })
    local mokvar = { npc = 230317, name = "Mokvar", map = 1454, x = 34.8, y = 38, sells = true }
    local deliana = { source = "Deliana" .. SEP .. "Ironforge", npc = 230319, name = "Deliana", map = 1455, x = 43.2,
        y = 52.6, sells = true }
    m.ns.BiSSpots = { [30] = mokvar, [31] = mokvar }
    m.ns.BiSOtherSide = { Alliance = { [30] = deliana }, Horde = {} }
    assert(m.ns.BiSSource(30) == "Deliana" .. SEP .. "Ironforge" and m.R.Spot(30) == deliana)
    assert(m.ns.BiSSource(31) == "Mokvar" .. SEP .. "Orgrimmar" and m.R.Spot(31) == mokvar,
        "a piece only the other side sells keeps its vendor")
end)

Case("a leveling list's item named by nothing else takes the leveling data's source", function()
    local m = Fixture("MAGE", 20, { [99] = "Crafted" })
    m.ns.BiSLeveling.sources = { [2] = "Elsewhere", [99] = "Elsewhere", [100] = "Quest name" .. SEP .. "Quest (Horde)" }
    assert(m.ns.BiSSource(2) == "Boss 2" .. SEP .. "Place 2" and m.ns.BiSSource(99) == "Crafted")
    assert(m.ns.BiSSource(100) == "Quest name" .. SEP .. "Quest (Horde)")
end)

Case("a spec's ranking leaves out the other side's quest rewards", function()
    local m = Fixture("MAGE", 20, { [1] = "Q" .. SEP .. "Quest (Horde)", [2] = "Q" .. SEP .. "Quest (Alliance)",
        [3] = "Q" .. SEP .. "Quest" }, false)
    local spec = { slots = { [1] = { 1, 2, 3, 13 } } }
    assert(List(m.R.Candidates(1, spec)) == "2,3,13", List(m.R.Candidates(1, spec)))
    m.ns.StatWeights.Faction = function() return "Horde" end
    assert(List(m.R.Candidates(1, spec)) == "1,3,13", List(m.R.Candidates(1, spec)))
end)

Case("a spec's ranking leaves out what only the other side can buy or get", function()
    local m = Fixture("MAGE", 60, { [41] = "Horde PvP vendor" .. SEP .. "Vendor",
        [42] = "Alliance PvP vendor" .. SEP .. "Vendor", [43] = "Thora Feathermoon" .. SEP .. "Rare Spawn (Horde)",
        [44] = "Lady Palanseer" .. SEP .. "Alterac Valley", [45] = "Mokvar" .. SEP .. "Orgrimmar",
        [46] = "The Defilers - Revered" .. SEP .. "Reputation", [47] = "Kirin Tor - Honored" .. SEP .. "Reputation",
        [48] = "Captain Dirgehammer" .. SEP .. "Stormwind City" })
    m.ns.BiSSellerSide = { [44] = "Horde", [45] = "Horde", [48] = "Alliance" }
    m.ns.BiSOtherSide = { Alliance = { [45] = { source = "Deliana" .. SEP .. "Ironforge", npc = 3, name = "Deliana",
        map = 1, x = 1, y = 1, sells = true } }, Horde = {} }
    m.ns.Journal.Factions = function(tab)
        if tab == "pvp" then
            return { { name = "Silverwing Sentinels", tab = tab, side = "Alliance", tiers = { { items = { 49 } } } },
                { name = "Warsong Outriders", tab = tab, side = "Horde", tiers = { { items = { 49 } } } },
                { name = "The Defilers", tab = tab, side = "Horde", tiers = { { items = { 46 } } } } }
        end
        return { { name = "Kirin Tor", tab = tab, tiers = { { items = { 47 } } } } }
    end
    local spec = { slots = { [1] = { 41, 42, 43, 44, 45, 46, 47, 48, 49, 13 } } }
    assert(List(m.R.Candidates(1, spec)) == "42,45,47,48,49,13", List(m.R.Candidates(1, spec)))
    m.ns.StatWeights.Faction = function() return "Horde" end
    assert(List(m.R.Candidates(1, spec)) == "41,43,44,45,46,47,49,13", List(m.R.Candidates(1, spec)))
end)

Case("a spec's ranking leaves out what only the other side's quests reward", function()
    local m = Fixture("MAGE", 60, { [3] = "Q" .. SEP .. "Quest", [6] = "Q" .. SEP .. "Quest",
        [41] = "Q" .. SEP .. "Quest", [42] = "Q" .. SEP .. "Quest", [43] = "Q" .. SEP .. "Quest",
        [44] = "Q" .. SEP .. "Quest", [45] = "Deliana" .. SEP .. "Ironforge" })
    m.ns.Journal.BiSQuestData = { quests = { { 101, "Alliance", 20, "A" }, { 102, "Horde", 20, "H" },
        { 103, "Both", 20, "B" }, { 104, "Alliance too", 20, "A" }, { 105, "Its Horde copy", 20, "H" } } }
    m.ns.Journal.BiSQuestRewards = { [101] = { 41, 2, 3, 6, 45 }, [102] = { 42 }, [103] = { 43 }, [104] = { 44 },
        [105] = { 44 } }
    m.ns.BiSCrafts = { [3] = { 4, 3, 45, 40, 3, "Crafted" } }
    m.ns.BiSWorldDrops = { [6] = { 4, 0, 25, 20, 3 } }
    m.ns.BiSSellerSide = { [45] = "Alliance" }
    m.ns.BiSOtherSide = { Alliance = {}, Horde = { [45] = { source = "Mokvar" .. SEP .. "Orgrimmar", npc = 1,
        name = "Mokvar", map = 1, x = 1, y = 1, sells = true } } }
    local spec = { slots = { [1] = { 41, 42, 43, 44, 45, 2, 3, 6, 13 } } }
    assert(List(m.R.Candidates(1, spec)) == "41,43,44,45,2,3,6,13", List(m.R.Candidates(1, spec)))
    m.ns.StatWeights.Faction = function() return "Horde" end
    assert(List(m.R.Candidates(1, spec)) == "42,43,44,45,2,3,6,13",
        "a drop, craft, world drop or your side's vendor keeps it: " .. List(m.R.Candidates(1, spec)))
end)

Case("a spec's ranking and pre-raid picks leave out quest rewards the class cannot take", function()
    local m = Fixture("SHAMAN", 52, {}, false)
    m.ns.BiSClassQuests = { [2] = { 4, 2, 52, 50, 3, "Druid Quest" .. SEP .. "Quest", 1024, 9053 },
        [3] = { 4, 2, 52, 50, 3, "Shaman Quest" .. SEP .. "Quest", 64 + 1024, 500 } }
    assert(List(m.R.Candidates(1, { slots = { [1] = { 1, 2, 3 } } })) == "1,3")
    m.ns.BiSData.specs = { { key = "restoration-shaman", preRaid = { [1] = { 2, 3 } } } }
    assert(m.R.PreRaid("restoration-shaman")[1] == 3)
end)

Case("PvP Gear off leaves PvP rank, PvP vendor, battleground and PvP faction gear out", function()
    local m = Fixture("MAGE", 60, { [20] = "Rank 8" .. SEP .. "PvP Rank", [21] = "Alliance PvP vendor" .. SEP .. "Vendor",
        [22] = "Lady Palanseer" .. SEP .. "Alterac Valley", [15] = "The Defilers - Revered" .. SEP .. "Reputation",
        [16] = "Kirin Tor - Honored" .. SEP .. "Reputation" })
    m.ns.Journal.Factions = function(tab)
        return { { name = tab, tab = tab, tiers = { { items = { tab == "pvp" and 15 or 16 } } } } }
    end
    for _, id in ipairs({ 20, 21, 22, 15 }) do assert(m.R.PvP(id), id) end
    assert(not m.R.PvP(16) and not m.R.PvP(13), "another faction's or a dungeon's gear is not PvP gear")
    local spec = { slots = { [1] = { 20, 21, 22, 13 } } }
    m.ns.BiSData.specs = { { key = "frost-mage", preRaid = { [1] = { 20, 13 } } } }
    assert(List(m.R.Candidates(1, spec)) == "20,21,22,13", "on by default, as before")
    assert(m.R.PreRaid("frost-mage")[1] == 20)
    m.settings.bisPvP = false
    assert(List(m.R.Candidates(1, spec)) == "13", List(m.R.Candidates(1, spec)))
    assert(m.R.PreRaid("frost-mage")[1] == 13)
end)

Case("Hide Gear Needing Other Professions leaves out gear only a profession you lack can wear", function()
    local m = Fixture("MAGE", 60)
    local tips = { [41] = { "Goblin Goggles", "Requires Engineering (225)", "Requires Level 50" },
        [42] = { "Crafted Hood", "Requires Level 50" }, [13] = { "Dungeon Helm" } }
    local cached, requested, scans = { [41] = true, [42] = true, [13] = true }, {}, 0
    local professions = { "Enchanting", "Tailoring" }
    m.env.ITEM_MIN_SKILL = "Requires %s (%d)"
    m.env.issecretvalue = function() return false end
    m.env.C_Item.IsItemDataCachedByID = function(id) return cached[id] == true end
    m.env.C_Item.RequestLoadItemDataByID = function(id) requested[id] = true end
    m.env.C_TooltipInfo = { GetItemByID = function(id)
        scans = scans + 1
        local lines = {}
        for i, text in ipairs(tips[id] or {}) do lines[i] = { leftText = text } end
        return { lines = lines }
    end }
    m.env.GetProfessions = function() return 1, professions[2] and 2 or nil end
    m.env.GetProfessionInfo = function(index) return professions[index] end
    m.ns.BiSCrafts = { [41] = { 4, 1, 50, 45, 3, "Engineering" .. SEP .. "Crafted" },
        [42] = { 4, 1, 50, 45, 3, "Tailoring" .. SEP .. "Crafted" } }
    m.ns.BiSData.specs = { { key = "frost-mage", preRaid = { [1] = { 41, 42, 13 } } } }
    local spec = { slots = { [1] = { 41, 42, 13 } } }
    assert(List(m.R.Candidates(1, spec)) == "41,42,13" and m.R.PreRaid("frost-mage")[1] == 41, "off by default")
    assert(List(m.R.Crafts(1, {}, false)) == "41,42")
    assert(scans == 0, "no tooltip is read while it is off")
    m.settings.bisOtherProfessions = true
    assert(List(m.R.Candidates(1, spec)) == "42,13", List(m.R.Candidates(1, spec)))
    assert(m.R.PreRaid("frost-mage")[1] == 42, "the next best moves up")
    assert(List(m.R.Crafts(1, {}, false)) == "42", "a craft anyone can wear stays")
    local read = scans
    m.R.Candidates(1, spec)
    assert(scans == read, "each item's tooltip is read once")
    professions = { "Engineering", "Enchanting" }
    assert(m.R.ReadProfessions(), "learning Engineering is a change")
    assert(not m.R.ReadProfessions(), "reading the same professions again is not")
    assert(List(m.R.Candidates(1, spec)) == "41,42,13" and m.R.PreRaid("frost-mage")[1] == 41,
        "kept once you have the profession")
    professions = { "Tailoring" }
    m.R.ReadProfessions()
    tips[43] = { "Goblin Helm", "Requires Engineering (200)" }
    spec.slots[1] = { 43, 13 }
    assert(List(m.R.Candidates(1, spec)) == "43,13" and requested[43], "an item not loaded yet is asked for")
    cached[43] = true
    assert(List(m.R.Candidates(1, spec)) == "13", "and left out once it arrives")
    m.settings.bisOtherProfessions = false
    assert(List(m.R.Candidates(1, spec)) == "43,13", "off again: back in")
end)

Case("a world drop the Journal places on a boss with no chance stays a world drop, and no dungeon drop", function()
    local m = Fixture("HUNTER", 40, { [1] = "World drop", [2] = "World drop", [20] = "World drop" })
    local list = m.ns.Journal.Dungeons()
    list[2].wings[1].bosses[1].chance = nil
    list[15].wings[1].bosses[1].loot = { 1, 20 }
    assert(m.ns.BiSSource(2) == "World drop" and m.R.DropDungeon(2) == nil, m.ns.BiSSource(2))
    assert(m.ns.BiSSource(20) == "Trash drop" .. SEP .. "Trash Place" and m.R.DropDungeon(20) == list[15],
        "a trash card is still where to go")
    assert(m.ns.BiSSource(1) == "Boss 1" .. SEP .. "Place 1", "a boss with a chance is still where to go")
    assert(m.ns.BiS.Sources.Of(2) == "wowhead")
    assert(List(m.DungeonDrops(1, {}, false)) == "3,13", "the picker does not offer it as a dungeon drop")
end)

Case("an item not in Forever yet drops nowhere: no source, never offered", function()
    local m = Fixture("MAGE", 20, { [2] = "Boss 2" .. SEP .. "Old Name" })
    m.ns.Journal.NotYet = { [1] = FACTS[1], [2] = FACTS[2] }
    m.ns.Journal.Items = { [3] = FACTS[3] }
    m.ns.Shared.ItemFacts = m.ns.Journal.Items
    assert(m.ns.BiSSource(2) == "Boss 2" .. SEP .. "Old Name" and m.R.DropDungeon(1) == nil)
    assert(List(m.DungeonDrops(1, {}, true)) == "")
end)

Case("levels are the shared facts, with or without the Journal", function()
    local m = Fixture("MAGE", 20)
    assert(m.R.ReqLevel(3) == 40 and m.R.ItemLevel(3) == 45 and m.R.ItemLevel(100) == nil)
    m = Fixture("MAGE", 20, nil, false)
    assert(m.R.ReqLevel(3) == 40 and m.R.ItemLevel(3) == 45)
end)

Case("before the Journal loads, nothing drops and wowsrc's wording stands", function()
    local m = Fixture("MAGE", 20, { [2] = "Quest" }, false)
    assert(List(m.DungeonDrops(1, {}, false)) == "" and m.ns.BiSSource(2) == "Quest")
end)

-- Ranked items that neither wowsrc nor the Journal gives a source for.
local UNSOURCED = {}
for _, id in ipairs({ 5821, 263435, 263436, 270039, 270046, 272996, 276727, 277213, 277219,
    277227, 277257, 279392, 279393, 281264, 281290, 281309, 281323, 281660, 281675, 281926,
    284187, 284386, 284668, 285331, 286535,
    -- wowsrc's lists of 2 Oct 2026: none on Wowhead's item pages either.
    7948, 276719, 281263, 281295, 281693, 281694, 281702, 285351,
    -- wowsrc's lists of 3 Oct 2026 (the daily watch's #49): no source on wowsrc, and none on
    -- Wowhead's item pages either (build/bis_data.py --sources-only found the rest).
    2944, 7949, 7950, 7952, 7953, 8663, 213105, 270065, 270066, 270073,
    270076, 270077, 270082, 270083, 271720, 274042, 274068, 274149, 274915, 274916,
    274919, 274920, 274928, 274929, 274938, 274939, 274940, 274941, 274942, 274943,
    274944, 274946, 274948, 276102, 276897, 278019, 281308, 282642, 282658, 284382,
    284383, 284399, 284401, 284403, 284697, 285190, 285192,
    -- wowsrc's lists read again on 3 Oct 2026, with Wowhead (build/bis_data.py): no source
    -- on either.
    282653, 282710, 284459,
    -- wowsrc's lists of 11 Oct 2026 (the daily watch's #379): no source on wowsrc, nor on
    -- Wowhead's item pages (build/bis_data.py, 12 Oct).
    274955, 274957, 274963, 286987, 286988, 286989,
    -- wowsrc's lists of 3 Nov 2026 (the daily watch's #814): no source on wowsrc, nor on
    -- Wowhead's item pages (build/bis_data.py, 3 Nov).
    286982, 286983, 286984, 286985, 286993, 286995, 286996, 287068, 287069,
    -- ForeverChanges' lists of 3 Nov 2026: made from another item (Coldflame Saber) or a quest
    -- chain (Wolfsbane), with no source on Wowhead.
    267369, 276631,
    -- The level-60 pre-raid lists of 24 Nov 2026: no source on them, nor on Wowhead's item pages.
    9484, 12970, 14550, 17223, 18023, 19989, 21135, 22230, 22273, 272451, 272524, 272536, 276340, 276632,
    280083, 280084, 282027, 282071, 284102, 284270,
    -- Wowhead's BiS guides of 11 and 12 Dec 2026: mostly new raid gear they mark "Unknown" or "Unconfirmed",
    -- and no source on Wowhead's item pages.
    862, 20525, 278223, 278395, 278408, 278441, 278448, 278454, 278455, 278463, 278495, 278498, 278522,
    279487, 280450, 280451, 280452, 280454, 280455, 280920, 280922, 280958, 280963, 280965, 280971,
    280993, 280994, 280995, 280996, 280997, 278460, 281000, 281002, 281003 }) do UNSOURCED[id] = true end

Case("every ranked item has a source, from the Journal's dungeons or wowsrc", function()
    local dungeons = {}
    local ns = { LoadOnFirstUse = function() end, L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower, QoLSettings = {}, Shared = {},
        BiSLeveling = { specs = {}, sources = {} }, BiSCrafts = {}, BiSClassQuests = {}, BiSWorldDrops = {}, BiSQuestLevels = {}, Journal = {
        AddDungeon = function(_, dungeon)
            dungeon.english = dungeon.name
            dungeons[#dungeons + 1] = dungeon
        end,
        Dungeons = function() return dungeons end,
    } }
    local env = Env(ns, "MAGE", 60)
    local files = { "NaowhForever_BiSData/BiS.lua", "NaowhForever_BiS/BiS/Data/Spots.lua", "Shared/Data/ItemFacts.lua", "Shared/Data/FactionItems.lua",
        "NaowhForever_DungeonJournal/Data/Items.lua" }
    for _, path in ipairs(TocFiles("^NaowhForever_DungeonJournal/Data/Dungeons/.*%.lua$")) do files[#files + 1] = path end
    Load(files, env)
    ns.StatWeights = dofile("Tools/regression/plan_stub.lua")(env)
    Load(RULES, env)
    -- Each item once, in the order first met: the daily watch quotes this line.
    local missing, named = {}, {}
    for _, spec in ipairs(ns.BiSData.specs) do
        for _, ids in pairs(spec.slots) do
            for _, id in ipairs(ids) do
                if not ns.BiSSource(id) and not UNSOURCED[id] and not named[id] then
                    named[id] = true
                    missing[#missing + 1] = id
                end
            end
        end
    end
    assert(#missing == 0, "no source: " .. table.concat(missing, ", "))
    assert(#dungeons > 30, #dungeons)
end)

Case("a click on a source: the dungeon in the Journal, on the item; a faction; a quest", function()
    local f = Fixture("MAGE", 30)
    local ns, J = f.ns, f.ns.Journal
    local kirinTor = { name = "Kirin Tor", tiers = { { items = { 15 } } } }
    J.Factions = function(tab) return tab == "reputation" and { kirinTor } or {} end
    J.BiSQuestRewards = { [500] = { 16 } }
    local Sources = ns.BiS.Sources
    local kind, dungeon = Sources.Of(2)
    assert(kind == "dungeon" and dungeon == J.Dungeons()[2], kind)
    assert(Sources.Of(1) == "dungeon" and select(2, Sources.Of(1)).name == "Place 1",
        "its boss's dungeon before trash, as its source says")
    assert(Sources.Hint(2) == "Click: open it in the Dungeon Journal")
    local opened, stepped
    ns.BiS.StepAside = function(reason) stepped = reason end
    ns.BiS.BackFromJournal = function() end
    ns.OpenJournalWindow = function(page, back, text, itemID) opened = { page, back, text, itemID } end
    Sources.Go(2)
    assert(stepped == "journal" and opened[1] == dungeon and opened[2] == ns.BiS.BackFromJournal
        and opened[4] == 2, "the BiS List steps aside and the Journal opens on the item")
    kind, dungeon = Sources.Of(15)
    assert(kind == "faction" and dungeon == kirinTor and Sources.Hint(15) == "Click: open Kirin Tor in the Dungeon Journal")
    assert(Sources.Of(16) == "quest" and select(2, Sources.Of(16)) == 500)
end)

print(("%d cases passed"):format(count))
