-- CoinColors.lua
-- Shared level-to-appearance mapping for Coin Bounce coins.

local CoinColors = {}

local tierNames = {
    "Bronze", "Silver", "Gold", "Platinum", "Diamond",
    "Emerald", "Ruby", "Amethyst", "Sapphire", "Obsidian",
    "Rose Quartz", "Amber", "Jade", "Opal", "Cosmic",
    "Celestial", "Nebula", "Pulsar", "Quasar", "Supernova",
    "Galaxy", "Void", "Astral", "Eternal", "Singularity",
}

local colorsByLevel = {
    Color3.fromRGB(176, 112, 56),   -- 1 Bronze
    Color3.fromRGB(192, 198, 204),  -- 2 Silver
    Color3.fromRGB(255, 200, 40),   -- 3 Gold
    Color3.fromRGB(190, 220, 230),  -- 4 Platinum
    Color3.fromRGB(80, 230, 255),   -- 5 Diamond
    Color3.fromRGB(40, 200, 120),   -- 6 Emerald
    Color3.fromRGB(235, 55, 75),    -- 7 Ruby
    Color3.fromRGB(160, 90, 220),   -- 8 Amethyst
    Color3.fromRGB(45, 105, 235),   -- 9 Sapphire
    Color3.fromRGB(55, 60, 75),     -- 10 Obsidian
    Color3.fromRGB(245, 155, 190),  -- 11 Rose Quartz
    Color3.fromRGB(255, 145, 35),   -- 12 Amber
    Color3.fromRGB(25, 155, 105),   -- 13 Jade
    Color3.fromRGB(180, 225, 220),  -- 14 Opal
    Color3.fromRGB(125, 65, 255),   -- 15 Cosmic
    Color3.fromRGB(115, 235, 255),  -- 16 Celestial
    Color3.fromRGB(100, 55, 190),   -- 17 Nebula
    Color3.fromRGB(255, 80, 175),   -- 18 Pulsar
    Color3.fromRGB(70, 155, 255),   -- 19 Quasar
    Color3.fromRGB(255, 105, 45),   -- 20 Supernova
    Color3.fromRGB(35, 25, 105),    -- 21 Galaxy
    Color3.fromRGB(20, 20, 30),     -- 22 Void
    Color3.fromRGB(80, 255, 210),   -- 23 Astral
    Color3.fromRGB(245, 245, 255),  -- 24 Eternal
    Color3.fromRGB(255, 235, 120),  -- 25 Singularity
}

-- Each entry is {thickness, diameter}. The first 15 values are unchanged.
local dimensionsByLevel = {
    {0.30, 2.00}, {0.32, 2.15}, {0.34, 2.30}, {0.36, 2.45}, {0.38, 2.60},
    {0.40, 2.75}, {0.42, 2.90}, {0.44, 3.05}, {0.46, 3.20}, {0.48, 3.35},
    {0.50, 3.50}, {0.52, 3.65}, {0.54, 3.80}, {0.56, 3.95}, {0.58, 4.10},
    {0.60, 4.25}, {0.62, 4.40}, {0.64, 4.55}, {0.66, 4.70}, {0.68, 4.85},
    {0.70, 5.00}, {0.72, 5.15}, {0.74, 5.30}, {0.76, 5.45}, {0.78, 5.60},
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
    return Vector3.new(dimensions[1], dimensions[2], dimensions[2])
end

local function removeOldEffect(coin, name)
    local oldEffect = coin:FindFirstChild(name)
    if oldEffect then
        oldEffect:Destroy()
    end
end

local function applyTierEffects(coin, level, color)
    removeOldEffect(coin, "TierEffectAttachment")
    removeOldEffect(coin, "TierGlow")
    removeOldEffect(coin, "TierTrailStart")
    removeOldEffect(coin, "TierTrailEnd")
    removeOldEffect(coin, "TierTrail")

    if level < 16 then
        return
    end

    local attachment = Instance.new("Attachment")
    attachment.Name = "TierEffectAttachment"
    attachment.Parent = coin

    local particles = Instance.new("ParticleEmitter")
    particles.Name = "TierParticles"
    particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    particles.Color = ColorSequence.new(color)
    particles.LightEmission = 0.8
    particles.Rate = math.clamp((level - 14) * 1.2, 2, 14)
    particles.Lifetime = NumberRange.new(0.35, 0.7)
    particles.Speed = NumberRange.new(0.15, 0.6)
    particles.SpreadAngle = Vector2.new(180, 180)
    particles.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12),
        NumberSequenceKeypoint.new(1, 0),
    })
    particles.Parent = attachment

    if level >= 20 then
        local light = Instance.new("PointLight")
        light.Name = "TierGlow"
        light.Color = color
        light.Brightness = level >= 23 and 1.8 or 1.1
        light.Range = level >= 23 and 10 or 7
        light.Parent = coin
    end

    if level >= 23 then
        local trailStart = Instance.new("Attachment")
        trailStart.Name = "TierTrailStart"
        trailStart.Position = Vector3.new(0, -coin.Size.Y * 0.45, 0)
        trailStart.Parent = coin

        local trailEnd = Instance.new("Attachment")
        trailEnd.Name = "TierTrailEnd"
        trailEnd.Position = Vector3.new(0, coin.Size.Y * 0.45, 0)
        trailEnd.Parent = coin

        local trail = Instance.new("Trail")
        trail.Name = "TierTrail"
        trail.Attachment0 = trailStart
        trail.Attachment1 = trailEnd
        trail.Color = ColorSequence.new(color)
        trail.Lifetime = 0.22
        trail.MinLength = 0.1
        trail.LightEmission = 0.8
        trail.Parent = coin
    end
end

function CoinColors.Apply(coin, level)
    local safeLevel = math.max(1, math.floor(level))
    local index = getLevelIndex(safeLevel)
    local color = colorsByLevel[index]

    coin.Color = color
    coin.Size = CoinColors.GetSize(safeLevel)
    coin.Material = Enum.Material.Metal
    applyTierEffects(coin, safeLevel, color)
end

return CoinColors
