-- CoinColors.lua
-- Shared level-to-colour mapping for Coin Bounce coins.

local CoinColors = {}

local colorsByLevel = {
    Color3.fromRGB(176, 112, 56), -- Level 1: Bronze
    Color3.fromRGB(192, 198, 204), -- Level 2: Silver
    Color3.fromRGB(255, 200, 40), -- Level 3: Gold
    Color3.fromRGB(190, 220, 230), -- Level 4: Platinum
    Color3.fromRGB(80, 230, 255), -- Level 5: Diamond
}

function CoinColors.GetColor(level)
    local safeLevel = math.max(1, math.floor(level))
    local colorIndex = math.min(safeLevel, #colorsByLevel)

    -- Levels above 5 keep the Diamond colour until we add more tiers.
    return colorsByLevel[colorIndex]
end

function CoinColors.Apply(coin, level)
    coin.Color = CoinColors.GetColor(level)
    coin.Material = Enum.Material.Metal
end

return CoinColors
