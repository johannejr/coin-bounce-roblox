-- PlayerData.server.lua
-- Loads and saves each player's progression using Roblox DataStores.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local playerStore = DataStoreService:GetDataStore("CoinBounce_PlayerData_v1")

local AUTOSAVE_INTERVAL = 60
local MAX_ATTEMPTS = 3

local savingPlayers = {}

local function getPlayerValues(player)
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end

    local money = leaderstats:FindFirstChild("Money")
    if not money then
        money = Instance.new("IntValue")
        money.Name = "Money"
        money.Value = 0
        money.Parent = leaderstats
    end

    local rebirths = leaderstats:FindFirstChild("Rebirths")
    if not rebirths then
        rebirths = Instance.new("IntValue")
        rebirths.Name = "Rebirths"
        rebirths.Value = 0
        rebirths.Parent = leaderstats
    end

    return money, rebirths
end

local function sanitizeWalkSpeed(value)
    local speed = math.floor(tonumber(value) or 16)
    local allowed = { [16] = true, [24] = true, [32] = true, [48] = true, [64] = true, [100] = true }
    return allowed[speed] and speed or 16
end

local function applySelectedWalkSpeed(player, character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = sanitizeWalkSpeed(player:GetAttribute("SelectedWalkSpeed"))
    end
end

local function loadPlayer(player)
    player:SetAttribute("DataLoaded", false)

    local money, rebirths = getPlayerValues(player)
    local key = "Player_" .. player.UserId
    local savedData
    local loaded = false

    for attempt = 1, MAX_ATTEMPTS do
        local success, result = pcall(function()
            return playerStore:GetAsync(key)
        end)

        if success then
            savedData = result
            loaded = true
            break
        end

        warn("Data load attempt " .. attempt .. " failed for " .. player.Name .. ": " .. tostring(result))
        task.wait(attempt)
    end

    if not loaded then
        -- Do not let a player play with defaults that could overwrite existing data.
        player:Kick("Your data could not be loaded. Please rejoin in a moment.")
        return
    end

    if type(savedData) == "table" then
        money.Value = math.max(0, math.floor(tonumber(savedData.Money) or 0))
        rebirths.Value = math.max(0, math.floor(tonumber(savedData.Rebirths) or 0))

        player:SetAttribute(
            "AutoDispensingUnlocked",
            savedData.AutoDispensingUnlocked == true
                or rebirths.Value >= Config.Rebirth.AutoDispensingUnlock
        )
        player:SetAttribute(
            "DispenseSpeedLevel",
            math.clamp(math.floor(tonumber(savedData.DispenseSpeedLevel) or 0), 0,
                Config.AutoDispensing.MaximumSpeedLevel)
        )
        player:SetAttribute("InstantDispenseChanceUnlocked",
            savedData.InstantDispenseChanceUnlocked == true)
        player:SetAttribute("Major1Owned", savedData.Major1Owned == true)
        player:SetAttribute("Major1MinorLevel", math.clamp(
            math.floor(tonumber(savedData.Major1MinorLevel) or 0),
            0,
            Config.Major1.MaximumMinorLevel
        ))
        player:SetAttribute("Major2Owned", savedData.Major2Owned == true)
        player:SetAttribute("Major2MinorLevel", math.clamp(
            math.floor(tonumber(savedData.Major2MinorLevel) or 0),
            0,
            Config.Major2.MaximumMinorLevel
        ))
        player:SetAttribute("Major3Owned", savedData.Major3Owned == true)
        player:SetAttribute("Major3MinorLevel", math.clamp(
            math.floor(tonumber(savedData.Major3MinorLevel) or 0),
            0,
            Config.Major3.MaximumMinorLevel
        ))
        player:SetAttribute("Major4Owned", savedData.Major4Owned == true)
        player:SetAttribute("Major4MinorLevel", math.clamp(
            math.floor(tonumber(savedData.Major4MinorLevel) or 0),
            0,
            Config.Major4.MaximumMinorLevel
        ))
        player:SetAttribute("ArenaExpansionLevel", math.clamp(
            math.floor(tonumber(savedData.ArenaExpansionLevel) or 0),
            0,
            Config.ArenaExpansion.MaximumLevel
        ))
    else
        player:SetAttribute(
            "AutoDispensingUnlocked",
            rebirths.Value >= Config.Rebirth.AutoDispensingUnlock
        )
        player:SetAttribute("DispenseSpeedLevel", 0)
        player:SetAttribute("InstantDispenseChanceUnlocked", false)
        player:SetAttribute("Major1Owned", false)
        player:SetAttribute("Major1MinorLevel", 0)
        player:SetAttribute("Major2Owned", false)
        player:SetAttribute("Major2MinorLevel", 0)
        player:SetAttribute("Major3Owned", false)
        player:SetAttribute("Major3MinorLevel", 0)
        player:SetAttribute("Major4Owned", false)
        player:SetAttribute("Major4MinorLevel", 0)
        player:SetAttribute("ArenaExpansionLevel", 0)
    end

    local conveyorSpeedLevel = math.clamp(
        math.floor(tonumber(type(savedData) == "table" and savedData.ConveyorSpeedLevel) or 0),
        0,
        Config.Conveyor.MaximumSpeedUpgradeLevel
    )
    player:SetAttribute("ConveyorSpeedLevel", conveyorSpeedLevel)

    -- Auto Dispensing always starts OFF after joining; the permanent upgrades remain saved.
    player:SetAttribute("AutoDispensingEnabled", false)
    player:SetAttribute("SelectedWalkSpeed", sanitizeWalkSpeed(
        type(savedData) == "table" and savedData.SelectedWalkSpeed or 16
    ))
    player:SetAttribute("RebirthBoost", Config.GetRebirthBoost(rebirths.Value))
    player:SetAttribute("DataLoaded", true)

    player.CharacterAdded:Connect(function(character)
        character:WaitForChild("Humanoid", 10)
        applySelectedWalkSpeed(player, character)
    end)
    if player.Character then
        applySelectedWalkSpeed(player, player.Character)
    end

    print("Loaded data for " .. player.Name)
end

local function savePlayer(player)
    if player:GetAttribute("DataLoaded") ~= true or savingPlayers[player] then
        return false
    end

    local money, rebirths = getPlayerValues(player)
    savingPlayers[player] = true

    local dataToSave = {
        DataVersion = 1,
        Money = money.Value,
        Rebirths = rebirths.Value,
        AutoDispensingUnlocked = player:GetAttribute("AutoDispensingUnlocked") == true,
        DispenseSpeedLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("DispenseSpeedLevel")) or 0),
            0,
            Config.AutoDispensing.MaximumSpeedLevel
        ),
        InstantDispenseChanceUnlocked =
            player:GetAttribute("InstantDispenseChanceUnlocked") == true,
        ConveyorSpeedLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("ConveyorSpeedLevel")) or 0),
            0,
            Config.Conveyor.MaximumSpeedUpgradeLevel
        ),
        Major1Owned = player:GetAttribute("Major1Owned") == true,
        Major1MinorLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("Major1MinorLevel")) or 0),
            0,
            Config.Major1.MaximumMinorLevel
        ),
        Major2Owned = player:GetAttribute("Major2Owned") == true,
        Major2MinorLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("Major2MinorLevel")) or 0),
            0,
            Config.Major2.MaximumMinorLevel
        ),
        Major3Owned = player:GetAttribute("Major3Owned") == true,
        Major3MinorLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("Major3MinorLevel")) or 0),
            0,
            Config.Major3.MaximumMinorLevel
        ),
        Major4Owned = player:GetAttribute("Major4Owned") == true,
        Major4MinorLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("Major4MinorLevel")) or 0),
            0,
            Config.Major4.MaximumMinorLevel
        ),
        ArenaExpansionLevel = math.clamp(
            math.floor(tonumber(player:GetAttribute("ArenaExpansionLevel")) or 0),
            0,
            Config.ArenaExpansion.MaximumLevel
        ),
        SelectedWalkSpeed = sanitizeWalkSpeed(player:GetAttribute("SelectedWalkSpeed")),
    }

    local key = "Player_" .. player.UserId
    local saved = false

    for attempt = 1, MAX_ATTEMPTS do
        local success, result = pcall(function()
            return playerStore:UpdateAsync(key, function(oldData)
                local updatedData = type(oldData) == "table" and oldData or {}

                for field, value in pairs(dataToSave) do
                    updatedData[field] = value
                end

                return updatedData
            end)
        end)

        if success then
            saved = true
            break
        end

        warn("Data save attempt " .. attempt .. " failed for " .. player.Name .. ": " .. tostring(result))
        task.wait(attempt)
    end

    savingPlayers[player] = nil

    if saved then
        print("Saved data for " .. player.Name)
    else
        warn("Could not save data for " .. player.Name)
    end

    return saved
end

Players.PlayerAdded:Connect(loadPlayer)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(loadPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
    savePlayer(player)
    savingPlayers[player] = nil
end)

-- Save all active players periodically in case the server closes unexpectedly.
task.spawn(function()
    while true do
        task.wait(AUTOSAVE_INTERVAL)

        for _, player in ipairs(Players:GetPlayers()) do
            task.spawn(savePlayer, player)
        end
    end
end)

game:BindToClose(function()
    local remainingSaves = 0

    for _, player in ipairs(Players:GetPlayers()) do
        if player:GetAttribute("DataLoaded") == true then
            remainingSaves += 1
            task.spawn(function()
                savePlayer(player)
                remainingSaves -= 1
            end)
        end
    end

    local deadline = os.clock() + 25
    while remainingSaves > 0 and os.clock() < deadline do
        task.wait(0.1)
    end
end)

print("Player data system is ready.")
