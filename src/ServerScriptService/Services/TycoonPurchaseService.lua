local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Leaderstats = require(script.Parent.Parent.Leaderstats)
local CashRewardService = require(script.Parent.CashRewardService)

local PurchaseService = {}

local PURCHASE_TAG = "TycoonPurchase"
local PURCHASE_COOLDOWN = 0.5
local MODEL_FOLDER_NAME = "PurchaseModels"
local UNLOCKED_FOLDER_NAME = "PurchasedItems"

local lastPurchaseAttempt = {}
local purchasesByPlayer = {}
local purchaseInProgress = {}

local function isWholeNumber(value)
	return type(value) == "number" and value == value and value >= 0 and value % 1 == 0 and value < math.huge
end

local function getTargetSnapshots(target)
	local snapshots = {}
	local instances = { target }

	for _, descendant in ipairs(target:GetDescendants()) do
		table.insert(instances, descendant)
	end

	for _, instance in ipairs(instances) do
		if instance:IsA("BasePart") then
			table.insert(snapshots, {
				Instance = instance,
				Transparency = instance.Transparency,
				CanCollide = instance.CanCollide,
				CanTouch = instance.CanTouch,
				CanQuery = instance.CanQuery,
			})
		elseif instance:IsA("Decal") or instance:IsA("Texture") then
			table.insert(snapshots, {
				Instance = instance,
				Transparency = instance.Transparency,
			})
		end
	end

	return snapshots
end

local function revealTarget(snapshots)
	for _, snapshot in ipairs(snapshots) do
		local instance = snapshot.Instance
		if instance:IsA("BasePart") then
			instance.Transparency = 0
			instance.CanCollide = true
			instance.CanTouch = true
			instance.CanQuery = true
		else
			instance.Transparency = 0
		end
	end
end

local function restoreTarget(snapshots)
	for _, snapshot in ipairs(snapshots) do
		local instance = snapshot.Instance
		if instance.Parent and instance:IsA("BasePart") then
			instance.Transparency = snapshot.Transparency
			instance.CanCollide = snapshot.CanCollide
			instance.CanTouch = snapshot.CanTouch
			instance.CanQuery = snapshot.CanQuery
		elseif instance.Parent and (instance:IsA("Decal") or instance:IsA("Texture")) then
			instance.Transparency = snapshot.Transparency
		end
	end
end

local function findUniqueWorkspaceTarget(targetName)
	local match
	for _, instance in ipairs(Workspace:GetDescendants()) do
		if instance.Name == targetName then
			if match then
				return nil, "TargetName must uniquely identify one Workspace object."
			end
			match = instance
		end
	end

	if not match then
		return nil, "TargetName was not found in Workspace."
	end
	return match
end

local function preparePurchase(purchaseButton)
	local price = purchaseButton:GetAttribute("Price")
	if not isWholeNumber(price) then
		return nil, "Price must be a non-negative whole number."
	end

	local rewardBonus = purchaseButton:GetAttribute("RewardBonus")
	if rewardBonus == nil then
		rewardBonus = 0
	end
	if not isWholeNumber(rewardBonus) then
		return nil, "RewardBonus must be a non-negative whole number."
	end

	local targetName = purchaseButton:GetAttribute("TargetName")
	if targetName ~= nil and (type(targetName) ~= "string" or targetName == "") then
		return nil, "TargetName must be a non-empty string."
	end

	local unlockModelName = purchaseButton:GetAttribute("UnlockModel")
	if unlockModelName ~= nil and (type(unlockModelName) ~= "string" or unlockModelName == "") then
		return nil, "UnlockModel must be a non-empty string."
	end

	if rewardBonus == 0 and targetName == nil and unlockModelName == nil then
		return nil, "Purchase has no RewardBonus, TargetName, or UnlockModel effect."
	end

	local target
	local targetSnapshots
	if targetName then
		local targetError
		target, targetError = findUniqueWorkspaceTarget(targetName)
		if not target then
			return nil, targetError
		end
		if not target or target == purchaseButton
			or purchaseButton:IsDescendantOf(target)
			or target:IsDescendantOf(purchaseButton)
		then
			return nil, "TargetName must match a separate object in Workspace."
		end

		targetSnapshots = getTargetSnapshots(target)
		if #targetSnapshots == 0 then
			return nil, "TargetName must contain at least one BasePart, Decal, or Texture."
		end
	end

	local template
	if unlockModelName then
		local folder = ServerStorage:FindFirstChild(MODEL_FOLDER_NAME)
		template = folder and folder:FindFirstChild(unlockModelName)
		if not template or (not template:IsA("Model") and not template:IsA("BasePart")) then
			return nil, string.format("UnlockModel '%s' was not found as a Model or BasePart in ServerStorage.%s.", unlockModelName, MODEL_FOLDER_NAME)
		end
	end

	return {
		Price = price,
		RewardBonus = rewardBonus,
		TargetSnapshots = targetSnapshots,
		Template = template,
	}
end

local function processPurchase(player, purchaseButton)
	local playerPurchases = purchasesByPlayer[player]
	if not playerPurchases then
		playerPurchases = {}
		purchasesByPlayer[player] = playerPurchases
	end

	if playerPurchases[purchaseButton] then
		return false
	end

	local purchase, configError = preparePurchase(purchaseButton)
	if not purchase then
		warn(string.format("Invalid purchase button %s: %s", purchaseButton:GetFullName(), configError))
		return false
	end

	local cash = Leaderstats.GetCash(player)
	if not cash or not cash:IsA("IntValue") then
		cash = Leaderstats.SetupPlayer(player)
	end
	if not cash:IsA("IntValue") then
		return false
	end
	if cash.Value < purchase.Price then
		return false
	end

	local unlockedClone
	if purchase.Template then
		local cloneSucceeded, cloneResult = pcall(function()
			return purchase.Template:Clone()
		end)
		if not cloneSucceeded or not cloneResult then
			warn(string.format("Could not clone purchase asset for %s.", purchaseButton:GetFullName()))
			return false
		end
		unlockedClone = cloneResult
	end

	if not Leaderstats.SpendCash(player, purchase.Price) then
		if unlockedClone then
			unlockedClone:Destroy()
		end
		return false
	end

	local createdFolder
	local unlockedFolder
	local didRevealTarget = false
	local effectSucceeded, effectError = pcall(function()
		if purchase.TargetSnapshots then
			didRevealTarget = true
			revealTarget(purchase.TargetSnapshots)
		end

		if unlockedClone then
			unlockedFolder = Workspace:FindFirstChild(UNLOCKED_FOLDER_NAME)
			if not unlockedFolder then
				unlockedFolder = Instance.new("Folder")
				unlockedFolder.Name = UNLOCKED_FOLDER_NAME
				unlockedFolder.Parent = Workspace
				createdFolder = true
			end
			unlockedClone.Parent = unlockedFolder
		end

		if purchase.RewardBonus > 0 then
			assert(CashRewardService.AddRewardBonus(player, purchase.RewardBonus), "Could not apply cash reward bonus.")
		end
	end)

	if not effectSucceeded then
		if didRevealTarget then
			pcall(restoreTarget, purchase.TargetSnapshots)
		end
		if unlockedClone then
			unlockedClone:Destroy()
		end
		if createdFolder and unlockedFolder and #unlockedFolder:GetChildren() == 0 then
			unlockedFolder:Destroy()
		end
		if purchase.Price > 0 then
			Leaderstats.AddCash(player, purchase.Price)
		end
		warn(string.format("Purchase effect failed for %s: %s", purchaseButton:GetFullName(), tostring(effectError)))
		return false
	end

	playerPurchases[purchaseButton] = true
	return true
end

function PurchaseService.TryPurchase(player, purchaseButton)
	if not player or player.Parent ~= Players
		or typeof(purchaseButton) ~= "Instance"
		or not purchaseButton:IsA("BasePart")
		or not purchaseButton:IsDescendantOf(Workspace)
		or not CollectionService:HasTag(purchaseButton, PURCHASE_TAG)
		or purchaseInProgress[player]
	then
		return false
	end

	local now = os.clock()
	local lastAttempt = lastPurchaseAttempt[player]
	if lastAttempt and now - lastAttempt < PURCHASE_COOLDOWN then
		return false
	end

	lastPurchaseAttempt[player] = now
	purchaseInProgress[player] = true
	local succeeded, result = pcall(processPurchase, player, purchaseButton)
	purchaseInProgress[player] = nil

	if not succeeded then
		warn(string.format("Purchase processing failed for %s: %s", purchaseButton:GetFullName(), tostring(result)))
		return false
	end

	return result == true
end

function PurchaseService.ClearPlayer(player)
	lastPurchaseAttempt[player] = nil
	purchasesByPlayer[player] = nil
	purchaseInProgress[player] = nil
end

return PurchaseService
