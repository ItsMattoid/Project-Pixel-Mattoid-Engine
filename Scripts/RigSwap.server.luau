local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local rigs = ServerStorage:WaitForChild("Rigs")
local swapRig = ReplicatedStorage.Events:WaitForChild("SwapRig") :: RemoteEvent

local function otherRig(name: string): string
	return if name == "Female" then "Male" else "Female"
end

swapRig.OnServerEvent:Connect(function(player: Player)
	local old = player.Character
	if not old or not old:IsA("Model") then
		return
	end
	local name = otherRig(player:GetAttribute("Rig") or "Male")
	local new = (rigs:FindFirstChild(name) :: Model):Clone() :: Model
	new.Name = player.Name
	new:PivotTo((old :: Model):GetPivot())
	new.Parent = workspace
	player.Character = new
	player:SetAttribute("Rig", name)
	old:Destroy()
end)
