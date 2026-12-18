-- CoinBounceHUD.client.lua
-- Mobile-friendly player HUD for Bouncee Bucks, rebirths, and coin purchases.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local buyCoinEvent = ReplicatedStorage:WaitForChild("BuyCoinEvent")
local purchaseFeedback = ReplicatedStorage:WaitForChild("PurchaseFeedback")
local autoToggleEvent = ReplicatedStorage:WaitForChild("AutoDispensingToggle")
local speedUpgradeEvent = ReplicatedStorage:WaitForChild("BuyDispenseSpeedUpgrade")
local instantUpgradeEvent = ReplicatedStorage:WaitForChild("BuyInstantDispenseUpgrade")
local conveyorSpeedUpgradeEvent = ReplicatedStorage:WaitForChild("BuyConveyorSpeedUpgrade")
local rebirthRequest = ReplicatedStorage:WaitForChild("RebirthRequest")

local leaderstats = player:WaitForChild("leaderstats")
local money = leaderstats:WaitForChild("Money")
local rebirths = leaderstats:WaitForChild("Rebirths")

local function formatNumber(number)
    local value = tostring(math.floor(number))
    local reversed = value:reverse():gsub("(%d%d%d)", "%1,")
    return reversed:reverse():gsub("^,", "")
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
    Size = UDim2.fromOffset(215, 300),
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
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 14,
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
local autoButton = makeButton(
    "AutoDispensingButton",
    "AUTO DISPENSING: LOCKED",
    Color3.fromRGB(75, 90, 85),
    3
)
local speedButton = makeButton(
    "DispenseSpeedUpgradeButton",
    "SPEED UPGRADE",
    Color3.fromRGB(65, 105, 175),
    4
)
local instantButton = makeButton(
    "InstantDispenseUpgradeButton",
    "INSTANT CHANCE",
    Color3.fromRGB(130, 90, 165),
    5
)

local conveyorSpeedButton = makeButton(
    "ConveyorSpeedUpgradeButton",
    "CONVEYOR SPEED",
    Color3.fromRGB(55, 135, 175),
    6
)

local purchaseToast = create("TextLabel", {
    Name = "PurchaseToast",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -14, 1, -316),
    Size = UDim2.fromOffset(250, 34),
    BackgroundColor3 = Color3.fromRGB(25, 29, 39),
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 17,
    Visible = false,
    ZIndex = 4,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 9)}, purchaseToast)

local toastColors = {
    success = Color3.fromRGB(70, 220, 120),
    failed = Color3.fromRGB(255, 85, 85),
    queued = Color3.fromRGB(255, 190, 65),
}
local toastMessages = {
    success = "Purchase successful!",
    failed = "Purchase failed!",
    queued = "Purchase queued!",
}
local guiToastVersion = 0
local padToastVersion = 0

local function showGuiPurchaseToast(status)
    guiToastVersion += 1
    local version = guiToastVersion
    purchaseToast.Text = toastMessages[status] or toastMessages.failed
    purchaseToast.TextColor3 = toastColors[status] or toastColors.failed
    purchaseToast.Visible = true

    task.delay(2.2, function()
        if guiToastVersion == version then
            purchaseToast.Visible = false
        end
    end)
end

local function showPadPurchaseToast(status)
    local arenas = workspace:FindFirstChild("PlayerArenas")
    local arena = arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
    local pad = arena and arena:FindFirstChild("CoinPurchasePad")
    if not pad then return end

    padToastVersion += 1
    local version = padToastVersion

    local sign = pad:FindFirstChild("LocalPurchaseFeedback")
    if not sign then
        sign = Instance.new("BillboardGui")
        sign.Name = "LocalPurchaseFeedback"
        sign.Size = UDim2.fromOffset(220, 48)
        sign.StudsOffset = Vector3.new(0, 4.2, 0)
        sign.AlwaysOnTop = true
        sign.Adornee = pad
        sign.Parent = player:WaitForChild("PlayerGui")

        local label = Instance.new("TextLabel")
        label.Name = "Message"
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.TextStrokeTransparency = 0.25
        label.TextScaled = true
        label.Font = Enum.Font.GothamBold
        label.Parent = sign
    end

    local label = sign:FindFirstChild("Message")
    if not label then return end
    label.Text = toastMessages[status] or toastMessages.failed
    label.TextColor3 = toastColors[status] or toastColors.failed

    task.delay(2.2, function()
        if padToastVersion == version and sign.Parent then
            sign:Destroy()
        end
    end)
end

purchaseFeedback.OnClientEvent:Connect(function(status, source)
    if source == "Pad" then
        showPadPurchaseToast(status)
    else
        showGuiPurchaseToast(status)
    end
end)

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

local function getTargetArena()
    local arenas = workspace:FindFirstChild("PlayerArenas")
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if arenas and root then
        for _, arena in ipairs(arenas:GetChildren()) do
            if arena:IsA("Model") then
                local boxCFrame, boxSize = arena:GetBoundingBox()
                local point = boxCFrame:PointToObjectSpace(root.Position)
                local half = boxSize / 2
                if math.abs(point.X) <= half.X + 3
                    and math.abs(point.Y) <= half.Y + 5
                    and math.abs(point.Z) <= half.Z + 3 then
                    return arena
                end
            end
        end
    end

    return arenas and arenas:FindFirstChild("Arena_" .. player.UserId)
end

local function refresh()
    local boost = tonumber(player:GetAttribute("RebirthBoost")) or Config.GetRebirthBoost(rebirths.Value)
    local loaded = player:GetAttribute("DataLoaded") == true

    moneyLabel.Text = loaded and ("ƀ " .. formatNumber(money.Value)) or "ƀ Loading..."
    rebirthLabel.Text = "Rebirths: " .. formatNumber(rebirths.Value)
    boostLabel.Text = string.format("Coin boost: %.2fx", boost)

    local unlocked = player:GetAttribute("AutoDispensingUnlocked") == true
    local enabled = player:GetAttribute("AutoDispensingEnabled") == true
    local speedLevel = math.clamp(
        math.floor(tonumber(player:GetAttribute("DispenseSpeedLevel")) or 0),
        0,
        Config.AutoDispensing.MaximumSpeedLevel
    )
    local minInterval, maxInterval = Config.GetDispenseInterval(speedLevel)
    local speedCost = Config.GetDispenseSpeedUpgradeCost(speedLevel)
    local instantBought = player:GetAttribute("InstantDispenseChanceUnlocked") == true
    local targetArena = getTargetArena()
    local targetOwnerUserId = targetArena and tonumber(targetArena:GetAttribute("OwnerUserId"))
    local isVisitorUpgrade = targetOwnerUserId ~= nil and targetOwnerUserId ~= player.UserId
    local conveyorSpeedLevel = math.clamp(
        math.floor(tonumber(
            targetArena and targetArena:GetAttribute("ConveyorSpeedLevel")
                or player:GetAttribute("ConveyorSpeedLevel")
        ) or 0),
        0,
        Config.Conveyor.MaximumSpeedUpgradeLevel
    )
    local conveyorSpeed = tonumber(targetArena and targetArena:GetAttribute("ConveyorSpeed"))
        or (Config.Conveyor.StartingSpeed
            + conveyorSpeedLevel * Config.Conveyor.SpeedUpgradeIncrement)
    local conveyorSpeedMaximum = Config.Conveyor.MaximumSpeed
        + ((targetArena and targetArena:GetAttribute("Major2Owned") == true)
            and Config.Major2.MaximumMinorLevel or 0)
    local conveyorSpeedCost = Config.GetConveyorSpeedUpgradeCost(conveyorSpeedLevel)

    if conveyorSpeedCost then
        conveyorSpeedButton.Text = string.format(
            "CONVEYOR %.0f/%d STUDS/S  •  ƀ%s",
            conveyorSpeed,
            conveyorSpeedMaximum,
            formatNumber(conveyorSpeedCost)
        )
        conveyorSpeedButton.BackgroundColor3 = money.Value >= conveyorSpeedCost
            and Color3.fromRGB(55, 135, 175)
            or Color3.fromRGB(70, 80, 100)
    else
        conveyorSpeedButton.Text = "CONVEYOR MAXED  •  " .. tostring(conveyorSpeedMaximum) .. " STUDS/S"
        conveyorSpeedButton.BackgroundColor3 = Color3.fromRGB(75, 105, 135)
    end

    if not unlocked then
        autoButton.Text = "AUTO DISPENSING: LOCKED (5 REBIRTHS)"
        autoButton.BackgroundColor3 = Color3.fromRGB(75, 90, 85)
        speedButton.Text = "SPEED UPGRADE: LOCKED"
        instantButton.Text = "INSTANT CHANCE: LOCKED"
    else
        autoButton.Text = enabled and "AUTO DISPENSING: ON" or "AUTO DISPENSING: OFF"
        autoButton.BackgroundColor3 = enabled
            and Color3.fromRGB(35, 165, 100)
            or Color3.fromRGB(85, 95, 115)

        if speedCost then
            speedButton.Text = string.format(
                "SPEED %d/20  •  ƀ%s  •  %.2f–%.2fs",
                speedLevel,
                formatNumber(speedCost),
                minInterval,
                maxInterval
            )
            speedButton.BackgroundColor3 = money.Value >= speedCost
                and Color3.fromRGB(65, 105, 175)
                or Color3.fromRGB(70, 80, 100)
        else
            speedButton.Text = string.format("SPEED MAXED 20/20  •  %.2f–%.2fs",
                minInterval, maxInterval)
            speedButton.BackgroundColor3 = Color3.fromRGB(75, 105, 135)
        end

        if instantBought then
            instantButton.Text = "INSTANT CHANCE: OWNED (5%)"
            instantButton.BackgroundColor3 = Color3.fromRGB(65, 125, 105)
        else
            instantButton.Text = "INSTANT CHANCE 5%  •  ƀ500T"
            instantButton.BackgroundColor3 =
                money.Value >= Config.AutoDispensing.InstantDispenseChanceCost
                and Color3.fromRGB(130, 90, 165)
                or Color3.fromRGB(85, 75, 100)
        end
    end

    local nextRequirement = Config.GetRebirthRequirement(rebirths.Value + 1)
    if loaded and money.Value >= nextRequirement then
        rebirthButton.Text = "REBIRTH  •  READY!"
        rebirthButton.BackgroundColor3 = Color3.fromRGB(120, 85, 205)
    else
        rebirthButton.Text = "REBIRTH  •  ƀ" .. formatNumber(nextRequirement)
        rebirthButton.BackgroundColor3 = Color3.fromRGB(80, 70, 125)
    end

    autoButton.Active = loaded and unlocked
    speedButton.Active = loaded and unlocked and speedCost ~= nil and money.Value >= speedCost
    instantButton.Active = loaded and unlocked and not instantBought
        and money.Value >= Config.AutoDispensing.InstantDispenseChanceCost
    conveyorSpeedButton.Active = loaded and conveyorSpeedCost ~= nil
        and (isVisitorUpgrade or money.Value >= conveyorSpeedCost)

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

autoButton.Activated:Connect(function()
    if player:GetAttribute("DataLoaded") == true
        and player:GetAttribute("AutoDispensingUnlocked") == true then
        autoToggleEvent:FireServer(player:GetAttribute("AutoDispensingEnabled") ~= true)
    end
end)

speedButton.Activated:Connect(function()
    if speedButton.Active then speedUpgradeEvent:FireServer() end
end)

instantButton.Activated:Connect(function()
    if instantButton.Active then instantUpgradeEvent:FireServer() end
end)

conveyorSpeedButton.Activated:Connect(function()
    if conveyorSpeedButton.Active then conveyorSpeedUpgradeEvent:FireServer() end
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
player:GetAttributeChangedSignal("AutoDispensingUnlocked"):Connect(refresh)
player:GetAttributeChangedSignal("AutoDispensingEnabled"):Connect(refresh)
player:GetAttributeChangedSignal("DispenseSpeedLevel"):Connect(refresh)
player:GetAttributeChangedSignal("InstantDispenseChanceUnlocked"):Connect(refresh)
player:GetAttributeChangedSignal("ConveyorSpeedLevel"):Connect(refresh)

local lastTargetArena = nil
local lastTargetLevel = nil
local lastTargetMajor2 = nil
local refreshElapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
    refreshElapsed += deltaTime
    if refreshElapsed < 0.25 then return end
    refreshElapsed = 0

    local targetArena = getTargetArena()
    local targetLevel = targetArena and targetArena:GetAttribute("ConveyorSpeedLevel")
    local targetMajor2 = targetArena and targetArena:GetAttribute("Major2MinorLevel")
    if targetArena ~= lastTargetArena or targetLevel ~= lastTargetLevel
        or targetMajor2 ~= lastTargetMajor2 then
        lastTargetArena = targetArena
        lastTargetLevel = targetLevel
        lastTargetMajor2 = targetMajor2
        refresh()
    end
end)

refresh()
print("Coin Bounce HUD loaded for " .. player.Name)
