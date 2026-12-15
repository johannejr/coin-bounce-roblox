-- CoinFactory.lua
-- Creates coins in one consistent way for the spawner and shop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinColors = require(ReplicatedStorage:WaitForChild("CoinColors"))

-- Create the shared folder if it does not exist yet.
local coinsFolder = workspace:FindFirstChild("Coins")
if not coinsFolder then
    coinsFolder = Instance.new("Folder")
    coinsFolder.Name = "Coins"
    coinsFolder.Parent = workspace
end

local CoinFactory = {}

function CoinFactory.Create(ownerUserId, position)
    local coin = Instance.new("Part")
    coin.Name = "Coin"
    coin.Shape = Enum.PartType.Cylinder

    -- Roblox cylinders have their circular faces along local X.
    -- Rotate the cylinder so its circular face points upward.
    local spawnPosition = position or Vector3.new(0, 8, 0)
    coin.CFrame = CFrame.new(spawnPosition)
        * CFrame.Angles(0, 0, math.rad(90))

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

    if ownerUserId then
        coin:SetAttribute("OwnerUserId", ownerUserId)
    end

    coin.Parent = coinsFolder
    return coin
end

return CoinFactory
