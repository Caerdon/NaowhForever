-- Loads the Bags module's categories (NaowhForever_Bags/Rules/Categories.lua) against stubbed settings and
-- checks: built-in sections in their first order; moving a section to the top, up, down and before another;
-- hiding a section sends its items to the next one that fits; your own sections by search rule come first,
-- and a pinned item beats every rule; renames, folds and Reset; a locked item's spot, cleared when it unlocks.
-- Run from the repo root: lua Tools/regression/test-bags-categories.lua
local checks = 0
local function Check(label, ok) assert(ok, label); checks = checks + 1 end

local values, listeners, account = {}, {}, {}
local ns = {
    AccountSettings = function() return account end,
    L = function(s) return s end,
    UI = { ModuleSettings = function(_, defaults)
        local S = {}
        function S.Get(k) if values[k] == nil then return defaults[k] end return values[k] end
        function S.Raw(k) return values[k] end
        function S.DB() return values end
        function S.Set(k, v) values[k] = v for _, fn in ipairs(listeners) do fn(k, v) end end
        function S.OnChange(fn) listeners[#listeners + 1] = fn end
        return S
    end },
    FEATURES = { bags = { enabled = false } },
    Shared = { Bags = {} },
}
local env = setmetatable({
    _G = { NaowhForever = ns },
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    Enum = { ItemClass = { Consumable = 0, Container = 1, Weapon = 2, Armor = 4, Reagent = 5, Projectile = 6,
        Tradegoods = 7, Recipe = 9, Quiver = 11, Questitem = 12, Key = 13 } },
}, { __index = _G })
local function Load(path)
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk()
end
Load("Shared/Game/Search.lua")
Load("NaowhForever_Bags/Bags.lua")
Load("NaowhForever_Bags/Rules/Lock.lua")
Load("NaowhForever_Bags/Rules/Categories.lua")
local Cat = ns.Bags.Categories

local function Ids()
    local out = {}
    for i, c in ipairs(Cat.Ordered()) do out[i] = c.id end
    return table.concat(out, ",")
end

local potion = { id = 118, classID = 0, name = "minor healing potion", type = "consumable" }
local herb = { id = 2447, classID = 7, name = "peacebloom", type = "trade goods", subtype = "herb" }
local grey = { id = 4865, classID = 15, name = "ruined pelt", junk = true }
local sword = { id = 2488, classID = 2, name = "gladius", gear = true }

Check("built-in sections in their first order", Ids():find("^new,quest,sets,gear,tools,consumable,trade") ~= nil
    and Ids():find("other,junk$") ~= nil)
Check("items land by class, junk first", Cat.Of(potion) == "consumable" and Cat.Of(herb) == "trade"
    and Cat.Of(grey) == "junk" and Cat.Of(sword) == "gear")

Cat.MoveTo("other", 1)
Check("Other moves to the top", Ids():find("^other,new,") ~= nil and Cat.Index("other") == 1)
Cat.MoveBy("other", 1)
Check("and down one", Cat.Index("other") == 2)
Cat.MoveBy("other", -1)
Check("and back up", Cat.Index("other") == 1)
Cat.MoveTo("junk", Cat.Index("trade"))
Check("dropped onto another section, it takes that place", Cat.Index("junk") < Cat.Index("trade"))
Check("the order is saved", type(values.catOrder) == "table" and values.catOrder[1] == "other")

Cat.SetHidden("junk", true)
Check("a hidden section's items go to the next that fits", Cat.Of(grey) == "other" and Cat.Hidden("junk"))
Cat.SetHidden("junk", false)

local id = Cat.Add("Herbs", "trade goods & herb")
Check("your own section is added at the top", Cat.Index(id) == 1 and Cat.Name(id) == "Herbs" and Cat.IsCustom(id))
Check("and takes what its rule matches", Cat.Of(herb) == id and Cat.Of(potion) == "consumable")

Cat.Pin(potion.id, id)
Check("a pinned item beats every rule", Cat.Of(potion) == id and Cat.Pins(id) == 1)
Cat.ClearPins(id)
Check("pins clear", Cat.Of(potion) == "consumable")

Cat.Rename("trade", "Mats")
Check("a section can be renamed", Cat.Name("trade") == "Mats")
Cat.SetFolded("trade", true)
Check("and folded", Cat.Folded("trade"))

Cat.SetFolded(id, true)
Cat.SetBreak(id, true)
Cat.Remove(id)
Check("your own section can be deleted", Cat.Of(herb) == "trade" and not Cat.Exists(id))
local again = Cat.Add("Ores", "ore")
Check("a new section taking a deleted one's id starts unfolded, on no new row", again == id and not Cat.Folded(again)
    and not Cat.Breaks(again))
Cat.Remove(again)

Cat.Reset()
Check("Reset puts the built-ins back", Cat.Name("trade") == "Trade Goods" and not Cat.Folded("trade")
    and Ids():find("^new,quest,") ~= nil)

ns.Bags.Lock.Set(118, true)
Cat.SetSpot(118, 3)
Check("a locked item keeps its spot", Cat.Spot(118) == 3)
ns.Bags.Lock.Set(118, false)
Check("unlocking it clears the spot", Cat.Spot(118) == nil)

print(("PASS bags categories: %d checks"):format(checks))
