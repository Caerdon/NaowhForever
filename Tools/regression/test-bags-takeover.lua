-- Loads the Bags module's settings and its takeover (NaowhForever_Bags/Rules/Takeover.lua) against stubbed bag
-- functions and frames, and checks: off, nothing is hooked or faded; with another bag addon loaded it steps aside;
-- on, the bag keys open and close its window (the outermost of nested calls wins, a frame later, and a vendor that
-- did not open the bags does not close them); the game's bag frames are faded and let clicks through, and put back
-- when it goes off; it never closes the game's bags itself (that taints the game's bank); the alts' copies and the
-- guild bank follow the switches; Escape sees the game's bags open.
-- Run from the repo root: lua Tools/regression/test-bags-takeover.lua
local checks = 0
local function Check(label, ok) assert(ok, label); checks = checks + 1 end

local timers, hooks, loaded = {}, {}, {}
local function RunTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end

local function Widget(protected)
    local w = { alpha = 1, mouse = true, shown = false, kids = {}, scripts = {}, events = {} }
    function w:SetAlpha(a) self.alpha = a end
    function w:IsMouseEnabled() return self.mouse end
    function w:EnableMouse(on) self.mouse = on end
    function w:IsProtected() return protected == true end
    function w:GetChildren() return unpack(self.kids) end
    function w:IsShown() return self.shown end
    function w:Show() self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end
    function w:HookScript(k, fn) self.scripts[k] = fn end
    function w:SetScript(k, fn) self.scripts[k] = fn end
    function w:RegisterEvent(e) self.events[e] = true end
    function w:UnregisterAllEvents() self.events = {} end
    function w:UpdateItems() end
    return w
end

local made = {}
local combined = Widget()
local item, locked = Widget(), Widget(true)
combined.kids = { item, locked }
local single = Widget()

local OPENS, TOGGLES = 1, 2
local pressing, selfCloses = false, 0
local function Bag(name, does)
    return function()
        hooks[#hooks + 1] = name
        if name == "CloseAllBags" and not pressing then selfCloses = selfCloses + 1 end
        if does == TOGGLES and combined.shown then
            combined.shown = false
        elseif does then
            if not combined.shown then combined:Show() end
        else
            combined.shown, single.shown = false, false
        end
    end
end
local blizzard = {
    ToggleAllBags = Bag("ToggleAllBags", TOGGLES), ToggleBackpack = Bag("ToggleBackpack", TOGGLES),
    ToggleBag = Bag("ToggleBag", TOGGLES), OpenBackpack = Bag("OpenBackpack", OPENS), OpenBag = Bag("OpenBag", OPENS),
    OpenAllBags = Bag("OpenAllBags", OPENS), CloseAllBags = Bag("CloseAllBags"),
}
local function Press(name, ...)
    pressing = true
    blizzard[name](...)
    pressing = false
end

local window = { shown = false, opens = 0 }
local values = { enabled = false }
local listeners = {}
local ns = {
    FEATURES = { bags = { enabled = false } },
    UI = { ModuleSettings = function(_, defaults)
        return { Get = function(k) if values[k] == nil then return defaults[k] end return values[k] end,
            Set = function(k, v) values[k] = v for _, fn in ipairs(listeners) do fn(k, v) end end,
            OnChange = function(fn) listeners[#listeners + 1] = fn end }
    end },
    Shared = { Bags = { OtherAddon = function()
        for _, name in ipairs({ "Baganator", "Bagnon" }) do if loaded[name] then return name end end
    end } },
}
local env = setmetatable({
    _G = { NaowhForever = ns },
    Enum = { BagIndex = { Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3, Bag_4 = 4, ReagentBag = 5, Keyring = -1 } },
    CreateFrame = function() local w = Widget() made[#made + 1] = w return w end,
    hooksecurefunc = function(target, name, fn)
        if type(target) == "string" then target, name, fn = blizzard, target, name end
        local was = target[name]
        target[name] = function(...) was(...) fn(...) end
    end,
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end },
    ContainerFrame_AllowedToOpenBags = function() return true end,
    ContainerFrameContainer = { ContainerFrames = { single } },
    ContainerFrameCombinedBags = combined,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
}, { __index = function(_, k) if blizzard[k] then return blizzard[k] end return _G[k] end })
local function Load(path)
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk()
end
Load("NaowhForever_Bags/Bags.lua")
Load("NaowhForever_Bags/Constants.lua")
local B = ns.Bags
local bankApplied, savedApplied, guildApplied
B.BankWindow = { Apply = function(on) bankApplied = on end }
B.Saved = { Apply = function(on) savedApplied = on end }
B.GuildBank = { Apply = function(on) guildApplied = on end }
B.Window = {
    IsShown = function() return window.shown end,
    Open = function() window.shown, window.opens = true, window.opens + 1 end,
    Close = function() window.shown = false end,
    Refresh = function() end,
}
Load("NaowhForever_Bags/Rules/Takeover.lua")
local boot = made[#made]
local S = B.Settings

Check("off by default", S.Get("enabled") == false and not B.On())
boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
Check("off, the bank is left to the game", bankApplied == false)
Check("off, nothing is saved and the guild bank is left to the game", savedApplied == false and guildApplied == false)
Press("ToggleAllBags")
RunTimers()
Check("off, the bag keys are left alone and nothing is hooked", not window.shown and blizzard.ToggleAllBags
    and #timers == 0 and not combined.scripts.OnShow)
combined:Show()
Check("and the game's bags are drawn as ever", combined.alpha == 1 and item.mouse)

loaded.Baganator = true
S.Set("enabled", true)
Check("with Baganator loaded it steps aside", not B.On() and B.Other() == "Baganator" and not combined.scripts.OnShow
    and combined.alpha == 1)
loaded.Baganator = nil

S.Set("enabled", false)
S.Set("enabled", true)
Check("turned on, the game's open bags are faded and let clicks through", combined.alpha == 0 and not combined.mouse
    and not item.mouse)
Check("a protected frame is left as it is", locked.mouse)
Check("on, the bank window listens for the banker", bankApplied == true)
Check("on, the alts' copies are kept and the guild bank is taken over", savedApplied == true and guildApplied == true)
Check("the game's bags count as open for Escape", B.Takeover.GameOpen())

Press("ToggleAllBags")
Check("a bag key is carried out a frame later", not window.shown and #timers == 1)
RunTimers()
Check("and opens the window", window.shown)
Press("ToggleAllBags")
RunTimers()
Check("pressed again it closes", not window.shown)

Press("OpenBackpack")
Press("ToggleAllBags")
RunTimers()
Check("of nested calls the outermost wins: one toggle, not an open then a toggle", window.shown and window.opens == 2)
Press("CloseAllBags", "merchant")
RunTimers()
Check("a vendor that did not open the bags does not close them", window.shown)
Press("CloseAllBags")
RunTimers()
Check("closing every bag closes it", not window.shown)

Press("OpenAllBags", "bank")
RunTimers()
Press("CloseAllBags", "merchant")
RunTimers()
Check("opened by the bank, a vendor closing leaves it", window.shown)
Press("CloseAllBags", "bank")
RunTimers()
Check("the bank closing closes it", not window.shown)

S.Set("guildBank", false)
Check("the guild bank switch hands it back", guildApplied == false and bankApplied == true)
S.Set("guildBank", true)

single:Show()
Check("a game bag frame shown later is faded too", single.alpha == 0 and not single.mouse)

window.shown = true
S.Set("enabled", false)
Check("turned off, the game's frames come back and the window closes", combined.alpha == 1 and combined.mouse
    and item.mouse and single.alpha == 1 and not window.shown)
Check("and nothing more is saved", savedApplied == false and guildApplied == false)
Press("ToggleAllBags")
RunTimers()
Check("and the bag keys no longer open it", not window.shown)
Check("the game's bags were never closed by the takeover itself", selfCloses == 0)

print(("PASS bags takeover: %d checks"):format(checks))
