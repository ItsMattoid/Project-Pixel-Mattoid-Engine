local ReplicatedStorage = game:GetService("ReplicatedStorage")

local swapColor = ReplicatedStorage.Events:WaitForChild("SwapColor") :: RemoteEvent

local colorList = {
	Color3.fromRGB(255, 255, 255), -- White
	Color3.fromRGB(255, 0, 0),     -- Red
	Color3.fromRGB(0, 170, 255),   -- Blue
	Color3.fromRGB(0, 255, 0),     -- Green
	Color3.fromRGB(255, 255, 0),   -- Yellow
	Color3.fromRGB(170, 0, 255),   -- Purple
	Color3.fromRGB(255, 128, 0),   -- Orange
}

local function getNextColor(currentIndex: number): number
	return (currentIndex % #colorList) + 1
end

swapColor.OnServerEvent:Connect(function(player: Player)
	local character = player.Character
	if not character then
		return
	end
	
	local currentIndex = player:GetAttribute("ColorIndex") or 0
	local nextIndex = getNextColor(currentIndex)

	local newColor = colorList[nextIndex]

	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Color = newColor
		end
	end

	player:SetAttribute("ColorIndex", nextIndex)
end)
