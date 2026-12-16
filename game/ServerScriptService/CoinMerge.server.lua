-- CoinMerge.server.lua
-- Merges touching coins only inside the same player's arena.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoinColors = require(ReplicatedStorage:WaitForChild("CoinColors"))

local function setupArena(arena)
    local coinsFolder = arena:WaitForChild("Coins")
    local merging = {}

    local function calculateNewValue(valueA, valueB)
        local combinedValue = valueA + valueB
        local multiplier = 1.02 + (0.28 / (1 + combinedValue / 100))
        return math.floor(combinedValue * multiplier)
    end

    local function tryMerge(coinA, coinB)
        if coinA == coinB or not coinA:IsA("BasePart") or not coinB:IsA("BasePart") then return end
        if coinA.Parent ~= coinsFolder or coinB.Parent ~= coinsFolder then return end
        if merging[coinA] or merging[coinB] then return end

        local levelA = coinA:GetAttribute("Level")
        local levelB = coinB:GetAttribute("Level")
        local ownerA = coinA:GetAttribute("OwnerUserId")
        local ownerB = coinB:GetAttribute("OwnerUserId")
        local valueA = coinA:GetAttribute("Value")
        local valueB = coinB:GetAttribute("Value")

        if levelA ~= levelB or ownerA ~= ownerB
            or ownerA ~= arena:GetAttribute("OwnerUserId") then return end
        if typeof(levelA) ~= "number" or typeof(valueA) ~= "number"
            or typeof(valueB) ~= "number" or levelA < 1 or valueA < 0 or valueB < 0 then return end

        merging[coinA] = true
        merging[coinB] = true
        coinA.CanTouch = false
        coinB.CanTouch = false

        local newCoin = coinA:Clone()
        newCoin.Name = "Coin"
        newCoin.Position = (coinA.Position + coinB.Position) / 2
        newCoin:SetAttribute("Level", levelA + 1)
        newCoin:SetAttribute("Value", calculateNewValue(valueA, valueB))
        newCoin:SetAttribute("OwnerUserId", ownerA)
        newCoin.CanTouch = true
        CoinColors.Apply(newCoin, levelA + 1)
        newCoin.Parent = coinsFolder

        coinA:Destroy()
        coinB:Destroy()
        merging[coinA] = nil
        merging[coinB] = nil
    end

    local function setupCoin(coin)
        if not coin:IsA("BasePart") then return end
        coin.Touched:Connect(function(hit)
            tryMerge(coin, hit)
        end)
    end

    coinsFolder.ChildAdded:Connect(setupCoin)
    for _, coin in ipairs(coinsFolder:GetChildren()) do setupCoin(coin) end
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(setupArena)
for _, arena in ipairs(arenas:GetChildren()) do task.spawn(setupArena, arena) end

print("Per-arena coin merging is ready.")
