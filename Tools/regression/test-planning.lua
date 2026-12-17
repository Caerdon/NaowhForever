-- Planning windows, search, account preferences and notification lifecycle with no client.
local function noop() end
local function yes() return true end
local function identity(x) return x end
local account, events, timers, output, buttons = {}, {}, {}, {}, {}
local apply, tooltip, listener, combat, low, shown, scans = nil, nil, nil, false, true, 0, 0
local function frame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(e) self.events[e] = true end
    f.RegisterUnitEvent = f.RegisterEvent
    function f:UnregisterEvent(e) self.events[e] = nil end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetScript(k, callback) self.scripts[k] = callback end
    f.HookScript = f.SetScript
    function f:Hide() self.visible = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function f:IsShown() return self.visible end
    return f
end
local function line(_, text) output[#output + 1] = text end
local function Add(self, kind, text, meta, source, action, third, value)
    if kind == "upgrade" then
        line(self, text.id)
        line(self, meta)
        line(self, source)
        line(self, action)
        return
    end
    line(self, text)
    if kind == "metrics" then
        line(self, meta); line(self, source); line(self, action); line(self, third); line(self, value)
    end
    if kind == "check" then line(self, meta) end
    if kind == "item" then line(self, meta) end
end
local toggles, links = {}, {}
local function Toggle(self, name, count, _, fn)
    line(self, name)
    toggles[name] = { count, fn }
end
local function Link(self, name, label, fn)
    line(self, name)
    links[label] = fn
end
local view = { Add = Add, Space = noop, SectionToggle = Toggle, Section = line, SectionLink = Link, Note = line, Clear = function() output = {} end, Fit = noop }
local function report(key, _, _, _, draw, actions)
    local win = frame()
    events[key], buttons[key] = win, actions
    function win:Update() if self.visible then draw(view) end end
    function win:Present()
        self.visible = true
        self.scripts.OnShow(self)
        view.Redraw = draw
        draw(view)
    end
    return win
end
local ns = {
    AccountSettings = function() return account end, OnApply = function(fn) apply = fn end,
    L = identity, Lower = string.lower, Color = function(_, x) return x end, Print = noop,
    Options = { Windows = function() return {} end }, UI = { RefreshPage = noop, Search = {
        Collect = function() return {} end, Find = function() return { { label = "Test settings", page = "Settings" } } end,
    } },
    Shared = { Items = { Name = tostring, SlotsFor = yes }, View = { Report = report, NewKinds = function() return {} end },
        Parts = { Coins = tostring, Toast = frame, FillToast = noop,
            ShowToast = function(f) shown = shown + 1; f.visible = true end } },
}
local env = setmetatable({
    NaowhForever = ns, InCombatLockdown = function() return combat end,
    CreateFrame = function() listener = frame(); return listener end, issecretvalue = function(x) return x == 99 end,
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end },
    BACKPACK_CONTAINER = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 0,
    C_Container = { GetContainerNumSlots = function() return 1 end, GetContainerItemID = function() return 12 end },
    C_Item = { IsItemDataCachedByID = yes, GetItemNameByID = function(id) return "Test item " .. id end },
    Enum = { TooltipDataType = { Item = 1 } },
    TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) assert(not tooltip); tooltip = fn end },
    GetInventoryItemDurability = function() scans = scans + 1; return low and 1 or 100, 100 end,
    time = function() return 800000 end, UnitGUID = function() return "A" end, UnitName = function() return "Test" end,
    UnitLevel = function() return 60 end, IsInRaid = yes, GetMoney = function() return 3 end,
    C_DateAndTime = { GetSecondsUntilWeeklyReset = function() return 200 end },
}, { __index = _G })
env._G = env
for _, path in ipairs({ "Features", "Options/Planning", "Options/PlanningReports", "Options/Progression", "Options/Activities", "Options/UniversalSearch" }) do
    setfenv(assert(loadfile("Core/" .. path .. ".lua")), env)()
end
local P = ns.Planning
apply()
assert(not listener and not tooltip and not next(events) and #timers == 0)
P.Set("smartAlerts", true)
for _ = 1, 100 do listener.scripts.OnEvent(listener, "BAG_UPDATE_DELAYED") end
assert(#timers == 1)
table.remove(timers, 1)()
assert(shown == 1 and scans == 1)
listener.scripts.OnEvent(listener, "UPDATE_INVENTORY_DURABILITY")
table.remove(timers, 1)()
assert(shown == 1)
combat = true
listener.scripts.OnEvent(listener, "PLAYER_REGEN_DISABLED")
assert(not P.Suggest() and not P.Command("unknown"))
P.Command("gold")
assert(not next(events))
combat, low = false, false
P.Set("smartAlerts", false)
assert(not next(listener.events))
P.Set("recentWindows", true)
for _, name in ipairs({ "a", "b", "c", "d", "c" }) do P.Record(name) end
assert(table.concat(account.recentLaunches) == "cdb")
P.Set("recentWindows", false)
assert(not account.recentLaunches)
for _, cmd in ipairs({ "weekly", "center", "optimize", "gold", "analytics" }) do
    assert(P.Command(cmd) and #output > 0)
end
local chars = { { name = "Test", guid = "A", realm = "One", ilvl = 50, money = 80,
    locksAt = 799999, locks = { { name = "MC", expires = 800005 }, { expires = 10 } },
    cooldowns = { { ready = 20, name = "Craft" } } }, { name = "Other", realm = "Two", ilvl = 40 } }
ns.Characters = { List = function() return chars end, On = yes }
local data = P.Account(chars, env.time())
assert(data.locks == 1 and data.ready == 1 and data.gold == 80 and data.unknown == 1 and data.levels == 90)
assert(select(2, P.Suggest()) == "OpenAltDashboard")
local d = { name = "Test dungeon", wings = { { bosses = { { name = "Test boss", loot = { 1, 2 } } } } } }
local upgrades = { { dungeon = d, chance = 25, seconds = 3600, gain = 4, id = 1 },
    { dungeon = d, chance = 10, gain = 10, id = 2 }, { dungeon = d, owned = true }, { dungeon = d, required = 65 },
    { dungeon = { raid = 40 } } }
for i = 3, 5 do upgrades[i].id, upgrades[i].gain = i, i end
upgrades[5].dungeon.name = "Test raid"
upgrades[6] = { id = 6, gain = 6, source = "Crafted" }
local routes = P.Routes(upgrades)
assert(#routes == 1 and routes[1].gain == 14 and routes[1].expected == 2 and routes[1].score == 4)
ns.BiS = { On = yes, Lists = { List = function() return { slots = {} } end },
    PlanUpgrades = function(_, _, missing) assert(missing == false) return upgrades end, Rankings = { Had = function() return 1, 2 end } }
ns.Journal = { Settings = { Get = yes }, Dungeons = function() return { d } end }
ns.Professions = { On = yes, Learnable = { Name = function() return "Test recipe" end },
    RecipeReagents = { [5] = { 3, 2 } }, ReagentUses = { Example = function() return 1, "Test recipe" end } }
ns.RecipeData = { { recipes = { { spell = 5, item = 8 } } } }
ns.Market = { Ledger = { On = yes, Characters = identity, Summary = function()
    return { sales = 10, purchases = 2, earned = 10, spent = 12 }
end } }
P.Command("search", "test")
local text = table.concat(output, " ")
for _, part in ipairs({ "Test recipe", "Test boss", "Test settings", "Test dungeon", "Test item 1", "Test item 12", "2 x 3" }) do
    assert(text:find(part, 1, true), part)
end
ns.Shared.Items.SlotName = tostring
ns.BiS.Rankings.Place = identity
ns.BiS.Sources = { Of = function() return "wowhead" end, Hint = tostring }
for i, row in ipairs(upgrades) do row.slot, row.source = i, row.source or "Test source" end
P.Command("optimize")
assert(table.concat(output):find("Test dungeon", 1, true))
buttons.dungeonOptimizer[3][2]()
assert(table.concat(output):find("4.00% per hour", 1, true))
upgrades = { upgrades[3], upgrades[4], upgrades[5], upgrades[6] }
P.Command("optimize")
for _, part in ipairs({ "0/4 upgrades", "Already owned", "Requires level 65", "Raid drop", "Test raid", "Crafted" }) do
    assert(table.concat(output):find(part, 1, true), part)
end
ns.RaidTools = { RaidList = { On = yes } }
local cache = { plan = { count = 11, packed = 2 } }
assert(select(3, P.Suggest(false, cache)) == true)
assert(P.Suggest(true, cache):find("2/11", 1, true))
ns.RaidTools = nil
P.Command("center")
assert(table.concat(output):find("1/2 owned", 1, true))
P.Command("weekly")
assert(table.concat(output):find("MC", 1, true))
P.Command("gold")
assert(table.concat(output):find("-2", 1, true))
P.Command("analytics")
assert(table.concat(output):find("45.0", 1, true))
local win = events.accountStats
assert(win.events.PLAYER_REGEN_DISABLED)
win.scripts.OnEvent(win)
assert(not next(win.events))
P.Set("lootInsights", true)
local tip = { IsForbidden = function() return false end, AddLine = line }
output = {}
tooltip(tip, { id = 99 })
assert(#output == 0)
tooltip(tip, { id = 1 })
assert(#output == 1)
P.Set("lootInsights", false)
tooltip(tip, { id = 1 })
assert(#output == 1)
-- Keep shared PvP rewards on the player's side, even when the vendor text is ambiguous.
env.UnitFactionGroup = function() return "Alliance" end
local vendor = { id = 730, name = "Guard", side = "Alliance", quartermaster = { name = "Correct vendor" },
    tiers = { { standing = 8, items = { 19325 } } } }
local other = { id = 729, side = "Horde", tiers = vendor.tiers }
ns.Journal.Factions = function(tab) return tab == "pvp" and { other, vendor } or {} end
ns.Journal.Reputation = { Standing = function() return 7, 12000, 21000 end, Label = tostring,
    EXALTED = 8, ToGo = function() return 9000, true end, ToGoText = tostring }
ns.Shared.Items.Refused = noop
ns.BiS.Lists.List = function() return { slots = { [11] = 19325, [2] = 21, [3] = 22, [4] = 23 } } end
ns.Shared.Items.WornID = function() return 42 end
ns.Discovery = { Attune = { Unavailable = function(entry) return entry.unavailable end, Steps = function() return { 1, 2 } end, Finished = noop, Next = function() return 2 end,
    At = function() return 2 end, Name = function() return "Next step" end, Where = function() return "Near inn" end, Note = noop } }
ns.Attunements = { list = { { dungeon = "Raid", raid = true }, { dungeon = "Molten Core", raid = true, unavailable = true } } }
ns.Completo = { Quests = { Spot = noop } }
assert(#P.Chains() == 1 and P.Chains()[1].name == "Raid")
upgrades = { { id = 19325, slot = 11, gain = 8, source = "Wrong vendor" },
    { id = 21, slot = 2, gain = 5, source = "Raid", dungeon = { raid = true, name = "MC" } },
    { id = 22, slot = 3, gain = 4, source = "World drop" },
    { id = 23, slot = 4, gain = 1, source = "Crafted", owned = true } }
local function CheckReport(cmd, ...)
    assert(P.Command(cmd))
    local result = table.concat(output, " ")
    for _, word in ipairs({ ... }) do assert(result:find(word, 1, true), cmd .. " " .. word .. " " .. result) end
    assert(not result:find("Wrong vendor", 1, true))
end
CheckReport("roadmap", "World drops", "Raids", "Vendors", "Crafting", "Correct vendor")
CheckReport("next", "Compare your owned upgrade", "Next step", "Check your lockout", "Work on reputation")
CheckReport("gaps", "42", "19325")
CheckReport("attune", "1/2", "Next step", "Near inn")
CheckReport("rep", "9000", "Guard", "Correct vendor")
ns.Journal.Reputation.Price = function() return 12345 end
ns.BiS.Sources.Of = function(id)
    if id == 22 then return "recipe", 100 end
    if id >= 24 and id <= 25 then return "quest", id end
    return "wowhead"
end
ns.Professions = { On = yes, Prices = { BuyPrice = function(id) return id * 10 end },
    RecipeReagents = { [100] = { 1, 3, 2, 4 } } }
ns.Completo.Quests = { Refresh = noop, Listed = yes, Mine = yes, State = function() return "done" end,
    Repeatable = function(id) return id == 25 end, Spot = noop }
upgrades[5] = { id = 24, slot = 5, gain = 0.9, source = "One-time reward" }
upgrades[6] = { id = 25, slot = 6, gain = 0.8, source = "Repeatable reward" }
CheckReport("roadmap", "Estimated materials 110", "Vendor price 12345", "Repeatable reward", "View Recipe", "Best gain")
local function Missing(word) assert(not table.concat(output, " "):find(word, 1, true), word) end
Missing("One-time reward")
assert(toggles.Crafting[1] == 2)
toggles.Crafting[2]()
Missing("Estimated materials")
toggles.Crafting[2]()
links.Show()
assert(table.concat(output, " "):find("One-time reward", 1, true))
links.Hide()
buttons.upgradeRoadmap[4][2]()
Missing("One-time reward")
Missing("Vendor price")
Missing("Already owned")
assert(table.concat(output, " "):find("Repeatable reward", 1, true))
buttons.upgradeRoadmap[5][2]()
Missing("Repeatable reward")
assert(table.concat(output, " "):find("Vendor price", 1, true))
buttons.upgradeRoadmap[6][2]()
Missing("Vendor price")
assert(table.concat(output, " "):find("Already owned", 1, true))
buttons.upgradeRoadmap[3][2]()
ns.Professions.Prices.BuyPrice = noop
CheckReport("roadmap", "View Recipe")
Missing("Estimated materials")
ns.Attunements.list = { { dungeon = "Unrelated key" } }
CheckReport("next", "Work on reputation")
Missing("Unrelated key")
ns.BiS, ns.Journal, ns.Discovery = nil, nil, nil
CheckReport("roadmap", "Enable BiS List")
CheckReport("attune", "Enable Discovery")
CheckReport("rep", "Enable Dungeon Journal")
local now, experience, rank, money = 800000, 90, 50, 500
env.time = function() return now end
env.GetMoney = function() return money end
env.UnitXP = function() return experience end
env.UnitXPMax = function() return 100 end
env.UnitLevel = function() return rank end
env.C_Reputation = {
    GetWatchedFactionData = function() return { factionID = 47, currentStanding = 30 } end,
    GetFactionDataByID = function(id) assert(id == 47); return { name = "Test faction", currentStanding = 42 } end,
}
env.C_DateAndTime.GetSecondsUntilDailyReset = function() return (800010 - now) % 86400 end
env.C_DateAndTime.GetSecondsUntilWeeklyReset = function() return (800100 - now) % 604800 end
ns.LootFeed = { Session = function() return { { count = 2 }, { count = 3 } }, 44, 120 end }
local alertFrame = listener
P.StartSession()
local event = P.sessionEvents.scripts.OnEvent
local ticks
env.C_Timer.NewTicker = function(seconds, callback)
    ticks = { interval = seconds, run = callback, Cancel = function(self) self.cancelled = true end }
    return ticks
end
CheckReport("session", "Experience gained 0")
assert(ticks.interval == 15)
money = money + 100
ticks.run()
assert(table.concat(output, " "):find("+100", 1, true))
events.activitySession:Hide()
assert(ticks.cancelled)
experience, rank, money = 5, 51, 470
event(nil, "PLAYER_XP_UPDATE")
event(nil, "PLAYER_ENTERING_WORLD")
CheckReport("session", "Experience gained 15", "Test faction +12", "-30", "Items 5", "Value per hour 1320", "0h 02m")
event(nil, "QUEST_TURNED_IN")
env.GetMaxPlayerLevel = function() return 51 end
CheckReport("session", "Quests completed 1")
Missing("Experience gained")
local confirm
ns.Confirm = function(_, fn) confirm = fn end
buttons.activitySession[3][2]()
assert(confirm)
CheckReport("session", "Quests completed 1")
confirm()
CheckReport("session", "Quests completed 0", "Since last reset", "Items 5", "+0")
CheckReport("checklist", "today: 1", "this week: 1", "MC", "cooldowns available")
now = now + 12
CheckReport("checklist", "today: 0", "this week: 1")
now = now + 100
CheckReport("checklist", "today: 0", "this week: 0")
CheckReport("combatprep", "Combat", "Raid Tools", "PvP")
ns.RaidTools = { RaidList = { On = yes, Entries = noop, TargetRaid = function() return "MC" end } }
setfenv(assert(loadfile("NaowhForever_RaidTools/RaidReady.lua")), env)()
ns.RaidTools.Ready = {
    Assess = ns.RaidTools.Ready.Assess,
    Plan = function() return { count = 2, packed = 1 } end,
    Checks = function() return { { name = "Equipment", value = "Good", ok = true },
        { name = "Enchants", value = "Unavailable" }, { name = "Consumables", value = "1/2" } } end,
}
CheckReport("center", "Raid readiness 50%", "Raid: MC", "Required fixes 1")
CheckReport("combatprep", "Raid readiness 50%", "Required fixes 1", "Unavailable 1", "Passed checks")
Missing("Good")
toggles["Passed checks"][2]()
assert(table.concat(output, " "):find("Good", 1, true))
toggles["Passed checks"][2]()
ns.RaidTools = nil
local searched
ns.Bags = { On = yes, Alts = { Open = function(term) searched = term end } }
assert(P.Command("materials", "Iron Ore") and searched == "Iron Ore")
local boss = d.wings[1].bosses[1]
ns.Journal = { Settings = { Get = yes }, Dungeons = function() return { d } end }
boss.loot = { 120, 121, 122, 123, 124, 125, 126, 127, 12 }
env.C_Item.DoesItemExistByID = function(id) return id == 12 end
env.C_Item.GetItemNameByID = function(id) if id ~= 12 then return tostring(id) end end
local ids = {}
for _, hit in ipairs(P.Find("12")) do
    if hit.group == "Items" then ids[#ids + 1] = hit.target.id end
end
assert(#ids == 8 and ids[1] == 12)
local cooldown
env.C_Timer.NewTimer = function(seconds, fn)
    cooldown = { seconds = seconds, fire = fn, Cancel = function(self) self.cancelled = true end }
    return cooldown
end
chars[1].cooldowns[1].ready = now + 15
ns.Shared.Items.Owned = yes
ns.BiS = { On = yes, Lists = { List = function() return { slots = { 42 } } end },
    Upgrades = { Read = function() return { 2 } end }, Rankings = { ReqLevel = function() return 50 end } }
local before = shown
P.Set("smartAlerts", true)
table.remove(timers, 1)()
assert(cooldown.seconds == 16 and shown == before + 1)
now, combat = now + 16, true
cooldown.fire()
assert(shown == before + 1)
combat = false
alertFrame.scripts.OnEvent(alertFrame, "PLAYER_REGEN_ENABLED")
table.remove(timers, 1)()
assert(shown == before + 2)
chars[1].cooldowns[1].ready = now + 10
alertFrame.scripts.OnEvent(alertFrame, "TRADE_SKILL_LIST_UPDATE")
table.remove(timers, 1)()
P.Set("smartAlerts", false)
assert(cooldown.cancelled)
print("PASS planning, universal search, account views and alert lifecycle")
