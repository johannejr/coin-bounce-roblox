-- CoinShop.server.lua
-- Handles purchases from both the screen button and the physical shop pad.
-- Paid coins wait in a queue when the conveyor's dispenser area is occupied.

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

local MAX_QUEUE_SIZE = 20
local SPAWN_CLEARANCE_X = 2.4
local SPAWN_CLEARANCE_Z = 2.2
local CHECK_INTERVAL = 0.1

local pendingCoins = {}
local isProcessingQueue = false

local function isDispenserClear()
    for _, coin in ipairs(coinsFolder:GetChildren()) do
        if coin:IsA("BasePart") and coin.Name == "Coin" then
            local offset = coin.Position - spawnPoint.Position

            if math.abs(offset.X) < SPAWN_CLEARANCE_X
                and math.abs(offset.Z) < SPAWN_CLEARANCE_Z
                and math.abs(offset.Y) < 3 then
                return false
            end
        end
    end

    return true
end

local function processQueue()
    if isProcessingQueue then
        return
    end

    isProcessingQueue = true

    while #pendingCoins > 0 do
        if isDispenserClear() then
            local request = table.remove(pendingCoins, 1)
            CoinFactory.Create(request.userId, spawnPoint.Position)
            print("Dispensed a queued coin for user " .. request.userId)
        else
            -- The belt is occupied near the outlet, so pause dispensing.
            task.wait(CHECK_INTERVAL)
        end
    end

    isProcessingQueue = false
end

local function purchaseCoin(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return false
    end

    local leaderstats = player:FindFirstChild("leaderstats")
    local money = leaderstats and leaderstats:FindFirstChild("Money")

    if not money or money.Value < Config.Coin.SpawnCost then
        return false
    end

    if #pendingCoins >= MAX_QUEUE_SIZE then
        warn("Coin dispenser queue is full for " .. player.Name)
        return false
    end

    -- Charge once when the request is accepted into the dispenser queue.
    money.Value -= Config.Coin.SpawnCost
    table.insert(pendingCoins, {
        userId = player.UserId,
    })

    task.spawn(processQueue)
    print(player.Name .. " queued a coin for $" .. Config.Coin.SpawnCost)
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

print("Coin shop and queued dispenser are ready.")
