-- ArenaBuilder.server.lua
-- Builds an open-top octagonal display case for the coins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local arenaSettings = Config.Arena
local radius = arenaSettings.Radius
local wallHeight = arenaSettings.WallHeight
local wallThickness = arenaSettings.WallThickness

local arenaFolder = Instance.new("Folder")
arenaFolder.Name = "Arena"
arenaFolder.Parent = workspace

-- The floor sits underneath the entire chamber.
local floor = Instance.new("Part")
floor.Name = "Floor"
floor.Size = Vector3.new(radius * 2, 1, radius * 2)
floor.Position = Vector3.new(0, -0.5, 0)
floor.Anchored = true
floor.Material = Enum.Material.Concrete
floor.Parent = arenaFolder

-- An octagon has 8 equal sides.
-- The front side is transparent glass; the other 7 are solid.
-- There is no roof, so the top remains open.
local sideCount = 8
local sideLength = 2 * radius * math.sin(math.pi / sideCount)
local apothem = radius * math.cos(math.pi / sideCount)

for sideIndex = 0, sideCount - 1 do
    local angle = -math.pi / 2 + sideIndex * (2 * math.pi / sideCount)

    local wallPosition = Vector3.new(
        apothem * math.cos(angle),
        wallHeight / 2,
        apothem * math.sin(angle)
    )

    local wall = Instance.new("Part")
    wall.Name = sideIndex == 0 and "FrontGlass" or "Wall"
    wall.Size = Vector3.new(sideLength, wallHeight, wallThickness)
    wall.CFrame = CFrame.lookAt(wallPosition, Vector3.new(0, wallHeight / 2, 0))
    wall.Anchored = true
    wall.CanCollide = true
    wall.Material = sideIndex == 0 and Enum.Material.Glass or Enum.Material.SmoothPlastic
    wall.Transparency = sideIndex == 0 and arenaSettings.FrontTransparency or 0
    wall.Parent = arenaFolder
end

print("Built an open-top octagonal arena with a transparent front.")
