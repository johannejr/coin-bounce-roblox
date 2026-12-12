-- CoinPhysics.server.lua
-- Gives every spawned coin bouncy physics and a starting push.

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

    -- Push the coin in a random horizontal direction.
    local pushX = math.random(-10, 10)
    local pushZ = math.random(-10, 10)

    -- ApplyImpulse uses mass, so the push behaves consistently.
    local impulse = Vector3.new(pushX, 4, pushZ) * coin.AssemblyMass
    coin:ApplyImpulse(impulse)
end

-- Handle coins that already exist.
for _, coin in ipairs(coinsFolder:GetChildren()) do
    setupCoin(coin)
end

-- Handle coins created later.
coinsFolder.ChildAdded:Connect(setupCoin)

print("Coin physics is ready.")
