-- Themes.lua: the bag windows' looks, swappable tables of colours and textures kept apart from layout; paid themes stay locked unless unlocked (Bags.Themes).
local ns = _G.NaowhForever

local B = ns.Bags
local S = B.Settings
local T = ns.THEME

local DEFAULT = "nf"
local SUBLEVEL = 7
local TEXT_LOCKED = ns.L("%s is a paid theme and isn't unlocked, so Bags uses the NF theme.")
local TEXT_LOCKED_NAME = ns.L("%s (locked)")

local themes, order = {}, {}
local painted = {}

local Themes = {}
B.Themes = Themes

function Themes.Register(theme)
    if themes[theme.id] then return end
    themes[theme.id] = theme
    order[#order + 1] = theme.id
end

function Themes.Unlocked(id)
    local theme = themes[id]
    if not theme then return false end
    if not theme.paid then return true end
    return ns.BagsThemeUnlocked ~= nil and ns.BagsThemeUnlocked(id) == true
end

function Themes.Current()
    local id = S.Get("theme")
    if themes[id] and Themes.Unlocked(id) then return themes[id] end
    return themes[DEFAULT]
end

function Themes.Choice()
    local names, list = {}, {}
    for _, id in ipairs(order) do
        local theme = themes[id]
        names[id] = Themes.Unlocked(id) and theme.name or TEXT_LOCKED_NAME:format(theme.name)
        list[#list + 1] = id
    end
    return { names, list }
end

local function Layer(frame)
    local layer = painted[frame]
    if layer then return layer end
    layer = {}
    layer.bg = frame:CreateTexture(nil, "BACKGROUND", nil, SUBLEVEL)
    layer.bg:SetAllPoints()
    layer.edge = CreateFrame("Frame", nil, frame)
    layer.edge:SetAllPoints()
    layer.edge:SetFrameLevel(frame:GetFrameLevel() + 1)
    layer.border = ns.Border(layer.edge, T.fg)
    painted[frame] = layer
    return layer
end

function Themes.Paint(frame)
    local look = Themes.Current().look
    local layer = Layer(frame)
    layer.bg:SetShown(look.bg ~= nil)
    layer.edge:SetShown(look.border ~= nil)
    if look.bg then
        if look.texture then
            layer.bg:SetTexture(look.texture, "REPEAT", "REPEAT")
            layer.bg:SetHorizTile(true)
            layer.bg:SetVertTile(true)
            layer.bg:SetVertexColor(look.bg.r, look.bg.g, look.bg.b, look.bg.a)
        else
            layer.bg:SetColorTexture(look.bg.r, look.bg.g, look.bg.b, look.bg.a)
        end
    end
    if look.border then layer.border:SetColor(look.border.r, look.border.g, look.border.b) end
end

function Themes.Slot()
    return Themes.Current().look.slot or T.panel
end

function Themes.Header()
    return Themes.Current().look.header or T.muted
end

function Themes.Dim()
    return Themes.Current().look.dim
end

local repainters = {}

function Themes.OnChange(fn)
    repainters[#repainters + 1] = fn
end

function Themes.Repaint()
    for frame in pairs(painted) do Themes.Paint(frame) end
    for i = 1, #repainters do repainters[i]() end
end

Themes.Register({ id = "nf", name = ns.L("NF"), look = {} })
Themes.Register({ id = "blizzard", name = ns.L("Blizzard-like"), look = {
    bg = { r = 0.55, g = 0.5, b = 0.45, a = 1 }, texture = "Interface\\FrameGeneral\\UI-Background-Rock",
    border = { r = 0.8, g = 0.65, b = 0.3 }, slot = { r = 0.1, g = 0.08, b = 0.05 },
    header = { r = 1, g = 0.82, b = 0 },
} })
Themes.Register({ id = "flat", name = ns.L("Flat Dark"), look = {
    bg = { r = 0.06, g = 0.06, b = 0.07, a = 0.97 }, border = { r = 0.18, g = 0.18, b = 0.2 },
    slot = { r = 0.12, g = 0.12, b = 0.14 }, header = { r = 0.75, g = 0.75, b = 0.78 }, dim = 0.15,
} })
Themes.Register({ id = "gilded", name = ns.L("Gilded"), paid = true, look = {
    bg = { r = 0.09, g = 0.07, b = 0.04, a = 0.97 }, border = { r = 0.85, g = 0.68, b = 0.25 },
    slot = { r = 0.16, g = 0.12, b = 0.06 }, header = { r = 0.95, g = 0.8, b = 0.4 },
} })

S.OnChange(function(key)
    if key ~= "theme" then return end
    local id = S.Get("theme")
    if themes[id] and not Themes.Unlocked(id) then ns.Print(TEXT_LOCKED:format(themes[id].name)) end
    Themes.Repaint()
end)
