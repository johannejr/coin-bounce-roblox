-- Major3Upgrade.server.lua
-- Capacity Increase: five upgrades widen both belts and reposition their rails.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local Config = require(RS:WaitForChild("Config"))
local arenas = Workspace:WaitForChild("PlayerArenas")
local checkPermission = SSS:WaitForChild("CheckArenaPermission")
local chargeUpgrade = SSS:WaitForChild("ChargeArenaUpgrade")
local feedback = RS:WaitForChild("PurchaseFeedback")

local function getRemote(name)
    local remote = RS:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = RS
    end
    return remote
end
local buyMajor = getRemote("BuyMajor3")
local buyMinor = getRemote("BuyMajor3Minor")
local locks = {}

local function ownerOf(arena)
    local id = tonumber(arena:GetAttribute("OwnerUserId"))
    return id and Players:GetPlayerByUserId(id)
end

local function inside(player, arena)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local cf, size = arena:GetBoundingBox()
    local p = cf:PointToObjectSpace(root.Position)
    local h = size / 2
    return math.abs(p.X) <= h.X + 3 and math.abs(p.Y) <= h.Y + 5
        and math.abs(p.Z) <= h.Z + 3
end

local function targetArena(player)
    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:IsA("Model") and inside(player, arena) then return arena end
    end
    return arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function applyCapacity(arena, owner)
    if owner:GetAttribute("Major3Owned") ~= true then return false end
    local folder = arena:FindFirstChild("Conveyor")
    local belt1 = folder and folder:FindFirstChild("Belt")
    local belt2 = folder and folder:FindFirstChild("Belt_2")
    if not belt1 or not belt2 or not belt1:IsA("BasePart")
        or not belt2:IsA("BasePart") then return false end

    local level = math.clamp(math.floor(tonumber(
        owner:GetAttribute("Major3MinorLevel")) or 0), 0, Config.Major3.MaximumMinorLevel)
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    local width = (Config.Conveyor.Width + level * Config.Major3.WidthPerMinor) * expansionScale
    local railThickness = Config.Conveyor.RailThickness * expansionScale
    local railHeight = Config.Conveyor.RailHeight * expansionScale
    local railZ = width / 2 + railThickness / 2
    local lane2Z = (Config.Conveyor.Width + level * Config.Major3.WidthPerMinor
        + Config.Major3.LaneGap) * expansionScale

    -- Keep both lanes centred around their original conveyor midpoint.
    -- The marker prevents repeated upgrades from causing positional drift.
    local centerMarker = folder:FindFirstChild("Major3LaneCenter")
    if not centerMarker then
        centerMarker = Instance.new("Part")
        centerMarker.Name = "Major3LaneCenter"
        centerMarker.Size = Vector3.new(0.1, 0.1, 0.1)
        centerMarker.Anchored = true
        centerMarker.CanCollide = false
        centerMarker.CanTouch = false
        centerMarker.CanQuery = false
        centerMarker.Transparency = 1
        centerMarker.CFrame = belt1.CFrame
        centerMarker.Parent = folder
    end

    belt1.Size = Vector3.new(belt1.Size.X, belt1.Size.Y, width)
    belt2.Size = Vector3.new(belt2.Size.X, belt2.Size.Y, width)
    belt1.CFrame = centerMarker.CFrame * CFrame.new(0, 0, -lane2Z / 2)
    belt2.CFrame = centerMarker.CFrame * CFrame.new(0, 0, lane2Z / 2)

    local function rails(belt, suffix)
        local y = belt.Size.Y / 2 + railHeight / 2
        for _, side in ipairs({"Left", "Right"}) do
            local rail = folder:FindFirstChild(side .. "GuideRail" .. suffix)
            if rail and rail:IsA("BasePart") then
                local sign = side == "Left" and -1 or 1
                rail.Size = Vector3.new(belt.Size.X, railHeight, railThickness)
                rail.CFrame = belt.CFrame * CFrame.new(0, y, sign * railZ)
            end
        end
    end
    rails(belt1, "")
    rails(belt2, "_2")

    for _, zone in ipairs(folder:GetChildren()) do
        if zone:IsA("BasePart") and zone.Name == "CoinAccelerationZone" then
            local nearest = math.abs(zone.Position.Z - belt2.Position.Z)
                < math.abs(zone.Position.Z - belt1.Position.Z) and belt2 or belt1
            zone.Size = Vector3.new(zone.Size.X, zone.Size.Y, width)
            zone.CFrame = nearest.CFrame * CFrame.new(0, nearest.Size.Y / 2 + 0.045 * expansionScale, 0)
        end
    end
    arena:SetAttribute("Major3Owned", true)
    arena:SetAttribute("Major3MinorLevel", level)
    arena:SetAttribute("ConveyorWidth", width)
    arena:SetAttribute("SecondLaneOffset", lane2Z)
    return true
end

local function sync(arena, owner)
    if owner:GetAttribute("DataLoaded") ~= true then return end
    arena:SetAttribute("Major3Owned", owner:GetAttribute("Major3Owned") == true)
    arena:SetAttribute("Major3MinorLevel", owner:GetAttribute("Major3MinorLevel") or 0)
    if owner:GetAttribute("Major3Owned") == true and not applyCapacity(arena, owner) then
        task.delay(0.75, function()
            if arena.Parent == arenas and owner.Parent == Players then
                applyCapacity(arena, owner)
            end
        end)
    end
end

local function watch(player)
    player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
        if player:GetAttribute("DataLoaded") then
            local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
            if arena then sync(arena, player) end
        end
    end)
    local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
    if arena then sync(arena, player) end
end
Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do watch(player) end
arenas.ChildAdded:Connect(function(arena)
    task.spawn(function()
        local owner = ownerOf(arena)
        if not owner then return end
        while owner.Parent == Players and not owner:GetAttribute("DataLoaded") do
            task.wait(0.1)
        end
        if owner.Parent == Players and arena.Parent == arenas then sync(arena, owner) end
    end)
end)

local function purchase(player, minor)
    if not player:GetAttribute("DataLoaded") then
        feedback:FireClient(player, "failed", "GUI")
        return
    end
    local arena = targetArena(player)
    local owner = arena and ownerOf(arena)
    if not arena or not owner or not owner:GetAttribute("DataLoaded")
        or (player ~= owner and not inside(player, arena)) or locks[arena] then
        feedback:FireClient(player, "failed", "GUI")
        return
    end
    locks[arena] = true
    local ok, bought = pcall(function()
        if not checkPermission:Invoke(player, owner.UserId, "UpgradeBase") then return false end
        local owned = owner:GetAttribute("Major3Owned") == true
        local cost
        if minor then
            if not owned then return false end
            local level = math.clamp(math.floor(tonumber(
                owner:GetAttribute("Major3MinorLevel")) or 0), 0, Config.Major3.MaximumMinorLevel)
            cost = Config.GetMajor3MinorCost(level)
            if not cost then return false end
        else
            if owned or owner:GetAttribute("Major2Owned") ~= true then return false end
            local level = math.floor(tonumber(owner:GetAttribute("Major2MinorLevel")) or 0)
            if level < Config.Major2.MaximumMinorLevel then return false end
            local folder = arena:FindFirstChild("Conveyor")
            if not folder or not folder:FindFirstChild("Belt")
                or not folder:FindFirstChild("Belt_2") then return false end
            cost = Config.Major3.UnlockCost
        end
        if not chargeUpgrade:Invoke(player, owner.UserId, "UpgradeBase", cost) then
            return false
        end
        if minor then
            owner:SetAttribute("Major3MinorLevel",
                (tonumber(owner:GetAttribute("Major3MinorLevel")) or 0) + 1)
        else
            owner:SetAttribute("Major3Owned", true)
            owner:SetAttribute("Major3MinorLevel", 0)
        end
        arena:SetAttribute("Major3Owned", owner:GetAttribute("Major3Owned"))
        arena:SetAttribute("Major3MinorLevel", owner:GetAttribute("Major3MinorLevel"))
        return applyCapacity(arena, owner)
    end)
    locks[arena] = nil
    if not ok or not bought then
        if not ok then warn("Major 3 purchase error: " .. tostring(bought)) end
        feedback:FireClient(player, "failed", "GUI")
        return
    end
    feedback:FireClient(player, "success", "GUI")
end

buyMajor.OnServerEvent:Connect(function(player) purchase(player, false) end)
buyMinor.OnServerEvent:Connect(function(player) purchase(player, true) end)
print("Major 3 Capacity Increase system is ready.")
