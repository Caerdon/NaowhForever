-- Enchants.lua: the best enchant for what you wear, for your spec and its level (B.Enchants).
local ns = _G.NaowhForever

local GetItemInfo, GetItemInfoInstant = C_Item.GetItemInfo, C_Item.GetItemInfoInstant

local B = ns.BiS
local L = B.Lists
local Items = ns.Shared.Items

local SLOTS = { [2] = true, [5] = true, [8] = true, [9] = true, [10] = true, [15] = true, [16] = true, [17] = true }
-- The text beside a slot shows whatever enchant is on it: Enchanting's slots, and the head's and shoulders'
-- (from reputation and quests) and the legs' (armor kits, spellthreads), which no enchanter puts on.
local TEXT_SLOTS = { [1] = true, [3] = true, [7] = true }
for slot in pairs(SLOTS) do TEXT_SLOTS[slot] = true end
local INV_TYPE = { INVTYPE_NECK = 2, INVTYPE_CHEST = 5, INVTYPE_ROBE = 20, INVTYPE_FEET = 8,
    INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_CLOAK = 16, INVTYPE_SHIELD = 14, INVTYPE_HOLDABLE = 23,
    INVTYPE_WEAPON = 13, INVTYPE_2HWEAPON = 17, INVTYPE_WEAPONMAINHAND = 21, INVTYPE_WEAPONOFFHAND = 22 }
local SKILL_LEVELS = { { 75, 5 }, { 150, 10 }, { 225, 20 }, { 300, 35 } }
local ENDGAME_LEVEL = 55
local SPECIAL_WORTH = 0.3
local BETTER_BY = 0.01
local KEY_BASE = 100
local WEAPON_DAMAGE = "dmg"
local ANY_SPEC = "any"
local ENCHANT_PATTERN = "item:%d+:(%d*)"
local ITEM_LINK = "item:%d"
local ALL_STATS = "^%+(%d+) Strength, %+%1 Agility, %+%1 Stamina, %+%1 Intellect, %+%1 Spirit$"
local TEXT_ALL_STATS = ns.L("+%s Stats")
-- Spell power enchants list healing and damage both: the same number is spell power, else the healing.
local HEAL_AND_DAMAGE = "^%+(%d+) Healing, %+(%d+) Spell Damage$"
local TEXT_SPELL_POWER, TEXT_HEALING = ns.L("+%s Spell Power"), ns.L("+%s Healing")
local TWO_STATS = "^(.-) %+(%d+) and (.-) %+(%d+)$"
local TWO_STATS_SHORT = "+%s %s, +%s %s"
-- Some list the number last ("Healing and Spell Damage +8"); beside a slot it goes first, like the others.
local STAT_LAST = "^(%a[^%+]-) %+(%d+)$"
local STAT_LAST_SHORT = "+%s %s"
local NAMED = " %- (.+)$"
-- The game's own words for a kit open with "Enchanted: ", which says nothing beside an enchanted slot.
local ENCHANTED = (ENCHANTED_TOOLTIP_LINE or "Enchanted: %s"):match("^(.-)%%s") or ""
-- Beside a slot, room is short: stat names in the short forms players use.
local SHORT = {
    { ns.L("Healing and Spell Damage"), ns.L("SP") }, { ns.L("Spell Power"), ns.L("SP") }, { ns.L("Attack Power"), ns.L("AP") },
    { ns.L("Intellect"), ns.L("Int") }, { ns.L("Stamina"), ns.L("Stam") }, { ns.L("Strength"), ns.L("Str") },
    { ns.L("Agility"), ns.L("Agi") }, { ns.L("Spirit"), ns.L("Spi") }, { ns.L("Defense"), ns.L("Def") },
    { ns.L("Damage"), ns.L("Dmg") }, { ns.L("Mana every 5 sec"), ns.L("MP5") },
}
local NONE = {}

local order, byEnchant
local advice = {}
local enchantable = {}
local bestOf = {}
local scratch = { specials = {} }
local gameText = {}

local function LevelFor(skill)
    for i = 1, #SKILL_LEVELS do
        local step = SKILL_LEVELS[i]
        if skill <= step[1] then return step[2] end
    end
    return ENDGAME_LEVEL
end

local function Bit(mask, n)
    return math.floor(mask / 2 ^ n) % 2 == 1
end

local function Fits(enchant, inv, class, subclass)
    if enchant.inv ~= 0 then
        return Bit(enchant.inv, inv) and (enchant.sub == 0 or enchant.class ~= class or Bit(enchant.sub, subclass))
    end
    return enchant.class == class and Bit(enchant.sub, subclass)
end

local function Score(enchant, weights, swing)
    local score = 0
    for stat, value in pairs(enchant.stats or NONE) do
        score = score + (stat == WEAPON_DAMAGE and swing or weights[stat] or 0) * value
    end
    return score
end

local function BySkill(a, b)
    local x, y = ns.BiSEnchants[a].skill, ns.BiSEnchants[b].skill
    if x ~= y then return x < y end
    return a < b
end

local function Index()
    order, byEnchant = {}, {}
    for spell, enchant in pairs(ns.BiSEnchants) do
        order[#order + 1] = spell
        byEnchant[enchant.enchant] = byEnchant[enchant.enchant] or spell
    end
    table.sort(order, BySkill)
end

local function ItemLevel(link)
    local name, _, _, itemLevel, required = GetItemInfo(link)
    if not name then return nil end
    return required and required > 0 and required or itemLevel
end

local function Current(link)
    return tonumber(link:match(ENCHANT_PATTERN) or "") or 0
end

local function Offer(a, spell, enchant, weights, swing, best)
    local special = enchant.special
    if not special then
        local score = Score(enchant, weights, swing)
        if score > best then a.now, best = spell, score end
        return best
    end
    if special == ANY_SPEC or (weights[special] or 0) >= SPECIAL_WORTH then a.specials[#a.specials + 1] = spell end
    return best
end

local function Read(a, link, weights, slot)
    local _, _, _, equipLoc, _, class, subclass = GetItemInfoInstant(link)
    local inv = INV_TYPE[equipLoc]
    if not inv then return true end
    local level = ItemLevel(link)
    if not level then return false end
    a.itemLevel = level
    if not order then Index() end
    local swing = ns.StatWeights.SwingDamage(weights, slot)
    local nowScore = 0
    for _, spell in ipairs(order) do
        local enchant = ns.BiSEnchants[spell]
        if LevelFor(enchant.skill) <= level and Fits(enchant, inv, class, subclass) then
            nowScore = Offer(a, spell, enchant, weights, swing, nowScore)
        end
    end
    a.current = Current(link)
    local onIt = byEnchant[a.current]
    a.onIt = onIt
    a.todo = a.now ~= nil and (a.current == 0
        or onIt ~= nil and Score(ns.BiSEnchants[onIt], weights, swing) < nowScore - BETTER_BY)
    return true
end

local function AnyFits(inv, class, subclass)
    for _, enchant in pairs(ns.BiSEnchants) do
        if Fits(enchant, inv, class, subclass) then return true end
    end
    return false
end

local function Forget()
    for _, a in pairs(advice) do a.link = nil end
    wipe(bestOf)
end

local function Weights()
    local spec = L.CurrentSpec()
    return spec and ns.StatWeights.For(spec.key)
end

local function Best(id, slot)
    local known = bestOf[slot] and bestOf[slot][id]
    if known ~= nil then return known or nil end
    local weights = Weights()
    if not weights then return nil end
    scratch.now = nil
    wipe(scratch.specials)
    if not Read(scratch, ITEM_LINK:format(id), weights, slot) then return nil, true end
    bestOf[slot] = bestOf[slot] or {}
    bestOf[slot][id] = scratch.now or false
    return scratch.now
end

local function FitsItem(spell, id)
    local _, _, _, equipLoc, _, class, subclass = GetItemInfoInstant(id)
    local inv = INV_TYPE[equipLoc]
    local level = ItemLevel(ITEM_LINK:format(id))
    local enchant = ns.BiSEnchants[spell]
    return enchant ~= nil and inv ~= nil and level ~= nil and LevelFor(enchant.skill) <= level
        and Fits(enchant, inv, class, subclass)
end

local E = {}
B.Enchants = E
E.SLOTS = SLOTS
E.TEXT_SLOTS = TEXT_SLOTS
E.LevelFor = LevelFor
E.Best = Best

function E.Enchantable(link)
    local _, _, _, equipLoc, _, class, subclass = GetItemInfoInstant(link)
    local inv = INV_TYPE[equipLoc]
    local current = Current(link)
    if not (inv and class and subclass) then return false, current end
    local key = (inv * KEY_BASE + class) * KEY_BASE + subclass
    local can = enchantable[key]
    if can == nil then
        can = AnyFits(inv, class, subclass)
        enchantable[key] = can
    end
    return can, current
end

function E.Advise(slot)
    local a = advice[slot]
    if not a then
        a = { specials = {}, current = 0, todo = false }
        advice[slot] = a
    end
    local link = SLOTS[slot] and Items.WornLink(slot)
    local spec = L.CurrentSpec()
    local key = spec and spec.key
    if a.link == link and a.spec == key then return a end
    a.link, a.spec = link, key
    a.now, a.onIt, a.itemLevel, a.current, a.todo = nil, nil, nil, 0, false
    wipe(a.specials)
    local weights = key and ns.StatWeights.For(key)
    if link and weights and not Read(a, link, weights, slot) then a.link = nil end
    return a
end

local function GameText(current, link)
    if gameText[current] then return gameText[current] end
    local data = C_TooltipInfo.GetHyperlink(link)
    local kind = Enum.TooltipDataLineType.ItemEnchantmentPermanent
    for _, line in ipairs(data and data.lines or NONE) do
        if line.type == kind and line.leftText then
            local text = line.leftText
            if ENCHANTED ~= "" and text:sub(1, #ENCHANTED) == ENCHANTED then text = text:sub(#ENCHANTED + 1) end
            local a, x, b, y = text:match(TWO_STATS)
            local stat, n = text:match(STAT_LAST)
            text = a and TWO_STATS_SHORT:format(x, a, y, b) or stat and STAT_LAST_SHORT:format(n, stat)
                or text:match(NAMED) or text
            gameText[current] = text
            return text
        end
    end
end

function E.Text(current, link)
    if not order then Index() end
    local spell = byEnchant[current]
    if not spell then return link and GameText(current, link) end
    local enchant = ns.BiSEnchants[spell]
    if enchant.text and not enchant.proc then
        local all = enchant.text:match(ALL_STATS)
        if all then return TEXT_ALL_STATS:format(all) end
        local heal, damage = enchant.text:match(HEAL_AND_DAMAGE)
        if heal then return (heal == damage and TEXT_SPELL_POWER or TEXT_HEALING):format(heal) end
        return enchant.text
    end
    -- A proc's text is a scoring average, so it shows the name instead, less "Enchant Boots - ".
    local name = C_Spell.GetSpellName(spell)
    return name and (name:match(NAMED) or name)
end

-- An enchant's text in short, for beside a slot: "+6 Intellect, +5 Spirit" is "+6 Int, +5 Spi".
function E.Short(text)
    if not text then return nil end
    for i = 1, #SHORT do
        local long, short = SHORT[i][1], SHORT[i][2]
        text = text:gsub("%f[%w]" .. long:gsub("%p", "%%%0") .. "%f[%W]", (short:gsub("%%", "%%%%")))
    end
    return text
end

function E.ToDo(slot)
    return E.Advise(slot).todo
end

function E.On(link)
    if not order then Index() end
    return byEnchant[Current(link)]
end

function E.Planned(list, slot)
    local id = SLOTS[slot] and list.slots[slot]
    if not id then return nil end
    local chosen = list.enchants and list.enchants[slot]
    if chosen == false then return nil, true end
    if chosen and FitsItem(chosen, id) then return chosen, true end
    local best, pending = Best(id, slot)
    return best, false, pending
end

function E.Choices(id, out)
    out = wipe(out)
    if not order then Index() end
    for i = #order, 1, -1 do
        if FitsItem(order[i], id) then out[#out + 1] = order[i] end
    end
    return out
end

function E.Plan(slot, spell)
    local list = L.List()
    list.enchants = list.enchants or {}
    list.enchants[slot] = spell
    if next(list.enchants) == nil then list.enchants = nil end
    L.Changed()
end

function E.PlanBest()
    L.List().enchants = nil
    L.Changed()
end

local function OnSetting(key)
    if key == "bisPlannedEnchants" then L.Changed() end
end

ns.StatWeights.OnChange(Forget)
B.OnListChange(Forget)
B.Settings.OnChange(OnSetting)
