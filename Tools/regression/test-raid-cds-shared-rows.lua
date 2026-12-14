-- Run with Lua 5.1 from the repository root: a cooldown shared by addon message stands on its own. The sender
-- is found by the full name read before combat when the game hides it now; a shared spell with no row yet
-- rebuilds the list once and lands from the same message; and a shared spell shows even when the sender's
-- talents were read as not taken.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local f = assert(io.open("NaowhForever_RaidTools/Cooldowns/RaidCDs.lua", "rb"))
local source = f:read("*a"):gsub("\r\n", "\n")
f:close()

local SECRET = {}
local function secret(v) return v == SECRET end

-- Receive
local first = assert(source:find("    local function SlotOf(sender)", 1, true))
local last = assert(source:find("    local events = CreateFrame(\"Frame\")", first, true))
local chunk = source:sub(first, last - 1) .. "return Receive"

local refreshes, pushes = 0, 0
local slot, member
local env = {
    PROTOCOL = "C2",
    SPELLS = { [740] = {}, [29166] = {} },
    secret = secret,
    stats = { synced = 0 },
    zone = { last = {}, synced = {} },
    CD = { TauntAlert = function() end },
    Note = function() end,
    Now = function() return 100 end,
    GetTime = function() return 100 end,
    InCombatLockdown = function() return true end,
    Ambiguate = function(name) return name end,
    GetUnitName = function() return SECRET end,
    SendSoon = function() end,
    EnsureTicker = function() end,
    Push = function() pushes = pushes + 1 end,
    mmin = math.min,
}
local function Track(id)
    local t = { cd = 300, def = { id = id, spell = {} }, slot = { {}, {} }, cur = 1, cell = {} }
    member.tr[id] = t
    return t
end
env.Refresh = function()
    refreshes = refreshes + 1
    for id in pairs(member.has) do
        if not member.tr[id] then Track(id) end
    end
end
local fn = assert(loadstring(chunk))
setfenv(fn, setmetatable(env, { __index = _G }))
local Receive = fn()

member = { full = "Bob", tr = {}, has = {} }
slot = { index = 2, unit = "raid2", member = member }
env.slots = { { index = 1, unit = "player" }, slot }
Track(740)

Receive("C2;740:250", "RAID", "Bob")
check("a hidden live name still finds the sender by the name read before combat", pushes == 1)
check("the shared timer lands on the row", member.tr[740].slot[member.tr[740].cur].c == 1)
check("a spell already shown does not rebuild the list", refreshes == 0)

pushes = 0
Receive("C2;740:240,29166:300", "RAID", "Bob")
check("a shared spell with no row rebuilds the list once", refreshes == 1)
check("and lands from the same message", member.tr[29166] and pushes == 2)
Receive("C2;740:230,29166:290", "RAID", "Bob")
check("the next message does not rebuild again", refreshes == 1)

pushes = 0
Receive("C2;740:100", "RAID", "Carl")
check("someone not in the group is ignored", pushes == 0)

-- Talent gate
first = assert(source:find("    swaps.Mark = function(list, s, m)", 1, true))
last = assert(source:find("\nend\n\nlocal function PerUnit", first, true))
chunk = source:sub(first, last) .. "return swaps.Mark"
local menv = {
    swaps = { byGUID = { guid = {} } },
    secret = secret,
    format = string.format,
    tremove = table.remove,
    GetCfg = function() return {} end,
    CD = { CdSpellName = function() return "Mana Tide Totem" end },
    Mine = function() end,
    Taken = function() return false end,
}
fn = assert(loadstring(chunk))
setfenv(fn, setmetatable(menv, { __index = _G }))
local Mark = fn()

local function Gated(has)
    local sw = { id = 16190, talents = { [16190] = true }, gate = true, likely = true }
    local list = { { id = 16190, swap = sw, spell = {} } }
    local m = { guid = "guid", class = "SHAMAN", has = has }
    Mark(list, { index = 2 }, m)
    return #list, list[1] and list[1].how
end

check("a talent read as not taken hides the spell", Gated({}) == 0)
local n, how = Gated({ [16190] = true })
check("a spell they shared shows anyway", n == 1 and how == "they shared it")

print("ok " .. checks .. " checks")
