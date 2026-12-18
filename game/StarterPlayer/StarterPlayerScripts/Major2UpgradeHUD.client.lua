-- Major2UpgradeHUD.client.lua
-- Separate mobile-friendly panel for Major 2 and its shared-speed minor upgrades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local buyMajor = ReplicatedStorage:WaitForChild("BuyMajor2")
local buyMinor = ReplicatedStorage:WaitForChild("BuyMajor2Minor")
local money = player:WaitForChild("leaderstats"):WaitForChild("Money")

local function formatNumber(number)
    local value = tostring(math.floor(number))
    local reversed = value:reverse():gsub("(%d%d%d)", "%1,")
    return reversed:reverse():gsub("^,", "")
end

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties) do object[property] = value end
    object.Parent = parent
    return object
end

local gui = create("ScreenGui", {
    Name = "Major2UpgradeHUD",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local toggle = create("TextButton", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 12, 0.5, 0),
    Size = UDim2.fromOffset(48, 104),
    BackgroundColor3 = Color3.fromRGB(45, 105, 155),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "LANE\nUPGRADES",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    TextWrapped = true,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 10)}, toggle)

local panel = create("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 68, 0.5, 0),
    Size = UDim2.fromOffset(270, 238),
    BackgroundColor3 = Color3.fromRGB(25, 29, 39),
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
create("UIStroke", {Color = Color3.fromRGB(75, 125, 180), Thickness = 1.5}, panel)

local title = create("TextLabel", {
    Position = UDim2.fromOffset(12, 8),
    Size = UDim2.new(1, -24, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "SECOND CONVEYOR LANE",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local details = create("TextLabel", {
    Position = UDim2.fromOffset(12, 39),
    Size = UDim2.new(1, -24, 0, 56),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Loading upgrade information...",
    TextColor3 = Color3.fromRGB(220, 225, 235),
    TextSize = 13,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
}, panel)

local majorButton = create("TextButton", {
    Position = UDim2.fromOffset(12, 102),
    Size = UDim2.new(1, -24, 0, 42),
    BackgroundColor3 = Color3.fromRGB(65, 105, 155),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "UNLOCK SECOND LANE",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    TextWrapped = true,
}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, majorButton)

local minorButton = create("TextButton", {
    Position = UDim2.fromOffset(12, 152),
    Size = UDim2.new(1, -24, 0, 42),
    BackgroundColor3 = Color3.fromRGB(75, 105, 155),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "MINOR UPGRADE",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    TextWrapped = true,
}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, minorButton)

local close = create("TextButton", {
    Position = UDim2.new(1, -34, 0, 5),
    Size = UDim2.fromOffset(26, 26),
    BackgroundColor3 = Color3.fromRGB(75, 80, 95),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 18,
}, panel)
create("UICorner", {CornerRadius = UDim.new(1, 0)}, close)

local function getTargetArena()
    local arenas = workspace:FindFirstChild("PlayerArenas")
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if arenas and root then
        for _, arena in ipairs(arenas:GetChildren()) do
            if arena:IsA("Model") then
                local cf, size = arena:GetBoundingBox()
                local point = cf:PointToObjectSpace(root.Position)
                local half = size / 2
                if math.abs(point.X) <= half.X + 3
                    and math.abs(point.Y) <= half.Y + 5
                    and math.abs(point.Z) <= half.Z + 3 then
                    return arena
                end
            end
        end
    end
    return arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function refresh()
    local arena = getTargetArena()
    if not arena then
        details.Text = "Enter an arena to view its upgrades."
        majorButton.Text = "ARENA NOT FOUND"
        minorButton.Text = "ARENA NOT FOUND"
        majorButton.Active = false
        minorButton.Active = false
        return
    end

    local ownerId = tonumber(arena:GetAttribute("OwnerUserId"))
    local owned = arena:GetAttribute("Major2Owned") == true
    local level = math.clamp(
        math.floor(tonumber(arena:GetAttribute("Major2MinorLevel")) or 0),
        0, Config.Major2.MaximumMinorLevel
    )
    local major1Owned = arena:GetAttribute("Major1Owned") == true
    local major1Level = math.floor(
        tonumber(arena:GetAttribute("Major1MinorLevel")) or 0
    )
    local prerequisiteMet = major1Owned
        and major1Level >= Config.Major1.MaximumMinorLevel
    local cost = Config.GetMajor2MinorCost(level)
    local baseSpeed = tonumber(arena:GetAttribute("ConveyorSpeed"))
        or Config.Conveyor.StartingSpeed
    local totalSpeed = baseSpeed + level * Config.Major2.SpeedPerMinor

    if not owned then
        details.Text = prerequisiteMet
            and "Major 1 is complete. The second lane is ready to unlock."
            or "Complete all five Major 1 minor upgrades first."
        majorButton.Text = "UNLOCK SECOND LANE  •  ƀ"
            .. formatNumber(Config.Major2.UnlockCost)
        majorButton.Active = prerequisiteMet and ownerId ~= nil
        majorButton.BackgroundColor3 = majorButton.Active
            and Color3.fromRGB(65, 105, 155)
            or Color3.fromRGB(75, 75, 85)
        minorButton.Text = "MINORS LOCKED"
        minorButton.Active = false
        minorButton.BackgroundColor3 = Color3.fromRGB(75, 75, 85)
        return
    end

    details.Text = string.format(
        "Minor level: %d/5\nBoth lanes: %.0f studs/s",
        level, totalSpeed
    )
    majorButton.Text = "SECOND LANE UNLOCKED"
    majorButton.Active = false
    majorButton.BackgroundColor3 = Color3.fromRGB(65, 125, 90)

    if cost then
        minorButton.Text = string.format(
            "MINOR %d  •  +1 SPEED TO BOTH  •  ƀ%s",
            level + 1, formatNumber(cost)
        )
        minorButton.Active = ownerId ~= nil
        minorButton.BackgroundColor3 = minorButton.Active
            and Color3.fromRGB(75, 105, 155)
            or Color3.fromRGB(75, 75, 85)
    else
        minorButton.Text = "ALL MINORS MAXED"
        minorButton.Active = false
        minorButton.BackgroundColor3 = Color3.fromRGB(65, 125, 90)
    end
end

toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
    if panel.Visible then refresh() end
end)
close.Activated:Connect(function() panel.Visible = false end)
majorButton.Activated:Connect(function()
    if majorButton.Active then buyMajor:FireServer() end
end)
minorButton.Activated:Connect(function()
    if minorButton.Active then buyMinor:FireServer() end
end)

money.Changed:Connect(refresh)
player:GetAttributeChangedSignal("DataLoaded"):Connect(refresh)
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
    elapsed += dt
    if elapsed < 0.25 then return end
    elapsed = 0
    if panel.Visible then refresh() end
end)

refresh()
print("Major 2 upgrade panel loaded.")
