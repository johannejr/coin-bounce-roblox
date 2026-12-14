-- CoinSpawner.server.lua
-- Creates the starter coin when the server starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoinFactory = require(ReplicatedStorage:WaitForChild("CoinFactory"))

local firstCoin = CoinFactory.Create(nil, Vector3.new(0, 8, 0))
print("Spawned a Level 1 coin worth $" .. firstCoin:GetAttribute("Value"))
