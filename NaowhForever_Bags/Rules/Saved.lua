-- Saved.lua: each character's bags, bank, keyring, mail, worn gear and gold, slot by slot as last seen, and each guild's bank, kept in the shared inventory store while Bags is on (Bags.Saved).
local ns = _G.NaowhForever

local GetContainerNumSlots = C_Container.GetContainerNumSlots
local GetContainerItemInfo = C_Container.GetContainerItemInfo

local B = ns.Bags
local C = B.C

local SAVE_DELAY = 0.5
local MAIL_ATTACHMENTS = ATTACHMENTS_MAX_RECEIVE or 16
local FIRST_WORN, LAST_WORN = INVSLOT_FIRST_EQUIPPED or 1, INVSLOT_LAST_EQUIPPED or 19
local ITEM_STRING = "|H(item:[^|]+)|h"
local ENTRY = "%s;%d"
local ENTRY_SPLIT = "^(.*);(%d+)$"
local EVENTS = { "BAG_UPDATE_DELAYED", "PLAYER_MONEY", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED",
    "BANKFRAME_CLOSED", "MAIL_INBOX_UPDATE", "PLAYER_GUILD_UPDATE" }
local BAG_LIST = { C.REAGENT_BAG }
for i = #C.BAGS, 1, -1 do table.insert(BAG_LIST, 1, C.BAGS[i]) end

local events, pending, bankOpen = nil, false, false
local listeners = {}

local Saved = {}
B.Saved = Saved

local function Short(link)
    return link and link:match(ITEM_STRING) or link
end

function Saved.Entry(link, count)
    return ENTRY:format(Short(link), count or 1)
end

function Saved.Split(entry)
    if type(entry) ~= "string" then return nil end
    local link, count = entry:match(ENTRY_SPLIT)
    return link, tonumber(count)
end

local function Slots(rec)
    rec.slots = type(rec.slots) == "table" and rec.slots or {}
    return rec.slots
end

local function ReadBags(list)
    local out = {}
    for _, bag in ipairs(list) do
        local size = GetContainerNumSlots(bag)
        if size > 0 then
            local items = { size = size }
            for slot = 1, size do
                local info = GetContainerItemInfo(bag, slot)
                if info then items[slot] = Saved.Entry(info.hyperlink, info.stackCount) end
            end
            out[bag] = items
        end
    end
    return out
end

local function Changed(place)
    for i = 1, #listeners do listeners[i](place) end
end

local function Put(place, value)
    local rec = ns.Shared.Inventory.Mine()
    if not rec then return end
    Slots(rec)[place] = value
    rec.at = rec.at or {}
    rec.at["slots." .. place] = time()
    Changed(place)
end

local function SaveBags()
    Put("bags", ReadBags(BAG_LIST))
    Put("keyring", ReadBags({ C.KEYRING }))
end

local function SaveBank()
    if bankOpen then Put("bank", ReadBags(C.BANK_BAGS)) end
end

local function SaveWorn()
    local worn = {}
    for inv = FIRST_WORN, LAST_WORN do
        local link = GetInventoryItemLink("player", inv)
        if link then worn[inv] = Saved.Entry(link, 1) end
    end
    Put("worn", worn)
end

local function SaveMoney()
    local rec = ns.Shared.Inventory.Mine()
    if not rec then return end
    rec.money = GetMoney()
    Changed("money")
end

local function SaveMail()
    local mail = {}
    for letter = 1, (GetInboxNumItems()) do
        for a = 1, MAIL_ATTACHMENTS do
            local link = GetInboxItemLink(letter, a)
            if link then
                local _, _, _, count = GetInboxItem(letter, a)
                mail[#mail + 1] = Saved.Entry(link, count)
            end
        end
    end
    Put("mail", mail)
end

local function Later()
    if not pending then return end
    pending = false
    SaveBags()
end

local function Soon()
    if pending then return end
    pending = true
    C_Timer.After(SAVE_DELAY, Later)
end

local function OnEvent(_, event)
    if event == "BAG_UPDATE_DELAYED" then
        SaveBank()
        Soon()
    elseif event == "PLAYER_MONEY" then
        SaveMoney()
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        SaveWorn()
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
        SaveBank()
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = false
    elseif event == "MAIL_INBOX_UPDATE" then
        SaveMail()
    elseif event == "PLAYER_GUILD_UPDATE" then
        local rec = ns.Shared.Inventory.Mine()
        if rec then rec.guild = Saved.GuildKey() end
    end
end

function Saved.GuildKey()
    local name = IsInGuild() and GetGuildInfo("player")
    if not name then return nil end
    return name .. "-" .. ns.RealmName()
end

function Saved.Guild(key, create)
    local guilds = ns.Shared.Inventory.Root().guilds
    if create and type(guilds[key]) ~= "table" then guilds[key] = { tabs = {} } end
    return guilds[key]
end

function Saved.PutGuildTab(key, tab, data)
    local guild = Saved.Guild(key, true)
    guild.tabs[tab] = data
    guild.at = time()
    Changed("guild")
end

function Saved.OnChange(fn)
    listeners[#listeners + 1] = fn
end

function Saved.Apply(on)
    if not on then
        pending, bankOpen = false, false
        if events then events:UnregisterAllEvents() end
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    for _, name in ipairs(EVENTS) do events:RegisterEvent(name) end
    local rec = ns.Shared.Inventory.Mine()
    if rec then rec.guild = Saved.GuildKey() end
    SaveBags()
    SaveWorn()
    SaveMoney()
end
