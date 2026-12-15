-- CoinShop.server.lua
-- Handles purchases from both the screen button and the physical shop pad.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinFactory = require(ReplicatedStorage:WaitForChild("CoinFactory"))

local coinsFolder = workspace:WaitForChild("Coins")
local spawnPoint = workspace:WaitForChild("Arena")
    :WaitForChild("Conveyor")
    :WaitForChild("Dispenser")
    :WaitForChild("CoinSpawnPoint")

local buyCoinEvent = Instance.new("RemoteEvent")
buyCoinEvent.Name = "BuyCoinEvent"
buyCoinEvent.Parent = ReplicatedStorage

local function purchaseCoin(player)
    local leaderstats = player:FindFirstChild("leaderstats")
    local money = leaderstats and leaderstats:FindFirstChild("Money")

    if not money or money.Value < Config.Coin.SpawnCost then
        return false
    end

    -- Charge first, then create the coin at the dispenser outlet.
    money.Value -= Config.Coin.SpawnCost

    CoinFactory.Create(player.UserId, spawnPoint.Position)
    print(player.Name .. " bought a coin for $" .. Config.Coin.SpawnCost)
    return true
end

-- Screen-button purchases.
buyCoinEvent.OnServerEvent:Connect(function(player)
    purchaseCoin(player)
end)

-- Physical purchase pad.
local pad = Instance.new("Part")
pad.Name = "CoinPurchasePad"
pad.Size = Vector3.new(8, 1, 4)
pad.Position = Vector3.new(0, 1, -11)
pad.Anchored = true
pad.CanCollide = true
pad.Material = Enum.Material.Neon
pad.Color = Color3.fromRGB(70, 220, 120)
pad.Parent = workspace

local padSign = Instance.new("BillboardGui")
padSign.Name = "PurchasePadSign"
padSign.Size = UDim2.fromOffset(180, 50)
padSign.StudsOffset = Vector3.new(0, 3, 0)
padSign.AlwaysOnTop = true
padSign.Adornee = pad
padSign.Parent = pad

local padLabel = Instance.new("TextLabel")
padLabel.Size = UDim2.fromScale(1, 1)
padLabel.BackgroundTransparency = 1
padLabel.Text = "BUY COIN - $" .. Config.Coin.SpawnCost
padLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
padLabel.TextStrokeTransparency = 0.2
padLabel.TextScaled = true
padLabel.Font = Enum.Font.GothamBold
padLabel.Parent = padSign

local padCooldowns = {}

pad.Touched:Connect(function(hit)
    local character = hit.Parent
    local player = Players:GetPlayerFromCharacter(character)

    if not player then
        return
    end

    local now = os.clock()
    if now - (padCooldowns[player] or 0) < 1 then
        return
    end

    padCooldowns[player] = now
    purchaseCoin(player)
end)

Players.PlayerRemoving:Connect(function(player)
    padCooldowns[player] = nil
end)

print("Coin shop is ready.")
