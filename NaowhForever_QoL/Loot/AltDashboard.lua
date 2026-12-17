-- AltDashboard.lua: compare the last recorded state of each character without polling offline alts.
local ns = _G.NaowhForever
local C, S = ns.Characters, ns.QoLSettings
local Parts = ns.Shared.Parts
local window, realm, order
local NONE = {}
local MODES = { "Level", "Gold", "Item Level", "Rested", "Next reset", "Crafts ready" }

local function Clock(seconds)
    local minutes = math.ceil(math.max(0, seconds) / 60)
    if minutes < 60 then return ("%dm"):format(minutes) end
    return ("%dh %02dm"):format(math.floor(minutes / 60), minutes % 60)
end

local function Compare(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.label < b.label
end

function C.Dashboard(list, now, filter, mode)
    local data = { rows = {}, gold = 0, ready = 0, locks = 0, unknown = 0 }
    for _, c in ipairs(list) do
        if not filter or c.realm == filter then
            local row = { char = c, label = c.name .. " - " .. (c.realm or "?"), ready = 0, locks = {}, crafts = {} }
            data.rows[#data.rows + 1] = row
            data.gold = data.gold + (c.money or 0)
            if not c.money then data.unknown = data.unknown + 1 end
            row.rested = C.Rested(c, now)
            for _, lock in ipairs(c.locks or NONE) do
                if lock.expires > now then
                    local left = lock.expires - now
                    row.nextReset = math.min(row.nextReset or left, left)
                    local progress = lock.total and lock.total > 0 and (" %d/%d"):format(lock.done or 0, lock.total) or ""
                    row.locks[#row.locks + 1] = lock.name .. progress .. " (" .. Clock(left) .. ")"
                    data.locks = data.locks + 1
                end
            end
            for _, cd in pairs(c.cooldowns or NONE) do
                local left = cd.ready - now
                if left <= 0 then row.ready = row.ready + 1 end
                row.crafts[#row.crafts + 1] = cd.name .. " (" .. (left <= 0 and ns.L("Ready") or Clock(left)) .. ")"
            end
            table.sort(row.crafts)
            table.sort(row.locks)
            data.ready = data.ready + row.ready
            local scores = { c.level, c.money, c.ilvl, row.rested, row.nextReset and -row.nextReset, row.ready }
            row.score = scores[mode or 1] or -math.huge
        end
    end
    table.sort(data.rows, Compare)
    return data
end

local function Draw(self)
    self:Clear()
    local now = time()
    local data = C.Dashboard(C.List(), now, realm, order)
    self:Section(realm or "All realms", #data.rows)
    self:Add("metrics", "Recorded wealth", #data.rows > data.unknown and Parts.Coins(data.gold) or ns.L("Unknown"),
        "Active lockouts", data.locks, "Crafts ready", data.ready)
    if data.unknown > 0 then self:Note(ns.L("Unknown balances: %d"):format(data.unknown)) end
    self:Note(ns.L("Sorted by %s. Offline values are estimates from your last visit."):format(ns.L(MODES[order or 1])))
    if #data.rows == 0 then self:Note("No snapshots yet. Log into a character with Characters enabled.") end
    local reset = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset()
    for _, row in ipairs(data.rows) do
        local c = row.char
        self:Space(10)
        self:Section(row.label)
        local details = { ns.L("Level") .. " " .. (c.level or "?"), c.money and Parts.Coins(c.money) or "?",
            ns.L("Item Level") .. " " .. (c.ilvl or "?") .. ns.L(" (best %s)"):format(c.bestEquipped or c.ilvl or "?") }
        if row.rested then details[#details + 1] = ns.L("%.0f%% rested"):format(row.rested * 100) end
        if c.seen then details[#details + 1] = ns.L("Seen %s ago"):format(Clock(now - c.seen)) end
        self:Note(table.concat(details, "    "))
        local profs = {}
        for _, prof in ipairs(c.profs or NONE) do
            profs[#profs + 1] = ("%s %s/%s"):format(prof.name, prof.rank or "?", prof.max or "?")
        end
        if #profs > 0 then self:Note(table.concat(profs, "   ")) end
        if #row.crafts > 0 then self:Note(table.concat(row.crafts, "   ")) end
        local stale = ns.Planning and not ns.Planning.CurrentLocks(c, now, reset)
        if stale then
            self:Note("No current lockout snapshot. Log in on this character to update it.")
        end
        if #row.locks > 0 then self:Note(table.concat(row.locks, "   "))
        elseif not stale then
            self:Note(c.locksAt and "No active lockouts recorded." or "Lockouts not recorded yet.")
        end
    end
    self:Fit(NONE)
end

local function Sort(button)
    ns.DropdownMenu(button, function(root)
        for i, name in ipairs(MODES) do
            root:CreateRadio(ns.L(name), function() return (order or 1) == i end, function()
                order = i
                window:Present()
            end)
        end
    end)
end

local function Realm(button)
    ns.DropdownMenu(button, function(root)
        local function Pick(name)
            root:CreateRadio(name or ns.L("All realms"), function() return realm == name end, function()
                realm = name
                window:Present()
            end)
        end
        Pick(nil)
        local last
        for _, c in ipairs(C.List()) do
            if c.realm and c.realm ~= last then Pick(c.realm) end
            last = c.realm
        end
    end)
end

local function Refresh()
    RequestRaidInfo()
    window:Update()
end

function ns.OpenAltDashboard()
    if not C.On() then return ns.Print(ns.L("Turn on Characters under Bags, Loot & Mail > Loot to track professions and reputations.")) end
    if not window then
        window = ns.Shared.View.Report("altDashboard", "Alt Dashboard", "Last recorded on each character",
            "QoL/Loot & Items", Draw, { { "Realm", Realm }, { "Sort", Sort }, { "Refresh", Refresh },
                { "Characters", ns.OpenCharacters, 112 } })
        C.dashboardChanged = function() window:Update() end
    end
    window:Present()
    RequestRaidInfo()
end

local function Apply()
    if not window then return end
    if C.On() then window:Update() else window:Hide() end
end

S.OnChange(function(key)
    if key == "characters" or key == "taskList" or key == "enabled" then Apply() end
end)
ns.OnApply(Apply)
