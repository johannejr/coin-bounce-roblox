-- ArenaExpansion.server.lua
-- Purchases and applies the standalone Arena Expansion upgrade, capped at 100x.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(RS:WaitForChild("Config"))
local ExpansionUtil = require(RS:WaitForChild("ArenaExpansionUtil"))
local arenas = Workspace:WaitForChild("PlayerArenas")
local checkPermission = SSS:WaitForChild("CheckArenaPermission")
local chargeUpgrade = SSS:WaitForChild("ChargeArenaUpgrade")
local feedback = RS:WaitForChild("PurchaseFeedback")
local layoutChanged = ServerStorage:WaitForChild("ArenaExpansionLayoutChanged")

local buyEvent = RS:FindFirstChild("BuyArenaExpansion")
if not buyEvent then
    buyEvent = Instance.new("RemoteEvent")
    buyEvent.Name = "BuyArenaExpansion"
    buyEvent.Parent = RS
end

local locks = {}

local function inside(player, arena)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local cf, size = arena:GetBoundingBox()
    local point = cf:PointToObjectSpace(root.Position)
    local half = size / 2
    return math.abs(point.X) <= half.X + 3
        and math.abs(point.Y) <= half.Y + 5
        and math.abs(point.Z) <= half.Z + 3
end

local function targetArena(player)
    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:IsA("Model") and inside(player, arena) then
            return arena
        end
    end
    return arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function purchase(player)
    if player:GetAttribute("DataLoaded") ~= true then
        feedback:FireClient(player, "failed", "GUI")
        return
    end

    local arena = targetArena(player)
    local ownerId = arena and tonumber(arena:GetAttribute("OwnerUserId"))
    local owner = ownerId and Players:GetPlayerByUserId(ownerId)
    if not arena or not owner or owner:GetAttribute("DataLoaded") ~= true
        or (player ~= owner and not inside(player, arena))
        or arena:GetAttribute("ArenaExpansionReady") ~= true or locks[arena] then
        feedback:FireClient(player, "failed", "GUI")
        return
    end

    locks[arena] = true
    local ok, bought = pcall(function()
        if not checkPermission:Invoke(player, owner.UserId, "UpgradeBase") then
            return false
        end

        local level = math.max(0, math.floor(
            tonumber(owner:GetAttribute("ArenaExpansionLevel")) or 0
        ))
        local cost = Config.GetArenaExpansionCost(level)
        if not cost then return false end

        if not chargeUpgrade:Invoke(player, owner.UserId, "UpgradeBase", cost) then
            return false
        end

        local newLevel = math.min(level + 1, Config.ArenaExpansion.MaximumLevel)
        local currentScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
        local newScale = math.min(
            currentScale * Config.ArenaExpansion.ScaleMultiplier,
            Config.ArenaExpansion.MaximumScale
        )
        local scaleFactor = newScale / currentScale
        if not ExpansionUtil.ScaleArena(arena, scaleFactor) then
            return false
        end

        owner:SetAttribute("ArenaExpansionLevel", newLevel)
        arena:SetAttribute("ArenaExpansionLevel", newLevel)
        arena:SetAttribute("ArenaExpansionAppliedLevel", newLevel)
        arena:SetAttribute(
            "ArenaExpansionScale",
            newScale
        )

        layoutChanged:Fire()
        return true
    end)
    locks[arena] = nil

    if not ok or not bought then
        if not ok then warn("Arena Expansion purchase error: " .. tostring(bought)) end
        feedback:FireClient(player, "failed", "GUI")
        return
    end

    feedback:FireClient(player, "success", "GUI")
end

buyEvent.OnServerEvent:Connect(purchase)

print("Standalone Arena Expansion system is ready.")
