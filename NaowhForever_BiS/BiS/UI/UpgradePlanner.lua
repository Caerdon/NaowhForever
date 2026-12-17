-- UpgradePlanner.lua: compare the active list's upgrades with recorded runs and saved prices.
local ns = _G.NaowhForever
local B, Items = ns.BiS, ns.Shared.Items
local Parts = ns.Shared.Parts
local window, mode, missingOnly = nil, 1, false
local MODES = { "Gear gain", "Gain per hour", "Gain per gold", "Owned first", "Availability" }
local EVENTS = { "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED" }
local EMPTY = {}

local function Drop(id, dungeon)
    local chance, target
    for _, wing in ipairs(dungeon.wings) do
        for _, boss in ipairs(wing.bosses) do
            if not boss.trash and boss.chance then
                for i, item in ipairs(boss.loot or EMPTY) do
                    local pct = item == id and boss.chance[i]
                    if pct and pct > (chance or 0) and pct <= 100 then chance, target = pct, boss end
                end
            end
        end
    end
    if not target then return end
    local runs = ns.Journal and ns.Journal.Runs
    local seconds = runs and target.encounters and runs.AverageSplit(dungeon.key, target)
    if seconds and seconds > 0 then return chance, seconds * 100 / chance end
    return chance
end

local function Better(a, b)
    if a.score ~= b.score then return a.score > b.score end
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.slot < b.slot
end

function B.PlanUpgrades(list, sort, missing)
    local _, gains = B.Upgrades.Read(list)
    local rows, level = {}, UnitLevel("player")
    for slot, gain in pairs(gains) do
        local id = list.slots[slot]
        local owned = Items.Owned(id)
        if not (owned and missing) then
            local dungeon = B.Rankings.DropDungeon(id)
            local row = { id = id, slot = slot, gain = gain, owned = owned, dungeon = dungeon,
                source = ns.BiSSource(id) or ns.L("Source unknown") }
            local required = B.Rankings.ReqLevel(id)
            if required and required > level then row.required = required end
            if not owned then
                if dungeon then row.chance, row.seconds = Drop(id, dungeon) end
                local price = ns.AuctionPrice and ns.AuctionPrice(id)
                if price and price > 0 then row.price = price end
            end
            if sort == 2 then
                row.score = row.seconds and gain * 3600 / row.seconds or -1
            elseif sort == 3 then
                row.score = row.price and gain * 10000 / row.price or -1
            elseif sort == 4 then
                row.score = owned and 1 or 0
            elseif sort == 5 then
                row.score = row.required and -1 or owned and 3 or row.price and 2 or dungeon and 1 or 0
            else
                row.score = gain
            end
            rows[#rows + 1] = row
        end
    end
    table.sort(rows, Better)
    return rows
end

local function Inspect(row)
    if row.dungeon and ns.OpenJournalWindow then
        ns.OpenJournalWindow(row.dungeon, nil, nil, row.id)
    elseif row.price and ns.MarketShowPrices and ns.MarketShowPrices(row.id) then
        return
    else
        ns.OpenBisWindow()
    end
end

local function Link(row)
    if row.dungeon and ns.OpenJournalWindow then return "Dungeon Journal" end
    if row.price and ns.Market and ns.Market.On() then return "The Market" end
    return "BiS List"
end

local function Draw(self)
    self:Clear()
    local list = B.Lists.List()
    local spec = B.Lists.CurrentSpec()
    local rows = B.PlanUpgrades(list, mode, missingOnly)
    local have, total = B.Rankings.Had(list)
    self:Section(list.name or "BiS List")
    self:Add("metrics", "Owned", have .. "/" .. total, "Upgrades", #rows, "Specialization", spec and spec.name or "?")
    self:Note(ns.L("Rank by") .. "    " .. ns.L(MODES[mode]))
    self:Note(missingOnly and "Showing missing upgrades." or "Showing all positive upgrades, including items you own.")
    if mode == 5 then
        self:Note("Owned items first, then saved auction quotes and drops. Higher-level items sort last.")
    elseif mode == 2 then
        self:Note("Time uses your average time to reach the boss divided by drop chance. Excludes competition and resets.")
    elseif mode == 3 then
        self:Note("Prices are saved estimates. Missing quotes sort last. Check availability at the auction house.")
    end
    for _, id in pairs(list.slots) do
        if not Items.Refused(id) and not C_Item.IsItemDataCachedByID(id) then
            self.waiting, self.waitingFor[id] = true, true
            C_Item.RequestLoadItemDataByID(id)
        end
    end
    if self.waiting then self:Note("Loading item details...") end
    if #rows == 0 and not self.waiting then self:Note("No positive upgrades found. Check your list and stat weights.") end
    for _, row in ipairs(rows) do
        self:Space(10)
        self:SectionLink(Items.Name(row.id), Link(row), Inspect, row)
        local info = { Items.SlotName(row.slot), ns.L("+%.2f%% gear gain"):format(row.gain) }
        if row.required then info[#info + 1] = ns.L("Requires level %d"):format(row.required) end
        if row.owned then info[#info + 1] = ns.L("Already owned") end
        if row.price then info[#info + 1] = Parts.Coins(row.price) end
        if row.chance then info[#info + 1] = ns.L("%g%% drop"):format(row.chance) end
        if row.seconds then info[#info + 1] = ns.L("~%d min farming"):format(math.ceil(row.seconds / 60)) end
        if mode == 2 and row.score > 0 then info[#info + 1] = ns.L("%.2f%% per hour"):format(row.score) end
        if mode == 3 and row.score > 0 then info[#info + 1] = ns.L("%.3f%% per gold"):format(row.score) end
        self:Note(table.concat(info, "    "))
        self:Note(row.source)
    end
    self:Fit(EVENTS)
end

local function Sort(button)
    ns.DropdownMenu(button, function(root)
        for i, name in ipairs(MODES) do
            root:CreateRadio(ns.L(name), function() return mode == i end, function()
                mode = i
                window:Present()
            end)
        end
    end)
end

local function Filter()
    missingOnly = not missingOnly
    window:Present()
end

local function Changed()
    if not window then return end
    if B.On() then window:Update() else window:Hide() end
end

function ns.OpenUpgradePlanner()
    if not B.On() then return ns.Print(ns.L("Enable BiS List first.")) end
    if not window then
        window = ns.Shared.View.Report("upgradePlanner", "Upgrade Planner", "Weighted gains for your active BiS list",
            "BiS List", Draw, { { "Rank by", Sort }, { "All / Missing", Filter, 120 },
                { "Refresh", Changed }, { "BiS List", ns.OpenBisWindow } })
        if ns.AuctionPricesChanged then hooksecurefunc(ns, "AuctionPricesChanged", Changed) end
    end
    window:Present()
end

B.OnListChange(Changed)
B.Settings.OnChange(function(key) if key == "bis" then Changed() end end)
ns.OnApply(Changed)
