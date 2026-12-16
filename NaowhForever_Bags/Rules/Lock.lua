-- Lock.lua: items you lock so they are never sold, junked, moved by Sort or offered for deletion, on every character (Bags.Lock).
local ns = _G.NaowhForever

local B = ns.Bags

local KEY = "bagsLocked"

local listeners = {}

local Lock = {}
B.Lock = Lock

local function List(create)
    local account = ns.AccountSettings()
    if create and type(account[KEY]) ~= "table" then account[KEY] = {} end
    return account[KEY]
end

function Lock.Is(id)
    local list = List()
    return id ~= nil and list ~= nil and list[id] == true
end

function Lock.Set(id, on)
    List(true)[id] = on or nil
    for i = 1, #listeners do listeners[i](id) end
    if ns.ScrapMarker then ns.ScrapMarker.Refresh() end
end

function Lock.Toggle(id)
    Lock.Set(id, not Lock.Is(id))
end

function Lock.OnChange(fn)
    listeners[#listeners + 1] = fn
end

ns.ItemLocked = Lock.Is
