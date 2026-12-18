-- Commands.lua: /nf palette, the EllesmereUI Palette by hand, and the lines it prints.
local ns = _G.NaowhForever
local E = ns.EUI

local TEXT_USAGE = ns.L("/nf palette <name>, scope, gradient, windows, list, on, off, apply or restore: colors EllesmereUI with your Naowh theme")
local TEXT_NO_EUI = ns.L("EllesmereUI is not loaded.")
local TEXT_STANDALONE = ns.L("Palette for EUI is loaded and already colors EllesmereUI. Turn it off to use this one.")
local TEXT_STATUS = ns.L("EllesmereUI colors: %s, %s.")
local TEXT_ON, TEXT_OFF = ns.L("on"), ns.L("off")
local TEXT_APPLIED = ns.L("EllesmereUI colors: %s, %d settings changed.")
local TEXT_UP_TO_DATE = ns.L("EllesmereUI colors: %s is already in place.")
local TEXT_SKIPPED = ns.L("%d settings were skipped: a module EllesmereUI does not have, or a setting it no longer has.")
local TEXT_RESTORED = ns.L("EllesmereUI colors: your own are back (%d settings), and the palette is off.")
local TEXT_SWITCHED_OFF = ns.L("EllesmereUI colors: the palette is off. Your colors stay as they are, /nf palette restore puts your own back.")
local TEXT_NO_PALETTE = ns.L("No palette called %s. /nf palette list shows them.")
local TEXT_LIST = ns.L("EllesmereUI palettes:")
local TEXT_SCOPE_STATUS = ns.L("EllesmereUI colors go to: %s.")
local TEXT_NO_SCOPE = ns.L("No scope called %s. /nf palette scope shows them.")
local TEXT_SCOPE_LIST = ns.L("EllesmereUI colors can go to:")
local TEXT_GRADIENT_ON = ns.L("EllesmereUI gradient backgrounds: on. /nf palette gradient off turns them off.")
local TEXT_GRADIENT_OFF = ns.L("EllesmereUI gradient backgrounds: off. /nf palette gradient on turns them on.")
local TEXT_WINDOWS_ON = ns.L("EllesmereUI richer window color: on. /nf palette windows off turns it off.")
local TEXT_WINDOWS_OFF = ns.L("EllesmereUI richer window color: off. /nf palette windows on turns it on.")
local LIST_LINE = "%s %s (%s)"
local MARK, NO_MARK = ">", " "
local NOT_NAME = "[^%w]"
local MIN_START = 2

local function Normal(text)
    return (text:lower():gsub(NOT_NAME, ""))
end

local function Match(text, values, order)
    local want = Normal(text)
    if want == "" then return nil end
    local found
    for _, key in ipairs(order) do
        local name = Normal(values[key])
        if key == want or name == want then return key end
        if #want >= MIN_START and (key:find(want, 1, true) == 1 or name:find(want, 1, true) == 1) then
            if found then return nil end
            found = key
        end
    end
    return found
end

function E.Report(result)
    if not result then return end
    local name = E.PaletteName(E.PaletteKey())
    if result.changed == 0 then
        ns.Print(TEXT_UP_TO_DATE:format(name))
    else
        ns.Print(TEXT_APPLIED:format(name, result.changed))
    end
    if result.skipped > 0 then ns.Print(TEXT_SKIPPED:format(result.skipped)) end
end

local function Status()
    local scopes = E.ScopeChoices()
    ns.Print(TEXT_STATUS:format(E.Enabled() and TEXT_ON or TEXT_OFF, E.PaletteName(E.PaletteKey())))
    ns.Print(TEXT_SCOPE_STATUS:format(scopes[E.ScopeKey()]))
    ns.Print(TEXT_USAGE)
end

local function Lines(title, values, order, chosen)
    ns.Print(title)
    for _, key in ipairs(order) do
        print(LIST_LINE:format(key == chosen and MARK or NO_MARK, values[key], key))
    end
end

local function List()
    local values, order = E.PaletteChoices()
    Lines(TEXT_LIST, values, order, E.PaletteKey())
end

local function ListScopes()
    local values, order = E.ScopeChoices()
    Lines(TEXT_SCOPE_LIST, values, order, E.ScopeKey())
end

local function Choose(text)
    local values, order = E.PaletteChoices()
    local key = Match(text, values, order)
    if not key then return ns.Print(TEXT_NO_PALETTE:format(text)) end
    E.Report(E.Choose(key))
end

local function ChooseScope(text)
    local values, order = E.ScopeChoices()
    local key = Match(text, values, order)
    if not key then return ns.Print(TEXT_NO_SCOPE:format(text)) end
    E.Report(E.ChooseScope(key))
end

function E.Command(arg)
    arg = arg or ""
    if not E.Exists() then return ns.Print(TEXT_NO_EUI) end
    if E.Standalone() then return ns.Print(TEXT_STANDALONE) end
    if arg == "" or arg == "status" then return Status() end
    if arg == "list" then return List() end
    if arg == "on" then return E.Report(E.SetEnabled(true)) end
    if arg == "apply" then
        if not E.Enabled() then return Status() end
        return E.Report(E.ApplyNow())
    end
    if arg == "off" then
        E.SetEnabled(false)
        return ns.Print(TEXT_SWITCHED_OFF)
    end
    if arg == "restore" then return ns.Print(TEXT_RESTORED:format(E.RestoreOriginal())) end
    if arg == "scope" then return ListScopes() end
    local want = arg:match("^scope%s+(.+)$")
    if want then return ChooseScope(want) end
    local gradient = arg:match("^gradient%s+(%a+)$")
    if gradient == "on" or gradient == "off" then return E.Report(E.ChooseGradient(gradient == "on")) end
    if arg == "gradient" then return ns.Print(E.Gradient() and TEXT_GRADIENT_ON or TEXT_GRADIENT_OFF) end
    local windows = arg:match("^windows%s+(%a+)$")
    if windows == "on" or windows == "off" then return E.Report(E.ChooseRichWindows(windows == "on")) end
    if arg == "windows" then return ns.Print(E.RichWindows() and TEXT_WINDOWS_ON or TEXT_WINDOWS_OFF) end
    Choose(arg)
end
