-- SettingsPage.lua: the Bags module's settings page, declared as cards.
local ns = _G.NaowhForever
local B = ns.Bags
local S = B.Settings

local Settings = ns.Shared and ns.Shared.Settings
if not Settings then return end

local OFF = ns.L("Turn on Bags")
local TEXT_OPEN = "Open Bags"
local TEXT_STEPPED = ns.L("Stepping aside for %s")
local TEXT_STEPPED_DETAIL = ns.L("Turn it off to use the Bags window.")
local TEXT_OFF = ns.L("Bags is off")
local TEXT_OFF_DETAIL = ns.L("Turn it on to use the Bags window.")
local TEXT_ON = ns.L("Opens on your bag keys")
local TEXT_ON_DETAIL = ns.L("Your bags and bank in one style, searchable and grouped by type.")
local TEXT_COLUMNS = ns.L("%d columns")
local LAYOUTS = { { flow = "Flow", columns = "Columns", rows = "Rows" }, { "flow", "columns", "rows" } }
local SORTERS = { { nf = "NF", blizzard = "The Game's" }, { "nf", "blizzard" } }
local ORDERS = { { type = "Type", quality = "Quality", ilvl = "Item Level", name = "Name", value = "Value" },
    { "type", "quality", "ilvl", "name", "value" } }

local function Enabled()
    return B.On()
end

local function Headline()
    local other = B.Other()
    if other then return TEXT_STEPPED:format(other) end
    if not S.Get("enabled") then return TEXT_OFF end
    return TEXT_ON
end

local function Detail()
    if B.Other() then return TEXT_STEPPED_DETAIL end
    if not S.Get("enabled") then return TEXT_OFF_DETAIL end
    return TEXT_ON_DETAIL
end

local function Summary()
    return TEXT_COLUMNS:format(S.Get("columns"))
end

local page = Settings.Page("Bags/Settings", S)

page:Window({
    text = TEXT_OPEN,
    open = function() ns.ToggleBagsWindow() end,
    headline = Headline,
    detail = Detail,
})

page:Card({
    id = "window", name = "Bag Window", order = 10,
    help = "How the bag and bank windows are laid out.",
    summary = Summary,
    rows = {
        { key = "categories", label = "Group by Type", toggle = true, needs = Enabled, why = OFF,
          help = "Sorts items into sections such as Equipment, Consumables and Junk." },
        { key = "columns", label = "Columns", slider = { B.C.MIN_COLUMNS, B.C.MAX_COLUMNS, 1 }, needs = Enabled, why = OFF,
          help = "Sets how many slots fit in a row." },
        { key = "reagentSection", label = "Show Reagent Bag", toggle = true, needs = Enabled, why = OFF,
          help = "Shows your reagent bag below your bags when they are in one grid." },
        { key = "keyringSection", label = "Show Keyring Button", toggle = true, needs = Enabled, why = OFF,
          help = "Adds a keyring button to the bag bar that opens your keys beside the window." },
        { key = "bank", label = "Use for the Bank", toggle = true, needs = Enabled, why = OFF,
          help = "Shows your bank in the same style when you visit a banker." },
        { key = "guildBank", label = "Use for the Guild Bank", toggle = true, needs = Enabled, why = OFF,
          help = "Shows your guild bank in the same style, with search, the money log and a tab sort." },
        { key = "dock", label = "Dock Bag Space", toggle = true, needs = Enabled, why = OFF,
          help = "Bag Space sits against the bag window while it is open." },
    },
})

page:Card({
    id = "look", name = "Look", order = 20,
    help = "Sizes, sections and the theme of the bag windows.",
    rows = {
        { key = "theme", label = "Theme", choice = B.Themes.Choice(), needs = Enabled, why = OFF,
          help = "The look of the bag, bank and guild bank windows; locked themes can't be used yet." },
        { key = "layout", label = "Sections", choice = LAYOUTS, needs = Enabled, why = OFF,
          help = "Flow packs sections side by side, Columns stacks them in two columns, Rows gives each its own row." },
        { key = "scale", label = "Scale", slider = B.C.SCALE_RANGE, unit = "x", needs = Enabled, why = OFF,
          help = "Sizes the bag windows apart from the rest of the UI." },
        { key = "slotSize", label = "Slot Size", slider = B.C.SLOT_RANGE, needs = Enabled, why = OFF,
          help = "Sets how big each item slot is." },
        { key = "spacing", label = "Spacing", slider = B.C.SPACING_RANGE, needs = Enabled, why = OFF,
          help = "Sets the gap between slots." },
        { key = "foldEmpty", label = "Fold Empty Slots", toggle = true, needs = Enabled, why = OFF,
          help = "Shows your empty slots as one tile with a count instead of every slot." },
        { key = "fillTopDown", label = "Fill From the Top", toggle = true, needs = Enabled, why = OFF,
          help = "In one grid, your first slot is top left; off, it is bottom right." },
    },
})

page:Card({
    id = "sort", name = "Sorting", order = 30,
    help = "How Sort puts your bags and bank in order. Right-click Sort to undo the last sort.",
    rows = {
        { key = "sorter", label = "Sorter", choice = SORTERS, needs = Enabled, why = OFF,
          help = "NF's sort merges stacks and fills special bags first; the game's uses Blizzard's order." },
        { key = "sortOrder", label = "Order", choice = ORDERS, needs = Enabled, why = OFF,
          help = "What NF's sort orders items by." },
        { key = "autoSort", label = "Sort on Close", toggle = true, needs = Enabled, why = OFF,
          help = "Sorts your bags each time you close the window, out of combat." },
    },
})

page:Card({
    id = "marks", name = "Item Marks", order = 40,
    help = "Marks on your items. Alt-right-click an item (Option on a Mac) to lock it, pin it to a section or mark it as junk.",
    rows = {
        { key = "markLevel", label = "Item Level", toggle = true, needs = Enabled, why = OFF,
          help = "Item level on gear, unless the BiS List's Bag Marks already show it." },
        { key = "markBound", label = "Bind on Equip", toggle = true, needs = Enabled, why = OFF,
          help = "BoE on gear that binds when you wear it." },
        { key = "markJunk", label = "Junk Coin", toggle = true, needs = Enabled, why = OFF,
          help = "A coin on junk, unless the Junk Marker already shows one." },
        { key = "markLock", label = "Padlock", toggle = true, needs = Enabled, why = OFF,
          help = "A padlock on locked items, which are never sold, junked, moved by Sort or offered for deletion." },
    },
})
