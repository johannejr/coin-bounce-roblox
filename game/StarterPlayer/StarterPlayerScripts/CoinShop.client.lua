-- CoinShop.client.lua
-- Creates a simple screen button that asks the server to buy a coin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local buyCoinEvent = ReplicatedStorage:WaitForChild("BuyCoinEvent")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CoinShopGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "BuyCoinButton"
button.Size = UDim2.fromOffset(190, 55)
button.Position = UDim2.new(1, -210, 1, -85)
button.BackgroundColor3 = Color3.fromRGB(55, 190, 105)
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.Text = "BUY COIN - $" .. Config.Coin.SpawnCost
button.TextScaled = true
button.Font = Enum.Font.GothamBold
button.Parent = screenGui

button.Activated:Connect(function()
    buyCoinEvent:FireServer()
end)
