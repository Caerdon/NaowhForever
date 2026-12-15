-- LootSession.lua: the Loot Session window: every item the Loot Feed counted this session, most valuable first.
local ns = _G.NaowhForever

local T = ns.THEME
local Shared = ns.Shared
local Parts, St, View = Shared.Parts, Shared.Style, Shared.View
local LF = ns.LootFeed

local GetItemInfoInstant = C_Item.GetItemInfoInstant

local PAGE = "QoL/Loot & Items"
local WIDTH, HEIGHT = 520, 520
local HEADER, PAD, FOOTER, SCROLLBAR = St.WINDOW_HEADER, St.WINDOW_PAD, St.WINDOW_FOOTER, St.SCROLLBAR
local INSET = St.CONTENT_INSET
local BOTTOM_H = 34
local BUTTON_W, BUTTON_H = 90, 24
local CARD_INSET = 6
local SCROLL_GAP = 4
local VIEW_SPARE = 8
local SUMMARY_SIZE = 12
local EVENTS = {}

local TEXT_TITLE = ns.L("Loot Session")
local TEXT_SUBTITLE = ns.L("Every item counted toward gold per hour, most valuable first.")
local TEXT_EMPTY = ns.L("Nothing looted this session yet.")
local TEXT_LOOTED = ns.L("%d looted")
local TEXT_SESSION = ns.L("%s in %s this session.")
local TEXT_STOPPED = ns.L("Stopped.")
local TEXT_START, TEXT_STOP = ns.L("Start"), ns.L("Stop")
local TEXT_RESET = ns.L("Reset")
local TEXT_RESET_ASK = ns.L("Start the loot session again from zero?")

local window, view, summary, startStop

local function ByWorth(a, b)
    return a.worth > b.worth
end

local Draw = {}

function Draw:Redraw()
    self:Clear()
    local order, value, elapsed, running = LF.Session()
    table.sort(order, ByWorth)
    for _, entry in ipairs(order) do
        self:Add("item", (GetItemInfoInstant(entry.link)), TEXT_LOOTED:format(entry.count), Parts.Coins(entry.worth, true))
    end
    if #order == 0 then self:Note(TEXT_EMPTY) end
    self:Fit(EVENTS)
    local text = elapsed >= 1 and TEXT_SESSION:format(Parts.Coins(value), SecondsToTime(elapsed)) or ""
    summary:SetText(running and text or strtrim(text .. " " .. TEXT_STOPPED))
    startStop.label:SetText(running and TEXT_STOP or TEXT_START)
end

local function ResetClicked()
    ns.Confirm(TEXT_RESET_ASK, ns.ResetLootFeedSession)
end

local function OnSessionChange()
    if window and window:IsShown() then view:QueueRedraw() end
end

local function Build()
    window = Parts.Window(WIDTH, HEIGHT, "lootSessionWindow")
    window.backdrop:Card(CARD_INSET, HEADER + CARD_INSET, CARD_INSET, FOOTER + CARD_INSET)
    Parts.TitleBar(window, TEXT_TITLE, TEXT_SUBTITLE, PAGE)
    Parts.FooterBrand(window, PAGE)

    local reset = ns.Button(window, TEXT_RESET, BUTTON_W, BUTTON_H, ResetClicked)
    reset:SetPoint("BOTTOMRIGHT", -INSET, FOOTER + PAD)
    startStop = ns.Button(window, TEXT_START, BUTTON_W, BUTTON_H, LF.StartStop)
    startStop:SetPoint("RIGHT", reset, "LEFT", -PAD, 0)
    ns.AccentBorder(startStop)
    summary = ns.Font(window, SUMMARY_SIZE, nil, T.muted)
    summary:SetPoint("LEFT", window, "BOTTOMLEFT", INSET, FOOTER + PAD + BUTTON_H / 2)
    summary:SetPoint("RIGHT", startStop, "LEFT", -PAD, 0)
    summary:SetJustifyH("LEFT")

    local scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", INSET, -(HEADER + PAD))
    scroll:SetPoint("BOTTOMRIGHT", -SCROLLBAR - SCROLL_GAP, FOOTER + PAD + BOTTOM_H)
    view = View.New(scroll, View.NewKinds(), Draw)
    view:SetWidth(WIDTH - INSET - SCROLLBAR - PAD - VIEW_SPARE)
    scroll:SetScrollChild(view)
    LF.OnSessionChange = OnSessionChange
end

function ns.OpenLootSession()
    if not window then Build() end
    if window:IsShown() then
        window:Hide()
        return
    end
    window:SetScale(ns.UIScale())
    window:Show()
    window.backdrop:Paint(1)
    view:Redraw()
end
