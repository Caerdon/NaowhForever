-- RaidList.lua: the raid shopping list: the consumables this character wants for raid night, counted in bags and bank, and when its window opens on its own.
local ns = _G.NaowhForever

local RT = ns.RaidTools
local S = RT.Settings

local FLASKS = { 13510, 13511, 13512, 13513, 274273, 274274, 274275, 274276 }
local FOOD = { 20452, 13928, 287974, 21023, 18254, 13931, 13810, 13813, 12218, 18045, 287973, 13934, 12216 }
local STONES = { 23122, 18262, 12404, 7964, 2871, 2863, 2862, 12643, 7965, 3241, 3240, 3239 }
local LINES = {
    flask = { name = "Flask", items = FLASKS },
    healing = { name = "Major Healing Potion", items = { 13446, 223913 } },
    mana = { name = "Major Mana Potion", items = { 13444, 282013 } },
    freeAction = { name = "Free Action Potion", items = { 5634, 287976 } },
    fireProtection = { item = 13457 },
    food = { name = "Buff Food", items = FOOD },
    agility = { name = "Agility Elixir", items = { 13452, 9187, 8949, 3390, 2457 } },
    strength = { name = "Strength Elixir", items = { 250351, 250349, 13453, 9206, 3391, 2454 } },
    attackPower = { name = "Attack Power Elixir", items = { 12820, 246948 } },
    health = { name = "Health Elixir", items = { 250335, 250334, 3825, 2458 } },
    armor = { name = "Armor Elixir", items = { 13445, 8951, 3389, 5997 } },
    spell = { name = "Spell Damage Elixir", items = { 13454, 9155, 217398, 250342, 247754 } },
    shadow = { name = "Shadow Power Elixir", items = { 9264 } },
    fire = { name = "Fire Power Elixir", items = { 6373 } },
    frost = { name = "Frost Power Elixir", items = { 17708 } },
    nature = { name = "Nature Power Elixir", items = { 250343 } },
    mageblood = { name = "Mageblood", items = { 250341, 20007, 250340, 250339 } },
    healingElixir = { name = "Healing Elixir", items = { 250333, 250332, 250331, 250330 } },
    intellect = { name = "Intellect Elixir", items = { 250337, 250354, 13447, 9179, 250353, 3383 } },
    agilityScroll = { name = "Scroll of Agility", items = { 3012, 1477, 4425, 10309 } },
    strengthScroll = { name = "Scroll of Strength", items = { 954, 2289, 4426, 10310 } },
    protectionScroll = { name = "Scroll of Protection", items = { 3013, 1478, 4421, 10305 } },
    intellectScroll = { name = "Scroll of Intellect", items = { 955, 2290, 4419, 10308 } },
    stones = { name = "Sharpening Stone or Weightstone", items = STONES },
    wizardOil = { name = "Wizard Oil", items = { 20749, 20750, 20746, 20744, 23123, 287979 } },
    manaOil = { name = "Mana Oil", items = { 20748, 20747, 20745 } },
}
local COMMON = { "flask", "healing", "mana", "freeAction", "fireProtection", "food" }
local BY_ROLE = {
    agility = { "agility", "attackPower", "agilityScroll", "stones" },
    strength = { "strength", "agility", "attackPower", "strengthScroll", "stones" },
    tank = { "health", "armor", "agility", "protectionScroll", "stones" },
    caster = { "spell", "intellectScroll", "wizardOil" },
    healer = { "mageblood", "healingElixir", "intellect", "intellectScroll", "manaOil" },
}
local SCHOOL = { MAGE = { [2] = "fire", [3] = "frost" }, WARLOCK = { "shadow", "shadow", "shadow" },
    PRIEST = { [3] = "shadow" }, DRUID = { "nature" }, SHAMAN = { "nature" } }
local CASTER_CLASS = { MAGE = true, WARLOCK = true }
local CASTER_TREE = { DRUID = 1, SHAMAN = 1, PRIEST = 3 }
local HEALER_TREE = { PALADIN = { true }, PRIEST = { true, true }, DRUID = { [3] = true }, SHAMAN = { [3] = true } }
local TANK_TREE = { WARRIOR = 3, PALADIN = 2 }
local AGILITY_CLASS = { ROGUE = true, HUNTER = true, DRUID = true }
local NO_WEAPON_BUFF = { HUNTER = true }

local events
local inRaid, resting = false, false

local RaidList = {
    OPEN = { { raid = "When I Join a Raid", city = "When I Enter a City or Town", command = "Only with /nf raidlist" },
        { "raid", "city", "command" } },
}
RT.RaidList = RaidList

function RaidList.On()
    return RT.On() and S.Get("raidList") == true
end

local function Role(class, tree)
    if (tree and TANK_TREE[class] == tree) or UnitGroupRolesAssigned("player") == "TANK" then return "tank" end
    if tree and HEALER_TREE[class] and HEALER_TREE[class][tree] then return "healer" end
    if CASTER_CLASS[class] or (tree and CASTER_TREE[class] == tree) then return "caster" end
    if AGILITY_CLASS[class] then return "agility" end
    return "strength"
end

local function Preset()
    local _, class = UnitClass("player")
    local tree = RT.TalentTree()
    local role = Role(class, tree)
    local keys = {}
    for _, key in ipairs(COMMON) do keys[#keys + 1] = key end
    for _, key in ipairs(BY_ROLE[role]) do
        if not (NO_WEAPON_BUFF[class] and key == "stones") then keys[#keys + 1] = key end
    end
    local school = role == "caster" and tree and SCHOOL[class] and SCHOOL[class][tree]
    if school then table.insert(keys, #COMMON + 2, school) end
    local mana = ns.UsesMana()
    local list = {}
    for _, key in ipairs(keys) do
        local line = LINES[key]
        if key ~= "mana" or mana then
            list[#list + 1] = { name = line.name, item = line.item, items = line.items }
        end
    end
    return list
end

local function Char(save)
    local lists = RT.Data().raidLists
    local key = ns.CharKey(lists)
    local list = lists[key]
    if not list then
        list = { entries = Preset() }
        -- Talents can be unreadable early in a login; a preset built then is kept only once it is edited.
        if save or RT.TalentTree() then lists[key] = list end
    end
    return list
end

function RaidList.Entries()
    return Char().entries
end

function RaidList.ResetToPreset()
    Char(true).entries = Preset()
    RT.Fire("RaidListChanged")
end

function RaidList.Items(entry)
    return entry.items or { entry.item }
end

function RaidList.Count(entry)
    local count = 0
    for _, id in ipairs(RaidList.Items(entry)) do count = count + C_Item.GetItemCount(id, true) end
    return count
end

function RaidList.Add(id)
    local list = Char(true).entries
    for _, entry in ipairs(list) do
        if entry.item == id then return end
    end
    list[#list + 1] = { item = id }
    RT.Fire("RaidListChanged")
end

function RaidList.Remove(index)
    table.remove(Char(true).entries, index)
    RT.Fire("RaidListChanged")
end

local function OnRoster()
    local now = IsInRaid()
    if now and not inRaid then RaidList.Show() end
    inRaid = now
end

local function OnResting()
    local now = IsResting()
    if now and not resting then RaidList.Show() end
    resting = now
end

local function OnEvent(_, event)
    if event == "GROUP_ROSTER_UPDATE" then OnRoster() else OnResting() end
end

local function Apply()
    if S.Get("raidListOpen") == "time" then return S.Set("raidListOpen", "raid") end
    if events then events:UnregisterAllEvents() end
    if not RaidList.On() then return end
    local open = S.Get("raidListOpen")
    if (open == "raid" or open == "city") and not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    if open == "raid" then
        inRaid = IsInRaid()
        events:RegisterEvent("GROUP_ROSTER_UPDATE")
    elseif open == "city" then
        resting = IsResting()
        events:RegisterEvent("PLAYER_UPDATE_RESTING")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
    end
end

local function OnSet(key)
    if key == "enabled" or key:find("^raidList") then Apply() end
end

hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
