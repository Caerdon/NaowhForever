-- BuffsCard.lua: the Buffs & Consumables card on the AuraBuffs/Settings page, with its preview.
local ns = _G.NaowhForever

local A = ns.AuraBuffs
local S = A.Settings
local D = ns.BuffReminderData
local T = ns.THEME
local R, Cell = A.Buffs, A.BuffCell

local Settings = ns.Shared and ns.Shared.Settings
if not Settings then return end
local Group = Settings.Group

local STAGE_H, NOTE_Y, NOTE_SIZE, STAGE_MARGIN = 120, A.Style.STAGE_NOTE_Y, A.Style.STAGE_NOTE_SIZE, A.Style.STAGE_MARGIN
local MINUTES_RANGE, ICON_RANGE, TEXT_RANGE = { 0, 10, 1 }, { 20, 96, 1 }, ns.Shared.Style.HUD_TEXT_RANGE
local SECONDS_RANGE = { 0, MINUTES_RANGE[2] * A.C.SECONDS, 5 }
local HOURS_RANGE = { 0, 24, 1 }
local ICON_MODES = { { default = "Default", last = "Last Used" }, { "default", "last" } }
local ORDER_BUFFS = 10
local PREVIEW = A.BuffPreview
local RAID_SAMPLE = #PREVIEW
local SLEEPING_BAG = ns.Shared.Items.SLEEPING_BAG
local STATES = {
    { key = "raid", label = "In a Raid", tip = "In a raid, with each reminder you show in raids." },
    { key = "world", label = "Open World", tip = "Out in the world, with each reminder you show in the world." },
    { key = "resting", label = "Resting", tip = "In a city or an inn, where Hide While Resting hides them.",
      needs = "hideResting" },
}

local OFF = ns.L("Turn on Buff Reminders")
local NEEDS_RAID = ns.L("Needs Raid Buff Reminders")
local NEEDS_PERSONAL = ns.L("Needs Personal Buff Reminders")
local NEEDS_WEAPON = ns.L("Needs Weapon Enhancement Reminder")
local NEEDS_RANGE = ns.L("Needs Show Buff Range")
local NEEDS_THORNS = ns.L("Needs Thorns")
local NEEDS_PROFESSIONS = ns.L("Needs Profession Cooldown Reminders")
local NEEDS_ROW = ns.L("Needs Consumables on Their Own Row")
local TEXT_WEAPON = "Weapon Enhancement"
local TEXT_AT_60 = "Hide in the World at Level 60"
local TEXT_CARRIED = "Off: a reminder even with none in your bags, so you know to buy some."
local TEXT_PICK = "Off: no reminder for this kind."
local TEXT_GROUP_PICK = "Off: no reminder for this group, even with one in your bags."
local NEEDS_OTHER = ns.L("Needs Other Buffs Reminder")
local TEXT_NOTHING = ns.L("Nothing to remind you of here.")
local TEXT_BLESSINGS = ns.L("Off by default: the Blessings module covers them.")
local TEXT_CONSUMABLE_PICKS = "Consumables to Remind"
local TEXT_ELIXIR_PICKS = "Elixirs to Remind"
local TEXT_SCROLL_PICKS = "Scrolls to Remind"
local TEXT_OTHER_PICKS = "Other Buffs to Remind"
local TEXT_RAID_PICKS = "Raid Buffs to Remind"
local TEXT_PERSONAL_PICKS = "Personal Buffs to Remind"
local TEXT_THORNS_TANK = "Thorns Only on Tank"
local TEXT_TYPED = "Your Spell"
local TEXT_REMOVE = "Remove"
local TEXT_UNKNOWN = ns.L("Unknown spell")
local MAX_TYPED = 8
local TEXT_PET_FOODS = "Pet Food"
local TEXT_PET_FOOD = "Your Pet's Food"
local TEXT_UNKNOWN_ITEM = ns.L("Unknown item")
local NEEDS_FEED_PET = ns.L("Needs Feed Pet")
local MAX_PET_FOODS = 8

local PERSONAL, ALL_PERSONAL = {}, {}
local _, playerClass = UnitClass("player")
for _, family in ipairs(D.PERSONAL) do
    if family.class == playerClass then PERSONAL[#PERSONAL + 1] = family end
end
for _, family in ipairs(PERSONAL) do ALL_PERSONAL[#ALL_PERSONAL + 1] = family end
for _, family in ipairs(D.PERSONAL) do
    if family.class ~= playerClass then ALL_PERSONAL[#ALL_PERSONAL + 1] = family end
end

local Enabled = A.Enabled
local RaidBuffsOn = A.Needs("raidBuffs")
local PersonalBuffsOn = A.Needs("personalBuffs")
local WeaponOn = A.Needs("weaponEnhancements")
local OtherOn = A.Needs("otherBuffs")
local ProfessionsOn = A.Needs("professionCooldowns")
local RowOn = A.Needs("consumablesRow")

local function RangeOn()
    return RaidBuffsOn() and S.Get("raidBuffRange") and true or false
end

local function ShownIn(kind, state)
    return R.ShowsHere(kind, state == "raid" and "raid" or "none")
end

local function NewPreview(stage)
    local shot = CreateFrame("Frame", nil, stage)
    shot:SetAllPoints()
    shot.row = CreateFrame("Frame", nil, shot)
    shot.cells = {}
    for i = 1, #PREVIEW do shot.cells[i] = Cell.New(shot.row) end
    shot.personal = Cell.New(shot.row)
    shot.bag = Cell.New(shot.row)
    shot.note = ns.Font(shot, NOTE_SIZE, nil, T.muted)
    shot.note:SetPoint("BOTTOM", 0, NOTE_Y)
    return shot
end

local function Fit(shot)
    local row = shot.row
    local w, h = row:GetWidth(), row:GetHeight()
    local roomW = shot:GetWidth() - STAGE_MARGIN * 2
    local roomH = shot:GetHeight() - STAGE_MARGIN * 2 - NOTE_Y * 2
    local scale = 1
    if roomW > 0 and w > roomW then scale = roomW / w end
    if roomH > 0 and h > 0 and h * scale > roomH then scale = roomH / h end
    row:SetScale(scale)
    row:ClearAllPoints()
    row:SetPoint("CENTER", shot, "CENTER", 0, NOTE_Y / scale)
end

local function PersonalSample()
    if not S.Get("personalBuffs") then return nil end
    for _, family in ipairs(PERSONAL) do
        if R.PersonalPicked(family) then return family.spells[1] end
    end
end

local function PaintPreview(shot, state)
    local size = S.Get("iconSize")
    local consumables = state ~= "resting" and ShownIn("consumables", state)
    local raid = ShownIn("raidBuffs", state) and R.RaidSample()
    local personal = state ~= "resting" and ShownIn("personalBuffs", state) and PersonalSample()
    local bag = state == "world" and S.Get("sleepingBag")
    local split = S.Get("consumablesRow")
    local n, main, extra, placed = 0, 0, 0, {}
    local function Put(cell, icon, count, consumable)
        n = n + 1
        placed[n] = cell
        local below = split and consumable
        if below then extra = extra + 1 else main = main + 1 end
        Cell.Place(cell, shot.row, below and extra or main, size, icon, count, Cell.Line(consumable))
    end
    for i = 1, RAID_SAMPLE - 1 do
        local p = PREVIEW[i]
        local on = consumables and R.ConsumablePicked(p.kind)
        if on then
            Put(shot.cells[i], p.item and C_Item.GetItemIconByID(p.item) or C_Spell.GetSpellTexture(p.spell), p.count, true)
        end
        shot.cells[i]:SetShown(on)
    end
    if bag then Put(shot.bag, C_Item.GetItemIconByID(SLEEPING_BAG)) end
    shot.bag:SetShown(bag and true or false)
    if personal then Put(shot.personal, C_Spell.GetSpellTexture(personal)) end
    shot.personal:SetShown(personal and true or false)
    local raidCell = shot.cells[RAID_SAMPLE]
    if raid then
        local count = PREVIEW[RAID_SAMPLE].count
        Put(raidCell, C_Spell.GetSpellTexture(raid), S.Get("raidBuffRange") and ("1/" .. count) or count)
    end
    raidCell:SetShown(raid and true or false)
    Cell.Fit(shot.row, math.max(main, extra), size, Cell.Lines())
    if split then Cell.Center(shot.row, placed, size, main, extra) end
    Fit(shot)
    shot.note:SetText(n == 0 and TEXT_NOTHING or "")
end

local function Summary(store)
    local parts = {}
    if store.Get("raidBuffs") then parts[#parts + 1] = ns.L("raid buffs") end
    if store.Get("personalBuffs") and #PERSONAL > 0 then parts[#parts + 1] = ns.L("personal buffs") end
    if store.Get("sleepingBag") then parts[#parts + 1] = ns.L("Sleeping Bag") end
    return #parts > 0 and table.concat(parts, ", ") or nil
end

local function ClassRow(row, family)
    local color = RAID_CLASS_COLORS[family.class]
    row.labelColor = family.class == playerClass and color or T.muted
    row.note = function()
        return color:WrapTextInColorCode(LOCALIZED_CLASS_NAMES_MALE[family.class] or family.class)
    end
    return row
end

local function PickRow(family)
    return { key = "raidBuffPicks", field = family.key, label = family.name, toggle = true,
        needs = RaidBuffsOn, why = NEEDS_RAID,
        help = family.help or family.class == "PALADIN" and TEXT_BLESSINGS or nil,
        get = function() return R.Picked(family) end,
        set = function(on)
            local picks = {}
            for k, v in pairs(S.Get("raidBuffPicks")) do picks[k] = v end
            picks[family.key] = on
            S.Set("raidBuffPicks", picks)
        end }
end

local function ConsumableRow(category)
    return { key = "consumablePicks", field = category, label = A.CATEGORY_NAMES[category], toggle = true,
        needs = Enabled, why = OFF, help = TEXT_PICK,
        get = function() return R.ConsumablePicked(category) end,
        set = function(on)
            local picks = {}
            for k, v in pairs(S.Get("consumablePicks")) do picks[k] = v end
            picks[category] = on
            S.Set("consumablePicks", picks)
        end }
end

local function GroupRow(group, label, needs, why)
    return { key = "groupPicks", field = group.key, label = label, toggle = true, needs = needs, why = why,
        help = TEXT_GROUP_PICK,
        get = function() return R.GroupPicked(group.key) end,
        set = function(on)
            local picks = {}
            for k, v in pairs(S.Get("groupPicks")) do picks[k] = v end
            picks[group.key] = on
            S.Set("groupPicks", picks)
        end }
end

local function CarriedRow(category, label, needs, why)
    return { key = "carriedPicks", field = category, label = label, toggle = true, needs = needs, why = why,
        help = TEXT_CARRIED,
        get = function() return R.Carried(category) end,
        set = function(on)
            local picks = {}
            for k, v in pairs(S.Get("carriedPicks")) do picks[k] = v end
            picks[category] = on
            S.Set("carriedPicks", picks)
        end }
end

local function PersonalRow(family)
    return ClassRow({ key = "personalBuffPicks", field = family.key, label = family.name, toggle = true,
        needs = PersonalBuffsOn, why = NEEDS_PERSONAL, help = family.help,
        get = function() return R.PersonalPicked(family) end,
        set = function(on)
            local picks = {}
            for k, v in pairs(S.Get("personalBuffPicks")) do picks[k] = v end
            picks[family.key] = on
            S.Set("personalBuffPicks", picks)
        end }, family)
end

local function TankRow(family)
    return ClassRow({ key = "thornsTankOnly", label = TEXT_THORNS_TANK, toggle = true,
        needs = function() return PersonalBuffsOn() and R.PersonalPicked(family) end, why = NEEDS_THORNS,
        help = "Reminds you to put Thorns on your group's tank, or on yourself while solo." }, family)
end

local function TypedSpell(i)
    local family = R.CustomBuffs()[i]
    return family and family.spells[1]
end

local function TypedRow(i)
    return { label = TEXT_TYPED, buttonText = TEXT_REMOVE, needs = PersonalBuffsOn, why = NEEDS_PERSONAL,
        help = "Stops reminding you of this spell.",
        hidden = function() return TypedSpell(i) == nil end,
        note = function()
            local id = TypedSpell(i)
            return id and ((C_Spell.GetSpellName(id) or TEXT_UNKNOWN) .. " (" .. id .. ")") or ""
        end,
        button = function()
            local keep = {}
            for n, family in ipairs(R.CustomBuffs()) do
                if n ~= i then keep[#keep + 1] = family.spells[1] end
            end
            S.Set("personalBuffExtra", table.concat(keep, ", "))
        end }
end

local function FeedPetOn(family)
    return function() return PersonalBuffsOn() and R.PersonalPicked(family) end
end

local function PetFoodRows(family)
    local list = {
        ClassRow({ key = "petFoods", label = TEXT_PET_FOODS, text = true, wide = true,
            needs = FeedPetOn(family), why = NEEDS_FEED_PET,
            help = "Item IDs of the foods to feed your pet, first choice first, separated by spaces or commas. "
                .. "Dropping a food on the Feed Pet reminder adds it here." }, family),
    }
    for i = 1, MAX_PET_FOODS do
        list[#list + 1] = { label = TEXT_PET_FOOD, buttonText = TEXT_REMOVE, needs = FeedPetOn(family),
            why = NEEDS_FEED_PET, help = "Stops feeding your pet this food.",
            hidden = function() return R.PetFoods()[i] == nil end,
            note = function()
                local id = R.PetFoods()[i]
                if not id then return "" end
                local name = C_Item.GetItemNameByID(id)
                if not name then C_Item.RequestLoadItemDataByID(id) end
                return (name or TEXT_UNKNOWN_ITEM) .. " (" .. id .. ")"
            end,
            button = function()
                local keep = {}
                for n, id in ipairs(R.PetFoods()) do
                    if n ~= i then keep[#keep + 1] = id end
                end
                S.Set("petFoods", table.concat(keep, ", "))
            end }
    end
    return list
end

local rows = {
    Group("Consumables"),
    { key = "consumablesWorld", label = "Show in the World", toggle = true, needs = Enabled, why = OFF },
    { key = "consumablesDungeon", label = "Show in Dungeons", toggle = true, needs = Enabled, why = OFF },
    { key = "consumablesRaid", label = "Show in Raids", toggle = true, needs = Enabled, why = OFF },
    { key = "consumablesPvP", label = "Show in Battlegrounds", toggle = true, needs = Enabled, why = OFF },
    { key = "consumablesMaxHide", label = TEXT_AT_60, toggle = true, needs = Enabled, why = OFF,
      help = "At level 60, consumable reminders stay out of the open world." },
    { key = "consumablesMinutes", label = "Warn With Minutes Left", slider = MINUTES_RANGE, unit = " min",
      needs = Enabled, why = OFF,
      help = "A consumable or personal buff with less time than this left counts as missing." },
    { key = "weaponEnhancements", label = "Weapon Enhancement Reminder", toggle = true, needs = Enabled, why = OFF,
      help = "A reminder when a weapon has no sharpening stone, weightstone or oil on it." },
    { key = "otherBuffs", label = "Other Buffs Reminder", toggle = true, needs = Enabled, why = OFF,
      help = "Jujus, Zanza, Dire Maul drinks, Dragonbreath Chili and more you carry, when their buff is missing." },
    { key = "consumableTimers", label = "Consumable Timers", toggle = true, needs = Enabled, why = OFF,
      help = "Keeps food, flask, elixir and scroll icons on screen with their time left, in combat too." },
    { key = "leftClickMainHand", label = "Left-Click Main Hand", toggle = true, needs = Enabled, why = OFF,
      help = "Left-click puts a poison, stone or oil on your main hand, right-click on your off hand." },
    { key = "sleepingBag", label = "Sleeping Bag Reminder", toggle = true, needs = Enabled, why = OFF,
      help = "Your Cozy Sleeping Bag out in the world, when it is ready and Well-Rested is missing." },
    { key = "elementalAttractor", label = "Elemental Attractor Reminder", toggle = true, needs = Enabled, why = OFF,
      help = "Your Elemental Attractor in the world and dungeons, when Magical Awareness is missing." },
    { key = "hideResting", label = "Hide While Resting", toggle = true, needs = Enabled, why = OFF,
      help = "No consumable or personal buff reminders in cities and inns." },
    { key = "buffsHideCombat", label = "Hide in Combat", toggle = true, needs = Enabled, why = OFF,
      help = "Hides the reminder row while you are in combat." },
    Group(TEXT_CONSUMABLE_PICKS),
}
for _, category in ipairs(A.CATEGORY_ORDER) do rows[#rows + 1] = ConsumableRow(category) end
rows[#rows + 1] = Group("Only If I Carry One")
for _, category in ipairs(A.CATEGORY_ORDER) do
    if not D.DEFAULT_GROUPS[category].carried then
        rows[#rows + 1] = CarriedRow(category, A.CATEGORY_NAMES[category], Enabled, OFF)
    end
end
rows[#rows + 1] = CarriedRow("weapon", TEXT_WEAPON, WeaponOn, NEEDS_WEAPON)
rows[#rows + 1] = Group(TEXT_ELIXIR_PICKS, true)
for _, elixir in ipairs(D.ELIXIRS) do rows[#rows + 1] = GroupRow(elixir, elixir.stat, Enabled, OFF) end
rows[#rows + 1] = Group(TEXT_SCROLL_PICKS, true)
for _, scroll in ipairs(D.SCROLLS) do rows[#rows + 1] = GroupRow(scroll, scroll.stat, Enabled, OFF) end
rows[#rows + 1] = Group(TEXT_OTHER_PICKS, true)
for _, family in ipairs(D.OTHER) do rows[#rows + 1] = GroupRow(family, family.name, OtherOn, NEEDS_OTHER) end
rows[#rows + 1] = Group("Raid Buffs", true)
rows[#rows + 1] = { key = "raidBuffs", label = "Raid Buff Reminders", toggle = true, needs = Enabled, why = OFF,
    help = "Missing class buffs in your group, out of combat, with how many are missing them. A camp "
        .. "buff standing in for one, the Incense Candle for Arcane Intellect for example, counts as "
        .. "that buff." }
rows[#rows + 1] = { key = "raidBuffsWorld", label = "Show in the World", toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID }
rows[#rows + 1] = { key = "raidBuffsDungeon", label = "Show in Dungeons", toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID }
rows[#rows + 1] = { key = "raidBuffsRaid", label = "Show in Raids", toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID }
rows[#rows + 1] = { key = "raidBuffsPvP", label = "Show in Battlegrounds", toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID }
rows[#rows + 1] = { key = "raidBuffsMaxHide", label = TEXT_AT_60, toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID, help = "At level 60, raid buff reminders stay out of the open world." }
rows[#rows + 1] = { key = "raidBuffsOwn", label = "Only Buffs I Can Cast", toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID, help = "Off: every buff a class in your group can cast." }
rows[#rows + 1] = { key = "raidBuffRange", label = "Show Buff Range", toggle = true, needs = RaidBuffsOn,
    why = NEEDS_RAID, help = "Shows how many missing buffs are in casting range and dims icons with none confirmed." }
rows[#rows + 1] = { key = "raidBuffRangeHide", label = "Hide Out of Range", toggle = true, needs = RangeOn,
    why = NEEDS_RANGE, help = "Hides a raid buff until someone missing it is in casting range." }
rows[#rows + 1] = Group(TEXT_RAID_PICKS, true)
for _, family in ipairs(D.RAID) do rows[#rows + 1] = PickRow(family) end
rows[#rows + 1] = { key = "hideBlessingsOnPaladin", label = "Hide Blessings on Paladins", toggle = true,
    needs = RaidBuffsOn, why = NEEDS_RAID, hidden = function() return playerClass ~= "PALADIN" end,
    help = "Hides blessing reminders while your paladin is grouped; use the Blessings tab instead." }
rows[#rows + 1] = Group("Personal Buffs", true)
rows[#rows + 1] = { key = "personalBuffs", label = "Personal Buff Reminders", toggle = true, needs = Enabled,
    why = OFF, help = "Your class buffs when they are missing or about to run out." }
rows[#rows + 1] = { key = "personalBuffsWorld", label = "Show in the World", toggle = true, needs = PersonalBuffsOn,
    why = NEEDS_PERSONAL }
rows[#rows + 1] = { key = "personalBuffsDungeon", label = "Show in Dungeons", toggle = true, needs = PersonalBuffsOn,
    why = NEEDS_PERSONAL }
rows[#rows + 1] = { key = "personalBuffsRaid", label = "Show in Raids", toggle = true, needs = PersonalBuffsOn,
    why = NEEDS_PERSONAL }
rows[#rows + 1] = { key = "personalBuffsPvP", label = "Show in Battlegrounds", toggle = true, needs = PersonalBuffsOn,
    why = NEEDS_PERSONAL }
rows[#rows + 1] = { key = "personalBuffsMaxHide", label = TEXT_AT_60, toggle = true, needs = PersonalBuffsOn,
    why = NEEDS_PERSONAL, help = "At level 60, personal buff reminders stay out of the open world." }
rows[#rows + 1] = { key = "personalBuffsSeconds", label = "Warn With Seconds Left", slider = SECONDS_RANGE, unit = " s",
    needs = PersonalBuffsOn, why = NEEDS_PERSONAL,
    help = "How early your class buffs remind you; follows Warn With Minutes Left until you set it.",
    get = R.PersonalWarn,
    set = function(v) S.Set("personalBuffsSeconds", v) end }
rows[#rows + 1] = { key = "battleShoutSeconds", label = "Battle Shout Seconds Left", slider = SECONDS_RANGE, unit = " s",
    needs = PersonalBuffsOn, why = NEEDS_PERSONAL, hidden = function() return playerClass ~= "WARRIOR" end,
    help = "How early Battle Shout reminds you; follows Warn With Seconds Left until you set it.",
    get = function() return S.Get("battleShoutSeconds") or R.PersonalWarn() end,
    set = function(v) S.Set("battleShoutSeconds", v) end }
rows[#rows + 1] = { key = "personalBuffTimers", label = "Personal Buff Timers", toggle = true,
    needs = PersonalBuffsOn, why = NEEDS_PERSONAL,
    help = "Keeps your class buff icons on screen with their time left, so one that drops in combat shows again." }
rows[#rows + 1] = Group(TEXT_PERSONAL_PICKS, true)
for _, family in ipairs(ALL_PERSONAL) do
    rows[#rows + 1] = PersonalRow(family)
    if family.key == "thorns" then rows[#rows + 1] = TankRow(family) end
    if family.pet then
        for _, row in ipairs(PetFoodRows(family)) do rows[#rows + 1] = row end
    end
end
rows[#rows + 1] = { key = "personalBuffExtra", label = "Spell IDs", text = true, wide = true,
    needs = PersonalBuffsOn, why = NEEDS_PERSONAL,
    help = "Your own buffs to remind you of, by the ID of the spell you cast, separated by spaces or commas." }
for i = 1, MAX_TYPED do rows[#rows + 1] = TypedRow(i) end
rows[#rows + 1] = Group("Profession Cooldowns", true)
rows[#rows + 1] = { key = "professionCooldowns", label = "Profession Cooldown Reminders", toggle = true,
    needs = Enabled, why = OFF,
    help = "Transmute: Arcanite, Salt Shaker, Mooncloth and Dedicated Study, out in the world when ready." }
rows[#rows + 1] = { key = "professionCooldownHours", label = "Remind With Hours Left", slider = HOURS_RANGE,
    unit = " h", needs = ProfessionsOn, why = NEEDS_PROFESSIONS,
    help = "Shows a cooldown this many hours before it is ready; 0 waits until it is." }
rows[#rows + 1] = { key = "professionCooldownAlts", label = "Other Characters", toggle = true,
    needs = ProfessionsOn, why = NEEDS_PROFESSIONS,
    help = "Also reminds you of your other characters' cooldowns, as they were when last played." }
rows[#rows + 1] = Group("Glow")
rows[#rows + 1] = { key = "buffGlow", label = "Glow", toggle = true, needs = Enabled, why = OFF,
    help = "A glow around each reminder icon, since each is a buff that is missing or running out." }
rows[#rows + 1] = A.GlowRows("buffGlow")
rows[#rows + 1] = Group("Size")
rows[#rows + 1] = { key = "iconSize", label = "Icon Size", slider = ICON_RANGE, needs = Enabled, why = OFF }
rows[#rows + 1] = { key = "consumablesRow", label = "Consumables on Their Own Row", toggle = true, needs = Enabled,
    why = OFF, help = "Puts consumable reminders on a second row, apart from your buffs." }
rows[#rows + 1] = { key = "consumablesRowUp", label = "Grow Upward", toggle = true, needs = RowOn, why = NEEDS_ROW,
    help = "Puts the consumables row above your buffs instead of below." }
rows[#rows + 1] = { key = "buffIconMode", label = "Icon", choice = ICON_MODES, needs = Enabled, why = OFF,
    help = "Default: the item you carry, or the kind's usual icon. Last Used: the icon of the food, flask, "
        .. "elixir, scroll or weapon item you used last." }
rows[#rows + 1] = { key = "buffsBorderColor", label = "Border Color", colour = true, needs = Enabled, why = OFF,
    get = function()
        local c = Cell.EdgeColor()
        return c.r, c.g, c.b, 1
    end,
    set = function(r, g, b) S.Set("buffsBorderColor", { r = r, g = g, b = b }) end,
    help = "Follows your theme until you pick one." }
rows[#rows + 1] = Settings.Look("buffs", { text = true, size = TEXT_RANGE, needs = Enabled, why = OFF })

if A.OLD_COPY then return end

Settings.Page(A.PAGE, S):Card({
    id = "buffs", name = "Buffs & Consumables", order = ORDER_BUFFS,
    help = "A row of icons for missing food, flask, elixir and scroll buffs, your own class buff, and class "
        .. "buffs missing in your group. Out of combat only: the game keeps your buffs from addons in combat, so the "
        .. "icons keep what they showed. Hover one to pick a carried item to use. Move them in the HUD Editor.",
    summary = Summary,
    studio = { height = STAGE_H, states = STATES, new = NewPreview, paint = PaintPreview },
    rows = rows,
})
