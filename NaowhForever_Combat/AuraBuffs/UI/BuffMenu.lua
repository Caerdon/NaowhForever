-- BuffMenu.lua: hovering a reminder lists the carried items it watches, or the spells it offers, as secure buttons to use one.
local ns = _G.NaowhForever

local A = ns.AuraBuffs
local S = A.Settings
local T = ns.THEME
local Parts = ns.Shared.Parts
local St = A.Style
local R, Cell = A.Buffs, A.BuffCell
local D = ns.BuffReminderData
local ItemBar = ns.Shared.ItemBar

local COLS, SIZE, PAD, GAP = St.MENU_COLS, St.MENU_CELL, St.MENU_PAD, St.MENU_GAP
local ICON_GAP, CROP = St.BUFF_GAP, St.BUFF_CROP
local LEAVE_DELAY = 0.15
local TEXT_HANDS = ns.L("Left-click: main hand. Right-click: off hand.")

local popup
local seen = {}

local Menu = { unlocked = false }
A.BuffMenu = Menu

function Menu.Hide()
    if popup and not InCombatLockdown() then
        popup:Hide()
        popup:ClearAllPoints()
    end
end

local function LeftMenu()
    if popup and popup:IsShown() and not popup:IsMouseOver()
        and not (popup.owner and popup.owner:IsMouseOver()) then Menu.Hide() end
end

function Menu.Leave()
    C_Timer.After(LEAVE_DELAY, LeftMenu)
end

local function OnItemEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.spellID then GameTooltip:SetSpellByID(self.spellID) else GameTooltip:SetItemByID(self.itemID) end
    if self.weaponSlot and S.Get("leftClickMainHand") then GameTooltip:AddLine(TEXT_HANDS, T.fg.r, T.fg.g, T.fg.b) end
    GameTooltip:Show()
end

local function OnItemLeave()
    GameTooltip:Hide()
    Menu.Leave()
end

local function OnItemUsed(_, _, down)
    if not down then Menu.Hide() end
end

local function Build()
    popup = CreateFrame("Frame", nil, UIParent)
    popup:SetFrameStrata("DIALOG")
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:SetScript("OnLeave", Menu.Leave)
    ns.Solid(popup, "BACKGROUND", ns.THEME.bg, 1):SetAllPoints()
    ns.Border(popup)
    popup.buttons = {}
end

local function Button(count)
    local button = popup.buttons[count]
    if button then return button end
    button = CreateFrame("Button", nil, popup, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyUp", "AnyDown")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
    Cell.Edge(button)
    Parts.Press(button)
    button:SetScript("PostClick", OnItemUsed)
    button:SetScript("OnEnter", OnItemEnter)
    button:SetScript("OnLeave", OnItemLeave)
    popup.buttons[count] = button
    return button
end

local function Fill(items, slot, feed, consumable)
    local count = 0
    wipe(seen)
    for _, id in ipairs(items) do
        if not seen[id] and C_Item.GetItemCount(id) > 0 then
            seen[id] = true
            count = count + 1
            local button = Button(count)
            button.spellID = nil
            button:SetAttribute("spell1", nil)
            button:SetAttribute("unit1", consumable and not (slot or D.SCROLL_AURAS[id]) and "player" or nil)
            if feed then
                ItemBar.SetPetFood(button, id)
            elseif slot then
                ItemBar.SetWeapon(button, id, slot)
            else
                ItemBar.SetItem(button, id)
            end
            button.icon:SetTexture(R.ItemIcon(id))
            Cell.PaintEdge(button)
            button:Show()
        end
    end
    for i = count + 1, #popup.buttons do popup.buttons[i]:Hide() end
    return count
end

local function FillSpells(spells)
    for i, id in ipairs(spells) do
        local button = Button(i)
        button.itemID, button.weaponSlot, button.spellID = nil, nil, id
        button:SetAttribute("item1", nil)
        button:SetAttribute("type2", nil)
        button:SetAttribute("macrotext1", nil)
        button:SetAttribute("macrotext2", nil)
        button:SetAttribute("type1", "spell")
        button:SetAttribute("spell1", id)
        button:SetAttribute("unit1", "player")
        button.icon:SetTexture(C_Spell.GetSpellTexture(id))
        Cell.PaintEdge(button)
        button:Show()
    end
    for i = #spells + 1, #popup.buttons do popup.buttons[i]:Hide() end
    return #spells
end

local function Lay(count, size)
    size = Cell.Snap(popup, size)
    local step, pad = Cell.Snap(popup, size + ICON_GAP), Cell.Snap(popup, PAD)
    for i = 1, count do
        local row, col = math.floor((i - 1) / COLS), (i - 1) % COLS
        local across = math.min(COLS, count - row * COLS)
        local button = popup.buttons[i]
        button:SetSize(size, size)
        button:ClearAllPoints()
        button:SetPoint("TOP", popup, "TOP", Cell.Snap(popup, (col - (across - 1) / 2) * step), -pad - row * step)
    end
    local cols, rows = math.max(1, math.min(count, COLS)), math.max(1, math.ceil(count / COLS))
    local height = (rows - 1) * step + size + pad * 2
    popup:SetSize((cols - 1) * step + size + pad * 2, height)
    return height
end

local function Anchor(cell, height)
    local below = (cell:GetBottom() or 0) * cell:GetEffectiveScale() / popup:GetEffectiveScale()
    local gap = Cell.Snap(popup, GAP)
    popup:ClearAllPoints()
    if below - gap < height then
        popup:SetPoint("BOTTOM", cell, "TOP", 0, gap)
    else
        popup:SetPoint("TOP", cell, "BOTTOM", 0, -gap)
    end
end

function Menu.Open(cell)
    if Menu.unlocked or InCombatLockdown() or C_Secrets.ShouldAurasBeSecret() or not (cell.items or cell.spells) then
        return
    end
    if not popup then Build() end
    popup.owner = cell
    local count = cell.items and Fill(cell.items, cell.slot, cell.feed, cell.consumable) or FillSpells(cell.spells)
    Anchor(cell, Lay(count, SIZE))
    popup:SetShown(count > 0)
end

function Menu.Owner()
    return popup and popup:IsShown() and popup.owner or nil
end

function Menu.OwnedBy(cell)
    return popup ~= nil and popup.owner == cell
end
