-- Lists.lua: your BiS lists, their old formats, and the ns calls that change them (B.Lists).
local ns = _G.NaowhForever

local B = ns.BiS
local C = B.C
local R = B.Rankings
local Items = ns.Shared.Items
local SLOT_NAME = Items.SLOT_NAME
local Picks, Store = B.Picks, B.Store
local REPLACED = ns.Shared.Replaced
local SW = ns.StatWeights

local NAME_MAX = C.NAME_MAX
local TEXT_DEFAULT_NAME = "My BiS"
local TEXT_NOT_FITTED = ns.L("Your BiS list now keeps a ranked list per slot. These did not fit: ")
local TEXT_NAME_EMPTY = ns.L("the name is empty")
local TEXT_NAME_TAKEN = ns.L("that name is taken")
local TEXT_NOT_GEAR = ns.L("That is not an item you can equip.")
local TEXT_ADDED = ns.L("Added %s to your BiS %s.")
local TEXT_ADDED_AS = ns.L("Added %s to your BiS %s as #%d.")
local TEXT_AUTO_NAME = ns.L("Auto %s")
local READY = {
    preRaid = { read = "PreRaid", name = ns.L("Pre-raid BiS %s") },
    raid = { read = "Raid", name = ns.L("Raid BiS %s") },
}
local FREE_NAME = "%s %d"
local SPEC_SHORT = "^(.-)%s+%S+$"
local NONE = {}

local lookup
local before = {}
local forever = setmetatable({}, { __mode = "k" })

local function ClassLists()
    local account = ns.AccountSettings()
    local class = SW.Class()
    account.bisLists = account.bisLists or {}
    local store = account.bisLists[class] or { lists = {}, nextID = 1 }
    account.bisLists[class] = store
    account.bisActive = account.bisActive or {}
    account.bisClassActive = account.bisClassActive or {}
    account.bisSpecActive = account.bisSpecActive or {}
    return store, account
end

local function SpecOf(key)
    for _, spec in ipairs(R.ClassSpecs()) do
        if spec.key == key then return spec end
    end
end

local function SpecOnly(list)
    return list.specOnly == true and SpecOf(list.spec) ~= nil
end

local function FindList(store, id)
    for _, l in ipairs(store.lists) do
        if l.id == id then return l end
    end
end

local function SpecMemory(account, key)
    local memory = account.bisSpecActive[key] or {}
    account.bisSpecActive[key] = memory
    return memory
end

local function AddList(store, list)
    list.id = store.nextID
    store.nextID = store.nextID + 1
    store.lists[#store.lists + 1] = list
    return list
end

local function Taken(store, name, except)
    for _, l in ipairs(store.lists) do
        if l ~= except and l.name:lower() == name:lower() then return true end
    end
    return false
end

local function FreeName(store, name)
    local try, n = name, 1
    while Taken(store, try) do
        n = n + 1
        try = FREE_NAME:format(name, n)
    end
    return try
end

local function CharKey()
    local account = ns.AccountSettings()
    local planned = SW.Planned()
    if planned then return planned.plan.charKey end
    ns.CharKey(account.bis)
    ns.CharKey(account.bisActive)
    ns.CharKey(account.bisClassActive)
    return ns.CharKey(account.bisSpecActive)
end

local function Use(list)
    local _, account = ClassLists()
    local key = CharKey()
    account.bisActive[key] = list.id
    if SpecOnly(list) then
        SpecMemory(account, key)[list.spec] = list.id
    else
        account.bisClassActive[key] = list.id
        if list.spec then SpecMemory(account, key)[list.spec] = nil end
    end
end

local function ClassList(store, account, key)
    local id, first = account.bisClassActive[key], nil
    for _, l in ipairs(store.lists) do
        if not SpecOnly(l) then
            if l.id == id then return l end
            first = first or l
        end
    end
    return first or AddList(store, { name = FreeName(store, ns.L(TEXT_DEFAULT_NAME)) })
end

local function FreeSlot(slots, itemID)
    for _, s in ipairs(Items.SlotsFor(itemID) or NONE) do
        if not slots[s] then return s end
    end
end

local function SlotItems(list)
    local dropped = {}
    list.slots = {}
    for _, id in ipairs(list.items or NONE) do
        local slot = FreeSlot(list.slots, id)
        if slot then list.slots[slot] = id else dropped[#dropped + 1] = Items.Name(id) end
    end
    list.items = nil
    if #dropped > 0 then ns.Print(TEXT_NOT_FITTED .. table.concat(dropped, ", ")) end
end

local function MoveOwnList(store, account, key)
    local old = account.bis and account.bis[key]
    if not old then return end
    old.name = FreeName(store, (not old.name or old.name == TEXT_DEFAULT_NAME) and UnitName("player") or old.name)
    account.bisActive[key] = AddList(store, old).id
    account.bis[key] = nil
end

local function RankOldPicks(list)
    for slot, set in pairs(list.extra) do
        if not set[1] then
            list.extra[slot] = R.Ranked(set, R.Ranking(list.spec, slot))
            Store(list, slot, Picks(list, slot))
        end
    end
end

local function UseForeverItems(list)
    if forever[list] then return end
    forever[list] = true
    for _, gear in ipairs(Items.GEAR_SLOTS) do
        local out, seen, changed = {}, {}, false
        for _, id in ipairs(Picks(list, gear[1])) do
            local new = REPLACED[id]
            changed = changed or new ~= nil
            id = new or id
            if not seen[id] then
                seen[id] = true
                out[#out + 1] = id
            end
        end
        if changed then Store(list, gear[1], out) end
    end
end

local function List()
    local store, account = ClassLists()
    local key = CharKey()
    MoveOwnList(store, account, key)
    local list = FindList(store, account.bisActive[key]) or ClassList(store, account, key)
    account.bisActive[key] = list.id
    list.extra = list.extra or {}
    if not list.slots then SlotItems(list) end
    RankOldPicks(list)
    UseForeverItems(list)
    return list
end

local function ShownSpec(list)
    local first = R.ClassSpecs()[1]
    return list.spec or (first and first.key)
end

local function SwapPicks(list, key)
    local previous = ShownSpec(list)
    if not key or key == previous then
        list.spec = previous
        return list
    end
    list.bySpec = list.bySpec or {}
    if previous then
        list.bySpec[previous] = { slots = list.slots, extra = list.extra, route = list.route, enchants = list.enchants }
    end
    local picks = list.bySpec[key] or { slots = {}, extra = {} }
    list.slots, list.extra, list.route, list.spec = picks.slots, picks.extra, picks.route, key
    list.enchants = picks.enchants
    return list
end

local function PicksOn(list, key)
    if key == ShownSpec(list) then return list.slots, list.extra or NONE, list.route end
    local parked = list.bySpec and list.bySpec[key]
    if parked then return parked.slots or NONE, parked.extra or NONE, parked.route end
end

local function Copied(from)
    local slots, extra = {}, {}
    local picked, more, route = from.picks, from.extra or NONE, nil
    if not picked then
        local source = FindList((ClassLists()), from.id)
        if source then picked, more, route = PicksOn(source, from.spec) end
    end
    if not picked then return slots, extra end
    for slot in pairs(from.slots) do
        if picked[slot] then
            slots[slot] = picked[slot]
            if more[slot] then extra[slot] = { unpack(more[slot]) } end
        end
    end
    return slots, extra, route and { unpack(route) }
end

local function SwitchSpec(key)
    local list = List()
    if not key or key == ShownSpec(list) then return SwapPicks(list, key) end
    local store, account = ClassLists()
    local char = CharKey()
    local mine = FindList(store, SpecMemory(account, char)[key])
    if mine and SpecOnly(mine) and mine.spec == key then
        account.bisActive[char] = mine.id
        return List()
    end
    if SpecOnly(list) then
        account.bisActive[char] = ClassList(store, account, char).id
        list = List()
    end
    return SwapPicks(list, key)
end

local function Rebuild()
    lookup = {}
    local list = List()
    for slot in pairs(SLOT_NAME) do
        for rank, id in ipairs(Picks(list, slot)) do
            if not lookup[id] or rank < lookup[id] then lookup[id] = rank end
        end
    end
end

local function Changed()
    Rebuild()
    B.ListChanged()
end

local function CleanName(name)
    name = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
    if name == "" then return nil end
    return (name:sub(1, NAME_MAX):gsub("|", "||"))
end

local function SamePicks(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end
    return true
end

local function Edit(list, slot, change, ...)
    local picks = Picks(list, slot)
    if list.auto then Picks(list, slot, before) end
    change(picks, ...)
    Store(list, slot, picks)
    if list.auto and not SamePicks(picks, before) then
        list.kept = list.kept or {}
        list.kept[slot] = true
    end
end

local function IndexOf(picks, itemID)
    for i = 1, #picks do
        if picks[i] == itemID then return i end
    end
end

local function Append(picks, itemID)
    if not IndexOf(picks, itemID) then picks[#picks + 1] = itemID end
end

local function Drop(picks, itemID)
    local i = IndexOf(picks, itemID)
    if i then table.remove(picks, i) end
end

local function Step(picks, itemID, step)
    local i = IndexOf(picks, itemID)
    local j = i and i + step
    if j and picks[j] then picks[i], picks[j] = picks[j], itemID end
end

local function Top(picks, itemID)
    local i = IndexOf(picks, itemID)
    if i and i > 1 then
        table.remove(picks, i)
        table.insert(picks, 1, itemID)
    end
end

local L = {}
B.Lists = L
L.FreeSlot = FreeSlot
L.List = List
L.Changed = Changed

function L.CurrentSpec()
    local specs = R.ClassSpecs()
    local key = List().spec
    for _, spec in ipairs(specs) do
        if spec.key == key then return spec end
    end
    return specs[1]
end

function L.SpecShort(spec)
    return spec.name:match(SPEC_SHORT) or spec.name
end

L.SpecOnly = SpecOnly

function L.All()
    return (ClassLists()).lists
end

function L.PicksOn(id, key)
    local list = FindList((ClassLists()), id)
    if list then return PicksOn(list, key) end
end

function L.AddList(name, spec, slots, extra, specOnly, route)
    local store = ClassLists()
    local list = AddList(store, { name = FreeName(store, name), spec = spec, slots = slots, extra = extra, route = route,
        specOnly = specOnly == true and SpecOf(spec) ~= nil or nil })
    Use(list)
    Changed()
    return list
end

function L.SlotOf(itemID)
    local list, best, bestRank = List(), nil, nil
    for slot in pairs(SLOT_NAME) do
        local picks = Picks(list, slot)
        for rank = 1, #picks do
            if picks[rank] == itemID and (not bestRank or rank < bestRank) then best, bestRank = slot, rank end
        end
    end
    return best
end

SW.OnPlan(function()
    lookup = nil
    B.ListChanged()
end)

function ns.IsBisItem(itemID)
    if not (B.On() and itemID) then return nil end
    if not lookup then Rebuild() end
    return lookup[itemID]
end

function ns.BisListIsEmpty()
    return next(List().slots) == nil
end

function ns.SetBisSpec(key)
    for _, spec in ipairs(R.ClassSpecs()) do
        if spec.key == key then
            SwitchSpec(key)
            return Changed()
        end
    end
end

function ns.BisListChoices()
    local id, spec = List().id, L.CurrentSpec()
    local lists = (ClassLists()).lists
    local values, order = {}, {}
    for _, l in ipairs(lists) do
        if not SpecOnly(l) then values[l.id], order[#order + 1] = l.name, l.id end
    end
    local shared = #order
    for _, l in ipairs(lists) do
        if SpecOnly(l) and spec and l.spec == spec.key then values[l.id], order[#order + 1] = l.name, l.id end
    end
    return values, order, id, shared
end

function ns.SelectBisList(id)
    local was = L.CurrentSpec()
    local store, account = ClassLists()
    for _, l in ipairs(store.lists) do
        if l.id == id then
            if was and not SpecOnly(l) then
                account.bisActive[CharKey()] = l.id
                SwapPicks(List(), was.key)
            end
            Use(l)
            return Changed()
        end
    end
end

function ns.NewBisList(name, specOnly, from)
    name = CleanName(name)
    if not name then return false, TEXT_NAME_EMPTY end
    if Taken((ClassLists()), name) then return false, TEXT_NAME_TAKEN end
    local current = L.CurrentSpec()
    local slots, extra, route = {}, {}, nil
    if from then slots, extra, route = Copied(from) end
    L.AddList(name, current and current.key, slots, extra, specOnly, route)
    return true
end

function L.IsAutoList(list, spec)
    return list.auto == true and list.spec == spec.key and SpecOnly(list)
end

function ns.LoadBisAuto()
    local spec = L.CurrentSpec()
    if not spec then return end
    local store = ClassLists()
    local list
    for _, l in ipairs(store.lists) do
        if L.IsAutoList(l, spec) then list = l end
    end
    list = list or AddList(store, { spec = spec.key, specOnly = true, auto = true, slots = {}, extra = {},
        name = FreeName(store, TEXT_AUTO_NAME:format(L.SpecShort(spec))) })
    list.kept = nil
    Use(list)
    B.Auto.Fill(list)
    Changed()
end

function ns.LoadBisReady(field)
    local spec = L.CurrentSpec()
    if not spec then return end
    local ready = READY[field]
    local slots, extra = R[ready.read](spec.key)
    if not slots then return end
    local store = ClassLists()
    local list
    for _, l in ipairs(store.lists) do
        if l.ready == field and l.spec == spec.key and SpecOnly(l) then list = l end
    end
    list = list or AddList(store, { spec = spec.key, specOnly = true, ready = field,
        name = FreeName(store, ready.name:format(L.SpecShort(spec))) })
    list.slots, list.extra = slots, extra
    Use(list)
    Changed()
end

function ns.RenameBisList(name)
    name = CleanName(name)
    if not name then return false, TEXT_NAME_EMPTY end
    local list = List()
    if Taken((ClassLists()), name, list) then return false, TEXT_NAME_TAKEN end
    list.name = name
    Changed()
    return true
end

function ns.DeleteBisList()
    local list = List()
    local spec = SpecOnly(list) and list.spec
    local lists = (ClassLists()).lists
    for i, l in ipairs(lists) do
        if l == list then
            table.remove(lists, i)
            break
        end
    end
    if spec then SwitchSpec(spec) end
    Changed()
end

function ns.AddBisPick(slot, itemID)
    Edit(List(), slot, Append, itemID)
    Changed()
end

function ns.RemoveBisPick(slot, itemID)
    Edit(List(), slot, Drop, itemID)
    Changed()
end

function ns.MoveBisPick(slot, itemID, step)
    Edit(List(), slot, Step, itemID, step)
    Changed()
end

function ns.AddBisItem(value)
    local id = Items.IDFrom(value)
    local fits = id and Items.SlotsFor(id)
    if not fits then
        ns.Print(TEXT_NOT_GEAR)
        return
    end
    if not lookup then Rebuild() end
    if lookup[id] then return end
    local list = List()
    local slot = FreeSlot(list.slots, id)
    ns.AddBisPick(slot or fits[1], id)
    if slot then
        ns.Print(TEXT_ADDED:format(Items.Name(id), Items.SlotName(slot)))
    else
        ns.Print(TEXT_ADDED_AS:format(Items.Name(id), Items.SlotName(fits[1]), #Picks(list, fits[1])))
    end
end

function ns.PromoteBisItem(itemID)
    local list = List()
    for slot in pairs(SLOT_NAME) do Edit(list, slot, Top, itemID) end
    Changed()
end

function ns.RemoveBisItem(itemID)
    local list = List()
    for slot in pairs(SLOT_NAME) do Edit(list, slot, Drop, itemID) end
    Changed()
end

function ns.MoveBisRouteStep(places, index, step)
    local other = places[index + step]
    if not (places[index] and other) then return end
    local list, route, seen = List(), {}, {}
    for i, place in ipairs(places) do
        local name = (i == index and other or i == index + step and places[index] or place).name
        route[i], seen[name] = name, true
    end
    for _, name in ipairs(list.route or NONE) do
        if not seen[name] then
            route[#route + 1], seen[name] = name, true
        end
    end
    list.route = route
    Changed()
end
