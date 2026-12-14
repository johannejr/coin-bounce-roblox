-- CoinSpawner.server.lua
-- Creates one simple physics-based coin when the server starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CoinColors = require(ReplicatedStorage:WaitForChild("CoinColors"))

-- Keep spawned coins together in one folder in Workspace.
local coinsFolder = Instance.new("Folder")
coinsFolder.Name = "Coins"
coinsFolder.Parent = workspace

local function createCoin()
    local coin = Instance.new("Part")
    coin.Name = "Coin"
    coin.Shape = Enum.PartType.Ball
    coin.Size = Vector3.new(2, 2, 2)
    coin.Position = Vector3.new(0, 8, 0)

    coin.Anchored = false
    coin.CanCollide = true
    CoinColors.Apply(coin, 1)

    coin:SetAttribute("Value", Config.Coin.StartingValue)
    coin:SetAttribute("Level", 1)

    coin.Parent = coinsFolder
    return coin
end

local firstCoin = createCoin()
print("Spawned a Level 1 coin worth $" .. firstCoin:GetAttribute("Value"))
