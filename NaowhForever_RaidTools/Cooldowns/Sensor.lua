-- Sensor.lua: the raid cooldowns' shared helpers: a spell-filtered aura container per unit and whether it holds an aura, talent ranks, class colours, spell names and pixel-snapped sizes.
local ns = _G.NaowhForever

local CD = ns.RaidTools.Cooldowns
local _G = _G
local IsSecret = CD.IsSecret

function CD.Ask(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or IsSecret(v) then return nil end
    return v and true or false
end

function CD.InInstance()
    local ok, inside, kind = pcall(IsInInstance)
    if not ok or IsSecret(inside) or IsSecret(kind) then return true end
    return (inside and (kind == "party" or kind == "raid")) and true or false
end

function CD.SpecID()
    local CSI = _G.C_SpecializationInfo
    if not (CSI and CSI.GetSpecialization and CSI.GetSpecializationInfo) then return nil end
    local ok, index = pcall(CSI.GetSpecialization)
    if not ok or IsSecret(index) or type(index) ~= "number" then return nil end
    local okI, id = pcall(CSI.GetSpecializationInfo, index)
    if not okI or IsSecret(id) or type(id) ~= "number" or id == 0 then return nil end
    return id
end

function CD.HasTemplate(name)
    local X = _G.C_XMLUtil
    if not (X and X.GetTemplateInfo) then return false end
    local ok, info = pcall(X.GetTemplateInfo, name)
    return ok and info ~= nil
end

do
    local function InitSensorButton(b)
        pcall(b.SetSize, b, 1, 1)
        pcall(b.SetMouseClickEnabled, b, false)
        pcall(b.SetMouseMotionEnabled, b, false)
    end

    local function AddSensorGroup(container, key, filter, include, stride)
        return pcall(container.AddAuraGroup, container, key, filter, {
            maxFrameCount = 1,
            candidateFilters = { includeSpellIDs = include },
            initializeFrame = InitSensorButton,
            layout = { elementWidth = stride, elementHeight = 1, elementSpacing = 0, lineSpacing = 0 },
        })
    end

    function CD.NewUnitSensor(host, unit, key, include, filter)
        local ok, c = pcall(CreateFrame, "AuraContainer", nil, host, "CustomAuraContainerTemplate")
        if not ok or not c then return nil, "the client refused the AuraContainer frame" end
        c:SetSize(1, 1)
        c:SetPoint("TOPLEFT", _G.UIParent, "TOPLEFT", -11, 0)
        pcall(c.EnableMouse, c, false)
        local okG, err = AddSensorGroup(c, key, filter or "HELPFUL", include, 50000)
        if not okG then return nil, tostring(err) end
        pcall(c.SetUnit, c, unit)
        pcall(c.SetEnabled, c, false)
        return c
    end

    function CD.SensorLit(c) return c:IsMouseOver(1e5, -1e5, 0, 0) end
end

do
    local issecrettable = _G.issecrettable
    local function Churns(info)
        if IsSecret(info) or info == nil or (issecrettable and issecrettable(info)) then return true end
        local full, added, removed = info.isFullUpdate, info.addedAuras, info.removedAuraInstanceIDs
        if IsSecret(full) or IsSecret(added) or IsSecret(removed) then return true end
        return (full or added or removed) and true or false
    end
    function CD.AuraPayloadChurns(info)
        local ok, churns = pcall(Churns, info)
        return not ok or churns
    end
end

function CD.Coalesce(fn)
    local queued = false
    local function run()
        queued = false
        fn()
    end
    return function()
        if queued then return end
        queued = true
        _G.C_Timer.After(0, run)
    end
end

do
    local lastInspect = 0
    if _G.NotifyInspect then hooksecurefunc("NotifyInspect", function() lastInspect = GetTime() end) end

    function CD.SendInspect(unit, gap)
        if GetTime() - lastInspect < (gap or 2) then return false, "wait" end
        local sheet = _G.InspectFrame
        if sheet and sheet:IsShown() then return false, "wait" end
        if CD.Ask(_G.UnitIsVisible, unit) == false then return false, "unit" end
        if CD.Ask(_G.CanInspect, unit) ~= true or not _G.NotifyInspect then return false, "unit" end
        lastInspect = GetTime()
        pcall(_G.NotifyInspect, unit)
        return true
    end
end

do
    local consts = _G.Constants and _G.Constants.TraitConsts
    local INSPECT = (consts and consts.INSPECT_TRAIT_CONFIG_ID) or -1
    local wanted, index = {}, {}

    function CD.TalentWant(state, class, id)
        local list = state.ids[class]
        if not list then
            list = {}
            state.ids[class] = list
        end
        if state.all[id] ~= class then
            state.all[id] = class
            list[#list + 1] = id
        end
        wanted[id] = true
    end

    local function Index(T, tree, config)
        local nodes = T.GetTreeNodes(tree)
        if type(nodes) ~= "table" then return nil, 0 end
        local idx, found = {}, 0
        for _, nodeID in ipairs(nodes) do
            local node = T.GetNodeInfo(config, nodeID)
            local entries = type(node) == "table" and node.entryIDs
            if type(entries) == "table" then
                for _, entryID in ipairs(entries) do
                    local e = T.GetEntryInfo(config, entryID)
                    local d = type(e) == "table" and e.definitionID and T.GetDefinitionInfo(e.definitionID)
                    local spell = type(d) == "table" and d.spellID
                    if spell and wanted[spell] then
                        local spots = idx[spell]
                        if not spots then
                            spots = {}
                            idx[spell] = spots
                            found = found + 1
                        end
                        spots[#spots + 1] = { node = nodeID, entry = entryID }
                    end
                end
            end
        end
        return idx, found
    end

    function CD.TalentRanks(state, class, config)
        config = config or INSPECT
        local T = _G.C_Traits
        local want = state.ids[class]
        if not (want and T and T.GetConfigInfo and T.GetTreeNodes and T.GetNodeInfo and T.GetEntryInfo and T.GetDefinitionInfo) then return nil end
        if config == INSPECT and T.HasValidInspectData and T.HasValidInspectData() == false then return nil end
        local info = T.GetConfigInfo(config)
        local trees = type(info) == "table" and info.treeIDs
        if type(trees) ~= "table" then return nil end
        local out
        for _, tree in ipairs(trees) do
            local idx = index[tree]
            if not idx and (state.misses[tree] or 0) < 3 then
                local found
                idx, found = Index(T, tree, config)
                if idx and found > 0 then
                    index[tree] = idx
                else
                    idx = nil
                    state.misses[tree] = (state.misses[tree] or 0) + 1
                end
            end
            if idx then
                for _, id in ipairs(want) do
                    local spots = idx[id]
                    if spots then
                        local got = 0
                        for _, spot in ipairs(spots) do
                            local node = T.GetNodeInfo(config, spot.node)
                            if type(node) == "table" and node.subTreeActive ~= false then
                                local act, rank = node.activeEntry, node.activeRank
                                if type(act) == "table" and act.entryID == spot.entry and type(rank) == "number" and rank > got then got = rank end
                            end
                        end
                        out = out or {}
                        out[id] = got
                    end
                end
            end
        end
        return out
    end

    function CD.TalentLength(base, mods, ranks, spec, guess)
        local cd, mul = base, 1
        for _, mod in ipairs(mods) do
            local rank = 1
            if mod[1] then
                rank = ranks and ranks[mod[1]]
                if type(rank) ~= "number" then
                    if not guess then return nil end
                    rank = mod.likely and 1 or 0
                end
            end
            if mod.spec and mod.spec ~= spec then rank = 0 end
            if rank > 0 then cd, mul = cd + (mod.add or 0) * rank, mul * (1 + (mod.pct or 0) * rank / 100) end
        end
        return math.floor(math.max(5, math.min(3600, cd * mul)) + 0.5)
    end

    function CD.TalentConfig()
        local CT = _G.C_ClassTalents
        if not (CT and CT.GetActiveConfigID) then return nil end
        local ok, id = pcall(CT.GetActiveConfigID)
        if ok and type(id) == "number" and not IsSecret(id) then return id end
        return nil
    end
end

function CD.ClassOf(unit)
    local ok, _, token = pcall(UnitClass, unit)
    if not ok or IsSecret(token) then return nil end
    return token
end

function CD.ClassRGB(class, d)
    d = d or 0.7
    local CC = _G.C_ClassColor
    local c = class and CC and CC.GetClassColor and CC.GetClassColor(class)
    if not c and class and _G.RAID_CLASS_COLORS then c = _G.RAID_CLASS_COLORS[class] end
    if c then return c.r or d, c.g or d, c.b or d end
    return d, d, d
end

function CD.GetFont()
    return CD.Media.Font("")
end

function CD.CdSpellTexture(spellID)
    local tex = C_Spell.GetSpellTexture(spellID)
    if not IsSecret(tex) and tex then return tex end
    return 134400
end

function CD.CdSpellName(spellID)
    local name = C_Spell.GetSpellName(spellID)
    if not IsSecret(name) and name then return name end
    return "Spell " .. spellID
end

local wholeSecondsFmt
function CD.WholeSecondsFormatter()
    if wholeSecondsFmt == nil then
        wholeSecondsFmt = false
        local CSU = _G.C_StringUtil
        if CSU and CSU.CreateNumericRuleFormatter then
            local f = CSU.CreateNumericRuleFormatter()
            if f and f.SetBreakpoints then
                local up = (_G.Enum and _G.Enum.NumericRuleFormatRounding
                    and _G.Enum.NumericRuleFormatRounding.Up) or 1
                local ok = pcall(f.SetBreakpoints, f, {
                    { threshold = 0, format = "%d", components = { { step = 1, rounding = up } } },
                })
                if ok then wholeSecondsFmt = f end
            end
        end
    end
    return wholeSecondsFmt or nil
end

function CD.DurationTextBinding(fs, formatter)
    local DU = _G.C_DurationUtil
    if not (DU and DU.CreateDurationTextBinding) then return nil end
    local ok, b = pcall(function()
        local b = DU.CreateDurationTextBinding()
        local f = formatter and formatter()
        if f then b:SetFormatter(f) else b:SetTextFormat("%d") end
        b:SetExpiredText("")
        b:SetZeroDurationText("")
        b:SetFontString(fs)
        return b
    end)
    return ok and b or nil
end

function CD.PixelScale(region)
    local ok, es = pcall(region.GetEffectiveScale, region)
    local _, ph = GetPhysicalScreenSize()
    if not ok or IsSecret(es) or type(es) ~= "number" or es <= 0 or type(ph) ~= "number" or ph <= 0 then return nil end
    return es * ph / 768
end

function CD.PixelSize(units, region)
    local ppu = CD.PixelScale(region)
    if not ppu or units == 0 then return units end
    local px = math.floor(math.abs(units) * ppu + 0.5 + 0.001)
    if px < 1 then px = 1 end
    return (units < 0 and -px or px) / ppu
end

function CD.PixelPoint(frame, point, rel, relPoint, x, y)
    x, y = x or 0, y or 0
    frame:SetPoint(point, rel, relPoint, x, y)
    local ppu = CD.PixelScale(frame)
    local ok, l, b = pcall(frame.GetRect, frame)
    if not (ppu and ok) or IsSecret(l) or IsSecret(b) or type(l) ~= "number" or type(b) ~= "number" then return false end
    l, b = l * ppu, b * ppu
    local dx, dy = math.floor(l + 0.5 + 0.001) - l, math.floor(b + 0.5 + 0.001) - b
    if math.abs(dx) < 0.001 then dx = 0 end
    if math.abs(dy) < 0.001 then dy = 0 end
    if dx ~= 0 or dy ~= 0 then frame:SetPoint(point, rel, relPoint, x + dx / ppu, y + dy / ppu) end
    return true
end

function CD.PixelBorderIcon(frame)
    local border = frame:CreateTexture(nil, "BACKGROUND")
    border:SetColorTexture(0, 0, 0, 1)
    border:SetAllPoints()
    local icon = frame:CreateTexture(nil, "ARTWORK")
    local ppu = CD.PixelScale(frame)
    local d = (ppu and math.abs(ppu - 1) >= 0.0005) and 1 / ppu or 1
    icon:SetPoint("TOPLEFT", frame, "TOPLEFT", d, -d)
    icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -d, d)
    return icon, border
end
