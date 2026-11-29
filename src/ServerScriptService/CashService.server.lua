local Players = game:GetService("Players")

local Leaderstats = require(script.Parent.Leaderstats)
local CashRewardService = require(script.Parent.Services.CashRewardService)
local PurchaseService = require(script.Parent.Services.TycoonPurchaseService)

Players.PlayerAdded:Connect(function(player)
	Leaderstats.SetupPlayer(player)
end)

Players.PlayerRemoving:Connect(function(player)
	CashRewardService.ClearPlayer(player)
	PurchaseService.ClearPlayer(player)
end)

for _, player in ipairs(Players:GetPlayers()) do
	Leaderstats.SetupPlayer(player)
end
