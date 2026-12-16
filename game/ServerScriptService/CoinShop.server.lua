-- CoinShop.server.lua
-- Each player gets a purchase pad and a dispenser queue inside their own arena.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinFactory = require(ReplicatedStorage:WaitForChild("CoinFactory"))

local buyCoinEvent = ReplicatedStorage:FindFirstChild("BuyCoinEvent")
if not buyCoinEvent then
    buyCoinEvent = Instance.new("RemoteEvent")
    buyCoinEvent.Name = "BuyCoinEvent"
    buyCoinEvent.Parent = ReplicatedStorage
end

local MAX_QUEUE_SIZE = 20
local SPAWN_CLEARANCE_X = 2.4
local SPAWN_CLEARANCE_Z = 2.2
local CHECK_INTERVAL = 0.1
local arenaQueues = {}
local padCooldowns = {}

local function isDispenserClear(arena, spawnPoint)
    local coins = arena:FindFirstChild("Coins")
    if not coins then return false end

    for _, coin in ipairs(coins:GetChildren()) do
        if coin:IsA("BasePart") and coin.Name == "Coin" then
            local offset = spawnPoint.CFrame:PointToObjectSpace(coin.Position)
            if math.abs(offset.X) < SPAWN_CLEARANCE_X
                and math.abs(offset.Z) < SPAWN_CLEARANCE_Z
                and math.abs(offset.Y) < 3 then
                return false
            end
        end
    end
    return true
end

local function processQueue(arena)
    local state = arenaQueues[arena]
    if not state or state.processing then return end
    state.processing = true

    while arena.Parent and #state.pending > 0 do
        local dispenser = arena:FindFirstChild("Conveyor")
            and arena.Conveyor:FindFirstChild("Dispenser")
        local spawnPoint = dispenser and dispenser:FindFirstChild("CoinSpawnPoint")
        if not spawnPoint then break end

        if isDispenserClear(arena, spawnPoint) then
            local request = table.remove(state.pending, 1)
            if request.userId == arena:GetAttribute("OwnerUserId") then
                CoinFactory.Create(request.userId, spawnPoint.Position, arena)
            end
        else
            task.wait(CHECK_INTERVAL)
        end
    end

    state.processing = false
end

local function purchaseCoin(player)
    if player:GetAttribute("DataLoaded") ~= true then return false end
    local arenas = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
    if not arena or arena:GetAttribute("OwnerUserId") ~= player.UserId then return false end

    local money = player:FindFirstChild("leaderstats")
        and player.leaderstats:FindFirstChild("Money")
    if not money or money.Value < Config.Coin.SpawnCost then return false end

    local state = arenaQueues[arena]
    if not state or #state.pending >= MAX_QUEUE_SIZE then
        warn("Dispenser queue is full for " .. player.Name)
        return false
    end

    money.Value -= Config.Coin.SpawnCost
    table.insert(state.pending, {userId = player.UserId})
    task.spawn(processQueue, arena)
    return true
end

local function setupArena(arena)
    if arenaQueues[arena] then return end
    local conveyor = arena:WaitForChild("Conveyor")
    local dispenser = conveyor:WaitForChild("Dispenser")
    local spawnPoint = dispenser:WaitForChild("CoinSpawnPoint")
    arenaQueues[arena] = {pending = {}, processing = false}

    local pad = Instance.new("Part")
    pad.Name = "CoinPurchasePad"
    pad.Size = Vector3.new(8, 1, 4)
    pad.CFrame = arena:GetPivot() * CFrame.new(0, 1, -11)
    pad.Anchored = true
    pad.CanCollide = true
    pad.Material = Enum.Material.Neon
    pad.Color = Color3.fromRGB(70, 220, 120)
    pad.Parent = arena

    local sign = Instance.new("BillboardGui")
    sign.Name = "PurchasePadSign"
    sign.Size = UDim2.fromOffset(180, 50)
    sign.StudsOffset = Vector3.new(0, 3, 0)
    sign.AlwaysOnTop = true
    sign.Adornee = pad
    sign.Parent = pad

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "BUY COIN - ƀ" .. Config.Coin.SpawnCost
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.2
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = sign

    pad.Touched:Connect(function(hit)
        local character = hit:FindFirstAncestorOfClass("Model")
        local player = character and Players:GetPlayerFromCharacter(character)
        if not player or player.UserId ~= arena:GetAttribute("OwnerUserId") then return end

        local now = os.clock()
        if now - (padCooldowns[player] or 0) < 1 then return end
        padCooldowns[player] = now
        purchaseCoin(player)
    end)
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(function(arena)
    task.spawn(setupArena, arena)
end)
for _, arena in ipairs(arenas:GetChildren()) do task.spawn(setupArena, arena) end

buyCoinEvent.OnServerEvent:Connect(purchaseCoin)

Players.PlayerRemoving:Connect(function(player)
    padCooldowns[player] = nil
    local arenas = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
    if arena then arenaQueues[arena] = nil end
end)

print("Per-player coin shops and dispenser queues are ready.")
