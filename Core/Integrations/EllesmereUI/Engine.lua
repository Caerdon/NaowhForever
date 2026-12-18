-- Engine.lua: finds EllesmereUI's color settings, writes the palette into them and gives them back.
local ns = _G.NaowhForever
local E = ns.EUI

local abs, floor = math.abs, math.floor
local format = string.format
local tsort = table.sort

local UNSET = "unset"
local SPLIT_SUFFIX = "[RGB]"
local DEFAULT_PROFILE = "Default"
local RECORD_TABLES = { "applied", "backup", "switched" }
local ACCOUNT_PREFIX = "account."
local NEAR = 0.002
local OPAQUE_NEAR = 0.005
local OPAQUE = 1
local PERCENT = 100
local MOVED_DIVISOR = 2
local BYTE_MAX = 255
local ROUND = 0.5

E.MANUAL, E.LOGIN, E.PROFILE = "manual", "login", "profile"

local parsed = {}
local writing
local scopes = {}
for _, scope in ipairs(E.SCOPES) do scopes[scope.key] = scope end

local function Byte(x)
    x = floor((x or 0) * BYTE_MAX + ROUND)
    if x < 0 then return 0 elseif x > BYTE_MAX then return BYTE_MAX end
    return x
end

local function Describe(r, g, b, a)
    local text = format("#%02X%02X%02X", Byte(r), Byte(g), Byte(b))
    if a ~= nil and abs(a - OPAQUE) > OPAQUE_NEAR then text = text .. format("@%d%%", floor(a * PERCENT + ROUND)) end
    return text
end

local function ParsePath(path)
    local cached = parsed[path]
    if cached ~= nil then return cached or nil end
    local seg = {}
    for part in path:gmatch("[^%.]+") do seg[#seg + 1] = part end
    local scope, folder, first = seg[1], nil, 2
    if scope == "addons" then folder, first = seg[2], 3 end
    local result = false
    if scope and first <= #seg and (scope ~= "addons" or folder) then
        local keys = {}
        for i = first, #seg do keys[#keys + 1] = seg[i] end
        local stem = keys[#keys]:match("^(.-)%[RGB%]$")
        if stem then keys[#keys] = stem end
        result = { scope = scope, folder = folder, keys = keys, split = stem ~= nil }
    end
    parsed[path] = result
    return result or nil
end

local function Child(t, key)
    local v = t[key]
    if v == nil then
        local n = tonumber(key)
        if n ~= nil then v = t[n] end
    end
    return v
end

local function ActiveProfile()
    local db = _G.EllesmereUIDB
    return type(db) == "table" and db.activeProfile or DEFAULT_PROFILE
end

local function ScopeRoot(p)
    local db = _G.EllesmereUIDB
    if type(db) ~= "table" then return nil end
    if p.scope == "account" then return db end
    local profiles = db.profiles
    local prof = type(profiles) == "table" and profiles[writing or ActiveProfile()]
    if type(prof) ~= "table" then return nil end
    if p.scope == "profile" then return prof end
    if p.scope == "addons" then
        local addons = prof.addons
        local mod = type(addons) == "table" and addons[p.folder]
        if type(mod) == "table" then return mod end
    end
    return nil
end

local function Parent(p)
    local node = ScopeRoot(p)
    if not node then return nil end
    local keys = p.keys
    for i = 1, #keys - 1 do
        node = Child(node, keys[i])
        if type(node) ~= "table" then return nil end
    end
    return node
end

local function Near(x, y)
    return type(x) == "number" and type(y) == "number" and abs(x - y) < NEAR
end

local function SetColor(p, r, g, b, a, strict)
    local parent = Parent(p)
    if not parent then return "skip" end
    local last = p.keys[#p.keys]
    local c, oldR, oldG, oldB, oldA, existed
    if p.split then
        oldR, oldG, oldB, oldA = parent[last .. "R"], parent[last .. "G"], parent[last .. "B"], parent[last .. "A"]
        existed = oldR ~= nil or oldG ~= nil or oldB ~= nil or oldA ~= nil
    else
        c = Child(parent, last)
        if c ~= nil and type(c) ~= "table" then return "skip" end
        if c then oldR, oldG, oldB, oldA = c.r, c.g, c.b, c.a end
        existed = c ~= nil
    end
    if strict and not existed then return "absent" end
    if Near(oldR, r) and Near(oldG, g) and Near(oldB, b) and (a == nil or Near(a, oldA == nil and OPAQUE or oldA)) then
        return "same", oldR, oldG, oldB, oldA, existed
    end
    if p.split then
        parent[last .. "R"], parent[last .. "G"], parent[last .. "B"] = r, g, b
        if a ~= nil then parent[last .. "A"] = a end
    elseif c then
        c.r, c.g, c.b = r, g, b
        if a ~= nil then c.a = a end
    else
        parent[last] = { r = r, g = g, b = b, a = a }
    end
    return "changed", oldR, oldG, oldB, oldA, existed
end

local function GetColor(p)
    local parent = Parent(p)
    if not parent then return nil end
    local last = p.keys[#p.keys]
    if p.split then
        return parent[last .. "R"], parent[last .. "G"], parent[last .. "B"], parent[last .. "A"]
    end
    local c = Child(parent, last)
    if type(c) == "table" then return c.r, c.g, c.b, c.a end
    return nil
end

local function RemoveColor(p)
    local parent = Parent(p)
    if not parent then return false end
    local last = p.keys[#p.keys]
    if p.split then
        local had = parent[last .. "R"] ~= nil
        parent[last .. "R"], parent[last .. "G"], parent[last .. "B"], parent[last .. "A"] = nil, nil, nil, nil
        return had
    end
    local had = parent[last] ~= nil
    parent[last] = nil
    return had
end

local function SetScalar(p, want, strict)
    local parent = Parent(p)
    if not parent then return "skip" end
    local last = p.keys[#p.keys]
    local old = parent[last]
    if old ~= nil and type(old) ~= type(want) then return "skip" end
    if strict and old == nil then return "absent" end
    if old == want then return "same", old end
    parent[last] = want
    return "changed", old
end

local function HasWildcard(path)
    return path:find("*", 1, true) ~= nil
end

local function Expand(path)
    if not HasWildcard(path) then return { path } end
    local out = {}
    local p = ParsePath(path)
    local root = p and ScopeRoot(p)
    if not root then return out end
    local keys, suffix = p.keys, p.split and SPLIT_SUFFIX or ""
    local function Walk(tbl, i, acc)
        if i == #keys then
            out[#out + 1] = acc .. "." .. keys[i] .. suffix
            return
        end
        if keys[i] == "*" then
            local names = {}
            for k, v in pairs(tbl) do
                if type(v) == "table" then names[#names + 1] = tostring(k) end
            end
            tsort(names)
            for _, name in ipairs(names) do
                local child = Child(tbl, name)
                if type(child) == "table" then Walk(child, i + 1, acc .. "." .. name) end
            end
        else
            local child = Child(tbl, keys[i])
            if type(child) == "table" then Walk(child, i + 1, acc .. "." .. keys[i]) end
        end
    end
    Walk(root, 1, p.scope .. (p.folder and ("." .. p.folder) or ""))
    return out
end

local function SortedKeys(map)
    local keys = {}
    for path in pairs(map) do keys[#keys + 1] = path end
    tsort(keys)
    return keys
end

local function Resolve(entry, colors)
    local role, alpha = entry, nil
    if type(entry) == "table" then role, alpha = entry[1], entry[2] end
    local c = colors[role]
    if not c then return nil end
    return c[1], c[2], c[3], alpha
end

local function IsAccount(path)
    return path:find(ACCOUNT_PREFIX, 1, true) == 1
end

local function Excluded(path, scope)
    for _, pattern in ipairs(scope.skip) do
        if path:find(pattern) then return true end
    end
    if scope.only then
        for _, pattern in ipairs(scope.only) do
            if path:find(pattern) then return false end
        end
        return true
    end
    return false
end

local function Effective(scope)
    local map = {}
    local function Put(path, entry)
        if Excluded(path, scope) then return end
        local created = type(entry) == "table" and entry.create
        local strict = HasWildcard(path) and not created
        for _, concrete in ipairs(Expand(path)) do map[concrete] = { entry = entry, strict = strict } end
    end
    for path, entry in pairs(E.COLORS) do Put(path, entry) end
    for _, group in ipairs(E.GROUPS) do
        for path, entry in pairs(group.colors) do Put(path, entry) end
    end
    if E.Gradient() then
        for path, entry in pairs(E.GRADIENT.colors) do Put(path, entry) end
    end
    if E.RichWindows() then
        for path, entry in pairs(E.RICH_WINDOWS.colors) do Put(path, entry) end
    end
    return map
end

local function Scalars(scope)
    local map = {}
    local function Put(path, value)
        if Excluded(path, scope) then return end
        local strict = HasWildcard(path)
        for _, concrete in ipairs(Expand(path)) do map[concrete] = { value = value, strict = strict } end
    end
    for path, value in pairs(E.SWITCHES) do Put(path, value) end
    for _, group in ipairs(E.GROUPS) do
        for path, value in pairs(group.switches or {}) do Put(path, value) end
    end
    if E.Gradient() then
        for path, value in pairs(E.GRADIENT.switches) do Put(path, value) end
    end
    return map
end

local function Store()
    local account = ns.AccountSettings()
    local store = account.euiPaletteState
    if type(store) ~= "table" then
        store = {}
        account.euiPaletteState = store
    end
    if type(store.profiles) ~= "table" then store.profiles = {} end
    return store
end

local function Fill(rec)
    for _, key in ipairs(RECORD_TABLES) do
        if type(rec[key]) ~= "table" then rec[key] = {} end
    end
    return rec
end

local function Record(prof)
    local profiles = Store().profiles
    local rec = profiles[prof]
    if type(rec) ~= "table" then
        rec = {}
        profiles[prof] = rec
    end
    return Fill(rec)
end

local function SharedRecord()
    local store = Store()
    if type(store.shared) ~= "table" then store.shared = {} end
    return Fill(store.shared)
end

local function Split(map)
    local own, shared = {}, {}
    for path, item in pairs(map) do
        if IsAccount(path) then shared[path] = item else own[path] = item end
    end
    return own, shared
end

local function Replaced(rec, map)
    local compared, moved = 0, 0
    for path in pairs(map) do
        local last = rec.applied[path]
        local p = last and ParsePath(path)
        if p then
            compared = compared + 1
            local r, g, b, a = GetColor(p)
            if r and Describe(r, g, b, a) ~= last then moved = moved + 1 end
        end
    end
    return moved > floor(compared / MOVED_DIVISOR)
end

local function WriteColors(rec, map, colors, result)
    for _, path in ipairs(SortedKeys(map)) do
        local item = map[path]
        local p = ParsePath(path)
        local r, g, b, a = Resolve(item.entry, colors)
        if not (p and r) then
            result.skipped = result.skipped + 1
        else
            local status, oldR, oldG, oldB, oldA, existed = SetColor(p, r, g, b, a, item.strict)
            if status == "skip" then
                result.skipped = result.skipped + 1
            elseif status ~= "absent" then
                if status == "changed" then
                    result.changed = result.changed + 1
                    if rec.backup[path] == nil then rec.backup[path] = existed and { oldR, oldG, oldB, oldA } or false end
                end
                rec.applied[path] = Describe(r, g, b, a ~= nil and a or oldA)
            end
        end
    end
end

local function WriteSwitches(rec, map, result)
    for _, path in ipairs(SortedKeys(map)) do
        local p = ParsePath(path)
        local status, old
        if p then status, old = SetScalar(p, map[path].value, map[path].strict) end
        if status == "skip" then
            result.skipped = result.skipped + 1
        elseif status == "changed" then
            result.changed = result.changed + 1
            if rec.switched[path] == nil then rec.switched[path] = (old == nil) and UNSET or old end
        end
    end
end

function E.PaletteKey()
    local store = ns.AccountSettings().euiPaletteState
    local key = type(store) == "table" and store.palette
    if type(key) == "string" and E.Theme(key) then return key end
    return E.CURRENT_KEY
end

function E.SetPalette(key)
    if not E.Theme(key) then return false end
    Store().palette = key
    return true
end

function E.ScopeKey()
    local store = ns.AccountSettings().euiPaletteState
    local key = type(store) == "table" and store.scope
    if type(key) == "string" and scopes[key] then return key end
    return E.DEFAULT_SCOPE
end

function E.SetScope(key)
    if not scopes[key] then return false end
    Store().scope = key
    return true
end

function E.ScopeChoices()
    local values, order = {}, {}
    for _, scope in ipairs(E.SCOPES) do
        values[scope.key] = scope.name
        order[#order + 1] = scope.key
    end
    return values, order
end

function E.ScopeText()
    return scopes[E.ScopeKey()].text
end

local function Flag(key)
    local store = ns.AccountSettings().euiPaletteState
    return type(store) == "table" and store[key] == true
end

local function SetFlag(key, on)
    Store()[key] = on == true or nil
end

function E.Gradient() return Flag("gradient") end

function E.SetGradient(on) SetFlag("gradient", on) end

function E.RichWindows() return Flag("richWindows") end

function E.SetRichWindows(on) SetFlag("richWindows", on) end

local function ClearAlpha(p)
    local parent = Parent(p)
    if not parent then return false end
    local last = p.keys[#p.keys]
    if p.split then
        local had = parent[last .. "A"] ~= nil
        parent[last .. "A"] = nil
        return had
    end
    local c = Child(parent, last)
    if type(c) ~= "table" or c.a == nil then return false end
    c.a = nil
    return true
end

local function PutBackColors(backup)
    local count = 0
    for path, old in pairs(backup) do
        local p = ParsePath(path)
        if p and old == false then
            if RemoveColor(p) then count = count + 1 end
        elseif p then
            local changed = SetColor(p, old[1], old[2], old[3], old[4]) == "changed"
            if old[4] == nil and ClearAlpha(p) then changed = true end
            if changed then count = count + 1 end
        end
    end
    return count
end

local function PutBackSwitches(switched)
    local count = 0
    for path, old in pairs(switched) do
        local p = ParsePath(path)
        local parent = p and Parent(p)
        if parent then
            local last = p.keys[#p.keys]
            local target
            if old ~= UNSET then target = old end
            if parent[last] ~= target then
                parent[last] = target
                count = count + 1
            end
        end
    end
    return count
end

local function Release(rec, map, switches)
    local colors, scalars = {}, {}
    for path, old in pairs(rec.backup) do
        if not map[path] then colors[path] = old end
    end
    for path, old in pairs(rec.switched) do
        if not switches[path] then scalars[path] = old end
    end
    local count = PutBackColors(colors) + PutBackSwitches(scalars)
    for path in pairs(colors) do rec.backup[path] = nil end
    for path in pairs(scalars) do rec.switched[path] = nil end
    for path in pairs(rec.applied) do
        if not map[path] then rec.applied[path] = nil end
    end
    return count
end

function E.Apply(mode)
    local colors = E.Colors(E.PaletteKey())
    if not colors or type(_G.EllesmereUIDB) ~= "table" then return nil end
    local rec, shared = Record(ActiveProfile()), SharedRecord()
    local scope = scopes[E.ScopeKey()]
    local map, switches = Effective(scope), Scalars(scope)
    local ownMap, accountMap = Split(map)
    local ownSwitches, accountSwitches = Split(switches)
    if mode ~= E.MANUAL and Replaced(rec, ownMap) then rec.backup, rec.switched = {}, {} end
    local result = { changed = 0, skipped = 0, total = 0 }
    result.changed = Release(rec, ownMap, ownSwitches) + Release(shared, accountMap, accountSwitches)
    WriteColors(rec, ownMap, colors, result)
    WriteColors(shared, accountMap, colors, result)
    WriteSwitches(rec, ownSwitches, result)
    WriteSwitches(shared, accountSwitches, result)
    result.total = #SortedKeys(map) + #SortedKeys(switches)
    return result
end

function E.Restore()
    local store = ns.AccountSettings().euiPaletteState
    if type(store) ~= "table" or type(_G.EllesmereUIDB) ~= "table" then return 0 end
    local count = 0
    if type(store.profiles) == "table" then
        for prof, rec in pairs(store.profiles) do
            if type(rec) == "table" then
                writing = prof
                count = count + PutBackColors(rec.backup or {}) + PutBackSwitches(rec.switched or {})
                writing = nil
            end
        end
        store.profiles = {}
    end
    local shared = store.shared
    if type(shared) == "table" then
        count = count + PutBackColors(shared.backup or {}) + PutBackSwitches(shared.switched or {})
        store.shared = nil
    end
    return count
end
