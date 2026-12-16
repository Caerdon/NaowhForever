-- Menus.lua: the right-click menu on a section's name and the Alt-right-click menu on an item: move, fold, hide, rename, pin and lock.
local ns = _G.NaowhForever

local B = ns.Bags
local S = B.Settings
local Categories, Lock, Button = B.Categories, B.Lock, B.Button

local NAME_LETTERS = 40
local RULE_LETTERS = 200
local TEXT_TOP = ns.L("Move to Top")
local TEXT_UP = ns.L("Move Up")
local TEXT_DOWN = ns.L("Move Down")
local TEXT_BOTTOM = ns.L("Move to Bottom")
local TEXT_FOLD = ns.L("Fold")
local TEXT_BREAK = ns.L("Start a New Row")
local TEXT_HIDE = ns.L("Hide (items go to the next section)")
local TEXT_SHOW = ns.L("Hidden Sections")
local TEXT_RENAME = ns.L("Rename")
local TEXT_RENAME_ASK = ns.L("Name this section")
local TEXT_RULE = ns.L("Edit Search Rule")
local TEXT_RULE_ASK = ns.L("Items matching this search land here, e.g. trade goods & herb or ilvl>40 & boe")
local TEXT_NEW = ns.L("New Section")
local TEXT_NEW_ASK = ns.L("Name the new section")
local TEXT_DELETE = ns.L("Delete Section")
local TEXT_DELETE_ASK = ns.L("Delete the %s section? Its items go back where they were.")
local TEXT_UNPIN = ns.L("Unpin %d Items")
local TEXT_RESET = ns.L("Reset Sections")
local TEXT_RESET_ASK = ns.L("Put every built-in section back in its first order, name and fold?")
local TEXT_LOCK = ns.L("Lock")
local TEXT_UNLOCK = ns.L("Unlock")
local TEXT_PIN = ns.L("Pin to Section")
local TEXT_UNPIN_ONE = ns.L("Unpin")
local TEXT_JUNK = ns.L("Mark as Junk")
local TEXT_NOT_JUNK = ns.L("Not Junk")

local function NewSection(rule)
    ns.PromptText(TEXT_NEW_ASK, "", NAME_LETTERS, function(name)
        name = name and name:match("^%s*(.-)%s*$") or ""
        if name == "" then return end
        local id = Categories.Add(name, rule or "")
        if not rule then
            ns.PromptText(TEXT_RULE_ASK, "", RULE_LETTERS, function(text) Categories.SetRule(id, text or "") end)
        end
    end)
end

local function Hidden(root)
    local menu
    for _, cat in ipairs(Categories.Ordered()) do
        if Categories.Hidden(cat.id) then
            menu = menu or root:CreateButton(TEXT_SHOW)
            local id = cat.id
            menu:CreateButton(Categories.Name(id), function() Categories.SetHidden(id, false) end)
        end
    end
end

function B.SectionMenu(owner, id)
    ns.ContextMenu(owner, function(_, root)
        root:CreateTitle(Categories.Name(id))
        root:CreateButton(TEXT_TOP, function() Categories.MoveTo(id, 1) end)
        root:CreateButton(TEXT_UP, function() Categories.MoveBy(id, -1) end)
        root:CreateButton(TEXT_DOWN, function() Categories.MoveBy(id, 1) end)
        root:CreateButton(TEXT_BOTTOM, function() Categories.MoveTo(id, #Categories.Ordered()) end)
        root:CreateDivider()
        root:CreateCheckbox(TEXT_FOLD, function() return Categories.Folded(id) end,
            function() Categories.SetFolded(id, not Categories.Folded(id)) end)
        if S.Get("layout") == "flow" then
            root:CreateCheckbox(TEXT_BREAK, function() return Categories.Breaks(id) end,
                function() Categories.SetBreak(id, not Categories.Breaks(id)) end)
        end
        if id ~= "other" then root:CreateButton(TEXT_HIDE, function() Categories.SetHidden(id, true) end) end
        root:CreateButton(TEXT_RENAME, function()
            ns.PromptText(TEXT_RENAME_ASK, Categories.Name(id), NAME_LETTERS, function(name)
                Categories.Rename(id, name)
            end)
        end)
        local pins = Categories.Pins(id)
        if pins > 0 then root:CreateButton(TEXT_UNPIN:format(pins), function() Categories.ClearPins(id) end) end
        if Categories.IsCustom(id) then
            root:CreateButton(TEXT_RULE, function()
                ns.PromptText(TEXT_RULE_ASK, Categories.Rule(id) or "", RULE_LETTERS, function(text)
                    Categories.SetRule(id, text or "")
                end)
            end)
            root:CreateButton(TEXT_DELETE, function()
                ns.Confirm(TEXT_DELETE_ASK:format(Categories.Name(id)), function() Categories.Remove(id) end)
            end)
        end
        root:CreateDivider()
        root:CreateButton(TEXT_NEW, function() NewSection() end)
        Hidden(root)
        root:CreateButton(TEXT_RESET, function() ns.Confirm(TEXT_RESET_ASK, Categories.Reset) end)
    end)
end

local function Junk(root, f, bag, slot)
    local scrap = ns.ScrapMarker
    if not (scrap and scrap.On()) or f.locked then return end
    local marked = scrap.IsScrap(f.id)
    root:CreateButton(marked and TEXT_NOT_JUNK or TEXT_JUNK, function()
        if marked then scrap.Unscrap(f.id, f.link) else scrap.Mark(f.id, f.link, bag, slot) end
    end)
end

local function ItemMenu(button)
    local f = button.facts
    local bag, slot = button:GetParent():GetID(), button:GetID()
    ns.ContextMenu(button, function(_, root)
        root:CreateTitle(f.link or "")
        root:CreateButton(Lock.Is(f.id) and TEXT_UNLOCK or TEXT_LOCK, function() Lock.Toggle(f.id) end)
        local pin = root:CreateButton(TEXT_PIN)
        for _, cat in ipairs(Categories.Ordered()) do
            if not Categories.Hidden(cat.id) then
                local id = cat.id
                pin:CreateRadio(Categories.Name(id), function() return Categories.PinOf(f.id) == id end,
                    function() Categories.Pin(f.id, id) end)
            end
        end
        pin:CreateDivider()
        pin:CreateButton(TEXT_NEW, function()
            ns.PromptText(TEXT_NEW_ASK, "", NAME_LETTERS, function(name)
                name = name and name:match("^%s*(.-)%s*$") or ""
                if name ~= "" then Categories.Pin(f.id, Categories.Add(name, "")) end
            end)
        end)
        if Categories.PinOf(f.id) then
            root:CreateButton(TEXT_UNPIN_ONE, function() Categories.Pin(f.id, nil) end)
        end
        Junk(root, f, bag, slot)
    end)
end

Button.OnMenu(ItemMenu)
