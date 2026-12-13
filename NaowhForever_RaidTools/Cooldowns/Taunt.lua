-- Taunt.lua: a line on screen while someone in the group's Challenging Shout or Challenging Roar holds the mobs, counting down the seconds left.
local ns = _G.NaowhForever

local CD = ns.RaidTools.Cooldowns

local TAUNTS = { [1161] = { hold = 6, cd = 600 }, [5209] = { hold = 6, cd = 600 } }
local REPEAT_GAP = 5
local TICK = 0.1
local ROW_GAP = 2
local SAMPLE = { name = "Warrior", class = "WARRIOR", spell = 1161, ends = math.huge, shown = 4.2 }

local TEXT_LINE = "%s %s  |cffffffff%s|r"

local frame
local last = {}
local active, rows = {}, {}

local function Cfg()
    return CD.Settings().taunt
end

local function Ensure()
    if frame then return end
    frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(420, 34)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame.mover = ns.UI.AttachMover(frame, "Taunt Alerts", CD.SavePosition("taunt"), CD.TAUNT_PAGE,
        CD.TAUNT_PAGE .. ":taunt")
    CD.Place(frame, "taunt")
    frame:Hide()
end

local function Coloured(name, class)
    local r, g, b = CD.ClassRGB(class, 1)
    return ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, name)
end

local function Row(i)
    if not rows[i] then
        local row = frame:CreateFontString(nil, "OVERLAY")
        if i == 1 then
            row:SetPoint("CENTER", frame)
        else
            row:SetPoint("TOP", rows[i - 1], "BOTTOM", 0, -ROW_GAP)
        end
        rows[i] = row
    end
    return rows[i]
end

local function Refresh()
    local now = GetTime()
    local list = {}
    for key, t in pairs(active) do
        if now >= t.ends then
            active[key] = nil
        else
            list[#list + 1] = t
        end
    end
    table.sort(list, function(a, b) return a.ends > b.ends end)
    local size = Cfg().textSize
    for i, t in ipairs(list) do
        local row = Row(i)
        row:SetFont(CD.GetFont(), size, "OUTLINE")
        local left = t.shown or t.ends - now
        left = ns.RaidToolsSettings.Get("decimals") and ("%.1f"):format(left) or tostring(math.ceil(left))
        row:SetText(TEXT_LINE:format(Coloured(t.name, t.class), C_Spell.GetSpellName(t.spell) or "", left))
        row:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    frame:SetShown(#list > 0)
    return #list > 0
end

local acc = 0
local function OnUpdate(self, elapsed)
    acc = acc + elapsed
    if acc < TICK then return end
    acc = 0
    if not Refresh() then self:SetScript("OnUpdate", nil) end
end

local function Start()
    Ensure()
    acc = 0
    frame:SetScript("OnUpdate", OnUpdate)
    Refresh()
end


function CD.TauntAlert(who, name, class, spell, left)
    local cfg = Cfg()
    local taunt = TAUNTS[spell]
    if not taunt or not cfg.enabled or (not CD.IsSecret(name) and name == nil) then return end
    if who ~= "sample" and not CD.ShowHere(cfg.showIn) then return end
    local key = who .. ":" .. spell
    local now = GetTime()
    if last[key] and now - last[key] < REPEAT_GAP then return end
    last[key] = now
    if cfg.anyone or who == UnitGUID("player") then
        CD.Media.PlaySound(cfg.sound)
        if cfg.speak then CD.Media.Speak(cfg.speakText) end
    end
    local ends = now - (taunt.cd - (left or taunt.cd)) + taunt.hold
    if ends <= now then return end
    active[key] = { name = name, class = class, spell = spell, ends = ends }
    Start()
end

CD.Listen("Unlocked", function()
    local on = CD.IsUnlocked("taunt")
    if on or frame then
        active.sample = on and SAMPLE or nil
        Start()
    end
    if frame then
        CD.Place(frame, "taunt")
        frame.mover:SetShown(on)
    end
end)

CD.Listen("SettingsChanged", function()
    if frame then Refresh() end
end)

table.insert(CD.tests, function()
    last = {}
    CD.TauntAlert("sample", SAMPLE.name, SAMPLE.class, SAMPLE.spell)
end)
