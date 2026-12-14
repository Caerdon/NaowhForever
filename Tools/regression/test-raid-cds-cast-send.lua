-- Run with Lua 5.1 from the repository root: Raid Cooldowns sends your cooldowns to the group after a
-- cast only when the cast can change them: a tracked spell, one with a tracked spell's name, a hidden
-- spell ID, Cold Snap, or while a held send is waiting. Any other cast sends nothing.
local checks = 0
local function check(label, value) assert(value, label); checks = checks + 1 end

local f = assert(io.open("NaowhForever_RaidTools/Cooldowns/RaidCDs.lua", "rb"))
local source = f:read("*a"):gsub("\r\n", "\n")
f:close()
local first = assert(source:find("    events:SetScript(\"OnEvent\", function(_, event, a, b, c, d, e)", 1, true))
local last = assert(source:find("    CD.OnReady(function()", first, true))
local chunk = source:sub(first, last - 1) .. "return events.handler"

local sends, names, grouped = 0, 0, true
local SECRET = {}
local env = {
    castRoot = { [740] = 740, [8918] = 740 },
    sync = { names = { Tranquility = true }, mine = { cast = {} } },
    secret = function(v) return v == SECRET end,
    IsInGroup = function() return grouped end,
    SendSoon = function() sends = sends + 1 end,
    Note = function() end,
    GetTime = function() return 1 end,
    UnitGUID = function() return "me" end,
    UnitName = function() return "Me" end,
    ClassOf = function() return "DRUID" end,
    CD = { TauntAlert = function() end },
    C_Spell = { GetSpellName = function(id)
        names = names + 1
        return id == 9862 and "Tranquility" or "Other"
    end },
    events = { SetScript = function(self, _, fn) self.handler = fn end },
}
env.sync.resets = assert(loadstring("return " .. assert(source:match("sync%.resets = (%b{})"))))()
local fn = assert(loadstring(chunk))
setfenv(fn, setmetatable(env, { __index = _G }))
local OnEvent = fn()

local function Cast(id)
    sends, names = 0, 0
    OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", id)
    return sends
end

check("a tracked cast sends", Cast(8918) == 1)
check("a tracked cast does not look up its name", names == 0)
check("a cast with a tracked spell's name sends", Cast(9862) == 1)
check("a hidden cast sends", Cast(SECRET) == 1)
check("Cold Snap sends", Cast(12472) == 1)
check("any other cast sends nothing", Cast(133) == 0)
env.sync.pending = true
check("a held send goes at the next cast", Cast(133) == 1)
env.sync.pending = nil
grouped = false
check("out of a group nothing is sent", Cast(8918) == 0)

print("ok " .. checks .. " checks")
