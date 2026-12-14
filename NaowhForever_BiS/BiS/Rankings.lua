-- Rankings.lua: rankings, the drops, crafts and class quest rewards your class can use, sources and Run Next (B.Rankings).
local ns = _G.NaowhForever

local B = ns.BiS
local C = B.C
local Items = ns.Shared.Items
local Fits, Wearing = Items.Fits, Items.Wearing
local SW = ns.StatWeights

local OFF_HAND = C.OFF_HAND
local FACT_CLASS, FACT_ITEM_LEVEL, FACT_REQUIRED, FACT_QUALITY = 1, 3, 4, 5
local FACT_SOURCE, QUEST_CLASSES, QUEST_ID = 6, 7, 8
local INFO_MIN_LEVEL = 5
local INFO_CLASS = 6
local WEAPON, ARMOR = 2, 4
local MIN_QUALITY = 2
local NEAR_LEVELS = 10
local TRASH_CHANCE = -1
local RUN_NEXT_MAX = 3
local SOURCE_SEP = " \194\183 "
local PLACE_PATTERN = "^(.*)" .. SOURCE_SEP .. "(.+)$"
local TEXT_TRASH = ns.L("Trash drop")
local WORLD_DROP = "World drop"
local NOT_A_PLACE = { Crafted = true, Quest = true, ["Quest (Horde)"] = true, ["Quest (Alliance)"] = true,
    ["Quest Reward"] = true, [WORLD_DROP] = true, Reputation = true }
local OTHER_SIDE_QUEST = { Alliance = "Quest (Horde)", Horde = "Quest (Alliance)" }
local OTHER_SIDE_TAG = { Alliance = " (Horde)", Horde = " (Alliance)" }
local OTHER_PVP_VENDOR = { Alliance = "Horde PvP vendor", Horde = "Alliance PvP vendor" }
local PVP_PLACES = { ["PvP Rank"] = true, ["Alterac Valley"] = true }
local PVP_VENDOR = "PvP vendor"
local PVP_TAB = "pvp"
local FACTION_TABS = { "reputation", PVP_TAB }
local BIS_QUEST_ID, BIS_QUEST_SIDE = 1, 4
local QUEST_SIDES = { A = "Alliance", H = "Horde" }
local VIA_DETAIL = { quest = true, recipe = true }
local EMPTY = {}

local classSpecs
local factionSide
local questSide
local rankPos = {}
local drops, dropIDs
local craftIDs, questIDs, worldIDs
local dropDungeon = {}
local places, details = {}, {}
local nextPlaces, byName, placePool = {}, {}, {}
local routePlaces, routeByName, routePool, routeAt, routePicks = {}, {}, {}, {}, {}
local skillNeeded = {}
local professions, needsSkill
local R = {}

local function ByRank(a, b)
    local pa, pb = rankPos[a] or math.huge, rankPos[b] or math.huge
    if pa ~= pb then return pa < pb end
    return a < b
end

local function Facts(itemID)
    return ns.Shared.ItemFacts[itemID] or ns.BiSCrafts[itemID] or ns.BiSClassQuests[itemID] or ns.BiSWorldDrops[itemID]
end

local function ByLevel(a, b)
    local fa, fb = Facts(a), Facts(b)
    if fa[FACT_REQUIRED] ~= fb[FACT_REQUIRED] then return fa[FACT_REQUIRED] > fb[FACT_REQUIRED] end
    if fa[FACT_ITEM_LEVEL] ~= fb[FACT_ITEM_LEVEL] then return fa[FACT_ITEM_LEVEL] > fb[FACT_ITEM_LEVEL] end
    return a < b
end

local function ByGain(a, b)
    if a.gain ~= b.gain then return a.gain > b.gain end
    if a.bis ~= b.bis then return a.bis > b.bis end
    return a.name < b.name
end

local function AddBossLoot(dungeon, boss, best, notYet)
    local who = (boss.trash and TEXT_TRASH or boss.name) .. SOURCE_SEP .. dungeon.english
    for i, id in ipairs(boss.loot or EMPTY) do
        local chance = boss.trash and TRASH_CHANCE or boss.chance and boss.chance[i] or 0
        if not notYet[id] then
            if not drops[id] then dropIDs[#dropIDs + 1] = id end
            if not drops[id] or chance > best[id] then
                drops[id], best[id], dropDungeon[id] = who, chance, dungeon
            end
        end
    end
end

local function Drops()
    if drops then return drops end
    local J = ns.Journal
    if not (J and J.Dungeons) then return EMPTY end
    drops, dropIDs = {}, {}
    local best, notYet = {}, J.NotYet or EMPTY
    for _, dungeon in ipairs(J.Dungeons()) do
        for _, wing in ipairs(dungeon.wings) do
            for _, boss in ipairs(wing.bosses) do AddBossLoot(dungeon, boss, best, notYet) end
        end
    end
    local sources, kept = ns.BiSData.sources, {}
    for _, id in ipairs(dropIDs) do
        if best[id] == 0 and sources[id] == WORLD_DROP then
            drops[id], dropDungeon[id] = nil, nil
        else
            kept[#kept + 1] = id
        end
    end
    dropIDs = kept
    return drops
end

local function IsGear(item)
    local class = item[FACT_CLASS]
    return (class == WEAPON or class == ARMOR) and item[FACT_QUALITY] >= MIN_QUALITY
end

local function Wieldable(itemClass, slot)
    return not (slot == OFF_HAND and itemClass == WEAPON and not SW.CanDualWield())
end

local function Near(id, item, level, near)
    return not near or math.abs((ns.BiSQuestLevels[id] or item[FACT_REQUIRED]) - level) <= NEAR_LEVELS
end

local function Owned(slot, id)
    return Wearing(slot, id) or Items.Owned(id)
end

local function Counted(slot, idle)
    return not (slot == OFF_HAND and idle)
end

local function Place(source)
    local place = places[source]
    if not place then
        local detail
        detail, place = source:match(PLACE_PATTERN)
        place = place or source
        places[source], details[source] = place, detail or false
    end
    return place, details[source] or nil
end

local function PlaceOf(id)
    local source = id and ns.BiSSource(id)
    if not source then return nil end
    local name, detail = Place(source)
    if not NOT_A_PLACE[name] then return name, nil end
    local kind, target = B.Sources.Of(id)
    if kind == "faction" then return target.name, kind end
    if VIA_DETAIL[kind] and detail then return detail, kind end
    return nil
end

local function NewPlace(found, names, pool, name, kind, id)
    local place = pool[#found + 1] or { slots = {}, ids = {}, ranks = {} }
    pool[#found + 1] = place
    place.name, place.bis, place.items, place.gain, place.mask, place.key = name, 0, 0, 0, 0, 0
    place.level = math.huge
    place.kind, place.via = kind, kind and id or nil
    wipe(place.slots)
    wipe(place.ids)
    wipe(place.ranks)
    names[name] = place
    found[#found + 1] = place
    return place
end

local function AddToPlace(place, slot, id, rank, gains)
    local n = place.items + 1
    place.items = n
    place.slots[n], place.ids[n], place.ranks[n] = slot, id, rank
    if rank == 1 then
        place.bis = place.bis + 1
        place.gain = place.gain + (gains and gains[slot] or 0)
    end
    place.mask = place.mask + 2 ^ slot
    place.key = place.key + id * slot * rank
end

local function ByRoute(a, b)
    local ra, rb = routeAt[a.name] or math.huge, routeAt[b.name] or math.huge
    if ra ~= rb then return ra < rb end
    if a.level ~= b.level then return a.level < b.level end
    return a.name < b.name
end

B.Rankings = R
R.Usable = Items.ClassCanUse

function R.ClassSpecs()
    if not classSpecs then
        classSpecs = {}
        local class = SW.Class()
        for _, spec in ipairs(ns.BiSData.specs) do
            if spec.class == class then classSpecs[#classSpecs + 1] = spec end
        end
    end
    return classSpecs
end

SW.OnPlan(function()
    classSpecs, questIDs = nil, nil
end)

function R.Ranking(key, slot)
    for _, spec in ipairs(ns.BiSData.specs) do
        if spec.key == key then return spec.slots[slot] end
    end
    local spec = R.ClassSpecs()[1]
    return spec and spec.slots[slot]
end

function R.LevelPicks(key, level)
    local levels = ns.BiSLeveling.specs[key]
    local sides = levels and levels[level]
    return sides and sides[SW.Faction()]
end

function R.Ranked(set, order)
    wipe(rankPos)
    order = order or EMPTY
    for i = #order, 1, -1 do rankPos[order[i]] = i end
    local ids = {}
    for id in pairs(set) do ids[#ids + 1] = id end
    table.sort(ids, ByRank)
    return ids
end

local function OtherSide(itemID)
    local seller = ns.BiSOtherSide[SW.Faction()]
    return seller and seller[itemID]
end

local function FactionSide(itemID)
    if not factionSide then
        local J = ns.Journal
        if not (J and J.Factions) then return nil end
        factionSide = {}
        for _, tab in ipairs(FACTION_TABS) do
            for _, faction in ipairs(J.Factions(tab)) do
                local side = faction.side or false
                for _, tier in ipairs(faction.tiers) do
                    for _, id in ipairs(tier.items) do
                        if factionSide[id] == nil then
                            factionSide[id] = side
                        elseif factionSide[id] ~= side then
                            factionSide[id] = false
                        end
                    end
                end
            end
        end
    end
    return factionSide[itemID]
end

local function QuestSide(itemID)
    if not questSide then
        local J = ns.Journal
        if not (J and J.BiSQuestData) then return nil end
        questSide = {}
        for _, quest in ipairs(J.BiSQuestData.quests) do
            local side = QUEST_SIDES[quest[BIS_QUEST_SIDE]] or false
            for _, id in ipairs(J.BiSQuestRewards[quest[BIS_QUEST_ID]]) do
                if questSide[id] == nil then
                    questSide[id] = side
                elseif questSide[id] ~= side then
                    questSide[id] = false
                end
            end
        end
    end
    return questSide[itemID]
end

function R.OtherSide(itemID)
    local faction = SW.Faction()
    local place, detail = Place(ns.BiSSource(itemID) or WORLD_DROP)
    local tag = OTHER_SIDE_TAG[faction]
    if place:sub(-#tag) == tag or detail == OTHER_PVP_VENDOR[faction] then return true end
    local seller = ns.BiSSellerSide[itemID]
    if seller and seller ~= faction and not OtherSide(itemID) then return true end
    local side = FactionSide(itemID)
    if side and side ~= faction then return true end
    side = QuestSide(itemID)
    if not side or side == faction then return false end
    return not (seller or Drops()[itemID] or ns.BiSCrafts[itemID] or ns.BiSWorldDrops[itemID])
end

function R.OtherClassQuest(itemID)
    local quest = ns.BiSClassQuests[itemID]
    if not quest then return false end
    local classBit = 2 ^ (SW.ClassID() - 1)
    return math.floor(quest[QUEST_CLASSES] / classBit) % 2 == 0
end

function R.PvP(itemID)
    local place, detail = Place(ns.BiSSource(itemID) or WORLD_DROP)
    if PVP_PLACES[place] or detail and detail:find(PVP_VENDOR, 1, true) then return true end
    local kind, target = B.Sources.Of(itemID)
    return kind == "faction" and target.tab == PVP_TAB
end

local function SkillNeeded(itemID)
    local need = skillNeeded[itemID]
    if need ~= nil then return need end
    if not C_Item.IsItemDataCachedByID(itemID) then
        C_Item.RequestLoadItemDataByID(itemID)
        return false
    end
    needsSkill = needsSkill or "^" .. ITEM_MIN_SKILL:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
        :gsub("%%%%s", "(.+)"):gsub("%%%%d", "%%d+") .. "$"
    need = false
    local data = C_TooltipInfo.GetItemByID(itemID)
    for _, line in ipairs(data and data.lines or EMPTY) do
        local text = line.leftText
        if text and not issecretvalue(text) then need = text:match(needsSkill) or need end
    end
    skillNeeded[itemID] = need
    return need
end

function R.ReadProfessions()
    local before = professions
    professions = {}
    for _, index in pairs({ GetProfessions() }) do professions[(GetProfessionInfo(index))] = true end
    if not before then return true end
    for name in pairs(before) do
        if not professions[name] then return true end
    end
    for name in pairs(professions) do
        if not before[name] then return true end
    end
    return false
end

function R.Hidden(itemID)
    if not B.Settings.Get("bisPvP") and R.PvP(itemID) then return true end
    local need = B.Settings.Get("bisOtherProfessions") and SkillNeeded(itemID)
    if not need then return false end
    if not professions then R.ReadProfessions() end
    return not professions[need]
end

function R.Candidates(slot, spec)
    local ids = {}
    for _, id in ipairs(spec and spec.slots[slot] or EMPTY) do
        if C_Item.GetItemInfoInstant(id) and not R.OtherSide(id) and not R.OtherClassQuest(id)
            and not R.Hidden(id) then
            ids[#ids + 1] = id
        end
    end
    return ids
end

local function ReadyMade(key, field)
    local ready
    for _, spec in ipairs(ns.BiSData.specs) do
        if spec.key == key then
            ready = spec[field]
            break
        end
    end
    if not ready then return nil end
    local slots, extra = {}, {}
    for _, gear in ipairs(Items.GEAR_SLOTS) do
        local slot = gear[1]
        local partner = slots[Items.PAIR[slot]]
        for _, id in ipairs(ready[slot] or EMPTY) do
            if id ~= partner and C_Item.GetItemInfoInstant(id) and not R.OtherSide(id)
                and not R.OtherClassQuest(id) and not R.Hidden(id) then
                if not slots[slot] then
                    slots[slot] = id
                else
                    extra[slot] = extra[slot] or {}
                    extra[slot][#extra[slot] + 1] = id
                end
            end
        end
    end
    for slot, partner in pairs(Items.PAIR) do
        local backups = extra[slot] or EMPTY
        for i = #backups, 1, -1 do
            if backups[i] == slots[partner] then table.remove(backups, i) end
        end
        if extra[slot] and #extra[slot] == 0 then extra[slot] = nil end
    end
    local main = slots[C.MAIN_HAND]
    if main and Items.IsTwoHand(main) then slots[OFF_HAND], extra[OFF_HAND] = nil, nil end
    return slots, extra
end

function R.PreRaid(key) return ReadyMade(key, "preRaid") end

function R.Raid(key)
    local slots, extra = ReadyMade(key, "raid")
    if slots then return slots, extra end
    return B.Auto.Raid(key)
end

local function Offered(pool, slot, ranked, near)
    local level, class = SW.Level(), SW.Class()
    local skip = {}
    for _, id in ipairs(ranked) do skip[id] = true end
    local ids = {}
    for _, id in ipairs(pool) do
        local item = Facts(id)
        if item and not skip[id] and IsGear(item) and R.Usable(class, item) and Fits(id, slot)
            and Wieldable(item[FACT_CLASS], slot) and Near(id, item, level, near) and not R.Hidden(id) then
            ids[#ids + 1] = id
        end
    end
    table.sort(ids, ByLevel)
    return ids
end

function R.DungeonDrops(slot, ranked, near)
    Drops()
    return Offered(dropIDs or EMPTY, slot, ranked, near)
end

function R.RaidDrops(slot)
    Drops()
    local raid = {}
    for _, id in ipairs(dropIDs or EMPTY) do
        if dropDungeon[id].raid then raid[#raid + 1] = id end
    end
    return Offered(raid, slot, EMPTY)
end

function R.Crafts(slot, ranked, near)
    if not craftIDs then
        craftIDs = {}
        local dropped = Drops()
        for id in pairs(ns.BiSCrafts) do
            if not dropped[id] then craftIDs[#craftIDs + 1] = id end
        end
    end
    return Offered(craftIDs, slot, ranked, near)
end

function R.ClassQuests(slot, ranked, near)
    if not questIDs then
        questIDs = {}
        local dropped = Drops()
        local classBit = 2 ^ (SW.ClassID() - 1)
        local otherQuest = OTHER_SIDE_QUEST[SW.Faction()]
        for id, item in pairs(ns.BiSClassQuests) do
            if not dropped[id] and not ns.BiSCrafts[id] and math.floor(item[QUEST_CLASSES] / classBit) % 2 == 1
                and Place(item[FACT_SOURCE]) ~= otherQuest then
                questIDs[#questIDs + 1] = id
            end
        end
    end
    return Offered(questIDs, slot, ranked, near)
end

function R.QuestOf(itemID)
    local item = ns.BiSClassQuests[itemID]
    return item and item[QUEST_ID]
end

function R.WorldDrops(slot, ranked, near)
    if not worldIDs then
        worldIDs = {}
        local dropped = Drops()
        for id in pairs(ns.BiSWorldDrops) do
            if not (dropped[id] or ns.BiSCrafts[id] or ns.BiSClassQuests[id]) then worldIDs[#worldIDs + 1] = id end
        end
    end
    return Offered(worldIDs, slot, ranked, near)
end

function ns.BiSSource(itemID)
    local craft, quest, other = ns.BiSCrafts[itemID], ns.BiSClassQuests[itemID], OtherSide(itemID)
    return Drops()[itemID] or other and other.source or ns.BiSData.sources[itemID] or ns.BiSLeveling.sources[itemID]
        or craft and craft[FACT_SOURCE] or quest and quest[FACT_SOURCE] or ns.BiSWorldDrops[itemID] and WORLD_DROP
end

function R.Spot(itemID)
    return OtherSide(itemID) or ns.BiSSpots[itemID]
end

function R.DropDungeon(itemID)
    Drops()
    return dropDungeon[itemID]
end

function R.PlaceName(name)
    local J = ns.Journal
    return ns.L(J and J.PlaceName and J.PlaceName(name) or name)
end

function R.Wieldable(itemID, slot)
    return Wieldable(select(INFO_CLASS, C_Item.GetItemInfoInstant(itemID)), slot)
end

function R.ReqLevel(itemID)
    local item = Facts(itemID)
    return ns.BiSQuestLevels[itemID] or item and item[FACT_REQUIRED]
        or select(INFO_MIN_LEVEL, C_Item.GetItemInfo(itemID))
end

function R.ItemLevel(itemID)
    local item = Facts(itemID)
    return item and item[FACT_ITEM_LEVEL]
end

R.Place = Place

function R.Had(list)
    local have, total = 0, 0
    local idle = B.OffHandIdle(list)
    for slot in pairs(Items.SLOT_NAME) do
        local id = list.slots[slot]
        if id and Counted(slot, idle) then
            total = total + 1
            if Items.Owned(id) then have = have + 1 end
        end
    end
    return have, total
end

function R.RunNext(list, gains)
    local found = wipe(nextPlaces)
    wipe(byName)
    local idle = B.OffHandIdle(list)
    for _, gear in ipairs(Items.GEAR_SLOTS) do
        local slot = gear[1]
        local id = Counted(slot, idle) and list.slots[slot]
        local name, kind = PlaceOf(id)
        if name and not Owned(slot, id) then
            AddToPlace(byName[name] or NewPlace(found, byName, placePool, name, kind, id), slot, id, 1, gains)
        end
    end
    table.sort(found, ByGain)
    for i = #found, RUN_NEXT_MAX + 1, -1 do found[i] = nil end
    return found
end

function R.Route(list)
    local found = wipe(routePlaces)
    wipe(routeByName)
    local idle = B.OffHandIdle(list)
    for _, gear in ipairs(Items.GEAR_SLOTS) do
        local slot = gear[1]
        local picks = Counted(slot, idle) and B.Picks(list, slot, routePicks) or EMPTY
        for rank = 1, #picks do
            local id = picks[rank]
            if Owned(slot, id) then break end
            local name, kind = PlaceOf(id)
            if name then
                local place = routeByName[name] or NewPlace(found, routeByName, routePool, name, kind, id)
                AddToPlace(place, slot, id, rank)
                place.level = math.min(place.level, R.ReqLevel(id) or math.huge)
            end
        end
    end
    wipe(routeAt)
    for i, name in ipairs(list.route or EMPTY) do routeAt[name] = routeAt[name] or i end
    table.sort(found, ByRoute)
    return found
end
