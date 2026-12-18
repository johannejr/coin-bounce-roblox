-- Major2Upgrade.server.lua
-- Unlocks a parallel second conveyor lane and five shared-speed minor upgrades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local arenas = Workspace:WaitForChild("PlayerArenas")
local checkPermission = ServerScriptService:WaitForChild("CheckArenaPermission")
local chargeUpgrade = ServerScriptService:WaitForChild("ChargeArenaUpgrade")
local purchaseFeedback = ReplicatedStorage:WaitForChild("PurchaseFeedback")

local buyMajor = ReplicatedStorage:FindFirstChild("BuyMajor2")
if not buyMajor then
    buyMajor = Instance.new("RemoteEvent")
    buyMajor.Name = "BuyMajor2"
    buyMajor.Parent = ReplicatedStorage
end

local buyMinor = ReplicatedStorage:FindFirstChild("BuyMajor2Minor")
if not buyMinor then
    buyMinor = Instance.new("RemoteEvent")
    buyMinor.Name = "BuyMajor2Minor"
    buyMinor.Parent = ReplicatedStorage
end

local locks = {}

local function getOwner(arena)
    local id = tonumber(arena:GetAttribute("OwnerUserId"))
    return id and Players:GetPlayerByUserId(id)
end

local function isInsideArena(player, arena)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local cf, size = arena:GetBoundingBox()
    local point = cf:PointToObjectSpace(root.Position)
    local half = size / 2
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

local function updateLaneSpeed(arena, owner)
    local baseLevel = math.clamp(
        math.floor(tonumber(owner:GetAttribute("ConveyorSpeedLevel")) or 0),
        0,
        Config.Conveyor.MaximumSpeedUpgradeLevel
    )
    local minorLevel = math.clamp(
        math.floor(tonumber(owner:GetAttribute("Major2MinorLevel")) or 0),
        0,
        Config.Major2.MaximumMinorLevel
    )
    local speed = Config.Conveyor.StartingSpeed
        + baseLevel * Config.Conveyor.SpeedUpgradeIncrement
        + minorLevel * Config.Major2.SpeedPerMinor
    arena:SetAttribute("ConveyorSpeed", speed)
    arena:SetAttribute("ConveyorSpeedLevel", baseLevel)

    local conveyor = arena:FindFirstChild("Conveyor")
    if not conveyor then return end
    for _, item in ipairs(conveyor:GetChildren()) do
        if item:IsA("BasePart")
            and (item.Name == "Belt" or item.Name == "Belt_2") then
            item:SetAttribute("Speed", speed)
        end
    end
end

local function createAccelerationZone(conveyor, belt, owner, arena)
    if owner:GetAttribute("Major1Owned") ~= true then return end
    local level = math.clamp(
        math.floor(tonumber(owner:GetAttribute("Major1MinorLevel")) or 0),
        0,
        Config.Major1.MaximumMinorLevel
    )
    local length = Config.Major1.StartingZoneLength
        + level * Config.Major1.ZoneLengthPerMinor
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
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    zone.Size = Vector3.new(length * expansionScale, 0.08 * expansionScale, belt.Size.Z)
    zone.CFrame = belt.CFrame * CFrame.new(0, belt.Size.Y / 2 + 0.045 * expansionScale, 0)
    zone.Parent = conveyor
end

local function buildSecondLane(arena, owner)
    local conveyor = arena:FindFirstChild("Conveyor")
    if not conveyor then return false end
    if conveyor:FindFirstChild("Belt_2") then
        updateLaneSpeed(arena, owner)
        return true
    end

    local firstBelt = conveyor:FindFirstChild("Belt")
    if not firstBelt or not firstBelt:IsA("BasePart") then return false end

    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    local offset = Config.Major2.SecondLaneOffset * expansionScale
    local secondBelt = firstBelt:Clone()
    secondBelt.Name = "Belt_2"
    secondBelt.CFrame = firstBelt.CFrame * CFrame.new(0, 0, offset)
    secondBelt.Parent = conveyor

    for _, railName in ipairs({"LeftGuideRail", "RightGuideRail"}) do
        local rail = conveyor:FindFirstChild(railName)
        if rail and rail:IsA("BasePart") then
            local secondRail = rail:Clone()
            secondRail.Name = railName .. "_2"
            secondRail.CFrame = rail.CFrame * CFrame.new(0, 0, offset)
            secondRail.Parent = conveyor
        end
    end

    createAccelerationZone(conveyor, secondBelt, owner, arena)
    updateLaneSpeed(arena, owner)
    return true
end

local function syncArena(arena, owner)
    if owner:GetAttribute("DataLoaded") ~= true then return end
    arena:SetAttribute("Major2Owned", owner:GetAttribute("Major2Owned") == true)
    arena:SetAttribute("Major2MinorLevel", owner:GetAttribute("Major2MinorLevel") or 0)
    if owner:GetAttribute("Major2Owned") == true then
        buildSecondLane(arena, owner)
    else
        updateLaneSpeed(arena, owner)
    end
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
    if locks[arena] then
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end
    locks[arena] = true

    local ok, purchased = pcall(function()
        if not checkPermission:Invoke(player, owner.UserId, "UpgradeBase") then
            return false
        end

        local owned = owner:GetAttribute("Major2Owned") == true
        local cost
        if isMinor then
            if not owned then return false end
            local level = math.clamp(
                math.floor(tonumber(owner:GetAttribute("Major2MinorLevel")) or 0),
                0,
                Config.Major2.MaximumMinorLevel
            )
            cost = Config.GetMajor2MinorCost(level)
            if not cost then return false end
        else
            if owned then return false end
            if owner:GetAttribute("Major1Owned") ~= true then return false end
            local major1Level = math.floor(
                tonumber(owner:GetAttribute("Major1MinorLevel")) or 0
            )
            if major1Level < Config.Major1.MaximumMinorLevel then return false end
            cost = Config.Major2.UnlockCost
        end

        local charged = chargeUpgrade:Invoke(
            player, owner.UserId, "UpgradeBase", cost
        )
        if not charged then return false end

        if isMinor then
            local level = math.floor(
                tonumber(owner:GetAttribute("Major2MinorLevel")) or 0
            )
            owner:SetAttribute("Major2MinorLevel", level + 1)
        else
            owner:SetAttribute("Major2Owned", true)
            owner:SetAttribute("Major2MinorLevel", 0)
        end

        arena:SetAttribute("Major2Owned", owner:GetAttribute("Major2Owned"))
        arena:SetAttribute("Major2MinorLevel", owner:GetAttribute("Major2MinorLevel"))
        if not buildSecondLane(arena, owner) then return false end
        return true
    end)

    locks[arena] = nil
    if not ok or not purchased then
        if not ok then warn("Major 2 purchase error: " .. tostring(purchased)) end
        purchaseFeedback:FireClient(player, "failed", "GUI")
        return
    end
    purchaseFeedback:FireClient(player, "success", "GUI")
end

buyMajor.OnServerEvent:Connect(function(player)
    purchase(player, false)
end)
buyMinor.OnServerEvent:Connect(function(player)
    purchase(player, true)
end)

print("Major 2 Second Conveyor Lane upgrade system is ready.")
