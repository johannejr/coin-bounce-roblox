-- CoinSpawner.server.lua
-- Gives each player one starter coin inside their own arena.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoinFactory = require(ReplicatedStorage:WaitForChild("CoinFactory"))

local function spawnStarterCoin(arena)
    local ownerUserId = arena:GetAttribute("OwnerUserId")
    local player = Players:GetPlayerByUserId(ownerUserId)
    if not player then return end

    local deadline = os.clock() + 30
    while player.Parent and player:GetAttribute("DataLoaded") ~= true
        and os.clock() < deadline do
        task.wait(0.1)
    end
    if not player.Parent or player:GetAttribute("DataLoaded") ~= true then return end

    local dispenser = arena:WaitForChild("Conveyor"):WaitForChild("Dispenser")
    local spawnPoint = dispenser:WaitForChild("CoinSpawnPoint")
    local coin = CoinFactory.Create(ownerUserId, spawnPoint.Position + Vector3.new(0, 2, 0), arena)
    if coin then
        print("Spawned a starter coin for " .. player.Name)
    end
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(function(arena)
    task.spawn(spawnStarterCoin, arena)
end)
for _, arena in ipairs(arenas:GetChildren()) do task.spawn(spawnStarterCoin, arena) end

print("Per-player starter coin spawner is ready.")
