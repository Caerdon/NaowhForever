-- RaidList.lua: the raid shopping lists: each character's named lists of the consumables it wants and how many of each, counted in bags, bank and mail, shared as a string, and when its window opens on its own.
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
local SHARE_PREFIX, SHARE_VERSION = "!NFRL1!", 1
local SHARE_PATTERN = "^%s*" .. SHARE_PREFIX:gsub("!", "%%!") .. "(%S+)%s*$"
local SHARE_LIMITS = { maxChars = 20000, maxBytes = 65536, maxDepth = 4, maxValues = 2000 }
local MAX_ENTRIES, MAX_ITEMS, NAME_MAX = 100, 20, 60
local MAX_ID, MAX_NEED = 2 ^ 31, 9999
local MAX_LISTS, LIST_NAME_MAX = 10, 30
local FIRST_LIST, SHARED_LIST = "Raid Night", "Shared List"

local events
local inRaid, resting = false, false

local RaidList = {
    LIST_NAME_MAX = LIST_NAME_MAX,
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
    local char = lists[key]
    if not char then
        char = { lists = { { name = FIRST_LIST, entries = Preset() } }, current = 1 }
        -- Talents can be unreadable early in a login; a preset built then is kept only once it is edited.
        if save or RT.TalentTree() then lists[key] = char end
    elseif char.entries then
        char.lists, char.current, char.entries = { { name = FIRST_LIST, entries = char.entries } }, 1, nil
    end
    return char
end

local function Current(save)
    local char = Char(save)
    return char.lists[char.current]
end

function RaidList.Entries()
    return Current().entries
end

function RaidList.Lists()
    local char = Char()
    return char.lists, char.current
end

function RaidList.ReadName(text)
    local name = ns.Shared.Decode.Text(text, LIST_NAME_MAX)
    if name and name ~= "" then return name end
end

function RaidList.Find(name)
    for index, list in ipairs(Char().lists) do
        if list.name:lower() == name:lower() then return index end
    end
end

function RaidList.Pick(index)
    Char(true).current = index
    RT.Fire("RaidListChanged")
end

function RaidList.New(name, entries)
    local char = Char(true)
    if #char.lists >= MAX_LISTS then return false end
    char.lists[#char.lists + 1] = { name = name, entries = entries or Preset() }
    char.current = #char.lists
    RT.Fire("RaidListChanged")
    return true
end

function RaidList.Rename(index, name)
    Char(true).lists[index].name = name
    RT.Fire("RaidListChanged")
end

function RaidList.Delete(index)
    local char = Char(true)
    if #char.lists == 1 then return end
    table.remove(char.lists, index)
    if char.current > index then char.current = char.current - 1 end
    char.current = math.min(char.current, #char.lists)
    RT.Fire("RaidListChanged")
end

function RaidList.ResetToPreset()
    Current(true).entries = Preset()
    RT.Fire("RaidListChanged")
end

function RaidList.Items(entry)
    return entry.items or { entry.item }
end

function RaidList.Need(entry)
    return entry.need or 1
end

function RaidList.ReadNeed(value)
    local need = tonumber(value)
    if need and need >= 1 and need <= MAX_NEED and need == math.floor(need) then return need end
end

function RaidList.Mail()
    return Char().mail
end

function RaidList.Count(entry, mail)
    local bags, bank, mailed = 0, 0, 0
    for _, id in ipairs(RaidList.Items(entry)) do
        local carried = C_Item.GetItemCount(id)
        bags = bags + carried
        bank = bank + C_Item.GetItemCount(id, true) - carried
        mailed = mailed + (mail and mail[id] or 0)
    end
    return bags, bank, mailed
end

function RaidList.Add(id, need)
    local list = Current(true).entries
    for _, entry in ipairs(list) do
        if entry.item == id then
            entry.need = need
            return RT.Fire("RaidListChanged")
        end
    end
    if #list >= MAX_ENTRIES then return RT.Print(ns.L("Raid List is full. Remove an item first.")) end
    list[#list + 1] = { item = id, need = need }
    RT.Fire("RaidListChanged")
end

function RaidList.SetNeed(entry, need)
    entry.need = need
    RT.Fire("RaidListChanged")
end

function RaidList.Remove(index)
    table.remove(Current(true).entries, index)
    RT.Fire("RaidListChanged")
end

function RaidList.Move(from, to)
    local list = Current(true).entries
    if from == to or not list[from] or not list[to] then return end
    table.insert(list, to, table.remove(list, from))
    RT.Fire("RaidListChanged")
end

function RaidList.Encode()
    local entries = {}
    local list = Current()
    for i, entry in ipairs(list.entries) do
        entries[i] = { name = entry.name, item = entry.item, items = entry.items, need = entry.need }
    end
    local LS, LD = LibStub("LibSerialize"), LibStub("LibDeflate")
    local data = { v = SHARE_VERSION, name = list.name, entries = entries }
    return SHARE_PREFIX .. LD:EncodeForPrint(LD:CompressDeflate(LS:Serialize(data)))
end

local function ValidID(id)
    return type(id) == "number" and id > 0 and id < MAX_ID and id == math.floor(id)
end

local function ReadEntry(data)
    if type(data) ~= "table" then return end
    local entry = { need = RaidList.ReadNeed(data.need), name = ns.Shared.Decode.Text(data.name, NAME_MAX) }
    if entry.name == "" then entry.name = nil end
    if type(data.items) == "table" then
        local items, seen = {}, {}
        for i = 1, math.min(#data.items, MAX_ITEMS) do
            local id = data.items[i]
            if ValidID(id) and not seen[id] then
                items[#items + 1] = id
                seen[id] = true
            end
        end
        if not (items[1] and entry.name) then return end
        entry.items = items
    elseif ValidID(data.item) then
        entry.item = data.item
    else
        return
    end
    return entry
end

function RaidList.Decode(text)
    local body = type(text) == "string" and text:match(SHARE_PATTERN)
    local data = body and ns.Shared.Decode.String(body, SHARE_LIMITS)
    if type(data) ~= "table" or data.v ~= SHARE_VERSION or type(data.entries) ~= "table" then return end
    local entries = {}
    for i = 1, math.min(#data.entries, MAX_ENTRIES) do
        entries[#entries + 1] = ReadEntry(data.entries[i])
    end
    if entries[1] then return entries, RaidList.ReadName(data.name) or SHARED_LIST end
end

function RaidList.Store(name, entries)
    local index = RaidList.Find(name)
    if not index then return RaidList.New(name, entries) end
    local char = Char(true)
    char.lists[index].entries, char.current = entries, index
    RT.Fire("RaidListChanged")
    return true
end

local function ScanMail()
    local mail = {}
    for index = 1, GetInboxNumItems() do
        for attachment = 1, ATTACHMENTS_MAX_RECEIVE do
            local _, id, _, count = GetInboxItem(index, attachment)
            if id then mail[id] = (mail[id] or 0) + count end
        end
    end
    Char(true).mail = mail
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
    if event == "MAIL_INBOX_UPDATE" then
        ScanMail()
    elseif event == "GROUP_ROSTER_UPDATE" then
        OnRoster()
    else
        OnResting()
    end
end

local function Apply()
    if S.Get("raidListOpen") == "time" then return S.Set("raidListOpen", "raid") end
    if events then events:UnregisterAllEvents() end
    if not RaidList.On() then return end
    local open, stored = S.Get("raidListOpen"), S.Get("raidListStored")
    if (open == "raid" or open == "city" or stored) and not events then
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
    if stored then events:RegisterEvent("MAIL_INBOX_UPDATE") end
end

local function OnSet(key)
    if key == "enabled" or key:find("^raidList") then Apply() end
end

hooksecurefunc(S, "Set", OnSet)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)
