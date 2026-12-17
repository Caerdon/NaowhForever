-- KickShare.lua: the raid leader or an assist sends their kick block to the raid, and it replaces everyone's own.
local ns = _G.NaowhForever

local CD = ns.RaidTools.Cooldowns

local Interrupts = CD.Interrupts

local PREFIX = "ProgressRT"
local PROTOCOL = "K1"
local CHUNK, MAX_PARTS = 200, 100

local TEXT_NOT_LEADER = "Only the raid leader or an assist can send the kick block."
local TEXT_NOT_RAID = "Join a raid to send the kick block."
local TEXT_EMPTY = "There is no kick block to send: paste one from intstart to intend first."
local TEXT_SENT = "Kick block sent to the raid."
local TEXT_HELD = "Kick block held: the game blocks addon messages in this fight. It goes out when the fight ends."
local TEXT_GOT = "Kick block from %s."

local pending
local partial = {}
local sendID = 0

function Interrupts.Pack(note)
    local lines = {}
    for _, names in ipairs(Interrupts.Parse(note)) do
        local label = names.label and names.label:gsub("/", "") .. ": " or ""
        lines[#lines + 1] = label .. table.concat(names, " ")
    end
    return table.concat(lines, "/")
end

function Interrupts.Unpack(packed)
    local lines = { "intstart" }
    for line in packed:gmatch("[^/]+") do lines[#lines + 1] = line end
    lines[#lines + 1] = "intend"
    return table.concat(lines, "\n")
end

local function CanSend(unit)
    return UnitIsGroupLeader(unit) or UnitIsGroupAssistant(unit)
end

local function Enabled()
    return ns.RaidTools.On() and CD.Settings().interrupt.enabled
end

local function Flush()
    if not pending or not Enabled() or not IsInRaid() or not CanSend("player") then
        pending = nil
        return
    end
    if C_ChatInfo.InChatMessagingLockdown() then return end
    local packed = pending
    pending = nil
    sendID = sendID % 99 + 1
    local total = math.max(1, math.ceil(#packed / CHUNK))
    for i = 1, total do
        local part = packed:sub((i - 1) * CHUNK + 1, i * CHUNK)
        C_ChatInfo.SendAddonMessage(PREFIX, ("%s;%d;%d;%d;%s"):format(PROTOCOL, sendID, i, total, part), "RAID")
    end
    CD.Print(TEXT_SENT)
end

function Interrupts.Send()
    if not Enabled() then return end
    if not IsInRaid() then return CD.Print(TEXT_NOT_RAID) end
    if not CanSend("player") then return CD.Print(TEXT_NOT_LEADER) end
    local packed = Interrupts.Pack(CD.Settings().interrupt.note)
    if packed == "" then return CD.Print(TEXT_EMPTY) end
    if #packed > CHUNK * MAX_PARTS then return CD.Print(ns.L("Kick block too long.")) end
    pending = packed
    if C_ChatInfo.InChatMessagingLockdown() then return CD.Print(TEXT_HELD) end
    Flush()
end

local function Receive(text, channel, sender)
    if not Enabled() or not IsInRaid() then return end
    if CD.IsSecret(text) or CD.IsSecret(channel) or CD.IsSecret(sender) or channel ~= "RAID" then return end
    local id, i, total, part = text:match("^" .. PROTOCOL .. ";(%d+);(%d+);(%d+);(.*)$")
    if not id then return end
    local name = Ambiguate(sender, "none")
    if UnitIsUnit(name, "player") or not CanSend(name) then return end
    i, total = tonumber(i), tonumber(total)
    if i < 1 or total < i or total > MAX_PARTS or #part > CHUNK then return end
    local got = partial[name]
    if not got or got.id ~= id then
        got = { id = id, total = total, parts = {} }
        partial[name] = got
    end
    if got.total ~= total then return end
    got.parts[i] = part
    for n = 1, total do
        if not got.parts[n] then return end
    end
    partial[name] = nil
    local S = CD.Settings().interrupt
    S.from, S.fromAt = name, time()
    CD.SettingsStore("interrupt").Set("note", Interrupts.Unpack(table.concat(got.parts, "", 1, total)))
    CD.Print(TEXT_GOT:format(name))
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event == "CHAT_MSG_ADDON" then
        if not CD.IsSecret(prefix) and prefix == PREFIX then Receive(text, channel, sender) end
    else
        Flush()
    end
end)

local function Apply()
    if not Enabled() then
        events:UnregisterAllEvents()
        pending = nil
        wipe(partial)
        return
    end
    events:RegisterEvent("CHAT_MSG_ADDON")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("ENCOUNTER_END")
end

CD.OnReady(function()
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    CD.SettingsStore("interrupt").OnChange(Apply)
    ns.RaidTools.Settings.OnChange(Apply)
    ns.OnApply(Apply)
    Apply()
end)
