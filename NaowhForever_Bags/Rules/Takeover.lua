-- Takeover.lua: the game's bag keys open the Bags window, and the game's own bag and bank frames are faded and let clicks through.
local ns = _G.NaowhForever

local B = ns.Bags
local S = B.Settings
local Window = B.Window

local OPEN, CLOSE, TOGGLE = 1, 2, 3
local FADED, SHOWN = 0, 1
local PRESSES = { ToggleAllBags = TOGGLE, ToggleBackpack = TOGGLE, ToggleBag = TOGGLE, OpenBackpack = OPEN,
    OpenBag = OPEN }

local faded, muted, walked = {}, {}, {}
local blizzard = {}
local hooked, active, bankOn, guildOn, queued, wanted, wantedFrom, opener

local Takeover = {}
B.Takeover = Takeover

function Takeover.GameOpen()
    for _, frame in ipairs(blizzard) do
        if frame:IsShown() then return true end
    end
    return false
end

local function Resolve()
    queued = false
    local action, from = wanted, wantedFrom
    wanted, wantedFrom = nil, nil
    if not active then return end
    local shown = Window.IsShown()
    if action == TOGGLE then action = shown and CLOSE or OPEN end
    if action == OPEN then
        if shown or not ContainerFrame_AllowedToOpenBags() then return end
        opener = from
        Window.Open()
    elseif action == CLOSE and shown then
        if from and from ~= opener then return end
        opener = nil
        Window.Close()
    end
end

local function Ask(action, from)
    if not active then return end
    wanted, wantedFrom = action, from
    if queued then return end
    queued = true
    C_Timer.After(0, Resolve)
end

local Mute

local function MuteAll(...)
    for i = 1, select("#", ...) do Mute((select(i, ...))) end
end

function Mute(frame)
    if walked[frame] then return end
    walked[frame] = true
    if frame:IsMouseEnabled() and not frame:IsProtected() then
        frame:EnableMouse(false)
        muted[frame] = true
    end
    MuteAll(frame:GetChildren())
end

function Takeover.Fade(frame)
    if not active then return end
    frame:SetAlpha(FADED)
    faded[frame] = true
    walked[frame] = nil
    Mute(frame)
end

local function FadeBank(frame)
    if bankOn then Takeover.Fade(frame) end
end

local function OnBlizzardUpdate(frame)
    if active and frame:IsShown() then MuteAll(frame:GetChildren()) end
end

local function Restore()
    for frame in pairs(faded) do frame:SetAlpha(SHOWN) end
    for frame in pairs(muted) do frame:EnableMouse(true) end
    wipe(faded)
    wipe(muted)
    wipe(walked)
end

local function Blizzard()
    local list = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    for i = 1, list and #list or 0 do blizzard[#blizzard + 1] = list[i] end
    if ContainerFrameCombinedBags then blizzard[#blizzard + 1] = ContainerFrameCombinedBags end
end

local function Hook()
    hooked = true
    for name, action in pairs(PRESSES) do
        hooksecurefunc(name, function() Ask(action) end)
    end
    hooksecurefunc("OpenAllBags", function(frame) Ask(OPEN, frame) end)
    hooksecurefunc("CloseAllBags", function(frame) Ask(CLOSE, frame) end)
    Blizzard()
    for _, frame in ipairs(blizzard) do
        frame:HookScript("OnShow", Takeover.Fade)
        if frame.UpdateItems then hooksecurefunc(frame, "UpdateItems", OnBlizzardUpdate) end
    end
    if BankFrame then BankFrame:HookScript("OnShow", FadeBank) end
end

local function Apply()
    local on = B.On()
    local bank = on and S.Get("bank") == true
    local guild = on and S.Get("guildBank") == true
    if on == active and bank == bankOn and guild == guildOn then return end
    active, bankOn, guildOn = on, bank, guild
    Restore()
    B.BankWindow.Apply(bank)
    B.Saved.Apply(on)
    B.GuildBank.Apply(guild)
    if not on then
        Window.Close()
        return
    end
    if not hooked then Hook() end
    for _, frame in ipairs(blizzard) do
        if frame:IsShown() then Takeover.Fade(frame) end
    end
    if BankFrame and BankFrame:IsShown() then FadeBank(BankFrame) end
end

function Takeover.Active()
    return active == true
end

S.OnChange(function(key)
    if key == "enabled" or key == "bank" or key == "guildBank" then Apply() end
end)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if ns.ScrapMarker then ns.ScrapMarker.OnChange(Window.Refresh) end
    Apply()
end)
