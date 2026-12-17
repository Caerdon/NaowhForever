-- Loads Characters.lua against a stubbed client and checks what it keeps of the character you
-- play (level, rested, gold, gear, professions, cooldowns, chosen reputations, bags and bank),
-- that nothing is listened to while it is off, the rested estimate, the list order and forgetting.
-- Run from the repo root: lua Tools/regression/test-characters.lua
local f = assert(io.open("NaowhForever_QoL/Loot/Characters.lua", "rb"))
local source = f:read("*a"); f:close()

local checks = 0
local function check(label, ok) assert(ok, label); checks = checks + 1 end

local frames, timers = {}, {}
local function Frame()
    local w = { scripts = {}, events = {} }
    function w:SetScript(k, fn) self.scripts[k] = fn end
    function w:RegisterEvent(e) self.events[e] = true end
    function w:UnregisterAllEvents() for k in pairs(self.events) do self.events[k] = nil end end
    frames[#frames + 1] = w
    return w
end

local values = { enabled = true, characters = false, watchListItems = { "f:576", "c:1", "i:2" } }
local listeners = {}
local S = { Get = function(k) return values[k] end,
    Set = function(k, v) values[k] = v; for _, fn in ipairs(listeners) do fn(k, v) end end,
    OnChange = function(fn) listeners[#listeners + 1] = fn end }

local account = {}
local applies = {}
local ns = { L = function(text) return text end, QoLSettings = S, AccountSettings = function() return account end,
    RealmName = function() return "Realm" end, OnApply = function(fn) applies[#applies + 1] = fn end,
    Shared = {} }
function ns.Shared.CharacterData(key, create)
    account[key] = account[key] or (create and {} or nil)
    local all = account[key]
    if not all then return end
    all["Player-1"] = all["Player-1"] or (create and {} or nil)
    return all["Player-1"]
end
ns.Professions = { CooldownRecipes = { [11479] = true, [17187] = true } }

local clock = 1000000
local bankSlots = { [6] = { 28, 8 } }
local tradeSkillOpen = true
local env = setmetatable({
    _G = { NaowhForever = ns },
    CreateFrame = Frame,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    time = function() return clock end,
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end },
    IsLoggedIn = function() return true end,
    UnitGUID = function() return "Player-1" end,
    GetUnitName = function() return "You Surname" end,
    UnitFactionGroup = function() return "Alliance" end,
    UnitClass = function() return "Mage", "MAGE" end,
    UnitRace = function() return "Gnome", "Gnome" end,
    UnitLevel = function() return 30 end,
    UnitXP = function() return 5000 end,
    UnitXPMax = function() return 20000 end,
    GetXPExhaustion = function() return 4000 end,
    IsResting = function() return true end,
    GetMaxPlayerLevel = function() return 60 end,
    GetMoney = function() return 123456 end,
    GetInventoryItemLink = function(_, slot) return slot == 1 and "item:100" or nil end,
    GetAverageItemLevel = function() return 31, 28.6 end,
    GetProfessions = function() return 1, nil, nil, 4 end,
    GetProfessionInfo = function(i)
        if i == 1 then return "Alchemy", 1, 210, 225 end
        return "Fishing", 2, 75, 150
    end,
    C_TradeSkillUI = {
        IsTradeSkillReady = function() return tradeSkillOpen end,
        IsTradeSkillLinked = function() return false end, IsTradeSkillGuild = function() return false end,
        IsNPCCrafting = function() return false end,
        GetRecipeInfo = function(id) return id == 11479 and { name = "Transmute: Iron to Gold", learned = true } or nil end,
        GetRecipeCooldown = function() return 3600 end,
    },
    C_Reputation = {
        GetWatchedFactionData = function() return { factionID = 72 } end,
        GetFactionDataByID = function(id)
            if id == 72 then return { name = "Stormwind", reaction = 6, currentReactionThreshold = 9000,
                nextReactionThreshold = 21000, currentStanding = 12000 } end
            if id == 576 then return { name = "Timbermaw Hold", reaction = 4, currentReactionThreshold = 0,
                nextReactionThreshold = 3000, currentStanding = 100 } end
        end,
    },
    BACKPACK_CONTAINER = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 1,
    Enum = { BagIndex = { CharacterBankTab_1 = 6, CharacterBankTab_9 = 6 } },
    C_Container = {
        GetContainerNumSlots = function(bag) return bankSlots[bag] and bankSlots[bag][1] or 16 end,
        GetContainerNumFreeSlots = function(bag) return bankSlots[bag] and bankSlots[bag][2] or 4 end,
    },
}, { __index = _G })
local chunk = assert(loadstring(source, "Characters"))
setfenv(chunk, env)
chunk()
local C = ns.Characters
local updates = 0
C.homeChanged = function() updates = updates + 1 end

for _, fn in ipairs(applies) do fn() end
check("nothing is made or listened to while off", #frames == 0)

S.Set("characters", true)
local events = frames[1]
check("on: it listens", events and events.events.PLAYER_MONEY and events.events.UPDATE_FACTION)
check("a reading waits for the burst to settle", #timers == 1)
timers[1]()

local me = account.characters["Player-1"]
check("you are kept by your GUID with your first name", me.guid == "Player-1" and me.name == "You Surname")
check("realm, faction, class", me.realm == "Realm" and me.faction == "Alliance" and me.class == "MAGE")
check("level, experience and rested", me.level == 30 and me.xp == 5000 and me.rested == 4000 and me.resting)
check("gold", me.money == 123456)
check("gear and its equipped item level", me.gear[1] == "item:100" and me.ilvl == 29)
check("professions, nil gaps skipped", #me.profs == 2 and me.profs[1].name == "Alchemy" and me.profs[2].rank == 75)
check("a learned cooldown, as when it is ready and when it was read", me.cooldowns[11479].ready == clock + 3600
    and me.cooldowns[11479].read == clock and me.cooldowns[17187] == nil)
check("the watched reputation and the Watch List's", me.reps[72].value == 3000 and me.reps[72].span == 12000
    and me.reps[576].name == "Timbermaw Hold")
check("bags, and no bank until it opens", me.bagsFree == 8 and me.bagsTotal == 32 and me.bankTotal == nil)

events.scripts.OnEvent(events, "BANKFRAME_OPENED")
timers[2]()
check("the bank once it opens", me.bankFree == 8 and me.bankTotal == 28)

clock = clock + 100
env.GetMoney = function() return 5 end
events.scripts.OnEvent(events, "PLAYER_MONEY")
events.scripts.OnEvent(events, "PLAYER_MONEY")
check("a burst of events is one reading", #timers == 3)
timers[3]()
check("money and bag changes do not trigger extra Home scans", updates == 1)
check("only what changed is read", me.money == 5 and me.seen == clock - 100)

clock = clock + 50
events.scripts.OnEvent(events, "PLAYER_LOGOUT")
check("logging out notes when you left, at once", me.seen == clock and #timers == 3)
tradeSkillOpen = false
events.scripts.OnEvent(events, "PLAYER_ENTERING_WORLD")
timers[#timers]()
check("cooldowns are left alone while no profession window is open", me.cooldowns[11479].ready == 1000000 + 3600)

check("rested now is what was left", math.abs(C.Rested(me, clock) - 0.2) < 1e-9)
check("8 hours in an inn adds 5% of a level", math.abs(C.Rested(me, clock + 28800) - 0.25) < 1e-9)
me.resting = false
check("out of an inn a quarter of that", math.abs(C.Rested(me, clock + 28800) - 0.2125) < 1e-9)
check("rested stops at a level and a half", C.Rested(me, clock + 1e9) == 1.5)
me.maxed = true
check("no rested at the top level", C.Rested(me, clock) == nil)

account.characters["Alt-2"] = { name = "Alt", realm = "Realm", faction = "Alliance", level = 40 }
account.characters["Far-3"] = { name = "Far", realm = "Other", faction = "Horde", level = 60 }
account.characters["Old-4"] = { realm = "Realm" }
env.GetNumSavedInstances = function() return 2 end
env.GetSavedInstanceInfo = function(i) return "Test", 123, 1800, 1, i == 1, false, nil, nil, nil, nil, 6, 2 end
events.scripts.OnEvent(events, "UPDATE_INSTANCE_INFO")
check("only active lockouts are saved", #me.locks == 1 and me.locks[1].expires == clock + 1800)
check("equipped high water mark", me.bestEquipped == 29)
local function noop() end
local notes, requested, hidden = {}, false, false
env.RequestRaidInfo = function() requested = true end
ns.Shared.Parts = { Coins = tostring }
ns.Shared.View = { Report = function(_, _, _, _, draw)
    local view = { Clear = noop, Section = noop, Space = noop, Fit = noop,
        Add = function(_, kind, label, amount) assert(kind == "metrics" and label == "Recorded wealth" and amount == "5") end,
        Note = function(_, text) notes[#notes + 1] = text end }
    return { Present = function() draw(view) end, Hide = function() hidden = true end, Update = noop }
end }
setfenv(assert(loadfile("NaowhForever_QoL/Loot/AltDashboard.lua")), env)()
ns.OpenAltDashboard()
check("opening requests lockouts and shows saved progress", requested and table.concat(notes):find("Test 2/6", 1, true))
local data = C.Dashboard(C.List(), clock, "Realm", 5)
check("realm gold and lockouts", data.gold == 5 and data.locks == 1 and #data.rows == 2 and data.unknown == 1)
check("next reset and profession timers", data.rows[1].char == me and data.ready == 0)
data = C.Dashboard(C.List(), clock + 4000, nil, 6)
check("expired lockouts and ready cooldowns", data.locks == 0 and data.ready == 1 and data.rows[1].char == me)
local list = C.List()
check("by realm, then level", #list == 3 and list[1].name == "Far" and list[2].name == "Alt"
    and list[3].name == "You Surname")

local previous = updates
C.Forget("Realm-Alliance", "Alt")
check("forgotten from the Mail & Alts list by realm and faction", account.characters["Alt-2"] == nil
    and account.characters["Far-3"] ~= nil)
C.ForgetGUID("Far-3")
check("both ways to forget a character refresh Home", updates == previous + 2)
check("forgotten from its own window", account.characters["Far-3"] == nil)

S.Set("characters", false)
check("off: it stops listening and closes the dashboard", next(events.events) == nil and hidden)

print("PASS characters: " .. checks .. " checks")
