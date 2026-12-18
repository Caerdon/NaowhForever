-- Palettes.lua: the colors EllesmereUI is painted with, made from a Naowh theme.
local ns = _G.NaowhForever

local floor, abs, min, max = math.floor, math.abs, math.min, math.max

local E = {}
ns.EUI = E

local CURRENT_KEY, DEFAULT_KEY, FOREVER_KEY = "current", "default", "forever"
local TEXT_CURRENT = ns.L("Current Naowh Theme")
local TEXT_DEFAULT = ns.L("Naowh (default)")
local TEXT_FOREVER = ns.L("Forever")

local BYTE_MAX = 255
local ROUND = 0.5
local DEGREES, SECTOR = 360, 60
local WHITE = { 1, 1, 1 }
local BLACK = { 0, 0, 0 }

local LUMA_RED, LUMA_GREEN, LUMA_BLUE = 0.2126, 0.7152, 0.0722
local LINEAR_KNEE, LINEAR_SLOPE, GAMMA_OFFSET, GAMMA_SCALE, GAMMA = 0.03928, 12.92, 0.055, 1.055, 2.4
local FLARE = 0.05
local ROUNDING_ROOM = 0.05
local LIGHTEN_STEP, LIGHTEN_TRIES = 0.06, 40
local MIN_COLOR_CONTRAST, MIN_TEXT_CONTRAST = 4.5, 7

local FILL_TOWARD_TEXT = 0.12
local DEEP_VALUE = 0.8
local SPARE_VALUE = 0.95
local POWER_HUE, POWER_SAT_MIN, POWER_SAT_MAX = 150, 0.45, 0.75
local ALT_HUE, ALT_SAT_MIN, ALT_SAT_MAX = -60, 0.5, 0.8
local ABSORB_TOWARD_TEXT = 0.5
local BAR_HUES = { res2 = 25, swing1 = 55, swing2 = 90, swing3 = -90, swing4 = 120 }
local BAR_SAT_MIN, BAR_SAT_MAX = 0.3, 0.75
local CAST_HUE, CAST_SAT_MIN, CAST_SAT_MAX = -35, 0.35, 0.8
local CAST_SAME_HUE, CAST_MIN_SATURATION = 25, 0.15
local GRADIENT_TINT = 0.3
local PAGE_ART_COLOR, PAGE_ART_SHARE, WINDOW_CANCEL_SHARE = { 0.69, 0.53, 0.34 }, 0.1, 0.5

E.ROLES = { "accent", "accentDeep", "text", "bg", "slot", "fill", "power", "alt", "castbar", "absorb", "glow",
    "border", "bgDeep", "healthAlt", "res2", "swing1", "swing2", "swing3", "swing4", "slotLit", "bgTint", "bgDeepTint", "windowBg" }
E.CURRENT_KEY = CURRENT_KEY
E.DEFAULT_KEY = DEFAULT_KEY

local function Clamp(x, low, high) return max(low, min(high, x)) end

local function Byte(x) return Clamp(floor(x * BYTE_MAX + ROUND), 0, BYTE_MAX) end

local function Quantize(c) return { Byte(c[1]) / BYTE_MAX, Byte(c[2]) / BYTE_MAX, Byte(c[3]) / BYTE_MAX } end

local function RGBToHSV(c)
    local r, g, b = c[1], c[2], c[3]
    local hi, lo = max(r, g, b), min(r, g, b)
    local span, hue = hi - lo, 0
    if span > 0 then
        if hi == r then hue = ((g - b) / span) % 6
        elseif hi == g then hue = (b - r) / span + 2
        else hue = (r - g) / span + 4 end
    end
    return (hue * SECTOR) % DEGREES, hi == 0 and 0 or span / hi, hi
end

local function HSVToRGB(hue, sat, value)
    local sector = (hue % DEGREES) / SECTOR
    local chroma = value * sat
    local x = chroma * (1 - abs(sector % 2 - 1))
    local base = value - chroma
    local r, g, b
    if sector < 1 then r, g, b = chroma, x, 0
    elseif sector < 2 then r, g, b = x, chroma, 0
    elseif sector < 3 then r, g, b = 0, chroma, x
    elseif sector < 4 then r, g, b = 0, x, chroma
    elseif sector < 5 then r, g, b = x, 0, chroma
    else r, g, b = chroma, 0, x end
    return { r + base, g + base, b + base }
end

local function Linear(x)
    if x <= LINEAR_KNEE then return x / LINEAR_SLOPE end
    return ((x + GAMMA_OFFSET) / GAMMA_SCALE) ^ GAMMA
end

local function Luminance(c)
    return LUMA_RED * Linear(c[1]) + LUMA_GREEN * Linear(c[2]) + LUMA_BLUE * Linear(c[3])
end

local function Contrast(a, b)
    local x, y = Luminance(a), Luminance(b)
    if x < y then x, y = y, x end
    return (x + FLARE) / (y + FLARE)
end

local function Mix(a, b, share)
    return { a[1] + (b[1] - a[1]) * share, a[2] + (b[2] - a[2]) * share, a[3] + (b[3] - a[3]) * share }
end

local function UnderPageArt(c)
    local out = {}
    for i = 1, 3 do out[i] = max(0, (c[i] - PAGE_ART_SHARE * PAGE_ART_COLOR[i]) / (1 - PAGE_ART_SHARE)) end
    return out
end

local function Readable(c, backdrop, minimum)
    local toward = Contrast(WHITE, backdrop) >= Contrast(BLACK, backdrop) and WHITE or BLACK
    for _ = 1, LIGHTEN_TRIES do
        if Contrast(c, backdrop) >= minimum + ROUNDING_ROOM then break end
        c = Mix(c, toward, LIGHTEN_STEP)
    end
    return c
end

local function Lit(c)
    local top = max(c[1], c[2], c[3])
    if top <= 0 then return c end
    return Quantize({ c[1] / top, c[2] / top, c[3] / top })
end

local function HueGap(a, b)
    local d = abs(a - b) % DEGREES
    return min(d, DEGREES - d)
end

local function Derive(theme)
    local surface = theme.panel
    local accent = Readable(theme.accent, surface, MIN_COLOR_CONTRAST)
    local hue, sat, value = RGBToHSV(accent)
    local fill = Readable(Mix(accent, theme.fg, FILL_TOWARD_TEXT), surface, MIN_COLOR_CONTRAST)
    local roles = {
        accent = accent,
        accentDeep = Readable(HSVToRGB(hue, sat, value * DEEP_VALUE), surface, MIN_COLOR_CONTRAST),
        text = Readable(theme.fg, surface, MIN_TEXT_CONTRAST),
        bg = surface,
        slot = theme.line,
        fill = fill,
        power = Readable(HSVToRGB(hue + POWER_HUE, Clamp(sat, POWER_SAT_MIN, POWER_SAT_MAX), SPARE_VALUE),
            surface, MIN_COLOR_CONTRAST),
        alt = Readable(HSVToRGB(hue + ALT_HUE, Clamp(sat, ALT_SAT_MIN, ALT_SAT_MAX), SPARE_VALUE),
            surface, MIN_COLOR_CONTRAST),
        absorb = Mix(theme.muted, theme.fg, ABSORB_TOWARD_TEXT),
        border = theme.line,
        bgDeep = theme.bg,
        healthAlt = fill,
    }
    for role, c in pairs(roles) do roles[role] = Quantize(c) end
    roles.glow = roles.accent
    roles.castbar = roles.accentDeep
    roles.slotLit = Lit(roles.slot)
    roles.bgTint = Quantize(Mix(roles.bg, roles.accent, GRADIENT_TINT))
    roles.bgDeepTint = Quantize(Mix(roles.bgDeep, roles.accent, GRADIENT_TINT))
    roles.windowBg = Quantize(Mix(roles.bg, UnderPageArt(roles.bg), WINDOW_CANCEL_SHARE))
    local accentHue, accentSat = RGBToHSV(roles.accent)
    for role, offset in pairs(BAR_HUES) do
        local c = HSVToRGB(accentHue + offset, Clamp(accentSat, BAR_SAT_MIN, BAR_SAT_MAX), SPARE_VALUE)
        roles[role] = Quantize(Readable(c, roles.bg, MIN_COLOR_CONTRAST))
    end
    local castHue = RGBToHSV(roles.castbar)
    if accentSat >= CAST_MIN_SATURATION and HueGap(accentHue, castHue) < CAST_SAME_HUE then
        local c = HSVToRGB(accentHue + CAST_HUE, Clamp(accentSat, CAST_SAT_MIN, CAST_SAT_MAX), SPARE_VALUE)
        roles.castbar = Quantize(Readable(c, roles.bg, MIN_COLOR_CONTRAST))
    end
    return roles
end

local function Six(source)
    if type(source) ~= "table" then return nil end
    local theme = {}
    for _, token in ipairs(ns.THEME_EDITABLE) do
        local c = source[token]
        if type(c) ~= "table" then return nil end
        local r, g, b = tonumber(c.r), tonumber(c.g), tonumber(c.b)
        if not (r and g and b) then return nil end
        theme[token] = { r, g, b }
    end
    return theme
end

local function FromList(list)
    local source = {}
    for i, token in ipairs(ns.THEME_EDITABLE) do source[token] = list[i] end
    return Six(source)
end

function E.Theme(key)
    if key == CURRENT_KEY then return Six(ns.THEME) end
    if key == FOREVER_KEY then return Six(ns.FOREVER_SKIN) end
    if key == DEFAULT_KEY then return FromList(ns.ThemePalette("")) end
    if type(key) == "string" and ns.THEME_PRESETS[key] then return FromList(ns.ThemePalette(key)) end
    return nil
end

function E.Colors(key)
    local theme = E.Theme(key)
    return theme and Derive(theme)
end

function E.PaletteChoices()
    local values = { [CURRENT_KEY] = TEXT_CURRENT, [DEFAULT_KEY] = TEXT_DEFAULT, [FOREVER_KEY] = TEXT_FOREVER }
    local order = { CURRENT_KEY, DEFAULT_KEY }
    for _, key in ipairs(ns.THEME_PRESET_ORDER) do
        local preset = ns.THEME_PRESETS[key]
        if type(preset) == "table" then
            values[key] = preset.name
            order[#order + 1] = key
        end
    end
    order[#order + 1] = FOREVER_KEY
    return values, order
end

function E.PaletteName(key)
    local values = E.PaletteChoices()
    return values[key]
end
