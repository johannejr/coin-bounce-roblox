-- Major4Upgrade.server.lua
-- Coin Level Upgrader: one shared roll controls both stages when stage two is unlocked.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(RS:WaitForChild("Config"))
local CoinColors = require(RS:WaitForChild("CoinColors"))
local arenas = Workspace:WaitForChild("PlayerArenas")
local checkPermission = SSS:WaitForChild("CheckArenaPermission")
local chargeUpgrade = SSS:WaitForChild("ChargeArenaUpgrade")
local feedback = RS:WaitForChild("PurchaseFeedback")
local random = Random.new()

local function getRemote(name)
    local remote = RS:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = RS
    end
    return remote
end
local buyMajor = getRemote("BuyMajor4")
local buyMinor = getRemote("BuyMajor4Minor")
local locks = {}
local coinStates = {}

local function ownerOf(arena)
    local id = tonumber(arena:GetAttribute("OwnerUserId"))
    return id and Players:GetPlayerByUserId(id)
end

local function inside(player, arena)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local cf, size = arena:GetBoundingBox()
    local point = cf:PointToObjectSpace(root.Position)
    local half = size / 2
    return math.abs(point.X) <= half.X + 3
        and math.abs(point.Y) <= half.Y + 5
        and math.abs(point.Z) <= half.Z + 3
end

local function targetArena(player)
    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:IsA("Model") and inside(player, arena) then return arena end
    end
    return arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function getChance(level)
    if level >= 3 then return Config.Major4.ChanceAfterMinor3 end
    if level >= 1 then return Config.Major4.ChanceAfterMinor1 end
    return Config.Major4.BaseChance
end

local function getLevelsPerStage(level)
    if level >= 4 then return Config.Major4.LevelsAfterMinor4 end
    if level >= 2 then return Config.Major4.LevelsAfterMinor2 end
    return Config.Major4.BaseLevelsPerStage
end

local function applyLevels(coin, amount)
    local oldLevel = math.max(1, math.floor(tonumber(coin:GetAttribute("Level")) or 1))
    local newLevel = oldLevel + amount
    coin:SetAttribute("Level", newLevel)
    CoinColors.Apply(coin, newLevel)
end

local function buildStations(arena, owner)
    local folder = arena:FindFirstChild("Conveyor")
    if not folder then return false end
    local level = math.clamp(math.floor(tonumber(
        owner:GetAttribute("Major4MinorLevel")) or 0), 0, Config.Major4.MaximumMinorLevel)
    local secondUnlocked = level >= 5
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1

    for _, beltName in ipairs({"Belt", "Belt_2"}) do
        local belt = folder:FindFirstChild(beltName)
        if belt and belt:IsA("BasePart") then
            for stage = 1, 2 do
                local name = "CoinLevelUpgrader_" .. stage
                local station = folder:FindFirstChild(name .. "_" .. beltName)
                local shouldExist = stage == 1 or secondUnlocked
                if shouldExist and not station then
                    station = Instance.new("Part")
                    station.Name = name .. "_" .. beltName
                    station.Anchored = true
                    station.CanCollide = false
                    station.CanTouch = false
                    station.CanQuery = false
                    station.CastShadow = false
                    station.Material = Enum.Material.Neon
                    station.Color = stage == 1
                        and Color3.fromRGB(90, 220, 255)
                        or Color3.fromRGB(190, 115, 255)
                    station.Transparency = 0.48
                    station.Parent = folder
                end
                if station and shouldExist then
                    local x = (stage == 1 and 5.0 or 9.5) * expansionScale
                    station.Size = Vector3.new(
                        Config.Major4.StationLength,
                        Config.Major4.StationHeight,
                        Config.Conveyor.Width
                    )
                    station.CFrame = belt.CFrame * CFrame.new(
                        x, belt.Size.Y / 2 + Config.Major4.StationHeight / 2, 0
                    )
                elseif station and not shouldExist then
                    station:Destroy()
                end
            end
        end
    end
    arena:SetAttribute("Major4Owned", true)
    arena:SetAttribute("Major4MinorLevel", level)
    return true
end

local function syncArena(arena, owner)
    if owner:GetAttribute("DataLoaded") ~= true then return end
    arena:SetAttribute("Major4Owned", owner:GetAttribute("Major4Owned") == true)
    arena:SetAttribute("Major4MinorLevel", owner:GetAttribute("Major4MinorLevel") or 0)
    if owner:GetAttribute("Major4Owned") == true then
        buildStations(arena, owner)
    end
end

local function watchPlayer(player)
    player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
        if player:GetAttribute("DataLoaded") then
            local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
            if arena then syncArena(arena, player) end
        end
    end)
    local arena = arenas:FindFirstChild("Arena_" .. player.UserId)
    if arena then syncArena(arena, player) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end

arenas.ChildAdded:Connect(function(arena)
    task.spawn(function()
        local owner = ownerOf(arena)
        if not owner then return end
        while owner.Parent == Players and owner:GetAttribute("DataLoaded") ~= true do
            task.wait(0.1)
        end
        if owner.Parent == Players and arena.Parent == arenas then syncArena(arena, owner) end
    end)
end)

local function purchase(player, minor)
    if player:GetAttribute("DataLoaded") ~= true then
        feedback:FireClient(player, "failed", "GUI")
        return
    end
    local arena = targetArena(player)
    local owner = arena and ownerOf(arena)
    if not arena or not owner or owner:GetAttribute("DataLoaded") ~= true
        or (player ~= owner and not inside(player, arena)) or locks[arena] then
        feedback:FireClient(player, "failed", "GUI")
        return
    end
    locks[arena] = true
    local ok, bought = pcall(function()
        if not checkPermission:Invoke(player, owner.UserId, "UpgradeBase") then return false end
        local owned = owner:GetAttribute("Major4Owned") == true
        local cost
        if minor then
            if not owned then return false end
            local level = math.clamp(math.floor(tonumber(
                owner:GetAttribute("Major4MinorLevel")) or 0), 0, Config.Major4.MaximumMinorLevel)
            cost = Config.GetMajor4MinorCost(level)
            if not cost then return false end
        else
            if owned or owner:GetAttribute("Major3Owned") ~= true then return false end
            local level = math.floor(tonumber(owner:GetAttribute("Major3MinorLevel")) or 0)
            if level < Config.Major3.MaximumMinorLevel then return false end
            local folder = arena:FindFirstChild("Conveyor")
            if not folder or not folder:FindFirstChild("Belt")
                or not folder:FindFirstChild("Belt_2") then return false end
            cost = Config.Major4.UnlockCost
        end

        if not chargeUpgrade:Invoke(player, owner.UserId, "UpgradeBase", cost) then
            return false
        end
        if minor then
            owner:SetAttribute("Major4MinorLevel",
                (tonumber(owner:GetAttribute("Major4MinorLevel")) or 0) + 1)
        else
            owner:SetAttribute("Major4Owned", true)
            owner:SetAttribute("Major4MinorLevel", 0)
        end
        arena:SetAttribute("Major4Owned", owner:GetAttribute("Major4Owned"))
        arena:SetAttribute("Major4MinorLevel", owner:GetAttribute("Major4MinorLevel"))
        return buildStations(arena, owner)
    end)
    locks[arena] = nil
    if not ok or not bought then
        if not ok then warn("Major 4 purchase error: " .. tostring(bought)) end
        feedback:FireClient(player, "failed", "GUI")
        return
    end
    feedback:FireClient(player, "success", "GUI")
end

buyMajor.OnServerEvent:Connect(function(player) purchase(player, false) end)
buyMinor.OnServerEvent:Connect(function(player) purchase(player, true) end)

local function inStation(coin, station)
    local p = station.CFrame:PointToObjectSpace(coin.Position)
    return math.abs(p.X) <= station.Size.X / 2 + coin.Size.X / 2
        and math.abs(p.Y) <= station.Size.Y / 2 + coin.Size.Y / 2
        and math.abs(p.Z) <= station.Size.Z / 2
end

RunService.Heartbeat:Connect(function()
    for _, arena in ipairs(arenas:GetChildren()) do
        if arena:GetAttribute("Major4Owned") == true then
            local folder = arena:FindFirstChild("Conveyor")
            local coins = arena:FindFirstChild("Coins")
            if folder and coins then
                local owner = ownerOf(arena)
                local level = owner and math.clamp(math.floor(tonumber(
                    owner:GetAttribute("Major4MinorLevel")) or 0), 0,
                    Config.Major4.MaximumMinorLevel) or 0
                local chance = getChance(level)
                local levelsPerStage = getLevelsPerStage(level)
                local hasSecond = level >= 5

                for _, beltName in ipairs({"Belt", "Belt_2"}) do
                    local stage1 = folder:FindFirstChild("CoinLevelUpgrader_1_" .. beltName)
                    local stage2 = hasSecond
                        and folder:FindFirstChild("CoinLevelUpgrader_2_" .. beltName) or nil
                    if stage1 then
                        for _, coin in ipairs(coins:GetChildren()) do
                            if coin:IsA("BasePart") and coin.Name == "Coin"
                                and coin:GetAttribute("OwnerUserId") == arena:GetAttribute("OwnerUserId")
                                and not coin.Anchored then
                                local state = coinStates[coin]
                                if not state then
                                    state = {inside1 = false, inside2 = false, secondPass = false}
                                    coinStates[coin] = state
                                end

                                local nowInside1 = inStation(coin, stage1)
                                if nowInside1 and not state.inside1 then
                                    local passed = random:NextNumber() < chance
                                    state.secondPass = passed and hasSecond
                                    if passed then applyLevels(coin, levelsPerStage) end
                                end
                                state.inside1 = nowInside1

                                if stage2 then
                                    local nowInside2 = inStation(coin, stage2)
                                    if nowInside2 and not state.inside2 then
                                        if state.secondPass then
                                            applyLevels(coin, levelsPerStage)
                                        end
                                        state.secondPass = false
                                    end
                                    state.inside2 = nowInside2
                                else
                                    state.inside2 = false
                                    state.secondPass = false
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    for coin in pairs(coinStates) do
        if not coin.Parent then coinStates[coin] = nil end
    end
end)

print("Major 4 Coin Level Upgrader system is ready.")
