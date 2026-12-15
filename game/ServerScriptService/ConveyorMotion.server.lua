-- ConveyorMotion.server.lua
-- Carries coins from left to right while they are on the conveyor belt.

local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local arena = workspace:WaitForChild("Arena")
local belt = arena:WaitForChild("Conveyor"):WaitForChild("Belt")
local coinsFolder = workspace:WaitForChild("Coins")

local function isOnBelt(coin)
    local localPosition = belt.CFrame:PointToObjectSpace(coin.Position)
    local beltTop = belt.Size.Y / 2

    -- Coins are rotated flat, so their local X size is their vertical thickness.
    local coinBottom = localPosition.Y - (coin.Size.X / 2)

    local withinLength = math.abs(localPosition.X)
        <= (belt.Size.X / 2) + 0.2
    local withinWidth = math.abs(localPosition.Z)
        <= (belt.Size.Z / 2) - (coin.Size.Z / 2)
    local closeToSurface = coinBottom <= beltTop + 0.45
        and coinBottom >= beltTop - 0.35

    return withinLength and withinWidth and closeToSurface
end

RunService.Heartbeat:Connect(function()
    local speed = belt:GetAttribute("Speed") or Config.Conveyor.StartingSpeed

    for _, coin in ipairs(coinsFolder:GetChildren()) do
        if coin:IsA("BasePart") and coin.Name == "Coin" and not coin.Anchored then
            if isOnBelt(coin) then
                local velocity = coin.AssemblyLinearVelocity

                -- Set horizontal travel while preserving vertical bounce
                -- and sideways movement.
                coin.AssemblyLinearVelocity = Vector3.new(
                    speed,
                    velocity.Y,
                    velocity.Z
                )
            end
        end
    end
end)

print("Conveyor coin movement is ready.")
