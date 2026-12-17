-- ArenaPermissionManager.client.lua
-- The permission panel can only be opened by the owner's physical entrance prompt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local openManager = ReplicatedStorage:WaitForChild("OpenPermissionManager")
local getPermissions = ReplicatedStorage:WaitForChild("GetArenaPermissions")
local setPermission = ReplicatedStorage:WaitForChild("SetArenaPermission")

local permissionInfo = {
    {Key = "Enter", Label = "Enter"},
    {Key = "UpgradeBase", Label = "Upgrade (base)"},
    {Key = "UpgradeRebirth", Label = "Upgrade (rebirth upgrades)"},
    {Key = "Rebirth", Label = "Rebirth"},
    {Key = "ToggleAutomation", Label = "Toggle Automation"},
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local gui = create("ScreenGui", {
    Name = "ArenaPermissionManager",
    ResetOnSpawn = false,
    Enabled = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local panel = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.9, 0, 0.78, 0),
    BackgroundColor3 = Color3.fromRGB(25, 29, 40),
    BorderSizePixel = 0,
}, gui)
create("UISizeConstraint", {
    MinSize = Vector2.new(300, 330),
    MaxSize = Vector2.new(520, 520),
}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 14)}, panel)
create("UIStroke", {Color = Color3.fromRGB(100, 125, 180), Thickness = 2}, panel)

local title = create("TextLabel", {
    Position = UDim2.fromOffset(16, 10),
    Size = UDim2.new(1, -70, 0, 34),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "ARENA PERMISSIONS",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local close = create("TextButton", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -10, 0, 8),
    Size = UDim2.fromOffset(38, 34),
    BackgroundColor3 = Color3.fromRGB(150, 65, 75),
    Font = Enum.Font.GothamBold,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 17,
}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 8)}, close)

local playerList = create("ScrollingFrame", {
    Position = UDim2.fromOffset(12, 54),
    Size = UDim2.new(0.38, -14, 1, -66),
    BackgroundColor3 = Color3.fromRGB(35, 40, 54),
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    CanvasSize = UDim2.fromOffset(0, 0),
}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, playerList)
local playerLayout = create("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, playerList)
create("UIPadding", {
    PaddingTop = UDim.new(0, 7),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
}, playerList)

local detail = create("Frame", {
    Position = UDim2.new(0.4, 0, 0, 54),
    Size = UDim2.new(0.6, -12, 1, -66),
    BackgroundColor3 = Color3.fromRGB(35, 40, 54),
    BorderSizePixel = 0,
}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, detail)

local selectedLabel = create("TextLabel", {
    Position = UDim2.fromOffset(10, 8),
    Size = UDim2.new(1, -20, 0, 42),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "Select a player",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 16,
    TextWrapped = true,
}, detail)

local toggleRows = {}
for index, info in ipairs(permissionInfo) do
    local y = 54 + (index - 1) * 42
    local label = create("TextLabel", {
        Position = UDim2.fromOffset(10, y),
        Size = UDim2.new(1, -88, 0, 36),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        Text = info.Label,
        TextColor3 = Color3.fromRGB(230, 235, 245),
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, detail)
    local toggle = create("TextButton", {
        Position = UDim2.new(1, -72, 0, y + 1),
        Size = UDim2.fromOffset(62, 34),
        BackgroundColor3 = Color3.fromRGB(110, 65, 70),
        Font = Enum.Font.GothamBold,
        Text = "OFF",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 14,
        AutoButtonColor = true,
        Active = false,
    }, detail)
    create("UICorner", {CornerRadius = UDim.new(0, 8)}, toggle)
    toggleRows[info.Key] = {Button = toggle, Info = info, Value = false}
end

local currentArenaName
local selectedUserId
local entriesById = {}

local function updateToggleButtons()
    for _, row in pairs(toggleRows) do
        row.Button.Text = row.Value and "ON" or "OFF"
        row.Button.BackgroundColor3 = row.Value
            and Color3.fromRGB(40, 155, 100)
            or Color3.fromRGB(110, 65, 70)
        row.Button.Active = selectedUserId ~= nil
    end
end

local function selectEntry(entry)
    selectedUserId = entry.UserId
    selectedLabel.Text = entry.DisplayName .. (entry.Online and "" or " (offline)")
    for key, row in pairs(toggleRows) do
        row.Value = entry.Permissions[key] == true
    end
    updateToggleButtons()
end

local function refreshEntries()
    local ok, entries = pcall(function()
        return getPermissions:InvokeServer(currentArenaName)
    end)
    if not ok or type(entries) ~= "table" then
        selectedLabel.Text = "Could not load permissions"
        return
    end

    entriesById = {}
    for _, child in ipairs(playerList:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end

    for index, entry in ipairs(entries) do
        entriesById[entry.UserId] = entry
        local button = create("TextButton", {
            Name = "Player_" .. entry.UserId,
            LayoutOrder = index,
            Size = UDim2.new(1, -4, 0, 42),
            BackgroundColor3 = Color3.fromRGB(55, 65, 85),
            Font = Enum.Font.GothamMedium,
            Text = entry.Name .. (entry.Online and "" or " • offline"),
            TextColor3 = Color3.new(1, 1, 1),
            TextSize = 13,
            TextWrapped = true,
        }, playerList)
        create("UICorner", {CornerRadius = UDim.new(0, 7)}, button)
        button.Activated:Connect(function() selectEntry(entry) end)
    end

    playerList.CanvasSize = UDim2.fromOffset(0, playerLayout.AbsoluteContentSize.Y + 14)
    if selectedUserId and entriesById[selectedUserId] then
        selectEntry(entriesById[selectedUserId])
    else
        selectedUserId = nil
        selectedLabel.Text = "Select a player"
        for _, row in pairs(toggleRows) do row.Value = false end
        updateToggleButtons()
    end
end

for key, row in pairs(toggleRows) do
    row.Button.Activated:Connect(function()
        if not selectedUserId then return end
        row.Value = not row.Value
        updateToggleButtons()
        setPermission:FireServer(selectedUserId, key, row.Value)
        if entriesById[selectedUserId] then
            entriesById[selectedUserId].Permissions[key] = row.Value
        end
    end)
end

close.Activated:Connect(function()
    gui.Enabled = false
end)

openManager.OnClientEvent:Connect(function(arenaName)
    if type(arenaName) ~= "string" then return end
    currentArenaName = arenaName
    gui.Enabled = true
    refreshEntries()
end)

print("Entrance-based arena permission manager loaded.")
