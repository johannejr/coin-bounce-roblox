-- ChuteBuilder.server.lua
-- Builds the shared chute template and guides coins through each cloned chute.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local arenaTemplate = Workspace:WaitForChild("Arena")
local conveyor = arenaTemplate:WaitForChild("Conveyor")

local chuteFolder = Instance.new("Folder")
chuteFolder.Name = "CoinChute"
chuteFolder.Parent = arenaTemplate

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

local function makeOrientedPart(parent, name, size, position, direction, normal, material, color)
    local part = Instance.new("Part")
    part.Name = name
    part.CFrame = CFrame.fromMatrix(position, direction, normal, Vector3.new(0, 0, 1))
    part.Size = size
    part.Anchored = true
    part.CanCollide = true
    part.Material = material
    part.Color = color
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = parent
    return part
end

for index = 1, #points - 1 do
    local startPoint = points[index]
    local endPoint = points[index + 1]
    local offset = endPoint - startPoint
    local length = offset.Magnitude
    local direction = offset.Unit
    local normal = Vector3.new(-direction.Y, direction.X, 0)
    local middle = (startPoint + endPoint) / 2

    makeOrientedPart(
        chuteFolder,
        "ChuteFloor_" .. index,
        Vector3.new(length + 0.15, FLOOR_THICKNESS, CHUTE_WIDTH),
        middle - normal * (FLOOR_THICKNESS / 2),
        direction,
        normal,
        Enum.Material.Metal,
        Color3.fromRGB(75, 82, 92)
    )

    for _, side in ipairs({-1, 1}) do
        local wallCenter = middle
            + normal * (WALL_HEIGHT / 2 - FLOOR_THICKNESS / 2)
            + Vector3.new(0, 0, side * (CHUTE_WIDTH / 2 - WALL_THICKNESS / 2))
        makeOrientedPart(
            chuteFolder,
            "ChuteSide_" .. index .. "_" .. side,
            Vector3.new(length + 0.15, WALL_HEIGHT, WALL_THICKNESS),
            wallCenter,
            direction,
            normal,
            Enum.Material.Metal,
            Color3.fromRGB(48, 54, 64)
        )
    end

    local roofCenter = middle + normal * (WALL_HEIGHT - FLOOR_THICKNESS / 2)
    local roof = makeOrientedPart(
        chuteFolder,
        "ChuteRoof_" .. index,
        Vector3.new(length + 0.15, ROOF_THICKNESS, CHUTE_WIDTH),
        roofCenter,
        direction,
        normal,
        Enum.Material.Glass,
        Color3.fromRGB(100, 220, 255)
    )
    roof.Transparency = 0.72

    local zone = Instance.new("Part")
    zone.Name = "ChuteZone_" .. index
    zone.Size = Vector3.new(length + 1.5, WALL_HEIGHT + 1.5, CHUTE_WIDTH + 1)
    zone.CFrame = CFrame.fromMatrix(middle, direction, normal, Vector3.new(0, 0, 1))
    zone.Anchored = true
    zone.CanCollide = false
    zone.CanTouch = false
    zone.CanQuery = false
    zone.Transparency = 1
    zone:SetAttribute("SegmentIndex", index)
    zone:SetAttribute("SegmentLength", length)
    zone.Parent = chuteFolder
end

local arenas = Workspace:WaitForChild("PlayerArenas")
local activeCoins = {}
local boostedCoins = {}
local randomGenerator = Random.new()

local function getSegments(chute)
    local segments = {}
    for _, child in ipairs(chute:GetChildren()) do
        if child:IsA("BasePart") and child.Name:match("^ChuteZone_") then
            table.insert(segments, child)
        end
    end
    table.sort(segments, function(a, b)
        return (a:GetAttribute("SegmentIndex") or 0)
            < (b:GetAttribute("SegmentIndex") or 0)
    end)
    return segments
end

local function applyExitBoost(coin, arena)
    if boostedCoins[coin] then return end

    local localX = randomGenerator:NextNumber(-0.45, 0.45)
    local localZ = randomGenerator:NextNumber(-0.45, 0.45)
    local localDirection = Vector3.new(localX, -1, localZ).Unit
    local worldDirection = arena:GetPivot():VectorToWorldSpace(localDirection).Unit

    coin:ApplyImpulse(worldDirection * coin.AssemblyMass * EXIT_BOOST_SPEED)
    boostedCoins[coin] = true
end

local function getOrCreateRotator(coin)
    local state = activeCoins[coin]
    if state then return state end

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

    state = {attachment = attachment, align = align, lastSeen = os.clock()}
    activeCoins[coin] = state
    return state
end

local function findSegment(coin, segments)
    local bestSegment
    local bestDistance = math.huge
    local bestProgress = 0

    for _, zone in ipairs(segments) do
        local length = zone:GetAttribute("SegmentLength") or zone.Size.X
        local arena = zone:FindFirstAncestorOfClass("Model")
        local expansionScale = arena
            and (tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1) or 1
        local localPosition = zone.CFrame:PointToObjectSpace(coin.Position)
        local inside = math.abs(localPosition.X) <= length / 2 + 0.75 * expansionScale
            and math.abs(localPosition.Y) <= WALL_HEIGHT / 2 * expansionScale + 1.1 * expansionScale
            and math.abs(localPosition.Z) <= CHUTE_WIDTH / 2 * expansionScale + 0.8 * expansionScale

        if inside and localPosition.Magnitude < bestDistance then
            bestDistance = localPosition.Magnitude
            bestSegment = zone
            local index = zone:GetAttribute("SegmentIndex") or 1
            local alpha = math.clamp((localPosition.X + length / 2) / length, 0, 1)
            bestProgress = (index - 1 + alpha) / (#segments)
        end
    end
    return bestSegment, bestProgress
end

RunService.Heartbeat:Connect(function()
    local now = os.clock()

    for _, arena in ipairs(arenas:GetChildren()) do
        local coins = arena:FindFirstChild("Coins")
        local chute = arena:FindFirstChild("CoinChute")
        if coins and chute then
            local segments = getSegments(chute)
            local arenaPivot = arena:GetPivot()

            for _, coin in ipairs(coins:GetChildren()) do
                if coin:IsA("BasePart") and coin.Name == "Coin" and not coin.Anchored then
                    local localPosition = arenaPivot:PointToObjectSpace(coin.Position)
                    local expansionScale = tonumber(arena:GetAttribute("ArenaExpansionScale")) or 1
                    local insideOpening = localPosition.Y < EXIT_OPENING_Y * expansionScale
                        and math.abs(localPosition.X) <= EXIT_HALF_WIDTH * expansionScale
                        and math.abs(localPosition.Z) <= ARENA_HALF_DEPTH * expansionScale

                    if insideOpening then
                        applyExitBoost(coin, arena)
                    end

                    local segment, progress = findSegment(coin, segments)
                    if segment then
                        local state = getOrCreateRotator(coin)
                        state.lastSeen = now
                        local roll = math.rad(ROTATION_DEGREES * progress)
                        state.align.CFrame =
                            arenaPivot.Rotation
                            * CFrame.Angles(roll, 0, 0)
                            * CFrame.Angles(0, 0, math.rad(90))
                        coin.AssemblyLinearVelocity =
                            segment.CFrame.RightVector * TRAVEL_SPEED
                    end
                end
            end
        end
    end

    for coin, state in pairs(activeCoins) do
        if not coin.Parent or now - state.lastSeen > 0.4 then
            state.align:Destroy()
            state.attachment:Destroy()
            activeCoins[coin] = nil
        end
    end

    for coin in pairs(boostedCoins) do
        if not coin.Parent then boostedCoins[coin] = nil end
    end
end)

print("Built a reusable enclosed chute and enabled per-arena coin guidance.")
