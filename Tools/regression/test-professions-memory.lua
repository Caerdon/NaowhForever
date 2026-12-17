-- Loads the Professions module's window, recipe finder, favourites and shopping list against
-- stubbed game APIs, opens the window beside the auction house, and drives what runs while it
-- is open: item data loading (the auction house's own lists load hundreds), an item that never
-- loads, bag updates, scrolling and redraws. It checks that unrelated item loads and failed
-- loads do not redraw anything, what each path costs in time and garbage, and that repeating
-- them does not grow retained memory. Run from the repo root (a folder argument loads the
-- module from there instead, to measure an older copy):
--   lua Tools/regression/test-professions-memory.lua
local DIR = arg and arg[1] or "NaowhForever_Professions"
local Load = dofile("Tools/regression/load_files.lua")

local checks, failures = 0, {}
local function check(label, value)
    checks = checks + 1
    if not value then failures[#failures + 1] = label end
end

local function Noop() end
local EMPTY = {}
local UNMET = { { name = "Anvil", met = false } }
local requirements = EMPTY

-- A runaway loop fails the test instead of hanging it.
local DEADLINE = os.clock() + 60
debug.sethook(function()
    if os.clock() > DEADLINE then error("test-professions-memory: still running after 60 s") end
end, "", 1000000)

-------------------------------------------------------------------------------
--  Time, timers and events
-------------------------------------------------------------------------------
local FRAME = 1 / 60
local now = 1000
-- Timers in parallel arrays, so scheduling one makes no garbage once the arrays have grown.
local timerFn, timerAt, timerCount = {}, {}, 0
-- Item loads answered on the next frame: itemID and whether it loaded.
local loadID, loadOK, loadCount = {}, {}, 0
local registry = {}     -- event -> { frame -> true }
local calls = setmetatable({}, { __index = function() return 0 end })
local function Count(name) calls[name] = calls[name] + 1 end

local function Fire(event, ...)
    local set = registry[event]
    if not set then return end
    for frame in pairs(set) do
        local fn = frame.scripts and frame.scripts.OnEvent
        if fn then fn(frame, event, ...) end
    end
end

local function RunTimers()
    local n, kept = timerCount, 0
    for i = 1, n do
        if timerAt[i] <= now then
            timerFn[i]()
        else
            kept = kept + 1
            timerFn[kept], timerAt[kept] = timerFn[i], timerAt[i]
        end
    end
    -- Timers scheduled while these ran sit after n; move them down behind the kept ones.
    for i = n + 1, timerCount do
        kept = kept + 1
        timerFn[kept], timerAt[kept] = timerFn[i], timerAt[i]
    end
    for i = kept + 1, timerCount do timerFn[i], timerAt[i] = nil, nil end
    timerCount = kept
end

-- One frame: the item loads asked for last frame answer, then the timers due run. Loads asked
-- for while those answer wait for the next frame.
local answerID, answerOK = {}, {}
local function Step()
    now = now + FRAME
    local n = loadCount
    for i = 1, n do answerID[i], answerOK[i] = loadID[i], loadOK[i] end
    loadCount = 0
    for i = 1, n do Fire("ITEM_DATA_LOAD_RESULT", answerID[i], answerOK[i]) end
    RunTimers()
end

local function Advance(seconds)
    local stop = now + seconds
    while now < stop do Step() end
end

-------------------------------------------------------------------------------
--  Frames
-------------------------------------------------------------------------------
local Widget
local methods = {}
-- A setter or other action a stub lacks does nothing; any other field never set is nil, as on
-- a real frame (BookPage, SearchBar).
local NOOP_PREFIXES = { "Set", "Clear", "Enable", "Register", "Start", "Stop", "Add", "Disable", "Raise" }
local widgetMeta = { __index = function(_, k)
    local m = methods[k]
    if m then return m end
    if type(k) ~= "string" then return end
    for _, p in ipairs(NOOP_PREFIXES) do
        if k:sub(1, #p) == p then
            methods[k] = Noop
            return Noop
        end
    end
end }

local function RunHooks(self, name)
    local hooks = self.hooks and self.hooks[name]
    if hooks then for i = 1, #hooks do hooks[i](self) end end
end

function methods.Show(self)
    if self.shown then return end
    self.shown = true
    local fn = self.scripts and self.scripts.OnShow
    if fn then fn(self) end
    RunHooks(self, "OnShow")
end
function methods.Hide(self)
    if not self.shown then return end
    self.shown = false
    local fn = self.scripts and self.scripts.OnHide
    if fn then fn(self) end
    RunHooks(self, "OnHide")
end
function methods.SetShown(self, on) if on then self:Show() else self:Hide() end end
function methods.IsShown(self) return self.shown end
function methods.SetScale(self, s) self.scale = s end
function methods.GetScale(self) return self.scale or 1 end
function methods.IsVisible(self) return self.shown end
function methods.SetText(self, v) self.text = v end
function methods.SetTextColor(self, r, g, b) self.textR, self.textG, self.textB = r, g, b end
function methods.GetText(self) return self.text end
function methods.GetStringWidth() return 20 end
function methods.GetStringHeight() return 12 end
function methods.GetWidth(self) return self.w or 400 end
function methods.GetHeight(self) return self.h or 500 end
function methods.SetSize(self, w, h) self.w, self.h = w, h end
function methods.SetWidth(self, w) self.w = w end
function methods.SetHeight(self, h) self.h = h end
function methods.GetFrameLevel() return 1 end
function methods.GetFrameStrata() return "MEDIUM" end
function methods.GetNumPoints() return 0 end
function methods.GetAlpha() return 1 end
function methods.GetLeft() return 300 end
function methods.GetTop() return 700 end
function methods.GetBottom(self) return self.bottom or 100 end
function methods.GetEffectiveScale() return 1 end
function methods.HasFocus() return false end
function methods.GetChecked(self) return self.checked end
function methods.SetChecked(self, v) self.checked = v end
function methods.SetEnabled(self, v) self.enabled = v end
function methods.GetParent(self) return self.parent end
function methods.GetPoint() return nil end
function methods.SetScript(self, name, fn)
    self.scripts = self.scripts or {}
    self.scripts[name] = fn
end
function methods.GetScript(self, name) return self.scripts and self.scripts[name] end
function methods.HookScript(self, name, fn)
    self.hooks = self.hooks or {}
    self.hooks[name] = self.hooks[name] or {}
    local hooks = self.hooks[name]
    hooks[#hooks + 1] = fn
end
function methods.CreateTexture(self) return Widget(self) end
function methods.CreateFontString(self) return Widget(self) end
function methods.GetStatusBarTexture(self) return Widget(self) end
function methods.RegisterEvent(self, event)
    registry[event] = registry[event] or {}
    registry[event][self] = true
end
methods.RegisterUnitEvent = methods.RegisterEvent
-- Only a key that is there is cleared: in Lua 5.1 setting an absent key to nil adds it, which
-- could rehash a set that Fire is walking.
function methods.UnregisterEvent(self, event)
    local set = registry[event]
    if set and set[self] then set[self] = nil end
end
function methods.UnregisterAllEvents(self)
    for _, set in pairs(registry) do
        if set[self] then set[self] = nil end
    end
end

local made = 0
function Widget(parent)
    made = made + 1
    local w = setmetatable({ shown = true, parent = parent }, widgetMeta)
    if parent then
        parent.children = parent.children or {}
        parent.children[#parent.children + 1] = w
    end
    return w
end

local env
local function CreateFrame(_, name, parent)
    local w = Widget(parent)
    if name then env[name] = w end
    return w
end

local function hooksecurefunc(a, b, c)
    local tbl, name, fn = a, b, c
    if type(a) == "string" then tbl, name, fn = env, a, b end
    local orig = tbl[name]
    tbl[name] = function(...)
        local r1, r2, r3 = orig(...)
        fn(...)
        return r1, r2, r3
    end
end

-------------------------------------------------------------------------------
--  Game data: Tailoring, the first recipes learned, the rest of RecipeData not yet
-------------------------------------------------------------------------------
local PROF = 197
local LEARNED_N = 60
local REAGENTS = {}            -- reagent itemIDs
for i = 1, 30 do REAGENTS[i] = 50000 + i end
local BROKEN = 49999           -- an item that never loads once `broken` is set (gone from the client)
local broken = false
local UNRELATED = 777777       -- an item the auction house loads for its own lists

local names, loaded, usableItems = {}, {}, {}
local function ItemNameOf(id)
    local n = names[id]
    if not n then n = "Item " .. id; names[id] = n end
    return n
end

local recipeIDs, recipeInfo, schematic, categoryInfo = {}, {}, {}, {}
local spellNames = {}

local api = {}
-- Called once the real data file has loaded.
function api.Build(data)
    local recipes = data[PROF].recipes
    for i = 1, LEARNED_N do
        local r = recipes[i]
        recipeIDs[i] = r.spell
        local cat = 100 + (i % 6)
        categoryInfo[cat] = categoryInfo[cat] or { name = "Category " .. cat, uiOrder = cat }
        recipeInfo[r.spell] = { recipeID = r.spell, name = "Recipe " .. i, icon = 1000 + i,
            categoryID = cat, learned = true, relativeDifficulty = i % 4, numAvailable = 0 }
        local slots = {}
        for k = 1, 3 do
            local item = REAGENTS[((i + k * 7) % #REAGENTS) + 1]
            slots[k] = { reagents = { { itemID = item } }, quantityRequired = k, required = true }
        end
        schematic[r.spell] = { reagentSlotSchematics = slots, outputItemID = r.item or (60000 + i),
            quantityMin = i % 5 == 0 and 2 or 1 }
    end
    -- The recipe chosen when the window opens (the first of the first category) takes the
    -- item that never loads.
    schematic[recipes[6].spell].reagentSlotSchematics[2].reagents[1].itemID = BROKEN
    for _, r in ipairs(recipes) do
        loaded[r.spell] = true
        if r.item then loaded[r.item] = true end
        if r.recipe then loaded[r.recipe] = true end
    end
    for _, id in ipairs(REAGENTS) do loaded[id] = true end
    for i = 1, LEARNED_N do loaded[schematic[recipes[i].spell].outputItemID] = true end
    return recipes
end

-- One answer per item per frame however often it is asked for, as the client keeps one load.
local function RequestLoad(id)
    Count("RequestLoadItemDataByID")
    if loaded[id] then return end
    for i = 1, loadCount do if loadID[i] == id then return end end
    loadCount = loadCount + 1
    local ok = not (broken and id == BROKEN)
    loadID[loadCount], loadOK[loadCount] = id, ok
    if ok then loaded[id] = true end
end

local bagItems = {}            -- slot key -> info, made once
local function BagInfo(bag, slot)
    Count("GetContainerItemInfo")
    if bag > 0 then return nil end
    local key = bag * 100 + slot
    local info = bagItems[key]
    if not info then
        info = { itemID = REAGENTS[slot], stackCount = slot }
        bagItems[key] = info
    end
    return info
end

local ah = Widget()
ah.SearchBar = { SetSearchText = Noop, StartSearch = Noop }
local professionsFrame = Widget()
professionsFrame.CraftingPage = { CreateButton = Widget(), SchematicForm = {} }
function professionsFrame.CraftingPage.SchematicForm.GetRecipeInfo() return professionsFrame.CraftingPage.picked end
function professionsFrame.CraftingPage.SelectRecipe(self, info) self.picked = info end
professionsFrame.CraftingPage.transaction = {
    GetEnchantAllocation = function(self) return self.enchantItem end,
    SetEnchantAllocation = function(self, item) self.enchantItem = item end,
}
function professionsFrame.CraftingPage.SchematicForm.GetTransaction() return professionsFrame.CraftingPage.transaction end
local childInfo = { professionID = PROF, professionName = "Tailoring", skillLevel = 150, maxSkillLevel = 225 }
local itemKeys = {}
local patternItems = {}

local settings = { enabled = true, recipeFinder = true, vendorMaterials = true, craftProfit = true,
    craftProfitList = true, ahSearch = true, bagReagents = true, bankReagents = true,
    buyMaterials = true, shoppingList = true, searchFavoritesAH = true, manualPatternScan = true }
local defaults = {}
local db = {}
local account = {}
local ns, logoPage, launcher
ns = { LoadOnFirstUse = function() end, L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower, MEDIA = dofile("Tools/regression/core_media.lua"),
    RegisterMinimapFeature = function(feature) launcher = feature end,
    GamepadStandDown = function() return false end,
    TownCapitals = { [1458] = true },
    Shared = { CharacterData = function(key, create)
        local all = account[key]
        if type(all) ~= "table" then
            if not create then return end
            all = {}
            account[key] = all
        end
        if type(all["Player-1-SELF"]) ~= "table" then
            if not create then return end
            all["Player-1-SELF"] = {}
        end
        return all["Player-1-SELF"]
    end, Style = dofile("Tools/regression/shared_style.lua"), Parts = { Logo = function(parent, page) logoPage = page; return Widget(parent) end,
        Coins = function(copper) return "<coins " .. copper .. ">" end }, Settings = {
        Group = function() return {} end, Look = function() return {} end,
        Page = function() return { Window = Noop, Card = Noop } end } },
    THEME = { accent = { r = 0, g = 0.57, b = 0.93 }, muted = { r = 0.6, g = 0.6, b = 0.6 },
        fg = { r = 0.94, g = 0.95, b = 0.95 }, bg = { r = 0.05, g = 0.06, b = 0.07 },
        panel = { r = 0.1, g = 0.1, b = 0.1 }, line = { r = 0.18, g = 0.19, b = 0.21 },
        accentSoft = { r = 0.3, g = 0.71, b = 0.96 } },
    UI = {
        ModuleSettings = function(_, defs)
            for k, v in pairs(defs) do defaults[k] = v end
            local S = {}
            function S.DB() return db end
            function S.Get(k)
                local v = settings[k]
                if v == nil then v = db[k] end
                if v == nil then return defaults[k] end
                return v
            end
            local listeners = {}
            function S.Set(k, v)
                settings[k] = v
                for i = 1, #listeners do listeners[i](k, v) end
            end
            function S.OnChange(fn) listeners[#listeners + 1] = fn end
            return S
        end,
        SlimScroll = function(parent) return Widget(parent) end,
        ScrollGrip = function(bar) return Widget(bar) end,
    },
    ThemeTint = function() return nil end,
    DialogSurface = function() end,
    Solid = function(parent) return Widget(parent) end,
    Border = function(parent) return Widget(parent) end,
    Font = function(parent) return Widget(parent) end,
    Button = function(parent, text, _, _, onClick)
        local b = Widget(parent)
        b.label = Widget(b)
        b.label.text = text
        b:SetScript("OnClick", onClick)
        return b
    end,
    NewEditBox = function(parent) return Widget(parent) end,
    Tooltip = Noop,
    SetButtonText = function(b, text) b.label.text = text end,
    AccentBorder = function(f) return f end,
    AccountSettings = function() return account end,
    Print = Noop,
    Apply = Noop,
    AllowOffscreen = Noop,
    Color = function(_, text) return text end,
    AuctionPrice = function(id) return 1000 + (id % 97) * 37 end,
    AuctionScanTime = function() return 5000 end,
    AuctionAge = function() return "1h" end,
    AuctionScanSummary = function() return "Last scan" end,
}
ns.RealmName = function() return "Realm" end
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end

env = {
    NaowhForever = ns,
    CreateFrame = CreateFrame,
    CreateColor = function() return EMPTY end,
    hooksecurefunc = hooksecurefunc,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    GetTime = function() return now end,
    time = function() return now end,
    GetServerTime = function() return now end,
    C_Timer = {
        After = function(d, fn)
            timerCount = timerCount + 1
            timerFn[timerCount], timerAt[timerCount] = fn, now + d
        end,
        NewTicker = function() return { Cancel = Noop } end,
    },
    UIParent = Widget(),
    ProfessionsFrame = professionsFrame,
    AuctionHouseFrame = ah,
    GameTooltip = setmetatable({}, widgetMeta),
    GameTooltip_Hide = Noop,
    GameTooltip_SuppressAutomaticCompareItem = function(tip) tip.suppressAutomaticCompareItem = true end,
    HideUIPanel = Noop,
    InCombatLockdown = function() return false end,
    IsShiftKeyDown = function() return false end,
    IsControlKeyDown = function() return false end,
    IsAltKeyDown = function() return false end,
    IsModifiedClick = function() return false end,
    IsInGroup = function() return false end,
    GetMoney = function() return 10000000 end,
    UnitGUID = function() return "Player-1-SELF" end,
    UnitName = function() return "Tester" end,
    UnitClass = function() return "Druid", "DRUID" end,
    UnitLevel = function() return 40 end,
    GetRealmName = function() return "Realm" end,
    UnitFactionGroup = function() return "Alliance" end,
    GetLocale = function() return "enUS" end,
    GetProfessions = function() return 1 end,
    GetProfessionInfo = function() return "Tailoring", 1, 150, 225, 0, 0, PROF, 0 end,
    SecondsToTime = function() return "1 min" end,
    GetMoneyString = function(copper) return copper .. "c" end,
    GetMerchantNumItems = function() return 0 end,
    bit = { band = function() return 0 end },
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4,
    SetItemRef = Noop,
    Enum = { BagIndex = { ReagentBag = 5 }, ItemClass = { Tradegoods = 7, Miscellaneous = 15 },
        ItemMiscellaneousSubclass = { Reagent = 1 }, AuctionHouseSortOrder = { Price = 0 }, AuctionStatus = { Active = 0 } },
    C_AddOns = { IsAddOnLoaded = function() return true end },
    C_SpellBook = { IsSpellKnown = function() return false end },
    C_Spell = {
        GetSpellName = function(id)
            local n = spellNames[id]
            if not n then n = "Spell " .. id; spellNames[id] = n end
            return n
        end,
        GetSpellTexture = function(id) return id end,
        GetSpellInfo = function() return nil end,
    },
    C_Map = { GetBestMapForUnit = function() return nil end, GetMapInfo = function() return nil end,
        GetAreaInfo = function() return "Area" end },
    C_QuestLog = { GetTitleForQuestID = function() return nil end },
    C_TooltipInfo = {},
    C_Item = {
        IsUsableItem = function(id) return usableItems[id] == true end,
        GetItemNameByID = function(id) if loaded[id] then return ItemNameOf(id) end end,
        RequestLoadItemDataByID = RequestLoad,
        GetItemCount = function(id, bank)
            if patternItems[id] then return 0 end
            return (id % 5) + (bank and 3 or 0)
        end,
        GetItemIconByID = function(id) return id end,
        GetItemInfo = function(id)
            if not loaded[id] then return nil end
            return ItemNameOf(id), nil, 1, 1, 0, "", "", 20, "", id, 1, 7, 0, 2, 0, 0, false
        end,
        GetItemInfoInstant = function(id) return id end,
        GetItemMaxStackSizeByID = function() return 20 end,
        GetItemFamily = function() return 0 end,
    },
    C_Container = {
        GetContainerNumSlots = function() return 16 end,
        GetContainerNumFreeSlots = function() return 2, 0 end,
        GetContainerItemInfo = BagInfo,
    },
    C_AuctionHouse = {
        MakeItemKey = function(id)
            local k = itemKeys[id]
            if not k then k = { itemID = id }; itemKeys[id] = k end
            return k
        end,
        SendSearchQuery = function() Count("SendSearchQuery") end,
        IsThrottledMessageSystemReady = function() return true end,
    },
    C_TradeSkillUI = {
        GetChildProfessionInfo = function() return childInfo end,
        GetBaseProfessionInfo = function() return childInfo end,
        GetAllRecipeIDs = function() Count("GetAllRecipeIDs"); return recipeIDs end,
        GetRecipeInfo = function(id) Count("GetRecipeInfo"); return recipeInfo[id] end,
        GetCategoryInfo = function(id) return categoryInfo[id] end,
        GetRecipeSchematic = function(id) Count("GetRecipeSchematic"); return schematic[id] or EMPTY end,
        GetRecipeOutputItemData = function() return nil end,
        IsTradeSkillLinked = function() return false end,
        IsTradeSkillGuild = function() return false end,
        CanTradeSkillListLink = function() return true end,
        IsNPCCrafting = function() return false end,
        GetRecipeDescription = function() Count("detail"); return "A recipe." end,
        GetRecipeRequirements = function() return requirements end,
        GetRecipeCooldown = function() return 0 end,
        IsRecipeTracked = function() return false end,
        SetRecipeTracked = Noop,
        GetRecipeLink = function() return "[link]" end,
        CraftRecipe = Noop,
    },
}
env._G = env
-- A global no stub covers reads as nil, as an absent API would in game.
setmetatable(env, { __index = _G })

-------------------------------------------------------------------------------
--  Load the module and open its window beside the auction house
-------------------------------------------------------------------------------
-- Every file Professions.xml lists, in its order, after the feature switches they read, then its data addon's.
local xml = assert(io.open(DIR .. "/Professions.xml", "rb")):read("*a"):gsub("<!%-%-.-%-%->", "")
local paths = { "Core/Features.lua", "Shared/Game/AuctionHouse.lua" }
for file in xml:gmatch("<Script%s+file=\"([^\"]+)\"") do paths[#paths + 1] = DIR .. "/" .. file:gsub("\\", "/") end
paths[#paths + 1] = "NaowhForever_ProfessionsData/RecipeData.lua"
paths[#paths + 1] = "NaowhForever_ProfessionsData/RecipeReagents.lua"
Load(paths, env)
local recipes = api.Build(ns.RecipeData)

-- Count the auction house panels' draws: the shopping list places itself on every draw.
local place = ns.ShoppingListPlace
ns.ShoppingListPlace = function() Count("shopping") return place() end
-- The window's draws: the recipe pane starts each by drawing the shopping list column. Its
-- re-reads of every recipe: each asks the recipe finder for the unlearned ones.
local column = ns.ShoppingListRender
ns.ShoppingListRender = function(info, last)
    if not info then Count("render") end
    return column(info, last)
end
local unlearned = ns.RecipeFinder.Unlearned
ns.RecipeFinder.Unlearned = function(learned)
    Count("reread")
    return unlearned(learned)
end

-- Ten favourite patterns to look up at the auction house, one of them an item that never
-- loads, exercise two pages; the shopping list has that item on it too.
local FAVORITE_PATTERNS = 10
local favorites, favCount = {}, 0
for i = LEARNED_N + 1, #recipes do
    local r = recipes[i]
    if r.recipe and favCount < FAVORITE_PATTERNS then
        favorites[r.spell] = true
        favCount = favCount + 1
        if favCount == 2 then loaded[r.recipe] = nil; r.recipe = BROKEN end
        patternItems[r.recipe] = true
    end
end
db.craftFavorites = favorites
account.profShopping = { ["Player-1-SELF"] = {
    [recipes[1].spell] = { name = "Recipe 1", icon = 1, count = 2,
        need = { [BROKEN] = 1, [REAGENTS[3]] = 2, [REAGENTS[4]] = 3, [REAGENTS[9]] = 1 } },
} }
local listedPatterns = ns.Professions.Patterns.List()
usableItems[listedPatterns[1].item] = true

-- With Recipe Availability Marks on, a Shopping List change before the recipe window is ever
-- built, as from /nf shopping after a reload, has no list to draw.
settings.recipeAvailability = true
local listRenders = 0
local listRender = ns.Professions.List.Render
ns.Professions.List.Render = function() listRenders = listRenders + 1 return listRender() end
check("a shopping change before the window is built does not error",
    pcall(ns.Professions.Shopping.Step, recipes[1].spell, 0))
check("and draws no recipe list", listRenders == 0)
settings.recipeAvailability = false

Fire("PLAYER_LOGIN")
Fire("AUCTION_HOUSE_SHOW")
Advance(0.5)
local win = env.NaowhForeverProfessions
assert(win and win:IsShown(), "the window opens")
check("the window lists recipes", calls.render > 0)
check("manual favourite scanning sends nothing before Scan", calls.SendSearchQuery == 0)
local patternWindow = ns.FavoritePatternsFrames()
check("manual favourite scanning builds its Scan button", patternWindow and patternWindow.scan)
check("manual favourite scanning pages every pattern", patternWindow.pageCount == 2)
local ready = ns.Professions.Style.READY_RGB
local normal = ns.THEME.fg
for _, row in ipairs(patternWindow.rows) do
    local expected = usableItems[row.item] and ready or normal
    check("favorite pattern names show whether they are learnable now",
        row.name.textR == expected.r and row.name.textG == expected.g and row.name.textB == expected.b)
end
ah:SetScale(0.001)
Advance(0.5)
check("shrunk away by another addon's own auction window, the auction house counts as closed",
    not ns.Professions.AH.Open() and not patternWindow:IsShown())
ah:SetScale(1)
Advance(0.5)
check("and the favourite patterns come back with Blizzard's window", ns.Professions.AH.Open()
    and patternWindow:IsShown())
patternWindow.hooks.OnMouseWheel[1](patternWindow, -1)
check("the mouse wheel reaches the next pattern page", patternWindow.pager.label.text == "2 / 2")
patternWindow.hooks.OnMouseWheel[1](patternWindow, 1)
patternWindow.scan.scripts.OnClick(patternWindow.scan)
check("Scan starts with one auction search", calls.SendSearchQuery == 1)
patternWindow.scan.scripts.OnClick(patternWindow.scan)
Advance(3.5)
check("Pause stops before the next auction search", calls.SendSearchQuery == 1)
patternWindow.scan.scripts.OnClick(patternWindow.scan)
check("Resume continues the queued auction searches", calls.SendSearchQuery == 2)
patternWindow.scan.scripts.OnClick(patternWindow.scan)

-- Searches that time out are tried again: the scan stops at Resume, not done with them unsearched.
patternWindow.scan.scripts.OnClick(patternWindow.scan)
Advance(60)
check("a scan whose searches timed out waits to resume", patternWindow.scan.label.text == "Resume Scan")
local sent = calls.SendSearchQuery
patternWindow.scan.scripts.OnClick(patternWindow.scan)
check("Resume searches the timed-out patterns again", calls.SendSearchQuery == sent + 1)

-- A new scan's search is not cut short by the timeout of one from before a reset.
ns.Professions.Settings.Set("manualPatternScan", true)
Advance(0.5)
patternWindow.scan.scripts.OnClick(patternWindow.scan)
Advance(1)
ns.Professions.Settings.Set("manualPatternScan", true)
Advance(0.5)
patternWindow.scan.scripts.OnClick(patternWindow.scan)
sent = calls.SendSearchQuery
Advance(2)
check("an earlier search's timeout leaves the new search running", calls.SendSearchQuery == sent)
patternWindow.scan.scripts.OnClick(patternWindow.scan)

settings.recipeAvailability = true
local bagReads = calls.GetContainerItemInfo
check("availability marks render", pcall(ns.Professions.List.Render))
check("availability marks scan bags once", calls.GetContainerItemInfo - bagReads <= 80)
local shopping = account.profShopping["Player-1-SELF"]
local savedCraft = shopping[recipes[1].spell]
shopping[recipes[1].spell] = false
check("a legacy false shopping entry is ignored", pcall(ns.Professions.List.Render))
shopping[recipes[1].spell] = savedCraft
settings.recipeAvailability = false

-- The Filter menu's Unlearned sources keep the unlearned recipes from the ticked sources only.
local Entries, Filters = ns.Professions.Entries, ns.Professions.Filters
local function Listed()
    local learnedRows, sources = 0, {}
    for _, e in ipairs(Entries.list) do
        if e.recipe then learnedRows = learnedRows + 1 end
        if e.unlearned then sources[e.unlearned.source] = (sources[e.unlearned.source] or 0) + 1 end
    end
    return learnedRows, sources
end
Entries.Build()
local learnedBefore, sourcesBefore = Listed()
local others = 0
for source, n in pairs(sourcesBefore) do if source ~= "vendor" then others = others + n end end
check("unfiltered, the unlearned recipes come from more than vendors", (sourcesBefore.vendor or 0) > 0 and others > 0)
Filters.Set("filterFromVendor", true)
Entries.Build()
local learnedAfter, sourcesAfter = Listed()
local onlyVendors = true
for source in pairs(sourcesAfter) do if source ~= "vendor" then onlyVendors = false end end
check("Vendor keeps only vendor recipes among the unlearned", onlyVendors and (sourcesAfter.vendor or 0) > 0)
check("and leaves your own recipes as they were", learnedAfter == learnedBefore)
check("and counts in the Filter button", Filters.Active() == 1)
Filters.Set("filterFromTrainer", true)
Entries.Build()
local _, both = Listed()
check("two sources show either", (both.vendor or 0) > 0 and ((both.trainer or 0) + (both.teacher or 0)) > 0
    and not both.drop)
settings.recipeFinder = false
check("without unlearned recipes the sources neither count nor filter", Filters.Active() == 0)
settings.recipeFinder = true
Filters.Set("filterFromVendor", false)
Filters.Set("filterFromTrainer", false)
Entries.Build()

-- A pass of every hot path, also the warm-up before measuring.
local list = win.list
local function Scroll()
    list.scripts.OnMouseWheel(list, -1)
    list.scripts.OnMouseWheel(list, 1)
end
local function Redraw() ns.ProfWindowRefresh(); Step() end
local function BagUpdate() Fire("BAG_UPDATE_DELAYED"); Advance(0.12) end
local function UnrelatedLoad() Fire("ITEM_DATA_LOAD_RESULT", UNRELATED, true); Step() end
for _ = 1, 5 do Redraw(); Scroll(); BagUpdate(); UnrelatedLoad() end
Advance(1)

-------------------------------------------------------------------------------
--  1. Item loads that are not the window's own redraw nothing
-------------------------------------------------------------------------------
local function Snapshot() return calls.render, calls.shopping, calls.RequestLoadItemDataByID end

local r0, s0 = Snapshot()
for _ = 1, 100 do UnrelatedLoad() end
local r1, s1 = Snapshot()
print(("  100 unrelated item loads at the AH: %d window redraws, %d shopping list redraws"):format(
    r1 - r0, s1 - s0))
check("an item loaded for the auction house's own lists does not redraw the window", r1 - r0 == 0)
check("nor the shopping list", s1 - s0 == 0)

-------------------------------------------------------------------------------
--  2. An item that never loads does not keep the window redrawing
-------------------------------------------------------------------------------
local function Break(on)
    broken = on
    loaded[BROKEN] = nil
    Redraw()
    Advance(0.3)
end
Break(true)
local r2, s2, q2 = Snapshot()
Advance(2)
local r3, s3, q3 = Snapshot()
print(("  2 s idle with an item that never loads: %d window redraws, %d shopping list redraws, "
    .. "%d load requests"):format(r3 - r2, s3 - s2, q3 - q2))
check("an item that fails to load does not redraw the window over and over", r3 - r2 <= 1)
check("nor the shopping list", s3 - s2 <= 1)

Break(false)

-------------------------------------------------------------------------------
--  2b. A name the window or the list is waiting for still shows once it loads
-------------------------------------------------------------------------------
local REAGENT = REAGENTS[14]    -- the chosen recipe's first reagent
loaded[REAGENT] = nil
Redraw()
local r5 = calls.render
Advance(0.3)
check("a reagent's name loading redraws the window once", calls.render == r5 + 1)

local LISTED = REAGENTS[3]      -- on the shopping list
loaded[LISTED] = nil
ns.Professions.Shopping.Materials()
local s5 = calls.shopping
Advance(0.3)
check("a listed material's name loading redraws the shopping list once", calls.shopping == s5 + 1)

-------------------------------------------------------------------------------
--  3. What each path costs
-------------------------------------------------------------------------------
local RUNS = 200
local SLACK = dofile("Tools/regression/timing_slack.lua")
local function Cost(fn)
    for _ = 1, 3 do fn() end
    collectgarbage("collect")
    collectgarbage("stop")
    local before, start = collectgarbage("count"), os.clock()
    for _ = 1, RUNS do fn() end
    local ms = (os.clock() - start) * 1000 / RUNS
    local kb = (collectgarbage("count") - before) / RUNS
    collectgarbage("restart")
    return ms, kb
end

local function Report(label, fn, maxMs, maxKb)
    local info0, schem0, bag0 = calls.GetRecipeInfo, calls.GetRecipeSchematic, calls.GetContainerItemInfo
    local ms, kb = Cost(fn)
    local runs = RUNS + 3
    print(("  %s: %.3f ms, %.2f KB a call; %.0f GetRecipeInfo, %.0f GetRecipeSchematic, %.0f "
        .. "GetContainerItemInfo a call"):format(label, ms, kb, (calls.GetRecipeInfo - info0) / runs,
        (calls.GetRecipeSchematic - schem0) / runs, (calls.GetContainerItemInfo - bag0) / runs))
    check(label .. " takes under " .. maxMs .. " ms", ms < maxMs * SLACK)
    check(label .. " makes under " .. maxKb .. " KB of garbage", kb < maxKb)
end

Report("full redraw", Redraw, 4, 0.05)
Report("bag update", BagUpdate, 4, 0.05)
Report("scroll a step down and up", Scroll, 1, 0.05)
Report("unrelated item load at the AH", UnrelatedLoad, 0.1, 0.01)
-- The auction house opening: the window redraws, the shopping list and Favorite Patterns show.
Report("auction house shown", function()
    Fire("AUCTION_HOUSE_SHOW")
    now = now + 0.31
    RunTimers()
end, 5, 0.5)
-- As the recipe pane draws it: the column first, then the chosen recipe's Add to List row.
Report("shopping list column with the recipe pane", function()
    ns.ShoppingListRender(nil)
    ns.ShoppingListRender(ns.ProfWindowAPI.SelectedInfo(), win.detail.reagents[1])
end, 0.5, 0.05)

Report("recipe list re-read", function() Fire("NEW_RECIPE_LEARNED"); Step() end, 4, 0.05)

-- Favorites at the Top: the seeded favourites are unlearned patterns, so a few learned recipes are starred too.
do
    local LEARNED_FAVORITES = { 2, 9, 30 }
    local store = ns.Professions.Favorites.Store()
    for _, i in ipairs(LEARNED_FAVORITES) do store[recipes[i].spell] = true end
    settings.favoritesOnTop = true
    Redraw()
    local top = ns.Professions.Entries.list[1]
    check("favorites on top heads the list with the Favorites group",
        top.cat and top.cat.name == "Favorites" and top.cat.count == #LEARNED_FAVORITES)
    Report("full redraw with favorites on top", Redraw, 4, 0.05)
    settings.favoritesOnTop = nil
    for _, i in ipairs(LEARNED_FAVORITES) do store[recipes[i].spell] = nil end
    Redraw()
end

-- Skill-up Chances: a chance on each recipe row, and the Best for Skill-ups sort.
local function RecipeRows()
    local out = {}
    for _, row in ipairs(list.children) do
        if row.entry and row.entry.recipe and row:IsShown() then out[#out + 1] = row end
    end
    return out
end
settings.skillUpChances = true
Redraw()
local sure, none = 0, 0
for _, row in ipairs(RecipeRows()) do
    local difficulty = row.entry.recipe.relativeDifficulty
    if difficulty == 0 then
        sure = sure + 1
        check("an orange recipe is sure to skill up", row.chance.text == "100%")
    elseif difficulty == 3 then
        none = none + 1
        check("a grey recipe gives no skill-up", row.chance.text == "0%")
    end
end
check("the list shows orange and grey recipes with their chances", sure > 0 and none > 0)
ns.Professions.Filters.Set("sortSkillUps", true)
Redraw()
local SkillUps = ns.Professions.SkillUps
local skill = SkillUps.Skill()
local listed = ns.Professions.Entries.list
check("the sort heads its list Best for Skill-ups", listed[1].cat and listed[1].cat.name == "Best for Skill-ups")
local lastCost, ordered, anyGrey, priced = -math.huge, true, false, 0
for i = 2, #listed do
    local info = listed[i].recipe
    if not info then break end
    if info.relativeDifficulty == 3 then anyGrey = true end
    local cost = SkillUps.CostPerPoint(info.recipeID, (SkillUps.ForRecipe(info, skill)))
    if cost then
        priced = priced + 1
        if cost < lastCost then ordered = false end
        lastCost = cost
    else
        lastCost = math.huge
    end
end
check("the sort leaves out recipes with no skill-up", not anyGrey)
check("the sort lists the cheapest skill-ups first, the unpriced after", ordered and priced > 0)
Report("full redraw with skill-up chances, sorted", Redraw, 4, 0.05)
ns.Professions.Filters.Set("sortSkillUps", false)
Report("full redraw with skill-up chances", Redraw, 4, 0.05)
settings.skillUpChances = nil
Redraw()
check("off, the rows show no chance", RecipeRows()[1].chance.shown == false)

-- A recipe that makes several items shows the whole craft's profit in its row.
do
    local Prices, Recipes = ns.Professions.Prices, ns.Professions.Recipes
    Redraw()
    local shown = {}
    for _, row in ipairs(RecipeRows()) do
        local id = row.entry.recipe.recipeID
        local output, yield = Recipes.OutputItem(id)
        if yield > 1 then shown[id] = Prices.RecipeProfit(id, output) end
    end
    Prices.ClearCache()
    local checked, same = 0, true
    for id, profit in pairs(shown) do
        checked = checked + 1
        if profit ~= Prices.RecipeProfit(id, Recipes.OutputItem(id)) then same = false end
    end
    check("a row's profit counts every item a craft makes", checked > 0 and same)
end

-- Highest Profit: one list of every learned recipe, the best profit first, the unknown after.
do
    local Prices, Recipes, ProfEntries = ns.Professions.Prices, ns.Professions.Recipes, ns.Professions.Entries
    local learnedTotal = 0
    for _, cat in ipairs(ProfEntries.Learned()) do learnedTotal = learnedTotal + #cat.recipes end
    local price = ns.AuctionPrice
    ns.AuctionPrice = function(id) if id % 4 ~= 0 then return price(id) end end
    ns.Professions.Filters.Set("sortProfit", true)
    Redraw()
    local rows = ProfEntries.list
    check("the profit sort heads its list Highest Profit", rows[1].cat and rows[1].cat.name == "Highest Profit")
    local last, lastName, byProfit, byName, known, unknown, pastKnown = math.huge, nil, true, true, 0, 0, false
    for i = 2, #rows do
        local info = rows[i].recipe
        if not info then break end
        local profit = Prices.RecipeProfit(info.recipeID, Recipes.OutputItem(info.recipeID))
        if profit then
            known = known + 1
            if pastKnown or profit > last then byProfit = false end
            if profit == last and info.name < lastName then byName = false end
            last = profit
        else
            if pastKnown and info.name < lastName then byName = false end
            unknown = unknown + 1
            pastKnown = true
        end
        lastName = info.name
    end
    check("the profit sort lists the highest profit first, the unknown after", byProfit and known > 1)
    check("and lists equal and unknown profits by name", byName and unknown > 1)
    check("and lists every learned recipe in it, with no category rows", known + unknown == learnedTotal)
    ns.AuctionPrice = price
    Report("full redraw sorted by profit", Redraw, 4, 0.05)
    settings.craftProfit = false
    Redraw()
    check("with Crafting Profit off the list goes back to its categories", rows[1].cat.name == "Learned")
    settings.craftProfit = true
    settings.craftProfitList = false
    Redraw()
    check("with Profit in Recipe List off the list goes back to its categories", rows[1].cat.name == "Learned")
    settings.craftProfitList = true
    ns.Professions.Filters.Set("sortProfit", false)
    Redraw()
    check("By Category lists it by category again", rows[1].cat.name == "Learned")
end

-- Highest ROI: one list, the best return first (a craft from your bags alone above every priced one), the unknown after.
do
    local Prices, Recipes, ProfEntries = ns.Professions.Prices, ns.Professions.Recipes, ns.Professions.Entries
    local learnedTotal = 0
    for _, cat in ipairs(ProfEntries.Learned()) do learnedTotal = learnedTotal + #cat.recipes end
    local price = ns.AuctionPrice
    ns.AuctionPrice = function(id) if id % 4 ~= 0 then return price(id) end end
    local wasROI = settings.craftROI
    settings.craftROI = true
    ns.Professions.Filters.Set("sortROI", true)
    Redraw()
    local rows = ProfEntries.list
    check("the ROI sort heads its list Highest ROI", rows[1].cat and rows[1].cat.name == "Highest ROI")
    local last, byROI, known, unknown, pastKnown = math.huge, true, 0, 0, false
    for i = 2, #rows do
        local info = rows[i].recipe
        if not info then break end
        local output, yield = Recipes.OutputItem(info.recipeID)
        local roi = Prices.RecipeROI(info.recipeID, output, yield)
        if not roi and (Prices.RecipeProfit(info.recipeID, output, yield) or 0) > 0 then roi = math.huge end
        if roi then
            known = known + 1
            if pastKnown or roi > last then byROI = false end
            last = roi
        else
            unknown = unknown + 1
            pastKnown = true
        end
    end
    check("the ROI sort lists the best return first, the unknown after", byROI and known > 1)
    check("and lists every learned recipe in it", known + unknown == learnedTotal)
    local free
    for i = #rows, 2, -1 do
        local info = rows[i].recipe
        if info and Prices.RecipeROI(info.recipeID, Recipes.OutputItem(info.recipeID)) then free = info break end
    end
    local owned = Recipes.Owned()
    for _, r in ipairs(Recipes.Reagents(free.recipeID)) do owned[r.itemID] = true end
    Prices.ClearCache()
    Redraw()
    local leads, seen = true, false
    for i = 2, #rows do
        local info = rows[i].recipe
        if not info then break end
        if info == free then seen = true break end
        local output, yield = Recipes.OutputItem(info.recipeID)
        if Prices.RecipeROI(info.recipeID, output, yield) or not Prices.RecipeProfit(info.recipeID, output, yield) then
            leads = false
        end
    end
    check("a craft from reagents you own alone is above every priced return", seen and leads)
    for _, r in ipairs(Recipes.Reagents(free.recipeID)) do owned[r.itemID] = nil end
    Prices.ClearCache()
    settings.craftROI = false
    Redraw()
    check("with Show ROI off the list goes back to its categories", rows[1].cat.name == "Learned")
    settings.craftROI = wasROI
    ns.AuctionPrice = price
    ns.Professions.Filters.Set("sortROI", false)
    Redraw()
end

-- A specialty trainer's recipe is listed greyed under Needs a specialization until the player has it.
do
    local SPEC, SPEC_SPELL = 20219, 999001
    local data = ns.RecipeData[ns.RecipeFinder.Current()]
    local r = { spell = SPEC_SPELL, skill = 1, source = "trainer", spec = SPEC, t = { { 7406, "Oglethorpe", "AH", 1434, 28.2, 76.2 } } }
    table.insert(data.recipes, r)
    local function Offered()
        for _, u in ipairs(unlearned({})) do if u == r then return true end end
        return false
    end
    local known = env.C_SpellBook.IsSpellKnown
    check("without the specialization its recipe is listed as needing it",
        Offered() and ns.RecipeFinder.Status(r) == "spec" and ns.RecipeFinder.Color(r) == ns.Professions.Style.SPEC_RGB)
    env.C_SpellBook.IsSpellKnown = function(id) return id == 20222 end
    check("with the rival Goblin Engineer it is not listed at all", not Offered())
    env.C_SpellBook.IsSpellKnown = function(id) return id == SPEC end
    check("with it, the recipe goes by skill", Offered() and ns.RecipeFinder.Status(r) == "ready")
    check("and its own trainer is where to learn it", ns.RecipeFinder.Rows(r.t, data)[1][2] == "Oglethorpe")
    env.C_SpellBook.IsSpellKnown = known
    table.remove(data.recipes)
end

-- An unlearned recipe's row names where it is learned in its own column; your recipes' rows have none.
do
    for i, e in ipairs(ns.Professions.Entries.list) do
        if e.unlearned then
            ns.Professions.State.offset = i - 2
            break
        end
    end
    ns.Professions.List.Render()
    local tagged, unknown, wrong = 0, 0, 0
    for _, row in ipairs(list.children) do
        local e = row:IsShown() and row.entry
        if e and e.unlearned then
            local ok = row.source.shown and row.source.text == ns.RecipeFinder.Tag(e.unlearned)
            if not ok then wrong = wrong + 1 end
            if e.unlearned.source == "unknown" then unknown = unknown + 1 else tagged = tagged + 1 end
        elseif e and e.recipe and row.source.shown then
            wrong = wrong + 1
        end
    end
    check("unlearned rows say Trainer, Vendor, Drop, Quest or Unknown, and only they do", tagged > 0 and wrong == 0)
end

-- Skill-up Plan: its title bar button opens the plan in the middle column.
local function PlanButton()
    for _, child in ipairs(win.children) do
        if child.label and child.label.text == "Skill-up Plan" then return child end
    end
end
check("off, the plan has no button", PlanButton() == nil)
local state = ns.Professions.State
local savedID, savedUnlearned = state.selectedID, state.selectedUnlearned
settings.skillUpPlan = true
Redraw()
local planButton = PlanButton()
check("on, the plan's button is on the title bar", planButton and planButton:IsShown())
planButton.scripts.OnClick(planButton)
local plan = ns.Professions.SkillUpPlan.Get()
check("the plan runs from the skill toward the cap", plan.from == 150 and plan.to == 225 and plan.reach > plan.from)
check("the plan shows in place of the recipe pane", win.plan and win.plan:IsShown() and not win.detail:IsShown())
local planRows = 0
for _, row in ipairs(win.plan.rows) do
    if row:IsShown() and row.step then planRows = planRows + 1 end
end
check("each step is a row", planRows == math.min(#plan.steps, 18))
local action = win.plan.action
local training = ns.Professions.SkillUpPlan.NeedsTraining(plan)
check("the plan's button waits for any training", action.enabled == (not training))
Report("plan from skill to cap", function()
    ns.Professions.SkillUpPlan.Invalidate()
    ns.Professions.SkillUpPlan.Get()
end, 15, 60)
Report("full redraw with the plan open", Redraw, 4, 0.05)
-- Plan Recipes You Can Train Later: a step trained at a higher skill says at which, and the button
-- takes only the steps before the first of them.
settings.skillUpPlanLater = true
Redraw()
local later = ns.Professions.SkillUpPlan.Get()
check("with recipes trained later, the plan goes at least as far", later.reach >= plan.reach)
local laterAt
for i = math.min(#later.steps, 18), 1, -1 do
    if later.steps[i].trainAt then laterAt = i end
end
check("a step trained later says at which skill", laterAt
    and win.plan.rows[laterAt].name.text:find("^Train at " .. later.steps[laterAt].trainAt .. ": ") ~= nil)
check("the plan's button waits for the training it can do now",
    action.enabled == (not ns.Professions.SkillUpPlan.NeedsTraining(later)))
Report("plan from skill to cap, with recipes trained later", function()
    ns.Professions.SkillUpPlan.Invalidate()
    ns.Professions.SkillUpPlan.Get()
end, 15, 60)
local learnedInfo = ns.Professions.Entries.Learned()[1].recipes[1]
local aheadSteps = { { info = learnedInfo, count = 1, from = later.from, to = later.steps[laterAt].from, band = 0 } }
for i = laterAt, #later.steps do aheadSteps[#aheadSteps + 1] = later.steps[i] end
local ahead = setmetatable({ steps = aheadSteps }, { __index = later })
local Shopping = ns.Professions.Shopping
local planGet, shoppingAdd, shoppingRedraw, openList = ns.Professions.SkillUpPlan.Get, Shopping.Add, Shopping.Redraw,
    ns.OpenShoppingList
local shopped = {}
ns.Professions.SkillUpPlan.Get = function() return ahead end
Shopping.Add = function(info) shopped[#shopped + 1] = info end
Shopping.Redraw, ns.OpenShoppingList = Noop, Noop
Redraw()
check("with a known recipe first, the button says how far it goes", action.enabled and action._tipBody
    == ("Puts the materials of the steps up to skill %d on your shopping list."):format(aheadSteps[2].from))
action.scripts.OnClick(action)
check("and lists only the steps before the first one trained later", #shopped == 1 and shopped[1] == learnedInfo)
ns.Professions.SkillUpPlan.Get, Shopping.Add, Shopping.Redraw, ns.OpenShoppingList = planGet, shoppingAdd,
    shoppingRedraw, openList
settings.skillUpPlanLater = nil
Redraw()
local firstRow = win.plan.rows[1]
firstRow.scripts.OnClick(firstRow)
check("a step's row opens its recipe", not win.plan:IsShown()
    and (win.detail:IsShown() or win.learn:IsShown()))
settings.skillUpPlan = nil
Redraw()
check("off, the plan's button hides", not planButton:IsShown())
state.selectedID, state.selectedUnlearned = savedID, savedUnlearned
Redraw()

-- Trainers: its title bar button shows the profession's ranks and the trainers of your faction, grouped
-- by the highest rank each teaches, in the middle column.
do
    local function TrainersButton()
        for _, child in ipairs(win.children) do
            if child.label and child.label.text == "Trainers" then return child end
        end
    end
    local trainersButton = TrainersButton()
    check("the Trainers button is on the title bar", trainersButton and trainersButton:IsShown())
    trainersButton.scripts.OnClick(trainersButton)
    local tailoring = ns.RecipeData[PROF]
    local trainersPane = win.trainers
    check("the trainers show in place of the recipe pane", trainersPane and trainersPane:IsShown()
        and not win.detail:IsShown() and not win.learn:IsShown())
    local trainerRows = {}
    for _, row in ipairs(trainersPane.rows) do
        if row:IsShown() then trainerRows[#trainerRows + 1] = row end
    end
    local firstGroup = 3 + #tailoring.ranks
    check("the ranks come first, Apprentice before the data's own", trainerRows[1].name.text == "Ranks"
        and trainerRows[2].detail.text == "Up to 75\nAny trainer below"
        and trainerRows[3].name.text == "Journeyman Tailoring"
        and trainerRows[3].detail.text:find("^Up to 150, skill 50, level 10\nTrain it for ") ~= nil
        and trainerRows[firstGroup - 1].detail.text:find("^Up to 300, skill 200, level 35\n") ~= nil)
    check("the trainers who teach Artisan come first", trainerRows[firstGroup].name.text == "Artisan Tailoring (up to 300)"
        and trainerRows[firstGroup + 1].npc[2] == "Timothy Worthington"
        and trainerRows[firstGroup + 2].npc == nil)
    local trainersListed, horde, twice, seen, apprenticeOnly = 0, 0, false, {}, false
    for i = firstGroup, #trainerRows do
        local npc = trainerRows[i].npc
        if npc then
            trainersListed = trainersListed + 1
            if npc[3] == "H" then horde = horde + 1 end
            twice = twice or seen[npc] ~= nil
            seen[npc] = true
        elseif trainerRows[i].name.text == "Apprentice only (up to 75)" then
            apprenticeOnly = true
        end
    end
    local alliance = 0
    for _, npc in ipairs(tailoring.trainers) do
        if npc[3] ~= "H" then alliance = alliance + 1 end
    end
    check("each Alliance trainer is listed once, and no Horde one", trainersListed == alliance and horde == 0 and not twice)
    check("trainers in no rank's list teach Apprentice only", apprenticeOnly)
    local trainerPlaced
    ns.PlaceWaypoint = function(name, map, x, y) trainerPlaced = { name, map, x, y } end
    local trainerRow = trainerRows[firstGroup + 1]
    trainerRow.scripts.OnClick(trainerRow)
    check("a click on a trainer sets a waypoint there", trainerPlaced and trainerPlaced[1] == "Timothy Worthington"
        and trainerPlaced[2] == trainerRow.npc[4])
    ns.PlaceWaypoint = nil
    Report("full redraw with the trainers open", Redraw, 4, 0.05)
    trainersButton.scripts.OnClick(trainersButton)
    check("the button again goes back to the recipe", not trainersPane:IsShown()
        and (win.detail:IsShown() or win.learn:IsShown()))
end

-- Learned Recipe Vendors: a learned recipe a vendor sells shows who sells it under its description,
-- and a click on a seller sets a waypoint there.
local function SoldToAlliance(r)
    for _, npc in ipairs(r.vendors or EMPTY) do
        if npc[3] ~= "H" then return true end
    end
    return false
end
local vendorRecipe, otherRecipe
for i = 1, LEARNED_N do
    local r = recipes[i]
    if not vendorRecipe and r.source == "vendor" and SoldToAlliance(r) then vendorRecipe = r end
    if not otherRecipe and r.source ~= "vendor" then otherRecipe = r end
end
assert(vendorRecipe and otherRecipe, "the learned recipes include one a vendor sells and one no vendor sells")
local detail = win.detail
state.selectedID, state.selectedUnlearned = vendorRecipe.spell, nil
Redraw()
check("off, a learned recipe's pane makes no seller lines", detail:IsShown() and detail.sold == nil)
settings.learnedRecipeVendors = true
Redraw()
local soldBy = detail.sold
local soldHead = ns.Professions.Text.Hex(ns.THEME.accent) .. ItemNameOf(vendorRecipe.recipe) .. "|r\nSold"
check("on, a learned recipe a vendor sells shows who sells it", soldBy and soldBy:IsShown()
    and soldBy.paras[1].text:sub(1, #soldHead) == soldHead)
local seller = soldBy.lines[1]
check("its nearest seller is a line", seller:IsShown() and seller.npc ~= nil)
local placed
ns.PlaceWaypoint = function(name, map, x, y) placed = { name, map, x, y } end
seller.scripts.OnClick(seller)
check("a click on the seller sets a waypoint there", placed and placed[1] == seller.npc[2]
    and placed[2] == seller.npc[4] and placed[3] == seller.npc[5] and placed[4] == seller.npc[6])
ns.PlaceWaypoint = nil
Report("full redraw with learned recipe vendors", Redraw, 4, 0.05)
account.profRecipeCosts[vendorRecipe.recipe] = { price = 1234 }
Redraw()
check("a price seen at a merchant shows on the next draw",
    soldBy.paras[1].text:find("\nSold for 1234c", 1, true) ~= nil)
account.profRecipeCosts[vendorRecipe.recipe] = nil
state.selectedID = otherRecipe.spell
Redraw()
check("a learned recipe no vendor sells shows no sellers", detail:IsShown() and not soldBy:IsShown())
professionsFrame.CraftingPage.CreateButton.hooks.PreClick[1]()
check("Blizzard's Create button crafts the recipe picked here",
    (professionsFrame.CraftingPage.picked or {}).recipeID == otherRecipe.spell)
do
    local transaction, slot = professionsFrame.CraftingPage.transaction, ns.Professions.EnchantSlot
    check("with no item chosen here, Blizzard's Create keeps no enchant target", transaction.enchantItem == nil)
    local location, itemGUID, item = slot.Location, env.C_Item.GetItemGUID, env.Item
    slot.Location = function() return { guid = "bracer" } end
    env.C_Item.GetItemGUID = function(loc) return loc.guid end
    env.Item = { CreateFromItemGUID = function(_, guid) return { GetItemGUID = function() return guid end } end }
    professionsFrame.CraftingPage.CreateButton.hooks.PreClick[1]()
    check("Blizzard's Create enchants the item chosen here",
        transaction.enchantItem and transaction.enchantItem:GetItemGUID() == "bracer")
    slot.Location = location
    professionsFrame.CraftingPage.CreateButton.hooks.PreClick[1]()
    check("clearing the item here clears Blizzard's target", transaction.enchantItem == nil)
    env.C_Item.GetItemGUID, env.Item = itemGUID, item
end
state.selectedID = vendorRecipe.spell
settings.recipeFinder = false
Redraw()
check("without Unlearned Recipes it shows no sellers", not soldBy:IsShown())
settings.recipeFinder = true
settings.learnedRecipeVendors = nil
Redraw()
check("off again, the sellers hide", not soldBy:IsShown())
state.selectedID, state.selectedUnlearned = savedID, savedUnlearned
Redraw()

-- The recipe pane scrolls everything above the profit lines and the craft buttons, so a long recipe
-- (an Enchanting item slot, sellers, many reagents) never runs into them.
do
    local body, scroll = detail.body, detail.scroll
    local function In(part) return part.parent == body end
    check("the recipe's text, item slot, reagents, Track Recipe, Buy and Add to List rows scroll",
        In(detail.desc) and In(detail.enchantTitle) and In(detail.reagentsLabel) and In(detail.reagents[1])
        and In(detail.track) and In(detail.buyRow) and In(detail.addRow) and In(soldBy) and In(detail.bringHead))
    check("the craft buttons and the profit lines stay put under it", win.create.parent == detail
        and win.createAll.parent == detail and win.qty.parent == detail and detail.profit.parent == detail
        and detail.orderRow.parent == detail and detail.orderValue.parent == detail)
    local bottom, scrolled
    scroll.SetPoint = function(_, point, _, y) if point == "BOTTOMRIGHT" then bottom = y end end
    scroll.SetVerticalScroll = function(_, y) scrolled = y end
    state.selectedID = otherRecipe.spell
    Redraw()
    local profit = detail.profit
    check("the scrolling part ends above the profit lines, or above the buttons without them",
        bottom == 44 + (profit:IsShown() and profit:GetHeight() or 0))
    check("a recipe picked starts at the top", scrolled == 0)
    local edge = ns.Professions.Style.PANE_EDGE
    check("the scrolling part is as tall as its reagents", body.h == 700 - 100 + edge)
    detail.addRow.bottom = -150
    scrolled = nil
    Redraw()
    check("and grows with the lowest row shown, Add to List under the reagents",
        body.h == 700 + 150 + edge and scrolled == nil)
    local unused = detail.reagents[#detail.reagents]
    detail.addRow.bottom, detail.reagents[1].bottom, unused.bottom = nil, -40, -500
    Redraw()
    check("a reagent row counts, a hidden one does not", not unused:IsShown() and body.h == 700 + 40 + edge)
    detail.reagentsLabel.GetBottom = function() return nil end
    local fitted = body.h
    check("a pane whose layout has not resolved redraws without an error and keeps its height",
        pcall(Redraw) and body.h == fitted)
    local anchored
    detail.reagentsLabel.GetBottom = function() return anchored and -60 or nil end
    detail.iconBtn.SetPoint = function() anchored = true end
    Redraw()
    check("a pane whose icon stopped resolving anchors it again and fits", anchored and body.h == 700 + 60 + edge)
    detail.reagentsLabel.GetBottom, detail.iconBtn.SetPoint = nil, nil
    detail.reagents[1].bottom, unused.bottom = nil, nil
    scroll.SetPoint, scroll.SetVerticalScroll = nil, nil
    state.selectedID, state.selectedUnlearned = savedID, savedUnlearned
    Redraw()
end

-- Price History: under the profit lines, the made item's average price over The Market's last days,
-- how much it moved and a line of its days, and per reagent in the profit tooltip; Alt-click the
-- recipe's icon or a reagent opens its Price Graph. Only with the setting and The Market on.
do
    local P = ns.Professions
    local profit, lineH = detail.profit, P.Style.PROFIT_LINE
    local wasPicked = state.selectedID
    state.selectedID = otherRecipe.spell
    Redraw()
    local output, yield = P.Recipes.OutputItem(otherRecipe.spell)
    local baseH = profit:GetHeight()
    check("with Price History off the profit lines are three, with no average line",
        profit.trend == nil and baseH == 3 * lineH)
    local marketOn, shown, painted, paintedFor = true, nil, nil, nil
    ns.Market = {
        On = function() return marketOn end,
        C = { CHANGE_DAYS = 7 },
        History = {
            Average = function(id, days) if id == output and days == 7 then return 250 end end,
            Change = function(id, days) if days == 7 then return id == output and 20 or -10, 3 end end,
        },
        Spark = { New = function(parent, _, _, bare, cost)
            local spark = Widget(parent)
            spark.bare, spark.cost = bare, cost
            spark.Paint = function(_, id, spell) painted, paintedFor = id, spell return 5, 4 end
            return spark
        end },
    }
    ns.MarketShowPrices = function(id) shown = id return true end
    settings.craftHistory = true
    Redraw()
    local trend = profit.trend
    check("on, an average line joins them, one line taller", trend and trend:IsShown()
        and profit:GetHeight() == baseH + lineH)
    check("it shows the made item's average for what one craft makes",
        trend.value:GetText() == P.Text.Money(250 * yield))
    local note = trend.note:GetText() or ""
    check("and how much it moved, over how many days", note:find("+20%", 1, true) and note:find("over 3 days", 1, true))
    check("with a bare line of the item's days beside it", trend.spark and trend.spark.bare and painted == output
        and trend.spark:IsShown())
    check("and its craft cost, from the chosen recipe's reagents", trend.spark.cost and paintedFor == otherRecipe.spell)
    local y
    trend.SetPoint = function(_, point, _, dy) if point == "TOPLEFT" then y = dy end end
    settings.craftROI = true
    Redraw()
    local roiY
    profit.roi.SetPoint = function(_, point, _, dy) if point == "TOPLEFT" then roiY = dy end end
    Redraw()
    check("with Show ROI on it sits under the ROI line, made after it", y == -4 * lineH and roiY == -3 * lineH
        and profit:GetHeight() == baseH + 2 * lineH)
    profit.roi.SetPoint = nil
    settings.craftROI = nil
    Redraw()
    check("and under Profit without it", y == -3 * lineH)
    trend.SetPoint = nil
    local rights, lefts = {}, {}
    env.GameTooltip.AddDoubleLine = function(_, _, right) rights[#rights + 1] = right end
    env.GameTooltip.AddLine = function(_, text) lefts[#lefts + 1] = text end
    profit.scripts.OnEnter(profit)
    local moved, alt = false, false
    for _, text in ipairs(rights) do if tostring(text):find("-10%", 1, true) then moved = true end end
    for _, text in ipairs(lefts) do if tostring(text):find("Alt-click", 1, true) then alt = true end end
    check("the profit tooltip shows how much each auction house reagent moved", moved)
    check("and says Alt-click opens the Price Graph", alt)
    env.GameTooltip.AddDoubleLine, env.GameTooltip.AddLine = nil, nil
    env.IsAltKeyDown = function() return true end
    detail.iconBtn.scripts.OnClick(detail.iconBtn)
    check("Alt-click the recipe's icon opens its item's Price Graph", shown == output)
    local row = detail.reagents[1]
    row.scripts.OnClick(row)
    check("and a reagent's opens the reagent's", shown == row.itemID and row.itemID ~= output)
    settings.craftVendorPrices = true
    Redraw()
    check("with Vendor Prices Only the line goes, the lines as before", not trend:IsShown()
        and profit:GetHeight() == baseH)
    settings.craftVendorPrices = nil
    marketOn = false
    Redraw()
    check("with The Market off it goes too", not trend:IsShown() and profit:GetHeight() == baseH)
    shown = nil
    local linked
    env.HandleModifiedItemClick = function(link) linked = link end
    detail.iconBtn.scripts.OnClick(detail.iconBtn)
    check("and Alt-click opens nothing, the click goes on to the item link", shown == nil and linked ~= nil)
    env.HandleModifiedItemClick = nil
    marketOn = true
    settings.craftHistory = nil
    Redraw()
    check("and with Price History off", not trend:IsShown() and profit:GetHeight() == baseH)
    env.IsAltKeyDown = function() return false end
    ns.Market, ns.MarketShowPrices = nil, nil
    state.selectedID = wasPicked
    Redraw()
end

-------------------------------------------------------------------------------
--  3b. Each trigger reads only what it can have changed. In game every recipe info, schematic
--  and container slot read is a new table: the client's share of the garbage.
-------------------------------------------------------------------------------
local KEYS = { "GetRecipeInfo", "GetRecipeSchematic", "GetContainerItemInfo", "GetAllRecipeIDs",
    "reread", "render" }
local function Calls(label, fn)
    local before = {}
    for i, k in ipairs(KEYS) do before[i] = calls[k] end
    fn()
    local d = {}
    for i, k in ipairs(KEYS) do d[k] = calls[k] - before[i] end
    print(("  %s: %d GetRecipeInfo, %d GetRecipeSchematic, %d GetContainerItemInfo, %d GetAllRecipeIDs; "
        .. "%d re-reads, %d draws"):format(label, d.GetRecipeInfo, d.GetRecipeSchematic,
        d.GetContainerItemInfo, d.GetAllRecipeIDs, d.reread, d.render))
    return d
end

local d = Calls("new recipe learned", function() Fire("NEW_RECIPE_LEARNED"); Step() end)
check("learning a recipe reads the recipes again, once", d.reread == 1 and d.render == 1)

d = Calls("bag update", function() Fire("BAG_UPDATE_DELAYED"); Advance(0.2) end)
check("a bag update reads no recipe list", d.reread == 0 and d.GetAllRecipeIDs == 0)
check("a bag update reads only the chosen recipe's info", d.GetRecipeInfo <= 3)
check("a bag update scans the bags once", d.GetContainerItemInfo <= 80 and d.render == 1)

d = Calls("price update burst", function()
    for _ = 1, 5 do ns.ProfWindowRefresh() end
    Step()
end)
check("new prices draw once and read no recipe list", d.render == 1 and d.reread == 0)
check("new prices read only the chosen recipe's info", d.GetRecipeInfo <= 3)
check("new prices do not scan the bags again", d.GetContainerItemInfo == 0)

d = Calls("10 list updates, nothing changed", function()
    for _ = 1, 10 do Fire("TRADE_SKILL_LIST_UPDATE") end
    Advance(0.2)
end)
check("a burst of list updates with nothing changed draws once", d.render == 1)
check("and only counts the recipes", d.reread == 0 and d.GetAllRecipeIDs <= 1)

local extra = recipes[LEARNED_N + 1].spell
recipeIDs[#recipeIDs + 1] = extra
recipeInfo[extra] = { recipeID = extra, name = "Recipe new", icon = 1, categoryID = 100, learned = true,
    relativeDifficulty = 0, numAvailable = 0 }
d = Calls("list update with a new recipe", function() Fire("TRADE_SKILL_LIST_UPDATE"); Advance(0.2) end)
check("a list update that adds a recipe reads the recipes again", d.reread == 1)
recipeIDs[#recipeIDs] = nil
recipeInfo[extra] = nil
Fire("TRADE_SKILL_LIST_UPDATE")
Advance(0.2)

childInfo.skillLevel = 151
d = Calls("list update after a skill-up", function() Fire("TRADE_SKILL_LIST_UPDATE"); Advance(0.2) end)
check("a skill-up reads the recipes again, for their colors", d.reread == 1)
childInfo.skillLevel = 150
Fire("SKILL_LINES_CHANGED")
Advance(0.2)

-- The Shopping List records the open profession's recipes once, when its list first settles.
Fire("TRADE_SKILL_LIST_UPDATE")
Advance(0.6)

-- Ten seconds of browsing: the auction house loads items for its lists, the client sends list
-- updates, and a price scan finishing redraws in a burst every two seconds.
d = Calls("10 s browsing the AH", function()
    for t = 1, 20 do
        for _ = 1, 20 do Fire("ITEM_DATA_LOAD_RESULT", UNRELATED, true) end
        Fire("TRADE_SKILL_LIST_UPDATE")
        Fire("TRADE_SKILL_LIST_UPDATE")
        if t % 4 == 0 then for _ = 1, 3 do ns.ProfWindowRefresh() end end
        Advance(0.5)
    end
end)
check("browsing the auction house reads no recipe list", d.reread == 0)
check("browsing draws at most once per burst", d.render <= 20)
check("each of those draws reads at most the chosen recipe's info", d.GetRecipeInfo <= 3 * d.render)

-------------------------------------------------------------------------------
--  4. Repeating it all grows no retained memory
-------------------------------------------------------------------------------
local function Round()
    for _ = 1, 50 do Redraw(); Scroll(); BagUpdate(); UnrelatedLoad() end
    Advance(1)
end
Break(true)
Round()
collectgarbage("collect"); collectgarbage("collect")
local base = collectgarbage("count")
for _ = 1, 6 do Round() end
collectgarbage("collect"); collectgarbage("collect")
local grown = collectgarbage("count") - base
print(("  retained after 300 more redraws, scrolls, bag updates and item loads: %+.2f KB"):format(grown))
check("repeated redraws and item loads grow no retained memory", grown < 2)

-------------------------------------------------------------------------------
--  5. Closed, it stays quiet
-------------------------------------------------------------------------------
-- The recipe pane listens to SPELL_UPDATE_USABLE while open, which fires often: it redraws only
-- when what that event can change (a requirement met or not, the recipe's cooldown) changed.
check("a recipe is shown in the pane", win.detail:IsShown())
local d0 = calls.detail
for _ = 1, 20 do Fire("SPELL_UPDATE_USABLE"); Advance(0.6) end
check("usable events with nothing changed redraw no recipe pane", calls.detail == d0)
requirements = UNMET
Fire("SPELL_UPDATE_USABLE"); Advance(0.6)
check("a requirement turning unmet redraws the pane once", calls.detail == d0 + 1)
requirements = EMPTY
Fire("SPELL_UPDATE_USABLE"); Advance(0.6)
check("and met again, once more", calls.detail == d0 + 2)

-- Your Alts' Professions: an alt's link shows its recipes with Add to List, not the order column.
do
local P = ns.Professions
local W, links = P.State, P.Links
local was = { settings.altProfessions, settings.shoppingList, links.Viewing, links.GUID,
    env.C_TradeSkillUI.IsTradeSkillLinked, ns.ShoppingListRender, P.OrderPanel.RenderDetail }
settings.altProfessions, settings.shoppingList = true, true
env.Ambiguate = function(name) return name end
account.profLinks = { ["Player-1-ALT"] = { name = "Alt", realm = "Realm", links = {} } }
links.Viewing, links.GUID = function() return true end, function() return "Player-1-ALT" end
env.C_TradeSkillUI.IsTradeSkillLinked = function() return true, "Alt" end
local added, orderDraws = 0, 0
ns.ShoppingListRender = function(info, last)
    if info then added = added + 1 end
    return was[6](info, last)
end
P.OrderPanel.RenderDetail = function(...) orderDraws = orderDraws + 1 return was[7](...) end
ns.ProfWindowRefresh(true)
Advance(0.5)
W.selectedID = recipeIDs[1]
added, orderDraws = 0, 0
P.Detail.Render()
check("an alt's link opens linked, without the order column", W.linked and not W.orders and not win.order:IsShown())
check("its recipe shows Add to List, not the order controls", added == 1 and orderDraws == 0)
links.GUID = function() return "Player-1-STRANGER" end
settings.craftOrders = true
ns.ProfWindowRefresh(true)
Advance(0.5)
W.selectedID = recipeIDs[1]
added, orderDraws = 0, 0
P.Detail.Render()
check("a stranger's link keeps the order column", W.orders and win.order:IsShown() and orderDraws == 1 and added == 0)
settings.craftOrders = nil
settings.altProfessions, settings.shoppingList, links.Viewing, links.GUID,
    env.C_TradeSkillUI.IsTradeSkillLinked, ns.ShoppingListRender, P.OrderPanel.RenderDetail = unpack(was)
account.profLinks, env.Ambiguate = nil, nil
ns.ProfWindowRefresh(true)
Advance(0.5)
check("your own profession again: neither linked nor ordering", not W.linked and not W.orders)
end

professionsFrame:Hide()
win:Hide()
Step()
local r4 = calls.render
for _ = 1, 50 do UnrelatedLoad(); BagUpdate() end
check("with the window closed, item loads and bag updates draw nothing", calls.render == r4)
settings.recipeAvailability = true
local lr = listRenders
ns.Professions.Shopping.Step(recipes[1].spell, 0)
check("with the window closed, a shopping change draws no recipe list", listRenders == lr)
settings.recipeAvailability = false

-- Favorite Patterns hears level and skill changes only while the auction house is open.
local PATTERNS_SOURCE = "@" .. DIR .. "/UI/FavoritePatterns.lua"
local function PatternTimers(event)
    local before = timerCount
    Fire(event)
    local n = 0
    for i = before + 1, timerCount do
        if debug.getinfo(timerFn[i], "S").source == PATTERNS_SOURCE then n = n + 1 end
    end
    Advance(1)
    return n
end
Advance(1)
local patternRow = patternWindow.rows[1]
local patternItem = patternRow.item
usableItems[patternItem] = not usableItems[patternItem]
check("a skill change at the auction house queues a Favorite Patterns draw",
    PatternTimers("SKILL_LINES_CHANGED") == 1)
local learnColor = usableItems[patternItem] and ready or normal
check("and that draw shows the pattern's new learnable colour", patternRow.item == patternItem
    and patternRow.name.textR == learnColor.r and patternRow.name.textG == learnColor.g
    and patternRow.name.textB == learnColor.b)
ah:Hide()
Fire("AUCTION_HOUSE_CLOSED")
Advance(1)
check("with the auction house closed, a skill change queues no Favorite Patterns draw",
    PatternTimers("SKILL_LINES_CHANGED") == 0)
check("with the auction house closed, a level up queues no Favorite Patterns draw",
    PatternTimers("PLAYER_LEVEL_UP") == 0)

check("the recipe window's logo opens the Professions settings", logoPage == "Professions/Settings")
check("the Shopping List has a launcher that toggles it, with a real icon path", launcher
    and launcher.open == ns.ToggleShoppingList and launcher.icon == "Interface\\Icons\\INV_Misc_Note_01")

local tipLines = {}
env.GameTooltip.AddLine = function(_, text) tipLines[#tipLines + 1] = text end
local _, reagentRows = ns.Professions.Reagents.Build(Widget())
local reagentRow = reagentRows[1]
account.profVendorPrices = nil
reagentRow.itemID, reagentRow.vendor = 2320, true
reagentRow.scripts.OnEnter(reagentRow)
check("a vendor reagent's tooltip shows its built-in vendor price",
    tipLines[#tipLines]:find("Sold by vendors: <coins 10>", 1, true) ~= nil)
account.profVendorPrices = { [2320] = 12.6 }
reagentRow.scripts.OnEnter(reagentRow)
check("a learned price with a fraction shows whole coins",
    tipLines[#tipLines]:find("Sold by vendors: <coins 13>", 1, true) ~= nil)
account.profVendorPrices = nil
reagentRow.itemID = 2665
reagentRow.scripts.OnEnter(reagentRow)
check("a vendor reagent with no known price keeps the plain line",
    tipLines[#tipLines]:sub(-#" Sold by vendors") == " Sold by vendors")
reagentRow.itemID, reagentRow.vendor = 2589, false
local before = #tipLines
reagentRow.scripts.OnEnter(reagentRow)
check("a reagent vendors do not sell gets no vendor line", #tipLines == before)

-- The Learn pane's recipe text: the recipe item's own name, which carries its "Pattern:" word,
-- heads the paragraph, and each sentence is one catalog line.
env.GetMoneyString = function(copper) return "<money " .. copper .. ">" end
local RF = ns.RecipeFinder
RF.Unlearned()
local RECIPE_ITEM = 4292
local recipeName = ns.Professions.Text.Hex(ns.THEME.accent) .. ItemNameOf(RECIPE_ITEM) .. "|r"
local function Learn(r)
    r.spell, r.skill = 1, 1
    return RF.Describe(r)[1].text
end
loaded[RECIPE_ITEM] = true
check("a vendor's recipe starts with the item's name, then its price",
    Learn({ source = "vendor", recipe = RECIPE_ITEM, vendors = { { 1, "Vendor", "A", 0, 0, 0, 500 } } })
        == recipeName .. "\nSold for <money 500> by:")
check("a vendor with no recorded price, behind a reputation",
    Learn({ source = "vendor", recipe = RECIPE_ITEM, rep = "Argent Dawn - Honored",
        vendors = { { 1, "Vendor", "A", 0, 0, 0 } } })
        == recipeName .. "\nSold (needs Argent Dawn - Honored) by (visit one to see its price):")

-- A merchant's recipe prices are kept as the merchant window shows them: gold, and a currency or token.
local FAVOR, GOLD_RECIPE = 3402, 4293
local merchantItems = { RECIPE_ITEM, GOLD_RECIPE, 2589 }
local saved = { env.GetMerchantNumItems, env.GetMerchantItemID, env.C_MerchantFrame, env.GetMerchantItemCostInfo,
    env.GetMerchantItemCostItem, env.C_CurrencyInfo, env.C_Item.GetItemInfoInstant }
env.GetMerchantNumItems = function() return #merchantItems end
env.GetMerchantItemID = function(i) return merchantItems[i] end
env.C_MerchantFrame = { GetItemInfo = function(i)
    if i == 1 then return { price = 0, stackCount = 1, numAvailable = -1, hasExtendedCost = true } end
    return { price = i == 2 and 4000 or 10, stackCount = 1, numAvailable = -1, hasExtendedCost = false }
end }
env.GetMerchantItemCostInfo = function(i) return i == 1 and 1 or 0 end
env.GetMerchantItemCostItem = function() return 1, 40, "|Hcurrency:3402|h", "Merchant's Favor" end
env.C_CurrencyInfo = {
    GetCurrencyIDFromLink = function(link) return tonumber(link:match("currency:(%d+)")) end,
    GetCurrencyInfo = function(id) if id == FAVOR then return { name = "Merchant's Favor", quantity = 12 } end end,
}
env.C_Item.GetItemInfoInstant = function(id)
    return id, nil, nil, nil, nil, (id == RECIPE_ITEM or id == GOLD_RECIPE) and 9 or 7
end
env.Enum.ItemClass.Recipe = 9
local refreshes = 0
local refresh = ns.ProfWindowRefresh
ns.ProfWindowRefresh = function(...) refreshes = refreshes + 1 return refresh(...) end
Fire("MERCHANT_SHOW")
local costs = account.profRecipeCosts or {}
check("a recipe sold for a currency is kept with its amount",
    costs[RECIPE_ITEM] and costs[RECIPE_ITEM].currency == FAVOR and costs[RECIPE_ITEM].amount == 40
    and costs[RECIPE_ITEM].price == 0)
check("a recipe sold for gold is kept with its price", costs[GOLD_RECIPE] and costs[GOLD_RECIPE].price == 4000
    and costs[GOLD_RECIPE].currency == nil)
check("a merchant's other goods are not kept", costs[2589] == nil)
local seenRefreshes = refreshes
Fire("MERCHANT_UPDATE")
check("the same prices seen again redraw nothing", refreshes == seenRefreshes)
check("the Learn pane names the currency and what you have",
    Learn({ source = "vendor", recipe = RECIPE_ITEM, vendors = { { 1, "Vendor", "A", 0, 0, 0 } } })
        == recipeName .. "\nSold for 40 Merchant's Favor (you have 12) by:")
ns.ProfWindowRefresh = refresh
env.GetMerchantNumItems, env.GetMerchantItemID, env.C_MerchantFrame, env.GetMerchantItemCostInfo,
    env.GetMerchantItemCostItem, env.C_CurrencyInfo, env.C_Item.GetItemInfoInstant = unpack(saved)
account.profRecipeCosts = nil
local sold = RF.Describe({ spell = 1, skill = 1, source = "vendor", recipe = RECIPE_ITEM,
    sellers = { { "Seller", "AH", 1, 1500 }, { "Horde Seller", "H", 1 } } })
check("a seller named by its zone only: its price, no waypoint, none of the other faction",
    sold[1].text == recipeName .. "\nSold for <money 1500> by:" and sold[2].text == "Seller - Area"
        and sold[2].npc == nil and sold[3] == nil)
check("a recipe found only by fishing",
    Learn({ source = "drop", recipe = RECIPE_ITEM, fished = true }) == recipeName .. "\nFound through fishing.")
check("a recipe its trainer teaches for nothing", Learn({ source = "trainer", cost = 0 }):find("Trainer: free.", 1, true) == 1)
loaded[RECIPE_ITEM] = nil
check("a recipe item still loading is called a recipe",
    Learn({ source = "drop", recipe = RECIPE_ITEM, bosses = {} }) == "Recipe\nDrops from:")

-- Off-continent trainers all tie on distance; a capital's trainer wins before the name order.
do
    local horde = env.UnitFactionGroup
    env.UnitFactionGroup = function() return "Horde" end
    local picked = RF.Nearest({ { 2399, "Daryl Stack", "H", 1424, 63.4, 20.8 }, { 4576, "Josef Gregorian", "H", 1458, 70.4, 30.4 } }, 1)
    check("an unreachable capital trainer is picked before a town trainer", picked[1][2] == "Josef Gregorian")
    env.UnitFactionGroup = horde
end

-- Players found no alchemy trainer at Shurome's Felwood spot; Annora teaches Artisan Enchanting in Uldaman.
do
    local function Names(id, rank)
        local out = {}
        for _, row in ipairs(RF.Rows(ns.RecipeData[id].ranks[rank].t, ns.RecipeData[id])) do out[#out + 1] = row[2] end
        return table.concat(out, ",")
    end
    check("Expert and Artisan Alchemy do not send players to Felwood",
        not Names(171, 2):find("Shurome", 1, true) and not Names(171, 3):find("Shurome", 1, true))
    check("Artisan Enchanting points to Annora, not the nearest enchanting trainer", Names(333, 3) == "Annora")
    local enchanting = ns.Professions.Trainers.Groups(ns.RecipeData[333])
    check("the Trainers pane lists Annora under Artisan Enchanting", enchanting[1].rank.cap == 300
        and enchanting[1].npcs[1][2] == "Annora")
    check("Cooking's trainers teach up to Journeyman: its higher ranks are a book and a quest",
        ns.Professions.Trainers.Groups(ns.RecipeData[185])[1].rank.cap == 150)
end

if #failures > 0 then
    for _, label in ipairs(failures) do print("  FAIL " .. label) end
    error(("test-professions-memory: %d of %d checks failed"):format(#failures, checks))
end
print(("test-professions-memory: %d checks passed"):format(checks))
