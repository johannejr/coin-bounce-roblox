-- DispenserBuilder.server.lua
-- Builds the left-side coin dispenser and marks the coin drop point.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local settings = Config.Conveyor
local conveyorFolder = workspace:WaitForChild("Arena"):WaitForChild("Conveyor")

local dispenser = Instance.new("Model")
dispenser.Name = "Dispenser"
dispenser.Parent = conveyorFolder

local function makePart(name, size, position, color, material)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.CanCollide = true
    part.Color = color
    part.Material = material
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = dispenser
    return part
end

local beltStartX = -settings.Length / 2
local beltTopY = settings.Height + settings.Thickness / 2
local bodyCenter = Vector3.new(beltStartX - 1.8, beltTopY + 2.1, 0)

-- Compact metal housing at the left end of the belt.
makePart(
    "DispenserHousing",
    Vector3.new(3.2, 4.2, settings.Width + 0.8),
    bodyCenter,
    Color3.fromRGB(75, 82, 95),
    Enum.Material.Metal
)

-- Front-facing outlet above the conveyor.
makePart(
    "OutletFrame",
    Vector3.new(0.35, 1.1, 2.5),
    Vector3.new(beltStartX - 0.05, beltTopY + 0.9, 0),
    Color3.fromRGB(165, 175, 190),
    Enum.Material.Metal
)

makePart(
    "OutletGlow",
    Vector3.new(0.12, 0.55, 1.8),
    Vector3.new(beltStartX + 0.15, beltTopY + 0.9, 0),
    Color3.fromRGB(70, 220, 255),
    Enum.Material.Neon
)

-- Invisible marker used by CoinShop as the exact purchase spawn position.
local spawnPoint = Instance.new("Part")
spawnPoint.Name = "CoinSpawnPoint"
spawnPoint.Size = Vector3.new(1, 0.2, 1)
spawnPoint.Position = Vector3.new(
    beltStartX + 1.3,
    beltTopY + 0.3,
    0
)
spawnPoint.Anchored = true
spawnPoint.CanCollide = false
spawnPoint.Transparency = 1
spawnPoint.Parent = dispenser

dispenser.PrimaryPart = dispenser:FindFirstChild("DispenserHousing")
print("Built the left-side coin dispenser.")
