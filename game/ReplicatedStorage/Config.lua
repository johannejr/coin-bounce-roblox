-- Shared settings for the first Coin Bounce prototype.
-- Other scripts can read these values from ReplicatedStorage.

local Config = {
    StartingMoney = 0,

    Coin = {
        StartingValue = 1,
        SpawnCost = 10,
    },

    Payout = {
        Cooldown = 0.5,
    },

    Arena = {
        Radius = 18,
        WallHeight = 24,
        WallThickness = 1,
        FrontTransparency = 0.7,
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
        -- Phase 1: almost-linear growth (rebirths 1–5).
        requirement = 25000 + 5000 * (r - 1)

    elseif r <= 15 then
        -- Phase 2: slight acceleration (rebirths 6–15).
        local n = r - 5
        requirement = 45000 + 5000 * n + 250 * n * n

    elseif r <= 30 then
        -- Phase 3: slowly approaches a $360,000 plateau.
        local n = r - 15
        requirement = 120000 + (240000 * n) / (n + 24)

    else
        -- Phase 4: gentle acceleration, smoothly continuing Phase 3.
        local phaseThreeEnd = 120000 + (240000 * 15) / (15 + 24)
        local phaseThreeSlope = (240000 * 24) / ((15 + 24) * (15 + 24))
        local m = r - 30

        requirement = phaseThreeEnd
            + phaseThreeSlope * m
            + 100 * m * m
    end

    -- Money requirements are whole numbers, rounded down.
    return math.floor(requirement)
end

return Config
