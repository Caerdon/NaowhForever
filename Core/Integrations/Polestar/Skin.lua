-- Skin.lua: the Naowh theme's colors as a Polestar skin, for Polestar's own windows.
local ns = _G.NaowhForever

local ADDON, OWNER = "Polestar", "NaowhForever"
local ID, NEEDS, SCHEME, BASE, AUTHOR, API = "naowh", "tokens", "dusk", "polestar", "Naowh", 2
local TEXT_NAME = ns.L("Naowh Forever")
local TEXT_DESC = ns.L("Polestar's windows in the colors of your Naowh theme.")
local BLACK = { r = 0, g = 0, b = 0 }
local BG_ALPHA, PANEL_ALPHA = 0.97, 0.98
local CONTROL_LIFT = 0.04
local SIDE_SHADE, FOOT_SHADE = 0.25, 0.15
local BAND_ACCENT = 0.08
local DIM_SHARE = 0.5

local registered

local function Polestar()
    return type(_G.Polestar) == "table" and _G.Polestar or nil
end

local function Solid(color, alpha)
    return { color.r, color.g, color.b, alpha or 1 }
end

local function Mix(from, to, share)
    return { from.r + (to.r - from.r) * share, from.g + (to.g - from.g) * share, from.b + (to.b - from.b) * share, 1 }
end

local function Tokens()
    local t = ns.THEME
    return { bg = Solid(t.bg, BG_ALPHA), panel = Solid(t.panel, PANEL_ALPHA), panelAlt = Mix(t.panel, t.fg, CONTROL_LIFT),
        sidebar = Mix(t.bg, BLACK, SIDE_SHADE), footer = Mix(t.bg, BLACK, FOOT_SHADE), sky = Mix(t.panel, t.accent, BAND_ACCENT),
        text = Solid(t.fg), textDim = Mix(t.fg, t.muted, DIM_SHARE), textMuted = Solid(t.muted), accent = Solid(t.accent),
        windowBorder = Solid(t.line) }
end

function ns.PolestarSkinAvailable()
    local polestar = Polestar()
    local theme = polestar and polestar.Theme
    if not (type(theme) == "table" and type(theme.RegisterSkin) == "function" and type(theme.HasCapability) == "function"
        and type(polestar.Get) == "function" and type(polestar.Set) == "function") then return false end
    local asked, has = pcall(theme.HasCapability, NEEDS)
    return asked and has == true
end

local function Register()
    if registered or not ns.PolestarSkinAvailable() then return end
    local version = C_AddOns.GetAddOnMetadata(OWNER, "Version")
    local ran, made = pcall(_G.Polestar.Theme.RegisterSkin, ID, { api = API, name = TEXT_NAME, addon = OWNER, author = AUTHOR,
        version = type(version) == "string" and version or nil, desc = TEXT_DESC, base = BASE, scheme = SCHEME,
        tokens = Tokens() })
    registered = ran and made == true
end

function ns.PolestarSkinOn()
    return registered and _G.Polestar.Get("ui.skin") == ID
end

function ns.SetPolestarSkin(on)
    if not ns.PolestarSkinAvailable() then return end
    Register()
    if on and not registered then return end
    local account = ns.AccountSettings()
    local wearing = _G.Polestar.Get("ui.skin")
    if on then
        if wearing ~= ID then account.polestarSkinWas = wearing end
        _G.Polestar.Set("ui.skin", ID)
    else
        if wearing == ID then _G.Polestar.Set("ui.skin", account.polestarSkinWas) end
        account.polestarSkinWas = nil
    end
end

local boot, painted = CreateFrame("Frame"), false
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then
        self:UnregisterAllEvents()
        return
    elseif name == OWNER then
        painted = true
    elseif name ~= ADDON then
        return
    end
    if not (painted and C_AddOns.IsAddOnLoaded(ADDON)) then return end
    self:UnregisterAllEvents()
    Register()
end)
