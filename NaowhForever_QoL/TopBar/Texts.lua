-- Texts.lua: the Top Bar's data texts: each one a broker data source with its own switch, kept current only while on (ns.TopBar.Texts).
local ns = _G.NaowhForever

local TB = ns.TopBar
local S = TB.Settings
local C = TB.C
local Layout = TB.Layout

local LDB_PREFIX = C.LDB_PREFIX
local BROKER = "NaowhForeverText"
local OLD_BROKER = "NaowhForever"
local SWITCH = "text"
local MOVED = "textKeysMoved"

local objects, watchers, tickers = {}, {}, {}
local byKey, bySwitch = {}, {}

local Texts = {}
TB.Texts = Texts

local function Switch(text)
    return SWITCH .. text.id
end

local function KeyOf(text)
    return LDB_PREFIX .. BROKER .. text.id
end

local function Active(text)
    return TB.On() and S.Get(Switch(text)) == true
end

local function Refresh(text)
    objects[text.id].text = text.text()
    if Texts.onText then Texts.onText(KeyOf(text)) end
end

local function StopTicker(text)
    if not tickers[text.id] then return end
    tickers[text.id]:Cancel()
    tickers[text.id] = nil
end

local function Tick(text)
    Refresh(text)
    if text.idle and text.idle() then StopTicker(text) end
end

local function OnEvent(self)
    Refresh(self.text)
end

local function Tooltip(text)
    return function(tooltip)
        tooltip:AddLine(ns.L(text.name))
        if text.lines then text.lines(tooltip) end
    end
end

local function Publish(text)
    if objects[text.id] then return end
    objects[text.id] = TB.LDB():NewDataObject(BROKER .. text.id, {
        type = "data source", label = ns.L(text.name), icon = text.icon, text = "",
        OnTooltipShow = Tooltip(text),
    })
end

local function Start(text)
    Publish(text)
    local watcher = watchers[text.id]
    if not watcher then
        watcher = CreateFrame("Frame")
        watcher.text = text
        watcher:SetScript("OnEvent", OnEvent)
        watchers[text.id] = watcher
    end
    if watcher.on then return end
    watcher.on = true
    for _, event in ipairs(text.events) do watcher:RegisterEvent(event) end
    if text.start then text.start() end
    if text.every and not (text.idle and text.idle()) then
        tickers[text.id] = C_Timer.NewTicker(text.every, function() Tick(text) end)
    end
    Refresh(text)
end

local function Stop(text)
    local watcher = watchers[text.id]
    if not (watcher and watcher.on) then return end
    watcher.on = false
    watcher:UnregisterAllEvents()
    StopTicker(text)
    objects[text.id].text = ""
end

local function MoveOldKey(text)
    local key, oldName = KeyOf(text), OLD_BROKER .. text.id
    local old, layout = LDB_PREFIX .. oldName, Layout.Saved()
    if Layout.InLayoutOf(layout, key) then return end
    if TB.LDB():GetDataObjectByName(oldName) then
        Layout.Add("right", key)
    elseif Layout.InLayoutOf(layout, old) then
        Layout.Move(key, Layout.IndexOf(layout.left, old) and "left" or "right", old)
        Layout.Remove(old)
    end
end

local function MoveOldKeys()
    local db = S.DB()
    if db[MOVED] then return end
    db[MOVED] = true
    for _, text in ipairs(ns.DataTexts) do
        if S.Get(Switch(text)) == true then MoveOldKey(text) end
    end
end

local function Apply()
    if IsLoggedIn() then MoveOldKeys() end
    for _, text in ipairs(ns.DataTexts) do
        byKey[KeyOf(text)], bySwitch[Switch(text)] = text, text
        if Active(text) and IsLoggedIn() then Start(text) else Stop(text) end
    end
end

local function SettingChanged(key, value)
    local text = bySwitch[key]
    if not (text or key == "enabled") then return end
    Apply()
    if not text then return end
    local layoutKey = KeyOf(text)
    if value and not Layout.InLayoutOf(Layout.Saved(), layoutKey) then
        Layout.Add("right", layoutKey)
    elseif not value then
        Layout.Remove(layoutKey)
    end
end

Texts.Switch = Switch

function Texts.Text(key)
    local text = byKey[key]
    if not (text and objects[text.id] and Active(text)) then return nil end
    return objects[text.id].text
end

function Texts.Off(key)
    local text = byKey[key]
    return text ~= nil and not Active(text)
end

Apply()
S.OnChange(SettingChanged)
ns.OnApply(Apply)
