-- Run with Lua 5.1 from the repository root: Professions' Recipes to Learn: the recipes you have not
-- learned in every profession you have, grouped Learnable now, Coming soon, Needs more skill, Needs next
-- rank, Needs a specialization and Ignored, then by profession; filtered by source and by faction; the next rank's notice; and the
-- window, which is off by default and builds nothing, not even its title bar button, until turned on.
local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function Check(label, value) assert(value, label); checks = checks + 1 end

local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"):gsub("\r\n", "\n"); f:close()
    return s
end

local ALCHEMY, COOKING, MINING = 171, 185, 186
local ME = "Player-11-0001"

local features = { L = function(s) return s end, Upper = string.upper, Lower = string.lower }
_G.NaowhForever = features
assert(loadstring(Read("Core/Features.lua"), "Features"))()
Check("Recipes to Learn is off by default", features.FEATURES.professions.learnList == false)
Check("its default is read from the feature switches",
    Read("NaowhForever_Professions/Professions.lua"):find("learnList = F.learnList", 1, true) ~= nil)

local settings = {
    enabled = true, recipeFinder = true, learnList = true,
    learnTrainer = true, learnVendor = true, learnQuest = true, learnDrop = false, learnOtherFaction = false,
    learnFavor = true,
}
local learned = { [2330] = true }
local known = {}
local level = 30
local faction = "Alliance"
local store = {}
local placed
local profSlots = { 1, 2, nil, nil, 3 }
local profInfo = {
    { "Alchemy", nil, 120, 150, nil, nil, ALCHEMY },
    { "Mining", nil, 50, 75, nil, nil, MINING },
    { "Cooking", nil, 1, 75, nil, nil, COOKING },
}

local SELLER_A = { 10, "Seller", "A", 1429, 40, 50 }
local SELLER_H = { 11, "Vendeuse", "H", 1411, 40, 50 }
local FAVOR_SELLER = { 12, "Quartermaster", "A", 1433, 40, 50 }

local ns = {
    Lower = string.lower,
    L = function(s) return s end,
    GamepadStandDown = function() return false end,
    PlaceWaypoint = function(...) placed = { ... } return true end,
    RecipeData = {
        [ALCHEMY] = { skillSpell = 2259,
            ranks = { { cap = 150, skill = 50 }, { cap = 225, skill = 125 }, { cap = 300, skill = 225, level = 35 } },
            recipes = {
                { spell = 2330, item = 118, skill = 1, source = "trainer" },
                { spell = 2331, item = 2455, skill = 110, source = "trainer", cost = 100 },
                { spell = 2332, item = 2456, skill = 130, source = "trainer" },
                { spell = 2333, item = 2457, skill = 140, source = "vendor", vendors = { SELLER_A } },
                { spell = 2334, item = 2458, skill = 145, source = "vendor", vendors = { SELLER_H } },
                { spell = 2341, item = 2465, skill = 142, source = "vendor", vendors = { FAVOR_SELLER } },
                { spell = 2335, item = 2459, skill = 125, source = "drop" },
                { spell = 2336, item = 2460, skill = 200, source = "quest",
                    quests = { { id = 1, name = "Horde Only", side = "H" } } },
                { spell = 2337, item = 2461, skill = 210, source = "quest",
                    quests = { { id = 2, name = "Anyone", side = "AH" } } },
                { spell = 2338, item = 2462, skill = 100, source = "teacher" },
                { spell = 2339, item = 2463, skill = 100, source = "trainer", spec = 9999 },
            } },
        [MINING] = { skillSpell = 2575, ranks = { { cap = 150, skill = 50, level = 10 } }, recipes = {
            { spell = 2657, item = 2840, skill = 1, source = "trainer" },
        } },
        [COOKING] = { skillSpell = 2550, ranks = { { cap = 150, skill = 50 } }, recipes = {
            { spell = 2538, item = 2679, skill = 1, source = "trainer" },
            { spell = 2540, item = 2681, skill = 10, source = "unknown" },
        } },
    },
}
ns.RecipeFinder = {
    Learned = function(spell) return learned[spell] == true end,
    Skill = function(r) return r.skill end,
    NeedsSpec = function(r) return r.spec ~= nil and not known[r.spec] end,
    RivalSpec = function(r) return r.spec == 9999 and known[9998] == true end,
    FavorOnly = function(r) return r.vendors ~= nil and r.vendors[1] == FAVOR_SELLER end,
    ForMe = function(fac) return fac:find(faction == "Horde" and "H" or "A", 1, true) ~= nil end,
    Describe = function(r)
        if r.vendors then return { { text = "Sold by:", para = true }, { text = "seller", npc = r.vendors[1] } } end
        return { { text = "Trainer:", para = true } }
    end,
}
ns.ProfessionRank = { Level = function(rank) return rank.level end }
local P = {
    C = { NPC_NAME = 2, NPC_FACTION = 3, NPC_MAP = 4, NPC_X = 5, NPC_Y = 6 },
    Settings = { Get = function(key) return settings[key] end },
    CharacterData = function(key, create)
        if create then store[key] = store[key] or {} end
        return store[key]
    end,
}
ns.Professions = P

local env = setmetatable({
    NaowhForever = ns,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
    UnitGUID = function() return ME end,
    UnitLevel = function() return level end,
    GetProfessions = function() return profSlots[1], profSlots[2], profSlots[3], profSlots[4], profSlots[5] end,
    GetProfessionInfo = function(i) return unpack(profInfo[i]) end,
    C_SpellBook = { IsSpellKnown = function(spell) return known[spell] == true end },
    C_Item = { GetItemNameByID = function() return nil end },
    C_Spell = { GetSpellName = function(id) return "Spell " .. id end },
}, { __index = _G })
env._G = env

Load({ "NaowhForever_Professions/Learnable.lua" }, env)
local Learnable = P.Learnable

local function Spells(list)
    local out = {}
    for i, e in ipairs(list) do out[i] = e.r.spell end
    return table.concat(out, ",")
end

local groups, profs = Learnable.Collect()
Check("every profession with recipe data is read, in the game's order", #profs == 3
    and profs[1].id == ALCHEMY and profs[2].id == MINING and profs[3].id == COOKING)
Check("a learned recipe is left out", not Spells(groups.ready):find("2330"))
Check("one for a specialization you lack is under Needs a specialization, not Learnable now",
    not Spells(groups.ready):find("2339") and Spells(groups.spec) == "2339")
Check("Learnable now holds what your skill allows, by profession, then by skill",
    Spells(groups.ready) == "2338,2331,2657,2538")
Check("the Artisan doctor's free recipe counts as a trainer's", groups.ready[1].r.source == "teacher")
Check("Coming soon holds what is within ten points and under your cap", Spells(groups.soon) == "2332")
Check("Needs more skill holds what is further off but under your cap, Merchant's Favor recipes too",
    Spells(groups.later) == "2333,2341")
Check("Needs next rank holds what is past your cap", Spells(groups.rank) == "2337")
Check("drops are off by default, as are recipes only the other faction sells or rewards",
    not Spells(groups.rank):find("2335") and not Spells(groups.later):find("2334")
    and not Spells(groups.rank):find("2336"))
Check("a recipe with no recorded source shows only while no source is ticked",
    not Spells(groups.ready):find("2540"))
known[9999] = true
Check("knowing the specialization moves it to the group its skill puts it in",
    Spells(Learnable.Collect().ready) == "2338,2339,2331,2657,2538" and #Learnable.Collect().spec == 0)
known[9999] = nil
known[9998] = true
Check("one for a rival of the specialization you took is left out", #Learnable.Collect().spec == 0)
known[9998] = nil
local soon = groups.soon[1]
Check("an entry keeps its skill and its profession", soon.need == 130 and soon.prof.skill == 120 and soon.prof.cap == 150)

Check("a rank within ten points is noted with its skill",
    profs[1].rank and profs[1].rank.cap == 225 and not profs[1].rankReady)
Check("a rank you have the skill for is ready, or waits for its level",
    profs[2].rank and profs[2].rankReady and profs[2].rankLevel == nil)
Check("a rank further off is not noted", profs[3].rank == nil)
level = 5
profs = select(2, Learnable.Collect())
Check("a rank you are not yet level for says so", profs[2].rankLevel == 10)

settings.learnFavor = false
Check("turning Merchant's Favor off leaves out the recipes only the Favor vendors sell",
    Spells(Learnable.Collect().later) == "2333")
settings.learnFavor = true

settings.learnDrop, settings.learnOtherFaction = true, true
groups = Learnable.Collect()
Check("ticking Drop adds the drops", Spells(groups.soon):find("2335") ~= nil)
Check("Other Faction adds the other faction's vendor and quest recipes",
    Spells(groups.later):find("2334") ~= nil and Spells(groups.rank) == "2336,2337")
settings.learnTrainer, settings.learnVendor, settings.learnQuest, settings.learnDrop = false, false, false, false
groups = Learnable.Collect()
Check("with no source ticked every recipe shows, the unrecorded one too", Spells(groups.soon):find("2540") ~= nil)
settings.learnTrainer, settings.learnVendor, settings.learnQuest = true, true, true
settings.learnOtherFaction = false

Learnable.SetIgnored(2332, true)
groups = Learnable.Collect()
Check("an ignored recipe moves to Ignored, kept per character", #groups.soon == 0 and Spells(groups.ignored) == "2332"
    and store.profLearnIgnored[2332] == true and Learnable.IsIgnored(2332))
Check("an ignored entry keeps the group it would be in", groups.ignored[1].group == "soon")
Learnable.SetIgnored(2332, false)
Check("stopping ignoring puts it back", Spells(Learnable.Collect().soon) == "2332" and not Learnable.IsIgnored(2332))

Learnable.Search("  SPELL 2331 ")
groups = Learnable.Collect()
Check("the search keeps recipes whose name holds it, any case", Spells(groups.ready) == "2331" and #groups.soon == 0)
Learnable.Search("cooking")
Check("or whose profession's name does", Spells(Learnable.Collect().ready) == "2538")
Learnable.Search("")

learned[2331] = true
Check("a recipe learned since leaves the list on the next collect",
    not Spells(Learnable.Collect().ready):find("2331"))

local vendor = Learnable.Collect().later[1]
Check("clicking a recipe sets a waypoint to its nearest seller", Learnable.Waypoint(vendor)
    and placed[1] == "Seller" and placed[2] == 1429)
Check("one with nowhere on the map sets none", not Learnable.Waypoint(Learnable.Collect().soon[1]))

settings.learnList = false
Check("it is off while its switch is", not Learnable.On())
settings.learnList, settings.recipeFinder = true, false
Check("and while Unlearned Recipes is", not Learnable.On())
settings.recipeFinder = true
ns.GamepadStandDown = function() return true end
Check("and under the Gamepad interface style", not Learnable.On())
ns.GamepadStandDown = function() return false end

-- The window file: nothing is made while it is off, the button once it is on.
local made, buttons, hooks = 0, 0, {}
local function Stub()
    local frame = {}
    return setmetatable(frame, { __index = function() return function() return frame end end })
end
local win = Stub()
local uiEnv = setmetatable({
    NaowhForever = {
        L = function(s) return s end,
        THEME = { muted = {}, accent = {}, fg = {} },
        Shared = { Parts = {}, View = {} },
        Professions = {
            Settings = { Get = function(key) return settings[key] end, OnChange = function() end },
            State = { frame = win },
            Style = { READY_RGB = {}, RANK_RGB = {}, GOLD_RGB = {} },
            Learnable = Learnable,
            TitleButtons = { Add = function() end },
            Text = { Hex = function() return "" end },
            Window = { Render = function() end },
            Book = { Render = function() end },
        },
        Button = function() buttons = buttons + 1 return Stub() end,
        Tooltip = function() end,
    },
    CreateFrame = function() made = made + 1 return Stub() end,
    hooksecurefunc = function(t, key, fn)
        local old = t[key]
        hooks[#hooks + 1] = key
        t[key] = function(...) old(...); fn(...) end
    end,
}, { __index = _G })
uiEnv._G = uiEnv
local UP = uiEnv.NaowhForever.Professions
settings.learnList = false
Load({ "NaowhForever_Professions/UI/LearnableWindow.lua" }, uiEnv)
UP.Window.Render()
UP.Book.Render()
Check("off, loading and drawing the profession window makes no frame or button", made == 0 and buttons == 0)
settings.learnList = true
UP.Book.Render()
UP.Window.Render()
Check("on, the overview and the recipe window get one To Learn button", buttons == 1 and made == 0)

print(("test-profession-learnable: %d checks passed"):format(checks))
