-- Search.lua: the item search language, parsed once into a test an item's facts pass or fail (Shared.Search).
local ns = _G.NaowhForever

local OR, AND, NOT = "|", "&", "!"
local ESCAPED_OR = "||"
local COMPARE = "^(%a+)%s*([<>=]=?)%s*(%d+)$"
local QUALITY = {
    poor = 0, grey = 0, gray = 0, common = 1, white = 1, uncommon = 2, green = 2, rare = 3, blue = 3,
    epic = 4, purple = 4, legendary = 5, orange = 5,
}
local FLAGS = {
    boe = "boe", soulbound = "bound", bound = "bound", quest = "quest", junk = "junk", new = "new",
    gear = "gear", equipment = "gear", locked = "locked", bis = "bis", tool = "tool", tools = "tool",
}
local NUMBERS = { ilvl = "ilvl", level = "level", lvl = "level", count = "count" }
local COMPARERS = {
    [">"] = function(a, b) return a > b end, ["<"] = function(a, b) return a < b end,
    ["="] = function(a, b) return a == b end, ["=="] = function(a, b) return a == b end,
    [">="] = function(a, b) return a >= b end, ["<="] = function(a, b) return a <= b end,
}
local TEXT_FIELDS = { "name", "type", "subtype", "slot", "category", "set" }

local cache = {}

local function Trim(text)
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function Words(text)
    local out = {}
    for word in text:gmatch("%S+") do out[#out + 1] = word end
    return out
end

local function Term(word)
    local negate = false
    while word:sub(1, 1) == NOT do
        negate, word = not negate, word:sub(2)
    end
    local test
    local key, op, value = word:match(COMPARE)
    if key and NUMBERS[key] and COMPARERS[op] then
        local field, compare, n = NUMBERS[key], COMPARERS[op], tonumber(value)
        test = function(f) return f[field] ~= nil and compare(f[field], n) end
    elseif QUALITY[word] then
        local q = QUALITY[word]
        test = function(f) return f.quality == q end
    elseif FLAGS[word] then
        local field = FLAGS[word]
        test = function(f) return f[field] == true end
    elseif word == "" then
        test = function() return true end
    else
        test = function(f)
            for i = 1, #TEXT_FIELDS do
                local v = f[TEXT_FIELDS[i]]
                if v and v:find(word, 1, true) then return true end
            end
            return false
        end
    end
    if negate then
        local inner = test
        test = function(f) return not inner(f) end
    end
    return test
end

local function Group(text)
    local tests = {}
    for part in (text .. AND):gmatch("(.-)" .. AND) do
        for _, word in ipairs(Words(Trim(part))) do tests[#tests + 1] = Term(word) end
    end
    return function(f)
        for i = 1, #tests do
            if not tests[i](f) then return false end
        end
        return true
    end
end

local function Parse(text)
    local groups = {}
    for part in (text .. OR):gmatch("(.-)%" .. OR) do
        if Trim(part) ~= "" then groups[#groups + 1] = Group(part) end
    end
    return function(f)
        for i = 1, #groups do
            if groups[i](f) then return true end
        end
        return false
    end
end

local Search = {}
ns.Shared.Search = Search

function Search.Matcher(text)
    text = Trim((text or ""):lower():gsub(ESCAPED_OR, OR))
    if text == "" then return nil end
    local matcher = cache[text]
    if not matcher then
        matcher = Parse(text)
        cache[text] = matcher
    end
    return matcher
end
