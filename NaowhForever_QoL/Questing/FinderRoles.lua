-- FinderRoles.lua: Group Finder Roles, Groups / Players tabs on the Group Finder with role buttons for groups that need a role and players of a role, and class picks for players.
local ns = _G.NaowhForever

local S = ns.QoLSettings
local Parts = ns.Shared.Parts
local St = ns.Shared.Style

local BUTTON_SIZE = 22
local ICON_SIZE = 15
local BUTTON_GAP = 4
local LABEL_GAP = 8
local SET_GAP = 16
local ROW_DROP = 10
local OFF_ALPHA = 0.4
local HINT_WIDTH = 240
local TEXT_PLAYERS = ns.L("Players:")
local TEXT_NEEDS = ns.L("Groups need:")
local TEXT_PLAYER_TIP = ns.L("Show players who signed up as %s.")
local TEXT_NEED_TIP = ns.L("Show groups that still have room for a %s.")
local TEXT_ALL_HIDDEN = ns.L("Your Group Finder Roles picks hide every listing.")
local TEXT_CLASSES = ns.L("Classes")
local TEXT_CLASSES_TIP = ns.L("Show or hide players of a class.")
local TEXT_CLASS_TIP = ns.L("Click to show only %s, again to hide them, again to clear.")
local TEXT_WHISPER = ns.L("Whisper")
local TEXT_WHISPER_TO = ns.L("Whisper %s")
local TEXT_SEND = ns.L("Send")
local TEXT_WHISPER_LOCKED = ns.L("Group Finder Roles: whispers cannot be sent right now.")
local TEXT_THEIRS_IN_USE = ns.L("EllesmereUI's Group Finder list is in use: switch it off there to use this one")
local WHISPER_MAX = 255
local ELLESMERE_FINDER = "EllesmereUIGroupFinder"
local CLASS_ICON_SIZE = 18
local CLASS_PAD = 6
local CLASS_DROP = 4
local CROSS_SIZE = 16
local CROSS = "X"
local CLASS_OFF, CLASS_ONLY, CLASS_SKIP = 0, 1, 2
local CLASS_STATES = 3
local SKIP_RGB = { r = 0.9, g = 0.25, b = 0.2 }
local CLASS_ATLAS = "groupfinder-icon-class-%s"
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local ROW_TEMPLATE = "LFGBrowseNestedSearchEntryTemplate"
local LIST_RAISE = 10
local BAR_X, BAR_TOP, BAR_BOTTOM = 2, -4, 2
local LIST_LIFT = 6
local FADED = 0
local LEVEL_GAP, NEWCOMER_GAP = 4, 2
local MAX_TIP_MEMBERS = 10
local TIP_ANCHOR = "ANCHOR_RIGHT"
local DIMMED = { r = 0.3, g = 0.3, b = 0.3 }

local TANK = { field = "tank", remaining = "TANK_REMAINING", atlas = "UI-LFG-RoleIcon-Tank-Micro-GroupFinder", name = "Tank" }
local HEALER = { field = "healer", remaining = "HEALER_REMAINING", atlas = "UI-LFG-RoleIcon-Healer-Micro-GroupFinder", name = "Healer" }
local DAMAGE = { field = "dps", remaining = "DAMAGER_REMAINING", atlas = "UI-LFG-RoleIcon-DPS-Micro-GroupFinder", name = "Damage" }

local PLAYERS = {
    label = TEXT_PLAYERS, tip = TEXT_PLAYER_TIP,
    { key = "finderRolesTank", role = TANK },
    { key = "finderRolesHealer", role = HEALER },
    { key = "finderRolesDps", role = DAMAGE },
}
local NEEDS = {
    label = TEXT_NEEDS, tip = TEXT_NEED_TIP,
    { key = "finderNeedTank", role = TANK },
    { key = "finderNeedHealer", role = HEALER },
    { key = "finderNeedDps", role = DAMAGE },
}

local pickKeys = {}
for _, pick in ipairs(PLAYERS) do pickKeys[pick.key] = true end
for _, pick in ipairs(NEEDS) do pickKeys[pick.key] = true end

local function ClassKey(class)
    return "finderClass" .. class
end
for _, class in ipairs(CLASSES) do pickKeys[ClassKey(class)] = true end

local finder, row, list, inviteButton, messageButton
local selectedID
local chatLocked = false
local events = CreateFrame("Frame")

local function EllesmereFinder()
    local modules = EllesmereUI and EllesmereUI._ModuleNS
    return modules and modules[ELLESMERE_FINDER]
end

local function EllesmereListOn()
    local theirs = EllesmereFinder()
    return theirs ~= nil and theirs.Enabled()
end

local function On()
    return S.Get("enabled") and S.Get("finderRoles") and not ns.GamepadStandDown() and not EllesmereListOn()
end

local function Active()
    return On() and not chatLocked and not C_ChatInfo.InChatMessagingLockdown()
end

local function AnyPicked(set)
    for _, pick in ipairs(set) do
        if S.Get(pick.key) then return true end
    end
    return false
end

local COUNT_KEY = { tank = "TANK", healer = "HEALER", dps = "DAMAGER" }

local function Readable(t)
    if type(t) ~= "table" or issecretvalue(t) then return nil end
    if issecrettable and issecrettable(t) then return nil end
    return t
end

local function SoloRoles(resultID)
    local sources = {
        C_LFGList.GetSearchResultLeaderInfo and C_LFGList.GetSearchResultLeaderInfo(resultID),
        C_LFGList.GetSearchResultPlayerInfo(resultID, 1),
    }
    for i = 1, 2 do
        local roles = Readable(Readable(sources[i]) and sources[i].lfgRoles)
        if roles then
            local out, any = {}, false
            for field in pairs(COUNT_KEY) do
                local v = roles[field]
                if not issecretvalue(v) and v then out[field], any = true, true end
            end
            if any then return out end
        end
    end
    local counts = Readable(C_LFGList.GetSearchResultMemberCounts(resultID))
    if counts then
        local out, any = {}, false
        for field, key in pairs(COUNT_KEY) do
            local n = counts[key]
            if type(n) == "number" and not issecretvalue(n) and n > 0 then out[field], any = true, true end
        end
        if any then return out end
    end
end

local function PlayerWanted(resultID)
    local roles = SoloRoles(resultID)
    if not roles then return true end
    for _, pick in ipairs(PLAYERS) do
        if S.Get(pick.key) and roles[pick.role.field] then return true end
    end
    return false
end

local FIVE_PLAYERS, TEN_PLAYERS = 5, 10
local FIVE = { TANK = 1, HEALER = 1, DAMAGER = 3 }
local TEN = { TANK = 2, HEALER = 2, DAMAGER = 6 }
local COUNT_OF = { TANK_REMAINING = "TANK", HEALER_REMAINING = "HEALER", DAMAGER_REMAINING = "DAMAGER" }

local function Plain(v)
    if v == nil or issecretvalue(v) then return nil end
    return v
end

local function Caps(info)
    local acts = Plain(info.activityIDs)
    local act = type(acts) == "table" and Plain(acts[1])
    local a = act and Readable(C_LFGList.GetActivityInfoTable(act))
    local size = a and Plain(a.maxNumPlayers)
    if size == FIVE_PLAYERS then return FIVE end
    if size == TEN_PLAYERS then return TEN end
end

local function Remaining(counts, caps, key)
    local role = COUNT_OF[key]
    local cap = caps and caps[role]
    local have = Plain(counts[role])
    if cap and type(have) == "number" then return cap - have end
    local left = Plain(counts[key])
    return type(left) == "number" and left or 0
end

local function GroupWanted(resultID, info)
    local counts = Readable(C_LFGList.GetSearchResultMemberCounts(resultID))
    if not counts then return false end
    local caps = Caps(info)
    for _, pick in ipairs(NEEDS) do
        if S.Get(pick.key) and Remaining(counts, caps, pick.role.remaining) > 0 then return true end
    end
    return false
end

local function SoloClass(resultID)
    local sources = {
        C_LFGList.GetSearchResultLeaderInfo and C_LFGList.GetSearchResultLeaderInfo(resultID),
        C_LFGList.GetSearchResultPlayerInfo(resultID, 1),
    }
    for i = 1, 2 do
        local player = Readable(sources[i])
        local class = player and Plain(player.classFilename)
        if type(class) == "string" and class ~= "" then return class end
    end
end

local function ClassState(class)
    return S.Get(ClassKey(class)) or CLASS_OFF
end

local function AnyClassOnly()
    for _, class in ipairs(CLASSES) do
        if ClassState(class) == CLASS_ONLY then return true end
    end
    return false
end

local function ClassWanted(resultID)
    local class = SoloClass(resultID)
    if not class then return true end
    local state = ClassState(class)
    if state == CLASS_SKIP then return false end
    return state == CLASS_ONLY or not AnyClassOnly()
end

local GROUPS, SOLO = "groups", "players"
local TABS = {
    { key = GROUPS, label = "Groups", tip = ns.L("Groups you can join.") },
    { key = SOLO, label = "Players", tip = ns.L("Players looking for a group, to invite to yours.") },
}
local TAB_W = 190
local tab = GROUPS

local function Solo(info)
    local n = info.numMembers
    if type(n) ~= "number" or issecretvalue(n) then return nil end
    return n == 1
end

local function Visible(resultID)
    local info = Readable(C_LFGList.GetSearchResultInfo(resultID))
    if not info then return false end
    local mine = info.hasSelf
    if not issecretvalue(mine) and mine then return true end
    local delisted = info.isDelisted
    if not issecretvalue(delisted) and delisted then return false end
    local solo = Solo(info)
    if solo == nil then return true end
    if solo ~= (tab == SOLO) then return false end
    if solo then return ClassWanted(resultID) and (not AnyPicked(PLAYERS) or PlayerWanted(resultID)) end
    return not AnyPicked(NEEDS) or GroupWanted(resultID, info)
end

local COMPACT_H = 42
local TOP_Y = -4
local NAME_MID = -10
local ACTIVITY_MID = -30
local EDGE_X = -26
local COUNTS_EDGE = -2
local NAME_END_GAP = 6
local NAME_LINE = { { key = "Level", gap = 4, text = true }, { key = "ClassIcon", gap = 3 },
    { key = "DiscordIcon", gap = 4 }, { key = "NewPlayerFriendlyIcon", gap = 2 } }

local function NameTail(entry)
    local tail = NAME_END_GAP
    for _, part in ipairs(NAME_LINE) do
        local piece = entry[part.key]
        if piece and piece:IsShown() then
            local w = Plain(part.text and piece:GetStringWidth() or piece:GetWidth()) or 0
            tail = tail + part.gap + w
        end
    end
    return tail
end
local PLAYSTYLE_GAP = 16

local INSET_MAX = 60
local iconInset

local function RightmostShown(frame, best)
    for _, parts in ipairs({ { frame:GetRegions() }, { frame:GetChildren() } }) do
        for _, part in ipairs(parts) do
            if part:IsVisible() then
                if part.GetChildren then
                    best = RightmostShown(part, best)
                else
                    local right = Plain(part:GetRight())
                    if right then
                        right = right * part:GetEffectiveScale()
                        if not best or right > best then best = right end
                    end
                end
            end
        end
    end
    return best
end

local function FirstText(frame)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "FontString" and region:IsShown() then
            local text = Plain(region:GetText())
            if text and text ~= "" then return region end
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if child:IsShown() then
            local found = FirstText(child)
            if found then return found end
        end
    end
end

local function LeftmostGlyph(frame, best)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "FontString" and region:IsVisible() then
            local text = Plain(region:GetText())
            local left, width, used = Plain(region:GetLeft()), Plain(region:GetWidth()), Plain(region:GetStringWidth())
            if text and text ~= "" and left and width and used then
                local justify = region:GetJustifyH()
                if justify == "RIGHT" then left = left + width - used
                elseif justify == "CENTER" then left = left + (width - used) / 2 end
                left = left * region:GetEffectiveScale()
                if not best or left < best then best = left end
            end
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if child:IsVisible() then best = LeftmostGlyph(child, best) end
    end
    return best
end

local function RolesLabel(display)
    local solo = display and display.Solo
    if not (solo and solo:IsShown()) then return nil end
    return FirstText(solo)
end

local function CompactRow(entry)
    entry:SetHeight(COMPACT_H)
    local point, rel, relPoint, x = entry.PartyIcon:GetPoint(1)
    if point then
        entry.PartyIcon:ClearAllPoints()
        entry.PartyIcon:SetPoint(point, rel, relPoint, x, TOP_Y)
    end
    local display = entry.DataDisplay
    local scale = Plain(display:GetScale()) or 1
    display:ClearAllPoints()
    display:SetPoint("RIGHT", entry, "TOPRIGHT", COUNTS_EDGE / scale, ACTIVITY_MID / scale)
    local style = entry.PlaystyleLabel
    local styleW = 0
    local counts = display.RoleCount
    local rowScale = entry:GetEffectiveScale()
    if not iconInset and counts and counts:IsVisible() then
        local blockRight, iconRight = Plain(counts:GetRight()), RightmostShown(counts)
        if blockRight and iconRight then
            local inset = blockRight * counts:GetEffectiveScale() - iconRight
            if inset >= 0 and inset < INSET_MAX * rowScale then iconInset = inset end
        end
    end
    local inset = (iconInset or 0) / rowScale
    local anchor, dx = RolesLabel(display), 0
    if not anchor and counts and counts:IsVisible() then
        local glyph, blockLeft = LeftmostGlyph(counts), Plain(counts:GetLeft())
        if glyph and blockLeft then
            anchor, dx = counts, (glyph - blockLeft * counts:GetEffectiveScale()) / rowScale
        end
    end
    local stop = ns.FinderRolesStyleStop and ns.FinderRolesStyleStop(entry)
    local stopLeft, rowRight = stop and Plain(stop:GetLeft()), Plain(entry:GetRight())
    style:ClearAllPoints()
    if stopLeft and rowRight then
        local edge = rowRight - stopLeft + LABEL_GAP
        style:SetPoint("RIGHT", entry, "TOPRIGHT", -edge, NAME_MID)
        style:SetJustifyH("RIGHT")
        local text = Plain(style:GetText())
        if style:IsShown() and text and text ~= "" then
            styleW = edge + (Plain(style:GetStringWidth()) or 0) + PLAYSTYLE_GAP
        end
    elseif anchor then
        style:SetPoint("LEFT", anchor, "LEFT", dx, NAME_MID - ACTIVITY_MID)
        style:SetJustifyH("LEFT")
        local text = Plain(style:GetText())
        local anchorLeft = Plain(anchor:GetLeft())
        if style:IsShown() and text and text ~= "" and anchorLeft and rowRight then
            local fromRight = rowRight - anchorLeft * anchor:GetEffectiveScale() / rowScale - dx
            styleW = math.max(fromRight, Plain(style:GetStringWidth()) or 0) + PLAYSTYLE_GAP
        end
    else
        if counts then
            style:SetPoint("RIGHT", counts, "RIGHT", -inset, NAME_MID - ACTIVITY_MID)
        else
            style:SetPoint("RIGHT", entry, "TOPRIGHT", EDGE_X, NAME_MID)
        end
        style:SetJustifyH("RIGHT")
        local text = Plain(style:GetText())
        if style:IsShown() and text and text ~= "" then
            styleW = (Plain(style:GetStringWidth()) or 0) + PLAYSTYLE_GAP - EDGE_X - inset
        end
    end
    if ns.ChatZonesFinderRow then ns.ChatZonesFinderRow(entry) end
    local full = Plain(entry.Name:GetUnboundedStringWidth())
    local left, rowLeft, rowW = Plain(entry.Name:GetLeft()), Plain(entry:GetLeft()), Plain(entry:GetWidth())
    if full and left and rowLeft and rowW then
        local room = rowW - (left - rowLeft) - styleW - NameTail(entry)
        entry.Name:SetWidth(math.max(1, math.min(full + 1, room)))
    end
end

local function ActivityText(info, mine)
    if info.hasSelf then return LFG_SELF_LISTING, LIGHTGREEN_FONT_COLOR end
    local shown, matched = info.activityIDs, false
    if mine then
        local same = {}
        for _, id in ipairs(mine.activityIDs) do
            if tContains(info.activityIDs, id) then same[#same + 1] = id end
        end
        if #same > 0 then shown, matched = same, true end
    end
    local color = matched and BRIGHTBLUE_FONT_COLOR or GRAY_FONT_COLOR
    if #shown == 1 then
        return LFGUtil_GetActivityInfoName(C_LFGList.GetActivityInfoTable(shown[1])), color
    end
    return (matched and LFGBROWSE_ACTIVITY_MATCHING_COUNT or LFGBROWSE_ACTIVITY_COUNT):format(#shown), color
end

local function MatchesFilters(info)
    local dropdown = finder.ActivityDropdown
    if #dropdown.selectedValues == 0 then return true end
    for _, id in ipairs(info.activityIDs) do
        if dropdown:ValueIsSelected(id) then return true end
    end
    return false
end

local function Fill(entry)
    local id = entry.resultID
    local info = Readable(C_LFGList.GetSearchResultInfo(id))
    if not info then
        entry:Hide()
        return false
    end
    entry:Show()
    local solo = info.numMembers == 1
    local member = solo and Readable(C_LFGList.GetSearchResultPlayerInfo(id, 1))
    entry.PartyIcon:SetShown(not solo)
    local known = member and member.classFilename and member.level
    if known then
        entry.Level:SetText(LEVEL_ABBR .. " " .. member.level)
        entry.ClassIcon:SetAtlas(CLASS_ATLAS:format(member.classFilename:lower()), false)
    end
    entry.Level:SetShown(known and true or false)
    entry.ClassIcon:SetShown(known and true or false)
    if solo then
        entry.Name:SetPoint("TOPLEFT", entry.PartyIcon, "TOPLEFT", entry.NameSoloOffsetX, entry.NameSoloOffsetY)
        entry.NewPlayerFriendlyIcon:SetPoint("LEFT", entry.ClassIcon, "RIGHT", NEWCOMER_GAP, 0)
    else
        entry.Name:SetPoint("TOPLEFT", entry.PartyIcon, "TOPRIGHT", entry.NameGroupOffsetX, entry.NameGroupOffsetY)
        entry.NewPlayerFriendlyIcon:SetPoint("LEFT", entry.DiscordIcon or entry.Name, "RIGHT", NEWCOMER_GAP, 0)
    end
    entry.isDelisted, entry.hasSelf = info.isDelisted, info.hasSelf
    local text, color = ActivityText(info, C_LFGList.GetActiveEntryInfo())
    local leader = Readable(C_LFGList.GetSearchResultLeaderInfo(id))
    local nameColor = leader and leader.classFilename and RAID_CLASS_COLORS[leader.classFilename] or NORMAL_FONT_COLOR
    local levelColor = GRAY_FONT_COLOR
    if not MatchesFilters(info) then nameColor, levelColor, color = DIMMED, DIMMED, DIMMED end
    entry.Name:SetWidth(0)
    entry.Name:SetText(info.leaderName)
    entry.Name:SetTextColor(nameColor.r, nameColor.g, nameColor.b)
    local discord = info.voiceMode == Enum.LFGEntryVoiceMode.Discord
    if entry.DiscordIcon then
        entry.DiscordIcon:SetShown(discord)
        entry.Level:SetPoint("BOTTOMLEFT", discord and entry.DiscordIcon or entry.Name, "BOTTOMRIGHT", LEVEL_GAP, 0)
    end
    entry.Level:SetTextColor(levelColor.r, levelColor.g, levelColor.b)
    entry.ActivityName:SetText(text)
    entry.ActivityName:SetTextColor(color.r, color.g, color.b)
    entry.PlaystyleLabel:SetText(info.generalPlaystyle and GetGeneralPlaystyleString(info.generalPlaystyle) or "")
    entry.NewPlayerFriendlyIcon:SetShown(info.newPlayerFriendly and true or false)
    local displayType, maxPlayers = LFGBrowseUtil_GetBestDisplayTypeForActivityIDs(info.activityIDs)
    LFGBrowseGroupDataDisplay_Update(entry.DataDisplay, displayType, maxPlayers,
        C_LFGList.GetSearchResultMemberCounts(id), info.isDelisted, solo, member and member.lfgRoles,
        info.comment, info.hasSelf)
    return true
end

local function Paint(entry)
    local picked = entry.resultID == selectedID
    entry.Selected:SetShown(picked)
    entry.Highlight:SetShown(not picked and entry:IsMouseOver())
end

local function ShowTip(entry)
    if not Parts.Tip(entry, TIP_ANCHOR) then return end
    local id = entry.resultID
    local info = Readable(C_LFGList.GetSearchResultInfo(id))
    local name = info and Plain(info.leaderName)
    if not name then
        GameTooltip:Hide()
        return
    end
    GameTooltip:SetText(name)
    local activity = Plain(entry.ActivityName:GetText())
    if activity then GameTooltip:AddLine(activity) end
    local comment = Plain(info.comment)
    if comment and comment ~= "" then
        GameTooltip:AddLine(comment, LIGHTGRAY_FONT_COLOR.r, LIGHTGRAY_FONT_COLOR.g, LIGHTGRAY_FONT_COLOR.b, true)
    end
    local members = Plain(info.numMembers) or 0
    for i = 1, math.min(members, MAX_TIP_MEMBERS) do
        local p = Readable(C_LFGList.GetSearchResultPlayerInfo(id, i))
        local who, level = p and Plain(p.name), p and Plain(p.level)
        if who then
            local color = RAID_CLASS_COLORS[Plain(p.classFilename) or ""] or NORMAL_FONT_COLOR
            local right = level and (LEVEL_ABBR .. " " .. level) or ""
            local zone = ns.ChatZonesMemberZone and ns.ChatZonesMemberZone(who, p.areaName)
            if zone then right = right .. "  " .. zone end
            GameTooltip:AddDoubleLine(who, right, color.r, color.g, color.b,
                GRAY_FONT_COLOR.r, GRAY_FONT_COLOR.g, GRAY_FONT_COLOR.b)
        end
    end
    GameTooltip:Show()
end

local function OnRowEnter(entry)
    if not entry.Selected:IsShown() then entry.Highlight:Show() end
    ShowTip(entry)
end

local function OnRowLeave(entry)
    entry.Highlight:Hide()
    GameTooltip:Hide()
end

local function ForEachRow(fn)
    if list then list.box:ForEachFrame(fn) end
end

local function Leader(id)
    local info = id and Readable(C_LFGList.GetSearchResultInfo(id))
    local name = info and Plain(info.leaderName)
    if not name then return nil end
    return name, Plain(info.numMembers) == 1
end

local function CanInvite()
    return not IsInGroup() or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")
end

local function SendWhisper(name, text)
    if C_ChatInfo.InChatMessagingLockdown() then
        ns.Print(TEXT_WHISPER_LOCKED)
        return
    end
    C_ChatInfo.SendChatMessage(text, "WHISPER", nil, name)
end

local function Whisper(name)
    ns.PromptText(TEXT_WHISPER_TO:format(name), "", WHISPER_MAX, function(text) SendWhisper(name, text) end, TEXT_SEND)
end

local function RowMenu(entry)
    local id = entry.resultID
    local name, solo = Leader(id)
    if not name then return end
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    ns.FinderRolesMenu(id)
    ns.ContextMenu(entry, function(_, root)
        root:CreateTitle(name)
        root:CreateButton(TEXT_WHISPER, function() Whisper(name) end)
        if solo then
            root:CreateButton(GROUP_INVITE, function() C_PartyInfo.InviteUnit(name) end):SetEnabled(CanInvite())
        end
        ns.FinderRolesMenuItems(root, id)
    end)
end

local function PaintInvite()
    local name, solo = Leader(selectedID)
    inviteButton:SetEnabled(name ~= nil and solo and CanInvite())
    messageButton:SetEnabled(name ~= nil)
end

local function OnInviteClick()
    local name, solo = Leader(selectedID)
    if not (name and solo and CanInvite()) then return end
    ns.FinderRolesMenu(selectedID)
    C_PartyInfo.InviteUnit(name)
end

local function OnMessageClick()
    local name = Leader(selectedID)
    if name then Whisper(name) end
end

local function OnRowClick(entry, button)
    if entry.isDelisted or entry.hasSelf then return end
    if button == "RightButton" then
        RowMenu(entry)
        return
    end
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    selectedID = selectedID ~= entry.resultID and entry.resultID or nil
    ForEachRow(Paint)
    PaintInvite()
    ns.FinderRolesChanged()
end

local function Prepare(entry)
    if entry.nfFinder then return end
    entry.nfFinder = true
    entry:UnregisterAllEvents()
    entry:SetScript("OnEvent", nil)
    entry:SetScript("OnClick", OnRowClick)
    entry:SetScript("OnEnter", OnRowEnter)
    entry:SetScript("OnLeave", OnRowLeave)
    entry.DataDisplay.showDelistButton = false
end

local function Draw(entry)
    if not Fill(entry) then return end
    if ns.ChatZonesFinderRow then ns.ChatZonesFinderRow(entry) end
    ns.FinderRolesRowDrawn(entry)
    CompactRow(entry)
    Paint(entry)
    if GameTooltip:GetOwner() == entry then ShowTip(entry) end
end

local function InitRow(entry, data)
    Prepare(entry)
    entry.resultID = data.resultID
    Draw(entry)
end

local function AllHidden(shown)
    local results = finder.results
    if shown > 0 or finder.searching or finder.searchFailed or not results or #results == 0 then return false end
    return true
end

local function Redraw()
    if not list then return end
    local active = Active()
    finder.ScrollBox:SetAlpha(active and FADED or 1)
    finder.ScrollBar:SetAlpha(active and FADED or 1)
    finder.GroupInviteButton:SetAlpha(active and FADED or 1)
    finder.SendMessageButton:SetAlpha(active and FADED or 1)
    list:SetShown(active)
    if not active then
        row.hint:Hide()
        if selectedID then
            selectedID = nil
            ns.FinderRolesChanged()
        end
        return
    end
    local data = CreateDataProvider()
    local kept = false
    if not (finder.searching or finder.searchFailed) then
        for _, id in ipairs(finder.results or {}) do
            if Visible(id) then
                data:Insert({ resultID = id })
                kept = kept or id == selectedID
            end
        end
    end
    if not kept then selectedID = nil end
    list.box:SetDataProvider(data, ScrollBoxConstants.RetainScrollPosition)
    PaintInvite()
    row.hint:SetShown(AllHidden(data:GetSize()))
    ns.FinderRolesChanged()
end

local function OnResults()
    selectedID = nil
    Redraw()
end

local rebuildQueued = false

local function Rebuilt()
    rebuildQueued = false
    Redraw()
end

local function QueueRebuild()
    if rebuildQueued then return end
    rebuildQueued = true
    C_Timer.After(0, Rebuilt)
end

local function OnResultUpdated(id)
    if not (list and list:IsShown() and Active()) then return end
    for _, entry in list.box:EnumerateFrames() do
        if entry.resultID == id then
            local info = Readable(C_LFGList.GetSearchResultInfo(id))
            if not info or (Plain(info.isDelisted) and not Plain(info.hasSelf)) then
                QueueRebuild()
            else
                Draw(entry)
                if id == selectedID then PaintInvite() end
            end
            return
        end
    end
end

local function PaintButton(button)
    local picked = S.Get(button.pick.key)
    local edge = picked and ns.THEME.accent or ns.THEME.line
    button.edge:SetColor(edge.r, edge.g, edge.b, 1)
    button.icon:SetDesaturated(not picked)
    button.icon:SetAlpha(picked and 1 or OFF_ALPHA)
end

local function PaintEdge(button, color, lit)
    button.edge:SetColor(color.r, color.g, color.b, 1)
    button.icon:SetDesaturated(not lit)
end

local function PaintClasses()
    local any = false
    for _, button in ipairs(row.classes.buttons) do
        local state = ClassState(button.class)
        any = any or state ~= CLASS_OFF
        local edge = state == CLASS_ONLY and ns.THEME.accent or state == CLASS_SKIP and SKIP_RGB or ns.THEME.line
        PaintEdge(button, edge, state == CLASS_ONLY)
        button.icon:SetAlpha(state == CLASS_OFF and OFF_ALPHA or 1)
        button.cross:SetShown(state == CLASS_SKIP)
    end
    local toggle = row.classToggle
    PaintEdge(toggle, any and ns.THEME.accent or ns.THEME.line, any)
    toggle.icon:SetAlpha(any and 1 or OFF_ALPHA)
end

local function PaintRow()
    for _, button in ipairs(row.buttons) do PaintButton(button) end
    PaintClasses()
    if tab ~= SOLO then row.classes:Hide() end
    for _, part in ipairs(PLAYERS.parts) do part:SetShown(tab == SOLO) end
    for _, part in ipairs(NEEDS.parts) do part:SetShown(tab == GROUPS) end
    Parts.PaintTabs(row.tabs, tab)
end

local function Refresh()
    PaintRow()
    Redraw()
end

local function OnClick(button)
    S.Set(button.pick.key, not S.Get(button.pick.key))
end

local function OnClassClick(button)
    S.Set(ClassKey(button.class), (ClassState(button.class) + 1) % CLASS_STATES)
end

local function ToggleClasses()
    row.classes:SetShown(not row.classes:IsShown())
end

local function PickTab(key)
    tab = key
    Refresh()
end

local function AddSet(set, after, gap)
    set.parts = {}
    local label = ns.Font(row, St.SMALL_SIZE)
    label:SetPoint("LEFT", after, "RIGHT", gap, 0)
    label:SetText(set.label)
    set.parts[1] = label
    local last = label
    for i, pick in ipairs(set) do
        local button = CreateFrame("Button", nil, row)
        button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
        button:RegisterForClicks("LeftButtonUp")
        button:SetPoint("LEFT", last, "RIGHT", i == 1 and LABEL_GAP or BUTTON_GAP, 0)
        button.edge = ns.Border(button)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetSize(ICON_SIZE, ICON_SIZE)
        button.icon:SetPoint("CENTER")
        button.icon:SetAtlas(pick.role.atlas)
        Parts.Press(button)
        button.pick = pick
        button:SetScript("OnClick", OnClick)
        ns.Tooltip(button, pick.role.name, set.tip:format(ns.L(pick.role.name)))
        row.buttons[#row.buttons + 1] = button
        set.parts[#set.parts + 1] = button
        last = button
    end
    return label:GetStringWidth() + LABEL_GAP + #set * BUTTON_SIZE + (#set - 1) * BUTTON_GAP
end

local function IconButton(parent, size)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button:RegisterForClicks("LeftButtonUp")
    button.edge = ns.Border(button)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(size, size)
    button.icon:SetPoint("CENTER")
    Parts.Press(button)
    return button
end

local function AddClasses(after)
    local toggle = IconButton(row, CLASS_ICON_SIZE)
    toggle:SetPoint("LEFT", after, "RIGHT", BUTTON_GAP, 0)
    local _, own = UnitClass("player")
    toggle.icon:SetAtlas(CLASS_ATLAS:format((own or CLASSES[1]):lower()))
    toggle:SetScript("OnClick", ToggleClasses)
    ns.Tooltip(toggle, TEXT_CLASSES, TEXT_CLASSES_TIP)
    PLAYERS.parts[#PLAYERS.parts + 1] = toggle
    local popup = CreateFrame("Frame", nil, row)
    popup:SetFrameStrata("DIALOG")
    popup:SetSize(CLASS_PAD * 2 + #CLASSES * BUTTON_SIZE + (#CLASSES - 1) * BUTTON_GAP, BUTTON_SIZE + CLASS_PAD * 2)
    popup:SetPoint("TOPRIGHT", toggle, "BOTTOMRIGHT", 0, -CLASS_DROP)
    ns.DialogSurface(popup, ns.THEME.panel, 1)
    ns.Border(popup)
    popup.buttons = {}
    for i, class in ipairs(CLASSES) do
        local button = IconButton(popup, CLASS_ICON_SIZE)
        button:SetPoint("LEFT", popup, "LEFT", CLASS_PAD + (i - 1) * (BUTTON_SIZE + BUTTON_GAP), 0)
        button.icon:SetAtlas(CLASS_ATLAS:format(class:lower()))
        button.cross = ns.Font(button, CROSS_SIZE, "OUTLINE", SKIP_RGB)
        button.cross:SetPoint("CENTER")
        button.cross:SetText(CROSS)
        button.class = class
        button:SetScript("OnClick", OnClassClick)
        local name = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
        ns.Tooltip(button, name, TEXT_CLASS_TIP:format(name))
        popup.buttons[i] = button
    end
    popup:Hide()
    row.classToggle, row.classes = toggle, popup
    return BUTTON_GAP + BUTTON_SIZE
end

local function MakeRow()
    row = CreateFrame("Frame", nil, finder)
    row:SetHeight(math.max(BUTTON_SIZE, St.TAB_H or BUTTON_SIZE))
    row:SetPoint("TOPLEFT", finder.CategoryDropdown, "BOTTOMLEFT", 0, -ROW_DROP)
    row:SetFrameLevel(finder.CategoryDropdown:GetFrameLevel() + 1)
    row.buttons = {}
    row.tabs = Parts.Tabs(row, TAB_W, TABS, PickTab, true)
    row.tabs.equal = true
    Parts.SetTabs(row.tabs, TABS)
    row.tabs:SetPoint("LEFT")
    local players = AddSet(PLAYERS, row.tabs, SET_GAP)
    players = players + AddClasses(PLAYERS.parts[#PLAYERS.parts])
    local needs = AddSet(NEEDS, row.tabs, SET_GAP)
    row:SetWidth(TAB_W + SET_GAP + math.max(players, needs))
    row.hint = ns.Font(row, St.TEXT_SIZE, nil, ns.THEME.muted)
    row.hint:SetWidth(HINT_WIDTH)
    row.hint:SetPoint("TOP", finder.NoResultsFound, "TOP")
    row.hint:SetText(TEXT_ALL_HIDDEN)
    row.hint:Hide()
end

local function MakeList()
    local blizz = finder.ScrollBox
    list = CreateFrame("Frame", nil, finder)
    list:SetPoint("TOPLEFT", finder, "TOPLEFT", blizz.AnchorOffsetLeft, blizz.AnchorOffsetTop)
    list:SetPoint("BOTTOMRIGHT", finder, "BOTTOMRIGHT", blizz.AnchorOffsetRight, blizz.AnchorOffsetBottom + LIST_LIFT)
    list:SetFrameLevel(blizz:GetFrameLevel() + LIST_RAISE)
    list:EnableMouse(true)
    list.box = CreateFrame("Frame", nil, list, "WowScrollBoxList")
    list.box:EnableMouse(true)
    list.bar = CreateFrame("EventFrame", nil, list, "MinimalScrollBar")
    list.bar:SetPoint("TOPLEFT", list.box, "TOPRIGHT", BAR_X, BAR_TOP)
    list.bar:SetPoint("BOTTOMLEFT", list.box, "BOTTOMRIGHT", 0, BAR_BOTTOM)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(COMPACT_H)
    view:SetElementInitializer(ROW_TEMPLATE, InitRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(list.box, list.bar, view)
    local withBar = {
        CreateAnchor("TOPLEFT", list, "TOPLEFT"),
        CreateAnchor("BOTTOMRIGHT", list, "BOTTOMRIGHT", -blizz.ScrollBarWidth, 0),
    }
    local withoutBar = { withBar[1], CreateAnchor("BOTTOMRIGHT", list, "BOTTOMRIGHT") }
    ScrollUtil.AddManagedScrollBarVisibilityBehavior(list.box, list.bar, withBar, withoutBar)
    list:Hide()
end

local function MakeInvite()
    inviteButton = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
    inviteButton:SetAllPoints(finder.GroupInviteButton)
    inviteButton:SetText(GROUP_INVITE)
    inviteButton:SetScript("OnClick", OnInviteClick)
    messageButton = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
    messageButton:SetAllPoints(finder.SendMessageButton)
    messageButton:SetText(SEND_MESSAGE)
    messageButton:SetScript("OnClick", OnMessageClick)
end

local function HookFinder()
    if finder then return end
    local frame = _G.LFGBrowseFrame
    if not frame then return end
    finder = frame
    hooksecurefunc(finder, "UpdateResults", OnResults)
    MakeRow()
    MakeList()
    MakeInvite()
    finder:HookScript("OnHide", function() row.classes:Hide() end)
end

local function OnEvent(_, event, ...)
    if event == "ADDON_LOADED" then
        HookFinder()
        if finder then
            events:UnregisterEvent("ADDON_LOADED")
            Refresh()
        end
    elseif event == "LFG_LIST_SEARCH_RESULT_UPDATED" then
        OnResultUpdated(...)
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" then
        if inviteButton then PaintInvite() end
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
        local kind, state = ...
        if kind == Enum.AddOnRestrictionType.Chat then
            chatLocked = state ~= Enum.AddOnRestrictionState.Inactive
            Redraw()
        end
    end
end

events:SetScript("OnEvent", OnEvent)

function ns.FinderRolesSelected()
    local shown = list ~= nil and list:IsShown()
    return shown, shown and selectedID or nil
end

function ns.FinderRolesEachRow(fn)
    if list and list:IsShown() then ForEachRow(fn) end
end

function ns.FinderRolesChanged() end

function ns.FinderRolesRowDrawn() end

function ns.FinderRolesMenu() end

function ns.FinderRolesMenuItems() end

local function Apply()
    if not On() then
        events:UnregisterAllEvents()
        if row then
            row:Hide()
            Refresh()
        end
        return
    end
    chatLocked = false
    events:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED")
    events:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    events:RegisterEvent("PARTY_LEADER_CHANGED")
    HookFinder()
    if not finder then
        events:RegisterEvent("ADDON_LOADED")
        return
    end
    row:Show()
    Refresh()
end

local function OnSettingChanged(key)
    if key == "enabled" or key == "finderRoles" then
        Apply()
    elseif row and pickKeys[key] then
        Refresh()
    end
end

hooksecurefunc(S, "Set", OnSettingChanged)
ns.OnApply(Apply)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", Apply)

local function SwitchWhy()
    if EllesmereListOn() then return TEXT_THEIRS_IN_USE end
    return ns.GamepadWhy()
end

ns.Shared.Settings.Page("QoL/Questing & Group", S):Card({
    id = "finderRoles", name = "Group Finder Roles", order = 45, switch = "finderRoles", switchWhy = SwitchWhy,
    help = "Groups and Players tabs on the Group Finder, with role and class buttons to show only who you want.",
})
