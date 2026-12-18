-- ArenaExpansionUtil.lua
-- Applies incremental geometric scaling around an arena's pivot.
-- Coins keep their own dimensions; Coin Level Upgrader stations keep their sizes.
local Util = {}

function Util.ScaleArena(arena, factor)
    if not arena or not arena:IsA("Model") or typeof(factor) ~= "number"
        or factor <= 0 or factor == 1 then
        return false
    end

    local pivot = arena:GetPivot()
    for _, descendant in ipairs(arena:GetDescendants()) do
        if descendant:IsA("BasePart") then
            local inCoins = descendant:FindFirstAncestor("Coins") ~= nil
            local isFixedSizeStation = descendant.Name:match("^CoinLevelUpgrader_") ~= nil
                or descendant.Name == "CoinPurchasePad"
                or descendant.Name == "PlayerSpawnPoint"
                or descendant:GetAttribute("DoNotScaleSize") == true
            local relative = pivot:ToObjectSpace(descendant.CFrame)
            local scaledPosition = relative.Position * factor
            if descendant.Name == "PlayerSpawnPoint"
                or descendant:GetAttribute("PreserveVerticalPosition") == true then
                scaledPosition = Vector3.new(
                    relative.Position.X * factor,
                    relative.Position.Y,
                    relative.Position.Z * factor
                )
            end
            descendant.CFrame = pivot
                * CFrame.new(scaledPosition)
                * relative.Rotation

            if not inCoins and not isFixedSizeStation then
                descendant.Size *= factor
            end

            local segmentLength = descendant:GetAttribute("SegmentLength")
            if typeof(segmentLength) == "number" then
                descendant:SetAttribute("SegmentLength", segmentLength * factor)
            end
        end
    end
    return true
end

return Util
