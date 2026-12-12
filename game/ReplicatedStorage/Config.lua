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
}

return Config
