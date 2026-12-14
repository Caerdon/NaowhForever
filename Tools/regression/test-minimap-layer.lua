-- Run with Lua 5.1 from the repository root: the shared minimap layer (Parts.MinimapLayer). A spot the game marks
-- itself is left to the game while you are near it, and gets its pin back once you are not; spots without that
-- rule keep their pins at any distance. Standing still moves no pin.
local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"):gsub("\r\n", "\n"); f:close()
    return s
end

local checks = 0
local function Check(ok, label) assert(ok, label); checks = checks + 1 end

local SIZE = 1000
local player = { x = 0.5, y = 0.5 }
local function Frame()
    local f = { shown = false }
    function f:SetScript() end
    function f:RegisterEvent() end
    function f:UnregisterEvent() end
    function f:ClearAllPoints() end
    function f:SetPoint() self.placed = (self.placed or 0) + 1 end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    return f
end

local Parts = {}
local env = setmetatable({
    _G = { NaowhForever = { Shared = { Parts = Parts } } },
    CreateFrame = Frame,
    CreateVector2D = function(x, y) return { x = x, y = y } end,
    C_Map = {
        GetWorldPosFromMapPos = function(_, v)
            return 0, { GetXY = function() return v.x * SIZE, v.y * SIZE end }
        end,
        GetMapWorldSize = function() return SIZE, SIZE end,
    },
    C_Minimap = { GetViewRadius = function() return 300 end },
    C_CVar = { GetCVarBool = function() return false end },
    UnitPosition = function() return player.x * SIZE, player.y * SIZE, 0, 0 end,
    GetPlayerFacing = function() return 0 end,
    IsPlayerMoving = function() return false end,
    Minimap = { GetWidth = function() return 140 end, GetHeight = function() return 140 end },
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
}, { __index = _G })
env._G = setmetatable(env._G, { __index = env })
local chunk = assert(loadstring(Read("Shared/UI/MinimapPins.lua")))
setfenv(chunk, env)
chunk()

-- One spot 50 yards east of you, one 150 yards east.
local spots = { { x = 0.55, y = 0.5 }, { x = 0.65, y = 0.5 } }
local function XY(list, i) return list[i].x, list[i].y end
local function Shown(layer)
    local n = 0
    for _, pin in ipairs(layer.pins) do if pin.shown then n = n + 1 end end
    return n
end

local plain = Parts.MinimapLayer({ max = 10, new = Frame, paint = function() end, xy = XY })
plain:Set(1, spots, #spots)
Check(Shown(plain) == 2, "a layer without game marks pins every spot in view")

local marks = Parts.MinimapLayer({ max = 10, new = Frame, paint = function() end, xy = XY,
    gameMarks = function() return true end })
marks:Set(1, spots, #spots)
Check(Shown(marks) == 1 and marks.pins[1].spot == 2, "a spot the game marks is left to it while you are near it")

player.x = 0.4
marks.at = nil
marks:Place()
Check(Shown(marks) == 2, "and pinned again once you are further than the game marks it")

player.x = 0.5
local some = Parts.MinimapLayer({ max = 10, new = Frame, paint = function() end, xy = XY,
    gameMarks = function() return false end })
some:Set(1, spots, #spots)
Check(Shown(some) == 2, "a near spot the game does not mark keeps its pin")

local placed = some.pins[1].placed
some:Place()
Check(some.pins[1].placed == placed, "standing still moves no pin")
some:Repaint()
Check(some.pins[1].placed == placed + 1, "a repaint places the pins again")
player.y = 0.49
some:Place()
Check(some.pins[1].placed == placed + 2 and Shown(some) == 2, "a step moves them")

print(("test-minimap-layer: %d checks passed"):format(checks))
