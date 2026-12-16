-- ArenaBuilder.server.lua
-- Builds the shared arena template. ArenaProvisioner clones it per player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local settings = Config.Arena
local radius = settings.Radius
local wallHeight = settings.WallHeight
local wallThickness = settings.WallThickness
local depth = radius * 0.8
local tileSize = 1.5
local centerY = wallHeight / 2

local arenaFolder = Instance.new("Model")
arenaFolder.Name = "Arena"
arenaFolder.Parent = workspace

local profile = {
    Vector2.new(-radius * 0.55, wallHeight * 0.5),
    Vector2.new( radius * 0.55, wallHeight * 0.5),
    Vector2.new( radius,        wallHeight * 0.25),
    Vector2.new( radius,       -wallHeight * 0.25),
    Vector2.new( radius * 0.55,-wallHeight * 0.5),
    Vector2.new(-radius * 0.55,-wallHeight * 0.5),
    Vector2.new(-radius,       -wallHeight * 0.25),
    Vector2.new(-radius,        wallHeight * 0.25),
}

local function isInsideProfile(point)
    local inside = false
    local previousIndex = #profile
    for index = 1, #profile do
        local current = profile[index]
        local previous = profile[previousIndex]
        local crosses = (current.Y > point.Y) ~= (previous.Y > point.Y)
        if crosses then
            local crossingX = (previous.X - current.X)
                * (point.Y - current.Y) / (previous.Y - current.Y) + current.X
            if point.X < crossingX then
                inside = not inside
            end
        end
        previousIndex = index
    end
    return inside
end

local function createPanel(name, zPosition, isFront)
    local panelFolder = Instance.new("Folder")
    panelFolder.Name = name
    panelFolder.Parent = arenaFolder

    for x = -radius, radius, tileSize do
        for y = -wallHeight / 2, wallHeight / 2, tileSize do
            local samplePoint = Vector2.new(x + tileSize / 2, y + tileSize / 2)
            if isInsideProfile(samplePoint) then
                local tile = Instance.new("Part")
                tile.Name = "PanelTile"
                tile.Size = Vector3.new(tileSize + 0.03, tileSize + 0.03, wallThickness)
                tile.Position = Vector3.new(samplePoint.X, centerY + samplePoint.Y, zPosition)
                tile.Anchored = true
                tile.CanCollide = true
                tile.Material = isFront and Enum.Material.Glass or Enum.Material.SmoothPlastic
                tile.Transparency = isFront and settings.FrontTransparency or 0
                tile.Parent = panelFolder
            end
        end
    end
end

createPanel("FrontGlass", -depth / 2, true)
createPanel("BackPanel", depth / 2, false)

for index = 2, #profile do
    local nextIndex = index % #profile + 1
    local pointA = profile[index]
    local pointB = profile[nextIndex]
    local edge = Vector2.new(pointB.X - pointA.X, pointB.Y - pointA.Y)
    local edgeLength = edge.Magnitude
    local edgeDirection = Vector3.new(edge.X, edge.Y, 0).Unit
    local depthDirection = Vector3.new(0, 0, 1)
    local wallPosition = Vector3.new(
        (pointA.X + pointB.X) / 2,
        centerY + (pointA.Y + pointB.Y) / 2,
        0
    )

    local wall = Instance.new("Part")
    wall.Name = "SideWall_" .. index
    wall.Size = Vector3.new(edgeLength, depth, wallThickness)
    wall.CFrame = CFrame.fromMatrix(
        wallPosition,
        edgeDirection,
        depthDirection,
        edgeDirection:Cross(depthDirection)
    )
    wall.Anchored = true
    wall.CanCollide = true
    wall.Material = Enum.Material.SmoothPlastic
    wall.Parent = arenaFolder
end

local spawnPoint = Instance.new("Part")
spawnPoint.Name = "PlayerSpawnPoint"
spawnPoint.Size = Vector3.new(2, 0.2, 2)
spawnPoint.Position = Vector3.new(0, 2, -depth / 2 - 7)
spawnPoint.Anchored = true
spawnPoint.CanCollide = false
spawnPoint.Transparency = 1
spawnPoint.Parent = arenaFolder

print("Built the reusable upright arena template.")
