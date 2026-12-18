-- ServerSelector.server.lua
-- Publishes live public-server counts and lets players switch to another server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")

local MAX_PLAYERS = 12
local HEARTBEAT_SECONDS = 20
local RECORD_TTL_SECONDS = 65
local MAX_LISTED_SERVERS = 100

local serverMap = MemoryStoreService:GetSortedMap("CoinBounce_PublicServers_v1")

local getServers = ReplicatedStorage:FindFirstChild("GetPublicServers")
if not getServers then
    getServers = Instance.new("RemoteFunction")
    getServers.Name = "GetPublicServers"
    getServers.Parent = ReplicatedStorage
end

local requestJoin = ReplicatedStorage:FindFirstChild("RequestServerJoin")
if not requestJoin then
    requestJoin = Instance.new("RemoteEvent")
    requestJoin.Name = "RequestServerJoin"
    requestJoin.Parent = ReplicatedStorage
end

local serverStatus = ReplicatedStorage:FindFirstChild("ServerSelectorStatus")
if not serverStatus then
    serverStatus = Instance.new("RemoteEvent")
    serverStatus.Name = "ServerSelectorStatus"
    serverStatus.Parent = ReplicatedStorage
end

local function publishServer()
    if game.JobId == "" then
        return
    end

    local count = #Players:GetPlayers()
    local record = {
        JobId = game.JobId,
        PlaceId = game.PlaceId,
        Playing = count,
        MaxPlayers = MAX_PLAYERS,
        UpdatedAt = os.time(),
    }

    local ok, err = pcall(function()
        serverMap:UpdateAsync(game.JobId, function()
            return record, count
        end, RECORD_TTL_SECONDS)
    end)

    if not ok then
        warn("Server Selector could not publish this server: " .. tostring(err))
    end
end

local function removeServer()
    if game.JobId == "" then
        return
    end
    pcall(function()
        serverMap:RemoveAsync(game.JobId)
    end)
end

getServers.OnServerInvoke = function(player)
    local entries = {}
    local lowerBound = nil
    local ok, readError = pcall(function()
        while true do
            local page = serverMap:GetRangeAsync(
                Enum.SortDirection.Ascending, MAX_LISTED_SERVERS, lowerBound
            )
            for _, entry in ipairs(page) do
                table.insert(entries, entry)
            end

            if #page < MAX_LISTED_SERVERS then
                break
            end

            local lastEntry = page[#page]
            lowerBound = {
                key = lastEntry.key,
                sortKey = lastEntry.sortKey,
            }
        end
    end)
    if not ok then
        warn("Server Selector could not read the server list: " .. tostring(readError))
        return {}
    end

    local servers = {}
    local now = os.time()
    for _, entry in ipairs(entries) do
        local data = entry.value
        if type(data) == "table"
            and data.PlaceId == game.PlaceId
            and type(data.JobId) == "string"
            and type(data.Playing) == "number"
            and type(data.MaxPlayers) == "number"
            and type(data.UpdatedAt) == "number"
            and now - data.UpdatedAt <= RECORD_TTL_SECONDS then

            table.insert(servers, {
                JobId = data.JobId,
                Playing = math.clamp(data.Playing, 0, data.MaxPlayers),
                MaxPlayers = data.MaxPlayers,
                IsCurrent = data.JobId == game.JobId,
                CanJoin = data.JobId ~= game.JobId
                    and data.Playing < data.MaxPlayers,
            })
        end
    end

    table.sort(servers, function(a, b)
        if a.Playing ~= b.Playing then
            return a.Playing < b.Playing
        end
        return a.JobId < b.JobId
    end)

    return servers
end

requestJoin.OnServerEvent:Connect(function(player, targetJobId)
    if type(targetJobId) ~= "string" or #targetJobId < 5 or #targetJobId > 100 then
        return
    end
    if targetJobId == game.JobId then
        serverStatus:FireClient(player, false, "You're already in this server.")
        return
    end

    local ok, record = pcall(function()
        return serverMap:GetAsync(targetJobId)
    end)
    if not ok or type(record) ~= "table"
        or record.PlaceId ~= game.PlaceId
        or record.JobId ~= targetJobId
        or type(record.Playing) ~= "number"
        or type(record.MaxPlayers) ~= "number"
        or type(record.UpdatedAt) ~= "number"
        or os.time() - record.UpdatedAt > RECORD_TTL_SECONDS then
        serverStatus:FireClient(player, false, "That server is no longer available. Refresh the list.")
        return
    end

    if record.Playing >= record.MaxPlayers then
        serverStatus:FireClient(player, false, "That server is full. Refresh the list.")
        return
    end

    serverStatus:FireClient(player, true, "Joining server...")
    local teleportOk, teleportError = pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, player)
    end)
    if not teleportOk then
        serverStatus:FireClient(player, false,
            "Could not join that server. It may have filled up; refresh and try again.")
        warn("Server Selector teleport failed: " .. tostring(teleportError))
    end
end)

Players.PlayerAdded:Connect(function()
    task.defer(publishServer)
end)

Players.PlayerRemoving:Connect(function()
    task.defer(publishServer)
end)

TeleportService.TeleportInitFailed:Connect(function(player, result, errorMessage)
    if player.Parent == Players then
        serverStatus:FireClient(player, false,
            "Teleport failed. Please refresh the server list and try again.")
        warn("Server Selector teleport initialization failed: "
            .. tostring(result) .. " / " .. tostring(errorMessage))
    end
end)

task.spawn(function()
    while true do
        publishServer()
        task.wait(HEARTBEAT_SECONDS)
    end
end)

game:BindToClose(removeServer)

print("Public Server Selector registry is ready.")
