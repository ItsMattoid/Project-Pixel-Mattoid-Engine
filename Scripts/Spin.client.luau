local RunService = game:GetService("RunService")

local part = script.Parent
local rotationSpeed = 250

RunService.RenderStepped:Connect(function(deltaTime)
    part.CFrame *= CFrame.Angles(
        0,
        math.rad(rotationSpeed * deltaTime),
        0
    )
end)
