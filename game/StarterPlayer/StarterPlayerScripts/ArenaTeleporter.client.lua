-- ArenaTeleporter.client.lua
-- Opens an arena destination list from the central hub and returns from arena portals.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local getDestinations = ReplicatedStorage:WaitForChild("GetArenaDestinations")
local requestTeleport = ReplicatedStorage:WaitForChild("RequestArenaTeleport")

local gui = Instance.new("ScreenGui")
gui.Name = "ArenaTeleporterHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "DestinationPanel"
frame.Size = UDim2.fromOffset(330, 390)
frame.Position = UDim2.new(0.5, -165, 0.5, -195)
frame.BackgroundColor3 = Color3.fromRGB(25, 32, 47)
frame.Visible = false
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -55, 0, 42)
title.Position = UDim2.fromOffset(12, 8)
title.BackgroundTransparency = 1
title.Text = "CHOOSE AN ARENA"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(36, 36)
close.Position = UDim2.new(1, -44, 0, 8)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.BackgroundColor3 = Color3.fromRGB(160, 65, 75)
close.Font = Enum.Font.GothamBold
close.TextSize = 16
close.Parent = frame
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
close.Activated:Connect(function() frame.Visible = false end)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -24, 1, -64)
list.Position = UDim2.fromOffset(12, 54)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function openDestinationList()
    local ok, destinations = pcall(function()
        return getDestinations:InvokeServer()
    end)
    if not ok or type(destinations) ~= "table" then return end

    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end

    for index, destination in ipairs(destinations) do
        local button = Instance.new("TextButton")
        button.Name = "Destination_" .. tostring(destination.UserId)
        button.Size = UDim2.new(1, -8, 0, 48)
        button.LayoutOrder = index
        button.BackgroundColor3 = destination.IsSelf
            and Color3.fromRGB(55, 125, 100)
            or Color3.fromRGB(55, 70, 95)
        button.TextColor3 = Color3.new(1, 1, 1)
        button.Font = Enum.Font.GothamBold
        button.TextSize = 15
        button.Text = (destination.IsSelf and "MY ARENA  •  " or "")
            .. destination.Name .. "  (@" .. destination.Username .. ")"
        button.Parent = list
        Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
        button.Activated:Connect(function()
            requestTeleport:FireServer(destination.UserId)
            frame.Visible = false
        end)
    end

    if #destinations == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -8, 0, 48)
        empty.BackgroundTransparency = 1
        empty.Text = "No arenas are available yet."
        empty.TextColor3 = Color3.new(1, 1, 1)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 14
        empty.Parent = list
    end

    frame.Visible = true
end

local function connectPrompt(prompt)
    if prompt.Name == "HubArenaPrompt" then
        prompt.Triggered:Connect(openDestinationList)
    elseif prompt.Name == "ArenaReturnPrompt" then
        prompt.Triggered:Connect(function()
            requestTeleport:FireServer("Hub")
        end)
    end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
    if descendant:IsA("ProximityPrompt") then connectPrompt(descendant) end
end

Workspace.DescendantAdded:Connect(function(descendant)
    if descendant:IsA("ProximityPrompt") then connectPrompt(descendant) end
end)

print("Arena teleporter destination UI is ready.")
