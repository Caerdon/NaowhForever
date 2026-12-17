-- Planning.lua: account preferences, recent launches and contextual reminders for Home.
local ns = _G.NaowhForever
local P = {}
ns.Planning = P
local RECENT_LIMIT, DELAY, DURATION = 3, 0.4, 8
local events, toast, pending, last, action
local EMPTY = {}

local defaults = ns.FEATURES.account
local preferences = {
    smartHome = function() return ns.AccountSettings().smartHome, defaults.smartHome end,
    recentWindows = function() return ns.AccountSettings().recentWindows, defaults.recentWindows end,
    smartAlerts = function() return ns.AccountSettings().smartAlerts, defaults.smartAlerts end,
    lootInsights = function() return ns.AccountSettings().lootInsights, defaults.lootInsights end,
    compactHome = function() return ns.AccountSettings().compactHome, defaults.compactHome end,
    reduceMotion = function() return ns.AccountSettings().reduceMotion, defaults.reduceMotion end,
}

function P.On(key)
    local value, fallback = preferences[key]()
    if value == nil then return fallback end
    return value == true
end

function P.Record(name)
    if not P.On("recentWindows") then return end
    local account = ns.AccountSettings()
    local recent = account.recentLaunches or {}
    if recent[1] == name then return end
    for i = #recent, 1, -1 do
        if recent[i] == name then table.remove(recent, i) end
    end
    table.insert(recent, 1, name)
    while #recent > RECENT_LIMIT do table.remove(recent) end
    account.recentLaunches = recent
    P.recentDirty = true
end

function P.WindowShown(title)
    if not P.On("recentWindows") then return end
    for _, mod in ipairs(ns.Options.Windows()) do
        if title == mod.name or title == ns.L(mod.label or mod.name) then return P.Record(mod.name) end
    end
end

function P.Characters()
    local c = ns.Characters
    if c and c.On() then return c.List() end
    return EMPTY
end

function P.Bis()
    local b = ns.BiS
    if b and b.On() then return b end
end

function P.Raid()
    local rt = ns.RaidTools
    if rt and rt.RaidList.On() then return rt end
end

function P.Suggest(notify, cache)
    if InCombatLockdown() then return end
    for slot = 1, 18 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 and cur * 4 <= max then
            return ns.L("Repair your gear before the next pull."), "OpenCommandCenter"
        end
    end
    local rt = P.Raid()
    if rt and (not notify or IsInRaid()) then
        local plan = cache and cache.plan or rt.Ready.Plan(rt.RaidList.Entries(), nil, nil, true)
        if plan.count > plan.packed then
            if not notify then
                return ns.L("Open Smart Shopping to collect or buy missing supplies."), "OpenRaidReady", true
            end
            return ns.L("Raid supplies packed: %d/%d"):format(plan.packed, plan.count), "OpenRaidReady"
        end
    end
    if notify then return end
    local ready = cache and cache.crafts
    if not ready then
        local now = time()
        ready = 0
        for _, c in ipairs(P.Characters()) do
            for _, cd in pairs(c.cooldowns or EMPTY) do
                if cd.ready <= now then ready = ready + 1 end
            end
        end
    end
    if ready > 0 then return ns.L("Crafts ready across characters: %d"):format(ready), "OpenAltDashboard" end
    local b = P.Bis()
    local upgrades = cache and cache.upgrades
    if b and not upgrades then
        local gains = b.Upgrades.Read(b.Lists.List())
        upgrades = next(gains) and 1 or 0
    end
    if upgrades and upgrades > 0 then
        return ns.L("Find your next upgrade and check its requirements."), "OpenNextActivity"
    end
    return ns.L("Review this week's resets and character progress."), "OpenWeeklyPlanner"
end

local store = {}
function store.Get(key) return ns.AccountSettings()[key] end
function store.Set(key, value) ns.AccountSettings()[key] = value end

local function Eligible()
    return action and P.On("smartAlerts") and not InCombatLockdown()
end

local function Inspect(frame)
    frame:Hide()
    local open = action and ns[action]
    if open and Eligible() then open() end
end

local Check
local craftTimer, nextCraft, readyCraft, gearDirty, upgrade = nil, nil, nil, true, nil
local function CancelCraft()
    if craftTimer then craftTimer:Cancel() end
    craftTimer, nextCraft = nil, nil
end

local function CraftReady()
    craftTimer, nextCraft, readyCraft = nil, nil, true
    if P.On("smartAlerts") and not InCombatLockdown() then Check() end
end

local function ScheduleCraft()
    if not C_Timer.NewTimer then return end
    local now, nearest = time()
    for _, c in ipairs(P.Characters()) do
        for _, cd in pairs(c.cooldowns or EMPTY) do
            if cd.ready > now and (not nearest or cd.ready < nearest) then nearest = cd.ready end
        end
    end
    if nextCraft == nearest then return end
    CancelCraft()
    if nearest then
        nextCraft = nearest
        craftTimer = C_Timer.NewTimer(nearest - now + 1, CraftReady)
    end
end

local function Wearable()
    local b = P.Bis()
    if not b or not b.Upgrades then return end
    local list = b.Lists.List()
    if not list or not list.slots then return end
    local gains = b.Upgrades.Read(list)
    local best, score = nil, 0
    for slot, gain in pairs(gains) do
        local id = list.slots[slot]
        if gain > score and ns.Shared.Items.Owned(id) then
            local required = b.Rankings.ReqLevel(id)
            if required and required <= UnitLevel("player") then best, score = id, gain end
        end
    end
    return best
end

local function Reminder()
    ScheduleCraft()
    if gearDirty then
        local previous = upgrade
        upgrade, gearDirty = Wearable(), false
        if upgrade and upgrade ~= previous then
            return ns.L("Owned upgrade ready: %s"):format(ns.Shared.Items.Name(upgrade) or upgrade),
                "OpenGearGaps", "gear" .. upgrade
        end
    end
    if readyCraft then
        readyCraft = nil
        return ns.L("A crafting cooldown has finished."), "OpenWeeklyPlanner", "craft"
    end
end

Check = function()
    pending = nil
    if not P.On("smartAlerts") or InCombatLockdown() then return end
    local line, open, key = Reminder()
    if not open then line, open = P.Suggest(true) end
    key = key or open
    local title = key == open and ns.L("Raid preparation") or ns.L("Progression")
    action = open
    if not open then
        last = nil
        if toast then toast:Hide() end
        return
    end
    if key == last then
        if toast then ns.Shared.Parts.FillToast(toast, title, line, EMPTY) end
        return
    end
    last = key
    local parts = ns.Shared.Parts
    toast = toast or parts.Toast({ store = store, posKey = "smartAlertPosition", width = 360, icons = 0,
        on = Eligible, buttons = { { text = ns.L("Review"), width = 110, click = Inspect } } })
    parts.FillToast(toast, title, line, EMPTY)
    parts.ShowToast(toast, DURATION)
end

local function Changed(_, event)
    if not event or event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP"
        or event == "BAG_UPDATE_DELAYED" or event == "PLAYER_ENTERING_WORLD" then gearDirty = true end
    if event == "PLAYER_REGEN_DISABLED" then
        action = nil
        if toast then toast:Hide() end
    elseif not pending and not InCombatLockdown() then
        pending = true
        C_Timer.After(DELAY, Check)
    end
end

local SIGNALS = { "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_LEVEL_UP", "TRADE_SKILL_LIST_UPDATE",
    "UPDATE_INVENTORY_DURABILITY", "GROUP_ROSTER_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED" }

local installed
local function Loot(tooltip, data)
    if not P.On("lootInsights") or InCombatLockdown() or tooltip:IsForbidden() then return end
    local id = data and data.id
    if issecretvalue(id) or not id then return end
    local b = P.Bis()
    if b and ns.Shared.Items.SlotsFor(id) then
        if ns.IsBisItem and ns.IsBisItem(id) and not b.Settings.Get("bisTooltip") then
            tooltip:AddLine(ns.L("On your BiS list"))
        end
        local sw = ns.StatWeights
        if sw and not sw.On() then
            local spec = b.Lists.CurrentSpec()
            local weights = spec and sw.For(spec.key)
            if weights then
                local gain = sw.BestGain(id, nil, weights, sw.Power(weights))
                if gain and gain > 0 then tooltip:AddLine(ns.L("Weighted upgrade: +%.2f%%"):format(gain)) end
            end
        end
        local source = ns.BiSSource and ns.BiSSource(id)
        if source then tooltip:AddLine(source, 0.7, 0.8, 1, true) end
        local other = ns.BiSData and ns.BiSData.sources and ns.BiSData.sources[id]
        if other and other ~= source then tooltip:AddLine(other, 0.7, 0.8, 1, true) end
    end
    local prof = ns.Professions
    if prof and prof.On() and prof.ReagentUses then
        local count, name = prof.ReagentUses.Example(id)
        if count then tooltip:AddLine(ns.L("Used in %d recipes: %s"):format(count, name or "?")) end
    end
end

local function Apply()
    if P.StartSession then P.StartSession() end
    if not installed and P.On("lootInsights") then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Loot)
        installed = true
    end
    if not P.On("smartAlerts") then
        if events then events:UnregisterAllEvents() end
        CancelCraft()
        readyCraft, upgrade = nil, nil
        action, last = nil, nil
        if toast then toast:Hide() end
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", Changed)
    end
    for _, event in ipairs(SIGNALS) do events:RegisterEvent(event) end
    Changed()
end

function P.Set(key, value)
    local account = ns.AccountSettings()
    account[key] = value
    if key == "recentWindows" and not value then account.recentLaunches = nil end
    if key == "smartAlerts" or key == "lootInsights" then Apply() end
    ns.UI:RefreshPage(true)
end

ns.OnApply(Apply)
