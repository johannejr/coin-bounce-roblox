-- Major3UpgradeHUD.client.lua
-- Mobile-friendly interface for Capacity Increase.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local Config = require(RS:WaitForChild("Config"))
local buyMajor = RS:WaitForChild("BuyMajor3")
local buyMinor = RS:WaitForChild("BuyMajor3Minor")
local money = player:WaitForChild("leaderstats"):WaitForChild("Money")

local function fmt(n)
    local s = tostring(math.floor(n))
    return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end
local function make(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local gui = make("ScreenGui", {Name="Major3UpgradeHUD", ResetOnSpawn=false,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local toggle = make("TextButton", {AnchorPoint=Vector2.new(0,0.5),
    Position=UDim2.new(0,0,0.5,0), Size=UDim2.fromOffset(48,104),
    BackgroundColor3=Color3.fromRGB(105,85,155), BorderSizePixel=0,
    Font=Enum.Font.GothamBold, Text="CAPACITY\nUPGRADES", TextColor3=Color3.new(1,1,1),
    TextSize=11, TextWrapped=true}, gui)
make("UICorner",{CornerRadius=UDim.new(0,10)},toggle)
local panel = make("Frame",{AnchorPoint=Vector2.new(0,0.5),
    Position=UDim2.new(0,56,0.5,0), Size=UDim2.fromOffset(270,238),
    BackgroundColor3=Color3.fromRGB(25,29,39), BackgroundTransparency=0.05,
    BorderSizePixel=0, Visible=false},gui)
make("UICorner",{CornerRadius=UDim.new(0,12)},panel)
make("UIStroke",{Color=Color3.fromRGB(135,105,185),Thickness=1.5},panel)
make("TextLabel",{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-24,0,28),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text="CAPACITY INCREASE",
    TextColor3=Color3.new(1,1,1),TextSize=15,TextXAlignment=Enum.TextXAlignment.Left},panel)
local details=make("TextLabel",{Position=UDim2.fromOffset(12,39),Size=UDim2.new(1,-24,0,56),
    BackgroundTransparency=1,Font=Enum.Font.Gotham,Text="Loading...",
    TextColor3=Color3.fromRGB(220,225,235),TextSize=13,TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},panel)
local major=make("TextButton",{Position=UDim2.fromOffset(12,102),Size=UDim2.new(1,-24,0,42),
    BackgroundColor3=Color3.fromRGB(105,85,155),BorderSizePixel=0,Font=Enum.Font.GothamBold,
    Text="UNLOCK CAPACITY",TextColor3=Color3.new(1,1,1),TextSize=13,TextWrapped=true},panel)
make("UICorner",{CornerRadius=UDim.new(0,9)},major)
local minor=make("TextButton",{Position=UDim2.fromOffset(12,152),Size=UDim2.new(1,-24,0,42),
    BackgroundColor3=Color3.fromRGB(105,85,155),BorderSizePixel=0,Font=Enum.Font.GothamBold,
    Text="MINOR UPGRADE",TextColor3=Color3.new(1,1,1),TextSize=13,TextWrapped=true},panel)
make("UICorner",{CornerRadius=UDim.new(0,9)},minor)
local close=make("TextButton",{Position=UDim2.new(1,-34,0,5),Size=UDim2.fromOffset(26,26),
    BackgroundColor3=Color3.fromRGB(75,80,95),BorderSizePixel=0,Font=Enum.Font.GothamBold,
    Text="×",TextColor3=Color3.new(1,1,1),TextSize=18},panel)
make("UICorner",{CornerRadius=UDim.new(1,0)},close)

local function target()
    local folder=workspace:FindFirstChild("PlayerArenas")
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if folder and root then
        for _,a in ipairs(folder:GetChildren()) do
            if a:IsA("Model") then
                local cf,size=a:GetBoundingBox()
                local p=cf:PointToObjectSpace(root.Position)
                local h=size/2
                if math.abs(p.X)<=h.X+3 and math.abs(p.Y)<=h.Y+5
                    and math.abs(p.Z)<=h.Z+3 then return a end
            end
        end
    end
    return folder and folder:FindFirstChild("Arena_"..player.UserId)
end
local function refresh()
    local arena=target()
    if not arena then
        details.Text="Enter an arena to view its upgrades."
        major.Text="ARENA NOT FOUND"; minor.Text="ARENA NOT FOUND"
        major.Active=false; minor.Active=false; return
    end
    local ownerId=tonumber(arena:GetAttribute("OwnerUserId"))
    local owned=arena:GetAttribute("Major3Owned")==true
    local level=math.clamp(math.floor(tonumber(arena:GetAttribute("Major3MinorLevel")) or 0),
        0,Config.Major3.MaximumMinorLevel)
    local prereq=arena:GetAttribute("Major2Owned")==true
        and (tonumber(arena:GetAttribute("Major2MinorLevel")) or 0)>=Config.Major2.MaximumMinorLevel
    local cost=Config.GetMajor3MinorCost(level)
    local width=Config.Conveyor.Width+level*Config.Major3.WidthPerMinor
    if not owned then
        details.Text=prereq and "Major 2 is complete. Capacity Increase is ready."
            or "Complete all five Major 2 minor upgrades first."
        major.Text="UNLOCK CAPACITY  •  ƀ"..fmt(Config.Major3.UnlockCost)
        major.Active=prereq and ownerId~=nil
        major.BackgroundColor3=major.Active and Color3.fromRGB(105,85,155)
            or Color3.fromRGB(75,75,85)
        minor.Text="MINORS LOCKED"; minor.Active=false
        minor.BackgroundColor3=Color3.fromRGB(75,75,85)
        return
    end
    details.Text=string.format("Minor level: %d/5\nEach belt width: %.1f studs",level,width)
    major.Text="CAPACITY INCREASE UNLOCKED"; major.Active=false
    major.BackgroundColor3=Color3.fromRGB(65,125,90)
    if cost then
        minor.Text=string.format("MINOR %d  •  +0.5 WIDTH  •  ƀ%s",level+1,fmt(cost))
        minor.Active=ownerId~=nil
        minor.BackgroundColor3=minor.Active and Color3.fromRGB(105,85,155)
            or Color3.fromRGB(75,75,85)
    else
        minor.Text="ALL MINORS MAXED"; minor.Active=false
        minor.BackgroundColor3=Color3.fromRGB(65,125,90)
    end
end
toggle.Activated:Connect(function() panel.Visible=not panel.Visible if panel.Visible then refresh() end end)
close.Activated:Connect(function() panel.Visible=false end)
major.Activated:Connect(function() if major.Active then buyMajor:FireServer() end end)
minor.Activated:Connect(function() if minor.Active then buyMinor:FireServer() end end)
money.Changed:Connect(refresh)
player:GetAttributeChangedSignal("DataLoaded"):Connect(refresh)
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed>=0.25 then elapsed=0 if panel.Visible then refresh() end end
end)
refresh()
print("Major 3 upgrade panel loaded.")
