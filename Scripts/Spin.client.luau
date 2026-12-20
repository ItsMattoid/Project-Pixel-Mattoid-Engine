local RunService = game:GetService("RunService")

local part = script.Parent
local rotationSpeed = 90 -- Degrees per second

RunService.Heartbeat:Connect(function(deltaTime)
    part.CFrame *= CFrame.Angles(
        0,
        math.rad(rotationSpeed * deltaTime),
        0
    )
end)