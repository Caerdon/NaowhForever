-- BuffReminders.lua: the Buffs & Consumables rules: which food, flask, elixir and class buffs are missing, and when the Sleeping Bag is due.
local ns = _G.NaowhForever

local A = ns.AuraBuffs
local S = A.Settings
local D = ns.BuffReminderData
local Camp = A.CampData

local MAX_AURAS = 40
local SECONDS = A.C.SECONDS
local GCD = A.C.GCD
local TIME_WRAP = A.C.TIME_WRAP
local PARTY_UNITS = MAX_PARTY_MEMBERS or 4
local RAID_UNITS_MAX = MAX_RAID_MEMBERS or 40
local CATEGORY_ORDER = A.CATEGORY_ORDER
local WEAPON_SLOTS = { 16, 17 }
local IMBUE = Enum.ItemEnchantType.Imbue
local TEMPORARY = Enum.ItemEnchantType.Temporary
local FISHING_POLE = Enum.ItemWeaponSubclass.Fishingpole
local WEAPON_KIND = {}
for _, name in ipairs({ "Axe1H", "Axe2H", "Sword1H", "Sword2H", "Dagger", "Polearm" }) do
    WEAPON_KIND[Enum.ItemWeaponSubclass[name]] = "sharp"
end
for _, name in ipairs({ "Mace1H", "Mace2H", "Staff", "Unarmed" }) do
    WEAPON_KIND[Enum.ItemWeaponSubclass[name]] = "blunt"
end
local WEAPON_FITS = { sharp = {}, blunt = {} }
for _, id in ipairs(D.WEAPON_ITEMS) do
    local kind = D.WEAPON_ITEM_KIND[id]
    for fit, items in pairs(WEAPON_FITS) do
        if not kind or kind == fit then items[#items + 1] = id end
    end
end
local REQUIRED_LEVEL = 5
local ITEM_ICON = 10
local ELITE = { elite = true, rareelite = true, worldboss = true }
local MAX_LEVEL = 60
local SLEEPING_BAG = ns.Shared.Items.SLEEPING_BAG
local BAG_WARN_MINUTES = 15
local ATTRACTOR_ZONES = { none = true, party = true }
local HOUR = 3600
local STORE_SLOP = 60
local SKILL_LINE = 7
local PET_HAPPY = 3
local FEED_PET_EFFECT = 1539
local TEXT_HOURS = "%dh"
local TEXT_MINUTES = "%dm"
local TEXT_HOURS_MINUTES = "%dh %dm"
local TEXT_READY = ns.L("%s is ready on %s.")
local TEXT_READY_IN = ns.L("%s is ready on %s in %s.")
local WHERE = {
    consumables = { none = "consumablesWorld", party = "consumablesDungeon", raid = "consumablesRaid",
        pvp = "consumablesPvP", arena = "consumablesPvP", atMax = "consumablesMaxHide" },
    raidBuffs = { none = "raidBuffsWorld", party = "raidBuffsDungeon", raid = "raidBuffsRaid",
        pvp = "raidBuffsPvP", arena = "raidBuffsPvP", atMax = "raidBuffsMaxHide" },
    personalBuffs = { none = "personalBuffsWorld", party = "personalBuffsDungeon", raid = "personalBuffsRaid",
        pvp = "personalBuffsPvP", arena = "personalBuffsPvP", atMax = "personalBuffsMaxHide" },
}

local GROUP_UNIT = { player = true }
local RAID_UNITS, PARTY_UNITS_LIST = {}, {}
for i = 1, PARTY_UNITS do
    GROUP_UNIT["party" .. i] = true
    PARTY_UNITS_LIST[i] = "party" .. i
end
for i = 1, RAID_UNITS_MAX do
    GROUP_UNIT["raid" .. i] = true
    RAID_UNITS[i] = "raid" .. i
end

local BUILT_IN = {}
for category, group in pairs(D.DEFAULT_GROUPS) do
    for _, id in ipairs(group.items) do BUILT_IN[id] = category end
end

local PROFESSION_CASTS = {}
for _, cooldown in ipairs(D.PROFESSION_COOLDOWNS) do
    PROFESSION_CASTS[cooldown.spell] = cooldown
    for _, id in ipairs(cooldown.shares or {}) do PROFESSION_CASTS[id] = cooldown end
end

local CLASSIC_WEAPON_ICON = {}
for _, icon in pairs(D.WEAPON_ICONS) do CLASSIC_WEAPON_ICON[icon] = true end

local buffPool, members, memberCount, classes, partyClasses = {}, {}, 0, {}, {}
local fresh = {}
local missingUnits = {}
local requested = {}
local watchSets = {}
local carried
local wellFedName
local wakeAt
local lastImbue
local lastArmor
local leveledTo
local hidden = {}
local custom, customText = {}, ""
local petFoods, petFoodText = {}, ""
local skillLines, otherChars, ownLeft = {}, {}, {}
local forgetChar, forgetCooldown = {}, {}

local function Secret(v)
    return issecretvalue and issecretvalue(v)
end

local function Buffs(unit)
    local buffs = buffPool[unit]
    if buffs and fresh[unit] then return buffs end
    if buffs then wipe(buffs) else buffs = {}; buffPool[unit] = buffs end
    for i = 1, MAX_AURAS do
        local aura = C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL")
        if not aura then break end
        if Secret(aura.spellId) then return nil end
        buffs[aura.spellId] = aura
    end
    fresh[unit] = true
    return buffs
end

local function Seen(unit)
    if UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit) then return true end
    fresh[unit] = nil
    return false
end

local function Find(buffs, ids, own)
    for _, id in ipairs(ids) do
        local aura = buffs[id]
        if aura and (not own or Secret(aura.sourceUnit) or aura.sourceUnit == "player") then return aura end
    end
end

local function Named(buffs, name)
    if not name then return nil end
    for _, aura in pairs(buffs) do
        if aura.name == name then return aura end
    end
end

local function WellFed(buffs)
    wellFedName = wellFedName or C_Spell.GetSpellName(D.WELL_FED[1])
    for _, aura in pairs(buffs) do
        if aura.name == wellFedName then return aura end
    end
end

local function ItemIcon(itemID)
    if D.WEAPON_ICONS[itemID] then return D.WEAPON_ICONS[itemID] end
    local icon = select(ITEM_ICON, C_Item.GetItemInfo(itemID))
    if icon then return icon end
    if not requested[itemID] then
        requested[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return C_Item.GetItemIconByID(itemID)
end

local function FirstCarried(items)
    for _, id in ipairs(items) do
        if C_Item.GetItemCount(id) > 0 then return id end
    end
end

local function Left(aura)
    local expiry = aura.expirationTime
    if Secret(expiry) or not expiry or expiry == 0 then return nil end
    return expiry - GetTime()
end

local function Level()
    return math.max(UnitLevel("player"), leveledTo or 0)
end

local function ShowsHere(kind, zone)
    local keys = WHERE[kind]
    local level = Level()
    if zone == "none" and S.Get(keys.atMax) and level >= MAX_LEVEL then return false end
    return S.Get(keys[zone] or keys.none)
end

local function Wake(seconds)
    if not wakeAt or seconds < wakeAt then wakeAt = seconds end
end

local function FoodItemIcon(spellID)
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            if id then
                local _, spell = C_Item.GetItemSpell(id)
                if spell == spellID then return C_Item.GetItemIconByID(id) end
            end
        end
    end
end

local function LastUsed()
    return S.Get("buffIconMode") == "last"
end

local function ClassicWeaponIcon(icon)
    for _, id in ipairs(D.WEAPON_ITEMS) do
        if C_Item.GetItemIconByID(id) == icon then return D.WEAPON_ICONS[id] end
    end
end

local function LastIcon(category)
    if not LastUsed() then return nil end
    if category == "food" then return ns.AccountSettings().lastFoodIcon end
    local icons = ns.AccountSettings().lastIcons
    local icon = icons and icons[category]
    if category == "weapon" and icon and not CLASSIC_WEAPON_ICON[icon] then
        icon = ClassicWeaponIcon(icon)
        icons.weapon = icon
    end
    return icon
end

local function Shown(items, last, item)
    if last then
        for _, id in ipairs(items) do
            if C_Item.GetItemCount(id) > 0 and (D.WEAPON_ICONS[id] or C_Item.GetItemIconByID(id)) == last then
                return last, id
            end
        end
        if not item then return last end
    end
    return item and ItemIcon(item), item
end

local function Carried(category)
    local on = S.Get("carriedPicks")[category]
    if on == nil then return S.Get("onlyIfCarried") end
    return on
end

local function ConsumablePicked(category)
    return S.Get("consumablePicks")[category] ~= false
end

local function GroupPicked(key)
    return S.Get("groupPicks")[key] ~= false
end

local function WatchSet(auras)
    local set = watchSets[auras]
    if set then return set end
    set = {}
    for _, id in ipairs(auras) do set[id] = true end
    watchSets[auras] = set
    return set
end

local function Consumable(list, buffs, group, item, icon, last, onlyCarried, timed)
    local aura = Find(buffs, group.auras) or group.wellFed and WellFed(buffs)
    local left = aura and Left(aura)
    local warn = S.Get("consumablesMinutes") * SECONDS
    local up = aura and not (left and left <= warn)
    if up and left then Wake(left - warn) end
    timed = timed and S.Get("consumableTimers")
    if up and not timed then return end
    if not up and not item and onlyCarried then return end
    local shown, used = Shown(group.items, last, item)
    list[#list + 1] = { icon = shown or icon, aura = aura, item = not up and used or nil, up = up or nil,
        watch = timed and WatchSet(group.wellFed and D.WELL_FED or group.auras) or nil }
end

local function ScanBags()
    carried = {}
    local best, level = {}, UnitLevel("player")
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            local category = id and BUILT_IN[id]
            if id and not category then
                local _, spell = C_Item.GetItemSpell(id)
                category = spell and D.FOOD_SPELLS[spell] and "food"
            end
            local need = category and select(REQUIRED_LEVEL, C_Item.GetItemInfo(id)) or 0
            if category and need <= level then
                local items = carried[category]
                if not items then items = {}; carried[category] = items end
                if not best[category] or need > best[category] then
                    table.insert(items, 1, id)
                    best[category] = need
                else
                    items[#items + 1] = id
                end
            end
        end
    end
    return carried
end

local function CarriedBuiltIn(category, builtIn)
    local items = (carried or ScanBags())[category]
    if not items then return end
    return { items = items, auras = builtIn.auras, wellFed = builtIn.wellFed }, items[1]
end

local function Outranked(item, buffs)
    local auras = D.OUTRANKED_BY[item]
    return auras and Find(buffs, auras)
end

local function FamilyGroup(items, byItem)
    local best, bestNeed = 1, -1
    for i, id in ipairs(items) do
        local need = select(REQUIRED_LEVEL, C_Item.GetItemInfo(id)) or 0
        if need > bestNeed then best, bestNeed = i, need end
    end
    items[1], items[best] = items[best], items[1]
    return { items = items, auras = byItem[items[1]] }, items[1]
end

local function Families(list, buffs, carriedItems, byItem, last)
    local seen = {}
    for _, id in ipairs(carriedItems) do
        local auras = byItem[id]
        if not seen[auras] and GroupPicked(D.GROUP_KEY[id]) then
            seen[auras] = true
            local same = {}
            for _, other in ipairs(carriedItems) do
                if byItem[other] == auras and not Outranked(other, buffs) then same[#same + 1] = other end
            end
            if same[1] then
                local group, item = FamilyGroup(same, byItem)
                local before = #list
                Consumable(list, buffs, group, item, nil, last, true, true)
                if #list > before then list[#list].items, list[#list].key = group.items, auras end
            end
        end
    end
end

local function ConsumableKind(list, buffs, category)
    local onlyCarried = Carried(category)
    local builtIn = D.DEFAULT_GROUPS[category]
    local group, item
    if onlyCarried or builtIn.carried then
        group, item = CarriedBuiltIn(category, builtIn)
        if item and category == "scroll" then
            Families(list, buffs, group.items, D.SCROLL_AURAS, LastIcon(category))
            group = nil
        elseif item and category == "battle" then
            Families(list, buffs, group.items, D.ELIXIR_AURAS, LastIcon(category))
            group = nil
        end
    elseif category == "food" then
        group, item = CarriedBuiltIn(category, builtIn)
        group = group or builtIn
    else
        group, item = builtIn, FirstCarried(builtIn.items)
    end
    if group then
        local before = #list
        local icon = group.items[1] and ItemIcon(group.items[1])
        if category == "food" then
            icon = ns.AccountSettings().lastFoodIcon or icon or C_Spell.GetSpellTexture(D.WELL_FED[1])
        end
        Consumable(list, buffs, group, item, icon, LastIcon(category), onlyCarried, true)
        if #list > before then list[#list].items, list[#list].key = group.items, category end
    end
end

local function Consumables(list, buffs)
    for _, category in ipairs(CATEGORY_ORDER) do
        if ConsumablePicked(category) then ConsumableKind(list, buffs, category) end
    end
end

local function OtherBuffs(list, buffs)
    local items = (carried or ScanBags()).other
    if items then Families(list, buffs, items, D.OTHER_AURAS) end
end

local function Picked(family)
    local on = S.Get("raidBuffPicks")[family.key]
    if on == nil then return family.class ~= "PALADIN" and not family.off end
    return on
end

local function PartyPicked()
    for _, family in ipairs(D.RAID) do
        if family.party and Picked(family) then return true end
    end
    return false
end

local function HideBlessings()
    return S.Get("hideBlessingsOnPaladin") and select(2, UnitClass("player")) == "PALADIN"
        and GetNumGroupMembers() > 0
end

local function Knows(spells)
    for _, id in ipairs(spells) do
        if C_SpellBook.IsSpellKnown(id) then return id end
    end
end

local function AddMember(unit, playerBuffs, near)
    local _, class = UnitClass(unit)
    if not class or Secret(class) then return end
    classes[class] = true
    if near then partyClasses[class] = true end
    if not Seen(unit) then return end
    local buffs = UnitIsUnit(unit, "player") and playerBuffs or Buffs(unit)
    if not buffs then return end
    memberCount = memberCount + 1
    local member = members[memberCount]
    if not member then member = {}; members[memberCount] = member end
    member.class, member.buffs, member.unit, member.near = class, buffs, unit, near
end

local function AddGroup(playerBuffs)
    memberCount = 0
    wipe(classes)
    wipe(partyClasses)
    local n = GetNumGroupMembers()
    if IsInRaid() then
        local mine
        local index = PartyPicked() and UnitInRaid("player")
        if index then mine = select(3, GetRaidRosterInfo(index)) end
        if Secret(mine) then mine = nil end
        for i = 1, n do
            local subgroup = mine and select(3, GetRaidRosterInfo(i))
            AddMember(RAID_UNITS[i] or ("raid" .. i), playerBuffs, mine ~= nil and not Secret(subgroup) and subgroup == mine)
        end
    else
        AddMember("player", playerBuffs, true)
        for i = 1, n - 1 do AddMember(PARTY_UNITS_LIST[i] or ("party" .. i), playerBuffs, true) end
    end
end

local function IsTank(unit)
    local role = UnitGroupRolesAssigned(unit)
    if not Secret(role) and role == "TANK" then return true end
    return GetPartyAssignment("MAINTANK", unit) and true or false
end

local function Missing(family, units, spell)
    local missing, first = 0, nil
    local stronger = spell and family.outranked and family.outranked[spell]
    if units then wipe(units) end
    for m = 1, memberCount do
        local member = members[m]
        if not (family.skip and family.skip[member.class]) and not (family.skipTanks and IsTank(member.unit))
            and not (family.party and not member.near)
            and not Find(member.buffs, family.auras or family.spells) and not (family.camp and member.buffs[family.camp])
            and not (stronger and Find(member.buffs, stronger)) then
            missing = missing + 1
            first = first or member.unit
            if units then units[missing] = member.unit end
        end
    end
    return missing, first
end

local function RaidBuffs(list, playerBuffs)
    AddGroup(playerBuffs)
    local own = S.Get("raidBuffsOwn")
    local hideBlessings = HideBlessings()
    local _, playerClass = UnitClass("player")
    for _, family in ipairs(D.RAID) do
        local picked = Picked(family) and not (hideBlessings and family.class == "PALADIN")
        local spell = picked and Knows(family.spells)
        if picked and (spell or not (own or family.talent) and (family.party and partyClasses or classes)[family.class]) then
            local units
            if S.Get("raidBuffRange") and not family.party then
                units = missingUnits[family.key]
                if not units then units = {}; missingUnits[family.key] = units end
            end
            local missing, first = Missing(family, units, spell)
            if missing > 0 then
                local watch = family.party and not (family.skip and family.skip[playerClass])
                    and not Find(playerBuffs, family.auras or family.spells)
                list[#list + 1] = { icon = C_Spell.GetSpellTexture(family.spells[1]), key = family,
                    spell = spell or nil, unit = spell and first or nil, count = memberCount > 1 and missing,
                    single = missing == 1, solo = memberCount == 1, rangeUnits = units, rangeSpell = units and spell,
                    watch = watch and WatchSet(family.auras or family.spells) or nil }
            end
        end
    end
    for m = 1, memberCount do members[m].buffs = nil end
end

local function PersonalPicked(family)
    local on = S.Get("personalBuffPicks")[family.key]
    if on == nil then return not family.off end
    return on
end

local function PersonalWarn()
    return S.Get("personalBuffsSeconds") or S.Get("consumablesMinutes") * SECONDS
end

local function Lasts(left, warn, duration)
    if not left or left <= 0 then return true end
    if duration and duration <= warn then warn = 0 end
    if left <= warn then return false end
    Wake(left - warn)
    return true
end

local function Remaining(start, duration)
    if not duration or duration <= GCD then return 0 end
    if start > GetTime() then start = start - TIME_WRAP end
    return math.max(start + duration - GetTime(), 0)
end

local function ItemCooldown(item)
    local start, duration, enable = C_Container.GetItemCooldown(item)
    if Secret(start) or Secret(duration) or Secret(enable) then return nil end
    if enable ~= 1 then return 0 end
    return Remaining(start, duration)
end

local function SpellCooldown(spell)
    local info = C_Spell.GetSpellCooldown(spell)
    if not info then return 0 end
    if Secret(info.startTime) or Secret(info.duration) or Secret(info.isEnabled) then return nil end
    if not info.isEnabled then return 0 end
    return Remaining(info.startTime, info.duration)
end

local function BagCooldown()
    return ItemCooldown(SLEEPING_BAG)
end

local function SleepingBag(list, buffs, zone)
    if zone ~= "none" or IsResting() or UnitIsDeadOrGhost("player") then return end
    if Level() >= MAX_LEVEL or C_Item.GetItemCount(SLEEPING_BAG) == 0 then return end
    local cooldown = BagCooldown()
    if not cooldown then return end
    if cooldown > 0 then return Wake(cooldown) end
    local aura = buffs[Camp.WELL_RESTED]
    if aura and Lasts(Left(aura), BAG_WARN_MINUTES * SECONDS) then return end
    list[#list + 1] = { icon = ItemIcon(SLEEPING_BAG), aura = aura, item = SLEEPING_BAG, key = "sleepingBag" }
end

local function Attractor(list, buffs, zone)
    if not ATTRACTOR_ZONES[zone] or UnitIsDeadOrGhost("player") or S.Get("hideResting") and IsResting() then return end
    local item = FirstCarried(D.ATTRACTOR.items)
    if not item then return end
    local before = #list
    Consumable(list, buffs, D.ATTRACTOR, item, nil, nil, true)
    if #list > before then list[#list].items, list[#list].key = D.ATTRACTOR.items, "attractor" end
end

local function AddSkill(index)
    local line = index and select(SKILL_LINE, GetProfessionInfo(index))
    if line then skillLines[line] = true end
end

local function ReadSkills()
    wipe(skillLines)
    local first, second, archaeology, fishing, cooking, firstAid = GetProfessions()
    AddSkill(first)
    AddSkill(second)
    AddSkill(archaeology)
    AddSkill(fishing)
    AddSkill(cooking)
    AddSkill(firstAid)
end

local function CooldownRecords()
    local account = ns.AccountSettings()
    if type(account.professionCooldowns) ~= "table" then account.professionCooldowns = {} end
    return account.professionCooldowns
end

local function OpenRecipeCooldown(cooldown)
    if not C_TradeSkillUI.IsTradeSkillReady() or C_TradeSkillUI.IsTradeSkillLinked()
        or C_TradeSkillUI.IsTradeSkillGuild() or C_TradeSkillUI.IsNPCCrafting() then return nil end
    local base = C_TradeSkillUI.GetBaseProfessionInfo()
    if not (base and base.professionID == cooldown.skill) then return nil end
    local info = C_TradeSkillUI.GetRecipeInfo(cooldown.spell)
    if not (info and info.learned) then return nil end
    return C_TradeSkillUI.GetRecipeCooldown(cooldown.spell) or 0
end

local function OwnCooldown(cooldown, saved)
    if cooldown.skill and not next(skillLines) then return nil end
    if cooldown.skill and not skillLines[cooldown.skill] then return false end
    if cooldown.item then
        if C_Item.GetItemCount(cooldown.item, true) == 0 then return false end
        return ItemCooldown(cooldown.item)
    end
    local left = SpellCooldown(cooldown.spell)
    if left == nil then return nil end
    if cooldown.hours then
        local open = OpenRecipeCooldown(cooldown)
        if open then return open end
        if left == 0 and saved[cooldown.key] then left = math.max(saved[cooldown.key] - time(), 0) end
    end
    if C_SpellBook.IsSpellKnown(cooldown.spell) then return left end
    if cooldown.skill and (left > 0 or saved[cooldown.key]) then return left end
    return false
end

local function Countdown(left)
    if left <= 0 then return nil end
    if left >= HOUR then return TEXT_HOURS:format(math.ceil(left / HOUR)) end
    return TEXT_MINUTES:format(math.ceil(left / SECONDS))
end

local function TipCountdown(left)
    local rounded = math.ceil(left / SECONDS) * SECONDS
    local hours, minutes = math.floor(rounded / HOUR), rounded % HOUR / SECONDS
    if hours == 0 then return TEXT_MINUTES:format(minutes) end
    if minutes == 0 then return TEXT_HOURS:format(hours) end
    return TEXT_HOURS_MINUTES:format(hours, minutes)
end

local function CooldownName(cooldown)
    return cooldown.item and C_Item.GetItemNameByID(cooldown.item) or C_Spell.GetSpellName(cooldown.spell) or ""
end

local function CooldownEntry(list, cooldown, left, warn, who, key)
    if left > warn then return Wake(left - warn) end
    if left > 0 then Wake(left - (math.ceil(left / SECONDS) - 1) * SECONDS) end
    local tip = left > 0 and TEXT_READY_IN:format(CooldownName(cooldown), who, TipCountdown(left))
        or TEXT_READY:format(CooldownName(cooldown), who)
    list[#list + 1] = { icon = cooldown.item and ItemIcon(cooldown.item) or C_Spell.GetSpellTexture(cooldown.spell),
        key = key, count = Countdown(left), tip = tip }
    return list[#list]
end

local function SaveOwn(records, me)
    local now = time()
    local saved = records[me] or { ready = {} }
    local name, surname = UnitFullName("player")
    saved.name = surname and surname ~= "" and name .. " " .. surname or name
    local any = false
    wipe(ownLeft)
    for _, cooldown in ipairs(D.PROFESSION_COOLDOWNS) do
        local left = OwnCooldown(cooldown, saved.ready)
        ownLeft[cooldown.key] = left or nil
        local ready = left and now + math.ceil(left)
        local old = saved.ready[cooldown.key]
        if left == false then
            saved.ready[cooldown.key] = nil
        elseif ready and (not old or math.abs(old - ready) > STORE_SLOP) then
            saved.ready[cooldown.key] = ready
        end
        if saved.ready[cooldown.key] then any = true end
    end
    records[me] = any and saved or nil
    return saved
end

local function ProfessionCooldowns(list, zone)
    if zone ~= "none" or UnitIsDeadOrGhost("player") then return end
    ReadSkills()
    local records = CooldownRecords()
    local me = ns.CharKey(records)
    local mine = SaveOwn(records, me)
    local warn = S.Get("professionCooldownHours") * HOUR
    for _, cooldown in ipairs(D.PROFESSION_COOLDOWNS) do
        local left = ownLeft[cooldown.key]
        local entry = left and CooldownEntry(list, cooldown, left, warn, mine.name, "profession:" .. cooldown.key)
        if entry then
            entry.item = cooldown.item
            entry.spell = cooldown.cast and cooldown.spell or nil
            entry.unit = entry.spell and "player" or nil
        end
    end
    if not S.Get("professionCooldownAlts") then return end
    wipe(otherChars)
    for key in pairs(records) do
        if key ~= me then otherChars[#otherChars + 1] = key end
    end
    table.sort(otherChars)
    local now = time()
    for _, key in ipairs(otherChars) do
        local other = records[key]
        for _, cooldown in ipairs(D.PROFESSION_COOLDOWNS) do
            local ready = other.ready[cooldown.key]
            local id = ready and "profession:" .. key .. ":" .. cooldown.key
            if id and CooldownEntry(list, cooldown, math.max(ready - now, 0), warn, other.name or key, id) then
                forgetChar[id], forgetCooldown[id] = key, cooldown.key
            end
        end
    end
end

local function SlotEnchanted(weaponSlot, warn, kind)
    for _, enchant in pairs(C_Item.GetWeaponEnchantInfo(weaponSlot)) do
        if enchant.hasEnchant and enchant.enchantType == kind and Lasts(enchant.timeLeft / 1000, warn) then return true end
    end
    return false
end

local function Armed(slot)
    local id = GetInventoryItemID("player", slot)
    if not id then return false end
    local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
    return class == Enum.ItemClass.Weapon and subclass ~= FISHING_POLE
end

local function MissingSlot(slots, warn, kind)
    for _, slot in ipairs(slots) do
        if Armed(slot) and not SlotEnchanted(slot == 16 and 0 or 1, warn, kind) then
            return slot
        end
    end
end

local function WeaponEnhancement(list)
    local warn, onlyCarried = S.Get("consumablesMinutes") * SECONDS, Carried("weapon")
    for _, slot in ipairs(WEAPON_SLOTS) do
        if Armed(slot) and not SlotEnchanted(slot == 16 and 0 or 1, warn, TEMPORARY) then
            local _, _, _, _, _, _, subclass = C_Item.GetItemInfoInstant(GetInventoryItemID("player", slot))
            local kind = WEAPON_KIND[subclass]
            local items = WEAPON_FITS[kind] or D.WEAPON_ITEMS
            local item = FirstCarried(items)
            if item or not onlyCarried then
                local shown, used = Shown(items, LastIcon("weapon"), item)
                local icon = D.WEAPON_ICONS[kind == "blunt" and D.WEAPON_ICON_BLUNT or D.WEAPON_ICON_ITEM]
                list[#list + 1] = { icon = shown or icon, items = items, item = used, slot = slot, key = "weapon" }
                return
            end
        end
    end
end

local function TargetHas(spells)
    for i = 1, MAX_AURAS do
        local aura = C_UnitAuras.GetAuraDataByIndex("target", i, "HARMFUL")
        if not aura or Secret(aura.spellId) then return aura ~= nil end
        for _, id in ipairs(spells) do
            if aura.spellId == id then return true end
        end
    end
end

local function EliteTarget()
    if not UnitExists("target") or UnitIsDeadOrGhost("target") or not UnitCanAttack("player", "target") then
        return false
    end
    local kind = UnitClassification("target")
    return not Secret(kind) and ELITE[kind] or false
end

local function Has(family, buffs, warn)
    if family.weapons then return MissingSlot(family.weapons, warn, IMBUE) == nil end
    if family.target then return not EliteTarget() or TargetHas(family.spells) end
    local aura = Find(buffs, family.auras or family.spells, family.own)
        or family.custom and Named(buffs, C_Spell.GetSpellName(family.spells[1]))
    local duration = aura and not Secret(aura.duration) and aura.duration or nil
    return aura and Lasts(Left(aura), warn, duration), aura
end

local function TankOnly(family)
    return family.key == "thorns" and S.Get("thornsTankOnly")
end

local function GroupUnit(i)
    if IsInRaid() then return RAID_UNITS[i] end
    if i == 1 then return "player" end
    return PARTY_UNITS_LIST[i - 1]
end

local function OnTanks(list, family, buffs, warn, spell)
    local missing, first, firstAura = 0, nil, nil
    for i = 1, GetNumGroupMembers() do
        local unit = GroupUnit(i)
        if IsTank(unit) then
            local tankBuffs = Seen(unit) and (UnitIsUnit(unit, "player") and buffs or Buffs(unit))
            if tankBuffs then
                local has, aura = Has(family, tankBuffs, warn)
                if not has then
                    missing = missing + 1
                    if not first then first, firstAura = unit, aura end
                end
            end
        end
    end
    if missing > 0 then
        list[#list + 1] = { icon = C_Spell.GetSpellTexture(spell), aura = firstAura, key = family, spell = spell,
            unit = first, count = missing > 1 and missing, single = missing == 1,
            solo = missing == 1 and UnitIsUnit(first, "player") }
    end
end

local function OnGroup(list, family, buffs, warn, spell)
    local unknown = false
    for i = 1, GetNumGroupMembers() do
        local unit = GroupUnit(i)
        local unitBuffs = UnitIsConnected(unit) and UnitIsVisible(unit)
            and (UnitIsUnit(unit, "player") and buffs or Buffs(unit))
        local aura = unitBuffs and Find(unitBuffs, family.auras, true)
        if aura then
            local duration = not Secret(aura.duration) and aura.duration or nil
            if not Lasts(Left(aura), warn, duration) then break end
            if S.Get("personalBuffTimers") then
                list[#list + 1] = { icon = C_Spell.GetSpellTexture(spell), aura = aura, key = family, up = true,
                    tip = ns.L("Soulstone: %s", UnitName(unit)) }
            end
            return
        end
        if not unitBuffs then unknown = true end
    end
    if unknown then return end
    local item = FirstCarried(family.items)
    local cooldown = item and ItemCooldown(item)
    if cooldown and cooldown > 0 then return Wake(cooldown) end
    local entry = { icon = C_Spell.GetSpellTexture(spell), key = family, items = family.items, item = item }
    if not item then entry.spell, entry.unit = spell, "player" end
    list[#list + 1] = entry
end

local function PetFoods()
    local text = S.Get("petFoods")
    if text == petFoodText then return petFoods end
    petFoodText, petFoods = text, {}
    local seen = {}
    for id in tostring(text or ""):gmatch("%d+") do
        id = tonumber(id)
        if not seen[id] then
            seen[id] = true
            petFoods[#petFoods + 1] = id
        end
    end
    return petFoods
end

local function PetEating()
    for i = 1, MAX_AURAS do
        local aura = C_UnitAuras.GetAuraDataByIndex("pet", i, "HELPFUL")
        if not aura or Secret(aura.spellId) then return nil end
        if aura.spellId == FEED_PET_EFFECT then return aura end
    end
end

local function OnPet(list, family, spell)
    if not UnitExists("pet") or UnitIsDeadOrGhost("pet") then return end
    local happiness = C_PetInfo.GetPetHappiness()
    if not happiness or happiness >= PET_HAPPY then return end
    local eating = PetEating()
    if eating then
        local left = Left(eating)
        if left then Wake(left) end
        return
    end
    local foods = PetFoods()
    local item = FirstCarried(foods)
    local entry = { icon = C_Spell.GetSpellTexture(spell), key = family, feed = true }
    if item then
        entry.items, entry.item = foods, item
        local name = C_Item.GetItemNameByID(item)
        if not name then ItemIcon(item) end
        entry.tip = ns.L("Feed Pet: %s", name or item)
    else
        entry.spell = spell
        entry.tip = ns.L("No food from your Pet Food list in your bags: a click casts Feed Pet. Drag a food here to add it.")
    end
    list[#list + 1] = entry
end

local function CustomBuffs()
    local text = S.Get("personalBuffExtra")
    if text == customText then return custom end
    customText, custom = text, {}
    local seen = {}
    for id in tostring(text or ""):gmatch("%d+") do
        id = tonumber(id)
        if not seen[id] then
            seen[id] = true
            custom[#custom + 1] = { spells = { id }, custom = true }
        end
    end
    return custom
end

local function PersonalBuffs(list, buffs)
    if UnitIsDeadOrGhost("player") or S.Get("hideResting") and IsResting() then return end
    local _, class = UnitClass("player")
    local warn = PersonalWarn()
    for _, family in ipairs(D.PERSONAL) do
        local spell = family.class == class and PersonalPicked(family) and Knows(family.spells)
        if spell and family.tankTalent and not (C_SpellBook.IsSpellKnown(family.tankTalent) or IsTank("player")) then
            spell = nil
        end
        if spell and TankOnly(family) and GetNumGroupMembers() > 0 then
            OnTanks(list, family, buffs, warn, spell)
            spell = nil
        end
        if spell and family.group then
            if GetNumGroupMembers() > 0 then OnGroup(list, family, buffs, warn, spell) end
            spell = nil
        end
        if spell and family.pet then
            OnPet(list, family, spell)
            spell = nil
        end
        if spell then
            if family.key == "imbue" and lastImbue and C_SpellBook.IsSpellKnown(lastImbue) then
                spell = lastImbue
            end
            local has, aura = Has(family, buffs, family.seconds and S.Get(family.seconds) or warn)
            if family.lines and aura then lastArmor = aura.spellId end
            local timed = S.Get("personalBuffTimers") and not (family.weapons or family.target or family.toggle)
            if not has or timed then
                local choices
                if family.lines then
                    choices = {}
                    for _, line in ipairs(family.lines) do
                        local best = Knows(line)
                        choices[#choices + 1] = best
                        for _, id in ipairs(line) do
                            if id == lastArmor then spell = best or spell end
                        end
                    end
                end
                local entry = { icon = C_Spell.GetSpellTexture(spell), aura = aura, key = family }
                if timed then
                    entry.up, entry.watch = has or nil, WatchSet(family.auras or family.spells)
                end
                if choices and #choices > 1 then entry.spells = choices end
                if family.items then
                    entry.items, entry.item = family.items, FirstCarried(family.items)
                    entry.slot = MissingSlot(family.weapons, warn, IMBUE)
                    if family.conjure and not entry.item then entry.spell, entry.unit = spell, "player" end
                else
                    entry.spell, entry.unit = spell, family.target and "target" or "player"
                end
                list[#list + 1] = entry
            end
        end
    end
    for _, family in ipairs(CustomBuffs()) do
        local spell = Knows(family.spells)
        if spell then
            local has, aura = Has(family, buffs, warn)
            if not has then
                list[#list + 1] = { icon = C_Spell.GetSpellTexture(spell), aura = aura, key = family,
                    spell = spell, unit = "player" }
            end
        end
    end
end

local Reminders = {}
A.Buffs = Reminders

Reminders.GROUP_UNIT = GROUP_UNIT
Reminders.Carried = Carried
Reminders.ConsumablePicked = ConsumablePicked
Reminders.GroupPicked = GroupPicked
Reminders.Left = Left
Reminders.Picked = Picked
Reminders.PersonalPicked = PersonalPicked
Reminders.PersonalWarn = PersonalWarn
Reminders.CustomBuffs = CustomBuffs
Reminders.PetFoods = PetFoods
Reminders.Secret = Secret
Reminders.ShowsHere = ShowsHere

function Reminders.WatchesLevel()
    return (S.Get("consumablesMaxHide") or S.Get("raidBuffsMaxHide") or S.Get("personalBuffsMaxHide")
        or S.Get("sleepingBag"))
        and UnitLevel("player") < MAX_LEVEL
end

function Reminders.NoteLevel(level)
    leveledTo = level
end

function Reminders.InRange(entry)
    local count = 0
    if not entry.rangeSpell or InCombatLockdown() or C_Secrets.ShouldAurasBeSecret() then return count end
    for _, unit in ipairs(entry.rangeUnits) do
        if UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit) then
            if UnitIsUnit(unit, "player") then
                count = count + 1
            else
                local inRange = C_Spell.IsSpellInRange(entry.rangeSpell, unit)
                if not Secret(inRange) and inRange == true then count = count + 1 end
            end
        end
    end
    return count
end

function Reminders.On()
    return S.Get("enabled")
end

function Reminders.ForgetBags()
    carried = nil
end

function Reminders.EachProfessionCooldown(fn)
    ReadSkills()
    local records = ns.AccountSettings().professionCooldowns
    local saved = type(records) == "table" and records[ns.CharKey(records)]
    local ready = saved and saved.ready or {}
    for _, cooldown in ipairs(D.PROFESSION_COOLDOWNS) do
        local left = OwnCooldown(cooldown, ready)
        if left then fn(CooldownName(cooldown), left) end
    end
end

function Reminders.WatchesTarget()
    if not S.Get("personalBuffs") then return false end
    local _, class = UnitClass("player")
    for _, family in ipairs(D.PERSONAL) do
        if family.target and family.class == class and PersonalPicked(family) then return true end
    end
    return false
end

function Reminders.WatchesTanks()
    if not S.Get("personalBuffs") then return false end
    local _, class = UnitClass("player")
    for _, family in ipairs(D.PERSONAL) do
        if TankOnly(family) and family.class == class and PersonalPicked(family) then return true end
    end
    return false
end

function Reminders.WatchesGroup()
    if not S.Get("personalBuffs") then return false end
    local _, class = UnitClass("player")
    for _, family in ipairs(D.PERSONAL) do
        if (family.group or TankOnly(family)) and family.class == class and PersonalPicked(family) then return true end
    end
    return false
end

function Reminders.WatchesPet()
    if not S.Get("personalBuffs") then return false end
    local _, class = UnitClass("player")
    for _, family in ipairs(D.PERSONAL) do
        if family.pet and family.class == class and PersonalPicked(family) then return true end
    end
    return false
end

function Reminders.AddPetFood(itemID)
    if select(6, C_Item.GetItemInfoInstant(itemID)) ~= Enum.ItemClass.Consumable then return false end
    local keep = { itemID }
    for _, id in ipairs(PetFoods()) do
        if id ~= itemID then keep[#keep + 1] = id end
    end
    S.Set("petFoods", table.concat(keep, ", "))
    return true
end

function Reminders.WatchesRole()
    if not S.Get("personalBuffs") then return false end
    local _, class = UnitClass("player")
    for _, family in ipairs(D.PERSONAL) do
        if family.tankTalent and family.class == class and PersonalPicked(family) then return true end
    end
    return false
end

function Reminders.WatchesImbue()
    if not S.Get("personalBuffs") then return false end
    local _, class = UnitClass("player")
    for _, family in ipairs(D.PERSONAL) do
        if family.key == "imbue" and family.class == class and PersonalPicked(family) then
            return Knows(family.spells) ~= nil
        end
    end
    return false
end

local function Casts(family, spellID)
    for _, id in ipairs(family.spells) do
        if id == spellID then return true end
    end
    return false
end

function Reminders.CastCovers(key, spellID, onSelf)
    for _, family in ipairs(D.PERSONAL) do
        if family == key then
            return not (family.weapons or family.conjure) and (onSelf or not family.others) and Casts(family, spellID)
        end
    end
    for _, family in ipairs(custom) do
        if family == key then return Casts(family, spellID) end
    end
    for _, family in ipairs(D.RAID) do
        if family == key then return onSelf == true and Casts(family, spellID) end
    end
    return false
end

function Reminders.WeaponCovered(key)
    if key == "weapon" then return MissingSlot(WEAPON_SLOTS, S.Get("consumablesMinutes") * SECONDS, TEMPORARY) == nil end
    return type(key) == "table" and key.weapons ~= nil and MissingSlot(key.weapons, PersonalWarn(), IMBUE) == nil
end

function Reminders.NoteImbueCast(spellID)
    for _, family in ipairs(D.PERSONAL) do
        if family.key == "imbue" then
            for _, id in ipairs(family.spells) do
                if id == spellID then
                    lastImbue = spellID
                    return true
                end
            end
            return false
        end
    end
    return false
end

function Reminders.NoteProfessionCast(spellID)
    if not S.Get("professionCooldowns") then return false end
    local cooldown = PROFESSION_CASTS[spellID]
    if not cooldown then return false end
    if cooldown.hours then
        local records = CooldownRecords()
        local me = ns.CharKey(records)
        records[me] = records[me] or { ready = {} }
        records[me].ready[cooldown.key] = time() + cooldown.hours * HOUR
    end
    return true
end

function Reminders.BagBusy()
    return BagCooldown() ~= 0
end

function Reminders.NoteFoodCast(spellID)
    if not D.FOOD_SPELLS[spellID] then return false end
    local icon = FoodItemIcon(spellID) or C_Spell.GetSpellTexture(spellID)
    local account = ns.AccountSettings()
    if not icon or account.lastFoodIcon == icon then return false end
    account.lastFoodIcon = icon
    return true
end

local function UsedIcon(items, spellID)
    for _, id in ipairs(items) do
        local _, spell = C_Item.GetItemSpell(id)
        if spell == spellID then return D.WEAPON_ICONS[id] or C_Item.GetItemIconByID(id) end
    end
end

function Reminders.NoteUseCast(spellID)
    if not LastUsed() or InCombatLockdown() then return false end
    local category, icon = "weapon", UsedIcon(D.WEAPON_ITEMS, spellID)
    if not icon then
        for _, name in ipairs(CATEGORY_ORDER) do
            local group = D.DEFAULT_GROUPS[name]
            icon = not group.wellFed and UsedIcon(group.items, spellID)
            if icon then
                category = name
                break
            end
        end
    end
    local account = ns.AccountSettings()
    local icons = account.lastIcons or {}
    if not icon or icons[category] == icon then return false end
    icons[category] = icon
    account.lastIcons = icons
    return true
end

Reminders.ItemIcon = ItemIcon

function Reminders.RaidSample()
    if not S.Get("raidBuffs") then return nil end
    local own = S.Get("raidBuffsOwn")
    local hideBlessings = HideBlessings()
    for _, family in ipairs(D.RAID) do
        if Picked(family) and not (hideBlessings and family.class == "PALADIN")
            and (Knows(family.spells) or not (own or family.talent)) then return family.spells[1] end
    end
end

function Reminders.AurasChanged(unit)
    if unit then fresh[unit] = nil else wipe(fresh) end
end

function Reminders.Requested(itemID)
    return requested[itemID] == true
end

function Reminders.WakeAt()
    return wakeAt
end

function Reminders.Hide(key)
    local char = forgetChar[key]
    if not char then
        hidden[key] = true
        return
    end
    local records = CooldownRecords()
    local other = records[char]
    if not other then return end
    other.ready[forgetCooldown[key]] = nil
    if not next(other.ready) then records[char] = nil end
end

function Reminders.Collect()
    if InCombatLockdown() or C_Secrets.ShouldAurasBeSecret() then return nil end
    local buffs = Buffs("player")
    if not buffs then return nil end
    local list = {}
    wakeAt = nil
    local _, zone = IsInInstance()
    if ShowsHere("consumables", zone) and not (S.Get("hideResting") and IsResting()) then
        Consumables(list, buffs)
        if S.Get("otherBuffs") then OtherBuffs(list, buffs) end
        if S.Get("weaponEnhancements") then WeaponEnhancement(list) end
        for _, entry in ipairs(list) do entry.consumable = true end
    end
    if S.Get("sleepingBag") then SleepingBag(list, buffs, zone) end
    if S.Get("elementalAttractor") then Attractor(list, buffs, zone) end
    if S.Get("professionCooldowns") then ProfessionCooldowns(list, zone) end
    if S.Get("personalBuffs") and ShowsHere("personalBuffs", zone) then PersonalBuffs(list, buffs) end
    if S.Get("raidBuffs") and ShowsHere("raidBuffs", zone) then RaidBuffs(list, buffs) end
    for i = #list, 1, -1 do
        if hidden[list[i].key] then table.remove(list, i) end
    end
    return list
end
