-- ArenaExpansionHUD.client.lua
-- Mobile-friendly purchase panel for the standalone Arena Expansion upgrade.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(RS:WaitForChild("Config"))
local buyEvent = RS:WaitForChild("BuyArenaExpansion")
local money = player:WaitForChild("leaderstats"):WaitForChild("Money")

local function fmt(number)
    local s = tostring(math.floor(number))
    return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "ArenaExpansionHUD",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local toggle = make("TextButton", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 0, 0.68, 0),
    Size = UDim2.fromOffset(48, 92),
    BackgroundColor3 = Color3.fromRGB(55, 125, 155),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "ARENA\nSIZE",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    TextWrapped = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 10)}, toggle)

local panel = make("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 56, 0.68, 0),
    Size = UDim2.fromOffset(278, 214),
    BackgroundColor3 = Color3.fromRGB(25, 29, 39),
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
make("UIStroke", {Color = Color3.fromRGB(75, 170, 205), Thickness = 1.5}, panel)

make("TextLabel", {
    Position = UDim2.fromOffset(12, 9),
    Size = UDim2.new(1, -48, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "ARENA EXPANSION",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local details = make("TextLabel", {
    Position = UDim2.fromOffset(12, 43),
    Size = UDim2.new(1, -24, 0, 76),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Loading...",
    TextColor3 = Color3.fromRGB(220, 225, 235),
    TextSize = 13,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
}, panel)

local buy = make("TextButton", {
    Position = UDim2.fromOffset(12, 130),
    Size = UDim2.new(1, -24, 0, 48),
    BackgroundColor3 = Color3.fromRGB(55, 125, 155),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "EXPAND ARENA",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    TextWrapped = true,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, buy)

local close = make("TextButton", {
    Position = UDim2.new(1, -34, 0, 5),
    Size = UDim2.fromOffset(26, 26),
    BackgroundColor3 = Color3.fromRGB(75, 80, 95),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 18,
}, panel)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, close)

local function targetArena()
    local folder = workspace:FindFirstChild("PlayerArenas")
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if folder and root then
        for _, arena in ipairs(folder:GetChildren()) do
            if arena:IsA("Model") then
                local cf, size = arena:GetBoundingBox()
                local point = cf:PointToObjectSpace(root.Position)
                local half = size / 2
                if math.abs(point.X) <= half.X + 3
                    and math.abs(point.Y) <= half.Y + 5
                    and math.abs(point.Z) <= half.Z + 3 then
                    return arena
                end
            end
        end
    end
    return folder and folder:FindFirstChild("Arena_" .. player.UserId)
end

local function refresh()
    local arena = targetArena()
    if not arena then
        details.Text = "Your arena is not ready yet."
        buy.Text = "ARENA NOT READY"
        buy.Active = false
        buy.BackgroundColor3 = Color3.fromRGB(75, 75, 85)
        return
    end

    local level = math.max(0, math.floor(
        tonumber(arena:GetAttribute("ArenaExpansionLevel")) or 0
    ))
    local scale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
    local cost = Config.GetArenaExpansionCost(level)

    details.Text = string.format(
        "Expansion level: %d / %d\nArena size: %.2fx / %.0fx\nEach purchase adds up to 15%%.",
        level, Config.ArenaExpansion.MaximumLevel, scale,
        Config.ArenaExpansion.MaximumScale
    )

    if arena:GetAttribute("ArenaExpansionReady") ~= true then
        buy.Text = "PREPARING ARENA..."
        buy.Active = false
        buy.BackgroundColor3 = Color3.fromRGB(75, 75, 85)
    elseif cost then
        buy.Text = "EXPAND  •  ƀ" .. fmt(cost)
        buy.Active = true
        buy.BackgroundColor3 = Color3.fromRGB(55, 125, 155)
    else
        buy.Text = "PRICE LIMIT REACHED"
        buy.Active = false
        buy.BackgroundColor3 = Color3.fromRGB(75, 75, 85)
    end
end

toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
    if panel.Visible then refresh() end
end)
close.Activated:Connect(function() panel.Visible = false end)
buy.Activated:Connect(function()
    if buy.Active then buyEvent:FireServer() end
end)

money.Changed:Connect(refresh)
player:GetAttributeChangedSignal("DataLoaded"):Connect(refresh)
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
    elapsed += dt
    if elapsed >= 0.25 then
        elapsed = 0
        if panel.Visible then refresh() end
    end
end)

refresh()
print("Arena Expansion upgrade panel loaded.")
