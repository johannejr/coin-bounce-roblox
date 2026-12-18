-- HubBuilder.server.lua
-- Builds a compact central hub and free permanent speed-selector pads.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local oldHub = Workspace:FindFirstChild("CentralHub")
if oldHub then oldHub:Destroy() end

local hub = Instance.new("Model")
hub.Name = "CentralHub"
hub.Parent = Workspace

local function makePart(name, size, position, color, material)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = hub
    return part
end

local platform = makePart("HubPlatform", Vector3.new(72, 2, 72),
    Vector3.new(0, -1, 0), Color3.fromRGB(38, 48, 66), Enum.Material.Slate)
platform.Shape = Enum.PartType.Cylinder
platform.CFrame = CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90))

local speeds = {
    {16, "NORMAL", Color3.fromRGB(90, 150, 190)},
    {24, "FAST", Color3.fromRGB(80, 190, 130)},
    {32, "FASTER", Color3.fromRGB(180, 190, 75)},
    {48, "SUPER", Color3.fromRGB(225, 150, 65)},
    {64, "INSANE", Color3.fromRGB(220, 95, 100)},
    {100, "EXTREME", Color3.fromRGB(170, 100, 220)},
}

local radius = 23
for index, info in ipairs(speeds) do
    local angle = (index - 1) * (2 * math.pi / #speeds)
    local position = Vector3.new(math.cos(angle) * radius, 0.15,
        math.sin(angle) * radius)
    local pad = makePart("SpeedPad_" .. info[1], Vector3.new(8, 0.8, 8),
        position, info[3], Enum.Material.Neon)
    pad:SetAttribute("SelectedWalkSpeed", info[1])

    local gui = Instance.new("BillboardGui")
    gui.Name = "SpeedLabel"
    gui.Size = UDim2.fromOffset(150, 52)
    gui.StudsOffset = Vector3.new(0, 3.5, 0)
    gui.AlwaysOnTop = true
    gui.Parent = pad

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = info[2] .. "\n" .. info[1] .. " studs/s"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.25
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = gui

    local debounce = {}
    pad.Touched:Connect(function(hit)
        local character = hit:FindFirstAncestorOfClass("Model")
        local player = character and Players:GetPlayerFromCharacter(character)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not player or not humanoid or humanoid.Health <= 0 or debounce[player] then
            return
        end
        debounce[player] = true
        local speed = pad:GetAttribute("SelectedWalkSpeed")
        player:SetAttribute("SelectedWalkSpeed", speed)
        humanoid.WalkSpeed = speed
        task.delay(0.75, function() debounce[player] = nil end)
    end)
end

local serverSelectorPad = makePart("HubServerSelectorPad", Vector3.new(9, 0.8, 9),
    Vector3.new(0, 0.15, -12), Color3.fromRGB(155, 105, 235), Enum.Material.Neon)

local serverSelectorGui = Instance.new("BillboardGui")
serverSelectorGui.Name = "ServerSelectorLabel"
serverSelectorGui.Size = UDim2.fromOffset(180, 58)
serverSelectorGui.StudsOffset = Vector3.new(0, 3.5, 0)
serverSelectorGui.AlwaysOnTop = true
serverSelectorGui.Parent = serverSelectorPad

local serverSelectorText = Instance.new("TextLabel")
serverSelectorText.Size = UDim2.fromScale(1, 1)
serverSelectorText.BackgroundTransparency = 1
serverSelectorText.Text = "SERVER SELECTOR\\nSWITCH SERVERS"
serverSelectorText.TextColor3 = Color3.new(1, 1, 1)
serverSelectorText.TextStrokeTransparency = 0.25
serverSelectorText.Font = Enum.Font.GothamBold
serverSelectorText.TextScaled = true
serverSelectorText.Parent = serverSelectorGui

local serverSelectorPrompt = Instance.new("ProximityPrompt")
serverSelectorPrompt.Name = "HubServerSelectorPrompt"
serverSelectorPrompt.ActionText = "Browse Servers"
serverSelectorPrompt.ObjectText = "Server Selector"
serverSelectorPrompt.HoldDuration = 0
serverSelectorPrompt.MaxActivationDistance = 14
serverSelectorPrompt.RequiresLineOfSight = false
serverSelectorPrompt.Parent = serverSelectorPad

local title = makePart("HubTitle", Vector3.new(12, 1, 2),
    Vector3.new(0, 3, 0), Color3.fromRGB(25, 30, 42), Enum.Material.Metal)
local titleGui = Instance.new("SurfaceGui")
titleGui.Face = Enum.NormalId.Top
titleGui.Parent = title
local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.fromScale(1, 1)
titleText.BackgroundTransparency = 1
titleText.Text = "SPEED SELECTOR"
titleText.TextColor3 = Color3.new(1, 1, 1)
titleText.Font = Enum.Font.GothamBold
titleText.TextScaled = true
titleText.Parent = titleGui

local arenaPortal = makePart("HubArenaPortal", Vector3.new(12, 1, 12),
    Vector3.new(0, 0.5, 0), Color3.fromRGB(65, 145, 245), Enum.Material.Neon)
local arenaPrompt = Instance.new("ProximityPrompt")
arenaPrompt.Name = "HubArenaPrompt"
arenaPrompt.ActionText = "Choose an Arena"
arenaPrompt.ObjectText = "Arena Teleporter"
arenaPrompt.HoldDuration = 0
arenaPrompt.MaxActivationDistance = 14
arenaPrompt.RequiresLineOfSight = false
arenaPrompt.Parent = arenaPortal

print("Central hub and free speed pads are ready.")
