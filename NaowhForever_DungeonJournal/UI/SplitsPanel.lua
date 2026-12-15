-- SplitsPanel.lua: Speedrun Splits' panel: the raid run's time against your best, each boss's split against its best, and Start, Stop and Reset (J.SplitsPanel).
local ns = _G.NaowhForever

local J = ns.Journal
local S = J.Settings
local Splits = J.Splits
local Runs = J.Runs
local Parts = ns.Shared.Parts
local VP = J.View.Parts
local St = J.Style

local WIDTH = 240
local MIN_MAX_H, SCREEN_SHARE = 300, 0.6
local PLACE = { "RIGHT", "RIGHT", -60, 160 }
local SETTINGS_PAGE = "Dungeon Journal/Journal"
local SETTINGS_CARD = "speedrunSplits"
local BUTTON_W, BUTTON_GAP = 56, 4

local MOVER_LABEL = "Speedrun Splits"
local TEXT_TITLE = ns.L(MOVER_LABEL)
local TEXT_SETTINGS_TIP = ns.L("Speedrun Splits settings")
local TEXT_SETTINGS_HINT = ns.L("Opens the Speedrun Splits settings.")
local TEXT_START = ns.L("Start")
local TEXT_STOP = ns.L("Stop")
local TEXT_RESET = ns.L("Reset")
local TEXT_RESET_CONFIRM = ns.L("Reset this run? Its splits are not kept.")
local TEXT_NO_BEST = ns.L("No best yet")
local TEXT_BEST = ns.L("best %s")
local TEXT_OF_BEST = ns.L("%s / best %s")
local TEXT_PAIR = "%s  %s"
local TEXT_MINUS, TEXT_PLUS = "-", "+"

local panel
local closed
local unlocked
local drawnAt
local bosses, entries = {}, {}
local kills

local function On()
    return Splits.On()
end

local function Scale()
    return ns.UIScale() * (S.Get("splitsScale") or 1)
end

local function MaxH()
    local screen = (UIParent:GetHeight() or 0) * SCREEN_SHARE / Scale()
    return math.max(MIN_MAX_H, math.floor(screen))
end

local function Opacity()
    return S.Get("splitsAlpha") or 1
end

local function LoadPosition()
    local pos = S.Get("splitsPos")
    if type(pos) == "table" then return pos.point, pos.relPoint, pos.x, pos.y end
end

local function SavePosition(point, relPoint, x, y)
    S.Set("splitsPos", { point = point, relPoint = relPoint, x = x, y = y })
end

local function Mover(frame, onMoved)
    return ns.UI.AttachMover(frame, MOVER_LABEL, onMoved, SETTINGS_PAGE, SETTINGS_PAGE .. ":" .. SETTINGS_CARD)
end

local function Delta(seconds)
    local sign = seconds <= 0 and TEXT_MINUS or TEXT_PLUS
    return J.Colored(seconds <= 0 and St.HAVE_RGB or St.RED_RGB, sign .. VP.FightLength(math.abs(seconds)))
end

local function BySplit(a, b)
    return kills[a.encounters[1]] < kills[b.encounters[1]]
end

local function Entry(i)
    local entry = entries[i] or {}
    entries[i] = entry
    return entry
end

local function BossEntry(i, boss, vs)
    local entry = Entry(i)
    local id = boss.encounters[1]
    local at, best = kills and kills[id], vs and vs[id]
    entry.text, entry.done, entry.sub = boss.name, at ~= nil, nil
    if at then
        entry.sub = best and TEXT_PAIR:format(VP.FightLength(at), Delta(at - best)) or VP.FightLength(at)
    elseif best then
        entry.sub = TEXT_BEST:format(VP.FightLength(best))
    end
end

local function Order(dungeon)
    for _, wing in ipairs(dungeon.wings) do
        for _, boss in ipairs(wing.bosses) do
            if Runs.Counts(boss) and kills and kills[boss.encounters[1]] then bosses[#bosses + 1] = boss end
        end
    end
    table.sort(bosses, BySplit)
    for _, wing in ipairs(dungeon.wings) do
        for _, boss in ipairs(wing.bosses) do
            if Runs.Counts(boss) and not (kills and kills[boss.encounters[1]]) then bosses[#bosses + 1] = boss end
        end
    end
end

local function Compared(run, dungeon)
    if run then return run.vs end
    return dungeon and Splits.Best(dungeon.key)
end

local function Total(now)
    local run = Splits.Run()
    local vs = Compared(run, panel.dungeon)
    local bestTime = vs and vs.done
    local bar = panel.bar
    if not run then
        bar.text:SetText(bestTime and TEXT_BEST:format(VP.FightLength(bestTime)) or TEXT_NO_BEST)
        bar:SetValue(0)
        return
    end
    local elapsed = Splits.Elapsed(run, now)
    bar:SetValue(bestTime and math.min(elapsed / bestTime, 1) or 0)
    if run.done and bestTime then
        bar.text:SetText(TEXT_PAIR:format(VP.FightLength(elapsed), Delta(elapsed - bestTime)))
    elseif bestTime then
        bar.text:SetText(TEXT_OF_BEST:format(VP.FightLength(elapsed), VP.FightLength(bestTime)))
    else
        bar.text:SetText(VP.FightLength(elapsed))
    end
end

local function OnUpdate()
    local now = time()
    if now == drawnAt then return end
    drawnAt = now
    Total(now)
end

local function Draw()
    local run = Splits.Run()
    local dungeon = run and J.Get(run.dungeon) or Splits.Here()
    panel.dungeon = dungeon
    panel.title:SetText(dungeon and dungeon.name or TEXT_TITLE)
    kills = run and run.kills
    local compared = Compared(run, dungeon)
    local vs = compared and compared.kills
    wipe(bosses)
    if dungeon then Order(dungeon) end
    for i, boss in ipairs(bosses) do BossEntry(i, boss, vs) end
    for i = #bosses + 1, #entries do entries[i] = nil end
    if panel:Fit(panel:SetRows(entries)) then
        panel:SetTrackerWidth(WIDTH)
        panel:Fit(panel:SetRows(entries))
    end
    local running = Splits.Running()
    panel.start.label:SetText(running and TEXT_STOP or TEXT_START)
    panel.start:SetEnabled(running or Splits.Here() ~= nil)
    panel.reset:SetEnabled(run ~= nil)
    drawnAt = nil
    Total()
    panel:SetScript("OnUpdate", running and OnUpdate or nil)
end

local function StartClicked()
    if Splits.Running() then return Splits.Stop() end
    Splits.Start()
end

local function ResetClicked()
    if Splits.Running() then return ns.Confirm(TEXT_RESET_CONFIRM, Splits.Reset) end
    Splits.Reset()
end

local function Hide()
    panel:SetScript("OnUpdate", nil)
    panel:Hide()
end

local function Closed()
    closed = true
    Hide()
end

local function Build()
    panel = Parts.TrackerPanel(TEXT_TITLE, {
        width = WIDTH, bar = true, maxHeight = MaxH, titleTip = TEXT_TITLE,
        settings = { page = SETTINGS_PAGE, card = SETTINGS_CARD, tip = TEXT_SETTINGS_TIP, hint = TEXT_SETTINGS_HINT },
        opacity = Opacity, onClose = Closed,
        load = LoadPosition, save = SavePosition, place = PLACE, mover = Mover,
    })
    panel.start = ns.Button(panel, TEXT_START, BUTTON_W, St.ACTION, StartClicked)
    panel.start:SetPoint("BOTTOMLEFT", St.PANEL_PAD, St.PANEL_PAD)
    ns.AccentBorder(panel.start)
    panel.reset = ns.Button(panel, TEXT_RESET, BUTTON_W, St.ACTION, ResetClicked)
    panel.reset:SetPoint("LEFT", panel.start, "RIGHT", BUTTON_GAP, 0)
    panel:Hide()
end

local function Wanted()
    if not On() then return false end
    if unlocked then return true end
    return not closed and (Splits.Here() ~= nil or Splits.Running())
end

local function Refresh(kind)
    if kind == "place" and Splits.Here() then closed = nil end
    if not Wanted() then
        if panel then Hide() end
        return
    end
    if not panel then Build() end
    panel:SetScale(Scale())
    panel:Paint()
    if not panel:IsShown() then
        panel:Place()
        panel:Show()
    end
    panel.mover:SetShown(unlocked == true)
    Draw()
end

local function OnSettingChanged(key)
    if not panel then return end
    if key == "splitsAlpha" then
        panel:Paint()
    elseif key == "splitsScale" then
        panel:SetScale(Scale())
    end
end

local SplitsPanel = {}
J.SplitsPanel = SplitsPanel

function SplitsPanel.IsShown()
    return panel ~= nil and panel:IsShown()
end

Splits.OnChange(Refresh)
S.OnChange(OnSettingChanged)
hooksecurefunc(ns, "ShowUnlockMode", function()
    unlocked = On() == true
    Refresh()
end)
hooksecurefunc(ns, "HideUnlockMode", function()
    unlocked = false
    Refresh()
end)
