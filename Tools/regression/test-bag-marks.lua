-- Run with Lua 5.1 from the repository root: Bag Marks, the BiS List's slot marks on the items
-- in your bags, loaded from the Shared files and NaowhForever_BiS/BiS/View/Bags.lua against stubs of the game's
-- bags, EllesmereUI's, Baganator's and Bagnon's. Checks that it is off and hooks nothing by default; on, gear shows its
-- item level, your BiS its star, what is new in Forever its mark and an upgrade its arrow, in the game's bags and in
-- EllesmereUI's (where ours stand in for its item level and make room for its BoE word and
-- Pawn's arrow) and in Baganator's (our marks sit on the corner frame it places, shown while the
-- slot has an item, so they hide and come back with it and with its bag window, with no repaint)
-- and in Bagnon's (painted after its item button updates, through the hook its plugins use);
-- a new list paints the stars again; off again, ours hide and EllesmereUI's item
-- level comes back; and painting a bag makes no garbage.
local Load = dofile("Tools/regression/load_files.lua")
local TocFiles = dofile("Tools/regression/toc_files.lua")
local Measure = dofile("Tools/regression/measure.lua")

local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

-------------------------------------------------------------------------------
--  Stubs: a frame keeps its parent, points, text, alpha and shown state; every other method
--  is one shared do-nothing function, so the stubs make no garbage of their own.
-------------------------------------------------------------------------------
local NOTHING = function() end
local Frame
local made = 0
local function IsVisible(f)
    if rawget(f, "shown") == false then return false end
    local parent = rawget(f, "parent")
    return parent == nil or IsVisible(parent)
end
local METHODS = {
    GetParent = function(f) return rawget(f, "parent") end,
    SetText = function(f, text) f.text = text end,
    SetTextColor = function(f, r, g, b) f.cr, f.cg, f.cb = r, g, b end,
    GetText = function(f) return rawget(f, "text") end,
    Show = function(f) f.shown = true end,
    Hide = function(f) f.shown = false end,
    SetShown = function(f, shown) f.shown = shown and true or false end,
    IsShown = function(f) return rawget(f, "shown") ~= false end,
    IsVisible = IsVisible,
    SetAlpha = function(f, alpha) f.alpha = alpha end,
    GetFrameLevel = function() return 1 end,
    GetHeight = function() return 37 end,
    GetWidth = function(f) return rawget(f, "width") or 37 end,
    GetStringWidth = function(f) return rawget(f, "measured") or 0 end,
    GetStringHeight = function(f) return (rawget(f, "text") or "") ~= "" and 13 or 0 end,
    SetPoint = function(f, point, relative, a, _, c)
        f.points[point] = relative
        f.y = type(relative) == "number" and a or c
    end,
    SetAllPoints = function(f, relative) f.points.ALL = relative end,
    ClearAllPoints = function(f) for k in pairs(f.points) do f.points[k] = nil end end,
    CreateTexture = function(f) return Frame(f) end,
    CreateFontString = function(f) return Frame(f) end,
    SetScript = function(f, _, fn) f.onEvent = fn end,
    RegisterEvent = function(f, event) f.events[event] = true end,
    UnregisterAllEvents = function(f) for k in pairs(f.events) do f.events[k] = nil end end,
}
local META = { __index = function(_, key)
    if METHODS[key] then return METHODS[key] end
    if type(key) == "string" and key:find("^%u") then return NOTHING end
end }
function Frame(parent)
    made = made + 1
    return setmetatable({ parent = parent, points = {}, events = {} }, META)
end

local WHITE = { r = 1, g = 1, b = 1 }
local state = { bags = {}, values = {}, listeners = {}, lists = {}, overlays = {}, refreshed = 0 }

-- Items: 101 a helm, your BiS and new in Forever; 102 a chest, on no list; 500 a potion.
local GEAR = { [101] = "INVTYPE_HEAD", [102] = "INVTYPE_CHEST" }
local LEVELS = { link1 = 30, link2 = 25, link3 = 1 }
local RANK = { [101] = 1 }

-- The game's bag: its item buttons, each with its bag and slot, enumerated as the game does.
local function ItemButton(bag, slot)
    local button = Frame()
    button.bag, button.slot = bag, slot
    button.GetBagID = function(self) return self.bag end
    button.GetID = function(self) return self.slot end
    return button
end
local function Next(frame, i)
    i = i + 1
    local button = frame.items[i]
    if button then return i, button end
end
local bagFrame = Frame()
bagFrame.items = {}
for slot = 1, 30 do bagFrame.items[slot] = ItemButton(0, slot) end
bagFrame.EnumerateValidItems = function(self) return Next, self, 0 end
bagFrame.UpdateItems = NOTHING

local S = {
    Get = function(key) return state.values[key] end,
    Set = function(key, value)
        state.values[key] = value
        for _, fn in ipairs(state.listeners) do fn(key, value) end
    end,
    OnChange = function(fn) state.listeners[#state.listeners + 1] = fn end,
}
state.values = { enabled = true, bis = true, bisBagMarks = false }

local ns = { GamepadStandDown = function() return false end, L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower,
    THEME = setmetatable({}, { __index = function() return WHITE end }),
    Color = function(_, text) return tostring(text) end,
    Font = function(parent) return Frame(parent) end,
    Solid = function(parent) return Frame(parent) end,
    Border = function() return { SetColor = NOTHING } end,
    Hairline = function(region) return region end,
    UIFontPath = function() return "font" end,
    PixelInset = function(region) return region end,
    UI = { Keep = NOTHING },
    QoLSettings = S,
    Apply = NOTHING,
    IsBisItem = function(id) return RANK[id] end,
}
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
-- Stat Weights: the chest is an upgrade by your spec's weights (its own test weighs them).
local WEIGHTS = { agi = 1 }
ns.StatWeights = {
    ActiveSpec = function() return "assassination-rogue" end,
    For = function() return WEIGHTS end,
    Power = function() state.powerReads = (state.powerReads or 0) + 1; return 100 end,
    BestGain = function(id, _, weights, power)
        return weights == WEIGHTS and power == 100 and state.upgrades[id] or nil
    end,
}
state.upgrades = { [102] = 4 }
ns.BiS = {
    On = function() return state.values.bis end,
    OnListChange = function(fn) state.lists[#state.lists + 1] = fn end,
}

-- EllesmereUI's bags: the hook it offers, and a refresh that repaints through it.
local EUI = {
    RegisterItemOverlayIcon = function(name, fn) state.overlays[name] = fn end,
    UnregisterItemOverlayIcon = function(name) state.overlays[name] = nil end,
    RefreshInventory = function() state.refreshed = state.refreshed + 1 end,
    IsVisible = function() return true end,
}

local BAGANATOR = { widgets = {}, refreshes = 0 }
BAGANATOR.API = {
    RegisterCornerWidget = function(label, id, onUpdate, onInit, defaultPosition, isFast)
        assert(not BAGANATOR.widgets[id], "corner widget registered twice")
        BAGANATOR.widgets[id] = { label = label, onUpdate = onUpdate, onInit = onInit, corner = defaultPosition,
            isFast = isFast }
    end,
    RequestItemButtonsRefresh = function() BAGANATOR.refreshes = BAGANATOR.refreshes + 1 end,
}

-- Bagnon: the item class its buttons update through; UpdateSecondary is the hook its plugins take.
local BAGNON = { Item = { UpdateSecondary = NOTHING } }

local env = setmetatable({
    NaowhForever = ns,
    CreateFrame = function(_, _, parent)
        local f = Frame(parent)
        if parent then
            local children = rawget(parent, "children") or {}
            parent.children = children
            children[#children + 1] = f
        end
        return f
    end,
    securecallfunction = function(fn, ...) return fn(...) end,
    C_Timer = { After = function(_, fn) fn() end },
    hooksecurefunc = function(a, b, c)
        local original = a[b]
        a[b] = function(...) original(...); c(...) end
    end,
    C_Item = {
        GetItemInfoInstant = function(id) return id, nil, nil, GEAR[id] end,
        GetDetailedItemLevelInfo = function(link) return LEVELS[link] end,
        GetItemQualityByID = function() return state.quality or 4 end,
        GetItemNameByID = function(id) return "item " .. id end,
        GetItemCount = function() return 0 end,
        IsItemDataCachedByID = function() return true end,
    },
    C_Container = {
        GetContainerItemID = function(_, slot) return state.bags[slot] end,
        GetContainerItemLink = function(_, slot) return state.bags[slot] and ("link" .. slot) end,
    },
    C_AddOns = { IsAddOnLoaded = function(name)
        if name == "EllesmereUIBags" then return state.eui == true end
        if name == "Baganator" then return state.baganator == true end
        if name == "Bagnon" then return state.bagnon == true end
        return false
    end },
    EUI_Bags = EUI,
    Baganator = BAGANATOR,
    Bagnon = BAGNON,
    ContainerFrameContainer = { ContainerFrames = { bagFrame } },
    ITEM_QUALITY_COLORS = { [4] = { hex = "|cffa335ee", r = 0.64, g = 0.21, b = 0.93 } },
    GameTooltip = Frame(),
    UIParent = Frame(),
    CreateColor = function() return {} end,
    GetTime = function() return state.now or 0 end,
    C_EquipmentSet = {
        GetEquipmentSetIDs = function() state.setReads = (state.setReads or 0) + 1; return { 1 } end,
        GetItemIDs = function() return state.setItems end,
    },
}, { __index = _G })
env._G = env
env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end

local files = TocFiles("^Shared/.*%.lua$")
files[#files + 1] = "NaowhForever_BiS/BiS/Constants.lua"
files[#files + 1] = "NaowhForever_BiS/BiS/View/Bags.lua"
check("the TOC loads the bag marks", #TocFiles("^NaowhForever_BiS/BiS/View/Bags%.lua$") == 1)
Load(files, env)
ns.Shared.ForeverNew.items[101] = true

-------------------------------------------------------------------------------
--  Off by default: nothing hooked, nothing made.
-------------------------------------------------------------------------------
state.eui = true
state.baganator = true
state.bagnon = true
state.bags = { [1] = 101, [2] = 102, [3] = 500 }
local before = made
ns.Apply()
check("off by default: the game's bags not hooked, EllesmereUI's hook not taken, Baganator's widget not taken, "
    .. "Bagnon not hooked, nothing made", bagFrame.UpdateItems == NOTHING and next(state.overlays) == nil
    and next(BAGANATOR.widgets) == nil and BAGANATOR.refreshes == 0 and BAGNON.Item.UpdateSecondary == NOTHING
    and made == before)
state.baganator = false

-------------------------------------------------------------------------------
--  On: the game's bags
-------------------------------------------------------------------------------
S.Set("bisBagMarks", true)
check("on: the game's bags hooked, EllesmereUI's hook taken, Baganator still absent", bagFrame.UpdateItems ~= NOTHING
    and state.overlays.NaowhForever ~= nil and next(BAGANATOR.widgets) == nil)
bagFrame:UpdateItems()
-- Ours: the frame the module made over a button (the only frame it makes there).
local function SetOn(over) return over.children and over.children[1] end
local helm, chest, potion, empty = SetOn(bagFrame.items[1]), SetOn(bagFrame.items[2]), SetOn(bagFrame.items[3]),
    SetOn(bagFrame.items[4])
check("marks on each item, none made for an empty slot", helm and chest and potion and empty == nil
    and helm.parent == bagFrame.items[1])
check("gear shows its item level; a potion none", helm.level.text == 30 and chest.level.text == 25
    and potion.level.text == "")
check("your BiS's star on it, nothing on what is not on your list", helm.rank.text ~= ""
    and chest.rank.text == "" and potion.rank.text == "")
check("Forever's mark on what is new in Forever, only there", helm.forever.shown == true
    and chest.forever.shown == false)
check("the shade behind a number or a star only", helm.shade.shown == true and potion.shade.shown == false)
check("the upgrade arrow on gear better than what you wear, BiS or not; none on the rest",
    chest.up.shown == true and helm.up.shown == false and potion.up.shown == false)
check("your gear's worth read once a frame, not once a slot", state.powerReads == 1)
state.now = 1
state.bags[1] = nil
bagFrame:UpdateItems()
check("a slot emptied: its marks hide", helm.shown == false)
state.bags[1] = 101
bagFrame:UpdateItems()

-- A new list: the stars again.
RANK[102] = 2
for _, fn in ipairs(state.lists) do fn() end
check("a new list paints the stars again", chest.rank.text ~= "")
RANK[102] = nil

-------------------------------------------------------------------------------
--  EllesmereUI's bags
-------------------------------------------------------------------------------
local function EllesmereButton()
    local button = Frame()
    button._textOverlay, button.ItemLevelText, button.BindTypeText = Frame(button), Frame(button), Frame(button)
    button.UpgradeIcon = Frame(button)
    button.UpgradeIcon.shown, button.UpgradeIcon.width = false, 16
    return button
end
local paint = state.overlays.NaowhForever
local eHelm, ePotion, eEmpty = EllesmereButton(), EllesmereButton(), EllesmereButton()
local data = { info = { itemID = 101 }, itemLink = "link1" }
paint(eHelm, data)
local mark = SetOn(eHelm._textOverlay)
check("over EllesmereUI's slot, on the frame it gives other addons' marks", mark and mark.parent == eHelm._textOverlay)
check("ours stand in for its item level", mark.level.text == 30 and eHelm.ItemLevelText.alpha == 0)
paint(ePotion, { info = { itemID = 500 }, itemLink = "link3" })
check("where ours shows no level, its own is left alone", ePotion.ItemLevelText.alpha == 1)
paint(eEmpty, { bag = 0, slot = 0 })
check("its empty and placeholder slots: nothing made", SetOn(eEmpty._textOverlay) == nil)
eHelm.BindTypeText.text = "BoE"
eHelm.UpgradeIcon.shown = true
paint(eHelm, data)
check("its BoE word puts our star after it, Pawn's arrow our level before it",
    mark.rank.points.LEFT == eHelm.BindTypeText and mark.level.points.RIGHT == eHelm.UpgradeIcon)
eHelm.BindTypeText.text = ""
eHelm.UpgradeIcon.shown = false
paint(eHelm, data)
check("without them, the corners of every slot of ours", mark.rank.points.BOTTOMLEFT ~= nil
    and mark.level.points.BOTTOMRIGHT ~= nil and mark.rank.points.LEFT == nil)

-- A slot too narrow for the rank and the level side by side: one of them goes up a line, the
-- rank unless a mark holds the top left and nothing holds the top right.
local LINE = 2
local UP = LINE + 13
eHelm.width = 34
mark.rank.measured, mark.level.measured = 16, 15
ns.Shared.ForeverNew.items[101] = nil
paint(eHelm, data)
check("on its 34px slot, a #4 and a 40 do not fit: the rank goes up a line, the level stays",
    mark.rank.points.BOTTOMLEFT ~= nil and mark.rank.y == UP and mark.level.y == LINE)
ns.Shared.ForeverNew.items[101] = true
paint(eHelm, data)
check("Forever's mark in the top left: the level goes up instead, the rank stays",
    mark.rank.y == LINE and mark.level.points.BOTTOMRIGHT ~= nil and mark.level.y == UP)
eHelm.UpgradeIcon.shown = true
paint(eHelm, data)
check("Pawn's arrow beside the level: the rank goes up, the level stays by the arrow",
    mark.rank.y == UP and mark.level.points.RIGHT == eHelm.UpgradeIcon)
eHelm.UpgradeIcon.shown = false
eHelm.BindTypeText.text, eHelm.BindTypeText.measured = "BoE", 18
mark.rank.measured = 8
paint(eHelm, data)
check("a star that fits alone, but not after its BoE word: up a line, not after the word",
    mark.rank.points.LEFT == nil and mark.rank.y == UP and mark.level.y == LINE)
LEVELS.link1, mark.level.measured = nil, 0
mark.rank.measured = 16
paint(eHelm, data)
check("no level yet: a #4 after its BoE word still goes up by its own height", mark.rank.y == UP)
LEVELS.link1 = 30
eHelm.BindTypeText.text = ""
mark.rank.measured, mark.level.measured = 8, 15
paint(eHelm, data)
check("without the word the star fits: back on the bottom line", mark.rank.y == LINE and mark.level.y == LINE)
eHelm.width, mark.rank.measured, mark.level.measured = nil, nil, nil
bagFrame.items[1].width = 34
helm.rank.measured, helm.level.measured = 16, 15
bagFrame:UpdateItems()
check("the same in the game's bags", helm.level.y == UP and helm.rank.y == LINE)
bagFrame.items[1].width = nil
bagFrame:UpdateItems()
check("and on a wider slot both share the bottom line", helm.rank.y == LINE and helm.level.y == LINE)
RANK[102] = 4
bagFrame.items[2].width = 34
chest.rank.measured, chest.level.measured = 16, 15
bagFrame:UpdateItems()
check("an upgrade's arrow in the top right: the rank goes up", chest.rank.y == UP and chest.level.y == LINE)
RANK[102], bagFrame.items[2].width, chest.rank.measured, chest.level.measured = nil, nil, nil, nil
helm.rank.measured, helm.level.measured = nil, nil
bagFrame:UpdateItems()
S.Set("bisBagLevels", false)
bagFrame:UpdateItems()
paint(eHelm, data)
check("an old profile's Item Level in Bags off is ignored: Bag Marks keeps the level, in both bags",
    helm.level.text == 30 and mark.level.text == 30 and eHelm.ItemLevelText.alpha == 0)
check("the level in its quality's color, never a stack count's white", helm.level.cr == 0.64
    and helm.level.cb == 0.93)
state.quality = 1
bagFrame:UpdateItems()
check("common gear's level in gold", helm.level.cr == 1 and helm.level.cg == 0.82 and helm.level.cb == 0)
state.quality = nil

-------------------------------------------------------------------------------
--  Cost: painting a bag of 30 slots
-------------------------------------------------------------------------------
for slot = 4, 30 do state.bags[slot] = slot % 3 == 0 and 101 or 500 end
bagFrame:UpdateItems()
Measure(check)("a bag of 30 painted", 1, function() bagFrame:UpdateItems() end)
Measure(check)("an EllesmereUI slot painted", 1, function() paint(eHelm, data) end)

-------------------------------------------------------------------------------
--  Baganator's bags
-------------------------------------------------------------------------------
state.baganator = true
local refreshes = BAGANATOR.refreshes
ns.Apply()
local widget = BAGANATOR.widgets.NaowhForeverBagMarks
check("loaded: one corner widget, top left, fast, and a refresh", widget
    and widget.label == "Naowh Forever Marks" and widget.isFast == true
    and widget.corner.corner == "top_left" and widget.corner.priority == 1
    and BAGANATOR.refreshes > refreshes)
ns.Apply()
check("a second apply does not register it again", BAGANATOR.widgets.NaowhForeverBagMarks == widget)
local bWindow = Frame()
local bHelm, bPotion, bEmpty, bChest = Frame(bWindow), Frame(bWindow), Frame(bWindow), Frame(bWindow)
local bHelmHold, bPotionHold = widget.onInit(bHelm), widget.onInit(bPotion)
local bEmptyHold, bChestHold = widget.onInit(bEmpty), widget.onInit(bChest)
local bHelmSet, bPotionSet = SetOn(bHelmHold), SetOn(bPotionHold)
check("the marks sit on the corner frame, hidden until painted, and cover the whole button",
    bHelmSet and bHelmSet.parent == bHelmHold and bHelmSet.points.ALL == bHelm and bHelmHold.shown == false
    and bHelmHold.parent == bHelm and SetOn(bHelm) == bHelmHold)
local reads = state.powerReads
state.now = 2
check("its gear shows the level, the star and Forever's mark, and the corner frame stays shown",
    widget.onUpdate(bHelmHold, { itemID = 101, itemLink = "link1" }) == false
    and bHelmHold.shown == true and bHelmSet.shown == true and bHelmSet.level.text == 30
    and bHelmSet.rank.text ~= "" and bHelmSet.forever.shown == true and bHelmSet.up.shown == false)
widget.onUpdate(bPotionHold, { itemID = 500, itemLink = "link3" })
check("a potion has no level and no arrow", bPotionSet.level.text == "" and bPotionSet.up.shown == false
    and bPotionSet.rank.text == "")
widget.onUpdate(bEmptyHold, {})
check("an empty slot hides its marks", not SetOn(bEmptyHold):IsVisible() and bEmptyHold.shown == false)
widget.onUpdate(bChestHold, { itemID = 102, itemLink = "link2" })
local bChestSet = SetOn(bChestHold)
check("the upgrade arrow on gear better than what you wear", bChestSet.up.shown == true
    and bChestSet.level.text == 25 and bChestHold.shown == true and bChestSet:IsVisible())
bChestHold:Hide()
check("Baganator hiding the corner frame, without a paint, clears the level and the arrow",
    not bChestSet:IsVisible())
widget.onUpdate(bChestHold, { itemID = 102, itemLink = "link2" })
check("a later paint shows the level and the arrow again", bChestSet:IsVisible()
    and bChestSet.up.shown == true and bChestSet.level.text == 25 and bChestHold.shown == true)
bWindow:Hide()
check("closing the bags hides the marks with them", not bChestSet:IsVisible() and not bHelmSet:IsVisible())
bWindow:Show()
check("reopening them, with no repaint of the slot, shows the marks again", bChestSet:IsVisible()
    and bHelmSet:IsVisible() and bChestSet.up.shown == true and bHelmSet.level.text == 30)
check("your gear's worth read once for that burst, not once a slot", state.powerReads == reads + 1)
local bOther = Frame()
local bOtherHold = widget.onInit(bOther)
widget.onUpdate(bOtherHold, { itemID = 102, itemLink = "link2" })
check("another character's icon, with no bag, still shows the marks", SetOn(bOtherHold).up.shown == true)
bHelm.width, bHelmHold.width = 34, 37
bHelmSet.rank.measured, bHelmSet.level.measured = 16, 15
widget.onUpdate(bHelmHold, { itemID = 101, itemLink = "link1" })
check("measured on the button, not its corner frame: a 34px slot lifts one", bHelmSet.level.y == UP)
bHelm.width, bHelmHold.width, bHelmSet.rank.measured, bHelmSet.level.measured = nil, nil, nil, nil
local bDetails = { itemID = 101, itemLink = "link1" }
Measure(check)("a Baganator slot painted", 1, function() widget.onUpdate(bHelmHold, bDetails) end)

-------------------------------------------------------------------------------
--  Bagnon's bags
-------------------------------------------------------------------------------
local hook = BAGNON.Item.UpdateSecondary
check("Bagnon hooked once, when Bag Marks first came on", hook ~= NOTHING)
ns.Apply()
check("a second apply does not hook it again", BAGNON.Item.UpdateSecondary == hook)
local nWindow = Frame()
local nBag = Frame(nWindow)
nBag.frame = nWindow
local function BagnonButton(id, link)
    local button = Frame(nBag)
    button.frame = nWindow
    button.info = { itemID = id, hyperlink = link }
    return button
end
local nHelm, nChest, nEmpty = BagnonButton(101, "link1"), BagnonButton(102, "link2"), BagnonButton()
state.now = 3
hook(nHelm)
hook(nChest)
hook(nEmpty)
local nHelmSet, nChestSet = SetOn(nHelm), SetOn(nChest)
check("over Bagnon's slot, on the button itself; none made for an empty slot", nHelmSet
    and nHelmSet.parent == nHelm and SetOn(nEmpty) == nil)
check("its gear shows the level, the star and Forever's mark", nHelmSet.level.text == 30
    and nHelmSet.rank.text ~= "" and nHelmSet.forever.shown == true and nHelmSet.up.shown == false)
check("the upgrade arrow on gear better than what you wear", nChestSet.up.shown == true
    and nChestSet.level.text == 25)
nHelm.width, nHelmSet.rank.measured, nHelmSet.level.measured = 34, 16, 15
hook(nHelm)
check("on a 34px Bagnon slot one goes up a line", nHelmSet.level.y == UP)
nHelm.width = nil
hook(nHelm)
check("on its usual 37px both share the bottom line", nHelmSet.level.y == LINE and nHelmSet.rank.y == LINE)
nHelmSet.rank.measured, nHelmSet.level.measured = nil, nil
nChest.info = { }
hook(nChest)
check("a slot emptied: its marks hide", nChestSet.shown == false)
nChest.info = { itemID = 102, hyperlink = "link2" }
hook(nChest)
RANK[102] = 2
for _, fn in ipairs(state.lists) do fn() end
check("a new list paints Bagnon's stars again, without asking Bagnon to update", nChestSet.rank.text ~= "")
RANK[102] = nil
nWindow:Hide()
for _, fn in ipairs(state.lists) do fn() end
check("closed bags are not repainted", nChestSet.rank.text ~= "")
nWindow:Show()
for _, fn in ipairs(state.lists) do fn() end
local nPooled = BagnonButton(102, "link2")
RANK[102] = 2
hook(nPooled)
RANK[102] = nil
nPooled.parent = Frame()
for _, fn in ipairs(state.lists) do fn() end
check("a button Bagnon put back in its pool, off screen but shown, is not repainted", SetOn(nPooled).rank.text ~= "")
Measure(check)("a Bagnon slot painted", 1, function() hook(nHelm) end)

-------------------------------------------------------------------------------
--  Off again
-------------------------------------------------------------------------------
local refreshed = state.refreshed
refreshes = BAGANATOR.refreshes
S.Set("bisBagMarks", false)
check("off: ours hide, EllesmereUI's item level back, its hook let go", helm.shown == false and mark.shown == false
    and eHelm.ItemLevelText.alpha == 1 and state.overlays.NaowhForever == nil and state.refreshed == refreshed)
check("off: Baganator's marks hide, a refresh is asked, and its widget stays", bHelmSet.shown == false
    and BAGANATOR.widgets.NaowhForeverBagMarks == widget and BAGANATOR.refreshes > refreshes)
bagFrame:UpdateItems()
check("and the game's bag updates paint nothing of ours", helm.shown == false)
widget.onUpdate(bHelmHold, { itemID = 101, itemLink = "link1" })
check("and a Baganator update paints nothing of ours", bHelmSet.shown == false and bHelmHold.shown == false)
hook(nHelm)
check("Bagnon's marks hide, and its updates paint nothing of ours", nHelmSet.shown == false
    and BAGNON.Item.UpdateSecondary == hook)
local again = BAGANATOR.refreshes
S.Set("bisBagMarks", true)
check("on again: EllesmereUI's hook taken again, its bags repainted, Baganator refreshed, still one widget",
    state.overlays.NaowhForever ~= nil and state.refreshed > refreshed and helm.shown == true
    and BAGANATOR.widgets.NaowhForeverBagMarks == widget and BAGANATOR.refreshes > again)
widget.onUpdate(bHelmHold, { itemID = 101, itemLink = "link1" })
check("on again: Baganator's slot paints", bHelmSet.shown == true and bHelmSet.level.text == 30)
check("on again: Bagnon's open bags repainted", nHelmSet.shown == true and nHelmSet.level.text == 30)

-------------------------------------------------------------------------------
--  Gear Set Marks: a hanger on what is in one of your gear sets, off by default
-------------------------------------------------------------------------------
state.setItems = { [1] = 0, [5] = 102 }
local setWatch
local function SetWatch()
    for _, f in ipairs(state.madeFrames or {}) do if f.onEvent and f.events.EQUIPMENT_SETS_CHANGED then return f end end
end
bagFrame:UpdateItems()
check("Gear Set Marks off: no hanger, the sets never read", chest.gearMark == nil and state.setReads == nil)
local create = env.CreateFrame
env.CreateFrame = function(...)
    local f = create(...)
    state.madeFrames = state.madeFrames or {}
    state.madeFrames[#state.madeFrames + 1] = f
    return f
end
S.Set("bisSetMarks", true)
bagFrame:UpdateItems()
check("on: a hanger on the chest in a set, none on the helm", chest.gearMark and chest.gearMark.shown == true
    and (helm.gearMark == nil or helm.gearMark.shown == false))
check("the sets read once, not once a slot", state.setReads == 1)
setWatch = SetWatch()
check("it listens for the sets changing", setWatch ~= nil)
state.setItems = { [1] = 101 }
setWatch.onEvent(setWatch, "EQUIPMENT_SETS_CHANGED")
check("a set saved again: the marks follow it", helm.gearMark and helm.gearMark.shown == true
    and chest.gearMark.shown == false and state.setReads == 2)
check("under Forever's mark when that shows", helm.gearMark.points.TOPLEFT == helm.forever)
S.Set("bisSetMarks", false)
bagFrame:UpdateItems()
check("off again: the hangers hide and the sets are not listened for", helm.gearMark.shown == false
    and next(setWatch.events) == nil)

print(("test-bag-marks: %d checks passed"):format(checks))
