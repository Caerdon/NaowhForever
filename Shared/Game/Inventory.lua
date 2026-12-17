-- Inventory.lua: what each character holds in its bags, bank and mail as last seen, kept only while something reads it (Shared.Inventory).
local ns = _G.NaowhForever

local STORE = "inventory"
local VERSION = 1
local LEGACY = "legacy:"
local LEGACY_JOIN = ":"
local REALM_JOIN = "-"
local REALM_SPLIT = "^(.*)%-([^%-]*)$"
local OLD_ALTS, OLD_BANK = "alts", "marketBank"
local PLACES = { "bags", "bank", "mail" }
local BANK_VISITS = { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }
local BANK_CHANGES = { "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED" }

local readers, wanted, listeners = {}, {}, {}
local events, here, mine, bankOpen, pending
local GetContainerNumSlots, GetContainerItemID, GetContainerItemInfo, GetStackCount

local function Copy(list)
    if type(list) ~= "table" then return nil end
    local out = {}
    for k, v in pairs(list) do out[k] = v end
    return out
end

local function Child(t, key)
    local child = t[key]
    if type(child) ~= "table" then
        child = {}
        t[key] = child
    end
    return child
end

local function Emptied(t, key)
    return wipe(Child(t, key))
end

local function Record(chars, key)
    local rec = Child(chars, key)
    Child(rec, "counts")
    Child(rec, "bound")
    Child(rec, "novalue")
    Child(rec, "at")
    return rec
end

local function MigrateAlts(account, chars)
    local alts = account[OLD_ALTS]
    if type(alts) ~= "table" then return end
    for realmKey, names in pairs(alts) do
        local realm, faction = tostring(realmKey):match(REALM_SPLIT)
        for name, c in pairs(type(names) == "table" and names or {}) do
            if type(c) == "table" and (c.bags or c.bank or c.mail) then
                local rec = Record(chars, LEGACY .. realmKey .. LEGACY_JOIN .. name)
                rec.name, rec.realm, rec.faction, rec.class = name, realm or realmKey, faction or "", c.class
                for _, place in ipairs(PLACES) do rec.counts[place] = Copy(c[place]) end
            end
        end
    end
end

local function MigrateBank(account, chars)
    local old = account[OLD_BANK]
    if type(old) ~= "table" then return end
    for guid, data in pairs(old) do
        local had = type(chars[guid]) == "table" and type(chars[guid].counts) == "table" and chars[guid].counts.bank
        if type(data) == "table" and data.at and not had then
            local rec = Record(chars, guid)
            local all = Copy(data.items) or {}
            for id, n in pairs(type(data.bound) == "table" and data.bound or {}) do all[id] = (all[id] or 0) + n end
            rec.counts.bank, rec.bound.bank, rec.at.bank = all, Copy(data.bound) or {}, data.at
        end
    end
end

local Inventory = {}
ns.Shared.Inventory = Inventory

function Inventory.Root()
    local account = ns.AccountSettings()
    local root = Child(account, STORE)
    local chars = Child(root, "chars")
    Child(root, "guilds")
    if root.version ~= VERSION then
        MigrateAlts(account, chars)
        MigrateBank(account, chars)
        root.version = VERSION
    end
    return root
end

function Inventory.Name()
    local full = GetUnitName("player", true)
    return full and full:match("^[^-]+") or UnitName("player")
end

local function Merge(chars, rec, name)
    local key = LEGACY .. rec.realm .. REALM_JOIN .. rec.faction .. LEGACY_JOIN .. tostring(name)
    local old = chars[key]
    if type(old) ~= "table" then return end
    if old.class == nil or old.class == rec.class then
        for _, place in ipairs(PLACES) do
            if rec.counts[place] == nil and type(old.counts) == "table" then rec.counts[place] = old.counts[place] end
        end
        chars[key] = nil
    end
end

function Inventory.Mine()
    local guid = UnitGUID("player")
    if not guid then return end
    local chars = Inventory.Root().chars
    if mine and chars[guid] == mine then return mine end
    local rec = Record(chars, guid)
    rec.name, rec.realm = Inventory.Name(), ns.RealmName()
    rec.faction, rec.class = UnitFactionGroup("player") or "", select(2, UnitClass("player"))
    Merge(chars, rec, rec.name)
    Merge(chars, rec, UnitName("player"))
    mine = rec
    return rec
end

function Inventory.Chars()
    return Inventory.Root().chars
end

function Inventory.SameRealm(rec)
    local me = Inventory.Mine()
    return me ~= nil and rec.realm == me.realm and rec.faction == me.faction
end

function Inventory.Find(name)
    local me = Inventory.Mine()
    if not me then return end
    if name == me.name then return me end
    for _, rec in pairs(Inventory.Chars()) do
        if rec.name == name and rec.realm == me.realm and rec.faction == me.faction then return rec end
    end
end

function Inventory.Count(rec, place, itemID)
    local list = rec and rec.counts and rec.counts[place]
    return list and list[itemID] or 0
end

function Inventory.Forget(realmKey, name)
    local me = Inventory.Mine()
    if not me then return end
    local chars = Inventory.Chars()
    for key, rec in pairs(chars) do
        if rec ~= me and rec.name == name and rec.realm and rec.realm .. REALM_JOIN .. (rec.faction or "") == realmKey then
            chars[key] = nil
        end
    end
end

function Inventory.OnChange(fn)
    listeners[#listeners + 1] = fn
end

local function Seen(rec, place)
    rec.at[place] = time()
    for i = 1, #listeners do listeners[i](place) end
end

function Inventory.Put(place, items)
    local rec = Inventory.Mine()
    if not rec then return end
    rec.counts[place] = items
    Seen(rec, place)
end

local function ScanBags()
    local rec = Inventory.Mine()
    if not rec then return end
    local into = Emptied(rec.counts, "bags")
    for bag = BACKPACK_CONTAINER, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, GetContainerNumSlots(bag) do
            local itemID = GetContainerItemID(bag, slot)
            if itemID then
                here:SetBagAndSlot(bag, slot)
                into[itemID] = (into[itemID] or 0) + GetStackCount(here)
            end
        end
    end
    Seen(rec, "bags")
end

local all, bound, novalue = {}, {}, {}

local function ReadBank()
    wipe(all)
    wipe(bound)
    wipe(novalue)
    for bag = Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_9 do
        for slot = 1, GetContainerNumSlots(bag) do
            local info = GetContainerItemInfo(bag, slot)
            if info then
                local id, n = info.itemID, info.stackCount or 1
                all[id] = (all[id] or 0) + n
                if info.isBound then bound[id] = (bound[id] or 0) + n end
                if info.hasNoValue then novalue[id] = true end
            end
        end
    end
end

local function PublishBank()
    pending = false
    local rec = Inventory.Mine()
    if not rec then return end
    rec.counts.bank, all = all, rec.counts.bank or {}
    rec.bound.bank, bound = bound, rec.bound.bank or {}
    rec.novalue.bank, novalue = novalue, rec.novalue.bank or {}
    Seen(rec, "bank")
end

local function Later()
    if pending and bankOpen then PublishBank() end
end

local function BankChanged()
    ReadBank()
    if pending then return end
    pending = true
    C_Timer.After(0, Later)
end

local function OnEvent(_, event)
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        for _, name in ipairs(BANK_CHANGES) do events:RegisterEvent(name) end
        ReadBank()
        PublishBank()
    elseif event == "BANKFRAME_CLOSED" then
        if not bankOpen then return end
        bankOpen = false
        for _, name in ipairs(BANK_CHANGES) do events:UnregisterEvent(name) end
        if wanted.bags then events:RegisterEvent("BAG_UPDATE_DELAYED") end
        if pending then return PublishBank() end
        local rec = Inventory.Mine()
        if rec then Seen(rec, "bank") end
    elseif event == "BAG_UPDATE_DELAYED" then
        if wanted.bags then ScanBags() end
        if bankOpen then BankChanged() end
    else
        BankChanged()
    end
end

local function Apply()
    wipe(wanted)
    for _, places in pairs(readers) do
        for place, on in pairs(places) do
            if on then wanted[place] = true end
        end
    end
    if events then events:UnregisterAllEvents() end
    if not wanted.bank then bankOpen, pending = false, false end
    if not next(wanted) then return end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
        here = ItemLocation:CreateEmpty()
        GetContainerNumSlots, GetContainerItemID = C_Container.GetContainerNumSlots, C_Container.GetContainerItemID
        GetContainerItemInfo, GetStackCount = C_Container.GetContainerItemInfo, C_Item.GetStackCount
    end
    if wanted.bags then
        events:RegisterEvent("BAG_UPDATE_DELAYED")
        ScanBags()
    end
    if wanted.bank then
        for _, name in ipairs(BANK_VISITS) do events:RegisterEvent(name) end
        if bankOpen then
            for _, name in ipairs(BANK_CHANGES) do events:RegisterEvent(name) end
        end
    end
end

function Inventory.Want(reader, places)
    readers[reader] = places
    Apply()
end
