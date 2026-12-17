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
            local inDoorwayOpening =
                isFront
                and math.abs(samplePoint.X) < 4.5
                and samplePoint.Y < -1.5

            if isInsideProfile(samplePoint) and not inDoorwayOpening then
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

-- Front entrance: a clear rectangular passage through the front panel.
-- The opening is approximately 9 studs wide and 10.5 studs tall.
local entranceZ = -depth / 2 - wallThickness / 2

local function createEntrancePart(name, size, position, material, color)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.CanCollide = false
    part.Material = material or Enum.Material.Metal
    part.Color = color or Color3.fromRGB(65, 75, 95)
    part.Parent = arenaFolder
    return part
end

-- Two side pillars and a top lintel make the doorway visibly rectangular.
createEntrancePart(
    "EntranceFrame_Left",
    Vector3.new(0.8, 10.5, 0.8),
    Vector3.new(-5, 5.25, entranceZ),
    Enum.Material.Metal,
    Color3.fromRGB(55, 65, 85)
)
createEntrancePart(
    "EntranceFrame_Right",
    Vector3.new(0.8, 10.5, 0.8),
    Vector3.new(5, 5.25, entranceZ),
    Enum.Material.Metal,
    Color3.fromRGB(55, 65, 85)
)
createEntrancePart(
    "EntranceFrame_Top",
    Vector3.new(10.8, 0.9, 0.8),
    Vector3.new(0, 10.95, entranceZ),
    Enum.Material.Metal,
    Color3.fromRGB(55, 65, 85)
)

-- Owner username sign above the entrance, facing the central hub.
local ownerSign = createEntrancePart(
    "OwnerNameSign",
    Vector3.new(11, 2.4, 0.5),
    Vector3.new(0, 14.0, entranceZ - 0.15),
    Enum.Material.SmoothPlastic,
    Color3.fromRGB(28, 34, 48)
)
local signSurface = Instance.new("SurfaceGui")
signSurface.Name = "OwnerNameSurface"
signSurface.Face = Enum.NormalId.Front
signSurface.PixelsPerStud = 55
signSurface.Parent = ownerSign

local ownerNameLabel = Instance.new("TextLabel")
ownerNameLabel.Name = "OwnerNameLabel"
ownerNameLabel.Size = UDim2.fromScale(1, 1)
ownerNameLabel.BackgroundTransparency = 1
ownerNameLabel.Text = "PLAYER ARENA"
ownerNameLabel.TextColor3 = Color3.fromRGB(235, 220, 160)
ownerNameLabel.TextScaled = true
ownerNameLabel.Font = Enum.Font.GothamBold
ownerNameLabel.Parent = signSurface

-- Owner avatar portrait beside the doorway.
local avatarPlate = createEntrancePart(
    "OwnerAvatarPlate",
    Vector3.new(5.0, 6.0, 0.5),
    Vector3.new(-8.0, 6.5, entranceZ - 0.15),
    Enum.Material.SmoothPlastic,
    Color3.fromRGB(28, 34, 48)
)
local avatarSurface = Instance.new("SurfaceGui")
avatarSurface.Name = "OwnerAvatarSurface"
avatarSurface.Face = Enum.NormalId.Front
avatarSurface.PixelsPerStud = 55
avatarSurface.Parent = avatarPlate

local avatarImage = Instance.new("ImageLabel")
avatarImage.Name = "AvatarImage"
avatarImage.Size = UDim2.fromScale(1, 1)
avatarImage.BackgroundTransparency = 1
avatarImage.ScaleType = Enum.ScaleType.Crop
avatarImage.Image = ""
avatarImage.Parent = avatarSurface

local spawnPoint = Instance.new("Part")
spawnPoint.Name = "PlayerSpawnPoint"
spawnPoint.Size = Vector3.new(2, 0.2, 2)
spawnPoint.Position = Vector3.new(0, 2, -depth / 2 - 7)
spawnPoint.Anchored = true
spawnPoint.CanCollide = false
spawnPoint.Transparency = 1
spawnPoint.Parent = arenaFolder

print("Built the reusable upright arena template.")
