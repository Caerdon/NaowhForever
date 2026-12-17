-- Compare upgrade priorities using saved prices and clear times.
local function noop() end
local settings = { OnChange = noop }
local J = { Runs = { AverageSplit = function() return 300 end } }
local dungeon = { key = "Test", wings = { { bosses = {
    { encounters = { 2 }, loot = { 11, 12 }, chance = { 10, 50 } },
} } } }
local B = {
    Settings = settings, OnListChange = noop,
    Upgrades = { Read = function() return {}, { 4, 2, 8, 0.3 } end },
    Rankings = { ReqLevel = function(id) return id == 13 and 60 or 1 end, DropDungeon = function(id) if id <= 12 then return dungeon end end },
}
local ns = {
    Journal = J, BiS = B, OnApply = noop, L = function(text) return text end,
    Shared = { Items = { Owned = function(id) return id == 13 end }, View = { NewKinds = function() return {} end } },
    AuctionPrice = function(id) return ({ [11] = 100000, [12] = 10000 })[id] end, BiSSource = noop,
}
local env = setmetatable({ NaowhForever = ns, UnitLevel = function() return 40 end }, { __index = _G })
env._G = env
local function loadAddon(path)
    return setfenv(assert(loadfile(path)), env)()
end
loadAddon("NaowhForever_BiS/BiS/UI/UpgradePlanner.lua")
local list = { slots = { 11, 12, 13, 14 } }
local rows = B.PlanUpgrades(list, 1, false)
assert(rows[1].id == 13 and rows[1].owned and #rows == 4)
assert(B.PlanUpgrades(list, 5, false)[4].id == 13)
rows = B.PlanUpgrades(list, 2, true)
assert(#rows == 3 and rows[1].id == 12 and rows[1].seconds == 600 and rows[2].seconds == 3000)
assert(rows[3].seconds == nil and rows[3].price == nil)
rows = B.PlanUpgrades(list, 3, true)
assert(rows[1].id == 12 and rows[1].score == 2 and rows[3].score == -1)
ns.Journal, ns.AuctionPrice = nil, nil
B.Rankings.DropDungeon = noop
assert(#B.PlanUpgrades(list, 1, true) == 3)
print("PASS upgrade planner")
