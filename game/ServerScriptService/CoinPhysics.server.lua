-- CoinPhysics.server.lua
-- Applies natural energy loss to every player's own coins.

local Workspace = game:GetService("Workspace")

local function setupCoin(coin)
    if not coin:IsA("BasePart") or coin:GetAttribute("PhysicsReady") then
        return
    end
    coin:SetAttribute("PhysicsReady", true)
    coin.CustomPhysicalProperties = PhysicalProperties.new(1, 0.35, 0.35, 1, 1)
    coin:ApplyImpulse(Vector3.new(0, 4, 0) * coin.AssemblyMass)
end

local function setupArena(arena)
    local coins = arena:WaitForChild("Coins")
    coins.ChildAdded:Connect(setupCoin)
    for _, coin in ipairs(coins:GetChildren()) do
        setupCoin(coin)
    end
end

local arenas = Workspace:WaitForChild("PlayerArenas")
arenas.ChildAdded:Connect(setupArena)
for _, arena in ipairs(arenas:GetChildren()) do
    task.spawn(setupArena, arena)
end

print("Per-arena coin physics is ready.")
