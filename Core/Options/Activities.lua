-- Activities.lua: character reset counters and a lightweight session baseline.
local ns = _G.NaowhForever
local P = ns.Planning
local start, startedAt, xp, maxXP, gained, level, watched
local turnIns, restarted = 0, false
local DAY, WEEK = 86400, 604800

local function DailyReset()
    local read = C_DateAndTime.GetSecondsUntilDailyReset or _G.GetQuestResetTime
    return read and read()
end

local function Counters()
    local guid = UnitGUID("player")
    if not guid then return end
    local account = ns.AccountSettings()
    account.activityCounts = account.activityCounts or {}
    local counts = account.activityCounts[guid] or {}
    account.activityCounts[guid] = counts
    return counts
end

local function Update(counts, key, seconds, duration, add)
    if not seconds or seconds <= 0 then return end
    local now = time()
    local record = counts[key]
    if not record or record.at < now + seconds - duration then
        record = { at = now, total = 0 }
        counts[key] = record
    end
    if add then record.at, record.total = now, record.total + 1 end
    return record.total
end

local function Event(_, event)
    if event == "QUEST_TURNED_IN" then
        turnIns = turnIns + 1
        local counts = Counters()
        if counts then
            Update(counts, "daily", DailyReset(), DAY, true)
            Update(counts, "weekly", C_DateAndTime.GetSecondsUntilWeeklyReset(), WEEK, true)
        end
        return
    end
    local current, rank = UnitXP("player"), UnitLevel("player")
    if not start then
        start, gained, startedAt = GetMoney(), 0, time()
        watched = C_Reputation.GetWatchedFactionData()
    elseif rank > level then
        gained = gained + math.max(0, maxXP - xp) + current
    else
        gained = gained + math.max(0, current - xp)
    end
    xp, maxXP, level = current, UnitXPMax("player"), rank
end

function P.StartSession()
    if P.sessionEvents or not UnitXP or not C_Reputation then return end
    local frame = CreateFrame("Frame")
    P.sessionEvents = frame
    frame:SetScript("OnEvent", Event)
    Event(frame, "INITIALIZE")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_XP_UPDATE")
    frame:RegisterEvent("QUEST_TURNED_IN")
end

local function Clock(seconds, countdown)
    if not seconds then return ns.L("Unknown") end
    local mins = (countdown and math.ceil or math.floor)(math.max(0, seconds) / 60)
    return ("%dh %02dm"):format(math.floor(mins / 60), mins % 60)
end

local function Loot()
    if ns.OpenLootSession then ns.OpenLootSession() end
end

local function AtCap()
    return GetMaxPlayerLevel and UnitLevel("player") >= GetMaxPlayerLevel()
end

local function Session(view)
    view:SectionLink(restarted and "Since last reset" or "Since login or UI reload", "Gold Dashboard", ns.OpenGoldDashboard)
    if not start then return view:Note("Waiting for character data.") end
    local net, elapsed = GetMoney() - start, math.max(0, time() - startedAt)
    local coins = ns.Shared.Parts.Coins
    local sign = net < 0 and "-" or "+"
    local rep = watched and watched.factionID and C_Reputation.GetFactionDataByID(watched.factionID)
    local delta = rep and rep.currentStanding and watched.currentStanding and rep.currentStanding - watched.currentStanding
    local capped = AtCap()
    view:Add("metrics", "Net change", sign .. coins(math.abs(net)),
        capped and "Quests completed" or "Experience gained", capped and turnIns or gained,
        rep and rep.name or "Reputation", delta and ("%+d"):format(delta) or "-")
    if elapsed >= 60 then
        local hourly = sign .. coins(math.floor(math.abs(net) * 3600 / elapsed))
        if capped then view:Note(ns.L("%s played    %s per hour"):format(Clock(elapsed), hourly))
        else view:Note(ns.L("%s played    %s per hour    %d XP per hour"):format(Clock(elapsed),
            hourly, math.floor(gained * 3600 / elapsed))) end
    else view:Note("Hourly rates appear after one minute.") end
    if not delta then view:Note("Watch a faction, then reset session stats to track reputation.") end
    local feed = ns.LootFeed
    if not feed or not feed.Session then
        view:SectionLink("Loot session", "Settings", function() ns.OpenOptionsWindow("Bags, Loot & Mail > Loot") end)
        return view:Note("Enable Loot Feed to record items and their estimated value.")
    end
    local order, total, duration, running = feed.Session()
    view:SectionLink("Loot session", "View loot", Loot)
    if not duration or duration <= 0 then return view:Note("Start a loot session to compare farming rates.") end
    local items = 0
    for _, entry in ipairs(order) do items = items + entry.count end
    local rate = duration >= 60 and coins(math.floor(total * 3600 / duration)) or "-"
    view:Add("metrics", "Items", items, "Estimated value", coins(total), "Value per hour", rate)
    view:Note(ns.L("Loot Feed timer    %s    %s"):format(Clock(duration), ns.L(running and "Running" or "Paused")))
    for i = #order, math.max(1, #order - 2), -1 do
        local entry = order[i]
        if entry.link then
            local id = C_Item.GetItemInfoInstant(entry.link)
            local icon = id and C_Item.GetItemIconByID(id)
            local prefix = icon and ("|T%d:23:23|t  "):format(icon) or ""
            view:Note(prefix .. entry.link .. "  x" .. entry.count .. "    " .. coins(entry.worth or 0))
        end
    end
end

local function ResetStats()
    ns.Confirm(ns.L("Reset session gold, XP, quests and reputation? Loot Feed and checklist totals will stay unchanged."), function()
        if InCombatLockdown() then return end
        start, turnIns, restarted = nil, 0, true
        Event(nil, "INITIALIZE")
        ns.OpenSessionSummary()
    end)
    return true
end

function ns.OpenSessionSummary()
    P.Report("activitySession", "Session Summary", Session, { "Reset stats", ResetStats })
end

function ns.OpenMaterials(query)
    if InCombatLockdown() then return end
    local bags = ns.Bags
    if bags and bags.On() then bags.Alts.Open(query or "")
    else ns.OpenOptionsWindow("Bags, Loot & Mail > Bag Window") end
end

local function Shop()
    if ns.OpenRaidReady then ns.OpenRaidReady(true)
    else ns.OpenOptionsWindow("Reminders > Reminder Options") end
end

local function Quests()
    if ns.OpenDiscoveryWindow then ns.OpenDiscoveryWindow("quests")
    else ns.OpenOptionsWindow("Quests & Exploration") end
end

local function Checklist(view)
    local counts = Counters()
    local day, week = DailyReset(), C_DateAndTime.GetSecondsUntilWeeklyReset()
    local today = counts and Update(counts, "daily", day, DAY)
    local total = counts and Update(counts, "weekly", week, WEEK)
    local now, current = time()
    for _, c in ipairs(P.Characters()) do
        if c.guid == UnitGUID("player") then current = c; break end
    end
    local rt = P.Raid()
    local plan = rt and rt.Ready.Plan(rt.RaidList.Entries(), nil, nil, true)
    local done, tasks, raids = 0, 0, {}
    local capped, gate, ready = AtCap(), nil, 0
    if capped then
        for _, chain in ipairs(P.Chains()) do
            if chain.raid and not chain.done and chain.quest then gate = chain; break end
        end
        for _, cd in pairs(current and current.cooldowns or {}) do
            if cd.ready <= now then ready = ready + 1 end
        end
    end
    if today then tasks, done = 1, today > 0 and 1 or 0 end
    if plan and plan.count > 0 then
        tasks = tasks + 1
        if plan.packed == plan.count then done = done + 1 end
    end
    for _, lock in ipairs(current and current.locks or {}) do
        if lock.expires > now then
            raids[#raids + 1] = lock
            if lock.total and lock.total > 0 then
                tasks = tasks + 1
                if (lock.done or 0) >= lock.total then done = done + 1 end
            end
        end
    end
    view:Add("metrics", "Goals complete", tasks > 0 and (done .. "/" .. tasks) or "-",
        "Daily reset in", Clock(day, true), "Weekly reset in", Clock(week, true))
    view:Section("Daily")
    if today then
        view:Add("check", ns.L("Turn in a quest today"), ns.L("Quests today: %d"):format(today),
            today > 0 and "done" or "missing", "Quests", Quests)
    else view:Note("Waiting for reset time.") end
    if ready > 0 or gate then view:Section("Character priorities") end
    if ready > 0 then
        view:Add("check", ns.L("Crafts ready"), ns.L("%d cooldowns available on this character."):format(ready),
            "missing", "Weekly Reset Planner", ns.OpenWeeklyPlanner)
    end
    if gate then
        view:Add("check", gate.name, ns.L("Attunement steps: %d/%d"):format(gate.have, gate.total),
            "missing", "Attunement Tracker", ns.OpenAttunementPlanner)
    end
    view:SectionLink("Weekly", "Weekly Reset Planner", ns.OpenWeeklyPlanner)
    if total then view:Note(ns.L("Quests turned in this week: %d"):format(total)) end
    if not capped and (not total or total == 0) then view:Note("Quest counts begin when tracking starts.") end
    if #raids == 0 then
        view:Note(current and P.CurrentLocks(current, now, week) and "No active lockouts recorded."
            or "No current lockout snapshot. Open Weekly Reset Planner for details.")
    end
    for _, lock in ipairs(raids) do
        view:Add("progress", ("%s    %d/%d"):format(lock.name, lock.done or 0, lock.total or 0),
            lock.done or 0, lock.total or 0, "Lockouts", ns.OpenWeeklyPlanner)
    end
    view:SectionLink("Raid preparation", "Find materials", ns.OpenMaterials)
    if plan and plan.count > 0 then
        view:Add("progress", ns.L("Raid supplies packed: %d/%d"):format(plan.packed, plan.count),
            plan.packed, plan.count, "Smart Shopping", Shop)
    elseif plan then view:Note("Add items to your Raid List first.")
    else view:Note("Enable Raid Tools and the raid list to check supplies.") end
    if capped then
        view:SectionLink("Character & Gear", "Upgrade Roadmap", ns.OpenRoadmap, nil, "Gear Gap Analysis", ns.OpenGearGaps)
        local b = P.Bis()
        if b then
            local have, count = b.Rankings.Had(b.Lists.List())
            if count > 0 then
                view:Add("progress", ns.L("%d/%d owned"):format(have, count), have, count, "Next upgrade", ns.OpenNextActivity)
            end
        end
    else
        view:SectionLink("Character & Gear", "Training Planner", function()
            if ns.OpenTrainingWindow then ns.OpenTrainingWindow() else ns.OpenOptionsWindow("Leveling & Training") end
        end, nil, "Gear Gap Analysis", ns.OpenGearGaps)
    end
    view:SectionLink("Quests & Exploration", "Attunement Tracker", ns.OpenAttunementPlanner, nil, "Reputation Planner", ns.OpenReputationPlanner)
end

function ns.OpenChecklist() P.Report("activityChecklist", "Checklist", Checklist) end

local function Page(page)
    return function() ns.OpenOptionsWindow(page) end
end

local function Combat(view)
    local rt = P.Raid()
    if rt then P.Readiness(view, rt, true)
    else view:Note("Enable Raid Tools and the raid list to check supplies.") end
    view:SectionLink("Combat", "Meters & Alerts", Page("Combat > Meters & Alerts"), nil,
        "Swings & Casts", Page("Combat > Swings & Casts"))
    view:SectionLink("Raid Tools", "Raid Cooldowns", Page("Raid Tools > Raid Cooldowns"), nil,
        "Interrupts", Page("Raid Tools > Interrupts"))
    view:SectionLink("Reminders", "Reminder Options", Page("Reminders > Reminder Options"), nil, "Raid Ready", function()
        if ns.OpenRaidReady then ns.OpenRaidReady() else ns.OpenOptionsWindow("Raid Tools > Raid List") end
    end)
    view:SectionLink("Dungeons & Groups", "Group Tools", Page("Dungeons & Groups > Group Tools"), nil,
        "Group Inspect", function()
            if ns.OpenGroupInspect then ns.OpenGroupInspect() else ns.OpenOptionsWindow("Dungeons & Groups > Group Tools") end
        end)
    view:SectionLink("PvP", "Target Auras", Page("PvP > Target Auras"), nil, "Battlegrounds", Page("PvP > Battlegrounds"))
end

function ns.OpenCombatPrep()
    P.Report("combatPrep", "Combat Prep", Combat, { "HUD Editor", function() ns.ShowUnlockMode(); return true end })
end
