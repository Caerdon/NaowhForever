-- PlanningReports.lua: on-demand character, reset, dungeon and economy views over existing snapshots.
local ns = _G.NaowhForever
local P = ns.Planning
local EMPTY, DAY, WEEK, HOUR = {}, 86400, 604800, 3600
local windows, range = {}, 7
local METER_H, TRACK_H, MARGIN = 33, 4, 8

local function Follow(row)
    if row.go and not InCombatLockdown() then row.go() end
end

local function Interactive(view)
    local row = CreateFrame("Button", nil, view)
    row:SetScript("OnClick", Follow)
    row.hover = ns.Solid(row, "HIGHLIGHT", ns.THEME.accent, 0.16)
    row.hover:SetAllPoints()
    row.text = ns.Font(row, 13, nil, ns.THEME.fg, true)
    row.text:SetJustifyH("LEFT")
    row.action = ns.Font(row, 12, nil, ns.THEME.accent)
    row.action:SetPoint("TOPRIGHT", -MARGIN, -5)
    row.action:SetJustifyH("RIGHT")
    return row
end

local function Bind(row, label, go)
    row.go = go
    row.hover:SetShown(go ~= nil)
    row:EnableMouse(go ~= nil)
    row.action:SetText(label and ns.L(label) or "")
end

local function CheckRow(view)
    local row = Interactive(view)
    row.band = ns.Solid(row, "BACKGROUND", ns.THEME.accent, 0.055)
    ns.Shared.Parts.Tint(row.band, ns.THEME.accent, 0.11, 0.025)
    row.band:SetPoint("TOPLEFT")
    row.band:SetPoint("BOTTOMRIGHT", 0, 2)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT", 5, 1)
    row.text:SetPoint("TOPLEFT", 31, -5)
    row.detail = ns.Font(row, 12, nil, ns.THEME.muted)
    row.detail:SetPoint("TOPLEFT", 31, -22)
    row.detail:SetJustifyH("LEFT")
    return row
end

local function PaintCheck(row, title, detail, state, label, go)
    Bind(row, label, go)
    row.icon:SetTexture(state == "done" and "Interface\\RaidFrame\\ReadyCheck-Ready"
        or state == "locked" and "Interface\\RaidFrame\\ReadyCheck-NotReady"
        or "Interface\\RaidFrame\\ReadyCheck-Waiting")
    row.text:SetWidth(math.max(1, row:GetWidth() - 48 - row.action:GetStringWidth()))
    row.text:SetWordWrap(false)
    row.text:SetText(P.Status(state, title))
    row.detail:SetWidth(row:GetWidth() - 42)
    row.detail:SetText(detail)
    return 31 + row.detail:GetStringHeight()
end

local function Meter(view)
    local row = Interactive(view)
    row.text:SetPoint("TOPLEFT", MARGIN, -3)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    local track = ns.Solid(row, "BACKGROUND", ns.THEME.line, 1)
    track:SetPoint("BOTTOMLEFT", MARGIN, MARGIN)
    track:SetPoint("BOTTOMRIGHT", -MARGIN, MARGIN)
    track:SetHeight(TRACK_H)
    row.fill = ns.Solid(row, "ARTWORK", ns.THEME.accent, 1)
    row.fill:SetPoint("LEFT", track, "LEFT", 0, 0)
    row.fill:SetHeight(TRACK_H)
    return row
end

local function PaintMeter(row, text, value, total, label, go)
    Bind(row, label, go)
    row.text:SetWidth(math.max(1, row:GetWidth() - MARGIN * 2 - row.action:GetStringWidth() - 6))
    row.text:SetText(total > 0 and value >= total and P.Status("done", text) or text)
    local share = total > 0 and math.min(1, value / total) or 0
    row.fill:SetWidth(math.max(1, (row:GetWidth() - MARGIN * 2) * share))
    row.fill:SetShown(share > 0)
    return METER_H
end

local function Coins(value)
    return ns.Shared.Parts.Coins(math.abs(value))
end

local function Disabled(view, text, page)
    view:SectionLink(text, "Settings", function() ns.OpenOptionsWindow(page) end)
end

local function MissingCharacters(view)
    if ns.Characters and ns.Characters.On() then
        return view:Note("Waiting for this character's first snapshot. Try Refresh in a moment.")
    end
    Disabled(view, "Enable Characters", "Bags, Loot & Mail > Loot")
    view:Note("Turn on Characters under Bags, Loot & Mail > Loot to track professions and reputations.")
end

function P.CurrentLocks(c, now, reset)
    return c.locksAt and reset and c.locksAt >= now + reset - WEEK
end

local function Journal(dungeon)
    if ns.OpenJournalWindow then ns.OpenJournalWindow(dungeon) end
end

local function Shop()
    if ns.OpenRaidReady then ns.OpenRaidReady(true) end
end

local function Ready()
    if ns.OpenRaidReady then ns.OpenRaidReady() end
end

local function Interrupts() ns.OpenOptionsWindow("Raid Tools > Interrupts") end
local function Buffs() ns.OpenOptionsWindow("Buffs & Consumables > Buff Reminders") end
local function Enchants() ns.OpenOptionsWindow("Crafting & Market > Enchanting") end
local function Gear() ns.OpenOptionsWindow("Character & Gear > Gear Sets") end

function P.RefreshReadiness()
    for _, key in ipairs({ "combatPrep", "commandCenter" }) do
        if windows[key] then windows[key]:Update() end
    end
end

local expanded = {}
function P.Readiness(view, rt, summary)
    local plan = rt.Ready.Plan(rt.RaidList.Entries(), nil, nil, true)
    local ordered, score = rt.Ready.Assess(rt.Ready.Checks(plan))
    view:Add("metrics", "Raid readiness", score.percent, "Required fixes", score.missing, "Unavailable", score.unknown)
    local target = ns.L(rt.RaidList.TargetRaid() or "General")
    view:Note(ns.L("Raid: %s"):format(target) .. "    " ..
        ns.L("%d/%d known requirements passed. Warnings: %d"):format(score.passed, score.known, score.warnings))
    local key = summary and "combatPrep" or "commandCenter"
    for index, row in ipairs(ordered) do
        if index == #ordered - score.completed + 1 then
            view:SectionToggle("Passed checks", score.completed, expanded[key] == true, function()
                expanded[key] = not expanded[key]
                view:Redraw()
            end)
            if not expanded[key] then break end
        end
        local title, label, go = row.name, "Raid Ready", Ready
        local state = row.ok and "done" or "missing"
        if row.name == ns.L("Consumables") and plan.count > 0 then
            view:Add("progress", ns.L("Raid supplies packed: %d/%d"):format(plan.packed, plan.count),
                plan.packed, plan.count, "Smart Shopping", Shop)
        else
            if row.name == ns.L("Interrupts") then label, go = "Interrupts", Interrupts
            elseif row.name == ns.L("Raid buffs") then label, go = "Buff Reminders", Buffs
            elseif row.name == ns.L("Equipment") then label, go = "Gear Sets", Gear
            elseif row.name == ns.L("Enchants") then label, go = "Enchanting", Enchants
            elseif row.attunement then
                label, go = "Attunement Tracker", ns.OpenAttunementPlanner
            end
            if not row.ok then
                if row.severity == "info" then
                    state = "open"
                    if not row.buffCheck then title = ns.L("%s (optional)"):format(title) end
                elseif row.severity == "recommended" then
                    title = ns.L("%s (recommended)"):format(title)
                elseif row.value ~= ns.L("Unavailable") then state = "locked" end
            end
            view:Add("check", title, row.value, state, label, go)
        end
    end
end

local function Character(view)
    local level = UnitLevel("player")
    local score = ns.NaowhScore
    view:SectionLink((UnitName("player")), "Session Summary", ns.OpenSessionSummary, nil,
        "Checklist", ns.OpenChecklist)
    view:Note(ns.L("Level %d    Gold %s"):format(level, Coins(GetMoney())))
    if score then view:Note(ns.L("Gear Score") .. "    " .. score.Colored((score.Unit("player")), level)) end
    local b = P.Bis()
    if b then
        local list = b.Lists.List()
        local have, total = b.Rankings.Had(list)
        view:SectionLink("Gear progression", "Upgrade Planner", function() if ns.OpenUpgradePlanner then ns.OpenUpgradePlanner() end end,
            nil, "Gear Gap Analysis", ns.OpenGearGaps)
        view:Add("progress", ns.L("%d/%d owned"):format(have, total), have, total, "Gear Gap Analysis", ns.OpenGearGaps)
    else
        Disabled(view, "Enable BiS List", "Character & Gear > BiS List")
    end
    local rt = P.Raid()
    if rt then
        view:SectionLink("Raid preparation", "Raid Ready", function() if ns.OpenRaidReady then ns.OpenRaidReady() end end,
            nil, "Smart Shopping", function() if ns.OpenRaidReady then ns.OpenRaidReady(true) end end)
        P.Readiness(view, rt)
    else
        Disabled(view, "Enable Raid List", "Raid Tools > Raid List")
    end
    for _, c in ipairs(P.Characters()) do
        if c.guid == UnitGUID("player") then
            view:Section("Character progress")
            if c.ilvl then view:Note(ns.L("Item level %d    Best equipped %d"):format(c.ilvl, c.bestEquipped or c.ilvl)) end
            if c.xpMax and c.xpMax > 0 and not c.maxed then
                view:Add("progress", ns.L("Experience %d/%d"):format(c.xp or 0, c.xpMax), c.xp or 0, c.xpMax)
            end
            for _, prof in ipairs(c.profs or EMPTY) do
                view:Add("progress", ("%s    %d/%d"):format(prof.name, prof.rank or 0, prof.max or 0),
                    prof.rank or 0, prof.max or 0)
            end
            for _, rep in pairs(c.reps or EMPTY) do
                view:Add("progress", ("%s    %d/%d"):format(rep.name, rep.value, rep.span), rep.value, rep.span)
            end
            return
        end
    end
    MissingCharacters(view)
end

local function ByScore(a, b)
    if a.score ~= b.score then return a.score > b.score end
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.dungeon.name < b.dungeon.name
end

function P.Routes(upgrades)
    local rows, byDungeon, excluded = {}, {}, {}
    for _, item in ipairs(upgrades) do
        local dungeon = item.dungeon
        if dungeon and not dungeon.raid and not item.owned and not item.required then
            local row = byDungeon[dungeon]
            if not row then
                row = { dungeon = dungeon, items = {}, gain = 0, expected = 0, score = 0, timed = 0 }
                rows[#rows + 1], byDungeon[dungeon] = row, row
            end
            row.gain = row.gain + item.gain
            row.items[#row.items + 1] = item
            if item.chance then row.expected = row.expected + item.gain * item.chance / 100 end
            if item.seconds and item.seconds > 0 then
                row.timed = row.timed + 1
                row.score = row.score + HOUR * item.gain / item.seconds
            end
        else
            excluded[#excluded + 1] = item
        end
    end
    return rows, excluded
end

local function Reason(item)
    if item.owned then return ns.L("Already owned") end
    if item.required then return ns.L("Requires level %d"):format(item.required) end
    if item.dungeon then return ns.L("Raid drop") .. "    " .. item.dungeon.name end
    return ns.L("No dungeon source listed") .. "    " .. ns.L(item.group)
end

local byTime = false
local function Dungeons(view)
    local b = P.Bis()
    if not b then return Disabled(view, "Enable BiS List", "Character & Gear > BiS List") end
    if not ns.Journal or not ns.Journal.Settings.Get("enabled") then
        return Disabled(view, "Enable Dungeon Journal", "Dungeons & Groups > Dungeon Journal")
    end
    local upgrades = P.ProgressionPlan(view)
    local rows, excluded = P.Routes(upgrades)
    for _, row in ipairs(rows) do
        if not byTime then row.score = row.expected elseif row.timed == 0 then row.score = -1 end
    end
    table.sort(rows, ByScore)
    view:SectionLink(byTime and "Gain per hour" or "Gain per run", "Upgrade Planner",
        function() if ns.OpenUpgradePlanner then ns.OpenUpgradePlanner() end end)
    if #upgrades == 0 then
        return view:Note(view.waiting and "Loading item details..." or "No positive upgrades found. Check your active BiS list and stat weights.")
    end
    view:Add("progress", ns.L("Dungeon targets: %d/%d upgrades"):format(#upgrades - #excluded, #upgrades),
        #upgrades - #excluded, #upgrades)
    if #rows > 0 then
        view:Note(byTime and "Ranked by estimated gain per hour using recorded boss splits. Untimed runs sort last."
            or "Ranked by gain weighted by drop chance. Unknown chances contribute zero. Ties favor total gain.")
    end
    for _, row in ipairs(rows) do
        view:SectionLink(row.dungeon.name, "Dungeon Journal", Journal, row.dungeon)
        view:Note(ns.L("%d targets    +%.2f%% combined potential"):format(#row.items, row.gain))
        if byTime and row.timed > 0 then
            view:Note(ns.L("%.2f%% per hour"):format(row.score) .. "    " .. ns.L("%d timed targets"):format(row.timed))
        end
        for _, item in ipairs(row.items) do
            local drop = item.chance and ns.L("%g%% drop"):format(item.chance) or ns.L("Unknown drop chance")
            P.ProgressionItem(view, item, drop)
        end
    end
    if #excluded > 0 then
        view:SectionLink("Outside the dungeon ranking", "Upgrade Roadmap", function() ns.OpenRoadmap() end)
        for _, item in ipairs(excluded) do
            P.ProgressionItem(view, item, Reason(item))
            if not item.dungeon then view:Note(item.source) end
        end
    end
end

local function Remaining(seconds)
    local minutes = math.ceil(math.max(0, seconds) / 60)
    return ("%dh %02dm"):format(math.floor(minutes / 60), minutes % 60)
end

local function Weekly(view)
    local now, reset = time(), C_DateAndTime.GetSecondsUntilWeeklyReset()
    view:SectionLink("Weekly Reset Planner", "Checklist", ns.OpenChecklist)
    if reset then view:Note(ns.L("Weekly reset in %s"):format(Remaining(reset))) end
    local chars = P.Characters()
    if #chars == 0 then return MissingCharacters(view) end
    local data = P.Account(chars, now)
    view:Add("metrics", "Characters", #chars, "Active lockouts", data.locks, "Crafts ready", data.ready)
    local journal = ns.Journal
    local raids = {}
    if journal and journal.Settings.Get("enabled") then
        for _, d in ipairs(journal.Dungeons()) do
            if d.raid and journal.FactionShown(d) then raids[#raids + 1] = d.name end
        end
    end
    for _, c in ipairs(chars) do
        view:Section(c.name .. " - " .. (c.realm or "?"))
        local seen, free = {}, {}
        for _, lock in ipairs(c.locks or EMPTY) do
            if lock.expires > now then
                seen[lock.name] = true
                view:Add("progress", ("%s    %d/%d    %s"):format(lock.name, lock.done or 0, lock.total or 0,
                    Remaining(lock.expires - now)), lock.done or 0, lock.total or 0)
            end
        end
        if not P.CurrentLocks(c, now, reset) then
            view:Note("No current lockout snapshot. Log in on this character to update it.")
        else
            for _, name in ipairs(raids) do if not seen[name] then free[#free + 1] = name end end
            if #free > 0 then view:Note(ns.L("No saved lockout: %s"):format(table.concat(free, ", "))) end
        end
        for _, cd in pairs(c.cooldowns or EMPTY) do
            view:Note(cd.name .. "    " .. (cd.ready <= now and ns.L("Ready") or Remaining(cd.ready - now)))
        end
        for _, rep in pairs(c.reps or EMPTY) do
            view:Add("progress", ("%s    %d/%d"):format(rep.name, rep.value, rep.span), rep.value, rep.span)
        end
    end
end

function P.Account(chars, now)
    local data = { gold = 0, unknown = 0, ready = 0, locks = 0, levels = 0, geared = 0, realms = {} }
    for _, c in ipairs(chars) do
        local realm = c.realm or "?"
        local record = data.realms[realm] or { total = 0, known = 0, missing = 0 }
        data.realms[realm] = record
        if c.money then
            record.total, record.known = record.total + c.money, record.known + 1
        else record.missing = record.missing + 1 end
        data.gold = data.gold + (c.money or 0)
        if not c.money then data.unknown = data.unknown + 1 end
        if c.ilvl then data.levels, data.geared = data.levels + c.ilvl, data.geared + 1 end
        for _, cd in pairs(c.cooldowns or EMPTY) do if cd.ready <= now then data.ready = data.ready + 1 end end
        for _, lock in ipairs(c.locks or EMPTY) do if lock.expires > now then data.locks = data.locks + 1 end end
    end
    return data
end

local function Analytics(view)
    local chars = P.Characters()
    if #chars == 0 then return MissingCharacters(view) end
    local data = P.Account(chars, time())
    view:SectionLink("Account Analytics", "Alt Dashboard", function() if ns.OpenAltDashboard then ns.OpenAltDashboard() end end)
    view:Add("metrics", "Characters", #chars, "Active lockouts", data.locks, "Crafts ready", data.ready)
    if data.geared > 0 then view:Note(ns.L("Average equipped item level %.1f"):format(data.levels / data.geared)) end
    view:SectionLink("Gold by realm", "Gold Dashboard", ns.OpenGoldDashboard)
    local realms = {}
    for realm in pairs(data.realms) do realms[#realms + 1] = realm end
    table.sort(realms)
    for _, realm in ipairs(realms) do
        local r = data.realms[realm]
        local value = r.known > 0 and Coins(r.total) or ns.L("Unknown")
        if r.missing > 0 then value = value .. ns.L("    Unknown balances: %d"):format(r.missing) end
        view:Note(realm .. "    " .. value)
    end
    view:Section("Share of recorded wealth")
    for _, c in ipairs(chars) do
        local share = c.money and data.gold > 0 and ("%.1f%%"):format(100 * c.money / data.gold) or "-"
        view:Add("progress", ("%s - %s    %s    %s"):format(c.name, c.realm or "?", c.money and Coins(c.money) or "-", share),
            c.money or 0, data.gold)
    end
end

local function Gold(view)
    local chars = P.Characters()
    local data = P.Account(chars, time())
    view:SectionLink("Gold Dashboard", "Account Analytics", function() ns.OpenAccountAnalytics() end)
    view:Add("metrics", "Current character", Coins(GetMoney()), "Recorded wealth",
        #chars > data.unknown and Coins(data.gold) or ns.L("Unknown"), "Unknown balances", data.unknown)
    local market = ns.Market
    if market and market.Ledger and market.Ledger.On() then
        local ledger = market.Ledger
        local sum = ledger.Summary(ledger.Characters({}), time() - range * DAY)
        view:SectionLink("Market ledger", "The Market", function()
            if ns.Market and ns.Market.Window then ns.Market.Window.Open("ledger") end
        end)
        view:Note(ns.L("Last %d days across recorded characters"):format(range))
        view:Note(ns.L("Sales %s    Purchases %s"):format(Coins(sum.sales), Coins(sum.purchases)))
        local high = math.max(sum.earned, sum.spent)
        view:Add("progress", ns.L("Income") .. "    " .. Coins(sum.earned), sum.earned, high)
        view:Add("progress", ns.L("Spending") .. "    " .. Coins(sum.spent), sum.spent, high)
        view:Note(ns.L("Net change") .. "    " .. (sum.earned < sum.spent and "-" or "+") .. Coins(sum.earned - sum.spent))
    else
        Disabled(view, "Enable the Market ledger for income and spending.", "The Market")
    end
    local feed = ns.LootFeed
    if feed and feed.Session then
        local _, total, elapsed = feed.Session()
        if elapsed and elapsed > 0 then
            view:SectionLink("Loot session", "Session Summary", ns.OpenSessionSummary)
            view:Note(ns.L("Estimated loot value %s    %s per hour"):format(Coins(total), Coins(math.floor(total * HOUR / elapsed))))
        else view:Note("Start a loot session to compare farming rates.") end
    end
end

local gear = { "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "QUEST_TURNED_IN" }
local raid = { "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "UPDATE_INVENTORY_DURABILITY",
    "GROUP_ROSTER_UPDATE", "QUEST_TURNED_IN", "PLAYER_MONEY", "PLAYER_XP_UPDATE", "UPDATE_FACTION",
    "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED", "TRAIT_CONFIG_UPDATED" }
local resets = { "UPDATE_INSTANCE_INFO", "QUEST_TURNED_IN", "TRADE_SKILL_LIST_UPDATE", "BAG_UPDATE_DELAYED" }
local live = {
    activitySession = { "PLAYER_MONEY", "PLAYER_XP_UPDATE", "UPDATE_FACTION", "CHAT_MSG_LOOT", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP" },
    goldDashboard = { "PLAYER_MONEY", "CHAT_MSG_LOOT" },
    accountStats = { "PLAYER_MONEY", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INSTANCE_INFO", "TRADE_SKILL_LIST_UPDATE" },
    activityChecklist = { "UPDATE_INSTANCE_INFO", "QUEST_TURNED_IN", "TRADE_SKILL_LIST_UPDATE",
        "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED" }, resetPlanner = resets, combatPrep = raid, commandCenter = raid,
    gearGaps = gear, upgradeRoadmap = gear, nextActivity = gear, dungeonOptimizer = gear,
    repPlanner = { "UPDATE_FACTION" }, attunePlanner = { "QUEST_TURNED_IN", "BAG_UPDATE_DELAYED" },
}
local intervals = { activitySession = 15, activityChecklist = 60, resetPlanner = 60, goldDashboard = 60 }
local sizes = { activitySession = { width = 620, height = 422 }, activityChecklist = { width = 660, height = 566 },
    combatPrep = { width = 660, height = 674 }, commandCenter = { width = 660, height = 674 } }

local function Report(key, title, draw, extra)
    if InCombatLockdown() then return ns.Print(ns.L("Refreshes after combat")) end
    local window = windows[key]
    if not window then
        local function Refresh()
            if not InCombatLockdown() then window:Present() end
        end
        local buttons = { { "Refresh", Refresh }, { "Home", function() window:Hide(); ns.OpenOptionsWindow("Home") end } }
        if extra and extra.filters then
            for _, label in ipairs(extra.filters) do
                local action = { label, nil, 94, selected = label == extra.selected }
                action[2] = function()
                    extra.selected = label
                    for _, entry in ipairs(buttons) do
                        if entry.selected ~= nil and entry.button then
                            entry.selected = entry == action
                            local text = ns.L(entry[1])
                            entry.button.label:SetText(entry.selected and ns.Color("accentSoft", "[" .. text .. "]") or text)
                        end
                    end
                    Refresh()
                end
                buttons[#buttons + 1] = action
            end
        elseif extra and extra[1] then
            buttons[#buttons + 1] = { extra[1], function() if not extra[2]() then Refresh() end end, 160 }
        end
        local kinds = ns.Shared.View.NewKinds()
        kinds.check = { New = CheckRow, Set = PaintCheck }
        kinds.progress = { New = Meter, Set = PaintMeter }
        if extra and extra.card then kinds.upgrade = extra.card end
        local ticker
        window = ns.Shared.View.Report(key, title, "Updated just now", "Home", function(view)
            view:Clear()
            if not InCombatLockdown() then draw(view) end
            view:Fit(live[key] or EMPTY)
            if window.subtitle then window.subtitle:SetText(ns.L("Updated %s"):format(date("%H:%M:%S"))) end
        end, buttons, kinds, extra and extra.size or sizes[key])
        window:HookScript("OnShow", function(self)
            self:RegisterEvent("PLAYER_REGEN_DISABLED")
            if key == "combatPrep" or key == "commandCenter" then self:RegisterUnitEvent("UNIT_AURA", "player") end
            if intervals[key] and C_Timer.NewTicker and not ticker then
                ticker = C_Timer.NewTicker(intervals[key], function() self:Update() end)
            end
        end)
        window:HookScript("OnHide", function(self)
            self:UnregisterAllEvents()
            if ticker then ticker:Cancel(); ticker = nil end
        end)
        window:SetScript("OnEvent", function(self, event)
            if event == "UNIT_AURA" then self:Update() else self:Hide() end
        end)
        windows[key] = window
    end
    P.Record(title)
    window:Present()
end

P.Report = Report

function ns.OpenCommandCenter() Report("commandCenter", "Character Command Center", Character) end
function ns.OpenWeeklyPlanner() Report("resetPlanner", "Weekly Reset Planner", Weekly) end
function ns.OpenAccountAnalytics() Report("accountStats", "Account Analytics", Analytics) end
function ns.OpenDungeonOptimizer()
    Report("dungeonOptimizer", "Dungeon Optimizer", Dungeons, { "Per run / Per hour", function() byTime = not byTime end })
end
function ns.OpenGoldDashboard()
    Report("goldDashboard", "Gold Dashboard", Gold, { "7 / 30 days", function() range = range == 7 and 30 or 7 end })
end
function P.CloseResults() if windows.allSearch then windows.allSearch:Hide() end end
function P.Results(draw) Report("allSearch", "Universal Search", draw, { "New search", function() ns.OpenUniversalSearch(); return true end }) end
