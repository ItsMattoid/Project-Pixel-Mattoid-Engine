--!strict
-- Distance LOD: a project plugin (ADR 0015). It adds the LODCube object (Insert Object lists it): a cube whose colour
-- is its level of detail, near, mid or far, by how far the camera is. In Studio it follows the editor camera, and its
-- toolbar button shows each cube's distances as rings; in the game (`game = "client"`) the player's camera.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "LODCube"
local DEFAULTS = {
	NearColor = Color3.fromRGB(80, 200, 100),
	MidColor = Color3.fromRGB(240, 190, 60),
	FarColor = Color3.fromRGB(220, 70, 60),
	NearDistance = 30,
	FarDistance = 80,
}

local function attribute(cube: Instance, name: string): any
	local value = cube:GetAttribute(name)
	if value == nil then
		return (DEFAULTS :: any)[name]
	end
	return value
end

-- The level a cube at `distance` is at: 1 near, 2 mid, 3 far.
local function levelAt(cube: Instance, distance: number): number
	if distance < attribute(cube, "NearDistance") then
		return 1
	elseif distance < attribute(cube, "FarDistance") then
		return 2
	end
	return 3
end

local COLORS = { "NearColor", "MidColor", "FarColor" }

-- Colours every LOD cube for a camera at `eye`.
local function update(eye: Vector3)
	for _, object in CollectionService:GetTagged(TAG) do
		if object:IsA("BasePart") and object:IsDescendantOf(workspace) then
			local cube = object :: BasePart
			local level = levelAt(cube, (cube.Position - eye).Magnitude)
			-- The same colour again is no change: nothing is written.
			cube.Color = attribute(cube, COLORS[level])
		end
	end
end

if plugin then
	-- In Studio.
	plugin:RegisterClass(TAG, "Part", DEFAULTS, "A cube whose colour shows its level of detail by camera distance.")
	local toolbar = plugin:CreateToolbar("Distance LOD")
	local rings = toolbar:CreateButton("ShowRings", "Show each LOD cube's near and far distances", "Assets/Icon.png", "LOD Rings")
	local showRings = plugin:GetSetting("ShowRings") == true
	rings:SetActive(showRings)
	rings.Click:Connect(function()
		showRings = not showRings
		rings:SetActive(showRings)
		plugin:SetSetting("ShowRings", showRings)
	end)

	plugin.EditorUpdate:Connect(function()
		local eye = plugin:GetCameraCFrame().Position
		update(eye)
		if not showRings then
			return
		end
		for _, object in CollectionService:GetTagged(TAG) do
			if object:IsA("BasePart") and object:IsDescendantOf(workspace) then
				local cube = object :: BasePart
				local at = cube.Position
				local distance = (at - eye).Magnitude
				plugin:DrawCircle(at, Vector3.yAxis, attribute(cube, "NearDistance"), attribute(cube, "NearColor"), 1.5)
				plugin:DrawCircle(at, Vector3.yAxis, attribute(cube, "FarDistance"), attribute(cube, "FarColor"), 1.5)
				plugin:DrawText(at + Vector3.new(0, cube.Size.Y, 0), string.format("%.0f m", distance))
			end
		end
	end)
else
	-- In the game, on the player's client.
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			update(camera.CFrame.Position)
		end
	end)
end
