-- Builds.lua: talent builds: Naowh's and the ones saved or imported, editing them, sharing them, following one.
local ns = _G.NaowhForever

local Training = ns.Training
local C = Training.C
local Account = Training.Account
local CharKey = Training.CharKey
local Characters = Training.Characters
local Changed = Training.Changed

local BUILD_PREFIX = "!NFB1!"
local MAX_POINTS = C.MAX_POINTS
local LEVEL, SPELL = C.ENTRY_LEVEL, C.ENTRY_SPELL
local PRIMARY_SPEC, SECONDARY_SPEC = 1, 2
local MAX_SKIPS = 1000
local ROW_POINTS = 5
local NODE_SPELL, NODE_RANKS, NODE_ROW, NODE_COLUMN, NODE_NEEDS = C.NODE_SPELL, C.NODE_RANKS, C.NODE_ROW, C.NODE_COLUMN, 6
local DECODE_LIMITS = { maxChars = 100000, maxBytes = 1048576, maxDepth = 8, maxValues = 20000 }
local BUILD_VERSION = 1
local PASTE_MAX = 4000
local NAOWH_KEY = "naowh"
local TEXT_NOT_IN_TREE = ns.L("That talent is not in this class's tree.")
local TEXT_ALL_SPENT = ns.L("All %d points are spent.")
local TEXT_FULL_RANK = ns.L("Already at full rank.")
local TEXT_NEEDS_FULL = ns.L("Needs %s at full rank first.")
local TEXT_TALENT_ABOVE = ns.L("the talent above it")
local TEXT_NEEDS_POINTS = ns.L("Needs %d points in %s first.")
local TEXT_NO_POINTS_YET = "No points yet"
local TEXT_NOT_A_BUILD = ns.L("That is not a Naowh Forever talent build.")
local TEXT_PASTE = ns.L("Paste a Naowh Forever talent build")
local TEXT_ADD = ns.L("Add the %s build %s (%d points)?")
local TEXT_IMPORTED = ns.L("Imported %s.")
local TEXT_IMPORTED_BUILD, TEXT_IMPORTED_SPEC = ns.L("Imported Build"), ns.L("Imported")
local TEXT_NO_TALENTS = ns.L("You have no talent points spent to save.")
local TEXT_MY_TALENTS, TEXT_YOUR_TALENTS = ns.L("My Talents"), ns.L("Your talents")
local TEXT_NEW_BUILD = ns.L("New Build")
local TEXT_LATER_NEEDS = ns.L("A later point needs it. ")
local TEXT_NOTHING_TO_GIVE = ns.L("No points in it to give back.")
local TEXT_LEARNED = ns.L("Learned %d talent %s from %s.")
local TEXT_POINT, TEXT_POINTS = ns.L("point"), ns.L("points")
local TEXT_RESET_ASK = ns.L("Your talent points were refunded. Learn %s again?")
local TEXT_LEARN_AGAIN, TEXT_STOP_FOLLOW = ns.L("Learn Again"), ns.L("Stop Following")

local learning = false
local resetPrompt
local pruned = {}
local pendingFollow = {}
local MainSpec

local function Saved(classID)
    local all = Account("trainingBuilds")
    local list = all[classID] or {}
    all[classID] = list
    local tree = ns.TrainingBuilds[classID]
    if tree and not pruned[classID] then
        pruned[classID] = true
        for _, build in ipairs(list) do
            local made = build.rev or 0
            if made < tree.rev then
                local points, kept = build.points, {}
                for _, node in ipairs(points) do
                    if tree.talents[node] and (tree.replaced[node] or 0) <= made then
                        kept[#kept + 1] = node
                        if Training.CheckBuild(tree, kept) then kept[#kept] = nil end
                    end
                end
                if #kept < #points then
                    wipe(points)
                    for i, node in ipairs(kept) do points[i] = node end
                    build.spec = MainSpec(tree, points)
                end
                build.rev = tree.rev
            end
        end
    end
    return list
end

function Training.Builds(classID)
    local list = {}
    for _, build in ipairs(ns.TrainingBuilds[classID] or {}) do list[#list + 1] = build end
    for _, build in ipairs(Saved(classID)) do list[#list + 1] = build end
    return list
end

function Training.Ranks(talents, withUnapplied, into)
    local config = C_ClassTalents.GetActiveConfigID()
    if not config then return nil end
    local ranks = into or {}
    wipe(ranks)
    for node in pairs(talents) do
        local info = C_Traits.GetNodeInfo(config, node)
        if withUnapplied then
            ranks[node] = info.currentRank
        else
            ranks[node] = info.activeRank
        end
    end
    return ranks
end

function Training.Spent(ranks)
    local total = 0
    for _, rank in pairs(ranks) do total = total + rank end
    return total
end

function Training.TalentEntry(classID, node)
    local _, _, myClass = UnitClass("player")
    local config = classID == myClass and C_ClassTalents.GetActiveConfigID()
    if not config then return nil end
    return C_Traits.GetNodeInfo(config, node).entryIDs[1]
end

function Training.SkipGroups(classID)
    local groups, byName = {}, {}
    for _, entry in ipairs(ns.TrainingData[classID] or {}) do
        local name = not entry.quest and C_Spell.GetSpellName(entry[SPELL])
        if name then
            local group = byName[name]
            if not group then
                group = { name = name, spells = {}, levels = {} }
                byName[name] = group
                groups[#groups + 1] = group
            end
            group.spells[#group.spells + 1] = entry[SPELL]
            group.levels[#group.levels + 1] = entry[LEVEL]
        end
    end
    return groups
end

function Training.IsSkipping(build, group, rank)
    local skip = build.skip or {}
    for i, spell in ipairs(group.spells) do
        if (not rank or i == rank) and not skip[spell] then return false end
    end
    return true
end

function Training.ToggleSkip(build, group, rank)
    local on = not Training.IsSkipping(build, group, rank)
    build.skip = build.skip or {}
    for i, spell in ipairs(group.spells) do
        if not rank or i == rank then build.skip[spell] = on or nil end
    end
    if next(build.skip) == nil then build.skip = nil end
    Changed()
end

function Training.SkipAll(classID, build, on)
    build.skip = on and {} or nil
    for _, group in ipairs(Training.SkipGroups(classID)) do
        for _, spell in ipairs(on and group.spells or {}) do build.skip[spell] = true end
    end
    if build.skip and next(build.skip) == nil then build.skip = nil end
    Changed()
end

function Training.SkipCount(build)
    local n = 0
    for _ in pairs(build.skip or {}) do n = n + 1 end
    return n
end

function Training.SkipList(build)
    local list = {}
    for spell in pairs(build.skip or {}) do list[#list + 1] = spell end
    table.sort(list)
    return #list > 0 and list or nil
end

function Training.CleanSkips(classID, list)
    if type(list) ~= "table" then return nil end
    local known = {}
    for _, entry in ipairs(ns.TrainingData[classID] or {}) do known[entry[SPELL]] = true end
    local skip = {}
    for i, spell in ipairs(list) do
        if i > MAX_SKIPS then break end
        if known[spell] then skip[spell] = true end
    end
    return next(skip) and skip or nil
end

function Training.CheckBuild(tree, points)
    local count, spent = {}, {}
    for i, node in ipairs(points) do
        local talent = tree.talents[node]
        if not talent then return TEXT_NOT_IN_TREE end
        if i > MAX_POINTS then return TEXT_ALL_SPENT:format(MAX_POINTS) end
        local rank = (count[node] or 0) + 1
        if rank > talent[NODE_RANKS] then return TEXT_FULL_RANK end
        local need = talent[NODE_NEEDS]
        if need and (count[need] or 0) < tree.talents[need][NODE_RANKS] then
            return TEXT_NEEDS_FULL:format(C_Spell.GetSpellName(tree.talents[need][NODE_SPELL]) or TEXT_TALENT_ABOVE)
        end
        local col, row = talent[NODE_COLUMN], talent[NODE_ROW]
        if (spent[col] or 0) < ROW_POINTS * (row - 1) then
            return TEXT_NEEDS_POINTS:format(ROW_POINTS * (row - 1), tree.specs[col])
        end
        count[node], spent[col] = rank, (spent[col] or 0) + 1
    end
end

MainSpec = function(tree, points)
    local spent, best = {}, nil
    for _, node in ipairs(points) do
        local col = tree.talents[node][NODE_COLUMN]
        spent[col] = (spent[col] or 0) + 1
        if not best or spent[col] > spent[best] then best = col end
    end
    return best and tree.specs[best] or TEXT_NO_POINTS_YET
end

local function Codec()
    return LibStub("LibSerialize"), LibStub("LibDeflate")
end

local function BuildName(text, default)
    local name = type(text) == "string" and text:gsub("[|\r\n]", ""):sub(1, C.BUILD_NAME_MAX) or ""
    return name ~= "" and name or default
end
Training.BuildName = BuildName

function Training.ExportBuild(classID, build)
    local LS, LD = Codec()
    return BUILD_PREFIX .. LD:EncodeForPrint(LD:CompressDeflate(LS:Serialize({
        v = BUILD_VERSION, class = classID, name = build.name, spec = build.spec, points = build.points,
        skip = Training.SkipList(build),
    })))
end

local function DecodeBuild(text)
    local body = type(text) == "string" and text:match("^%s*" .. BUILD_PREFIX:gsub("!", "%%!") .. "(%S+)%s*$")
    local data = body and ns.Shared.Decode.String(body, DECODE_LIMITS)
    if not (type(data) == "table" and data.v == BUILD_VERSION and type(data.points) == "table") then return end
    local tree = ns.TrainingBuilds[data.class]
    if not tree then return end
    local points = {}
    for i, node in ipairs(data.points) do
        if i > MAX_POINTS then return end
        points[i] = node
    end
    if #points == 0 or Training.CheckBuild(tree, points) then return end
    return data.class, { name = BuildName(data.name, TEXT_IMPORTED_BUILD),
        spec = BuildName(data.spec, TEXT_IMPORTED_SPEC), points = points, saved = true, rev = tree.rev,
        skip = Training.CleanSkips(data.class, data.skip) }
end

function Training.ImportBuild(text, onAdded)
    local classID, build = DecodeBuild(text)
    if not classID then
        ns.Print(TEXT_NOT_A_BUILD)
        return
    end
    ns.Confirm(TEXT_ADD:format(GetClassInfo(classID), build.name, #build.points), function()
        local saved = Saved(classID)
        saved[#saved + 1] = build
        Changed()
        ns.Print(TEXT_IMPORTED:format(build.name))
        onAdded(classID, #(ns.TrainingBuilds[classID]) + #saved)
    end)
end

function Training.PromptImport(onAdded)
    ns.PromptText(TEXT_PASTE, "", PASTE_MAX, function(text) Training.ImportBuild(text, onAdded) end)
end

local function RowOrder(tree)
    return function(a, b)
        local rowA, rowB = tree.talents[a][NODE_ROW], tree.talents[b][NODE_ROW]
        if rowA ~= rowB then return rowA < rowB end
        return a < b
    end
end

function Training.SaveMyTalents(name)
    local _, _, classID = UnitClass("player")
    local tree = ns.TrainingBuilds[classID]
    local ranks = tree and Training.Ranks(tree.talents)
    if not ranks then return end
    local nodes = {}
    for node in pairs(tree.talents) do nodes[#nodes + 1] = node end
    table.sort(nodes, RowOrder(tree))
    local points = {}
    for _, node in ipairs(nodes) do
        for _ = 1, math.min(ranks[node], tree.talents[node][NODE_RANKS]) do points[#points + 1] = node end
    end
    if #points == 0 then
        ns.Print(TEXT_NO_TALENTS)
        return
    end
    local saved = Saved(classID)
    saved[#saved + 1] = { name = BuildName(name, TEXT_MY_TALENTS), spec = TEXT_YOUR_TALENTS, points = points,
        saved = true, rev = tree.rev }
    Changed()
    return classID, #tree + #saved
end

function Training.NewBuild(classID, name, from)
    local points = {}
    for i, node in ipairs(from and from.points or {}) do points[i] = node end
    local saved = Saved(classID)
    local skip
    for spell in pairs(from and from.skip or {}) do
        skip = skip or {}
        skip[spell] = true
    end
    saved[#saved + 1] = { name = BuildName(name, TEXT_NEW_BUILD), spec = from and from.spec or TEXT_NO_POINTS_YET,
        points = points, saved = true, skip = skip, rev = ns.TrainingBuilds[classID].rev }
    Changed()
    return #(ns.TrainingBuilds[classID]) + #saved
end

function Training.RenameBuild(build, name)
    if not build or not build.saved then return end
    build.name = BuildName(name, build.name)
    Changed()
end

function Training.AddPoint(tree, build, node)
    local points = build.points
    points[#points + 1] = node
    local why = Training.CheckBuild(tree, points)
    if why then
        points[#points] = nil
        return why
    end
    build.spec = MainSpec(tree, points)
    Changed()
end

function Training.RemovePoint(tree, build, node)
    local points = build.points
    for i = #points, 1, -1 do
        if points[i] == node then
            table.remove(points, i)
            local why = Training.CheckBuild(tree, points)
            if why then
                table.insert(points, i, node)
                return TEXT_LATER_NEEDS .. why
            end
            build.spec = MainSpec(tree, points)
            Changed()
            return
        end
    end
    return TEXT_NOTHING_TO_GIVE
end

function Training.UndoPoint(tree, build)
    build.points[#build.points] = nil
    build.spec = MainSpec(tree, build.points)
    Changed()
end

function Training.ClearPoints(build)
    wipe(build.points)
    build.spec = TEXT_NO_POINTS_YET
    Changed()
end

function Training.LearnBuild(classID, build)
    local _, _, myClass = UnitClass("player")
    local tree = ns.TrainingBuilds[classID]
    local config = C_ClassTalents.GetActiveConfigID()
    if learning or classID ~= myClass or InCombatLockdown() or not (tree and config) then return 0 end
    local ranks, count, bought = Training.Ranks(tree.talents), {}, 0
    learning = true
    for _, node in ipairs(build.points) do
        count[node] = (count[node] or 0) + 1
        if ranks[node] < count[node] then
            if not C_Traits.PurchaseRank(config, node) then break end
            bought = bought + 1
        end
    end
    if bought > 0 then C_Traits.CommitConfig(config) end
    learning = false
    return bought
end

local function BuildKey(classID, build)
    if build.saved then
        if not build.id then
            local serial = Account("trainingBuildSerial")
            serial.n = (serial.n or 0) + 1
            build.id = serial.n
        end
        return build.id
    end
    for i, b in ipairs(ns.TrainingBuilds[classID] or {}) do
        if b == build then return NAOWH_KEY .. i end
    end
end
Training.BuildKey = BuildKey

local function FollowSlot()
    local group = C_SpecializationInfo.GetActiveSpecGroup()
    if group ~= PRIMARY_SPEC and group ~= SECONDARY_SPEC then return nil end

    local guid = UnitGUID("player")
    if not guid then return pendingFollow, group, group end
    local follows = Characters("trainingFollow")
    if group == SECONDARY_SPEC then return follows, guid .. ":" .. group, group end
    if follows[guid] == nil then
        local legacy = follows[CharKey()]
        local _, _, classID = UnitClass("player")
        follows[guid] = legacy and legacy.class == classID
            and { class = legacy.class, key = legacy.key, spent = legacy.spent } or false
    end
    return follows, guid, group
end

local function FindFollowedBuild(followed)
    if not followed then return nil end
    for _, build in ipairs(Training.Builds(followed.class)) do
        if BuildKey(followed.class, build) == followed.key then return build, followed.class end
    end
end

function Training.Followed()
    local follows, key = FollowSlot()
    return FindFollowedBuild(follows and follows[key])
end

function Training.CancelFollowPrompt()
    local prompt = resetPrompt
    resetPrompt = nil
    if prompt and prompt.dimmer and prompt.dimmer.onClose == prompt.decline then
        prompt.dimmer:Hide()
    end
end

function Training.Follow(classID, build)
    local follows, key = FollowSlot()
    if not follows then return end
    Training.CancelFollowPrompt()
    follows[key] = build and { class = classID, key = BuildKey(classID, build) } or false
    Training.Apply()
    Changed()
end

function Training.LearnedText(bought, name)
    return TEXT_LEARNED:format(bought, bought == 1 and TEXT_POINT or TEXT_POINTS, name)
end

local function LearnAndPrint(classID, build)
    local bought = Training.LearnBuild(classID, build)
    if bought > 0 then ns.Print(Training.LearnedText(bought, build.name)) end
end

local function Spent(classID)
    local ranks = Training.Ranks(ns.TrainingBuilds[classID].talents)
    if not ranks then return nil end
    return Training.Spent(ranks)
end

local function ActiveFollowConfig(group)
    local config = C_ClassTalents.GetActiveConfigID()
    if not config or C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group) ~= config then return nil end
    return config
end

local function AskToLearnAgain(follows, key, followed, config, build, classID)
    local prompt = { followed = followed, config = config }
    local function StillFollowing()
        if resetPrompt ~= prompt then return false end
        resetPrompt = nil
        local activeFollows, activeKey, activeGroup = FollowSlot()
        return activeFollows == follows and activeKey == key and follows[key] == followed
            and ActiveFollowConfig(activeGroup) == config
    end
    local function Accept()
        if not StillFollowing() then return end
        followed.spent = Spent(classID)
        LearnAndPrint(classID, build)
    end
    local function Decline()
        if StillFollowing() then Training.Follow(classID, nil) end
    end

    prompt.decline = Decline
    resetPrompt = prompt
    local _, dimmer = ns.Confirm(TEXT_RESET_ASK:format(build.name), Accept, Decline, TEXT_LEARN_AGAIN, TEXT_STOP_FOLLOW)
    prompt.dimmer = dimmer
end

function Training.LearnFollowed()
    if learning then return end
    local follows, key, group = FollowSlot()
    local followed = follows and follows[key]
    local build, classID = FindFollowedBuild(followed)
    if not build or not ns.TrainingBuilds[classID] then return end
    local config = ActiveFollowConfig(group)
    if not config then return end
    if resetPrompt then
        if resetPrompt.followed == followed and resetPrompt.config == config then return end
        Training.CancelFollowPrompt()
    end

    local now, before = Spent(classID), followed.spent
    if now and before and now < before then
        AskToLearnAgain(follows, key, followed, config, build, classID)
        return
    end
    if now then followed.spent = now end
    LearnAndPrint(classID, build)
end

function Training.DeleteBuild(classID, build)
    local key = BuildKey(classID, build)
    local function ClearFollowers(follows)
        for slot, followed in pairs(follows) do
            if followed and followed.class == classID and followed.key == key then
                if resetPrompt and resetPrompt.followed == followed then Training.CancelFollowPrompt() end
                follows[slot] = false
            end
        end
    end
    local accountFollows = Account("trainingFollow")
    local characterFollows = Characters("trainingFollow")
    ClearFollowers(accountFollows)
    if characterFollows ~= accountFollows then ClearFollowers(characterFollows) end
    ClearFollowers(pendingFollow)
    local saved = Saved(classID)
    for i, b in ipairs(saved) do
        if b == build then
            table.remove(saved, i)
            break
        end
    end
    Changed()
end
