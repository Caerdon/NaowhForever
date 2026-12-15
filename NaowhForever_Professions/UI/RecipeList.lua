-- RecipeList.lua: the window's recipe list on the left: headers, your recipes, the unlearned ones, the scrollbar.
local ns = _G.NaowhForever

local T = ns.THEME

local P = ns.Professions
local S = P.Settings
local W = P.State
local R = P.Recipes
local V = P.Vendors
local Prices = P.Prices
local Favorites = P.Favorites
local Auctions = P.Auctions
local Entries = P.Entries
local Orders = P.Orders
local Queue = P.CraftQueue
local SkillUps = P.SkillUps
local Text = P.Text
local Style = P.Style
local Widgets = P.Widgets
local SetColor = Widgets.SetColor
local Parts = ns.Shared.Parts
local entries = Entries.list

local ROW_H = Style.ROW_H
local ROUND = P.C.ROUND
local PERCENT = P.C.PERCENT
local SCROLL_W = 6
local SCROLL_INSET = 2
local SCROLL_STEP = 2
local THUMB_H, THUMB_MIN = 40, 20
local THUMB_ALPHA = 0.8
local ROW_INSET = 2
local ROW_RIGHT_ROOM = SCROLL_W + 6
local ICON_SHRINK = Style.ROW_ICON_SHRINK
local TEXT_GAP = 6
local STAR_GAP = 4
local STAR_SIZE = 12
local MARK_GAP = 4
local CHANCE_W = 32
local HEAD_CAP = 14
local SELECTED_ATLAS = "professions_recipe_active"
local HOVER_ATLAS = "professions_recipe_hover"
local HEAD_LEFT, HEAD_MIDDLE, HEAD_RIGHT = "professions-recipe-header-left", "professions-recipe-header-middle",
    "professions-recipe-header-right"
local BAG_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
local LIST_ICON = "Interface\\Icons\\INV_Misc_Note_01"
local QUEUE_ICON = "Interface\\Icons\\Trade_BlackSmithing"
local AUCTION_ICON = "Interface\\Minimap\\Tracking\\Auctioneer"
local HEAD_X, SUB_HEAD_X = 4, 14
local COUNT_X, COUNT_GAP, ICON_X = 4, 6, 24
local TEXT_HEAD = "%s (%d)"
local TEXT_OPEN, TEXT_CLOSED = "-  ", "+  "
local TEXT_RECIPE = ns.L("Recipe ")
local TEXT_SEPARATOR = " | "
local SOURCES = { "trainer", "vendor", "drop", "quest", "unknown" }
local TEXT_REQUIRED = ns.L("Required skill: %d  (%s)")
local TEXT_REQUIRED_SPEC = ns.L("Requires %s")
local TEXT_BAGS = ns.L("In bags")
local TEXT_BANK = ns.L("In Bank")
local TEXT_SHOPPING = ns.L("Shopping List")
local TEXT_QUEUE = ns.L("Crafting Queue")
local TEXT_AUCTIONS = ns.L("On Auction House")
local TEXT_PERCENT = "%d%%"
local TEXT_LIST_ROI = "%s  %s%.0f%%|r"
local TEXT_TIP_CHANCE = ns.L("Skill-up chance: %s")
local TEXT_TIP_COST = ns.L("Per skill-up: %s, after selling what it makes to a vendor")

local win
local rows = {}
local percents = {}
local chancesOn, skill
local sourceW

local List = {}
P.List = List

local function Percent(chance)
    local n = math.floor(chance * PERCENT + ROUND)
    local text = percents[n]
    if not text then
        text = TEXT_PERCENT:format(n)
        percents[n] = text
    end
    return text
end

local function VisibleRows()
    return math.max(1, math.floor((win.list:GetHeight()) / ROW_H))
end

local function ListProfit(recipeID, output, made)
    local profit = not W.linked and S.Get("craftProfitList") and Prices.RecipeProfit(recipeID, output, made)
    if not profit then return "", T.fg end
    local text = Text.Money(profit, true)
    local roi = S.Get("craftROI") and Prices.RecipeROI(recipeID, output, made)
    local color = roi and P.Lines.ROIColor(roi)
    if color then
        text = TEXT_LIST_ROI:format(text, Text.Hex(color), roi)
    end
    return text, profit >= 0 and Style.PROFIT_RGB or Style.RED_RGB
end

local function FormatCraftCount(info)
    local have = R.Craftable(info)
    local plain = have > 0 and tostring(have) or ""
    if not S.Get("vendorMaterials") then return plain end
    local withVendor = V.CraftableWithVendor(info)
    if not withVendor or withVendor <= have then return plain end
    local orange = Text.Hex(Style.VENDOR_RGB) .. withVendor .. "|r"
    if have == 0 then return orange end
    return plain .. TEXT_SEPARATOR .. orange
end

local function AlignRows(visible)
    local width = 0
    for i = 1, visible do
        local row, e = rows[i], entries[i + W.offset]
        if row and e and not e.cat then width = math.max(width, row.count:GetStringWidth()) end
    end
    local iconX = math.max(ICON_X, width > 0 and COUNT_X + width + COUNT_GAP or 0)
    for i = 1, visible do
        local row, e = rows[i], entries[i + W.offset]
        if row and e and not e.cat then
            row.count:ClearAllPoints()
            row.count:SetPoint("RIGHT", row, "LEFT", iconX - COUNT_GAP, 0)
            row.icon:SetPoint("LEFT", iconX, 0)
        end
    end
end

local function Scroll(_, delta)
    W.offset = math.min(math.max(0, #entries - VisibleRows()), math.max(0, W.offset - delta * SCROLL_STEP))
    List.Render()
end

local function OnScrollValue(self, value)
    local offset = math.floor(value + ROUND)
    if self.syncing or offset == W.offset then return end
    W.offset = offset
    List.Render()
end

local function RedrawAll()
    Entries.Build()
    List.Render()
    P.Detail.Render()
end

local function SelectRecipe(info)
    W.selectedID, W.selectedUnlearned, W.planOpen, W.trainersOpen = info.recipeID, nil, nil, nil
    List.Render()
    P.Detail.Render()
end

local function OnRowClick(self, button)
    local e = self.entry
    if button == "RightButton" then
        if (e.recipe or e.unlearned) and not W.linked then
            Favorites.Toggle(e.recipe or e.unlearned)
            RedrawAll()
        end
        return
    end
    if e.cat then
        Entries.Toggle(e.cat)
        Entries.Build()
        List.Render()
    elseif e.unlearned then
        W.selectedUnlearned, W.planOpen, W.trainersOpen = e.unlearned, nil, nil
        List.Render()
        P.Detail.Render()
    elseif IsModifiedClick("CHATLINK") then
        local id = e.recipe.recipeID
        P.AH.ModifiedClick((R.OutputItem(id)), C_TradeSkillUI.GetRecipeLink(id))
    elseif IsModifiedClick("DRESSUP") and R.OutputItem(e.recipe.recipeID) then
        DressUpLink((select(2, C_Item.GetItemInfo(R.OutputItem(e.recipe.recipeID)))))
    else
        SelectRecipe(e.recipe)
    end
end

local function AddChanceLines(spell, chance)
    if not (chancesOn and chance) then return end
    GameTooltip:AddLine(TEXT_TIP_CHANCE:format(Percent(chance)), 1, 1, 1)
    local cost = SkillUps.CostPerPoint(spell, chance)
    if cost then GameTooltip:AddLine(TEXT_TIP_COST:format(Text.Money(cost)), T.muted.r, T.muted.g, T.muted.b) end
end

local function PlaceTip(row)
    GameTooltip:Show()
    GameTooltip:ClearAllPoints()
    if win:GetLeft() * win:GetEffectiveScale() >= GameTooltip:GetWidth() * GameTooltip:GetEffectiveScale() then
        GameTooltip:SetPoint("BOTTOMRIGHT", row, "TOPLEFT", win:GetLeft() - row:GetLeft(), 0)
    else
        GameTooltip:SetPoint("BOTTOMLEFT", row, "TOPRIGHT", win:GetRight() - row:GetRight(), 0)
    end
end

local function OnRowEnter(self)
    local r = self.entry.unlearned
    if r then
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetSpellByID(r.spell)
        GameTooltip:AddLine(" ")
        if ns.RecipeFinder.NeedsSpec(r) then
            local red = Style.RED_RGB
            GameTooltip:AddLine(TEXT_REQUIRED_SPEC:format(ns.RecipeFinder.SpecName(r)), red.r, red.g, red.b)
        end
        GameTooltip:AddLine(TEXT_REQUIRED:format(ns.RecipeFinder.Skill(r), ns.RecipeFinder.Tag(r)), 1, 1, 1)
        AddChanceLines(r.spell, self.chanceValue)
        PlaceTip(self)
        return
    end
    if not self.entry.recipe then return end
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    if not pcall(GameTooltip.SetRecipeResultItem, GameTooltip, self.entry.recipe.recipeID) then
        GameTooltip:SetSpellByID(self.entry.recipe.recipeID)
    end
    AddChanceLines(self.entry.recipe.recipeID, self.chanceValue)
    PlaceTip(self)
end

local function MarkerTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:AddLine(self.title, 1, 1, 1)
    if self.kind == "bag" then
        GameTooltip:AddDoubleLine(TEXT_BAGS, tostring(self.bags), T.fg.r, T.fg.g, T.fg.b,
            T.accent.r, T.accent.g, T.accent.b)
        GameTooltip:AddDoubleLine(TEXT_BANK, tostring(self.bank), T.fg.r, T.fg.g, T.fg.b,
            T.accent.r, T.accent.g, T.accent.b)
    elseif self.kind == "shopping" then
        GameTooltip:AddDoubleLine(TEXT_SHOPPING, tostring(self.count), T.fg.r, T.fg.g, T.fg.b,
            T.accent.r, T.accent.g, T.accent.b)
    elseif self.kind == "auction" then
        GameTooltip:AddDoubleLine(TEXT_AUCTIONS, tostring(self.count), T.fg.r, T.fg.g, T.fg.b,
            T.accent.r, T.accent.g, T.accent.b)
    else
        GameTooltip:AddDoubleLine(TEXT_QUEUE, tostring(self.count), T.fg.r, T.fg.g, T.fg.b,
            T.accent.r, T.accent.g, T.accent.b)
    end
    PlaceTip(self:GetParent())
end

local function EnsureAuctionMarker(row)
    if row.auction then return end
    row.auction = Widgets.Marker(row, AUCTION_ICON)
    row.auction.kind = "auction"
    row.auction:SetScript("OnEnter", MarkerTooltip)
end

local function EnsureMarkers(row)
    if row.bag then return end
    row.bag = Widgets.Marker(row, BAG_ICON)
    row.bag.kind = "bag"
    row.bag:SetScript("OnEnter", MarkerTooltip)
    row.shopping = Widgets.Marker(row, LIST_ICON)
    row.shopping.kind = "shopping"
    row.shopping:SetScript("OnEnter", MarkerTooltip)
    row.queue = Widgets.Marker(row, QUEUE_ICON)
    row.queue.kind = "queue"
    row.queue:SetScript("OnEnter", MarkerTooltip)
end

local function GameArt(texture, atlas)
    if not Parts.ForeverAtlas(texture, atlas) then return end
    texture:SetVertexColor(1, 1, 1, 1)
    texture:SetAlpha(1)
end

local function HeadCap(row, atlas, side)
    local cap = row:CreateTexture(nil, "BACKGROUND")
    if not Parts.ForeverAtlas(cap, atlas) then return nil end
    cap:SetWidth(HEAD_CAP)
    cap:SetPoint("TOP" .. side)
    cap:SetPoint("BOTTOM" .. side)
    return cap
end

local function ForeverRow(row)
    GameArt(row.sel, SELECTED_ATLAS)
    GameArt(row.hl, HOVER_ATLAS)
    local left, right = HeadCap(row, HEAD_LEFT, "LEFT"), HeadCap(row, HEAD_RIGHT, "RIGHT")
    if not (left and right and Parts.ForeverAtlas(row.head, HEAD_MIDDLE)) then return end
    row.head:SetVertexColor(1, 1, 1, 1)
    row.head:ClearAllPoints()
    row.head:SetPoint("TOPLEFT", left, "TOPRIGHT")
    row.head:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    row.headCaps = { left, right }
end

local function ShowHead(row, on)
    row.head:SetShown(on)
    if not row.headCaps then return end
    row.headCaps[1]:SetShown(on)
    row.headCaps[2]:SetShown(on)
end

local function NewRow(i)
    local row = CreateFrame("Button", nil, win.list)
    row:SetSize(Style.LEFT_W - ROW_RIGHT_ROOM, ROW_H)
    row:SetPoint("TOPLEFT", ROW_INSET, -ROW_INSET - (i - 1) * ROW_H)
    row.head = ns.Solid(row, "BACKGROUND", T.line, Style.PANEL_ALPHA)
    row.head:SetAllPoints()
    row.sel = ns.Solid(row, "BACKGROUND", T.accent, Style.SELECTED_ALPHA)
    row.sel:SetAllPoints()
    row.hl = ns.Solid(row, "HIGHLIGHT", T.fg, Style.HIGHLIGHT_ALPHA)
    row.hl:SetAllPoints()
    if ns.foreverSkin then ForeverRow(row) end
    row.icon = Widgets.Crop(row:CreateTexture(nil, "ARTWORK"))
    row.icon:SetSize(ROW_H - ICON_SHRINK, ROW_H - ICON_SHRINK)
    row.chance = ns.Font(row, Style.FONT, nil)
    row.chance:SetPoint("RIGHT", -TEXT_GAP, 0)
    row.chance:SetWidth(CHANCE_W)
    row.chance:SetJustifyH("RIGHT")
    row.chance:Hide()
    row.source = ns.Font(row, Style.FONT, nil)
    row.source:SetJustifyH("LEFT")
    SetColor(row.source, T.muted)
    if not sourceW then
        sourceW = 0
        for _, source in ipairs(SOURCES) do
            row.source:SetText(ns.RecipeFinder.Tag({ source = source }))
            sourceW = math.max(sourceW, math.ceil(row.source:GetStringWidth()))
        end
    end
    row.source:SetWidth(sourceW)
    row.source:Hide()
    row.profit = ns.Font(row, Style.FONT, nil)
    row.profit:SetPoint("RIGHT", -TEXT_GAP, 0)
    row.profit:SetJustifyH("RIGHT")
    row.count = ns.Font(row, Style.FONT, nil)
    row.count:SetJustifyH("RIGHT")
    row.text = ns.Font(row, Style.FONT, nil)
    row.text:SetPoint("RIGHT", row.profit, "LEFT", -TEXT_GAP, 0)
    row.fav = row:CreateTexture(nil, "OVERLAY")
    row.fav:SetSize(STAR_SIZE, STAR_SIZE)
    row.fav:SetPoint("RIGHT", row.profit, "LEFT", -STAR_GAP, 0)
    Widgets.Star(row.fav, true)
    row.fav:Hide()
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnMouseWheel", Scroll)
    return row
end

local function TextBeforeStatus(row, fav, shopping, bags, bank, queued, auctions)
    row.fav:SetShown(fav)
    local anchor = row.profit
    if fav then
        row.fav:ClearAllPoints()
        row.fav:SetPoint("RIGHT", anchor, "LEFT", -STAR_GAP, 0)
        anchor = row.fav
    end
    local status = (S.Get("recipeAvailability") or S.Get("craftQueue")) and not W.linked
    if status then
        EnsureMarkers(row)
        local availability = S.Get("recipeAvailability")
        row.shopping:SetShown(availability and shopping > 0)
        row.bag:SetShown(availability and (bags > 0 or bank > 0))
        row.queue:SetShown(queued > 0)
        row.shopping.title, row.shopping.count = TEXT_SHOPPING, shopping
        row.bag.title = row.entry.recipe and row.entry.recipe.name or row.text:GetText()
        row.bag.bags, row.bag.bank = bags, bank
        row.queue.title, row.queue.count = TEXT_QUEUE, queued
        if queued > 0 then
            row.queue:ClearAllPoints()
            row.queue:SetPoint("RIGHT", anchor, "LEFT", -MARK_GAP, 0)
            anchor = row.queue
        end
        if availability and shopping > 0 then
            row.shopping:ClearAllPoints()
            row.shopping:SetPoint("RIGHT", anchor, "LEFT", -MARK_GAP, 0)
            anchor = row.shopping
        end
        if availability and (bags > 0 or bank > 0) then
            row.bag:ClearAllPoints()
            row.bag:SetPoint("RIGHT", anchor, "LEFT", -MARK_GAP, 0)
            anchor = row.bag
        end
    elseif row.bag then
        row.bag:Hide()
        row.shopping:Hide()
        row.queue:Hide()
    end
    if auctions > 0 then
        EnsureAuctionMarker(row)
        row.auction.title = row.entry.recipe and row.entry.recipe.name or row.text:GetText()
        row.auction.count = auctions
        row.auction:ClearAllPoints()
        row.auction:SetPoint("RIGHT", anchor, "LEFT", -MARK_GAP, 0)
        row.auction:Show()
        anchor = row.auction
    elseif row.auction then
        row.auction:Hide()
    end
    local marked = fav or auctions > 0 or (status and (shopping > 0 or bags > 0 or bank > 0 or queued > 0))
    row.text:SetPoint("RIGHT", anchor, "LEFT", marked and -MARK_GAP or -TEXT_GAP, 0)
end

local function PlaceRight(row, source)
    if row.chanceShown == chancesOn and row.sourceShown == source then return end
    row.chanceShown, row.sourceShown = chancesOn, source
    row.chance:SetShown(chancesOn)
    row.source:SetShown(source)
    local anchor, point = row, "RIGHT"
    if chancesOn then anchor, point = row.chance, "LEFT" end
    if source then
        row.source:ClearAllPoints()
        row.source:SetPoint("RIGHT", anchor, point, -TEXT_GAP, 0)
        anchor, point = row.source, "LEFT"
    end
    row.profit:ClearAllPoints()
    row.profit:SetPoint("RIGHT", anchor, point, -TEXT_GAP, 0)
end

local function SetChance(row, chance, band)
    row.chanceValue = chance
    if not chance then
        row.chance:SetText("")
        return
    end
    row.chance:SetText(Percent(chance))
    SetColor(row.chance, Style.DIFFICULTY_RGB[band] or T.fg)
end

local function FillHeader(row, cat)
    local label = cat.count and TEXT_HEAD:format(cat.name, cat.count) or cat.name
    row.text:SetText((Entries.IsCollapsed(cat) and TEXT_CLOSED or TEXT_OPEN) .. label)
    SetColor(row.text, Style.GOLD_RGB)
    row.text:SetPoint("LEFT", cat.sub and SUB_HEAD_X or HEAD_X, 0)
    row.count:SetText("")
    row.profit:SetText("")
    SetChance(row, nil)
    row.icon:Hide()
    row.fav:Hide()
    if row.bag then row.bag:Hide() end
    if row.shopping then row.shopping:Hide() end
    if row.queue then row.queue:Hide() end
    if row.auction then row.auction:Hide() end
    row.text:SetPoint("RIGHT", row.profit, "LEFT", -TEXT_GAP, 0)
    ShowHead(row, true)
    row.sel:Hide()
end

local function FillUnlearned(row, r)
    local c = ns.RecipeFinder.Color(r)
    row.icon:SetTexture((r.item and C_Item.GetItemIconByID(r.item)) or C_Spell.GetSpellTexture(r.spell))
    row.icon:Show()
    row.text:SetPoint("LEFT", row.icon, "RIGHT", TEXT_GAP, 0)
    row.text:SetText(C_Spell.GetSpellName(r.spell) or (TEXT_RECIPE .. r.spell))
    SetColor(row.text, c)
    row.source:SetText(ns.RecipeFinder.Tag(r))
    row.count:SetText(ns.RecipeFinder.Skill(r))
    SetColor(row.count, c)
    local read, made = R.OutputItem(r.spell)
    local profit, color = ListProfit(r.spell, r.item or read, made)
    row.profit:SetText(profit)
    SetColor(row.profit, color)
    local chance, band
    if chancesOn and ns.RecipeFinder.Status(r) == "ready" then chance, band = SkillUps.ForUnlearned(r, skill) end
    SetChance(row, chance, band)
    TextBeforeStatus(row, Favorites.Is(r), 0, 0, 0, 0, 0)
    ShowHead(row, false)
    row.sel:SetShown(r == W.selectedUnlearned)
end

local function FillRecipe(row, info)
    SetColor(row.count, T.fg)
    row.icon:SetTexture(info.icon)
    row.icon:Show()
    row.text:SetPoint("LEFT", row.icon, "RIGHT", TEXT_GAP, 0)
    row.text:SetText(info.name)
    SetColor(row.text, Style.DIFFICULTY_RGB[info.relativeDifficulty] or T.fg)
    row.count:SetText(W.orders and Orders.Count(info.recipeID) or FormatCraftCount(info))
    local shoppingCount, bags, bank, queued, auctions = 0, 0, 0, 0, 0
    local output, made = R.OutputItem(info.recipeID)
    if S.Get("recipeAvailability") and not W.linked then
        local shopping = P.Shopping.List()[info.recipeID]
        shoppingCount = type(shopping) == "table" and math.max(0, tonumber(shopping.count) or 0) or 0
        bags = output and R.BagCount(output) or 0
        bank = output and R.BankCount(output) or 0
    end
    if S.Get("craftQueue") and not W.linked then queued = Queue.Count(info.recipeID) end
    if not W.linked and Auctions.On() then auctions = Auctions.Count(output) end
    TextBeforeStatus(row, not W.linked and Favorites.Is(info), shoppingCount, bags, bank, queued, auctions)
    local profit, color = ListProfit(info.recipeID, output, made)
    row.profit:SetText(profit)
    SetColor(row.profit, color)
    local chance, band
    if chancesOn then chance, band = SkillUps.ForRecipe(info, skill) end
    SetChance(row, chance, band)
    ShowHead(row, false)
    row.sel:SetShown(not W.selectedUnlearned and info.recipeID == W.selectedID)
end

local function FillRow(i, e)
    local row = rows[i]
    if not row then
        row = NewRow(i)
        rows[i] = row
    end
    row.entry = e
    PlaceRight(row, e.unlearned ~= nil)
    row.icon:ClearAllPoints()
    if e.cat then
        FillHeader(row, e.cat)
    elseif e.unlearned then
        FillUnlearned(row, e.unlearned)
    else
        FillRecipe(row, e.recipe)
    end
    row:Show()
end

local function SyncScrollbar(visible)
    local bar, maxOffset = win.scroll, math.max(0, #entries - visible)
    if not bar then return end
    bar:SetShown(maxOffset > 0)
    if maxOffset <= 0 then return end
    bar.thumb:SetHeight(math.max(THUMB_MIN, bar:GetHeight() * visible / #entries))
    bar.syncing = true
    bar:SetMinMaxValues(0, maxOffset)
    bar:SetValue(W.offset)
    bar.syncing = nil
end

function List.Render()
    chancesOn = S.Get("skillUpChances") and not W.linked or false
    skill = chancesOn and SkillUps.Skill() or nil
    local visible = VisibleRows()
    W.offset = math.min(W.offset, math.max(0, #entries - visible))
    for i = 1, visible do
        local e = entries[i + W.offset]
        if e then
            FillRow(i, e)
        elseif rows[i] then
            rows[i]:Hide()
        end
    end
    for i = visible + 1, #rows do rows[i]:Hide() end
    AlignRows(visible)
    SyncScrollbar(visible)
end

function List.Build(frame, below)
    win = frame
    local list = CreateFrame("Frame", nil, win)
    list:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -TEXT_GAP)
    list:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", Style.PAD, Style.PAD)
    list:SetWidth(Style.LEFT_W)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", Scroll)
    if not ns.foreverSkin then ns.Solid(list, "BACKGROUND", T.panel, Style.PANEL_ALPHA):SetAllPoints() end
    win.list = list

    local bar = CreateFrame("Slider", nil, list)
    bar:SetPoint("TOPRIGHT", -SCROLL_INSET, -SCROLL_INSET)
    bar:SetPoint("BOTTOMRIGHT", -SCROLL_INSET, SCROLL_INSET)
    bar:SetWidth(SCROLL_W)
    bar:SetOrientation("VERTICAL")
    bar:SetValueStep(1)
    bar.track = ns.Solid(bar, "BACKGROUND", T.line, Style.PANEL_ALPHA)
    bar.track:SetAllPoints()
    bar.thumb = bar:CreateTexture(nil, "ARTWORK")
    local grip = ns.foreverSkin and Style.FOREVER_RAIL_RGB[1] or T.accent
    bar.thumb:SetColorTexture(grip.r, grip.g, grip.b, THUMB_ALPHA)
    bar.thumb:SetSize(SCROLL_W, THUMB_H)
    bar:SetThumbTexture(bar.thumb)
    bar:SetScript("OnValueChanged", OnScrollValue)
    if ns.foreverSkin then Parts.ForeverScrollArrows(bar, list, -(SCROLL_W + SCROLL_INSET), bar.thumb) end
    local hold = ns.UI.ScrollGrip(bar, bar.thumb, nil, grip)
    hold:EnableMouseWheel(true)
    hold:SetScript("OnMouseWheel", Scroll)
    win.scroll = bar
end

List.RedrawAll = RedrawAll

function List.UpdateQueueMarkers()
    if win and win:IsShown() and S.Get("craftQueue") then List.Render() end
end

P.Shopping.OnChange(function()
    if win and win:IsShown() and S.Get("recipeAvailability") then List.Render() end
end)
