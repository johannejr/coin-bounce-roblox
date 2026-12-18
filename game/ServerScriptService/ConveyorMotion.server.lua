-- ConveyorMotion.server.lua
-- Moves coins only along the conveyor belonging to their arena.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local arenas = Workspace:WaitForChild("PlayerArenas")

local function isOnBelt(coin, belt)
    local localPosition = belt.CFrame:PointToObjectSpace(coin.Position)
    local beltTop = belt.Size.Y / 2
    local coinBottom = localPosition.Y - (coin.Size.X / 2)
    local withinLength = math.abs(localPosition.X) <= belt.Size.X / 2 + 0.2
    local withinWidth = math.abs(localPosition.Z) <= belt.Size.Z / 2 - coin.Size.Z / 2
    local closeToSurface = coinBottom <= beltTop + 0.45 and coinBottom >= beltTop - 0.35
    return withinLength and withinWidth and closeToSurface
end

RunService.Heartbeat:Connect(function()
    for _, arena in ipairs(arenas:GetChildren()) do
        local conveyor = arena:FindFirstChild("Conveyor")
        local coins = arena:FindFirstChild("Coins")
        if conveyor and coins then
            local belts = {}
            for _, descendant in ipairs(conveyor:GetDescendants()) do
                if descendant:IsA("BasePart") and descendant.Name == "Belt" then
                    table.insert(belts, descendant)
                end
            end

            for _, belt in ipairs(belts) do
                local speed = belt:GetAttribute("Speed") or Config.Conveyor.StartingSpeed
                for _, coin in ipairs(coins:GetChildren()) do
                    if coin:IsA("BasePart") and coin.Name == "Coin" and not coin.Anchored
                        and isOnBelt(coin, belt) then
                        local velocity = coin.AssemblyLinearVelocity
                        coin.AssemblyLinearVelocity = Vector3.new(speed, velocity.Y, velocity.Z)
                        break
                    end
                end
            end
        end
    end
end)

print("Per-arena conveyor movement is ready.")
