-- BuffReminders.lua: the spells and items behind the Buffs & Consumables reminders (ns.BuffReminderData).
local ns = _G.NaowhForever

local ICON_PATH = "Interface\\Icons\\"

local D = {}
ns.BuffReminderData = D

D.WELL_FED = ns.WELL_FED
D.FOOD_SPELLS = ns.FOOD_SPELLS

D.FLASKS = {
    items = { 13510, 13511, 13512, 13513, 274273, 274274, 274275, 274276 },
    auras = { 17626, 17627, 17628, 17629, 1293740, 1293741, 1293742, 1293743 },
}

D.ELIXIRS = {
    { stat = "Agility", items = { 13452, 9187, 250328, 8949, 3390, 2457 },
        auras = { 17538, 11334, 1250918, 11328, 3160, 2374 }, amounts = { 25, 25, 25, 15, 8, 4 } },
    { stat = "Critical Strike", items = { 250351, 250337, 250338, 250348 },
        auras = { 1250986, 1250940, 1250941, 1250981, 17538 }, amounts = { 25, 25, 25, 25 },
        stats = { "Strength", "Intellect", "Spirit", "Spirit" } },
    { stat = "Strength", items = { 250350, 250349, 13453, 9206, 3391, 6662, 2454, 12451 },
        auras = { 1250985, 1250984, 17537, 11405, 3164, 8212, 2367, 16323 }, amounts = { 18, 10, 18, 25, 8, 8, 4, 30 } },
    { stat = "Attack Power", items = { 12820, 246948, 12460 }, auras = { 17038, 16329 } },
    { stat = "Physical damage", items = { 247755 }, auras = { 1245249 } },
    { stat = "Spell damage", items = { 13454, 9155, 217398, 250342, 247754 },
        auras = { 17539, 11390, 439959, 1250971, 1245244 } },
    { stat = "Shadow Power", items = { 9264 }, auras = { 11474 } },
    { stat = "Holy Power", items = { 21546 }, auras = { 1310077 } },
    { stat = "Fire Power", items = { 6373 }, auras = { 7844 } },
    { stat = "Frost Power", items = { 17708 }, auras = { 21920 } },
    { stat = "Nature Power", items = { 250343 }, auras = { 1250972 } },
    { stat = "Healing", items = { 250333, 250332, 250331, 250330 }, auras = { 1250926, 1250925, 1250924, 1250922 } },
    { stat = "Intellect", items = { 250354, 13447, 9179, 250353, 3383 },
        auras = { 1250989, 17535, 11396, 1250988, 3166 }, amounts = { 10, 18, 25, 6, 3 } },
    { stat = "Spirit", items = { 250347, 250346, 250345, 250344 },
        auras = { 1250979, 1250978, 1250976, 1250974 }, amounts = { 18, 10, 6, 3 } },
    { stat = "Armor", items = { 13445, 8951, 3389, 5997 }, auras = { 11348, 11349, 3220, 673 },
        amounts = { 450, 250, 150, 50 }, scroll = "Protection" },
    { stat = "Health", items = { 250335, 250334, 250329, 3825, 2458 }, auras = { 1250931, 1250928, 1250920, 3593, 2378 } },
    { stat = "Shadow Resistance", items = { 9088 }, auras = { 11371 } },
    { stat = "Mageblood", items = { 250341, 20007, 250340, 250339 }, auras = { 1250948, 24363, 1250944, 1250942 } },
    { stat = "Health Regeneration", items = { 250336, 20004, 3826, 3388, 3382 },
        auras = { 1250932, 24361, 3223, 3222, 3219 } },
}

D.WEAPON_ITEMS = {
    20750, 20749, 20748, 20747, 20746, 20745, 20744, 23123, 3829, 3824,
    23122, 18262, 12404, 7964, 2871, 2863, 2862,
    12643, 7965, 3241, 3240, 3239,
}
-- Sharpening stones go only on sharp weapons and weightstones only on blunt ones; oils and the
-- elemental and consecrated stones go on any.
D.WEAPON_ITEM_KIND = {
    [12404] = "sharp", [7964] = "sharp", [2871] = "sharp", [2863] = "sharp", [2862] = "sharp",
    [12643] = "blunt", [7965] = "blunt", [3241] = "blunt", [3240] = "blunt", [3239] = "blunt",
}
D.WEAPON_ICON_ITEM = 2862
D.WEAPON_ICON_BLUNT = 3239
D.WEAPON_ICONS = {
    [20750] = "inv_potion_104", [20749] = "inv_potion_105", [20748] = "inv_potion_100",
    [20747] = "inv_potion_99", [20746] = "inv_potion_103", [20745] = "inv_potion_98",
    [20744] = "inv_poison_mindnumbing", [23123] = "inv_potion_26", [3829] = "inv_potion_20",
    [3824] = "inv_potion_23", [23122] = "inv_stone_sharpeningstone_02", [18262] = "inv_stone_02",
    [12404] = "inv_stone_sharpeningstone_05", [7964] = "inv_stone_sharpeningstone_04",
    [2871] = "inv_stone_sharpeningstone_03", [2863] = "inv_stone_sharpeningstone_02",
    [2862] = "inv_stone_sharpeningstone_01", [12643] = "inv_stone_weightstone_05",
    [7965] = "inv_stone_weightstone_04", [3241] = "inv_stone_weightstone_03",
    [3240] = "inv_stone_weightstone_02", [3239] = "inv_stone_weightstone_01",
}
for id, name in pairs(D.WEAPON_ICONS) do D.WEAPON_ICONS[id] = ICON_PATH .. name end

D.SCROLLS = {
    { stat = "Agility", items = { 3012, 1477, 4425, 10309 }, auras = { 8115, 8116, 8117, 12174 },
        amounts = { 5, 9, 13, 17 } },
    { stat = "Intellect", items = { 955, 2290, 4419, 10308 }, auras = { 8096, 8097, 8098, 12176 }, raid = "intellect",
        amounts = { 4, 8, 12, 16 } },
    { stat = "Protection", items = { 3013, 1478, 4421, 10305 }, auras = { 8091, 8094, 8095, 12175 },
        amounts = { 60, 120, 180, 240 } },
    { stat = "Spirit", items = { 1181, 1712, 4424, 10306 }, auras = { 8112, 8113, 8114, 12177 }, raid = "spirit",
        amounts = { 3, 7, 11, 15 } },
    { stat = "Stamina", items = { 1180, 1711, 4422, 10307 }, auras = { 8099, 8100, 8101, 12178 }, raid = "stamina",
        amounts = { 4, 8, 12, 16 } },
    { stat = "Strength", items = { 954, 2289, 4426, 10310 }, auras = { 8118, 8119, 8120, 12179 },
        amounts = { 5, 9, 13, 17 } },
}

D.DEFAULT_GROUPS = { food = { items = {}, auras = {}, wellFed = true }, flask = { items = D.FLASKS.items, auras = D.FLASKS.auras },
    battle = { items = {}, auras = {} }, scroll = { items = {}, auras = {}, carried = true } }
D.ELIXIR_AURAS = {}
D.GROUP_KEY = {}
for _, elixir in ipairs(D.ELIXIRS) do
    elixir.key = "battle:" .. elixir.stat
    for _, id in ipairs(elixir.items) do
        table.insert(D.DEFAULT_GROUPS.battle.items, id)
        D.ELIXIR_AURAS[id] = elixir.auras
        D.GROUP_KEY[id] = elixir.key
    end
    for _, id in ipairs(elixir.auras) do table.insert(D.DEFAULT_GROUPS.battle.auras, id) end
end

D.RAID = {
    { key = "intellect", name = "Arcane Intellect", class = "MAGE", skip = { WARRIOR = true, ROGUE = true },
        camp = 1229513, spells = { 10157, 10156, 1461, 1460, 1459, 23028 }, amounts = { 31, 22, 15, 7, 2, 31 } },
    { key = "stamina", name = "Power Word: Fortitude", class = "PRIEST", camp = 1230124,
        spells = { 10938, 10937, 2791, 1245, 1244, 1243, 21564, 21562 }, amounts = { 70, 56, 42, 26, 10, 4, 70, 56 } },
    { key = "spirit", name = "Divine Spirit", class = "PRIEST", talent = true,
        skip = { WARRIOR = true, ROGUE = true }, camp = 1229718,
        spells = { 27841, 14819, 14818, 14752, 27681 }, amounts = { 40, 33, 23, 17, 40 } },
    { key = "shadow", name = "Shadow Protection", class = "PRIEST", off = true,
        spells = { 10958, 10957, 976, 27683 } },
    { key = "wild", name = "Mark of the Wild", class = "DRUID", camp = 1230653,
        spells = { 9885, 9884, 8907, 5234, 6756, 5232, 1126, 21850, 21849 } },
    { key = "blessing", name = "Paladin Blessings", class = "PALADIN",
        spells = { 25291, 19838, 19837, 19836, 19835, 19834, 19740, 25916, 25782,
            25290, 19854, 19853, 19852, 19850, 19742, 25918, 25894,
            20217, 25898, 19979, 19978, 19977, 25890 } },
    { key = "windfury", name = "Windfury Totem", class = "SHAMAN", party = true, off = true,
        skip = { MAGE = true, PRIEST = true, WARLOCK = true, HUNTER = true },
        help = "Melee in your own party, when a shaman in that party could give it.",
        spells = { 10614, 10613, 8512 }, auras = { 10612, 10609, 8515 } },
}

local raidFamily = {}
for _, family in ipairs(D.RAID) do raidFamily[family.key] = family end
D.SCROLL_AURAS = {}
for _, scroll in ipairs(D.SCROLLS) do
    local auras = {}
    for _, id in ipairs(scroll.auras) do auras[#auras + 1] = id end
    local raid = raidFamily[scroll.raid]
    for _, id in ipairs(raid and raid.spells or {}) do auras[#auras + 1] = id end
    scroll.key = "scroll:" .. scroll.stat
    for _, id in ipairs(scroll.items) do
        D.SCROLL_AURAS[id] = auras
        D.GROUP_KEY[id] = scroll.key
        table.insert(D.DEFAULT_GROUPS.scroll.items, id)
    end
end

D.OUTRANKED_BY = {}
local function AddOutranked(into, items, amounts, others, otherAmounts)
    for i, id in ipairs(items) do
        local auras = into[id] or {}
        for j, aura in ipairs(others) do
            if otherAmounts[j] > amounts[i] then auras[#auras + 1] = aura end
        end
        if #auras > 0 then into[id] = auras end
    end
end

for _, elixir in ipairs(D.ELIXIRS) do
    for i, id in ipairs(elixir.amounts and elixir.items or {}) do
        local stat = elixir.stats and elixir.stats[i] or elixir.scroll or elixir.stat
        local item, amount = { id }, { elixir.amounts[i] }
        for _, scroll in ipairs(D.SCROLLS) do
            if scroll.amounts and scroll.stat == stat then
                AddOutranked(D.OUTRANKED_BY, item, amount, scroll.auras, scroll.amounts)
                AddOutranked(D.OUTRANKED_BY, scroll.items, scroll.amounts, { elixir.auras[i] }, amount)
                local raid = raidFamily[scroll.raid]
                if raid then AddOutranked(D.OUTRANKED_BY, item, amount, raid.spells, raid.amounts) end
            end
        end
    end
end

for _, scroll in ipairs(D.SCROLLS) do
    local raid = raidFamily[scroll.raid]
    if raid then
        raid.outranked = {}
        AddOutranked(raid.outranked, raid.spells, raid.amounts, scroll.auras, scroll.amounts)
    end
end

-- Mongoose sorts as Agility but also overwrites a critical strike elixir, so one of those up blocks it.
local mongoose = D.OUTRANKED_BY[13452] or {}
for _, aura in ipairs({ 1250986, 1250940, 1250941, 1250981 }) do mongoose[#mongoose + 1] = aura end
D.OUTRANKED_BY[13452] = mongoose

D.ATTRACTOR = { items = { 281371, 275730 }, auras = { 1297774 } }

D.OTHER = {
    { name = "Rum", items = { 21151, 18269, 18284, 21114, 287972, 17048, 20709 },
        auras = { 25804, 22789, 22790, 25722, 20875, 25037 } },
    { name = "Juju Guile", items = { 12458 }, auras = { 16327 } },
    { name = "Zanza", items = { 20079, 20081, 20080, 8410, 8411, 8412, 8423, 8424 },
        auras = { 24382, 24383, 24417, 10667, 10668, 10669, 10692, 10693 } },
    { name = "Hit food", items = { 22237, 23327 }, auras = { 27723, 29332 } },
    { name = "Bogling Root", items = { 5206 }, auras = { 5665 } },
    { name = "Dragonbreath Chili", items = { 12217 }, auras = { 15852 } },
}

D.DEFAULT_GROUPS.other = { items = {}, auras = {}, carried = true }
D.OTHER_AURAS = {}
for _, family in ipairs(D.OTHER) do
    family.key = "other:" .. family.name
    for _, id in ipairs(family.items) do
        D.OTHER_AURAS[id] = family.auras
        D.GROUP_KEY[id] = family.key
        table.insert(D.DEFAULT_GROUPS.other.items, id)
    end
end

D.PROFESSION_COOLDOWNS = {
    { key = "arcanite", spell = 17187, skill = 171, hours = 47,
        shares = { 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 22430, 25146, 1289305, 1317279 } },
    { key = "saltShaker", spell = 19566, item = 15846, skill = 165 },
    { key = "mooncloth", spell = 18560, skill = 197, hours = 95 },
    { key = "dedicatedStudy", spell = 1225469, cast = true },
}

D.POISON_ITEMS = {
    8928, 8927, 8926, 6950, 6949, 6947,
    20844, 8985, 8984, 2893, 2892,
    10922, 10921, 10920, 10918,
    3776, 3775,
    9186, 6951, 5237,
}

D.PERSONAL = {
    { key = "demonArmor", name = "Demon Armor", class = "WARLOCK",
        spells = { 11735, 11734, 11733, 1086, 706, 696, 687, 403619 } },
    { key = "demonicSacrifice", name = "Demonic Sacrifice", class = "WARLOCK", off = true,
        help = "Your sacrificed demon's buff. A click sacrifices the demon you have out.",
        spells = { 18788 }, auras = { 18789, 18790, 18791, 18792 } },
    { key = "firestone", name = "Firestone", class = "WARLOCK", weapons = { 16 }, off = true, conjure = true,
        help = "A Firestone on your main hand. A click with none in your bags creates one.",
        spells = { 17953, 17952, 17951, 6366 }, items = { 13701, 13700, 13699, 1254 } },
    { key = "spellstone", name = "Spellstone", class = "WARLOCK", weapons = { 16 }, off = true, conjure = true,
        help = "A Spellstone on your main hand. A click with none in your bags creates one.",
        spells = { 17728, 17727, 2362 }, items = { 13603, 13602, 5522 } },
    { key = "soulstone", name = "Soulstone", class = "WARLOCK", group = true, off = true, conjure = true,
        help = "Reminds you while nobody in your group has your Soulstone.",
        spells = { 20757, 20756, 20755, 20752, 693 }, items = { 16896, 16895, 16893, 16892, 5232 },
        auras = { 20765, 20764, 20763, 20762, 20707 } },
    { key = "mageArmor", name = "Mage Armor", class = "MAGE",
        help = "Any mage armor counts. A click casts the armor you last had up, until then the best one you know; hover it to pick another.",
        spells = { 22783, 22782, 6117, 10220, 10219, 7320, 7302, 7301, 7300, 168 },
        lines = { { 22783, 22782, 6117 }, { 10220, 10219, 7320, 7302, 7301, 7300, 168 } } },
    { key = "poisons", name = "Poisons", class = "ROGUE", weapons = { 16, 17 }, spells = { 2842 },
        items = D.POISON_ITEMS },
    { key = "battleShout", name = "Battle Shout", class = "WARRIOR", seconds = "battleShoutSeconds",
        spells = { 25289, 11551, 11550, 11549, 6192, 5242, 6673 } },
    { key = "innerFire", name = "Inner Fire", class = "PRIEST",
        spells = { 10952, 10951, 1006, 602, 7128, 588 } },
    { key = "shadowform", name = "Shadowform", class = "PRIEST", toggle = true, spells = { 15473 } },
    { key = "aspect", name = "Aspect", class = "HUNTER", own = true, toggle = true,
        help = "Any aspect you cast yourself; another hunter's Pack or Wild does not count.",
        spells = { 25296, 14322, 14321, 14320, 14319, 14318, 13165, 13163, 5118, 13159,
            1299447, 1299446, 1299445, 13161, 20190, 20043 } },
    { key = "trueshot", name = "Trueshot Aura", class = "HUNTER", toggle = true,
        spells = { 20906, 20905, 19506, 1299348, 1299346 } },
    { key = "huntersMark", name = "Hunter's Mark on Elites", class = "HUNTER", target = true,
        help = "A hostile elite, rare elite or boss targeted out of combat without Hunter's Mark.",
        spells = { 14325, 14324, 14323, 1130 } },
    { key = "feedPet", name = "Feed Pet", class = "HUNTER", pet = true, off = true,
        help = "Reminds you while your pet is not happy. A click feeds it the first food from your Pet Food list "
            .. "in your bags; hover it to pick another, or drop a food on it to add that one first.",
        spells = { 6991 } },
    { key = "thorns", name = "Thorns", class = "DRUID", others = true, spells = { 9910, 9756, 8914, 1075, 782, 467 } },
    { key = "righteousFury", name = "Righteous Fury", class = "PALADIN", tankTalent = 20127, off = true,
        help = "Only with Redoubt learned, or while you are your group's tank.",
        spells = { 25780 } },
    { key = "paladinAura", name = "Paladin Aura", class = "PALADIN", own = true, off = true,
        help = "Any aura you cast yourself; a click casts the one you last had up.",
        spells = { 10293, 10292, 1032, 10291, 643, 10290, 465, 10301, 10300, 10299, 10298, 7294, 19746,
            19896, 19895, 19876, 19898, 19897, 19888, 19900, 19899, 19891, 20218 },
        lines = { { 10293, 10292, 1032, 10291, 643, 10290, 465 }, { 10301, 10300, 10299, 10298, 7294 }, { 19746 },
            { 19896, 19895, 19876 }, { 19898, 19897, 19888 }, { 19900, 19899, 19891 }, { 20218 } } },
    { key = "imbue", name = "Weapon Imbue", class = "SHAMAN", weapons = { 16 },
        spells = { 16362, 10486, 8235, 8232, 16342, 16341, 16339, 8030, 8027, 8024,
            16356, 16355, 10456, 8038, 8033, 16316, 16315, 16314, 10399, 8019, 8018, 8017 } },
    { key = "shield", name = "Lightning or Water Shield", class = "SHAMAN",
        spells = { 408510, 10432, 10431, 8134, 945, 905, 325, 324 } },
}
