-- RaidReady.lua: a snapshot for the open preparation window. Never spends gold or changes a list.
local ns = _G.NaowhForever
local RT = ns.RaidTools
local List = RT.RaidList
local Ready = {}
RT.Ready = Ready

local function Stock(id, stock, mail)
    if not stock[id] then
        local bags = C_Item.GetItemCount(id)
        stock[id] = { bags = bags, bank = math.max(0, C_Item.GetItemCount(id, true) - bags),
            mail = mail and mail[id] or 0 }
    end
    return stock[id]
end

local PLACES = { "bags", "bank", "mail" }

local function Allocate(row, stock, mail)
    for _, place in ipairs(PLACES) do
        for _, id in ipairs(row.ids) do
            local have = Stock(id, stock, mail)
            local n = math.min(row.buy, have[place])
            row[place], have[place], row.buy = row[place] + n, have[place] - n, row.buy - n
            if n > 0 and place ~= "bags" then
                row.collect = row.collect or {}
                row.collect[#row.collect + 1] = { id = id, count = n, place = place }
            end
            if row.buy == 0 then return end
        end
    end
end

local function Quote(row, picked, prices)
    for _, id in ipairs(row.ids) do
        if not picked or picked == id then
            if prices[id] == nil then prices[id] = ns.AuctionPrice and ns.AuctionPrice(id) or false end
            local price = prices[id]
            if not row.id then row.id = id end
            if price and price > 0 and (not row.price or price < row.price) then
                row.id, row.price = id, price
            end
        end
    end
    if not row.id then row.id = row.ids[1] end
    if row.price then row.cost = math.ceil(row.buy * row.price) end
end

function Ready.Plan(entries, mail, picks, skipPrices)
    local plan = { packed = 0, total = 0, unknown = 0, lines = {}, count = #entries }
    local stock, prices, rows = {}, {}, {}
    for i, entry in ipairs(entries) do
        local need = List.Need(entry)
        rows[i] = { entry = entry, ids = List.Items(entry), need = need, buy = need, bags = 0, bank = 0, mail = 0 }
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
        else
            plan.lines[#plan.lines + 1] = row
            if row.buy > 0 and not skipPrices then
                Quote(row, picks and picks[row.entry], prices)
                if row.cost then plan.total = plan.total + row.cost else plan.unknown = plan.unknown + 1 end
            end
        end
    end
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
    add("Lowest durability", lowest and ("%d%%"):format(math.floor(lowest * 100)) or ns.L("Unavailable"), lowest == 1)
    known = known and checked > 0
    local status = known and ns.L("Enchanted") or ns.L("Unavailable")
    add("Enchants", #bare > 0 and table.concat(bare, ", ") or status, known and #bare == 0)
end

function Ready.BuffCheck()
    local families = ns.BuffReminderData and ns.BuffReminderData.RAID
    if not families or C_Secrets.ShouldAurasBeSecret() then
        return { name = ns.L("Raid buffs"), value = ns.L("Unavailable") }
    end
    local _, class = UnitClass("player")
    local missing = {}
    for _, family in ipairs(families) do
        if BUFFS[family.key] and not (family.skip and family.skip[class]) then
            local found = family.camp and C_UnitAuras.GetPlayerAuraBySpellID(family.camp)
            for _, id in ipairs(family.spells) do
                if found then break end
                found = C_UnitAuras.GetPlayerAuraBySpellID(id)
            end
            if not found then missing[#missing + 1] = ns.L(family.name) end
        end
    end
    return { name = ns.L("Raid buffs"), ok = #missing == 0,
        value = #missing == 0 and ns.L("Core buffs active") or table.concat(missing, ", ") }
end

function Ready.Checks(plan)
    local rows = {}
    local function Add(name, value, ok)
        rows[#rows + 1] = { name = ns.L(name), value = value, ok = ok }
    end
    Add("Consumables", ns.L("%d/%d packed"):format(plan.packed, plan.count), plan.count > 0 and plan.packed == plan.count)
    Gear(Add)
    local buffs = Ready.BuffCheck()
    buffs.buffCheck = true
    rows[#rows + 1] = buffs
    local cd = RT.Cooldowns
    local cfg = cd.Settings().interrupt
    local rotation = cfg and cfg.enabled and cd.Interrupts.Rotation()
    local kick = cfg and cfg.enabled and ns.L("No rotation found") or ns.L("Off")
    if rotation then kick = rotation.label or ns.L("Group %d"):format(rotation.line) end
    Add("Interrupts", kick, rotation)
    if ns.Attunements and ns.Discovery and ns.Discovery.Attune then
        for _, entry in ipairs(ns.Attunements.list) do
            if entry.raid then
                local quest = entry.quest
                if type(quest) == "table" then quest = quest[ns.Discovery.Library.Side()] end
                local done = ns.Discovery.Attune.Have(entry) or (quest and C_QuestLog.IsQuestFlaggedCompleted(quest))
                Add(entry.dungeon, done and ns.L("Attuned") or ns.L("Check attunement"), done)
            end
        end
    else
        Add("Attunements", ns.L("Unavailable"))
    end
    return rows
end
