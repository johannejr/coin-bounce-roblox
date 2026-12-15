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

    Conveyor = {
        Length = 28,
        Width = 3.9,
        Thickness = 0.5,
        Height = 0.25,
        RailHeight = 1.5,
        RailThickness = 0.25,
        StartingSpeed = 4,
    },

    Rebirth = {
        BonusBase = 100,
        BonusDivisor = 100,
        BonusExponent = 0.7,
        AutoDispensingUnlock = 5,
    },
}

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
