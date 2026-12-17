-- Progression.lua: build a fresh plan only when a report is opened or refreshed.
local ns = _G.NaowhForever
local P = ns.Planning
local EMPTY = {}
local ORDER = { "Dungeons", "Raids", "Crafting", "Quests", "Vendors", "World drops", "Other sources" }
local COLORS = {
    done = { r = 0.4, g = 0.89, b = 0.78 }, open = "accentSoft",
    missing = { r = 0.96, g = 0.78, b = 0.51 }, locked = { r = 1, g = 0.54, b = 0.48 },
}

local function Status(state, text)
    return ns.Color(COLORS[state], text)
end

P.Status = Status

local function ChainList()
    local a = ns.Discovery and ns.Discovery.Attune
    local chains = {}
    if not a or not ns.Attunements or not ns.Completo or not ns.Completo.Quests then return chains end
    for _, entry in ipairs(ns.Attunements.list) do
        if not entry.class then
            local total = #a.Steps(entry)
            if total > 0 and not (entry.raid and a.Unavailable(entry)) then
                local done = a.Finished(entry)
                local quest = not done and a.Next(entry)
                chains[#chains + 1] = { name = entry.dungeon, raid = entry.raid, total = total, done = done,
                    have = done and total or a.At(entry) - 1, quest = quest }
            end
        end
    end
    return chains
end

P.Chains = ChainList

local function Discovery()
    if ns.OpenDiscoveryWindow then ns.OpenDiscoveryWindow("attune") end
end

local function Chain(view, chain)
    local a = ns.Discovery and ns.Discovery.Attune
    local id = chain.quest
    if id and ns.Completo and ns.Completo.Quests.Spot(id) then
        view:SectionLink(chain.name, "Waypoint", a.Waypoint, id)
    else
        view:SectionLink(chain.name, "Discovery", Discovery)
    end
    local label = chain.done and Status("done", ns.L("Complete")) or id and Status("open", ns.L("Next quest"))
        or Status("locked", ns.L("Check prerequisites in Discovery"))
    view:Add("progress", ("%s    %d/%d"):format(label, chain.have, chain.total), chain.have, chain.total)
    if id then
        view:Note(a.Name(id) or ns.L("Quest %d"):format(id))
        local where, note = a.Where(id), a.Note(id)
        if where and where ~= "" then view:Note(where) end
        if note then view:Note(note) end
    end
end

local function Attunements(view)
    local chains = ChainList()
    if #chains == 0 then return view:Note("Enable Discovery and its quest data to see attunements.") end
    for _, state in ipairs({ "next", "later", "done" }) do
        for _, chain in ipairs(chains) do
            if state == (chain.done and "done" or chain.quest and "next" or "later") then Chain(view, chain) end
        end
    end
end

local function Factions(wanted)
    local j = ns.Journal
    local groups, rewards = {}, {}
    if not j or not j.Reputation or not j.Settings.Get("enabled") then return groups, rewards end
    local rep, side = j.Reputation, UnitFactionGroup("player")
    for _, tab in ipairs({ "reputation", "pvp" }) do
        for _, f in ipairs(j.Factions(tab)) do
            if not f.rank and (not f.side or f.side == side) and f.id then
                local reaction, value, span = rep.Standing(f)
                local group = { faction = f, reaction = reaction, value = value, span = span, targets = {} }
                groups[#groups + 1] = group
                for _, tier in ipairs(f.tiers) do
                    if tier.standing then
                        for _, id in ipairs(tier.items) do
                            if wanted[id] and not rewards[id] then
                                rewards[id] = { group = group, standing = tier.standing }
                            end
                        end
                    end
                end
            end
        end
    end
    return groups, rewards
end

local function Source(b, row)
    local kind, target = b.Sources.Of(row.id)
    row.kind, row.target = kind, target
    local place = b.Rankings.Place(row.source)
    if row.dungeon then return row.dungeon.raid and "Raids" or "Dungeons" end
    if row.reward or kind == "faction" or kind == "npc" and target.sells then return "Vendors" end
    if kind == "quest" or place:match("^Quest") then
        if kind == "quest" then row.quest = target end
        return "Quests"
    end
    if kind == "recipe" or place == "Crafted" or ns.BiSCrafts and ns.BiSCrafts[row.id] then return "Crafting" end
    if place == "World drop" or ns.BiSWorldDrops and ns.BiSWorldDrops[row.id] then return "World drops" end
    return "Other sources"
end

local function Plan(view, includeChains)
    local b = P.Bis()
    local list = b and b.Lists.List()
    local wanted = {}
    for _, id in pairs(list and list.slots or EMPTY) do
        wanted[id] = true
        if not ns.Shared.Items.Refused(id) and not C_Item.IsItemDataCachedByID(id) then
            view.waiting, view.waitingFor[id] = true, true
            C_Item.RequestLoadItemDataByID(id)
        end
    end
    local groups, rewards = Factions(wanted)
    if not b then return {}, groups end
    local rows = b.PlanUpgrades(list, 1, false)
    local q = ns.Completo and ns.Completo.Quests
    local refreshed = false
    local locked, gates = {}, {}
    local chains = includeChains and ChainList() or EMPTY
    for _, chain in ipairs(chains) do
        if chain.raid and not chain.done then gates[chain.name] = chain end
    end
    for _, c in ipairs(P.Characters()) do
        if c.guid == UnitGUID("player") then
            for _, lock in ipairs(c.locks or EMPTY) do
                if lock.expires > time() then locked[lock.name] = lock end
            end
        end
    end
    for _, row in ipairs(rows) do
        row.reward = rewards[row.id]
        row.group = Source(b, row)
        if row.quest and q and q.Listed(row.quest) then
            if not refreshed then q.Refresh(); refreshed = true end
            local state = q.State(row.quest)
            local repeatable = state == "done" and q.Repeatable(row.quest)
            row.questComplete = state == "done" and not repeatable
            row.questBlocked = not q.Mine(row.quest) or (state ~= "open" and state ~= "log"
                and not repeatable)
            if not row.questBlocked and q.Spot(row.quest) then row.waypoint = q.Waypoint end
        elseif row.quest and C_QuestLog.IsQuestFlaggedCompleted(row.quest) then
            row.questBlocked = true
        end
        row.gate = row.dungeon and gates[row.dungeon.name]
        row.lock = row.dungeon and (locked[row.dungeon.name] or locked[ns.L(row.dungeon.name)])
        if row.reward then
            local rep = ns.Journal and ns.Journal.Reputation
            local g, standing = row.reward.group, row.reward.standing
            g.targets[#g.targets + 1] = row
            row.remaining, row.exact = rep.ToGo(standing, g.reaction, g.value, g.span)
            local vendor = rep.Quartermaster and rep.Quartermaster(g.faction) or g.faction.quartermaster
            row.vendor = vendor
            row.vendorPrice = rep.Price and rep.Price(g.faction, row.id)
            row.source = g.faction.name .. "    " .. rep.Label(standing)
            if vendor and vendor.name then row.source = row.source .. "    " .. vendor.name end
        end
    end
    return rows, groups, chains
end

local function OpenFaction(f)
    if ns.OpenJournalWindow then ns.OpenJournalWindow(f) end
end

local function Action(row)
    local b = P.Bis()
    if row.owned and not row.comparing then
        return "Compare", function() ns.OpenGearGaps(row.slot) end
    end
    local vendor = row.vendor
    if vendor and vendor.map and vendor.x and vendor.y and ns.PlaceWaypoint then
        return "Visit Vendor", function() ns.PlaceWaypoint(vendor.name or row.reward.group.faction.name, vendor.map, vendor.x, vendor.y) end
    end
    local function Go(id)
        if row.reward and ns.OpenJournalWindow then
            ns.OpenJournalWindow(row.reward.group.faction, nil, nil, id)
        elseif row.waypoint then
            row.waypoint(row.quest)
        else
            if row.kind == "quest" and b.On() and ns.OpenBisWindow then ns.OpenBisWindow() end
            b.Sources.Go(id)
        end
    end
    if row.reward or row.kind == "faction" then return "View Rewards", Go end
    if row.waypoint or row.kind == "npc" then return "Set Waypoint", Go end
    if row.kind == "recipe" then
        if C_TradeSkillUI and not C_TradeSkillUI.IsRecipeProfessionLearned(row.target) then return "Copy recipe link", Go end
        return "View Recipe", Go
    end
    if row.kind == "quest" then return "View Quest", Go end
    if row.kind == "dungeon" then return "Dungeon Journal", Go end
    if row.kind == "zone" then return "Show Map", Go end
    return "Item Link", Go
end

local function State(row)
    local state = Status("open", ns.L(row.group))
    if row.required then
        state = (row.owned and Status("done", ns.L("Owned")) .. "    " or "")
            .. Status("locked", ns.L("Requires level %d"):format(row.required))
    elseif row.owned then state = Status("done", ns.L("Already owned"))
    elseif row.questComplete then state = Status("done", ns.L("Quest completed"))
    elseif row.questBlocked then state = Status("locked", ns.L("Check quest prerequisites"))
    elseif row.lock then state = Status("locked", ns.L("Saved instance"))
    elseif row.gate then state = Status("locked", ns.L("Check attunement"))
    elseif row.reward then
        local rep = ns.Journal and ns.Journal.Reputation
        state = not row.remaining and Status("missing", ns.L("Standing unknown"))
            or row.remaining > 0 and Status("missing", rep.ToGoText(row.remaining, row.exact))
            or Status("done", ns.L("Standing reached"))
    end
    return state
end

local function Item(view, row, detail)
    local label, go = Action(row)
    local state = State(row)
    local item = view:Add("item", row.id, ns.Shared.Items.SlotName(row.slot) .. "    " .. (detail or state), ("+%.2f%%"):format(row.gain),
        nil, nil, label, go, label)
    if item then item:SetScript("OnClick", function(self) self.onTag(self.itemID) end) end
    if not detail then view:Note(row.source) end
end

P.ProgressionPlan, P.ProgressionItem = Plan, Item

local function Empty(view)
    if view.waiting then return view:Note("Loading item details...") end
    if not P.Bis() then
        return view:SectionLink("Enable BiS List", "Settings", function() ns.OpenOptionsWindow("Character & Gear > BiS List") end)
    end
    view:SectionLink("No positive upgrades found", "BiS List", function() if ns.OpenBisWindow then ns.OpenBisWindow() end end)
    view:Note("Check the active list and stat weights for your specialization.")
end

local function Price(row)
    if row.vendorPrice and row.vendorPrice > 0 then
        return ns.L("Vendor price %s"):format(ns.Shared.Parts.Coins(row.vendorPrice))
    end
    local p = ns.Professions
    if row.kind ~= "recipe" or not p or not p.On() or not p.Prices then return end
    local mats = p.RecipeReagents[row.target]
    if not mats or #mats == 0 then return end
    local total = 0
    for i = 1, #mats, 2 do
        local price = p.Prices.BuyPrice(mats[i])
        if not price or price <= 0 then return end
        total = total + price * mats[i + 1]
    end
    return ns.L("Estimated materials %s"):format(ns.Shared.Parts.Coins(math.ceil(total / (mats.made or 1))))
end

local function Click(card)
    card.go(card.itemID)
end

local function Enter(card)
    card.hover:Show()
    if ns.Shared.Parts.Tip(card, "ANCHOR_RIGHT") then
        GameTooltip:SetItemByID(card.itemID)
        GameTooltip:Show()
    end
end

local function Leave(card)
    card.hover:Hide()
    if GameTooltip:GetOwner() == card then GameTooltip:Hide() end
end

local function NewCard(view, featured)
    local card = CreateFrame("Button", nil, view)
    local parts, theme = ns.Shared.Parts, ns.THEME
    local iconSize = featured and 52 or 38
    card.featured = featured
    card.shade = parts.Band(card, nil, theme.accent, 0.1)
    card.hover = ns.Solid(card, "BACKGROUND", theme.accentSoft, 0.12)
    card.hover:SetAllPoints()
    local icon = parts.ItemIcon(card, iconSize)
    icon:SetPoint("LEFT", 10, 0)
    card.icon = icon.texture
    local function Line(size, offset, color)
        local line = ns.Font(card, size, nil, color)
        line:SetPoint("TOPLEFT", iconSize + 22, -offset)
        line:SetPoint("RIGHT", -166, 0)
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        return line
    end
    card.name = Line(featured and 18 or 14, 9, theme.fg)
    card.meta = Line(12, featured and 34 or 28, theme.fg)
    card.source = Line(12, featured and 53 or 45, theme.muted)
    card.source:SetWordWrap(true)
    card.gain = ns.Font(card, featured and 23 or 16, nil, theme.accentSoft, true)
    card.gain:SetPoint("TOPRIGHT", -14, -8)
    card.action = ns.Button(card, "", 140, 24, function() Click(card) end)
    card.action:SetPoint("BOTTOMRIGHT", -12, 8)
    if featured then ns.PrimaryButton(card.action) end
    card:SetScript("OnClick", Click)
    card:SetScript("OnEnter", Enter)
    card:SetScript("OnLeave", Leave)
    return card
end

local function PaintCard(card, row, meta, source, label, go, best, stripe)
    local items, parts = ns.Shared.Items, ns.Shared.Parts
    card.itemID, card.go = row.id, go
    card.icon:SetTexture(C_Item.GetItemIconByID(row.id))
    local color = items.QualityColor(row.id) or ns.THEME.fg
    card.name:SetTextColor(color.r, color.g, color.b)
    card.name:SetText(items.Name(row.id))
    card.meta:SetText(meta)
    card.source:SetText(source)
    card.gain:SetText(("+%.2f%%"):format(row.gain))
    local tint = best and parts.IconColor("trophy") or ns.THEME.accentSoft
    card.gain:SetTextColor(tint.r, tint.g, tint.b)
    parts.Tint(card.shade, tint, card.featured and 0.20 or stripe and 0.10 or 0.04, 0.01)
    ns.SetButtonText(card.action, label)
    return math.max(card.featured and 88 or 68, (card.featured and 63 or 55) + math.ceil(card.source:GetStringHeight()))
end

local function Card(view, row, best, stripe)
    local label, go = Action(row)
    local meta = ns.Shared.Items.SlotName(row.slot) .. "    " .. State(row)
    if best then meta = Status("missing", ns.L("Best gain")) .. "    " .. meta end
    local cost = Price(row)
    view:Add("upgrade", row, meta, cost and row.source .. "    " .. cost or row.source, label, go, best, stripe)
    view:Space(4)
end

local SIZE = { width = 686, height = 610 }
local nextOptions = { size = SIZE, card = { New = function(view) return NewCard(view, true) end, Set = PaintCard } }
local roadmap = { size = SIZE, card = { New = NewCard, Set = PaintCard },
    filters = { "All", "Available", "Locked", "Owned" }, selected = "All" }
local collapsed, showCompleted = {}, false

local function Category(row)
    if row.owned then return "Owned" end
    if row.required or row.questBlocked or row.questComplete or row.lock or row.gate
        or row.reward and row.remaining ~= 0 then return "Locked" end
    return "Available"
end

local function ToggleGroup(view, group)
    return function()
        collapsed[group] = not collapsed[group]
        view:Redraw()
    end
end

local function Roadmap(view)
    local rows = Plan(view, true)
    if #rows == 0 then return Empty(view) end
    local groups, completed, shown = {}, 0, 0
    for _, row in ipairs(rows) do
        local retired = row.questComplete and not row.owned
        if retired then completed = completed + 1 end
        if (not retired or showCompleted) and (roadmap.selected == "All" or Category(row) == roadmap.selected) then
            local group = groups[row.group] or {}
            group[#group + 1] = row
            groups[row.group] = group
            shown = shown + 1
        end
    end
    if shown == 0 then view:Note("No matching upgrades. Try All or review completed quests.") end
    for _, group in ipairs(ORDER) do
        local list = groups[group]
        if list then
            view:SectionToggle(group, #list, not collapsed[group], ToggleGroup(view, group))
            if not collapsed[group] then
                for index, row in ipairs(list) do Card(view, row, index == 1, index % 2 == 1) end
            end
        end
    end
    if completed > 0 and (roadmap.selected == "All" or roadmap.selected == "Locked") then
        view:SectionLink(ns.L("Completed quest rewards (%d)"):format(completed), showCompleted and "Hide" or "Show", function()
            showCompleted = not showCompleted
            view:Redraw()
        end)
    end
end

local selectedSlot
local function Gaps(view)
    local rows = Plan(view)
    if #rows == 0 then return Empty(view) end
    if selectedSlot then
        for i, row in ipairs(rows) do
            if row.slot == selectedSlot then table.insert(rows, 1, table.remove(rows, i)); break end
        end
        view:Note("Selected slot first. Hover each item to compare its stats.")
    else view:Note("Largest weighted gear gains first. Hover each item to compare its stats.") end
    for _, row in ipairs(rows) do
        view:Section(ns.Shared.Items.SlotName(row.slot))
        row.comparing = true
        local worn = ns.Shared.Items.WornID(row.slot)
        if worn then view:Add("item", worn, ns.L("Equipped"), "") else view:Note("Empty slot") end
        Item(view, row)
    end
end

local function Reputation(view)
    local _, groups = Plan(view)
    if #groups == 0 then
        return view:SectionLink("Enable Dungeon Journal", "Settings", function() ns.OpenOptionsWindow("Dungeons & Groups > Dungeon Journal") end)
    end
    table.sort(groups, function(a, b)
        if #a.targets ~= #b.targets then return #a.targets > #b.targets end
        return a.faction.name < b.faction.name
    end)
    local rep = ns.Journal and ns.Journal.Reputation
    if #groups[1].targets == 0 then view:Note("No faction upgrades on your active list. Open a faction to browse its rewards.") end
    for _, g in ipairs(groups) do
        view:SectionLink(g.faction.name, "Rewards", OpenFaction, g.faction)
        if g.reaction then
            local label = rep.Label(g.reaction)
            if g.reaction < rep.EXALTED then
                label = label .. "    " .. rep.ToGoText(g.span - g.value, true) .. "    " .. rep.Label(g.reaction + 1)
            end
            view:Add("progress", label, g.value, g.span)
        else view:Note("Standing unknown") end
        for _, row in ipairs(g.targets) do Item(view, row) end
    end
end

local function NextActivity(view)
    local rows, _, chains = Plan(view, true)
    chains = chains or ChainList()
    local first, rep, gate, saved
    for _, row in ipairs(rows) do
        if not row.required then
            local chain = row.gate
            if row.owned then
                if not first or not first.owned then first = row end
            elseif row.lock then saved = saved or row
            elseif chain then gate = gate or chain
            elseif row.reward and row.remaining ~= 0 then rep = rep or row
            elseif not row.questBlocked and not row.questComplete then
                first = first or row
            end
        end
    end
    if first then
        view:SectionLink(first.owned and "Compare your owned upgrade" or "Highest gear gain to pursue", "Gear Gap Analysis", ns.OpenGearGaps)
        Card(view, first, false, false)
        if first.quest then
            local title = C_QuestLog.GetTitleForQuestID(first.quest)
            view:Note(title or ns.L("Quest %d"):format(first.quest))
        end
    end
    if rep then
        view:SectionLink("Work on reputation", "Reputation Planner", ns.OpenReputationPlanner)
        Item(view, rep)
        local g = rep.reward.group
        local reputation = ns.Journal and ns.Journal.Reputation
        if g.reaction and rep.remaining then
            local total = g.value + rep.remaining
            local text = ("%s    %s / %s"):format(g.faction.name, reputation.Label(g.reaction), reputation.Label(rep.reward.standing))
            view:Add("progress", text, g.value, total)
        end
    end
    if not gate then
        for _, chain in ipairs(chains) do
            if chain.quest then
                for _, row in ipairs(rows) do
                    if row.dungeon and row.dungeon.name == chain.name and not row.owned then gate = chain; break end
                end
            end
            if gate then break end
        end
    end
    if not gate then
        for _, chain in ipairs(chains) do
            if chain.raid and chain.quest then gate = chain; break end
        end
    end
    if gate then Chain(view, gate) end
    if saved then
        view:SectionLink("Check your lockout", "Weekly Reset Planner", ns.OpenWeeklyPlanner)
        view:Note(ns.L("%s    %d/%d encounters cleared"):format(saved.lock.name, saved.lock.done or 0, saved.lock.total or 0))
    end
    if not first and not rep and not gate and not saved then
        if #rows == 0 then Empty(view) else view:Note("Check level requirements and completed quests before pursuing these upgrades.") end
    end
    view:SectionLink("All upgrade sources", "Upgrade Roadmap", ns.OpenRoadmap)
    view:Note("Lockouts use saved character data. Check raid availability before traveling.")
end

function ns.OpenNextActivity() P.Report("nextActivity", "What Should I Do Next?", NextActivity, nextOptions) end
function ns.OpenRoadmap() P.Report("upgradeRoadmap", "Upgrade Roadmap", Roadmap, roadmap) end
function ns.OpenGearGaps(slot)
    selectedSlot = type(slot) == "number" and slot or nil
    P.Report("gearGaps", "Gear Gap Analysis", Gaps)
end
function ns.OpenReputationPlanner() P.Report("repPlanner", "Reputation Planner", Reputation) end
function ns.OpenAttunementPlanner() P.Report("attunePlanner", "Attunement Tracker", Attunements) end
