-- CoinMerge.server.lua
-- Merges two touching coins when they have the same owner and level.

local coinsFolder = workspace:WaitForChild("Coins")

local merging = {}

local function calculateNewValue(valueA, valueB)
    local combinedValue = valueA + valueB

    -- The bonus gradually approaches 0% as combined value grows.
    local multiplier = 1 + (0.3 / (1 + combinedValue / 100))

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
        or typeof(valueB) ~= "number" then
        return
    end

    -- Lock both coins before creating the replacement.
    merging[coinA] = true
    merging[coinB] = true

    local newCoin = coinA:Clone()
    newCoin.Name = "Coin"
    newCoin.Position = (coinA.Position + coinB.Position) / 2
    newCoin:SetAttribute("Level", levelA + 1)
    newCoin:SetAttribute("Value", calculateNewValue(valueA, valueB))
    newCoin:SetAttribute("OwnerUserId", ownerA)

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
