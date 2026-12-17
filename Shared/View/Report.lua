-- Report.lua: a movable, scrollable view with a short row of actions.
local ns = _G.NaowhForever
local Shared = ns.Shared
local Parts, St, View = Shared.Parts, Shared.Style, Shared.View
local PAD, HEADER, FOOTER = St.CONTENT_INSET, St.WINDOW_HEADER, St.WINDOW_FOOTER
local WIDTH, HEIGHT, BUTTON, GAP = 610, 536, 24, 6

function View.Report(key, title, subtitle, page, draw, actions, kinds)
    local window = Parts.Window(WIDTH, HEIGHT, key)
    window.backdrop:Card(GAP, HEADER + GAP, GAP, FOOTER + GAP)
    Parts.TitleBar(window, title, subtitle, page)
    Parts.FooterBrand(window, page)
    local scroll = ns.UI.SlimScroll(window)
    scroll:SetPoint("TOPLEFT", PAD, -(HEADER + PAD + BUTTON + GAP))
    scroll:SetPoint("BOTTOMRIGHT", -St.SCROLLBAR - GAP, FOOTER + PAD)
    local view = View.New(scroll, kinds or View.NewKinds(), { Redraw = draw })
    view:SetWidth(WIDTH - PAD * 2 - St.SCROLLBAR - GAP)
    scroll:SetScrollChild(view)
    local last
    for _, action in ipairs(actions) do
        local button
        button = ns.Button(window, action[1], action[3] or 94, BUTTON, function() action[2](button) end)
        if last then button:SetPoint("LEFT", last, "RIGHT", GAP, 0)
        else button:SetPoint("TOPLEFT", PAD, -(HEADER + PAD)) end
        last = button
    end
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
