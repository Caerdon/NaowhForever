-- Run with Lua 5.1 from the repository root: the Journeys planner. A short trip is a walk, a long
-- one takes known flights (knowing where each stops) and your faction's ships, an unknown flight point or the other faction's
-- boat is never used, the Horde never takes the Deeprun Tram or the Darnassus portal, the Hearthstone is taken only when it wins, a ship's wait counts, and the route
-- being followed is kept unless another is clearly quicker.
local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"):gsub("\r\n", "\n"); f:close()
    return s
end

local checks = 0
local function Check(ok, label) assert(ok, label); checks = checks + 1 end

local ns = { Journeys = {} }
local env = setmetatable({ _G = { NaowhForever = ns } }, { __index = _G })
for _, path in ipairs({ "NaowhForever_Utilities/Journeys/Constants.lua", "NaowhForever_Utilities/Journeys/Data/Network.lua",
        "NaowhForever_Utilities/Journeys/Planner.lua" }) do
    local chunk = assert(loadstring(Read(path), path))
    setfenv(chunk, env)
    chunk()
end
local P, C = ns.Journeys.Planner, ns.Journeys.C

local IRONFORGE = { c = 0, x = -4821.8, y = -1155.4 }
local DARNASSUS = { c = 1, x = 9945.0, y = 2490.0, name = "Druid Trainer" }
local ALLIANCE_KNOWN = { [2] = true, [6] = true, [7] = true, [26] = true, [27] = true }

local function Modes(journey)
    local list = {}
    for i, leg in ipairs(journey.legs) do list[i] = leg.mode end
    return table.concat(list, ",")
end

local function Plan(over)
    local ctx = { faction = "A", known = ALLIANCE_KNOWN, from = IRONFORGE, to = DARNASSUS, speed = C.RUN_SPEED, now = 0 }
    for k, v in pairs(over or {}) do ctx[k] = v end
    return P.Plan(ctx)
end

local long = Plan()
Check(long and long.legs[#long.legs].name == "Druid Trainer", "Ironforge to Darnassus finds a way")
Check(Modes(long):find("fly", 1, true) and Modes(long):find("ship", 1, true), "it flies and sails: " .. Modes(long))
for _, leg in ipairs(long.legs) do
    if leg.mode == "ship" then Check(leg.shipKind == "Boat" and leg.wait > 0, "a boat leg waits for the boat") end
end
Check(Modes(long):find("tram", 1, true) and long.legs[#long.legs - 1].mode == "portal",
    "the tram out of Ironforge and the portal up to Darnassus: " .. Modes(long))
local total = 0
for _, leg in ipairs(long.legs) do total = total + leg.seconds end
Check(math.abs(total - long.seconds) < 0.01, "the legs add up to the journey")

local via = Plan({ known = { [2] = true, [6] = true, [7] = true, [12] = true }, from = { c = 0, x = -3793.4, y = -782.4 },
    to = { c = 0, x = -10560, y = -1170, name = "Darkshire" } })
local flown = via and via.legs[1]
Check(flown and flown.mode == "fly" and flown.name == "Darkshire, Duskwood", "Menethil to Darkshire is one flight")
local net = ns.JourneyNetwork.flights
Check(flown.stops and #flown.stops == 4 and flown.stops[1] == net[6][3] and flown.stops[3] == net[2][3],
    "which knows the flight points it stops at, Ironforge then Stormwind")

local tarren = Plan({ faction = "H", known = { [10] = true, [13] = true }, from = { c = 0, x = 473.9, y = 1534.8 },
    to = { c = 0, x = 3.2, y = -856.5, name = "Tarren Mill" } })
local hop = tarren and tarren.legs[1]
Check(hop and hop.mode == "fly" and math.abs(hop.seconds - C.TIMED_FLIGHTS[100013] - C.TAXI_OVERHEAD - C.TRANSFER) < 1,
    "The Sepulcher to Tarren Mill flies in its timed seconds, not the route length's: " .. (hop and hop.seconds or "none"))

-- A flight time the Flight Timer learned beats the route length, for a hop and for a whole flight of
-- several hops, which still knows where it stops.
local learnedTarren = Plan({ faction = "H", known = { [10] = true, [13] = true }, from = { c = 0, x = 473.9, y = 1534.8 },
    to = { c = 0, x = 3.2, y = -856.5, name = "Tarren Mill" }, flightVersion = 1,
    flightTime = function(_, _, _, route) if route == 100013 then return 200 end end })
Check(math.abs(learnedTarren.legs[1].seconds - 200 - C.TAXI_OVERHEAD - C.TRANSFER) < 1, "a learned hop flies in its learned time")
local asked = {}
local learnedVia = Plan({ known = { [2] = true, [6] = true, [7] = true, [12] = true }, from = { c = 0, x = -3793.4, y = -782.4 },
    to = { c = 0, x = -10560, y = -1170, name = "Darkshire" }, flightVersion = 2,
    flightTime = function(from, to, estimate, route)
        asked[#asked + 1] = estimate
        if route == 70012 and from == "Menethil Harbor, Wetlands" and to == "Darkshire, Duskwood" then return 300 end
    end })
local learnedFlight = learnedVia.legs[1]
Check(learnedFlight.mode == "fly" and math.abs(learnedFlight.seconds - 300 - C.TAXI_OVERHEAD - C.TRANSFER) < 1
    and #learnedFlight.stops == 4, "a learned flight of several hops takes its learned time and keeps its stops")
Check(#asked > 0 and asked[1] > 0, "asked by flight point names and number, with the route length's time to throw out junk")
local unlearned = Plan({ known = { [2] = true, [6] = true, [7] = true, [12] = true }, from = { c = 0, x = -3793.4, y = -782.4 },
    to = { c = 0, x = -10560, y = -1170, name = "Darkshire" }, flightVersion = 3, flightTime = function() end })
Check(math.abs(unlearned.legs[1].seconds - flown.seconds) < 0.01, "with nothing learned, the route length's time")

local learning = 0
local function Learning(version)
    return Plan({ faction = "H", known = { [10] = true, [13] = true }, knownVersion = 7, from = { c = 0, x = 473.9, y = 1534.8 },
        to = { c = 0, x = 3.2, y = -856.5, name = "Tarren Mill" }, flightVersion = version,
        flightTime = function() return learning > 0 and learning or nil end })
end
local first = Learning(1).legs[1].seconds
learning = 150
Check(Learning(1).legs[1].seconds == first, "the flight times are kept while nothing new is learned")
Check(math.abs(Learning(2).legs[1].seconds - 150 - C.TAXI_OVERHEAD - C.TRANSFER) < 1, "and taken again once something is")

local summit, foothills = ns.JourneyNetwork.flights[559], ns.JourneyNetwork.flights[3242]
local hyjal = Plan({ faction = "H", known = { [559] = true, [3242] = true },
    from = { c = summit[2], x = summit[3], y = summit[4] },
    to = { c = foothills[2], x = foothills[3], y = foothills[4], name = "Tainted Foothills" } })
local length
for _, h in ipairs(ns.JourneyNetwork.hops) do if h[1] == 559 and h[2] == 3242 then length = h[3] end end
local hyjalHop = hyjal and hyjal.legs[1]
Check(hyjalHop and hyjalHop.mode == "fly"
    and math.abs(hyjalHop.seconds - length / C.HYJAL_SPEED - C.TAXI_OVERHEAD - C.TRANSFER) < 1,
    "a Mount Hyjal hop flies at Hyjal's speed: " .. (hyjalHop and hyjalHop.seconds or "none"))

-- The flight points, docks and links are built once per faction and flight point version: learning a
-- flight point bumps the version, and the next plan flies with it.
local MENETHIL = { c = 0, x = -3793.4, y = -782.4 }
local DARKSHIRE = { c = 0, x = -10560, y = -1170, name = "Darkshire" }
local before = Plan({ known = {}, knownVersion = 1, from = MENETHIL, to = DARKSHIRE })
Check(before and not Modes(before):find("fly", 1, true), "version 1, no flight points: no flight")
local learnt = { known = { [2] = true, [6] = true, [7] = true, [12] = true }, knownVersion = 2, from = MENETHIL, to = DARKSHIRE }
local after = Plan(learnt)
Check(after and after.legs[1].mode == "fly", "version 2, flight points learned: it flies")
local kept = Plan(learnt)
Check(kept and Modes(kept) == Modes(after) and kept.seconds == after.seconds, "the kept network plans the same")

local short = Plan({ to = { c = 0, x = -4900, y = -1100, name = "Bank" } })
Check(short and Modes(short) == "walk", "a short trip is one walk: " .. (short and Modes(short) or "none"))
local here = Plan({ to = { c = 0, x = IRONFORGE.x, y = IRONFORGE.y, name = "Here" } })
Check(here and #here.legs == 0 and here.seconds == 0, "standing on the spot is no journey")

local unknown = Plan({ known = {} })
Check(unknown and not Modes(unknown):find("fly", 1, true), "no flight from a point you have not learned")

local horde = Plan({ faction = "H", known = { [22] = true, [23] = true, [25] = true },
    from = { c = 1, x = 1677.6, y = -4315.7 }, to = { c = 1, x = 6594.4, y = 759.8, name = "Auberdine dock" } })
Check(horde and not Modes(horde):find("ship", 1, true), "the Horde never boards the Alliance boats")
local dam = Plan({ faction = "H", known = {}, from = { c = 1, x = 1677.6, y = -4315.7 },
    to = { c = 0, x = -4800, y = -3200, name = "Stonewrought Dam" } })
Check(dam and not Modes(dam):find("tram", 1, true), "the Horde never rides the Deeprun Tram: " .. (dam and Modes(dam) or "none"))
local temple = Plan({ faction = "H", known = {}, from = { c = 1, x = 8700, y = 900 }, to = DARNASSUS })
Check(temple and not Modes(temple):find("portal", 1, true), "nor the portal up to Darnassus: " .. (temple and Modes(temple) or "none"))

local home = { mode = "hearth", name = "Rut'theran Village", cast = C.HEARTH_CAST, item = C.HEARTHSTONE,
    c = 1, x = 8700, y = 900 }
local hearth = Plan({ jumps = { home } })
Check(hearth and hearth.legs[1].mode == "hearth", "the Hearthstone home beats the boats: " .. Modes(hearth))
Check(hearth.seconds < long.seconds, "and is faster")
local stay = Plan({ jumps = { home }, to = { c = 0, x = -4900, y = -1100, name = "Bank" } })
Check(Modes(stay) == "walk", "but not for a walk across town")

local waits = Plan({ shipWait = function() return 0 end })
local slow = Plan({ shipWait = function() return 600 end })
Check(waits.seconds < long.seconds and (slow.seconds > long.seconds or not Modes(slow):find("ship", 1, true)),
    "the next departure changes the plan")
local timed = Plan({ shipWait = function() return 120 end, now = 1000 })
local sailed = 0
for _, leg in ipairs(timed.legs) do
    if leg.mode == "ship" then
        sailed = sailed + 1
        Check(leg.wait == 120 and leg.departs and leg.departs >= 1000 + 120, "a timed ship knows when it departs")
    end
end
Check(sailed > 0, "the timed plan still sails")
for _, leg in ipairs(long.legs) do Check(leg.departs == nil, "an untimed ship has no departure") end

local blocked = Plan({ to = { c = 0, x = -4900, y = -1100, name = "Bank" }, walk = function(_, b)
    if b.kind == "goal" then return false end
end })
Check(blocked == nil, "a goal the map says no walk reaches has no plan")
local measured = Plan({ to = { c = 0, x = -4900, y = -1100, name = "Bank" }, walk = function(a, b)
    if a.kind == "start" and b.kind == "goal" then return 700 end
    return false
end })
Check(measured and Modes(measured) == "walk" and math.abs(measured.seconds - 700 / C.RUN_SPEED) < 0.01,
    "a measured walk costs its yards at running speed")
local unknown2 = Plan({ to = { c = 0, x = -4900, y = -1100, name = "Bank" }, walk = function() return nil end })
Check(math.abs(unknown2.seconds - short.seconds) < 0.01, "no answer falls back to the straight line")

local BANK = { c = 0, x = -4900, y = -1100, name = "Bank" }
local function Following(rest)
    return { seconds = 0, legs = { { mode = "walk", key = "f6", seconds = 1 }, { mode = "fly", key = "goal", seconds = rest } } }
end
local tie = Plan({ to = BANK, keep = Following(short.seconds + 20) })
Check(tie and tie.legs[#tie.legs].mode == "fly", "a route only a little quicker does not replace the one followed")
Check(math.abs(tie.seconds - (short.seconds + 20)) < 1, "which is timed from here: " .. tie.seconds)
local gain = Plan({ to = BANK, keep = Following(short.seconds + 200) })
Check(gain and Modes(gain) == "walk" and #gain.legs == 1, "a clearly quicker one does")
local again = Plan({ to = BANK, keep = short })
Check(again and #again.legs == 1 and again.legs[1].seconds == short.seconds, "the same route comes back with fresh times")
local stranded = Plan({ to = BANK, walk = function(a) if a.kind == "start" then return false end end })
Check(stranded == nil, "a start the walking maps cannot place walks nowhere, not in a straight line")

local links = ns.JourneyNetwork.links
links[#links + 1] = { "Lift", "AH", 30, { 0, -3000, 0, "Base", 0 }, { 0, 3000, 0, "Top", 100 } }
local up = Plan({ known = {}, from = { c = 0, x = -3000, y = 0 }, to = { c = 0, x = 3010, y = 0, name = "Up there" } })
Check(up and Modes(up):find("lift", 1, true) and up.seconds < 120, "a lift beats a long walk to the same place: " .. (up and Modes(up) or "none"))
local back = Plan({ known = {}, from = { c = 0, x = 3000, y = 0 }, to = { c = 0, x = -3010, y = 0, name = "Down there" } })
Check(back and Modes(back):find("lift", 1, true), "and is taken both ways")
local ride
for _, leg in ipairs(up.legs) do if leg.mode == "lift" then ride = leg end end
Check(ride and ride.seconds == 30, "in its own seconds, its wait and ride, with no transfer on top")
links[#links] = nil

-- A Walk link joins two pieces of ground the walking maps leave apart: a walk leg of its own, drawn
-- straight, with no transfer on top of its seconds.
links[#links + 1] = { "Walk", "AH", 5, { 0, -3000, 0, "Road", 50 }, { 0, -3010, 0, "Floor", 25 } }
local apart = function(a, b)
    local road, floor = a.x > -3005, b.x > -3005
    if road ~= floor then return 3000 end
end
local across = Plan({ known = {}, walk = apart, from = { c = 0, x = -2990, y = 0 }, to = { c = 0, x = -3020, y = 0, name = "Drag" } })
local link = across and across.legs[2]
Check(across and Modes(across) == "walk,walk,walk" and link.name == "Floor" and link.straight and link.seconds == 5,
    "a Walk link is walked straight across, in its own seconds: " .. (across and Modes(across) or "none"))
links[#links] = nil

local ship = ns.JourneyNetwork.ships[3]
Check(math.abs(P.Sail(nil, ship, 1, 2) + P.Sail(nil, ship, 2, 1) + ship[3][6] + ship[4][6] - P.Period(nil, ship)) < 0.01,
    "there and back again is one period")

local planner = Read("NaowhForever_Utilities/Journeys/Planner.lua")
Check(not planner:find("ship.docks", 1, true), "the shared network table is never written")

print(("journeys planner: %d checks passed"):format(checks))
