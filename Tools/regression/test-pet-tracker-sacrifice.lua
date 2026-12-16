local file = assert(io.open("NaowhForever_QoL/Combat/PetTracker.lua", "rb"))
local source = file:read("*a"):gsub("\r\n", "\n"); file:close()
local first = assert(source:find("local function ShouldHavePet()", 1, true))
local last = assert(source:find("local function Update()", first, true))
local known, hasPet, passive = { [688] = true }, false, false
local restricted, hiddenIDs, buff, castSecret = false, {}, nil, false
local env = {
 class = "WARLOCK", SUMMON_IMP = 688, DEMONIC_SACRIFICE = 18788, DEMONIC_PACT = 425464, sacrificed = false,
 SACRIFICE_BUFFS = { 18789, 18790, 18791, 18792 }, ipairs = ipairs,
 C_Secrets = { ShouldAurasBeSecret = function() return restricted end,
  ShouldSpellAuraBeSecret = function(id) return restricted and hiddenIDs[id] ~= false end },
 C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return id == buff and {} or nil end },
 issecretvalue = function() return castSecret end,
 Update = function() end,
 S = { Get = function() return true end },
 C_SpellBook = { IsSpellKnown = function(id) return known[id] == true end },
 UnitIsDeadOrGhost = function() return false end,
 UnitOnTaxi = function() return false end,
 UnitAffectingCombat = function() return true end,
 IsInInstance = function() return true end,
 UnitExists = function() return hasPet end,
 PetHasActionBar = function() return true end,
 NUM_PET_ACTION_SLOTS = 1,
 GetPetActionInfo = function() return "PET_MODE_PASSIVE", nil, nil, passive end,
}
local chunk = assert(loadstring(source:sub(first, last - 1) .. "return Warning, CheckSacrifice"))
setfenv(chunk, env)
local warning, check = chunk()
env.CheckSacrifice = check
local eventFirst = assert(source:find("local function OnEvent(", 1, true))
local eventLast = assert(source:find("local function Apply()", eventFirst, true))
local eventChunk = assert(loadstring(source:sub(eventFirst, eventLast - 1) .. "return OnEvent"))
setfenv(eventChunk, env)
local onEvent = eventChunk()
assert(warning() == "petMissingText", "warlock without a pet must be warned")
env.sacrificed = true
assert(warning() == nil, "a sacrificed demon must not count as missing")
env.sacrificed = false
buff = 18790
check()
assert(env.sacrificed == true and warning() == nil, "a readable sacrifice buff must be seen")
buff, restricted = nil, true
check()
assert(env.sacrificed == true, "hidden auras must keep the last answer")
env.sacrificed = false
check()
assert(env.sacrificed == false and warning() == "petMissingText", "a demon lost while auras are hidden must still warn")
hiddenIDs[18790], buff = false, 18790
check()
assert(env.sacrificed == true, "a sacrifice buff the client lets through must be read while auras are hidden")
buff, hiddenIDs[18790], env.sacrificed = nil, nil, false
onEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 18788)
assert(env.sacrificed == true and warning() == nil, "a readable Demonic Sacrifice cast must count while auras are hidden")
env.sacrificed = false
castSecret = true
onEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 18788)
assert(env.sacrificed == false, "a secret cast must change nothing")
castSecret = false
onEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 172)
assert(env.sacrificed == false, "other casts must change nothing")
env.sacrificed, hasPet = true, true
onEvent(nil, "UNIT_PET", "player")
hasPet = false
assert(env.sacrificed == false and warning() == "petMissingText", "a demon summoned after the sacrifice must warn when it dies")
env.sacrificed = true
onEvent(nil, "PLAYER_DEAD")
assert(env.sacrificed == false, "dying must clear the sacrifice")
restricted = false
env.sacrificed = true
known[425464] = true
assert(warning() == "petMissingText", "Demonic Pact warlock without a demon must be warned")
hasPet, passive = true, true
assert(warning() == "petPassiveText", "Demonic Pact warlock must still get the passive warning")
passive = false
local key, low = warning()
assert(key == "petLowHealthText" and low, "Demonic Pact warlock must still get the low health warning")
print("14 pet tracker sacrifice checks passed")
