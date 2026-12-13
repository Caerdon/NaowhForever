-- Learnable.lua: the recipes you have not learned in every one of your professions, grouped by how near each is (P.Learnable).
local ns = _G.NaowhForever

local GetSpellName = C_Spell.GetSpellName

local P = ns.Professions
local S = P.Settings
local C = P.C

local SOON = 10
local PROFESSION_SLOTS = 6
local NO_MAP = 0
local SELLER_FACTION = 2
local ANY_SIDE = "AH"
local QUEST_SIDE = "side"
local IGNORED = "profLearnIgnored"
local GROUPS = { "ready", "soon", "later", "rank", "spec", "ignored" }
local SOURCES = {
    { key = "learnTrainer", source = "trainer", text = ns.L("Trainer") },
    { key = "learnVendor", source = "vendor", text = ns.L("Vendor") },
    { key = "learnQuest", source = "quest", text = ns.L("Quest") },
    { key = "learnDrop", source = "drop", text = ns.L("Drop") },
}
local SOURCE_OF = { teacher = "trainer" }

local groups, slots, profs, entries, where, EMPTY = {}, {}, {}, {}, {}, {}
for _, key in ipairs(GROUPS) do groups[key] = {} end
local profCount, used = 0, 0
local query = ""

local Learnable = { GROUPS = GROUPS, SOURCES = SOURCES, SOON = SOON }
P.Learnable = Learnable

local function Ignored(create)
    return P.CharacterData(IGNORED, create)
end

local function AnyForMe(list, faction)
    for _, row in ipairs(list or EMPTY) do
        if ns.RecipeFinder.ForMe(row[faction] or ANY_SIDE) then return true end
    end
    return false
end

local function OtherFaction(r)
    if r.source == "vendor" then
        return #(r.vendors or EMPTY) + #(r.sellers or EMPTY) > 0 and not AnyForMe(r.vendors, C.NPC_FACTION)
            and not AnyForMe(r.sellers, SELLER_FACTION)
    end
    if r.source == "quest" then return #(r.quests or EMPTY) > 0 and not AnyForMe(r.quests, QUEST_SIDE) end
    return false
end

local function PassesSource(r)
    local source, any = SOURCE_OF[r.source] or r.source, false
    for _, f in ipairs(SOURCES) do
        if S.Get(f.key) then
            if f.source == source then return true end
            any = true
        end
    end
    return not any
end

local function Group(r, need, prof)
    if ns.RecipeFinder.NeedsSpec(r) then return "spec" end
    if prof.skill >= need then return "ready" end
    if prof.cap < need then return "rank" end
    if need - prof.skill <= SOON then return "soon" end
    return "later"
end

local function NextRank(prof)
    prof.rank, prof.rankReady, prof.rankLevel = nil, false, nil
    for _, rank in ipairs(prof.data.ranks) do
        if rank.cap > prof.cap then
            if rank.skill - prof.skill > SOON then return end
            prof.rank, prof.rankReady = rank, prof.skill >= rank.skill
            local level = ns.ProfessionRank.Level(rank)
            if level and level > UnitLevel("player") then prof.rankLevel = level end
            return
        end
    end
end

local function AddProfession(index)
    local name, _, rank, cap, _, _, line = GetProfessionInfo(index)
    local data = line and ns.RecipeData[line]
    if not data then return end
    profCount = profCount + 1
    local prof = profs[profCount] or {}
    profs[profCount] = prof
    prof.id, prof.data, prof.order = line, data, profCount
    prof.name, prof.skill, prof.cap = name or GetSpellName(data.skillSpell) or "", rank or 0, cap or 0
    NextRank(prof)
end

local function ReadProfessions()
    profCount = 0
    slots[1], slots[2], slots[3], slots[4], slots[5], slots[6] = GetProfessions()
    for i = 1, PROFESSION_SLOTS do
        if slots[i] then AddProfession(slots[i]) end
    end
    for i = profCount + 1, #profs do profs[i] = nil end
end

local function Matches(r, prof)
    if query == "" then return true end
    local name = Learnable.Name(r)
    return (name and ns.Lower(name):find(query, 1, true)) or ns.Lower(prof.name):find(query, 1, true)
end

local function Add(r, prof, ignored)
    used = used + 1
    local e = entries[used] or {}
    entries[used] = e
    e.r, e.prof, e.need = r, prof, ns.RecipeFinder.Skill(r)
    e.group = Group(r, e.need, prof)
    local list = groups[ignored and "ignored" or e.group]
    list[#list + 1] = e
end

local function Before(a, b)
    if a.prof ~= b.prof then return a.prof.order < b.prof.order end
    if a.need ~= b.need then return a.need < b.need end
    return a.r.spell < b.r.spell
end

local function Shown(r, prof, otherFaction, favor)
    if ns.RecipeFinder.Learned(r.spell) or ns.RecipeFinder.RivalSpec(r) then return false end
    if not otherFaction and OtherFaction(r) then return false end
    if not favor and ns.RecipeFinder.FavorOnly(r) then return false end
    return PassesSource(r) and Matches(r, prof)
end

function Learnable.On()
    return S.Get("enabled") and S.Get("recipeFinder") and S.Get("learnList") and not ns.GamepadStandDown()
end

Learnable.OtherFaction = OtherFaction

function Learnable.Name(r)
    return GetSpellName(r.spell) or (r.item and C_Item.GetItemNameByID(r.item))
end

function Learnable.Search(text)
    query = ns.Lower(strtrim(text or ""))
end

function Learnable.Collect()
    for _, key in ipairs(GROUPS) do wipe(groups[key]) end
    used = 0
    ReadProfessions()
    local ignored, otherFaction, favor = Ignored() or EMPTY, S.Get("learnOtherFaction"), S.Get("learnFavor")
    for i = 1, profCount do
        local prof = profs[i]
        for _, r in ipairs(prof.data.recipes) do
            if Shown(r, prof, otherFaction, favor) then Add(r, prof, ignored[r.spell]) end
        end
    end
    for _, key in ipairs(GROUPS) do table.sort(groups[key], Before) end
    return groups, profs
end

function Learnable.IsIgnored(spell)
    local ignored = Ignored()
    return ignored ~= nil and ignored[spell] == true
end

function Learnable.SetIgnored(spell, on)
    local ignored = Ignored(true)
    ignored[spell] = on or nil
end

function Learnable.Where(e)
    where.data, where.skill, where.max = e.prof.data, e.prof.skill, e.prof.cap
    return ns.RecipeFinder.Describe(e.r, where)
end

function Learnable.Spot(e)
    for _, line in ipairs(Learnable.Where(e)) do
        local npc = line.npc
        if npc and npc[C.NPC_MAP] > NO_MAP then return npc end
    end
end

function Learnable.Waypoint(e)
    local npc = Learnable.Spot(e)
    if not npc then return false end
    return ns.PlaceWaypoint(npc[C.NPC_NAME], npc[C.NPC_MAP], npc[C.NPC_X], npc[C.NPC_Y])
end
