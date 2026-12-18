-- PaletteSection.lua: the EllesmereUI Palette fold of the Settings page.
local ns = _G.NaowhForever
local UI = ns.UI
local E = ns.EUI

local TITLE = "EllesmereUI Palette"
local TEXT_TIP = "Colors EllesmereUI with your Naowh theme, or one of the Naowh themes, and puts the colors back "
    .. "after a profile change or an installer. Colors you change in EllesmereUI for these are put back at the "
    .. "next login or profile change. Restore gives you EllesmereUI's own colors back."
local TEXT_PALETTE_TIP = "The colors EllesmereUI is painted with: your current Naowh theme, or one of the Naowh themes."
local TEXT_SCOPE_TIP = "Which parts of EllesmereUI get the palette. The rest keep EllesmereUI's own colors."
local TEXT_GRADIENT_TIP = "Tints chat, bars and nameplates with your accent, fading to the background."
local TEXT_WINDOWS_TIP = "Paints the game windows a deeper color, so Blizzard's art does not wash them out."
local TEXT_APPLY_TIP = "Writes the palette into EllesmereUI's colors again, in case something changed them."
local TEXT_RESTORE_TIP = "Puts back the colors and switches EllesmereUI had before the palette, and turns the palette off."
local TEXT_STANDALONE = "Palette for EUI is loaded and already colors EllesmereUI. Turn it off to use this one."

local function Chip(c) return { r = c[1], g = c[2], b = c[3] } end

local function Chips()
    local colors = E.Colors(E.PaletteKey())
    if not colors then return {} end
    return { Chip(colors.bg), Chip(colors.accent), Chip(colors.fill) }
end

local function SetEnabled(on)
    if on then
        E.SetEnabled(true)
    else
        E.RestoreOriginal()
    end
    UI:RefreshPage(true)
end

local function Choose(key)
    E.Report(E.Choose(key))
    UI:RefreshPage(true)
end

local function ChooseScope(key)
    E.Report(E.ChooseScope(key))
    UI:RefreshPage(true)
end

local function ChooseGradient(on)
    E.Report(E.ChooseGradient(on))
    UI:RefreshPage(true)
end

local function ChooseRichWindows(on)
    E.Report(E.ChooseRichWindows(on))
    UI:RefreshPage(true)
end

local function Apply()
    E.Report(E.ApplyNow())
end

local function Restore()
    E.RestoreOriginal()
    UI:RefreshPage(true)
end

local function PaletteRow()
    local values, order = E.PaletteChoices()
    return { type = "dropdown", text = "Palette", values = values, order = order, tooltip = TEXT_PALETTE_TIP,
        getValue = E.PaletteKey, palette = Chips, setValue = Choose }
end

local function ScopeRow()
    local values, order = E.ScopeChoices()
    return { type = "dropdown", text = "Apply To", values = values, order = order, tooltip = TEXT_SCOPE_TIP,
        getValue = E.ScopeKey, setValue = ChooseScope }
end

local function GradientRow()
    return { type = "toggle", text = "Gradient Backgrounds", tooltip = TEXT_GRADIENT_TIP, getValue = E.Gradient,
        setValue = ChooseGradient }
end

local function WindowsRow()
    return { type = "toggle", text = "Richer Window Color", tooltip = TEXT_WINDOWS_TIP, getValue = E.RichWindows,
        setValue = ChooseRichWindows }
end

local function ButtonRows()
    return { type = "button", text = "Apply Again", buttonText = "Apply", tooltip = TEXT_APPLY_TIP, onClick = Apply },
        { type = "button", text = "Restore EllesmereUI's Colors", buttonText = "Restore", tooltip = TEXT_RESTORE_TIP,
          onClick = Restore }
end

function ns.EUIPaletteSection(W, parent, y)
    if not E.Exists() then return y end
    if E.Standalone() then
        local _, h = W:SectionHeader(parent, TITLE, y); y = y - h
        _, h = W:Note(parent, TEXT_STANDALONE, y)
        return y - h
    end
    local on = E.Enabled()
    local _, h = W:SwitchFold(parent, TITLE, y, {
        get = E.Enabled, set = SetEnabled, tooltip = TEXT_TIP, rows = on, open = UI.filter ~= nil })
    y = y - h
    if on then
        _, h = W:DualRow(parent, y, PaletteRow(), ScopeRow()); y = y - h
        _, h = W:Note(parent, E.ScopeText(), y); y = y - h
        _, h = W:DualRow(parent, y, GradientRow(), WindowsRow()); y = y - h
        _, h = W:DualRow(parent, y, ButtonRows()); y = y - h
    end
    W:EndFold(parent)
    return y
end
