-- RaidReady.lua: a snapshot for the open preparation window. Never spends gold or changes a list.
local ns = _G.NaowhForever
local RT = ns.RaidTools
local List = RT.RaidList
local Ready = {}
RT.Ready = Ready

-- Confirmed purchases are in transit until an inventory snapshot accounts for them.
local pending = {}
local function InTransit(id, have)
    local receipt = pending[id]
    if not receipt then return 0 end
    local arrived = math.max(0, have - receipt.last)
    receipt.last = have
    receipt.left = math.max(0, receipt.left - arrived)
    if receipt.left == 0 then pending[id] = nil end
    return receipt.left
end

function Ready.Bought(id, count, mail)
    if not id or not count or count <= 0 then return end
    local have = C_Item.GetItemCount(id, true) + (mail and mail[id] or 0)
    pending[id] = { left = InTransit(id, have) + count, last = have }
end

local function Stock(id, stock, mail)
    if not stock[id] then
        local bags = C_Item.GetItemCount(id)
        stock[id] = { bags = bags, bank = math.max(0, C_Item.GetItemCount(id, true) - bags),
            mail = mail and mail[id] or 0, transit = 0 }
        if pending[id] then
            local item = stock[id]
            item.transit = InTransit(id, item.bags + item.bank + item.mail)
        end
    end
    return stock[id]
end

local PLACES = { "bags", "bank", "mail", "transit" }

local function Allocate(row, stock, mail)
    for _, place in ipairs(PLACES) do
        for _, id in ipairs(row.ids) do
            local have = Stock(id, stock, mail)
            local n = math.min(row.buy, have[place])
            row[place], have[place], row.buy = row[place] + n, have[place] - n, row.buy - n
            if n > 0 and place == "bags" then row.bagItem = row.bagItem or id end
            if n > 0 and place ~= "bags" then
                row.collect = row.collect or {}
                row.collect[#row.collect + 1] = { id = id, count = n, place = place }
            end
            if row.buy == 0 then return end
        end
    end
end

local function Better(a, b)
    if a.score ~= b.score then return a.score > b.score end
    if a.price ~= b.price then return (a.price or math.huge) < (b.price or math.huge) end
    return a.index < b.index
end

-- Priority encodes each required level in steps of 1000, with role favorites above ordinary tiers.
local function Comparable(best, candidate)
    return math.floor(best.score / 1000) - math.floor(candidate.score / 1000) <= 10
end

local function Quote(row, picked, prices, profile, request)
    local group = List.Group(row.entry)
    local options = {}
    local manual
    for index, id in ipairs(row.ids) do
        if prices[id] == nil then prices[id] = ns.AuctionPrice and ns.AuctionPrice(id) or false end
        local price = prices[id]
        if not price or price <= 0 then price = nil end
        local score = 0
        if group and picked ~= "cheapest" then score = List.Priority(group, profile, id, request) end
        local option = { id = id, price = price, score = score, index = index }
        if score then options[#options + 1] = option end
        if picked == id then manual = option end
    end
    table.sort(options, Better)
    local top = options[1]
    local choice = manual or top
    if not choice then return end
    local mode = profile and profile.mode or 2
    local alternative
    for _, option in ipairs(options) do
        -- Food and flask role matches outrank generic fallbacks in every automatic mode.
        local suitable = top.score < 900000 or option.score >= 900000
        local comparable = Comparable(top, option)
        if option.price and suitable then
            if not manual and group and (mode == 3 or (mode == 2 and comparable))
                and (not choice.price or option.price < choice.price) then choice = option end
        end
    end
    if manual and not manual.score then row.warning = "Check level or equipment before buying." end
    if top and choice ~= top and not manual then
        row.upgrade = top
        if top.price and choice.price then row.saved = math.ceil(row.buy * top.price) - math.ceil(row.buy * choice.price) end
    end
    for _, option in ipairs(options) do
        if option.id ~= choice.id and option.price and Comparable(top, option)
            and (not choice.price or option.price < choice.price)
            and (not alternative or option.price < alternative.price) then alternative = option end
    end
    row.id, row.price, row.alternative = choice.id, choice.price, alternative
    if row.price then row.cost = math.ceil(row.buy * row.price) end
    if alternative then
        alternative.cost = math.ceil(row.buy * alternative.price)
        if row.cost then alternative.saving = row.cost - alternative.cost end
    end
end

local buffGroups = { wizardOil = "coating", manaOil = "coating", stones = "coating" }
local function Review(rows, profile)
    local seen, buffs = {}, {}
    for _, row in ipairs(rows) do
        local id = row.id or row.entry.item
        local group = List.Group(row.entry) or List.ItemGroup(id)
        local family = buffGroups[group] or group
        if not row.warning and group and profile and List.OffRole(group, profile.role) then
            row.warning = "Outside your selected role's preset. Check before buying."
        end
        if id and seen[id] then
            row.warning = "Also requested on another line. Check the combined quantity."
        elseif family and buffs[family] then
            row.warning = "Overlapping buff categories. Check whether you need both."
        end
        if family then buffs[family] = true end
        if id then seen[id] = true end
    end
end

function Ready.Plan(entries, mail, picks, skipPrices, request, includeSupplies)
    local plan = { packed = 0, total = 0, unknown = 0, lines = {}, count = #entries }
    local profile = not skipPrices and List.Profile()
    plan.profile = profile
    if not skipPrices then plan.packedItems = {} end
    local stock, prices, rows = {}, {}, {}
    for i, entry in ipairs(entries) do
        local need = List.Need(entry)
        rows[i] = { entry = entry, ids = List.Items(entry), need = need, buy = need, bags = 0, bank = 0, mail = 0, transit = 0 }
    end
    -- Reserve specific requests before categories, then follow list order within each group.
    for pass = 1, 2 do
        for _, row in ipairs(rows) do
            if (#row.ids == 1) == (pass == 1) then Allocate(row, stock, mail) end
        end
    end
    for _, row in ipairs(rows) do
        if row.bags == row.need then
            plan.packed = plan.packed + 1
            if plan.packedItems then plan.packedItems[row.entry] = row.bagItem end
        else
            plan.lines[#plan.lines + 1] = row
            if row.buy > 0 and not skipPrices then
                Quote(row, picks and picks[row.entry], prices, profile, request)
                if row.cost then plan.total = plan.total + row.cost else plan.unknown = plan.unknown + 1 end
            end
        end
    end
    if not skipPrices then Review(rows, profile) end
    if includeSupplies then plan.supplies = rows end
    return plan
end

local GEAR = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Finger 1", [12] = "Finger 2",
    [13] = "Trinket 1", [14] = "Trinket 2", [15] = "Back", [16] = "Main Hand", [17] = "Off Hand" }
local BUFFS = { stamina = true, wild = true, intellect = true }

local function Gear(add)
    local missing, bare, lowest = {}, {}, nil
    local enchants = ns.BiSEnchants and ns.BiS and ns.BiS.Enchants
    local known, checked = enchants ~= nil, 0
    for slot = 1, 18 do
        local cur, max = GetInventoryItemDurability(slot)
        if max and max > 0 then lowest = math.min(lowest or 1, cur / max) end
        if GEAR[slot] then
            local id = GetInventoryItemID("player", slot)
            if not id then
                if slot ~= 17 then missing[#missing + 1] = ns.L(GEAR[slot]) end
            elseif enchants and enchants.SLOTS[slot] then
                local link = GetInventoryItemLink("player", slot)
                if link then
                    local can, current = enchants.Enchantable(link)
                    if can then checked = checked + 1 end
                    if can and current == 0 then bare[#bare + 1] = ns.L(GEAR[slot]) end
                else
                    known = false
                end
            end
        end
    end
    add("Equipment", #missing == 0 and ns.L("Core slots filled") or table.concat(missing, ", "), #missing == 0)
    local warning = lowest and lowest >= 0.5 and lowest <= 0.8
    add("Lowest durability", lowest and ("%d%%"):format(math.floor(lowest * 100)) or ns.L("Unavailable"),
        lowest and lowest > 0.8, warning and "recommended" or "required")
    known = known and checked > 0
    local status = known and ns.L("Enchanted") or ns.L("Unavailable")
    add("Enchants", #bare > 0 and table.concat(bare, ", ") or status, known and #bare == 0, "recommended")
end

function Ready.BuffCheck(role)
    if not IsInGroup() then
        return { name = ns.L("Raid buffs"), value = ns.L("Awaiting group"), severity = "info" }
    end
    local families = ns.BuffReminderData and ns.BuffReminderData.RAID
    if not families or C_Secrets.ShouldAurasBeSecret() then
        return { name = ns.L("Raid buffs"), value = ns.L("Unavailable") }
    end
    local _, class = UnitClass("player")
    local missing, optional = {}, true
    for _, family in ipairs(families) do
        if BUFFS[family.key] and not (family.skip and family.skip[class]) then
            local found = family.camp and C_UnitAuras.GetPlayerAuraBySpellID(family.camp)
            for _, id in ipairs(family.spells) do
                if found then break end
                found = C_UnitAuras.GetPlayerAuraBySpellID(id)
            end
            if not found then
                missing[#missing + 1] = ns.L(family.name)
                if family.key ~= "intellect" or (role ~= "tank" and role ~= "strength" and role ~= "agility") then
                    optional = false
                end
            end
        end
    end
    return { name = ns.L("Raid buffs"), ok = #missing == 0,
        severity = #missing > 0 and optional and "recommended" or "required",
        value = #missing == 0 and ns.L("Core buffs active") or table.concat(missing, ", ") }
end

function Ready.Checks(plan)
    local rows = {}
    local function Add(name, value, ok, severity)
        rows[#rows + 1] = { name = ns.L(name), value = value, ok = ok, severity = severity or "required" }
    end
    Add("Consumables", ns.L("%d/%d packed"):format(plan.packed, plan.count), plan.count > 0 and plan.packed == plan.count)
    if plan.count == 0 then
        rows[1].empty = true
        rows[1].value = ns.L("Add items to your Raid List first.")
    end
    Gear(Add)
    local role = List.DetectedRole()
    local buffs = Ready.BuffCheck(role)
    buffs.role = role
    buffs.buffCheck = true
    rows[#rows + 1] = buffs
    local cd = RT.Cooldowns
    local cfg = cd.Settings().interrupt
    local rotation = cfg and cfg.enabled and cd.Interrupts.Rotation()
    local kick = cfg and cfg.enabled and ns.L("No rotation found") or ns.L("Off")
    if rotation then kick = rotation.label or ns.L("Group %d"):format(rotation.line) end
    Add("Interrupts", kick, rotation, "info")
    local target = List.TargetRaid()
    if target == "Onyxia's Lair" then
        -- Finishing the chain or banking the amulet does not put it in the player's bags.
        local carried = C_Item.GetItemCount(16309) > 0
        local status = carried and ns.L("Drakefire Amulet packed")
            or C_Item.GetItemCount(16309, true) > 0 and ns.L("Collect the Drakefire Amulet from your bank.")
            or ns.L("Bring the Drakefire Amulet.")
        Add(target, status, carried)
        rows[#rows].attunement = true
    end
    return rows
end

-- Keep optional reminders visible without giving them weight in the score.
function Ready.Assess(checks)
    local lines, unknown, passed, required = {}, 0, 0, 0
    local groups = { {}, {}, {}, {}, {} }
    for _, row in ipairs(checks) do
        local optional = row.severity == "recommended" or row.severity == "info"
        local unavailable = row.value == ns.L("Unavailable")
        if not optional then
            required = required + 1
            if row.ok then passed = passed + 1
            elseif unavailable then unknown = unknown + 1 end
        end
        local rank = row.ok and 5 or row.severity == "info" and 4 or row.severity == "recommended" and 3
            or unavailable and 2 or 1
        local group = groups[rank]
        group[#group + 1] = row
    end
    for _, group in ipairs(groups) do
        for _, row in ipairs(group) do lines[#lines + 1] = row end
    end
    local known = required - unknown
    return lines, { passed = passed, known = known, missing = known - passed, unknown = unknown,
        completed = #groups[5], warnings = #groups[3], complete = required > 0 and passed == required,
        percent = known > 0 and ("%d%%"):format(math.floor(100 * passed / known + 0.5)) or "-" }
end
