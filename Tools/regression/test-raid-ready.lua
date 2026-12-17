-- Raid Ready and Smart Shopping with the live handlers and no game client.
local function noop() end
local function yes() return true end
local function identity(value) return value end
local entries = { { items = { 1, 2 }, need = 6, name = "Food" }, { item = 1, need = 2 }, { item = 3 } }
local bags, bank, prices = { 2, 1 }, { 0, 1 }, { 25, 12 }
local runs, active, combat, secret, window, timer, searched = 0, true, false, false
local frames, callbacks = {}, {}
local methods = {
    SetPoint = noop, SetSize = noop, SetWidth = noop, SetJustifyH = noop, SetTextColor = noop,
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
local function frame()
    return setmetatable({ scripts = {}, events = {}, backdrop = { Card = noop, Paint = noop } }, { __index = methods })
end
local function create()
    frames[#frames + 1] = frame()
    return frames[#frames]
end
local colour = { r = 1, g = 1, b = 1 }
local list = {
    Need = function(e) return e.need or 1 end,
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
    RaidTools = rt, L = identity, Font = frame, Solid = frame, Button = frame, UIScale = noop,
    THEME = { fg = colour }, OnApply = function(fn) callbacks.apply = fn end,
    Shared = {
        Style = { WINDOW_HEADER = 40, WINDOW_FOOTER = 24, TIME_OK_RGB = colour, TIME_LOW_RGB = colour },
        Parts = { Coins = tostring, Window = function() window = frame(); return window end,
            TitleBar = noop, FooterBrand = noop },
    },
    AuctionPrice = function(id) return prices[id] end,
    BiSEnchants = {}, BiS = { Enchants = { SLOTS = { [5] = true }, Enchantable = function() return true, 0 end } },
    BuffReminderData = { RAID = { { key = "wild", name = "Wild", spells = { 5 } } } },
    Discovery = { Attune = { Have = noop } }, Attunements = { list = { { raid = true, dungeon = "MC", quest = 1 } } },
    Market = { PanelsOn = yes, Window = { Covering = yes } },
    MarketSearchItem = function(id) searched = id end,
}
local env = setmetatable({
    NaowhForever = ns, CreateFrame = create, InCombatLockdown = function() return combat end,
    C_Timer = { After = function(_, fn) assert(not timer); timer = fn end },
    C_Item = {
        GetItemCount = function(id, all)
            runs = runs + 1
            return (bags[id] or 0) + (all and bank[id] or 0)
        end,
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
for _, file in ipairs({ "RaidReady", "UI/RaidReady" }) do
    setfenv(assert(loadfile("NaowhForever_RaidTools/" .. file .. ".lua")), env)()
end
local ready = rt.Ready
local plan = ready.Plan(entries, list.Mail())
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
local nextPage, toList
ns.Button = function(_, text, _, _, click)
    if text == ">" then nextPage = click end
    if text == "Add to Shopping List" then toList = click end
    return frame()
end
for i = 2, 5 do ns.Attunements.list[i] = { raid = true, dungeon = "Raid " .. i, quest = i } end
ns.OpenRaidReady(false)
nextPage()
frames[1].scripts.OnClick(frames[1])
assert(window.events.UNIT_AURA, "an attunement on the next page must not open shopping")
ns.OpenRaidReady(false)
assert(window.events.UNIT_AURA)
local beforeAura = runs
window.scripts.OnEvent(window, "UNIT_AURA", "player")
local update = timer
timer = nil
update()
assert(runs == beforeAura and frames[5].value.text == "Unavailable")
frames[1].scripts.OnClick(frames[1])
assert(not window.events.UNIT_AURA and frames[1].title.text == "Buy 3  Item 2")
frames[1].scripts.OnClick(frames[1])
assert(searched == 2)
local listed, opened, said = {}, 0
rt.Print = function(text) said = text end
ns.Professions = { Settings = { Get = yes }, Shopping = { Have = function() return { [2] = 1 } end,
    SetItem = function(id, count) listed[id] = count end } }
ns.OpenShoppingList = function() opened = opened + 1 end
toList()
assert(listed[2] == 4 and listed[3] == 1 and listed[1] == nil and opened == 1,
    "Add to Shopping List sets what is left to buy, on top of what the list already bought")
assert(said == "Put 2 items on the Shopping List.")
toList()
assert(listed[2] == 4 and opened == 2, "pressing it again does not double the counts")
prices[1] = 5
toList()
assert(listed[1] == 3 and listed[2] == 0 and listed[3] == 1,
    "when a cheaper item is picked, the one put on the list before is taken off")
prices[1] = 25
ns.Professions, ns.OpenShoppingList, rt.Print = nil, nil, nil
local function fire(event, id) window.scripts.OnEvent(window, event, id, true) end
local function flush() local fn = timer; timer = nil; fn() end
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
fire("BAG_UPDATE_DELAYED")
active = false
callbacks.apply()
assert(not window.shown and not next(window.events))
before = runs
flush()
assert(runs == before)
print("PASS Raid Ready, shopping, Market and event lifecycle")
