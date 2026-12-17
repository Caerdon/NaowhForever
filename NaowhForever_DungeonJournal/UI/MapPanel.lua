-- MapPanel.lua: the Dungeon Journal beside the world map: a dungeon's page inside one, a faction's in its zone.
local ns = _G.NaowhForever

local T = ns.THEME
local J = ns.Journal
local S = J.Settings
local St = J.Style
local PANEL_W, PANEL_PAD, PANEL_HEADER = St.PANEL_W, St.PANEL_PAD, St.PANEL_HEADER

local SCROLL_GAP = 20
local PANEL_LEVEL = 100
local CARD_INSET = 4
local VIEW_TOP = 4
local BUTTON_W, BACK_W, BUTTON_H = 90, 50, 20
local BUTTON_GAP = 6
local BESIDE_GAP = 4
local INSIDE_RIGHT, INSIDE_TOP, INSIDE_BOTTOM = 8, 70, 8
local SCREEN_ROOM = 8
local QUEST_LOG = "questLogOpen"
local QUEST_LOG_SHOWN, QUEST_LOG_FOLDED = "1", "0"

local TEXT_TITLE = ns.L("DUNGEON JOURNAL")
local TEXT_OTHER_HALF = ns.L("Other half")
local TEXT_OTHER_FACTION = ns.L("Other faction")
local TEXT_BACK = ns.L("Back")
local TEXT_MY_CLASS = ns.L("My class")
local TEXT_ALL_CLASSES = ns.L("All classes")

local panel, view
local hooked, waitingForMap = false, false
local placeQueued = false
local pages, pagesAreFactions, shownIndex = nil, false, 1
local chosen
local factionsHere = {}
local shownBoss
local folder
local drawnPage, drawnBoss, drawnAway
local stale = true

local function On()
    return S.Get("enabled") and (S.Get("mapPanel") or S.Get("mapFactions")) and not ns.GamepadStandDown()
end

local function DrawPage()
    local page = pages[shownIndex]
    view.lootDense = S.Get("newLayout") == true
    if pagesAreFactions then
        view:DrawFaction(page)
    elseif shownBoss then
        view:DrawBossLoot(shownBoss, page)
    else
        view:Draw(page)
    end
    drawnPage, drawnBoss, drawnAway, stale = page, shownBoss, J.DungeonMapAway(), false
end

local function DrawShown()
    J.ShowMapOnWorldMap(not pagesAreFactions and pages[shownIndex] or nil)
    DrawPage()
end

local function DrawIfChanged()
    local page = pages[shownIndex]
    J.ShowMapOnWorldMap(not pagesAreFactions and page or nil)
    if stale or page ~= drawnPage or shownBoss ~= drawnBoss or J.DungeonMapAway() ~= drawnAway
        or not view:Unchanged() then
        DrawPage()
    end
end

local function MarkStale()
    stale = true
end

local function RunChanged(kind)
    if kind == "run" then stale = true end
end

local function ForgetPage()
    stale = true
    if view then view:UnregisterAllEvents() end
end

local function OtherHalf()
    if not pages then return end
    shownIndex = shownIndex % #pages + 1
    shownBoss = nil
    J.UnpickOnWorldMap()
    DrawShown()
    panel.scroll:SetVerticalScroll(0)
end

local function Back()
    J.ShowBossBesideMap(nil)
    J.UnpickOnWorldMap()
end

local function ToggleClass()
    S.Set("usableOnly", not S.Get("usableOnly"))
end

local function Paint()
    panel.backdrop:Paint(1)
end

local function FitWidth()
    local barShown = panel.scroll.bar:IsShown()
    if barShown == panel.barShown then return end
    panel.barShown = barShown
    local gap = barShown and SCROLL_GAP or 0
    panel.scroll:SetPoint("BOTTOMRIGHT", -PANEL_PAD - gap, PANEL_PAD)
    view:SetWidth(PANEL_W - PANEL_PAD * 2 - gap)
    if panel:IsShown() then view:Redraw() end
end

local function BarHidden()
    if panel:IsShown() then FitWidth() end
end

local function DrawHidden()
    DrawPage()
    local room = panel.scroll:GetHeight()
    if not (room and room > 0) then
        room = UIParent:GetHeight() * UIParent:GetEffectiveScale() / panel:GetEffectiveScale()
    end
    local tall = view:GetHeight() > room
    if tall == panel.scroll.bar:IsShown() then return end
    panel.scroll.bar:SetShown(tall)
    FitWidth()
    DrawPage()
end

local function RedrawHidden()
    if stale or InCombatLockdown() or not (pages and pages[shownIndex] == drawnPage) then
        view.dirty = true
        return
    end
    DrawHidden()
end

local function BuildButtons()
    panel.switch = ns.Button(panel, TEXT_OTHER_HALF, BUTTON_W, BUTTON_H, OtherHalf)
    panel.switch:SetPoint("RIGHT", panel.close, "LEFT", -BUTTON_GAP, 0)
    panel.classOnly = ns.Button(panel, "", BUTTON_W, BUTTON_H, ToggleClass)
    panel.back = ns.Button(panel, TEXT_BACK, BACK_W, BUTTON_H, Back)
    panel.back:SetPoint("RIGHT", panel.classOnly, "LEFT", -BUTTON_GAP, 0)
end

local function Build()
    panel = J.View.Parts.Panel(TEXT_TITLE, true, nil, "journalMapPanel")
    panel.onWorldMap = true
    panel.backdrop:Card(CARD_INSET, PANEL_HEADER, CARD_INSET, CARD_INSET)
    panel.title:SetTextColor(T.accentSoft.r, T.accentSoft.g, T.accentSoft.b)
    BuildButtons()
    local scroll = ns.UI.SlimScroll(panel)
    scroll:SetPoint("TOPLEFT", PANEL_PAD, -PANEL_HEADER - VIEW_TOP)
    view = J.View.New(scroll)
    view.onWorldMap = true
    view.keepHidden = true
    view.redrawHidden = RedrawHidden
    scroll:SetScrollChild(view)
    panel.scroll = scroll
    FitWidth()
    scroll.bar:HookScript("OnShow", FitWidth)
    scroll.bar:HookScript("OnHide", BarHidden)
end

local function Place()
    local map = WorldMapFrame
    panel:SetFrameStrata(map:GetFrameStrata())
    panel:SetFrameLevel(map:GetFrameLevel() + PANEL_LEVEL)
    panel:SetScale(ns.UIScale(panel))
    panel:ClearAllPoints()
    local mapRight = (map:GetRight() or 0) * map:GetEffectiveScale()
    local screenRight = UIParent:GetRight() * UIParent:GetEffectiveScale()
    if screenRight - mapRight >= (PANEL_W + SCREEN_ROOM) * panel:GetEffectiveScale() then
        panel:SetPoint("TOPLEFT", map, "TOPRIGHT", BESIDE_GAP, 0)
        panel:SetPoint("BOTTOMLEFT", map, "BOTTOMRIGHT", BESIDE_GAP, 0)
    else
        panel:SetPoint("TOPRIGHT", map, "TOPRIGHT", -INSIDE_RIGHT, -INSIDE_TOP)
        panel:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", -INSIDE_RIGHT, INSIDE_BOTTOM)
    end
end

local function PaintButtons()
    local two = #pages > 1
    panel.switch:SetShown(two)
    ns.SetButtonText(panel.switch, pagesAreFactions and TEXT_OTHER_FACTION or TEXT_OTHER_HALF)
    panel.classOnly:ClearAllPoints()
    panel.classOnly:SetPoint("RIGHT", two and panel.switch or panel.close, "LEFT", -BUTTON_GAP, 0)
    ns.SetButtonText(panel.classOnly, S.Get("usableOnly") and TEXT_MY_CLASS or TEXT_ALL_CLASSES)
    panel.back:SetShown(shownBoss ~= nil)
end

local function Pick()
    pages, pagesAreFactions = nil, false
    if not (On() and WorldMapFrame:IsShown()) then return end
    if chosen and S.Get("mapPanel") then
        pages = chosen
        return
    end
    local here = S.Get("mapPanel") and J.Current()
    if here then
        pages = here
    elseif S.Get("mapFactions") and #J.FactionsHere(factionsHere) > 0 then
        pages, pagesAreFactions = factionsHere, true
    end
end

local function Refresh()
    Pick()
    if not pages then
        if panel then panel:Hide() end
        J.ShowMapOnWorldMap(nil)
        return
    end
    if not panel then Build() end
    if shownIndex > #pages then shownIndex = 1 end
    Paint()
    PaintButtons()
    Place()
    panel:Show()
    DrawIfChanged()
    panel.scroll:SetVerticalScroll(0)
end

local function Hide()
    chosen, shownBoss = nil, nil
    if panel then panel:Hide() end
    J.ShowMapOnWorldMap(nil)
end

local function MapResized()
    if panel and panel:IsShown() then Place() end
    J.FitMapOnWorldMap()
end

local function PlaceAfterMove()
    placeQueued = false
    if panel and panel:IsShown() then Place() end
end

local function MapMoved()
    if placeQueued or not (panel and panel:IsShown()) then return end
    placeQueued = true
    C_Timer.After(0, PlaceAfterMove)
end

local function FoldQuestLog()
    if InCombatLockdown() then
        if folder then folder:RegisterEvent("PLAYER_REGEN_ENABLED") end
        return
    end
    if folder then folder:UnregisterEvent("PLAYER_REGEN_ENABLED") end
    local account = ns.AccountSettings()
    if On() and S.Get("mapPanel") and J.Current() then
        if account.journalQuestLogWas == nil then
            account.journalQuestLogWas = GetCVar(QUEST_LOG) or QUEST_LOG_SHOWN
            SetCVar(QUEST_LOG, QUEST_LOG_FOLDED)
        end
    elseif account.journalQuestLogWas ~= nil then
        SetCVar(QUEST_LOG, account.journalQuestLogWas)
        account.journalQuestLogWas = nil
    end
end

local function Prewarm()
    if not (On() and S.Get("mapPanel")) or InCombatLockdown() or WorldMapFrame:IsShown() then return end
    local here = J.Current()
    if not here then return end
    if not panel then
        Build()
        panel:Hide()
    end
    pages, pagesAreFactions, shownIndex, shownBoss, chosen = here, false, 1, nil, nil
    Place()
    DrawHidden()
    J.PrewarmMapOnWorldMap(here[1])
end

local function FolderEvent(_, event)
    if event == "PLAYER_ENTERING_WORLD" and not (panel and panel:IsShown()) then ForgetPage() end
    FoldQuestLog()
    if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(0, Prewarm) end
end

local function MapShown()
    J.WindowAwayForMap(true)
    Refresh()
end

local function MapHidden()
    Hide()
    J.WindowAwayForMap(false)
end

local function MapChanged()
    if not (panel and panel:IsShown()) then return end
    local away = J.DungeonMapAway()
    J.WorldMapChanged()
    if J.DungeonMapAway() == away then return end
    stale = true
    if shownBoss and J.DungeonMapAway() then
        shownBoss = nil
        PaintButtons()
        view:Draw(pages[shownIndex])
    else
        view:Redraw()
    end
end

local function Hook()
    if hooked then return end
    hooked = true
    folder = CreateFrame("Frame")
    folder:SetScript("OnEvent", FolderEvent)
    WorldMapFrame:HookScript("OnShow", MapShown)
    WorldMapFrame:HookScript("OnHide", MapHidden)
    hooksecurefunc(WorldMapFrame, "OnMapChanged", MapChanged)
    WorldMapFrame:HookScript("OnSizeChanged", MapResized)
    hooksecurefunc(WorldMapFrame, "SetPoint", MapMoved)
    hooksecurefunc(WorldMapFrame, "SetScale", MapMoved)
end

local function HookAndRefresh()
    Hook()
    folder:RegisterEvent("PLAYER_ENTERING_WORLD")
    FoldQuestLog()
    Refresh()
end

local function Sync()
    ForgetPage()
    if folder then
        if On() then folder:RegisterEvent("PLAYER_ENTERING_WORLD") else folder:UnregisterAllEvents() end
    end
    FoldQuestLog()
    if not On() then
        Hide()
        return
    end
    if WorldMapFrame then
        HookAndRefresh()
    elseif not waitingForMap then
        waitingForMap = true
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", HookAndRefresh)
    end
end

local function SettingChanged(key)
    if key == "enabled" or key == "mapPanel" or key == "mapFactions" then
        Sync()
        if hooked then Refresh() end
    elseif panel and panel:IsShown() then
        PaintButtons()
        view:Redraw()
    else
        stale = true
    end
end

function J.ShowDungeonBesideMap(dungeon, with)
    if not (dungeon and S.Get("enabled") and S.Get("mapPanel") and not ns.GamepadStandDown()) then return end
    if not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
    local list = { dungeon }
    if with then
        for i = 1, #with do
            if with[i] ~= dungeon then list[#list + 1] = with[i] end
        end
    end
    chosen, shownBoss, shownIndex = list, nil, 1
    Refresh()
    return true
end

function J.ShowBossBesideMap(boss)
    if not (panel and panel:IsShown() and pages) or pagesAreFactions then return end
    shownBoss = boss
    PaintButtons()
    DrawShown()
    panel.scroll:SetVerticalScroll(0)
end

S.OnChange(SettingChanged)
ns.OnApply(Sync)
hooksecurefunc(ns, "RedrawJournalWindow", MarkStale)
hooksecurefunc(J.Favourites, "Toggle", MarkStale)
J.Kills.OnRun(MarkStale)
J.Runs.OnChange(RunChanged)
if ns.BiS then ns.BiS.OnListChange(MarkStale) end
if ns.StatWeights then ns.StatWeights.OnChange(MarkStale) end
