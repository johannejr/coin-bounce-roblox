-- CoinPhysics.server.lua
-- Gives every spawned coin bouncy physics and a small upward starting bounce.

local coinsFolder = workspace:WaitForChild("Coins")

local function setupCoin(coin)
    if not coin:IsA("BasePart") then
        return
    end

    -- High elasticity makes the coin bounce when it hits a surface.
    coin.CustomPhysicalProperties = PhysicalProperties.new(
        1,    -- Density
        0.3,  -- Friction
        0.85, -- Elasticity
        1,    -- Friction weight
        1     -- Elasticity weight
    )

    -- Keep the initial movement vertical so the conveyor controls
    -- the coin's left-to-right travel.
    local impulse = Vector3.new(0, 4, 0) * coin.AssemblyMass
    coin:ApplyImpulse(impulse)
end

for _, coin in ipairs(coinsFolder:GetChildren()) do
    setupCoin(coin)
end

coinsFolder.ChildAdded:Connect(setupCoin)

print("Coin physics is ready.")
