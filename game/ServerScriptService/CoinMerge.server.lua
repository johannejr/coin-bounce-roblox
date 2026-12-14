-- CoinMerge.server.lua
-- Merges two touching coins when they have the same owner and level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoinColors = require(ReplicatedStorage:WaitForChild("CoinColors"))
local coinsFolder = workspace:WaitForChild("Coins")

-- Prevents one coin from being used in two merges at once.
local merging = {}

local function calculateNewValue(valueA, valueB)
    local combinedValue = valueA + valueB

    -- The bonus gradually approaches 2% as combined value grows.
    local multiplier = 1.02 + (0.28 / (1 + combinedValue / 100))

    return math.floor(combinedValue * multiplier)
end

local function tryMerge(coinA, coinB)
    if coinA == coinB then
        return
    end

    if not coinA:IsA("BasePart") or not coinB:IsA("BasePart") then
        return
    end

    if coinA.Parent ~= coinsFolder or coinB.Parent ~= coinsFolder then
        return
    end

    -- Ignore coins that are already being merged.
    if merging[coinA] or merging[coinB] then
        return
    end

    local levelA = coinA:GetAttribute("Level")
    local levelB = coinB:GetAttribute("Level")
    local ownerA = coinA:GetAttribute("OwnerUserId")
    local ownerB = coinB:GetAttribute("OwnerUserId")
    local valueA = coinA:GetAttribute("Value")
    local valueB = coinB:GetAttribute("Value")

    -- Both coins must belong to the same player and have the same level.
    if levelA ~= levelB or ownerA ~= ownerB then
        return
    end

    if typeof(levelA) ~= "number"
        or typeof(ownerA) ~= "number"
        or typeof(valueA) ~= "number"
        or typeof(valueB) ~= "number"
        or levelA < 1
        or valueA < 0
        or valueB < 0 then
        return
    end

    -- Lock both coins and stop further touch events from them.
    merging[coinA] = true
    merging[coinB] = true
    coinA.CanTouch = false
    coinB.CanTouch = false

    local newLevel = levelA + 1
    local newCoin = coinA:Clone()
    newCoin.Name = "Coin"
    newCoin.Position = (coinA.Position + coinB.Position) / 2
    newCoin:SetAttribute("Level", newLevel)
    newCoin:SetAttribute("Value", calculateNewValue(valueA, valueB))
    newCoin:SetAttribute("OwnerUserId", ownerA)
    CoinColors.Apply(newCoin, newLevel)

    -- Cloning copied CanTouch = false, so re-enable it on the new coin.
    newCoin.CanTouch = true
    newCoin.Parent = coinsFolder

    coinA:Destroy()
    coinB:Destroy()

    merging[coinA] = nil
    merging[coinB] = nil

    print(
        "Merged into Level "
            .. newCoin:GetAttribute("Level")
            .. " worth $"
            .. newCoin:GetAttribute("Value")
    )
end

local function setupCoin(coin)
    if not coin:IsA("BasePart") then
        return
    end

    coin.Touched:Connect(function(hit)
        tryMerge(coin, hit)
    end)
end

-- Connect coins that already exist.
for _, coin in ipairs(coinsFolder:GetChildren()) do
    setupCoin(coin)
end

-- Connect every coin created later.
coinsFolder.ChildAdded:Connect(setupCoin)

print("Coin merging system is ready.")
