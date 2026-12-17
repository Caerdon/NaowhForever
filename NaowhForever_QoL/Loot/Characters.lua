-- Characters.lua: what each of your characters was like when last played, kept for the Characters window (ns.Characters).
local ns = _G.NaowhForever

local GetContainerNumSlots = C_Container.GetContainerNumSlots
local GetContainerNumFreeSlots = C_Container.GetContainerNumFreeSlots
local GetFactionDataByID = C_Reputation.GetFactionDataByID

local S = ns.QoLSettings

local STORE = "characters"
local NAME = "^[^-]+"
local REALM_JOIN = "-"
local FACTION_KEY = "^f:(%d+)$"
local FIRST_SLOT, LAST_SLOT = 1, 19
local SHIRT, TABARD = 4, 19
local REST_SECONDS = 28800
local REST_SHARE = 0.05
local REST_AWAY = 0.25
local REST_CAP = 1.5
local SETTLE = 1
local EVENTS = { "UPDATE_INSTANCE_INFO", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_MONEY", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION",
    "PLAYER_UPDATE_RESTING", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED",
    "TRADE_SKILL_LIST_UPDATE", "UPDATE_FACTION", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }
local READS = {
    PLAYER_ENTERING_WORLD = "all", PLAYER_LOGOUT = "xp", PLAYER_MONEY = "money", PLAYER_XP_UPDATE = "xp",
    UPDATE_EXHAUSTION = "xp", PLAYER_UPDATE_RESTING = "xp", PLAYER_LEVEL_UP = "xp", PLAYER_EQUIPMENT_CHANGED = "gear",
    SKILL_LINES_CHANGED = "profs", TRADE_SKILL_LIST_UPDATE = "cooldowns", UPDATE_FACTION = "reps",
    BAG_UPDATE_DELAYED = "bags",
}

local events, bankOpen
local pending = {}
local list = {}

local Characters = {}
ns.Characters = Characters

local function On()
    return S.Get("enabled") and (S.Get("characters") or S.Get("taskList"))
end

local function Mine()
    return ns.Shared.CharacterData(STORE, true)
end

local function Emptied(c, key)
    local t = c[key]
    if type(t) ~= "table" then
        t = {}
        c[key] = t
    end
    return wipe(t)
end

local function ReadXP(c)
    c.level = UnitLevel("player")
    c.xp, c.xpMax = UnitXP("player"), UnitXPMax("player")
    c.rested, c.resting = GetXPExhaustion() or 0, IsResting() == true
    c.maxed = c.level >= GetMaxPlayerLevel() or nil
    c.seen = time()
end

local function ReadMoney(c)
    c.money = GetMoney()
end

local function ReadGear(c)
    local gear = Emptied(c, "gear")
    for slot = FIRST_SLOT, LAST_SLOT do
        if slot ~= SHIRT and slot ~= TABARD then gear[slot] = GetInventoryItemLink("player", slot) end
    end
    local _, equipped = GetAverageItemLevel()
    c.ilvl = equipped and math.floor(equipped + 0.5) or nil
    if c.ilvl then c.bestEquipped = math.max(c.ilvl, c.bestEquipped or 0) end
end

local function AddProfessions(profs, ...)
    for i = 1, select("#", ...) do
        local index = select(i, ...)
        if index then
            local name, icon, rank, max = GetProfessionInfo(index)
            if name then profs[#profs + 1] = { name = name, icon = icon, rank = rank, max = max } end
        end
    end
end

local function ReadProfessions(c)
    AddProfessions(Emptied(c, "profs"), GetProfessions())
end

local function OwnList()
    return C_TradeSkillUI.IsTradeSkillReady() and not (C_TradeSkillUI.IsTradeSkillLinked() or C_TradeSkillUI.IsTradeSkillGuild()
        or C_TradeSkillUI.IsNPCCrafting())
end

local function ReadCooldowns(c)
    local recipes = ns.Professions and ns.Professions.CooldownRecipes
    if not (recipes and OwnList()) then return end
    c.cooldowns = c.cooldowns or {}
    local now = time()
    for recipeID in pairs(recipes) do
        local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
        if info and info.learned then
            local ok, left = pcall(C_TradeSkillUI.GetRecipeCooldown, recipeID)
            if ok then c.cooldowns[recipeID] = { name = info.name, ready = now + math.floor(left or 0), read = now } end
        end
    end
end

local function AddRep(reps, id)
    local data = id and GetFactionDataByID(id)
    if not (data and data.name and data.reaction) then return end
    local low = data.currentReactionThreshold or 0
    reps[id] = { name = data.name, reaction = data.reaction, value = (data.currentStanding or low) - low,
        span = math.max(1, (data.nextReactionThreshold or low + 1) - low) }
end

local function ReadReps(c)
    local reps = Emptied(c, "reps")
    local watched = C_Reputation.GetWatchedFactionData()
    AddRep(reps, watched and watched.factionID)
    for _, key in ipairs(S.Get("watchListItems") or {}) do AddRep(reps, tonumber(key:match(FACTION_KEY))) end
end

local function Slots(first, last)
    local free, total = 0, 0
    for bag = first, last do
        total = total + GetContainerNumSlots(bag)
        free = free + (GetContainerNumFreeSlots(bag) or 0)
    end
    return free, total
end

local function ReadBags(c)
    c.bagsFree, c.bagsTotal = Slots(BACKPACK_CONTAINER, NUM_TOTAL_EQUIPPED_BAG_SLOTS)
    if bankOpen then
        c.bankFree, c.bankTotal = Slots(Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_9)
    end
end

local READERS = { xp = ReadXP, money = ReadMoney, gear = ReadGear, profs = ReadProfessions, cooldowns = ReadCooldowns,
    reps = ReadReps, bags = ReadBags }

local function ReadAll(c)
    c.guid, c.name = UnitGUID("player"), GetUnitName("player", true):match(NAME)
    c.realm, c.faction = ns.RealmName(), UnitFactionGroup("player")
    c.class, c.race = select(2, UnitClass("player")), select(2, UnitRace("player"))
    for _, read in pairs(READERS) do read(c) end
end

local function Flush()
    local c = Mine()
    if not (c and On()) then return wipe(pending) end
    if pending.all then
        ReadAll(c)
    else
        for what in pairs(pending) do READERS[what](c) end
    end
    local updateHome = pending.all or pending.cooldowns
    wipe(pending)
    if Characters.onChange then Characters.onChange() end
    if Characters.dashboardChanged then Characters.dashboardChanged() end
    if updateHome and Characters.homeChanged then Characters.homeChanged() end
    if ns.TaskListRefresh then ns.TaskListRefresh() end
end

local function ReadLocks()
    local c = Mine()
    if not c then return end
    local now = time()
    local locks = Emptied(c, "locks")
    for i = 1, GetNumSavedInstances() do
        local name, _, reset, _, locked, extended, _, _, _, _, total, done = GetSavedInstanceInfo(i)
        if name and (locked or extended) and reset and reset > 0 then
            locks[#locks + 1] = { name = name, expires = now + reset, total = total, done = done }
        end
    end
    c.locksAt = now
    if Characters.dashboardChanged then Characters.dashboardChanged() end
end

local function OnEvent(_, event)
    if event == "UPDATE_INSTANCE_INFO" then return ReadLocks() end
    if event == "PLAYER_ENTERING_WORLD" and S.Get("characters") and RequestRaidInfo then RequestRaidInfo() end
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        event = "BAG_UPDATE_DELAYED"
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = nil
        return
    end
    local what = READS[event]
    if event == "PLAYER_LOGOUT" then
        pending[what] = true
        return Flush()
    end
    local waiting = next(pending) ~= nil
    pending[what] = true
    if not waiting then C_Timer.After(SETTLE, Flush) end
end

local function Apply()
    if not On() then
        if events then events:UnregisterAllEvents() end
        bankOpen = nil
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    for _, event in ipairs(EVENTS) do events:RegisterEvent(event) end
    if IsLoggedIn() then OnEvent(events, "PLAYER_ENTERING_WORLD") end
end

function Characters.On()
    return On() == true
end

local function ByRealmThenLevel(a, b)
    if a.realm ~= b.realm then return (a.realm or "") < (b.realm or "") end
    if a.level ~= b.level then return (a.level or 0) > (b.level or 0) end
    return a.name < b.name
end

function Characters.List()
    wipe(list)
    local all = ns.AccountSettings()[STORE]
    if type(all) ~= "table" then return list end
    for _, c in pairs(all) do
        if type(c) == "table" and c.name then list[#list + 1] = c end
    end
    table.sort(list, ByRealmThenLevel)
    return list
end

function Characters.Rested(c, now)
    if c.maxed or not (c.xpMax and c.xpMax > 0) then return nil end
    local away = math.max(0, (now or time()) - (c.seen or now or 0))
    local gained = away / REST_SECONDS * REST_SHARE * c.xpMax * (c.resting and 1 or REST_AWAY)
    return math.min(REST_CAP * c.xpMax, (c.rested or 0) + gained) / c.xpMax
end

local function Forgotten()
    if Characters.onChange then Characters.onChange() end
    if Characters.dashboardChanged then Characters.dashboardChanged() end
    if Characters.homeChanged then Characters.homeChanged() end
end

function Characters.Forget(realmKey, name)
    local all = ns.AccountSettings()[STORE]
    if type(all) ~= "table" then return end
    for guid, c in pairs(all) do
        if type(c) == "table" and c.name == name and (c.realm or "") .. REALM_JOIN .. (c.faction or "") == realmKey then
            all[guid] = nil
        end
    end
    Forgotten()
end

function Characters.ForgetGUID(guid)
    local all = ns.AccountSettings()[STORE]
    if type(all) == "table" then all[guid] = nil end
    Forgotten()
end

S.OnChange(function(key)
    if key == "enabled" or key == "characters" or key == "taskList" then Apply() end
end)
ns.OnApply(Apply)
