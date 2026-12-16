-- PayoutSystem.server.lua
-- Builds payout pads in the template and connects each player's cloned pads.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local template = Workspace:WaitForChild("Arena")

local PAYOUT_COOLDOWN = Config.Payout.Cooldown
local STOP_SPEED = 0.65
local STOPPED_DURATION = 0.45
local RETRACT_DISTANCE = 1.2
local RETRACT_TIME = 0.11
local SNAP_TIME = 0.085

local function buildPayoutZone(arena, name, position, size, rotationDegrees)
    local folder = arena:FindFirstChild("PayoutZones")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "PayoutZones"
        folder.Parent = arena
    end

    local zone = Instance.new("Part")
    zone.Name = name .. "Detector"
    zone.Size = size
    zone.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(rotationDegrees))
    zone.Anchored = true
    zone.CanCollide = false
    zone.CanTouch = true
    zone.Transparency = 1
    zone.Parent = folder

    local pad = Instance.new("Part")
    pad.Name = name
    pad.Size = Vector3.new(size.X, 0.5, size.Z)
    pad.CFrame = zone.CFrame * CFrame.new(0, -0.25, 0)
    pad.Anchored = true
    pad.CanCollide = true
    pad.CanTouch = true
    pad.Material = Enum.Material.Metal
    pad.Color = Color3.fromRGB(190, 195, 205)
    pad.TopSurface = Enum.SurfaceType.Smooth
    pad.BottomSurface = Enum.SurfaceType.Smooth
    pad.Parent = folder
end

buildPayoutZone(template, "LeftPayoutPad", Vector3.new(-10, 5, 0), Vector3.new(11, 2, 3), -45)
buildPayoutZone(template, "BottomPayoutPad", Vector3.new(0, 0.5, 0), Vector3.new(13, 2, 3), 0)
buildPayoutZone(template, "RightPayoutPad", Vector3.new(10, 5, 0), Vector3.new(11, 2, 3), 45)

local function setupArena(arena)
    if arena:GetAttribute("PayoutConnected") then
        return
    end
    local coinsFolder = arena:WaitForChild("Coins")
    local payoutFolder = arena:WaitForChild("PayoutZones")
    arena:SetAttribute("PayoutConnected", true)

    local lastPayout = {}
    local pendingCoins = {}
    local launchingCoins = {}
    local pads = {}

    local function showMoneyPopup(coin, value)
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "MoneyPopup"
        billboard.Adornee = coin
        billboard.Size = UDim2.fromOffset(120, 45)
        billboard.StudsOffset = Vector3.new(0, 2, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = coin

        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.Text = "+ƀ" .. tostring(value)
        label.TextColor3 = Color3.fromRGB(100, 255, 120)
        label.TextStrokeTransparency = 0.25
        label.Font = Enum.Font.GothamBold
        label.TextScaled = true
        label.Parent = billboard

        local floatTween = TweenService:Create(
            billboard,
            TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {StudsOffset = Vector3.new(0, 4, 0)}
        )
        local fadeTween = TweenService:Create(
            label,
            TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {TextTransparency = 1, TextStrokeTransparency = 1}
        )
        floatTween:Play()
        fadeTween:Play()
        Debris:AddItem(billboard, 0.7)
    end

    local function awardPayout(hit)
        if not hit:IsA("BasePart") or hit.Parent ~= coinsFolder then
            return
        end
        if hit:GetAttribute("OwnerUserId") ~= arena:GetAttribute("OwnerUserId") then
            return
        end

        local value = hit:GetAttribute("Value")
        if typeof(value) ~= "number" then
            return
        end

        local now = os.clock()
        if now - (lastPayout[hit] or 0) < PAYOUT_COOLDOWN then
            return
        end
        lastPayout[hit] = now

        local player = Players:GetPlayerByUserId(arena:GetAttribute("OwnerUserId"))
        local money = player and player:FindFirstChild("leaderstats")
            and player.leaderstats:FindFirstChild("Money")
        if money then
            money.Value += value
            showMoneyPopup(hit, value)
        end
    end

    local function isCoinTouchingPad(coin, pad)
        if not coin.Parent or not pad.Parent then
            return false
        end
        for _, touchingPart in ipairs(pad:GetTouchingParts()) do
            if touchingPart == coin then
                return true
            end
        end
        return false
    end

    local function animatePads(padsToMove)
        local retractTweens = {}
        local returnTweens = {}
        for _, pad in ipairs(padsToMove) do
            local home = pad.CFrame
            local retracted = home * CFrame.new(0, -RETRACT_DISTANCE, 0)
            local retractTween = TweenService:Create(
                pad,
                TweenInfo.new(RETRACT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                {CFrame = retracted}
            )
            local returnTween = TweenService:Create(
                pad,
                TweenInfo.new(SNAP_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                {CFrame = home}
            )
            table.insert(retractTweens, retractTween)
            table.insert(returnTweens, returnTween)
            retractTween:Play()
        end
        for _, tween in ipairs(retractTweens) do tween.Completed:Wait() end
        for _, tween in ipairs(returnTweens) do tween:Play() end
        for _, tween in ipairs(returnTweens) do tween.Completed:Wait() end
    end

    local function waitForStoppedCoin(coin)
        local stoppedFor = 0
        while coin.Parent == coinsFolder and stoppedFor < STOPPED_DURATION do
            local touchingAnyPad = false
            for _, pad in ipairs(pads) do
                if isCoinTouchingPad(coin, pad) then
                    touchingAnyPad = true
                    break
                end
            end
            if not touchingAnyPad then return false end

            if coin.AssemblyLinearVelocity.Magnitude <= STOP_SPEED
                and coin.AssemblyAngularVelocity.Magnitude <= 1 then
                stoppedFor += task.wait(0.05)
            else
                stoppedFor = 0
                task.wait(0.05)
            end
        end
        return coin.Parent == coinsFolder and stoppedFor >= STOPPED_DURATION
    end

    local function watchCoin(coin)
        if pendingCoins[coin] or launchingCoins[coin] then return end
        pendingCoins[coin] = true
        task.spawn(function()
            local stopped = waitForStoppedCoin(coin)
            pendingCoins[coin] = nil
            if not stopped or launchingCoins[coin] then return end

            local touchingPads = {}
            for _, pad in ipairs(pads) do
                if isCoinTouchingPad(coin, pad) then
                    table.insert(touchingPads, pad)
                end
            end
            if #touchingPads == 0 then return end

            launchingCoins[coin] = true
            animatePads(touchingPads)
            task.wait(0.2)
            launchingCoins[coin] = nil
        end)
    end

    for _, child in ipairs(payoutFolder:GetChildren()) do
        if child:IsA("BasePart") and child.Name:match("Detector$") then
            child.Touched:Connect(awardPayout)
        elseif child:IsA("BasePart") and child.Name:match("PayoutPad$") then
            table.insert(pads, child)
            child.Touched:Connect(function(hit)
                if hit:IsA("BasePart") and hit.Parent == coinsFolder
                    and hit:GetAttribute("OwnerUserId") == arena:GetAttribute("OwnerUserId") then
                    watchCoin(hit)
                end
            end)
        end
    end
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(setupArena)
for _, arena in ipairs(arenas:GetChildren()) do
    task.spawn(setupArena, arena)
end

print("Per-player payout and piston systems are ready.")
