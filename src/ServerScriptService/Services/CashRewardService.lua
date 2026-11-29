local Leaderstats = require(script.Parent.Parent.Leaderstats)

local CashRewardService = {}

local CASH_REWARD = 1
local DEFAULT_COOLDOWN = 1

local lastRewardTime = {}
local rewardBonuses = {}

local function getPlayerRewards(player)
	local rewards = lastRewardTime[player]
	if not rewards then
		rewards = {}
		lastRewardTime[player] = rewards
	end

	return rewards
end

function CashRewardService.TryGiveCash(player, sourceKey, cooldown)
	if not player then
		return false
	end

	sourceKey = sourceKey or "Default"
	cooldown = cooldown or DEFAULT_COOLDOWN

	local now = os.clock()
	local rewards = getPlayerRewards(player)
	local lastTime = rewards[sourceKey]

	if lastTime and now - lastTime < cooldown then
		return false
	end

	rewards[sourceKey] = now
	local reward = CASH_REWARD + (rewardBonuses[player] or 0)
	return Leaderstats.AddCash(player, reward)
end

function CashRewardService.AddRewardBonus(player, amount)
	if not player or type(amount) ~= "number" or amount < 1 or amount % 1 ~= 0 then
		return false
	end

	rewardBonuses[player] = (rewardBonuses[player] or 0) + amount
	return true
end

function CashRewardService.ClearPlayer(player)
	lastRewardTime[player] = nil
	rewardBonuses[player] = nil
end

return CashRewardService
