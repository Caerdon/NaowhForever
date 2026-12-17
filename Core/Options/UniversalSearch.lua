-- UniversalSearch.lua: search on submission, with separate limits for each source.
local ns = _G.NaowhForever
local P = ns.Planning
local LIMIT, MAX_QUERY = 8, 80
local EMPTY = {}
local query = ""

P.windows = {
    { name = "Checklist", open = "OpenChecklist", navIcon = "checklist", cmd = "checklist",
        subtitle = "Track daily quests, weekly lockouts and supplies." },
    { name = "Session Summary", open = "OpenSessionSummary", navIcon = "coins", cmd = "session",
        subtitle = "Review gold, XP, reputation and loot." },
    { name = "Material Finder", open = "OpenMaterials", navIcon = "search", cmd = "materials",
        subtitle = "Search saved inventories across characters." },
    { name = "Combat Prep", open = "OpenCombatPrep", navIcon = "shield", cmd = "combatprep",
        subtitle = "Review raid checks, group tools and HUD positions." },
    { name = "What Should I Do Next?", open = "OpenNextActivity", navIcon = "compass", cmd = "next",
        subtitle = "Find your next upgrade or unlock." },
    { name = "Upgrade Roadmap", open = "OpenRoadmap", navIcon = "map", cmd = "roadmap",
        subtitle = "Find upgrades by source and check requirements." },
    { name = "Reputation Planner", open = "OpenReputationPlanner", navIcon = "group", cmd = "rep",
        subtitle = "Check faction rewards and remaining reputation." },
    { name = "Attunement Tracker", open = "OpenAttunementPlanner", navIcon = "checklist", cmd = "attune",
        subtitle = "Find the next quest for each key or raid." },
    { name = "Gear Gap Analysis", open = "OpenGearGaps", navIcon = "shield", cmd = "gaps",
        subtitle = "Compare your equipment with your largest potential gains." },
    { name = "Universal Search", open = "OpenUniversalSearch", navIcon = "search", cmd = "search",
        subtitle = "Find settings, windows, dungeon loot, bosses and recipes." },
    { name = "Character Command Center", open = "OpenCommandCenter", navIcon = "shield", cmd = "center",
        subtitle = "Review your equipment, professions and reputation." },
    { name = "Dungeon Optimizer", open = "OpenDungeonOptimizer", navIcon = "map", cmd = "optimize",
        subtitle = "Compare eligible dungeons by potential upgrades." },
    { name = "Weekly Reset Planner", open = "OpenWeeklyPlanner", navIcon = "notes", cmd = "weekly",
        subtitle = "See lockouts, crafts and watched reputations across characters." },
    { name = "Gold Dashboard", open = "OpenGoldDashboard", navIcon = "coins", cmd = "gold",
        subtitle = "Review gold, ledger activity and farming rates." },
    { name = "Account Analytics", open = "OpenAccountAnalytics", navIcon = "group", cmd = "analytics",
        subtitle = "Compare wealth, gear, lockouts and crafts." },
    { name = "Experience Editor", open = "OpenExperienceEditor", navIcon = "settings", cmd = "experience",
        subtitle = "Customize Home, notifications, tooltips, motion and colors." },
}

function ns.OpenExperienceEditor() ns.OpenOptionsWindow("Settings") end

function P.Command(cmd, arg)
    for _, mod in ipairs(P.windows) do
        if cmd == mod.cmd then
            local open = ns[mod.open]
            if not open then return end
            if cmd == "search" or cmd == "materials" then open(arg) else open() end
            return true
        end
    end
end

local function Go(entry)
    if InCombatLockdown() then return end
    P.CloseResults()
    if entry.page then
        ns.OpenOptionsWindow(entry.page)
        ns.UI.GoToSetting(entry.page, entry.label, entry.card, entry.inGroup)
    elseif entry.boss and ns.Journal and ns.Journal.OpenBossPage then
        ns.Journal.OpenBossPage(entry.dungeon, entry.boss)
    elseif entry.dungeon then
        if ns.OpenJournalWindow then ns.OpenJournalWindow(entry.dungeon, nil, nil, entry.item) end
    elseif entry.kind then
        ns.ShowCopyCard(entry.kind, ns.L(entry.kind == "spell" and "Spell ID" or "Item ID"), entry.id, entry.name, "id")
    elseif entry.open then
        P.OpenWindow(entry)
    end
end

function P.Find(text)
    local needle = ns.Lower(text)
    local id = tonumber(needle)
    local results, counts, seen = {}, {}, {}
    local function Add(group, name, target, detail)
        local n = counts[group] or 0
        if n >= LIMIT then return end
        local key = group .. "\031" .. (target.id and tostring(target.id) or name .. "\031" .. (detail or ""))
        if seen[key] then return end
        seen[key], counts[group] = true, n + 1
        results[#results + 1] = { group = group, name = name, target = target, detail = detail, order = n }
        return results[#results]
    end
    local function Matches(name)
        return name and ns.Lower(name):find(needle, 1, true)
    end
    local function Windows(mods)
        for _, mod in ipairs(mods) do
            local name = ns.L(mod.label or mod.name)
            if ns[mod.open] and (Matches(name) or Matches(mod.name)) then Add("Windows", name, mod) end
        end
    end
    Windows(P.launchers or P.windows)
    Windows(ns.Options.Windows())
    local search = ns.UI.Search
    for _, t in ipairs(search.Find(search.Collect(), text)) do
        Add("Settings", ns.L(t.label or t.tag), t, t.trail or t.tag)
        if counts.Settings == LIMIT then break end
    end
    local j = ns.Journal
    local items = {}
    local function Item(item, d)
        local hit = items[item]
        if hit and hit ~= true and d and not hit.target.dungeon then
            hit.target.dungeon, hit.detail = d, d.name
        end
        if hit or counts.Items == LIMIT then return end
        local exact = item == id
        items[item] = true
        if item ~= id and not C_Item.IsItemDataCachedByID(item) then return end
        local name = C_Item.GetItemNameByID(item)
        if exact or Matches(name) then
            name = name or tostring(item)
            items[item] = Add("Items", name, { kind = "item", item = item, id = item, dungeon = d, name = name }, d and d.name)
        end
    end
    -- Reserve the first item slot for an exact ID, retaining the journal destination.
    local exactID = id and id > 0 and id < 2147483648 and id == math.floor(id)
    if exactID and (C_Item.GetItemNameByID(id) or (C_Item.DoesItemExistByID and C_Item.DoesItemExistByID(id))) then
        Item(id)
    end
    if j and j.Settings.Get("enabled") then
        for _, d in ipairs(j.Dungeons()) do
            if Matches(d.name) then Add("Dungeons", d.name, { dungeon = d }) end
            for _, wing in ipairs(d.wings) do
                for _, boss in ipairs(wing.bosses) do
                    if Matches(boss.name) then Add("Bosses", boss.name, { dungeon = d, boss = boss }, d.name) end
                    for _, item in ipairs(boss.loot or EMPTY) do Item(item, d) end
                end
            end
        end
    end
    if C_Container then
        for bag = BACKPACK_CONTAINER, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local item = C_Container.GetContainerItemID(bag, slot)
                if not issecretvalue(item) and item then Item(item) end
            end
        end
    end
    local prof = ns.Professions
    if prof and prof.On() and prof.Learnable and ns.RecipeData then
        for _, line in pairs(ns.RecipeData) do
            for _, r in ipairs(line.recipes) do
                if r.item then Item(r.item) end
                if counts.Recipes ~= LIMIT then
                    local name = prof.Learnable.Name(r)
                    if name and (id == r.spell or Matches(name)) then
                        local mats = prof.RecipeReagents and prof.RecipeReagents[r.spell]
                        local ingredients = {}
                        for i = 1, #(mats or EMPTY), 2 do
                            ingredients[#ingredients + 1] = ("%d x %s"):format(mats[i + 1], ns.Shared.Items.Name(mats[i]))
                        end
                        Add("Recipes", name, { kind = "spell", name = name, id = r.spell }, table.concat(ingredients, ", "))
                    end
                end
            end
        end
    end
    local bis = P.Bis()
    if bis then for _, item in pairs(bis.Lists.List().slots) do Item(item) end end
    table.sort(results, function(a, b)
        if a.group ~= b.group then return a.group < b.group end
        return a.order < b.order
    end)
    return results
end

local function Draw(view)
    local hits = P.Find(query)
    view:Note(ns.L("Results for %s. Up to eight per category. Item names use cached data."):format(query))
    for _, hit in ipairs(hits) do
        local label = hit.target.kind and not hit.target.dungeon and "Copy ID" or hit.group
        if hit.group == "Items" then
            view:SectionLink(hit.name, label, Go, hit.target, "Find in bags", function(target)
                ns.OpenMaterials(target.name)
            end)
        else view:SectionLink(hit.name, label, Go, hit.target) end
        if hit.detail and hit.detail ~= "" then view:Note(hit.detail) end
    end
    if #hits == 0 then view:Note("No matches. Try an item ID or enable the relevant module.") end
end

function ns.OpenUniversalSearch(text)
    if InCombatLockdown() then return end
    if not text or text == "" then
        ns.PromptText("Universal Search", query, MAX_QUERY, ns.OpenUniversalSearch, "Search")
    else
        query = text:sub(1, MAX_QUERY)
        P.Results(Draw)
    end
end
