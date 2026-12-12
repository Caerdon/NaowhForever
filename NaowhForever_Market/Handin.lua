-- Handin.lua: accepting a Craftsman's Writ when you open it, and handing writs and sealed crates in when you talk to who takes them (Market.Handin).
local ns = _G.NaowhForever

local Market = ns.Market
local S = Market.Settings

local EVENTS = { "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "GOSSIP_SHOW", "QUEST_GREETING" }
local QUEST_ID_INFO = 5
-- You're Hired! (Alliance, Horde) counts the stocked crates delivered while it is in the log, so the camp's offer
-- of it is taken before any crate goes in: handed in first, they would not count toward its 3,000 reputation.
local COUNTS_CRATES = { [100360] = true, [100361] = true }
local QUEST_LOG_MAX = 20

local events = CreateFrame("Frame")
local quests

local Handin = {}
Market.Handin = Handin

function Handin.On()
    return Market.Orders.On() and S.Get("ordersHandIn") == true
end

local function Ours(quest)
    if not quests then
        quests = {}
        for _, q in pairs(Market.WRIT_QUEST) do quests[q] = true end
        for _, q in pairs(Market.CRATE_QUEST) do quests[q] = true end
        for q in pairs(COUNTS_CRATES) do quests[q] = true end
    end
    return quest and quests[quest]
end

-- With the log full it can't be taken: offering it again would stop every crate going in, so they go in without it.
local function LogFull()
    local max = C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept() or QUEST_LOG_MAX
    local _, inLog = C_QuestLog.GetNumQuestLogEntries()
    return (inLog or 0) >= max
end

local function TakesFirst(quest)
    return COUNTS_CRATES[quest] and not LogFull()
end

local function OnGossip()
    for _, quest in ipairs(C_GossipInfo.GetAvailableQuests()) do
        if TakesFirst(quest.questID) then return C_GossipInfo.SelectAvailableQuest(quest.questID) end
    end
    for _, quest in ipairs(C_GossipInfo.GetActiveQuests()) do
        if quest.isComplete and Ours(quest.questID) then return C_GossipInfo.SelectActiveQuest(quest.questID) end
    end
    for _, quest in ipairs(C_GossipInfo.GetAvailableQuests()) do
        if Ours(quest.questID) then return C_GossipInfo.SelectAvailableQuest(quest.questID) end
    end
end

local function OnGreeting()
    for i = 1, GetNumAvailableQuests() do
        if TakesFirst(select(QUEST_ID_INFO, GetAvailableQuestInfo(i))) then return SelectAvailableQuest(i) end
    end
    for i = 1, GetNumActiveQuests() do
        local _, isComplete = GetActiveTitle(i)
        if isComplete and Ours(GetActiveQuestID(i)) then return SelectActiveQuest(i) end
    end
    for i = 1, GetNumAvailableQuests() do
        if Ours(select(QUEST_ID_INFO, GetAvailableQuestInfo(i))) then return SelectAvailableQuest(i) end
    end
end

events:SetScript("OnEvent", function(_, event)
    if event == "GOSSIP_SHOW" then return OnGossip() end
    if event == "QUEST_GREETING" then return OnGreeting() end
    if not Ours(GetQuestID()) then return end
    if event == "QUEST_DETAIL" then
        if QuestGetAutoAccept() then CloseQuest() else AcceptQuest() end
    elseif event == "QUEST_PROGRESS" then
        if IsQuestCompletable() then CompleteQuest() end
    else
        local choices = GetNumQuestChoices()
        if choices <= 1 then GetQuestReward(choices) end
    end
end)

local function Apply()
    events:UnregisterAllEvents()
    if not Handin.On() then return end
    for _, event in ipairs(EVENTS) do events:RegisterEvent(event) end
end

Market.Settings.OnChange(function(key)
    if key == "enabled" or key == "cratesWrits" or key == "ordersHandIn" then Apply() end
end)
ns.OnApply(Apply)
