-- Run with Lua 5.1 from the repository root: Shift- or Ctrl-click on an item row of the small windows
-- beside the auction house (Disenchant Deals, Search Favorites AH) goes to the Professions window's
-- modified click, so Shift searches the auction house for it or links it, and Ctrl dresses it up. A
-- plain click goes to the row's onPick (Disenchant Deals searches for the item); without one, it, a click
-- let go off the row and a row with no item do nothing.
local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local function Noop() end

local methods = {}
for _, name in ipairs({ "SetSize", "SetPoint", "SetFrameStrata", "SetToplevel", "EnableMouse", "SetClampedToScreen",
    "SetAllPoints", "SetJustifyH", "SetWordWrap", "SetText", "Hide" }) do
    methods[name] = Noop
end
function methods.SetScript(self, name, fn) self.scripts[name] = fn end
function methods.HookScript() end
function methods.CreateTexture(self) return self.Widget(self) end
function methods.IsMouseOver(self) return self.over end
local meta = { __index = methods }
local function Widget(parent)
    return setmetatable({ scripts = {}, parent = parent, over = true, Widget = Widget }, meta)
end

local modifier, clicked
local ns = {
    THEME = { bg = {}, accent = {}, muted = {} },
    DialogSurface = function() end,
    Solid = Widget,
    Border = Noop,
    Font = Widget,
    Button = Widget,
    Professions = {
        Style = setmetatable({}, { __index = function() return 1 end }),
        Widgets = { Crop = function(texture) return texture end },
        AH = { ModifiedClick = function(itemID, link) clicked = { itemID, link } end },
    },
}

local env = setmetatable({
    NaowhForever = ns,
    UIParent = Widget(),
    CreateFrame = function(_, _, parent) return Widget(parent) end,
    GameTooltip_Hide = Noop,
    IsModifiedClick = function(action) return modifier ~= nil and action == modifier end,
    C_Item = { GetItemInfo = function(itemID) return "Item " .. itemID, "[Item " .. itemID .. "]" end },
}, { __index = _G })
env._G = env
Load({ "NaowhForever_Professions/View/Popup.lua" }, env)

local Popup = ns.Professions.Popup
local row = Popup.Row(Popup.New("Disenchant Deals"), 1, "Buy", Noop)
row.item = 15210

local function Click(button)
    clicked = nil
    row.scripts.OnMouseUp(row, button or "LeftButton")
end

Click()
check("a plain click does nothing", clicked == nil)

modifier = "CHATLINK"
Click()
check("Shift-click hands the row's item and its link on",
    clicked and clicked[1] == 15210 and clicked[2] == "[Item 15210]")

modifier = "DRESSUP"
Click()
check("Ctrl-click does too, for the Dressing Room", clicked and clicked[1] == 15210)

modifier = "CHATLINK"
Click("RightButton")
check("a right-click does nothing", clicked == nil)

row.over = false
Click()
check("a click let go off the row does nothing", clicked == nil)
row.over = true

local picked
row.onPick = function(r) picked = r end
modifier = nil
Click()
check("a plain click hands the row to its onPick", picked == row and clicked == nil)
picked = nil
modifier = "CHATLINK"
Click()
check("a modified click does not", picked == nil and clicked ~= nil)
row.onPick = nil

row.item = nil
Click()
check("a row with no item does nothing", clicked == nil)

print(("test-profession-popup-modified-click: %d checks passed"):format(checks))
