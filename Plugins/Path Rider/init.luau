--!strict
-- Path Rider: a project plugin (ADR 0015). It adds two objects (Insert Object lists them): PathPoint, the points a
-- smooth path goes through in the order of their Order attribute, and PathRider, a part that rides the path its Path
-- attribute names at Speed studs a second. In Studio the paths are drawn as curves in the viewport with a ghost of
-- each rider moving along them, and the toolbar's Path Points tool adds points where you click. In the game
-- (`game = "server"`) the riders move and the points are hidden.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local POINT = "PathPoint"
local RIDER = "PathRider"
local SAMPLES = 12

type Path = { points: { Vector3 }, lengths: { number }, total: number, loop: boolean }

local function attribute(object: Instance, name: string, default: any): any
	local value = object:GetAttribute(name)
	if value == nil then
		return default
	end
	return value
end

-- Catmull-Rom through p1 and p2, `t` from 0 to 1.
local function curve(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
end

-- Every path, by name: its points sampled along the curve, and the length up to each sample.
local function paths(): { [string]: Path }
	local byName: { [string]: { BasePart } } = {}
	for _, object in CollectionService:GetTagged(POINT) do
		if object:IsA("BasePart") and object:IsDescendantOf(workspace) then
			local name = attribute(object, "Path", "Main")
			byName[name] = byName[name] or {}
			table.insert(byName[name], object :: BasePart)
		end
	end
	local out: { [string]: Path } = {}
	for name, points in byName do
		table.sort(points, function(a, b)
			return attribute(a, "Order", 0) < attribute(b, "Order", 0)
		end)
		if #points >= 2 then
			local loop = attribute(points[1], "Loop", true)
			local at = function(i: number): Vector3
				if loop then
					return points[(i - 1) % #points + 1].Position
				end
				return points[math.clamp(i, 1, #points)].Position
			end
			local samples: { Vector3 } = {}
			local last = if loop then #points else #points - 1
			for i = 1, last do
				for s = 0, SAMPLES - 1 do
					table.insert(samples, curve(at(i - 1), at(i), at(i + 1), at(i + 2), s / SAMPLES))
				end
			end
			table.insert(samples, if loop then samples[1] else at(#points))
			local lengths, total = { 0 }, 0
			for i = 2, #samples do
				total += (samples[i] - samples[i - 1]).Magnitude
				lengths[i] = total
			end
			out[name] = { points = samples, lengths = lengths, total = total, loop = loop }
		end
	end
	return out
end

-- Where along `path` a rider is `distance` studs from its start, and which way it faces.
local function along(path: Path, distance: number): CFrame
	if path.total <= 0 then
		return CFrame.new(path.points[1])
	end
	distance = if path.loop then distance % path.total else math.clamp(distance, 0, path.total)
	for i = 2, #path.points do
		if path.lengths[i] >= distance then
			local from, to = path.points[i - 1], path.points[i]
			local span = path.lengths[i] - path.lengths[i - 1]
			local alpha = if span > 0 then (distance - path.lengths[i - 1]) / span else 0
			local here = from:Lerp(to, alpha)
			if (to - from).Magnitude < 1e-3 then
				return CFrame.new(here)
			end
			return CFrame.lookAt(here, here + (to - from))
		end
	end
	return CFrame.new(path.points[#path.points])
end

if plugin then
	-- In Studio.
	plugin:RegisterClass(POINT, "Part", { Path = "Main", Order = 0, Loop = true }, "A point a smooth path goes through.")
	plugin:RegisterClass(
		RIDER,
		"Part",
		{ Path = "Main", Speed = 12, Offset = 0 },
		"A part that rides a path of PathPoints in the game."
	)
	local ChangeHistoryService = game:GetService("ChangeHistoryService")
	local Selection = game:GetService("Selection")
	local toolbar = plugin:CreateToolbar("Path Rider")
	local adding = toolbar:CreateButton("AddPoints", "Click surfaces to add points to the path", "Assets/Icon.png", "Path Points")
	local widget = plugin:CreateWidget("PathRider", "Path Rider")
	widget:AddText("Path", "Path", plugin:GetSetting("Path") or "Main")
	widget:AddSlider("Height", "Height above the surface", 0, 20, plugin:GetSetting("Height") or 3, 0.5)
	widget:AddToggle("Preview", "Preview riders", plugin:GetSetting("Preview") ~= false)
	widget.ValueChanged:Connect(function(key: string, value: any)
		plugin:SetSetting(key, value)
	end)
	local mouse = plugin:GetMouse()
	local clock = 0

	adding.Click:Connect(function()
		if plugin:IsActivated() then
			plugin:Deactivate()
		else
			plugin:Activate(true)
			adding:SetActive(true)
			widget.Enabled = true
		end
	end)
	plugin.Deactivation:Connect(function()
		adding:SetActive(false)
	end)

	mouse.Button1Down:Connect(function()
		if not plugin:IsActivated() or not mouse.Target then
			return
		end
		local name = widget:GetValue("Path")
		local order = 0
		for _, object in CollectionService:GetTagged(POINT) do
			if attribute(object, "Path", "Main") == name then
				order = math.max(order, attribute(object, "Order", 0) + 1)
			end
		end
		local recording = ChangeHistoryService:TryBeginRecording("AddPathPoint", "Add path point")
		local point = plugin:CreateObject(POINT) :: Part
		point.Shape = Enum.PartType.Ball
		point.Size = Vector3.new(1, 1, 1)
		point.Anchored = true
		point.CanCollide = false
		point.Material = "Neon"
		point.Color = Color3.fromRGB(80, 170, 255)
		point.Position = mouse.Hit.Position + mouse.HitNormal * widget:GetValue("Height")
		point:SetAttribute("Path", name)
		point:SetAttribute("Order", order)
		point.Name = string.format("%s %d", name, order)
		point.Parent = workspace
		Selection:Set({ point })
		if recording then
			ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
		end
	end)

	plugin.EditorUpdate:Connect(function(deltaTime: number)
		clock += deltaTime
		local all = paths()
		for name, path in all do
			for i = 2, #path.points do
				plugin:DrawLine(path.points[i - 1], path.points[i], Color3.fromRGB(80, 170, 255), 2)
			end
			plugin:DrawText(path.points[1] + Vector3.new(0, 2, 0), name, Color3.fromRGB(80, 170, 255))
		end
		if widget:GetValue("Preview") == false then
			return
		end
		for _, rider in CollectionService:GetTagged(RIDER) do
			if rider:IsA("BasePart") then
				local part = rider :: BasePart
				local path = all[attribute(part, "Path", "Main")]
				if path then
					local at = along(path, attribute(part, "Offset", 0) + clock * attribute(part, "Speed", 12))
					plugin:DrawBox(at, part.Size, Color3.fromRGB(255, 140, 26), 1.5)
				end
			end
		end
	end)
else
	-- In the game, on the server: the points hide, the riders ride.
	for _, object in CollectionService:GetTagged(POINT) do
		if object:IsA("BasePart") then
			local point = object :: BasePart
			point.Transparency = 1
			point.CanCollide = false
		end
	end
	local all = paths()
	local clock = 0
	RunService.Heartbeat:Connect(function(deltaTime: number)
		clock += deltaTime
		for _, rider in CollectionService:GetTagged(RIDER) do
			if rider:IsA("BasePart") then
				local part = rider :: BasePart
				local path = all[attribute(part, "Path", "Main")]
				if path then
					part.Anchored = true
					part.CFrame = along(path, attribute(part, "Offset", 0) + clock * attribute(part, "Speed", 12))
				end
			end
		end
	end)
end
