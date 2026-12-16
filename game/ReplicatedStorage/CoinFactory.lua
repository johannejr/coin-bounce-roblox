-- CoinFactory.lua
-- Creates coins inside the correct player's private arena.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinColors = require(ReplicatedStorage:WaitForChild("CoinColors"))

local CoinFactory = {}

local function findArena(ownerUserId)
    local arenas = workspace:FindFirstChild("PlayerArenas")
    if not arenas then
        return nil
    end

    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:GetAttribute("OwnerUserId") == ownerUserId then
            return arena
        end
    end
    return nil
end

function CoinFactory.Create(ownerUserId, position, arena)
    arena = arena or findArena(ownerUserId)
    if not arena then
        warn("Cannot create coin: owner's arena is not ready.")
        return nil
    end

    local coinsFolder = arena:FindFirstChild("Coins")
    if not coinsFolder then
        warn("Cannot create coin: arena has no Coins folder.")
        return nil
    end

    local coin = Instance.new("Part")
    coin.Name = "Coin"
    coin.Shape = Enum.PartType.Cylinder

    local spawnPosition = position or Vector3.new(0, 8, 0)
    coin.CFrame = CFrame.new(spawnPosition) * CFrame.Angles(0, 0, math.rad(90))
    coin.Anchored = false
    coin.CanCollide = true
    CoinColors.Apply(coin, 1)

    local startingValue = Config.Coin.StartingValue
    if ownerUserId then
        local owner = Players:GetPlayerByUserId(ownerUserId)
        local rebirthCount = owner and owner:FindFirstChild("leaderstats")
            and owner.leaderstats:FindFirstChild("Rebirths")
        if rebirthCount then
            startingValue = math.floor(
                startingValue * Config.GetRebirthBoost(rebirthCount.Value)
            )
        end
    end

    coin:SetAttribute("Value", startingValue)
    coin:SetAttribute("Level", 1)
    coin:SetAttribute("OwnerUserId", ownerUserId)
    coin.Parent = coinsFolder
    return coin
end

return CoinFactory
