-- ConveyorBuilder.server.lua
-- Builds the first left-to-right conveyor prototype inside the arena.
-- The dispenser and end chute will be added in later steps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local settings = Config.Conveyor
local arena = workspace:WaitForChild("Arena")

local conveyorFolder = Instance.new("Folder")
conveyorFolder.Name = "Conveyor"
conveyorFolder.Parent = arena

local function createPart(name, size, position, material)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.CanCollide = true
    part.Material = material or Enum.Material.Metal
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = conveyorFolder
    return part
end

local length = settings.Length
local width = settings.Width
local railHeight = settings.RailHeight
local railThickness = settings.RailThickness
local beltY = settings.Height

-- The belt is centred in the lower part of the arena and moves left to right.
local belt = createPart(
    "Belt",
    Vector3.new(length, settings.Thickness, width),
    Vector3.new(0, beltY, 0),
    Enum.Material.Metal
)

-- High friction helps coins stay flat instead of sliding or spinning away.
belt.CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0, 1, 1)
belt.AssemblyLinearVelocity = Vector3.new(settings.StartingSpeed, 0, 0)
belt:SetAttribute("Speed", settings.StartingSpeed)

-- Low guide rails keep coins on the belt while allowing them to bunch up.
local railZ = (width / 2) + (railThickness / 2)
local railY = beltY + (settings.Thickness / 2) + (railHeight / 2)

createPart(
    "LeftGuideRail",
    Vector3.new(length, railHeight, railThickness),
    Vector3.new(0, railY, -railZ),
    Enum.Material.SmoothPlastic
)

createPart(
    "RightGuideRail",
    Vector3.new(length, railHeight, railThickness),
    Vector3.new(0, railY, railZ),
    Enum.Material.SmoothPlastic
)

print("Built the left-to-right conveyor with high friction and guide rails.")
