-- Raids.lua: Forever's raids, their bosses and each boss's abilities: the keys BigWigs' Forever modules fire, kept in step by Tools/build/raid_abilities.py (messageOnly: no bar, only a message).
local ns = _G.NaowhForever

ns.RaidTools.Raids = {
    { key = "HyjalSummit", name = "Hyjal Summit", bosses = {
        { name = "Bandalar", npc = 249790, model = nil, portrait = "Bandalar", encounter = 3337, abilities = { 1250494, 1250316, 1250381, 1250387 } },
        { name = "Old Gloomlurker", npc = 250070, model = nil, portrait = "OldGloomlurker", encounter = 3338, abilities = { 1271848, 1315307, 1306438, 1289927 }, messageOnly = { 1289927 }, npcs = { 250070, 265113 } },
        { name = "Time-Lost Battalion", npc = nil, model = nil, portrait = "TimeLostBattalion", encounter = 3339, abilities = { 1290729, 1291019, 1291080, 1291107, 1291148 }, npcs = { 250081, 250080, 261790 } },
        { name = "Sylvestris Dusksong", npc = 257638, model = nil, portrait = "SylvestrisDusksong", encounter = 3340, abilities = { 1272771, 1272758 }, npcs = { 257638, 250071 } },
        { name = "Priestess of the Eclipse", was = "Anara Chillwind", npc = 249787, model = nil, portrait = "PriestessOfTheEclipse", encounter = 3341, abilities = { 1271351, 1270650, 1286114, 1271632, 1288388, 1271352, 1270651, 1293989 } },
        { name = "The Restoration of Ala'ro", was = "Elder Minderel", npc = 253861, model = nil, portrait = "RestorationOfAlaro", encounter = 3342, abilities = { 1288490, 1306794, 1307882, 1293889, 1289916, 1286043 }, messageOnly = { 1306794 }, npcs = { 253861, 250073, 254160, 254161 } },
        { name = "Tracker Stillwind", npc = 250074, model = nil, portrait = "TrackerStillwind", encounter = 3343, abilities = { 1287976, 1288972, 1288961, 1288850, 1285990, 1288908 }, messageOnly = { 1288972 } },
        { name = "Ancient of Decay", npc = 250076, model = nil, portrait = "AncientOfDecay", encounter = 3344, abilities = { 1258572, 1258747, 1258974 } },
        { name = "Gharalis the Abyssal", npc = 250075, model = nil, portrait = "GharalisTheAbyssal", encounter = 3345, abilities = { 1263726, 1263086 }, npcs = { 250075, 254472 } },
        { name = "Kathris the Haunted", npc = 250077, model = nil, portrait = "KathrisTheHaunted", encounter = 3346, abilities = { 1269404, 1269546, 1269872, 1270498 } },
        { name = "Council of Thorns", npc = 250082, model = nil, portrait = "CouncilOfThorns", encounter = 3347, abilities = { 1281765, 1289129, 1280472, 1280634, 1289136, 1289137, 1289145, 1289141, 1289238 }, npcs = { 250082, 250083, 250084, 250085 } },
        { name = "Nythus the Dreambound", npc = 250078, model = nil, portrait = "NythusTheDreambound", encounter = 3348, abilities = { 1296416, 1315237, 1271000, 1270643, 1270648 } },
        { name = "The Wild King", npc = 250079, model = nil, portrait = "TheWildKing", encounter = 3349, abilities = { 1269868, 1269150, 1269585 } },
    } },
    { key = "BarrowDeeps", name = "The Barrow Deeps", bosses = {
        { name = "Chillhowl", was = "Deepscar Matriarch", npc = 259867, model = nil, portrait = "Chillhowl", encounter = 3491, abilities = { 1302623, 1302770, 1302882, 1304936 } },
        { name = "Elder Tangleclaw", npc = 259904, model = nil, portrait = "ElderTangleclaw", encounter = 3486, abilities = { 1302131, 1298801 } },
        { name = "Khalith the Dreadspinner", npc = 259902, model = nil, portrait = "KhalithTheDreadspinner", encounter = 3489, abilities = { 1292327, 1292328, 1308207, 1308194 }, messageOnly = { 1308194 }, npcs = { 259902, 271308 } },
        { name = "Well of Sorrow", npc = 259866, model = nil, portrait = "WellOfSorrow", encounter = 3483, abilities = { 1311134, 1293569, 1293400 } },
        { name = "Amethrax", npc = 259907, model = nil, portrait = "Amethrax", encounter = 3484, abilities = { 1305867, 1304518, 1322304, 1305127 } },
        { name = "Del'lynar Songwood", npc = 259911, model = nil, portrait = "DellynarSongwood", encounter = 3487, abilities = { 1295752, 1296873, 1297898 } },
        { name = "Ravus and Darlissa", npc = 259905, model = nil, portrait = "RavusAndDarlissa", encounter = 3485, abilities = { 1293180, 1292397, 1292375 }, npcs = { 259905, 259906 } },
        { name = "Sonya Darkhallow", npc = 259912, model = nil, portrait = "SonyaDarkhallow", encounter = 3490, abilities = { 1292753, 1292396, 1292989, 1305053, 1308908, 1292836, 1292832 }, messageOnly = { 1292989 } },
        { name = "Umbrinoth", npc = 259913, model = nil, portrait = nil, encounter = 3488, abilities = { 1295903, 1296016, 1295719, 1295984, 1295983 }, messageOnly = { 1295984, 1295983 } },
    } },
    { key = "OnyxiasLair", name = "Onyxia's Lair", bosses = {
        { name = "Onyxia", npc = 10184, model = 8570, encounter = 1084, abilities = { 18435, 18500, 1297517, 22686, 1298428, 1298437 }, messageOnly = { 18500, 1297517, 22686 } },
    } },
}

-- Each boss ability's durations on the game's encounter timeline, by encounter ID, then ability key, for reminders
-- to follow the timeline without a boss mod. Read from fight probe logs, where a boss mod bar and the timeline event
-- for the same cast start together.
ns.RaidTools.TimelineDurations = {
}
