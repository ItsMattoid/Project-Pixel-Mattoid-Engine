local Config = {
	Movement = {
		WalkSpeed = 4.5,
		RunSpeed = 18,
		CrouchSpeed = 3,
		CrouchHeight = 3.8,
		JumpHeight = 4.2,
		JumpBuffer = 0.2
	},
	
	Camera = {
		Distance = 16,
		MinDistance = 0,
		MaxDistance = 50,
		
		ZoomStep = 3,
		ZoomEase = 12,
		
		OrbitSpeed = 0.005,
		
		MinPitch = math.rad(-89),
		MaxPitch = math.rad(89),
		StartPitch = math.rad(-15),
		
		FocusHeight = 4.8,
		CrocchFocusHeight = 3.4,
		FollowSpeed = 14,
		
		WallGap = 0.6
	},
	
	Keybinds = {
		MoveFoward = Enum.KeyCode.W,
		MoveBackwards = Enum.KeyCode.S,
		MoveLeft = Enum.KeyCode.A,
		MoveRifht = Enum.KeyCode.D,
		
		Run = Enum.KeyCode.LeftShift,
		Jump = Enum.KeyCode.Space,
		Crouch = Enum.KeyCode.LeftControl,
		
		SwapRig = Enum.KeyCode.G,
		SwapColor = Enum.KeyCode.H,
		Respawn = Enum.KeyCode.R
	}
}

return Config
