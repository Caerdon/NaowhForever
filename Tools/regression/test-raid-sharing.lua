-- Exercise the actual message handlers with a changing raid roster.
local function noop() end
local function yes() return true end
local frames, hidden, toggle = {}, {}
local ids = { raid1 = "one", raid2 = "two" }
local settings = { interrupt = { enabled = false, note = "Mine" } }
local cd = {
    Interrupts = {}, commands = {}, help = {}, Print = noop, Listen = noop,
    REQUESTS = { { spell = 10060, store = "pi" }, { spell = 29166, store = "innervate" } },
    OnReady = function(fn) fn() end,
    IsSecret = function(value) return value == hidden end,
    Settings = function() return settings end,
    SettingsStore = function()
        return {
            Set = function(key, value) settings.interrupt[key] = value end,
            OnChange = function(fn) toggle = fn end,
        }
    end,
}
local env = setmetatable({
    NaowhForever = {
        RaidTools = { On = yes, Cooldowns = cd, Settings = { OnChange = noop } },
        OnApply = noop,
    },
    CreateFrame = function()
        local f = { events = {} }
        function f:SetScript(_, fn) self.handler = fn end
        function f:RegisterEvent(event) self.events[event] = true end
        function f:UnregisterAllEvents() self.events = {} end
        frames[#frames + 1] = f
        return f
    end,
    UnitGUID = function(unit) return ids[unit] end,
    GetUnitName = function(unit) return unit == "raid1" and "Leader" or "Other" end,
    GetNumGroupMembers = function() return 2 end,
    IsInRaid = yes, IsInGroup = yes, UnitIsGroupLeader = yes, UnitIsUnit = noop,
    C_ChatInfo = { RegisterAddonMessagePrefix = noop },
    C_Timer = { NewTimer = function() return {} end },
    Ambiguate = function(name) return name end,
    time = os.time,
    wipe = function(t) for k in pairs(t) do t[k] = nil end end,
}, { __index = _G })
env._G = env
for _, file in ipairs({ "Assign", "KickShare" }) do
    setfenv(assert(loadfile("NaowhForever_RaidTools/Cooldowns/" .. file .. ".lua")), env)()
end
local function receive(text, sender, channel)
    for _, f in ipairs(frames) do
        f:handler("CHAT_MSG_ADDON", "ProgressRT", text, channel or "RAID", sender or "Leader")
    end
end
local kick = "K1;1;1;1;Boss1: First Second"
receive(kick)
assert(settings.interrupt.note == "Mine")
settings.interrupt.enabled = true
toggle()
assert(frames[2].events.CHAT_MSG_ADDON)
receive("K1;1;0;0;invalid")
receive("K1;1;1;2;unfinished")
receive("K1;1;1;1;inconsistent")
assert(settings.interrupt.note == "Mine")
receive("K1;2;1;1;Boss1: First Second")
assert(settings.interrupt.note == cd.Interrupts.Unpack("Boss1: First Second"))
settings.interrupt.enabled = false
toggle()
assert(not next(frames[2].events))
local msg = "A1;one;10060=two"
receive(msg, "Other")
receive(msg, "Leader", "WHISPER")
assert(not cd.Assigned("one", 10060))
receive(msg)
receive("A1;one;123=two")
receive("A1;one;10060=missing")
assert(cd.Assigned("one", 10060) == "two" and not cd.Assigned("one", 123))
ids.raid2 = hidden
frames[1]:handler("GROUP_ROSTER_UPDATE")
assert(cd.Assigned("one", 10060) == "two")
ids.raid2 = "two"
frames[1]:handler("PLAYER_REGEN_ENABLED")
receive("A1;one")
assert(not cd.Assigned("one", 10060))
ids.raid1 = "replacement"
receive(msg)
assert(not cd.Assigned("one", 10060))
ids.raid1 = "one"
receive(msg)
ids.raid2 = "new"
frames[1]:handler("GROUP_ROSTER_UPDATE")
assert(not cd.Assigned("one", 10060))
print("Raid sharing passed")
