-- PayoutSystem.server.lua
-- Prototype payout system for the three striped sections at the bottom
-- of the Coin Bounce chamber. This first version assumes one player.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local coinsFolder = Workspace:WaitForChild("Coins")

local payoutFolder = Instance.new("Folder")
payoutFolder.Name = "PayoutZones"
payoutFolder.Parent = Workspace

local PAYOUT_COOLDOWN = 0.5
local lastPayout = {}

-- Create the player's money stat.
local function setupPlayer(player)
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player

    local money = Instance.new("IntValue")
    money.Name = "Money"
    money.Value = 0
    money.Parent = leaderstats
end

Players.PlayerAdded:Connect(setupPlayer)

-- Also handle a player who joined before this script started.
for _, player in ipairs(Players:GetPlayers()) do
    if not player:FindFirstChild("leaderstats") then
        setupPlayer(player)
    end
end

local function awardPayout(hit)
    -- Only coins from our Coins folder can earn money.
    if not hit:IsA("BasePart") or hit.Parent ~= coinsFolder then
        return
    end

    local value = hit:GetAttribute("Value")
    if typeof(value) ~= "number" then
        return
    end

    local now = os.clock()
    local previousPayout = lastPayout[hit] or 0

    -- Stop one coin from paying every physics frame while touching a strip.
    if now - previousPayout < PAYOUT_COOLDOWN then
        return
    end
    lastPayout[hit] = now

    -- This prototype is single-player: award the current player.
    local player = Players:GetPlayers()[1]
    if not player then
        return
    end

    local leaderstats = player:FindFirstChild("leaderstats")
    local money = leaderstats and leaderstats:FindFirstChild("Money")
    if money then
        money.Value += value
        print("Payout: +$" .. value .. " | Total: $" .. money.Value)
    end
end

local function createPayoutZone(name, position, size, rotationDegrees)
    local zone = Instance.new("Part")
    zone.Name = name
    zone.Size = size
    zone.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(rotationDegrees))
    zone.Anchored = true
    zone.CanCollide = false
    zone.CanTouch = true
    zone.Transparency = 1
    zone.Parent = payoutFolder

    zone.Touched:Connect(awardPayout)
end

-- Three invisible hitboxes follow the lower-left, bottom, and lower-right
-- striped payout sections shown in the reference video.
-- These are starter positions and will need visual adjustment in Studio.
createPayoutZone(
    "LeftPayoutStrip",
    Vector3.new(-10, 5, 0),
    Vector3.new(11, 2, 3),
    -45
)

createPayoutZone(
    "BottomPayoutStrip",
    Vector3.new(0, 0.5, 0),
    Vector3.new(13, 2, 3),
    0
)

createPayoutZone(
    "RightPayoutStrip",
    Vector3.new(10, 5, 0),
    Vector3.new(11, 2, 3),
    45
)

print("Payout system ready.")
