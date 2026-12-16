-- Loads the item search language (Shared/Game/Search.lua) and checks names, types, quality words, flags, number
-- comparisons, section and set names, & and | and !, and that an empty search matches nothing to filter.
-- Run from the repo root: lua Tools/regression/test-search.lua
local checks = 0
local function Check(label, ok) assert(ok, label); checks = checks + 1 end

local ns = { Shared = {} }
local env = setmetatable({ _G = { NaowhForever = ns } }, { __index = _G })
local chunk = assert(loadfile("Shared/Game/Search.lua"))
setfenv(chunk, env)
chunk()
local Search = ns.Shared.Search

local sword = { name = "copper shortsword", type = "weapon", subtype = "one-handed swords", slot = "one-hand",
    quality = 2, ilvl = 12, level = 7, boe = true, bound = false, gear = true, count = 1 }
local potion = { name = "minor healing potion", type = "consumable", subtype = "potion", quality = 1, level = 1,
    bound = false, count = 5 }
local grey = { name = "broken fang", type = "junk", quality = 0, junk = true, count = 3, category = "junk" }
local herb = { name = "peacebloom", type = "trade goods", category = "my herbs", set = "tank", locked = true }

local function M(text, item) return Search.Matcher(text)(item) end

Check("an empty search filters nothing", Search.Matcher("") == nil and Search.Matcher("   ") == nil)
Check("a word matches part of a name, any case", M("SHORT", sword) and not M("short", potion))
Check("or the item's type", M("consumable", potion) and not M("consumable", sword))
Check("quality words", M("green", sword) and M("uncommon", sword) and not M("epic", sword))
Check("flags", M("boe", sword) and M("junk", grey) and not M("junk", potion))
Check("number comparisons", M("ilvl>10", sword) and not M("ilvl>20", sword) and M("count>=5", potion))
Check("an item without the number never matches it", not M("ilvl>0", potion))
Check("spaces and & both mean and", M("copper sword", sword) and M("copper & boe", sword)
    and not M("copper & epic", sword))
Check("| means or", M("potion | fang", potion) and M("potion | fang", grey) and not M("potion | fang", sword))
Check("! leaves out", M("!junk", sword) and not M("!junk", grey) and M("weapon !epic", sword))
Check("section and set names, and the locked flag", M("herbs", herb) and M("tank", herb) and M("locked", herb)
    and not M("locked", potion))
Check("an edit box's escaped | still means or", M("junk || sword", grey) and M("junk || sword", sword)
    and not M("junk || sword", herb))
Check("the same text gives the same test", Search.Matcher("boe") == Search.Matcher(" BOE "))

print(("PASS search: %d checks"):format(checks))
