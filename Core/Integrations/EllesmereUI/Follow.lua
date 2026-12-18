-- Follow.lua: the EllesmereUI Palette switch, and the hooks that keep the palette on after a profile change.
local ns = _G.NaowhForever
local E = ns.EUI
local F = ns.FEATURES.account

local EUI_ADDON = "EllesmereUI"
local STANDALONE_ADDON = "PaletteForEUI"
local HOOKED = { "SwitchProfile", "ApplyProfileData", "OnSpecSwitchComplete", "ImportProfile" }
local LOGIN_DELAY = 1
local REAPPLY_DELAY = 0.6
local REFRESH_GAP = 3
local COMBAT = "combat"
local TEXT_REAPPLIED = ns.L("EllesmereUI colors put back after a profile change: %d settings.")
local TEXT_LOGIN = ns.L("EllesmereUI colors put back at login: %d settings.")

local boot
local hooked = false
local queued, lastEvent, lastRefresh = false, 0, 0

function E.Exists()
    return C_AddOns.DoesAddOnExist(EUI_ADDON) == true
end

function E.Standalone()
    return C_AddOns.IsAddOnLoaded(STANDALONE_ADDON) == true
end

function E.Enabled()
    local on = ns.AccountSettings().euiPalette
    if on == nil then return F.euiPalette end
    return on == true
end

function E.Active()
    return E.Enabled() and E.Exists() and not E.Standalone()
end

function E.Refresh()
    local EUI = _G.EllesmereUI
    if type(EUI) ~= "table" or type(EUI.RefreshAllAddons) ~= "function" then return false end
    if InCombatLockdown() then
        boot:RegisterEvent("PLAYER_REGEN_ENABLED")
        return false, COMBAT
    end
    lastRefresh = GetTime()
    local ok, err = pcall(EUI.RefreshAllAddons, true)
    if not ok then
        geterrorhandler()(err)
        return false
    end
    return true
end

local function Reapply()
    if not E.Active() then return end
    local result = E.Apply(E.PROFILE)
    if not (result and result.changed > 0) then return end
    local since = GetTime() - lastRefresh
    if since > REFRESH_GAP then
        E.Refresh()
    else
        C_Timer.After(REFRESH_GAP - since, E.Refresh)
    end
    ns.Print(TEXT_REAPPLIED:format(result.changed))
end

local function OnQueued()
    local wait = lastEvent + REAPPLY_DELAY - GetTime()
    if wait > 0 then
        C_Timer.After(wait, OnQueued)
        return
    end
    queued = false
    Reapply()
end

local function OnProfileChange()
    if not E.Enabled() then return end
    lastEvent = GetTime()
    if queued then return end
    queued = true
    C_Timer.After(REAPPLY_DELAY, OnQueued)
end

local function InstallHooks()
    if hooked then return end
    local EUI = _G.EllesmereUI
    if type(EUI) ~= "table" then return end
    hooked = true
    for _, name in ipairs(HOOKED) do
        if type(EUI[name]) == "function" then hooksecurefunc(EUI, name, OnProfileChange) end
    end
end

function E.ApplyNow()
    if not E.Active() then return nil end
    local result = E.Apply(E.MANUAL)
    if result and result.changed > 0 then E.Refresh() end
    return result
end

function E.SetEnabled(on)
    ns.AccountSettings().euiPalette = on and true or nil
    if not (on and E.Active()) then return nil end
    InstallHooks()
    return E.ApplyNow()
end

function E.Choose(key)
    if not E.SetPalette(key) then return nil end
    return E.SetEnabled(true)
end

function E.ChooseScope(key)
    if not E.SetScope(key) then return nil end
    return E.SetEnabled(true)
end

function E.ChooseGradient(on)
    E.SetGradient(on)
    return E.SetEnabled(true)
end

function E.ChooseRichWindows(on)
    E.SetRichWindows(on)
    return E.SetEnabled(true)
end

function E.RestoreOriginal()
    local count = E.Restore()
    ns.AccountSettings().euiPalette = nil
    if count > 0 then E.Refresh() end
    return count
end

local function OnLogin()
    if not E.Active() then return end
    InstallHooks()
    local result = E.Apply(E.LOGIN)
    if not (result and result.changed > 0) then return end
    E.Refresh()
    ns.Print(TEXT_LOGIN:format(result.changed))
end

local function OnBootEvent(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ns.MODULE_KEY then return end
        self:UnregisterEvent("ADDON_LOADED")
        if E.Enabled() then self:RegisterEvent("PLAYER_LOGIN") end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        C_Timer.After(LOGIN_DELAY, OnLogin)
    else
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        E.Refresh()
    end
end

boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:SetScript("OnEvent", OnBootEvent)
