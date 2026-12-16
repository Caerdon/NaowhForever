-- Categories.lua: the sections items land in: built-in ones, your own search rules and pinned items, in the order, names and folds you set, and the spots of locked items (Bags.Categories).
local ns = _G.NaowhForever

local B = ns.Bags
local S = B.Settings
local Class = Enum.ItemClass

local ORDER, HIDDEN, FOLDED, NAMES, CUSTOM, PINS, BREAKS, SPOTS =
    "catOrder", "catHidden", "catFolded", "catNames", "catCustom", "catPins", "catBreak", "catSpots"
local CUSTOM_ID = "c%d"
local BUILT_IN = {
    { id = "new", name = ns.L("New") },
    { id = "quest", name = ns.L("Quest") },
    { id = "sets", name = ns.L("Gear Sets") },
    { id = "gear", name = ns.L("Equipment") },
    { id = "tools", name = ns.L("Tools") },
    { id = "consumable", name = ns.L("Consumables") },
    { id = "trade", name = ns.L("Trade Goods") },
    { id = "recipe", name = ns.L("Recipes") },
    { id = "ammo", name = ns.L("Ammo") },
    { id = "container", name = ns.L("Bags") },
    { id = "key", name = ns.L("Keys") },
    { id = "other", name = ns.L("Other") },
    { id = "junk", name = ns.L("Junk") },
}
local BY_CLASS = {
    [Class.Weapon] = "gear", [Class.Armor] = "gear", [Class.Consumable] = "consumable",
    [Class.Tradegoods] = "trade", [Class.Reagent] = "trade", [Class.Recipe] = "recipe",
    [Class.Projectile] = "ammo", [Class.Quiver] = "container", [Class.Container] = "container",
    [Class.Questitem] = "quest", [Class.Key] = "key",
}

local builtIn = {}
for _, cat in ipairs(BUILT_IN) do builtIn[cat.id] = cat end
local ordered, rules, stale = {}, {}, true

local Categories = {}
B.Categories = Categories

local function Custom()
    local list = S.Raw(CUSTOM)
    return type(list) == "table" and list or {}
end

local function Map(key)
    local t = S.Raw(key)
    return type(t) == "table" and t or nil
end

local function Rebuild()
    stale = false
    wipe(ordered)
    wipe(rules)
    local all, seen = {}, {}
    for _, cat in ipairs(BUILT_IN) do all[cat.id] = cat end
    for _, cat in ipairs(Custom()) do all[cat.id] = cat end
    for _, id in ipairs(Map(ORDER) or {}) do
        if all[id] and not seen[id] then
            ordered[#ordered + 1], seen[id] = all[id], true
        end
    end
    for _, cat in ipairs(BUILT_IN) do
        if not seen[cat.id] then ordered[#ordered + 1], seen[cat.id] = cat, true end
    end
    for _, cat in ipairs(Custom()) do
        if not seen[cat.id] then ordered[#ordered + 1], seen[cat.id] = cat, true end
    end
    local hidden = Map(HIDDEN) or {}
    for _, cat in ipairs(ordered) do
        if cat.rule and not hidden[cat.id] then
            local matcher = ns.Shared.Search.Matcher(cat.rule)
            if matcher then rules[#rules + 1] = { id = cat.id, test = matcher } end
        end
    end
end

function Categories.Ordered()
    if stale then Rebuild() end
    return ordered
end

function Categories.Name(id)
    local names = Map(NAMES)
    local own = names and names[id]
    if own then return own end
    local cat = builtIn[id]
    if cat then return cat.name end
    for _, c in ipairs(Custom()) do
        if c.id == id then return c.name end
    end
    return id
end

function Categories.IsCustom(id)
    return builtIn[id] == nil
end

function Categories.Rule(id)
    for _, c in ipairs(Custom()) do
        if c.id == id then return c.rule end
    end
end

function Categories.Exists(id)
    if builtIn[id] then return true end
    for _, c in ipairs(Custom()) do
        if c.id == id then return true end
    end
    return false
end

function Categories.Hidden(id)
    local hidden = Map(HIDDEN)
    return hidden ~= nil and hidden[id] == true
end

function Categories.Folded(id)
    local folded = Map(FOLDED)
    return folded ~= nil and folded[id] == true
end

function Categories.Breaks(id)
    local breaks = Map(BREAKS)
    return breaks ~= nil and breaks[id] == true
end

local function Flag(key, id, on)
    B.Table(key)[id] = on or nil
    B.Changed(key)
end

function Categories.SetHidden(id, on) Flag(HIDDEN, id, on) end
function Categories.SetFolded(id, on) Flag(FOLDED, id, on) end
function Categories.SetBreak(id, on) Flag(BREAKS, id, on) end

function Categories.Rename(id, name)
    name = name and name:match("^%s*(.-)%s*$") or ""
    local names = B.Table(NAMES)
    names[id] = name ~= "" and name or nil
    for _, c in ipairs(Custom()) do
        if c.id == id and name ~= "" then
            c.name, names[id] = name, nil
        end
    end
    B.Changed(NAMES)
end

local function SaveOrder()
    local list = B.Table(ORDER)
    wipe(list)
    for i, cat in ipairs(Categories.Ordered()) do list[i] = cat.id end
    stale = true
    B.Changed(ORDER)
end

function Categories.Index(id)
    for i, cat in ipairs(Categories.Ordered()) do
        if cat.id == id then return i end
    end
end

function Categories.MoveTo(id, index)
    local from = Categories.Index(id)
    if not from then return end
    index = math.max(1, math.min(#ordered, index))
    if index == from then return end
    local cat = table.remove(ordered, from)
    table.insert(ordered, index, cat)
    SaveOrder()
end

function Categories.MoveBy(id, delta)
    local from = Categories.Index(id)
    if from then Categories.MoveTo(id, from + delta) end
end

function Categories.MoveBefore(id, other)
    local from, to = Categories.Index(id), Categories.Index(other)
    if not (from and to) or from == to then return end
    Categories.MoveTo(id, from < to and to - 1 or to)
end

function Categories.Add(name, rule)
    local list = B.Table(CUSTOM)
    local n = #list + 1
    local id = CUSTOM_ID:format(n)
    local taken = {}
    for _, c in ipairs(list) do taken[c.id] = true end
    while taken[id] do
        n = n + 1
        id = CUSTOM_ID:format(n)
    end
    list[#list + 1] = { id = id, name = name, rule = rule }
    stale = true
    Categories.MoveTo(id, 1)
    return id
end

function Categories.SetRule(id, rule)
    for _, c in ipairs(Custom()) do
        if c.id == id then c.rule = rule end
    end
    B.Changed(CUSTOM)
end

function Categories.Remove(id)
    local list = B.Table(CUSTOM)
    for i = #list, 1, -1 do
        if list[i].id == id then table.remove(list, i) end
    end
    local pins = Map(PINS)
    for item, cat in pairs(pins or {}) do
        if cat == id then pins[item] = nil end
    end
    for _, key in ipairs({ HIDDEN, FOLDED, NAMES, BREAKS }) do
        local map = Map(key)
        if map then map[id] = nil end
    end
    B.Changed(CUSTOM)
end

function Categories.Pin(itemID, id)
    B.Table(PINS)[itemID] = id
    B.Changed(PINS)
end

function Categories.PinOf(itemID)
    local pins = Map(PINS)
    return pins and pins[itemID]
end

function Categories.Pins(id)
    local n = 0
    for _, cat in pairs(Map(PINS) or {}) do
        if cat == id then n = n + 1 end
    end
    return n
end

function Categories.ClearPins(id)
    local pins = B.Table(PINS)
    for item, cat in pairs(pins) do
        if cat == id then pins[item] = nil end
    end
    B.Changed(PINS)
end

function Categories.Spot(itemID)
    local spots = Map(SPOTS)
    return spots and spots[itemID]
end

function Categories.SetSpot(itemID, n)
    Flag(SPOTS, itemID, n)
end

B.Lock.OnChange(function(itemID)
    if not B.Lock.Is(itemID) and Categories.Spot(itemID) then Categories.SetSpot(itemID, nil) end
end)

function Categories.Reset()
    for _, key in ipairs({ ORDER, HIDDEN, FOLDED, NAMES, BREAKS }) do S.Set(key, nil) end
end

local function Open(id)
    return id ~= nil and not Categories.Hidden(id)
end

local function BuiltIn(f)
    if f.new and Open("new") then return "new" end
    if f.junk and Open("junk") then return "junk" end
    if f.quest and Open("quest") then return "quest" end
    if f.set and Open("sets") then return "sets" end
    if f.tool and Open("tools") then return "tools" end
    local id = BY_CLASS[f.classID]
    if Open(id) then return id end
    return "other"
end

function Categories.Of(f)
    if stale then Rebuild() end
    local pin = Categories.PinOf(f.id)
    if Open(pin) and Categories.Exists(pin) then return pin end
    for i = 1, #rules do
        if rules[i].test(f) then return rules[i].id end
    end
    return BuiltIn(f)
end

S.OnChange(function(key)
    if key == ORDER or key == HIDDEN or key == CUSTOM or key == NAMES then stale = true end
end)
