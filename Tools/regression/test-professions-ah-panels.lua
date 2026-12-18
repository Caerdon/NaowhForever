-- Run with Lua 5.1 from the repository root: the edge the Professions panels at the auction house sit
-- beside: Blizzard's auction house window, or The Market's while it covers it.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local function Frame()
    local f = { points = {} }
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(point, relative, relativePoint) self.points[#self.points + 1] = { point, relative, relativePoint } end
    function f:SetSize() end
    return f
end

local ah, market = Frame(), Frame()
local covering = false
local ns = { Professions = { Settings = {}, Recipes = {} } }
function ns.MarketAuctionWindow() if covering then return market end end
local env = setmetatable({ CreateFrame = function() return Frame() end, UIParent = Frame(), AuctionHouseFrame = ah },
    { __index = _G })
env._G = env
env.NaowhForever = ns
local fn = assert(loadfile("NaowhForever_Professions/AuctionHouse.lua"))
setfenv(fn, env)
fn()
local AH = ns.Professions.AH

ns.AuctionWindowChanged()
local edge = AH.Edge()
check("with no panel placed yet, a change does nothing", edge ~= nil)
check("the panels sit beside Blizzard's auction house", #edge.points == 1 and edge.points[1][2] == ah
    and edge.points[1][3] == "TOPRIGHT")
covering = true
ns.AuctionWindowChanged()
check("beside The Market while it covers it", #edge.points == 1 and edge.points[1][2] == market)
check("on the same edge, so every panel anchored to it follows", AH.Edge() == edge)
covering = false
ns.AuctionWindowChanged()
check("and back beside Blizzard's when The Market steps aside", edge.points[1][2] == ah)
ns.MarketAuctionWindow = nil
check("without The Market, Blizzard's window", AH.Edge().points[1][2] == ah)

local function Side(right, shown)
    local f = Frame()
    f.shown, f.right = shown, right
    function f:IsShown() return self.shown end
    function f:GetRight() return self.right end
    function f:GetEffectiveScale() return 1 end
    function f:GetPoint() local p = self.points[1]; return p[1], p[2], p[3] end
    return f
end
check("with no panel beside the auction house, nothing reaches past it", ns.AuctionSideRight() == nil)
local list, deals, away = Side(1500, true), Side(1700, false), Side(1900, true)
list:SetPoint("TOPLEFT", AH.Edge(list), "TOPLEFT")
deals:SetPoint("TOPLEFT", AH.Edge(deals), "TOPLEFT")
away:SetPoint("TOPLEFT", AH.Edge(away), "TOPLEFT")
away:ClearAllPoints()
away:SetPoint("CENTER", env.UIParent, "CENTER")
check("the shown panels at the edge say how far right they reach, so a game window can open past them",
    ns.AuctionSideRight() == 1500)

print(("test-professions-ah-panels: %d checks passed"):format(checks))
