-- Run with Lua 5.1 from the repository root: The Market's small price line, with its "Last 14 days" label
-- for Farm and bare for the Professions recipe, whose line has no room above it, there with the recipe's
-- craft cost each day as a second line.
local checks = 0
local function Check(label, value) assert(value, label); checks = checks + 1 end

local function Noop() end
local function Frame(parent)
    local f = { shown = true, parent = parent, children = {} }
    if parent then parent.children[#parent.children + 1] = f end
    return setmetatable(f, { __index = function(_, key)
        if key:find("^%l") then return nil end
        if key == "Show" then return function(self) self.shown = true end end
        if key == "Hide" then return function(self) self.shown = false end end
        if key == "SetShown" then return function(self, on) self.shown = on and true or false end end
        if key == "SetText" then return function(self, text) self.text = text end end
        if key == "SetSize" then return function(self, w, h) self.w, self.h = w, h end end
        if key == "SetColorTexture" then return function(self, r, g) self.red, self.green = r, g end end
        if key == "GetHeight" then return function(self) return self.h end end
        if key == "GetSize" then return function(self) return self.w, self.h end end
        if key == "SetStartPoint" then return function(self, _, _, x, y) self.from = { x, y } end end
        if key == "CreateLine" then return function(self) return Frame(self) end end
        return Noop
    end })
end

local series = { false, false, false, false, false, false, false, false, false, false, false, 100, 150, 120 }
local ns = {
    THEME = { muted = {} },
    L = function(text) return text end,
    Font = function(parent) return Frame(parent) end,
    Market = {
        Style = { SMALL_SIZE = 11, GOLD_RGB = { r = 1, g = 1, b = 0 }, COST_RGB = { r = 0, g = 0, b = 1 } },
        C = { HISTORY_DAYS = 14 },
        History = { Series = function(_, out)
            for i, price in ipairs(series) do out[i] = price end
            return out, 3
        end },
    },
}
_G.NaowhForever = ns
_G.CreateFrame = function(_, _, parent) return Frame(parent) end
dofile("NaowhForever_Market/View/Spark.lua")
local Spark = ns.Market.Spark

local farm = Frame()
local labelled = Spark.New(farm, 60, 12)
Check("Farm's line has its label over it", labelled.label and labelled.label.text == "Last 14 days")
Check("and draws a segment between each two days with a price", labelled:Paint(1) == 3
    and #labelled.lines == 2 and labelled.label.shown)

local recipe = Frame()
local bare = Spark.New(recipe, 60, 12, true)
Check("a bare line has no label, and makes nothing beside the line on its parent",
    bare.label == nil and #recipe.children == 1)
Check("and draws the same days", bare:Paint(1) == 3 and #bare.lines == 2)
series = { false, false, false, false, false, false, false, false, false, false, false, false, false, 100 }
Check("one day draws no segment, and a bare line paints without a label to hide", bare:Paint(1) == 3
    and not bare.lines[1].shown and not bare.lines[2].shown)

local costs, askedFor = { false, false, false, false, false, false, false, false, false, false, false, 40, 40, 60 }
ns.Market.Crafts = { CostSeries = function(itemID, out, spell)
    askedFor = { itemID, spell }
    for i = 1, 14 do out[i] = costs[i] end
    return out, 3
end }
series = { false, false, false, false, false, false, false, false, false, false, false, 100, 150, 120 }
Check("a bare line without cost asks for none", bare:Paint(1, 99) == 3 and askedFor == nil)
ns.Market.Style.HAVE_RGB = { r = 0, g = 1, b = 0 }
ns.Market.Style.RED_RGB = { r = 1, g = 0, b = 0 }
bare.median = 125
bare:Paint(1)
Check("reference line uses the same scale", bare.reference.from[2] == 6)
Check("high and low endpoints get different colors", bare.lines[1].red == 1 and bare.lines[2].green == 1)
bare.median = nil
bare:Paint(1)
Check("reference disappears without a median", not bare.reference.shown)
local recipe2 = Frame()
local both = Spark.New(recipe2, 130, 12, true, true)
local found, costFound = both:Paint(7, 99)
Check("with cost it draws the recipe's craft cost each day as a second line", found == 3 and costFound == 3
    and askedFor[1] == 7 and askedFor[2] == 99 and #both.costPen.lines == 2 and both.costPen.lines[1].shown)
Check("both on one scale, the cheapest cost at the bottom", both.costPen.lines[1].from[2] == 0
    and both.lines[2].from[2] == 12)

print(("test-market-spark: %d checks passed"):format(checks))
