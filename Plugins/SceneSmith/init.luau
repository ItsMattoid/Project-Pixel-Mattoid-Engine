
--!strict
-- SceneSmith v1.0
-- Level design and scene editing toolkit.

local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("SceneSmith")

local GRID_SIZES = { 0.25, 0.5, 1, 2, 4, 8 }

local savedGrid = plugin:GetSetting("GridSize")
local gridIndex = 3

if typeof(savedGrid) == "number" then
    for i, size in ipairs(GRID_SIZES) do
        if size == savedGrid then
            gridIndex = i
            break
        end
    end
end

local function gridSize(): number
    return GRID_SIZES[gridIndex]
end

local function getParts(): {BasePart}
    local parts = {}

    for _, object in ipairs(Selection:Get()) do
        if object:IsA("BasePart") then
            table.insert(parts, object)
        end
    end

    return parts
end

local function record(name: string)
    ChangeHistoryService:SetWaypoint("SceneSmith: " .. name)
end

local function axisValue(position: Vector3, axis: string): number
    if axis == "X" then
        return position.X
    elseif axis == "Y" then
        return position.Y
    end

    return position.Z
end

local function setAxis(
    position: Vector3,
    axis: string,
    value: number
): Vector3
    if axis == "X" then
        return Vector3.new(value, position.Y, position.Z)
    elseif axis == "Y" then
        return Vector3.new(position.X, value, position.Z)
    end

    return Vector3.new(position.X, position.Y, value)
end

-- Snap selected parts to the current grid.
local function snap()
    local parts = getParts()

    if #parts == 0 then
        return
    end

    local size = gridSize()

    record("Snap")

    for _, part in ipairs(parts) do
        local position = part.Position

        part.Position = Vector3.new(
            math.round(position.X / size) * size,
            math.round(position.Y / size) * size,
            math.round(position.Z / size) * size
        )
    end

    record("Snap Complete")
end

-- Align selected parts to their average axis position.
local function align(axis: string)
    local parts = getParts()

    if #parts == 0 then
        return
    end

    local total = 0

    for _, part in ipairs(parts) do
        total += axisValue(part.Position, axis)
    end

    local average = total / #parts

    record("Align " .. axis)

    for _, part in ipairs(parts) do
        part.Position = setAxis(part.Position, axis, average)
    end

    record("Align Complete")
end

-- Distribute selected parts evenly between their
-- original minimum and maximum positions.
local function distribute(axis: string)
    local parts = getParts()

    if #parts < 2 then
        return
    end

    table.sort(parts, function(a, b)
        return axisValue(a.Position, axis)
            < axisValue(b.Position, axis)
    end)

    local first = axisValue(parts[1].Position, axis)
    local last = axisValue(parts[#parts].Position, axis)
    local spacing = (last - first) / (#parts - 1)

    record("Distribute " .. axis)

    for i, part in ipairs(parts) do
        local target = first + spacing * (i - 1)
        part.Position = setAxis(part.Position, axis, target)
    end

    record("Distribute Complete")
end

-- Duplicate selected parts with a grid-sized X offset.
local function duplicate()
    local parts = getParts()

    if #parts == 0 then
        return
    end

    local copies = {}
    local offset = Vector3.new(gridSize(), 0, 0)

    record("Duplicate")

    for _, part in ipairs(parts) do
        local clone = part:Clone()

        if clone then
            clone.Parent = part.Parent
            clone.Position = part.Position + offset
            table.insert(copies, clone)
        end
    end

    if #copies > 0 then
        Selection:Set(copies)
    end

    record("Duplicate Complete")
end

-- Change and persist the grid increment.
local function changeGrid()
    gridIndex = (gridIndex % #GRID_SIZES) + 1

    plugin:SetSetting("GridSize", gridSize())

    print("[SceneSmith] Grid size: " .. tostring(gridSize()))
end

-- Toolbar setup.
local snapButton = toolbar:CreateButton(
    "Snap",
    "Snap selected parts to the current grid",
    "",
    "Snap"
)

local gridButton = toolbar:CreateButton(
    "GridSize",
    "Cycle grid size: " .. tostring(gridSize()),
    "",
    "Grid Size"
)

local duplicateButton = toolbar:CreateButton(
    "Duplicate",
    "Duplicate selected parts with grid spacing",
    "",
    "Duplicate"
)

snapButton.Click:Connect(snap)
gridButton.Click:Connect(changeGrid)
duplicateButton.Click:Connect(duplicate)

-- Axis-specific buttons.
for _, axis in ipairs({ "X", "Y", "Z" }) do
    local currentAxis = axis

    local alignButton = toolbar:CreateButton(
        "Align" .. currentAxis,
        "Align selected parts along " .. currentAxis,
        "",
        "Align " .. currentAxis
    )

    alignButton.Click:Connect(function()
        align(currentAxis)
    end)

    local distributeButton = toolbar:CreateButton(
        "Distribute" .. currentAxis,
        "Distribute selected parts along " .. currentAxis,
        "",
        "Distribute " .. currentAxis
    )

    distributeButton.Click:Connect(function()
        distribute(currentAxis)
    end)
end

print("[SceneSmith] Plugin loaded successfully.")
print("[SceneSmith] Grid size: " .. tostring(gridSize()))
