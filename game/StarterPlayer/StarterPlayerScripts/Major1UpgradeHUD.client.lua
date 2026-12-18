-- Major1UpgradeHUD.client.lua
-- Separate, mobile-friendly panel for the Coin Acceleration Zone upgrades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local buyMajorEvent = ReplicatedStorage:WaitForChild("BuyMajor1")
local buyMinorEvent = ReplicatedStorage:WaitForChild("BuyMajor1Minor")
local money = player:WaitForChild("leaderstats"):WaitForChild("Money")

local function formatNumber(number)
    local value = tostring(math.floor(number))
    local reversed = value:reverse():gsub("(%d%d%d)", "%1,")
    return reversed:reverse():gsub("^,", "")
end

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local gui = create("ScreenGui", {
    Name = "Major1UpgradeHUD",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local toggle = create("TextButton", {
    Name = "Major1Toggle",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 12, 0.5, 0),
    Size = UDim2.fromOffset(48, 104),
    BackgroundColor3 = Color3.fromRGB(150, 45, 55),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "ZONE\nUPGRADES",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    TextWrapped = true,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 10)}, toggle)

local panel = create("Frame", {
    Name = "Major1Panel",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 68, 0.5, 0),
    Size = UDim2.fromOffset(270, 238),
    BackgroundColor3 = Color3.fromRGB(25, 29, 39),
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
create("UIStroke", {Color = Color3.fromRGB(170, 65, 75), Thickness = 1.5}, panel)

local title = create("TextLabel", {
    Position = UDim2.fromOffset(12, 8),
    Size = UDim2.new(1, -24, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "COIN ACCELERATION ZONE",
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
    BackgroundColor3 = Color3.fromRGB(135, 65, 75),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "UNLOCK ZONE",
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

local closeButton = create("TextButton", {
    Position = UDim2.new(1, -34, 0, 5),
    Size = UDim2.fromOffset(26, 26),
    BackgroundColor3 = Color3.fromRGB(75, 80, 95),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 18,
}, panel)
create("UICorner", {CornerRadius = UDim.new(1, 0)}, closeButton)

local function getTargetArena()
    local arenas = workspace:FindFirstChild("PlayerArenas")
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if arenas and root then
        for _, arena in ipairs(arenas:GetChildren()) do
            if arena:IsA("Model") then
                local boxCFrame, boxSize = arena:GetBoundingBox()
                local point = boxCFrame:PointToObjectSpace(root.Position)
                local half = boxSize / 2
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
    local ownerId = arena and tonumber(arena:GetAttribute("OwnerUserId"))
    local owned = arena and arena:GetAttribute("Major1Owned") == true
    local minorLevel = math.clamp(
        math.floor(tonumber(arena and arena:GetAttribute("Major1MinorLevel")) or 0),
        0,
        Config.Major1.MaximumMinorLevel
    )
    local speedLevel = math.floor(
        tonumber(arena and arena:GetAttribute("ConveyorSpeedLevel")) or 0
    )
    local unlockedBySpeed = speedLevel >= 1
    local boost = Config.Major1.StartingBoost
        + minorLevel * Config.Major1.BoostPerMinor
    local length = Config.Major1.StartingZoneLength
        + minorLevel * Config.Major1.ZoneLengthPerMinor
    local cost = Config.GetMajor1MinorCost(minorLevel)

    if not arena then
        details.Text = "Enter an arena to view its upgrades."
        majorButton.Text = "ARENA NOT FOUND"
        minorButton.Text = "ARENA NOT FOUND"
        majorButton.Active = false
        minorButton.Active = false
        return
    end

    if not owned then
        details.Text = unlockedBySpeed
            and "Unlocked for purchase after your first Conveyor Speed upgrade."
            or "Purchase your first Conveyor Speed upgrade to unlock this major."
        majorButton.Text = "UNLOCK ZONE  •  ƀ" .. formatNumber(Config.Major1.UnlockCost)
        majorButton.Active = unlockedBySpeed
            and (ownerId == player.UserId or money.Value >= Config.Major1.UnlockCost)
        majorButton.BackgroundColor3 = majorButton.Active
            and Color3.fromRGB(155, 65, 75)
            or Color3.fromRGB(75, 75, 85)
        minorButton.Text = "MINORS LOCKED"
        minorButton.Active = false
        minorButton.BackgroundColor3 = Color3.fromRGB(75, 75, 85)
        return
    end

    details.Text = string.format(
        "Minor level: %d/5\nZone boost: +%d studs/s  •  Length: %d studs",
        minorLevel, boost, length
    )
    majorButton.Text = "ZONE UNLOCKED"
    majorButton.Active = false
    majorButton.BackgroundColor3 = Color3.fromRGB(65, 125, 90)

    if cost then
        minorButton.Text = string.format(
            "MINOR %d  •  +1 SPEED / +2 LENGTH  •  ƀ%s",
            minorLevel + 1, formatNumber(cost)
        )
        minorButton.Active = ownerId == player.UserId or money.Value >= cost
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
closeButton.Activated:Connect(function()
    panel.Visible = false
end)
majorButton.Activated:Connect(function()
    if majorButton.Active then buyMajorEvent:FireServer() end
end)
minorButton.Activated:Connect(function()
    if minorButton.Active then buyMinorEvent:FireServer() end
end)

money.Changed:Connect(refresh)
player:GetAttributeChangedSignal("DataLoaded"):Connect(refresh)
local elapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
    elapsed += deltaTime
    if elapsed < 0.25 then return end
    elapsed = 0
    if panel.Visible then refresh() end
end)

refresh()
print("Major 1 upgrade panel loaded.")
