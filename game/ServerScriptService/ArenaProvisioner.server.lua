-- ArenaProvisioner.server.lua
-- Clones the completed arena template and assigns one isolated arena per player.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ExpansionUtil = require(ReplicatedStorage:WaitForChild("ArenaExpansionUtil"))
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

local nextSlot = 0
local playerArenas = {}
local ARENAS_PER_RING = 12

local layoutChanged = ServerStorage:FindFirstChild("ArenaExpansionLayoutChanged")
if not layoutChanged then
    layoutChanged = Instance.new("BindableEvent")
    layoutChanged.Name = "ArenaExpansionLayoutChanged"
    layoutChanged.Parent = ServerStorage
end

local function getArenaCFrame(slot)
    local maxDiameter = 56
    for _, existing in ipairs(arenasFolder:GetChildren()) do
        if existing:IsA("Model") then
            local _, size = existing:GetBoundingBox()
            maxDiameter = math.max(maxDiameter, size.X, size.Z)
        end
    end

    local gap = 18
    local ringRadius = math.max(85,
        (maxDiameter + gap) / (2 * math.sin(math.pi / ARENAS_PER_RING)))
    local ringIndex = math.floor((slot - 1) / ARENAS_PER_RING)
    local slotInRing = (slot - 1) % ARENAS_PER_RING
    local angle = slotInRing * (2 * math.pi / ARENAS_PER_RING)
    local position = Vector3.new(
        math.cos(angle) * (ringRadius + ringIndex * (maxDiameter + gap)),
        0,
        math.sin(angle) * (ringRadius + ringIndex * (maxDiameter + gap))
    )
    return CFrame.lookAt(position, Vector3.new(0, 0, 0))
end

local function repositionAllArenas()
    for player, arena in pairs(playerArenas) do
        if arena.Parent == arenasFolder then
            local oldPivot = arena:GetPivot()
            local newPivot = getArenaCFrame(arena:GetAttribute("ArenaSlot") or 1)
            local delta = newPivot * oldPivot:Inverse()
            arena:PivotTo(newPivot)
            if player.Character and player.Character.Parent then
                player.Character:PivotTo(delta * player.Character:GetPivot())
            end
        end
    end
end

layoutChanged.Event:Connect(repositionAllArenas)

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

    while player.Parent == Players and player:GetAttribute("DataLoaded") ~= true do
        task.wait(0.1)
    end
    if player.Parent ~= Players then return nil end

    nextSlot += 1
    local arena = template:Clone()
    arena.Name = "Arena_" .. player.UserId
    arena:SetAttribute("OwnerUserId", player.UserId)
    arena:SetAttribute("OwnerName", player.Name)
    arena:SetAttribute("ArenaSlot", nextSlot)

    local expansionLevel = math.clamp(
        math.floor(tonumber(player:GetAttribute("ArenaExpansionLevel")) or 0),
        0,
        Config.ArenaExpansion.MaximumLevel
    )
    local expansionScale = math.min(
        Config.ArenaExpansion.ScaleMultiplier ^ expansionLevel,
        Config.ArenaExpansion.MaximumScale
    )
    arena:SetAttribute("ArenaExpansionLevel", expansionLevel)
    arena:SetAttribute("ArenaExpansionScale", expansionScale)
    arena:SetAttribute("ArenaExpansionAppliedLevel", 0)
    arena:SetAttribute("ArenaExpansionReady", false)

    arena:PivotTo(getArenaCFrame(nextSlot))
    if expansionLevel > 0 then
        ExpansionUtil.ScaleArena(arena, expansionScale)
    end
    arena:SetAttribute("ArenaExpansionAppliedLevel", expansionLevel)
    arena:SetAttribute("ArenaExpansionReady", true)
    arena.Parent = arenasFolder
    applyOwnerIdentity(player, arena)

    local coins = Instance.new("Folder")
    coins.Name = "Coins"
    coins.Parent = arena

    playerArenas[player] = arena
    player:SetAttribute("ArenaName", arena.Name)
    repositionAllArenas()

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
