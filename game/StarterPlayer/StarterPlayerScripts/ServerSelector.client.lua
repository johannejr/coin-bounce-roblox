-- ServerSelector.client.lua
-- Mobile-friendly public-server browser for the central hub.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local getServers = ReplicatedStorage:WaitForChild("GetPublicServers")
local requestJoin = ReplicatedStorage:WaitForChild("RequestServerJoin")
local serverStatus = ReplicatedStorage:WaitForChild("ServerSelectorStatus")

local gui = Instance.new("ScreenGui")
gui.Name = "ServerSelectorHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "ServerPanel"
frame.Size = UDim2.fromOffset(350, 430)
frame.Position = UDim2.new(0.5, -175, 0.5, -215)
frame.BackgroundColor3 = Color3.fromRGB(25, 32, 47)
frame.Visible = false
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -110, 0, 42)
title.Position = UDim2.fromOffset(12, 8)
title.BackgroundTransparency = 1
title.Text = "PUBLIC SERVERS"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local refresh = Instance.new("TextButton")
refresh.Size = UDim2.fromOffset(42, 36)
refresh.Position = UDim2.new(1, -92, 0, 8)
refresh.Text = "↻"
refresh.TextColor3 = Color3.new(1, 1, 1)
refresh.BackgroundColor3 = Color3.fromRGB(65, 105, 155)
refresh.Font = Enum.Font.GothamBold
refresh.TextSize = 22
refresh.Parent = frame
Instance.new("UICorner", refresh).CornerRadius = UDim.new(0, 8)

local confirmPanel = nil
local selectedJobId = nil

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
close.Activated:Connect(function()
    confirmPanel.Visible = false
    selectedJobId = nil
    frame.Visible = false
end)

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -24, 0, 34)
statusLabel.Position = UDim2.fromOffset(12, 48)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Loading servers..."
statusLabel.TextColor3 = Color3.fromRGB(205, 215, 230)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 13
statusLabel.TextWrapped = true
statusLabel.Parent = frame

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -24, 1, -94)
list.Position = UDim2.fromOffset(12, 84)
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

confirmPanel = Instance.new("Frame")
confirmPanel.Name = "JoinConfirmation"
confirmPanel.Size = UDim2.fromOffset(280, 150)
confirmPanel.Position = UDim2.new(0.5, -140, 0.5, -75)
confirmPanel.BackgroundColor3 = Color3.fromRGB(38, 48, 68)
confirmPanel.Visible = false
confirmPanel.ZIndex = 5
confirmPanel.Parent = frame
Instance.new("UICorner", confirmPanel).CornerRadius = UDim.new(0, 10)

local confirmText = Instance.new("TextLabel")
confirmText.Size = UDim2.new(1, -20, 0, 72)
confirmText.Position = UDim2.fromOffset(10, 8)
confirmText.BackgroundTransparency = 1
confirmText.Text = "Join this server?"
confirmText.TextColor3 = Color3.new(1, 1, 1)
confirmText.Font = Enum.Font.GothamBold
confirmText.TextSize = 15
confirmText.TextWrapped = true
confirmText.ZIndex = 6
confirmText.Parent = confirmPanel

local confirmJoin = Instance.new("TextButton")
confirmJoin.Size = UDim2.new(0.48, -6, 0, 42)
confirmJoin.Position = UDim2.new(0, 8, 1, -50)
confirmJoin.Text = "JOIN"
confirmJoin.TextColor3 = Color3.new(1, 1, 1)
confirmJoin.BackgroundColor3 = Color3.fromRGB(55, 145, 100)
confirmJoin.Font = Enum.Font.GothamBold
confirmJoin.TextSize = 15
confirmJoin.ZIndex = 6
confirmJoin.Parent = confirmPanel
Instance.new("UICorner", confirmJoin).CornerRadius = UDim.new(0, 8)

local confirmCancel = Instance.new("TextButton")
confirmCancel.Size = UDim2.new(0.48, -6, 0, 42)
confirmCancel.Position = UDim2.new(0.52, -2, 1, -50)
confirmCancel.Text = "CANCEL"
confirmCancel.TextColor3 = Color3.new(1, 1, 1)
confirmCancel.BackgroundColor3 = Color3.fromRGB(105, 105, 120)
confirmCancel.Font = Enum.Font.GothamBold
confirmCancel.TextSize = 15
confirmCancel.ZIndex = 6
confirmCancel.Parent = confirmPanel
Instance.new("UICorner", confirmCancel).CornerRadius = UDim.new(0, 8)

confirmCancel.Activated:Connect(function()
    selectedJobId = nil
    confirmPanel.Visible = false
end)

confirmJoin.Activated:Connect(function()
    if not selectedJobId then return end
    local jobId = selectedJobId
    selectedJobId = nil
    confirmPanel.Visible = false
    statusLabel.Text = "Requesting server transfer..."
    requestJoin:FireServer(jobId)
end)

local isLoading = false

local function clearRows()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function loadServers()
    if isLoading then return end
    isLoading = true
    statusLabel.Text = "Refreshing server list..."
    clearRows()

    local ok, servers = pcall(function()
        return getServers:InvokeServer()
    end)

    if not ok or type(servers) ~= "table" then
        statusLabel.Text = "Couldn't load servers. Try refreshing."
        isLoading = false
        return
    end

    local shown = 0
    for index, server in ipairs(servers) do
        if type(server) == "table"
            and type(server.JobId) == "string"
            and type(server.Playing) == "number"
            and type(server.MaxPlayers) == "number" then

            shown += 1
            local full = server.Playing >= server.MaxPlayers
            local current = server.IsCurrent == true
            local canJoin = server.CanJoin == true and not full and not current

            local button = Instance.new("TextButton")
            button.Name = "Server_" .. tostring(index)
            button.Size = UDim2.new(1, -8, 0, 54)
            button.LayoutOrder = index
            button.BackgroundColor3 = current
                and Color3.fromRGB(55, 105, 85)
                or (canJoin and Color3.fromRGB(55, 75, 110)
                    or Color3.fromRGB(65, 65, 75))
            button.TextColor3 = Color3.new(1, 1, 1)
            button.Font = Enum.Font.GothamBold
            button.TextSize = 14
            button.TextWrapped = true

            local state = current and "CURRENT SERVER"
                or (full and "FULL" or (canJoin and "JOIN" or "UNAVAILABLE"))
            button.Text = string.format("SERVER %d  •  %d/%d PLAYERS  •  %s",
                shown, server.Playing, server.MaxPlayers, state)
            button.AutoButtonColor = canJoin
            button.Active = canJoin
            button.Selectable = canJoin
            button.Parent = list
            Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)

            if canJoin then
                local jobId = server.JobId
                button.Activated:Connect(function()
                    selectedJobId = jobId
                    confirmText.Text = string.format(
                        "Join this server? It currently has %d/%d players.",
                        server.Playing, server.MaxPlayers
                    )
                    confirmPanel.Visible = true
                end)
            end
        end
    end

    if shown == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -8, 0, 58)
        empty.BackgroundTransparency = 1
        empty.Text = "No public servers have registered yet. Try again in a moment."
        empty.TextColor3 = Color3.new(1, 1, 1)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 14
        empty.TextWrapped = true
        empty.Parent = list
    end

    statusLabel.Text = string.format("%d public server(s) found. Full servers are shown but cannot be joined.", shown)
    isLoading = false
end

refresh.Activated:Connect(loadServers)

serverStatus.OnClientEvent:Connect(function(success, message)
    statusLabel.Text = tostring(message or "")
    if not success then
        task.delay(2, function()
            if frame.Visible then
                loadServers()
            end
        end)
    end
end)

local function connectPrompt(prompt)
    if prompt.Name == "HubServerSelectorPrompt" then
        prompt.Triggered:Connect(function()
            frame.Visible = true
            loadServers()
        end)
    end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
    if descendant:IsA("ProximityPrompt") then
        connectPrompt(descendant)
    end
end

Workspace.DescendantAdded:Connect(function(descendant)
    if descendant:IsA("ProximityPrompt") then
        connectPrompt(descendant)
    end
end)

print("Public Server Selector UI is ready.")
