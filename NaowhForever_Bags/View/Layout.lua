-- Layout.lua: a set of bags drawn into a window's content, as one grid or as category sections you fold, move and pin to, with locked items kept where you drop them, and dimmed by search.
local ns = _G.NaowhForever

local B = ns.Bags
local S = B.Settings
local C = B.C
local T = ns.THEME
local St = ns.Shared.Style
local Grid, Button, Items, Categories = B.Grid, B.Button, B.Items, B.Categories

local LABEL_RISE = 2
local FOLDED = "%s (%d)"
local TEXT_FREE = ns.L("Empty")
local TEXT_SECTION_TIP = ns.L("Click to fold. Drag onto another section to move it there. Drop an item here to pin it. "
    .. "Right-click for more.")
local KEY_FREE = "free"
local UP, DOWN = 1, -1
local SECTION_ORDERS = {
    type = { { "classID", UP }, { "subclassID", UP }, { "quality", DOWN }, { "ilvl", DOWN }, { "name", UP } },
    quality = { { "quality", DOWN }, { "classID", UP }, { "subclassID", UP }, { "name", UP } },
    ilvl = { { "ilvl", DOWN }, { "quality", DOWN }, { "classID", UP }, { "subclassID", UP }, { "name", UP } },
    name = { { "name", UP }, { "quality", DOWN } },
    value = { { "price", DOWN }, { "classID", UP }, { "subclassID", UP }, { "name", UP } },
}

local views = {}
local fixed = {}
local dragging, stale, keys

local Layout = {}
B.Layout = Layout

local function Paint(header, lit)
    local c = lit and T.accent or B.Themes.Header()
    header.text:SetTextColor(c.r, c.g, c.b)
end

local function Holding()
    local kind, itemID = GetCursorInfo()
    return kind == "item" and itemID or nil
end

local function PinHeld(header)
    local itemID = Holding()
    if not (itemID and header.cat) then return false end
    Categories.Pin(itemID, header.cat)
    ClearCursor()
    return true
end

local function OnClick(header, mouse)
    if not header.cat or PinHeld(header) then return end
    if mouse == "RightButton" then
        if B.SectionMenu then B.SectionMenu(header, header.cat) end
        return
    end
    Categories.SetFolded(header.cat, not Categories.Folded(header.cat))
end

local function OnEnter(header)
    if not header.cat then return end
    Paint(header, true)
    GameTooltip:SetOwner(header, "ANCHOR_TOP")
    GameTooltip:SetText(Categories.Name(header.cat))
    GameTooltip:AddLine(TEXT_SECTION_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end

local function OnLeave(header)
    if dragging ~= header then Paint(header, false) end
    GameTooltip:Hide()
end

local function OnDragStart(header)
    if not header.cat then return end
    dragging = header
    Paint(header, true)
end

local function Target(v)
    for _, header in pairs(v.headers) do
        if header:IsShown() and header.cat and header ~= dragging and header:IsMouseOver() then return header end
    end
end

local function OnDragStop(header)
    if dragging ~= header then return end
    dragging = nil
    Paint(header, false)
    local target = Target(header.view)
    if target then Categories.MoveTo(header.cat, Categories.Index(target.cat)) end
end

local function NewHeader(v)
    local header = CreateFrame("Button", nil, v.content)
    header:SetHeight(C.LABEL_H)
    header.view = v
    header.text = ns.Font(header, St.SMALL_SIZE, nil, B.Themes.Header())
    header.text:SetPoint("LEFT")
    header.text:SetPoint("RIGHT")
    header.text:SetJustifyH("LEFT")
    header.text:SetWordWrap(false)
    header:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnClick", OnClick)
    header:SetScript("OnEnter", OnEnter)
    header:SetScript("OnLeave", OnLeave)
    header:SetScript("OnDragStart", OnDragStart)
    header:SetScript("OnDragStop", OnDragStop)
    header:SetScript("OnReceiveDrag", PinHeld)
    return header
end

function Layout.New(content)
    local v = { content = content, headers = {}, used = {}, groups = {}, bags = {}, placed = {} }
    views[#views + 1] = v
    return v
end

local function Header(v, key, text, left, top, width, cat)
    local header = v.headers[key]
    if not header then
        header = NewHeader(v)
        v.headers[key] = header
    end
    header.cat = cat
    Paint(header, false)
    header.text:SetText(text)
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", v.content, "TOPLEFT", left, -(top - LABEL_RISE))
    header:SetWidth(math.max(width, header.text:GetUnboundedStringWidth()))
    header:Show()
    v.used[key] = true
end

local function Track(v, bags, only)
    for _, bag in ipairs(bags) do
        if only and bag ~= only then
            Grid.Hide(bag)
        else
            v.bags[bag] = true
        end
    end
end

local function Place(v, button, left, top, cat, spot)
    Grid.Put(button, v.content, left, top)
    button.stamp, button.view, button.cat, button.spot = v.stamp, v, cat, spot
    v.placed[#v.placed + 1] = button
end

local function Dropped(from, to)
    local f = from.facts
    if f and f.locked and from.cat and from.cat == to.cat and from.view == to.view and to.spot then
        Categories.SetSpot(f.id, to.spot)
    end
end

Button.OnDrop(Dropped)

function Layout.Reset(v)
    wipe(v.bags)
    wipe(v.used)
    wipe(v.placed)
    v.stamp = (v.stamp or 0) + 1
end

function Layout.Done(v)
    for key, header in pairs(v.headers) do
        if not v.used[key] then header:Hide() end
    end
end

function Layout.Placed(v)
    return v.placed
end

function Layout.Section(v, key, text, top)
    Header(v, key, text, C.PAD, top, Grid.Width(C.MIN_SECTION))
    return top + C.LABEL_H
end

local function Draw(button, bag, drawn)
    if not drawn or drawn[bag] or button.has == nil then button.has = Button.Draw(button) end
    return button.has
end

function Layout.Plain(v, bags, columns, top, only, drawn)
    Track(v, bags, only)
    local list, step = {}, Grid.Step()
    for _, bag in ipairs(bags) do
        if not only or bag == only then
            local size = Grid.Size(bag)
            Grid.Holder(v.content, bag)
            for slot = 1, size do
                local button = Grid.Slot(bag, slot)
                Draw(button, bag, drawn)
                Button.Free(button, nil)
                list[#list + 1] = button
            end
            Grid.HideFrom(bag, size + 1)
        end
    end
    local n, down = #list, S.Get("fillTopDown")
    for i, button in ipairs(list) do
        local at = down and i - 1 or n - i
        Place(v, button, C.PAD + (at % columns) * step, top + math.floor(at / columns) * step)
    end
    return Grid.Height(math.ceil(n / columns))
end

local function InOrder(a, b)
    local fa, fb = a.facts, b.facts
    for i = 1, #keys do
        local field, way = keys[i][1], keys[i][2]
        local x, y = fa[field], fb[field]
        if x ~= y then
            if x == nil then return false end
            if y == nil then return true end
            if way == UP then return x < y end
            return x > y
        end
    end
    if fa.id ~= fb.id then return fa.id < fb.id end
    return a.order < b.order
end

local function Group(v, id)
    local list = v.groups[id]
    if not list then
        list = {}
        v.groups[id] = list
    end
    return list
end

local function Gather(v, bags, only, drawn)
    for _, list in pairs(v.groups) do wipe(list) end
    local empty, order = Group(v, KEY_FREE), 0
    for _, bag in ipairs(bags) do
        if not only or bag == only then
            local size = Grid.Size(bag)
            Grid.Holder(v.content, bag)
            for slot = 1, size do
                local button = Grid.Slot(bag, slot)
                Button.Free(button, nil)
                order = order + 1
                button.order = order
                if Draw(button, bag, drawn) and button.facts then
                    local f = Items.Fresh(button.facts)
                    f.category = nil
                    local id = Categories.Of(f)
                    f.category = Categories.Name(id):lower()
                    local list = Group(v, id)
                    list[#list + 1] = button
                else
                    empty[#empty + 1] = button
                end
            end
            Grid.HideFrom(bag, size + 1)
        end
    end
end

local function PlaceAll(v, list, w, left, top, cat)
    local step = Grid.Step()
    for i, button in ipairs(list) do
        local col, row = (i - 1) % w, math.floor((i - 1) / w)
        Place(v, button, left + col * step, top + row * step, cat, cat and i)
    end
end

local function SpotOf(button)
    local f = button.facts
    return f.locked and Categories.Spot(f.id)
end

local function BySpot(a, b)
    local sa, sb = SpotOf(a), SpotOf(b)
    if sa ~= sb then return sa < sb end
    return a.order < b.order
end

local function Spots(list)
    for i = #list, 1, -1 do
        if SpotOf(list[i]) then fixed[#fixed + 1] = table.remove(list, i) end
    end
    if #fixed == 0 then return end
    table.sort(fixed, BySpot)
    for _, button in ipairs(fixed) do table.insert(list, math.min(SpotOf(button), #list + 1), button) end
    wipe(fixed)
end

local function Box(cat, list, max)
    if #list == 0 or (cat and Categories.Folded(cat)) then return math.min(max, C.MIN_SECTION), 0 end
    local w = math.min(#list, max)
    return w, Grid.Height(math.ceil(#list / w))
end

local function Title(cat, text, list)
    if #list == 0 or (cat and Categories.Folded(cat)) then return FOLDED:format(text, #list) end
    return text
end

local function Flow(v, key, cat, text, list, columns, at, newRow)
    local w, h = Box(cat, list, columns)
    if at.x > 0 and (newRow or at.x + w > columns) then
        at.top, at.x, at.lineH = at.top + at.lineH + C.SECTION_GAP, 0, 0
    end
    local left = C.PAD + at.x * Grid.Step()
    Header(v, key, Title(cat, text, list), left, at.top, Grid.Width(w), cat)
    if h > 0 then PlaceAll(v, list, w, left, at.top + C.LABEL_H, cat) end
    at.lineH = math.max(at.lineH, C.LABEL_H + h)
    at.x = at.x + w + 1
end

local function Stack(v, key, cat, text, list, columns, cols)
    local k = #cols.tops
    local w = math.max(1, math.floor((columns + 1) / k) - 1)
    local pick = 1
    for i = 2, k do
        if cols.tops[i] < cols.tops[pick] then pick = i end
    end
    local bw, h = Box(cat, list, w)
    local left = C.PAD + (pick - 1) * (w + 1) * Grid.Step()
    local top = cols.tops[pick]
    Header(v, key, Title(cat, text, list), left, top, Grid.Width(bw), cat)
    if h > 0 then PlaceAll(v, list, bw, left, top + C.LABEL_H, cat) end
    cols.tops[pick] = top + C.LABEL_H + h + C.SECTION_GAP
end

local function HideStale(button)
    if button.stamp ~= stale then button:Hide() end
end

local function Free(v)
    local empty = v.groups[KEY_FREE]
    if #empty == 0 then return nil end
    if S.Get("foldEmpty") then
        Button.Free(empty[1], #empty)
        return { empty[1] }
    end
    return empty
end

function Layout.Categories(v, bags, columns, top, only, drawn)
    Track(v, bags, only)
    Gather(v, bags, only, drawn)
    local mode = S.Get("layout")
    keys = SECTION_ORDERS[S.Get("sortOrder")] or SECTION_ORDERS.type
    local at = { x = 0, top = top, lineH = 0 }
    local cols = { tops = {} }
    for i = 1, C.FLOW_COLUMNS do cols.tops[i] = top end
    local function Put(key, cat, text, list)
        if cat then
            table.sort(list, InOrder)
            Spots(list)
        end
        if mode == "columns" then
            Stack(v, key, cat, text, list, columns, cols)
        else
            Flow(v, key, cat, text, list, columns, at, mode == "rows" or (cat and Categories.Breaks(cat)))
        end
    end
    for _, cat in ipairs(Categories.Ordered()) do
        local list = v.groups[cat.id]
        if list and #list > 0 then
            Put(cat.id, cat.id, Categories.Name(cat.id), list)
        elseif Categories.IsCustom(cat.id) and not Categories.Hidden(cat.id) then
            Put(cat.id, cat.id, Categories.Name(cat.id), Group(v, cat.id))
        end
    end
    local free = Free(v)
    if free then Put(KEY_FREE, nil, TEXT_FREE, free) end
    stale = v.stamp
    Grid.Each(HideStale, v.bags)
    if mode == "columns" then
        local bottom = top
        for _, t in ipairs(cols.tops) do bottom = math.max(bottom, t - C.SECTION_GAP) end
        return bottom - top
    end
    return at.top + at.lineH - top
end

local function Lit(button, bag)
    if B.focus and B.focus ~= bag then return false end
    if not B.matcher then return true end
    local f = button.facts or Items.Facts(bag, button:GetID())
    return f ~= nil and B.matcher(f)
end

local function DimOne(button, bag)
    Button.Dim(button, not Lit(button, bag))
end

function Layout.Dim(v)
    Grid.Each(DimOne, v.bags)
end

function Layout.DimAll()
    for _, v in ipairs(views) do
        if v.content:IsVisible() then Layout.Dim(v) end
    end
end
