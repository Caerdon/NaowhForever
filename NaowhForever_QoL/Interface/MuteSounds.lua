-- MuteSounds.lua: Mute Sounds, silencing the game sounds you pick.
local ns = _G.NaowhForever

local S = ns.QoLSettings
local FILES = ns.MuteSoundFiles

local muted = {}

local function Apply()
    local on = S.Get("enabled")
    for key, files in pairs(FILES) do
        local want = on and S.Get(key) or false
        if want ~= (muted[key] or false) then
            local set = want and MuteSoundFile or UnmuteSoundFile
            for _, id in ipairs(files) do set(id) end
            muted[key] = want or nil
        end
    end
end

hooksecurefunc(S, "Set", function(key)
    if key == "enabled" or FILES[key] then Apply() end
end)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)

ns.Shared.Settings.Page("QoL/Interface", S):Card({
    id = "muteSounds", name = "Mute Sounds", order = 27,
    help = "Silences the game sounds you pick.",
    rows = {
        { key = "muteAuctionHouse", label = "Auction House Bell", toggle = true,
          help = "Silences the bell as the auction house opens and closes." },
        { key = "muteFizzle", label = "Spell Fizzle", toggle = true,
          help = "Silences the fizzle when a spell is interrupted." },
        { key = "muteMechanostrider", label = "Mechanostrider", toggle = true,
          help = "Silences the mechanostrider's clanking and whirring." },
        { key = "muteGhostWolf", label = "Ghost Wolf", toggle = true,
          help = "Silences the howl as you shift into Ghost Wolf and the howls while you stand in it." },
        { key = "muteChicken", label = "Chicken Emote", toggle = true,
          help = "Silences every race's /chicken voice line." },
    },
})
