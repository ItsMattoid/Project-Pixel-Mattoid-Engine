
--!strict
-- SceneSmith 2.0
-- Dockable scene editing toolkit.

local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("SceneSmith")

local openButton = toolbar:CreateButton(
    "OpenSceneSmith",
    "Open SceneSmith",
    "",
    "SceneSmith"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    true,
    false,
    390,
    570,
    300,
    400
)

local widget = plugin:CreateDockWidgetPluginGui(
    "SceneSmith.Main",
    widgetInfo
)

widget.Title = "SceneSmith"

openButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

-- Settings

local gridSizes = {0.25, 0.5, 1, 2, 4, 8}
local gridIndex = 3

local savedGrid = plugin:GetSetting("GridSize")

if typeof(savedGrid) == "number" then
    for i, size in ipairs(gridSizes) do
        if size == savedGrid then
            gridIndex = i
            break
        end
    end
end

local function gridSize(): number
    return gridSizes[gridIndex]
end

-- Theme

local COLORS = {
    Background = Color3.fromRGB(25, 26, 29),
    Panel = Color3.fromRGB(32, 34, 38),
    Surface = Color3.fromRGB(41, 44, 49),
    Hover = Color3.fromRGB(52, 56, 63),
    Border = Color3.fromRGB(57, 60, 67),
    Text = Color3.fromRGB(235, 237, 240),
    Muted = Color3.fromRGB(145, 151, 160),
    Accent = Color3.fromRGB(55, 135, 210),
}

-- UI helpers

local function create(className: string, properties: {[string]: any}, parent: Instance): Instance
    local object = Instance.new(className)

    for property, value in pairs(properties) do
        (object :: any)[property] = value
    end

    object.Parent = parent
    return object
end

local function corner(parent: Instance, radius: number)
    create("UICorner", {
        CornerRadius = UDim.new(0, radius)
    }, parent)
end

local function stroke(parent: Instance, color: Color3)
    create("UIStroke", {
        Color = color,
        Thickness = 1,
        Transparency = 0
    }, parent)
end

local function label(
    parent: Instance,
    text: string,
    height: number,
    size: number,
    color: Color3
): TextLabel
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height),
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = size,
        TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent) :: TextLabel
end

local function button(
    parent: Instance,
    text: string,
    callback: () -> (),
    height: number?
): TextButton
    local result = create("TextButton", {
        Size = UDim2.new(1, 0, 0, height or 34),
        BackgroundColor3 = COLORS.Surface,
        Text = text,
        TextColor3 = COLORS.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = true,
        BorderSizePixel = 0,
    }, parent) :: TextButton

    corner(result, 6)

    result.MouseButton1Click:Connect(callback)

    return result
end

local function section(parent: Instance, title: string)
    local heading = label(parent, string.upper(title), 27, 10, COLORS.Muted)
    heading.Font = Enum.Font.GothamBold
    return heading
end

local function container(parent: Instance, height: number?): Frame
    local frame = create("Frame", {
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height or 100),
    }, parent) :: Frame

    corner(frame, 8)
    stroke(frame, COLORS.Border)

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 10)
    padding.PaddingRight = UDim.new(0, 10)
    padding.PaddingTop = UDim.new(0, 9)
    padding.PaddingBottom = UDim.new(0, 9)
    padding.Parent = frame

    return frame
end

-- Main interface

local root = create("Frame", {
    BackgroundColor3 = COLORS.Background,
    Size = UDim2.fromScale(1, 1),
    BorderSizePixel = 0,
}, widget) :: Frame

local rootPadding = Instance.new("UIPadding")
rootPadding.PaddingTop = UDim.new(0, 12)
rootPadding.PaddingBottom = UDim.new(0, 12)
rootPadding.PaddingLeft = UDim.new(0, 12)
rootPadding.PaddingRight = UDim.new(0, 12)
rootPadding.Parent = root

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 9)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = root

-- Header

local header = create("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.new(1, 0, 0, 44),
    LayoutOrder = 1,
}, root) :: Frame

local title = label(header, "SCENESMITH", 23, 17, COLORS.Text)
title.Font = Enum.Font.GothamBold

local subtitle = label(header, "LEVEL DESIGN TOOLKIT  /  2.0", 17, 9, COLORS.Muted)
subtitle.Position = UDim2.fromOffset(0, 23)

-- Selection display

local selectionCard = container(root, 58)
selectionCard.LayoutOrder = 2

local selectionTitle = label(
    selectionCard,
    "SELECTION",
    14,
    9,
    COLORS.Muted
)

local selectionValue = label(
    selectionCard,
    "0 objects selected",
    23,
    13,
    COLORS.Text
)

selectionValue.Position = UDim2.fromOffset(0, 18)

local function getParts(): {BasePart}
    local parts = {}

    for _, object in ipairs(Selection:Get()) do
        if object:IsA("BasePart") then
            table.insert(parts, object)
        end
    end

    return parts
end

local function updateSelection()
    local count = #getParts()

    selectionValue.Text = string.format(
        "%d object%s selected",
        count,
        count == 1 and "" or "s"
    )
end

Selection.SelectionChanged:Connect(updateSelection)
updateSelection()

-- Scrollable tools area

local scroll = create("ScrollingFrame", {
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 1, -130),
    LayoutOrder = 3,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = COLORS.Muted,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, root) :: ScrollingFrame

local toolsLayout = Instance.new("UIListLayout")
toolsLayout.Padding = UDim.new(0, 10)
toolsLayout.SortOrder = Enum.SortOrder.LayoutOrder
toolsLayout.Parent = scroll

-- Operation helpers

local function record(name: string)
    ChangeHistoryService:SetWaypoint("SceneSmith: " .. name)
end

local function axisValue(position: Vector3, axis: string): number
    if axis == "X" then return position.X end
    if axis == "Y" then return position.Y end
    return position.Z
end

local function setAxis(position: Vector3, axis: string, value: number): Vector3
    if axis == "X" then
        return Vector3.new(value, position.Y, position.Z)
    elseif axis == "Y" then
        return Vector3.new(position.X, value, position.Z)
    end

    return Vector3.new(position.X, position.Y, value)
end

-- Grid settings

local gridCard = container(scroll, 91)
gridCard.LayoutOrder = 1

section(gridCard, "GRID SETTINGS")

local gridButton = button(
    gridCard,
    "Grid increment: " .. tostring(gridSize()) .. " studs",
    function()
        gridIndex = (gridIndex % #gridSizes) + 1
        plugin:SetSetting("GridSize", gridSize())
        gridButton.Text = "Grid increment: " .. tostring(gridSize()) .. " studs"
    end
)

gridButton.Position = UDim2.fromOffset(0, 28)

-- Snapping

local snapCard = container(scroll, 75)
snapCard.LayoutOrder = 2

section(snapCard, "SNAPPING")

button(snapCard, "Snap selected objects to grid", function()
    local parts = getParts()
    if #parts == 0 then return end

    local size = gridSize()

    record("Snap")

    for _, part in ipairs(parts) do
        local p = part.Position

        part.Position = Vector3.new(
            math.round(p.X / size) * size,
            math.round(p.Y / size) * size,
            math.round(p.Z / size) * size
        )
    end

    record("Snap complete")
end).Position = UDim2.fromOffset(0, 28)

-- Alignment

local alignCard = container(scroll, 83)
alignCard.LayoutOrder = 3

section(alignCard, "ALIGNMENT")

local alignRow = create("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(0, 27),
    Size = UDim2.new(1, 0, 0, 36),
}, alignCard) :: Frame

local function createAxisButtons(parent: Frame, callback: (string) -> ())
    for i, axis in ipairs({"X", "Y", "Z"}) do
        local current = axis

        local b = button(parent, axis, function()
            callback(current)
        end)

        b.Size = UDim2.new(1 / 3, -5, 1, 0)
        b.Position = UDim2.new((i - 1) / 3, (i - 1) * 2, 0, 0)
    end
end

createAxisButtons(alignRow, function(axis)
    local parts = getParts()
    if #parts == 0 then return end

    local total = 0

    for _, part in ipairs(parts) do
        total += axisValue(part.Position, axis)
    end

    local average = total / #parts

    record("Align " .. axis)

    for _, part in ipairs(parts) do
        part.Position = setAxis(part.Position, axis, average)
    end

    record("Align complete")
end)

-- Distribution

local distributeCard = container(scroll, 83)
distributeCard.LayoutOrder = 4

section(distributeCard, "DISTRIBUTION")

local distributeRow = create("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(0, 27),
    Size = UDim2.new(1, 0, 0, 36),
}, distributeCard) :: Frame

createAxisButtons(distributeRow, function(axis)
    local parts = getParts()
    if #parts < 2 then return end

    table.sort(parts, function(a, b)
        return axisValue(a.Position, axis)
            < axisValue(b.Position, axis)
    end)

    local first = axisValue(parts[1].Position, axis)
    local last = axisValue(parts[#parts].Position, axis)
    local spacing = (last - first) / (#parts - 1)

    record("Distribute " .. axis)

    for i, part in ipairs(parts) do
        part.Position = setAxis(
            part.Position,
            axis,
            first + spacing * (i - 1)
        )
    end

    record("Distribution complete")
end)

-- Duplication

local duplicateCard = container(scroll, 75)
duplicateCard.LayoutOrder = 5

section(duplicateCard, "DUPLICATION")

button(duplicateCard, "Duplicate selected objects", function()
    local parts = getParts()
    if #parts == 0 then return end

    record("Duplicate")

    local copies = {}
    local offset = Vector3.new(gridSize(), 0, 0)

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

    record("Duplicate complete")
end).Position = UDim2.fromOffset(0, 28)

-- Footer

local footer = label(
    root,
    "SCENESMITH  /  READY",
    18,
    9,
    COLORS.Muted
)

footer.LayoutOrder = 4

print("[SceneSmith] Loaded successfully.")
