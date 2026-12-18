-- Major1Upgrade.server.lua
-- Handles ownership, purchases, saving attributes, and the visible acceleration zone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local arenas = Workspace:WaitForChild("PlayerArenas")
local checkPermission = ServerScriptService:WaitForChild("CheckArenaPermission")
local chargeUpgrade = ServerScriptService:WaitForChild("ChargeArenaUpgrade")
local purchaseFeedback = ReplicatedStorage:WaitForChild("PurchaseFeedback")

local buyMajorEvent = ReplicatedStorage:FindFirstChild("BuyMajor1")
if not buyMajorEvent then
    buyMajorEvent = Instance.new("RemoteEvent")
    buyMajorEvent.Name = "BuyMajor1"
    buyMajorEvent.Parent = ReplicatedStorage
end

local buyMinorEvent = ReplicatedStorage:FindFirstChild("BuyMajor1Minor")
if not buyMinorEvent then
    buyMinorEvent = Instance.new("RemoteEvent")
    buyMinorEvent.Name = "BuyMajor1Minor"
    buyMinorEvent.Parent = ReplicatedStorage
end

local arenaLocks = {}

local function getOwner(arena)
    local ownerUserId = tonumber(arena:GetAttribute("OwnerUserId"))
    return ownerUserId and Players:GetPlayerByUserId(ownerUserId)
end

local function isInsideArena(player, arena)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false end

    local boxCFrame, boxSize = arena:GetBoundingBox()
    local point = boxCFrame:PointToObjectSpace(root.Position)
    local half = boxSize / 2
    return math.abs(point.X) <= half.X + 3
        and math.abs(point.Y) <= half.Y + 5
        and math.abs(point.Z) <= half.Z + 3
end

local function findTargetArena(player)
    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:IsA("Model") and isInsideArena(player, arena) then
            return arena
        end
    end
    return arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function applyMajor1(arena, owner)
    local owned = owner:GetAttribute("Major1Owned") == true
    local level = math.clamp(
        math.floor(tonumber(owner:GetAttribute("Major1MinorLevel")) or 0),
        0,
        Config.Major1.MaximumMinorLevel
    )
    local boost = Config.Major1.StartingBoost + level * Config.Major1.BoostPerMinor
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    local zoneLength = (Config.Major1.StartingZoneLength
        + level * Config.Major1.ZoneLengthPerMinor) * expansionScale

    arena:SetAttribute("Major1Owned", owned)
    arena:SetAttribute("Major1MinorLevel", level)
    arena:SetAttribute("Major1Boost", owned and boost or 0)
    arena:SetAttribute("Major1ZoneLength", zoneLength)

    local conveyor = arena:FindFirstChild("Conveyor")
    local belt = conveyor and conveyor:FindFirstChild("Belt")
    if not conveyor or not belt or not belt:IsA("BasePart") then return end

    for _, child in ipairs(conveyor:GetChildren()) do
        if child.Name == "CoinAccelerationZone" then
            child:Destroy()
        end
    end
    if not owned then return end

    for _, laneBelt in ipairs(conveyor:GetChildren()) do
        if laneBelt:IsA("BasePart")
            and (laneBelt.Name == "Belt" or laneBelt.Name == "Belt_2") then
            local zone = Instance.new("Part")
            zone.Name = "CoinAccelerationZone"
            zone.Anchored = true
            zone.CanCollide = false
            zone.CanTouch = false
            zone.CanQuery = false
            zone.CastShadow = false
            zone.Material = Enum.Material.Neon
            zone.Color = Color3.fromRGB(255, 45, 55)
            zone.Transparency = 0.58
            zone.Size = Vector3.new(zoneLength, 0.08 * expansionScale, laneBelt.Size.Z)
            zone.CFrame = laneBelt.CFrame
                * CFrame.new(0, laneBelt.Size.Y / 2 + 0.045 * expansionScale, 0)
            zone.Parent = conveyor
        end
    end
end

local function syncArena(arena, owner)
    if owner:GetAttribute("DataLoaded") ~= true then return end
    applyMajor1(arena, owner)
end

local function watchPlayer(player)
    player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
        if player:GetAttribute("DataLoaded") == true then
            local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
            if arena then syncArena(arena, player) end
        end
    end)
    local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
    if arena then syncArena(arena, player) end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
    watchPlayer(player)
end

arenas.ChildAdded:Connect(function(arena)
    task.spawn(function()
        local owner = getOwner(arena)
        if not owner then return end
        while owner.Parent == Players and owner:GetAttribute("DataLoaded") ~= true do
            task.wait(0.1)
        end
        if owner.Parent == Players and arena.Parent == arenas then
            syncArena(arena, owner)
        end
    end)
end)

local function purchase(player, isMinor)
    if player:GetAttribute("DataLoaded") ~= true then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end

    local arena = findTargetArena(player)
    local owner = arena and getOwner(arena)
    if not arena or not owner or owner:GetAttribute("DataLoaded") ~= true then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end
    if player ~= owner and not isInsideArena(player, arena) then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end
    if arenaLocks[arena] then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end

    arenaLocks[arena] = true
    local callSucceeded, purchased, reason = pcall(function()
        if not checkPermission:Invoke(player, owner.UserId, "UpgradeBase") then
            return false, "no_permission"
        end

        local owned = owner:GetAttribute("Major1Owned") == true
        local cost
        if isMinor then
            if not owned then return false, "major_locked" end
            local level = math.clamp(
                math.floor(tonumber(owner:GetAttribute("Major1MinorLevel")) or 0),
                0,
                Config.Major1.MaximumMinorLevel
            )
            cost = Config.GetMajor1MinorCost(level)
            if not cost then return false, "maxed" end
        else
            if owned then return false, "already_owned" end
            local speedLevel = math.floor(
                tonumber(owner:GetAttribute("ConveyorSpeedLevel")) or 0
            )
            if speedLevel < 1 then return false, "speed_upgrade_required" end
            cost = Config.Major1.UnlockCost
        end

        local charged, chargeReason = chargeUpgrade:Invoke(
            player, owner.UserId, "UpgradeBase", cost
        )
        if not charged then
            return false, chargeReason or "charge_failed"
        end

        if isMinor then
            local level = math.floor(
                tonumber(owner:GetAttribute("Major1MinorLevel")) or 0
            )
            owner:SetAttribute("Major1MinorLevel", level + 1)
        else
            owner:SetAttribute("Major1Owned", true)
            owner:SetAttribute("Major1MinorLevel", 0)
        end

        applyMajor1(arena, owner)
        return true, "purchased"
    end)
    arenaLocks[arena] = nil

    if not callSucceeded or purchased ~= true then
        if not callSucceeded then
            warn("Major 1 purchase errored: " .. tostring(purchased))
        end
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end
    purchaseFeedback:FireClient(player, "success", "GUI")
end

buyMajorEvent.OnServerEvent:Connect(function(player)
    purchase(player, false)
end)
buyMinorEvent.OnServerEvent:Connect(function(player)
    purchase(player, true)
end)

print("Major 1 Coin Acceleration Zone upgrade system is ready.")
