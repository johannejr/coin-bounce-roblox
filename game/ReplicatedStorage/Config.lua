-- Shared settings for the first Coin Bounce prototype.
-- Other scripts can read these values from ReplicatedStorage.

local Config = {
    StartingMoney = 0,

    Coin = {
        StartingValue = 1,
        SpawnCost = 10,
    },

    Payout = {
        Cooldown = 0.1,
    },

    Arena = {
        Radius = 18,
        WallHeight = 24,
        WallThickness = 1,
        FrontTransparency = 0.7,
    },

    ArenaExpansion = {
        FirstCost = 50000000,
        CostMultiplier = 1.5,
        ScaleMultiplier = 1.15,
        MaximumScale = 100,
        MaximumLevel = 33,
    },

    Major1 = {
        UnlockCost = 250000,
        FirstMinorCost = 400000,
        MinorCostMultiplier = 1.8,
        MaximumMinorLevel = 5,
        StartingBoost = 2,
        BoostPerMinor = 1,
        StartingZoneLength = 8,
        ZoneLengthPerMinor = 2,
    },

    Major2 = {
        UnlockCost = 5500000,
        FirstMinorCost = 6400000,
        MinorCostMultiplier = 1.8,
        MaximumMinorLevel = 5,
        SpeedPerMinor = 1,
        SecondLaneOffset = 4.65,
    },

    Major3 = {
        UnlockCost = 70000000,
        FirstMinorCost = 80000000,
        MinorCostMultiplier = 1.8,
        MaximumMinorLevel = 5,
        WidthPerMinor = 0.5,
        LaneGap = 0.75,
    },

    Major4 = {
        UnlockCost = 950000000,
        FirstMinorCost = 1200000000,
        MinorCostMultiplier = 1.8,
        MaximumMinorLevel = 5,
        BaseChance = 0.20,
        ChanceAfterMinor1 = 0.25,
        ChanceAfterMinor3 = 0.30,
        BaseLevelsPerStage = 1,
        LevelsAfterMinor2 = 2,
        LevelsAfterMinor4 = 3,
        SecondStationAfterMinor5 = true,
        StationSpacing = 4.5,
        StationLength = 2.2,
        StationHeight = 3.2,
    },

    Conveyor = {
        Length = 28,
        Width = 3.9,
        Thickness = 0.5,
        Height = 0.25,
        RailHeight = 1.5,
        RailThickness = 0.25,
        StartingSpeed = 5,
        MaximumSpeed = 38,
        SpeedUpgradeIncrement = 1,
        MaximumSpeedUpgradeLevel = 33,
        FirstSpeedUpgradeCost = 100000,
        SpeedUpgradeCostMultiplier = 1.8,
    },

    Rebirth = {
        BonusBase = 100,
        BonusDivisor = 100,
        BonusExponent = 0.7,
        AutoDispensingUnlock = 5,
    },

    AutoDispensing = {
        BaseMinInterval = 6,
        BaseMaxInterval = 7,
        MinimumMinInterval = 0.5,
        MinimumMaxInterval = 1.5,
        MaximumSpeedLevel = 20,
        FirstSpeedUpgradeCost = 50000000,
        InstantDispenseChanceCost = 500000000000000,
        InstantDispenseChance = 0.05,
    },
}

-- Returns the cost of the next shared Conveyor Speed upgrade.
-- Level 0 means the next purchase is upgrade 1 at ƀ100,000.
function Config.GetConveyorSpeedUpgradeCost(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.Conveyor.MaximumSpeedUpgradeLevel)

    if level >= Config.Conveyor.MaximumSpeedUpgradeLevel then
        return nil
    end

    local cost = Config.Conveyor.FirstSpeedUpgradeCost
        * (Config.Conveyor.SpeedUpgradeCostMultiplier ^ level)

    return math.floor(cost)
end

-- Returns the cost of the next Arena Expansion purchase.
-- Level 0 means the first purchase at ƀ50,000,000.
function Config.GetArenaExpansionCost(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.ArenaExpansion.MaximumLevel)
    if level >= Config.ArenaExpansion.MaximumLevel then
        return nil
    end
    local cost = Config.ArenaExpansion.FirstCost
        * (Config.ArenaExpansion.CostMultiplier ^ level)
    if cost ~= cost or cost == math.huge or cost > 9e15 then
        return nil
    end
    return math.floor(cost)
end

-- Returns the cost of the next Coin Acceleration Zone minor upgrade.
function Config.GetMajor1MinorCost(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.Major1.MaximumMinorLevel)

    if level >= Config.Major1.MaximumMinorLevel then
        return nil
    end

    return math.floor(
        Config.Major1.FirstMinorCost
            * (Config.Major1.MinorCostMultiplier ^ level)
    )
end

-- Returns the cost of the next Major 2 minor upgrade.
function Config.GetMajor2MinorCost(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.Major2.MaximumMinorLevel)

    if level >= Config.Major2.MaximumMinorLevel then
        return nil
    end

    return math.floor(
        Config.Major2.FirstMinorCost
            * (Config.Major2.MinorCostMultiplier ^ level)
    )
end

-- Returns the cost of the next Major 3 capacity minor upgrade.
function Config.GetMajor3MinorCost(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.Major3.MaximumMinorLevel)
    if level >= Config.Major3.MaximumMinorLevel then return nil end
    return math.floor(Config.Major3.FirstMinorCost
        * (Config.Major3.MinorCostMultiplier ^ level))
end

-- Returns the cost of the next Major 4 coin-level upgrader minor upgrade.
function Config.GetMajor4MinorCost(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.Major4.MaximumMinorLevel)
    if level >= Config.Major4.MaximumMinorLevel then return nil end
    return math.floor(Config.Major4.FirstMinorCost
        * (Config.Major4.MinorCostMultiplier ^ level))
end

-- Returns the cost of the next Auto Dispensing speed upgrade.
-- The first five upgrades use a 1.5x multiplier. From upgrade 6 onward,
-- the multiplier increases by 0.05 with each successive upgrade.
function Config.GetDispenseSpeedUpgradeCost(currentLevel)
    local level = math.max(0, math.floor(tonumber(currentLevel) or 0))
    local nextLevel = level + 1
    if nextLevel > Config.AutoDispensing.MaximumSpeedLevel then
        return nil
    end

    local cost = Config.AutoDispensing.FirstSpeedUpgradeCost
    for upgradeNumber = 2, nextLevel do
        local multiplier = upgradeNumber <= 5
            and 1.5
            or (1.5 + 0.05 * (upgradeNumber - 5))
        cost *= multiplier
    end

    return math.floor(cost)
end

-- Returns the random waiting interval for the current speed level.
-- Level 1 is exactly 5.5-6.5 seconds; level 20 reaches 0.5-1.5 seconds.
-- The curved progression is calculated to meet both endpoints exactly.
function Config.GetDispenseInterval(currentLevel)
    local level = math.clamp(math.floor(tonumber(currentLevel) or 0), 0,
        Config.AutoDispensing.MaximumSpeedLevel)

    if level == 0 then
        return Config.AutoDispensing.BaseMinInterval,
            Config.AutoDispensing.BaseMaxInterval
    end

    local exponent = math.log(10 / 11) / math.log(0.95)
    local remaining = 1 - (level / Config.AutoDispensing.MaximumSpeedLevel)
    local offset = 5.5 * (remaining ^ exponent)
    local minimum = Config.AutoDispensing.MinimumMinInterval + offset
    return minimum, minimum + 1
end

-- Returns the Money required for a given rebirth number.
-- The four phases meet with matching values and growth rates.
function Config.GetRebirthRequirement(rebirthNumber)
    if typeof(rebirthNumber) ~= "number" then
        return nil
    end

    local r = math.max(1, math.floor(rebirthNumber))
    local requirement

    if r <= 5 then
        requirement = 25000 + 5000 * (r - 1)
    elseif r <= 15 then
        local n = r - 5
        requirement = 45000 + 5000 * n + 250 * n * n
    elseif r <= 30 then
        local n = r - 15
        requirement = 120000 + (240000 * n) / (n + 24)
    else
        local phaseThreeEnd = 120000 + (240000 * 15) / (15 + 24)
        local phaseThreeSlope = (240000 * 24) / ((15 + 24) * (15 + 24))
        local m = r - 30

        requirement = phaseThreeEnd
            + phaseThreeSlope * m
            + 100 * m * m
    end

    return math.floor(requirement)
end

-- The bonus is a one-time Money award calculated from pre-rebirth Money.
function Config.GetRebirthBonus(moneyBeforeRebirth)
    local safeMoney = math.max(0, moneyBeforeRebirth)
    return math.floor(
        Config.Rebirth.BonusBase
            * (safeMoney / Config.Rebirth.BonusDivisor) ^ Config.Rebirth.BonusExponent
    )
end

-- The permanent boost approaches 10x as rebirth count increases.
function Config.GetRebirthBoost(rebirthCount)
    local safeCount = math.max(0, math.floor(rebirthCount))
    return 1 + (9 * safeCount) / (safeCount + 20)
end

return Config
