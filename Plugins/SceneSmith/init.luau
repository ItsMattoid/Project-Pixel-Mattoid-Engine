--!strict
-- SceneSmith: a level-design utility plugin.
-- Provides grid snapping, alignment, distribution, and duplication.

local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

if not plugin then
	return
end

local toolbar = plugin:CreateToolbar("SceneSmith")
local button = toolbar:CreateButton(
	"SceneSmith",
	"Open SceneSmith tools",
	"",
	"SceneSmith"
)

local widget = plugin:CreateWidget("SceneSmith", "SceneSmith")

widget:AddToggle("GridSnap", "Enable grid snapping", plugin:GetSetting("GridSnap") == true)
widget:AddSlider("GridSize", "Grid size", 0.1, 16, plugin:GetSetting("GridSize") or 1, 0.1)

widget:AddDropdown("AlignAxis", "Alignment axis", {
	"X",
	"Y",
	"Z"
}, plugin:GetSetting("AlignAxis") or "X")

widget:AddButton("AlignMin", "Align to minimum")
widget:AddButton("AlignCenter", "Align to center")
widget:AddButton("AlignMax", "Align to maximum")

widget:AddChoice()

widget:AddDropdown("DistributeAxis", "Distribution axis", {
	"X",
	"Y",
	"Z"
}, plugin:GetSetting("DistributeAxis") or "X")

widget:AddButton("Distribute", "Distribute evenly")
widget:AddButton("Duplicate", "Duplicate selection")

widget.ValueChanged:Connect(function(key: string, value: any)
	plugin:SetSetting(key, value)
end)

local function selectedParts(): { BasePart }
	local result = {}

	for _, object in Selection:Get() do
		if object:IsA("BasePart") then
			table.insert(result, object :: BasePart)
		end
	end

	return result
end

local function axisVector(axis: string): Vector3
	if axis == "X" then
		return Vector3.xAxis
	elseif axis == "Y" then
		return Vector3.yAxis
	else
		return Vector3.zAxis
	end
end

local function axisValue(vector: Vector3, axis: string): number
	if axis == "X" then
		return vector.X
	elseif axis == "Y" then
		return vector.Y
	else
		return vector.Z
	end
end

local function setAxis(vector: Vector3, axis: string, value: number): Vector3
	if axis == "X" then
		return Vector3.new(value, vector.Y, vector.Z)
	elseif axis == "Y" then
		return Vector3.new(vector.X, value, vector.Z)
	else
		return Vector3.new(vector.X, vector.Y, value)
	end
end

local function record(name: string, callback: () -> ())
	local recording = ChangeHistoryService:TryBeginRecording(name, name)
	callback()

	if recording then
		ChangeHistoryService:FinishRecording(
			recording,
			Enum.FinishRecordingOperation.Commit
		)
	end
end

local function align(mode: string)
	local parts = selectedParts()
	if #parts < 2 then
		return
	end

	local axis = widget:GetValue("AlignAxis")
	local minValue = math.huge
	local maxValue = -math.huge

	for _, part in parts do
		local value = axisValue(part.Position, axis)
		minValue = math.min(minValue, value)
		maxValue = math.max(maxValue, value)
	end

	local target = if mode == "Min" then minValue
		elseif mode == "Max" then maxValue
		else (minValue + maxValue) / 2

	record("Align Objects", function()
		for _, part in parts do
			part.Position = setAxis(part.Position, axis, target)
		end
	end)
end

local function distribute()
	local parts = selectedParts()
	if #parts < 3 then
		return
	end

	local axis = widget:GetValue("DistributeAxis")

	table.sort(parts, function(a, b)
		return axisValue(a.Position, axis) < axisValue(b.Position, axis)
	end)

	local first = axisValue(parts[1].Position, axis)
	local last = axisValue(parts[#parts].Position, axis)
	local step = (last - first) / (#parts - 1)

	record("Distribute Objects", function()
		for i = 2, #parts - 1 do
			local part = parts[i]
			part.Position = setAxis(
				part.Position,
				axis,
				first + step * (i - 1)
			)
		end
	end)
end

local function duplicate()
	local parts = selectedParts()
	if #parts == 0 then
		return
	end

	local copies = {}

	record("Duplicate Objects", function()
		for _, part in parts do
			local copy = part:Clone()
			copy.Position += Vector3.new(2, 0, 2)
			copy.Parent = part.Parent
			table.insert(copies, copy)
		end
	end)

	Selection:Set(copies)
end

widget.ButtonClicked:Connect(function(key: string)
	if key == "AlignMin" then
		align("Min")
	elseif key == "AlignCenter" then
		align("Center")
	elseif key == "AlignMax" then
		align("Max")
	elseif key == "Distribute" then
		distribute()
	elseif key == "Duplicate" then
		duplicate()
	end
end)

button.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

widget.Enabled = true