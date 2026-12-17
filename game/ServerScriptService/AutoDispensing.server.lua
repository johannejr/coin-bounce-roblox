-- AutoDispensing.server.lua
-- Server-authoritative Auto Dispensing, speed upgrades, and instant extra-coin upgrade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local purchaseRequest = ServerScriptService:WaitForChild("RequestAutoCoinPurchase")
local checkPermission = ServerScriptService:WaitForChild("CheckArenaPermission")
local chargeUpgrade = ServerScriptService:WaitForChild("ChargeArenaUpgrade")

local function getOrCreateRemote(name)
    local remote = ReplicatedStorage:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = ReplicatedStorage
    end
    return remote
end

local toggleEvent = getOrCreateRemote("AutoDispensingToggle")
local speedUpgradeEvent = getOrCreateRemote("BuyDispenseSpeedUpgrade")
local instantUpgradeEvent = getOrCreateRemote("BuyInstantDispenseUpgrade")

local random = Random.new()
local loopTokens = {}

local function getMoney(player)
    local leaderstats = player:FindFirstChild("leaderstats")
    return leaderstats and leaderstats:FindFirstChild("Money")
end

local function setEnabled(player, enabled)
    if not enabled then
        player:SetAttribute("AutoDispensingEnabled", false)
        return
    end

    if player:GetAttribute("DataLoaded") ~= true
        or player:GetAttribute("AutoDispensingUnlocked") ~= true then
        player:SetAttribute("AutoDispensingEnabled", false)
        return
    end

    local money = getMoney(player)
    if not money or money.Value < Config.Coin.SpawnCost then
        player:SetAttribute("AutoDispensingEnabled", false)
        return
    end

    player:SetAttribute("AutoDispensingEnabled", true)
    loopTokens[player] = (loopTokens[player] or 0) + 1
    local myToken = loopTokens[player]

    task.spawn(function()
        while player.Parent == Players
            and player:GetAttribute("AutoDispensingEnabled") == true
            and loopTokens[player] == myToken do

            local level = player:GetAttribute("DispenseSpeedLevel") or 0
            local minimum, maximum = Config.GetDispenseInterval(level)
            task.wait(random:NextNumber(minimum, maximum))

            if player.Parent ~= Players
                or player:GetAttribute("AutoDispensingEnabled") ~= true
                or loopTokens[player] ~= myToken then
                break
            end

            money = getMoney(player)
            if not money or money.Value < Config.Coin.SpawnCost then
                player:SetAttribute("AutoDispensingEnabled", false)
                break
            end

            local accepted, reason = purchaseRequest:Invoke(player)
            if reason == "insufficient_funds" then
                player:SetAttribute("AutoDispensingEnabled", false)
                break
            end

            -- Queue-full and temporary spawn failures do not spend money or stop Auto Dispensing.
            -- They simply consume this attempt; the next normal interval begins.
            if accepted and player:GetAttribute("InstantDispenseChanceUnlocked") == true
                and random:NextNumber() <= Config.AutoDispensing.InstantDispenseChance then

                money = getMoney(player)
                if not money or money.Value < Config.Coin.SpawnCost then
                    player:SetAttribute("AutoDispensingEnabled", false)
                    break
                end

                local extraAccepted, extraReason = purchaseRequest:Invoke(player)
                if extraReason == "insufficient_funds" then
                    player:SetAttribute("AutoDispensingEnabled", false)
                    break
                end
            end
        end
    end)
end

local function resolveOwner(visitor, ownerUserId, permissionName)
    ownerUserId = tonumber(ownerUserId) or visitor.UserId
    local owner = Players:GetPlayerByUserId(ownerUserId)
    if not owner or owner:GetAttribute("DataLoaded") ~= true then return nil end
    local allowed = checkPermission:Invoke(visitor, ownerUserId, permissionName)
    if not allowed then return nil end
    return owner, ownerUserId
end

toggleEvent.OnServerEvent:Connect(function(visitor, requestedState, ownerUserId)
    if typeof(requestedState) ~= "boolean" then return end
    local owner = resolveOwner(visitor, ownerUserId, "ToggleAutomation")
    if not owner then return end
    setEnabled(owner, requestedState)
end)

speedUpgradeEvent.OnServerEvent:Connect(function(visitor, ownerUserId)
    local owner, resolvedOwnerId = resolveOwner(visitor, ownerUserId, "UpgradeRebirth")
    if not owner or owner:GetAttribute("AutoDispensingUnlocked") ~= true then return end

    local level = math.clamp(
        math.floor(tonumber(owner:GetAttribute("DispenseSpeedLevel")) or 0),
        0,
        Config.AutoDispensing.MaximumSpeedLevel
    )
    local cost = Config.GetDispenseSpeedUpgradeCost(level)
    if not cost then return end

    local charged = chargeUpgrade:Invoke(visitor, resolvedOwnerId, "UpgradeRebirth", cost)
    if not charged then return end
    owner:SetAttribute("DispenseSpeedLevel", level + 1)
end)

instantUpgradeEvent.OnServerEvent:Connect(function(visitor, ownerUserId)
    local owner, resolvedOwnerId = resolveOwner(visitor, ownerUserId, "UpgradeRebirth")
    if not owner or owner:GetAttribute("AutoDispensingUnlocked") ~= true
        or owner:GetAttribute("InstantDispenseChanceUnlocked") == true then
        return
    end

    local cost = Config.AutoDispensing.InstantDispenseChanceCost
    local charged = chargeUpgrade:Invoke(visitor, resolvedOwnerId, "UpgradeRebirth", cost)
    if not charged then return end
    owner:SetAttribute("InstantDispenseChanceUnlocked", true)
end)

Players.PlayerAdded:Connect(function(player)
    player:SetAttribute("AutoDispensingEnabled", false)
    if player:GetAttribute("InstantDispenseChanceUnlocked") == nil then
        player:SetAttribute("InstantDispenseChanceUnlocked", false)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    player:SetAttribute("AutoDispensingEnabled", false)
    loopTokens[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
    if player:GetAttribute("AutoDispensingEnabled") == nil then
        player:SetAttribute("AutoDispensingEnabled", false)
    end
end

print("Auto Dispensing system is ready.")
