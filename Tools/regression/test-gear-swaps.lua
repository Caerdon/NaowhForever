-- Offline checks for the Gear & Trinkets rules (NaowhForever_Combat/GearSets/GearSets.lua): which set the
-- automatic swaps want, what goes back afterwards, and what waits for combat or a cast to end.
-- Run from the repo root: lua Tools/regression/test-gear-swaps.lua

local checks = 0
local function check(label, ok) assert(ok, label); checks = checks + 1 end

local SETS = { Mount = 1, Drink = 2, Bear = 3, Dungeon = 4, Town = 5, Raid = 6, Main = 7 }
local BEAR_FORM = 5487

local function Fixture()
    local g = {
        combat = false, secret = false, mounted = false, resting = false, drinking = false, dead = false,
        feign = false, instance = "none", form = 0, worn = {}, bags = {}, equipped = nil, used = {}, equips = {},
        takenOff = {}, printed = {}, account = {}, timers = {}, asked = 0, now = 0, ids = {},
        bank = {}, bankOpen = false, used_bank = {}, helm = nil, cloak = nil,
        settings = { gearLooks = {}, gearSets = true, gearMounted = "", gearResting = "", gearDrinking = "", gearDungeon = "",
            gearRaid = "", gearBattleground = "", gearWorld = "", gearForms = {}, gearCombatWeapons = false, gearClickOff = false },
        setItems = {}, lost = {},
    }
    local S = { Get = function(k) return g.settings[k] end, Set = function(k, v) g.settings[k] = v end }
    local ns = {
        QoLSettings = S, L = function(s) return s end,
        Print = function(s) g.printed[#g.printed + 1] = s end,
        AccountSettings = function() return g.account end,
        CharKey = function() return "Me-Realm" end,
        IsDrinking = function() return g.drinking end,
        Shared = { Items = { IsTwoHand = function(link) return link == "two-hander" end } },
    }
    local env = setmetatable({
        _G = { NaowhForever = ns },
        BACKPACK_CONTAINER = 0, NUM_BAG_SLOTS = 1,
        C_AddOns = { DoesAddOnExist = function() return false end, GetAddOnEnableState = function() return 0 end },
        C_Secrets = { ShouldAurasBeSecret = function() return g.secret end },
        C_EquipmentSet = {
            GetEquipmentSetIDs = function()
                local ids = {}
                for _, id in pairs(SETS) do ids[#ids + 1] = id end
                return ids
            end,
            GetEquipmentSetInfo = function(id)
                for name, setID in pairs(SETS) do
                    if setID == id then return name, 0, id, g.equipped == id, 1, 1, 0, 0 end
                end
            end,
            GetEquipmentSetID = function(name) return SETS[name] end,
            UseEquipmentSet = function(id)
                assert(not g.combat, "a set equipped in combat")
                g.asked = g.asked + 1
                if g.refuse then return end
                g.used[#g.used + 1] = id
                g.equipped = id
                local ignored = g.env.C_EquipmentSet.GetIgnoredSlots(id)
                for slot, item in pairs(g.setItems[id] or {}) do
                    if item > 0 and not g.lost[item] and not ignored[slot] then
                        if g.worn[slot] and g.worn[slot] ~= item then g.bags[g.worn[slot]] = true end
                        g.worn[slot], g.bags[item] = item, nil
                    end
                end
            end,
            GetItemIDs = function(id)
                for _, setID in pairs(SETS) do
                    if setID == id then return g.setItems[id] or {} end
                end
            end,
            GetIgnoredSlots = function() return {} end,
        },
        Enum = { BagIndex = { CharacterBankTab_1 = 6, CharacterBankTab_9 = 6 }, BankType = { Character = 0 } },
        C_Bank = { CanUseBank = function() return g.bankOpen end },
        ShowHelm = function(v) g.helm = v end,
        ShowCloak = function(v) g.cloak = v end,
        CopyTable = function(t)
            local function Copy(v)
                if type(v) ~= "table" then return v end
                local out = {}
                for k, inner in pairs(v) do out[k] = Copy(inner) end
                return out
            end
            return Copy(t)
        end,
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
        C_Container = {
            GetContainerNumSlots = function() return #g.bank end,
            GetContainerItemID = function(_, slot) return g.bank[slot] end,
            UseContainerItem = function(_, slot)
                assert(not g.combat and g.bankOpen, "a bank item moved away from the bank")
                g.used_bank[#g.used_bank + 1] = slot
            end,
            GetContainerNumFreeSlots = function(bag) return bag == 0 and 1 or 0, 0 end,
            ContainerIDToInventoryID = function(bag) return bag + 30 end,
        },
        C_Item = {
            GetItemInfo = function(id) return g.names and g.names[id] end,
            GetItemCount = function(item) return g.bags[item] and 1 or 0 end,
            GetItemInfoInstant = function(item) return g.ids[item] or item end,
            EquipItemByName = function(item, slot)
                assert(not g.combat or slot >= 16, "armor equipped in combat")
                if g.refuse then return end
                g.equips[#g.equips + 1] = { item, slot }
                g.worn[slot] = item
            end,
        },
        C_Timer = { NewTimer = function(_, fn)
            local timer = { fn = fn, Cancel = function(self) self.fn = nil end }
            g.timers[#g.timers + 1] = timer
            return timer
        end },
        InCombatLockdown = function() return g.combat end,
        UnitAffectingCombat = function() return g.combat or g.fighting end,
        UnitCastingInfo = function() if g.casting then return "Hearthstone" end end,
        UnitChannelInfo = function() if g.channel then return "Fishing" end end,
        GetCursorInfo = function() if g.cursor then return "item" end end,
        GetTime = function() return g.now end,
        UnitIsDeadOrGhost = function() return g.dead end,
        UnitIsFeignDeath = function() return g.feign end,
        UnitOnTaxi = function() return g.taxi end,
        IsMounted = function() return g.mounted end,
        IsResting = function() return g.resting end,
        IsInInstance = function() return g.instance ~= "none", g.instance end,
        GetShapeshiftForm = function() return g.form end,
        GetShapeshiftFormInfo = function(i) if i == 1 then return 0, g.form == 1, true, BEAR_FORM end end,
        GetInventoryItemLink = function(_, slot) return g.worn[slot] end,
        GetInventoryItemID = function(_, slot) return g.ids[g.worn[slot]] or g.worn[slot] end,
        PickupInventoryItem = function(slot) g.takenOff[#g.takenOff + 1] = slot; g.worn[slot] = nil end,
        PutItemInBackpack = function() end,
        PutItemInBag = function() end,
    }, { __index = _G })
    local chunk = assert(loadfile("NaowhForever_Combat/GearSets/GearSets.lua"))
    setfenv(chunk, env)
    chunk()
    g.G = ns.GearSets
    g.ns = ns
    g.env = env
    return g
end

local function Saved(g) return g.account.gearReturn and g.account.gearReturn["Me-Realm"] end

local function RunTimers(g, seconds)
    for _ = 1, seconds or 1 do
        g.now = g.now + 1
        local timers = g.timers
        g.timers = {}
        for _, timer in ipairs(timers) do
            if timer.fn then timer.fn() end
        end
    end
end

do
    local g = Fixture()
    g.settings.gearMounted, g.settings.gearResting = "Mount", "Town"
    g.equipped = SETS.Main
    g.resting = true
    g.G.AutoSwap()
    check("resting puts the town set on", g.equipped == SETS.Town and Saved(g) == SETS.Main)
    g.mounted = true
    g.G.AutoSwap()
    check("mounted beats resting, and the set to go back to stays", g.equipped == SETS.Mount and Saved(g) == SETS.Main)
    g.mounted, g.resting = false, false
    g.G.AutoSwap()
    check("leaving both puts the first set back", g.equipped == SETS.Main and Saved(g) == SETS.Main)
    RunTimers(g)
    check("and it is forgotten once it is seen on", Saved(g) == nil)
    g.mounted, g.taxi = true, true
    g.G.AutoSwap()
    check("a flight path is not riding", g.equipped == SETS.Main)
end

do
    local g = Fixture()
    g.settings.gearMounted, g.settings.gearResting, g.settings.gearWorld = "Mount", "Town", "Main"
    g.equipped = SETS.Raid
    g.G.AutoSwap()
    check("the open world set goes on outside an instance, with nothing kept to go back to",
        g.equipped == SETS.Main and Saved(g) == nil)
    g.mounted = true
    g.G.AutoSwap()
    check("mounted beats the open world, and goes back to it", g.equipped == SETS.Mount and Saved(g) == SETS.Main)
    g.mounted = false
    g.G.AutoSwap()
    check("dismounting goes to the open world set", g.equipped == SETS.Main)
    g.resting = true
    g.G.AutoSwap()
    check("resting beats the open world", g.equipped == SETS.Town)
    g.resting = false
    g.G.AutoSwap()
    g.mounted = true
    g.G.AutoSwap()
    g.combat, g.mounted = true, false
    g.G.AutoSwap()
    check("dismounted into a fight, the mount set stays on", g.equipped == SETS.Mount)
    g.combat = false
    g.G.AutoSwap()
    g.G.EquipPending()
    check("and the open world set goes on when it ends", g.equipped == SETS.Main)
    g.instance = "party"
    g.G.AutoSwap()
    RunTimers(g)
    check("a dungeon without its own set keeps the open world set on", g.equipped == SETS.Main)
    g.instance, g.mounted = "none", false
    g.G.AutoSwap()
    g.mounted = true
    g.G.AutoSwap()
    g.instance, g.mounted = "party", false
    g.G.AutoSwap()
    RunTimers(g)
    check("riding into a dungeon puts the open world set back, not older gear", g.equipped == SETS.Main)
end

do
    local g = Fixture()
    g.settings.gearDrinking, g.settings.gearDungeon = "Drink", "Dungeon"
    g.instance = "party"
    g.G.AutoSwap()
    check("a dungeon puts its set on", g.equipped == SETS.Dungeon)
    g.drinking = true
    g.G.AutoSwap()
    check("drinking beats the dungeon set", g.equipped == SETS.Drink)
    g.drinking = false
    g.G.AutoSwap()
    check("standing up goes back to the dungeon set", g.equipped == SETS.Dungeon)
    g.instance = "raid"
    g.G.AutoSwap()
    RunTimers(g, 10)
    check("a raid with no set of its own takes the dungeon set off", Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearDrinking = "Drink"
    g.drinking, g.secret = true, true
    g.G.AutoSwap()
    check("auras are not read while they are secret", g.equipped == nil)
    g.secret = false
    g.G.AutoSwap()
    check("and are once they are readable", g.equipped == SETS.Drink)
    g.secret, g.drinking = true, false
    g.G.AutoSwap()
    check("the last readable answer holds while they are secret", g.equipped == SETS.Drink)
end

do
    local g = Fixture()
    g.settings.gearForms = { [BEAR_FORM] = "Bear" }
    g.settings.gearRaid = "Raid"
    g.instance = "raid"
    g.G.AutoSwap()
    check("caster form in a raid wears the raid set", g.equipped == SETS.Raid)
    g.form = 1
    g.G.AutoSwap()
    check("bear form wears the bear set", g.equipped == SETS.Bear)
    check("the form's spell ID is what picks it", g.G.FormSpell(1) == BEAR_FORM)
end

do
    local g = Fixture()
    g.settings.gearForms = { [BEAR_FORM] = "Bear" }
    g.equipped = SETS.Main
    g.form = 1
    g.G.AutoSwap()
    g.combat = true
    g.form = 0
    g.G.AutoSwap()
    g.form = 1
    g.G.AutoSwap()
    g.combat = false
    g.G.EquipPending()
    check("out of form and back in combat keeps the set to go back to",
        g.equipped == SETS.Bear and Saved(g) == SETS.Main)
    g.form = 0
    g.G.AutoSwap()
    RunTimers(g)
    check("and leaving the form later puts it back", g.equipped == SETS.Main and Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearResting = "Town"
    g.equipped = SETS.Mount
    g.worn = { [1] = "hat", [13] = "carrot" }
    g.env.C_EquipmentSet.GetIgnoredSlots = function(id) return { [1] = id == SETS.Mount } end
    g.resting = true
    g.G.AutoSwap()
    local saved = Saved(g)
    check("a set that ignores slots is kept as the items themselves", type(saved) == "table" and saved[1] == "hat")
end

do
    local g = Fixture()
    g.settings.gearResting = "Town"
    g.worn = { [1] = "hat", [16] = "two-hander" }
    g.bags = { hat = true, ["two-hander"] = true }
    g.resting = true
    g.G.AutoSwap()
    local saved = Saved(g)
    check("no set worn: the items themselves are kept", type(saved) == "table" and saved[1] == "hat"
        and saved[17] == false)
    g.worn = { [1] = "helm", [2] = "necklace", [16] = "sword", [17] = "shield" }
    g.resting = false
    g.G.AutoSwap()
    check("the kept hat and two-hander go back on", g.worn[1] == "hat" and g.worn[16] == "two-hander")
    check("an empty neck is taken off into the bags", g.takenOff[1] == 2 and g.worn[2] == nil)
    check("the off hand is left for the two-hander to replace", g.worn[17] == "shield" and #g.takenOff == 1)
    g.worn[17] = nil
    RunTimers(g)
    check("and nothing is kept after", Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.combat = true
    g.G.EquipByHand(SETS.Main)
    check("a set asked for in combat waits", #g.used == 0 and g.printed[1] == "Gear set equips when combat ends.")
    g.combat = false
    g.G.AutoSwap()
    g.G.EquipPending()
    check("and goes on when it ends", g.used[1] == SETS.Main and #g.used == 1)
end

do
    local g = Fixture()
    g.setItems[SETS.Main] = { [1] = 101, [16] = 102, [17] = 0, [18] = 103 }
    g.names = { [101] = "Helm", [102] = "Axe of Doom", [103] = "Bow" }
    check("the combat macro equips only the set's weapon slots, by name, in combat only",
        g.G.CombatMacro(SETS.Main) == "/equipslot [combat]16 Axe of Doom\n/equipslot [combat]18 Bow")
    g.names[102], g.names[103] = nil, nil
    check("a weapon not yet known to the client is left out", g.G.CombatMacro(SETS.Main) == nil)
    check("a set with no weapons has no macro", g.G.CombatMacro(SETS.Town) == nil)
    g.combat = true
    g.names = { [102] = "Axe of Doom" }
    g.bags = { [102] = true }
    g.settings.gearCombatWeapons = true
    g.G.EquipByHand(SETS.Main)
    check("in combat the addon itself equips nothing, the set waits", #g.equips == 0 and #g.used == 0)
end

do
    local g = Fixture()
    g.settings.gearCombatWeapons = true
    g.setItems[SETS.Main] = { [16] = 102 }
    g.bags = { [102] = true }
    g.dead, g.combat = true, true
    g.G.EquipByHand(SETS.Main)
    check("dead: nothing goes on, not even weapons", #g.equips == 0 and #g.used == 0
        and g.printed[1] == "Gear set equips when you are alive again.")
    g.combat = false
    g.G.EquipPending()
    check("still dead after combat: it keeps waiting", #g.used == 0)
    g.dead = false
    g.G.EquipPending()
    check("alive again: it goes on", g.used[1] == SETS.Main)
    g.dead, g.feign = true, true
    g.G.EquipByHand(SETS.Town)
    check("Feign Death is not death", g.used[2] == SETS.Town)
end

do
    local g = Fixture()
    g.equipped = SETS.Main
    g.G.EquipByHand(SETS.Town)
    g.G.EquipByHand(SETS.Town)
    check("Click Again to Take Off off: a second click changes nothing", #g.used == 2 and g.equipped == SETS.Town)
    g.settings.gearClickOff = true
    g.G.EquipByHand(SETS.Town)
    check("on: clicking the set you wear puts the one before it back", g.used[3] == SETS.Main)
    g.G.EquipByHand(SETS.Main)
    check("and with nothing left to put back it says so", #g.used == 3 and #g.printed == 1)
    g.G.Wear(SETS.Main)
    check("the window's Equip never takes a set off", g.used[4] == SETS.Main)
end

do
    local g = Fixture()
    g.worn = { [1] = "hat" }
    g.bags = { hat = true }
    g.G.Wear(SETS.Town)
    g.worn[1] = "helm"
    g.G.TakeOff()
    check("no set before: the items themselves go back", g.worn[1] == "hat")
end

do
    local g = Fixture()
    local Run = g.ns.GearSetsCommand
    g.equipped = SETS.Main
    Run("equip Town")
    check("/nfgear equip puts the set on", g.used[1] == SETS.Town)
    Run("toggle Town")
    check("/nfgear toggle on a worn set takes it off", g.used[2] == SETS.Main)
    Run("toggle Town, Raid")
    check("/nfgear toggle a, b puts a on when a is off", g.used[3] == SETS.Town)
    Run("TOGGLE Town ,  Raid ")
    check("and b when a is on, whatever the case and spaces", g.used[4] == SETS.Raid)
    Run("off")
    check("/nfgear off puts back what came before", g.used[5] == SETS.Town)
    Run("equip Nope")
    check("an unknown set is named", g.printed[#g.printed] == "No gear set called Nope.")
    Run("dance")
    check("an unknown word shows how to use it", g.printed[#g.printed]:find("^/nfgear") ~= nil)
    g.settings.gearSets = false
    Run("equip Town")
    check("switched off: nothing happens", #g.used == 5)
end

do
    local g = Fixture()
    g.setItems[SETS.Raid] = { [1] = 101, [11] = 201, [12] = 201, [16] = 102 }
    g.worn = { [16] = 102 }
    g.bags = { [201] = true }
    g.bank = { 300, 101, 201, 201 }
    g.G.FromBank(SETS.Raid)
    check("bank closed: it says to open it", #g.used_bank == 0 and g.printed[1] == "Open your bank first.")
    g.bankOpen = true
    g.G.FromBank(SETS.Raid)
    check("open: only what the set still needs comes out", #g.used_bank == 2 and g.used_bank[1] == 2
        and g.used_bank[2] == 3)
    check("and it says how many", g.printed[2] == "Took 2 of Raid's items out of your bank.")
end

do
    local g = Fixture()
    g.G.ShowLooks(SETS.Raid)
    check("no look picked: helm and cloak are left alone", g.helm == nil and g.cloak == nil)
    g.G.SetLook("Raid", "helm", false)
    g.G.ShowLooks(SETS.Raid)
    check("Hide on the helm hides it, the cloak still left alone", g.helm == false and g.cloak == nil)
    g.G.SetLook("Raid", "cloak", true)
    g.G.SetLook("Raid", "helm", nil)
    check("Leave As It Is clears just that part", g.G.GetLook("Raid", "helm") == nil and g.G.GetLook("Raid", "cloak") == true)
    g.G.SetLook("Raid", "cloak", nil)
    check("and the set's entry goes once both are left", g.settings.gearLooks.Raid == nil)
end

do
    local g = Fixture()
    g.settings.gearResting = "Town"
    g.equipped = SETS.Main
    g.resting = true
    g.G.AutoSwap()
    g.combat, g.resting = true, false
    g.G.AutoSwap()
    check("leaving in combat keeps what goes back until it can", Saved(g) == SETS.Main)
    g.combat = false
    g.G.AutoSwap()
    g.G.EquipPending()
    RunTimers(g)
    check("once it is back on nothing is left to put back", g.equipped == SETS.Main and Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.equipped = SETS.Main
    g.mounted = true
    g.G.AutoSwap()
    RunTimers(g)
    g.mounted, g.refuse = false, true
    g.G.AutoSwap()
    check("a swap the server refuses leaves the mount set on", g.equipped == SETS.Mount and Saved(g) == SETS.Main)
    g.combat = true
    RunTimers(g)
    check("in combat a moment later, what goes back is still kept", Saved(g) == SETS.Main)
    g.combat, g.refuse = false, false
    g.G.AutoSwap()
    g.G.EquipPending()
    RunTimers(g)
    check("and goes on when the fight ends", g.equipped == SETS.Main and Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.worn = { [13] = "trinket" }
    g.bags = { trinket = true }
    g.mounted = true
    g.G.AutoSwap()
    RunTimers(g)
    g.worn[13] = "carrot"
    g.mounted, g.refuse = false, true
    g.G.AutoSwap()
    g.combat = true
    RunTimers(g)
    g.combat, g.refuse = false, false
    g.G.AutoSwap()
    g.G.EquipPending()
    RunTimers(g)
    check("refused with no set worn: the items go back after the fight", g.worn[13] == "trinket" and Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.equipped = SETS.Main
    g.mounted = true
    g.G.AutoSwap()
    g.mounted = false
    g.G.AutoSwap()
    g.combat = true
    RunTimers(g)
    g.combat = false
    g.G.AutoSwap()
    g.G.EquipPending()
    RunTimers(g, 10)
    check("a swap that went on is not sent again after the fight", #g.used == 2 and Saved(g) == nil)
    g.refuse = true
    g.G.EquipByHand(SETS.Town)
    RunTimers(g)
    g.refuse = false
    g.G.EquipPending()
    check("refused out of combat: nothing waits", #g.used == 2)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.equipped = SETS.Main
    g.mounted = true
    g.G.AutoSwap()
    local mountCheck = g.timers[1]
    g.mounted, g.refuse = false, true
    g.G.AutoSwap()
    check("a newer swap calls off the check of the one before it", mountCheck.fn == nil)
    g.combat = true
    RunTimers(g)
    check("so a quick dismount the server refused still waits", Saved(g) == SETS.Main)
end

local function Ride(g, mounted)
    g.mounted = mounted
    g.G.AutoSwap()
end

local function Riding()
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.setItems[SETS.Main] = { [13] = 400 }
    g.equipped, g.worn = SETS.Main, { [13] = 400 }
    Ride(g, true)
    RunTimers(g)
    return g
end

local function Refused()
    local g = Riding()
    g.refuse = true
    Ride(g, false)
    g.refuse = false
    return g
end

local function Printed(g, text)
    local times = 0
    for _, line in ipairs(g.printed) do
        if line:find(text, 1, true) then times = times + 1 end
    end
    return times
end

do
    local g = Refused()
    g.refuse = true
    RunTimers(g)
    check("refused out of combat: it is asked again a second later", g.asked == 3 and g.worn[13] == 500)
    g.refuse = false
    RunTimers(g)
    check("and goes on once the game takes it", g.equipped == SETS.Main and g.worn[13] == 400)
    RunTimers(g)
    check("and then it is forgotten, with nothing more to do", Saved(g) == nil and #g.timers == 0 and #g.printed == 0)
    check("nothing about it is left saved", g.account.gearReturnFrom["Me-Realm"] == nil)
end

do
    local g = Refused()
    g.refuse = true
    RunTimers(g, 2)
    check("refused three times: all asked within three seconds", g.asked == 4)
    RunTimers(g, 19)
    check("then it waits", g.asked == 4)
    RunTimers(g)
    check("twenty seconds, and asks again", g.asked == 5)
    RunTimers(g, 200)
    check("and never gives up", g.asked == 15 and Saved(g) == SETS.Main and #g.timers == 1)
    g.combat = true
    RunTimers(g)
    g.combat, g.refuse = false, false
    g.G.AutoSwap()
    check("after a fight it asks at once", g.equipped == SETS.Main and g.worn[13] == 400)
    g = Refused()
    g.refuse = true
    RunTimers(g, 5)
    Ride(g, true)
    g.refuse = false
    Ride(g, false)
    check("so does the next dismount", g.equipped == SETS.Main and g.worn[13] == 400)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.worn = { [13] = 400 }
    Ride(g, true)
    RunTimers(g)
    g.bags[400] = nil
    Ride(g, false)
    RunTimers(g, 60)
    check("an item not in your bags is named once, however often it is tried",
        Printed(g, "is not in your bags") == 1 and Saved(g) ~= nil)
    g.bags[400] = true
    RunTimers(g, 25)
    check("and goes on when it is back in them", g.worn[13] == 400 and Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.env.C_Container.GetContainerNumFreeSlots = function() return 0, 0 end
    Ride(g, true)
    RunTimers(g)
    Ride(g, false)
    RunTimers(g, 60)
    check("and so are full bags", Printed(g, "No room in your bags") == 1)
end

local function Slow()
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.setItems[SETS.Main] = { [13] = 400 }
    g.equipped, g.worn = SETS.Main, { [13] = 400 }
    local use = g.env.C_EquipmentSet.UseEquipmentSet
    g.env.C_EquipmentSet.UseEquipmentSet = function(id)
        if id == SETS.Mount then
            g.land = function() use(id) end
        else
            use(id)
        end
    end
    Ride(g, true)
    Ride(g, false)
    return g
end

do
    local g = Slow()
    check("a quick dismount, before the mount gear is on, sends nothing yet", g.asked == 0 and Saved(g) == SETS.Main)
    RunTimers(g)
    g.land()
    RunTimers(g)
    check("and the mount gear that lands after is taken off again", g.equipped == SETS.Main and g.worn[13] == 400)
    RunTimers(g)
    check("with nothing left to put back", Saved(g) == nil and #g.timers == 0)
    g = Slow()
    g.land()
    Ride(g, true)
    Ride(g, false)
    RunTimers(g)
    Ride(g, true)
    Ride(g, false)
    g.land()
    RunTimers(g)
    check("a quick dismount after a ride that went well is waited for too", g.worn[13] == 400)
    g = Slow()
    RunTimers(g, 9)
    check("mount gear that has not landed is still waited for", Saved(g) == SETS.Main)
    RunTimers(g)
    check("and after ten seconds nothing is owed", Saved(g) == nil and g.asked == 0 and #g.timers == 0)
end

do
    local g = Riding()
    g.casting = true
    Ride(g, false)
    check("dismounting into a cast sends nothing and says nothing", g.asked == 1 and #g.printed == 0
        and Saved(g) == SETS.Main)
    g.casting, g.channel = false, true
    RunTimers(g, 5)
    check("a channel holds it too", g.asked == 1)
    g.channel, g.cursor = false, true
    RunTimers(g, 5)
    check("so does an item on the cursor", g.asked == 1)
    g.cursor, g.fighting = false, true
    RunTimers(g, 5)
    check("and a fight the interface is not locked for", g.asked == 1 and Saved(g) == SETS.Main)
    g.fighting = false
    RunTimers(g)
    check("then it goes on", g.equipped == SETS.Main and g.worn[13] == 400)
end

do
    local g = Riding()
    g.combat = true
    Ride(g, false)
    check("knocked off in a fight: nothing is sent and nothing runs", g.asked == 1 and #g.timers == 0
        and Saved(g) == SETS.Main)
    g.combat = false
    g.G.AutoSwap()
    g.G.EquipPending()
    check("it goes on once, when the fight ends", g.asked == 2 and g.equipped == SETS.Main)
    g = Riding()
    g.dead = true
    Ride(g, false)
    check("dead: nothing is sent", g.asked == 1 and Saved(g) == SETS.Main)
    g.dead = false
    g.G.AutoSwap()
    check("and it goes on when you are alive", g.equipped == SETS.Main)
end

do
    local g = Refused()
    g.worn[13], g.equipped = 600, nil
    RunTimers(g)
    check("mount gear taken off by hand: nothing is sent over it", g.asked == 2 and g.worn[13] == 600
        and Saved(g) == nil and #g.timers == 0)
end

do
    local g = Refused()
    g.equipped = nil
    Ride(g, true)
    check("mounting again with the mount gear still on keeps what goes back", Saved(g) == SETS.Main)
    RunTimers(g)
    Ride(g, false)
    check("and the next dismount puts it back", g.equipped == SETS.Main and g.worn[13] == 400)
    g = Refused()
    g.worn[13], g.equipped = 600, nil
    Ride(g, true)
    check("mounting after you changed it yourself keeps what you changed to",
        type(Saved(g)) == "table" and Saved(g)[13] == 600)
end

do
    local g = Fixture()
    g.settings.gearMounted, g.settings.gearResting = "Mount", "Town"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.setItems[SETS.Town] = { [1] = 700 }
    g.setItems[SETS.Main] = { [1] = 100, [13] = 400 }
    g.equipped, g.worn = SETS.Main, { [1] = 100, [13] = 400 }
    g.resting = true
    Ride(g, true)
    RunTimers(g)
    Ride(g, false)
    RunTimers(g)
    g.refuse, g.resting = true, false
    g.G.AutoSwap()
    g.refuse, g.equipped, g.worn[1] = false, nil, 100
    RunTimers(g)
    check("gear left on by an earlier automatic set counts too", g.worn[13] == 400 and g.equipped == SETS.Main)
    g.resting = true
    Ride(g, true)
    RunTimers(g)
    Ride(g, false)
    RunTimers(g)
    g.refuse, g.resting = true, false
    g.G.AutoSwap()
    g.refuse, g.equipped, g.worn[13] = false, nil, 400
    RunTimers(g)
    check("whichever of the sets it came from", g.worn[1] == 100 and g.equipped == SETS.Main)
end

do
    local g = Refused()
    g.G.Wear(SETS.Town)
    RunTimers(g, 30)
    check("a set picked by hand ends what was still to go back", g.equipped == SETS.Town and Saved(g) == nil
        and g.asked == 3)
    g = Refused()
    g.account.gearBefore = { ["Me-Realm"] = SETS.Town }
    g.G.TakeOff()
    RunTimers(g, 30)
    check("and so does taking one off by hand", g.equipped == SETS.Town and Saved(g) == nil and g.asked == 3)
    g = Riding()
    g.account.gearBefore = { ["Me-Realm"] = SETS.Town }
    g.G.TakeOff()
    check("taking one off while mounted still leaves the dismount to do", Saved(g) == SETS.Main)
end

do
    local g = Refused()
    g.settings.gearSets = false
    RunTimers(g, 5)
    check("switched off: nothing more is sent", g.asked == 2 and #g.timers == 0)
end

do
    local g = Fixture()
    g.account.gearReturn = { ["Me-Realm"] = SETS.Main }
    g.equipped = SETS.Mount
    g.G.AutoSwap()
    check("logged in off the mount with gear still owed: it goes back", g.equipped == SETS.Main)
    g = Fixture()
    g.account.gearReturn = { ["Me-Realm"] = 99 }
    g.G.AutoSwap()
    check("a set deleted since is dropped", Saved(g) == nil and g.asked == 0 and #g.timers == 0)
    g = Fixture()
    g.account.gearReturn = { ["Me-Realm"] = SETS.Main }
    g.account.gearReturnFrom = { ["Me-Realm"] = { [99] = true } }
    g.equipped = SETS.Mount
    g.G.AutoSwap()
    check("and so is a deleted automatic set", g.equipped == SETS.Main)
    g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.account.gearReturn = { ["Me-Realm"] = 99 }
    g.account.gearReturnFrom = { ["Me-Realm"] = { [SETS.Mount] = true } }
    g.worn, g.mounted = { [13] = 500 }, true
    g.G.AutoSwap()
    check("mounting with a deleted set still owed keeps what you wear instead", type(Saved(g)) == "table")
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [1] = 100, [13] = 500 }
    g.ids = { ["hat at 59"] = 100, ["hat at 60"] = 100 }
    g.worn, g.bags = { [1] = "hat at 59", [13] = 400 }, { [400] = true }
    g.env.C_Item.EquipItemByName = function(item, slot)
        if slot ~= 1 then g.worn[slot] = item end
    end
    Ride(g, true)
    g.worn[1] = "hat at 60"
    Ride(g, false)
    RunTimers(g)
    check("a link that changed with your level is the same item", g.worn[13] == 400 and Saved(g) == nil)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [1] = 100, [13] = 500 }
    g.env.C_EquipmentSet.GetIgnoredSlots = function(id) return { [1] = id == SETS.Mount } end
    g.account.gearReturn = { ["Me-Realm"] = SETS.Main }
    g.account.gearReturnFrom = { ["Me-Realm"] = { [SETS.Mount] = true } }
    g.worn, g.equipped = { [1] = 100 }, SETS.Main
    g.G.AutoSwap()
    RunTimers(g, 10)
    check("a slot the mount set ignores is not its gear", g.asked == 0 and Saved(g) == nil)
end

do
    local g = Fixture()
    g.equipped = SETS.Main
    g.refuse = true
    g.G.Wear(SETS.Town)
    g.combat = true
    RunTimers(g)
    check("a set picked by hand and refused as a fight starts waits", Saved(g) == SETS.Town)
    g.combat, g.refuse = false, false
    g.G.AutoSwap()
    g.G.EquipPending()
    check("and is asked for once when it ends", g.equipped == SETS.Town and Saved(g) == nil and g.asked == 2)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.equipped = SETS.Main
    g.refuse = true
    Ride(g, true)
    g.combat = true
    RunTimers(g)
    check("a mount swap refused as a fight starts still goes back to what you wore", Saved(g) == SETS.Main)
end

do
    local g = Fixture()
    g.settings.gearForms = { [BEAR_FORM] = "Bear" }
    g.equipped = SETS.Main
    g.refuse = true
    g.G.Wear(SETS.Town)
    g.combat = true
    RunTimers(g)
    g.form = 1
    g.G.AutoSwap()
    check("a form taken in that fight keeps the set you picked as what goes back", Saved(g) == SETS.Town)
end

do
    local g = Riding()
    g.lost[400], g.bags[400] = true, nil
    Ride(g, false)
    RunTimers(g, 60)
    check("a gear set's item that is not in your bags is named once, however often it is tried",
        Printed(g, "is not in your bags") == 1 and g.worn[13] == 500 and Saved(g) == SETS.Main)
    g.lost[400], g.bags[400] = nil, true
    RunTimers(g, 25)
    check("and goes back once it is", g.worn[13] == 400)
end

do
    local g = Riding()
    g.env.C_EquipmentSet.GetIgnoredSlots = function(id) return { [13] = id == SETS.Main } end
    Ride(g, false)
    RunTimers(g, 60)
    check("a slot the set to go back to ignores is not asked for again and again",
        g.asked == 2 and Saved(g) == nil and #g.timers == 0)
end

do
    local g = Riding()
    g.refuse = true
    g.G.Wear(SETS.Town)
    Ride(g, false)
    g.combat = true
    RunTimers(g)
    g.combat, g.refuse = false, false
    g.G.EquipPending()
    check("a set picked by hand just before a dismount, refused as a fight starts, goes on after it",
        g.equipped == SETS.Town)
end

do
    local g = Fixture()
    g.settings.gearMounted = "Mount"
    g.setItems[SETS.Mount] = { [13] = 500 }
    g.equipped, g.worn = SETS.Mount, { [13] = 500 }
    Ride(g, true)
    check("a set already worn by hand saves nothing to go back to",
        Saved(g) == nil and (g.account.gearReturnFrom or {})["Me-Realm"] == nil)
end

do
    local g = Fixture()
    g.settings.gearSpecs = { Main = "holy-priest", Raid = "shadow-priest" }
    g.setItems[SETS.Main] = { [1] = 100, [5] = 0, [16] = 300 }
    g.worn = { [1] = 100, [5] = 200, [16] = 400 }
    local gear, name = g.G.SpecGear("holy-priest", {})
    check("a spec's set gives its items, the worn copy's link where it is worn",
        name == "Main" and gear[1] == 100 and gear[16] == "item:300")
    check("a slot the set leaves empty is empty", gear[5] == nil)
    check("a spec with no set gives nothing", g.G.SpecGear("discipline-priest", {}) == nil)
    g.equipped = SETS.Main
    check("a spec whose set is worn gives nothing, since what is worn is the set",
        g.G.SpecGear("holy-priest", {}) == nil)
end

do
    local g = Fixture()
    g.settings.gearSpecs = { Main = "holy-priest" }
    local picked
    g.ns.StatWeights = {
        Planned = function() return g.planned end,
        PickedSpec = function() return picked end,
        PickSpec = function(key) picked = key end,
        ClassSpecs = function() return { { key = "holy-priest" }, { key = "shadow-priest" } } end,
    }
    g.G.WeighBySet(SETS.Main)
    check("putting on a set with a spec changes nothing while the setting is off", picked == nil)
    g.settings.gearSetSpec = true
    g.planned = true
    g.G.WeighBySet(SETS.Main)
    check("nor while gear is planned for another character", picked == nil)
    g.planned = nil
    g.G.WeighBySet(SETS.Raid)
    check("a set without a spec changes nothing", picked == nil)
    g.G.WeighBySet(SETS.Main)
    check("a set with a spec makes it the spec gear is weighed by", picked == "holy-priest")
    g.settings.gearSpecs.Main = "arms-warrior"
    picked = nil
    g.G.WeighBySet(SETS.Main)
    check("a spec of another class is never picked", picked == nil)
end

print(("PASS gear swaps: %d checks"):format(checks))
