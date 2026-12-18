-- The EllesmereUI Palette (Core/Integrations/EllesmereUI/*.lua and Core/Options/PaletteSection.lua), run against the
-- real Core and Features with a generated EllesmereUIDB (no real SavedVariables). Run with Lua 5.1 from the repository
-- root.
local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"); f:close()
    return s
end
local coreSource = Read("Core/Core.lua")
local featuresSource = Read("Core/Features.lua")
local PIECES = { "Palettes", "Data", "Engine", "Follow", "Commands" }
local pieceSource = {}
for _, name in ipairs(PIECES) do pieceSource[name] = Read("Core/Integrations/EllesmereUI/" .. name .. ".lua") end
local sectionSource = Read("Core/Options/PaletteSection.lua")

local cases = 0
local function Check(ok, label) assert(ok, label); cases = cases + 1 end
local function Close(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-9 end
local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end
local function Equal(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Equal(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local function Hex(c)
    return ("#%02X%02X%02X"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
        math.floor(c[3] * 255 + 0.5))
end
local function Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

-- the generated EllesmereUI profile an installer might leave: grey colors, class colors on
local function Rgb(r, g, b, a) return { r = r, g = g, b = b, a = a } end
local function Profile(grey)
    local c = grey
    return {
        chatBubbles = { bgColor = Rgb(c, c, c), borderColor = Rgb(c, c, c, 0.3), textColor = Rgb(c, c, c) },
        euiAccent = { custom = Rgb(c, c, c) },
        addons = {
            EllesmereUIUnitFrames = {
                player = { healthClassColored = true, customFillColor = Rgb(c, c, c), absorbColor = Rgb(c, c, c),
                    leftTextColorR = c, leftTextColorG = c, leftTextColorB = c },
                target = { customFillColor = "not a color", customBgColor = Rgb(c, c, c), healthClassColored = true },
                focus = { highlightColor = Rgb(c, c, c) },
                pet = { customFillColor = { g = c, b = c } },
                boss = { leftTextColorG = c, leftTextColorB = c },
                targettarget = { customFillColor = Rgb(c, c, c) },
            },
            EllesmereUIResourceBars = { castBar = { fillR = c, fillG = c, fillB = c }, secondary = { classColored = true },
                swingTimer = { mhR = c, mhG = c, mhB = c } },
            EllesmereUICooldownManager = { cdmBars = { bars = {
                [1] = { pandemicGlowColor = Rgb(c, c, c), pandemicGlowMode = "default", borderR = c, borderG = c, borderB = c },
                [2] = { pandemicGlowMode = "default" },
            } } },
            EllesmereUIChat = { chat = { panelBorderColorMode = "accent" } },
            EllesmereUIBags = { bagBgColor = Rgb(c, c, c, 0.25), bagSlotBgColor = Rgb(c, c, c) },
        },
    }
end
-- what an installer does to a profile: every color in it becomes this grey
local function Grey(t, c)
    for k, v in pairs(t) do
        if type(v) == "table" then
            if type(v.r) == "number" and type(v.g) == "number" and type(v.b) == "number" then
                v.r, v.g, v.b = c, c, c
            else
                Grey(v, c)
            end
        elseif type(k) == "string" and k:match("[RGB]$") and type(v) == "number" then
            t[k] = c
        end
    end
    return t
end
local function Database(grey)
    local c = grey or 0.5
    return { activeProfile = "Default", profiles = { Default = Profile(c) },
        accentColor = Rgb(c, c, c), blizzWinAccentBar = { color = Rgb(c, c, c) }, blizzWinBarFill = { color = Rgb(c, c, c) },
        blizzWinLinks = { color = Rgb(c, c, c) }, blizzWindowModernDefault = Rgb(c, c, c, 0.5),
        blizzWindowBackground = "default", popupMenuBorderColor = Rgb(c, c, c),
        popupMenuButtonBackgroundColor = Rgb(c, c, c, 0.5), popupMenuButtonBorderColor = Rgb(c, c, c),
        popupMenuButtonTextColor = Rgb(c, c, c), tooltipBgColor = Rgb(c, c, c), tooltipBorderColor = Rgb(c, c, c) }
end

-- opts.account: the account store. opts.db: EllesmereUIDB. opts.exists: EllesmereUI is installed (default true).
-- opts.standalone: Palette for EUI is loaded.
local function Load(opts)
    opts = opts or {}
    local frames, hookedNames, timers, printed, reported = {}, {}, {}, {}, {}
    local env = { now = 100, inCombat = false }
    local function NewFrame()
        local f = { events = {} }
        setmetatable(f, { __index = function() return function() end end })
        function f:SetScript(name, fn) self[name] = fn end
        function f:RegisterEvent(e) self.events[e] = true end
        function f:UnregisterEvent(e) self.events[e] = nil end
        function f:UnregisterAllEvents() self.events = {} end
        frames[#frames + 1] = f
        return f
    end
    env.CreateFrame = NewFrame
    env.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    env.CreateColor = function(r, g, b, a) return { r, g, b, a } end
    env.GetTime = function() return env.now end
    env.InCombatLockdown = function() return env.inCombat end
    env.C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = env.now + delay, fn = fn } end }
    env.hooksecurefunc = function(tbl, name, fn)
        local original = tbl[name]
        hookedNames[#hookedNames + 1] = name
        tbl[name] = function(...)
            local a, b = original(...)
            fn(...)
            return a, b
        end
    end
    env.C_AddOns = {
        DoesAddOnExist = function(name) return name == "EllesmereUI" and opts.exists ~= false end,
        IsAddOnLoaded = function(name) return name == "PaletteForEUI" and opts.standalone == true end,
    }
    env.geterrorhandler = function() return function(e) reported[#reported + 1] = tostring(e) end end
    env.print = function(...) printed[#printed + 1] = table.concat({ ... }, " ") end
    env.NaowhForeverDB = { account = opts.account or {}, profiles = {}, charActive = {} }
    env.EllesmereUIDB = opts.db
    local eui = { refreshed = 0 }
    function eui.RefreshAllAddons() eui.refreshed = eui.refreshed + 1; if eui.fail then error("redraw failed") end end
    for _, name in ipairs({ "SwitchProfile", "ApplyProfileData", "OnSpecSwitchComplete" }) do eui[name] = function() end end
    function eui.ImportProfile(profile, name)
        env.EllesmereUIDB.profiles[name] = profile
        env.EllesmereUIDB.activeProfile = name
    end
    function eui.SwitchProfile(name) env.EllesmereUIDB.activeProfile = name end
    env.EllesmereUI = eui
    env._G = env
    setmetatable(env, { __index = _G })
    local core = assert(loadstring(coreSource, "Core"))
    setfenv(core, env)
    core("NaowhForever")
    local features = assert(loadstring(featuresSource, "Features"))
    setfenv(features, env)
    features()
    local ns = env.NaowhForever
    ns.Print = function(msg) printed[#printed + 1] = msg end
    local coreFrames = #frames
    for _, name in ipairs(PIECES) do
        local chunk = assert(loadstring(pieceSource[name], name))
        setfenv(chunk, env)
        chunk("NaowhForever")
    end
    Check(#frames == coreFrames + 1, "the integration makes one frame")
    local state = { env = env, ns = ns, E = ns.EUI, eui = eui, boot = frames[#frames], timers = timers,
        hooked = hookedNames, printed = printed, reported = reported }
    function state.Advance(seconds)
        local limit = env.now + seconds
        while true do
            local next, at = nil, limit
            for i, t in ipairs(timers) do
                if t.at <= at then next, at = i, t.at end
            end
            if not next then break end
            local t = table.remove(timers, next)
            env.now = math.max(env.now, t.at)
            t.fn()
        end
        env.now = limit
    end
    function state.Fire(event, ...)
        if state.boot.events[event] and state.boot.OnEvent then state.boot.OnEvent(state.boot, event, ...) end
    end
    function state.Login()
        state.Fire("ADDON_LOADED", "NaowhForever")
        state.Fire("PLAYER_LOGIN")
        state.Advance(2)
    end
    return state
end

local function Profiles(state) return state.env.EllesmereUIDB.profiles end
local function Default(state) return Profiles(state).Default.addons end

-- Palettes -------------------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database() })
    local E = s.E
    local values, order = E.PaletteChoices()
    Check(order[1] == "current" and order[2] == "default" and order[#order] == "forever", "current, default, ..., forever")
    Check(#order == 2 + #s.ns.THEME_PRESET_ORDER + 1, "every preset is offered")
    Check(values.default == "Naowh (default)" and values.current == "Current Naowh Theme", "the names of the first two")
    Check(values.midnight == s.ns.THEME_PRESETS.midnight.name, "a preset is shown by its own name")
    Check(not pcall(function() return s.ns.FEATURES.account.noSuchSwitch end), "the switches are strict")
    Check(s.ns.FEATURES.account.euiPalette == false, "off by default")

    local function Luminance(c)
        local function f(x) if x <= 0.03928 then return x / 12.92 end return ((x + 0.055) / 1.055) ^ 2.4 end
        return 0.2126 * f(c[1]) + 0.7152 * f(c[2]) + 0.0722 * f(c[3])
    end
    local function Contrast(a, b)
        local x, y = Luminance(a), Luminance(b)
        if x < y then x, y = y, x end
        return (x + 0.05) / (y + 0.05)
    end
    local function Hue(c)
        local hi, lo = math.max(c[1], c[2], c[3]), math.min(c[1], c[2], c[3])
        local d = hi - lo
        if d == 0 then return 0, 0 end
        local h
        if hi == c[1] then h = ((c[2] - c[3]) / d) % 6 elseif hi == c[2] then h = (c[3] - c[1]) / d + 2 else h = (c[1] - c[2]) / d + 4 end
        return h * 60, d / hi
    end
    local function Gap(a, b)
        local d = math.abs(a - b) % 360
        return math.min(d, 360 - d)
    end
    for _, key in ipairs(order) do
        local colors = E.Colors(key)
        Check(colors ~= nil, key .. " has colors")
        for _, role in ipairs(E.ROLES) do
            local c = colors[role]
            Check(c and #c == 3, key .. " " .. role .. " is a color")
            for i = 1, 3 do
                Check(c[i] >= 0 and c[i] <= 1 and Close(c[i] * 255, math.floor(c[i] * 255 + 0.5)), key .. " " .. role .. " is a whole 8-bit color")
            end
        end
        for i = 1, 3 do
            Check(math.abs(colors.bgTint[i] - (colors.bg[i] + (colors.accent[i] - colors.bg[i]) * 0.3)) <= 0.5 / 255 + 1e-9
                and math.abs(colors.bgDeepTint[i] - (colors.bgDeep[i] + (colors.accent[i] - colors.bgDeep[i]) * 0.3)) <= 0.5 / 255 + 1e-9,
                key .. " the tints are the backgrounds 0.3 of the way to the accent")
        end
        for i = 1, 3 do
            local cancelled = math.max(0, (colors.bg[i] - 0.1 * ({ 0.69, 0.53, 0.34 })[i]) / 0.9)
            Check(math.abs(colors.windowBg[i] - (colors.bg[i] + (cancelled - colors.bg[i]) * 0.5)) <= 1 / 255 + 1e-9,
                key .. " the window color is halfway from the background to the one that cancels the page art")
        end
        for _, role in ipairs({ "accent", "accentDeep", "fill", "power", "alt", "res2", "swing1", "swing2", "swing3", "swing4" }) do
            Check(Contrast(colors[role], colors.bg) >= 4.5, key .. " " .. role .. " reads on its background")
        end
        Check(Contrast(colors.text, colors.bg) >= 7, key .. " text reads on its background")
        local accentHue, accentSat = Hue(colors.accent)
        if accentSat >= 0.15 then
            Check(Gap(accentHue, (Hue(colors.castbar))) >= 25, key .. " cast bar is not the accent's hue")
        end
    end

    local saved = s.ns.THEME
    s.ns.THEME = { bg = Rgb(0.95, 0.95, 0.95), panel = Rgb(0.88, 0.88, 0.88), line = Rgb(0.7, 0.7, 0.7),
        fg = Rgb(0.85, 0.85, 0.85), muted = Rgb(0.5, 0.5, 0.5), accent = Rgb(0.4, 0.75, 1) }
    local light = E.Colors("current")
    for _, role in ipairs({ "accent", "accentDeep", "fill", "power", "alt" }) do
        Check(Contrast(light[role], light.bg) >= 4.5, "a light theme: " .. role .. " is darkened until it reads")
    end
    Check(Contrast(light.text, light.bg) >= 7, "a light theme: the text is darkened until it reads")
    s.ns.THEME = saved

    local function Hexes(key)
        local out = {}
        for _, role in ipairs(E.ROLES) do out[role] = Hex(E.Colors(key)[role]) end
        return out
    end
    -- the colors the standalone Palette for EUI makes from the same themes (compared in full on 2026-12-16)
    local want = {
        default = { accent = "#0091ED", accentDeep = "#3892CC", text = "#F0F1F3", bg = "#1E2022", slot = "#373B40",
            fill = "#1D9DEE", power = "#F3485B", alt = "#30F27C", castbar = "#30F2CC", absorb = "#C5C8CD", glow = "#0091ED",
            border = "#373B40", bgDeep = "#191B1D", healthAlt = "#1D9DEE", res2 = "#6783F5", swing1 = "#9970F6",
            swing2 = "#DE3DF2", swing3 = "#51F23D", swing4 = "#F23DAC", slotLit = "#DBEBFF",
            bgTint = "#15425F", bgDeepTint = "#123E5B", windowBg = "#161A1F" },
        midnight = { accent = "#5B8CFF", accentDeep = "#6888D5", text = "#EEF2FF", bg = "#151C30", slot = "#2A3550",
            fill = "#6D98FF", power = "#F27656", alt = "#56F2C4", castbar = "#56E0F2", absorb = "#C4CDE3", glow = "#5B8CFF",
            border = "#2A3550", bgDeep = "#0B1020", healthAlt = "#6D98FF", res2 = "#8273F4", swing1 = "#BB61F3",
            swing2 = "#F256D3", swing3 = "#56F276", swing4 = "#F25685", slotLit = "#86A9FF",
            bgTint = "#2A3E6E", bgDeepTint = "#233563", windowBg = "#0C162E" },
        forever = { accent = "#FFD100", accentDeep = "#CCA700", text = "#E8DAB4", bg = "#1B1916", slot = "#6E5126",
            fill = "#FCD216", power = "#3DB8F2", alt = "#F33D5E", castbar = "#F25E30", absorb = "#C1B497", glow = "#FFD100",
            border = "#6E5126", bgDeep = "#11100E", healthAlt = "#FCD216", res2 = "#C7F23D", swing1 = "#6CF23D",
            swing2 = "#3DF277", swing3 = "#F23DB8", swing4 = "#3DF2D1", slotLit = "#FFBC58",
            bgTint = "#5F500F", bgDeepTint = "#584A0A", windowBg = "#131312" },
    }
    for key, roles in pairs(want) do
        local got = Hexes(key)
        for role, hex in pairs(roles) do Check(got[role] == hex, key .. " " .. role .. " is " .. hex .. ", not " .. tostring(got[role])) end
    end

    Check(Hexes("current").accent == want.default.accent, "with no theme picked, current is the default")
    local themed = Load({ db = Database(), account = { themePreset = "crimson" } })
    themed.ns.ApplyThemeColors()
    local picked = {}
    for _, role in ipairs(E.ROLES) do picked[role] = Hex(themed.E.Colors("crimson")[role]) end
    for _, role in ipairs(E.ROLES) do
        Check(Hex(themed.E.Colors("current")[role]) == picked[role], "current is the theme the player picked: " .. role)
        Check(Hex(themed.E.Colors("default")[role]) == want.default[role], "and default is not: " .. role)
    end
    Check(picked.accent ~= want.default.accent, "(the two differ)")
    Check(E.Colors("not a theme") == nil and E.Theme(nil) == nil, "an unknown palette has no colors")
    Check(E.PaletteKey() == "current", "nothing saved: the current theme")
end

-- Off ---------------------------------------------------------------------------------------------------------------
do
    local guard = setmetatable({}, { __index = function() error("EllesmereUIDB was read while the palette is off") end,
        __newindex = function() error("EllesmereUIDB was written while the palette is off") end })
    local s = Load({ db = guard })
    s.Fire("ADDON_LOADED", "SomeOtherAddon")
    Check(s.boot.events.ADDON_LOADED, "other addons loading change nothing")
    s.Login()
    Check(not s.boot.events.PLAYER_LOGIN and not s.boot.events.ADDON_LOADED, "off: no event is waited for")
    Check(#s.timers == 0 and #s.hooked == 0, "off: no timer and no hook")
    Check(s.env.NaowhForeverDB.account.euiPaletteState == nil, "off: nothing is saved")
    Check(s.eui.refreshed == 0, "off: EllesmereUI is not redrawn")
    Check(s.E.Apply ~= nil and s.E.Enabled() == false and s.E.Active() == false, "off")
end

-- Writing and giving back --------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database(), account = { euiPalette = true } })
    local E = s.E
    local db = s.env.EllesmereUIDB
    local original = Copy(db)
    local fill = Default(s).EllesmereUIUnitFrames.player.customFillColor
    local result = E.Apply(E.MANUAL)
    local colors = E.Colors("current")
    Check(result and result.changed > 20, "a profile of grey colors changes")
    Check(result.skipped >= 1, "the setting that holds a string is skipped")
    local frames = Default(s).EllesmereUIUnitFrames
    Check(frames.player.customFillColor == fill, "a color is written in place, its table is kept")
    Check(Close(fill.r, colors.fill[1]) and Close(fill.g, colors.fill[2]) and Close(fill.b, colors.fill[3]), "it holds the palette's fill")
    Check(Close(frames.player.absorbColor.r, colors.absorb[1]), "a group's color wins over the plain line (absorb over text)")
    Check(frames.player.healthClassColored == false, "the switch that lets the color show")
    Check(Close(frames.player.leftTextColorR, colors.text[1]) and Close(frames.player.leftTextColorB, colors.text[3]), "a split color")
    Check(frames.player.leftTextColorA == nil, "a split color's alpha is not made up")
    Check(frames.target.customFillColor == "not a color", "a setting of another kind is left alone")
    Check(Profiles(s).Default.chatBubbles.borderColor.a == 1, "an entry with an opacity sets it")
    Check(Profiles(s).Default.chatBubbles.textColor.a == nil, "one without leaves it")
    local rb = Default(s).EllesmereUIResourceBars
    Check(Close(rb.castBar.fillR, colors.castbar[1]), "the castbars group makes your cast bar match the others")
    Check(rb.secondary.classColored == false, "a mode switch")
    local bars = Default(s).EllesmereUICooldownManager.cdmBars.bars
    Check(Close(bars[1].pandemicGlowColor.r, colors.glow[1]), "a color of a numbered list entry (bars.1)")
    Check(bars[1].pandemicGlowMode == "custom" and bars[2].pandemicGlowMode == "custom", "every bar's glow mode, by wildcard")
    Check(bars[2].pandemicGlowColor and Close(bars[2].pandemicGlowColor.g, colors.glow[2]), "a color the group may create")
    Check(Close(bars[1].borderR, colors.border[1]) and bars[2].borderR == nil, "a wildcard line touches only what exists")
    local bag = Default(s).EllesmereUIBags
    Check(Close(bag.bagBgColor.r, colors.bg[1]) and Close(bag.bagBgColor.a, 0.7), "the bag window takes the background at 70%")
    local slot, lit = colors.slot, bag.bagSlotBgColor
    local top = math.max(slot[1], slot[2], slot[3])
    Check(Close(math.max(lit.r, lit.g, lit.b), 1) and lit.a == 1, "the bag slots take the slot color at full brightness")
    Check(math.abs(lit.r * top - slot[1]) < 0.005 and math.abs(lit.g * top - slot[2]) < 0.005
        and math.abs(lit.b * top - slot[3]) < 0.005, "and keep its hue")
    local partial = frames.pet.customFillColor
    Check(Close(partial.r, colors.fill[1]) and Close(partial.g, colors.fill[2]), "a color table that lacks a channel is filled in")
    Check(Close(frames.boss.leftTextColorR, colors.accent[1]), "so is a split color that lacks one")
    local keptPartial = s.env.NaowhForeverDB.account.euiPaletteState.profiles.Default.backup["addons.EllesmereUIUnitFrames.pet.customFillColor"]
    Check(keptPartial and keptPartial[1] == nil and keptPartial[2] == 0.5, "what was there is kept as it was, with its gap")
    Check(Close(db.tooltipBgColor.r, colors.bg[1]) and Close(db.tooltipBorderColor.r, colors.accent[1]), "the tooltip, from outside the profile")
    Check(Close(db.blizzWinAccentBar.color.r, colors.accent[1]) and db.blizzWindowBackground == "custom", "the game windows, and the switch that shows them")
    Check(Close(db.blizzWindowModernDefault.a, 0.97) and Close(db.popupMenuButtonBackgroundColor.a, 0.85), "with their opacity")
    Check(Close(db.accentColor.r, colors.accent[1]) and Close(db.accentColor.g, colors.accent[2]) and Close(db.accentColor.b, colors.accent[3]),
        "EllesmereUI's own accent is the accent, not the dark background")
    Check(Close(db.blizzWindowModernDefault.r, colors.bg[1]) and Close(db.blizzWindowModernDefault.g, colors.bg[2]),
        "the game windows are the background color")
    Check(Close(db.popupMenuButtonTextColor.r, colors.text[1]), "the menu text")
    local addons = db.profiles.Default.addons
    Check(addons.EllesmereUINameplates == nil and addons.EllesmereUIRaidFrames == nil, "a module that is not there is not made")
    Check(#bars == 2 and Count(bars) == 2, "the list of bars gets no new entry")
    local record = s.env.NaowhForeverDB.account.euiPaletteState.profiles.Default
    Check(record and Count(record.applied) > 20 and Count(record.backup) > 20 and Count(record.switched) > 3, "what was there is kept")

    local again = E.Apply(E.MANUAL)
    Check(again.changed == 0, "a second pass changes nothing")
    local count = E.Restore()
    Check(count > 20, "restore puts colors and switches back")
    Check(Equal(db, original), "the profile is as it was, to the last key")
    Check(s.env.NaowhForeverDB.account.euiPaletteState.profiles.Default == nil, "and the record is gone")
    Check(E.Restore() == 0, "restoring twice does nothing")
end

-- A profile replaced behind our back ----------------------------------------------------------------------------------
do
    local s = Load({ db = Database(0.5), account = { euiPalette = true } })
    local E = s.E
    E.Apply(E.LOGIN)
    s.env.EllesmereUIDB.profiles.Default = Grey(Copy(s.env.EllesmereUIDB.profiles.Default), 0.2)
    E.Apply(E.LOGIN)
    E.Restore()
    Check(Close(Default(s).EllesmereUIUnitFrames.player.customFillColor.r, 0.2), "login: what the installer left is what comes back")

    s = Load({ db = Database(0.5), account = { euiPalette = true } })
    E = s.E
    E.Apply(E.MANUAL)
    s.env.EllesmereUIDB.profiles.Default = Grey(Copy(s.env.EllesmereUIDB.profiles.Default), 0.2)
    E.Apply(E.MANUAL)
    E.Restore()
    Check(Close(Default(s).EllesmereUIUnitFrames.player.customFillColor.r, 0.5), "by hand: the first colors are kept")

    s = Load({ db = Database(0.5), account = { euiPalette = true } })
    E = s.E
    local other = Profile(0.3)
    s.env.EllesmereUIDB.profiles.Other = other
    E.Apply(E.MANUAL)
    s.env.EllesmereUIDB.activeProfile = "Other"
    E.Apply(E.MANUAL)
    local state = s.env.NaowhForeverDB.account.euiPaletteState.profiles
    Check(state.Default and state.Other, "each profile keeps its own record")
    E.Restore()
    Check(Close(other.addons.EllesmereUIUnitFrames.player.customFillColor.r, 0.3), "restoring gives the active profile back")
    Check(Close(Default(s).EllesmereUIUnitFrames.player.customFillColor.r, 0.5), "and every other profile the palette painted")
    Check(s.env.NaowhForeverDB.account.euiPaletteState.profiles.Other == nil, "and drops their records")
end

-- Account-wide colors belong to no profile ------------------------------------------------------------------------
do
    local s = Load({ db = Database(), account = { euiPalette = true } })
    local E = s.E
    local db = s.env.EllesmereUIDB
    local original = Copy(db)
    db.profiles.Other = Profile(0.3)
    local before = Copy(db)
    E.Apply(E.MANUAL)
    local tooltip = Copy(db.tooltipBgColor)
    db.activeProfile = "Other"
    local second = E.Apply(E.PROFILE)
    Check(Equal(db.tooltipBgColor, tooltip) and second.changed > 0, "another profile: the account-wide colors stay, its own are painted")
    local record = s.env.NaowhForeverDB.account.euiPaletteState
    Check(record.shared and next(record.shared.backup) ~= nil, "the account-wide originals are kept once, not for each profile")
    local pathCount = 0
    for path in pairs(record.shared.backup) do
        pathCount = pathCount + 1
        Check(path:find("account.", 1, true) == 1, "and only account paths are in it: " .. path)
    end
    for _, profileRecord in pairs(record.profiles) do
        for path in pairs(profileRecord.backup) do Check(path:find("account.", 1, true) ~= 1, "no account path in a profile's record") end
    end
    Check(pathCount == 11 and next(record.shared.switched) == "account.blizzWindowBackground", "eleven colors and the window switch")
    E.Restore()
    Check(Equal(db.profiles.Other, before.profiles.Other) and Equal(db.tooltipBgColor, original.tooltipBgColor)
        and db.blizzWindowBackground == "default", "restoring from the other profile gives its colors and the account-wide ones back")
    Check(s.env.NaowhForeverDB.account.euiPaletteState.shared == nil, "and the account-wide record is gone")
end

-- Choosing, the switch and the hooks ----------------------------------------------------------------------------------
do
    local s = Load({ db = Database() })
    local E = s.E
    Check(E.Choose("nope") == nil and E.PaletteKey() == "current" and not E.Enabled(), "an unknown palette changes nothing")
    local result = E.Choose("midnight")
    Check(result and result.changed > 0 and E.Enabled() and E.PaletteKey() == "midnight", "choosing turns it on and paints")
    Check(s.eui.refreshed == 1, "and asks EllesmereUI to redraw once")
    Check(Close(Default(s).EllesmereUIUnitFrames.player.customFillColor.r, E.Colors("midnight").fill[1]), "with that palette")
    Check(#s.hooked == 4 and s.hooked[1] == "SwitchProfile" and s.hooked[4] == "ImportProfile", "the four profile calls are hooked")
    E.SetEnabled(true)
    Check(#s.hooked == 4, "turning it on again hooks nothing twice")

    s.Advance(5)
    local printedBefore = #s.printed
    s.eui.ImportProfile(Profile(0.4), "Installed")
    Check(#s.timers == 1, "an installer's import queues one re-apply")
    s.eui.SwitchProfile("Installed")
    s.eui.ApplyProfileData()
    Check(#s.timers == 1, "more profile calls in the same moment add none")
    s.Advance(0.3)
    s.eui.SwitchProfile("Installed")
    s.Advance(0.5)
    Check(Close(s.env.EllesmereUIDB.profiles.Installed.addons.EllesmereUIUnitFrames.player.customFillColor.r, 0.4),
        "not yet: a later call moved the time")
    s.Advance(0.5)
    Check(not Close(s.env.EllesmereUIDB.profiles.Installed.addons.EllesmereUIUnitFrames.player.customFillColor.r, 0.4),
        "the palette is back on the new profile")
    Check(s.eui.refreshed == 2 and #s.printed == printedBefore + 1, "one redraw and one line about it")

    E.SetEnabled(false)
    Check(not E.Enabled() and s.env.NaowhForeverDB.account.euiPalette == nil, "off")
    local kept = Copy(Default(s))
    s.eui.SwitchProfile("Default")
    Check(#s.timers == 0, "off again: a profile change queues nothing")
    s.Advance(2)
    Check(Equal(kept, Default(s)) and s.eui.refreshed == 2, "and changes nothing")
    Check(E.Restore() > 0, "the colors it changed are still given back")
end

-- Scopes: what the palette leaves alone -----------------------------------------------------------------------------
do
    local function Touched(s)
        local frames = Default(s).EllesmereUIUnitFrames
        local bars = Default(s).EllesmereUIResourceBars
        local function Moved(c) return not Close(c.r, 0.5) end
        return {
            player = Moved(frames.player.customFillColor),
            target = Moved(frames.target.customBgColor),
            targetClass = frames.target.healthClassColored == false,
            targettarget = Moved(frames.targettarget.customFillColor),
            focus = Moved(frames.focus.highlightColor),
            swing = not Close(bars.swingTimer.mhR, 0.5),
            castBar = not Close(bars.castBar.fillR, 0.5),
            secondary = bars.secondary.classColored == false,
            bags = Moved(Default(s).EllesmereUIBags.bagBgColor),
            windows = Moved(s.env.EllesmereUIDB.tooltipBgColor) and s.env.EllesmereUIDB.blizzWindowBackground == "custom",
        }
    end
    local want = {
        all = { player = true, target = true, targetClass = true, targettarget = true, focus = true, swing = true,
            castBar = true, secondary = true, bags = true, windows = true },
        notarget = { player = true, target = false, targetClass = false, targettarget = true, focus = true, swing = true,
            castBar = true, secondary = true, bags = true, windows = true },
        noframes = { player = false, target = false, targetClass = false, targettarget = true, focus = true, swing = true,
            castBar = true, secondary = true, bags = true, windows = true },
        nohud = { player = false, target = false, targetClass = false, targettarget = true, focus = true, swing = false,
            castBar = false, secondary = false, bags = true, windows = true },
        extras = { player = false, target = false, targetClass = false, targettarget = false, focus = false, swing = false,
            castBar = false, secondary = false, bags = true, windows = true },
    }
    local probe = Load({ db = Database() })
    local values, order = probe.E.ScopeChoices()
    Check(#order == 5 and order[1] == "all" and order[2] == "notarget" and order[3] == "noframes" and order[4] == "nohud"
        and order[5] == "extras", "five scopes, the whole thing first")
    Check(values.all == "Everything" and values.notarget == "All but the target frame", "and their names")
    Check(probe.E.ScopeKey() == "all" and probe.E.DEFAULT_SCOPE == "all", "everything to start")
    local seen = {}
    for _, key in ipairs(order) do
        probe.E.SetScope(key)
        local text = probe.E.ScopeText()
        Check(type(text) == "string" and #text > 20 and not seen[text], key .. " has a sentence of its own")
        seen[text] = true
    end
    Check(probe.E.SetScope("extras") and probe.E.ScopeText():find("only the windows", 1, true) ~= nil,
        "the windows choice says it colors only the windows, tooltips, menus and bags")
    probe.E.SetScope("all")
    Check(probe.E.SetScope("nope") == false and probe.E.ScopeKey() == "all", "an unknown scope changes nothing")
    local saved = Load({ db = Database(), account = { euiPaletteState = { scope = "gone" } } })
    Check(saved.E.ScopeKey() == "all", "a saved scope that no longer exists reads as everything")

    for _, key in ipairs(order) do
        local s = Load({ db = Database(), account = { euiPalette = true, euiPaletteState = { scope = key } } })
        local original = Copy(s.env.EllesmereUIDB)
        local result = s.E.Apply(s.E.MANUAL)
        local touched = Touched(s)
        for part, expected in pairs(want[key]) do
            Check(touched[part] == expected, key .. ": " .. part .. (expected and " is colored" or " is left alone"))
        end
        if key ~= "all" then
            Check(s.E.Apply(s.E.MANUAL).changed == 0, key .. ": a second pass changes nothing")
        end
        local frames = Default(s).EllesmereUIUnitFrames
        local firstFrames = original.profiles.Default.addons.EllesmereUIUnitFrames
        if key ~= "all" then Check(Equal(frames.target, firstFrames.target), key .. ": the target frame is as it was, to the last key") end
        if key == "noframes" or key == "nohud" then
            Check(Equal(frames.player, firstFrames.player), key .. ": so is your frame")
        end
        if key == "nohud" or key == "extras" then
            Check(Equal(Default(s).EllesmereUIResourceBars, original.profiles.Default.addons.EllesmereUIResourceBars),
                key .. ": and the resource bars")
        end
        if key == "extras" then
            Check(Equal(frames, firstFrames), key .. ": every unit frame is as it was")
        end
        local record = s.env.NaowhForeverDB.account.euiPaletteState.profiles.Default
        for path in pairs(record.backup) do
            if key ~= "all" then Check(not path:find("UnitFrames.target.", 1, true), key .. ": no target path kept: " .. path) end
            if key == "noframes" or key == "nohud" then Check(not path:find("UnitFrames.player.", 1, true), key .. ": no player path kept") end
            if key == "nohud" then Check(not path:find("ResourceBars", 1, true), key .. ": no resource bar path kept") end
            if key == "extras" then Check(path:find("EllesmereUIBags", 1, true), key .. ": only the bags are kept in the profile") end
        end
        Check(result.total > 0, key .. ": there is something to write")
        s.E.Restore()
        Check(Equal(s.env.EllesmereUIDB, original), key .. ": restore leaves the profile as it was")
    end

    local s = Load({ db = Database(), account = { euiPalette = true } })
    local original = Copy(s.env.EllesmereUIDB)
    s.E.Apply(s.E.MANUAL)
    Check(Touched(s).player and Touched(s).target and Touched(s).swing, "everything colored first")
    local result = s.E.ChooseScope("noframes")
    Check(result and result.changed > 0, "a narrower scope gives the colors back, and counts them")
    local now = Touched(s)
    Check(not now.player and not now.target and not now.targetClass and now.focus and now.swing, "your frame and the target frame are back, the rest stays")
    Check(Equal(Default(s).EllesmereUIUnitFrames.target, original.profiles.Default.addons.EllesmereUIUnitFrames.target),
        "the target frame is as it was")
    Check(s.E.ChooseScope("all").changed > 0 and Touched(s).player and Touched(s).target, "everything again colors them")
    s.E.SetScope("nohud")
    local login = s.E.Apply(s.E.LOGIN)
    Check(login.changed > 0 and not Touched(s).swing and not Touched(s).player, "a login with a narrower scope gives them back as well")
    s.E.Restore()
    Check(Equal(s.env.EllesmereUIDB, original), "restore after all of that leaves the profile as it was")

    local w = Load({ db = Database(), account = { euiPalette = true } })
    local wOriginal = Copy(w.env.EllesmereUIDB)
    w.E.Apply(w.E.MANUAL)
    Check(w.E.ChooseScope("extras").changed > 0 and not Touched(w).player and Touched(w).windows and Touched(w).bags,
        "from everything to the extras: the frames are given back, the windows and bags stay")
    Check(w.E.ChooseScope("nohud").changed > 0 and Touched(w).windows and not Touched(w).swing, "and on to the other choices")
    Check(w.E.ChooseScope("notarget").changed > 0 and Touched(w).swing and not Touched(w).target and Touched(w).windows, "wider again")
    w.E.Restore()
    Check(Equal(w.env.EllesmereUIDB, wOriginal), "restore after the extras leaves the whole database as it was")

    local count = 0
    for _, scope in ipairs(probe.E.SCOPES) do
        count = count + 1
        for _, pattern in ipairs(scope.skip) do Check(pcall(string.find, "x", pattern), "a scope's pattern is a pattern: " .. pattern) end
    end
    Check(count == 5 and #probe.E.SCOPES[1].skip == 0 and probe.E.SCOPES[5].only, "the scopes in the data")
end

-- Gradient backgrounds -------------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database(), account = { euiPalette = true } })
    local E = s.E
    local db = s.env.EllesmereUIDB
    local addons = Default(s)
    addons.EllesmereUIResourceBars.health = { bgR = 0.5, bgG = 0.5, bgB = 0.5, bgA = 0.7 }
    addons.EllesmereUINameplates = { bgColor = Rgb(0.5, 0.5, 0.5) }
    local original = Copy(db)
    local colors = E.Colors("current")
    Check(E.Gradient() == false, "the gradient is off to start")
    E.Apply(E.MANUAL)
    local chat, health, plates = addons.EllesmereUIChat.chat, addons.EllesmereUIResourceBars.health, addons.EllesmereUINameplates
    Check(chat.bgGradientEnabled == nil and health.bgGradientColor == nil and plates.bgGradientEnabled == nil,
        "off: nothing of it is written")
    Check(Close(chat.bgR, colors.bg[1]) and Close(health.bgR, colors.bgDeep[1]), "off: the backgrounds are the palette's own")
    E.ChooseGradient(true)
    Check(E.Gradient() and s.ns.AccountSettings().euiPaletteState.gradient == true, "on: it is saved")
    Check(chat.bgGradientEnabled == true and chat.bgGradientDir == "HORIZONTAL", "on: the chat panel is a left to right gradient")
    Check(Close(chat.bgR, colors.bgTint[1]) and Close(chat.bgG, colors.bgTint[2]) and Close(chat.bgB, colors.bgTint[3]),
        "starting from the background with the accent in it, on the left")
    Check(Close(chat.bgGradientColor.r, colors.bg[1]) and Close(chat.bgGradientColor.g, colors.bg[2])
        and Close(chat.bgGradientColor.b, colors.bg[3]), "and ending in the plain background on the right")
    Check(health.bgGradientEnabled == true and health.bgGradientDir == "HORIZONTAL" and Close(health.bgR, colors.bgDeepTint[1])
        and Close(health.bgGradientColor.b, colors.bgDeep[3]), "so is the health bar, from the deep background")
    Check(plates.bgGradientEnabled == true and plates.bgGradientDir == "HORIZONTAL" and Close(plates.bgColor.g, colors.bgDeepTint[2])
        and Close(plates.bgGradientColor.g, colors.bgDeep[2]), "and the nameplates")
    local cast = addons.EllesmereUIResourceBars.castBar
    Check(cast.bgGradientEnabled == nil and cast.bgGradientColor == nil and Close(cast.bgR, colors.bg[1]),
        "the cast bar has no background gradient in EllesmereUI: it is not given one and keeps the palette's background")
    Check(addons.EllesmereUIResourceBars.primary == nil, "a bar that is not there is not made")
    Check(E.Apply(E.MANUAL).changed == 0, "a second pass changes nothing")
    E.ChooseGradient(false)
    Check(not E.Gradient() and chat.bgGradientEnabled == nil and chat.bgGradientDir == nil and chat.bgGradientColor == nil
        and health.bgGradientEnabled == nil and plates.bgGradientColor == nil, "off again: the gradient is taken out")
    Check(Close(chat.bgR, colors.bg[1]), "and the chat panel is the palette's again")
    E.ChooseGradient(true)
    E.ChooseScope("extras")
    Check(chat.bgGradientEnabled == nil and chat.bgR == nil, "a scope that is only windows and bags leaves the gradient out and gives the chat panel back")
    E.ChooseScope("all")
    Check(chat.bgGradientEnabled == true, "and everything brings it back")
    E.Restore()
    Check(Equal(db, original), "restore gives every gradient key back, to the last key")
    local again = Load({ db = Database() })
    again.E.Command("gradient on")
    Check(again.E.Gradient() and again.E.Enabled(), "/nf palette gradient on")
    again.E.Command("gradient")
    Check(again.printed[#again.printed]:find("on", 1, true), "/nf palette gradient says where it stands")
    again.E.Command("gradient off")
    Check(not again.E.Gradient(), "/nf palette gradient off")
end

-- Richer window color ---------------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database(), account = { euiPalette = true } })
    local E = s.E
    local db = s.env.EllesmereUIDB
    local original = Copy(db)
    local colors = E.Colors("current")
    Check(E.RichWindows() == false, "the richer window color is off to start")
    E.Apply(E.MANUAL)
    Check(Close(db.blizzWindowModernDefault.r, colors.bg[1]) and Close(db.blizzWindowModernDefault.b, colors.bg[3]),
        "off: the game windows are the background color")
    E.ChooseRichWindows(true)
    local window = db.blizzWindowModernDefault
    Check(E.RichWindows() and s.ns.AccountSettings().euiPaletteState.richWindows == true, "on: it is saved")
    Check(Close(window.r, colors.windowBg[1]) and Close(window.g, colors.windowBg[2]) and Close(window.b, colors.windowBg[3])
        and Close(window.a, 0.97), "on: the game windows are the richer color, with their opacity")
    Check(not Close(window.g, colors.bg[2]), "and it is not the plain background")
    Check(E.Apply(E.MANUAL).changed == 0, "a second pass changes nothing")
    E.ChooseScope("extras")
    Check(Close(window.g, colors.windowBg[2]), "the windows-only choice keeps it, windows are what it is for")
    E.ChooseScope("all")
    E.ChooseRichWindows(false)
    Check(not E.RichWindows() and Close(window.g, colors.bg[2]), "off again: the plain background")
    E.ChooseRichWindows(true)
    E.Restore()
    Check(Equal(db, original), "restore gives the window color back, to the last key")
    local again = Load({ db = Database() })
    again.E.Command("windows on")
    Check(again.E.RichWindows() and again.E.Enabled(), "/nf palette windows on")
    again.E.Command("windows")
    Check(again.printed[#again.printed]:find("on", 1, true), "/nf palette windows says where it stands")
    again.E.Command("windows off")
    Check(not again.E.RichWindows(), "/nf palette windows off")
end

-- Restore from the switch --------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database() })
    local original = Copy(s.env.EllesmereUIDB)
    s.E.SetEnabled(true)
    local count = s.E.RestoreOriginal()
    Check(count > 20 and not s.E.Enabled(), "restore gives the colors back and turns the palette off")
    Check(Equal(s.env.EllesmereUIDB, original), "all of them")
    Check(s.eui.refreshed == 2, "and redraws")

    local off = Load({ db = Database() })
    local db = off.env.EllesmereUIDB
    off.E.SetEnabled(true)
    off.env.EllesmereUIDB = nil
    Check(off.E.RestoreOriginal() == 0 and not off.E.Enabled(), "EllesmereUI disabled: restore writes nothing")
    off.env.EllesmereUIDB = db
    Check(off.E.Restore() > 20 and Equal(db, Database()), "and keeps what was there for the next restore")
end

-- Login ----------------------------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database(), account = { euiPalette = true } })
    s.Fire("ADDON_LOADED", "NaowhForever")
    Check(s.boot.events.PLAYER_LOGIN and not s.boot.events.ADDON_LOADED, "on: it waits for the login")
    s.Fire("PLAYER_LOGIN")
    Check(#s.timers == 1 and s.eui.refreshed == 0, "the first pass waits, EllesmereUI has to enable its modules")
    s.Advance(2)
    Check(s.eui.refreshed == 1 and #s.hooked == 4 and #s.printed == 1, "then paints, hooks and says so")
    s.env.EllesmereUIDB.profiles.Other = Profile(0.3)
    s.eui.SwitchProfile("Other")
    s.Advance(0.7)
    Check(s.eui.refreshed == 1 and #s.printed == 2, "a profile change just after a redraw paints and says so")
    s.Advance(3)
    Check(s.eui.refreshed == 2, "and redraws once the gap has passed")
    local second = Load({ db = Copy(s.env.EllesmereUIDB), account = Copy(s.env.NaowhForeverDB.account) })
    second.Login()
    Check(second.eui.refreshed == 0 and #second.printed == 0, "a login that finds it all in place says nothing and redraws nothing")

    local combat = Load({ db = Database(), account = { euiPalette = true } })
    combat.env.inCombat = true
    combat.Login()
    Check(combat.eui.refreshed == 0 and combat.boot.events.PLAYER_REGEN_ENABLED, "in combat the redraw waits")
    combat.env.inCombat = false
    combat.Fire("PLAYER_REGEN_ENABLED")
    Check(combat.eui.refreshed == 1 and not combat.boot.events.PLAYER_REGEN_ENABLED, "and happens when it ends, once")

    local broken = Load({ db = Database(), account = { euiPalette = true } })
    broken.eui.fail = true
    broken.Login()
    Check(#broken.reported == 1 and broken.reported[1]:find("redraw failed", 1, true), "a failing redraw goes to the error handler")
end

-- Without EllesmereUI, and with the standalone --------------------------------------------------------------------------
do
    local s = Load({ db = Database(), account = { euiPalette = true }, exists = false })
    s.Login()
    Check(not s.E.Active() and s.eui.refreshed == 0 and #s.hooked == 0, "no EllesmereUI: nothing happens")
    Check(s.E.SetEnabled(true) == nil, "and turning it on paints nothing")

    s = Load({ db = Database(), standalone = true })
    s.E.SetEnabled(true)
    Check(s.E.Enabled() and not s.E.Active(), "Palette for EUI loaded: the switch is kept, the palette stands down")
    Check(s.E.ApplyNow() == nil and #s.hooked == 0, "it does not paint")
    s.Login()
    Check(s.eui.refreshed == 0 and s.env.NaowhForeverDB.account.euiPaletteState == nil, "not at login either")
end

-- The command ---------------------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database() })
    local E = s.E
    local function Said() local n = #s.printed; return s.printed[n] end
    local function Heard(text)
        for _, line in ipairs(s.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end
    E.Command("")
    Check(#s.printed == 3 and s.printed[1]:find("off", 1, true) and s.printed[2]:find("Everything", 1, true),
        "no argument: the state, where it goes and the usage")
    for i = #s.printed, 1, -1 do s.printed[i] = nil end
    E.Command("list")
    Check(#s.printed >= 1, "list")
    E.Command("nothing like it")
    Check(Said():find("No palette called", 1, true), "an unknown name")
    E.Command("mid")
    Check(E.PaletteKey() == "midnight" and E.Enabled(), "a name's start picks it")
    E.Command("naowh (default)")
    Check(E.PaletteKey() == "default", "a name with its brackets")
    E.Command("s")
    Check(E.PaletteKey() == "default", "one letter picks nothing")
    E.Command("cr")
    Check(E.PaletteKey() == "crimson", "two letters pick a theme")
    E.Command("de")
    Check(E.PaletteKey() == "default", "a start that fits one theme")
    E.Command("c")
    Check(E.PaletteKey() == "default", "and one that fits several, nothing")
    for i = #s.printed, 1, -1 do s.printed[i] = nil end
    E.Command("apply")
    Check(Heard("already in place") and Heard("settings were skipped"), "apply says it is in place, and what it could not reach")
    for i = #s.printed, 1, -1 do s.printed[i] = nil end
    E.Command("scope")
    Check(#s.printed == 6 and Heard("Everything") and Heard("nohud") and Heard("extras"), "scope lists the scopes")
    E.Command("scope zzz")
    Check(Said():find("No scope called", 1, true), "an unknown scope")
    E.Command("scope no")
    Check(E.ScopeKey() == "all", "no is every scope but the first, so picks nothing")
    E.Command("scope noh")
    Check(E.ScopeKey() == "nohud", "a start of the key picks it")
    E.Command("scope ex")
    Check(E.ScopeKey() == "extras", "two letters of a key pick it")
    E.Command("scope All but the target frame")
    Check(E.ScopeKey() == "notarget", "a name picks it")
    E.Command("scope all")
    Check(E.ScopeKey() == "all", "and all is all")
    E.Command("off")
    Check(not E.Enabled(), "off")
    E.Command("apply")
    Check(not E.Enabled(), "apply while off does not turn it on")
    E.Command("on")
    Check(E.Enabled(), "on")
    E.Command("restore")
    Check(not E.Enabled() and Said():find("your own are back", 1, true), "restore")
    local missing = Load({ db = Database(), exists = false })
    missing.E.Command("on")
    Check(missing.printed[1]:find("not loaded", 1, true), "without EllesmereUI")
    local standalone = Load({ db = Database(), standalone = true })
    standalone.E.Command("on")
    Check(standalone.printed[1]:find("Palette for EUI", 1, true) and not standalone.E.Enabled(), "with the standalone")
end

-- The Settings fold -----------------------------------------------------------------------------------------------------
do
    local function Section(opts)
        local s = Load(opts)
        local calls, refreshed = {}, 0
        s.ns.UI = { RefreshPage = function() refreshed = refreshed + 1 end }
        local chunk = assert(loadstring(sectionSource, "PaletteSection"))
        setfenv(chunk, s.env)
        chunk("NaowhForever")
        local W = {}
        function W:SectionHeader(_, text) calls[#calls + 1] = { "header", text }; return nil, 1 end
        function W:Note(_, text) calls[#calls + 1] = { "note", text }; return nil, 1 end
        function W:SwitchFold(_, text, _, cfg) calls[#calls + 1] = { "fold", text, cfg }; return nil, 1 end
        function W:DualRow(_, _, left, right) calls[#calls + 1] = { "row", left, right }; return nil, 1 end
        function W:EndFold() calls[#calls + 1] = { "end" }; return nil, 0 end
        local y = s.ns.EUIPaletteSection(W, nil, 0)
        return s, calls, y, function() return refreshed end
    end

    local _, calls, y = Section({ db = Database(), exists = false })
    Check(#calls == 0 and y == 0, "no EllesmereUI: the fold is not there")

    _, calls = Section({ db = Database(), standalone = true })
    Check(#calls == 2 and calls[1][1] == "header" and calls[2][1] == "note", "the standalone: a note in place of the fold")

    _, calls = Section({ db = Database() })
    Check(#calls == 2 and calls[1][1] == "fold" and calls[2][1] == "end", "off: the title with its switch, and no rows")
    local cfg = calls[1][3]
    Check(cfg.rows == false and cfg.get() == false and cfg.tooltip ~= nil, "the switch reads the feature")

    local s, refreshed
    s, calls, _, refreshed = Section({ db = Database(), account = { euiPalette = true } })
    Check(#calls == 6 and calls[2][1] == "row" and calls[3][1] == "note" and calls[4][1] == "row" and calls[5][1] == "row"
        and calls[6][1] == "end", "on: the palette row, a line about the choice, the gradient toggle and two buttons")
    Check(calls[3][2] == s.E.ScopeText() and calls[3][2]:find("every part", 1, true) ~= nil, "the line says what everything colors")
    Check(calls[1][3].rows == true, "the fold has rows")
    local palette = calls[2][2]
    Check(palette.type == "dropdown" and palette.getValue() == "current" and palette.order[1] == "current", "the palette dropdown")
    local chips = palette.palette()
    Check(#chips == 3 and chips[1].r and chips[2].g and chips[3].b, "with three colors beside it")
    palette.setValue("midnight")
    Check(s.E.PaletteKey() == "midnight" and refreshed() == 1, "picking paints and redraws the page")
    local scope = calls[2][3]
    Check(scope.type == "dropdown" and scope.getValue() == "all" and #scope.order == 5, "the scope dropdown beside it")
    scope.setValue("nohud")
    Check(s.E.ScopeKey() == "nohud" and refreshed() == 2, "picking a scope redraws the page")
    local _, callsAfter = Section({ db = Database(), account = { euiPalette = true, euiPaletteState = { scope = "nohud" } } })
    Check(callsAfter[3][2]:find("resource bars", 1, true) ~= nil, "and the line follows the choice")
    local gradient, windows = calls[4][2], calls[4][3]
    Check(gradient.type == "toggle" and gradient.getValue() == false, "the gradient toggle")
    Check(windows.type == "toggle" and windows.getValue() == false, "and the richer window color beside it")
    local apply, restore = calls[5][2], calls[5][3]
    Check(apply.type == "button" and restore.type == "button", "the buttons")
    calls[1][3].set(false)
    Check(not s.E.Enabled() and refreshed() == 3, "the fold's switch turns it off")
    Check(Equal(s.env.EllesmereUIDB, Database()), "and gives EllesmereUI's own colors back")
    restore.onClick()
    Check(refreshed() == 4, "restore redraws the page")
    gradient.setValue(true)
    Check(s.E.Gradient() and s.E.Enabled() and refreshed() == 5, "turning the gradient on redraws the page and the palette is on")
    gradient.setValue(false)
    Check(not s.E.Gradient() and refreshed() == 6, "and off")
    windows.setValue(true)
    Check(s.E.RichWindows() and refreshed() == 7, "the richer window color redraws the page too")
    windows.setValue(false)
    Check(not s.E.RichWindows() and refreshed() == 8, "and off")
end

-- The data -----------------------------------------------------------------------------------------------------------
do
    local s = Load({ db = Database() })
    local E = s.E
    local roles = {}
    for _, role in ipairs(E.ROLES) do roles[role] = true end
    local function Role(entry) return type(entry) == "table" and entry[1] or entry end
    local function Path(path)
        return path:match("^addons%.EllesmereUI%w+%.[%w_%.%*%[%]]+$") or path:match("^profile%.[%w_%.%*%[%]]+$")
            or path:match("^account%.[%w_%.%*%[%]]+$")
    end
    for path, entry in pairs(E.COLORS) do
        Check(Path(path) and roles[Role(entry)], "COLORS: " .. path)
    end
    for _, group in ipairs(E.GROUPS) do
        for path, entry in pairs(group.colors) do Check(Path(path) and roles[Role(entry)], group.key .. ": " .. path) end
        for path in pairs(group.switches or {}) do Check(Path(path), group.key .. " switch: " .. path) end
    end
    for path, value in pairs(E.SWITCHES) do
        Check(Path(path) and (type(value) == "boolean" or type(value) == "string"), "SWITCHES: " .. path)
    end
    Check(Count(E.ROLES) == 23, "twenty-three roles")
    Check(Count(E.COLORS) > 60 and Count(E.GROUPS) == 7, "the data is all there")
end

print(("test-eui-palette: %d checks passed"):format(cases))
