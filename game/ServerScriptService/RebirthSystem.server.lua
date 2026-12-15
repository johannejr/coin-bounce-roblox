-- RebirthSystem.server.lua
-- Validates rebirth requests and applies the player's rebirth reset and rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local coinsFolder = workspace:WaitForChild("Coins")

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
        player:SetAttribute(
            "AutoDispensingUnlocked",
            rebirths.Value >= Config.Rebirth.AutoDispensingUnlock
        )
    end

    player:SetAttribute(
        "RebirthBoost",
        Config.GetRebirthBoost(rebirths.Value)
    )

    if player:GetAttribute("DispenseSpeedLevel") == nil then
        player:SetAttribute("DispenseSpeedLevel", 0)
    end
end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

local function performRebirth(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return
    end

    if rebirthInProgress[player] then
        return
    end
    rebirthInProgress[player] = true

    local leaderstats = player:FindFirstChild("leaderstats")
    local money = leaderstats and leaderstats:FindFirstChild("Money")
    local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths")

    if not money or not rebirths then
        rebirthInProgress[player] = nil
        return
    end

    local nextRebirth = rebirths.Value + 1
    local requirement = Config.GetRebirthRequirement(nextRebirth)

    if not requirement or money.Value < requirement then
        rebirthInProgress[player] = nil
        return
    end

    local moneyBeforeRebirth = money.Value
    local bonus = Config.GetRebirthBonus(moneyBeforeRebirth)

    -- Remove only this player's coins. Other players' coins are untouched.
    for _, coin in ipairs(coinsFolder:GetChildren()) do
        if coin:GetAttribute("OwnerUserId") == player.UserId then
            coin:Destroy()
        end
    end

    -- Apply the rebirth and its rewards.
    rebirths.Value = nextRebirth
    money.Value = bonus

    -- The unlock is permanent once earned.
    if nextRebirth >= Config.Rebirth.AutoDispensingUnlock then
        player:SetAttribute("AutoDispensingUnlocked", true)
    end

    -- Dispensing speed upgrades reset on every rebirth.
    player:SetAttribute("DispenseSpeedLevel", 0)

    player:SetAttribute(
        "RebirthBoost",
        Config.GetRebirthBoost(nextRebirth)
    )

    print(
        player.Name
            .. " rebirthed to "
            .. nextRebirth
            .. " | Bonus: $"
            .. bonus
            .. " | Boost: "
            .. string.format("%.2f", Config.GetRebirthBoost(nextRebirth))
            .. "x"
    )

    rebirthInProgress[player] = nil
end

rebirthRequest.OnServerEvent:Connect(performRebirth)

Players.PlayerRemoving:Connect(function(player)
    rebirthInProgress[player] = nil
end)

print("Server-side rebirth system is ready.")
