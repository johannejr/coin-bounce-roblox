-- CoinColors.lua
-- Shared level-to-appearance mapping for Coin Bounce coins.

local CoinColors = {}

local colorsByLevel = {
    Color3.fromRGB(176, 112, 56), -- Level 1: Bronze
    Color3.fromRGB(192, 198, 204), -- Level 2: Silver
    Color3.fromRGB(255, 200, 40), -- Level 3: Gold
    Color3.fromRGB(190, 220, 230), -- Level 4: Platinum
    Color3.fromRGB(80, 230, 255), -- Level 5: Diamond
}

-- Each entry is {thickness, diameter}.
local dimensionsByLevel = {
    {0.30, 2.00}, -- Level 1
    {0.32, 2.15}, -- Level 2
    {0.34, 2.30}, -- Level 3
    {0.36, 2.45}, -- Level 4
    {0.38, 2.60}, -- Level 5
}

local function getLevelIndex(level)
    local safeLevel = math.max(1, math.floor(level))
    return math.min(safeLevel, #colorsByLevel)
end

function CoinColors.GetColor(level)
    return colorsByLevel[getLevelIndex(level)]
end

function CoinColors.GetSize(level)
    local dimensions = dimensionsByLevel[getLevelIndex(level)]
    local thickness = dimensions[1]
    local diameter = dimensions[2]

    -- Roblox cylinders have their length along the X-axis.
    return Vector3.new(thickness, diameter, diameter)
end

function CoinColors.Apply(coin, level)
    coin.Color = CoinColors.GetColor(level)
    coin.Size = CoinColors.GetSize(level)
    coin.Material = Enum.Material.Metal
end

return CoinColors
