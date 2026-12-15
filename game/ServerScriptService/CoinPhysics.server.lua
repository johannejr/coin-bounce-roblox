-- CoinPhysics.server.lua
-- Gives every coin near-perfectly elastic, frictionless collision physics.
-- Coins retain their bounce energy instead of gradually settling.

local coinsFolder = workspace:WaitForChild("Coins")

local function setupCoin(coin)
    if not coin:IsA("BasePart") then
        return
    end

    -- Maximum elasticity and zero friction make collisions conserve
    -- as much motion energy as Roblox's physics solver allows.
    coin.CustomPhysicalProperties = PhysicalProperties.new(
        1, -- Density
        0, -- Friction
        1, -- Elasticity
        1, -- Friction weight
        1  -- Elasticity weight
    )

    -- Give newly created coins a small initial upward bounce.
    local impulse = Vector3.new(0, 4, 0) * coin.AssemblyMass
    coin:ApplyImpulse(impulse)
end

for _, coin in ipairs(coinsFolder:GetChildren()) do
    setupCoin(coin)
end

coinsFolder.ChildAdded:Connect(setupCoin)

print("Coin physics is ready: maximum elasticity and zero friction.")
