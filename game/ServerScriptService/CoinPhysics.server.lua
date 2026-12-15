-- CoinPhysics.server.lua
-- Coins lose bounce energy naturally, so they can eventually settle
-- on a payout pad and be relaunched by its physical piston movement.

local coinsFolder = workspace:WaitForChild("Coins")

local function setupCoin(coin)
    if not coin:IsA("BasePart") then
        return
    end

    coin.CustomPhysicalProperties = PhysicalProperties.new(
        1,    -- Density
        0.35, -- Friction
        0.35, -- Elasticity
        1,    -- Friction weight
        1     -- Elasticity weight
    )

    local impulse = Vector3.new(0, 4, 0) * coin.AssemblyMass
    coin:ApplyImpulse(impulse)
end

for _, coin in ipairs(coinsFolder:GetChildren()) do
    setupCoin(coin)
end

coinsFolder.ChildAdded:Connect(setupCoin)

print("Coin physics is ready: bounce energy gradually dissipates.")
