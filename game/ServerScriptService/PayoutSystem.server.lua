-- PayoutSystem.server.lua
-- Awards each coin's payout to its owner and shows a floating money popup.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local coinsFolder = Workspace:WaitForChild("Coins")

local payoutFolder = Instance.new("Folder")
payoutFolder.Name = "PayoutZones"
payoutFolder.Parent = Workspace

local PAYOUT_COOLDOWN = Config.Payout.Cooldown
local lastPayout = {}

local function showMoneyPopup(coin, value)
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "MoneyPopup"
    billboard.Adornee = coin
    billboard.Size = UDim2.fromOffset(120, 45)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = coin

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "+$" .. tostring(value)
    label.TextColor3 = Color3.fromRGB(100, 255, 120)
    label.TextStrokeTransparency = 0.25
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = billboard

    local floatTween = TweenService:Create(
        billboard,
        TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {StudsOffset = Vector3.new(0, 4, 0)}
    )

    local fadeTween = TweenService:Create(
        label,
        TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {
            TextTransparency = 1,
            TextStrokeTransparency = 1,
        }
    )

    floatTween:Play()
    fadeTween:Play()
    Debris:AddItem(billboard, 0.7)
end

local function setupPlayer(player)
    -- Create leaderboard stats if they do not already exist.
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end

    local money = leaderstats:FindFirstChild("Money")
    if not money then
        money = Instance.new("IntValue")
        money.Name = "Money"
        money.Value = 0
        money.Parent = leaderstats
    end

    -- Give unowned starter coins to the first player who joins.
    for _, coin in ipairs(coinsFolder:GetChildren()) do
        if coin:GetAttribute("OwnerUserId") == nil then
            coin:SetAttribute("OwnerUserId", player.UserId)
        end
    end
end

Players.PlayerAdded:Connect(setupPlayer)

-- Also handle players who joined before this script started.
for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

-- If a coin is created later without an owner, assign it to the first player.
coinsFolder.ChildAdded:Connect(function(coin)
    if coin:GetAttribute("OwnerUserId") == nil then
        local player = Players:GetPlayers()[1]
        if player then
            coin:SetAttribute("OwnerUserId", player.UserId)
        end
    end
end)

local function awardPayout(hit)
    if not hit:IsA("BasePart") or hit.Parent ~= coinsFolder then
        return
    end

    local value = hit:GetAttribute("Value")
    local ownerUserId = hit:GetAttribute("OwnerUserId")

    if typeof(value) ~= "number" or typeof(ownerUserId) ~= "number" then
        return
    end

    local now = os.clock()
    local previousPayout = lastPayout[hit] or 0
    if now - previousPayout < PAYOUT_COOLDOWN then
        return
    end
    lastPayout[hit] = now

    local player = Players:GetPlayerByUserId(ownerUserId)
    if not player then
        return
    end

    local leaderstats = player:FindFirstChild("leaderstats")
    local money = leaderstats and leaderstats:FindFirstChild("Money")
    if money then
        money.Value += value
        showMoneyPopup(hit, value)
        print(player.Name .. " earned $" .. value .. " | Total: $" .. money.Value)
    end
end

local function createPayoutZone(name, position, size, rotationDegrees)
    local zone = Instance.new("Part")
    zone.Name = name
    zone.Size = size
    zone.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(rotationDegrees))
    zone.Anchored = true
    zone.CanCollide = false
    zone.CanTouch = true
    zone.Transparency = 1
    zone.Parent = payoutFolder

    zone.Touched:Connect(awardPayout)
end

-- Starter hitboxes for the three lower payout sections.
-- Their positions need visual adjustment once we can test in Studio.
createPayoutZone("LeftPayoutStrip", Vector3.new(-10, 5, 0), Vector3.new(11, 2, 3), -45)
createPayoutZone("BottomPayoutStrip", Vector3.new(0, 0.5, 0), Vector3.new(13, 2, 3), 0)
createPayoutZone("RightPayoutStrip", Vector3.new(10, 5, 0), Vector3.new(11, 2, 3), 45)

print("Owner-based payout system ready. Cooldown: " .. PAYOUT_COOLDOWN .. " seconds.")
