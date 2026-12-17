-- Pending.lua: the spells an import could not place yet, put into their saved slots as they are learned (ns.ActionBars.Pending).
local ns = _G.NaowhForever

local A = ns.ActionBars
local S = A.Settings
local Capture = A.Capture
local Import = A.Import

local TEXT_PLACED = ns.L("%s is on your bars where %s keeps it.")

local events = CreateFrame("Frame")

local function Store()
    local store = A.Account("barSetPending")
    return store, ns.CharKey(store)
end

local function Save(pending)
    local store, key = Store()
    store[key] = pending
end

local function Pending()
    local store, key = Store()
    local pending = store[key]
    if pending and pending.class == A.Class() then return pending end
end

local function ActivePending()
    if not S.Get("enabled") then return end
    local pending = Pending()
    if pending and (pending.always or S.Get("fillLater")) then return pending end
end

local function Watch()
    if ActivePending() then
        events:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
        return
    end
    events:UnregisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
    events:UnregisterEvent("SPELLS_CHANGED")
    if not A.autoWaiting then events:UnregisterEvent("PLAYER_REGEN_ENABLED") end
end

local function Remember(key, result, always)
    local pending
    if (always or S.Get("fillLater")) and #result.later > 0 then
        pending = { class = A.Class(), set = key, slots = {}, always = always or nil }
        for _, later in ipairs(result.later) do pending.slots[later.slot] = later.entry end
    end
    Save(pending)
    Watch()
    return pending
end

local function ClearCopies(set, skip, pending, spell)
    for _, slot in ipairs(Capture.Slots()) do
        if slot ~= spell.slot and not set.slots[slot] and not skip[slot] and not pending.slots[slot] then
            local kind, id = GetActionInfo(slot)
            if kind == "spell" and id == spell.id then
                PickupAction(slot)
                ClearCursor()
            end
        end
    end
end

local function PlaceLearned(pending)
    local ranks, placed = Import.HighestRanks(), {}
    for slot, entry in pairs(pending.slots) do
        if GetActionInfo(slot) then
            pending.slots[slot] = nil
        elseif Import.PickUp(entry, ranks) then
            PlaceAction(slot)
            pending.slots[slot] = nil
            local _, id = GetActionInfo(slot)
            placed[#placed + 1] = { slot = slot, id = id, name = Import.Describe(entry) }
        end
        ClearCursor()
    end
    return placed
end

local function FillPending()
    local pending = ActivePending()
    if not pending then return Watch() end
    local set = A.Sets()[pending.set]
    local skip = set and set.choices and set.choices.skip or {}
    for _, spell in ipairs(PlaceLearned(pending)) do
        if set then ClearCopies(set, skip, pending, spell) end
        ns.Print(TEXT_PLACED:format(spell.name, pending.set))
    end
    if next(pending.slots) == nil then Save(nil) end
    Watch()
end

local function SpellsReady(event)
    events:UnregisterEvent(event)
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        FillPending()
    end
end

local function Forget()
    Save(nil)
    Watch()
end

A.Pending = { events = events, Watch = Watch, Remember = Remember, Forget = Forget, SpellsReady = SpellsReady }
