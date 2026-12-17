-- RebirthSystem.server.lua
-- Validates rebirth requests and only resets the requesting player's arena.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ServerScriptService = game:GetService("ServerScriptService")
local checkPermission = ServerScriptService:WaitForChild("CheckArenaPermission")

local rebirthRequest = ReplicatedStorage:FindFirstChild("RebirthRequest")
if not rebirthRequest then
    rebirthRequest = Instance.new("RemoteEvent")
    rebirthRequest.Name = "RebirthRequest"
    rebirthRequest.Parent = ReplicatedStorage
end

local rebirthInProgress = {}

local function setupPlayer(player)
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end

    local rebirths = leaderstats:FindFirstChild("Rebirths")
    if not rebirths then
        rebirths = Instance.new("IntValue")
        rebirths.Name = "Rebirths"
        rebirths.Value = 0
        rebirths.Parent = leaderstats
    end

    if player:GetAttribute("AutoDispensingUnlocked") == nil then
        player:SetAttribute("AutoDispensingUnlocked",
            rebirths.Value >= Config.Rebirth.AutoDispensingUnlock)
    end
    player:SetAttribute("RebirthBoost", Config.GetRebirthBoost(rebirths.Value))
    if player:GetAttribute("DispenseSpeedLevel") == nil then
        player:SetAttribute("DispenseSpeedLevel", 0)
    end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end

local function performRebirth(visitor, ownerUserId)
    ownerUserId = tonumber(ownerUserId) or visitor.UserId
    local player = Players:GetPlayerByUserId(ownerUserId)
    if not player or player:GetAttribute("DataLoaded") ~= true then return end
    if not checkPermission:Invoke(visitor, ownerUserId, "Rebirth") then return end
    if rebirthInProgress[player] then return end
    rebirthInProgress[player] = true

    local leaderstats = player:FindFirstChild("leaderstats")
    local money = leaderstats and leaderstats:FindFirstChild("Money")
    local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths")
    local arenaFolder = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenaFolder and arenaFolder:FindFirstChild("Arena_" .. player.UserId)
    local coins = arena and arena:FindFirstChild("Coins")

    if not money or not rebirths or not coins then
        rebirthInProgress[player] = nil
        return
    end

    local nextRebirth = rebirths.Value + 1
    local requirement = Config.GetRebirthRequirement(nextRebirth)
    if not requirement or money.Value < requirement then
        rebirthInProgress[player] = nil
        return
    end

    local bonus = Config.GetRebirthBonus(money.Value)
    for _, coin in ipairs(coins:GetChildren()) do coin:Destroy() end

    rebirths.Value = nextRebirth
    money.Value = bonus
    if nextRebirth >= Config.Rebirth.AutoDispensingUnlock then
        player:SetAttribute("AutoDispensingUnlocked", true)
    end
    player:SetAttribute("DispenseSpeedLevel", 0)
    player:SetAttribute("RebirthBoost", Config.GetRebirthBoost(nextRebirth))

    print(player.Name .. " rebirthed to " .. nextRebirth .. " | Bonus: ƀ" .. bonus)
    rebirthInProgress[player] = nil
end

rebirthRequest.OnServerEvent:Connect(performRebirth)
Players.PlayerRemoving:Connect(function(player) rebirthInProgress[player] = nil end)

print("Per-player rebirth system is ready.")
