-- CoinColors.lua
-- Shared level-to-appearance mapping for Coin Bounce coins.

local CoinColors = {}

local tierNames = {
    "Bronze",       -- Level 1
    "Silver",       -- Level 2
    "Gold",         -- Level 3
    "Platinum",     -- Level 4
    "Diamond",      -- Level 5
    "Emerald",      -- Level 6
    "Ruby",         -- Level 7
    "Amethyst",     -- Level 8
    "Sapphire",     -- Level 9
    "Obsidian",     -- Level 10
    "Rose Quartz",  -- Level 11
    "Amber",        -- Level 12
    "Jade",         -- Level 13
    "Opal",         -- Level 14
    "Cosmic",       -- Level 15
}

local colorsByLevel = {
    Color3.fromRGB(176, 112, 56),   -- Level 1: Bronze
    Color3.fromRGB(192, 198, 204),  -- Level 2: Silver
    Color3.fromRGB(255, 200, 40),   -- Level 3: Gold
    Color3.fromRGB(190, 220, 230),  -- Level 4: Platinum
    Color3.fromRGB(80, 230, 255),   -- Level 5: Diamond
    Color3.fromRGB(40, 200, 120),   -- Level 6: Emerald
    Color3.fromRGB(235, 55, 75),    -- Level 7: Ruby
    Color3.fromRGB(160, 90, 220),   -- Level 8: Amethyst
    Color3.fromRGB(45, 105, 235),   -- Level 9: Sapphire
    Color3.fromRGB(55, 60, 75),     -- Level 10: Obsidian
    Color3.fromRGB(245, 155, 190),  -- Level 11: Rose Quartz
    Color3.fromRGB(255, 145, 35),   -- Level 12: Amber
    Color3.fromRGB(25, 155, 105),   -- Level 13: Jade
    Color3.fromRGB(180, 225, 220),  -- Level 14: Opal
    Color3.fromRGB(125, 65, 255),   -- Level 15: Cosmic
}

-- Each entry is {thickness, diameter}.
-- The original five sizes are preserved; each new tier adds 0.02 thickness
-- and 0.15 diameter, reaching 4.10 studs at Level 15.
local dimensionsByLevel = {
    {0.30, 2.00}, -- Level 1
    {0.32, 2.15}, -- Level 2
    {0.34, 2.30}, -- Level 3
    {0.36, 2.45}, -- Level 4
    {0.38, 2.60}, -- Level 5
    {0.40, 2.75}, -- Level 6
    {0.42, 2.90}, -- Level 7
    {0.44, 3.05}, -- Level 8
    {0.46, 3.20}, -- Level 9
    {0.48, 3.35}, -- Level 10
    {0.50, 3.50}, -- Level 11
    {0.52, 3.65}, -- Level 12
    {0.54, 3.80}, -- Level 13
    {0.56, 3.95}, -- Level 14
    {0.58, 4.10}, -- Level 15
}

local function getLevelIndex(level)
    local safeLevel = math.max(1, math.floor(level))
    return math.min(safeLevel, #colorsByLevel)
end

function CoinColors.GetTierName(level)
    return tierNames[getLevelIndex(level)]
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
