local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MOVEMENT = {
	WalkSpeed = 4.5,
	RunSpeed = 18,
	CrouchSpeed = 3,
	JumpHeight = 4.2,
	JumpBuffer = 0.2,
	CrouchHeight = 3.8,
}

local CAMERA = {
	Distance = 16,
	MinDistance = 5,
	MaxDistance = 45,
	ZoomStep = 3,
	OrbitSpeed = 0.005,
	MinPitch = math.rad(-75),
	MaxPitch = math.rad(40),
	StartPitch = math.rad(-15),
	FocusHeight = 4.8,
	CrouchFocusHeight = 3.4,
	FollowSpeed = 14,
	ZoomEase = 12,
	WallGap = 0.6,
}

local KEYBINDS = {
	SwapRig = Enum.KeyCode.G,
	SwapColor = Enum.KeyCode.H,
	Jump = Enum.KeyCode.Space,
	Crouch = { Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl },
	Run = { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift },
}

local player = Players.LocalPlayer :: Player
local camera = workspace.CurrentCamera :: Camera

local swapRig = ReplicatedStorage.Events:WaitForChild("SwapRig") :: RemoteEvent
local swapColor = ReplicatedStorage.Events:WaitForChild("SwapColor") :: RemoteEvent

camera.CameraType = Enum.CameraType.Scriptable

local yaw = 0
local pitch = CAMERA.StartPitch

local distance = CAMERA.Distance
local wantedDistance = CAMERA.Distance

local focus: Vector3? = nil
local orbiting = false
local jumpPressedAt = -math.huge
local crouching = false

local character: Model? = nil
local body: CharacterController? = nil

local lastPivot: CFrame? = nil
local lastVelocity = Vector3.zero
local standingHeight = 6

local function held(keys: { Enum.KeyCode }): boolean
	for _, key in keys do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end

	return false
end

local function moveDirection(): Vector3
	local right = (if UserInputService:IsKeyDown(Enum.KeyCode.D) then 1 else 0)
		- (if UserInputService:IsKeyDown(Enum.KeyCode.A) then 1 else 0)

	local forward = (if UserInputService:IsKeyDown(Enum.KeyCode.W) then 1 else 0)
		- (if UserInputService:IsKeyDown(Enum.KeyCode.S) then 1 else 0)

	local direction = Vector3.new(right, 0, -forward)

	if direction.Magnitude < 1e-3 then
		return Vector3.zero
	end

	return CFrame.Angles(0, yaw, 0):VectorToWorldSpace(direction.Unit)
end

local function adopt(newCharacter: Model)
	local controller = newCharacter:FindFirstChildOfClass("CharacterController") :: CharacterController?

	if not controller then
		return
	end

	character = newCharacter
	body = controller

	standingHeight = controller.Height
	controller.AutoRotate = true

	if crouching then
		controller:Resize(MOVEMENT.CrouchHeight)
	end

	if lastPivot then
		newCharacter:PivotTo(lastPivot)
		controller.Velocity = lastVelocity
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		orbiting = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition

	elseif input.KeyCode == KEYBINDS.Jump then
		jumpPressedAt = os.clock()

	elseif input.KeyCode == KEYBINDS.SwapRig then
		swapRig:FireServer()

	elseif input.KeyCode == KEYBINDS.SwapColor then
		swapColor:FireServer()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		orbiting = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end)

UserInputService.InputChanged:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
		wantedDistance = math.clamp(
			wantedDistance - input.Position.Z * CAMERA.ZoomStep,
			CAMERA.MinDistance,
			CAMERA.MaxDistance
		)
	end
end)

local function updateMovement(dt: number)
	local controller = body :: CharacterController

	-- Crouching
	local wantsCrouch = held(KEYBINDS.Crouch)

	if wantsCrouch and not crouching then
		crouching = controller:Resize(MOVEMENT.CrouchHeight)
			or controller.Height < standingHeight

	elseif not wantsCrouch and crouching and controller:CanFit(standingHeight) then
		controller:Resize(standingHeight)
		crouching = false
	end

	-- Walking and running
	local running = held(KEYBINDS.Run)

	controller.WalkSpeed = if crouching then MOVEMENT.CrouchSpeed
		elseif running then MOVEMENT.RunSpeed
		else MOVEMENT.WalkSpeed

	-- Jump buffering
	if os.clock() - jumpPressedAt <= MOVEMENT.JumpBuffer then
		if controller.IsGrounded and (not crouching or controller:CanFit(standingHeight)) then
			jumpPressedAt = -math.huge

			if crouching then
				controller:Resize(standingHeight)
				crouching = false
			end

			controller.JumpPower = math.sqrt(2 * workspace.Gravity * MOVEMENT.JumpHeight)
			controller.Jump = true
		end
	end

	controller:Move(dt, moveDirection())
	lastVelocity = controller.Velocity
end

local function updateCamera(dt: number)
	local model = character :: Model
	local controller = body :: CharacterController

	-- Camera orbit
	if orbiting then
		local delta = UserInputService:GetMouseDelta()

		yaw -= delta.X * CAMERA.OrbitSpeed

		pitch = math.clamp(
			pitch - delta.Y * CAMERA.OrbitSpeed,
			CAMERA.MinPitch,
			CAMERA.MaxPitch
		)
	end

	-- Camera focus
	local pivot = model:GetPivot()
	local feet = pivot.Position - Vector3.new(0, controller.Height / 2, 0)

	local target = feet + Vector3.new(
		0,
		if crouching then CAMERA.CrouchFocusHeight else CAMERA.FocusHeight,
		0
	)

	focus = if focus
		then (focus :: Vector3):Lerp(target, 1 - math.exp(-CAMERA.FollowSpeed * dt))
		else target

	-- Camera zoom
	distance += (wantedDistance - distance) * (1 - math.exp(-CAMERA.ZoomEase * dt))

	-- Camera positioning
	local turn = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
	local from = focus :: Vector3
	local back = turn:VectorToWorldSpace(Vector3.new(0, 0, 1))

	local reach = distance

	-- Wall collision
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model }
	params.FilterType = Enum.RaycastFilterType.Exclude

	local hit = workspace:Raycast(
		from,
		back * (distance + CAMERA.WallGap),
		params
	)

	if hit then
		reach = math.max(hit.Distance - CAMERA.WallGap, 0.5)
	end

	camera.CFrame = CFrame.new(from + back * reach) * turn
end

RunService.Heartbeat:Connect(function(dt)
	local currentCharacter = player.Character

	if currentCharacter and currentCharacter ~= character and currentCharacter:IsA("Model") then
		adopt(currentCharacter)
	end

	if not character or not body or not character.Parent then
		return
	end

	updateMovement(dt)

	lastPivot = character:GetPivot()

	updateCamera(dt)
end)
