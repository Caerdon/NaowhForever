-- Run with Lua 5.1 from the repository root: Skip Bind on Pickup Confirmation listens to nothing
-- while off, and while on answers the loot and roll bind prompts and hides only that prompt.
local settings = { enabled = true }
local setHook, applyHook, loginHandler
local frames = {}
local calls = {}

local function Frame()
    local f = { events = {} }
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetScript(_, fn) self.handler = fn end
    frames[#frames + 1] = f
    return f
end

local S = { Get = function(key) return settings[key] end }
function S.Set(key, value) settings[key] = value end

local env = setmetatable({
    NaowhForever = { QoLSettings = S, OnApply = function(fn) applyHook = fn end },
    CreateFrame = Frame,
    hooksecurefunc = function(target, name, fn)
        assert(target == S and name == "Set")
        setHook = fn
    end,
    ConfirmLootSlot = function(slot) calls[#calls + 1] = "slot " .. slot end,
    ConfirmLootRoll = function(id, rollType) calls[#calls + 1] = "roll " .. id .. " " .. rollType end,
    StaticPopup_Hide = function(which, data) calls[#calls + 1] = "hide " .. which .. " " .. tostring(data) end,
}, { __index = _G })
env._G = env
local chunk = assert(loadfile("NaowhForever_QoL/Loot/LootConfirm.lua"))
setfenv(chunk, env)
chunk()

local events, boot = frames[1], frames[2]
loginHandler = boot.handler
assert(boot.events.PLAYER_LOGIN and applyHook, "applied at login and on profile changes")

local count = 0
local function Case(name, fn)
    calls = {}
    fn()
    count = count + 1
    print("PASS " .. name)
end

local function Set(key, value)
    S.Set(key, value)
    setHook(key, value)
end

Case("off by default: no events registered", function()
    loginHandler()
    assert(next(events.events) == nil)
end)
Case("on: the loot and roll bind prompts, and nothing else", function()
    Set("lootBindConfirm", true)
    assert(events.events.LOOT_BIND_CONFIRM and events.events.CONFIRM_LOOT_ROLL)
    assert(not events.events.CONFIRM_DISENCHANT_ROLL, "the disenchant roll is left alone")
end)
Case("a looted Bind on Pickup item is taken and its prompt hidden", function()
    events.handler(events, "LOOT_BIND_CONFIRM", 3)
    assert(calls[1] == "slot 3" and calls[2] == "hide LOOT_BIND 3", table.concat(calls, ", "))
end)
Case("a Need roll is confirmed and only that roll's prompt hidden", function()
    events.handler(events, "CONFIRM_LOOT_ROLL", 41, 1, "")
    assert(calls[1] == "roll 41 1" and calls[2] == "hide CONFIRM_LOOT_ROLL 41", table.concat(calls, ", "))
end)
Case("the old all-prompts switch turns nothing on", function()
    Set("lootBindConfirm", false)
    Set("lootConfirm", true)
    assert(next(events.events) == nil)
end)
Case("the module switch off drops the events", function()
    Set("lootBindConfirm", true)
    Set("enabled", false)
    assert(next(events.events) == nil)
end)
print(count .. " bind confirmation regressions passed")
