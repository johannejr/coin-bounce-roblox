-- CoinBounceHUD.client.lua
-- Mobile-friendly player HUD for Bouncee Bucks, rebirths, and coin purchases.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local buyCoinEvent = ReplicatedStorage:WaitForChild("BuyCoinEvent")
local rebirthRequest = ReplicatedStorage:WaitForChild("RebirthRequest")

local leaderstats = player:WaitForChild("leaderstats")
local money = leaderstats:WaitForChild("Money")
local rebirths = leaderstats:WaitForChild("Rebirths")

local function formatNumber(number)
    local value = tostring(math.floor(number))
    local formatted = value
    while true do
        local nextValue, count = formatted:gsub("^(%-?%d+)(%d%d%d)", "%1,%2")
        formatted = nextValue
        if count == 0 then break end
    end
    return formatted
end

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local gui = create("ScreenGui", {
    Name = "CoinBounceHUD",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local panel = create("Frame", {
    Name = "StatsPanel",
    AnchorPoint = Vector2.new(0, 0),
    Position = UDim2.fromOffset(14, 14),
    Size = UDim2.fromOffset(230, 112),
    BackgroundColor3 = Color3.fromRGB(25, 29, 39),
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
create("UIStroke", {
    Color = Color3.fromRGB(110, 125, 155),
    Transparency = 0.25,
    Thickness = 1.5,
}, panel)

local moneyLabel = create("TextLabel", {
    Name = "MoneyLabel",
    Position = UDim2.fromOffset(12, 9),
    Size = UDim2.new(1, -24, 0, 34),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "ƀ Loading...",
    TextColor3 = Color3.fromRGB(135, 255, 170),
    TextSize = 23,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local rebirthLabel = create("TextLabel", {
    Name = "RebirthLabel",
    Position = UDim2.fromOffset(12, 47),
    Size = UDim2.new(1, -24, 0, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    Text = "Rebirths: 0",
    TextColor3 = Color3.fromRGB(235, 235, 245),
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local boostLabel = create("TextLabel", {
    Name = "BoostLabel",
    Position = UDim2.fromOffset(12, 73),
    Size = UDim2.new(1, -24, 0, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Coin boost: 1.00x",
    TextColor3 = Color3.fromRGB(190, 205, 230),
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local controls = create("Frame", {
    Name = "MainControls",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -14, 1, -18),
    Size = UDim2.fromOffset(190, 112),
    BackgroundTransparency = 1,
}, gui)

local controlsLayout = create("UIListLayout", {
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, controls)

local function makeButton(name, text, color, order)
    local button = create("TextButton", {
        Name = name,
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 17,
        TextWrapped = true,
    }, controls)
    create("UICorner", {CornerRadius = UDim.new(0, 11)}, button)
    return button
end

local buyButton = makeButton(
    "BuyCoinButton",
    "BUY COIN  •  ƀ" .. formatNumber(Config.Coin.SpawnCost),
    Color3.fromRGB(42, 155, 100),
    1
)
local rebirthButton = makeButton(
    "RebirthButton",
    "REBIRTH",
    Color3.fromRGB(105, 85, 175),
    2
)

local confirmation = create("Frame", {
    Name = "RebirthConfirmation",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.86, 0, 0, 210),
    BackgroundColor3 = Color3.fromRGB(27, 30, 42),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 5,
}, gui)
create("UISizeConstraint", {
    MinSize = Vector2.new(260, 210),
    MaxSize = Vector2.new(360, 210),
}, confirmation)
create("UICorner", {CornerRadius = UDim.new(0, 14)}, confirmation)
create("UIStroke", {
    Color = Color3.fromRGB(150, 130, 220),
    Thickness = 2,
}, confirmation)

local confirmationTitle = create("TextLabel", {
    Position = UDim2.fromOffset(12, 10),
    Size = UDim2.new(1, -24, 0, 32),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "Confirm Rebirth?",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 21,
    ZIndex = 6,
}, confirmation)

local confirmationDetails = create("TextLabel", {
    Position = UDim2.fromOffset(16, 48),
    Size = UDim2.new(1, -32, 0, 75),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "",
    TextColor3 = Color3.fromRGB(225, 225, 235),
    TextSize = 15,
    TextWrapped = true,
    ZIndex = 6,
}, confirmation)

local confirmButton = create("TextButton", {
    Position = UDim2.new(0, 12, 1, -52),
    Size = UDim2.new(0.5, -18, 0, 40),
    BackgroundColor3 = Color3.fromRGB(100, 75, 175),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "REBIRTH",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    ZIndex = 6,
}, confirmation)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, confirmButton)

local cancelButton = create("TextButton", {
    Position = UDim2.new(0.5, 6, 1, -52),
    Size = UDim2.new(0.5, -18, 0, 40),
    BackgroundColor3 = Color3.fromRGB(75, 82, 100),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "CANCEL",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    ZIndex = 6,
}, confirmation)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, cancelButton)

local function refresh()
    local boost = tonumber(player:GetAttribute("RebirthBoost")) or Config.GetRebirthBoost(rebirths.Value)
    local loaded = player:GetAttribute("DataLoaded") == true

    moneyLabel.Text = loaded and ("ƀ " .. formatNumber(money.Value)) or "ƀ Loading..."
    rebirthLabel.Text = "Rebirths: " .. formatNumber(rebirths.Value)
    boostLabel.Text = string.format("Coin boost: %.2fx", boost)

    local nextRequirement = Config.GetRebirthRequirement(rebirths.Value + 1)
    if loaded and money.Value >= nextRequirement then
        rebirthButton.Text = "REBIRTH  •  READY!"
        rebirthButton.BackgroundColor3 = Color3.fromRGB(120, 85, 205)
    else
        rebirthButton.Text = "REBIRTH  •  ƀ" .. formatNumber(nextRequirement)
        rebirthButton.BackgroundColor3 = Color3.fromRGB(80, 70, 125)
    end

    buyButton.Active = loaded and money.Value >= Config.Coin.SpawnCost
    buyButton.AutoButtonColor = buyButton.Active
    buyButton.BackgroundColor3 = buyButton.Active
        and Color3.fromRGB(42, 155, 100)
        or Color3.fromRGB(75, 90, 85)
end

local function openRebirthConfirmation()
    if player:GetAttribute("DataLoaded") ~= true then return end

    local requirement = Config.GetRebirthRequirement(rebirths.Value + 1)
    local bonus = Config.GetRebirthBonus(money.Value)
    local boostAfter = Config.GetRebirthBoost(rebirths.Value + 1)

    confirmationDetails.Text = "Requirement: ƀ" .. formatNumber(requirement)
        .. "\nYour balance after rebirth: ƀ" .. formatNumber(bonus)
        .. "\nCoin boost after rebirth: " .. string.format("%.2fx", boostAfter)
        .. "\nYour arena coins will be cleared."

    confirmButton.Active = money.Value >= requirement
    confirmButton.AutoButtonColor = confirmButton.Active
    confirmButton.BackgroundColor3 = confirmButton.Active
        and Color3.fromRGB(100, 75, 175)
        or Color3.fromRGB(75, 75, 85)
    confirmation.Visible = true
end

buyButton.Activated:Connect(function()
    if player:GetAttribute("DataLoaded") == true
        and money.Value >= Config.Coin.SpawnCost then
        buyCoinEvent:FireServer()
    end
end)

rebirthButton.Activated:Connect(openRebirthConfirmation)
cancelButton.Activated:Connect(function()
    confirmation.Visible = false
end)

confirmButton.Activated:Connect(function()
    local requirement = Config.GetRebirthRequirement(rebirths.Value + 1)
    if player:GetAttribute("DataLoaded") == true and money.Value >= requirement then
        rebirthRequest:FireServer()
        confirmation.Visible = false
    end
end)

money.Changed:Connect(refresh)
rebirths.Changed:Connect(refresh)
player:GetAttributeChangedSignal("RebirthBoost"):Connect(refresh)
player:GetAttributeChangedSignal("DataLoaded"):Connect(refresh)

refresh()
print("Coin Bounce HUD loaded for " .. player.Name)
