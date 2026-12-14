-- CoinFactory.lua
-- Creates coins in one consistent way for the spawner and shop.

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
    coin.Position = position or Vector3.new(0, 8, 0)
    coin.Anchored = false
    coin.CanCollide = true

    CoinColors.Apply(coin, 1)
    coin:SetAttribute("Value", Config.Coin.StartingValue)
    coin:SetAttribute("Level", 1)

    if ownerUserId then
        coin:SetAttribute("OwnerUserId", ownerUserId)
    end

    coin.Parent = coinsFolder
    return coin
end

return CoinFactory
