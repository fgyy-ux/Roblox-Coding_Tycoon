local Data = {}

Data.BaseCount = 4
Data.StartingFloors = 1
Data.MaxFloors = 25

local POWER_PRICE_PER_UNIT = 12
local MAX_CASH = 999999999

local function copyTable(value)
	if type(value) ~= "table" then
		return value
	end

	local copy = {}
	for key, child in pairs(value) do
		copy[key] = copyTable(child)
	end

	return copy
end

local function clampWholeNumber(value, fallback, minValue, maxValue)
	local numberValue = tonumber(value)
	if not numberValue then
		return fallback
	end

	numberValue = math.floor(numberValue)
	if numberValue < minValue then
		return minValue
	end
	if numberValue > maxValue then
		return maxValue
	end

	return numberValue
end

function Data.GetPowerSupplyPrice(power)
	return math.max(0, math.floor(power * POWER_PRICE_PER_UNIT))
end

Data.BaseSlots = {
	{ Id = 1, Name = "Base 1" },
	{ Id = 2, Name = "Base 2" },
	{ Id = 3, Name = "Base 3" },
	{ Id = 4, Name = "Base 4" },
}

Data.PowerSupplyOrder = {
	"Starter",
	"Bronze",
	"Silver",
	"Gold",
	"Diamond",
}

Data.PowerSupplies = {
	Starter = { Id = "Starter", Name = "Starter Power Supply", Power = 25, Price = 0 },
	Bronze = { Id = "Bronze", Name = "Bronze Power Supply", Power = 50, Price = Data.GetPowerSupplyPrice(50) },
	Silver = { Id = "Silver", Name = "Silver Power Supply", Power = 100, Price = Data.GetPowerSupplyPrice(100) },
	Gold = { Id = "Gold", Name = "Gold Power Supply", Power = 200, Price = Data.GetPowerSupplyPrice(200) },
	Diamond = { Id = "Diamond", Name = "Diamond Power Supply", Power = 400, Price = Data.GetPowerSupplyPrice(400) },
}

Data.DefaultPlayerData = {
	Cash = 0,
	Level = Data.StartingFloors,
	Base = {
		Slot = nil,
		Floors = Data.StartingFloors,
	},
	PowerSupply = {
		Equipped = "Starter",
		Owned = {
			Starter = true,
		},
	},
}

function Data.GetLevelFromFloors(floors)
	return clampWholeNumber(floors, Data.StartingFloors, 0, Data.MaxFloors)
end

function Data.CreatePlayerData()
	return copyTable(Data.DefaultPlayerData)
end

function Data.SyncLevelWithBase(playerData)
	playerData.Level = Data.GetLevelFromFloors(playerData.Base.Floors)
	return playerData.Level
end

function Data.SetBaseFloors(playerData, floors)
	playerData.Base.Floors = clampWholeNumber(floors, Data.StartingFloors, 0, Data.MaxFloors)
	return Data.SyncLevelWithBase(playerData)
end

function Data.GetPowerSupply(supplyId)
	return Data.PowerSupplies[supplyId] or Data.PowerSupplies.Starter
end

function Data.GetEquippedPower(playerData)
	return Data.GetPowerSupply(playerData.PowerSupply.Equipped).Power
end

function Data.OwnsPowerSupply(playerData, supplyId)
	return playerData.PowerSupply.Owned[supplyId] == true
end

function Data.GivePowerSupply(playerData, supplyId)
	if not Data.PowerSupplies[supplyId] then
		return false
	end

	playerData.PowerSupply.Owned[supplyId] = true
	return true
end

function Data.EquipPowerSupply(playerData, supplyId)
	if not Data.OwnsPowerSupply(playerData, supplyId) then
		return false
	end

	playerData.PowerSupply.Equipped = supplyId
	return true
end

function Data.NormalizePlayerData(savedData)
	local playerData = Data.CreatePlayerData()
	if type(savedData) ~= "table" then
		return playerData
	end

	playerData.Cash = clampWholeNumber(savedData.Cash, playerData.Cash, 0, MAX_CASH)

	if type(savedData.Base) == "table" then
		if savedData.Base.Slot ~= nil then
			playerData.Base.Slot = clampWholeNumber(savedData.Base.Slot, 1, 1, Data.BaseCount)
		end
		playerData.Base.Floors = clampWholeNumber(savedData.Base.Floors, Data.StartingFloors, 0, Data.MaxFloors)
	end

	if type(savedData.PowerSupply) == "table" then
		local owned = savedData.PowerSupply.Owned
		if type(owned) == "table" then
			for supplyId in pairs(Data.PowerSupplies) do
				playerData.PowerSupply.Owned[supplyId] = owned[supplyId] == true
			end
		end

		playerData.PowerSupply.Owned.Starter = true

		local equipped = savedData.PowerSupply.Equipped
		if type(equipped) == "string" then
			if playerData.PowerSupply.Owned[equipped] and Data.PowerSupplies[equipped] then
				playerData.PowerSupply.Equipped = equipped
			end
		end
	end

	Data.SyncLevelWithBase(playerData)
	return playerData
end

return Data
