-- RaidCDs.lua: the raid cooldown list: who in the group has which defensive, external, taunt or interrupt ready, timed from aura sensors, casts and cooldowns shared by addon message.
local ns = _G.NaowhForever

local CD = ns.RaidTools.Cooldowns
local C_Timer = C_Timer
local _G = _G

local CreateFrame = CreateFrame
local UIParent = UIParent
local GetTime = GetTime
local GetPhysicalScreenSize = GetPhysicalScreenSize
local UnitExists, UnitName, UnitGUID = UnitExists, UnitName, UnitGUID
local UnitGroupRolesAssigned = UnitGroupRolesAssigned
local IsInGroup, IsInRaid = IsInGroup, IsInRaid
local InCombatLockdown = InCombatLockdown
local ipairs, pairs, pcall, type, tostring = ipairs, pairs, pcall, type, tostring
local mmax, mmin, floor, ceil, abs, pi = math.max, math.min, math.floor, math.ceil, math.abs, math.pi
local tconcat, tsort, tremove = table.concat, table.sort, table.remove
local format = string.format
local wipe = wipe

local secret = CD.IsSecret
local EvalBool = _G.C_CurveUtil and _G.C_CurveUtil.EvaluateColorValueFromBoolean

local DOOR_SLACK, DOOR_PASSES = 1e-6, 16
local DOOR_BYTES = { 0, 1, 48, 85, 127, 200, 254, 255 }

local function TestDoor()
    local d = { state = "error" }
    if not EvalBool then
        d.detail = "the client has no EvaluateColorValueFromBoolean"
        return d
    end
    local off = 0
    for _, k in ipairs(DOOR_BYTES) do
        local want = k / 255
        local v = want
        for pass = 1, DOOR_PASSES do
            local ok, w
            if pass % 2 == 1 then ok, w = pcall(EvalBool, true, v, 0) else ok, w = pcall(EvalBool, false, 0, v) end
            if not ok then
                d.detail = tostring(w)
                return d
            end
            if secret(w) then
                d.state = "hidden"
                return d
            end
            if type(w) ~= "number" then
                d.detail = "the answer was a " .. type(w) .. ", not a number"
                return d
            end
            v = w
            local gap = abs(v - want)
            if gap >= off then off, d.sent, d.got = gap, want, v end
        end
    end
    d.off = off
    d.state = off == 0 and "exact" or (off <= DOOR_SLACK and "close" or "coarse")
    return d
end

local door = TestDoor()
local HAS_WIDGETS = CD.HasTemplate("CustomAuraContainerTemplate")

local function DoorOpen() return door.state == "exact" or door.state == "close" or door.state == "hidden" end

local unavailable = not (HAS_WIDGETS and DoorOpen())

local function DoorLine()
    if door.state == "exact" then return "whole steps come back exact" end
    if door.state == "close" then return format("whole steps come back, off by %.1e at most", door.off) end
    if door.state == "hidden" then return "the answer is hidden, so it cannot be checked from here" end
    if door.state == "coarse" then
        return format("|cffff5555even whole steps are rounded: sent %.10f, got %.10f (off by %.1e)|r",
            door.sent, door.got, door.off)
    end
    return "|cffff5555refused: " .. tostring(door.detail) .. "|r"
end

local TOKENS = { "player", "party1", "party2", "party3", "party4" }
for i = 1, MAX_RAID_MEMBERS do TOKENS[#TOKENS + 1] = "raid" .. i end

local MAX = 8
local READ_EVERY, READS_AFTER, HOLD = 0.2, 2, 0.5
local TICK = 0.25
local CD_MIN, CD_MAX = 5, 3600
local CODES, LINGER = 254, 4
local JUST_CAST = 3
local DIM, GREY = 0.5, 0.5
local ARC = 256
local PROBE = { 0.25, 0.5, 0.375, 0.625 }
local WHITE = "Interface\\Buttons\\WHITE8X8"

local SPELLS = {
    [740] = { cd = 300, buff = { 740, 8918, 9862, 9863 }, cast = { 8918, 9862, 9863 } },
    [29166] = { cd = 360, zone = true },
    [1022] = { cd = 300, buff = { 1022, 5599, 10278 }, cast = { 5599, 10278 }, zone = true },
    [10060] = { cd = 180, zone = true, gate = true },
    [6346] = { cd = 180, zone = true },
    [16190] = { cd = 300, buff = { 16191, 17355, 17360, 1325257 }, cast = { 17354, 17359, 1325256 }, gate = true },
    [1044] = { cd = 20, zone = true },
    [871] = { cd = 900 },
    [12975] = { cd = 180, buff = { 12976 }, gate = true },
    [22842] = { cd = 180 },
    [22812] = { cd = 60 },
    [1311015] = { cd = 300, gate = true },
    [642] = { cd = 300, buff = { 642, 1020 }, cast = { 1020 } },
    [11958] = { cd = 300, gate = true },
    [1719] = { cd = 1800 },
    [1161] = { cd = 600, castOnly = true },
    [5209] = { cd = 600, castOnly = true },
    [6552] = { cd = 10, cast = { 6554 }, castOnly = true },
    [1766] = { cd = 10, cast = { 1767, 1768, 1769 }, castOnly = true },
    [2139] = { cd = 30, castOnly = true },
    [12809] = { cd = 45, gate = true, castOnly = true },
    [853] = { cd = 60, cast = { 5588, 5589, 10308 }, castOnly = true },
    [408] = { cd = 20, cast = { 8643 }, castOnly = true },
    [1776] = { cd = 10, cast = { 1777, 8629, 11285, 11286 }, castOnly = true },
    [1499] = { cd = 30, cast = { 14310, 14311, 13809 }, castOnly = true },
    [676] = { cd = 60, castOnly = true },
    [5246] = { cd = 180, castOnly = true },
    [20484] = { cd = 1800, cast = { 20739, 20742, 20747, 20748 }, castOnly = true },
    [20707] = { cd = 1800, cast = { 20762, 20763, 20764, 20765 }, castOnly = true },
    [20608] = { cd = 3600, cast = { 21169 }, castOnly = true },
}

local ORDER = {
    740, 16190, 29166, 10060, 1022, 1044, 6346, 20484, 20707, 20608,
    871, 12975, 22842, 22812, 1311015, 642, 11958, 1719,
    1161, 5209, 6552, 1766, 2139, 12809, 853, 408, 1776, 1499, 676, 5246,
}

for id, sp in pairs(SPELLS) do
    sp.id = id
    if sp.gate then sp.swap = { id = id, talents = { [id] = true }, gate = true, likely = true } end
    sp.buff = sp.buff or { id }
    tsort(sp.buff)
    sp.sig = tconcat(sp.buff, ",")
    sp.include = {}
    for _, b in ipairs(sp.buff) do sp.include[b] = true end
    sp.filters = { includeSpellIDs = sp.include }
    if sp.short then
        sp.shortSig = sp.sig .. "<" .. sp.short
        sp.shortFilters = { includeSpellIDs = sp.include, maxDuration = sp.short }
    end
    sp.casts = { [id] = true }
    if sp.cast then
        for _, c in ipairs(sp.cast) do sp.casts[c] = true end
    end
end

do
    local MODS = {
        [740] = { { 17123, pct = -30 } },
        [1022] = { { 20174, add = -60 } },
        [871] = { { 12312, add = -330 } },
        [642] = { { 1224697, add = -30 } },
        [1311015] = { { 1224697, add = -30 } },
        [853] = { { 20487, add = -5 } },
        [676] = { { 12313, add = -20 / 3 } },
        [1499] = { { 1310496, pct = -20 } },
        [20608] = { { 16184, add = -600 } },
    }
    for id, mods in pairs(MODS) do SPELLS[id].mods = mods end
end

local SPECS = {
    [1482] = { 11958, 2139 },
    [1484] = { 740, 29166, 22842, 22812, 5209, 20484 },
    [1485] = { 1499 },
    [1486] = { 1022, 1044, 1311015, 642, 853 },
    [1487] = { 10060, 6346 },
    [1488] = { 1766, 408, 1776 },
    [1489] = { 16190, 20608 },
    [1490] = { 20707 },
    [1491] = { 871, 12975, 1719, 1161, 6552, 12809, 676, 5246 },
}

local CLASSES = {
    { token = "DRUID", specs = { 1484 } },
    { token = "HUNTER", specs = { 1485 } },
    { token = "MAGE", specs = { 1482 } },
    { token = "PALADIN", specs = { 1486 } },
    { token = "PRIEST", specs = { 1487 } },
    { token = "ROGUE", specs = { 1488 } },
    { token = "SHAMAN", specs = { 1489 } },
    { token = "WARLOCK", specs = { 1490 } },
    { token = "WARRIOR", specs = { 1491 } },
}

local ROLE_SPEC = {}

for spec, ids in pairs(SPECS) do
    for _, e in ipairs(ids) do SPELLS[type(e) == "table" and e[1] or e].spec = spec end
end

local CLASS_SPEC = {
    DRUID = 1484, HUNTER = 1485, MAGE = 1482, PALADIN = 1486, PRIEST = 1487,
    ROGUE = 1488, SHAMAN = 1489, WARLOCK = 1490, WARRIOR = 1491,
}

local function GetCfg()
    return CD.Settings().cds
end

local function CdKey(spec, id) return spec .. ":" .. id end

local function SpecList(spec, cfg, all)
    local src = SPECS[spec]
    if not src then return nil end
    local order, rank = cfg.order and cfg.order[spec], nil
    if type(order) == "table" then
        rank = {}
        for i, id in ipairs(order) do
            if not rank[id] then rank[id] = i end
        end
    end
    local out = {}
    for i, e in ipairs(src) do
        local id, base, charges = e, nil, nil
        if type(e) == "table" then id, base, charges = e[1], e[2], e[3] end
        local sp = SPELLS[id]
        local off = cfg.off and cfg.off[CdKey(spec, id)]
        if off == nil then off = true end
        if sp and (all or not off) then
            base = base or sp.cd
            local cd = floor(mmax(CD_MIN, mmin(CD_MAX, base)))
            local sw = sp.swap
            if sw and sw.specs and not sw.specs[spec] then sw = nil end
            local show = (sw and sw.likely) and sw.id or id
            out[#out + 1] = { id = id, show = show, cd = cd, base = base, spell = sp, off = off, swap = sw,
                charges = charges, spec = spec, at = rank and (rank[id] or #order + i) or i }
        end
    end
    if rank then tsort(out, function(a, b) return a.at < b.at end) end
    return out
end

local function Icon(id)
    local get = _G.C_Spell and _G.C_Spell.GetSpellTexture
    if get then
        local ok, _, own = pcall(get, id)
        if ok and own and not secret(own) and type(own) == "number" and own > 0 then return own end
    end
    return CD.CdSpellTexture(id)
end

local ClassOf, ClassRGB = CD.ClassOf, CD.ClassRGB

local function NameOf(unit)
    local ok, name = pcall(UnitName, unit)
    if not ok then return nil end
    return name
end

local function Key(unit)
    local ok, guid = pcall(UnitGUID, unit)
    if ok and not secret(guid) and guid then return guid end
    return unit
end

local function RoleOf(unit)
    local ok, role = pcall(UnitGroupRolesAssigned, unit)
    if ok and not secret(role) and type(role) == "string" then return role end
    return nil
end

local T0 = GetTime() - 1024
local function Now() return floor(GetTime() - T0 + 0.5) end

local holder, layer, meter, sensHost, arcHost
local QueueRefresh, RefreshSoon

local swipe = { failHidden = 0, failOpen = 0, hidden = 0, checks = 0, bad = 0, last = 0, try = 0 }
local slots, members = {}, {}
local built, failed, waitBuild, pending, fought = false, nil, false, false, false
local selfSensors = false
local ticker, lastN
local stats = { reads = 0, secret = 0, errors = 0, edges = 0, own = 0, ownHidden = 0, quick = 0, quickEdges = 0,
    zoneGiven = 0, zoneMine = 0, zoneHidden = 0, zoneShared = 0, group = 0, groupHidden = 0, fromGuid = 0,
    synced = 0, syncSent = 0, zoneUndone = 0 }
local specByGUID = {}

local function Fault(err)
    stats.errors = stats.errors + 1
    stats.lastErr = tostring(err)
end

local swaps = { byGUID = {}, stale = {}, ids = {}, all = {}, bySpec = {}, misses = {}, reads = 0, asks = 0 }
local zone = { want = {}, seen = {}, at = {}, known = {}, last = {}, synced = {}, mine = {}, lit = {}, owners = {} }
local sync = {}
local charge = { try = 0, pool = {}, LO = -0.02, HI = 1.02, H = 520 }
local exact = { on = {}, want = {}, updates = 0, reads = 0, ev = { other = 0, named = 0, charges = 0, all = 0 } }

do
    local Want = CD.TalentWant
    for _, c in ipairs(CLASSES) do
        for _, spec in ipairs(c.specs) do
            local ids = {}
            for _, e in ipairs(SPECS[spec] or {}) do ids[#ids + 1] = type(e) == "table" and e[1] or e end
            for _, id in ipairs(ids) do
                local sp = SPELLS[id]
                local sw = sp and sp.swap
                if sw and (not sw.specs or sw.specs[spec]) then
                    for talent in pairs(sw.talents) do Want(swaps, c.token, talent) end
                    swaps.bySpec[spec] = true
                end
                for _, mod in ipairs(sp and sp.mods or {}) do
                    if mod[1] then
                        Want(swaps, c.token, mod[1])
                        swaps.bySpec[spec] = true
                    end
                end
                if sp then
                    for _, tal in pairs({ sp.shortIf, sp.chargeIf, sp.proc and sp.proc.talent or nil }) do
                        Want(swaps, c.token, tal)
                        swaps.bySpec[spec] = true
                    end
                end
            end
        end
    end

    local function Taken(ranks, set)
        local on
        for talent in pairs(set) do
            local rank = ranks[talent]
            if type(rank) == "number" then
                if rank > 0 then return true end
                on = false
            end
        end
        return on
    end

    local function Mine(sw, id)
        local on
        local get = _G.C_Spell and _G.C_Spell.GetOverrideSpell
        if get and sw.id ~= id then
            local ok, ov = pcall(get, id)
            if ok and type(ov) == "number" and not secret(ov) then on = (ov == sw.id) end
        end
        if on then return true end
        for talent in pairs(sw.talents) do
            local known = CD.Ask(C_SpellBook.IsSpellKnown, talent)
            if known then return true end
            if known == false then on = false end
        end
        return on
    end

    swaps.Own = function(class)
        local own = swaps.own
        if not own then
            local config = CD.TalentConfig()
            local ok, read = false, nil
            if config then ok, read = pcall(CD.TalentRanks, swaps, class, config) end
            own = (ok and read) or {}
            swaps.own = own
        end
        return own
    end

    swaps.Wanted = function(m)
        local guid = m.guid
        if m.fake or not guid or not swaps.ids[m.class or ""] or (m.spec and not swaps.bySpec[m.spec]) then return false end
        if GetCfg().talents == false or not CD.InInstance() then return false end
        local T = _G.C_Traits
        if not (T and T.GetConfigInfo and T.GetNodeInfo) then return false end
        return swaps.byGUID[guid] == nil or swaps.stale[guid] == true
    end

    swaps.Stale = function(m)
        if m.guid and swaps.byGUID[m.guid] then swaps.stale[m.guid] = true end
        m.swapMiss = nil
    end

    swaps.Again = function()
        for guid in pairs(swaps.byGUID) do swaps.stale[guid] = true end
        for _, s in ipairs(slots) do
            if s.member then s.member.tries = nil end
        end
    end

    swaps.Read = function(m, spec)
        local guid = m.guid
        local want = guid and swaps.ids[m.class or ""]
        spec = spec or m.spec
        if not want or (spec and not swaps.bySpec[spec]) or GetCfg().talents == false then return false end
        local ok, got = pcall(CD.TalentRanks, swaps, m.class)
        if not ok then
            Fault(got)
            got = nil
        end
        local old = swaps.byGUID[guid]
        if not got then
            m.swapMiss = (m.swapMiss or 0) + 1
            if m.swapMiss < 3 then return false end
            got = old or {}
        end
        swaps.reads = swaps.reads + 1
        swaps.byGUID[guid], swaps.stale[guid], m.swapMiss = got, nil, nil
        for _, id in ipairs(want) do
            if (old and old[id]) ~= got[id] then return true end
        end
        return false
    end

    swaps.Mark = function(list, s, m)
        local ranks, how
        if GetCfg().talents ~= false then
            if s.index == 1 then
                ranks, how = swaps.Own(m.class), "your talents"
            elseif m.guid and swaps.byGUID[m.guid] then
                ranks, how = swaps.byGUID[m.guid], "their talents"
            end
        end
        m.gated = nil
        for i = #list, 1, -1 do
            local def = list[i]
            local sw = def.swap
            local keep = true
            if def.spell.selfOnly and s.index ~= 1 then
                tremove(list, i)
                keep, sw = false, nil
            end
            if sw then
                local on, said
                if s.index == 1 then on, said = Mine(sw, def.id), "your talents" end
                if on == nil and ranks then on, said = Taken(ranks, sw.talents), how end
                if on == nil then on, said = sw.likely and true or false, "assumed, talents not read" end
                if not on and m.has[def.id] then on, said = true, "they shared it" end
                if not sw.gate then
                    def.show, def.how = on and sw.id or def.id, said
                elseif on then
                    def.how = said
                else
                    tremove(list, i)
                    keep = false
                    m.gated = format("%s (%s)%s", CD.CdSpellName(def.id), said, m.gated and (", " .. m.gated) or "")
                end
            end
            local sp = def.spell
            if keep and ranks then
                local cd = sp.mods and CD.TalentLength(sp.cd, sp.mods, ranks, def.spec)
                if cd then def.cd, def.cdHow = cd, how end
                if sp.shortIf then def.noShort = ranks[sp.shortIf] == 0 or nil end
                if def.charges and sp.chargeIf and ranks[sp.chargeIf] == 0 then def.charges = nil end
                if sp.proc then def.noProc = ranks[sp.proc.talent] == 0 or nil end
            end
        end
    end
end

local function PerUnit(region)
    local es = region:GetEffectiveScale()
    local _, ph = GetPhysicalScreenSize()
    if type(es) ~= "number" or secret(es) or es <= 0 or type(ph) ~= "number" or ph <= 0 then return nil end
    return es * ph / 768
end

local metrics, strips = {}, {}

local function Height(text)
    meter:SetText(text)
    local h = meter:GetStringHeight()
    if type(h) ~= "number" or secret(h) or h <= 0 then return nil end
    return h
end

local function LineMetrics(font, size)
    local ppu = PerUnit(layer)
    local key = format("%s|%s|%.4f", tostring(font), tostring(size), ppu or 0)
    local m = metrics[key]
    if m then return m[1], m[2], m[3] end
    meter:SetFont(font, size, "OUTLINE")
    meter:SetSpacing(0)
    local one, nine = Height("0"), Height("0\n0\n0\n0\n0\n0\n0\n0\n0")
    if not (one and nine and nine > one) then return size, size, 0 end
    local step, gap = (nine - one) / 8, 0
    local px = ppu and step * ppu
    if px and abs(px - floor(px + 0.5)) > 0.02 then
        local base = step
        for want = ceil(px), ceil(px) + 1 do
            local s = want / ppu - base
            meter:SetSpacing(s)
            nine = Height("0\n0\n0\n0\n0\n0\n0\n0\n0")
            local got = nine and nine > one and (nine - one) / 8 * ppu
            if got and abs(got - floor(got + 0.5)) <= 0.02 then
                step, gap = got / ppu, s
                break
            end
        end
        meter:SetSpacing(0)
    end
    metrics[key] = { step, one, gap }
    return step, one, gap
end

local function StripText(cd)
    local s = strips[cd]
    if s then return s end
    local out = {}
    for r = cd, 1, -1 do
        out[#out + 1] = r >= 60 and format("%d:%02d", floor(r / 60), r % 60) or tostring(r)
    end
    s = tconcat(out, "\n")
    strips[cd] = s
    return s
end

local GLOW_EDGES = {
    { "TOPLEFT", "TOPRIGHT", "SetHeight" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight" },
    { "TOPLEFT", "BOTTOMLEFT", "SetWidth" }, { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth" },
}

local function NewArc(wide)
    local arc = CreateFrame("StatusBar", nil, wide and layer or arcHost)
    arc:SetStatusBarTexture(WHITE)
    arc:SetStatusBarColor(0, 0, 0, 0)
    arc:SetOrientation("VERTICAL")
    if wide then arc:SetSize(1, ARC) else arc:SetSize(1 / ARC, 1) end
    arc:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    arc:SetMinMaxValues(0, 1)
    arc:SetValue(1)
    local gap = arcHost:CreateTexture(nil, "BACKGROUND")
    gap:SetColorTexture(0, 0, 0, 0)
    gap:SetPoint("BOTTOM", arc:GetStatusBarTexture(), "TOP", 0, 0)
    gap:SetPoint("TOP", arc, "TOP", 0, 0)
    gap:SetWidth(1 / ARC)
    return arc, gap
end

-- SetPropagateMouseClicks is blocked in combat; cells built mid-fight (roster change) wait for regen.
local propWait = setmetatable({}, { __mode = "k" })
local propEvents = CreateFrame("Frame")
propEvents:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    for c in pairs(propWait) do c:SetPropagateMouseClicks(true) end
    wipe(propWait)
end)

local function PropagateClicks(c)
    if InCombatLockdown() then
        propWait[c] = true
        propEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    c:SetPropagateMouseClicks(true)
end

local function NewCell(row)
    local c = CreateFrame("Frame", nil, row)
    c:Hide()
    c.icon = CD.PixelBorderIcon(c)
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c:SetScript("OnEnter", function(self)
        local tip = _G.GameTooltip
        if not (self.tipOn and tip) then return end
        tip:SetOwner(self, "ANCHOR_RIGHT")
        if self.tipItem then tip:SetItemByID(self.tipItem) else tip:SetSpellByID(self.tipID) end
        tip:Show()
    end)
    c:SetScript("OnLeave", function(self)
        local tip = _G.GameTooltip
        if tip and tip:IsOwned(self) then tip:Hide() end
    end)
    PropagateClicks(c)
    c:SetScript("OnMouseUp", function(self, button)
        if button ~= "LeftButton" or not self.unit or CD.IsUnlocked("cds") then return end
        local name = GetUnitName(self.unit, true)
        if secret(name) or not name then return CD.Print("can't whisper: the game hides that player's name right now") end
        if C_ChatInfo.InChatMessagingLockdown() then
            return CD.Print("whispers are blocked during boss fights; use a request macro instead")
        end
        C_ChatInfo.SendChatMessage(C_Spell.GetSpellName(self.tipID) or "", "WHISPER", nil, name)
    end)

    local glow = CreateFrame("Frame", nil, c)
    glow:SetAllPoints(c)
    glow:SetAlpha(0)
    for _, e in ipairs(GLOW_EDGES) do
        local edge = glow:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(1, 0.82, 0.1, 1)
        edge:SetPoint(e[1], glow, e[1], 0, 0)
        edge:SetPoint(e[2], glow, e[2], 0, 0)
        edge[e[3]](edge, 2)
    end
    c.glow = glow

    local clip = CreateFrame("Frame", nil, layer)
    clip:SetClipsChildren(true)
    clip:Hide()
    local cover = CreateFrame("Frame", nil, clip)
    cover:SetAllPoints(clip)
    local win = CreateFrame("Frame", nil, layer)
    win:SetClipsChildren(true)
    win:Hide()
    c.clip, c.win, c.cover = clip, win, cover
    c.pos, c.fill, c.text, c.strip, c.shade, c.dim = {}, {}, {}, {}, {}, {}
    c.veil, c.grey, c.gate = {}, {}, {}
    c.arc, c.gap = {}, {}
    for k = 1, 2 do
        local pos = CreateFrame("StatusBar", nil, layer)
        pos:SetStatusBarTexture(WHITE)
        pos:SetStatusBarColor(0, 0, 0, 0)
        pos:SetOrientation("VERTICAL")
        pos:SetMinMaxValues(0, 1)
        pos:SetValue(1)
        local fill = pos:GetStatusBarTexture()
        local gate = CreateFrame("StatusBar", nil, layer)
        gate:SetStatusBarTexture(WHITE)
        gate:SetStatusBarColor(0, 0, 0, 0)
        gate:SetOrientation("VERTICAL")
        gate:SetMinMaxValues(0, 1)
        gate:SetValue(1)
        c.gate[k] = gate
        local text = CreateFrame("Frame", nil, win)
        text:SetAllPoints(win)
        text:SetAlpha(0)
        local strip = text:CreateFontString(nil, "OVERLAY")
        strip:SetJustifyH("CENTER")
        strip:SetPoint("BOTTOM", fill, "TOP", 0, 0)
        local veil = CreateFrame("Frame", nil, cover)
        veil:SetClipsChildren(true)
        veil:SetAlpha(0)
        local grey = veil:CreateTexture(nil, "ARTWORK")
        grey:SetAllPoints(c.icon)
        grey:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        grey:SetDesaturated(true)
        grey:SetVertexColor(GREY, GREY, GREY)
        local shade = CreateFrame("Frame", nil, clip)
        shade:SetAllPoints(clip)
        shade:SetAlpha(0)
        local dim = shade:CreateTexture(nil, "ARTWORK")
        dim:SetTexture(WHITE)
        dim:SetVertexColor(0, 0, 0, DIM)
        dim:SetAllPoints(c.icon)
        dim:Hide()
        c.pos[k], c.fill[k], c.text[k], c.strip[k], c.shade[k], c.dim[k] = pos, fill, text, strip, shade, dim
        c.veil[k], c.grey[k] = veil, grey
    end
    return c
end

local function Scrap(c)
    c:Hide()
    c.clip:Hide()
    c.win:Hide()
    for k = 1, 2 do
        c.pos[k]:Hide()
        c.gate[k]:Hide()
        if c.arc[k] then c.arc[k]:Hide() end
    end
end

local function Unit(cd) return mmax(1, ceil(cd / CODES)) end

local function Dress(c, def, cfg, size, text)
    size = CD.PixelSize(size or cfg.size or 28, c)
    c:SetSize(size, size)
    local level = c:GetFrameLevel()
    local tex = Icon(def.show or def.id)
    c.clip:SetFrameLevel(level + 1)
    c.cover:SetFrameLevel(level + 3)
    c.win:SetFrameLevel(level + 5)
    c.glow:SetFrameLevel(level + 8)
    c.icon:SetTexture(tex)
    c.tipID, c.tipItem = def.show or def.id, def.spell and def.spell.item or nil
    local tipOn, clickOn = cfg.tooltip == true, cfg.clickWhisper ~= false
    if c.tipOn ~= tipOn or c.clickOn ~= clickOn then
        c.tipOn, c.clickOn = tipOn, clickOn
        c:SetMouseClickEnabled(clickOn)
        c:SetMouseMotionEnabled(tipOn)
        local tip = _G.GameTooltip
        if not tipOn and tip and tip:IsOwned(c) then tip:Hide() end
    end
    for k = 1, 2 do
        c.veil[k]:SetFrameLevel(level + 3)
        c.shade[k]:SetFrameLevel(level + 4)
        c.text[k]:SetFrameLevel(level + 6)
        c.grey[k]:SetTexture(tex)
    end
    local font, ts = CD.GetFont(), text or cfg.textSize or 12
    local step, one, gap = LineMetrics(font, ts)
    c.ts = ts
    local chg = def.charges and true or false
    local radial = swipe.on == true
    local sig = tconcat({ tostring(font), ts, def.cd, size, format("%.3f", step), format("%.3f", one),
        radial and (swipe.wide and "w" or "r") or "f", swipe.turn and "t" or "", swipe.mirror and "m" or "",
        chg and "c" or "" }, "|")
    if c.sig == sig then return end
    local cd, u = def.cd, Unit(def.cd)
    c.chg, c.wz = chg, nil
    c.win:SetAlpha(1)
    c.cover:SetAlpha(1)
    charge.Dress(c, chg, font, ts)
    local line = mmin(one, step)
    local jump = size + 4
    c.clip:ClearAllPoints()
    c.clip:SetPoint("TOPLEFT", c, "TOPLEFT", -2, 2)
    c.clip:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 2, -2)
    c.win:ClearAllPoints()
    c.win:SetPoint("CENTER", c, "CENTER", 0, 0)
    c.win:SetSize(size + 6, line)
    c.line, c.seat = line, nil
    for k = 1, 2 do
        local pos, strip, dim, veil, gate = c.pos[k], c.strip[k], c.dim[k], c.veil[k], c.gate[k]
        local edge = gate:GetStatusBarTexture()
        pos:SetMinMaxValues(0, 1)
        pos:SetValue(1)
        pos:ClearAllPoints()
        pos:SetPoint("BOTTOM", c.win, "BOTTOM", 0, -(cd - 1 + u) * step)
        pos:SetSize(1, 255 * u * step)
        strip:SetFont(font, ts, "OUTLINE")
        strip:SetSpacing(gap)
        strip:SetTextColor(1, 1, 1)
        strip:SetText(StripText(cd))
        gate:SetMinMaxValues(0, 1)
        gate:SetValue(1)
        gate:ClearAllPoints()
        gate:SetPoint("BOTTOM", c.icon, "BOTTOM", 0, -(cd - 1 + u) * jump)
        gate:SetSize(1, 255 * u * jump)
        veil:ClearAllPoints()
        veil:SetPoint("BOTTOM", edge, "TOP", 0, -3)
        veil:SetPoint("TOP", edge, "TOP", 0, (cd - 1) * jump + size + 1)
        veil:SetWidth(jump)
        if radial then
            if c.arcWide ~= swipe.wide or not c.arc[k] then
                if c.arc[k] then c.arc[k]:Hide() end
                c.arc[k], c.gap[k] = NewArc(swipe.wide)
            end
            dim:SetRotation(swipe.turn and 0 or pi)
            dim:SetRadialProgressBarReverse(not swipe.mirror)
            dim:SetRadialProgressBarPercent(1)
            dim:Show()
        else
            if c.arc[k] then
                dim:ClearRadialProgressBar()
                dim:SetRotation(0)
            end
            dim:Hide()
        end
    end
    if radial then c.arcWide = swipe.wide end
    c.sig = sig
end

local function SeatNow(c)
    local line, ppu = c.line, PerUnit(c)
    if not (line and ppu) then return end
    local _, y = c:GetCenter()
    local seat = 0.25 / ppu
    if type(y) == "number" and not secret(y) then
        local base = (y - line / 2) * ppu
        if c.seat then
            local at = base + c.seat * ppu
            if abs(at - floor(at) - 0.25) < 0.1 then return end
        end
        local f = base - floor(base)
        seat = ((f < 0.75 and 0.25 or 1.25) - f) / ppu
    elseif c.seat then
        return
    end
    c.win:SetPoint("CENTER", c, "CENTER", 0, seat)
    c.seat = seat
end

local function Seat(c)
    local ok, err = pcall(SeatNow, c)
    if not ok then Fault(err) end
end

local function Clear(t, n)
    local a, b = t.slot[1], t.slot[2]
    a.c, a.v, a.epoch = 1, 0, n
    b.c, b.v, b.epoch = 1, 0, n
    t.cur = 1
    if t.charges then
        t.b, t.a0, t.a1, t.a2, t.f1, t.f2, t.legacy = 0, 0, 0, 1, nil, nil, nil
        charge.WriteCmp(t)
    end
end

local function Roll(t, n)
    local k = t.cur
    if n - t.slot[k].epoch < t.P then return false end
    k = 3 - k
    local sl = t.slot[k]
    sl.c, sl.v, sl.epoch = 1, 0, n
    t.cur = k
    return true
end

local function Stamp(t, n)
    local code = floor((n - t.slot[t.cur].epoch) / t.u)
    local low = t.charges and 1 or 0
    if code < low then code = low elseif code > CODES then code = CODES end
    return (255 - code) / 255
end

local function Left(t, sl, n)
    local code = 255 - floor(sl.c * 255 + 0.5)
    return t.cd - ((n - sl.epoch) - t.u * code)
end

local function Range(c, k, sl, u, n)
    local m = (254 - (n - sl.epoch) / u) / 255
    c.pos[k]:SetMinMaxValues(m, m + 1)
    c.gate[k]:SetMinMaxValues(m, m + 1)
end

local function Clock() return GetTime() - T0 + 0.5 end

local function Sweep(c, k, sl, t, now)
    local span = 255 * t.u
    local m = 1 - (now - sl.epoch) / span
    c.arc[k]:SetMinMaxValues(m, m + t.cd / span)
    local h = c.gap[k]:GetHeight()
    if secret(sl.c) then
        c.dim[k]:SetRadialProgressBarPercent(h)
        swipe.hidden = swipe.hidden + 1
        return
    end
    local r = (t.cd - (now - sl.epoch) + t.u * (255 - floor(sl.c * 255 + 0.5))) / t.cd
    if r < 0 then r = 0 elseif r > 1 then r = 1 end
    c.dim[k]:SetRadialProgressBarPercent(r)
    if type(h) == "number" and not secret(h) then
        swipe.checks, swipe.last = swipe.checks + 1, abs(h - r)
        if swipe.last > 0.05 then swipe.bad = swipe.bad + 1 end
    end
end

local function Arc(c, k, sl, t, now)
    local ok, err = pcall(Sweep, c, k, sl, t, now)
    local key = secret(sl.c) and "failHidden" or "failOpen"
    if ok then
        swipe[key] = 0
        return
    end
    Fault(err)
    swipe[key] = swipe[key] + 1
    if swipe[key] >= 5 then
        swipe.on, swipe.why = false, tostring(err)
        QueueRefresh()
    end
end

local function WriteSlot(c, k, sl, u, n)
    c.pos[k]:SetMinMaxValues(0, 1)
    c.pos[k]:SetValue(sl.c)
    c.gate[k]:SetMinMaxValues(0, 1)
    c.gate[k]:SetValue(sl.c)
    c.text[k]:SetAlpha(sl.v)
    c.veil[k]:SetAlpha(sl.v)
    c.shade[k]:SetAlpha(sl.v)
    Range(c, k, sl, u, n)
    local arc = c.arc[k]
    if arc then
        arc:SetMinMaxValues(0, 1)
        arc:SetValue(sl.c)
    end
end

local function PushCell(t, c, n)
    local arc = swipe.on and c.arc[1] and (not c.chg or charge.Wedge(t, c))
    for k = 1, 2 do
        local ok, err = pcall(WriteSlot, c, k, t.slot[k], t.u, n)
        if not ok then Fault(err) end
        if arc then Arc(c, k, t.slot[k], t, Clock()) end
    end
    if c.chg and not t.exact then
        local ok, err = pcall(charge.Cell, t, c, n)
        if not ok then Fault(err) end
    end
end

local function Push(t)
    t.redraw = nil
    local n = Now()
    if t.cell then PushCell(t, t.cell, n) end
    if t.twin then PushCell(t, t.twin, n) end
end

local function StartPlain(t, n)
    Roll(t, n)
    local sl, other = t.slot[t.cur], t.slot[3 - t.cur]
    sl.c, sl.v, other.v = Stamp(t, n), 1, 0
end

local function Plain(v)
    if secret(v) then return "hidden" end
    if type(v) == "number" then return format("%.3f", v) end
    return tostring(v)
end

local function CheckSwipe()
    local want = swipe.want
    if want then
        for _, pr in ipairs(swipe.probe) do
            local ok, h = pcall(pr.gap.GetHeight, pr.gap)
            pr.got = ok and h or nil
            if ok and type(h) == "number" and not secret(h) and abs(h - (1 - want)) < 0.02 then
                swipe.on, swipe.wide = true, pr.wide
                QueueRefresh()
                return
            end
        end
        if swipe.try >= #PROBE then
            swipe.on = false
            swipe.why = format("a bar set to %.3f read back as %s and %s", 1 - want, Plain(swipe.probe[1].got), Plain(swipe.probe[2].got))
            QueueRefresh()
            return
        end
    end
    swipe.try = swipe.try + 1
    swipe.want = PROBE[swipe.try]
    for _, pr in ipairs(swipe.probe) do
        pr.arc:SetMinMaxValues(0, 1)
        pr.arc:SetValue(swipe.want)
    end
end

local function SweepAll()
    local now = Clock()
    for i = 1, #slots do
        local s = slots[i]
        for j = 1, MAX do
            local t = s.tr[j]
            local c = t and t.cell
            if c and c.arc[1] and (not c.chg or charge.Wedge(t, c)) then
                for k = 1, 2 do
                    local sl = t.slot[k]
                    if secret(sl.v) or sl.v ~= 0 then Arc(c, k, sl, t, now) end
                end
            end
            local w = t and t.twin
            if w and w.arc[1] and not w.chg then
                for k = 1, 2 do
                    local sl = t.slot[k]
                    if secret(sl.v) or sl.v ~= 0 then Arc(w, k, sl, t, now) end
                end
            end
        end
    end
end

local function SwipeLine()
    if swipe.on == nil then return "not checked yet" end
    if not swipe.on then return "off: " .. tostring(swipe.why) end
    return format("on (%s bar) | open timers checked %d, off by over 5%% %d, last off by %.4f | hidden timers drawn %d",
        swipe.wide and "screen-size" or "small", swipe.checks, swipe.bad, swipe.last, swipe.hidden)
end

local function Tick()
    local n = Now()
    if swipe.on == nil and swipe.probe then CheckSwipe() end
    if charge.ok == nil and charge.probe then
        local ok, err = pcall(charge.Check)
        if not ok then charge.ok, charge.why = false, tostring(err) end
    end
    if swipe.on then SweepAll() end
    if n == lastN then return end
    lastN = n
    local any = false
    for i = 1, #slots do
        local s = slots[i]
        for j = 1, MAX do
            local t = s.tr[j]
            local c = t and t.cell
            if c then
                any = true
                if Roll(t, n) then Push(t) end
                if t.exact then
                    exact.Read(t)
                    exact.Update(t)
                elseif t.charges then
                    local moved, refused = charge.Try(charge.Tick, t, n)
                    if moved or refused then Push(t) end
                end
                local running = false
                for k = 1, 2 do
                    local sl = t.slot[k]
                    if secret(sl.v) or sl.v ~= 0 then
                        if not secret(sl.v) and not secret(sl.c) and Left(t, sl, n) <= -LINGER then
                            sl.v = 0
                            if t.loop then charge.Start(t, n) end
                            Push(t)
                        else
                            local ok, err = pcall(Range, c, k, sl, t.u, n)
                            if not ok then Fault(err) end
                            if t.twin then
                                ok, err = pcall(Range, t.twin, k, sl, t.u, n)
                                if not ok then Fault(err) end
                            end
                            running = true
                        end
                    end
                end
                if running then
                    Seat(c)
                    if t.twin then Seat(t.twin) end
                end
            end
        end
        local m = s.member
        if i > 1 and m and not m.fake then
            if CD.Ask(_G.UnitIsVisible, s.unit) == false or CD.Ask(_G.UnitIsConnected, s.unit) == false then
                s.away = true
            elseif s.away then
                s.away = nil
                stats.backs = (stats.backs or 0) + 1
                zone.Stale(s)
                QueueRefresh()
            end
        end
    end
    if not any and ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function EnsureTicker()
    lastN = nil
    if not ticker then ticker = C_Timer.NewTicker(TICK, Tick) end
end

local function Pick(cur, dual, short, a, b)
    if not dual then return EvalBool(cur, a, b) end
    if dual == "any" then
        local r = EvalBool(cur, a, b)
        for i = 1, short.n do r = EvalBool(short[i], a, r) end
        return r
    end
    return EvalBool(cur, EvalBool(short, b, a), b)
end

local function State(cur, dual, short)
    if secret(cur) then return false, false end
    if dual == "any" then
        local up = cur and true or false
        for i = 1, short.n do
            local v = short[i]
            if secret(v) then return false, false end
            if v then up = true end
        end
        return true, up
    end
    if secret(short) then return false, false end
    return true, (cur and not (dual and short)) and true or false
end

charge.New = function()
    local cmp = tremove(charge.pool)
    if cmp then return cmp end
    local bar = CreateFrame("StatusBar", nil, layer)
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(0, 0, 0, 0)
    bar:SetOrientation("VERTICAL")
    bar:SetSize(1, charge.H)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    bar:SetMinMaxValues(charge.LO, charge.HI)
    bar:SetValue(1)
    local probe = CreateFrame("Frame", nil, layer)
    probe:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
    probe:SetPoint("TOPRIGHT", bar:GetStatusBarTexture(), "TOPRIGHT", 0, 0)
    return { bar = bar, probe = probe }
end

charge.Free = function(t)
    local cmp = t.cmp
    if not cmp then return end
    t.cmp = nil
    local pool = charge.pool
    pool[#pool + 1] = cmp[1]
    pool[#pool + 1] = cmp[2]
    pool[#pool + 1] = cmp.b
end

charge.Ensure = function(t)
    if t.cmp then return end
    t.cmp = { charge.New(), charge.New(), b = charge.New() }
    charge.WriteCmp(t)
end

charge.WriteCmp = function(t)
    local cmp = t.cmp
    if not cmp then return end
    for k = 1, 2 do
        local ok, err = pcall(cmp[k].bar.SetValue, cmp[k].bar, t.slot[k].c)
        if not ok then Fault(err) end
    end
    local ok, err = pcall(cmp.b.bar.SetValue, cmp.b.bar, t.b or 0)
    if not ok then Fault(err) end
end

charge.Past = function(cmp, v)
    local bottom = cmp.bar:GetBottom()
    local _, y = _G.GetCursorPosition()
    local es = cmp.probe:GetEffectiveScale()
    if type(bottom) ~= "number" or secret(bottom) or type(y) ~= "number" or secret(y)
        or type(es) ~= "number" or secret(es) or es <= 0 then
        return nil
    end
    local at = bottom + charge.H * (v - charge.LO) / (charge.HI - charge.LO)
    return cmp.probe:IsMouseOver(y / es - at, -1e5, -1e5, 1e5)
end

charge.Th = function(t, sl, n)
    local th = (254.5 - floor((n - sl.epoch - t.cd) / t.u)) / 255
    if th > 254.5 / 255 then th = 254.5 / 255 end
    return th
end

charge.Fin = function(t, k, n)
    local sl = t.slot[k]
    if not secret(sl.c) then
        if sl.c == 1 or Left(t, sl, n) <= 0 then return true end
        if not secret(sl.v) and sl.v == 0 then return true end
        return false
    end
    local cmp = t.cmp and t.cmp[k]
    if charge.ok ~= true or not cmp then return nil end
    return charge.Past(cmp, charge.Th(t, sl, n))
end

charge.Has = function(t)
    if not secret(t.b) then return (t.b or 0) > 0.5 end
    local cmp = t.cmp and t.cmp.b
    if charge.ok ~= true or not cmp then return nil end
    return charge.Past(cmp, 0.5)
end

charge.Plain = function(t)
    if secret(t.b) then return false end
    for k = 1, 2 do
        local sl = t.slot[k]
        if secret(sl.c) or secret(sl.v) then return false end
    end
    return true
end

charge.Count = function(t, n)
    local run = not (charge.Fin(t, 1, n) and charge.Fin(t, 2, n))
    local have = run and ((t.b or 0) > 0.5 and 0 or 1) or 2
    t.a0, t.a1, t.a2 = have == 0 and 1 or 0, have == 1 and 1 or 0, have == 2 and 1 or 0
end

charge.Start = function(t, n)
    StartPlain(t, n)
    if not t.charges then return end
    t.b = 1
    charge.Count(t, n)
    charge.WriteCmp(t)
end

charge.Try = function(fn, t, ...)
    local ok, r = pcall(fn, t, ...)
    if ok then return r end
    Fault(r)
    t.legacy = true
    return nil, true
end

charge.UsePlain = function(t, n)
    Roll(t, n)
    if charge.Fin(t, 1, n) and charge.Fin(t, 2, n) then
        local sl, other = t.slot[t.cur], t.slot[3 - t.cur]
        sl.c, sl.v, other.v, t.b = Stamp(t, n), 1, 0, 0
    elseif (t.b or 0) < 0.5 then
        t.b = 1
    end
    charge.Count(t, n)
    charge.WriteCmp(t)
end

charge.Use = function(t, cur, dual, short, prev, prevShort, open, n)
    if open and charge.Plain(t) then
        charge.UsePlain(t, n)
        return true
    end
    local f1, f2 = charge.Fin(t, 1, n), charge.Fin(t, 2, n)
    if f1 == nil or f2 == nil then
        t.legacy = true
        return false
    end
    local sl, other = t.slot[t.cur], t.slot[3 - t.cur]
    local c = EvalBool(f1, EvalBool(f2, Stamp(t, n), sl.c), sl.c)
    local v = EvalBool(f1, EvalBool(f2, 1, sl.v), sl.v)
    local o = EvalBool(f1, EvalBool(f2, 0, other.v), other.v)
    local b = EvalBool(f1, EvalBool(f2, 0, 1), 1)
    local a1 = EvalBool(f1, EvalBool(f2, 1, 0), 0)
    local function Set(old, new)
        local x = new
        if not open then x = Pick(cur, dual, short, Pick(prev, dual, prevShort, old, new), old) end
        return x
    end
    sl.c, sl.v, other.v = Set(sl.c, c), Set(sl.v, v), Set(other.v, o)
    t.a0, t.a1, t.a2, t.b = Set(t.a0, b), Set(t.a1, a1), Set(t.a2, 0), Set(t.b, b)
    charge.WriteCmp(t)
    return true
end

charge.Fall = function(t, a, x)
    local q = EvalBool(t.f1, EvalBool(t.f2, a, x), x)
    return EvalBool(t.p1, EvalBool(t.p2, x, q), q)
end

charge.TickPlain = function(t, n)
    local moved = false
    if (t.b or 0) > 0.5 then
        local run, fin = false, nil
        for k = 1, 2 do
            local sl = t.slot[k]
            if sl.v ~= 0 and sl.c ~= 1 then
                local left = Left(t, sl, n)
                if left > 0 then
                    run = true
                elseif not fin or n + left > fin then
                    fin = n + left
                end
            end
        end
        if not run then
            if fin then
                local sl, other = t.slot[t.cur], t.slot[3 - t.cur]
                sl.c, sl.v, other.v = Stamp(t, fin), 1, 0
            end
            t.b, moved = 0, true
        end
    end
    local a0, a1, a2 = t.a0, t.a1, t.a2
    charge.Count(t, n)
    if a0 ~= t.a0 or a1 ~= t.a1 or a2 ~= t.a2 then moved = true end
    t.f1, t.f2 = charge.Fin(t, 1, n), charge.Fin(t, 2, n)
    if moved then charge.WriteCmp(t) end
    return moved
end

charge.Tick = function(t, n)
    if charge.Plain(t) then
        t.legacy = nil
        return charge.TickPlain(t, n)
    end
    if t.legacy then return false end
    local f1, f2, has = charge.Fin(t, 1, n), charge.Fin(t, 2, n), charge.Has(t)
    if f1 == nil or f2 == nil or has == nil then
        if charge.ok ~= nil then
            t.legacy = true
            return true
        end
        return false
    end
    local p1, p2 = t.f1, t.f2
    t.f1, t.f2 = f1, f2
    if p1 == nil or p2 == nil then return false end
    t.p1, t.p2 = p1, p2
    local sl, other = t.slot[t.cur], t.slot[3 - t.cur]
    local Fall = charge.Fall
    sl.c = Fall(t, EvalBool(has, Stamp(t, n), sl.c), sl.c)
    sl.v = Fall(t, EvalBool(has, 1, sl.v), sl.v)
    other.v = Fall(t, EvalBool(has, 0, other.v), other.v)
    t.a0 = Fall(t, 0, t.a0)
    t.a1 = Fall(t, EvalBool(has, 1, 0), t.a1)
    t.a2 = Fall(t, EvalBool(has, 0, 1), t.a2)
    t.b = Fall(t, 0, t.b)
    charge.WriteCmp(t)
    return true
end

charge.Reload = function(t, c, n)
    local at
    if not t.legacy and charge.Plain(t) then
        for k = 1, 2 do
            local sl = t.slot[k]
            if sl.v ~= 0 and sl.c ~= 1 then
                local s = sl.epoch + t.u * (255 - floor(sl.c * 255 + 0.5))
                if s + t.cd > n and (not at or s > at) then at = s end
            end
        end
    end
    if at == c.rcAt and t.cd == c.rcCd then return end
    c.rcAt, c.rcCd = at, t.cd
    if at then
        c.rc:SetCooldown(T0 - 0.5 + at, t.cd)
    else
        c.rc:Clear()
    end
end

charge.Wedge = function(t, c)
    if not t.exact and (t.legacy or not charge.Plain(t)) then
        c.wz = nil
        return true
    end
    if not c.wz then
        c.wz = true
        for k = 1, 2 do c.dim[k]:SetRadialProgressBarPercent(0) end
    end
    return false
end

charge.Cell = function(t, c, n)
    local b, a0, a1, a2 = t.b or 0, t.a0 or 0, t.a1 or 0, t.a2 or 1
    if t.legacy then b, a0, a1, a2 = 1, 0, 0, 0 end
    c.win:SetAlpha(b)
    c.cover:SetAlpha(b)
    c.cnt[1]:SetAlpha(a0)
    c.cnt[2]:SetAlpha(a1)
    c.cnt[3]:SetAlpha(a2)
    charge.Reload(t, c, n or Now())
end

charge.Dress = function(c, on, font, ts)
    if not on then
        if c.cnt then
            for i = 1, 3 do c.cnt[i]:Hide() end
            c.rc:Clear()
            c.rcAt, c.rcCd = nil, nil
        end
        return
    end
    if not c.cnt then
        c.cnt = {}
        for i = 1, 3 do
            local f = CreateFrame("Frame", nil, c)
            f:SetAllPoints(c)
            f:SetAlpha(0)
            f.fs = f:CreateFontString(nil, "OVERLAY")
            f.fs:SetJustifyH("RIGHT")
            c.cnt[i] = f
        end
        c.rc = charge.NewClock(c)
    end
    local level = c:GetFrameLevel()
    c.rc:SetFrameLevel(level + 2)
    local cs = mmax(8, floor(ts * 0.85 + 0.5))
    for i = 1, 3 do
        local f = c.cnt[i]
        f:SetFrameLevel(level + 7)
        f.fs:SetFont(font, cs, "OUTLINE")
        f.fs:SetTextColor(1, 1, 1)
        f.fs:ClearAllPoints()
        f.fs:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
        f.fs:SetText(tostring(i - 1))
        f:Show()
    end
end

charge.NewClock = function(c)
    local rc = CreateFrame("Cooldown", nil, c.clip, "CooldownFrameTemplate")
    rc:SetAllPoints(c.icon)
    rc:SetDrawSwipe(true)
    rc:SetDrawEdge(false)
    rc:SetDrawBling(false)
    rc:SetReverse(false)
    rc:SetHideCountdownNumbers(true)
    rc.noCooldownCount = true
    return rc
end

charge.Check = function()
    local pr = charge.probe
    local want = charge.want
    if want then
        local okA, a = pcall(charge.Past, pr, want - 0.05)
        local okB, b = pcall(charge.Past, pr, want + 0.05)
        if not (okA and okB) then
            charge.ok, charge.why = false, tostring(okA and b or a)
            return
        end
        if secret(a) or secret(b) then
            charge.ok, charge.note = true, "the answer is hidden, so it cannot be checked from here"
            return
        end
        if a == true and b == false then
            charge.pass = (charge.pass or 0) + 1
            if charge.pass >= 2 then
                charge.ok = true
                return
            end
        else
            charge.pass = 0
            if charge.try >= 6 then
                charge.ok = false
                charge.why = format("a bar set to %.2f read as %s / %s against %.2f / %.2f",
                    want, tostring(a), tostring(b), want - 0.05, want + 0.05)
                return
            end
        end
    end
    charge.try = charge.try + 1
    charge.want = charge.try % 2 == 1 and 0.3 or 0.7
    pr.bar:SetValue(charge.want)
end

charge.Line = function()
    if charge.ok == nil then return charge.probe and "not checked yet" or "not built" end
    if charge.ok then return charge.note or "read check passed" end
    return "|cffff5555off, a hidden use is timed from the latest one: " .. tostring(charge.why) .. "|r"
end

charge.Say = function(t, n)
    if t.legacy then return "charges not counted, timed from the latest use" end
    if not charge.Plain(t) then return swipe.on and "charges hidden from addons, reload drawn as the wedge" or "charges hidden from addons, no reload (wedge off)" end
    local left
    for k = 1, 2 do
        local sl = t.slot[k]
        if sl.v ~= 0 and sl.c ~= 1 and Left(t, sl, n) > 0 then left = Left(t, sl, n) end
    end
    if not left then return t.charges .. " charges" end
    if (t.b or 0) > 0.5 then return format("0 charges, one back in %d s", left) end
    return format("1 charge, the other back in %d s", left)
end

local function Feed(t, cur, dual, short, n)
    if t.primed then
        if Roll(t, n) then Push(t) end
        local prev, prevShort = t.prev, t.prevShort
        local curKnown, up = State(cur, dual, short)
        local prevKnown, was = State(prev, dual, prevShort)
        local idle = (curKnown and not up) or (prevKnown and was)
        if not idle then
            local known = curKnown and prevKnown
            if not (t.charges and charge.Try(charge.Use, t, cur, dual, short, prev, prevShort, known, n)) then
                if known then
                    StartPlain(t, n)
                else
                    local sl, other = t.slot[t.cur], t.slot[3 - t.cur]
                    sl.c = Pick(cur, dual, short, Pick(prev, dual, prevShort, sl.c, Stamp(t, n)), sl.c)
                    sl.v = Pick(cur, dual, short, Pick(prev, dual, prevShort, sl.v, 1), sl.v)
                    other.v = Pick(cur, dual, short, Pick(prev, dual, prevShort, other.v, 0), other.v)
                end
            end
            if known then stats.edges = stats.edges + 1 end
            Push(t)
        end
    end
    t.prev, t.prevShort, t.primed = cur, short, true
end

local function ReadOne(s, j, t, n, glowOn)
    local cur = not t.def.spell.others and CD.SensorLit(s.sens[j])
    local dual, short = s.dual[j], false
    if dual then short = CD.SensorLit(s.short[j]) end
    local sig = s.any[j]
    local settled = false
    if sig then
        settled = zone.Settle(sig, n)
        dual, short = "any", zone.Read(s, t, sig)
    end
    stats.reads = stats.reads + 1
    if secret(cur) then stats.secret = stats.secret + 1 end
    if settled or s.member.shares then
        if Roll(t, n) then Push(t) end
        t.prev, t.prevShort, t.primed = cur, short, true
    else
        local edges = stats.edges
        Feed(t, cur, dual, short, n)
        if stats.edges > edges and sync.Note then sync.Note("buff started " .. t.def.id .. " on " .. sync.Who(s)) end
    end
    t.last = cur
    local c = t.cell
    if not c then return end
    local lit = 0
    if glowOn then lit = Pick(cur, dual, short, 1, 0) end
    c.glow:SetAlpha(lit)
    if t.twin then t.twin.glow:SetAlpha(lit) end
end

local function ReadSlot(s, n)
    local glowOn = false
    for j = 1, MAX do
        local t = s.tr[j]
        if t and s.live[j] then
            local ok, err = pcall(ReadOne, s, j, t, n, glowOn)
            if not ok then Fault(err) end
        end
    end
end

local driver = CreateFrame("Frame")
driver:Hide()
local acc = 0
driver:SetScript("OnUpdate", function(self, elapsed)
    acc = acc + elapsed
    local now, n = GetTime(), nil
    for i = 1, #slots do
        local s = slots[i]
        if s.quick > 0 then
            s.quick = s.quick - 1
            if s.member and now >= s.hold then
                n = n or Now()
                local glowOn = false
                for j = 1, MAX do
                    local t = s.tr[j]
                    if t and s.live[j] and t.def.spell.fast then
                        local edges = stats.edges
                        stats.quick = stats.quick + 1
                        local ok, err = pcall(ReadOne, s, j, t, n, glowOn)
                        if not ok then Fault(err) end
                        if stats.edges > edges then stats.quickEdges = stats.quickEdges + 1 end
                    end
                end
            end
        end
    end
    if acc < READ_EVERY then return end
    acc = 0
    local busy = false
    n = n or Now()
    for i = 1, #slots do
        local s = slots[i]
        if s.reads > 0 then
            if not s.member then
                s.reads = 0
            elseif now >= s.hold then
                s.reads = s.reads - 1
                ReadSlot(s, n)
            end
            if s.reads > 0 then busy = true end
        end
    end
    if not busy then self:Hide() end
end)

local function Wake()
    if driver:IsShown() then return end
    acc = 0
    driver:Show()
end

local function OwnCast(s, spellID, castGUID)
    local mine = s.index == 1
    if secret(spellID) and not secret(castGUID) and type(castGUID) == "string" then
        spellID = tonumber(castGUID:match("^Cast%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if spellID then stats.fromGuid = stats.fromGuid + 1 end
    end
    if secret(spellID) then
        if mine then stats.ownHidden = stats.ownHidden + 1 else stats.groupHidden = stats.groupHidden + 1 end
        return
    end
    local t = spellID and s.byCast[spellID]
    local m = s.member
    if t and m and not m.fake then CD.TauntAlert(m.guid or s.unit, m.name, m.class, t.def.id) end
    while t do
        if mine then stats.own, stats.ownLast = stats.own + 1, spellID else stats.group = stats.group + 1 end
        if mine and t.def.spell.zone then zone.mine[t.def.spell.sig] = GetTime() end
        local n = Now()
        if not (t.charges and charge.Try(charge.Use, t, true, false, false, false, false, true, n)) then
            StartPlain(t, n)
        end
        Push(t)
        EnsureTicker()
        t = t.dup
    end
end

for i, unit in ipairs(TOKENS) do
    local s = {
        index = i, unit = unit, reads = 0, quick = 0, hold = 0, n = 0, sensored = i > 1,
        cells = {}, tr = {}, sens = {}, short = {}, live = {}, dual = {}, byCast = {}, any = {}, zone = {},
        kind = unit:match("^(%a+)"),
    }
    s.zevt = CreateFrame("Frame")
    s.zevt:SetScript("OnEvent", function(_, _, _, info) zone.Churn(info) end)
    s.evt = CreateFrame("Frame")
    s.evt:SetScript("OnEvent", function(_, event, _, a, b)
        if event == "UNIT_AURA" then
            if s.member then
                local churn = (s.fast or s.reads < READS_AFTER) and CD.AuraPayloadChurns(a)
                if churn and s.fast then s.quick = 3 end
                if s.reads >= READS_AFTER or churn then
                    s.reads = READS_AFTER
                    Wake()
                end
            end
        else
            OwnCast(s, b, a)
        end
    end)
    slots[i] = s
end

local function NewSensor(unit)
    local c, why = CD.NewUnitSensor(sensHost, unit, "cd", {})
    if not c then failed = why end
    return c
end

local function Aim(c, sig, filters, who)
    local hot = InCombatLockdown() and true or nil
    local fresh = false
    if c.aim ~= sig then
        if not pcall(c.SetAuraGroupCandidateFilters, c, "cd", filters) then
            pending = true
            return false
        end
        c.aim, fresh = sig, true
    end
    if not c.on then
        c.on, fresh = true, true
        pcall(c.SetEnabled, c, true)
    end
    if fresh or not who or c.who ~= who or (c.hot and not hot) then
        stats.aims = (stats.aims or 0) + 1
        if pcall(c.UpdateAllAuras, c) then
            c.who, c.hot = who, hot
        else
            c.who = nil
        end
    else
        stats.aimSkips = (stats.aimSkips or 0) + 1
    end
    return true
end

zone.Stale = function(s)
    for _, list in ipairs({ s.sens, s.short }) do
        for j = 1, MAX do
            local c = list[j]
            if c then c.who = nil end
        end
    end
    for _, h in pairs(s.zone) do h.who = nil end
end

local function Park(c)
    if c and c.on then
        c.on = false
        pcall(c.SetEnabled, c, false)
    end
end

zone.Read = function(s, t, sig)
    local lists = t.zl
    if not lists then
        lists = { { n = 0 }, { n = 0 } }
        t.zl = lists
    end
    local list = lists[1] == t.prevShort and lists[2] or lists[1]
    local read = zone.lit[sig]
    if not read then
        read = { slot = {}, lit = {}, n = 0, own = {}, to = {}, taken = {}, guids = {} }
        zone.lit[sig] = read
    end
    local now = GetTime()
    if read.at ~= now then
        read.at = now
        local k = 0
        for i = 1, #slots do
            local h = slots[i].zone[sig]
            if h and h.on then
                k = k + 1
                read.slot[k], read.lit[k] = i, CD.SensorLit(h)
            end
        end
        read.n = k
        local own, to, taken, guids = wipe(read.own), wipe(read.to), wipe(read.taken), wipe(read.guids)
        local spell = zone.want[sig].id
        read.rest = nil
        for i = 1, #slots do
            local m = slots[i].member
            if m and m.guid then guids[m.guid] = i end
        end
        for i = 1, #slots do
            local o = slots[i]
            for j = 1, MAX do
                if o.any[j] == sig then own[i] = true end
            end
            local m = o.member
            if own[i] and m then
                if not m.shares then read.rest = read.rest or i end
                local at = m.guid and guids[CD.Assigned(m.guid, spell) or ""]
                if at and not taken[at] then to[i], taken[at] = at, true end
            end
        end
    end
    local rest = read.rest == s.index
    local mine = zone.mine[sig]
    local n = (mine and now - mine < JUST_CAST) and 0 or read.n
    local k, heard = 0, 0
    for x = 1, n do
        local i = read.slot[x]
        if i ~= s.index and (read.to[s.index] == i or (rest and not read.own[i] and not read.taken[i])) then
            k = k + 1
            list[k] = read.lit[x]
            heard = heard + 2 ^ i
        end
    end
    if t.zheard ~= heard then t.zheard, t.primed = heard, false end
    for i = k + 1, list.n do list[i] = nil end
    list.n = k
    return list
end

local function ZoneLit(o, sig)
    local h = o.zone[sig]
    if h and h.on then return CD.SensorLit(h) end
    for j = 1, MAX do
        if o.any[j] == sig and o.live[j] and o.sens[j] then return CD.SensorLit(o.sens[j]) end
    end
    return nil
end

local function Busy(t, n)
    local busy, left = false, nil
    for k = 1, 2 do
        local sl = t.slot[k]
        if secret(sl.v) or secret(sl.c) then return nil end
        if sl.v ~= 0 then
            local l = Left(t, sl, n)
            if l > 0 then busy, left = true, mmax(left or 0, l) end
        end
    end
    return busy, left
end

local function JustCast(sp)
    local id
    for c in pairs(sp.casts) do
        if CD.Ask(C_SpellBook.IsSpellKnown, c) then id = c end
    end
    if not id then return false end
    local ok, info = pcall(C_Spell.GetSpellCooldown, id)
    if not ok or type(info) ~= "table" then return false end
    local active, gcd, start = info.isActive, info.isOnGCD, info.startTime
    if secret(active) or secret(gcd) or secret(start) or not active or gcd or type(start) ~= "number" then return false end
    if GetTime() - start > JUST_CAST or sp.claimed == start then return false end
    sp.claimed = start
    return true
end

local function ZoneGive(sig, target, n)
    local mine = zone.mine[sig]
    if JustCast(zone.want[sig]) or (mine and GetTime() - mine < JUST_CAST) then
        zone.mine[sig] = nil
        stats.zoneMine = stats.zoneMine + 1
        return
    end
    if zone.synced[sig] and GetTime() - zone.synced[sig] < 5 then
        zone.synced[sig] = nil
        return
    end
    local picked, first, soonest, least, shared
    local owner = {}
    local spell = zone.want[sig].id
    local onto = slots[target].member and slots[target].member.guid
    for k = 1, #slots do
        local o = slots[k]
        local m = o.member
        if m and not m.fake and k > 1 and not m.shares then
            for j = 1, MAX do
                local t = o.tr[j]
                if t and o.any[j] == sig then
                    owner[t] = o
                    local busy, left = Busy(t, n)
                    if busy == false then
                        if onto and m.guid and CD.Assigned(m.guid, spell) == onto then shared = shared or t end
                        if k == target then picked = t end
                        first = first or t
                    elseif busy and (not least or left < least) then
                        soonest, least = t, left
                    end
                end
            end
        end
    end
    local t = shared or picked or first or soonest
    if not t then return end
    if shared then stats.zoneShared = stats.zoneShared + 1 end
    stats.zoneGiven = stats.zoneGiven + 1
    if sync.Note then
        sync.Note(format("shared buff %d landed on %s, given to %s", spell, sync.Who(slots[target]), sync.Who(owner[t])))
    end
    local a, b = t.slot[1], t.slot[2]
    zone.last[sig] = { t = t, at = GetTime(), cur = t.cur, { a.c, a.v, a.epoch }, { b.c, b.v, b.epoch } }
    StartPlain(t, n)
    Push(t)
    EnsureTicker()
end

zone.Settle = function(sig, n)
    local now = GetTime()
    if zone.at[sig] == now then return zone.known[sig] end
    zone.at[sig] = now
    local was = zone.seen[sig]
    local lit, who = {}, {}
    for i = 1, #slots do
        local o = slots[i]
        if o.here and o.who then
            local v = ZoneLit(o, sig)
            if secret(v) then
                stats.zoneHidden = stats.zoneHidden + 1
                zone.seen[sig], zone.known[sig] = nil, false
                return false
            end
            who[i] = o.who
            if o.away then
                lit[i] = nil
            elseif v == nil then
                if was and was.who[i] == o.who then lit[i] = was.lit[i] end
            else
                lit[i] = v and true or false
            end
        end
    end
    zone.seen[sig], zone.known[sig] = { lit = lit, who = who }, true
    if was then
        for i, on in pairs(lit) do
            if on and was.lit[i] == false and was.who[i] == who[i] then ZoneGive(sig, i, n) end
        end
    end
    return true
end

zone.Churn = function(info)
    local churn
    local owners = zone.owners
    for i = 1, #owners do
        local o = owners[i]
        if o.member and o.reads < READS_AFTER then
            if churn == nil then churn = CD.AuraPayloadChurns(info) end
            if not churn then return end
            o.reads = READS_AFTER
        end
    end
    if churn then Wake() end
end

zone.Aim = function()
    local want = zone.want
    wipe(zone.lit)
    wipe(zone.owners)
    local held, sets = {}, {}
    for k = 1, #slots do
        local any = slots[k].any
        for j = 1, MAX do
            local sig = any[j]
            if sig then held[sig] = (held[sig] or 0) + 1 end
        end
    end
    for i = 1, #slots do
        local s = slots[i]
        local lit = false
        for sig, sp in pairs(want) do
            local own = 0
            for j = 1, MAX do
                if s.any[j] == sig then own = own + 1 end
            end
            local need = (held[sig] or 0) > own
            if need then need = s.here == true end
            local h = s.zone[sig]
            if need and not h then
                if InCombatLockdown() or failed then
                    pending = true
                else
                    h = NewSensor(s.unit)
                    s.zone[sig] = h
                end
            end
            if h then
                if need and Aim(h, sig, sp.filters, s.who) then lit = true else Park(h) end
            end
        end
        for sig, h in pairs(s.zone) do
            if not want[sig] then Park(h) end
        end
        if lit ~= (s.zon or false) then
            s.zon = lit
            if lit then s.zevt:RegisterUnitEvent("UNIT_AURA", s.unit) else s.zevt:UnregisterEvent("UNIT_AURA") end
        end
    end
    for i = 1, #slots do
        local s = slots[i]
        local owner = false
        for j = 1, MAX do
            local sig, t = s.any[j], s.tr[j]
            if sig and t then
                owner = true
                local on = sets[sig]
                if not on then
                    on = {}
                    for k = 1, #slots do
                        local h = slots[k].zone[sig]
                        if h and h.on then on[#on + 1] = k end
                    end
                    sets[sig] = on
                end
                local set = ""
                for x = 1, #on do
                    if on[x] ~= i then set = set .. on[x] .. "," end
                end
                if t.zset ~= set then t.zset, t.primed = set, false end
            end
        end
        s.zowner = owner
        if owner then zone.owners[#zone.owners + 1] = s end
    end
end

local function AimPair(s, j, def)
    local sp = def.spell
    local main = s.sens[j]
    if sp.others then
        Park(main)
        Park(s.short[j])
        return true, false
    end
    if not main then
        if InCombatLockdown() or failed then
            pending = true
            return false, false
        end
        main = NewSensor(s.unit)
        s.sens[j] = main
    end
    if not main or not Aim(main, sp.sig, sp.filters, s.who) then
        Park(s.short[j])
        return false, false
    end
    if not sp.short or def.noShort then
        Park(s.short[j])
        return true, false
    end
    local sh = s.short[j]
    if not sh then
        if InCombatLockdown() or failed then
            pending = true
            return true, false
        end
        sh = NewSensor(s.unit)
        s.short[j] = sh
        if not sh then return true, false end
    end
    if not Aim(sh, sp.shortSig, sp.shortFilters, s.who) then
        return true, false
    end
    return true, true
end

local function Unbind(s, j)
    local t = s.tr[j]
    if t then
        if t.cell == s.cells[j] then t.cell = nil end
        s.tr[j] = nil
    end
    Park(s.sens[j])
    Park(s.short[j])
    s.live[j], s.dual[j], s.any[j] = false, false, nil
end

exact.Fmt = function()
    if exact.fmt == nil then
        exact.fmt = false
        local CSU = _G.C_StringUtil
        if CSU and CSU.CreateNumericRuleFormatter then
            local R = _G.Enum and _G.Enum.NumericRuleFormatRounding
            local up, down = (R and R.Up) or 1, (R and R.Down) or 2
            local ok, f = pcall(CSU.CreateNumericRuleFormatter)
            if ok and f and f.SetBreakpoints and pcall(f.SetBreakpoints, f, {
                { threshold = 0, format = "%d", components = { { step = 1, rounding = up } } },
                { threshold = 59.001, step = 1, rounding = up, format = "%d:%02d",
                    components = { { div = 60, step = 1, rounding = down }, { mod = 60, step = 1, rounding = down } } },
            }) then
                exact.fmt = f
            end
        end
        if not exact.fmt then exact.fmt = CD.WholeSecondsFormatter() or false end
    end
    return exact.fmt or nil
end

exact.Id = function(def)
    local find = _G.C_SpellBook and _G.C_SpellBook.FindSpellOverrideByID
    if find then
        local ok, ov = pcall(find, def.id)
        if ok and type(ov) == "number" and not secret(ov) and ov > 0 then return ov end
    end
    return def.id
end

exact.Can = function(def)
    local S, DU = _G.C_Spell, _G.C_DurationUtil
    if def.spell.item or not (S and S.GetSpellCooldown and S.GetSpellCooldownDuration and S.GetSpellCharges) then return nil end
    if not (DU and DU.CreateDurationTextBinding) then return nil end
    local id = exact.Id(def)
    local ok, info = pcall(S.GetSpellCooldown, id)
    if not ok or type(info) ~= "table" then return nil end
    return id
end

exact.Build = function(c)
    if c.ex then return c.ex end
    local ex = {}
    ex.textF = CreateFrame("Frame", nil, c)
    ex.textF:SetAllPoints(c)
    ex.text = ex.textF:CreateFontString(nil, "OVERLAY")
    ex.text:SetPoint("CENTER", c, "CENTER", 0, 0)
    ex.text:SetJustifyH("CENTER")
    ex.cntF = CreateFrame("Frame", nil, c)
    ex.cntF:SetAllPoints(c)
    ex.cnt = ex.cntF:CreateFontString(nil, "OVERLAY")
    ex.cnt:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
    ex.cnt:SetJustifyH("RIGHT")
    ex.rc = charge.NewClock(c)
    ex.bind = CD.DurationTextBinding(ex.text, exact.Fmt)
    ex.cmp = charge.New()
    c.ex = ex
    return ex
end

exact.Drop = function(c, t)
    if t then t.exact = nil end
    local ex = c.ex
    if not ex then return end
    ex.idle = nil
    exact.Grey(c, ex, 0, 1)
    ex.textF:Hide()
    ex.cntF:Hide()
    ex.rc:Clear()
    ex.rc:Hide()
    ex.due, ex.max = nil, nil
    if ex.bind then pcall(ex.bind.SetEnabled, ex.bind, false) end
end

exact.Take = function(t, def, c, ts)
    local id = exact.Can(def)
    if not id then
        exact.Drop(c, t)
        return false
    end
    if not t.exact then Clear(t, Now()) end
    t.exact = id
    local ex = exact.Build(c)
    local level = c:GetFrameLevel()
    ex.rc:SetFrameLevel(level + 2)
    ex.textF:SetFrameLevel(level + 6)
    ex.cntF:SetFrameLevel(level + 7)
    local font = CD.GetFont()
    ex.text:SetFont(font, ts, "OUTLINE")
    ex.text:SetTextColor(1, 1, 1)
    ex.cnt:SetFont(font, mmax(8, floor(ts * 0.85 + 0.5)), "OUTLINE")
    ex.cnt:SetTextColor(1, 1, 1)
    ex.textF:Show()
    ex.cntF:Show()
    ex.rc:Show()
    if c.cnt then
        for i = 1, 3 do c.cnt[i]:SetAlpha(0) end
    end
    if c.rc then
        c.rc:Clear()
        c.rcAt, c.rcCd = nil, nil
    end
    exact.on[t] = true
    ex.idle = nil
    exact.Update(t)
    return true
end

exact.Bind = function(ex, d)
    local b = ex.bind
    if not b then return end
    if d then
        pcall(b.SetDuration, b, d)
        pcall(b.SetEnabled, b, true)
    else
        pcall(b.SetEnabled, b, false)
        ex.text:SetText("")
    end
end

exact.Grey = function(c, ex, a, v)
    c.icon:SetDesaturation(a)
    c.icon:SetVertexColor(v, v, v)
    ex.textF:SetAlpha(a)
end

exact.Zero = function(c, ex, on)
    exact.Grey(c, ex, on and 1 or 0, on and GREY or 1)
end

exact.Clock = function(ex, d, chg)
    if ex.chg ~= chg then
        ex.chg = chg
        ex.rc:SetSwipeColor(0, 0, 0, chg and 0.64 or DIM)
    end
    if d then
        pcall(ex.rc.SetCooldownFromDurationObject, ex.rc, d)
    else
        ex.rc:Clear()
    end
end

exact.Update = function(t)
    local c = t.cell
    local ex = c and c.ex
    local id = t.exact
    if not (ex and id) then return end
    local S = _G.C_Spell
    local ok, info = pcall(S.GetSpellCooldown, id)
    if not ok or type(info) ~= "table" then return end
    exact.updates = exact.updates + 1
    if secret(info.isActive) or secret(info.isOnGCD) then return end
    local on = info.isActive == true and info.isOnGCD ~= true
    if ex.idle and not on then return end
    local okC, ch = pcall(S.GetSpellCharges, id)
    local max = okC and type(ch) == "table" and ch.maxCharges or nil
    if type(max) == "number" and not secret(max) and max > 1 then
        ex.max, ex.idle = max, nil
        local d
        if not secret(ch.isActive) and ch.isActive == true and S.GetSpellChargeDuration then
            local okD, dd = pcall(S.GetSpellChargeDuration, id)
            if okD then d = dd end
        end
        exact.Clock(ex, d, true)
        exact.Bind(ex, d)
        local cc = ch.currentCharges
        pcall(ex.cnt.SetText, ex.cnt, cc)
        ex.cntF:SetAlpha(1)
        if type(cc) == "number" and not secret(cc) then
            ex.due = nil
            exact.Zero(c, ex, cc < 1)
        else
            ex.cmp.bar:SetMinMaxValues(charge.LO * max, charge.HI * max)
            pcall(ex.cmp.bar.SetValue, ex.cmp.bar, cc)
            ex.due = GetTime() + 0.05
            if not exact.later then
                exact.later = true
                C_Timer.After(0.1, exact.ReadAll)
            end
        end
    else
        ex.max, ex.due = nil, nil
        ex.cntF:SetAlpha(0)
        local d
        if on then
            local okD, dd = pcall(S.GetSpellCooldownDuration, id, true)
            if okD then d = dd end
        end
        exact.Clock(ex, d, false)
        exact.Bind(ex, d)
        exact.Zero(c, ex, on)
        ex.idle = not on or nil
    end
end

exact.Read = function(t)
    local c = t.cell
    local ex = c and c.ex
    if not (ex and ex.due and ex.max) or GetTime() < ex.due or charge.ok ~= true then return end
    local ok, has = pcall(charge.Past, ex.cmp, 0.5 / ex.max)
    if not ok or type(has) == "nil" then return end
    exact.reads = exact.reads + 1
    local okG, err = pcall(exact.Grey, c, ex, EvalBool(has, 0, 1), EvalBool(has, 1, GREY))
    if not okG then Fault(err) end
end

exact.ReadAll = function()
    exact.later = nil
    for t in pairs(exact.on) do exact.Read(t) end
end

exact.Hit = function(t, id)
    if id == t.exact then return true end
    local def = t.def
    local sp = def and def.spell
    return def ~= nil and (id == def.id or id == def.show or (sp and sp.casts and sp.casts[id]) == true)
end

exact.Charged = function(t)
    local ex = t.cell and t.cell.ex
    return (ex and ex.max) or t.charges or (t.def and t.def.spell and t.def.spell.charge) or false
end

exact.Pass = CD.Coalesce(function()
    local all, chg = exact.all, exact.chg
    exact.all, exact.chg = nil, nil
    for t in pairs(exact.on) do
        if all or exact.want[t] or (chg and exact.Charged(t)) then exact.Update(t) end
    end
    wipe(exact.want)
end)

exact.evt = CreateFrame("Frame")
exact.evt:SetScript("OnEvent", function(_, event, id, base)
    local ev = exact.ev
    if event == "SPELL_UPDATE_CHARGES" then
        exact.chg = true
        ev.charges = ev.charges + 1
    elseif type(id) == "number" and not secret(id) then
        if type(base) ~= "number" or secret(base) or base == id then base = nil end
        local hit = false
        for t in pairs(exact.on) do
            if exact.Hit(t, id) or (base and exact.Hit(t, base)) then
                exact.want[t] = true
                hit = true
            end
        end
        if not hit then
            ev.other = ev.other + 1
            return
        end
        ev.named = ev.named + 1
    else
        exact.all = true
        ev.all = ev.all + 1
    end
    exact.Pass()
end)
exact.Listen = function(on)
    if on == exact.listening then return end
    exact.listening = on
    for _, e in ipairs({ "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES" }) do
        if on then exact.evt:RegisterEvent(e) else exact.evt:UnregisterEvent(e) end
    end
end

local function Rows(cfg, count)
    local scale = cfg.scale or 1
    return nil, (cfg.size or 24) * scale, floor((cfg.textSize or 12) * scale + 0.5)
end

local function AssignSlot(s, m, list, cfg, now)
    local n = list and mmin(#list, MAX) or 0
    local fake = m and m.fake or false
    local sensored = s.sensored and not fake and built and not failed
    local watch, fast = false, false
    s.who = (m and m.guid) or (s.index == 1 and "player") or nil
    wipe(s.byCast)
    local count = n
    local per, size, text = Rows(cfg, count)
    s.per, s.size, s.ts = per, size, text
    for j = 1, MAX do
        local def = j <= n and list[j] or nil
        if def then
            local key = def.id
            local t = m.tr[key]
            if not t then
                t = { slot = { {}, {} }, primed = false }
                m.tr[key] = t
            end
            if t.cd ~= def.cd or t.charges ~= def.charges then
                t.cd, t.u, t.loop, t.charges = def.cd, Unit(def.cd), nil, def.charges
                t.P = CODES * t.u
                Clear(t, Now())
            end
            t.def = def
            if t.charges and sensored then charge.Ensure(t) elseif not t.charges then charge.Free(t) end
            local look, cs, ct, c = cfg, size, text, s.cells[j]
            if not c or not pcall(Dress, c, def, look, cs, ct) then
                if c then Scrap(c) end
                c = NewCell(holder)
                s.cells[j] = c
                Dress(c, def, look, cs, ct)
            end
            c.unit = s.index > 1 and not fake and s.unit or nil
            local old = s.tr[j]
            local glowOn = false
            if old ~= t then
                if old and (old.cell == c or old.cell == s.cells[j]) then old.cell = nil end
                s.tr[j] = t
                t.primed, t.last = false, nil
                c.glow:SetAlpha(0)
            end
            t.cell = c
            local live, dual, any = false, false, nil
            if (sensored and def.spell.castOnly) or (not sensored and not fake and s.index > 1) then
                exact.Drop(c, t)
                Park(s.sens[j])
                Park(s.short[j])
                t.dup = nil
                for id in pairs(def.spell.casts) do s.byCast[id] = t end
            elseif sensored then
                exact.Drop(c, t)
                live, dual = AimPair(s, j, def)
                if live and def.spell.zone then
                    any = def.spell.sig
                    zone.want[any] = def.spell
                end
                if dual ~= s.dual[j] or any ~= s.any[j] then t.primed = false end
                if live then watch = true end
                if live and def.spell.fast then fast = true end
                if not glowOn then c.glow:SetAlpha(0) end
            else
                Park(s.sens[j])
                Park(s.short[j])
                c.glow:SetAlpha((t.lit and glowOn) and 1 or 0)
                if fake then
                    exact.Drop(c, t)
                elseif not exact.Take(t, def, c, ct) then
                    t.dup = nil
                    for id in pairs(def.spell.casts) do
                        local had = s.byCast[id]
                        if had and had ~= t and had.def.id == def.id then t.dup = had end
                        s.byCast[id] = t
                    end
                end
            end
            s.live[j], s.dual[j], s.any[j] = live, dual, any
            Push(t)
        else
            Unbind(s, j)
        end
    end
    local want = nil
    if m and not fake and n > 0 then want = sensored and "UNIT_AURA" or (next(s.byCast) and "UNIT_SPELLCAST_SUCCEEDED" or nil) end
    if s.event ~= want then
        if s.event then s.evt:UnregisterEvent(s.event) end
        if want then s.evt:RegisterUnitEvent(want, s.unit) end
        s.event = want
    end
    local cast = (m and not fake and n > 0 and sensored and next(s.byCast) ~= nil) or false
    if s.castOn ~= cast then
        if cast then s.evt:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", s.unit) else s.evt:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED") end
        s.castOn = cast
    end
    s.member, s.n, s.vis, s.fast = m, n, count, fast
    if watch then
        s.hold, s.reads = now + HOLD, READS_AFTER
    else
        s.reads = 0
    end
end

local RANK = {}
for i, id in ipairs(ORDER) do RANK[id] = i end

local function Label(c)
    local who = c.who
    if not who then
        who = c:CreateFontString(nil, "OVERLAY")
        who:SetJustifyH("LEFT")
        who:SetWordWrap(false)
        c.who = who
    end
    return who
end

local function Layout(cfg)
    local list = {}
    local by = cfg.sort
    local CLASS_RANK = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 6, MAGE = 7, WARLOCK = 8, DRUID = 9 }
    for i, s in ipairs(slots) do
        local class = s.member and s.member.class
        for j = 1, MAX do
            local c, t = s.cells[j], s.tr[j]
            if c and t and j <= s.n then
                local id = t.def.id
                local spell = RANK[id] or 99
                local at, group = spell * 100 + i, id
                if by == "Class" then
                    at, group = ((CLASS_RANK[class] or 99) * 100 + i) * 100 + spell, class or i
                elseif by == "Player" then
                    at, group = i * 100 + spell, i
                end
                list[#list + 1] = { c = c, m = s.member, group = group, at = at }
            elseif c then
                c:Hide()
                c.clip:Hide()
                c.win:Hide()
            end
        end
    end
    tsort(list, function(a, b) return a.at < b.at end)
    local scale = cfg.scale or 1
    local size = CD.PixelSize((cfg.size or 24) * scale, holder)
    local gap = CD.PixelSize(cfg.spacing or 2, holder)
    local font, ts = CD.GetFont(), floor((cfg.textSize or 12) * scale + 0.5)
    local width = size + 4 + floor(110 * scale)
    local timers = cfg.showTimer ~= false
    local column = (size + gap) * (cfg.rows or 20)
    local x, y, tallest, last = 0, 0, 0, nil
    for _, e in ipairs(list) do
        local c, m = e.c, e.m
        if last and last ~= e.group then y = y + gap * 3 end
        if y > 0 and y + size > column then
            x, y = x + width + gap * 4, 0
        end
        last = e.group
        c:ClearAllPoints()
        CD.PixelPoint(c, "TOPLEFT", holder, "TOPLEFT", x, -y)
        y = y + size + gap
        tallest = mmax(tallest, y)
        c:Show()
        c.clip:Show()
        c.win:SetShown(timers)
        Seat(c)
        local who = Label(c)
        if m and type(m.name) ~= "nil" then
            who:SetFont(font, ts, "OUTLINE")
            who:SetTextColor(ClassRGB(m.class, 1))
            who:ClearAllPoints()
            who:SetPoint("LEFT", c, "RIGHT", 4, 0)
            who:SetWidth(width - size - 4)
            if not pcall(who.SetText, who, m.name) then who:SetText("") end
            who:Show()
        else
            who:Hide()
        end
    end
    holder:SetSize(x + width, mmax(size, tallest))
    local moving = CD.IsUnlocked("cds")
    holder:SetShown(#list > 0 or moving)
    holder.bg:SetShown(moving)
    holder.mover:SetShown(moving)
end

local function InspectSpec(unit)
    local get = (_G.C_SpecializationInfo and _G.C_SpecializationInfo.GetInspectSpecialization) or _G.GetInspectSpecialization
    if not get then return nil end
    local ok, id = pcall(get, unit)
    if ok and type(id) == "number" and not secret(id) and id > 0 then return id end
    return nil
end

local queue, inspectTicker = {}, nil

local function StopInspects()
    wipe(queue)
    if inspectTicker then
        inspectTicker:Cancel()
        inspectTicker = nil
    end
end

local function InspectStep()
    if #queue == 0 or not GetCfg().enabled then
        StopInspects()
        return
    end
    local s = queue[1]
    local m, unit = s.member, s.unit
    if not m or m.fake or (m.spec and not swaps.Wanted(m)) then
        tremove(queue, 1)
        return
    end
    local now = GetTime()
    if (m.tries or 0) >= 12 then
        if now - (m.triedAt or 0) < 30 then
            tremove(queue, 1)
            C_Timer.After(30, QueueRefresh)
            return
        end
        m.tries = 0
    end
    local sent, why = CD.SendInspect(unit)
    if why == "wait" then return end
    tremove(queue, 1)
    if sent then
        m.tries, m.triedAt = (m.tries or 0) + 1, now
        swaps.asks = swaps.asks + 1
    end
    queue[#queue + 1] = s
end

local function QueueInspect(s)
    for _, q in ipairs(queue) do
        if q == s then return end
    end
    queue[#queue + 1] = s
    if not inspectTicker then inspectTicker = C_Timer.NewTicker(1, InspectStep) end
end

local function SpecFor(s, m)
    if s.index == 1 then
        m.how = "yours"
        return CD.SpecID() or m.spec or CLASS_SPEC[m.class or ""]
    end
    local guid = m.guid
    local spec = guid and specByGUID[guid]
    if spec then
        m.how = "inspected"
        return spec
    end
    spec = InspectSpec(s.unit)
    if spec then
        if guid then specByGUID[guid] = spec end
        m.how = "inspected"
        return spec
    end
    local byRole = ROLE_SPEC[m.class or ""]
    spec = byRole and byRole[RoleOf(s.unit) or ""] or nil
    if spec then
        m.how = "from the role"
        return spec
    end
    spec = CLASS_SPEC[m.class or ""]
    local list = spec and SpecList(spec, GetCfg())
    if list and #list > 0 then QueueInspect(s) end
    if spec then m.how = "from the class" end
    return spec
end

local function ApplyPosition()
    if not holder then return end
    local cfg = GetCfg()
    holder:ClearAllPoints()
    holder:SetPoint(cfg.pos.point, UIParent, cfg.pos.relPoint, cfg.pos.x, cfg.pos.y)
end

local function EnsureFrame()
    if holder then return end
    holder = CreateFrame("Frame", "NaowhForeverRaidCooldowns", UIParent)
    holder:SetFrameStrata("MEDIUM")
    holder:SetFrameLevel(100)
    holder:SetSize(140, 24)
    holder:SetClampedToScreen(true)
    holder:SetMovable(true)
    holder:EnableMouse(false)
    holder.mover = ns.UI.AttachMover(holder, "Raid Cooldowns", function(pos)
        local w, h = holder:GetSize()
        CD.SettingsStore("cds").Set("pos", { point = "TOPLEFT", relPoint = pos.relPoint,
            x = floor(pos.x - w / 2 + 0.5), y = floor(pos.y + h / 2 + 0.5) })
        ApplyPosition()
    end, CD.COOLDOWNS_PAGE, CD.COOLDOWNS_PAGE .. ":list")
    holder.bg = holder:CreateTexture(nil, "BACKGROUND")
    holder.bg:SetAllPoints()
    holder.bg:SetColorTexture(0, 0.6, 1, 0.25)
    holder.bg:Hide()
    holder:Hide()
    layer = CreateFrame("Frame", nil, UIParent)
    layer:SetFrameStrata("MEDIUM")
    layer:SetSize(1, 1)
    layer:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    meter = layer:CreateFontString(nil, "OVERLAY")
    meter:SetPoint("CENTER", layer, "CENTER", 0, 0)
    meter:SetAlpha(0)
    arcHost = CreateFrame("Frame", nil, UIParent)
    arcHost:SetSize(1, 1)
    arcHost:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    pcall(arcHost.SetScale, arcHost, ARC)
    local probe = layer:CreateTexture(nil, "BACKGROUND")
    probe:Hide()
    if probe.SetRadialProgressBarPercent and probe.SetRadialProgressBarReverse and probe.ClearRadialProgressBar then
        swipe.probe = {}
        for i, wide in ipairs({ true, false }) do
            local arc, gap = NewArc(wide)
            swipe.probe[i] = { arc = arc, gap = gap, wide = wide }
        end
    else
        swipe.on, swipe.why = false, "this client cannot draw a texture as a clock wipe"
    end
    charge.probe = charge.New()
    ApplyPosition()
end

local function EnsureEngine()
    if failed or unavailable then return end
    if InCombatLockdown() then
        waitBuild = true
        return
    end
    waitBuild = false
    if not sensHost then
        sensHost = CreateFrame("Frame", nil, UIParent)
        sensHost:SetSize(1, 1)
        sensHost:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    end
    for i, s in ipairs(slots) do s.sensored = i > 1 or selfSensors end
    built = true
end

local function Live(cfg)
    if not cfg.enabled or unavailable then return false end
    return CD.ShowHere(cfg.showIn)
end

local function Member(s)
    if s.kind == "raid" then return IsInRaid() and CD.Ask(_G.UnitIsUnit, s.unit, "player") == false end
    if s.kind == "party" then return not IsInRaid() end
    return true
end

local function Refresh()
    if not holder then return end
    local cfg = GetCfg()
    local now = GetTime()
    local on = Live(cfg)
    local seen, cells, reads = {}, false, false
    pending = false
    fought = InCombatLockdown() and true or false
    wipe(zone.want)
    wipe(exact.on)
    for i, s in ipairs(slots) do
        local m, list
        s.here = Member(s) and CD.Ask(UnitExists, s.unit) == true
        if on and s.here and (i > 1 or cfg.showSelf ~= false) then
            local key = Key(s.unit)
            m = members[key]
            if not m then
                m = { tr = {}, has = {} }
                members[key] = m
            end
            m.guid = key ~= s.unit and key or nil
            m.class = ClassOf(s.unit) or m.class
            m.name = NameOf(s.unit)
            if m.guid then
                local full = GetUnitName(s.unit, true)
                if not secret(full) then m.full = full end
            end
            m.spec = SpecFor(s, m)
            if not m.spec then
                for id in pairs(m.has) do
                    m.spec = SPELLS[id].spec
                    if m.spec then
                        m.how = "from what they shared"
                        break
                    end
                end
            end
            list = m.spec and SpecList(m.spec, cfg) or nil
            if list then swaps.Mark(list, s, m) end
            if i > 1 and list and #list > 0 and swaps.Wanted(m) then QueueInspect(s) end
        end
        if m then seen[m] = true end
        local ok, err = pcall(AssignSlot, s, m, list, cfg, now)
        if not ok then Fault(err) end
        if s.n > 0 then cells = true end
        if s.reads > 0 then reads = true end
    end
    for key, m in pairs(members) do
        if not seen[m] then
            for _, t in pairs(m.tr) do
                t.cell = nil
                charge.Free(t)
            end
            members[key] = nil
        end
    end
    exact.Listen(next(exact.on) ~= nil)
    local ok, err = pcall(zone.Aim)
    if not ok then Fault(err) end
    ok, err = pcall(Layout, cfg)
    if not ok then Fault(err) end
    if cells then EnsureTicker() end
    if reads then Wake() end
end

QueueRefresh = CD.Coalesce(Refresh)

local late
RefreshSoon = function()
    QueueRefresh()
    if late then late:Cancel() end
    late = C_Timer.NewTimer(0.5, QueueRefresh)
end

local function ResetAll(hold)
    local now = GetTime()
    local n = Now()
    for _, m in pairs(members) do
        for _, t in pairs(m.tr) do
            if not t.loop then
                Clear(t, n)
                Push(t)
            end
        end
    end
    for _, s in ipairs(slots) do
        if s.member and s.event == "UNIT_AURA" then s.hold, s.reads = now + hold, READS_AFTER end
    end
    lastN = nil
    Wake()
end

local evt = CreateFrame("Frame")
local LIVE_EVENTS = {
    "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "INSPECT_READY", "PLAYER_SPECIALIZATION_CHANGED",
    "PLAYER_ROLES_ASSIGNED", "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "READY_CHECK",
}
local listening = false

local function Apply()
    local cfg = GetCfg()
    if door.state ~= "exact" and door.state ~= "close" then
        door = TestDoor()
        unavailable = not (HAS_WIDGETS and DoorOpen())
    end
    local wanted = (cfg.enabled and ns.RaidTools.On() and not CD.STANDALONE_ON and not unavailable) and true or false
    if wanted ~= listening then
        listening = wanted
        for _, e in ipairs(LIVE_EVENTS) do
            if wanted then evt:RegisterEvent(e) else evt:UnregisterEvent(e) end
        end
        if not wanted then StopInspects() end
    end
    if not (wanted or holder) then return end
    EnsureFrame()
    ApplyPosition()
    if wanted then EnsureEngine() end
    Refresh()
end

local ApplySoon = CD.Coalesce(Apply)

CD.OnReady(function()
    local db = CD.SettingsStore("cds").DB()
    if db.groupOnly == false and db.showIn == nil then db.showIn = "always" end
    db.groupOnly = nil
    evt:RegisterEvent("PLAYER_ENTERING_WORLD")
    ApplySoon()
end)
evt:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_ENTERING_WORLD" then
        for i = 1, #slots do zone.Stale(slots[i]) end
        if CD.InInstance() then swaps.Again() end
        C_Timer.After(0.5, ApplySoon)
        return
    end
    if not GetCfg().enabled then return end
    if event == "PLAYER_REGEN_ENABLED" then
        if waitBuild or pending then
            ApplySoon()
        elseif fought then
            QueueRefresh()
        end
    elseif event == "INSPECT_READY" then
        if secret(arg1) or not arg1 then return end
        for _, s in ipairs(slots) do
            local m = s.member
            if m and m.guid == arg1 then
                local spec = InspectSpec(s.unit)
                local changed = swaps.Read(m, spec)
                if spec and specByGUID[arg1] ~= spec then
                    specByGUID[arg1] = spec
                    changed = true
                end
                if changed then QueueRefresh() end
            end
        end
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
        if type(arg1) == "string" and not secret(arg1) and arg1 ~= "player" then
            for _, s in ipairs(slots) do
                local m = s.member
                if s.unit == arg1 and m and m.guid then
                    specByGUID[m.guid] = nil
                    m.spec, m.tries = nil, nil
                    wipe(m.has)
                    swaps.Stale(m)
                end
            end
        else
            swaps.own = nil
        end
        QueueRefresh()
    elseif event == "TRAIT_CONFIG_UPDATED" or event == "PLAYER_TALENT_UPDATE" then
        swaps.own = nil
        QueueRefresh()
    elseif event == "READY_CHECK" then
        if CD.InInstance() then
            swaps.Again()
            QueueRefresh()
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        RefreshSoon()
    else
        QueueRefresh()
    end
end)

local function Status(p)
    local cfg = GetCfg()
    local watching = 0
    for _, s in ipairs(slots) do
        for j = 1, MAX do
            if s.live[j] and s.sens[j] and s.sens[j].on then watching = watching + 1 end
            if s.dual[j] then watching = watching + 1 end
        end
        for _, h in pairs(s.zone) do
            if h.on then watching = watching + 1 end
        end
    end
    p("shown =", cfg.enabled and "on" or "off", "| moving =", CD.IsUnlocked("cds") and "yes" or "no",
        "| widgets =", HAS_WIDGETS and "ok" or "|cffff5555no aura container widgets|r",
        "| sensors =", built and (watching .. " watching") or "not built")
    p("value check =", DoorLine(), unavailable and "| |cffff5555tracking is off because of this|r" or "")
    p("swipe =", SwipeLine(), "| charges =", charge.Line())
    p("reads =", stats.reads, "| hidden =", stats.secret, "| starts seen in the open =", stats.edges,
        "| errors =", stats.errors, "| your casts =", stats.own, "| hidden casts =", stats.ownHidden)
    p("group casts read =", stats.group, "| group casts hidden =", stats.groupHidden, "| read from cast GUID =", stats.fromGuid)
    p("shared cooldowns: received =", stats.synced, "| sent =", stats.syncSent, "| guesses undone =", stats.zoneUndone,
        sync.pending and "| waiting to send" or "")
    p("shared buffs: given to one caster =", stats.zoneGiven, "| by shared target =", stats.zoneShared, "| your own =", stats.zoneMine, "| hidden reads =", stats.zoneHidden)
    p("talents =", cfg.talents == false and "off" or ("read " .. swaps.reads .. " times | inspects sent " .. swaps.asks))
    local n = Now()
    for _, s in ipairs(slots) do
        local m = s.member
        if m and s.n > 0 then
            local who = s.unit
            if type(m.name) == "string" and not secret(m.name) then who = who .. " (" .. m.name .. ")" end
            p(who .. ":", m.spec and ("spec " .. m.spec .. ", " .. tostring(m.how)) or "|cffff5555spec not known yet|r",
                "| read from", s.event == "UNIT_AURA" and "buffs" or (s.event and "your casts" or (next(exact.on) and "your cooldowns" or "nothing")))
            for j = 1, MAX do
                local t = s.tr[j]
                if t then
                    local state = "ready"
                    if t.exact then
                        state = "the game's own cooldown"
                    elseif t.charges then
                        state = charge.Say(t, n)
                    else
                        for k = 1, 2 do
                            local sl = t.slot[k]
                            if secret(sl.v) or secret(sl.c) then
                                state = "timer hidden from addons"
                            elseif sl.v ~= 0 and Left(t, sl, n) > 0 and state == "ready" then
                                state = format("%d s left", Left(t, sl, n))
                            end
                        end
                    end
                    local read = ""
                    if s.event == "UNIT_AURA" then
                        if not s.live[j] then
                            read = " | |cffff5555not watched|r"
                        elseif t.def.spell.others then
                            read = " | not read on the caster"
                        elseif type(t.last) == "nil" then
                            read = " | not read yet"
                        elseif secret(t.last) then
                            read = " | last read hidden"
                        else
                            read = t.last and " | buff up" or " | buff down"
                        end
                        if t.def.spell.zone then
                            read = read .. (s.any[j] and format(" | read on %d other members", select(2, (t.zset or ""):gsub(",", ""))) or " | other members NOT read")
                        end
                    end
                    local length = t.def.cdHow and (" | length from " .. t.def.cdHow) or (t.def.spell.mods and " | length assumed" or "")
                    p(format("   %s (%d), %d s: %s%s%s", CD.CdSpellName(t.def.id), t.def.id, t.cd, state, read, length))
                end
            end
            if m.gated then p("   not shown, talent not taken: " .. m.gated) end
        end
    end
    if failed then p("|cffff5555buff sensors stopped, timing from casts and shared cooldowns: " .. failed .. "|r") end
    if waitBuild then p("the sensors are built when combat ends; until then, timing from casts and shared cooldowns") end
    if pending then p("some buff lists are applied when combat ends") end
    if stats.lastErr then p("last error: " .. stats.lastErr) end
end

local function DoorDump(p)
    door = TestDoor()
    p("value check =", DoorLine())
    if not EvalBool then return end
    for _, v in ipairs({ 0.5, 0.123456789, 37 / 255, 1 / 3, 1 / 255, 254 / 255, 1.5, 300, -0.25 }) do
        local ok, r = pcall(EvalBool, true, v, 0)
        local got
        if not ok then
            got = "refused: " .. tostring(r)
        elseif secret(r) then
            got = "hidden"
        elseif type(r) == "number" then
            got = format("%.10f (off by %.1e)", r, abs(r - v))
        else
            got = type(r)
        end
        p(format("   %.10f ->", v), got)
    end
end

local function TestTimers(p)
    local n, count, through = Now(), 0, 0
    for _, s in ipairs(slots) do
        for j = 1, MAX do
            local t = s.tr[j]
            if t and not t.exact then
                charge.Start(t, n)
                if EvalBool and not t.loop then
                    local sl = t.slot[t.cur]
                    local ok1, c = pcall(EvalBool, true, sl.c, 0)
                    local ok2, v = pcall(EvalBool, true, 1, 0)
                    if ok1 and ok2 then
                        sl.c, sl.v = c, v
                        through = through + 1
                    end
                end
                Push(t)
                count = count + 1
            end
        end
    end
    EnsureTicker()
    p("started", count, "timers by hand,", through, "of them through the value check")
end

CD.commands.cd = function(rest)
    local function p(...)
        local out = {}
        for i = 1, select("#", ...) do out[i] = tostring((select(i, ...))) end
        CD.Print(tconcat(out, " "))
    end
    local cmd, arg = rest:lower():match("^(%S*)%s*(.-)$")
    local cfg = GetCfg()
    if cmd == "show" or cmd == "hide" then
        CD.SettingsStore("cds").Set("enabled", cmd == "show")
        p("raid cooldowns", cfg.enabled and "shown" or "hidden")
    elseif cmd == "reset" then
        ResetAll(HOLD)
        p("every timer cleared")
    elseif cmd == "center" then
        CD.SettingsStore("cds").Set("pos", nil)
        p("raid cooldowns", "moved back to the default spot")
    elseif cmd == "scale" then
        local v = tonumber(arg)
        if v and v >= 0.5 and v <= 2 then
            CD.SettingsStore("cds").Set("scale", v)
        else
            p("scale takes a number from 0.5 to 2")
        end
    elseif cmd == "door" then
        DoorDump(p)
    elseif cmd == "test" then
        TestTimers(p)
    else
        Status(p)
    end
end

local help = CD.help
help[#help + 1] = "/prt cd show | hide - turn the raid cooldown list on or off"
help[#help + 1] = "/prt cd reset - clear every cooldown timer"
help[#help + 1] = "/prt cd center | scale <0.5-2> - position and size"
help[#help + 1] = "/prt cd door | test | status - checks for testing the tracker"

CD.Listen("SettingsChanged", function(store)
    if store == "cds" then ApplySoon() end
end)
CD.Listen("Unlocked", ApplySoon)

table.insert(CD.tests, function() TestTimers(function() end) end)

do
    local PREFIX, PROTOCOL = "ProgressRT", "C2"
    local LOG_LINES, BOSS_LINES = 600, 200
    local castRoot = {}
    for id, sp in pairs(SPELLS) do
        for c in pairs(sp.casts) do castRoot[c] = id end
    end
    sync.names = {}
    for id in pairs(SPELLS) do sync.names[C_Spell.GetSpellName(id) or ""] = true end
    sync.names[""] = nil
    sync.resets = { [12472] = true }

    local function Context()
        local parts = { InCombatLockdown() and "combat" or "idle" }
        local boss = C_InstanceEncounter.IsEncounterInProgress()
        if secret(boss) then parts[#parts + 1] = "boss?" elseif boss then parts[#parts + 1] = "boss" end
        local locked = C_ChatInfo.InChatMessagingLockdown()
        if secret(locked) then parts[#parts + 1] = "msglock?" elseif locked then parts[#parts + 1] = "msglock" end
        return tconcat(parts, "+")
    end

    local function Append(db, key, line, cap)
        local log = db[key] or {}
        db[key] = log
        log[#log + 1] = line
        if #log > cap + 50 then
            local over = #log - cap
            for i = 1, cap do log[i] = log[i + over] end
            for i = #log, cap + 1, -1 do log[i] = nil end
        end
    end

    local function Note(text, boss)
        local db = CD.DB()
        if not sync.session then
            sync.session = true
            local head = format("%s --- session, build %s", date("%m-%d %H:%M:%S"), (GetBuildInfo()))
            Append(db, "cdLog", head, LOG_LINES)
            Append(db, "cdBoss", head, BOSS_LINES)
        end
        local line = format("%s [%s] %s", date("%H:%M:%S"), Context(), text)
        Append(db, "cdLog", line, LOG_LINES)
        if boss then Append(db, "cdBoss", line, BOSS_LINES) end
    end

    sync.Note = Note
    function sync.Who(s)
        local m = s.member
        if m and type(m.name) == "string" and not secret(m.name) then return m.name end
        return "member " .. s.index
    end

    local function MyList()
        return SPECS[CD.SpecID() or CLASS_SPEC[ClassOf("player") or ""] or 0]
    end

    local function CdLeft(sp)
        local known
        for c in pairs(sp.casts) do
            if CD.Ask(C_SpellBook.IsSpellKnown, c) then known = c end
        end
        if not known then return nil end
        local info = C_Spell.GetSpellCooldown(known)
        if secret(info) or type(info) ~= "table" then return false end
        local start, dur, gcd = info.startTime, info.duration, info.isOnGCD
        if secret(start) or secret(dur) or secret(gcd) then return false end
        if gcd or type(dur) ~= "number" or dur <= 1.5 then return 0, 0 end
        local ends = start + dur
        return mmax(0, ends - GetTime()), floor(ends + 0.5), dur
    end

    sync.mine = { ends = {}, cast = {}, length = {} }

    function sync.mine.Learn(id, left, dur)
        if type(dur) == "number" then sync.mine.length[id] = dur end
        sync.mine.ends[id] = left > 0 and GetTime() + left or nil
    end

    function sync.mine.Guess(id)
        local now = GetTime()
        local own = slots[1].member and slots[1].member.tr[id]
        local cd = sync.mine.length[id] or (own and own.cd) or SPELLS[id].cd
        local e, cast = sync.mine.ends[id], sync.mine.cast[id]
        if cast and cd and (not e or cast + cd > e) then e = cast + cd end
        if not e or e <= now then return 0, 0 end
        return e - now, floor(e + 0.5)
    end

    local function Send()
        sync.timer = nil
        local force = sync.force
        sync.force = nil
        local channel = IsInRaid() and "RAID" or IsInGroup() and "PARTY" or nil
        local list = MyList()
        if not (channel and list) then return end
        if C_ChatInfo.InChatMessagingLockdown() then
            if not sync.pending then Note("send held: messaging locked", true) end
            sync.pending = true
            return
        end
        local parts, ends = {}, {}
        for _, e in ipairs(list) do
            local id = type(e) == "table" and e[1] or e
            local left, at, dur = CdLeft(SPELLS[id])
            if left ~= nil then
                if left ~= false and not InCombatLockdown() then
                    sync.mine.Learn(id, left, dur)
                else
                    left, at = sync.mine.Guess(id)
                end
            end
            if left == false then
                if not sync.pending then Note("send held: cooldown hidden for " .. id, true) end
                sync.pending = true
                return
            end
            if left then
                parts[#parts + 1] = format("%d:%d", id, ceil(left))
                ends[#ends + 1] = id .. "@" .. at
            end
        end
        local sig = tconcat(ends, ",")
        if #parts == 0 or (sig == sync.sig and not force and not sync.pending) then return end
        local result = C_ChatInfo.SendAddonMessage(PREFIX, PROTOCOL .. ";" .. tconcat(parts, ","), channel)
        if not secret(result) and result ~= 0 then
            Note("send refused: result " .. tostring(result), true)
            sync.pending = true
            return
        end
        Note((sync.pending and "sent after hold: " or "sent: ") .. tconcat(parts, ","), sync.pending)
        sync.pending, sync.sig = nil, sig
        stats.syncSent = stats.syncSent + 1
    end

    local function SendSoon(delay, force)
        if force then sync.force = true end
        if sync.timer then return end
        sync.timer = C_Timer.NewTimer(delay, Send)
    end

    function sync.Ask()
        sync.askTimer = nil
        local channel = IsInRaid() and "RAID" or IsInGroup() and "PARTY" or nil
        if not (channel and Live(GetCfg())) then return end
        if C_ChatInfo.InChatMessagingLockdown() then
            sync.askLater = true
            return
        end
        local result = C_ChatInfo.SendAddonMessage(PREFIX, "Q2", channel)
        if not secret(result) and result ~= 0 then
            Note("ask refused: result " .. tostring(result), true)
            sync.askLater = true
            return
        end
        sync.askLater = nil
        Note("asked the group for their cooldowns")
    end

    local function SlotOf(sender)
        local name = Ambiguate(sender, "none")
        for _, s in ipairs(slots) do
            local m = s.member
            if s.index > 1 and m and not m.fake then
                local full = m.full or GetUnitName(s.unit, true)
                if not secret(full) and full == name then return s end
            end
        end
    end

    local function Undo(g)
        local t = g.t
        t.cur = g.cur
        for k = 1, 2 do
            local sl, was = t.slot[k], g[k]
            sl.c, sl.v, sl.epoch = was[1], was[2], was[3]
        end
        Push(t)
        stats.zoneUndone = stats.zoneUndone + 1
        Note("guess undone: " .. g.t.def.id, true)
    end

    local function Shared(t, left, n)
        if left <= 0 then
            t.slot[1].v, t.slot[2].v = 0, 0
        else
            local k = 3 - t.cur
            local sl = t.slot[k]
            sl.c, sl.v, sl.epoch = 1, 1, n - (t.cd - mmin(left, t.cd))
            t.slot[t.cur].v, t.cur = 0, k
        end
        Push(t)
    end

    local function Receive(text, channel, sender)
        if secret(text) or secret(channel) or secret(sender) or (channel ~= "RAID" and channel ~= "PARTY") then return end
        if text == "Q2" then
            if Ambiguate(sender, "none") == GetUnitName("player", true) then return end
            SendSoon(0.5 + math.random() * 2.5, true)
            return
        end
        local body = text:match("^" .. PROTOCOL .. ";(.+)$")
        local old = not body
        if old then body = text:match("^C1;(.+)$") end
        local s = body and SlotOf(sender)
        if not s then return end
        stats.synced = stats.synced + 1
        local m = s.member
        m.shares = true
        local grow = false
        for id in body:gmatch("(%d+):%d+") do
            id = tonumber(id)
            if SPELLS[id] and not m.has[id] then
                m.has[id] = true
                local t = m.tr[id]
                if not (t and t.cell) then grow = true end
            end
        end
        if grow then
            Refresh()
            if s.member ~= m then return end
        end
        Note("received from " .. Ambiguate(sender, "none") .. ": " .. body)
        local n = Now()
        for id, left in body:gmatch("(%d+):(%d+)") do
            local t = s.member.tr[tonumber(id)]
            left = tonumber(left)
            if old and left == 0 and InCombatLockdown() then t = nil end
            if t and t.cd and not t.charges then
                local sp = t.def.spell
                if left > 0 and t.cd - left <= 3 then
                    CD.TauntAlert(s.member.guid or s.unit, s.member.name, s.member.class, t.def.id, left)
                end
                if sp.zone and left > 0 and t.cd - left <= 5 then
                    local g = zone.last[sp.sig]
                    if g and GetTime() - g.at < 5 then
                        if g.t ~= t then Undo(g) end
                        zone.last[sp.sig] = nil
                    else
                        zone.synced[sp.sig] = GetTime()
                    end
                end
                Shared(t, left, n)
            end
        end
        EnsureTicker()
    end

    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, event, a, b, c, d, e)
        if event == "CHAT_MSG_ADDON" then
            if a == PREFIX then Receive(b, c, d) end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local name
            if not secret(c) then
                name = not castRoot[c] and C_Spell.GetSpellName(c)
                if castRoot[c] then
                    Note("own cast " .. c .. " (tracked as " .. castRoot[c] .. ")")
                elseif name and sync.names[name] then
                    Note("own cast " .. c .. " is not tracked, but has a tracked spell's name: " .. name)
                end
            end
            if not secret(c) and castRoot[c] then
                sync.mine.cast[castRoot[c]] = GetTime()
                CD.TauntAlert(UnitGUID("player"), UnitName("player"), ClassOf("player"), castRoot[c])
            end
            if IsInGroup() and (sync.pending or secret(c) or castRoot[c] or sync.resets[c] or (name and sync.names[name])) then
                SendSoon(0.3)
            end
        elseif event == "ENCOUNTER_START" then
            sync.fight = {}
            for k, v in pairs(stats) do
                if type(v) == "number" then sync.fight[k] = v end
            end
            Note(format("boss start: %s, %d in group", secret(b) and "?" or tostring(b), GetNumGroupMembers()), true)
        elseif event == "PLAYER_REGEN_ENABLED" or event == "ENCOUNTER_END" then
            if event == "ENCOUNTER_END" and sync.fight then
                local was = sync.fight
                sync.fight = nil
                local parts = {}
                for _, k in ipairs({ "synced", "syncSent", "zoneUndone", "zoneGiven", "zoneShared", "zoneMine",
                    "zoneHidden", "group", "groupHidden", "fromGuid", "own", "ownHidden", "reads", "secret", "errors" }) do
                    parts[#parts + 1] = k .. " " .. ((stats[k] or 0) - (was[k] or 0))
                end
                Note(format("boss end: %s, %s; %s", secret(b) and "?" or tostring(b),
                    secret(e) and "?" or (e == 1 and "kill" or "wipe"), tconcat(parts, ", ")), true)
                if stats.lastErr then Note("last error: " .. stats.lastErr, true) end
            end
            if sync.pending or event == "ENCOUNTER_END" then SendSoon(1, true) end
            if sync.askLater then sync.Ask() end
        else
            if event == "PLAYER_ENTERING_WORLD" and not sync.askTimer then sync.askTimer = C_Timer.NewTimer(3, sync.Ask) end
            SendSoon(3, true)
        end
    end)

    CD.OnReady(function()
        C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
        events:RegisterEvent("CHAT_MSG_ADDON")
        events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        events:RegisterEvent("GROUP_ROSTER_UPDATE")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        events:RegisterEvent("ENCOUNTER_START")
        events:RegisterEvent("ENCOUNTER_END")
    end)
end

do
    local listeners = {}
    local store = {}
    function store.Default() return false end
    function store.Raw(key)
        local off = GetCfg().off[key]
        if off == nil then return nil end
        return not off
    end
    function store.Get(key)
        local on = store.Raw(key)
        if on == nil then return store.Default(key) end
        return on
    end
    function store.Set(key, on)
        local off
        if on ~= store.Default(key) then off = not on end
        GetCfg().off[key] = off
        CD.Fire("SettingsChanged", "cds", "off")
        for i = 1, #listeners do listeners[i]() end
    end
    function store.OnChange(fn) listeners[#listeners + 1] = fn end

    local classes = {}
    for _, c in ipairs(CLASSES) do
        local spec = c.specs[1]
        if SPECS[spec] then
            local spells = {}
            for _, id in ipairs(SPECS[spec]) do spells[#spells + 1] = { key = CdKey(spec, id), name = CD.CdSpellName(id), icon = CD.CdSpellTexture(id) } end
            classes[#classes + 1] = { token = c.token, spells = spells }
        end
    end
    CD.CDPicker = { store = store, classes = classes }
end

CD.CDReset = function() ResetAll(HOLD) end
CD.CDUnavailable = function() return unavailable end
