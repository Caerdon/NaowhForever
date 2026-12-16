-- Naowh's theme colors as a Polestar skin (Core/Integrations/Polestar/Skin.lua), against a stubbed Skin API.
-- Run from the repo root: lua Tools/regression/test-polestar-skin.lua
local checks = 0
local function Check(value, label) assert(value, label); checks = checks + 1 end

local account, added = {}, {}

-- a load of the file in a game of its own; settings are Polestar's
local function Load(opts)
    opts = opts or {}
    local w = { loaded = {}, settings = {}, frames = {} }
    local ns = { L = function(text) return text end, AccountSettings = function() return account end }
    ns.THEME = { bg = { r = 0.2, g = 0.2, b = 0.2 }, panel = { r = 0.4, g = 0.4, b = 0.4 }, line = { r = 0.3, g = 0.35, b = 0.4 },
        fg = { r = 1, g = 1, b = 1 }, muted = { r = 0.6, g = 0.6, b = 0.6 }, accent = { r = 0, g = 0.5, b = 1 } }
    w.ns = ns
    local env = setmetatable({ NaowhForever = ns,
        C_AddOns = { IsAddOnLoaded = function(name) return w.loaded[name] == true end,
            GetAddOnMetadata = function() return "2.1.5" end },
        CreateFrame = function()
            local f = { events = {} }
            function f:SetScript(_, fn) self.handler = fn end
            function f:RegisterEvent(e) self.events[e] = true end
            function f:UnregisterEvent(e) self.events[e] = nil end
            function f:UnregisterAllEvents() self.events = {} end
            w.frames[#w.frames + 1] = f
            return f
        end,
    }, { __index = _G })
    env._G = env
    w.env = env
    -- Polestar's Skin API 2, as far as the skin reaches it
    function w.Polestar()
        env.Polestar = { Get = function(path) return w.settings[path] end,
            Set = function(path, value) w.settings[path] = value end,
            Theme = {
                RegisterSkin = function(id, spec)
                    if opts.refuses then return false, "no" end
                    added[#added + 1] = { id = id, spec = spec }
                    return true
                end,
                HasCapability = function(name) return opts.capable ~= false and name == "tokens" end,
            } }
        w.loaded.Polestar = true
    end
    local chunk = assert(loadfile("Core/Integrations/Polestar/Skin.lua"))
    setfenv(chunk, env)
    chunk()
    function w.Fire(name)
        for _, f in ipairs(w.frames) do if f.events.ADDON_LOADED then f.handler(f, "ADDON_LOADED", name) end end
    end
    return w
end

-- Polestar loads after Naowh: the skin is added when it has
local w = Load()
local ns = w.ns
Check(#added == 0 and w.frames[1].events.ADDON_LOADED == true, "nothing is added as the file is read: it waits")
Check(ns.PolestarSkinAvailable() == false and not ns.PolestarSkinOn(), "with no Polestar the settings see no skins")
w.Fire("NaowhForever")
Check(#added == 0 and w.frames[1].events.ADDON_LOADED == true, "Naowh's own settings are in, but not Polestar")
w.Polestar()
w.Fire("Somebody")
Check(#added == 0, "another addon loading is not Polestar")
w.Fire("Polestar")
Check(#added == 1 and w.frames[1].events.ADDON_LOADED == nil, "Polestar loaded: the skin is added once, and the wait is over")
local spec = added[1].spec
Check(added[1].id == "naowh" and spec.api == 2 and spec.base == "polestar" and spec.addon == "NaowhForever" and #spec.name <= 40
    and #spec.desc <= 200 and spec.version == "2.1.5" and spec.hooks == nil,
    "as Polestar's Skin API asks: id, version 2, its base, the addon, a name and a description of the lengths it takes, and no hooks")
Check(ns.PolestarSkinAvailable() == true, "and the settings see it")

-- the colors are the theme's, on Polestar's own scheme so the player's scheme does not paint over them
local function Is(token, r, g, b, a)
    local c = spec.tokens[token]
    return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and math.abs(c[4] - (a or 1)) < 1e-9
end
Check(spec.scheme == "dusk", "it brings a scheme of its own")
Check(Is("bg", 0.2, 0.2, 0.2, 0.97) and Is("panel", 0.4, 0.4, 0.4, 0.98) and Is("text", 1, 1, 1) and Is("textMuted", 0.6, 0.6, 0.6)
    and Is("accent", 0, 0.5, 1) and Is("windowBorder", 0.3, 0.35, 0.4), "the window, the panels, the text, the accent and the border are the theme's")
Check(Is("textDim", 0.8, 0.8, 0.8) and Is("panelAlt", 0.424, 0.424, 0.424) and Is("sidebar", 0.15, 0.15, 0.15) and Is("footer", 0.17, 0.17, 0.17)
    and Is("sky", 0.368, 0.408, 0.448), "the other grounds and the secondary text are made of them")

-- Polestar was in before Naowh: the skin waits for Naowh's saved settings, which paint the theme
added = {}
local early = Load()
early.Polestar()
Check(#added == 0, "nothing is added as the file is read: the theme is not painted yet")
early.Fire("NaowhForever")
Check(#added == 1 and early.frames[1].events.ADDON_LOADED == nil, "once it is, the skin is added")

-- the switch: the skin on, keeping the one Polestar wore, and that one back
w.settings["ui.skin"] = "halo"
Check(ns.PolestarSkinOn() == false, "wearing another skin: not on")
ns.SetPolestarSkin(true)
Check(w.settings["ui.skin"] == "naowh" and account.polestarSkinWas == "halo" and ns.PolestarSkinOn() == true, "on: Polestar wears the skin, and the other is kept")
ns.SetPolestarSkin(true)
Check(account.polestarSkinWas == "halo", "on again keeps the first one, not its own")
ns.SetPolestarSkin(false)
Check(w.settings["ui.skin"] == "halo" and account.polestarSkinWas == nil, "off: the skin it had is back, and nothing is kept")
w.settings["ui.skin"] = nil
ns.SetPolestarSkin(true)
ns.SetPolestarSkin(false)
Check(w.settings["ui.skin"] == nil, "with none picked it goes back to Polestar's own look")
ns.SetPolestarSkin(true)
w.settings["ui.skin"] = "forever"
ns.SetPolestarSkin(false)
Check(w.settings["ui.skin"] == "forever" and account.polestarSkinWas == nil, "off while the player has picked another since leaves that one")

-- a Polestar whose skins take no colors of their own gets none
added = {}
local old = Load({ capable = false })
old.Polestar()
old.Fire("NaowhForever")
Check(#added == 0 and old.ns.PolestarSkinAvailable() == false, "an older Polestar gets no skin, and the settings say it has none")
old.ns.SetPolestarSkin(true)
Check(old.settings["ui.skin"] == nil, "and it is not asked for one")
local refusing = Load({ refuses = true })
refusing.Polestar()
refusing.Fire("NaowhForever")
Check(#added == 0, "a Polestar that refuses the colors keeps none of them")
refusing.ns.SetPolestarSkin(true)
Check(refusing.settings["ui.skin"] == nil and not refusing.ns.PolestarSkinOn(), "and the switch stays off rather than saving a skin it can't show")

local none = Load()
none.Fire("NaowhForever")
none.frames[1].handler(none.frames[1], "PLAYER_LOGIN")
Check(next(none.frames[1].events) == nil, "logged in without Polestar, it stops waiting")

print(("PASS polestar skin: %d checks"):format(checks))
