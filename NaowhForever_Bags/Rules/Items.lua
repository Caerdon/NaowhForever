-- Items.lua: one slot's item facts for search and categories, read once per item and kept until the slot changes.
local ns = _G.NaowhForever

local GetContainerItemInfo = C_Container.GetContainerItemInfo
local GetContainerItemQuestInfo = C_Container.GetContainerItemQuestInfo
local GetItemInfo = C_Item.GetItemInfo
local GetItemInfoInstant = C_Item.GetItemInfoInstant
local GetDetailedItemLevelInfo = C_Item.GetDetailedItemLevelInfo
local IsNewItem = C_NewItems.IsNewItem

local B = ns.Bags
local C = B.C

local POOR = Enum.ItemQuality.Poor
local BIND_ON_EQUIP = 2
local GEAR = { [Enum.ItemClass.Weapon] = true, [Enum.ItemClass.Armor] = true }
local SET_JOIN = " "

local facts = {}
local sets, setsDirty = {}, true

local Items = {}
B.Items = Items

local function Lower(text)
    return text and text ~= "" and text:lower() or nil
end

local function ReadSets()
    setsDirty = false
    wipe(sets)
    for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
        local name = C_EquipmentSet.GetEquipmentSetInfo(setID)
        local ids = C_EquipmentSet.GetItemIDs(setID)
        for _, id in pairs(ids or {}) do
            if type(id) == "number" and id > 0 and name then
                sets[id] = sets[id] and sets[id] .. SET_JOIN .. name:lower() or name:lower()
            end
        end
    end
end

function Items.SetsChanged()
    setsDirty = true
end

function Items.SetOf(id)
    if setsDirty then ReadSets() end
    return sets[id]
end

function Items.Tool(id, classID, subclassID)
    return C.TOOLS[id] == true or (classID == Enum.ItemClass.Weapon and subclassID == C.FISHING_POLE)
end

local function Read(f, info, bag, slot)
    local id = info.itemID
    local _, itemType, subType, equipLoc, _, classID, subclassID = GetItemInfoInstant(id)
    local name, _, _, _, level, _, _, _, _, _, price, _, _, bindType = GetItemInfo(info.hyperlink)
    local quest = GetContainerItemQuestInfo(bag, slot)
    f.id, f.link, f.count, f.quality = id, info.hyperlink, info.stackCount or 1, info.quality
    f.name = Lower(name or info.itemName)
    f.type, f.subtype = Lower(itemType), Lower(subType)
    f.slot = Lower(equipLoc and _G[equipLoc])
    f.classID, f.subclassID = classID, subclassID
    f.level = level
    f.price = price or 0
    f.ilvl = GEAR[classID] and GetDetailedItemLevelInfo(info.hyperlink) or nil
    f.bound = info.isBound == true
    f.boe = not f.bound and bindType == BIND_ON_EQUIP
    f.quest = quest ~= nil and (quest.isQuestItem or quest.questID ~= nil) or classID == Enum.ItemClass.Questitem
    f.questID = quest and quest.questID
    f.noValue = info.hasNoValue == true
    f.gear = GEAR[classID] == true
    f.tool = Items.Tool(id, classID, subclassID)
    f.complete = name ~= nil
end

local function Junk(f)
    if f.locked then return false end
    if f.quality == POOR and not f.noValue then return true end
    local scrap = ns.ScrapMarker
    return scrap ~= nil and scrap.IsScrap(f.id) == true
end

function Items.Fresh(f)
    f.locked = B.Lock.Is(f.id)
    f.junk = Junk(f)
    f.set = Items.SetOf(f.id)
    f.bis = ns.IsBisItem ~= nil and ns.IsBisItem(f.id) == true
    return f
end

function Items.Facts(bag, slot)
    local key = bag * 1000 + slot
    local info = GetContainerItemInfo(bag, slot)
    if not info then
        facts[key] = nil
        return nil
    end
    local f = facts[key]
    if not (f and f.complete and f.link == info.hyperlink and f.count == info.stackCount) then
        f = f or {}
        facts[key] = f
        Read(f, info, bag, slot)
    end
    f.new = IsNewItem(bag, slot) == true
    return Items.Fresh(f)
end

function Items.FromLink(link, count)
    local f = {}
    local id = C_Item.GetItemInfoInstant(link)
    if not id then return nil end
    local _, itemType, subType, equipLoc, _, classID, subclassID = GetItemInfoInstant(id)
    local name, _, quality, _, level, _, _, _, _, _, price, _, _, bindType = GetItemInfo(link)
    f.id, f.link, f.count, f.quality = id, link, count or 1, quality
    f.name = Lower(name)
    f.type, f.subtype = Lower(itemType), Lower(subType)
    f.slot = Lower(equipLoc and _G[equipLoc])
    f.classID, f.subclassID, f.level, f.price = classID, subclassID, level, price or 0
    f.ilvl = GEAR[classID] and GetDetailedItemLevelInfo(link) or nil
    f.boe = bindType == BIND_ON_EQUIP
    f.quest = classID == Enum.ItemClass.Questitem
    f.gear = GEAR[classID] == true
    f.tool = Items.Tool(id, classID, subclassID)
    f.complete = name ~= nil
    return Items.Fresh(f)
end
