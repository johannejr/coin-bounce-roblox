-- ConveyorSpeedUpgrade.server.lua
-- Purchases the shared Conveyor Speed stat for the arena the player is using.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local arenas = Workspace:WaitForChild("PlayerArenas")
local checkPermission = ServerScriptService:WaitForChild("CheckArenaPermission")
local chargeUpgrade = ServerScriptService:WaitForChild("ChargeArenaUpgrade")

local buyEvent = ReplicatedStorage:FindFirstChild("BuyConveyorSpeedUpgrade")
if not buyEvent then
    buyEvent = Instance.new("RemoteEvent")
    buyEvent.Name = "BuyConveyorSpeedUpgrade"
    buyEvent.Parent = ReplicatedStorage
end

local purchaseFeedback = ReplicatedStorage:WaitForChild("PurchaseFeedback")
local arenaLocks = {}

local function getOwner(arena)
    local ownerUserId = tonumber(arena:GetAttribute("OwnerUserId"))
    return ownerUserId and Players:GetPlayerByUserId(ownerUserId)
end

local function isInsideArena(player, arena)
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

local function findTargetArena(player)
    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:IsA("Model") and isInsideArena(player, arena) then
            return arena
        end
    end
    return arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function applySpeed(arena, owner)
    local level = math.clamp(
        math.floor(tonumber(owner:GetAttribute("ConveyorSpeedLevel")) or 0),
        0,
        Config.Conveyor.MaximumSpeedUpgradeLevel
    )
    local major2Bonus = math.clamp(
        math.floor(tonumber(owner:GetAttribute("Major2MinorLevel")) or 0),
        0,
        Config.Major2.MaximumMinorLevel
    ) * Config.Major2.SpeedPerMinor
    local speed = math.min(
        Config.Conveyor.StartingSpeed
            + level * Config.Conveyor.SpeedUpgradeIncrement
            + major2Bonus,
        Config.Conveyor.MaximumSpeed + Config.Major2.MaximumMinorLevel
    )

    arena:SetAttribute("ConveyorSpeedLevel", level)
    arena:SetAttribute("ConveyorSpeed", speed)

    local conveyor = arena:FindFirstChild("Conveyor")
    if not conveyor then return end

    for _, descendant in ipairs(conveyor:GetDescendants()) do
        if descendant:IsA("BasePart")
            and (descendant.Name == "Belt" or descendant.Name == "Belt_2") then
            descendant:SetAttribute("Speed", speed)
        end
    end
end

local function syncPlayerArena(player)
    if player:GetAttribute("DataLoaded") ~= true then return end
    local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
    if arena then
        applySpeed(arena, player)
    end
end

local function watchPlayer(player)
    player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
        if player:GetAttribute("DataLoaded") == true then
            syncPlayerArena(player)
        end
    end)
    syncPlayerArena(player)
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
    watchPlayer(player)
end

arenas.ChildAdded:Connect(function(arena)
    task.spawn(function()
        local owner = getOwner(arena)
        if not owner then return end

        while owner.Parent == Players and owner:GetAttribute("DataLoaded") ~= true do
            task.wait(0.1)
        end

        if owner.Parent == Players and arena.Parent == arenas then
            applySpeed(arena, owner)
        end
    end)
end)

local function purchase(player)
    if player:GetAttribute("DataLoaded") ~= true then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end

    local arena = findTargetArena(player)
    local owner = arena and getOwner(arena)
    if not arena or not owner or owner:GetAttribute("DataLoaded") ~= true then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end

    if player ~= owner and not isInsideArena(player, arena) then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end

    if arenaLocks[arena] then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end
    arenaLocks[arena] = true

    local callSucceeded, purchased, reason = pcall(function()
        if not checkPermission:Invoke(player, owner.UserId, "UpgradeBase") then
            return false, "no_permission"
        end

        local currentLevel = math.clamp(
            math.floor(tonumber(owner:GetAttribute("ConveyorSpeedLevel")) or 0),
            0,
            Config.Conveyor.MaximumSpeedUpgradeLevel
        )
        local cost = Config.GetConveyorSpeedUpgradeCost(currentLevel)
        if not cost then
            return false, "maxed"
        end

        local charged, chargeReason = chargeUpgrade:Invoke(
            player, owner.UserId, "UpgradeBase", cost
        )
        if not charged then
            return false, chargeReason or "charge_failed"
        end

        owner:SetAttribute("ConveyorSpeedLevel", currentLevel + 1)
        applySpeed(arena, owner)
        return true, "purchased"
    end)

    arenaLocks[arena] = nil

    if not callSucceeded or purchased ~= true then
        if not callSucceeded then
            warn("Conveyor speed purchase errored: " .. tostring(purchased))
        end
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end

    purchaseFeedback:FireClient(player, "success", "GUI")
end

buyEvent.OnServerEvent:Connect(purchase)

print("Shared Conveyor Speed upgrade system is ready.")
