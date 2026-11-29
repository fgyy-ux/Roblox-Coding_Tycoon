local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local CashRewardService = require(ServerScriptService.Services.CashRewardService)

local TAG_NAME = "CashReward"
local COOLDOWN = 1

local bindings = {}

local function getPlayerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	if not character or not character:FindFirstChildOfClass("Humanoid") then
		return nil
	end

	return Players:GetPlayerFromCharacter(character)
end

local function unbind(instance)
	local connections = bindings[instance]
	if not connections then
		return
	end

	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end

	bindings[instance] = nil
end

local function bind(instance)
	if not instance:IsA("BasePart")
		or not instance:IsDescendantOf(Workspace)
		or not CollectionService:HasTag(instance, TAG_NAME)
		or bindings[instance]
	then
		return
	end

	instance.CanTouch = true
	local connections = {}
	bindings[instance] = connections

	local function rewardPlayer(player)
		if player.Parent == Players and instance:IsDescendantOf(Workspace) then
			CashRewardService.TryGiveCash(player, instance, COOLDOWN)
		end
	end

	table.insert(connections, instance.Touched:Connect(function(hit)
		local player = getPlayerFromHit(hit)
		if player then
			rewardPlayer(player)
		end
	end))

	local function bindClickDetector(child)
		if child:IsA("ClickDetector") then
			table.insert(connections, child.MouseClick:Connect(function(player)
				if child.Parent == instance then
					rewardPlayer(player)
				end
			end))
		end
	end

	for _, child in ipairs(instance:GetChildren()) do
		bindClickDetector(child)
	end

	table.insert(connections, instance.ChildAdded:Connect(bindClickDetector))
end

CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(bind)
CollectionService:GetInstanceRemovedSignal(TAG_NAME):Connect(unbind)
Workspace.DescendantAdded:Connect(bind)
Workspace.DescendantRemoving:Connect(unbind)

for _, instance in ipairs(CollectionService:GetTagged(TAG_NAME)) do
	bind(instance)
end
