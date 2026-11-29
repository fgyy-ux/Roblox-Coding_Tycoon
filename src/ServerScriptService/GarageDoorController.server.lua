local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GARAGE_MODEL_NAME = "Garage"
local DOOR_MODEL_NAME = "door"

local OPEN_ANGLE_DEGREES = 90
local ANIMATION_SECONDS = 0.55
local LEFT_OPEN_DIRECTION = -1
local RIGHT_OPEN_DIRECTION = 1

local garage = Workspace:WaitForChild(GARAGE_MODEL_NAME, 30)
assert(garage, string.format("Workspace.%s was not found", GARAGE_MODEL_NAME))

local doorModel = garage:WaitForChild(DOOR_MODEL_NAME, 30)
assert(doorModel, string.format("%s.%s was not found", garage:GetFullName(), DOOR_MODEL_NAME))

local function getDoorPart(name)
	local instance = doorModel:FindFirstChild(name, true)
	assert(instance and instance:IsA("BasePart"), string.format("Missing BasePart %s under %s", name, doorModel:GetFullName()))
	return instance
end

local leftDoor = getDoorPart("Left_Door")
local rightDoor = getDoorPart("Right_Door")
local leftHinge = getDoorPart("Left_Hinge")
local rightHinge = getDoorPart("Right_Hinge")

for _, instance in ipairs(doorModel:GetDescendants()) do
	if instance:IsA("BasePart") then
		instance.Anchored = true
	end
end

local prompts = {}
for _, instance in ipairs(doorModel:GetDescendants()) do
	if instance:IsA("ProximityPrompt") then
		instance.KeyboardKeyCode = Enum.KeyCode.E
		instance.ActionText = "Open"
		table.insert(prompts, instance)
	end
end
assert(#prompts > 0, string.format("No ProximityPrompt found under %s", doorModel:GetFullName()))

local doors = {
	{
		Part = leftDoor,
		Hinge = leftHinge,
		Direction = LEFT_OPEN_DIRECTION,
		ClosedOffset = leftHinge.CFrame:ToObjectSpace(leftDoor.CFrame),
	},
	{
		Part = rightDoor,
		Hinge = rightHinge,
		Direction = RIGHT_OPEN_DIRECTION,
		ClosedOffset = rightHinge.CFrame:ToObjectSpace(rightDoor.CFrame),
	},
}

local progress = Instance.new("NumberValue")
progress.Name = "GarageDoorOpenProgress"
progress.Value = 0

local function applyDoorPositions()
	for _, door in ipairs(doors) do
		local angle = math.rad(OPEN_ANGLE_DEGREES * door.Direction * progress.Value)
		door.Part.CFrame = door.Hinge.CFrame * CFrame.Angles(0, angle, 0) * door.ClosedOffset
	end
end

local progressConnection = progress.Changed:Connect(applyDoorPositions)
local isOpen = false
local isAnimating = false

local function setPromptsEnabled(enabled)
	for _, prompt in ipairs(prompts) do
		prompt.Enabled = enabled
	end
end

local function setPromptActionText(text)
	for _, prompt in ipairs(prompts) do
		prompt.ActionText = text
	end
end

local function toggleDoors()
	if isAnimating then
		return
	end

	isAnimating = true
	setPromptsEnabled(false)

	local opening = not isOpen
	local targetProgress = opening and 1 or 0
	local tween = TweenService:Create(
		progress,
		TweenInfo.new(ANIMATION_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Value = targetProgress }
	)

	local completedConnection
	completedConnection = tween.Completed:Connect(function(playbackState)
		completedConnection:Disconnect()
		if playbackState == Enum.PlaybackState.Completed then
			isOpen = opening
			setPromptActionText(isOpen and "Close" or "Open")
		end
		isAnimating = false
		setPromptsEnabled(true)
	end)

	tween:Play()
end

for _, prompt in ipairs(prompts) do
	prompt.Triggered:Connect(toggleDoors)
end

script.Destroying:Connect(function()
	progressConnection:Disconnect()
	progress:Destroy()
end)
