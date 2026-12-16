-- Grid.lua: the item buttons of every bag, made once per slot and kept, and placed by the layouts.
local ns = _G.NaowhForever

local GetContainerNumSlots = C_Container.GetContainerNumSlots

local B = ns.Bags
local S = B.Settings
local Button = B.Button

local holders, buttons = {}, {}

local Grid = {}
B.Grid = Grid

function Grid.Gap()
    return S.Get("spacing")
end

function Grid.Step()
    return S.Get("slotSize") + S.Get("spacing")
end

function Grid.Holder(parent, bag)
    local holder = holders[bag]
    if not holder then
        holder = CreateFrame("Frame", nil, parent)
        holder:SetID(bag)
        holder:SetAllPoints()
        holders[bag] = holder
        buttons[bag] = {}
    end
    holder:Show()
    return holder
end

function Grid.Slot(bag, slot)
    local list = buttons[bag]
    local button = list[slot]
    if not button then
        button = Button.New(holders[bag], bag, slot)
        list[slot] = button
    end
    return button
end

function Grid.Size(bag)
    return GetContainerNumSlots(bag)
end

function Grid.Put(button, parent, left, top)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -top)
    button:Show()
end

function Grid.HideFrom(bag, first)
    local list = buttons[bag]
    if not list then return end
    for slot = first, #list do list[slot]:Hide() end
end

function Grid.Hide(bag)
    if holders[bag] then holders[bag]:Hide() end
end

function Grid.Width(columns)
    return columns > 0 and columns * Grid.Step() - Grid.Gap() or 0
end

function Grid.Height(rows)
    return rows > 0 and rows * Grid.Step() - Grid.Gap() or 0
end

function Grid.Redraw(bag)
    local list = buttons[bag]
    if not (list and holders[bag]:IsShown()) then return end
    for slot = 1, math.min(#list, Grid.Size(bag)) do list[slot].has = Button.Draw(list[slot]) end
end

function Grid.Each(fn, bags)
    for bag, list in pairs(buttons) do
        if holders[bag]:IsShown() and (not bags or bags[bag]) then
            for slot = 1, #list do
                if list[slot]:IsShown() then fn(list[slot], bag, slot) end
            end
        end
    end
end

function Grid.Resize()
    for _, list in pairs(buttons) do
        for slot = 1, #list do Button.Size(list[slot]) end
    end
end

function Grid.Theme()
    for _, list in pairs(buttons) do
        for slot = 1, #list do Button.Theme(list[slot]) end
    end
end

B.Themes.OnChange(Grid.Theme)

function Grid.At(bag, slot)
    local list = buttons[bag]
    return list and list[slot]
end
