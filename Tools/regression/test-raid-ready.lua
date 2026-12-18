-- Raid Ready and Smart Shopping with the live handlers and no game client.
local function noop() end
local function yes() return true end
local function identity(value) return value end
local entries = { { items = { 1, 2 }, need = 6, name = "Food" }, { item = 1, need = 2 }, { item = 3 } }
local bags, bank, prices = { 2, 1 }, { 0, 1 }, { 25, 12 }
local runs, active, combat, secret, window, timer, searched = 0, true, false, false
local frames, callbacks = {}, {}
local methods = {
    SetTexture = noop, GetWidth = function() return 620 end,
    SetWidth = noop, SetJustifyH = noop, SetTextColor = noop,
    SetWordWrap = noop, RegisterForClicks = noop, SetScale = noop, SetAllPoints = noop,
}
function methods:SetText(value) self.text = value end
function methods:GetText() return self.text end
function methods:RegisterEvent(event) self.events[event] = true end
methods.RegisterUnitEvent = methods.RegisterEvent
function methods:UnregisterAllEvents() self.events = {} end
function methods:SetScript(name, fn) self.scripts[name] = fn end
methods.HookScript = methods.SetScript
function methods:IsShown() return self.shown end
function methods:SetShown(on) self.shown = on end
function methods:Show() self.shown = true end
function methods:Hide()
    self.shown = false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:SetPoint(point, x, y, dx, dy)
    if point == "TOPLEFT" then self.top = -(dy or y or 0) end
end
function methods:SetHeight(height) self.height = height end
function methods:SetSize(_, height) self.height = height end
local function frame()
    return setmetatable({ scripts = {}, events = {}, backdrop = { Card = noop, Paint = noop } }, { __index = methods })
end
methods.CreateTexture = frame
local function create()
    frames[#frames + 1] = frame()
    return frames[#frames]
end
local colour = { r = 1, g = 1, b = 1 }
local target = "Onyxia's Lair"
bags[16309] = 1
local list = {
    TargetRaid = function() return target end,
    DetectedRole = function() return "caster" end,
    SetTargetRaid = function(name) target = name end,
    Profile = function() return { names = { "Fire" }, detected = 1, autoRole = "caster", role = "caster", mode = 2 } end,
    roles = { caster = "Caster" }, modes = { "Best Performance", "Balanced", "Budget" }, Group = noop, ItemGroup = noop,
    Need = function(e) return e.need or 1 end,
    Entries = function() return entries end,
    Items = function(e) return e.items or { e.item } end,
    Lists = function() return { { name = "Raid", entries = entries } }, 1 end,
    Mail = function() return { [2] = 1 } end,
    On = function() return active end,
}
local rt = {
    RaidList = list, Settings = { Get = yes, OnChange = noop },
    UI = { Label = frame, Button = frame, Choose = noop, PAD = 14, GAP = 6, BUTTON_HEIGHT = 24 },
    Listen = function(event, fn) callbacks[event] = fn end,
    Cooldowns = { Settings = function() return { interrupt = { enabled = true } } end,
        Interrupts = { Rotation = function() return { line = 2 } end }, Listen = noop },
}
local ns = {
    RaidTools = rt, L = identity, Font = frame, Button = frame, UIScale = noop,
    Solid = function(_, _, _, alpha)
        local texture = frame()
        if alpha == 0.09 then callbacks.card = texture end
        return texture
    end,
    THEME = { fg = colour, accent = colour, muted = colour }, OnApply = function(fn) callbacks.apply = fn end,
    Shared = {
        Items = { QualityColor = noop },
        Style = { WINDOW_HEADER = 52, WINDOW_FOOTER = 20, TIME_OK_RGB = colour, TIME_LOW_RGB = colour },
        Parts = { Coins = tostring, Window = function(_, height)
            window = frame()
            window.title, window.subtitle = frame(), frame()
            window.height = height
            window.GetHeight = function(self) return self.height end
            return window
        end, Tint = noop, Resizable = function(_, _, _, _, layout, refresh) callbacks.resize = function() layout(); refresh() end end, TitleBar = noop, FooterBrand = noop },
    },
    AuctionPrice = function(id) return prices[id] end,
    BiSEnchants = {}, BiS = { Enchants = { SLOTS = { [5] = true }, Enchantable = function() return true, 0 end } },
    BuffReminderData = { RAID = { { key = "wild", name = "Wild", spells = { 5 } } } },
    Discovery = { Attune = { Have = noop } }, Attunements = { list = { { raid = true, dungeon = "MC", quest = 1 } } },
    Market = { PanelsOn = yes, Window = { Covering = yes } },
    MarketSearchItem = function(id) searched = id end,
}
local env = setmetatable({
    NaowhForever = ns, IsInGroup = yes, CreateFrame = create, InCombatLockdown = function() return combat end,
    C_Timer = { After = function(_, fn) assert(not timer); timer = fn end },
    C_Item = {
        GetItemCount = function(id, all)
            runs = runs + 1
            return (bags[id] or 0) + (all and bank[id] or 0)
        end,
        GetItemIconByID = identity,
        GetItemNameByID = function(id) return "Item " .. id end,
    },
    C_Secrets = { ShouldAurasBeSecret = function() return secret end },
    C_UnitAuras = { GetPlayerAuraBySpellID = function() assert(not secret); return {} end },
    C_QuestLog = { IsQuestFlaggedCompleted = yes }, UnitClass = function() return "Mage", "MAGE" end,
    GetInventoryItemDurability = function() return 61, 100 end,
    GetInventoryItemID = function(_, slot) if slot ~= 1 then return slot end end,
    GetInventoryItemLink = function() return "item:100" end,
    wipe = function(t) for key in pairs(t) do t[key] = nil end end,
}, { __index = _G })
env._G = env
for _, file in ipairs({ "Data/Raids", "RaidReady", "UI/RaidReady" }) do
    setfenv(assert(loadfile("NaowhForever_RaidTools/" .. file .. ".lua")), env)()
end
local ready = rt.Ready
local plan = ready.Plan(entries, list.Mail(), nil, nil, nil, true)
assert(#plan.supplies == #entries and plan.supplies[1] == plan.lines[1])
assert(runs == 6 and plan.packed == 1 and plan.total == 36 and plan.unknown == 1)
local line = plan.lines[1]
assert(line.bags == 1 and line.bank == 1 and line.mail == 1 and line.buy == 3 and line.id == 2)
assert(ready.Plan(entries, nil, { [entries[1]] = 1 }).total == 100)
assert(ready.Plan({}).count == 0)
local checks = ready.Checks(plan)
assert(checks[2].value == "Head" and checks[3].value == "61%" and checks[4].value == "Chest")
assert(checks[5].ok and checks[6].value == "Group 2" and checks[7].ok)
secret = true
assert(ready.Checks(plan)[5].value == "Unavailable")
local nextPage, purchase, nextSearch, toList
ns.Market.Purchase = { OnBought = function(fn) purchase = fn end }
ns.Button = function(_, text, _, _, click)
    if text == ">" then nextPage = click end
    if text == "Search next" then nextSearch = click end
    if text == "Add to Shopping List" then toList = click end
    local b = frame()
    b.GetWidth = function() return 140 end
    b.label = frame()
    if text == "Balanced" then callbacks.mode = b end
    if text == "Select raid" then callbacks.menu = click end
    if text == "Passed checks" then callbacks.passed = click end
    if text == ">" then callbacks.next = b end
    return b
end
local readyMetrics, header = {}, nil
ns.Font = function(_, size)
    local label = frame()
    if size == 15 then readyMetrics[#readyMetrics + 1] = label end
    return label
end
rt.UI.Label = function()
    local label = frame()
    header = header or label
    return label
end
ns.OpenRaidReady(false)
assert(readyMetrics[1].text == "33%" and readyMetrics[2].text == "2" and readyMetrics[4].text == "1")
assert(header.text == "Needs attention" and frames[1].value.text == "Smart Shopping >")
local opened
ns.OpenOptionsWindow = function(path) opened = path end
frames[5].scripts.OnClick(frames[5])
assert(opened == "Crafting & Market > Enchanting")
local choices = {}
ns.DropdownMenu = function(_, build)
    build({ CreateTitle = noop, CreateRadio = function(_, label, _, choose) choices[label] = choose end })
end
callbacks.menu()
choices.General()
assert(target == nil and readyMetrics[1].text == "0%" and not frames[7].shown)
assert(not choices["Molten Core"] and choices["The Barrow Deeps"] and choices["Hyjal Summit"])
local onyxia = choices["Onyxia's Lair"]
onyxia()
assert(target == "Onyxia's Lair" and frames[7].title.text == target)
callbacks.passed()
assert(not frames[6].shown and readyMetrics[1].text == "33%")
callbacks.passed()
onyxia()
window.height = 400
callbacks.resize()
assert(callbacks.next.shown)
nextPage()
frames[1].scripts.OnClick(frames[1])
assert(window.events.UNIT_AURA, "an attunement on the next page must not open shopping")
window.height = 634
callbacks.resize()
ns.OpenRaidReady(false)
assert(window.events.UNIT_AURA)
local beforeAura = runs
window.scripts.OnEvent(window, "UNIT_AURA", "player")
local update = timer
timer = nil
update()
assert(runs == beforeAura and frames[3].detail.text == "Unavailable")
frames[1].scripts.OnClick(frames[1])
assert(not window.events.UNIT_AURA and frames[1].title.text == "Buy 3  Item 2")
local card = callbacks.card
assert(card.top >= callbacks.mode.top + 24 + 6 and card.top + card.height < frames[1].top - 5)
local originalHeight = window.height
for id = 4, 10 do entries[#entries + 1] = { item = id } end
window.height = 634
callbacks.resize()
assert(frames[9].shown and not callbacks.next.shown, "nine items fit the saved 634-high window")
assert(frames[9].top + frames[9].height <= 634 - 20 - 14 - 24 - 6, "no footer overlap")
window.height = 500
callbacks.resize()
assert(callbacks.next.shown and not frames[9].shown, "short windows still paginate")
window.height = originalHeight
for i = #entries, 4, -1 do entries[i] = nil end
callbacks.resize()
frames[1].scripts.OnClick(frames[1])
assert(searched == 2 and ns.RaidShoppingWanted(2) == 3)
searched = nil
nextSearch()
assert(searched == 2 and not ns.RaidShoppingWanted(1))
do
    local listed, shoppingOpened, said = {}, 0
    rt.Print = function(text) said = text end
    ns.Professions = { Settings = { Get = yes }, Shopping = { Have = function() return { [2] = 1 } end,
        SetItem = function(id, count) listed[id] = count end } }
    ns.OpenShoppingList = function() shoppingOpened = shoppingOpened + 1 end
    toList()
    assert(listed[2] == 4 and listed[3] == 1 and listed[1] == nil and shoppingOpened == 1,
        "Add to Shopping List sets what is left to buy, on top of what the list already bought")
    assert(said == "Put 2 items on the Shopping List.")
    toList()
    assert(listed[2] == 4 and shoppingOpened == 2, "pressing it again does not double the counts")
    prices[1] = 5
    toList()
    assert(listed[1] == 3 and listed[2] == 0 and listed[3] == 1,
        "when a cheaper item is picked, the one put on the list before is taken off")
    prices[1] = 25
    ns.Professions, ns.OpenShoppingList, rt.Print = nil, nil, nil
end
local function fire(event, id) window.scripts.OnEvent(window, event, id, true) end
local function flush() local fn = timer; timer = nil; fn() end
local requested, cached
env.C_Item.RequestLoadItemDataByID = function(id) requested = id end
env.C_Item.GetItemNameByID = function(id)
    if id ~= 2 then return "Item " .. id end
    return cached
end
fire("BAG_UPDATE_DELAYED")
flush()
assert(requested == 2 and frames[1].title.text == "Buy 3  Food")
fire("ITEM_DATA_LOAD_RESULT", 2)
assert(not timer)
cached = "Fresh food"
fire("GET_ITEM_INFO_RECEIVED", 2)
flush()
assert(frames[1].title.text == "Buy 3  Fresh food")
fire("GET_ITEM_INFO_RECEIVED", 999)
assert(not timer)
for _ = 1, 100 do fire("BAG_UPDATE_DELAYED") end
local before = runs
flush()
assert(runs == before + 6)
combat = true
fire("PLAYER_REGEN_DISABLED")
flush()
assert(not frames[1].shown and runs == before + 6)
combat = false
fire("PLAYER_REGEN_ENABLED")
flush()
assert(frames[1].shown)
purchase(2, 2)
flush()
assert(ns.RaidShoppingWanted(2) == 1 and frames[1].line.transit == 2)
purchase(2, 1)
flush()
assert(not ns.RaidShoppingWanted(2) and frames[2].line.transit == 3 and frames[2].line.buy == 0)
bags[2] = 3
fire("BAG_UPDATE_DELAYED")
flush()
assert(frames[2].line.transit == 1 and frames[2].line.buy == 0)
bags[2] = 4
fire("BAG_UPDATE_DELAYED")
flush()
assert(frames[2].line.transit == 0 and frames[2].line.buy == 0)
bags[2] = 1
fire("BAG_UPDATE_DELAYED")
flush()
assert(frames[1].line.buy == 3)
local itemID, durability = env.GetInventoryItemID, env.GetInventoryItemDurability
env.GetInventoryItemID = function(_, slot) return slot end
env.GetInventoryItemDurability = function() return 100, 100 end
ns.BiS.Enchants.Enchantable = function() return true, 1 end
bags[1], bags[3] = 8, 1
ns.OpenRaidReady(false)
assert(header.text == "Checks incomplete" and readyMetrics[4].text == "1")
nextPage()
secret = false
local scans = runs
fire("UNIT_AURA")
flush()
assert(header.text == "Ready to Raid" and readyMetrics[1].text == "100%" and readyMetrics[3].text == "3/3")
env.C_UnitAuras.GetPlayerAuraBySpellID = noop
fire("UNIT_AURA")
flush()
assert(header.text == "Needs attention" and readyMetrics[1].text == "80%" and runs == scans)
ns.OpenRaidReady(false)
assert(frames[1].title.text == "Raid buffs" and frames[1].detail.text == "Wild")
frames[1].scripts.OnClick(frames[1])
assert(opened == "Buffs & Consumables > Buff Reminders")
env.IsInGroup = noop
fire("GROUP_ROSTER_UPDATE")
flush()
assert(header.text == "Ready to Raid" and frames[1].detail.text == "Awaiting group")
local function assess()
    return ready.Assess(ready.Checks(ready.Plan(entries, nil, nil, true)))
end
rt.Cooldowns.Interrupts.Rotation = noop
for _, percent in ipairs({ 49, 50, 80, 81, 98 }) do
    env.GetInventoryItemDurability = function() return percent, 100 end
    local ordered, score = assess()
    assert(score.complete == (percent >= 50) and score.warnings == ((percent >= 50 and percent <= 80) and 1 or 0))
    if percent < 50 then assert(ordered[1].name == "Lowest durability") end
end
-- Reproduce a solo character with missing supplies, 98% durability and one attunement.
bags[3] = nil
ns.BiS.Enchants.Enchantable = function() return true, 0 end
bags[16309] = nil
local discovery = ns.Discovery
ns.Discovery = nil
for _, name in ipairs({ "General", "Hyjal Summit", "The Barrow Deeps" }) do
    choices[name]()
    assert(readyMetrics[1].text == "67%" and readyMetrics[4].text == "0" and not frames[7].shown)
end
onyxia()
assert(readyMetrics[1].text == "50%")
bank[16309] = 1
bags[3] = 1
local ordered, blocked = assess()
assert(not blocked.complete and blocked.missing == 1 and ordered[1].value:find("bank"))
bags[16309] = 1
bank[16309] = nil
onyxia()
assert(header.text == "Ready to Raid")
bags[3] = nil
onyxia()
assert(readyMetrics[1].text == "75%")
bags[3] = 1
ns.Discovery = discovery
env.IsInGroup = yes
ns.BuffReminderData.RAID = { { key = "intellect", name = "Intellect", spells = { 1 }, skip = { ROGUE = true } } }
assert(ready.BuffCheck("tank").severity == "recommended" and ready.BuffCheck("caster").severity == "required")
env.UnitClass = function() return "Rogue", "ROGUE" end
assert(ready.BuffCheck("agility").ok)
env.C_UnitAuras.GetPlayerAuraBySpellID = yes
local source = entries
entries = {}
list.Show = function() opened = "list" end
callbacks.RaidListChanged()
assert(header.text == "Needs attention" and frames[1].value.text == "Raid List >")
frames[1].scripts.OnClick(frames[1])
assert(opened == "list")
entries = source
env.GetInventoryItemID, env.GetInventoryItemDurability = itemID, durability
bags[1], bags[3] = 2, nil
fire("BAG_UPDATE_DELAYED")
active = false
callbacks.apply()
assert(not window.shown and not next(window.events))
before = runs
flush()
assert(runs == before)
print("PASS Raid Ready, shopping, Market and event lifecycle")

-- Exercise the actual optimizer, shopping window and named-list callbacks together.
local talent, saved = 3, { raidLists = {} }
local confirmation, supplies
local buttons, comparisons, message, prompt, dialog, metrics = {}, {}
local button = ns.Button
ns.Button = function(parent, label, w, h, click)
    local b = button(parent, label, w, h, click)
    b.click = click
    buttons[label] = b
    return b
end
function methods:SetEnabled(value) self.enabled = value end
methods.SetNormalTexture, methods.SetHighlightTexture, methods.SetVertexColor, methods.EnableMouse = noop, noop, noop, noop
function methods:SetAlpha(value) self.alpha = value end
ns.PrimaryButton = function(b) b.primary = true end
ns.MEDIA = "Media/"
ns.THEME.accent = colour
ns.Color = function(c, amount) return (c.r > c.g and "red " or "green ") .. amount end
local tip = {}
function tip:SetOwner(cell) self.owner = cell end
function tip:IsOwned(cell) return self.owner == cell end
function tip:SetItemByID(id) self.id = id end
function tip:Hide() self.owner = nil end
tip.Show = noop
env.GameTooltip = tip
env.hooksecurefunc = noop
env.UnitClass = function() return "Paladin", "PALADIN" end
env.UnitLevel = function() return 60 end
env.UnitGroupRolesAssigned = function() return "NONE" end
env.C_Item.GetItemInfoInstant = function() return 77, nil, nil, nil, nil, 2, 5 end
env.C_Item.GetItemInfo = function() return "Test", nil, nil, 1, 55 end
ns.AuctionPrice = function(id) return id end
ns.UsesMana, rt.On = yes, yes
ns.CharKey = function() return "Player" end
rt.TalentTree = function() return talent end
rt.Data = function() return saved end
rt.Fire = function(key) callbacks[key]() end
rt.Print = function(value) message = value end
ns.PromptText = function(_, _, _, accept) prompt = accept end
ns.Shared.Decode = { Text = identity }
ns.Shared.Style.CONTENT_INSET = 14
ns.Shared.View = { NewKinds = function() return {} end }
function ns.Shared.View.Report(_, _, _, _, draw, actions, kinds)
    local view = { Clear = function() comparisons, supplies, confirmation = {}, {}, nil end, Fit = noop, Note = noop, Section = noop }
    function view:Add(kind, ...)
        if kind == "metrics" then metrics = { ... }; return end
        local row = kinds[kind].New(self)
        kinds[kind].Set(row, ...)
        if kind == "success" then confirmation = row; return end
        if kind == "supplies" then supplies[#supplies + 1] = row; return end
        comparisons[#comparisons + 1] = row
    end
    view.Redraw = draw
    dialog = frame()
    dialog.subtitle = frame()
    dialog.cancel = actions[1][2]
    function dialog:Present() self:Show(); draw(view) end
    dialog.Update = dialog.Present
    return dialog
end
for _, file in ipairs({ "RaidList", "RaidReady", "UI/RaidReady" }) do
    setfenv(assert(loadfile("NaowhForever_RaidTools/" .. file .. ".lua")), env)()
end
local real = rt.RaidList
real.SetTargetRaid("Molten Core")
assert(real.TargetRaid() == nil and saved.raidLists.Player.targetRaid == nil)
real.SetTargetRaid("Hyjal Summit")
assert(real.TargetRaid() == "Hyjal Summit" and saved.raidLists.Player.targetRaid == "Hyjal Summit")
real.SetTargetRaid(nil)
local original = real.Entries()
original[7].need = 4
original[#original + 1] = { item = 888, need = 6 }
talent = 2
ns.OpenRaidReady(true)
local optimize = buttons["Optimize for My Spec"]
assert(optimize.shown)
optimize.click()
local save = buttons["Save new list"]
assert(dialog.shown and save.enabled and save.primary and #comparisons == 3)
local function Toggle(i)
    local toggle = comparisons[i].toggle
    toggle.scripts.OnClick(toggle)
end
for i = 1, 2 do
    local cell = comparisons[1][i]
    cell.scripts.OnEnter(cell)
    assert(tip.owner == cell and tip.id and tip.id == cell.itemID)
    cell.scripts.OnLeave(cell)
    assert(not tip.owner)
end
local fullCost = metrics[4]
assert(comparisons[1].reason.text:find("health") and comparisons[1].toggle.tick.shown)
Toggle(1)
assert(not comparisons[1].toggle.tick.shown and metrics[4] ~= fullCost)
dialog:Update()
assert(not comparisons[1].toggle.tick.shown)
Toggle(2)
Toggle(3)
assert(not save.enabled and metrics[2] == metrics[4])
Toggle(1)
Toggle(2)
Toggle(3)
assert(metrics[4] == fullCost and save.enabled)
assert(comparisons[1][1][1].text == "4 x Strength Elixir" and comparisons[1][2][1].text == "4 x Health Elixir")
assert(metrics[2] ~= metrics[4] and metrics[5] ~= "Unpriced lines")
local priced = ns.AuctionPrice
ns.AuctionPrice = function(id) return real.ItemGroup(id) == "health" and 100 or 1 end
dialog:Update()
assert(metrics[6]:find("red"))
ns.AuctionPrice = function(id) return real.ItemGroup(id) == "strength" and 100 or 1 end
dialog:Update()
assert(metrics[6]:find("green"))
ns.AuctionPrice = noop
dialog:Update()
assert(metrics[5] == "Unpriced lines" and metrics[6] == "12 / 12", "avoid reporting savings on unknown costs")
ns.AuctionPrice = priced
dialog:Update()
dialog.cancel()
assert(not dialog.shown and #real.Lists() == 1 and real.Entries() == original)
optimize.click()
Toggle(2)
save.click()
prompt("raid night")
assert(message and #real.Lists() == 1 and dialog.shown)
prompt("Tank")
local copy = real.Entries()
assert(#real.Lists() == 2 and copy ~= original and not dialog.shown)
assert(copy[7].need == 4 and copy[7].name == "Health Elixir")
assert(copy[9].name == "Attack Power Elixir" and copy[9] ~= original[9])
assert(copy[#copy].item == 888 and copy[#copy].need == 6)
assert(original[7].name == "Strength Elixir" and original[7].need == 4)
assert(copy[1] ~= original[1] and copy[1].items ~= original[1].items)
optimize.click()
assert(#comparisons == 1 and save.enabled)
save.click()
prompt("Tank complete")
optimize.click()
assert(#comparisons == 0 and not save.enabled and not save.shown)
assert(confirmation and #supplies == 6 and metrics[1] == "Packed" and metrics[2] == "0/12")
assert(supplies[6][2].itemID == 888)
bags[888] = 6
dialog:Update()
assert(metrics[2] == "1/12" and supplies[6][2].detail.text:find("packed"))
bags[888] = nil
ns.AuctionPrice = noop
dialog:Update()
assert(metrics[5] == "Priced subtotal")
ns.AuctionPrice = priced
local tail = table.remove(real.Entries())
dialog:Update()
assert(#supplies == 6 and not supplies[6][2].shown)
table.insert(real.Entries(), tail)
dialog.cancel()
real.Pick(1)
optimize.click()
assert(save.shown and not confirmation and #comparisons == 3)
dialog.cancel()
local custom = { { item = 250335, need = 4 }, { name = "Food picks", items = { 852, 853 }, need = 8 } }
local proposed = real.Optimize(custom, real.Profile())
local excluded = {}
for i = 1, #proposed.changes do excluded[i] = true end
local additions = real.Optimize(custom, real.Profile(), excluded)
assert(additions.selected == 0 and #additions.entries == #custom)
local caster = { role = "caster", tree = 1 }
local rearranged = real.Optimize(original, caster)
local reject = {}
for i, change in ipairs(rearranged.changes) do
    if not change.new then reject[i] = true end
end
assert(next(reject))
local retained = real.Optimize(original, caster, reject)
assert(#retained.entries > #rearranged.entries)
local health = 0
for _, entry in ipairs(proposed.entries) do
    if real.Group(entry) == "health" or entry.item == 250335 then health = health + 1 end
end
assert(health == 1 and proposed.entries[2].items[2] == 853 and proposed.entries[2].need == 8)
assert(proposed.entries[2].items ~= custom[2].items)
optimize.click()
save.click()
talent = 1
prompt("Stale")
assert(#real.Lists() == 3 and dialog.shown)
dialog.cancel()
talent = 2
for i = 4, 10 do real.New("Extra " .. i, {}) end
real.Pick(1)
optimize.click()
assert(not save.enabled and #real.Lists() == 10)
print("PASS spec optimization preview, copy, cancellation, capacity and stale choices")
