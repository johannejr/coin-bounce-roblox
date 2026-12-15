-- ChuteBuilder.server.lua
-- Builds an enclosed rising chute from the conveyor to the arena's open top.
-- Coins are carried along the chute and gradually rotate 90 degrees to stand upright.

local RunService = game:GetService("RunService")

local arena = workspace:WaitForChild("Arena")
local conveyor = arena:WaitForChild("Conveyor")
local belt = conveyor:WaitForChild("Belt")
local coinsFolder = workspace:WaitForChild("Coins")

local chuteFolder = Instance.new("Folder")
chuteFolder.Name = "CoinChute"
chuteFolder.Parent = arena

local CHUTE_WIDTH = 3.9
local WALL_HEIGHT = 3.4
local WALL_THICKNESS = 0.25
local FLOOR_THICKNESS = 0.35
local ROOF_THICKNESS = 0.25
local TRAVEL_SPEED = 9
local ROTATION_DEGREES = 90
local EXIT_BOOST_SPEED = 3.5
local EXIT_OPENING_Y = 23.5
local EXIT_HALF_WIDTH = 9.5
local ARENA_HALF_DEPTH = 7.2

-- The route rises outside the arena's right wall, then curves back
-- over the open top. The final section enters through the top opening.
local points = {
    Vector3.new(14.0, 0.85, 0),
    Vector3.new(17.0, 3.0, 0),
    Vector3.new(20.0, 7.0, 0),
    Vector3.new(21.0, 12.0, 0),
    Vector3.new(21.0, 18.5, 0),
    Vector3.new(17.0, 22.0, 0),
    Vector3.new(10.0, 24.0, 0),
    Vector3.new(0.0, 24.5, 0),
}

local function makeOrientedPart(name, size, position, direction, normal, material, color)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = CFrame.fromMatrix(
        position,
        direction,
        normal,
        Vector3.new(0, 0, 1)
    )
    part.Anchored = true
    part.CanCollide = true
    part.Material = material
    part.Color = color
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = chuteFolder
    return part
end

local segments = {}

for index = 1, #points - 1 do
    local startPoint = points[index]
    local endPoint = points[index + 1]
    local offset = endPoint - startPoint
    local length = offset.Magnitude
    local direction = offset.Unit
    local normal = Vector3.new(-direction.Y, direction.X, 0)
    local middle = (startPoint + endPoint) / 2

    local floorCenter = middle - normal * (FLOOR_THICKNESS / 2)
    makeOrientedPart(
        "ChuteFloor_" .. index,
        Vector3.new(length + 0.15, FLOOR_THICKNESS, CHUTE_WIDTH),
        floorCenter,
        direction,
        normal,
        Enum.Material.Metal,
        Color3.fromRGB(75, 82, 92)
    )

    -- Two tall side walls keep coins inside while the track rises.
    for _, side in ipairs({-1, 1}) do
        local wallCenter = middle
            + normal * (WALL_HEIGHT / 2 - FLOOR_THICKNESS / 2)
            + Vector3.new(0, 0, side * (CHUTE_WIDTH / 2 - WALL_THICKNESS / 2))

        makeOrientedPart(
            "ChuteSide_" .. index .. "_" .. side,
            Vector3.new(length + 0.15, WALL_HEIGHT, WALL_THICKNESS),
            wallCenter,
            direction,
            normal,
            Enum.Material.Metal,
            Color3.fromRGB(48, 54, 64)
        )
    end

    -- A clear roof makes the route an enclosed chute.
    local roofCenter = middle
        + normal * (WALL_HEIGHT - FLOOR_THICKNESS / 2)

    local roof = makeOrientedPart(
        "ChuteRoof_" .. index,
        Vector3.new(length + 0.15, ROOF_THICKNESS, CHUTE_WIDTH),
        roofCenter,
        direction,
        normal,
        Enum.Material.Glass,
        Color3.fromRGB(100, 220, 255)
    )
    roof.Transparency = 0.72

    -- Invisible detection volume used to guide and rotate coins.
    local zone = Instance.new("Part")
    zone.Name = "ChuteZone_" .. index
    zone.Size = Vector3.new(length + 1.5, WALL_HEIGHT + 1.5, CHUTE_WIDTH + 1)
    zone.CFrame = CFrame.fromMatrix(
        middle,
        direction,
        normal,
        Vector3.new(0, 0, 1)
    )
    zone.Anchored = true
    zone.CanCollide = false
    zone.CanTouch = false
    zone.CanQuery = false
    zone.Transparency = 1
    zone.Parent = chuteFolder

    table.insert(segments, {
        zone = zone,
        direction = direction,
        length = length,
    })
end

local activeCoins = {}
local boostedCoins = {}
local randomGenerator = Random.new()

local function applyExitBoost(coin)
    if boostedCoins[coin] then
        return
    end

    -- The downward component is always dominant, so every random
    -- direction still sends the coin into the arena.
    local randomX = randomGenerator:NextNumber(-0.45, 0.45)
    local randomZ = randomGenerator:NextNumber(-0.45, 0.45)
    local direction = Vector3.new(randomX, -1, randomZ).Unit

    coin:ApplyImpulse(direction * coin.AssemblyMass * EXIT_BOOST_SPEED)
    boostedCoins[coin] = true
end

local function getOrCreateRotator(coin)
    local state = activeCoins[coin]
    if state then
        return state
    end

    local attachment = Instance.new("Attachment")
    attachment.Name = "ChuteRotationAttachment"
    attachment.Parent = coin

    local align = Instance.new("AlignOrientation")
    align.Name = "ChuteCoinRotator"
    align.Mode = Enum.OrientationAlignmentMode.OneAttachment
    align.Attachment0 = attachment
    align.RigidityEnabled = false
    align.Responsiveness = 12
    align.MaxTorque = 1000000
    align.MaxAngularVelocity = math.rad(140)
    align.Parent = coin

    state = {
        attachment = attachment,
        align = align,
        lastSeen = os.clock(),
    }
    activeCoins[coin] = state
    return state
end

local function findSegment(coin)
    local bestSegment = nil
    local bestDistance = math.huge
    local bestProgress = 0

    for index, segment in ipairs(segments) do
        local localPosition = segment.zone.CFrame:PointToObjectSpace(coin.Position)
        local inside = math.abs(localPosition.X) <= segment.length / 2 + 0.75
            and math.abs(localPosition.Y) <= WALL_HEIGHT / 2 + 1.1
            and math.abs(localPosition.Z) <= CHUTE_WIDTH / 2 + 0.8

        if inside then
            local distance = localPosition.Magnitude
            if distance < bestDistance then
                bestDistance = distance
                bestSegment = segment
                local alpha = math.clamp(
                    (localPosition.X + segment.length / 2) / segment.length,
                    0,
                    1
                )
                bestProgress = (index - 1 + alpha) / #segments
            end
        end
    end

    return bestSegment, bestProgress
end

RunService.Heartbeat:Connect(function()
    local now = os.clock()

    for _, coin in ipairs(coinsFolder:GetChildren()) do
        if coin:IsA("BasePart") and coin.Name == "Coin" and not coin.Anchored then
            -- Once the coin has cleared the top opening and is falling
            -- into the arena, give it one small randomized inward boost.
            local insideTopOpening = coin.Position.Y < EXIT_OPENING_Y
                and math.abs(coin.Position.X) <= EXIT_HALF_WIDTH
                and math.abs(coin.Position.Z) <= ARENA_HALF_DEPTH

            if insideTopOpening then
                applyExitBoost(coin)
            end

            local segment, progress = findSegment(coin)

            if segment then
                local state = getOrCreateRotator(coin)
                state.lastSeen = now

                -- Begin with the coin lying flat (face upward), then
                -- smoothly roll it through 90 degrees as it travels.
                local roll = math.rad(ROTATION_DEGREES * progress)
                state.align.CFrame =
                    CFrame.Angles(roll, 0, 0)
                    * CFrame.Angles(0, 0, math.rad(90))

                -- Carry the coin along the rising route.
                coin.AssemblyLinearVelocity = segment.direction * TRAVEL_SPEED
            end
        end
    end

    -- Release the alignment after a coin has left the chute.
    for coin, state in pairs(activeCoins) do
        if not coin.Parent or now - state.lastSeen > 0.4 then
            state.align:Destroy()
            state.attachment:Destroy()
            activeCoins[coin] = nil
        end
    end

    for coin in pairs(boostedCoins) do
        if not coin.Parent then
            boostedCoins[coin] = nil
        end
    end
end)

print("Built the enclosed rising coin chute with a gradual 90-degree twist.")
