-- ArenaProvisioner.server.lua
-- Clones the completed arena template and assigns one isolated arena per player.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))\nlocal ExpansionUtil = require(ReplicatedStorage:WaitForChild("ArenaExpansionUtil"))
local template = workspace:WaitForChild("Arena")

-- Wait until all template-building scripts have finished their work.
template:WaitForChild("Conveyor"):WaitForChild("Dispenser"):WaitForChild("CoinSpawnPoint")
template:WaitForChild("CoinChute")
template:WaitForChild("PayoutZones")

local templateStore = ServerStorage:FindFirstChild("ArenaTemplate")
if templateStore then
    templateStore:Destroy()
end
template.Name = "ArenaTemplate"
template.Parent = ServerStorage

local arenasFolder = workspace:FindFirstChild("PlayerArenas")
if not arenasFolder then
    arenasFolder = Instance.new("Folder")
    arenasFolder.Name = "PlayerArenas"
    arenasFolder.Parent = workspace
end

local templateRadius = Config.Arena.Radius
local ARENA_RING_RADIUS = 85
local nextSlot = 0
local playerArenas = {}

local ARENAS_PER_RING = 12
local function getArenaCFrame(slot)
    local ringIndex = math.floor((slot - 1) / ARENAS_PER_RING)
    local slotInRing = (slot - 1) % ARENAS_PER_RING
    local angle = slotInRing * (2 * math.pi / ARENAS_PER_RING)
    local ringRadius = ARENA_RING_RADIUS + ringIndex * 55
    local position = Vector3.new(
        math.cos(angle) * ringRadius,
        0,
        math.sin(angle) * ringRadius
    )
    return CFrame.lookAt(position, Vector3.new(0, 0, 0))
end

local function placeCharacter(player, character)
    local arena = playerArenas[player]
    if not arena or not character.Parent then
        return
    end

    local spawnPoint = arena:FindFirstChild("PlayerSpawnPoint")
    if spawnPoint then
        character:PivotTo(spawnPoint.CFrame * CFrame.new(0, 3, 0))
    end
end

local function applyOwnerIdentity(player, arena)
    local sign = arena:FindFirstChild("OwnerNameSign")
    local surface = sign and sign:FindFirstChild("OwnerNameSurface")
    local nameLabel = surface and surface:FindFirstChild("OwnerNameLabel")
    if nameLabel then
        nameLabel.Text = "@" .. player.Name
    end

    local avatarPlate = arena:FindFirstChild("OwnerAvatarPlate")
    local avatarSurface = avatarPlate and avatarPlate:FindFirstChild("OwnerAvatarSurface")
    local avatarImage = avatarSurface and avatarSurface:FindFirstChild("AvatarImage")
    if not avatarImage then return end

    task.spawn(function()
        local success, imageUrl = pcall(function()
            local content, _isReady = Players:GetUserThumbnailAsync(
                player.UserId,
                Enum.ThumbnailType.HeadShot,
                Enum.ThumbnailSize.Size420x420
            )
            return content
        end)

        if success and avatarImage.Parent and arena.Parent then
            avatarImage.Image = imageUrl
        elseif not success then
            warn("Could not load owner avatar for " .. player.Name .. ": " .. tostring(imageUrl))
        end
    end)
end

local function createArena(player)
    if playerArenas[player] then
        return playerArenas[player]
    end

    nextSlot += 1
    local arena = template:Clone()
    arena.Name = "Arena_" .. player.UserId
    arena:SetAttribute("OwnerUserId", player.UserId)
    arena:SetAttribute("OwnerName", player.Name)
    arena.Parent = arenasFolder
    arena:PivotTo(getArenaCFrame(nextSlot))
    applyOwnerIdentity(player, arena)

    local coins = Instance.new("Folder")
    coins.Name = "Coins"
    coins.Parent = arena

    playerArenas[player] = arena
    player:SetAttribute("ArenaName", arena.Name)

    player.CharacterAdded:Connect(function(character)
        task.defer(placeCharacter, player, character)
    end)
    if player.Character then
        task.defer(placeCharacter, player, player.Character)
    end

    print("Created private arena for " .. player.Name)
    return arena
end

Players.PlayerAdded:Connect(createArena)
Players.PlayerRemoving:Connect(function(player)
    local arena = playerArenas[player]
    if arena then
        arena:Destroy()
        playerArenas[player] = nil
    end
end)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(createArena, player)
end

print("Per-player arena provisioner is ready.")
