local Leaderstats = {}

local CASH_NAME = "Cash"

local function getLeaderstats(player)
	return player:FindFirstChild("leaderstats")
end

function Leaderstats.SetupPlayer(player)
	local leaderstats = getLeaderstats(player)
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end

	local cash = leaderstats:FindFirstChild(CASH_NAME)
	if not cash then
		cash = Instance.new("IntValue")
		cash.Name = CASH_NAME
		cash.Value = 0
		cash.Parent = leaderstats
	end

	return cash
end

function Leaderstats.GetCash(player)
	local leaderstats = getLeaderstats(player)
	if not leaderstats then
		return nil
	end

	return leaderstats:FindFirstChild(CASH_NAME)
end

function Leaderstats.AddCash(player, amount)
	if type(amount) ~= "number" or amount < 1 or amount % 1 ~= 0 then
		return false
	end

	local cash = Leaderstats.GetCash(player)
	if not cash then
		cash = Leaderstats.SetupPlayer(player)
	end
	if not cash:IsA("IntValue") then
		return false
	end

	cash.Value += amount
	return true
end

function Leaderstats.SpendCash(player, amount)
	if type(amount) ~= "number" or amount < 0 or amount % 1 ~= 0 then
		return false
	end

	local cash = Leaderstats.GetCash(player)
	if not cash then
		cash = Leaderstats.SetupPlayer(player)
	end
	if not cash:IsA("IntValue") or cash.Value < amount then
		return false
	end

	cash.Value -= amount
	return true
end

return Leaderstats
