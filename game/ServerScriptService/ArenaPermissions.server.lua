-- ArenaPermissions.server.lua
-- Persistent per-owner visitor permissions, entrance manager, and server-side checks.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local permissionStore = DataStoreService:GetDataStore("CoinBounce_ArenaPermissions_v1")
local PERMISSIONS = {
    Enter = true,
    UpgradeBase = true,
    UpgradeRebirth = true,
    Rebirth = true,
    ToggleAutomation = true,
}
local DEFAULTS = {
    Enter = false,
    UpgradeBase = false,
    UpgradeRebirth = false,
    Rebirth = false,
    ToggleAutomation = false,
}

local permissionCache = {}
local loadedOwners = {}
local savingOwners = {}
local saveAgain = {}
local lastGateTouch = {}

local function remote(className, name)
    local item = ReplicatedStorage:FindFirstChild(name)
    if not item then
        item = Instance.new(className)
        item.Name = name
        item.Parent = ReplicatedStorage
    end
    return item
end

local openManager = remote("RemoteEvent", "OpenPermissionManager")
local getPermissions = remote("RemoteFunction", "GetArenaPermissions")
local setPermission = remote("RemoteEvent", "SetArenaPermission")

local function copyDefaults()
    return {
        Enter = false,
        UpgradeBase = false,
        UpgradeRebirth = false,
        Rebirth = false,
        ToggleAutomation = false,
    }
end

local function loadOwner(ownerUserId)
    if loadedOwners[ownerUserId] then return true end
    local success, data = pcall(function()
        return permissionStore:GetAsync("Owner_" .. ownerUserId)
    end)
    if not success then
        warn("Arena permissions failed to load for " .. ownerUserId .. ": " .. tostring(data))
        return false
    end
    permissionCache[ownerUserId] = type(data) == "table" and data or {}
    loadedOwners[ownerUserId] = true
    return true
end

local function saveOwner(ownerUserId)
    if not loadedOwners[ownerUserId] then return end
    if savingOwners[ownerUserId] then
        saveAgain[ownerUserId] = true
        return
    end

    savingOwners[ownerUserId] = true
    repeat
        saveAgain[ownerUserId] = nil
        local snapshot = {}
        for userId, entry in pairs(permissionCache[ownerUserId] or {}) do
            if type(entry) == "table" then
                snapshot[userId] = table.clone(entry)
            end
        end

        local success, err = pcall(function()
            permissionStore:UpdateAsync("Owner_" .. ownerUserId, function()
                return snapshot
            end)
        end)
        if not success then
            warn("Arena permissions failed to save for " .. ownerUserId .. ": " .. tostring(err))
            break
        end
    until not saveAgain[ownerUserId]

    savingOwners[ownerUserId] = nil
end

local function getOwnerData(ownerUserId)
    if not loadOwner(ownerUserId) then return nil end
    return permissionCache[ownerUserId]
end

local function hasPermission(visitor, ownerUserId, permissionName)
    if typeof(visitor) ~= "Instance" or not visitor:IsA("Player") then return false end
    if visitor.UserId == ownerUserId then return true end
    if not PERMISSIONS[permissionName] then return false end
    local data = getOwnerData(ownerUserId)
    if not data then return false end
    local entry = data[tostring(visitor.UserId)]
    return type(entry) == "table" and entry[permissionName] == true
end

local checkPermission = ServerScriptService:FindFirstChild("CheckArenaPermission")
if not checkPermission then
    checkPermission = Instance.new("BindableFunction")
    checkPermission.Name = "CheckArenaPermission"
    checkPermission.Parent = ServerScriptService
end
checkPermission.OnInvoke = hasPermission

-- Upgrade transactions: visitor pays 1%, arena owner pays 99%.
local chargeUpgrade = ServerScriptService:FindFirstChild("ChargeArenaUpgrade")
if not chargeUpgrade then
    chargeUpgrade = Instance.new("BindableFunction")
    chargeUpgrade.Name = "ChargeArenaUpgrade"
    chargeUpgrade.Parent = ServerScriptService
end

chargeUpgrade.OnInvoke = function(visitor, ownerUserId, permissionName, cost)
    if typeof(visitor) ~= "Instance" or not visitor:IsA("Player")
        or visitor.Parent ~= Players then
        return false, "invalid_visitor"
    end
    if type(ownerUserId) ~= "number" or type(cost) ~= "number"
        or cost < 0 or cost ~= cost or cost == math.huge then
        return false, "invalid_cost"
    end
    if not hasPermission(visitor, ownerUserId, permissionName) then
        return false, "no_permission"
    end

    local owner = Players:GetPlayerByUserId(ownerUserId)
    if not owner or owner:GetAttribute("DataLoaded") ~= true
        or visitor:GetAttribute("DataLoaded") ~= true then
        return false, "data_not_ready"
    end
    local ownerMoney = owner:FindFirstChild("leaderstats")
        and owner.leaderstats:FindFirstChild("Money")
    local visitorMoney = visitor:FindFirstChild("leaderstats")
        and visitor.leaderstats:FindFirstChild("Money")
    if not ownerMoney or not visitorMoney then return false, "money_missing" end

    if visitor == owner then
        if ownerMoney.Value < cost then return false, "insufficient_funds" end
        ownerMoney.Value -= cost
        return true, "charged"
    end

    local visitorShare = math.ceil(cost * 0.01)
    local ownerShare = cost - visitorShare
    if visitorMoney.Value < visitorShare or ownerMoney.Value < ownerShare then
        return false, "insufficient_funds"
    end

    -- Both balances are checked before either is changed.
    visitorMoney.Value -= visitorShare
    ownerMoney.Value -= ownerShare
    return true, "charged"
end

local function getArenaOwner(arena)
    return arena and tonumber(arena:GetAttribute("OwnerUserId"))
end

local function ensureEntranceControls(arena)
    if arena:FindFirstChild("ManagePermissionsControl") then return end
    local sign = arena:FindFirstChild("OwnerNameSign")
    if not sign then return end

    local control = Instance.new("Part")
    control.Name = "ManagePermissionsControl"
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    control.Size = Vector3.new(2.2, 2.2, 0.7) * expansionScale
    control.CFrame = sign.CFrame * CFrame.new(6.8 * expansionScale, -4.8 * expansionScale, 0)
    control.Anchored = true
    control.CanCollide = true
    control.Material = Enum.Material.Neon
    control.Color = Color3.fromRGB(95, 125, 210)
    control.Parent = arena

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "OpenPermissionManagerPrompt"
    prompt.ActionText = "Manage Permissions"
    prompt.ObjectText = "Arena Access"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Parent = control

    prompt.Triggered:Connect(function(player)
        if player.UserId == getArenaOwner(arena) then
            openManager:FireClient(player, arena.Name)
        end
    end)

    local labelGui = Instance.new("BillboardGui")
    labelGui.Name = "ManagePermissionsLabel"
    labelGui.Size = UDim2.fromOffset(180, 42)
    labelGui.StudsOffset = Vector3.new(0, 1.8 * expansionScale, 0)
    labelGui.AlwaysOnTop = true
    labelGui.Adornee = control
    labelGui.Parent = control

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "MANAGE PERMISSIONS"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.2
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = labelGui
end

local function setupEntranceGate(arena)
    if arena:FindFirstChild("PermissionEntryZone") then return end
    local sign = arena:FindFirstChild("OwnerNameSign")
    local spawnPoint = arena:FindFirstChild("PlayerSpawnPoint")
    if not sign or not spawnPoint then return end

    local zone = Instance.new("Part")
    zone.Name = "PermissionEntryZone"
    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    zone.Size = Vector3.new(9, 10, 3) * expansionScale
    zone.CFrame = sign.CFrame * CFrame.new(0, -8.7 * expansionScale, -1.5 * expansionScale)
    zone.Transparency = 1
    zone.Anchored = true
    zone.CanCollide = false
    zone.CanTouch = true
    zone.Parent = arena

    zone.Touched:Connect(function(hit)
        local character = hit:FindFirstAncestorOfClass("Model")
        local visitor = character and Players:GetPlayerFromCharacter(character)
        local ownerUserId = getArenaOwner(arena)
        if not visitor or not ownerUserId or visitor.UserId == ownerUserId then return end
        if hasPermission(visitor, ownerUserId, "Enter") then return end

        local now = os.clock()
        local key = tostring(visitor.UserId) .. ":" .. tostring(ownerUserId)
        if now - (lastGateTouch[key] or 0) < 1.5 then return end
        lastGateTouch[key] = now
        if visitor.Character == character and spawnPoint.Parent then
            character:PivotTo(spawnPoint.CFrame * CFrame.new(0, 3, 0))
        end
    end)
end

local function setupArena(arena)
    if not arena:IsA("Model") then return end
    local ownerUserId = getArenaOwner(arena)
    if not ownerUserId then return end
    loadOwner(ownerUserId)
    ensureEntranceControls(arena)
    setupEntranceGate(arena)
end

getPermissions.OnServerInvoke = function(player, arenaName)
    if type(arenaName) ~= "string" then return nil end
    local arenas = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenas and arenas:FindFirstChild(arenaName)
    if not arena or getArenaOwner(arena) ~= player.UserId then return nil end
    local data = getOwnerData(player.UserId)
    if not data then return nil end

    local entries = {}
    local seen = {}
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player then
            local key = tostring(other.UserId)
            local saved = data[key]
            local permissions = copyDefaults()
            if type(saved) == "table" then
                for name in pairs(PERMISSIONS) do
                    permissions[name] = saved[name] == true
                end
            end
            entries[#entries + 1] = {
                UserId = other.UserId,
                Name = other.Name,
                DisplayName = other.DisplayName,
                Online = true,
                Permissions = permissions,
            }
            seen[key] = true
        end
    end
    for key, saved in pairs(data) do
        if not seen[key] and type(saved) == "table" then
            local userId = tonumber(key)
            if userId then
                local permissions = copyDefaults()
                for name in pairs(PERMISSIONS) do
                    permissions[name] = saved[name] == true
                end
                entries[#entries + 1] = {
                    UserId = userId,
                    Name = saved.Name or ("User " .. key),
                    DisplayName = saved.Name or ("User " .. key),
                    Online = false,
                    Permissions = permissions,
                }
            end
        end
    end
    table.sort(entries, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
    return entries
end

setPermission.OnServerEvent:Connect(function(player, targetUserId, permissionName, enabled)
    if type(targetUserId) ~= "number" or targetUserId % 1 ~= 0
        or type(permissionName) ~= "string" or not PERMISSIONS[permissionName]
        or type(enabled) ~= "boolean" then return end
    if targetUserId == player.UserId then return end

    local arenas = Workspace:FindFirstChild("PlayerArenas")
    local arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
    if not arena or getArenaOwner(arena) ~= player.UserId then return end

    local data = getOwnerData(player.UserId)
    if not data then return end
    local key = tostring(targetUserId)
    local entry = data[key]
    if type(entry) ~= "table" then entry = copyDefaults() end
    entry[permissionName] = enabled

    local target = Players:GetPlayerByUserId(targetUserId)
    entry.Name = target and target.Name or entry.Name or ("User " .. key)
    data[key] = entry
    task.spawn(saveOwner, player.UserId)
end)

local arenasFolder = Workspace:WaitForChild("PlayerArenas")
arenasFolder.ChildAdded:Connect(function(arena)
    task.defer(setupArena, arena)
end)
for _, arena in ipairs(arenasFolder:GetChildren()) do
    task.defer(setupArena, arena)
end

Players.PlayerRemoving:Connect(function(player)
    task.spawn(saveOwner, player.UserId)
end)

game:BindToClose(function()
    for ownerUserId in pairs(loadedOwners) do
        saveOwner(ownerUserId)
    end
end)

print("Persistent arena permissions and entrance manager are ready.")
