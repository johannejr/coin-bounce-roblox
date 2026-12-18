-- ArenaTeleporters.server.lua
-- Server-authoritative travel between the central hub and public player arenas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local arenasFolder = Workspace:WaitForChild("PlayerArenas")

local getDestinations = ReplicatedStorage:FindFirstChild("GetArenaDestinations")
if not getDestinations then
    getDestinations = Instance.new("RemoteFunction")
    getDestinations.Name = "GetArenaDestinations"
    getDestinations.Parent = ReplicatedStorage
end

local requestTeleport = ReplicatedStorage:FindFirstChild("RequestArenaTeleport")
if not requestTeleport then
    requestTeleport = Instance.new("RemoteEvent")
    requestTeleport.Name = "RequestArenaTeleport"
    requestTeleport.Parent = ReplicatedStorage
end

local lastTeleport = {}
local TELEPORT_COOLDOWN = 2

getDestinations.OnServerInvoke = function(player)
    local destinations = {}
    for _, target in ipairs(Players:GetPlayers()) do
        local arena = arenasFolder:FindFirstChild("Arena_" .. target.UserId)
        if arena and arena:GetAttribute("OwnerUserId") == target.UserId
            and arena:GetAttribute("ArenaExpansionReady") == true then
            table.insert(destinations, {
                UserId = target.UserId,
                Name = target.DisplayName,
                Username = target.Name,
                IsSelf = target == player,
            })
        end
    end
    table.sort(destinations, function(a, b)
        if a.IsSelf ~= b.IsSelf then return a.IsSelf end
        return string.lower(a.Name) < string.lower(b.Name)
    end)
    return destinations
end

requestTeleport.OnServerEvent:Connect(function(player, destinationUserId)
    local now = os.clock()
    if lastTeleport[player] and now - lastTeleport[player] < TELEPORT_COOLDOWN then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not character or not humanoid or humanoid.Health <= 0 or not root then
        return
    end

    local destinationCFrame
    if destinationUserId == "Hub" then
        destinationCFrame = CFrame.new(0, 4, 0)
    elseif typeof(destinationUserId) == "number" then
        local target = Players:GetPlayerByUserId(destinationUserId)
        local arena = target and arenasFolder:FindFirstChild("Arena_" .. destinationUserId)
        local spawnPoint = arena and arena:FindFirstChild("PlayerSpawnPoint")
        if not target or not arena or not spawnPoint
            or arena:GetAttribute("OwnerUserId") ~= destinationUserId
            or arena:GetAttribute("ArenaExpansionReady") ~= true then
            return
        end
        destinationCFrame = spawnPoint.CFrame * CFrame.new(0, 4, 0)
    else
        return
    end

    lastTeleport[player] = now
    character:PivotTo(destinationCFrame)
end)

Players.PlayerRemoving:Connect(function(player)
    lastTeleport[player] = nil
end)

print("Hub-to-arena teleporter service is ready.")
