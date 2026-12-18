-- Run with Lua 5.1 from the repository root: item loot on the live Loot Feed. Looting an item
-- that already has a line on screen adds to that line instead of stacking another, a different
-- item gets its own line, and a faded line is not merged into. Frames here are stubs: this does
-- not emulate the game's renderer or its animations.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local methods = {}
local frameMeta = { __index = function(_, k)
    local m = methods[k]
    if m then return m end
    if type(k) == "string" and k:find("^[A-Z]") then return methods.Nothing end
end }
local frames = {}
local function New(kind, parent, name)
    local f = setmetatable({ kind = kind, parent = parent, name = name, scripts = {}, events = {}, shown = true },
        frameMeta)
    frames[#frames + 1] = f
    return f
end
function methods.Nothing() end
function methods:SetScript(k, v) self.scripts[k] = v end
function methods:RegisterEvent(e) self.events[e] = true end
function methods:UnregisterEvent(e) self.events[e] = nil end
function methods:UnregisterAllEvents() for e in pairs(self.events) do self.events[e] = nil end end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:SetShown(on) self.shown = on and true or false end
function methods:IsShown() return self.shown end
function methods:GetParent() return self.parent end
function methods:SetText(t) self.text = t end
function methods:SetColor(r, g, b) self.color = { r, g, b } end
function methods:SetTexture(t) self.texture = t end
function methods:SetDesaturated(on) self.desaturated = on end
function methods:SetVertexColor(r, g, b) self.tint = { r, g, b } end
function methods:SetAlpha(a) self.alpha = a end
function methods:CreateTexture() return New("Texture", self) end
function methods:CreateFontString() return New("FontString", self) end
function methods:CreateAnimationGroup() return New("AnimationGroup", self) end
function methods:CreateAnimation() return New("Animation", self) end

local defaults = { enabled = true, lootFeed = true, lootFeedMoney = true, lootFeedXP = false, lootFeedQuality = 1,
    lootFeedQuest = true, lootFeedRep = false, lootFeedCount = 6, lootFeedFade = 5, lootFeedStyle = "dark",
    lootFeedGlow = false, lootFeedValue = true, lootFeedBank = true, lootFeedPrice = "vendor", lootFeedGPH = false,
    hideLootWindow = false, fastLoot = false, lootFeedWidth = 340, lootFeedHeight = 36, lootFeedSpacing = -1,
    lootFeedGrowth = "up", lootFeedFont = "", lootFeedFontSize = 13, lootFeedQuestBorderColor = false,
    lootFeedQuestBorderBrightness = 1 }
local S = { Get = function(k) return defaults[k] end, Set = function(k, v) defaults[k] = v end }
local junkMarks = {}

local THEME = { fg = { r = 1, g = 1, b = 1 }, muted = { r = 0.6, g = 0.6, b = 0.6 },
    accent = { r = 0, g = 0.57, b = 0.93 }, bg = { r = 0, g = 0, b = 0 } }
local ns = { L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower,
    QoLConstants = dofile("Tools/regression/qol_constants.lua"),
    QoLSettings = S, THEME = THEME,
    Apply = function() end, ShowUnlockMode = function() end, HideUnlockMode = function() end,
    BankCount = function() return 0 end,
    ScrapMarker = { IsScrap = function(id) return junkMarks[id] == true end },
    AuctionPrice = function(id) if id == 2592 then return 250 elseif id == 2840 then return 40 end end,
    Border = function(parent)
        local border = New("Border", parent)
        border._frame = New("Frame", parent)
        return border
    end,
    Font = function(parent) return New("FontString", parent) end,
    Solid = function(parent) return New("Texture", parent) end,
    ThemeTint = function(_, literal) return literal end,
    OnePixel = function() return 1 end,
    UI = { FontPath = function() return "font" end, AttachMover = function(f) return New("Mover", f) end },
    Shared = {
        Style = dofile("Tools/regression/shared_style.lua"),
        Parts = { HUD_OUTLINES = { {}, {} }, HudFont = function(fs) return fs end },
        Settings = {
            Group = function(name) return { group = name } end,
            Look = function() return {} end,
            Page = function() return { Card = function() end } end,
        },
    },
}
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end

local now = 0
local zone, wall = "Elwynn Forest", 1000
local env = setmetatable({
    GetRealZoneText = function() return zone end,
    time = function() return wall end,
    C_QuestLog = { GetTitleForQuestID = function() return "Quest" end },
    NaowhForever = ns, UIParent = New("Frame"), GameTooltip = New("GameTooltip"),
    CreateFrame = function(kind, name, parent) return New(kind, parent, name) end,
    CreateColor = function() return {} end,
    Enum = { ItemQuality = { Common = 1, Uncommon = 2 } },
    hooksecurefunc = function(t, k, fn)
        local old = t[k]
        t[k] = function(...) old(...); fn(...) end
    end,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    BreakUpLargeNumbers = function(n) return tostring(n) end,
    GetTime = function() return now end,
    LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d.", LOOT_ITEM_SELF = "You receive loot: %s.",
    LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d.", LOOT_ITEM_PUSHED_SELF = "You receive item: %s.",
    GOLD_AMOUNT = "%d Gold", SILVER_AMOUNT = "%d Silver", COPPER_AMOUNT = "%d Copper",
    FACTION_STANDING_INCREASED = "Reputation with %s increased by %d.",
    COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED = "You gain %d experience.",
}, { __index = _G })
env.Item = { CreateFromItemLink = function(_, link)
    local id = tonumber(link:match("item:(%d+)"))
    return { IsItemEmpty = function() return false end, ContinueOnItemLoad = function(_, fn) fn() end,
        GetItemName = function() return "Item" .. id end, GetItemID = function() return id end }
end }
env.C_Item = { GetItemInfo = function() return nil, nil, 1, nil, nil, nil, nil, nil, nil, "icon", 100 end,
    GetItemQualityColor = function() return 1, 1, 1, "ffffffff" end,
    GetItemCount = function() return 0 end, GetItemInfoInstant = function() end }
env.UnitGUID = function(unit) assert(unit, "Usage: UnitGUID(unit)"); return unit == "target" and "Creature-1" or unit == "nameplate1" and "Creature-2" or nil end
env.UnitName = function(unit) return unit == "target" and "Defias Thug" or "Kobold Miner" end
env.C_NamePlate = { GetNamePlates = function() return { {}, { unitToken = "nameplate1" } } end }
env._G = env
local early = {}
ns.AccountSettings = function() return early end
local chunk = assert(loadfile("NaowhForever_QoL/Loot/LootFeed.lua"))
setfenv(chunk, env)
chunk()

for i = 1, #frames do
    local f = frames[i]
    if f.events.PLAYER_LOGIN then f.scripts.OnEvent(f, "PLAYER_LOGIN") end
end

local events
for _, f in ipairs(frames) do if f.events.CHAT_MSG_LOOT then events = f end end
check("the feed listens for item loot once it is on", events ~= nil)
local function Loot(link, count)
    local text = count and ("You receive loot: %sx%d."):format(link, count) or ("You receive loot: %s."):format(link)
    events.scripts.OnEvent(events, "CHAT_MSG_LOOT", text)
end

local function Lines()
    local out = {}
    for _, f in ipairs(frames) do
        if type(f.coins) == "table" and f.anim and f.shown and f.link then out[#out + 1] = f end
    end
    return out
end

local WOOL, LINEN = "|Hitem:2592::::|h[Wool Cloth]|h", "|Hitem:2589::::|h[Linen Cloth]|h"
Loot(WOOL)
local lines = Lines()
local row = lines[1]
check("item loot adds one line", #lines == 1)
check("the line shows the item once", row.name.text:find("x1", 1, true) ~= nil)

Loot(WOOL, 2)
check("the same item adds to its line", #Lines() == 1 and row.name.text:find("x3", 1, true) ~= nil)
check("and the line's value adds up", row.worth == 300)

Loot(LINEN)
lines = Lines()
check("a different item gets its own line", #lines == 2)

Loot(WOOL)
check("the first item's line still takes its loot", #Lines() == 2 and row.name.text:find("x4", 1, true) ~= nil)

row.anim.scripts.OnFinished()
Loot(WOOL)
check("a faded line is not merged into", row.shown and row.name.text:find("x1", 1, true) ~= nil)
S.Set("lootFeedCountFirst", true)
Loot(WOOL)
check("Amount Before Name puts the amount first", row.name.text == "|cff20ff202x|r |cffffffffItem2592|r")
S.Set("lootFeedCountFirst", false)

check("Quality Border starts off", not row.qualityBorder._frame.shown)
env.ColorManager = { GetColorDataForBagItemQuality = function(q) return q > 0 and { r = q / 10, g = 0, b = 0 } or nil end }
S.Set("lootFeedQualityBorder", true)
check("on, the line's icon is edged in its quality color",
    row.qualityBorder._frame.shown and row.qualityBorder.color[1] == 0.1)
events.scripts.OnEvent(events, "CHAT_MSG_MONEY", "You loot 3 Copper")
local coin
for _, f in ipairs(frames) do if f.copper and f.shown then coin = f end end
check("a money line has no quality edge", coin and not coin.qualityBorder._frame.shown)
local itemInfo = env.C_Item.GetItemInfo
env.C_Item.GetItemInfo = function() return nil, nil, 0, nil, nil, nil, nil, nil, nil, "icon", 1 end
S.Set("lootFeedQuality", 0)
local FANG = "|Hitem:4865::::|h[Broken Fang]|h"
Loot(FANG)
local poor
for _, line in ipairs(Lines()) do if line.link == FANG then poor = line end end
check("a poor item, which the game's bags leave unedged, has no edge", poor and not poor.qualityBorder._frame.shown)
S.Set("lootFeedQuality", 1)
env.C_Item.GetItemInfo = itemInfo
poor.anim.scripts.OnFinished()
S.Set("lootFeedQualityBorder", false)
check("off again, the edge goes", not row.qualityBorder._frame.shown)

local held, banked = { [2592] = 2 }, { [2592] = 5 }
local function Id(link) return tonumber(link:match("item:(%d+)")) end
env.C_Item.GetItemCount = function(link, bank) return bank and -1 or held[Id(link)] or 0 end
env.C_Item.GetItemInfoInstant = Id
ns.BankCount = function(id) return banked[id] or 0 end
Loot(WOOL)
check("Count Bank Items adds the saved bank to the bags", row.bags.text == 7)
S.Set("lootFeedBank", false)
events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED")
check("off, the number counts the bags only", row.bags.text == 2)
S.Set("lootFeedBank", true)

local function LootWatched()
    for _, f in ipairs(frames) do if f.events.LOOT_READY then return true end end
    return false
end
ns.GamepadStandDown = function() return true end
S.Set("hideLootWindow", true)
check("under the Gamepad style, Hide Blizzard Loot Window loots nothing", not LootWatched())
S.Set("fastLoot", true)
check("while Faster Auto Loot still does", LootWatched())
S.Set("fastLoot", false)
S.Set("hideLootWindow", false)

local loot, bag, restore = {}, {}, nil
env.LootFrame = { scale = 1, Open = function() end,
    GetScale = function(self) return self.scale end, SetScale = function(self, s) self.scale = s end,
    HideAnim = { HookScript = function(_, _, fn) restore = fn end } }
env.IsShiftKeyDown = function() return false end
env.IsInGroup = function() return false end
env.LootSlot = function() end
env.C_Timer = { After = function() end }
env.NUM_BAG_SLOTS = 0
env.GetNumLootItems = function() return #loot end
env.GetLootSlotInfo = function(i) return "icon", "name", loot[i].count, nil, 1, false, false, nil, false, false end
env.GetLootSlotLink = function(i) return loot[i].link end
env.C_Container = { GetContainerNumFreeSlots = function() return 0 end,
    GetContainerNumSlots = function() return #bag end,
    GetContainerItemInfo = function(_, slot) return bag[slot] end }
env.C_Item.GetItemMaxStackSizeByID = function() return 20 end
env.C_Item.GetItemInfoInstant = function(link) return tonumber(link:match("item:(%d+)")) end
ns.GamepadStandDown = function() return false end
S.Set("hideLootWindow", true)

local watch
for _, f in ipairs(frames) do if f.events.LOOT_READY then watch = f end end
local function Hidden(link, count)
    loot = { { link = link, count = count } }
    watch.scripts.OnEvent(watch, "LOOT_READY")
    env.LootFrame:Open()
    local hidden = env.LootFrame.scale < 1
    watch.scripts.OnEvent(watch, "LOOT_CLOSED")
    restore()
    return hidden
end

bag = { { itemID = 2589, stackCount = 6 } }
check("with full bags, loot that tops up a stack keeps the loot window hidden", Hidden(LINEN, 3))
check("but loot with no stack to join brings the window back", not Hidden(WOOL, 1))
check("and so does more than the stack has room for", not Hidden(LINEN, 15))
bag = { { itemID = 2589, stackCount = 6 }, { itemID = 2589, stackCount = 15 } }
check("room in every stack of the item counts", Hidden(LINEN, 15))
env.C_Item.GetItemMaxStackSizeByID = function(id) assert(id, "no item ID"); return 20 end
check("loot whose link names no item brings the window back, without an error", not Hidden("|Hcurrency:1|h[Token]|h", 1))
check("a slot the game has no info for yet brings the window back, without an error", not Hidden(LINEN, nil))
check("the window gets its size back once the loot closes", env.LootFrame.scale == 1)
local bind
env.Enum.ItemBind = { OnEquip = 2, OnAcquire = 1 }
env.C_Item.GetItemInfo = function() return nil, nil, 1, nil, nil, nil, nil, nil, nil, "icon", 100, nil, nil, bind end
S.Set("fastLootSkipBop", true)
bind = 1
check("with Leave Bind on Pickup Items, a Bind on Pickup item brings the window back", not Hidden(LINEN, 3))
bind = 2
check("but a Bind on Equip item is still taken out of sight", Hidden(LINEN, 3))
bind = nil
check("and an item with no info yet is left for the player", not Hidden(LINEN, 3))
local looted = {}
env.LootSlot = function(i) looted[#looted + 1] = i end
env.C_Timer.After = function(_, fn) fn() end
bind = 1
loot = { { link = LINEN, count = 1 } }
watch.scripts.OnEvent(watch, "LOOT_READY")
check("the Bind on Pickup slot is never looted", #looted == 0)
watch.scripts.OnEvent(watch, "LOOT_CLOSED")
S.Set("fastLootSkipBop", false)
watch.scripts.OnEvent(watch, "LOOT_READY")
check("off, it is looted as before", looted[1] == 1)
watch.scripts.OnEvent(watch, "LOOT_CLOSED")
env.C_Timer.After = function() end
env.LootSlot = function() end
env.C_Item.GetItemInfo = itemInfo
S.Set("hideLootWindow", false)
ns.GamepadStandDown = nil

local tip = {}
local tooltip = env.GameTooltip
function tooltip.SetText(_, text) tip = { text } end
function tooltip.AddLine(_, text) tip[#tip + 1] = text end
function tooltip.AddDoubleLine(_, left, right) tip[#tip + 1] = left .. "=" .. right end
env.C_CurrencyInfo = { GetCoinTextureString = tostring }
env.SecondsToTime = function(seconds) return seconds .. "s" end
env.HIGHLIGHT_FONT_COLOR = { GetRGB = function() return 1, 1, 1 end }
env.GRAY_FONT_COLOR = env.HIGHLIGHT_FONT_COLOR
env.C_Timer.NewTicker = function() return { Cancel = function() end } end
local ctrl, shift = false, false
env.IsControlKeyDown = function() return ctrl end
env.IsShiftKeyDown = function() return shift end
defaults.lootFeedGPHPos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 }
S.Set("lootFeedGPHBox", true)
local box
for _, f in ipairs(frames) do if f.scripts.OnMouseUp and f.parent == env.UIParent then box = f end end
local function Click()
    box.scripts.OnMouseUp(box, "RightButton")
end
local function Tip()
    box.scripts.OnEnter(box)
    return table.concat(tip, "|")
end
ctrl = true
Click()
ctrl = false
now = 100
Loot(WOOL, 2)
events.scripts.OnEvent(events, "CHAT_MSG_MONEY", "You loot 3 Copper")
now = 1900
shift = true
Click()
check("Shift+Right-click pauses the session", Tip():find("(Paused)", 1, true) ~= nil)
Loot(LINEN)
check("loot while paused is not counted", not Tip():find("Linen", 1, true))
now = 5000
Click()
shift = false
now = 6800
Loot(LINEN)
local text = Tip()
check("the paused time is left out of the session", text:find("603 in 3600s", 1, true) ~= nil)
check("items are priced at auction, or at a vendor without an auction price",
    text:find("Items at auction=600", 1, true) ~= nil)
check("and at a vendor", text:find("Items at a vendor=300", 1, true) ~= nil)
check("money counts on its own line", text:find("Money=3", 1, true) ~= nil)
check("the session's items are listed most valuable first",
    text:find(WOOL .. " x2=500|" .. LINEN .. " x1=100", 1, true) ~= nil)
ctrl = true
Click()
ctrl = false
check("Ctrl+Right-click starts again", not Tip():find("Items at auction", 1, true))
S.Set("lootFeedGPHBox", false)

local QUEST_BANG = "Interface\\ContainerFrame\\UI-Icon-QuestBang"
local QUEST_BORDER = "Interface\\ContainerFrame\\UI-Icon-QuestBorder"
local QUEST_CLASS = 12
local bagItems, questInfo, classes, lookups = {}, {}, {}, 0
env.Enum.ItemClass = { Questitem = QUEST_CLASS }
env.BACKPACK_CONTAINER, env.NUM_TOTAL_EQUIPPED_BAG_SLOTS = 0, 4
env.ColorManager = { GetColorDataForBagItemQuality = function() return { r = 1, g = 1, b = 1 } end }
env.C_Container = {
    GetContainerNumSlots = function(id) return id == 0 and 16 or 0 end,
    GetContainerItemID = function(_, slot) lookups = lookups + 1 return bagItems[slot] end,
    GetContainerItemQuestInfo = function(_, slot) return questInfo[slot] or { isQuestItem = false } end,
}
env.C_Item.GetItemInfoInstant = function(link)
    local id = tonumber(link:match("item:(%d+)"))
    return id, nil, nil, nil, nil, classes[id] or 7
end
local function Line(link)
    for _, f in ipairs(Lines()) do if f.link == link then return f end end
end
local function Settle() events.scripts.OnEvent(events, "BAG_UPDATE_DELAYED") end
local STARTER, OBJECTIVE, PLAIN, LATE = "|Hitem:9001::::|h[Starter]|h", "|Hitem:9002::::|h[Objective]|h",
    "|Hitem:9003::::|h[Plain]|h", "|Hitem:9004::::|h[Late]|h"
bagItems[3], questInfo[3] = 9001, { isQuestItem = false, questID = 50, isActive = false }
bagItems[4], questInfo[4] = 9002, { isQuestItem = true, isActive = false }
bagItems[5] = 9003
classes[9004] = QUEST_CLASS
S.Set("lootFeedQualityBorder", true)

Loot(STARTER)
check("Quest Item Border off: no quest mark", not Line(STARTER).questMark.shown)
check("and the bags are not searched", lookups == 0)
check("the quality border shows as before", Line(STARTER).qualityBorder._frame.shown)

S.Set("lootFeedQuestBorder", true)
Loot(OBJECTIVE)
Loot(PLAIN)
Loot(LATE)
local objective = Line(OBJECTIVE)
check("an item needed for a quest gets the quest border",
    objective.questMark.shown and objective.questMark.texture == QUEST_BORDER)
check("in place of the quality border", not objective.qualityBorder._frame.shown)
check("an ordinary item keeps only its quality border",
    not Line(PLAIN).questMark.shown and Line(PLAIN).qualityBorder._frame.shown)
check("a Quest item not in the bags yet is marked from its class",
    Line(LATE).questMark.shown and Line(LATE).questMark.texture == QUEST_BORDER)

bagItems[6], questInfo[6] = 9004, { isQuestItem = false, questID = 51, isActive = false }
Settle()
check("once the bags settle, a quest it starts shows the !", Line(LATE).questMark.texture == QUEST_BANG)
check("the line loaded before the switch is marked then too",
    Line(STARTER).questMark.shown and Line(STARTER).questMark.texture == QUEST_BANG)

questInfo[6].isActive = true
Settle()
check("a quest already taken shows the border", Line(LATE).questMark.texture == QUEST_BORDER)

local mark, glow = Line(LATE).questMark, Line(LATE).questGlow
check("by default the mark keeps the game's gold, with no glow over it",
    not mark.desaturated and mark.tint[1] == 1 and mark.tint[3] == 1 and not glow.shown)
S.Set("lootFeedQuestBorderColor", { r = 0, g = 1, b = 0 })
check("a picked color tints the mark from grey", mark.desaturated and mark.tint[1] == 0 and mark.tint[2] == 1)
S.Set("lootFeedQuestBorderBrightness", 1.6)
check("brightness over 100% lays the same mark over it at the extra alpha",
    glow.shown and glow.texture == mark.texture and math.abs(glow.alpha - 0.6) < 1e-9 and glow.desaturated)
S.Set("lootFeedQuestBorderBrightness", 1)
check("and takes it away at 100%", not glow.shown)

S.Set("lootFeedQuestBorder", false)
check("turning it off takes the marks away", not Line(LATE).questMark.shown and not objective.questMark.shown)
check("and the quality borders come back", objective.qualityBorder._frame.shown)

local account = {}
ns.AccountSettings = function() return account end
ns.CharKey = function() return "Me-Realm" end
ns.ResetLootFeedSession()
now = 10000
Loot(WOOL, 2)
now = 10600
events.scripts.OnEvent(events, "PLAYER_LOGOUT")
check("nothing is saved while gold per hour is off", account.lootFeedSessions == nil)
defaults.lootFeedGPHBox = true
events.scripts.OnEvent(events, "PLAYER_LOGOUT")
local saved = account.lootFeedSessions["Me-Realm"]
check("logout saves the session for this character", saved and saved.value == 500 and saved.time == 600)
check("with its items", saved.items[1][1] == WOOL and saved.items[1][2] == 2 and saved.items[1][3] == 500)

local function Reload(isReload)
    local first = #frames + 1
    chunk()
    for i = first, #frames do
        local f = frames[i]
        if f.events.PLAYER_LOGIN then
            f.scripts.OnEvent(f, "PLAYER_LOGIN")
            f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD", not isReload, isReload)
        end
    end
    for i = first, #frames do
        local f = frames[i]
        if f.scripts.OnMouseUp and f.parent == env.UIParent then return f end
    end
end
local function TipOf(b)
    b.scripts.OnEnter(b)
    return table.concat(tip, "|")
end
now = 10700
box = Reload(true)
text = TipOf(box)
check("a reload picks the session back up, its clock counting the reload", text:find("500 in 700s", 1, true) ~= nil)
check("with every item", text:find(WOOL .. " x2=500", 1, true) ~= nil)
local opened
ns.OpenLootSession = function() opened = true end
box.scripts.OnMouseUp(box, "LeftButton")
check("clicking the box opens the item list", opened)

box = Reload(false)
check("a new login starts from zero by default", not TipOf(box):find("Items at auction", 1, true))
defaults.lootFeedKeepSession = true
box = Reload(false)
check("Keep Session After Logout brings it back", TipOf(box):find("500 in 600s", 1, true) ~= nil)
now = 20000
check("without counting the time logged out", TipOf(box):find("500 in 600s", 1, true) ~= nil)

defaults.lootFeedManualStart = true
box = Reload(false)
check("and comes back stopped with Start Manually on", TipOf(box):find("(Paused)", 1, true) ~= nil)
for i = #frames, 1, -1 do
    if frames[i].events.CHAT_MSG_LOOT then
        events = frames[i]
        break
    end
end

ns.ResetLootFeedSession()
check("Start Manually: a new session waits to be started", TipOf(box):find("(Not Started)", 1, true) ~= nil)
now = 30000
Loot(WOOL)
check("and counts no loot until then", not TipOf(box):find("Wool", 1, true))
ns.LootFeed.StartStop()
now = 30600
Loot(WOOL)
check("once started it counts loot, its clock from the start", TipOf(box):find("250 in 600s", 1, true) ~= nil)
ns.LootFeed.StartStop()
now = 40000
check("stopping it holds the clock", TipOf(box):find("Gold per Hour (Paused)|250 in 600s", 1, true) ~= nil)
defaults.lootFeedManualStart = false

ns.ResetLootFeedSession()
check("with Keep Farm History off, a reset keeps nothing", account.lootFeedHistory == nil)
now = 50000
Loot(WOOL)
events.scripts.OnEvent(events, "QUEST_TURNED_IN", 1, 0, 50)
events.scripts.OnEvent(events, "PARTY_KILL", "Player-1", "Creature-1")
events.scripts.OnEvent(events, "PARTY_KILL", "Player-1", "Creature-2")
text = TipOf(box)
check("quest money counts on its own line", text:find("Quest rewards=50", 1, true) ~= nil)
check("not as money looted", text:find("Money=0", 1, true) ~= nil)
check("kills by you or your group are counted", text:find("Mobs killed=2", 1, true) ~= nil)
defaults.lootFeedQuest = false
events.scripts.OnEvent(events, "QUEST_TURNED_IN", 2, 0, 25)
defaults.lootFeedQuest = true
check("quest money counts with Show Quest Rewards off", TipOf(box):find("Quest rewards=75", 1, true) ~= nil)
local order, _, _, _, live = ns.LootFeed.Session()
check("each item keeps its quality", order[1].quality == 1)
check("each kill is counted under the mob's name, from your target or its nameplate",
    live.mobs["Defias Thug"] == 1 and live.mobs["Kobold Miner"] == 1)
check("and the session what each zone earned", live.zones["Elwynn Forest"] == 325)

ns.ResetLootFeedSession()
defaults.lootFeedHistory = true
now = 60000
zone = "Westfall"
Loot(WOOL, 2)
zone = "Elwynn Forest"
Loot(WOOL)
events.scripts.OnEvent(events, "PARTY_KILL", "Player-1", "Creature-3")
check("a mob no unit shows is counted as Unknown", select(5, ns.LootFeed.Session()).mobs.Unknown == 1)
now = 60600
wall = 2000
ns.ResetLootFeedSession()
local history = account.lootFeedHistory["Me-Realm"]
local kept = history and history.list[1]
check("with Keep Farm History on, a reset keeps the session", kept and #history.list == 1)
check("its value, time, kills and items", kept.value == 750 and kept.time == 600 and kept.kills == 1
    and kept.items == 3 and kept.at == 2000)
check("under the zone it earned most in", kept.zone == "Westfall")
check("and adds it to the totals", history.totals.sessions == 1 and history.totals.value == 750)
ns.ResetLootFeedSession()
check("an empty session is not kept", #history.list == 1)
events.scripts.OnEvent(events, "PARTY_KILL", "Player-1", "Creature-4")
now = 60700
ns.ResetLootFeedSession()
check("a kill starts the clock, so a session of kills alone is kept", #history.list == 2
    and history.list[2].kills == 1 and history.list[2].time == 100)
check("history adds up the kills by mob", history.totals.mobs.Unknown == 2)

Loot(LINEN)
events.scripts.OnEvent(events, "PARTY_KILL", "Player-1", "Creature-1")
now = 61000
wall = 3000
events.scripts.OnEvent(events, "PLAYER_LOGOUT")
defaults.lootFeedKeepSession = false
box = Reload(false)
check("a session ended by logout is kept at the next login", #history.list == 3 and history.list[3].at == 3000)
check("and is not kept twice", account.lootFeedSessions["Me-Realm"] == nil)
check("with its kills by mob", history.totals.mobs["Defias Thug"] == 1 and history.totals.mobs.Unknown == 2)
check("the totals add up", history.totals.value == 850)

account.lootFeedSessions["Me-Realm"] = { time = 60, at = 0, value = 100, money = 0, auction = 100, vendor = 100,
    items = { { WOOL, 1, 100 } } }
box = Reload(false)
local old = history.list[4]
check("a session saved before the breakdown is kept too", old and old.quest == 0 and old.kills == 0
    and old.zone == nil and old.items == 1)
for i = #frames, 1, -1 do
    if frames[i].events.CHAT_MSG_LOOT then
        events = frames[i]
        break
    end
end

for _ = 1, 300 do
    Loot(WOOL)
    ns.ResetLootFeedSession()
end
check("only the last 300 sessions are listed", #history.list == 300)
check("while the totals count every one", history.totals.sessions == 304)
local changes = {}
ns.LootFeed.OnSessionChange = function(changed) changes[#changes + 1] = changed or false end
Loot(WOOL)
check("loot tells the window the session changed, not its history", changes[#changes] == false)
ns.ResetLootFeedSession()
local archived = false
for _, changed in ipairs(changes) do archived = archived or changed end
check("a kept session tells it the history changed", archived)
changes = {}
ns.LootFeed.ClearHistory()
check("and so does Clear", changes[1] == true)
ns.LootFeed.OnSessionChange = nil
check("Clear forgets this character's history", account.lootFeedHistory["Me-Realm"] == nil
    and ns.LootFeed.History() == nil)
defaults.lootFeedHistory = false

function methods:SetFont() end
function methods:GetStringHeight() return 10 end
function methods:GetStringWidth() return #(self.text or "") * 6 end
function methods:SetSize(w, h) self.w, self.h = w, h end
function methods:SetWidth(w) self.w = w end
function methods:SetPoint(point, x, y) self.point, self.x, self.y = point, x, y end
function methods:GetSize() return self.w or 0, self.h or 0 end
function methods:GetWidth() return self.w or 0 end
function methods:GetHeight() return self.h or 0 end
function methods:IsMouseOver() return false end
function methods:HookScript(k, fn) self.hooks = self.hooks or {}; self.hooks[k] = fn end
local Parts = ns.Shared.Parts
Parts.HudBackdrop = function() return { SetMode = function(_, mode) return mode end } end
Parts.HudFlags = function(outline) return outline or "" end
Parts.HudText = function(fs) return fs end
Parts.Coins = function(copper) return tostring(copper) end
Parts.BarButton = function(parent, texture, tipText, hint, onClick)
    local button = New("Button", parent)
    button.icon = New("Texture", button)
    button.icon.texture, button.tip, button.hint, button.click = texture, tipText, hint, onClick
    button:SetSize(16, 16)
    return button
end
env.C_Item.GetItemQualityColor = function(quality) return quality, 1, 1, "ffffffff" end
local St = ns.Shared.Style
local cardChunk = assert(loadfile("NaowhForever_QoL/Loot/GoldPerHourCard.lua"))
setfenv(cardChunk, env)
cardChunk()
defaults.lootFeedOutline, defaults.lootFeedGPHLook = "", "card"
S.Set("lootFeedGPHLook", "card")
local card = box.card
check("Box Look Card shows the card in place of the line", card and card.shown and not box.row.shown)
ns.ResetLootFeedSession()
check("before any loot the card waits for it", card.status.text == "Starts with your next loot or kill"
    and card.toggle.icon.texture == St.PLAY and card.controls.shown)
now = 70000
card.toggle.click()
now = 70065
ns.LootFeed.StartStop()
ns.LootFeed.StartStop()
check("play starts the clock at once, before any loot", card.status.text == "Elwynn Forest" .. St.PLACE_DOT .. "1:05"
    and card.toggle.icon.texture == St.PAUSE)
check("while it runs the buttons wait for a hover", not card.controls.shown)
check("rows with nothing in them stay hidden", not card.rows.kills.label.shown and not card.rows.quest.label.shown)
Loot(WOOL, 2)
events.scripts.OnEvent(events, "PARTY_KILL", "Player-1", "Creature-9")
check("the card adds up what the session earned", card.rate.text == "500" and card.unit.text == "this session"
    and card.rows.ah.amount == 500 and card.rows.looted.amount == 2)
check("and shows the kills once there are some", card.rows.kills.label.shown and card.rows.kills.amount == 1)
local money, ah = card.rows.money.cells, card.rows.ah.cells
check("each value splits into gold, silver and copper", ah[1].text == "" and ah[2].text == "500" and ah[3].text == ""
    and money[3].text == "0")
check("and the coins line up in columns", money[3].x == ah[3].x and money[3].w == ah[3].w
    and ah[2].x == ah[3].x - ah[3].w - 4 and ah[2].w == 18)
check("a stripe shows value by quality", card.stripe.shown and card.stripe.parts[1].shown)
check("the box takes the card's size", box.w == card.w and box.h == card.h and card.w > 0)
env.C_Item.GetItemInfo = function() return nil, nil, 0, nil, nil, nil, nil, nil, nil, "icon", 100 end
Loot("|Hitem:4865::::|h[Broken Fang]|h")
env.C_Item.GetItemInfo = itemInfo
check("a grey below Lowest Quality Shown still counts, at its vendor price, as Vendor",
    card.rows.vendor.amount == 100 and not Line("|Hitem:4865::::|h[Broken Fang]|h"))
junkMarks[2592] = true
Loot(WOOL)
junkMarks[2592] = nil
check("so does an item the Junk Marker marked, not at its auction price", card.rows.vendor.amount == 200
    and card.rows.ah.amount == 500 and card.rate.text == "700")
Loot("|Hitem:2840::::|h[Copper Bar]|h")
check("an item counts at its vendor price when that beats its auction price", card.rows.ah.amount == 600)
check("the clock button offers Per Hour", card.hourly.tip == "Per Hour" and card.hourly.icon.texture == St.CLOCK)
card.hourly.click()
check("clicking it turns Per Hour on, and it stays lit", defaults.lootFeedPerHour == true
    and card.hourly.icon.tint[1] == THEME.accent.r and card.hourly.tip == "Per Session")
check("Per Hour makes the headline the rate", card.unit.text == "per hour" and card.rate.text == "44300")
check("and shows every amount per hour", card.rows.ah.amount == math.floor(600 / (65 / 3600))
    and card.rows.looted.amount == math.floor(5 / (65 / 3600)))
card.hourly.click()
check("Per Session brings the totals back", card.unit.text == "this session" and card.rate.text == "800"
    and card.rows.ah.amount == 600
    and card.hourly.icon.tint[1] == THEME.muted.r and card.hourly.tip == "Per Hour")
ns.LootFeed.StartStop()
check("paused, the card says so and offers play again", card.status.text:find("^Paused") ~= nil
    and card.toggle.icon.texture == St.PLAY and card.controls.shown)
S.Set("lootFeedGPHLook", "line")
check("Box Look Line brings the one-line box back", box.row.shown and not card.shown)
defaults.lootFeedGPHLook = nil
defaults.lootFeedHistory = true
account.lootFeedHistory = { ["Me-Realm"] = { list = {},
    totals = { sessions = 1, time = 60, value = 10, money = 10, quest = 0, kills = 0, items = 0 } } }
ns.ResetLootFeedSession()
local farmed = account.lootFeedHistory["Me-Realm"]
check("a kept session keeps its vendor value, even in history kept before it was counted",
    farmed.list[1].junk == 200 and farmed.totals.junk == 200 and farmed.totals.value == 810)
defaults.lootFeedHistory = false


local alerts, played = {}, nil
Parts.Toast = function(spec) local t = New("Frame"); t.spec, t.shown = spec, false; return t end
Parts.FillToast = function(t, title, line, textures) t.title, t.line, t.icon = title, line, textures[1] end
Parts.ShowToast = function(t) alerts[#alerts + 1] = t.title; t.shown = true end
ns.Shared.Sounds = { Play = function(key) played = key end }
ns.UI.RefreshPage = function() end
env.strtrim = function(str) return (str:gsub("^%s+", ""):gsub("%s+$", "")) end
for _, file in ipairs({ "NaowhForever_QoL/Loot/LootAlert.lua", "NaowhForever_QoL/Loot/LootZones.lua" }) do
    local extra = assert(loadfile(file))
    setfenv(extra, env)
    extra()
end

defaults.lootFeedAlert, defaults.lootFeedAlertCommon, defaults.lootFeedAlertMoney = true, 1, 1
defaults.lootFeedAlertSound, defaults.lootFeedAlertSoundKey = true, "game:legendary"
defaults.lootFeedAlertToast = true
Loot(WOOL)
check("Loot Alert stays quiet below the amount for the item's quality", #alerts == 0)
Loot(WOOL, 40)
check("and toasts a stack worth at least it, by name and worth", #alerts == 1
    and alerts[1] == "|cffffffffItem2592|r" and ns.LootFeed.Alert and played == nil)
events.scripts.OnEvent(events, "CHAT_MSG_MONEY", "You loot 2 Gold")
check("money counts too, and a toast already up plays the sound", #alerts == 2 and alerts[2] == "Coins"
    and played == "game:legendary")
defaults.lootFeedAlertMoney = 3
events.scripts.OnEvent(events, "CHAT_MSG_MONEY", "You loot 2 Gold")
check("money has its own amount", #alerts == 2)
defaults.lootFeedAlertCommon = 0
Loot(WOOL, 40)
check("0g turns a quality off", #alerts == 2)
env.C_Item.GetItemInfo = function() return nil, nil, 5, nil, nil, nil, nil, nil, nil, "icon", 100 end
defaults.lootFeedAlertEpic = 1
Loot(WOOL, 40)
check("anything above epic goes by the Epic amount", #alerts == 3)
env.C_Item.GetItemInfo = itemInfo
defaults.lootFeedAlertCommon = 1
defaults.lootFeedAlert = false
Loot(WOOL, 40)
check("off, it toasts nothing", #alerts == 3)
defaults.lootFeedAlert = true
local printed
ns.Print = function(msg) printed = msg end
defaults.lootFeedAlertChat = true
Loot(WOOL, 40)
check("Chat Line prints the item's link and worth", #alerts == 4
    and printed == "Loot Alert: " .. WOOL .. ", worth 10000.")
defaults.lootFeedAlertToast, played = false, nil
events.scripts.OnEvent(events, "CHAT_MSG_MONEY", "You loot 4 Gold")
check("with On-Screen Alert off there's no toast, but the line and the sound still come", #alerts == 4
    and printed == "Loot Alert: Coins, worth 40000." and played == "game:legendary")
defaults.lootFeedAlert, defaults.lootFeedAlertChat, defaults.lootFeedAlertToast = false, false, true

local function ZoneEvent()
    for _, f in ipairs(frames) do
        if f.events.ZONE_CHANGED_NEW_AREA then f.scripts.OnEvent(f, "ZONE_CHANGED_NEW_AREA") end
    end
end
local function Running()
    local _, _, _, running, current = ns.LootFeed.Session()
    return running, current.paused
end
ns.ResetLootFeedSession()
zone = "Elwynn Forest"
defaults.lootFeedZones = "Westfall, duskwood"
S.Set("lootFeedAutoStart", true)
check("Start in Farm Zones leaves a session alone outside the list", not Running())
zone = "Westfall"
ZoneEvent()
check("entering a farm zone starts it", Running())
zone = "Elwynn Forest"
ZoneEvent()
local running, paused = Running()
check("leaving for a zone off the list pauses it", not running and paused)
zone = "Duskwood"
ZoneEvent()
check("zone names match whatever their case", Running())
ns.LootFeed.StartStop()
zone = "Westfall"
ZoneEvent()
check("a pause you make inside the list holds from one farm zone to the next", not Running())
zone = "Stranglethorn Vale"
ns.LootFeed.AddFarmZone()
ns.LootFeed.AddFarmZone()
check("Add This Zone adds the zone you're in, once", defaults.lootFeedZones == "Westfall, duskwood, Stranglethorn Vale")
S.Set("lootFeedAutoStart", false)
zone = "Elwynn Forest"
ZoneEvent()
zone = "Westfall"
ZoneEvent()
check("off, entering a farm zone starts nothing", not Running())

env.C_Item.GetItemInfoInstant = function(link) return tonumber(link:match("item:(%d+)")) end
local function Value()
    local list, total = ns.LootFeed.Session()
    return total, list
end
ns.ResetLootFeedSession()
Loot(WOOL, 2)
local usual = Value() / 2
ns.LootFeed.SetPrice(2592, 5000)
local total, items = Value()
check("a price you set revalues the session's items", total == 10000 and items[1].worth == 10000)
Loot(WOOL)
check("and new loot counts at it", Value() == 15000)
check("account-wide", account.lootFeedPrices[2592] == 5000)
ns.LootFeed.SetPrice(2592, nil)
check("clearing it goes back to the usual price", Value() == usual * 3)
local ORE = "|Hitem:2840::::|h[Copper Ore]|h"
Loot(ORE, 5)
ns.LootFeed.SetIgnored(2592, true)
total, items = Value()
check("ignoring an item takes it out of the session", #items == 1 and items[1].link == ORE and total == items[1].worth)
Loot(WOOL, 4)
check("and its loot is not counted", Value() == total and #select(2, Value()) == 1)
local SILK = "|Hitem:4306::::|h[Silk Cloth]|h"
ns.LootFeed.SetIgnored(4306, true)
Loot(SILK)
check("though the feed still lists it, with no value", Line(SILK) and Line(SILK).worth == 0)
ns.LootFeed.SetIgnored(2592, false)
Loot(WOOL)
check("stop ignoring it and it counts again", Value() == total + usual)

print(("test-loot-feed-items: %d checks passed"):format(checks))
