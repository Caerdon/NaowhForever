-- Report.lua: a movable, scrollable view with a short row of actions.
local ns = _G.NaowhForever
local Shared = ns.Shared
local Parts, St, View = Shared.Parts, Shared.Style, Shared.View
local PAD, HEADER, FOOTER = St.CONTENT_INSET, St.WINDOW_HEADER, St.WINDOW_FOOTER
local WIDTH, HEIGHT, BUTTON, GAP = 610, 536, 24, 6

local function Metrics(view)
    local row = CreateFrame("Frame", nil, view)
    for i = 1, 3 do
        local cell = CreateFrame("Frame", nil, row)
        cell:SetPoint("TOPLEFT", i == 1 and row or row[i - 1], i == 1 and "TOPLEFT" or "TOPRIGHT", 4, 0)
        cell:SetHeight(52)
        local fill = ns.Solid(cell, "BACKGROUND", ns.THEME.accent, 0.09)
        fill:SetAllPoints()
        Parts.Tint(fill, ns.THEME.accent, 0.16, 0.05)
        local top = ns.Solid(cell, "ARTWORK", ns.THEME.accent, 0.65)
        top:SetPoint("TOPLEFT")
        top:SetPoint("TOPRIGHT")
        top:SetHeight(1)
        cell.value = ns.Font(cell, 18, nil, ns.THEME.accent, true)
        cell.value:SetPoint("TOPLEFT", 3, -5)
        cell.value:SetPoint("TOPRIGHT", -3, -5)
        cell.value:SetJustifyH("CENTER")
        cell.value:SetWordWrap(false)
        cell.label = ns.Font(cell, 12, nil, ns.THEME.fg)
        cell.label:SetPoint("TOPLEFT", 3, -30)
        cell.label:SetPoint("TOPRIGHT", -3, -30)
        cell.label:SetJustifyH("CENTER")
        cell.label:SetWordWrap(false)
        row[i] = cell
    end
    return row
end

local function PaintMetrics(row, ...)
    for i = 1, 3 do
        local cell = row[i]
        local label, number = select(i * 2 - 1, ...)
        cell:SetWidth(math.max(1, (row:GetWidth() - 16) / 3))
        cell.label:SetText(ns.L(label))
        cell.value:SetText(tostring(number))
    end
    return 58
end

function View.Report(key, title, subtitle, page, draw, actions, kinds, size)
    local width, height = size and size.width or WIDTH, size and size.height or HEIGHT
    local window = Parts.Window(width, height, key, nil, true)
    window.backdrop:Card(GAP, HEADER + GAP, GAP, FOOTER + GAP)
    Parts.TitleBar(window, title, subtitle, page)
    Parts.FooterBrand(window, page)
    local scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", PAD, -(HEADER + PAD + BUTTON + GAP))
    scroll:SetPoint("BOTTOMRIGHT", -St.SCROLLBAR - GAP, FOOTER + PAD)
    kinds = kinds or View.NewKinds()
    kinds.metrics = { New = Metrics, Set = PaintMetrics }
    local view = View.New(scroll, kinds, { Redraw = draw })
    view:SetWidth(width - PAD * 2 - St.SCROLLBAR - GAP)
    scroll:SetScrollChild(view)
    local last, toolbar = nil, PAD * 2 - GAP
    for _, action in ipairs(actions) do
        local button
        button = ns.Button(window, action[1], action[3] or 94, BUTTON, function() action[2](button) end)
        toolbar = toolbar + button:GetWidth() + GAP
        if last then button:SetPoint("LEFT", last, "RIGHT", GAP, 0)
        else button:SetPoint("TOPLEFT", PAD, -(HEADER + PAD)) end
        if action.selected then button.label:SetText(ns.Color("accentSoft", "[" .. ns.L(action[1]) .. "]")) end
        if action.selected ~= nil then action.button = button end
        last = button
    end
    local function Fit()
        view:SetWidth(window:GetWidth() - PAD * 2 - St.SCROLLBAR - GAP)
    end
    local function Released()
        Fit()
        if window:IsShown() and not InCombatLockdown() then view:Redraw() end
    end
    local minWidth = math.max(540, toolbar)
    Parts.Resizable(window, "report:" .. key, minWidth, 320, Fit, Released, function()
        window:SetSize(math.max(width, minWidth), height)
    end)
    Fit()
    function window:Present()
        self:SetScale(ns.UIScale())
        self:Show()
        self:Raise()
        self.backdrop:Paint(1)
        view:Redraw()
        scroll:SetVerticalScroll(0)
    end
    function window:Update()
        if self:IsShown() then view:QueueRedraw() end
    end
    return window
end
