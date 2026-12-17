-- Loads the AuraBuffs Buffs & Consumables files and their data against stubbed aura, bag and group APIs
-- and checks which reminder icons show. Run from the repo root:
-- lua Tools/regression/test-buff-reminders.lua
-- Stands in for a secret value: any field or method use raises, as the client does.
rawset(_G, "C_AddOns", { DoesAddOnExist = function() return false end, GetAddOnEnableState = function() return 0 end })
local SECRET = setmetatable({}, { __index = function() error("attempt to index a secret value") end })
local function Read(path)
    local f = assert(io.open(path, "rb"))
    local source = f:read("*a"); f:close()
    return source
end
local MODULE = {}
for i, path in ipairs({ "Core/Features.lua", "NaowhForever_Combat/AuraBuffs/AuraBuffs.lua",
    "NaowhForever_Combat/AuraBuffs/Constants.lua", "Shared/Game/Consumables.lua",
        "NaowhForever_Combat/AuraBuffs/Data/BuffReminders.lua", "NaowhForever_Combat/AuraBuffs/Data/Campfire.lua",
    "NaowhForever_Combat/AuraBuffs/BuffReminders.lua",
    "NaowhForever_Combat/AuraBuffs/View/Style.lua", "NaowhForever_Combat/AuraBuffs/View/Glow.lua",
    "NaowhForever_Combat/AuraBuffs/View/BuffCell.lua",
    "NaowhForever_Combat/AuraBuffs/UI/BuffMenu.lua", "NaowhForever_Combat/AuraBuffs/UI/BuffReminders.lua" }) do
    MODULE[i] = Read(path)
end
local CARD = Read("NaowhForever_Combat/AuraBuffs/UI/GlowRows.lua") .. "\n" .. Read("NaowhForever_Combat/AuraBuffs/UI/BuffsCard.lua")
local SETTINGS = Read("Shared/Settings/Settings.lua")

-- itemID -> use spell, for the food scan.
local ITEM_SPELLS = { [13931] = 1249513, [2679] = 433, [21023] = 25660 }
local SPELL_NAMES = { [1248406] = "Well Fed", [1249520] = "Well Fed", [1319310] = "Well Fed", [1249927] = "Well Fed",
    [1243969] = "Well Fed XP Boost", [19028] = "Soul Link", [25228] = "Soul Link" }

-- Methods (capitalised) are no-ops; an unset field reads nil, as on a real frame.
local function Recorder(props)
    return setmetatable(props or {}, { __index = function(_, key)
        if key:find("^%u") then return function() end end
    end })
end

local function Fixture(opts)
    local settings = opts.settings or {}
    local state = {
        now = 1000, secret = false, combat = false, resting = false, drivers = {},
        instance = opts.instance or "none",
        bags = opts.bags or {},                     -- flat list of item IDs
        -- unit -> list of { spellID, seconds left at the start, duration, caster (default player) }
        auras = opts.auras or { player = {} },
        group = opts.group,                         -- nil solo, "party" or "raid"
        units = opts.units or {},                   -- unit -> class; player included
        known = opts.known or {},
        roles = opts.roles or {},                   -- unit -> its assigned group role
        mainTanks = opts.mainTanks or {},           -- unit -> true when flagged main tank
        subgroups = opts.subgroups or {},           -- raid unit -> its raid group, 1 when unset
        me = opts.me,                               -- the raid unit that is the player
        shields = opts.shields or {},               -- slot -> true for a shield in that slot
        weapons = opts.weapons or {},               -- slot -> poison or imbue seconds left, false for none
        stones = opts.stones or {},                 -- slot -> stone or oil seconds left
        worn = opts.worn or {},                     -- slot -> item ID worn there
        subclasses = opts.subclasses or {},         -- itemID -> its subclass
        classes = opts.classes or {},               -- itemID -> its class, when not a weapon
        instanceID = opts.instanceID,               -- GetInstanceInfo's instance ID
        target = opts.target,                       -- nil, or the target's classification
        pet = opts.pet,                             -- nil for none, or { happiness = 1 to 3, dead = bool }
        cursor = nil,                               -- the item ID held on the cursor
        itemSpells = opts.itemSpells or {},         -- itemID -> use spell, once the item is cached
        levels = opts.levels or {},                 -- itemID -> required level
        icons = opts.icons or {},                   -- itemID -> its icon, once the item is cached
        level = 60,
        slotReads = 0,
        requested = {},
        glows = {},
        presses = {},
        reads = 0,
        rosterReads = 0,
        ranges = opts.ranges or {}, rangeReads = 0, tickers = {}, rangePaints = 0,
        cooldowns = {},                             -- itemID -> { start, duration }, or SECRET
        spellCooldowns = {},                        -- spellID -> { start, duration }
        professions = opts.professions or {},       -- skill line IDs of the professions you have
        -- the open profession window: { profession = skill line, learned = { [recipe] = true },
        -- cooldowns = { [recipe] = seconds left } }, or nil while closed
        tradeSkill = nil,
        epoch = 100000,                             -- time()'s clock
    }
    local timers, frames = {}, {}

    local function NewFrame(template)
        local f
        f = Recorder({ shown = true, events = {}, scripts = {}, attributes = {}, template = template })
        function f:SetAttribute(k, v) f.attributes[k] = v end
        function f:IsShown() return f.shown end
        function f:GetWidth() return 400 end
        function f:GetHeight() return 120 end
        function f:Show() f.shown = true end
        function f:Hide() f.shown = false end
        function f:SetAlpha(alpha) f.alpha = alpha end
        function f:SetShown(v) f.shown = v and true or false end
        function f:SetScript(key, fn) f.scripts[key] = fn; if key == "OnEvent" then f.handler = fn end end
        function f:RegisterEvent(e) f.events[e] = true end
        function f:RegisterUnitEvent(e) f.events[e] = true end
        function f:UnregisterAllEvents() f.events = {} end
        function f:SetPoint(point, relativeTo, relativePoint, x, y)
            f.anchor, f.point, f.relativePoint, f.x, f.y = relativeTo, point, relativePoint, x, y
        end
        function f:ClearAllPoints() f.anchor = nil end
        function f:SetSize(w, h) f.width, f.height = w, h end
        function f:GetBottom() return rawget(f, "bottom") or 500 end
        function f:GetEffectiveScale() return 1 end
        function f:GetFrameLevel() return 1 end
        function f:CreateTexture()
            local t = Recorder()
            function t:SetTexture(tex) t.texture = tex end
            function t:SetAlpha(alpha) t.alpha = alpha; state.rangePaints = state.rangePaints + 1 end
            return t
        end
        if template == "CooldownFrameTemplate" then
            function f:SetCooldown(start, duration) f.cooldown = { start, duration } end
        end
        if template == "CustomAuraContainerTemplate" then
            function f:SetAuraSlotCandidateFilters(_, filters) f.ids = filters.includeSpellIDs end
            function f:SetEnabled(on) f.enabled = on end
        end
        frames[#frames + 1] = f
        return f
    end

    local defaults = {
        enabled = true,
        consumablesWorld = false, consumablesDungeon = true, consumablesRaid = true, consumablesPvP = false,
        consumablesMinutes = 2,
        onlyIfCarried = true, carriedPicks = {}, consumablePicks = { food = true, flask = true, scroll = true, battle = true }, groupPicks = {}, hideResting = true,
        raidBuffsWorld = true, raidBuffsDungeon = true, raidBuffsRaid = true, raidBuffsPvP = true,
        personalBuffsWorld = true, personalBuffsDungeon = true, personalBuffsRaid = true, personalBuffsPvP = true,
        personalBuffsSeconds = false,
        consumablesMaxHide = false, raidBuffsMaxHide = false, personalBuffsMaxHide = false,
        raidBuffs = false, raidBuffsOwn = true, raidBuffRange = false, iconSize = 36, buffIconMode = "default",
        buffsFont = "", buffsFontSize = 14, buffsOutline = "OUTLINE",
        raidBuffPicks = { intellect = true, stamina = true, spirit = true, wild = true, blessing = false },
        personalBuffs = true, personalBuffPicks = {}, personalBuffExtra = "", weaponEnhancements = false, sleepingBag = false,
        elementalAttractor = true,
        otherBuffs = false, consumableTimers = false,
        professionCooldowns = false, professionCooldownHours = 0, professionCooldownAlts = true,
        leftClickMainHand = false,
        buffGlow = false, buffGlowType = "standard", buffGlowColor = { r = 1, g = 0.82, b = 0.2 },
        buffGlowLines = 8, buffGlowThickness = 2, buffGlowSpeed = 5,
    }
    local S = {}
    function S.Get(k)
        if settings[k] == nil then return defaults[k] end
        return settings[k]
    end
    function S.Set(k, v) settings[k] = v end
    function S.Raw(k) return settings[k] end
    function S.DB() return settings end
    function S.Default(k) return defaults[k] end

    local account = {}
    local ns = { AccountSettings = function() return account end, CharKey = function() return "Tester-Realm" end, L = dofile("Tools/regression/locale_stub.lua").L, Upper = string.upper, Lower = string.lower, MEDIA = dofile("Tools/regression/core_media.lua"),
        AuraBuffSettings = S,
        OnePixel = function() return opts.pixel or 1 end,
        Apply = function() end,
        ShowUnlockMode = function() end,
        HideUnlockMode = function() end,
        Border = function(frame, color)
            rawset(frame, "edge", color)
            return { _frame = Recorder(),
                SetColor = function(_, r, g, b) rawset(frame, "edge", { r = r, g = g, b = b }) end }
        end, THEME = { bg = {}, fg = {} },
        ThemeTint = function(key, literal) return key == "line" and opts.themeLine or literal end,
        DialogSurface = function() end,
        Solid = function() return Recorder() end,
        Font = function()
            local fs = Recorder()
            function fs:SetText(v) fs.text = v end
            function fs:SetFormattedText(format, ...)
                fs.text = format:format(...)
                state.rangePaints = state.rangePaints + 1
            end
            return fs
        end,
        UI = { AttachMover = function() return NewFrame() end, ModuleSettings = function() return S end },
        Shared = { Style = dofile("Tools/regression/shared_style.lua"), Items = { SLEEPING_BAG = 211527 },
            ItemBar = { SetItem = function(button, itemID)
                button.itemID, button.weaponSlot = itemID, nil
                button:SetAttribute("type1", itemID and "item" or nil)
                button:SetAttribute("item1", itemID and ("item:" .. itemID) or nil)
                button:SetAttribute("macrotext1", nil)
            end, SetWeapon = function(button, itemID, slot)
                button.itemID, button.weaponSlot = itemID, slot
                button:SetAttribute("type1", "macro")
                button:SetAttribute("item1", nil)
                button:SetAttribute("macrotext1", "/use item:" .. itemID .. "\n/use " .. slot)
            end, SetPetFood = function(button, itemID)
                button.itemID, button.weaponSlot = itemID, nil
                button:SetAttribute("type1", "macro")
                button:SetAttribute("item1", nil)
                button:SetAttribute("macrotext1", "/cast Feed Pet\n/use item:" .. itemID)
            end },
            Parts = { HUD_OUTLINES = { { NONE = "None", [""] = "Shadow", OUTLINE = "Outline" }, { "NONE", "", "OUTLINE" } },
            Press = function(button) rawset(button, "pressLook", true) end,
            HudFont = function(fs, font, size, outline) fs.font, fs.size, fs.outline = font, size, outline end } },
    }
    function ns.OnApply(fn) local was = ns.Apply ns.Apply = function(...) was(...) fn(...) end end

    local function Count(id)
        local n = 0
        for _, b in ipairs(state.bags) do if b == id then n = n + 1 end end
        return n
    end
    local function Roster()
        local list = {}
        for unit in pairs(state.units) do list[#list + 1] = unit end
        return list
    end
    local env = {
        NUM_BAG_SLOTS = 0,
        UIParent = {},
        LibStub = function()
            return {
                PixelGlow_Start = function(frame, _, _, _, _, _, _, _, _, key)
                    if key then state.presses[frame] = key else state.glows[frame] = "pixel" end
                end,
                PixelGlow_Stop = function(frame, key)
                    if key then state.presses[frame] = nil else state.glows[frame] = nil end
                end,
                ButtonGlow_Start = function(frame) state.glows[frame] = "standard" end,
                ButtonGlow_Stop = function(frame) state.glows[frame] = nil end }
        end,
        RAID_CLASS_COLORS = setmetatable({}, { __index = function(colors, class)
            local color = { r = 0.5, g = 0.5, b = 0.5 }
            function color.WrapTextInColorCode(_, text) return "|c" .. class .. "|" .. text end
            colors[class] = color
            return color
        end }),
        LOCALIZED_CLASS_NAMES_MALE = setmetatable({}, { __index = function(_, class) return class:lower() end }),
        Enum = { ItemClass = { Consumable = 0, Weapon = 2 }, ItemWeaponSubclass = { Axe1H = 0, Axe2H = 1, Mace1H = 4, Mace2H = 5,
                Polearm = 6, Sword1H = 7, Sword2H = 8, Staff = 10, Unarmed = 13, Dagger = 15, Fishingpole = 20 },
            ItemEnchantType = { Temporary = 2, Imbue = 3 } },
        GetTime = function() return state.now end,
        time = function() return state.epoch + math.floor(state.now - 1000) end,
        GetProfessions = function() return state.professions[1] and 1, state.professions[2] and 2 end,
        GetProfessionInfo = function(index) return "x", nil, 1, 300, 0, 0, state.professions[index] end,
        InCombatLockdown = function() return state.combat end,
        RegisterStateDriver = function(f, kind, rule) state.drivers[f] = kind .. " " .. rule end,
        UnregisterStateDriver = function(f) state.drivers[f] = nil end,
        IsResting = function() return state.resting end,
        IsInInstance = function() return state.instance ~= "none", state.instance end,
        IsInRaid = function() return state.group == "raid" end,
        GetNumGroupMembers = function() return state.group and #Roster() or 0 end,
        UnitClass = function(unit) return "x", state.units[unit] end,
        UnitLevel = function() return state.level end,
        UnitIsConnected = function() return true end,
        UnitIsDeadOrGhost = function(unit)
            if unit == "pet" then return state.pet ~= nil and state.pet.dead == true end
            return unit == "player" and state.dead == true
        end,
        C_PetInfo = { GetPetHappiness = function() return state.pet and state.pet.happiness end },
        GetCursorInfo = function() if state.cursor then return "item", state.cursor end end,
        ClearCursor = function() state.cursor = nil end,
        UnitGroupRolesAssigned = function(unit) return state.roles[unit] or "NONE" end,
        GetPartyAssignment = function(_, unit) return state.mainTanks[unit] end,
        UnitIsVisible = function() return true end,
        UnitIsUnit = function(a, b)
            return a == b or state.me ~= nil and (a == state.me and b == "player" or a == "player" and b == state.me)
        end,
        UnitInRaid = function(unit)
            if unit == "player" and state.me then return tonumber(state.me:match("%d+")) end
        end,
        GetRaidRosterInfo = function(i)
            state.rosterReads = state.rosterReads + 1
            return "raid" .. i, 0, state.subgroups["raid" .. i] or 1
        end,
        UnitName = function(unit) return unit == "player" and "Tester" or unit end,
        UnitFullName = function(unit) return unit == "player" and "Tester" or unit, unit == "player" and "Surname" or nil end,
        UnitExists = function(unit)
            if unit == "pet" then return state.pet ~= nil end
            return unit ~= "target" or state.target ~= nil
        end,
        UnitCanAttack = function() return true end,
        UnitClassification = function() return state.target end,
        GetInventoryItemID = function(_, slot)
            if state.worn[slot] then return state.worn[slot] end
            return state.weapons[slot] ~= nil and 1000 + slot or nil
        end,
        GetInstanceInfo = function() return "x", state.instance, nil, nil, nil, nil, nil, state.instanceID end,
        C_Secrets = { ShouldAurasBeSecret = function() return state.secret end },
        issecretvalue = function(v) return v == SECRET end,
        C_UnitAuras = {
            GetAuraDataByIndex = function(unit, i)
                if state.secret then error("Auras cannot be accessed when secret while tainted") end
                state.reads = state.reads + 1
                local a = (state.auras[unit] or {})[i]
                if not a then return nil end
                return { spellId = a[1], name = SPELL_NAMES[a[1]], duration = a[3] or 0,
                    expirationTime = a[2] and 1000 + a[2] or 0, sourceUnit = a[4] or "player" }
            end,
        },
        C_Container = {
            GetContainerNumSlots = function() return #state.bags end,
            GetItemCooldown = function(id)
                local cd = state.cooldowns[id]
                if cd == SECRET then return SECRET, SECRET, SECRET end
                if cd then return cd[1], cd[2], 1 end
                return 0, 0, 1
            end,
            GetContainerItemID = function(_, slot)
                state.slotReads = state.slotReads + 1
                return state.bags[slot]
            end,
        },
        C_Item = {
            GetItemCount = Count,
            GetItemIconByID = function(id) return "item:" .. id end,
            GetItemNameByID = function(id) return "item " .. id end,
            GetItemSpell = function(id)
                local spell = state.itemSpells[id] or ITEM_SPELLS[id]
                if spell then return "spell", spell end
            end,
            RequestLoadItemDataByID = function(id) state.requested[id] = true end,
            GetItemInfo = function(id)
                return "item", nil, nil, nil, state.levels[id], nil, nil, nil, nil, state.icons[id]
            end,
            GetWeaponEnchantInfo = function(weaponSlot)
                local slot = weaponSlot == 0 and 16 or 17
                local stone, left = state.stones[slot], state.weapons[slot]
                return { { hasEnchant = stone and true or false, enchantType = 2, timeLeft = stone and stone * 1000 or 0 },
                    { hasEnchant = left and true or false, enchantType = 3, timeLeft = left and left * 1000 or 0 } }
            end,
            GetItemInfoInstant = function(id)
                local class = state.classes[id] or state.shields[id - 1000] and 4 or 2
                return id, nil, nil, nil, nil, class, state.subclasses[id]
            end,
        },
        C_Spell = {
            GetSpellTexture = function(id) return "spell:" .. id end,
            GetSpellName = function(id) return SPELL_NAMES[id] end,
            GetSpellCooldown = function(id)
                local cd = state.spellCooldowns[id] or { 0, 0 }
                return { startTime = cd[1], duration = cd[2], isEnabled = true, modRate = 1 }
            end,
            IsSpellInRange = function(id, unit)
                state.rangeReads = state.rangeReads + 1
                state.rangeSpell = id
                return state.ranges[unit]
            end,
        },
        C_SpellBook = { IsSpellKnown = function(id) return state.known[id] == true end },
        C_TradeSkillUI = {
            IsTradeSkillReady = function() return state.tradeSkill ~= nil end,
            IsTradeSkillLinked = function() return false end,
            IsTradeSkillGuild = function() return false end,
            IsNPCCrafting = function() return false end,
            GetBaseProfessionInfo = function()
                return state.tradeSkill and { professionID = state.tradeSkill.profession }
            end,
            GetRecipeInfo = function(id)
                return state.tradeSkill and { learned = state.tradeSkill.learned[id] == true }
            end,
            GetRecipeCooldown = function(id) return state.tradeSkill and state.tradeSkill.cooldowns[id] end,
        },
        C_Timer = {
            NewTicker = function(delay, fn)
                local ticker = { at = state.now + delay, fn = fn, interval = delay }
                function ticker:Cancel() self.cancelled = true end
                timers[#timers + 1] = ticker
                state.tickers[#state.tickers + 1] = ticker
                return ticker
            end,
            After = function(delay, fn) timers[#timers + 1] = { at = state.now + delay, fn = fn } end,
            NewTimer = function(delay, fn)
                local t = { at = state.now + delay, fn = fn }
                function t:Cancel() self.cancelled = true end
                timers[#timers + 1] = t
                return t
            end,
        },
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
        MAX_PARTY_MEMBERS = 4, MAX_RAID_MEMBERS = 40,
        CreateFrame = function(_, _, parent, template)
            local f = NewFrame(template)
            f.parent = parent
            return f
        end,
        C_AddOns = { DoesAddOnExist = C_AddOns.DoesAddOnExist, GetAddOnEnableState = C_AddOns.GetAddOnEnableState,
            LoadAddOn = function()
            if opts.noAuraContainer then error("no AuraContainer") end
        end },
        hooksecurefunc = function(tbl, key, fn)
            local orig = tbl[key]
            tbl[key] = function(...) orig(...); fn(...) end
        end,
    }
    env._G = { NaowhForever = ns }
    setmetatable(env, { __index = _G })
    local sources = {}
    if opts.page then sources[1] = SETTINGS end
    for _, source in ipairs(MODULE) do sources[#sources + 1] = source end
    if opts.page then sources[#sources + 1] = CARD end
    for _, source in ipairs(sources) do
        local chunk
        if setfenv then
            chunk = assert(loadstring(source)); setfenv(chunk, env)
        else
            chunk = assert(load(source, "module", "t", env))
        end
        chunk()
    end

    local t = { state = state, frames = frames, ns = ns }
    function t.Fire(event, ...)
        for _, f in ipairs(frames) do
            if f.events[event] and f.handler then f.handler(f, event, ...) end
        end
    end
    -- Runs every timer due within `seconds`, in order, including ones they add.
    function t.Advance(seconds)
        local stop = state.now + seconds
        while true do
            table.sort(timers, function(a, b) return a.at < b.at end)
            local nextTimer = timers[1]
            if not nextTimer or nextTimer.at > stop then break end
            table.remove(timers, 1)
            state.now = nextTimer.at
            if not nextTimer.cancelled then nextTimer.fn() end
            if nextTimer.interval and not nextTimer.cancelled then
                nextTimer.at = state.now + nextTimer.interval
                timers[#timers + 1] = nextTimer
            end
        end
        state.now = stop
    end
    function t.Pending()
        local n = 0
        for _, timer in ipairs(timers) do if not timer.cancelled then n = n + 1 end end
        return n
    end
    t.env = env
    function t.Set(k, v) S.Set(k, v) end
    function t.Get(k) return S.Get(k) end
    function t.Login() t.Fire("PLAYER_LOGIN") end
    -- The textures of the visible reminder icons, left to right, with counts and timers.
    function t.Shown()
        local root
        for _, f in ipairs(frames) do if rawget(f, "mover") then root = f end end
        if not (root and root.shown) then return "" end
        local out = {}
        for _, f in ipairs(frames) do
            if rawget(f, "icon") and rawget(f, "count") and f.shown then
                local s = f.icon.texture
                if rawget(f.count, "text") and f.count.text ~= "" then s = s .. "x" .. f.count.text end
                if rawget(f.timer, "shown") then s = s .. "(t)" end
                out[#out + 1] = s
            end
        end
        return table.concat(out, " ")
    end
    function t.Faded()
        local out = {}
        for _, f in ipairs(frames) do
            if rawget(f, "icon") and rawget(f, "count") and f.shown and f.alpha == 0 then
                out[#out + 1] = f.icon.texture
            end
        end
        return table.concat(out, " ")
    end
    function t.Listening(event)
        for _, f in ipairs(frames) do if f.events[event] and f.handler then return true end end
        return false
    end
    return t
end

local ICONS = "Interface\\Icons\\"
local ROUGH = ICONS .. "inv_stone_sharpeningstone_01"
local COARSE = ICONS .. "inv_stone_sharpeningstone_02"

local failures = 0
local function Check(label, got, want)
    if got ~= want then
        failures = failures + 1
        print(("FAIL %s\n  got:  %s\n  want: %s"):format(label, tostring(got), tostring(want)))
    end
end

-- In a dungeon with buff food, a flask and an elixir carried and nothing up.
do
    local t = Fixture({ instance = "party", bags = { 2679, 13931, 13510, 13454 } })
    t.Login()
    Check("carried consumables", t.Shown(), "item:13931 item:13510 item:13454")
    t.state.auras.player = { { 1249513 }, { 1249520, 1800, 3600 }, { 17626, 7000, 7200 }, { 17539, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("all up", t.Shown(), "")
end

-- A Forever tea is buff food: carried, it reminds; its Well Fed up, it does not.
do
    local t = Fixture({ instance = "party", bags = { 249865 }, itemSpells = { [249865] = 1249920 } })
    t.Login()
    Check("carried tea", t.Shown(), "item:249865")
    t.state.auras.player = { { 1249927, 1800, 3600 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("tea's Well Fed up", t.Shown(), "")
end

-- The count keeps today's outlined Addon Font at 14 until Font, Font Size or Outline change it.
do
    local t = Fixture({ instance = "party", bags = { 13931 } })
    t.Login()
    local count
    for _, f in ipairs(t.frames) do
        if rawget(f, "count") and f.shown then count = f.count end
    end
    Check("count font by default", count and (count.font .. count.size .. count.outline), "14OUTLINE")
    t.Set("buffsFont", "Naowh")
    t.Set("buffsFontSize", 18)
    t.Set("buffsOutline", "")
    Check("count font set", count.font .. count.size .. count.outline, "Naowh18")
end

-- Glow: off by default, then a Standard or Pixel glow on each shown reminder, gone when they are.
do
    local t = Fixture({ instance = "raid", bags = { 13931, 13510 } })
    local function Glowing()
        local out = {}
        for frame, kind in pairs(t.state.glows) do
            if frame.shown then out[#out + 1] = kind end
        end
        table.sort(out)
        return table.concat(out, " ")
    end
    t.Login()
    Check("no glow by default", Glowing(), "")
    t.Set("buffGlow", true)
    Check("Standard Glow on each reminder", Glowing(), "standard standard")
    t.Set("buffGlowType", "pixel")
    Check("Pixel Glow instead", Glowing(), "pixel pixel")
    t.Set("buffGlow", false)
    Check("Glow off stops them", Glowing(), "")
end

-- Used in combat: a consumable reminder whose item leaves the bags fades until combat ends; one gained does not.
do
    local t = Fixture({ instance = "raid", bags = { 13931, 13510, 13510 } })
    t.Login()
    Check("food and flask shown", t.Shown(), "item:13931 item:13510")
    t.state.combat = true
    t.Fire("PLAYER_REGEN_DISABLED")
    t.state.bags = { 13931, 13510, 13510, 13931 }
    t.Fire("BAG_UPDATE_DELAYED")
    Check("one looted in combat fades nothing", t.Faded(), "")
    t.state.bags = { 13931, 13510, 13931 }
    t.Fire("BAG_UPDATE_DELAYED")
    Check("a flask drunk in combat fades its reminder", t.Faded(), "item:13510")
    t.state.bags = { 13931, 13510 }
    t.Fire("BAG_UPDATE_DELAYED")
    Check("one looted then used fades too", t.Faded(), "item:13931 item:13510")
    t.state.auras.player = { { 17628, 3600, 3600 } }
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("after combat the flask is up and its reminder gone", t.Shown(), "item:13931")
    Check("and nothing stays faded", t.Faded(), "")
end

-- Where to show: consumables stay out of the world by default; each place is its own switch.
do
    local t = Fixture({ bags = { 13931, 13510 } })
    t.Login()
    Check("open world, off by default", t.Shown(), "")
    t.Set("consumablesWorld", true)
    Check("shown in the world", t.Shown(), "item:13931 item:13510")
    t.state.instance = "pvp"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("battlegrounds off by default, in a battleground", t.Shown(), "")
    t.Set("consumablesPvP", true)
    Check("battlegrounds on, in a battleground", t.Shown(), "item:13931 item:13510")
    t.Set("consumablesDungeon", false)
    t.state.instance = "party"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("dungeons off, in a dungeon", t.Shown(), "")
    t.state.instance = "raid"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("raids on, in a raid", t.Shown(), "item:13931 item:13510")
    t.Set("consumablesRaid", false)
    Check("raids off, in a raid", t.Shown(), "")
    t.Set("consumablesRaid", true)
    t.state.resting = true
    t.Fire("PLAYER_UPDATE_RESTING")
    t.Advance(0.5)
    Check("hidden while resting", t.Shown(), "")
end

-- The old Show In choice becomes the three switches once, and is gone after.
do
    for _, case in ipairs({
        { "always", true, true, true }, { "instance", false, true, true }, { "raid", false, false, true },
    }) do
        local t = Fixture({ settings = { consumablesWhere = case[1] } })
        t.Login()
        Check(case[1] .. " moved", tostring(t.Get("consumablesWorld")) .. tostring(t.Get("consumablesDungeon"))
            .. tostring(t.Get("consumablesRaid")), tostring(case[2]) .. tostring(case[3]) .. tostring(case[4]))
        Check(case[1] .. " old key gone", t.Get("consumablesWhere"), nil)
        Check(case[1] .. " battlegrounds follow the world, as before", t.Get("consumablesPvP"), case[2])
        t.Set("consumablesWorld", not case[2])
        t.ns.Apply()
        Check(case[1] .. " a later change kept", t.Get("consumablesWorld"), not case[2])
    end
end

-- Raid and personal buff reminders each have their own places to show.
do
    local t = Fixture({ settings = { raidBuffs = true },
        group = "party", units = { player = "MAGE", party1 = "WARRIOR", party2 = "PRIEST" },
        known = { [1460] = true, [7302] = true },
        auras = { player = {}, party1 = {}, party2 = {} } })
    t.Login()
    Check("both shown in the world", t.Shown(), "spell:7302 spell:10157x2")
    t.Set("raidBuffsWorld", false)
    Check("raid buffs off in the world", t.Shown(), "spell:7302")
    t.Set("personalBuffsWorld", false)
    Check("personal buffs off in the world", t.Shown(), "")
    t.Set("personalBuffsDungeon", false)
    t.state.instance = "party"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("in a dungeon, raid buffs only", t.Shown(), "spell:10157x2")
    t.state.instance = "pvp"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("in a battleground, both on by default", t.Shown(), "spell:7302 spell:10157x2")
    t.Set("raidBuffsPvP", false)
    Check("raid buffs off in battlegrounds", t.Shown(), "spell:7302")
    t.Set("personalBuffsPvP", false)
    Check("personal buffs off in battlegrounds", t.Shown(), "")
end

-- Each member's buffs are read again only after a UNIT_AURA for them: an aura change in combat
-- still counts afterwards, leaving combat, a roster change or a loading screen reads everyone
-- again, and a member out of sight is read again when back.
do
    local t = Fixture({ settings = { raidBuffs = true },
        group = "party", units = { player = "MAGE", party1 = "WARRIOR", party2 = "PRIEST" },
        known = { [1460] = true, [7302] = true },
        auras = { player = {}, party1 = {}, party2 = {} } })
    local byUnit = {}
    local read = t.env.C_UnitAuras.GetAuraDataByIndex
    t.env.C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
        byUnit[unit] = (byUnit[unit] or 0) + 1
        return read(unit, i, filter)
    end
    local function Reads(unit) local n = byUnit[unit] or 0; byUnit[unit] = 0; return n end
    t.Login()
    Reads("player"); Reads("party1"); Reads("party2")
    t.Fire("UNIT_AURA", "party1"); t.Advance(0.5)
    Check("an aura change reads that member alone",
        Reads("party1") > 0 and Reads("party2") == 0 and Reads("player") == 0, true)
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("a refresh for anything else reads no buffs", Reads("party1") + Reads("party2") + Reads("player"), 0)
    t.state.combat = true
    t.state.auras.party1 = { { 1460, 3000, 3600 } }
    t.state.auras.party2 = { { 1460, 3000, 3600 } }
    t.Fire("UNIT_AURA", "party1"); t.Fire("UNIT_AURA", "party2")
    t.state.combat = false
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("buffed in combat: counted at the next refresh", t.Shown(), "spell:7302 spell:10157x1")
    Reads("player"); Reads("party1"); Reads("party2")
    t.Fire("PLAYER_REGEN_ENABLED"); t.Advance(0.5)
    Check("leaving combat reads everyone", Reads("party1") > 0 and Reads("party2") > 0, true)
    t.Fire("GROUP_ROSTER_UPDATE"); t.Advance(0.5)
    Check("a roster change reads everyone", Reads("party1") > 0 and Reads("party2") > 0, true)
    t.env.UnitIsVisible = function(unit) return unit ~= "party2" end
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Reads("party2")
    t.env.UnitIsVisible = function() return true end
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("a member back in sight is read again", Reads("party2") > 0, true)
end

-- Hide in the World at Level 60: each kind can leave the world once you reach 60, and shows while levelling.
do
    local t = Fixture({ settings = { raidBuffs = true, consumablesWorld = true, consumablesPvP = true }, bags = { 13510 },
        group = "party", units = { player = "MAGE", party1 = "WARRIOR", party2 = "PRIEST" },
        known = { [1460] = true, [7302] = true },
        auras = { player = {}, party1 = {}, party2 = {} } })
    t.state.level = 59
    t.Login()
    Check("off: no level event", t.Listening("PLAYER_LEVEL_UP"), false)
    t.Set("consumablesMaxHide", true)
    t.Set("raidBuffsMaxHide", true)
    t.Set("personalBuffsMaxHide", true)
    Check("on: the level up is listened for", t.Listening("PLAYER_LEVEL_UP"), true)
    Check("levelling: all shown in the world", t.Shown(), "item:13510 spell:7302 spell:10157x2")
    t.Fire("PLAYER_LEVEL_UP", 60)
    t.Advance(0.5)
    Check("at 60, before the client's level catches up: none in the world", t.Shown(), "")
    t.state.level = 60
    t.Set("iconSize", 40)
    Check("at 60 the level event is no longer listened for", t.Listening("PLAYER_LEVEL_UP"), false)
    t.Set("raidBuffsMaxHide", false)
    Check("each kind on its own", t.Shown(), "spell:10157x2")
    t.state.instance = "pvp"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("at 60 in a battleground: Hide in the World does not apply", t.Shown(), "item:13510 spell:7302 spell:10157x2")
    t.state.instance = "raid"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("at 60 in a raid: shown as before", t.Shown(), "item:13510 spell:7302 spell:10157x2")
end

-- Only If I Carry One: nothing carried shows nothing; off, a generic icon per kind.
do
    local t = Fixture({ instance = "raid", bags = { 2679 } })
    t.Login()
    Check("nothing carried", t.Shown(), "")
    t.Set("onlyIfCarried", false)
    Check("not carried, shown anyway", t.Shown(), "spell:1248406 item:13510 item:13452")
end

-- Only If I Carry One, per kind: food can remind you with none carried while flasks and elixirs wait for one.
do
    local t = Fixture({ instance = "raid", bags = { 2679 } })
    t.Login()
    t.Set("carriedPicks", { food = false })
    Check("food not carried, shown alone", t.Shown(), "spell:1248406")
    Check("listening for the food eaten", t.Listening("UNIT_SPELLCAST_SUCCEEDED"), true)
    t.Set("onlyIfCarried", false)
    t.Set("carriedPicks", { food = true })
    Check("old switch off, food kept to carried", t.Shown(), "item:13510 item:13452")
    t.Set("carriedPicks", {})
    Check("unset kinds follow the old switch", t.Shown(), "spell:1248406 item:13510 item:13452")
end

-- A carried item shows its own icon once cached, and its load draws the row and the menu again.
do
    local t = Fixture({ instance = "raid", bags = { 13454 } })
    t.Login()
    Check("uncached: the icon the game has for its ID", t.Shown(), "item:13454")
    Check("and the item asked for", t.state.requested[13454], true)
    t.state.icons[13454] = "own:13454"
    t.Fire("ITEM_DATA_LOAD_RESULT", 13454)
    t.Advance(0.5)
    Check("loaded: its own icon", t.Shown(), "own:13454")
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") then cell = f end end
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("the menu shows the same icon", popup.buttons[1].icon.texture, "own:13454")
end

-- Warn With Minutes Left: a buff under the time shows with its timer; one over it is
-- woken up when it crosses.
do
    local t = Fixture({ instance = "raid", settings = {},
        bags = { 13931 }, auras = { player = { { 1249520, 60, 900 } } } })
    t.Login()
    Check("under two minutes", t.Shown(), "item:13931(t)")
    t.state.auras.player = { { 1249520, 300, 900 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("five minutes left", t.Shown(), "")
    t.Advance(185)
    Check("woken at two minutes", t.Shown(), "item:13931(t)")
    t.Set("consumablesMinutes", 0)
    Check("0 waits until it is gone", t.Shown(), "")
end

-- Aura bursts keep one wake timer, not one per refresh; in combat they queue nothing.
do
    local t = Fixture({ instance = "raid", settings = {},
        bags = { 13931 }, auras = { player = { { 1249520, 300, 900 } } } })
    t.Login()
    for _ = 1, 50 do
        t.Fire("UNIT_AURA", "player")
        t.Advance(0.5)
    end
    Check("bursts leave one wake timer", t.Pending(), 1)
    t.Advance(185)
    Check("the kept timer still wakes", t.Shown(), "item:13931(t)")
    t.state.combat = true
    t.Fire("UNIT_AURA", "player")
    t.Fire("UNIT_AURA", "raid3")
    Check("combat aura events queue nothing", t.Pending(), 0)
    t.Fire("UNIT_AURA", "nameplate4")
    t.state.combat = false
    t.Fire("UNIT_AURA", "nameplate4")
    t.Fire("UNIT_AURA", "partypet1")
    Check("non-member units queue nothing", t.Pending(), 0)
end

-- Frozen while auras are secret or in combat: no read, the icons keep what they showed.
do
    local t = Fixture({ instance = "raid", settings = {},
        bags = { 13931 } })
    t.Login()
    Check("before the pull", t.Shown(), "item:13931")
    t.state.secret = true
    t.state.auras.player = { { 1249520, 900, 900 } }
    local reads = t.state.reads
    t.Fire("UNIT_AURA", "player")
    t.Fire("UNIT_AURA", SECRET)
    t.Advance(0.5)
    Check("secret: no aura read", t.state.reads, reads)
    Check("secret: frozen", t.Shown(), "item:13931")
    t.state.secret = false
    t.state.combat = true
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("combat: no aura read", t.state.reads, reads)
    Check("combat: frozen", t.Shown(), "item:13931")
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("after combat", t.Shown(), "")
end

-- Only If I Carry One: a flask, elixir, scroll or buff food in your bags reminds you.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 13510 } })
    t.Login()
    Check("empty profile, flask carried", t.Shown(), "item:13510")
    Check("empty profile listens for auras", t.Listening("UNIT_AURA"), true)
    t.state.bags = { 13510, 13931, 13454, 10306 }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("buff food, scroll and elixir too", t.Shown(), "item:13931 item:13510 item:10306 item:13454")
    t.state.auras.player = { { 17626, 7000, 7200 }, { 1249520, 1800, 3600 }, { 17539, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("any flask, Well Fed and elixir counts, the scroll still missing", t.Shown(), "item:10306")
end

-- Consumable Timers: a consumable whose buff is up stays in the row, under the game's own aura display.
do
    local function Watching(t, texture)
        for _, f in ipairs(t.frames) do
            if f.template == "CustomAuraContainerTemplate" and f.enabled and f.parent.shown
                and f.parent.icon.texture == texture then
                local ids = {}
                for id in pairs(f.ids) do ids[#ids + 1] = id end
                table.sort(ids)
                return table.concat(ids, ",")
            end
        end
        return ""
    end
    local function Glowing(t, texture)
        for _, f in ipairs(t.frames) do
            if rawget(f, "icon") and f.shown and f.icon.texture == texture then return t.state.glows[f] ~= nil end
        end
    end
    local t = Fixture({ settings = { personalBuffs = false, buffGlow = true }, instance = "raid",
        bags = { 13510, 13931 } })
    t.state.auras.player = { { 17626, 7000, 7200 }, { 1249520, 1800, 3600 } }
    t.Login()
    Check("off: buffs up, nothing shows", t.Shown(), "")
    local built = 0
    for _, f in ipairs(t.frames) do
        if f.template == "CustomAuraContainerTemplate" then built = built + 1 end
    end
    Check("off: no aura display is built", built, 0)
    t.Set("consumableTimers", true)
    Check("on: food and flask stay, with their timers", t.Shown(), "item:13931(t) item:13510(t)")
    Check("the flask watches the flask buffs", Watching(t, "item:13510"),
        "17626,17627,17628,17629,1293740,1293741,1293742,1293743")
    Check("food watches Well Fed", Watching(t, "item:13931"):find("1249520", 1, true) ~= nil, true)
    Check("an icon whose buff is up does not glow", Glowing(t, "item:13510"), false)
    for _, f in ipairs(t.frames) do
        if rawget(f, "icon") and f.shown and f.icon.texture == "item:13510" then
            Check("nor uses a second flask on a click", f.attributes.type1, nil)
        end
    end
    t.state.auras.player = { { 1249520, 1800, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("the flask gone: its reminder", t.Shown(), "item:13931(t) item:13510")
    Check("which glows", Glowing(t, "item:13510"), true)
    for _, f in ipairs(t.frames) do
        if rawget(f, "icon") and f.shown and f.icon.texture == "item:13510" then
            Check("and uses the flask on a click", f.attributes.type1, "item")
        end
    end
    Check("and still watches, for a flask drunk mid-fight", Watching(t, "item:13510") ~= "", true)
    t.Set("consumableTimers", false)
    Check("off again: the reminder alone", t.Shown(), "item:13510")
    Check("with no display left on", Watching(t, "item:13510"), "")
end

-- Consumable Timers without the game's aura display: the row still works.
do
    local t = Fixture({ settings = { personalBuffs = false, consumableTimers = true }, instance = "raid",
        bags = { 13510 }, noAuraContainer = true })
    t.state.auras.player = { { 17626, 7000, 7200 } }
    t.Login()
    Check("no display: the flask with its swipe", t.Shown(), "item:13510(t)")
end

-- Consumable Timers: an elixir whose buff is up shows its timer beside the missing ones.
do
    local t = Fixture({ settings = { personalBuffs = false, consumableTimers = true }, instance = "raid",
        bags = { 13452, 13454, 9264, 21546 } })
    t.state.auras.player = { { 17538, 3000, 3600 } }
    t.Login()
    Check("Mongoose up, the other three still remind", t.Shown(),
        "item:13452(t) item:13454 item:9264 item:21546")
end

-- Nothing carried: no reminder.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 2679 } })
    t.Login()
    Check("empty profile, nothing carried", t.Shown(), "")
end

-- Forever's own flasks and elixirs remind while carried, and their buffs count as a flask and an elixir.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 274274, 250341 } })
    t.Login()
    Check("a Natural flask and Greater Mageblood carried", t.Shown(), "item:274274 item:250341")
    t.state.auras.player = { { 1293741, 7000, 7200 }, { 1250948, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("their buffs count", t.Shown(), "")
    t.Set("onlyIfCarried", false)
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Only If I Carry One off: the Forever flask and elixir still count", t.Shown(), "spell:1248406")
end

-- Elixirs of different groups stack: each carried group has its own icon until that group is up, with no limit.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 13452, 13454 } })
    t.Login()
    Check("Mongoose and Greater Arcane Elixir carried, an icon each", t.Shown(), "item:13452 item:13454")
    t.state.auras.player = { { 17538, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Mongoose up, the Arcane Elixir still reminds", t.Shown(), "item:13454")
    t.state.bags = { 13452, 13454, 9264, 21546 }
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("four groups carried, four icons", t.Shown(), "item:13452 item:13454 item:9264 item:21546")
    t.state.bags = { 13452, 13454 }
    t.state.auras.player = { { 17538, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    t.state.auras.player = { { 17538, 3000, 3600 }, { 17539, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("both up", t.Shown(), "")
    t.state.auras.player = { { 11328, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("an Agility elixir covers Mongoose, they do not stack", t.Shown(), "item:13454")
end

-- An Agility scroll stronger than the carried Agility elixir blocks it in game, so that elixir does not remind.
do
    local MINOR_AGILITY, AGILITY, SCROLL_II, SCROLL_IV = 2457, 8949, 8116, 12174
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { MINOR_AGILITY },
        auras = { player = { { SCROLL_II, 1700, 1800 } } } })
    t.Login()
    Check("Scroll of Agility II (+9) up: Minor Agility (+4) does not remind", t.Shown(), "")
    t.state.bags = { AGILITY }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Elixir of Agility (+15) beats it and still reminds", t.Shown(), "item:" .. AGILITY)
    t.state.auras.player = { { SCROLL_IV, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Scroll of Agility IV (+17) up: Elixir of Agility does not remind", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("the scroll gone: the elixir reminds again", t.Shown(), "item:" .. AGILITY)
end

-- The other way round: a scroll weaker than the same stat's elixir that is up does not remind, and the next
-- stat's scroll is offered instead. Armor elixirs pair with Protection scrolls.
do
    local AGILITY_IV, STRENGTH_IV, MONGOOSE, PROTECTION_IV, SUPERIOR_DEFENSE = 10309, 10310, 17538, 10305, 11348
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { AGILITY_IV },
        auras = { player = { { MONGOOSE, 3000, 3600 } } } })
    t.Login()
    Check("Mongoose (+25) up: Scroll of Agility IV (+17) does not remind", t.Shown(), "")
    t.state.bags = { AGILITY_IV, STRENGTH_IV }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("the Strength scroll is offered instead", t.Shown(), "item:" .. STRENGTH_IV)
    t.state.bags = { PROTECTION_IV }
    t.state.auras.player = { { SUPERIOR_DEFENSE, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Superior Defense (450 armor) up: Scroll of Protection IV (240) does not remind", t.Shown(), "")
end

-- A stronger Arcane Intellect or Divine Spirit blocks the same stat's elixir in game, so it does not remind.
do
    local WISDOM, GREATER_INTELLECT, SPIRIT_ELIXIR = 3383, 9179, 250348
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { WISDOM }, auras = { player = { { 1461, 1700, 1800 } } } })
    t.Login()
    Check("Arcane Intellect (+15) up: Elixir of Wisdom (+6) does not remind", t.Shown(), "")
    t.state.bags = { GREATER_INTELLECT }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Elixir of Greater Intellect (+25) beats it and still reminds", t.Shown(), "item:" .. GREATER_INTELLECT)
    t.state.auras.player = { { 23028, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Arcane Brilliance (+31) up: Elixir of Greater Intellect does not remind", t.Shown(), "")
    t.state.bags = { SPIRIT_ELIXIR }
    t.state.auras.player = { { 27841, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Divine Spirit (+40) up: the +25 Spirit elixir does not remind", t.Shown(), "")
end

-- A carried scroll reminds for its stat, the class buff it does not stack with counts as
-- its buff, and a scroll you do not carry never reminds, with Only If I Carry One on or off.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 1712 } })
    t.Login()
    Check("a carried Scroll of Spirit II reminds", t.Shown(), "item:1712")
    t.state.bags = { 1711, 1712 }
    t.state.auras.player = { { 8100, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Stamina up, Spirit still reminds", t.Shown(), "item:1712")
    t.state.auras.player = { { 8100, 1700, 1800 }, { 27841, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Divine Spirit counts for the Spirit scroll", t.Shown(), "")
    t.state.auras.player = { { 10938, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Fortitude counts for Stamina, Spirit reminds", t.Shown(), "item:1712")
    t.Set("onlyIfCarried", false)
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Only If I Carry One off: food, flask and elixir, no scroll", t.Shown(), "spell:1248406 item:13510 item:13452")
end

-- Consumables to Remind: a kind switched off never reminds, carried or not, and the others keep going.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { 1712, 13510 } })
    t.Login()
    Check("a carried flask and scroll both remind", t.Shown(), "item:13510 item:1712")
    t.Set("consumablePicks", { scroll = false })
    Check("Scroll off: the flask alone", t.Shown(), "item:13510")
    t.Set("onlyIfCarried", false)
    t.Set("consumablePicks", { scroll = false, food = false, battle = false })
    Check("Food and Battle Elixir off too, nothing carried needed: the flask alone", t.Shown(), "item:13510")
    t.Set("consumablePicks", {})
    Check("every kind back on", t.Shown(), "spell:1248406 item:13510 item:1712 item:13452")
end

-- Of one stat's scrolls the highest level is offered, even when another stat's scroll is the best in the bags.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 10307, 1181, 1712 }, levels = { [10307] = 55, [1181] = 1, [1712] = 15 },
        auras = { player = { { 12178, 1700, 1800 } } } })
    t.Login()
    Check("Stamina IV up, Spirit II offered over Spirit I", t.Shown(), "item:1712")
end

-- Other Buffs: off by default. While on, a carried Dire Maul drink, Juju, Zanza or Blasted Lands item reminds, a
-- buff a family does not stack with counts as its own, and it follows the consumables' places.
do
    local KREEG, GROG, BLACK_LABEL, JUJU_POWER, SPIRIT, SWIFTNESS = 18284, 18269, 21151, 12451, 20079, 20081
    local CHILI = 12217
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { KREEG } })
    t.Login()
    Check("off by default", t.Shown(), "")
    t.Set("otherBuffs", true)
    Check("on: a carried Kreeg's reminds", t.Shown(), "item:" .. KREEG)
    t.state.auras.player = { { 22790, 800, 900 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("its buff up: nothing", t.Shown(), "")
    t.state.bags = { KREEG, JUJU_POWER }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Kreeg's up, Juju Power still reminds", t.Shown(), "item:" .. JUJU_POWER)
    t.state.auras.player = { { 22790, 800, 900 }, { 11405, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Elixir of Giants counts for Juju Power", t.Shown(), "")
    t.state.bags = { GROG, BLACK_LABEL }
    t.state.auras.player = { { 25804, 800, 900 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("one stamina drink up covers the others", t.Shown(), "")
    t.state.bags = { SPIRIT, SWIFTNESS }
    t.state.auras.player = { { 24383, 7000, 7200 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("one Zanza at a time", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("no Zanza up: one reminder for the family", t.Shown(), "item:" .. SPIRIT)
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") and f.shown then cell = f end end
    Check("its menu holds both Zanzas", table.concat(cell.items, " "), SPIRIT .. " " .. SWIFTNESS)
    t.state.bags = { CHILI }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("a carried Dragonbreath Chili reminds, not as food", t.Shown(), "item:" .. CHILI)
    t.state.auras.player = { { 15852, 500, 600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("its buff up: nothing", t.Shown(), "")
    t.state.auras.player = {}
    t.state.bags = { SPIRIT, SWIFTNESS }
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    t.Set("consumablesRaid", false)
    Check("follows the consumables' place switches", t.Shown(), "")
end

-- Each group that does not stack with the others has its own icon: Juju Guile, the rums, Zanza with the Blasted
-- Lands buffs, each scroll's stat, and the Critical Strike elixirs as one.
do
    local KREEG, GROG, JUJU_GUILE, SPIRIT, ROIDS = 18284, 18269, 12458, 20079, 8410
    local t = Fixture({ settings = { personalBuffs = false, otherBuffs = true }, instance = "raid",
        bags = { KREEG, GROG, JUJU_GUILE, SPIRIT, ROIDS } })
    t.Login()
    Check("an icon for Juju Guile, one for the rums, one for Zanza", t.Shown(),
        "item:" .. KREEG .. " item:" .. JUJU_GUILE .. " item:" .. SPIRIT)
    t.state.auras.player = { { 22789, 800, 900 }, { 10667, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Gordok Green Grog covers the rums, R.O.I.D.S. covers Zanza", t.Shown(), "item:" .. JUJU_GUILE)
    t.state.bags = { 10310, 10309, 10307 }
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("a scroll of each stat carried, an icon each", t.Shown(), "item:10310 item:10309 item:10307")
    t.state.auras.player = { { 12178, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Stamina up, Strength and Agility still remind", t.Shown(), "item:10310 item:10309")
    t.state.bags = { 13452, 250351, 9187 }
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("Mongoose and Greater Agility one Agility icon, Grizzly its own", t.Shown(),
        "item:13452 item:250351")
    t.state.auras.player = { { 11334, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Greater Agility up covers Mongoose", t.Shown(), "item:250351")
    t.state.auras.player = { { 17538, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Mongoose up covers Agility and Critical Strike", t.Shown(), "")
    t.state.auras.player = { { 1250986, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Grizzly up blocks Mongoose, Greater Agility offered instead", t.Shown(), "item:9187")
end

-- Jujus share a slot with the elixirs they do not stack with: Juju Power with Strength, Juju Might with the
-- Firewaters.
do
    local JUJU_POWER, GIANTS, JUJU_MIGHT, WINTERFALL, DISTILLED = 12451, 9206, 12460, 12820, 246948
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { JUJU_POWER, GIANTS, JUJU_MIGHT, WINTERFALL, DISTILLED },
        levels = { [GIANTS] = 38, [WINTERFALL] = 45, [DISTILLED] = 45 } })
    t.Login()
    Check("one Attack Power icon, one Strength icon", t.Shown(), "item:" .. WINTERFALL .. " item:" .. GIANTS)
    t.state.auras.player = { { 16323, 1700, 1800 }, { 16329, 500, 600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Juju Power and Juju Might up cover both", t.Shown(), "")
    t.state.auras.player = { { 11405, 3000, 3600 }, { 17038, 1100, 1200 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Giants and Firewater up cover the Jujus", t.Shown(), "")
end

-- A Critical Strike elixir blocked by a stronger buff of its own stat does not hide the others of the group.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 250337, 250351 }, levels = { [250337] = 50, [250351] = 46 } })
    t.state.auras.player = { { 10157, 3000, 3600 } }
    t.Login()
    Check("Arcane Intellect blocks the Owl, Grizzly still reminds", t.Shown(), "item:250351")
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") and f.shown then cell = f end end
    Check("the blocked Owl is not in its menu", table.concat(cell.items, " "), "250351")
end

-- With Last Used, a last-used elixir blocked by a stronger buff is not the one offered.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { 250348, 250351 } })
    t.state.auras.player = { { 27841, 3000, 3600 } }
    t.ns.AccountSettings().lastIcons = { battle = "item:250348" }
    t.Set("buffIconMode", "last")
    t.Login()
    Check("Divine Spirit blocks the Whale, Grizzly offered", t.Shown(), "item:250351")
end

-- The built-in item offered is the highest level one you can use, with the carried ones of its stat in its menu.
do
    local t = Fixture({ instance = "raid", bags = { 8949, 9187, 9264 }, levels = { [8949] = 46, [9187] = 38, [9264] = 40 },
        settings = { personalBuffs = false } })
    t.Login()
    Check("highest level elixir of each stat", t.Shown(), "item:8949 item:9264")
    local menus = {}
    for _, f in ipairs(t.frames) do
        if rawget(f, "items") and f.shown then menus[#menus + 1] = table.concat(f.items, " ") end
    end
    table.sort(menus)
    Check("each elixir's menu lists only its own stat, best first", table.concat(menus, " | "), "8949 9187 | 9264")
    t.state.level = 40
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("one too high for you is skipped", t.Shown(), "item:9264 item:9187")
    t.ns.AccountSettings().lastIcons = { battle = "item:9187" }
    t.Set("buffIconMode", "last")
    Check("Last Used icon kept", t.Shown(), "item:9264 item:9187")
end

-- Off is unchanged: a reminder per kind, carried or not.
do
    local t = Fixture({ instance = "raid", settings = { onlyIfCarried = false,
        personalBuffs = false } })
    t.Login()
    Check("off, nothing carried", t.Shown(), "spell:1248406 item:13510 item:13452")
end

-- Bags are read once per bag change, not on every refresh; combat and secret auras still freeze the row.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid",
        bags = { 13510, 13931 } })
    t.Login()
    local reads = t.state.slotReads
    for _ = 1, 5 do
        t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    end
    Check("aura refreshes reuse the scan", t.state.slotReads, reads)
    t.state.combat = true
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("combat: frozen", t.Shown(), "item:13931 item:13510")
    t.state.combat = false
    t.state.secret = true
    t.Fire("PLAYER_REGEN_ENABLED"); t.Advance(0.5)
    Check("secret: frozen", t.Shown(), "item:13931 item:13510")
    t.state.secret = false
    t.Fire("PLAYER_REGEN_ENABLED"); t.Advance(0.5)
    Check("after combat, nothing carried", t.Shown(), "")
end

-- Raid buffs: how many are missing each buff you can cast, or any class in the group can.
do
    local t = Fixture({ settings = { raidBuffs = true },
        group = "party", units = { player = "MAGE", party1 = "WARRIOR", party2 = "PRIEST" },
        known = { [1460] = true },
        auras = { player = {}, party1 = {}, party2 = { { 10938, 3000, 3600 } } } })
    t.Login()
    Check("own: arcane intellect, the warrior skipped", t.Shown(), "spell:10157x2")
    t.Set("raidBuffsOwn", false)
    Check("any class: fortitude too, not divine spirit", t.Shown(), "spell:10157x2 spell:10938x2")
    t.state.auras.party1 = { { 21564, 3000, 3600 } }
    t.state.auras.player = { { 10938, 3000, 3600 }, { 23028, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player")
    t.state.auras.party2 = { { 10938, 3000, 3600 }, { 10157, 3000, 3600 } }
    t.Fire("UNIT_AURA", "party2")
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("everyone buffed", t.Shown(), "")
end

-- A scroll stronger than the rank you know blocks your raid buff in game, so its wearer is not missing it.
do
    local FORTITUDE_II, FORTITUDE_VI, STAMINA_IV = 1244, 10938, 12178
    local function Shown(known)
        local t = Fixture({ settings = { raidBuffs = true },
            group = "party", units = { player = "PRIEST", party1 = "WARRIOR", party2 = "MAGE" },
            known = { [known] = true },
            auras = { player = {}, party1 = { { STAMINA_IV, 1700, 1800 } }, party2 = {} } })
        t.Login()
        return t.Shown()
    end
    Check("Fortitude rank 2 (+10): the Stamina IV scroll (+16) wearer is left out", Shown(FORTITUDE_II), "spell:10938x2")
    Check("Fortitude rank 6 (+70) beats the scroll: everyone counts", Shown(FORTITUDE_VI), "spell:10938x3")
end

-- A camp buff stands in for the class buff of its stat, so its wearer is not missing that buff.
do
    local FIRST_AID_KIT, INCENSE_CANDLE, FACTION_BANNER, ENCHANTED_LUTE = 1230124, 1229513, 1229718, 1230653
    local t = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = false },
        group = "party", units = { player = "PRIEST", party1 = "MAGE", party2 = "DRUID" },
        known = { [10938] = true, [27841] = true },
        auras = { player = {}, party1 = {}, party2 = {} } })
    t.Login()
    Check("nobody buffed", t.Shown(), "spell:10157x3 spell:10938x3 spell:27841x3 spell:9885x3")
    t.state.auras.player = { { FIRST_AID_KIT, 1700, 1800 }, { INCENSE_CANDLE, 1700, 1800 } }
    t.state.auras.party1 = { { FACTION_BANNER, 1700, 1800 }, { ENCHANTED_LUTE, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("each camp buff covers its class buff", t.Shown(), "spell:10157x2 spell:10938x2 spell:27841x2 spell:9885x2")
end

-- Middle-click hides one elixir, scroll or Other Buffs group, and leaves the rest of its kind.
do
    local t = Fixture({ settings = { personalBuffs = false, otherBuffs = true }, instance = "raid",
        bags = { 13452, 13454, 10310, 10307, 12451, 12460 } })
    t.Login()
    local function Middle(texture)
        for _, f in ipairs(t.frames) do
            if rawget(f, "icon") and f.shown and f.icon.texture == texture and rawget(f, "scripts").PostClick then
                f.scripts.PostClick(f, "MiddleButton", false)
            end
        end
        t.Advance(0.5)
    end
    Check("two elixirs, two scrolls, two Jujus", t.Shown(),
        "item:10310 item:10307 item:13452 item:13454 item:12451 item:12460")
    Middle("item:13452")
    Middle("item:10307")
    Middle("item:12460")
    Check("each hides only its own group", t.Shown(), "item:10310 item:13454 item:12451")
end

-- Elixirs, Scrolls and Other Buffs to Remind: a group switched off never reminds, even carried, and stays off
-- after a reload; the rest of its kind keeps going.
do
    local t = Fixture({ settings = { personalBuffs = false, otherBuffs = true }, instance = "raid",
        bags = { 13452, 13454, 10310, 10307, 18284 } })
    t.Login()
    Check("two elixirs, two scrolls, a rum", t.Shown(), "item:10310 item:10307 item:13452 item:13454 item:18284")
    t.Set("groupPicks", { ["battle:Agility"] = false, ["scroll:Stamina"] = false, ["other:Rum"] = false })
    t.Advance(0.5)
    Check("Agility, Stamina and Rum off", t.Shown(), "item:10310 item:13454")
    t.Fire("PLAYER_ENTERING_WORLD"); t.Advance(0.5)
    Check("still off after a reload", t.Shown(), "item:10310 item:13454")
    t.Set("groupPicks", { ["battle:Agility"] = true })
    t.Advance(0.5)
    Check("switched back on", t.Shown(), "item:10310 item:10307 item:13452 item:13454 item:18284")
end

-- Hide in Combat: off by default; on, a combat visibility driver hides the row in a fight. Unlock Mode and
-- turning it off take the driver away and show the row as before.
do
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { 13510 } })
    t.Login()
    local function Rules()
        local rules = {}
        for _, rule in pairs(t.state.drivers) do rules[#rules + 1] = rule end
        return table.concat(rules, " | ")
    end
    Check("off by default: no driver", Rules(), "")
    t.Set("buffsHideCombat", true); t.Advance(0.5)
    Check("on: the row hides in combat", Rules(), "visibility [combat] hide; show")
    Check("the reminder still shows out of combat", t.Shown(), "item:13510")
    t.ns.ShowUnlockMode(); t.Advance(0.5)
    Check("Unlock Mode drops the driver", Rules(), "")
    t.ns.HideUnlockMode(); t.Advance(0.5)
    Check("locked again: back on", Rules(), "visibility [combat] hide; show")
    t.Set("buffsHideCombat", false); t.Advance(0.5)
    Check("off: no driver", Rules(), "")
    Check("and the row shows", t.Shown(), "item:13510")

    -- Turned off in a fight while the driver has the row hidden: still dropped once combat ends.
    t.Set("buffsHideCombat", true); t.Advance(0.5)
    t.state.combat = true
    t.Fire("PLAYER_REGEN_DISABLED")
    for _, f in ipairs(t.frames) do if rawget(f, "mover") then f:Hide() end end
    t.Set("enabled", false)
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED"); t.Advance(0.5)
    Check("off in combat: driver gone after", Rules(), "")
end

-- Middle-click hides that reminder until reload, on the click's up only, and holds in combat like the row.
do
    local t = Fixture({ instance = "raid", bags = { 13931, 13510 }, settings = { raidBuffs = true },
        group = "party", units = { player = "MAGE", party1 = "WARRIOR", party2 = "PRIEST" },
        known = { [1460] = true }, auras = { player = {}, party1 = {}, party2 = {} } })
    local function Cell(texture)
        for _, f in ipairs(t.frames) do
            if rawget(f, "icon") and f.shown and f.icon.texture == texture and rawget(f, "scripts").PostClick then
                return f
            end
        end
    end
    local function Middle(cell, down) cell.scripts.PostClick(cell, "MiddleButton", down); t.Advance(0.5) end
    t.Login()
    Check("food, flask and a raid buff", t.Shown(), "item:13931 item:13510 spell:10157x2")
    local food = Cell("item:13931")
    food.scripts.PostClick(food, "LeftButton", true)
    Check("a left click starts no glow", t.state.presses[food], nil)
    t.Advance(0.5)
    Middle(food, true)
    Check("a middle press alone hides nothing", t.Shown(), "item:13931 item:13510 spell:10157x2")
    Middle(food, false)
    Check("letting go hides that reminder", t.Shown(), "item:13510 spell:10157x2")
    Check("and glows nothing", next(t.state.presses), nil)
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("it stays hidden on a refresh", t.Shown(), "item:13510 spell:10157x2")
    Middle(Cell("spell:10157"), false)
    Check("a raid buff hides the same way", t.Shown(), "item:13510")
    local flask = Cell("item:13510")
    t.state.combat = true
    Middle(flask, false)
    Check("in combat the row holds", t.Shown(), "item:13510")
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED"); t.Advance(0.5)
    Check("and drops it once combat ends", t.Shown(), "")
end

-- Range follows the learned rank, treats unavailable results as out, and never rescans auras on a tick.
do
    local t = Fixture({ settings = { raidBuffs = true, personalBuffs = false }, group = "party",
        units = { player = "MAGE", party1 = "PRIEST", party2 = "DRUID" }, known = { [1460] = true },
        auras = { player = { { 1460 } } }, ranges = { party1 = true, party2 = false } })
    local function Icon()
        for _, frame in ipairs(t.frames) do if rawget(frame, "icon") and frame.shown then return frame.icon end end
    end
    t.Login()
    Check("range off: original missing count", t.Shown(), "spell:10157x2")
    Check("range off: no checks or ticker", t.state.rangeReads + #t.state.tickers, 0)
    t.Set("raidBuffRange", true)
    Check("range shows reachable over missing", t.Shown(), "spell:10157x1/2")
    Check("range checks the learned rank", t.state.rangeSpell, 1460)
    Check("reachable: full brightness", Icon().alpha, 1)
    local paints = t.state.rangePaints
    t.Advance(0.5)
    Check("unchanged range results do not repaint", t.state.rangePaints, paints)
    t.Fire("UNIT_AURA", "party1"); t.Advance(0.5)
    Check("a full refresh restores the ratio after placing the cell", t.Shown(), "spell:10157x1/2")
    local reads = t.state.reads
    t.state.ranges.party1 = nil
    t.Advance(0.5)
    Check("unknown range counts as unconfirmed", t.Shown(), "spell:10157x0/2")
    Check("unknown and out of range: dim", Icon().alpha, t.ns.AuraBuffs.Style.BUFF_RANGE_DIM)
    Check("range ticks do not scan buffs", t.state.reads, reads)
    t.state.ranges.party1, t.state.ranges.party2 = SECRET, true
    t.Advance(0.5)
    Check("secret range results are not compared", t.Shown(), "spell:10157x1/2")
    Check("returning to range brightens the icon", Icon().alpha, 1)
    local rangeReads = t.state.rangeReads
    t.state.secret = true
    t.Advance(0.5)
    Check("restricted transition freezes range checks", t.state.rangeReads, rangeReads)
    t.state.secret, t.state.combat = false, true
    t.Fire("PLAYER_REGEN_DISABLED")
    Check("combat cancels the range ticker", t.state.tickers[#t.state.tickers].cancelled, true)
    t.Advance(1)
    Check("combat performs no range reads", t.state.rangeReads, rangeReads)
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED"); t.Advance(0.5)
    t.Set("raidBuffRange", false)
    Check("disabling range restores the original count", t.Shown(), "spell:10157x2")
    Check("disabling range cancels its ticker", t.state.tickers[#t.state.tickers].cancelled, true)
    Check("disabling range restores brightness", Icon().alpha, 1)
    t.Set("raidBuffRange", true)
    t.state.auras.party1, t.state.auras.party2 = { { 1460 } }, { { 1460 } }
    t.Fire("UNIT_AURA", "party1"); t.Fire("UNIT_AURA", "party2"); t.Advance(0.5)
    Check("buffing everyone removes the icon", t.Shown(), "")
    Check("no missing buffs leaves no running range ticker", t.state.tickers[#t.state.tickers].cancelled, true)
    t.state.auras.party1 = {}
    t.Fire("UNIT_AURA", "party1"); t.Advance(0.5)
    t.ns.ShowUnlockMode()
    Check("Unlock Mode cancels live range tracking", t.state.tickers[#t.state.tickers].cancelled, true)
    t.ns.HideUnlockMode()
    t.Set("enabled", false)
    Check("disabling reminders cancels range tracking", t.state.tickers[#t.state.tickers].cancelled, true)
    rangeReads = t.state.rangeReads
    t.Advance(1)
    Check("disabled reminders have no range checks", t.state.rangeReads, rangeReads)
end

-- Hide Out of Range drops a raid buff nobody missing it can be reached for, and brings it back in range.
do
    local t = Fixture({ settings = { raidBuffs = true, raidBuffRange = true, raidBuffRangeHide = true,
        personalBuffs = false }, group = "party", units = { player = "MAGE", party1 = "PRIEST" },
        known = { [1460] = true }, auras = { player = { { 1460 } } }, ranges = { party1 = false } })
    t.Login()
    Check("out of range: hidden", t.Shown(), "")
    Check("hidden buff keeps the range ticker", t.state.tickers[#t.state.tickers].cancelled, nil)
    local reads = t.state.reads
    t.Advance(1)
    Check("still out of range: no rescans", t.state.reads, reads)
    t.state.ranges.party1 = true
    t.Advance(1)
    Check("coming into range shows it", t.Shown(), "spell:10157x1/1")
    t.state.ranges.party1 = false
    t.Advance(1)
    Check("leaving range hides it again", t.Shown(), "")
    t.Set("raidBuffRangeHide", false)
    Check("hide off: dimmed instead", t.Shown(), "spell:10157x0/1")
    t.Set("raidBuffRangeHide", true)
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("missing on yourself is always in range", t.Shown(), "spell:10157x1/2")
    local other = Fixture({ settings = { raidBuffs = true, raidBuffRange = true, raidBuffRangeHide = true,
        raidBuffsOwn = false, personalBuffs = false }, group = "party", units = { player = "WARRIOR", party1 = "MAGE" } })
    other.Login()
    Check("uncastable buff is not hidden", other.Shown(), "spell:10157x0/1")
end

-- Self needs no moving-range ticker; a buff we cannot cast stays dim without a fake range result.
do
    local solo = Fixture({ settings = { raidBuffs = true, raidBuffRange = true, personalBuffs = false },
        units = { player = "MAGE" }, known = { [1460] = true } })
    solo.Login()
    Check("self is confirmed in range", solo.Shown(), "spell:10157x1/1")
    Check("self-only range requires no ticker", #solo.state.tickers, 0)
    local other = Fixture({ settings = { raidBuffs = true, raidBuffRange = true, raidBuffsOwn = false,
        personalBuffs = false }, group = "party", units = { player = "WARRIOR", party1 = "MAGE" } })
    other.Login()
    Check("uncastable buff has no confirmed recipients", other.Shown(), "spell:10157x0/1")
    Check("unknown spell range requires no repeated checks", other.state.rangeReads + #other.state.tickers, 0)
    for _, cell in ipairs(other.frames) do
        if rawget(cell, "icon") and cell.shown then
            Check("uncastable buff stays dim", cell.icon.alpha, other.ns.AuraBuffs.Style.BUFF_RANGE_DIM)
        end
    end
end

-- Picked raid buffs: paladin blessings start off, the rest on; a buff switched off never reminds.
do
    local t = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = false },
        group = "party", units = { player = "MAGE", party1 = "PALADIN", party2 = "PRIEST", party3 = "DRUID" },
        auras = { player = {}, party1 = {}, party2 = {}, party3 = {} } })
    t.Login()
    Check("default picks: no blessing", t.Shown(), "spell:10157x4 spell:10938x4 spell:9885x4")
    t.Set("raidBuffPicks", { intellect = true, stamina = false, spirit = true, wild = true, blessing = false })
    Check("fortitude switched off", t.Shown(), "spell:10157x4 spell:9885x4")
    t.Set("raidBuffPicks", { intellect = true, stamina = true, spirit = true, wild = true, blessing = true })
    Check("blessings switched on", t.Shown(), "spell:10157x4 spell:10938x4 spell:9885x4 spell:25291x4")
    t.Set("raidBuffPicks", { intellect = false })
    Check("a buff the picks do not name follows its class", t.Shown(), "spell:10938x4 spell:9885x4")
    t.state.known = { [1460] = true }
    t.Set("raidBuffsOwn", true)
    Check("own and not picked: nothing", t.Shown(), "")
end

-- Windfury Totem, off until picked: melee only, matched by the totem's party aura, and in a raid only your own raid group counts.
do
    local t = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = false },
        group = "party", units = { player = "WARRIOR", party1 = "SHAMAN", party2 = "MAGE", party3 = "ROGUE" },
        auras = { player = {}, party1 = {}, party2 = {}, party3 = {} } })
    t.Login()
    Check("off by default: only the mage's Intellect", t.Shown(), "spell:10157x2")
    t.Set("raidBuffPicks", { intellect = false, stamina = false, spirit = false, wild = false, windfury = true })
    Check("melee and the shaman missing it, not the mage", t.Shown(), "spell:10614x3")
    local function Watching()
        for _, f in ipairs(t.frames) do
            if f.template == "CustomAuraContainerTemplate" and f.enabled and f.parent.shown then
                local ids = {}
                for id in pairs(f.ids) do ids[#ids + 1] = id end
                table.sort(ids)
                return table.concat(ids, ",")
            end
        end
        return ""
    end
    Check("watches your own Windfury, for a totem dropped mid-fight", Watching(), "8515,10609,10612")
    t.state.auras.player = { { 10609, 10, 10 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("any rank of the party aura covers a member", t.Shown(), "spell:10614x2")
    Check("with yours up, no longer watched", Watching(), "")
    local none = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = false },
        group = "party", units = { player = "WARRIOR", party1 = "ROGUE" }, auras = { player = {}, party1 = {} } })
    none.Login()
    none.Set("raidBuffPicks", { windfury = true })
    Check("no shaman, no reminder", none.Shown(), "")

    local raid = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = false }, group = "raid", me = "raid1",
        units = { player = "WARRIOR", raid1 = "WARRIOR", raid2 = "ROGUE", raid3 = "SHAMAN", raid4 = "ROGUE" },
        subgroups = { raid1 = 1, raid2 = 1, raid3 = 2, raid4 = 2 },
        auras = { player = {}, raid1 = {}, raid2 = {}, raid3 = {}, raid4 = {} } })
    raid.Login()
    Check("no raid group buff picked: the roster is not read", raid.state.rosterReads, 0)
    raid.Set("raidBuffPicks", { intellect = false, stamina = false, spirit = false, wild = false, windfury = true })
    Check("a shaman in another raid group: no reminder", raid.Shown(), "")
    raid.state.subgroups.raid3 = 1
    raid.Fire("GROUP_ROSTER_UPDATE"); raid.Advance(0.5)
    Check("a shaman in your raid group: only that group counts", raid.Shown(), "spell:10614x3")
    local shaman = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = true, raidBuffRange = true },
        group = "party", units = { player = "SHAMAN", party1 = "WARRIOR" }, known = { [8512] = true },
        auras = { player = {}, party1 = {} } })
    shaman.Login()
    shaman.Set("raidBuffPicks", { windfury = true })
    Check("the shaman's own reminder skips casting range", shaman.Shown(), "spell:10614x2")
end

-- Shadow Protection is off until picked, and either the spell or its Prayer covers a member.
do
    local t = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = true },
        group = "party", units = { player = "PRIEST", party1 = "WARRIOR" },
        known = { [976] = true, [27683] = true }, auras = { player = {}, party1 = {} } })
    t.Login()
    Check("off by default", t.Shown(), "")
    t.Set("raidBuffPicks", { shadow = true })
    Check("picked: both members missing it", t.Shown(), "spell:10958x2")
    t.state.auras.player = { { 27683, 3000, 3600 } }
    t.state.auras.party1 = { { 10958, 3000, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Fire("UNIT_AURA", "party1"); t.Advance(0.5)
    Check("the Prayer or any rank covers a member", t.Shown(), "")
end

-- Salvation left the game with the 30 October 2026 hotfix, so it is no raid buff to remind of, even for a
-- player whose saved picks still have it on.
do
    local t = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = false },
        group = "party", units = { player = "MAGE", party1 = "PALADIN", party2 = "WARRIOR", party3 = "DRUID" },
        auras = { player = {}, party1 = {}, party2 = {}, party3 = {} } })
    t.Login()
    t.Set("raidBuffPicks", { intellect = false, stamina = false, spirit = false, wild = false, blessing = false,
        salvation = true })
    Check("no Salvation reminder", t.Shown(), "")
end

-- Grouped paladins can leave blessing reminders to their own tab without losing their saved picks.
do
    local picks = { intellect = true, stamina = false, spirit = false, wild = false, blessing = true }
    local t = Fixture({ settings = { raidBuffs = true, raidBuffsOwn = true, raidBuffPicks = picks },
        group = "party", units = { player = "PALADIN", party1 = "MAGE" },
        known = { [19740] = true }, auras = { player = {}, party1 = {} } })
    t.Login()
    Check("paladin default: selected blessings remain shown", t.Shown(), "spell:25291x2")
    t.Set("hideBlessingsOnPaladin", true)
    Check("grouped paladin: the blessing reminder hides immediately", t.Shown(), "")
    Check("grouped paladin: preview hides the blessings too", t.ns.AuraBuffs.Buffs.RaidSample(), nil)
    Check("hiding keeps the blessing pick", t.Get("raidBuffPicks").blessing, true)
    t.Set("hideBlessingsOnPaladin", false)
    Check("switch off: the reminder returns", t.Shown(), "spell:25291x2")
    t.Set("hideBlessingsOnPaladin", true)
    t.state.group = nil
    t.Fire("GROUP_ROSTER_UPDATE"); t.Advance(0.5)
    Check("leaving the group restores solo reminders", t.Shown(), "spell:25291")
    t.state.group = "party"
    t.Fire("GROUP_ROSTER_UPDATE"); t.Advance(0.5)
    Check("joining the group hides them again", t.Shown(), "")
    t.state.units.player = "MAGE"
    t.state.units.party1 = "PALADIN"
    t.state.known = { [1460] = true }
    t.Set("raidBuffsOwn", false)
    Check("another class keeps all selected reminders", t.Shown(), "spell:10157x2 spell:25291x2")
    local p = Fixture({ page = true, units = { player = "PALADIN" } })
    local rows = p.ns.Shared.Settings.pages["AuraBuffs/Settings"].cards.buffs.rows
    local option
    for _, row in ipairs(rows) do if row.key == "hideBlessingsOnPaladin" then option = row end end
    Check("the option is available to paladins", option and not option.hidden(), true)
end

-- The card has a switch per raid buff, each with its own changed dot and reset.
do
    local t = Fixture({ page = true })
    local Settings = t.ns.Shared.Settings
    local card = Settings.pages["AuraBuffs/Settings"].cards.buffs
    local picks = {}
    for _, row in ipairs(card.rows) do
        if row.field then picks[row.field] = row end
    end
    Check("blessings switch starts off", picks.blessing.get(), false)
    Check("fortitude switch starts on", picks.stamina.get(), true)
    picks.stamina.set(false)
    Check("switching one off keeps the rest", picks.blessing.get(), false)
    Check("only the switched row is changed", Settings.ChangedCount(card), 1)
    Check("its dot", Settings.Changed(picks.stamina), true)
    picks.blessing.set(true)
    Settings.ResetRow(picks.stamina)
    Check("row reset: back on", picks.stamina.get(), true)
    Check("row reset leaves the other", picks.blessing.get(), true)
    Settings.Reset(card)
    Check("card reset: blessings off again", picks.blessing.get(), false)
    Check("card reset: nothing changed", Settings.ChangedCount(card), 0)
end

-- Disabled means inactive; Unlock Mode shows a preview to drag.
do
    local t = Fixture({ settings = { enabled = false }, instance = "raid", bags = { 13931 } })
    t.Login()
    Check("disabled: nothing shown", t.Shown(), "")
    Check("disabled: no aura events", t.Listening("UNIT_AURA"), false)
    t.state.combat = true
    t.ns.Apply()
    Check("disabled: a profile apply in combat waits for nothing", t.Listening("PLAYER_REGEN_ENABLED"), false)
    t.state.combat = false
    t.Set("enabled", true)
    Check("enabled: listening", t.Listening("UNIT_AURA"), true)
    Check("enabled: shown", t.Shown(), "item:13931")
end

-- The preview shows a raid buff only when it is one you track: no Arcane Intellect on a warrior.
do
    local SAMPLES = "spell:1248406 item:13510 item:13454 item:10306x2"
    local function Unlocked(t)
        t.ns.ShowUnlockMode()
        local shown = t.Shown()
        t.ns.HideUnlockMode()
        return shown
    end
    local w = Fixture({ page = true, units = { player = "WARRIOR" } })
    w.Login()
    Check("warrior, raid buffs off: consumables only", Unlocked(w), SAMPLES)
    w.Set("raidBuffs", true)
    Check("warrior, only buffs I can cast: no arcane intellect", Unlocked(w), SAMPLES)
    w.Set("raidBuffsOwn", false)
    Check("warrior, any class's buff: arcane intellect", Unlocked(w), SAMPLES .. " spell:10157x3")
    local card = w.ns.Shared.Settings.pages["AuraBuffs/Settings"].cards.buffs
    local shot = card.studio.new(w.ns.Shared.Settings)
    card.studio.paint(shot, "raid")
    Check("warrior card: arcane intellect", shot.cells[#shot.cells].icon.texture, "spell:10157")
    w.Set("raidBuffsOwn", true)
    card.studio.paint(shot, "raid")
    Check("warrior card, only buffs I can cast: no raid buff", shot.cells[#shot.cells].shown, false)
    local m = Fixture({ settings = { raidBuffs = true }, units = { player = "MAGE" }, known = { [1460] = true } })
    m.Login()
    Check("mage: arcane intellect", Unlocked(m), SAMPLES .. " spell:10157x3")
end

-- Hover menus offer only the carried items of a kind as secure item buttons.
do
    local t = Fixture({ instance = "raid", bags = { 13510, 13511, 999 } })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") then cell = f end end
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("only carried choices", #popup.buttons, 2)
    Check("menu buttons are secure", popup.buttons[1].template, "SecureActionButtonTemplate")
    Check("menu button uses its item", popup.buttons[2].attributes.item1, "item:13511")
    Check("menu button action type", popup.buttons[2].attributes.type1, "item")
    t.state.bags = { 999, 13510 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("refresh keeps the menu open", popup.shown, true)
    Check("refresh drops items no longer carried", popup.buttons[2].shown, false)
    Check("menu icons take the hover and pressed look", popup.buttons[1].pressLook, true)
    popup.buttons[1].scripts.PostClick(popup.buttons[1], "LeftButton", true)
    Check("pressing an item starts no glow", next(t.state.presses), nil)
    Check("the menu stays while the item is held", popup.shown, true)
    popup.buttons[1].scripts.PostClick(popup.buttons[1], "LeftButton", false)
    Check("letting go closes the menu", popup.shown, false)
    Check("menu icons keep the black edge by default", popup.buttons[1].edge.r, 0)
    Check("row icon is a secure button", cell.template, "SecureActionButtonTemplate")
    Check("row icon uses the item it shows", (cell.attributes.type1 or "") .. " " .. (cell.attributes.item1 or ""),
        "item item:13510")
    Check("row icons take the hover and pressed look", cell.pressLook, true)
    cell.scripts.PostClick(cell, "LeftButton", false)
    Check("a left click on a row icon runs nothing after the item", next(t.state.presses), nil)
    cell.scripts.OnEnter(cell)
    Check("open menu hangs under its cell", popup.anchor, cell)
    Check("menu sits centred under its cell", popup.point .. ">" .. popup.relativePoint, "TOP>BOTTOM")
    Check("menu icons are their own small size", popup.buttons[1].width .. "x" .. popup.buttons[1].height, "32x32")
    Check("one item sits in the middle", popup.buttons[1].point .. " " .. popup.buttons[1].x, "TOP 0")
    Check("menu fits one icon", popup.width .. "x" .. popup.height, "40x40")
    t.Set("iconSize", 96)
    cell.scripts.OnEnter(cell)
    Check("menu icons stay small with a big Icon Size", popup.buttons[1].width, 32)
    Check("and the menu with them", popup.width .. "x" .. popup.height, "40x40")
    cell.bottom = 30
    cell.scripts.OnEnter(cell)
    Check("no room under the cell: menu opens above it", popup.point .. ">" .. popup.relativePoint, "BOTTOM>TOP")
    cell.bottom = nil
    t.Set("iconSize", 36)
    t.Fire("PLAYER_REGEN_DISABLED")
    Check("combat entry closes hover menu", popup.shown, false)
    Check("closed menu lets go of its cell, so the cell stays movable in combat", rawget(popup, "anchor"), nil)
    t.state.combat = true
    cell.scripts.OnEnter(cell)
    Check("no menu in combat", popup.shown, false)
    t.state.bags = { 13511 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    t.Set("iconSize", 50)
    Check("in combat the row's item stays", cell.attributes.item1, "item:13510")
    Check("in combat the row's size stays", cell.width, 36)
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("after combat the row takes the carried item", cell.attributes.item1, "item:13511")
    Check("after combat the row takes its new size", cell.width, 50)
end

-- The row and menu icon edges follow the theme's Borders & Lines colour; Last Used uses the item it shows.
do
    local line = { r = 0.2, g = 0.4, b = 0.6 }
    local t = Fixture({ instance = "raid", bags = { 13510, 13511 }, themeLine = line,
        settings = { buffIconMode = "last" } })
    t.ns.AccountSettings().lastIcons = { flask = "item:13511" }
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") then cell = f end end
    Check("Last Used shows the last flask", cell.icon.texture, "item:13511")
    Check("and clicking it drinks that one", cell.attributes.item1, "item:13511")
    Check("row icon edge follows Borders & Lines", cell.edge, line)
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("menu icon edge follows Borders & Lines", popup.buttons[1].edge, line)
    t.state.bags = { 13510 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("with the last flask gone the row shows the carried one", cell.icon.texture, "item:13510")
    Check("and clicking it drinks the one it shows", cell.attributes.item1, "item:13510")
end

-- A picked Border Color replaces the theme's on the row and menu icons, and clearing it brings the theme back.
do
    local line = { r = 0.2, g = 0.4, b = 0.6 }
    local t = Fixture({ instance = "raid", bags = { 13510 }, themeLine = line })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") then cell = f end end
    t.Set("buffsBorderColor", { r = 1, g = 0, b = 0 })
    t.Advance(0.5)
    local edge = cell.edge
    Check("picked row edge", edge.r .. edge.g .. edge.b, "100")
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    edge = popup.buttons[1].edge
    Check("picked menu edge", edge.r .. edge.g .. edge.b, "100")
    t.Set("buffsBorderColor", false)
    t.Advance(0.5)
    Check("cleared row edge follows the theme", cell.edge.b, line.b)
end

-- A full menu spreads out from the middle, each line centred under the hovered icon.
do
    local bags, spells = {}, {}
    for i = 1, 9 do bags[i] = 249860 + i; spells[bags[i]] = 1249920 end
    local t = Fixture({ instance = "raid", bags = bags, itemSpells = spells })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") then cell = f end end
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    local xs = {}
    for i = 1, 9 do xs[i] = popup.buttons[i].x .. "," .. popup.buttons[i].y end
    Check("full line centred, the ninth alone under it", table.concat(xs, " "),
        "-126,-4 -90,-4 -54,-4 -18,-4 18,-4 54,-4 90,-4 126,-4 0,-40")
    Check("menu fits eight across, two lines", popup.width .. "x" .. popup.height, "292x76")
end

-- At a UI scale where a pixel is not a whole unit, the menu's icons are a whole number of pixels,
-- a whole number of pixels from the hovered icon, so they draw as crisply as the row's do.
do
    local t = Fixture({ instance = "raid", bags = { 9187, 8949 }, pixel = 0.75, settings = { iconSize = 37 } })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") then cell = f end end
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    local function Whole(v) return math.abs(v / 0.75 - math.floor(v / 0.75 + 0.5)) < 1e-9 end
    Check("the row icon is whole pixels", cell.width == 36.75 and Whole(cell.width), true)
    Check("the menu icons are whole pixels", popup.buttons[1].width .. "x" .. popup.buttons[2].height, "32.25x32.25")
    local a, b = popup.buttons[1], popup.buttons[2]
    Check("each a whole number of pixels from the middle", Whole(a.x) and Whole(b.x) and Whole(a.y), true)
    Check("and from the icon", Whole(popup.y), true)
end

-- Personal buffs: the best armor you know shows until any armor is up; resting and a pick hide it.
do
    local t = Fixture({ units = { player = "MAGE" }, known = { [168] = true, [7302] = true } })
    t.Login()
    Check("mage: ice armor missing", t.Shown(), "spell:7302")
    for _, f in ipairs(t.frames) do
        if rawget(f, "items") == nil and rawget(f, "count") and f.shown then
            Check("a spell reminder casts its spell, with no item", (f.attributes.type1 or "") .. " "
                .. tostring(f.attributes.spell1) .. " " .. tostring(f.attributes.item1), "spell 7302 nil")
        end
    end
    t.state.auras.player = { { 168, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("frost armor counts", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.state.resting = true
    t.Fire("PLAYER_UPDATE_RESTING")
    t.Advance(0.5)
    Check("hidden while resting", t.Shown(), "")
    t.state.resting = false
    t.Set("personalBuffPicks", { mageArmor = false })
    Check("picked off", t.Shown(), "")
    t.Set("personalBuffPicks", {})
    t.Set("personalBuffs", false)
    Check("switched off", t.Shown(), "")
end

-- A talent buff only once it is known; buffs of another class never show.
do
    local t = Fixture({ units = { player = "PRIEST" }, known = { [588] = true, [168] = true } })
    t.Login()
    Check("priest without shadowform", t.Shown(), "spell:588")
    t.state.known[15473] = true
    t.Fire("SPELLS_CHANGED")
    t.Advance(0.5)
    Check("shadowform talented", t.Shown(), "spell:588 spell:15473")
end

-- Demonic Sacrifice: off until picked; any demon's sacrifice buff counts, and a click casts the sacrifice.
do
    local known = { [687] = true, [18788] = true }
    local t = Fixture({ units = { player = "WARLOCK" }, known = known, auras = { player = { { 687, 1700, 1800 } } } })
    t.Login()
    Check("demonic sacrifice is off until picked", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { demonicSacrifice = true } }, units = { player = "WARLOCK" },
        known = known, auras = { player = { { 687, 1700, 1800 } } } })
    t.Login()
    Check("no sacrifice buff", t.Shown(), "spell:18788")
    t.state.auras.player = { { 687, 1700, 1800 }, { 18790, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("voidwalker sacrificed", t.Shown(), "")
end

-- Poisons: every equipped weapon needs one; an expiring poison wakes the row.
do
    local t = Fixture({ units = { player = "ROGUE" }, known = { [2842] = true }, weapons = { [16] = false } })
    t.Login()
    Check("no poison", t.Shown(), "spell:2842")
    Check("listens for weapon changes", t.Listening("UNIT_INVENTORY_CHANGED"), true)
    t.state.weapons[16] = 600
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("poisoned main hand", t.Shown(), "")
    t.state.weapons[17] = false
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("off hand unpoisoned", t.Shown(), "spell:2842")
    t.state.weapons[17] = 60
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("off hand under Warn With Minutes Left", t.Shown(), "spell:2842")
    t.state.weapons[17] = 300
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("both poisoned", t.Shown(), "")
    t.state.weapons[17] = 115
    t.Advance(185)
    Check("woken at two minutes left", t.Shown(), "spell:2842")
end

-- Firestone and Spellstone: off until picked, on the main hand, and a click with none carried creates one.
do
    local function Click(t)
        for _, f in ipairs(t.frames) do
            if rawget(f, "count") and f.shown and rawget(f, "attributes") then
                local a = f.attributes
                return (a.type1 or "") .. " " .. tostring(a.macrotext1 or a.spell1 or a.item1)
            end
        end
    end
    local known = { [6366] = true, [17951] = true, [2362] = true }
    local t = Fixture({ units = { player = "WARLOCK" }, known = known, weapons = { [16] = false } })
    t.Login()
    Check("warlock stones are off until picked", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { firestone = true } }, units = { player = "WARLOCK" },
        known = known, weapons = { [16] = false } })
    t.Login()
    Check("firestone picked: the best known rank", t.Shown(), "spell:17951")
    Check("none carried: a click creates one", Click(t), "spell 17951")
    t.state.combat = true
    local stone
    for _, f in ipairs(t.frames) do if rawget(f, "items") and f.shown then stone = f end end
    t.Fire("UNIT_SPELLCAST_SENT", "player", "", "cast1", 17951)
    stone.scripts.PostClick(stone, "LeftButton", false)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 17951)
    Check("creating a stone does not fade its reminder", t.Faded(), "")
    t.state.combat = false
    t.state.bags = { 1254, 13699 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("one carried: a click puts the best on the main hand", Click(t), "macro /use item:13699\n/use 16")
    t.state.weapons[16] = 3600
    t.Fire("WEAPON_ENCHANT_CHANGED")
    t.Advance(0.5)
    Check("stone on the main hand", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { firestone = true, spellstone = true } },
        units = { player = "WARLOCK" }, known = known, weapons = { [16] = false } })
    t.Login()
    Check("both picked: both offered", t.Shown(), "spell:17951 spell:2362")
    t.state.weapons[16] = 3600
    t.Fire("WEAPON_ENCHANT_CHANGED")
    t.Advance(0.5)
    Check("either stone clears both", t.Shown(), "")
end

-- Soulstone: only in a group, counts your stone on anyone in it, and names who has it while timers are on.
do
    local function Click(t)
        for _, f in ipairs(t.frames) do
            if rawget(f, "count") and f.shown and rawget(f, "attributes") then
                local a = f.attributes
                return (a.type1 or "") .. " " .. tostring(a.spell1 or a.item1) .. " " .. tostring(a.unit1)
            end
        end
    end
    local function Tip(t)
        for _, f in ipairs(t.frames) do if rawget(f, "tip") and f.shown then return f.tip end end
    end
    local known = { [693] = true, [20752] = true }
    local t = Fixture({ settings = { personalBuffPicks = { soulstone = true } }, units = { player = "WARLOCK" },
        known = known })
    t.Login()
    Check("solo: no Soulstone reminder", t.Shown(), "")
    t = Fixture({ group = "party", units = { player = "WARLOCK", party1 = "PRIEST" }, known = known,
        auras = { player = {}, party1 = {} } })
    t.Login()
    Check("off until picked", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { soulstone = true } }, group = "party",
        units = { player = "WARLOCK", party1 = "PRIEST" }, known = known, auras = { player = {}, party1 = {} } })
    t.Login()
    Check("grouped with none up: the best Create rank", t.Shown(), "spell:20752")
    Check("none carried: a click creates one", Click(t), "spell 20752 player")
    Check("listens to the group's auras", t.Listening("UNIT_AURA") and t.Listening("GROUP_ROSTER_UPDATE"), true)
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SENT", "player", "", "cast1", 20752)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 20752)
    Check("creating a stone does not fade its reminder", t.Faded(), "")
    t.state.combat = false
    t.state.bags = { 16892 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("one carried: a click uses it on your target", Click(t), "item item:16892 nil")
    t.state.auras.party1 = { { 20763, 1800, 1800, "party2" } }
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("another warlock's stone does not count", t.Shown(), "spell:20752")
    t.state.auras.party1 = { { 20763, 1800, 1800 } }
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("yours on the priest: no reminder", t.Shown(), "")
    t.Set("personalBuffTimers", true)
    Check("timers on: shown with its time", t.Shown(), "spell:20752(t)")
    Check("and its tooltip names who has it", Tip(t), "Soulstone: party1")
    t.Set("personalBuffTimers", false)
    t.state.auras.party1 = {}
    t.state.cooldowns[16892] = { t.state.now - 600, 1800 }
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("used up while the stone cools down: nothing to do yet", t.Shown(), "")
    t.Advance(1200)
    Check("back once the stone is ready", t.Shown(), "spell:20752")
end

-- Feed Pet: shows while the pet is out and not happy; a click feeds the first listed food carried, or casts Feed Pet.
do
    local function Click(t)
        for _, f in ipairs(t.frames) do
            if rawget(f, "count") and f.shown and rawget(f, "attributes") then
                local a = f.attributes
                return (a.type1 or "") .. " " .. tostring(a.macrotext1 or a.spell1 or a.item1)
            end
        end
    end
    local function Drop(t, itemID)
        t.state.cursor = itemID
        for _, f in ipairs(t.frames) do
            if rawget(f, "count") and f.shown and f.scripts.OnReceiveDrag then return f.scripts.OnReceiveDrag(f) end
        end
    end
    local known = { [6991] = true }
    local t = Fixture({ units = { player = "HUNTER" }, known = known, pet = { happiness = 2 } })
    t.Login()
    Check("off until picked", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { feedPet = true } }, units = { player = "HUNTER" }, known = known })
    t.Login()
    Check("no pet out: nothing", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { feedPet = true } }, units = { player = "HUNTER" }, known = known,
        pet = {} })
    t.Login()
    Check("a pet with no happiness (charmed, quest pet): nothing", t.Shown(), "")
    t = Fixture({ settings = { personalBuffPicks = { feedPet = true } }, units = { player = "HUNTER" }, known = known,
        pet = { happiness = 3 }, classes = { [4599] = 0, [117] = 0 } })
    t.Login()
    Check("happy pet: nothing", t.Shown(), "")
    Check("listens for happiness", t.Listening("UNIT_HAPPINESS") and t.Listening("UNIT_PET"), true)
    t.state.pet.happiness = 2
    t.Fire("UNIT_HAPPINESS", "pet")
    t.Advance(0.5)
    Check("content pet: reminder", t.Shown(), "spell:6991")
    Check("no food listed: a click casts Feed Pet", Click(t), "spell 6991")
    Drop(t, 1)
    Check("a dropped weapon is not food", t.Get("petFoods") or "", "")
    Check("and stays on the cursor", t.state.cursor, 1)
    Drop(t, 4599)
    Check("a dropped food joins the list", t.Get("petFoods"), "4599")
    Check("and leaves the cursor", t.state.cursor, nil)
    Drop(t, 117)
    Check("the latest drop goes first", t.Get("petFoods"), "117, 4599")
    Drop(t, 4599)
    Check("dropping a listed food moves it first", t.Get("petFoods"), "4599, 117")
    t.state.bags = { 117 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("feeds the first listed food carried", Click(t), "macro /cast Feed Pet\n/use item:117")
    t.state.auras.pet = { { 1539, 10, 20 } }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("eating: hidden", t.Shown(), "")
    t.state.auras.pet = {}
    t.Fire("UNIT_AURA", "pet")
    t.Advance(0.5)
    Check("stopped eating and still not happy: back", t.Shown(), "spell:6991")
    t.state.pet.happiness = 3
    t.Fire("UNIT_HAPPINESS", "pet")
    t.Advance(0.5)
    Check("happy again: gone", t.Shown(), "")
    t.state.pet = { happiness = 1 }
    t.Fire("UNIT_HAPPINESS", "pet")
    t.Advance(0.5)
    Check("unhappy: back", t.Shown(), "spell:6991")
    t.state.pet.dead = true
    t.Fire("UNIT_HEALTH", "pet")
    t.Advance(0.5)
    Check("dead pet: nothing", t.Shown(), "")
end

-- Every reminder does something on a click: a poison or stone goes on the weapon that lacks one, a buff is cast.
do
    local function Clicks(t)
        for _, f in ipairs(t.frames) do
            if rawget(f, "count") and f.shown and rawget(f, "attributes") then
                local a = f.attributes
                return (a.type1 or "") .. " " .. tostring(a.macrotext1 or a.spell1 or a.item1) .. " " .. tostring(a.unit1)
            end
        end
    end
    local t = Fixture({ units = { player = "ROGUE" }, known = { [2842] = true }, bags = { 6947, 8928 },
        weapons = { [16] = 600, [17] = false } })
    t.Login()
    Check("a poison goes on the unpoisoned hand, the best one carried first", Clicks(t),
        "macro /use item:8928\n/use 17 nil")
    t = Fixture({ units = { player = "ROGUE" }, known = { [2842] = true }, weapons = { [16] = false } })
    t.Login()
    Check("no poison carried: nothing to use", Clicks(t), " nil nil")
    t = Fixture({ units = { player = "MAGE" }, known = { [168] = true } })
    t.Login()
    Check("a personal buff is cast on yourself, whatever you target", Clicks(t), "spell 168 player")
    t = Fixture({ settings = { raidBuffs = true }, units = { player = "MAGE", party1 = "PRIEST" }, group = "party",
        known = { [10157] = true },
        auras = { player = { { 10157, 3000, 3600 } } } })
    t.Login()
    Check("a raid buff is cast on the first one missing it", Clicks(t), "spell 10157 party1")
end

-- Left-Click Main Hand: a poison, stone or oil's left click goes on the main hand whichever hand lacks one,
-- on the row and in its menu (SetWeapon puts the right click on the other hand), and the menu says so.
do
    local function Menu(t, cell)
        cell.scripts.OnEnter(cell)
        for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then return f end end
    end
    local function Tip(t, button)
        local lines = {}
        t.env.GameTooltip = { SetOwner = function() end, SetItemByID = function() end, Show = function() end,
            AddLine = function(_, text) lines[#lines + 1] = text end }
        button.scripts.OnEnter(button)
        return table.concat(lines, " ")
    end
    local HANDS = "Left-click: main hand. Right-click: off hand."
    local t = Fixture({ units = { player = "ROGUE" }, known = { [2842] = true }, bags = { 6947, 8928 },
        weapons = { [16] = 600, [17] = false } })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") and f.shown then cell = f end end
    local popup = Menu(t, cell)
    Check("off: the left click goes on the hand that lacks one", popup.buttons[2].attributes.macrotext1,
        "/use item:6947\n/use 17")
    Check("off: the menu's poisons say nothing of hands", Tip(t, popup.buttons[1]), "")
    t.Set("leftClickMainHand", true)
    Check("on: the row's poison goes on the main hand", cell.attributes.macrotext1, "/use item:8928\n/use 16")
    popup = Menu(t, cell)
    Check("and every poison in its menu", popup.buttons[1].weaponSlot .. " " .. popup.buttons[2].weaponSlot, "16 16")
    Check("whose tooltips say which click is which", Tip(t, popup.buttons[2]), HANDS)
    t.state.combat = true
    t.Set("leftClickMainHand", false)
    Check("turned off in combat: the row holds", cell.attributes.macrotext1, "/use item:8928\n/use 16")
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    Check("and follows the bare hand once combat ends", cell.attributes.macrotext1, "/use item:8928\n/use 17")

    t = Fixture({ instance = "raid", units = { player = "MAGE" }, bags = { 20750, 13510 },
        weapons = { [16] = false, [17] = false }, stones = { [16] = 1800 },
        settings = { weaponEnhancements = true, leftClickMainHand = true } })
    t.Login()
    local oil, flask
    for _, f in ipairs(t.frames) do
        if rawget(f, "items") and f.shown then
            if f.weaponSlot then oil = f else flask = f end
        end
    end
    Check("a stone or oil goes on the main hand too", oil.attributes.macrotext1, "/use item:20750\n/use 16")
    Check("its menu says which click is which", Tip(t, Menu(t, oil).buttons[1]), HANDS)
    Check("a flask is used as before", flask.attributes.type1 .. " " .. flask.attributes.item1, "item item:13510")
    Check("and its menu says nothing of hands", Tip(t, Menu(t, flask).buttons[1]), "")
end

-- An enchant the game reports with no time left counts as up and arms no wake timer.
do
    local t = Fixture({ units = { player = "SHAMAN" }, known = { [8017] = true }, weapons = { [16] = 0 } })
    t.Login()
    Check("untimed imbue counts", t.Shown(), "")
    Check("untimed imbue arms nothing", t.Pending(), 0)
end

-- Weapon Imbue shows the one actually cast, not just the first one trained.
do
    local t = Fixture({ units = { player = "SHAMAN" }, known = { [8024] = true, [8017] = true },
        weapons = { [16] = false } })
    t.Login()
    Check("defaults to the first trained imbue", t.Shown(), "spell:8024")
    Check("listens for the cast", t.Listening("UNIT_SPELLCAST_SUCCEEDED"), true)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 8017)
    t.Advance(0.5)
    Check("switches to the cast imbue", t.Shown(), "spell:8017")
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 2842)
    t.Advance(0.5)
    Check("casting something else leaves it alone", t.Shown(), "spell:8017")
end

-- Mage Armor asks for the armor last seen up, at its best trained rank.
do
    local t = Fixture({ units = { player = "MAGE" }, known = { [22783] = true, [10219] = true, [10220] = true } })
    t.Login()
    Check("defaults to Mage Armor", t.Shown(), "spell:22783")
    t.state.auras.player = { { 10219, 1800, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Ice Armor counts", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("asks for Ice Armor at its best rank", t.Shown(), "spell:10220")
    t.state.auras.player = { { 22783, 1800, 1800 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("back to Mage Armor once it was up", t.Shown(), "spell:22783")
end

-- Hovering the armor reminder offers the best known spell of each armor, as secure spell buttons.
do
    local t = Fixture({ units = { player = "MAGE" }, known = { [22783] = true, [10219] = true, [10220] = true } })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "spells") then cell = f end end
    Check("the armor reminder offers both armors", table.concat(cell.spells, " "), "22783 10220")
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("the menu opens", popup.shown, true)
    Check("one button for each armor", #popup.buttons, 2)
    Check("a button casts its armor on you", popup.buttons[2].attributes.type1 .. " "
        .. popup.buttons[2].attributes.spell1 .. " " .. popup.buttons[2].attributes.unit1, "spell 10220 player")
    Check("with the armor's icon", popup.buttons[2].icon.texture, "spell:10220")
    popup.buttons[2].scripts.PostClick(popup.buttons[2], "LeftButton", false)
    Check("picking one closes the menu", popup.shown, false)
end

-- A mage who knows one armor gets no menu.
do
    local t = Fixture({ units = { player = "MAGE" }, known = { [168] = true } })
    t.Login()
    local offered = false
    for _, f in ipairs(t.frames) do if rawget(f, "spells") then offered = true end end
    Check("no armor menu with one armor known", offered, false)
end

-- Frost Armor gives way to Ice Armor once it is trained, and Ice Armor stays ahead of Mage Armor.
do
    local t = Fixture({ units = { player = "MAGE" }, known = { [7301] = true },
        auras = { player = { { 7301, 1800, 1800 } } } })
    t.Login()
    t.state.known = { [7301] = true, [7302] = true, [6117] = true }
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Frost Armor last up asks for Ice Armor", t.Shown(), "spell:7302")
end

-- Warn With Minutes Left covers personal buffs, but not one shorter than the warning.
do
    local t = Fixture({ units = { player = "MAGE" }, known = { [168] = true },
        auras = { player = { { 168, 60, 1800 } } } })
    t.Login()
    Check("armor running out, with its timer", t.Shown(), "spell:168(t)")
    t.state.auras.player = { { 168, 300, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("armor with time left", t.Shown(), "")
    t.Advance(185)
    Check("woken at two minutes left", t.Shown(), "spell:168(t)")
    local w = Fixture({ units = { player = "WARRIOR" }, known = { [6673] = true },
        auras = { player = { { 6673, 60, 120 } } } })
    w.Login()
    Check("two minute shout is not nagged early", w.Shown(), "")
end

-- Warn With Seconds Left follows the minutes until it is set, then times personal buffs on its own.
do
    local t = Fixture({ page = true, instance = "raid", units = { player = "WARRIOR" }, known = { [6673] = true },
        bags = { 13931 }, auras = { player = { { 1249520, 60, 900 }, { 6673, 100, 180 } } } })
    t.Login()
    local Settings = t.ns.Shared.Settings
    local row
    for _, r in ipairs(Settings.pages["AuraBuffs/Settings"].cards.buffs.rows) do
        if r.key == "personalBuffsSeconds" then row = r end
    end
    Check("unset, the slider shows the minutes", row.get(), 120)
    Check("unset, nothing is changed", Settings.Changed(row), false)
    Check("a three minute shout warns at two minutes", t.Shown(), "item:13931(t) spell:6673(t)")
    row.set(15)
    Check("set, the slider shows its own", row.get(), 15)
    Check("the shout waits, the food still warns", t.Shown(), "item:13931(t)")
    t.Advance(90)
    Check("woken at fifteen seconds left", t.Shown(), "item:13931(t) spell:6673(t)")
    Settings.ResetRow(row)
    Check("reset follows the minutes again", row.get(), 120)
end

-- Battle Shout's own seconds apply to the shout only; other personal buffs keep the shared warning.
do
    local t = Fixture({ page = true, instance = "raid", units = { player = "WARRIOR" }, known = { [6673] = true },
        bags = { 13931 }, auras = { player = { { 1249520, 60, 900 }, { 6673, 100, 180 } } } })
    t.Login()
    local Settings = t.ns.Shared.Settings
    local row
    for _, r in ipairs(Settings.pages["AuraBuffs/Settings"].cards.buffs.rows) do
        if r.key == "battleShoutSeconds" then row = r end
    end
    Check("unset, the slider shows the shared warning", row.get(), 120)
    Check("unset, the shout warns with the shared warning", t.Shown(), "item:13931(t) spell:6673(t)")
    row.set(30)
    Check("set, the slider shows its own", row.get(), 30)
    Check("the shout waits, the food still warns", t.Shown(), "item:13931(t)")
    t.Advance(80)
    Check("woken at thirty seconds left", t.Shown(), "item:13931(t) spell:6673(t)")
end

-- A class with no personal buff: the card still lists other classes'.
do
    local t = Fixture({ page = true, units = { player = "PALADIN" },
        known = { [19740] = true } })
    t.Login()
    Check("paladin default: listens, a carried flask can remind", t.Listening("UNIT_AURA"), true)
    local card = t.ns.Shared.Settings.pages["AuraBuffs/Settings"].cards.buffs
    local found
    for _, row in ipairs(card.rows) do
        if row.key == "personalBuffs" then found = true end
    end
    Check("paladin: the group lists the other classes", found, true)
end

-- Hunter's Mark: only for a hostile elite target without the mark.
do
    local t = Fixture({ units = { player = "HUNTER" }, known = { [1130] = true, [19506] = true },
        auras = { player = { { 19506, 1700, 1800 } } } })
    t.Login()
    Check("no target", t.Shown(), "")
    Check("listens for target changes", t.Listening("PLAYER_TARGET_CHANGED"), true)
    t.state.target = "elite"
    t.Fire("PLAYER_TARGET_CHANGED")
    t.Advance(0.5)
    Check("elite unmarked", t.Shown(), "spell:1130")
    t.state.auras.target = { { 14323, 100, 120 } }
    t.Fire("UNIT_AURA", "target")
    t.Advance(0.5)
    Check("elite marked", t.Shown(), "")
    t.state.auras.target = {}
    t.state.target = "normal"
    t.Fire("PLAYER_TARGET_CHANGED")
    t.Advance(0.5)
    Check("normal target", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("trueshot missing", t.Shown(), "spell:19506")
end

-- Aspect: any aspect the hunter cast counts, one from another hunter does not, once one is known.
do
    local t = Fixture({ units = { player = "HUNTER" } })
    t.Login()
    Check("no aspect known", t.Shown(), "")
    t.state.known[13163] = true
    t.Fire("SPELLS_CHANGED")
    t.Advance(0.5)
    Check("monkey known, none up", t.Shown(), "spell:13163")
    t.state.known[13165] = true
    t.Fire("SPELLS_CHANGED")
    t.Advance(0.5)
    Check("the best known aspect is the icon", t.Shown(), "spell:13165")
    t.state.auras.player = { { 5118 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("own untimed cheetah counts", t.Shown(), "")
    Check("an untimed aspect arms nothing", t.Pending(), 0)
    t.state.auras.player = { { 13159, nil, nil, "party1" } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("another hunter's pack does not count", t.Shown(), "spell:13165")
    t.state.auras.player = { { 13159, nil, nil, "party1" }, { 13165 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("own hawk beside their pack counts", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    t.state.combat = true
    t.state.auras.player = { { 13165 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("combat: held", t.Shown(), "spell:13165")
    t.state.combat = false
    t.state.secret = true
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("secret auras: held", t.Shown(), "spell:13165")
    t.state.secret = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("after combat, own hawk counts", t.Shown(), "")
    t.state.auras.player = { { 13161, nil, nil, SECRET } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("a secret caster is not read and does not nag", t.Shown(), "")
    t.Set("personalBuffPicks", { aspect = false })
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("aspect picked off", t.Shown(), "")
    local m = Fixture({ units = { player = "MAGE" }, known = { [13165] = true } })
    m.Login()
    Check("another class never gets it", m.Shown(), "")
end

-- Paladin Aura: off until picked; any aura the paladin cast counts, another paladin's does not, and a click
-- casts the aura last seen up at the best rank known.
do
    local t = Fixture({ units = { player = "PALADIN" }, known = { [465] = true, [10290] = true, [7294] = true } })
    t.Login()
    Check("off until picked", t.Shown(), "")
    t.Set("personalBuffPicks", { paladinAura = true })
    Check("picked: the best Devotion Aura known", t.Shown(), "spell:10290")
    t.state.auras.player = { { 7294, nil, nil, "party1" } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("another paladin's aura does not count", t.Shown(), "spell:10290")
    t.state.auras.player = { { 7294 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("own Retribution Aura counts", t.Shown(), "")
    t.state.known[10298] = true
    t.state.auras.player = {}
    t.Fire("SPELLS_CHANGED")
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("dropped: Retribution again, at the best rank known", t.Shown(), "spell:10298")
end

-- Hovering Paladin Aura offers the best known rank of each aura, all seven, as secure spell buttons.
do
    local known = {}
    for _, id in ipairs({ 10293, 10301, 19746, 19896, 19898, 19900, 20218, 465, 7294 }) do known[id] = true end
    local t = Fixture({ units = { player = "PALADIN" }, known = known,
        settings = { personalBuffPicks = { paladinAura = true } } })
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "spells") then cell = f end end
    Check("the aura reminder offers each aura's best rank", table.concat(cell.spells, " "),
        "10293 10301 19746 19896 19898 19900 20218")
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("the menu opens", popup.shown, true)
    local shown = 0
    for _, button in ipairs(popup.buttons) do if button.shown then shown = shown + 1 end end
    Check("one button for each aura", shown, 7)
    Check("a button casts its aura", popup.buttons[7].attributes.type1 .. " "
        .. popup.buttons[7].attributes.spell1, "spell 20218")
end

-- The card lists every class's personal buffs, the player's first and the rest in grey.
do
    local t = Fixture({ page = true, units = { player = "SHAMAN" } })
    local card = t.ns.Shared.Settings.pages["AuraBuffs/Settings"].cards.buffs
    local fields = {}
    for _, row in ipairs(card.rows) do
        if row.key == "personalBuffPicks" then fields[#fields + 1] = row.field end
    end
    Check("shaman picks come first, then every other class", table.concat(fields, " "),
        "imbue shield demonArmor demonicSacrifice firestone spellstone soulstone mageArmor poisons battleShout innerFire shadowform aspect trueshot huntersMark feedPet thorns righteousFury paladinAura")
    local extra
    for _, row in ipairs(card.rows) do
        if row.key == "personalBuffExtra" then extra = row end
    end
    Check("the Spell IDs row is a text box under Personal Buffs", extra and extra.text and extra.why, "Needs Personal Buff Reminders")
    local typed = {}
    for _, row in ipairs(card.rows) do
        if row.label == "Your Spell" then typed[#typed + 1] = row end
    end
    Check("an empty box lists no spells", typed[1].hidden(), true)
    t.Set("personalBuffExtra", "19028 25228, 99999")
    Check("each typed spell has a row, by name and ID", typed[1].note() .. "|" .. typed[3].note() .. "|"
        .. tostring(typed[4].hidden()), "Soul Link (19028)|Unknown spell (99999)|true")
    typed[2].button()
    Check("Remove takes out that spell alone", t.Get("personalBuffExtra"), "19028, 99999")
    typed[1].button()
    typed[1].button()
    Check("removing them all leaves the box empty", t.Get("personalBuffExtra") .. "|" .. tostring(typed[1].hidden()), "|true")
    local byField = {}
    for _, row in ipairs(card.rows) do
        if row.key == "personalBuffPicks" then byField[row.field] = row end
    end
    Check("own class in its colour", byField.imbue.labelColor, t.env.RAID_CLASS_COLORS.SHAMAN)
    Check("another class in grey", byField.demonArmor.labelColor, t.ns.THEME.muted)
    Check("its class named in its colour", byField.demonArmor.note(), "|cWARLOCK|warlock")
    byField.demonArmor.set(false)
    Check("switched off for a class that is not played", byField.demonArmor.get(), false)
    Check("stored by the buff's own key", t.Get("personalBuffPicks").demonArmor, false)
    byField.demonArmor.set(true)
    local intellect
    for _, row in ipairs(card.rows) do
        if row.key == "raidBuffPicks" and row.field == "intellect" then intellect = row end
    end
    Check("another class's raid buff is not grey", intellect.labelColor, nil)
    local shot = card.studio.new(t.ns.Shared.Settings)
    local function Preview(state)
        card.studio.paint(shot, state)
        local out = {}
        for _, cell in ipairs(shot.cells) do
            if cell.shown then out[#out + 1] = cell.icon.texture end
        end
        if shot.personal.shown then out[#out + 1] = "personal:" .. shot.personal.icon.texture end
        return table.concat(out, " ")
    end
    Check("preview in the world", Preview("world"), "personal:spell:16362")
    Check("preview resting", Preview("resting"), "")
    t.Set("personalBuffsWorld", false)
    Check("preview in the world, personal buffs kept out", Preview("world"), "")
    Check("preview in a raid", Preview("raid"),
        "spell:1248406 item:13510 item:13454 item:10306 personal:spell:16362")
    local picks, carried = {}, {}
    for _, row in ipairs(card.rows) do
        if row.key == "consumablePicks" then picks[row.field] = row end
        if row.key == "carriedPicks" then carried[row.field] = row end
    end
    Check("a scroll always needs one carried, so it has no Only If I Carry One row", carried.scroll, nil)
    Check("food keeps its Only If I Carry One row", carried.food ~= nil, true)
    Check("every kind is reminded until switched off", picks.scroll.get(), true)
    picks.scroll.set(false)
    Check("Scroll off is stored by its kind", t.Get("consumablePicks").scroll, false)
    local groups = {}
    for _, row in ipairs(card.rows) do
        if row.key == "groupPicks" then groups[#groups + 1] = row end
    end
    Check("a row for every elixir, scroll and Other Buffs group", #groups,
        #t.ns.BuffReminderData.ELIXIRS + #t.ns.BuffReminderData.SCROLLS + #t.ns.BuffReminderData.OTHER)
    Check("every group is reminded until switched off", groups[1].get(), true)
    groups[1].set(false)
    Check("stored by its group", t.Get("groupPicks")["battle:Agility"], false)
    Check("preview in a raid without the scroll", Preview("raid"),
        "spell:1248406 item:13510 item:13454 personal:spell:16362")
end

-- Only If I Carry One off: food shows with none carried, with the Well Fed icon until a food is eaten.
do
    local t = Fixture({ instance = "raid", settings = { onlyIfCarried = false } })
    t.Login()
    Check("none carried", t.Shown(), "spell:1248406 item:13510 item:13452")
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 5)
    t.Advance(0.5)
    Check("other spell ignored", t.Shown(), "spell:1248406 item:13510 item:13452")
    t.state.bags = {}
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 1249513)
    t.Advance(0.5)
    Check("food eaten, item already gone", t.Shown(), "spell:1249513 item:13510 item:13452")
    t.state.bags = { 13931 }
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast3", 1249513)
    t.Advance(0.5)
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("last food eaten icon", t.Shown(), "item:13931 item:13510 item:13452")
    t.Set("onlyIfCarried", true)
    Check("only carried, nothing carried", t.Shown(), "")
end

-- With nothing carried, nothing shows until Only If I Carry One goes off.
do
    local t = Fixture({ instance = "raid", units = { player = "MAGE" }, settings = { personalBuffs = false } })
    t.Login()
    Check("nothing carried, nothing shown", t.Shown(), "")
    t.Set("onlyIfCarried", false)
    Check("switch off, kinds shown", t.Shown(), "spell:1248406 item:13510 item:13452")
    t.Set("onlyIfCarried", true)
    Check("switch back on, nothing shown", t.Shown(), "")
end

-- Weapon Enhancement Reminder: stone or oil missing on a weapon, off by default.
do
    local t = Fixture({ instance = "raid", units = { player = "MAGE" }, bags = { 20750 },
        weapons = { [16] = false, [17] = false }, shields = { [17] = true } })
    t.Login()
    Check("off by default", t.Shown(), "")
    t.Set("weaponEnhancements", true)
    Check("oil carried, main hand bare, its classic icon", t.Shown(), ICONS .. "inv_potion_104")
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") and f.shown then cell = f end end
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("the hover menu's oil has its classic icon", popup.buttons[1].icon.texture, ICONS .. "inv_potion_104")
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("none carried", t.Shown(), "")
    t.Set("carriedPicks", { weapon = false })
    Check("none carried, weapon kind off: a rough sharpening stone", t.Shown(), ROUGH)
    t.Set("carriedPicks", {})
    t.Set("onlyIfCarried", false)
    Check("none carried, switch off: a rough sharpening stone", t.Shown(), "spell:1248406 item:13510 item:13452 " .. ROUGH)
    t.state.stones[16] = 1800
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("main hand enchanted, shield ignored", t.Shown(), "spell:1248406 item:13510 item:13452")
    t.state.shields[17] = nil
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("off hand weapon bare", t.Shown(), "spell:1248406 item:13510 item:13452 " .. ROUGH)
end

-- Sharpening stones are offered only for sharp weapons and weightstones only for blunt ones: a fist in
-- the main hand no longer holds the reminder up with a sharpening stone it cannot take.
do
    local WEIGHT = ICONS .. "inv_stone_weightstone_01"
    local t = Fixture({ instance = "raid", units = { player = "MAGE" }, bags = { 2862 },
        weapons = { [16] = false, [17] = false }, subclasses = { [1016] = 13, [1017] = 7 },
        settings = { weaponEnhancements = true, personalBuffs = false } })
    t.Login()
    local function Cell()
        for _, f in ipairs(t.frames) do
            if rawget(f, "items") and f.shown and f.weaponSlot then return f end
        end
    end
    Check("fist and sword, a sharpening stone carried: it goes on the sword", Cell().attributes.macrotext1,
        "/use item:2862\n/use 17")
    t.state.stones[17] = 1800
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("sword stoned, nothing carried fits the fist", t.Shown(), "")
    t.state.bags = { 2862, 3239 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    local cell = Cell()
    Check("a weightstone carried goes on the fist", cell.attributes.macrotext1, "/use item:3239\n/use 16")
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    local count = 0
    for _, button in ipairs(popup.buttons) do if button.shown then count = count + 1 end end
    Check("the fist's menu holds the weightstone only", popup.buttons[1].icon.texture .. " x" .. count, WEIGHT .. " x1")
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    t.Set("onlyIfCarried", false)
    Check("none carried, switch off: a rough weightstone for the fist", t.Shown(),
        "spell:1248406 item:13510 item:13452 " .. WEIGHT)
end

-- Icon: Last Used shows the flask, elixir or weapon item used last, and only listens while it is chosen.
do
    local t = Fixture({ instance = "raid", units = { player = "MAGE" }, weapons = { [16] = false },
        itemSpells = { [13511] = 17627, [20749] = 28898 },
        settings = { onlyIfCarried = false, weaponEnhancements = true, personalBuffs = false } })
    t.Login()
    Check("default icons", t.Shown(), "spell:1248406 item:13510 item:13452 " .. ROUGH)
    Check("off-mode listens for the food icon", t.Listening("UNIT_SPELLCAST_SUCCEEDED"), true)
    t.Set("onlyIfCarried", true)
    Check("not listening for casts", t.Listening("UNIT_SPELLCAST_SUCCEEDED"), false)
    t.Set("buffIconMode", "last")
    Check("listening once Last Used is chosen", t.Listening("UNIT_SPELLCAST_SUCCEEDED"), true)
    t.Set("onlyIfCarried", false)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 17627)
    t.Advance(0.5)
    Check("a flask used", t.Shown(), "spell:1248406 item:13511 item:13452 " .. ROUGH)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 28898)
    t.Advance(0.5)
    Check("a weapon oil used, its classic icon", t.Shown(), "spell:1248406 item:13511 item:13452 " .. ICONS .. "inv_potion_105")
    t.Set("buffIconMode", "default")
    Check("Default again", t.Shown(), "spell:1248406 item:13510 item:13452 " .. ROUGH)
    local account = t.ns.AccountSettings()
    account.lastIcons.weapon = "item:20749"
    t.Set("buffIconMode", "last")
    Check("an oil saved by an older version shows its classic icon", t.Shown(),
        "spell:1248406 item:13511 item:13452 " .. ICONS .. "inv_potion_105")
    Check("and is saved as that", account.lastIcons.weapon, ICONS .. "inv_potion_105")
    t.Set("buffIconMode", "default")
    account.lastIcons.weapon = 123456
    t.Set("buffIconMode", "last")
    Check("an old icon of no stone or oil falls back", t.Shown(), "spell:1248406 item:13511 item:13452 " .. ROUGH)
    Check("and is forgotten", account.lastIcons.weapon, nil)
end

-- Last Used with weapon items: the row picks the carried one with that classic icon and uses it, and
-- every weapon icon on the row and in the menu is the classic one.
do
    local WIZARD, BRILLIANT = ICONS .. "inv_potion_104", ICONS .. "inv_potion_105"
    local t = Fixture({ instance = "raid", units = { player = "MAGE" }, bags = { 20750, 20749 }, weapons = { [16] = false },
        settings = { weaponEnhancements = true, personalBuffs = false, buffIconMode = "last" } })
    local account = t.ns.AccountSettings()
    account.lastIcons = { weapon = BRILLIANT }
    t.Login()
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "items") and f.shown then cell = f end end
    Check("Last Used oil shown with its classic icon", t.Shown(), BRILLIANT)
    Check("and clicking it uses that oil", (cell.attributes.macrotext1 or ""):match("^/use (item:%d+)"), "item:20749")
    cell.scripts.OnEnter(cell)
    local popup
    for _, f in ipairs(t.frames) do if rawget(f, "owner") == cell then popup = f end end
    Check("menu oils have classic icons", popup.buttons[1].icon.texture .. " " .. popup.buttons[2].icon.texture,
        WIZARD .. " " .. BRILLIANT)
    t.state.bags = { 20750 }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("Last Used oil gone: the carried one's classic icon", t.Shown(), WIZARD)
    Check("and clicking it uses the carried one", (cell.attributes.macrotext1 or ""):match("^/use (item:%d+)"), "item:20750")
    t.state.bags = { 20750, 20749 }
    t.Set("buffIconMode", "default")
    account.lastIcons.weapon = "item:20749"
    t.Set("buffIconMode", "last")
    Check("an oil saved by an older version picks that oil", t.Shown(), BRILLIANT)
    Check("and clicking it uses that oil too", (cell.attributes.macrotext1 or ""):match("^/use (item:%d+)"), "item:20749")
end

-- The gear reminders moved to QoL (test-gear-reminders.lua): an old profile's switches add nothing to the row.
do
    local t = Fixture({ instance = "party", instanceID = 43, units = { player = "MAGE" },
        worn = { [15] = 273084, [16] = 6256 }, subclasses = { [6256] = 20 },
        settings = { wornReminders = true, fishingPoleReminder = true } })
    t.Login()
    Check("old gear switches: no icons in the buff row", t.Shown(), "")
    Check("and no gear events", t.Listening("PLAYER_EQUIPMENT_CHANGED"), false)
end

-- A poison and a stone sit on a weapon side by side: a rogue gets both reminders, and each clears only its own.
do
    local t = Fixture({ instance = "raid", units = { player = "ROGUE" }, known = { [2842] = true },
        bags = { 2863 }, weapons = { [16] = false, [17] = false }, settings = { weaponEnhancements = true } })
    t.Login()
    Check("rogue with poisons known gets the stone too", t.Shown(), COARSE .. " spell:2842")
    t.state.stones = { [16] = 1800, [17] = 1800 }
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("stones on both: poisons still missing", t.Shown(), "spell:2842")
    t.state.stones = {}
    t.state.weapons = { [16] = 1800, [17] = 1800 }
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("poisons on both: stone still missing", t.Shown(), COARSE)
end

-- A personal buff cast in combat fades its reminder until the row can refresh again.
do
    local t = Fixture({ units = { player = "SHAMAN" }, known = { [325] = true } })
    t.Login()
    Check("Lightning Shield missing", t.Shown(), "spell:325")
    Check("listens for casts with personal buffs on", t.Listening("UNIT_SPELLCAST_SUCCEEDED"), true)
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 403)
    Check("another spell leaves it", t.Faded(), "")
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", SECRET)
    Check("a secret spell leaves it", t.Faded(), "")
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast3", 325)
    Check("casting it in combat fades it", t.Faded(), "spell:325")
    t.state.auras.player = { { 325, 600, 600 } }
    t.Fire("UNIT_AURA", "player")
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("gone once combat ends", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("back at full alpha when it drops", t.Shown() .. "|" .. t.Faded(), "spell:325|")
end

-- A cast in combat that may have gone on someone else fades its reminder only when it is known to be yours: sent at
-- you, or cast from the reminder itself, which casts on you.
local function CellOf(t, texture)
    for _, f in ipairs(t.frames) do
        if rawget(f, "icon") and f.shown and f.icon.texture == texture and rawget(f, "scripts").PostClick then
            return f
        end
    end
end

-- Personal Buff Timers: a class buff that is up stays in the row under the game's own aura display, so one that
-- drops in combat shows again with nothing read; a recast mid-fight does not fade it.
do
    local function Watch(t, texture)
        for _, f in ipairs(t.frames) do
            if f.template == "CustomAuraContainerTemplate" and f.enabled and f.parent.shown
                and f.parent.icon.texture == texture then
                return f
            end
        end
    end
    local function Ids(watch)
        local ids = {}
        for id in pairs(watch.ids) do ids[#ids + 1] = id end
        table.sort(ids)
        return table.concat(ids, ",")
    end
    local function Built(t)
        local n = 0
        for _, f in ipairs(t.frames) do
            if f.template == "CustomAuraContainerTemplate" then n = n + 1 end
        end
        return n
    end
    local t = Fixture({ units = { player = "SHAMAN" }, known = { [325] = true }, settings = { buffGlow = true } })
    t.state.auras.player = { { 325, 500, 600 } }
    t.Login()
    Check("off: Lightning Shield up, nothing shows", t.Shown(), "")
    Check("off: no aura display is built", Built(t), 0)
    t.Set("personalBuffTimers", true)
    Check("on: the shield stays, with its time", t.Shown(), "spell:325(t)")
    local cell = CellOf(t, "spell:325")
    local watch = Watch(t, "spell:325")
    Check("it watches every shield rank", Ids(watch), "324,325,905,945,8134,10431,10432,408510")
    Check("an icon whose buff is up does not glow", t.state.glows[cell] ~= nil, false)
    Check("its click still casts the shield, for after it drops", cell.attributes.spell1, 325)

    local reads = t.state.reads
    t.state.combat = true
    t.state.secret = true
    t.Fire("PLAYER_REGEN_DISABLED")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", SECRET, SECRET)
    t.Advance(0.5)
    Check("secret: no aura read", t.state.reads, reads)
    Check("secret: the row holds and the display stays on", t.Shown() .. "|" .. tostring(watch.enabled),
        "spell:325(t)|true")
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", SECRET)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 325)
    Check("a recast mid-fight leaves it to the display", t.Faded(), "")
    t.state.combat = false
    t.state.secret = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("after combat the shield is missing", t.Shown(), "spell:325")
    Check("and glows, still watched", t.state.glows[cell] ~= nil and Watch(t, "spell:325") ~= nil, true)
    t.Set("personalBuffTimers", false)
    Check("off again: the reminder alone", t.Shown() .. "|" .. tostring(Watch(t, "spell:325") ~= nil),
        "spell:325|false")
end

-- Personal Buff Timers leave toggles out (a click while up would turn them off), and weapon reminders.
do
    local t = Fixture({ units = { player = "HUNTER" }, known = { [13165] = true, [19506] = true },
        settings = { personalBuffTimers = true } })
    t.state.auras.player = { { 13165 }, { 19506 } }
    t.Login()
    Check("an aspect and Trueshot Aura up stay hidden", t.Shown(), "")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("missing, they remind as before", t.Shown(), "spell:13165 spell:19506")

    t = Fixture({ units = { player = "PRIEST" }, known = { [588] = true, [15473] = true },
        settings = { personalBuffTimers = true } })
    t.state.auras.player = { { 588, 500, 600 }, { 15473 } }
    t.Login()
    Check("Shadowform up stays hidden, Inner Fire keeps its icon", t.Shown(), "spell:588(t)")

    t = Fixture({ units = { player = "SHAMAN" }, known = { [8017] = true }, settings = { personalBuffTimers = true } })
    t.state.weapons = { [16] = 1800 }
    t.Login()
    Check("an imbued weapon still hides its reminder", t.Shown(), "")
end

-- Only If I Carry One off for food: a carried buff food is offered and eaten, as with it on.
do
    local t = Fixture({ instance = "raid", bags = { 2679, 13931, 286152 },
        itemSpells = { [286152] = 1319311 }, levels = { [13931] = 25, [286152] = 35 },
        settings = { carriedPicks = { food = false }, personalBuffs = false } })
    t.Login()
    Check("the best buff food carried, plain food skipped", t.Shown(), "item:286152")
    local cell = CellOf(t, "item:286152")
    Check("a click eats it", cell.attributes.item1, "item:286152")
    t.state.bags = { 2679 }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("none left, still not Well Fed", t.Shown(), "spell:1248406")
    t.state.auras.player = { { 1319310, 1800, 3600 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Plated Armorfish's Well Fed counts", t.Shown(), "")
end

do
    local t = Fixture({ units = { player = "DRUID" }, known = { [467] = true } })
    t.Login()
    Check("listens for sent casts with personal buffs on", t.Listening("UNIT_SPELLCAST_SENT"), true)
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 467)
    Check("Thorns may have gone on someone else, so it stays", t.Faded(), "")
    t.Fire("UNIT_SPELLCAST_SENT", "player", "Buddy", "cast2", 467)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 467)
    Check("Thorns sent at someone else leaves it", t.Faded(), "")
    t.Fire("UNIT_SPELLCAST_SENT", "player", SECRET, "cast3", 467)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast3", 467)
    Check("a secret target leaves it", t.Faded(), "")
    t.Fire("UNIT_SPELLCAST_SENT", "player", "Tester", "cast4", 467)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast4", 467)
    Check("Thorns sent at you fades it", t.Faded(), "spell:467")

    t = Fixture({ units = { player = "DRUID" }, known = { [467] = true } })
    t.Login()
    t.state.combat = true
    local thorns = CellOf(t, "spell:467")
    t.Fire("UNIT_SPELLCAST_SENT", "player", SECRET, "cast1", 467)
    t.Advance(0.1)
    thorns.scripts.PostClick(thorns, "LeftButton", false)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 467)
    Check("a click that did not send the cast claims nothing", t.Faded(), "")
    t.Fire("UNIT_SPELLCAST_SENT", "player", SECRET, "cast2", 467)
    thorns.scripts.PostClick(thorns, "LeftButton", false)
    t.Advance(1.5)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 467)
    Check("Thorns cast from its own reminder fades it", t.Faded(), "spell:467")
end

do
    local solo = Fixture({ settings = { raidBuffs = true, personalBuffs = false }, units = { player = "MAGE" },
        known = { [1460] = true } })
    solo.Login()
    Check("solo: Arcane Intellect missing", solo.Shown(), "spell:10157")
    Check("listens for casts with only raid buffs on", solo.Listening("UNIT_SPELLCAST_SUCCEEDED")
        and solo.Listening("UNIT_SPELLCAST_SENT"), true)
    solo.state.combat = true
    solo.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 1460)
    Check("solo: a cast with no known target leaves it", solo.Faded(), "")
    solo.Fire("UNIT_SPELLCAST_SENT", "player", "Tester", "cast2", 1460)
    solo.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 1460)
    Check("solo: cast on yourself fades it", solo.Faded(), "spell:10157")

    local party = Fixture({ settings = { raidBuffs = true, personalBuffs = false }, group = "party",
        units = { player = "MAGE", party1 = "PRIEST", party2 = "DRUID" }, known = { [1460] = true },
        auras = { player = { { 1460 } }, party1 = {}, party2 = {} } })
    party.Login()
    Check("two of three missing", party.Shown(), "spell:10157x2")
    party.state.combat = true
    local cell = CellOf(party, "spell:10157")
    party.Fire("UNIT_SPELLCAST_SENT", "player", "party1", "cast1", 1460)
    cell.scripts.PostClick(cell, "LeftButton", false)
    party.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 1460)
    Check("a cast from the reminder with another still missing leaves it", party.Faded(), "")
    party.state.combat = false
    party.state.auras.party1 = { { 1460 } }
    party.Fire("UNIT_AURA", "party1")
    party.Advance(0.5)
    local one = party.Shown()
    Check("one left missing", one ~= "spell:10157x2" and one:find("^spell:10157") ~= nil, true)
    party.state.combat = true
    cell = CellOf(party, "spell:10157")
    party.Fire("UNIT_SPELLCAST_SENT", "player", "Tester", "cast2", 1460)
    party.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 1460)
    Check("in a group, a cast at you is not at the one missing", party.Faded(), "")
    party.Fire("UNIT_SPELLCAST_SENT", "player", "party2", "cast3", 1460)
    cell.scripts.PostClick(cell, "LeftButton", false)
    party.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast3", 1460)
    Check("the last one missing, cast from the reminder, fades it", party.Faded(), "spell:10157")
end

do
    local t = Fixture({ units = { player = "HUNTER" }, known = { [1130] = true, [19506] = true },
        auras = { player = { { 19506, 1700, 1800 } } }, target = "elite" })
    t.Login()
    Check("elite unmarked", t.Shown(), "spell:1130")
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 1130)
    Check("Hunter's Mark cast in combat fades it", t.Faded(), "spell:1130")
end

-- Hunter's Mark fades when combat starts: the target can change and another hunter can mark it, unread.
do
    local t = Fixture({ units = { player = "HUNTER" }, known = { [1130] = true, [19506] = true }, target = "elite" })
    t.Login()
    Check("elite unmarked, Trueshot missing", t.Shown(), "spell:19506 spell:1130")
    t.state.combat = true
    t.Fire("PLAYER_REGEN_DISABLED")
    Check("combat fades the mark, not Trueshot", t.Faded(), "spell:1130")
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("still unmarked after combat: back", t.Shown() .. "|" .. t.Faded(), "spell:19506 spell:1130|")
    t.state.combat = true
    t.Fire("PLAYER_REGEN_DISABLED")
    t.state.auras.target = { { 14325, 100, 120, "party1" } }
    t.Fire("UNIT_AURA", "target")
    t.state.combat = false
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("another hunter's mark counts after combat", t.Shown(), "spell:19506")
end

-- A weapon reminder fades in combat once every weapon it covers has its enchant.
do
    local t = Fixture({ units = { player = "SHAMAN" }, known = { [8017] = true }, weapons = { [16] = false } })
    t.Login()
    Check("imbue missing", t.Shown(), "spell:8017")
    Check("listens for weapon enchants", t.Listening("WEAPON_ENCHANT_CHANGED"), true)
    t.state.combat = true
    t.Fire("WEAPON_ENCHANT_CHANGED")
    Check("no enchant yet, so it stays", t.Faded(), "")
    t.state.weapons[16] = 1800
    t.Fire("WEAPON_ENCHANT_CHANGED")
    Check("the imbue on the weapon fades it", t.Faded(), "spell:8017")

    local r = Fixture({ units = { player = "ROGUE" }, known = { [2842] = true }, bags = { 6947 },
        weapons = { [16] = false, [17] = false } })
    r.Login()
    local poisons = r.Shown()
    Check("poisons missing", poisons ~= "", true)
    r.state.combat = true
    r.state.weapons[16] = 1800
    r.Fire("UNIT_INVENTORY_CHANGED", "player")
    Check("one hand poisoned leaves it for the other", r.Faded(), "")
    r.state.weapons[17] = 1800
    r.Fire("UNIT_INVENTORY_CHANGED", "player")
    Check("both hands poisoned fades it", r.Faded(), poisons)
end

-- A fishing pole takes no imbue, poison or stone, so it asks for none.
do
    local t = Fixture({ units = { player = "SHAMAN" }, known = { [8017] = true }, weapons = { [16] = false },
        subclasses = { [1016] = 20 } })
    t.Login()
    Check("no imbue asked for a fishing pole", t.Shown(), "")
    t.state.subclasses[1016] = nil
    t.Fire("UNIT_INVENTORY_CHANGED", "player")
    t.Advance(0.5)
    Check("the weapon back asks again", t.Shown(), "spell:8017")

    local r = Fixture({ units = { player = "ROGUE" }, known = { [2842] = true }, weapons = { [16] = false },
        subclasses = { [1016] = 20 } })
    r.Login()
    Check("no poison asked for a fishing pole", r.Shown(), "")

    local m = Fixture({ instance = "raid", units = { player = "MAGE" }, weapons = { [16] = false },
        subclasses = { [1016] = 20 }, settings = { weaponEnhancements = true, onlyIfCarried = false } })
    m.Login()
    Check("no stone asked for a fishing pole", m.Shown():find(ROUGH, 1, true), nil)
end

-- The Elemental Attractor or the Arcane Censer reminds while carried and Magical Awareness is missing, in the
-- world and dungeons only, whatever the consumables' own World switch says. On by default.
do
    local ATTRACTOR, CENSER, AWARENESS = 281371, 275730, 1297774
    local t = Fixture({ units = { player = "WARRIOR" }, bags = { ATTRACTOR }, settings = { personalBuffs = false } })
    t.Login()
    Check("on by default: carried in the world, no Magical Awareness", t.Shown(), "item:" .. ATTRACTOR)
    t.state.auras.player = { { AWARENESS, 7000, 7200 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("Magical Awareness up: nothing", t.Shown(), "")
    t.state.auras.player = { { AWARENESS, 60, 7200 } }
    t.Fire("UNIT_AURA", "player"); t.Advance(0.5)
    Check("under Warn With Minutes Left it reminds again, with its time", t.Shown(), "item:" .. ATTRACTOR .. "(t)")
    t.state.auras.player = {}
    t.Fire("UNIT_AURA", "player")
    t.state.bags = { CENSER }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("the Arcane Censer reminds too", t.Shown(), "item:" .. CENSER)
    Check("listens for dying and coming back", t.Listening("PLAYER_DEAD") and t.Listening("PLAYER_UNGHOST"), true)
    t.state.dead = true
    t.Fire("PLAYER_DEAD"); t.Advance(0.5)
    Check("not while dead or a ghost", t.Shown(), "")
    t.state.dead = false
    t.Fire("PLAYER_UNGHOST"); t.Advance(0.5)
    Check("back after coming back", t.Shown(), "item:" .. CENSER)
    t.state.instance = "party"
    t.Fire("PLAYER_ENTERING_WORLD"); t.Advance(0.5)
    Check("in a dungeon", t.Shown(), "item:" .. CENSER)
    t.state.instance = "raid"
    t.Fire("PLAYER_ENTERING_WORLD"); t.Advance(0.5)
    Check("not in a raid", t.Shown(), "")
    t.state.instance = "pvp"
    t.Fire("PLAYER_ENTERING_WORLD"); t.Advance(0.5)
    Check("not in a battleground", t.Shown(), "")
    t.state.instance = "none"
    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("none carried: nothing", t.Shown(), "")
    t.state.bags = { ATTRACTOR }
    t.Set("elementalAttractor", false)
    Check("switched off: nothing", t.Shown(), "")
end

-- The Sleeping Bag: out in the world, below 60, while you carry it, it is ready and Well-Rested is missing or
-- under 15 minutes. Off by default; never while resting, in an instance, or with the bag on its cooldown.
do
    local BAG, RESTED = 211527, 429959
    local ICON = "item:" .. BAG
    local t = Fixture({ units = { player = "WARRIOR" }, bags = { BAG }, settings = { personalBuffs = false } })
    t.state.level = 30
    t.Login()
    Check("off by default: no bag", t.Shown(), "")
    Check("off: not listening for the bag's cooldown", t.Listening("BAG_UPDATE_COOLDOWN"), false)
    t.Set("sleepingBag", true)
    Check("on: the bag, ready and no Well-Rested", t.Shown(), ICON)
    local cell
    for _, f in ipairs(t.frames) do
        if rawget(f, "icon") and f.shown and f.icon.texture == ICON then cell = f end
    end
    Check("a click uses the bag", cell and cell.attributes.type1 .. " " .. cell.attributes.item1, "item item:" .. BAG)
    Check("and it listens for the bag's cooldown", t.Listening("BAG_UPDATE_COOLDOWN"), true)
    Check("and for reaching level 60", t.Listening("PLAYER_LEVEL_UP"), true)
    Check("and for dying and coming back", t.Listening("PLAYER_DEAD") and t.Listening("PLAYER_ALIVE")
        and t.Listening("PLAYER_UNGHOST"), true)

    local reads = t.state.reads
    t.Fire("BAG_UPDATE_COOLDOWN")
    t.Advance(0.5)
    Check("a global cooldown with the bag ready does not refresh the row", t.state.reads, reads)
    t.state.cooldowns[BAG] = { t.state.now, 3600 }
    t.Fire("BAG_UPDATE_COOLDOWN")
    t.Advance(0.5)
    Check("used: gone while it cools down", t.Shown(), "")
    reads = t.state.reads
    t.Fire("BAG_UPDATE_COOLDOWN")
    t.Advance(0.5)
    Check("with the bag hidden, cooldown events do nothing", t.state.reads, reads)
    t.Advance(3600)
    Check("back once the cooldown ends, with no event", t.Shown(), ICON)

    -- A cooldown started before a PC restart: its start reads 2^32 ms ahead of GetTime().
    t.state.cooldowns[BAG] = { t.state.now + 2 ^ 32 / 1000 - 2800, 3600 }
    t.Fire("BAG_UPDATE_COOLDOWN")
    t.Advance(0.5)
    Check("a cooldown from before a restart hides it", t.Shown(), "")
    t.Advance(801)
    Check("and it is back when that cooldown really ends", t.Shown(), ICON)

    t.state.auras.player = { { RESTED, t.state.now - 1000 + 1800, 7200 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("Well-Rested with 30 minutes left: no bag", t.Shown(), "")
    t.Advance(15 * 60)
    Check("under 15 minutes: the bag again, with the buff's time", t.Shown(), ICON .. "(t)")

    t.state.auras.player = {}
    t.state.cooldowns[BAG] = { t.state.now, 1.5 }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("a global cooldown is not the bag's", t.Shown(), ICON)
    t.state.cooldowns[BAG] = SECRET
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("a secret cooldown shows nothing", t.Shown(), "")
    t.state.cooldowns[BAG] = nil

    t.state.resting = true
    t.Fire("PLAYER_UPDATE_RESTING")
    t.Advance(0.5)
    Check("resting in a town or inn: no bag", t.Shown(), "")
    t.state.resting = false
    t.Fire("PLAYER_UPDATE_RESTING")
    t.Advance(0.5)
    Check("out of town again: the bag", t.Shown(), ICON)

    t.state.instance = "party"
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)
    Check("in a dungeon: no bag", t.Shown(), "")
    t.state.instance = "none"

    t.state.dead = true
    t.Fire("PLAYER_DEAD")
    t.Advance(0.5)
    Check("dead: no bag", t.Shown(), "")
    t.state.dead = false
    t.Fire("PLAYER_ALIVE")
    t.Advance(0.5)
    Check("alive again: the bag", t.Shown(), ICON)

    t.Fire("PLAYER_LEVEL_UP", 60)
    t.Advance(0.5)
    Check("reaching level 60: gone at once", t.Shown(), "")
    t.ns.AuraBuffs.Buffs.NoteLevel(nil)
    t.Fire("PLAYER_ENTERING_WORLD")
    t.Advance(0.5)

    t.state.bags = {}
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("not carried: no bag", t.Shown(), "")
    t.state.bags = { BAG }
    t.Fire("BAG_UPDATE_DELAYED")
    t.Advance(0.5)
    Check("carried again: the bag", t.Shown(), ICON)

    t.state.combat = true
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("in combat the row keeps what it showed", t.Shown(), ICON)
    t.state.combat = false

    t.Set("sleepingBag", false)
    Check("switched off: gone", t.Shown(), "")
end

-- A Juju clicked from the row goes on you, never on a friendly target; a scroll still goes on your target.
do
    local JUJU_POWER, SCROLL = 12451, 10306
    local t = Fixture({ settings = { personalBuffs = false }, instance = "raid", bags = { JUJU_POWER, SCROLL } })
    t.Login()
    Check("the Juju is cast on you", CellOf(t, "item:" .. JUJU_POWER).attributes.unit1, "player")
    Check("the scroll keeps your target", CellOf(t, "item:" .. SCROLL).attributes.unit1, nil)
end

-- Thorns Only on Tank: in a group, Thorns reminds you only of the tanks; solo, of you.
do
    local function Unit(t)
        local cell = CellOf(t, "spell:467")
        return cell and cell.attributes.unit1
    end
    local off = Fixture({ group = "party", units = { player = "DRUID", party1 = "WARRIOR" },
        roles = { party1 = "TANK" }, known = { [467] = true }, auras = { player = {}, party1 = {} } })
    off.Login()
    Check("off: your own Thorns, on you", off.Shown() .. "|" .. tostring(Unit(off)), "spell:467|player")
    Check("off: no role events", off.Listening("PLAYER_ROLES_ASSIGNED"), false)

    local t = Fixture({ settings = { thornsTankOnly = true }, group = "party",
        units = { player = "DRUID", party1 = "WARRIOR", party2 = "MAGE" }, roles = { party1 = "TANK" },
        known = { [467] = true }, auras = { player = {}, party1 = {}, party2 = {} } })
    t.Login()
    Check("the tank lacks it: cast on the tank", t.Shown() .. "|" .. tostring(Unit(t)), "spell:467|party1")
    Check("listens to the group and its roles", t.Listening("UNIT_AURA") and t.Listening("GROUP_ROSTER_UPDATE")
        and t.Listening("PLAYER_ROLES_ASSIGNED"), true)
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SENT", "player", "Tester", "cast1", 467)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 467)
    Check("Thorns sent at you leaves the tank's", t.Faded(), "")
    t.state.combat = false
    t.state.auras.party1 = { { 467, 600, 600, "party2" } }
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("the tank has it, from anyone: nothing, though you lack it", t.Shown(), "")
    t.state.auras.party1 = { { 467, 60, 600 } }
    t.Fire("UNIT_AURA", "party1")
    t.Advance(0.5)
    Check("the tank's about to run out", t.Shown(), "spell:467(t)")
    t.state.roles = {}
    t.Fire("PLAYER_ROLES_ASSIGNED")
    t.Advance(0.5)
    Check("no tank in the group: nothing, though you lack it", t.Shown(), "")
    t.state.roles = { player = "TANK" }
    t.Fire("PLAYER_ROLES_ASSIGNED")
    t.Advance(0.5)
    Check("you are the tank: on you", t.Shown() .. "|" .. tostring(Unit(t)), "spell:467|player")
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SENT", "player", "Tester", "cast2", 467)
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 467)
    Check("the one tank missing it is you: a cast at you fades it", t.Faded(), "spell:467")
    t.state.combat = false

    local solo = Fixture({ settings = { thornsTankOnly = true }, units = { player = "DRUID" },
        known = { [467] = true } })
    solo.Login()
    Check("solo: on you", solo.Shown() .. "|" .. tostring(Unit(solo)), "spell:467|player")
    solo.state.resting = true
    solo.Fire("PLAYER_UPDATE_RESTING")
    solo.Advance(0.5)
    Check("solo and resting: hidden", solo.Shown(), "")

    local raid = Fixture({ settings = { thornsTankOnly = true }, group = "raid",
        units = { player = "DRUID", raid1 = "WARRIOR", raid2 = "PALADIN", raid3 = "MAGE" },
        roles = { raid1 = "TANK" }, mainTanks = { raid2 = true }, known = { [467] = true },
        auras = { player = {}, raid1 = {}, raid2 = {}, raid3 = {} } })
    raid.Login()
    Check("two tanks missing: the count, cast on the first", raid.Shown() .. "|" .. tostring(Unit(raid)),
        "spell:467x2|raid1")
    raid.state.combat = true
    local cell = CellOf(raid, "spell:467")
    raid.Fire("UNIT_SPELLCAST_SENT", "player", "raid1", "cast1", 467)
    cell.scripts.PostClick(cell, "LeftButton", false)
    raid.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 467)
    Check("a click with another tank still missing leaves it", raid.Faded(), "")
    raid.state.combat = false
    raid.state.auras.raid1 = { { 467, 600, 600 } }
    raid.Fire("UNIT_AURA", "raid1")
    raid.Advance(0.5)
    Check("the main tank is left", raid.Shown() .. "|" .. tostring(Unit(raid)), "spell:467|raid2")
    raid.state.combat = true
    cell = CellOf(raid, "spell:467")
    raid.Fire("UNIT_SPELLCAST_SENT", "player", "raid2", "cast2", 467)
    cell.scripts.PostClick(cell, "LeftButton", false)
    raid.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 467)
    Check("a click on the last tank missing it fades it", raid.Faded(), "spell:467")

    local mage = Fixture({ settings = { thornsTankOnly = true }, units = { player = "MAGE" } })
    mage.Login()
    Check("another class: no role events", mage.Listening("PLAYER_ROLES_ASSIGNED"), false)
end

-- Righteous Fury: only with Redoubt learned, or while you are the group's tank.
do
    local PICKED = { personalBuffPicks = { righteousFury = true } }
    local unpicked = Fixture({ units = { player = "PALADIN" }, known = { [25780] = true, [20127] = true } })
    unpicked.Login()
    Check("off until picked", unpicked.Shown(), "")
    Check("off: no role events", unpicked.Listening("PLAYER_ROLES_ASSIGNED"), false)

    local healer = Fixture({ settings = PICKED, group = "party", units = { player = "PALADIN", party1 = "WARRIOR" },
        roles = { player = "HEALER", party1 = "TANK" }, known = { [25780] = true },
        auras = { player = {}, party1 = {} } })
    healer.Login()
    Check("no talent, not the tank: nothing", healer.Shown(), "")
    Check("listens for roles and the group", healer.Listening("PLAYER_ROLES_ASSIGNED")
        and healer.Listening("GROUP_ROSTER_UPDATE"), true)
    healer.state.roles = { player = "TANK" }
    healer.Fire("PLAYER_ROLES_ASSIGNED")
    healer.Advance(0.5)
    Check("given the Tank role: on you", healer.Shown(), "spell:25780")
    healer.state.auras.player = { { 25780, 1700, 1800 } }
    healer.Fire("UNIT_AURA", "player")
    healer.Advance(0.5)
    Check("up: nothing", healer.Shown(), "")
    healer.state.auras.player = {}
    healer.state.roles = {}
    healer.state.mainTanks = { player = true }
    healer.Fire("UNIT_AURA", "player")
    healer.Fire("PLAYER_ROLES_ASSIGNED")
    healer.Advance(0.5)
    Check("a raid main tank counts as the tank", healer.Shown(), "spell:25780")
    healer.state.mainTanks = {}
    healer.Fire("GROUP_ROSTER_UPDATE")
    healer.Advance(0.5)
    Check("no longer the tank: gone", healer.Shown(), "")

    local talented = Fixture({ settings = PICKED, units = { player = "PALADIN" },
        known = { [25780] = true, [20127] = true } })
    talented.Login()
    Check("Redoubt learned, solo: on you", talented.Shown(), "spell:25780")
    talented.Set("personalBuffPicks", { righteousFury = false })
    Check("unpicked: nothing", talented.Shown(), "")
    Check("unpicked: no role events", talented.Listening("PLAYER_ROLES_ASSIGNED"), false)

    local mage = Fixture({ settings = PICKED, units = { player = "MAGE" }, known = { [25780] = true, [20127] = true } })
    mage.Login()
    Check("another class: no role events", mage.Listening("PLAYER_ROLES_ASSIGNED"), false)
end

-- Spell IDs: each typed ID is a personal buff of its own, once its spell is known.
do
    local t = Fixture({ settings = { personalBuffExtra = "19028, 19028 99999" }, units = { player = "WARLOCK" },
        known = { [687] = true, [19028] = true }, auras = { player = { { 687, 1700, 1800 } } } })
    t.Login()
    Check("a known typed spell reminds once; an unknown one does not", t.Shown(), "spell:19028")
    local cell = CellOf(t, "spell:19028")
    Check("a click casts it on you", tostring(cell.attributes.spell1) .. " " .. tostring(cell.attributes.unit1),
        "19028 player")
    t.state.combat = true
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 19028)
    Check("its cast fades it in combat", t.Faded(), "spell:19028")
    t.state.combat = false
    t.state.auras.player = { { 687, 1700, 1800 }, { 25228, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Fire("PLAYER_REGEN_ENABLED")
    t.Advance(0.5)
    Check("a buff of the same name under another ID counts", t.Shown(), "")
    t.Set("personalBuffExtra", "")
    t.state.auras.player = { { 687, 1700, 1800 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("cleared: no reminder", t.Shown(), "")
    local m = Fixture({ settings = { personalBuffExtra = "19028" }, units = { player = "MAGE" } })
    m.Login()
    Check("another class that does not know it: nothing", m.Shown(), "")
end

-- Profession Cooldowns: off by default. While on, a cooldown you know reminds when it is ready, or the hours before
-- that you pick; it is saved per character, so another character's shows too, and only out in the world.
do
    local MOONCLOTH, ARCANITE, STUDY, SHAKER = 18560, 17187, 1225469, 15846
    local TAILORING, LEATHERWORKING, HOUR = 197, 165, 3600
    local t = Fixture({ settings = { personalBuffs = false, elementalAttractor = false },
        professions = { TAILORING }, known = { [MOONCLOTH] = true } })
    t.Login()
    Check("off by default", t.Shown(), "")
    Check("off: no record kept", t.ns.AccountSettings().professionCooldowns, nil)
    t.Set("professionCooldowns", true)
    Check("on: Mooncloth ready", t.Shown(), "spell:" .. MOONCLOTH)
    t.state.spellCooldowns[MOONCLOTH] = { 1000, 4 * HOUR }
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", MOONCLOTH); t.Advance(0.5)
    Check("used: gone", t.Shown(), "")
    t.Set("professionCooldownHours", 5)
    Check("within the hours picked: shown with the time left", t.Shown(), "spell:" .. MOONCLOTH .. "x4h")
    t.Set("professionCooldownHours", 0)
    t.Advance(4 * HOUR)
    Check("ready again when its wake comes", t.Shown(), "spell:" .. MOONCLOTH)
    t.state.known[MOONCLOTH] = nil
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("a recipe seen once is remembered", t.Shown(), "spell:" .. MOONCLOTH)
    t.state.professions = {}
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("professions not read yet: the record is kept", t.ns.AccountSettings().professionCooldowns["Tester-Realm"]
        and t.ns.AccountSettings().professionCooldowns["Tester-Realm"].ready.mooncloth ~= nil, true)
    Check("the record names the character with their surname",
        t.ns.AccountSettings().professionCooldowns["Tester-Realm"].name, "Tester Surname")
    t.state.professions = { TAILORING }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("and shows again once they read", t.Shown(), "spell:" .. MOONCLOTH)
    t.state.professions = { LEATHERWORKING }
    t.Fire("SKILL_LINES_CHANGED"); t.Advance(0.5)
    Check("profession dropped: no reminder", t.Shown(), "")
    Check("and no record", t.ns.AccountSettings().professionCooldowns["Tester-Realm"], nil)

    t.ns.AccountSettings().professionCooldowns["Alt-Realm"] = { name = "Alt",
        ready = { arcanite = t.env.time() + 1.5 * HOUR } }
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("another character's transmute, not ready yet", t.Shown(), "")
    t.Set("professionCooldownHours", 3)
    Check("another character's within the hours", t.Shown(), "spell:" .. ARCANITE .. "x2h")
    local tip
    for _, f in ipairs(t.frames) do if rawget(f, "tip") and f.shown then tip = f.tip end end
    Check("its tooltip names the character", tip and tip:find("Alt", 1, true) ~= nil, true)
    Check("its tooltip gives hours and minutes", tip and tip:find("in 1h 30m", 1, true) ~= nil, true)
    t.Advance(60)
    for _, f in ipairs(t.frames) do if rawget(f, "tip") and f.shown then tip = f.tip end end
    Check("and counts down by the minute", tip and tip:find("in 1h 29m", 1, true) ~= nil, true)
    t.Set("professionCooldownAlts", false)
    Check("Other Characters off", t.Shown(), "")
    t.Set("professionCooldownAlts", true)
    local altCell
    for _, f in ipairs(t.frames) do if rawget(f, "tip") and f.shown then altCell = f end end
    altCell.scripts.PostClick(altCell, "MiddleButton", false); t.Advance(0.5)
    Check("middle-click forgets another character's cooldown", t.Shown(), "")
    Check("and its record", t.ns.AccountSettings().professionCooldowns["Alt-Realm"], nil)
    t.Set("professionCooldownHours", 0)

    t.state.professions = { LEATHERWORKING }
    t.state.bags = { SHAKER }
    t.Fire("SKILL_LINES_CHANGED"); t.Advance(0.5)
    Check("a carried Salt Shaker with Leatherworking", t.Shown(), "item:" .. SHAKER)
    t.state.cooldowns[SHAKER] = { t.state.now, 71 * HOUR }
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 19566); t.Advance(0.5)
    Check("used: gone", t.Shown(), "")
    t.state.professions = { 171 }
    t.state.known[ARCANITE] = true
    t.Fire("SKILL_LINES_CHANGED"); t.Advance(0.5)
    Check("Alchemy: Arcanite ready", t.Shown(), "spell:" .. ARCANITE)
    t.state.spellCooldowns[ARCANITE] = { t.state.now, 47 * HOUR }
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 17559); t.Advance(0.5)
    Check("another transmute starts the shared cooldown", t.Shown(), "")

    t.state.known[STUDY] = true
    t.Fire("SPELLS_CHANGED"); t.Advance(0.5)
    Check("Dedicated Study needs no profession", t.Shown(), "spell:" .. STUDY)
    local cell
    for _, f in ipairs(t.frames) do if rawget(f, "tip") and f.shown then cell = f end end
    Check("and a click casts it", cell and cell.attributes.spell1, STUDY)
    t.state.known[STUDY] = nil
    t.Fire("SPELLS_CHANGED"); t.Advance(0.5)
    Check("unlearned: gone", t.Shown(), "")
    Check("and its record", t.ns.AccountSettings().professionCooldowns["Tester-Realm"].ready.dedicatedStudy, nil)
    t.state.known[STUDY] = true
    t.Fire("SPELLS_CHANGED"); t.Advance(0.5)
    Check("relearned: back", t.Shown(), "spell:" .. STUDY)
    t.state.instance = "party"
    t.Fire("PLAYER_ENTERING_WORLD"); t.Advance(0.5)
    Check("not in a dungeon", t.Shown(), "")
end

-- A recipe's cooldown can read 0 from the spell API: the cast saves when it is ready, and the open profession
-- window's recipe cooldown corrects it.
do
    local MOONCLOTH, TAILORING, HOUR = 18560, 197, 3600
    local t = Fixture({ settings = { personalBuffs = false, elementalAttractor = false, professionCooldowns = true },
        professions = { TAILORING }, known = { [MOONCLOTH] = true } })
    t.Login()
    Check("Mooncloth ready", t.Shown(), "spell:" .. MOONCLOTH)
    local castAt = t.env.time()
    t.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", MOONCLOTH); t.Advance(0.5)
    Check("used while the spell cooldown reads 0: gone", t.Shown(), "")
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("and stays gone on the next refresh", t.Shown(), "")
    Check("saved as ready in 95 hours", t.ns.AccountSettings().professionCooldowns["Tester-Realm"].ready.mooncloth,
        castAt + 95 * HOUR)
    t.Advance(95 * HOUR)
    Check("ready again when the saved time comes", t.Shown(), "spell:" .. MOONCLOTH)

    t.state.tradeSkill = { profession = TAILORING, learned = { [MOONCLOTH] = true },
        cooldowns = { [MOONCLOTH] = 10 * HOUR } }
    t.Fire("TRADE_SKILL_LIST_UPDATE"); t.Advance(0.5)
    Check("the open window's recipe cooldown hides it", t.Shown(), "")
    t.state.tradeSkill = nil
    t.Fire("BAG_UPDATE_DELAYED"); t.Advance(0.5)
    Check("and keeps it hidden once closed", t.Shown(), "")
    t.state.tradeSkill = { profession = TAILORING, learned = { [MOONCLOTH] = true }, cooldowns = {} }
    t.Fire("TRADE_SKILL_LIST_UPDATE"); t.Advance(0.5)
    Check("the window saying it is ready shows it", t.Shown(), "spell:" .. MOONCLOTH)
    t.state.tradeSkill = { profession = 171, learned = {}, cooldowns = {} }
    t.ns.AccountSettings().professionCooldowns["Tester-Realm"].ready.mooncloth = t.env.time() + HOUR
    t.Fire("TRADE_SKILL_LIST_UPDATE"); t.Advance(0.5)
    Check("another profession's window leaves the saved time alone", t.Shown(), "")
    local listed = {}
    t.ns.AuraBuffs.Buffs.EachProfessionCooldown(function(_, left) listed[#listed + 1] = left end)
    Check("the Top Bar's list reads the saved time", #listed == 1 and listed[1] > 0 and listed[1] <= HOUR, true)
end

-- Consumables on Their Own Row: off, one row; on, consumables on a second row below or, growing up, above.
do
    local t = Fixture({ settings = { raidBuffs = true }, instance = "raid", bags = { 13931, 13510 },
        group = "party", units = { player = "MAGE", party1 = "WARRIOR", party2 = "PRIEST" },
        known = { [1460] = true, [7302] = true }, auras = { player = {}, party1 = {}, party2 = {} } })
    local function Layout()
        local root
        for _, f in ipairs(t.frames) do if rawget(f, "mover") then root = f end end
        local out = {}
        for _, f in ipairs(t.frames) do
            if rawget(f, "icon") and rawget(f, "count") and f.shown and f.parent == root then
                out[#out + 1] = ("%s@%d,%d"):format(f.icon.texture, f.x, f.y)
            end
        end
        return table.concat(out, " ") .. (" = %dx%d"):format(root.width, root.height)
    end
    t.Login()
    Check("off: one row", Layout(), "item:13931@0,0 item:13510@40,0 spell:7302@80,0 spell:10157@120,0 = 156x36")
    t.Set("consumablesRow", true)
    Check("on: consumables on a second row below",
        Layout(), "item:13931@0,-40 item:13510@40,-40 spell:7302@0,0 spell:10157@40,0 = 76x76")
    t.Set("consumablesRowUp", true)
    Check("growing up: consumables above",
        Layout(), "item:13931@0,0 item:13510@40,0 spell:7302@0,-40 spell:10157@40,-40 = 76x76")
    t.state.auras.player = { { 1249520, 1800, 3600 }, { 17628, 3600, 3600 } }
    t.Fire("UNIT_AURA", "player")
    t.Advance(0.5)
    Check("no consumables missing: the buffs stay on their line", Layout(), "spell:7302@0,-40 spell:10157@40,-40 = 76x76")
    t.Set("consumablesRow", false)
    Check("off again: one row", Layout(), "spell:7302@0,0 spell:10157@40,0 = 76x36")
    t.Set("consumablesRow", true)
    t.Set("consumablesRowUp", false)
    t.ns.ShowUnlockMode()
    Check("the HUD Editor preview splits too", Layout(), "spell:1248406@0,-40 item:13510@40,-40 item:13454@80,-40 "
        .. "item:10306@120,-40 spell:10157@60,0 = 156x76")
    t.ns.HideUnlockMode()
    local p = Fixture({ page = true, settings = { consumablesRow = true }, units = { player = "MAGE" },
        known = { [1460] = true } })
    local card = p.ns.Shared.Settings.pages["AuraBuffs/Settings"].cards.buffs
    local shot = card.studio.new(p.ns.Shared.Settings)
    card.studio.paint(shot, "raid")
    Check("the card's preview puts a consumable on the second row", shot.cells[1].y, -40)
    Check("and its personal buff on the first", shot.personal.y, 0)
    Check("two rows tall", shot.row.height, 76)
end

if failures > 0 then
    print(failures .. " failure(s)")
    os.exit(1)
end
print("test-buff-reminders: all passed")
