-- Dock.lua: Bag Space sits against the bag window while it is open, and goes back to its own spot when it closes (Bags.Dock).
local ns = _G.NaowhForever

local B = ns.Bags
local S = B.Settings

local GAP = 4
local BAG_SPACE = "NaowhForeverBagSpace"

local saved = {}

local Dock = {}
B.Dock = Dock

local function Save(frame)
    if saved[frame] then return end
    local points = {}
    for i = 1, frame:GetNumPoints() do points[i] = { frame:GetPoint(i) } end
    saved[frame] = points
end

local function Restore(frame)
    local points = saved[frame]
    if not points then return end
    saved[frame] = nil
    frame:ClearAllPoints()
    for _, p in ipairs(points) do frame:SetPoint(unpack(p)) end
end

local function Beside(frame, window, point, relative, x, y)
    Save(frame)
    frame:ClearAllPoints()
    frame:SetPoint(point, window, relative, x, y)
end

function Dock.Attach(window)
    if not S.Get("dock") then return end
    local space = _G[BAG_SPACE]
    if space then Beside(space, window, "BOTTOMRIGHT", "TOPRIGHT", 0, GAP) end
end

function Dock.Detach()
    for frame in pairs(saved) do Restore(frame) end
end
