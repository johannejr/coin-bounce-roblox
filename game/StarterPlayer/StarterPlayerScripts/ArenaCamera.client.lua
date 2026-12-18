-- ArenaCamera.client.lua
-- F: orbit camera for the local player's own arena. G: freecam. R: return to player.
-- Freecam has an independent speed slider and basic touch movement controls.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local mode = "Player"
local orbitAngle = 0
local orbitElevation = math.rad(24)
local orbitDistance = 100
local orbitMinDistance = 30
local orbitTarget = Vector3.zero
local orbitDragging = false
local freeLookDragging = false
local freePitch = 0
local freeYaw = 0
local freeCFrame = CFrame.new()
local freeSpeed = 80
local held = {}
local touchMove = Vector3.zero
local sliderDragging = false

local gui = Instance.new("ScreenGui")
gui.Name = "ArenaCameraHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function button(text, position, size)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = position
    b.BackgroundColor3 = Color3.fromRGB(30, 38, 54)
    b.BackgroundTransparency = 0.12
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = text
    b.TextScaled = true
    b.Font = Enum.Font.GothamBold
    b.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = b
    return b
end

local focusButton = button("F  ARENA FOCUS", UDim2.new(0, 12, 0, 70), UDim2.fromOffset(132, 38))
local freeButton = button("G  FREECAM", UDim2.new(0, 12, 0, 114), UDim2.fromOffset(132, 38))
local returnButton = button("R  PLAYER", UDim2.new(0, 12, 0, 158), UDim2.fromOffset(132, 38))

local speedPanel = Instance.new("Frame")
speedPanel.Size = UDim2.fromOffset(230, 66)
speedPanel.Position = UDim2.new(0.5, -115, 1, -92)
speedPanel.BackgroundColor3 = Color3.fromRGB(25, 31, 45)
speedPanel.Visible = false
speedPanel.Parent = gui
Instance.new("UICorner", speedPanel).CornerRadius = UDim.new(0, 10)

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -16, 0, 25)
speedLabel.Position = UDim2.fromOffset(8, 4)
speedLabel.BackgroundTransparency = 1
speedLabel.TextColor3 = Color3.new(1, 1, 1)
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 14
speedLabel.Text = "Freecam speed: 80"
speedLabel.Parent = speedPanel

local slider = Instance.new("TextButton")
slider.Size = UDim2.new(1, -24, 0, 18)
slider.Position = UDim2.fromOffset(12, 37)
slider.Text = ""
slider.AutoButtonColor = false
slider.BackgroundColor3 = Color3.fromRGB(75, 85, 105)
slider.Parent = speedPanel
Instance.new("UICorner", slider).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame")
fill.Size = UDim2.new((freeSpeed - 10) / 490, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(65, 175, 220)
fill.Parent = slider
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

local mobileControls = Instance.new("Frame")
mobileControls.Size = UDim2.fromOffset(160, 132)
mobileControls.Position = UDim2.new(1, -174, 1, -160)
mobileControls.BackgroundTransparency = 1
mobileControls.Visible = false
mobileControls.Parent = gui

local function moveButton(label, x, y, vector)
    local b = button(label, UDim2.fromOffset(x, y), UDim2.fromOffset(48, 42))
    b.Parent = mobileControls
    b.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            touchMove += vector
        end
    end)
    b.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            touchMove -= vector
        end
    end)
end
moveButton("▲", 56, 0, Vector3.new(0, 0, -1))
moveButton("▼", 56, 88, Vector3.new(0, 0, 1))
moveButton("◀", 4, 44, Vector3.new(-1, 0, 0))
moveButton("▶", 108, 44, Vector3.new(1, 0, 0))
moveButton("+Y", 108, 0, Vector3.new(0, 1, 0))
moveButton("-Y", 4, 88, Vector3.new(0, -1, 0))

local function getOwnedArena()
    local folder = workspace:FindFirstChild("PlayerArenas")
    local arena = folder and folder:FindFirstChild("Arena_" .. player.UserId)
    if arena and arena:IsA("Model")
        and tonumber(arena:GetAttribute("OwnerUserId")) == player.UserId then
        return arena
    end
    return nil
end

local function restorePlayerCamera()
    mode = "Player"
    speedPanel.Visible = false
    mobileControls.Visible = false
    camera.CameraType = Enum.CameraType.Custom
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then camera.CameraSubject = humanoid end
end

local function startOrbit()
    local arena = getOwnedArena()
    if not arena then return end
    local boxCF, size = arena:GetBoundingBox()
    orbitTarget = boxCF.Position
    local radius = size.Magnitude * 0.5
    local fov = math.rad(camera.FieldOfView)
    local viewport = camera.ViewportSize
    local aspect = viewport.Y > 0 and viewport.X / viewport.Y or 1
    local horizontalFov = 2 * math.atan(math.tan(fov * 0.5) * aspect)
    local limitingFov = math.min(fov, horizontalFov)
    orbitMinDistance = math.max(30, radius / math.tan(limitingFov * 0.5) * 1.12)
    orbitDistance = orbitMinDistance
    orbitAngle = 0
    orbitElevation = math.rad(24)
    mode = "Orbit"
    speedPanel.Visible = false
    mobileControls.Visible = false
    camera.CameraType = Enum.CameraType.Scriptable
end

local function startFreecam()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    freeCFrame = camera.CFrame
    if root and mode == "Player" then freeCFrame = root.CFrame * CFrame.new(0, 5, 14) end
    local look = freeCFrame.LookVector
    freeYaw = math.atan2(-look.X, -look.Z)
    freePitch = math.asin(math.clamp(look.Y, -1, 1))
    mode = "Freecam"
    camera.CameraType = Enum.CameraType.Scriptable
    speedPanel.Visible = true
    mobileControls.Visible = UIS.TouchEnabled
end

local function setSpeedFromX(x)
    local width = math.max(1, slider.AbsoluteSize.X)
    local alpha = math.clamp((x - slider.AbsolutePosition.X) / width, 0, 1)
    freeSpeed = math.floor(10 + alpha * 490 + 0.5)
    fill.Size = UDim2.new(alpha, 0, 1, 0)
    speedLabel.Text = "Freecam speed: " .. freeSpeed
end

slider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        sliderDragging = true
        setSpeedFromX(input.Position.X)
    end
end)
UIS.InputChanged:Connect(function(input)
    if sliderDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        setSpeedFromX(input.Position.X)
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        sliderDragging = false
    end
end)

focusButton.Activated:Connect(function()
    if mode == "Orbit" then restorePlayerCamera() else startOrbit() end
end)
freeButton.Activated:Connect(function()
    if mode == "Freecam" then restorePlayerCamera() else startFreecam() end
end)
returnButton.Activated:Connect(restorePlayerCamera)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.F then
        if mode == "Orbit" then restorePlayerCamera() else startOrbit() end
    elseif input.KeyCode == Enum.KeyCode.G then
        if mode == "Freecam" then restorePlayerCamera() else startFreecam() end
    elseif input.KeyCode == Enum.KeyCode.R then
        restorePlayerCamera()
    elseif mode == "Freecam" then
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            freeLookDragging = true
        else
            held[input.KeyCode] = true
        end
    elseif mode == "Orbit" and input.UserInputType == Enum.UserInputType.MouseButton2 then
        orbitDragging = true
    end
end)

UIS.InputEnded:Connect(function(input)
    held[input.KeyCode] = nil
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        orbitDragging = false
        freeLookDragging = false
    end
end)

UIS.InputChanged:Connect(function(input)
    if mode == "Freecam" and (
        (input.UserInputType == Enum.UserInputType.MouseMovement and freeLookDragging)
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local insideControls = input.UserInputType == Enum.UserInputType.Touch
            and input.Position.X >= mobileControls.AbsolutePosition.X
            and input.Position.X <= mobileControls.AbsolutePosition.X + mobileControls.AbsoluteSize.X
            and input.Position.Y >= mobileControls.AbsolutePosition.Y
            and input.Position.Y <= mobileControls.AbsolutePosition.Y + mobileControls.AbsoluteSize.Y
        local insideSpeedPanel = input.UserInputType == Enum.UserInputType.Touch
            and input.Position.X >= speedPanel.AbsolutePosition.X
            and input.Position.X <= speedPanel.AbsolutePosition.X + speedPanel.AbsoluteSize.X
            and input.Position.Y >= speedPanel.AbsolutePosition.Y
            and input.Position.Y <= speedPanel.AbsolutePosition.Y + speedPanel.AbsoluteSize.Y
        if not insideControls and not insideSpeedPanel then
            freeYaw -= input.Delta.X * 0.0025
            freePitch = math.clamp(freePitch - input.Delta.Y * 0.0025,
                math.rad(-85), math.rad(85))
            freeCFrame = CFrame.new(freeCFrame.Position)
                * CFrame.Angles(0, freeYaw, 0)
                * CFrame.Angles(freePitch, 0, 0)
        end
    elseif mode == "Orbit" then
        if input.UserInputType == Enum.UserInputType.MouseMovement and orbitDragging then
            orbitAngle -= input.Delta.X * 0.008
            orbitElevation = math.clamp(orbitElevation + input.Delta.Y * 0.006,
                math.rad(-75), math.rad(75))
        elseif input.UserInputType == Enum.UserInputType.MouseWheel then
            orbitDistance = math.max(orbitMinDistance, orbitDistance * (1 - input.Position.Z * 0.12))
        elseif input.UserInputType == Enum.UserInputType.Touch then
            orbitAngle -= input.Delta.X * 0.008
            orbitElevation = math.clamp(orbitElevation + input.Delta.Y * 0.006,
                math.rad(-75), math.rad(75))
        end
    end
end)

RunService.RenderStepped:Connect(function(dt)
    if mode == "Orbit" then
        local horizontal = math.cos(orbitElevation) * orbitDistance
        local offset = Vector3.new(
            math.sin(orbitAngle) * horizontal,
            math.sin(orbitElevation) * orbitDistance,
            math.cos(orbitAngle) * horizontal
        )
        camera.CFrame = CFrame.lookAt(orbitTarget + offset, orbitTarget)
    elseif mode == "Freecam" then
        local move = touchMove
        if held[Enum.KeyCode.W] then move += Vector3.new(0, 0, -1) end
        if held[Enum.KeyCode.S] then move += Vector3.new(0, 0, 1) end
        if held[Enum.KeyCode.A] then move += Vector3.new(-1, 0, 0) end
        if held[Enum.KeyCode.D] then move += Vector3.new(1, 0, 0) end
        if held[Enum.KeyCode.Space] then move += Vector3.new(0, 1, 0) end
        if held[Enum.KeyCode.LeftControl] then move += Vector3.new(0, -1, 0) end
        if move.Magnitude > 0 then
            freeCFrame *= CFrame.new(move.Unit * freeSpeed * dt)
        end
        if UIS.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then
            local delta = UIS:GetMouseDelta()
            freeCFrame *= CFrame.Angles(-delta.Y * 0.0025, -delta.X * 0.0025, 0)
        end
        camera.CFrame = freeCFrame
    end
end)

player.CharacterAdded:Connect(function()
    if mode ~= "Player" then restorePlayerCamera() end
end)

print("Arena orbit and independent-speed freecam controls loaded.")
