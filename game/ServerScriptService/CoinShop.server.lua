-- CoinShop.server.lua
-- Per-arena coin purchases, visitor permissions, shared costs, queues, and feedback.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinFactory = require(ReplicatedStorage:WaitForChild("CoinFactory"))
local checkPermission = ServerScriptService:WaitForChild("CheckArenaPermission")
local chargeUpgrade = ServerScriptService:WaitForChild("ChargeArenaUpgrade")

local function getOrCreateRemote(name)
    local item = ReplicatedStorage:FindFirstChild(name)
    if not item then
        item = Instance.new("RemoteEvent")
        item.Name = name
        item.Parent = ReplicatedStorage
    end
    return item
end

local buyCoinEvent = getOrCreateRemote("BuyCoinEvent")
local purchaseFeedback = getOrCreateRemote("PurchaseFeedback")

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

local function getMoney(player)
    local stats = player and player:FindFirstChild("leaderstats")
    return stats and stats:FindFirstChild("Money")
end

local function isPlayerInsideArena(player, arena)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false end

    local boxCFrame, boxSize = arena:GetBoundingBox()
    local point = boxCFrame:PointToObjectSpace(root.Position)
    local half = boxSize / 2
    return math.abs(point.X) <= half.X + 3
        and math.abs(point.Y) <= half.Y + 5
        and math.abs(point.Z) <= half.Z + 3
end

local function findArenaForPlayer(player)
    local arenas = Workspace:FindFirstChild("PlayerArenas")
    if not arenas then return nil end

    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:IsA("Model") and isPlayerInsideArena(player, arena) then
            return arena
        end
    end
    return nil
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

local function refundPurchase(request)
    local owner = Players:GetPlayerByUserId(request.ownerUserId)
    local buyer = request.player
    local cost = Config.Coin.SpawnCost

    if buyer == owner then
        local money = getMoney(buyer)
        if money then money.Value += cost end
        return
    end

    local visitorShare = math.ceil(cost * 0.01)
    local ownerShare = cost - visitorShare
    local visitorMoney = getMoney(buyer)
    local ownerMoney = getMoney(owner)
    if visitorMoney then visitorMoney.Value += visitorShare end
    if ownerMoney then ownerMoney.Value += ownerShare end
end

local function processQueue(arena)
    local state = arenaQueues[arena]
    if not state or state.processing then return end
    state.processing = true

    while arena.Parent and #state.pending > 0 do
        local dispenser = arena:FindFirstChild("Conveyor")
            and arena.Conveyor:FindFirstChild("Dispenser")
        local spawnPoint = dispenser and dispenser:FindFirstChild("CoinSpawnPoint")
        if not spawnPoint then
            local request = table.remove(state.pending, 1)
            refundPurchase(request)
            sendFeedback(request.player, "failed", request.source)
        elseif isDispenserClear(arena, spawnPoint) then
            local request = table.remove(state.pending, 1)
            local ownerUserId = arena:GetAttribute("OwnerUserId")
            if ownerUserId == request.ownerUserId then
                local coin = CoinFactory.Create(ownerUserId, spawnPoint.Position, arena)
                if coin then
                    sendFeedback(request.player, "success", request.source)
                else
                    refundPurchase(request)
                    sendFeedback(request.player, "failed", request.source)
                end
            else
                refundPurchase(request)
                sendFeedback(request.player, "failed", request.source)
            end
        else
            task.wait(CHECK_INTERVAL)
        end
    end

    state.processing = false
end

local function purchaseCoin(player, source, requestedOwnerUserId)
    source = source == "Pad" and "Pad" or (source == "Auto" and "Auto" or "GUI")

    if player:GetAttribute("DataLoaded") ~= true then
        sendFeedback(player, "failed", source)
        return false, "not_ready"
    end

    local arenas = Workspace:FindFirstChild("PlayerArenas")
    local arena
    if requestedOwnerUserId ~= nil then
        local ownerUserId = tonumber(requestedOwnerUserId)
        if not ownerUserId or ownerUserId % 1 ~= 0 then
            sendFeedback(player, "failed", source)
            return false, "invalid_arena"
        end
        arena = arenas and arenas:FindFirstChild("Arena_" .. ownerUserId)
    elseif source == "Auto" then
        arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
    else
        arena = findArenaForPlayer(player)
        if not arena then
            arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
        end
    end

    local ownerUserId = arena and tonumber(arena:GetAttribute("OwnerUserId"))
    local owner = ownerUserId and Players:GetPlayerByUserId(ownerUserId)
    if not arena or not owner or owner:GetAttribute("DataLoaded") ~= true then
        sendFeedback(player, "failed", source)
        return false, "no_arena"
    end

    if player ~= owner and not isPlayerInsideArena(player, arena) then
        sendFeedback(player, "failed", source)
        return false, "not_in_arena"
    end

    if not checkPermission:Invoke(player, ownerUserId, "UpgradeBase") then
        sendFeedback(player, "failed", source)
        return false, "no_permission"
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

    local charged, chargeReason = chargeUpgrade:Invoke(
        player, ownerUserId, "UpgradeBase", Config.Coin.SpawnCost
    )
    if not charged then
        sendFeedback(player, "failed", source)
        return false, chargeReason or "insufficient_funds"
    end

    local request = {
        player = player,
        buyerUserId = player.UserId,
        ownerUserId = ownerUserId,
        source = source,
    }

    if #state.pending == 0 and not state.processing
        and isDispenserClear(arena, spawnPoint) then
        local coin = CoinFactory.Create(ownerUserId, spawnPoint.Position, arena)
        if coin then
            sendFeedback(player, "success", source)
            return true, "spawned"
        end

        refundPurchase(request)
        sendFeedback(player, "failed", source)
        return false, "spawn_failed"
    end

    table.insert(state.pending, request)
    sendFeedback(player, "queued", source)
    task.spawn(processQueue, arena)
    return true, "queued"
end

autoPurchaseRequest.OnInvoke = function(player)
    if typeof(player) ~= "Instance" or not player:IsA("Player")
        or player.Parent ~= Players then
        return false, "invalid_player"
    end
    return purchaseCoin(player, "Auto", player.UserId)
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
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    pad.CFrame = arena:GetPivot() * CFrame.new(0, expansionScale, -11 * expansionScale)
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
        if not player then return end

        local now = os.clock()
        local cooldownKey = tostring(player.UserId) .. ":" .. tostring(arena:GetAttribute("OwnerUserId"))
        if now - (padCooldowns[cooldownKey] or 0) < 1 then return end
        padCooldowns[cooldownKey] = now
        purchaseCoin(player, "Pad", arena:GetAttribute("OwnerUserId"))
    end)
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(function(arena)
    task.spawn(setupArena, arena)
end)
for _, arena in ipairs(arenas:GetChildren()) do task.spawn(setupArena, arena) end

buyCoinEvent.OnServerEvent:Connect(function(player, ownerUserId)
    purchaseCoin(player, "GUI", ownerUserId)
end)

Players.PlayerRemoving:Connect(function(player)
    for key in pairs(padCooldowns) do
        if string.find(key, tostring(player.UserId), 1, true) then
            padCooldowns[key] = nil
        end
    end

    local arenasFolder = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenasFolder and arenasFolder:FindFirstChild("Arena_" .. player.UserId)
    local state = arena and arenaQueues[arena]
    if state then
        -- Pending visitor purchases are refunded if the arena owner leaves
        -- before their queued coins can be spawned.
        for _, request in ipairs(state.pending) do
            refundPurchase(request)
            sendFeedback(request.player, "failed", request.source)
        end
        state.pending = {}
        arenaQueues[arena] = nil
    end
end)

print("Per-arena coin shops, visitor permissions, and shared-cost queues are ready.")
