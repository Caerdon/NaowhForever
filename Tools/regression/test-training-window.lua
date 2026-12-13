-- Run with Lua 5.1 from the repository root: the Training Planner's window, built on the
-- Shared kit, opened and drawn against stubs. Every tab and view is drawn and every control
-- in it clicked once, so a missing field or a bad call fails here instead of in game.
local Load = dofile("Tools/regression/load_files.lua")

local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

-------------------------------------------------------------------------------
--  Stubs: a frame keeps its scripts, size, text and shown state; Show runs OnShow; every
--  other method does nothing.
-------------------------------------------------------------------------------
local NOTHING = function() end
local Frame
local frames = {}
local METHODS = {
    SetScript = function(f, script, fn) f.scripts[script] = fn end,
    GetScript = function(f, script) return f.scripts[script] end,
    HookScript = function(f, script, fn)
        local old = f.scripts[script]
        f.scripts[script] = old and function(...) old(...); fn(...) end or fn
    end,
    GetParent = function(f) return rawget(f, "parent") end,
    SetWidth = function(f, w) f.w = w end,
    SetHeight = function(f, h) f.h = h end,
    SetSize = function(f, w, h) f.w, f.h = w, h end,
    GetWidth = function(f) return rawget(f, "w") or 600 end,
    GetHeight = function(f) return rawget(f, "h") or 24 end,
    SetText = function(f, text) f.text = text end,
    GetText = function(f) return rawget(f, "text") or "" end,
    GetStringWidth = function() return 40 end,
    GetUnboundedStringWidth = function() return 40 end,
    GetStringHeight = function() return 12 end,
    GetLeft = function() return 100 end,
    GetTop = function() return 900 end,
    GetPoint = function() return "TOPLEFT", nil, "BOTTOMLEFT", 100, 900 end,
    Show = function(f)
        local was = rawget(f, "shown")
        f.shown = true
        if was == false and f.scripts.OnShow then f.scripts.OnShow(f) end
    end,
    Hide = function(f)
        local was = rawget(f, "shown") ~= false
        f.shown = false
        if was and f.scripts.OnHide then f.scripts.OnHide(f) end
    end,
    SetShown = function(f, shown) f.shown = shown and true or false end,
    IsShown = function(f) return rawget(f, "shown") ~= false end,
    IsVisible = function(f) return rawget(f, "shown") ~= false end,
    IsMouseOver = function() return false end,
    CreateTexture = function(f) return Frame(f) end,
    CreateMaskTexture = function(f) return Frame(f) end,
    GetFrameLevel = function() return 1 end,
    CreateFontString = function(f) return Frame(f) end,
}
local META = { __index = function(_, key)
    if METHODS[key] then return METHODS[key] end
    if type(key) == "string" and key:find("^%u") then return NOTHING end
end }
function Frame(parent)
    local f = setmetatable({ scripts = {}, parent = parent }, META)
    frames[#frames + 1] = f
    return f
end

local function Click(f, button)
    assert(f.scripts.OnClick, "clickable")(f, button or "LeftButton")
end

local WHITE = { r = 1, g = 1, b = 1 }
local account, printed, waypoint = {}, {}, nil
local settings = {}
local listeners = {}
local UI = {
    CONTENT_PAD = 10,
    STATUS = { untested = "" },
    Keep = function(parent, key, make)
        local kept = rawget(parent, key)
        if not kept then kept = make(parent); parent[key] = kept end
        return kept
    end,
    RefreshPage = NOTHING,
    CloseOnEscape = NOTHING,
    SlimScroll = function(parent) return Frame(parent) end,
    BuildSliderCore = function(parent)
        local slider = Frame(parent)
        for _, k in ipairs({ "rail", "fill", "thumb", "valueBox", "valueFill" }) do slider[k] = Frame(slider) end
        slider.valueBorder = { _frame = Frame(slider) }
        slider._refreshValue = NOTHING
        return slider
    end,
    ModuleSettings = function(_, defaults)
        local S = {}
        function S.Get(k) if settings[k] == nil then return defaults[k] end return settings[k] end
        function S.Set(k, v)
            settings[k] = v
            for _, fn in ipairs(listeners) do fn(k) end
        end
        function S.OnChange(fn) listeners[#listeners + 1] = fn end
        function S.Toggle(key, text) return { type = "toggle", key = key, text = text } end
        return S
    end,
    Widgets = {
        SectionHeader = function() return nil, 30 end,
        DualRow = function() return nil, 50 end,
        Note = function() return nil, 20 end,
        Button = function() return nil, 30 end,
    },
}
local ns = { FitPixels = function(_, fit) fit(1) end, L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower, MEDIA = dofile("Tools/regression/core_media.lua"),
    GamepadStandDown = function() return false end,
    THEME = setmetatable({}, { __index = function() return WHITE end }),
    UI = UI,
    Color = function(_, text) return tostring(text) end,
    Font = function(parent) return Frame(parent) end,
    Solid = function(parent) return Frame(parent) end,
    ThemeAlpha = function() return 1 end,
    Border = function(parent) return { SetColor = NOTHING, _frame = Frame(parent) } end,
    AllowOffscreen = NOTHING,
    AccentBorder = function(b) return b end,
    Button = function(parent, _, _, _, onClick)
        local b = Frame(parent)
        b.label, b._border, b._rest, b._onClick = Frame(b), { SetColor = NOTHING }, WHITE, onClick
        b.scripts.OnClick = function() if b._onClick then b._onClick() end end
        return b
    end,
    SetButtonText = NOTHING,
    Tooltip = NOTHING,
    Hairline = NOTHING,
    PixelInset = NOTHING,
    NewSearchBox = function(parent, _, onChange)
        local box = Frame(parent)
        box.hint, box.border = Frame(box), { SetColor = NOTHING }
        box.SetText = function(self, text)
            self.text = text
            onChange(text)
        end
        return box
    end,
    UIFontPath = function() return "font" end,
    UIScale = function() return 1 end,
    AccountSettings = function() return account end,
    CharKey = function() return "Me-Realm" end,
    Print = function(m) printed[#printed + 1] = m end,
    TownName = function(npc) return npc[4] end, TownTitle = function(npc) return npc[5] end, TownNPCs = { [1453] = { { 38.4, 79.4, "class", "Elsharin", "Mage Trainer", "MAGE", "A" } } },
    TownCapitals = { [1453] = true },
    PlaceWaypointRoute = function(_, stops)
        local s = stops[1]
        waypoint = { s[1], s[2], s[3], s[4], s[5], #stops }
    end,
    Confirm = function(_, yes) yes() end,
    PromptText = function(_, _, _, accept) accept("Mine") end,
    ShowCopyBox = NOTHING,
    StashOptionsWindow = NOTHING,
    OpenOptionsWindow = NOTHING,
    Apply = NOTHING,
}
ns.RealmName = function() return "Realm" end
function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end
local env = setmetatable({
    NaowhForever = ns,
    UIParent = Frame(),
    GameTooltip = Frame(),
    GameTooltip_Hide = NOTHING,
    GameTooltip_SetTitle = function(tooltip, text) tooltip:AddLine(text) end,
    CreateFrame = function(_, _, parent) return Frame(parent) end,
    CreateColor = function() return { SetRGBA = NOTHING } end,
    hooksecurefunc = NOTHING,
    InCombatLockdown = function() return false end,
    IsMouseButtonDown = function() return false end,
    IsModifiedClick = function() return false end,
    strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    UnitClass = function() return "Mage", "MAGE", 8 end,
    UnitRace = function() return "Human", "Human", 1 end,
    UnitLevel = function() return 20 end,
    ERR_LEARN_SPELL_S = "You have learned a new spell: %s.",
    UnitFactionGroup = function() return "Alliance" end,
    GetProfessions = NOTHING,
    CreateVector2D = function() end,
    C_Map = { GetBestMapForUnit = function() end, GetWorldPosFromMapPos = function() end },
    UnitName = function() return "Me" end,
    UnitGUID = function() return "Player-1-Me" end,
    GetRealmName = function() return "Realm" end,
    GetMoney = function() return 12345 end,
    GetClassInfo = function(id) return "Class " .. id, "MAGE" end,
    RAID_CLASS_COLORS = setmetatable({}, { __index = function()
        return { WrapTextInColorCode = function(_, text) return text end }
    end }),
    C_Spell = {
        GetSpellName = function(id) return "Spell " .. id end,
        GetSpellTexture = function() return 1 end,
        GetSpellSubtext = function() return "Rank 1" end,
        GetSpellDescription = function() return "Deals 10 to 12 Fire damage." end,
        RequestLoadSpellData = NOTHING,
        GetSpellLink = function() return "link" end,
    },
    C_SpellBook = { IsSpellKnown = function() return false end },
    C_Item = {},
    C_ClassTalents = { GetActiveConfigID = function() return 1 end, HasUnspentTalentPoints = function() return true end },
    C_SpecializationInfo = { GetActiveSpecGroup = function() return 1 end, GetCombatConfigIDForSpecGroup = function() return 1 end },
    C_Traits = { GetNodeInfo = function(_, node) return { activeRank = 0, entryIDs = { node + 500000 } } end,
        PurchaseRank = function() return true end,
        CommitConfig = function() return true end },
    C_Timer = { After = function(_, fn) fn() end },
    PixelUtil = { SetPoint = NOTHING, SetSize = NOTHING },
    MenuUtil = { CreateContextMenu = NOTHING },
    LibStub = function()
        local same = function(_, v) return v end
        return { Serialize = function() return "S" end, Deserialize = function(_, v) return true, v end, CompressDeflate = same,
            DecompressDeflate = same, EncodeForPrint = same, DecodeForPrint = same }
    end,
}, { __index = _G })
env._G = env
env.Enum = { UITextureSliceMode = { Stretched = 1 }, SpellBookSpellBank = { Pet = 1 } }

Load({
    "Shared/Shared.lua", "Shared/Data/Replaced.lua", "Shared/Data/Forever.lua", "Shared/Style.lua", "Shared/Game/Items.lua", "Shared/Game/Gear.lua", "Shared/Game/Places.lua",
    "Shared/UI/Parts.lua", "Shared/UI/GamepadNav.lua", "Shared/UI/Marks.lua", "Shared/UI/Text.lua", "Shared/UI/Hud.lua", "Shared/UI/Timer.lua", "Shared/UI/Share.lua", "Shared/UI/Panels.lua", "Shared/UI/Window.lua", "Shared/UI/Tabs.lua", "Shared/UI/SettingsCard.lua", "Shared/View/View.lua", "Shared/View/Kinds.lua",
    "Shared/Settings/Settings.lua",
    "Core/Features.lua",
}, env)
-- The planner's own files, as Training.xml lists them.
local xml = assert(io.open("NaowhForever_Training/Training.xml", "rb")):read("*a"):gsub("<!%-%-.-%-%->", "")
local planner = {}
for file in xml:gmatch("<Script%s+file=\"([^\"]+)\"") do
    planner[#planner + 1] = "NaowhForever_Training/" .. file:gsub("\\", "/")
end
Load(planner, env)

-------------------------------------------------------------------------------
--  Opening it, and every part of it
-------------------------------------------------------------------------------
ns.OpenTrainingWindow()
local window
for _, f in ipairs(frames) do
    if rawget(f, "positionKey") == "trainingWindow" then window = f end
end
check("the window is made by the kit", window and window.backdrop and window.switch)
check("it shows", window:IsShown())
check("its subtitle says who you are", window.subtitle:GetText() == "Mage, level 20")
check("the Spells tab shows the next visit and the road", window.hero:IsShown() and window.road:IsShown())
check("and its own controls", window.search:IsShown() and not window.import:IsShown())
Click(window.hero.trainer)
check("its trainer link puts a waypoint on your class's trainer", waypoint and waypoint[1] == "Elsharin"
    and waypoint[2] == 1453 and waypoint[5] == " (Mage Trainer)" and waypoint[6] == 1)

ns.OpenTrainingWindow(20)
check("a level opens on Spells with All Levels", window.back:IsShown())
Click(window.back)
window.search:SetText("spell")
settings.showLearned = true
for _, fn in ipairs(listeners) do fn("showLearned") end
window.search:SetText("")
local painted
local paint = window.backdrop.Paint
window.backdrop.Paint = function(self, alpha, ...) painted = alpha; return paint(self, alpha, ...) end
settings.windowAlpha = 0.5
window:Hide()
ns.OpenTrainingWindow()
check("it opens solid, even with an old lowered opacity saved", painted == 1)

window.switch.onPick("builds")
check("Builds hides the next visit and the road", not window.hero:IsShown() and not window.road:IsShown())
check("and shows its own controls", window.import:IsShown() and window.new:IsShown() and not window.search:IsShown())
local rows, picked = 0, 0
for _, f in ipairs(frames) do
    if rawget(f, "bar") and rawget(f, "picked") ~= nil and f:IsShown() then
        rows = rows + 1
        if f.picked then picked = picked + 1 end
    end
end
check("with none saved, the list is empty and nothing is picked", rows == 0 and picked == 0)

-- Every button the Builds tab drew, clicked: the class row, the build cards and theirs.
local function Clickables()
    local list = {}
    for _, f in ipairs(frames) do
        if f.scripts.OnClick and rawget(f, "shown") ~= false and f ~= window then list[#list + 1] = f end
    end
    return list
end
Click(window.new)
check("New Build opens the editor with an empty build", account.trainingBuilds and #account.trainingBuilds[8] == 1)
for _, f in ipairs(Clickables()) do
    if rawget(f, "spell") then Click(f) end
end
check("clicking talents takes points", #account.trainingBuilds[8][1].points > 0)

-- A talent's tooltip: the text of its rank in the build, then the next rank's, from its trait entry.
local tip = {}
env.GameTooltip.AddLine = function(_, text) tip[#tip + 1] = text end
env.GameTooltip.AppendInfo = function(_, getter, entry, rank) tip[#tip + 1] = getter .. " " .. entry .. " " .. rank end
env.GameTooltip.SetSpellByID = function(_, spell) tip[#tip + 1] = "spell " .. spell end
local function Hover(f)
    for k in pairs(tip) do tip[k] = nil end
    f.scripts.OnEnter(f)
    return table.concat(tip, " / ")
end
local function Nodes()
    local none, some, full
    for _, f in ipairs(frames) do
        if rawget(f, "node") and rawget(f, "count") and f:IsShown() then
            if f.rank == 0 then none = none or f
            elseif f.rank < f.max then some = some or f
            else full = full or f end
        end
    end
    return none, some, full
end
local none, some = Nodes()
local function Starts(text, prefix) return text:sub(1, #prefix) == prefix end
check("a talent with no points shows rank 1 as its next rank", none and Starts(Hover(none),
    ("Spell %d / Rank 0 of %d /   / Next rank: / GetTraitEntry %d 1 / "):format(none.spell, none.max, none.node + 500000)))
check("one with some points shows its rank, then the next", some and Starts(Hover(some),
    ("Spell %d / Rank %d of %d / GetTraitEntry %d %d /   / Next rank: / GetTraitEntry %d %d / "):format(some.spell,
        some.rank, some.max, some.node + 500000, some.rank, some.node + 500000, some.rank + 1)))
local node = some.node
for _ = some.rank + 1, some.max do
    for _, f in ipairs(frames) do
        if rawget(f, "count") and rawget(f, "node") == node and f:IsShown() then Click(f) break end
    end
end
local _, _, full = Nodes()
check("one at full rank shows only its rank", full and Starts(Hover(full),
    ("Spell %d / Rank %d of %d / GetTraitEntry %d %d / "):format(full.spell, full.max, full.max, full.node + 500000,
        full.max)) and not Hover(full):find("Next rank", 1, true))
local step
for _, f in ipairs(frames) do
    if rawget(f, "last") and f:IsShown() then step = step or f end
end
check("a level-by-level row's tooltip reads the rank that step reaches", step and Hover(step):find(
    ("GetTraitEntry %d %d"):format(step.node + 500000, step.last), 1, true))
local tabs
for _, f in ipairs(frames) do
    if rawget(f, "onPick") and f ~= window.switch and f:IsShown() then tabs = f end
end
check("the editor has a Talents and a Spells tab", tabs ~= nil)
tabs.onPick("spells")
local skips = 0
for _, f in ipairs(Clickables()) do
    if rawget(f, "group") then
        Click(f)
        skips = skips + 1
        break
    end
end
check("the editor's Spells tab lists the class's spells to skip, and a click skips one", skips == 1
    and ns.Training.SkipCount(account.trainingBuilds[8][1]) > 0)

-- Two ranks of one spell: the spell's row, then a row per rank, each skipped on its own.
local first, second
for _, entry in ipairs(ns.TrainingData[8]) do
    if not entry.quest then
        if not first then first = entry[2] elseif not second then second = entry[2] end
    end
end
local spellName = env.C_Spell.GetSpellName
env.C_Spell.GetSpellName = function(id)
    if id == first or id == second then return "Same" end
    return spellName(id)
end
env.C_Spell.GetSpellSubtext = function(id) return id == second and "Rank 2" or "Rank 1" end
ns.Training.SkipAll(8, account.trainingBuilds[8][1], false)
local whole, rankTwo
for _, f in ipairs(frames) do
    if rawget(f, "group") and f.group.name == "Same" and f:IsShown() then
        if f.rank == nil then whole = f elseif f.rank == 2 then rankTwo = f end
    end
end
check("a spell with ranks has its own row and one per rank", whole and rankTwo
    and rankTwo.name:GetText() == "Same (Rank 2)" and whole.name:GetText() == "Same")
Click(rankTwo)
local skip = account.trainingBuilds[8][1].skip
check("a rank's row skips only that rank", skip and skip[second] and not skip[first])
env.C_Spell.GetSpellName = spellName
env.C_Spell.GetSpellSubtext = function() return "Rank 1" end
Click(window.save)
local pasteMax
ns.PromptText = function(_, _, max, accept) pasteMax = max; accept("Mine") end
Click(window.import)
check("the import box caps a paste (0 is no cap) with room for any build code", pasteMax and pasteMax >= 1000)
for _ = 1, 2 do
    for _, f in ipairs(Clickables()) do Click(f) end
end
check("following a build is kept for the character", account.trainingFollow ~= nil)
window.switch.onPick("spells")
check("back on Spells", window.hero:IsShown())

-- The mini bar, and the settings page with the kit's module card.
settings.enabled = true
settings.miniShown = true
for _, fn in ipairs(listeners) do fn("miniShown") end
local mini
for _, f in ipairs(frames) do
    if rawget(f, "gold") and rawget(f, "fill") and rawget(f, "track") and f.scripts.OnEvent then mini = f end
end
check("the mini bar shows, with your gold", mini and mini:IsShown() and mini.gold:GetText():find("|cffffd100g|r", 1, true))
local plans = 0
local Plan = ns.Training.Plan
ns.Training.Plan = function(...) plans = plans + 1 return Plan(...) end
mini.scripts.OnEvent(mini, "PLAYER_MONEY")
ns.Training.Plan = Plan
check("your gold changing repaints the gold, not the plan", plans == 0)
check("Coins reads as before", ns.Training.Coins(12345) == "1|cffffd100g|r 23|cffc7ccd3s|r 45|cffe0904fc|r"
    and ns.Training.Coins(0) == "0|cffe0904fc|r" and ns.Training.Coins(10005) == "1|cffffd100g|r 5|cffe0904fc|r"
    and ns.Training.Coins(200) == "2|cffc7ccd3s|r")
dofile("Tools/regression/measure.lua")(check)("the mini bar on a change of gold", 0.05, function()
    mini.scripts.OnEvent(mini, "PLAYER_MONEY")
end)
local declared = ns.Shared.Settings.pages["Training Planner/Settings"]
local windowCard, trainer = declared and declared.items[1], declared and declared.cards.trainer
check("the settings page is declared, the planner's window card first", windowCard and windowCard.window
    and windowCard.text == "Open Training Planner")
check("and no trainer popup card of its own: QoL's Trainer declares it, so it goes with QoL", trainer == nil)
local buildsCard = declared.cards.builds
check("a Talent Builds card", buildsCard and buildsCard.name == "Talent Builds")
local openRow, stopRow = buildsCard.rows[1], buildsCard.rows[2]
local followed = ns.Training.Builds(8)[1]
ns.Training.Follow(8, followed)
check("its summary names the build you follow", buildsCard.summary() == "Following: " .. followed.name)
check("with Stop Following shown", not stopRow.hidden())
stopRow.button()
check("Stop Following stops it", ns.Training.Followed() == nil and buildsCard.summary() == "Not following a build"
    and stopRow.hidden())
ns.OpenFromOptions = function(open) open() end
window.switch.onPick("spells")
window:Hide()
openRow.button()
check("Open Builds opens the planner on its Builds tab", window:IsShown() and window.import:IsShown()
    and not window.hero:IsShown())
window.switch.onPick("spells")

local backed = 0
window:Hide()
ns.Shared.Parts.OpenWithBack(function() ns.OpenTrainingWindow() end, Frame(), function() backed = backed + 1 end,
    "Back to Settings")
check("opened from /nf, its title links back", window.backLink and window.backLink:IsShown()
    and window.backLink.text:GetText() == "Back to Settings")
check("and All Levels stays its own button", window.back ~= window.backLink)
window:Hide()
check("closing it goes back to /nf, once", backed == 1 and not window.backLink:IsShown())

-- Demon Books: a warlock's own row on the settings page, and a section per demon under the spell lists.
local booksRow = declared.cards.onTheWay.rows[3]
check("the Demon Books row is the warlock's only", booksRow.key == "demonBooks" and booksRow.hidden())
env.UnitClass = function() return "Warlock", "WARLOCK", 9 end
env.UnitCreatureFamily = NOTHING
env.TooltipDataProcessor = { AddTooltipPostCall = NOTHING }
env.Enum.TooltipDataType = { Item = 0 }
env.MerchantFrame = { IsShown = function() return false end }
ns.GamepadStandDown = function() return false end
check("and shows for a warlock", not booksRow.hidden())
local function Visible(f)
    while f do
        if rawget(f, "shown") == false then return false end
        f = rawget(f, "parent")
    end
    return true
end
local function Texts()
    local out = {}
    for _, f in ipairs(frames) do
        if rawget(f, "text") and Visible(f) then out[f.text] = f end
    end
    return out
end
local function BookRows()
    local out = {}
    for _, f in ipairs(frames) do
        if rawget(f, "entry") and f.entry.item and Visible(f) then out[#out + 1] = f end
    end
    return out
end
ns.OpenTrainingWindow()
check("off by default, the planner lists no demon books", #BookRows() == 0)
settings.demonBooks = true
for _, fn in ipairs(listeners) do fn("demonBooks") end
local shown = Texts()
check("on, each demon has its section, asking to be summoned once", shown["Summon your Imp once to check"]
    and shown["Summon your Felhunter once to check"])
local rowsShown, later, unknown = BookRows(), nil, nil
for _, r in ipairs(rowsShown) do
    if r.entry[1] == 58 then later = later or r end
    if r.entry[1] == 8 then unknown = unknown or r end
end
check("every book is listed while none is known", #rowsShown == 59)
check("one above your level shows its level", later and later.why:GetText() == "Level 58")
check("one for a demon never summoned shows nothing more", unknown and unknown.why:GetText() == "")
local hovered, menus = nil, 0
env.GameTooltip.SetItemByID = function(_, item) hovered = item end
env.MenuUtil.CreateContextMenu = function() menus = menus + 1 end
later.scripts.OnEnter(later)
check("a book's row shows the book itself on hover", hovered == later.entry.item)
Click(later, "RightButton")
check("and has no skip menu", menus == 0)
settings.demonBooks = false
for _, fn in ipairs(listeners) do fn("demonBooks") end
check("off again, the sections go", #BookRows() == 0)
window:Hide()

-- A quest-taught spell: where its quest starts for your race, by zone, and a click for a waypoint to its giver.
env.C_Map.GetAreaInfo = function(area) return "Area " .. area end
ns.OpenTrainingWindow()
local function QuestRow(spell)
    for _, f in ipairs(frames) do
        if rawget(f, "entry") and f.entry[2] == spell and f.scripts.OnEnter and Visible(f) then return f end
    end
end
local voidwalker = QuestRow(697)
check("Summon Voidwalker is listed", voidwalker ~= nil)
local text = Hover(voidwalker)
check("its tooltip names the zone its quest starts in for a human", text:find("Quest starts in Area 1519.", 1, true)
    and text:find("Shift-click to link it. Right-click to skip it.", 1, true))
env.UnitRace = function() return "Orc", "Orc", 2 end
check("and an orc's own zone", Hover(voidwalker):find("Quest starts in Area 1637.", 1, true))
env.UnitRace = function() return "Tauren", "Tauren", 6 end
check("a race no quest is for gets no zone", not Hover(voidwalker):find("Quest starts in", 1, true))
env.UnitRace = function() return "Human", "Human", 1 end
local placed
ns.PlaceWaypoint = function(title, map, x, y, note) placed = { title, map, x, y, note } end
Click(voidwalker)
check("without the Quest List, a click places nothing", placed == nil)
local spots = { [1689] = { 1453, 39.2, 85.2 }, [5676] = { 1453, 49.5, 44.6 }, [5677] = { 1455, 24.4, 8.2 },
    [5678] = { 1457, 39.2, 81.0 } }
ns.CompletoQuestData = { Quests = spots }
ns.Completo = { Quests = {
    Spot = function(id) return spots[id][1], spots[id][2], spots[id][3] end,
    Title = function(id) return "Quest " .. id end,
    Giver = function(id) return "Giver " .. id end,
} }
check("with it, the tooltip offers the waypoint", Hover(voidwalker):find("Click for a waypoint to its quest.", 1, true))
Click(voidwalker)
check("and a click puts it on the quest's giver", placed and placed[1] == "Quest 1689" and placed[2] == 1453
    and placed[3] == 39.2 and placed[5] == " (Giver 1689)")
env.CreateVector2D = function(x, y) return { x = x, y = y } end
env.C_Map.GetBestMapForUnit = function() return 1455 end
env.C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.25, 0.1 end } end
env.C_Map.GetWorldPosFromMapPos = function(map, v)
    return 0, { GetXY = function() return map * 10 + v.x, v.y end }
end
ns.Training.WaypointToQuest({ 20, 13896, 0, quest = true })
check("of a quest several givers start, the nearest", placed[1] == "Quest 5677" and placed[2] == 1455)
spots[5676], spots[5677], spots[5678] = nil, nil, nil
placed = nil
ns.Training.WaypointToQuest({ 20, 13896, 0, quest = true })
check("none of them known says so", placed == nil and printed[#printed] == "Where this quest starts is not known.")
window:Hide()

-- Pet Abilities: a hunter's own row on the settings page, and a section under the spell lists.
local petsRow = declared.cards.onTheWay.rows[4]
check("the Pet Abilities row is the hunter's only", petsRow.key == "petAbilities" and petsRow.hidden())
env.UnitClass = function() return "Hunter", "HUNTER", 3 end
check("and shows for a hunter", not petsRow.hidden())
local pets = {}
for _, entry in ipairs(ns.TrainingPetAbilities) do pets[entry[2]] = true end
local function PetRows()
    local out = {}
    for _, f in ipairs(frames) do
        if rawget(f, "entry") and pets[f.entry[2]] and Visible(f) then out[#out + 1] = f end
    end
    return out
end
ns.OpenTrainingWindow()
check("off by default, the planner lists no pet abilities", #PetRows() == 0)
settings.petAbilities = true
for _, fn in ipairs(listeners) do fn("petAbilities") end
check("on, the section asks to open Beast Training once", Texts()["Open Beast Training once to check"])
check("and lists every ability while none is known", #PetRows() == #ns.TrainingPetAbilities)
menus = 0
ns.ContextMenu = function() menus = menus + 1 end
Click(PetRows()[1], "RightButton")
check("an ability has the skip menu", menus == 1)
ns.OpenTrainingWindow(12)
check("a level lists the pet abilities trained at it", #PetRows() == 2)
Click(window.back)
window.search:SetText("spell 24549")
check("and a search finds one by name", #PetRows() == 1)
window.search:SetText("")
settings.petAbilities = false
for _, fn in ipairs(listeners) do fn("petAbilities") end
check("off again, the section goes", #PetRows() == 0)
window:Hide()

-- Beasts: a hunter's tab of the pet abilities beasts teach, rank by rank, and a waypoint to each beast.
local abilities = ns.TrainingBeastAbilities
Load({ "NaowhForever_QoL/Interface/ScoutData.lua" }, env)
local ranked = {}
for _, chain in ipairs(ns.ScoutPetRanks) do
    for i = 1, #chain, 2 do ranked[chain[i]] = chain[i + 1] end
end
local shaped, teachers = true, 0
for _, ability in ipairs(abilities) do
    local last = 0
    for _, rank in ipairs(ability) do
        shaped = shaped and ranked[rank[1]] == rank[2] and rank[2] > last
        last = rank[2]
        for i = 3, #rank do
            local beast = rank[i]
            teachers = teachers + 1
            shaped = shaped and #beast == 7 and type(beast[2]) == "string" and beast[3] <= beast[4]
                and (beast[5] == 0 or beast[6] >= 0 and beast[6] <= 100 and beast[7] >= 0 and beast[7] <= 100)
            if i > 3 then shaped = shaped and rank[i - 1][3] <= beast[3] end
        end
    end
end
check("the data has each ability's ranks rising, as Scout ranks them, and beasts by level", #abilities > 0 and shaped
    and teachers > 0)
local beastsRow = declared.cards.onTheWay.rows[5]
check("the Beasts Tab row is the hunter's only, off by default", beastsRow.key == "beastAbilities"
    and not beastsRow.hidden() and not ns.Training.Settings.Get("beastAbilities"))
local function TabKeys()
    local keys = {}
    for _, b in ipairs(window.switch.buttons) do
        if b:IsShown() then keys[#keys + 1] = b.key end
    end
    return table.concat(keys, " ")
end
ns.OpenTrainingWindow()
check("off, the window has no Beasts tab", TabKeys() == "spells builds")
settings.beastAbilities = true
for _, fn in ipairs(listeners) do fn("beastAbilities") end
check("on, it has one", TabKeys() == "spells builds beasts")
local function Shown(field)
    local out = {}
    for _, f in ipairs(frames) do
        if rawget(f, field) ~= nil and Visible(f) then out[#out + 1] = f end
    end
    return out
end
env.C_Map.GetMapInfo = function(map) return { name = "Map " .. map } end
window.switch.onPick("beasts")
check("the Beasts tab hides the next visit, the road and the builds' controls", not window.hero:IsShown()
    and not window.road:IsShown() and not window.import:IsShown() and not window.search:IsShown())
check("it lists every ability, the first picked", #Shown("index") == #abilities and Shown("index")[1].picked)
local firstAbility = abilities[1]
local function BeastRows() return Shown("beast") end
check("it opens on the highest rank a beast at your level teaches, past a beast of unknown level (0)",
    firstAbility[7][3][3] == 0 and firstAbility[3][2] == 3 and firstAbility[4][3][3] > 20
    and #BeastRows() == #firstAbility[3] - 2 and BeastRows()[1].spell == firstAbility[3][1])
local target
for a, ability in ipairs(abilities) do
    for r, rank in ipairs(ability) do
        if not target and #rank > 3 and rank[3][5] > 0 then target = { a, r, rank } end
    end
end
for _, f in ipairs(Shown("index")) do
    if f.index == target[1] then Click(f) end
end
for _, f in ipairs(frames) do
    if rawget(f, "_onClick") and Visible(f) and f.label and f.label:GetText() == ("Rank %d"):format(target[3][2]) then
        Click(f)
    end
end
check("picking an ability and a rank lists the beasts that teach it", #BeastRows() == #target[3] - 2
    and BeastRows()[1].beast == target[3][3])
local beast = target[3][3]
local row = BeastRows()[1]
local tipText = Hover(row)
check("a beast's tooltip has its level, zone and the waypoint hint", tipText:find("Map " .. beast[5], 1, true)
    and tipText:find("Click for a waypoint.", 1, true))
placed = nil
Click(row)
check("and a click puts a waypoint on it", placed and placed[1] == beast[2] and placed[2] == beast[5]
    and placed[3] == beast[6] and placed[4] == beast[7])
settings.beastAbilities = false
for _, fn in ipairs(listeners) do fn("beastAbilities") end
check("off again, the tab goes and the window is back on Spells", TabKeys() == "spells builds"
    and window.hero:IsShown() and #BeastRows() == 0)
window:Hide()

print(("test-training-window: %d checks passed"):format(checks))
