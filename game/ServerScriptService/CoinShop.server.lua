-- CoinShop.server.lua
-- Per-player purchases, queue processing, and purchase feedback.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinFactory = require(ReplicatedStorage:WaitForChild("CoinFactory"))

local function getOrCreateRemote(name)
    local remote = ReplicatedStorage:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = ReplicatedStorage
    end
    return remote
end

local buyCoinEvent = getOrCreateRemote("BuyCoinEvent")
local purchaseFeedback = getOrCreateRemote("PurchaseFeedback")

-- Internal server-only bridge used by AutoDispensing.server.lua.
local autoPurchaseRequest = ServerScriptService:FindFirstChild("RequestAutoCoinPurchase")
if not autoPurchaseRequest then
    autoPurchaseRequest = Instance.new("BindableFunction")
    autoPurchaseRequest.Name = "RequestAutoCoinPurchase"
    autoPurchaseRequest.Parent = ServerScriptService
end

local MAX_QUEUE_SIZE = 20
local SPAWN_CLEARANCE_X = 2.4
local SPAWN_CLEARANCE_Z = 2.2
local CHECK_INTERVAL = 0.1
local arenaQueues = {}
local padCooldowns = {}

local function sendFeedback(player, status, source)
    if source == "Auto" then return end
    if player and player.Parent == Players then
        purchaseFeedback:FireClient(player, status, source)
    end
end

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
                local coin = CoinFactory.Create(request.userId, spawnPoint.Position, arena)
                if coin then
                    sendFeedback(request.player, "success", request.source)
                else
                    local money = request.player:FindFirstChild("leaderstats")
                        and request.player.leaderstats:FindFirstChild("Money")
                    if money then money.Value += Config.Coin.SpawnCost end
                    sendFeedback(request.player, "failed", request.source)
                end
            else
                local money = request.player:FindFirstChild("leaderstats")
                    and request.player.leaderstats:FindFirstChild("Money")
                if money then money.Value += Config.Coin.SpawnCost end
                sendFeedback(request.player, "failed", request.source)
            end
        else
            task.wait(CHECK_INTERVAL)
        end
    end

    state.processing = false
end

local function purchaseCoin(player, source)
    source = source == "Pad" and "Pad" or (source == "Auto" and "Auto" or "GUI")

    if player:GetAttribute("DataLoaded") ~= true then
        sendFeedback(player, "failed", source)
        return false, "not_ready"
    end

    local arenas = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
    if not arena or arena:GetAttribute("OwnerUserId") ~= player.UserId then
        sendFeedback(player, "failed", source)
        return false, "no_arena"
    end

    local money = player:FindFirstChild("leaderstats")
        and player.leaderstats:FindFirstChild("Money")
    if not money or money.Value < Config.Coin.SpawnCost then
        sendFeedback(player, "failed", source)
        return false, "insufficient_funds"
    end

    local state = arenaQueues[arena]
    if not state or #state.pending >= MAX_QUEUE_SIZE then
        sendFeedback(player, "failed", source)
        return false, "queue_full"
    end

    local dispenser = arena:FindFirstChild("Conveyor")
        and arena.Conveyor:FindFirstChild("Dispenser")
    local spawnPoint = dispenser and dispenser:FindFirstChild("CoinSpawnPoint")
    if not spawnPoint then
        sendFeedback(player, "failed", source)
        return false, "not_ready"
    end

    -- If the dispenser is clear and no one is waiting, spawn immediately.
    if #state.pending == 0 and not state.processing and isDispenserClear(arena, spawnPoint) then
        local coin = CoinFactory.Create(player.UserId, spawnPoint.Position, arena)
        if coin then
            money.Value -= Config.Coin.SpawnCost
            sendFeedback(player, "success", source)
            return true, "spawned"
        else
            sendFeedback(player, "failed", source)
            return false, "spawn_failed"
        end
    end

    -- Otherwise accept the purchase into the queue and charge immediately.
    money.Value -= Config.Coin.SpawnCost
    table.insert(state.pending, {
        userId = player.UserId,
        player = player,
        source = source,
    })
    sendFeedback(player, "queued", source)
    task.spawn(processQueue, arena)
    return true, "queued"
end

autoPurchaseRequest.OnInvoke = function(player)
    if typeof(player) ~= "Instance" or not player:IsA("Player")
        or player.Parent ~= Players then
        return false, "invalid_player"
    end
    return purchaseCoin(player, "Auto")
end

local function setupArena(arena)
    if arenaQueues[arena] then return end
    local conveyor = arena:WaitForChild("Conveyor")
    local dispenser = conveyor:WaitForChild("Dispenser")
    dispenser:WaitForChild("CoinSpawnPoint")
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
    label.Name = "PurchasePadLabel"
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
        purchaseCoin(player, "Pad")
    end)
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(function(arena)
    task.spawn(setupArena, arena)
end)
for _, arena in ipairs(arenas:GetChildren()) do task.spawn(setupArena, arena) end

buyCoinEvent.OnServerEvent:Connect(function(player)
    purchaseCoin(player, "GUI")
end)

Players.PlayerRemoving:Connect(function(player)
    padCooldowns[player] = nil
    local arenasFolder = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenasFolder and arenasFolder:FindFirstChild("Arena_" .. player.UserId)
    if arena then arenaQueues[arena] = nil end
end)

print("Per-player coin shops, queues, and purchase feedback are ready.")
