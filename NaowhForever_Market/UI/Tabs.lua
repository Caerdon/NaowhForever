-- Tabs.lua: a tab bar for The Market's window and the panel beside the auction house, with Buy's, Sell's and My Auctions' counts (Market.Tabs).
local ns = _G.NaowhForever

local T = ns.THEME
local Market = ns.Market
local St = Market.Style
local Parts = ns.Shared.Parts

local COUNT_GAP = " "

local Tabs = {}
Market.Tabs = Tabs

local function Count(key)
    if key == "buy" then
        local under = Market.Watch.UnderCount()
        if under > 0 then return under, St.HAVE_RGB end
        return nil
    end
    if key == "sell" then
        local left = Market.Sell.Left()
        return left > 0 and left or nil
    end
    if key == "mine" then
        local undercut = Market.Auctions.Counts()
        if undercut > 0 then return undercut, St.WARN_RGB end
        local total = #Market.Auctions.list
        return total > 0 and total or nil
    end
end

local GROUP = { prices = "Analytics", ledger = "Analytics", farm = "More", writs = "More", groups = "More" }

function Tabs.Grouped(bar, pages)
    local grouped, menus = {}, {}
    for _, page in ipairs(pages) do
        local group = GROUP[page.key]
        if group then
            menus[group] = menus[group] or {}
            table.insert(menus[group], page)
        elseif page.key == "reagents" then
            table.insert(grouped, { key = page.key, label = "Crafting", tip = page.tip })
        else
            table.insert(grouped, page)
        end
    end
    for _, name in ipairs({ "Analytics", "More" }) do
        if menus[name] then
            local label = name .. " +"
            for _, page in ipairs(menus[name]) do
                if page.key == bar.shown then label = ns.Color(T.accent, page.label .. " +") end
            end
            table.insert(grouped, { key = name, label = label, tip = name, children = menus[name] })
        end
    end
    bar.menus = menus
    return grouped
end

function Tabs.Menu(owner, pages, onPick)
    ns.ContextMenu(owner, function(_, root)
        for _, page in ipairs(pages) do
            if Market.Window.Listed(page) then
                root:CreateButton(page.label, function() onPick(page.key) end)
            end
        end
    end, true)
end

local function List(bar)
    local pages = {}
    for _, page in ipairs(bar.all) do
        if Market.Window.Listed(page) then pages[#pages + 1] = page end
    end
    if bar.grouped then pages = Tabs.Grouped(bar, pages) end
    bar.pages = pages
    if bar.widthFor then bar:SetWidth(bar.widthFor(#pages)) end
end

function Tabs.Build(parent, width, pages, onPick, groupTools)
    local bar = Parts.Tabs(parent, type(width) == "number" and width or 1, {}, onPick, true)
    bar.all = pages
    if groupTools and Market.Tools and Market.Tools() then
        bar.grouped = true
        bar.onPick = function(key)
            if not bar.menus[key] then return onPick(key) end
            for _, button in ipairs(bar.buttons) do
                if button.key == key then return Tabs.Menu(button, bar.menus[key], onPick) end
            end
        end
    end
    if type(width) == "function" then bar.widthFor = width end
    List(bar)
    Parts.SetTabs(bar, bar.pages)
    return bar
end

function Tabs.Paint(bar, key)
    bar.shown = key
    List(bar)
    for _, page in ipairs(bar.pages) do
        local count, color = Count(page.key)
        page.note = count and COUNT_GAP .. ns.Color(color or T.muted, count) or nil
    end
    Parts.SetTabs(bar, bar.pages)
end
