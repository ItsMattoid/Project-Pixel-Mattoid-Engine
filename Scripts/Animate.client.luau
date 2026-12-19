--[[
	Animate: plays the character's animations, as Roblox's Animate script does, from what its CharacterController
	reports (how fast it goes, whether it is on the ground, how tall its capsule is).

	It runs in each character: StarterPlayer.StarterCharacterScripts.Animate is copied into every character the
	player gets, the swapped one too.

	To change a clip, change one AnimationId under this script, for example Animate.walk.WalkAnim:
		idle, walk, run          standing still, walking, running (Shift)
		crouchIdle, crouchWalk   crouched (C or Ctrl), still and moving
		jumpStart, fall, land    leaving the ground, in the air, touching down
	Any clip of the same 65-bone rig works (Assets/Animations/...).
]]

local character = script.Parent
local controller = character:WaitForChild("CharacterController") :: CharacterController
local animator = character:FindFirstChildWhichIsA("Animator", true) :: Animator

--------------------------------------------------------------------------------------------------------------------
-- Tunables
--------------------------------------------------------------------------------------------------------------------

-- How long a change of clip blends, in seconds.
local FADE = 0.2
-- The ground speed each moving clip was made for, in studs a second at this rig's size (6 tall): how fast its planted
-- foot slides back. A clip plays at the character's speed over this, so its feet keep to the ground. Measured from the
-- clips; a new clip needs its own.
local CLIP_SPEED = {
	walk = 3.2, -- Walk_Loop
	run = 19.4, -- Jog_Fwd_Loop
	crouchWalk = 2.3, -- Crouch_Fwd_Loop
}
-- Where in its cycle (0 to 1) each clip has its left foot furthest forward, so walk and run step together.
local LEFT_STEP = { walk = 0.0, run = 0.95 }
-- Between these ground speeds walk turns into run: all walk at the first, all run at the second. They are the
-- controller's walking and running speeds (ThirdPersonController's WALK_SPEED and RUN_SPEED).
local WALK_SPEED = 4.5
local RUN_SPEED = 18
-- Below this ground speed the character stands still.
local MOVING = 0.5
-- The jump's start clip: the part before the feet leave the ground is skipped (seconds), and it plays this fast.
local JUMP_START_SKIP = 0.12
local JUMP_START_SPEED = 1.6
-- The landing clip plays this fast. Landing on the move, it shows for LAND_ON_THE_MOVE seconds and then fades out
-- over LAND_CUT_FADE, so moving on is not held up.
local LAND_SPEED = 1.5
local LAND_ON_THE_MOVE = 0.12
local LAND_CUT_FADE = 0.2
-- The capsule shorter than this share of its standing height means crouched.
local CROUCHED = 0.85

--------------------------------------------------------------------------------------------------------------------

local function load(state: string, looped: boolean, priority: EnumAnimationPriority): AnimationTrack
	local holder = script:WaitForChild(state)
	local animation = holder:FindFirstChildWhichIsA("Animation") :: Animation
	local track = animator:LoadAnimation(animation)
	track.Looped = looped
	track.Priority = priority
	return track
end

-- The clips that loop share the Movement priority, and their weights always add up to one: blending between them
-- never shows the rig's rest pose. The one-shots play over them at Action priority.
local LOOPS = { "idle", "walk", "run", "crouchIdle", "crouchWalk", "fall" }
local loops: { [string]: AnimationTrack } = {}
for _, state in LOOPS do
	loops[state] = load(state, true, Enum.AnimationPriority.Movement)
	loops[state]:Play(0, if state == "idle" then 1 else 0, 1)
end
local jumpStart = load("jumpStart", false, Enum.AnimationPriority.Action)
local land = load("land", false, Enum.AnimationPriority.Action)

local standingHeight = controller.Height
local weights: { [string]: number } = { idle = 1 }

--- Fades every looping clip towards `targets` (missing ones to 0). All are faded together, so their weights keep
--- adding up to one on the way.
local function blendTo(targets: { [string]: number })
	local changed = false
	for _, state in LOOPS do
		if math.abs((targets[state] or 0) - (weights[state] or 0)) > 0.001 then
			changed = true
			break
		end
	end
	if not changed then
		return
	end
	for _, state in LOOPS do
		local weight = targets[state] or 0
		loops[state]:AdjustWeight(weight, FADE)
		weights[state] = weight
	end
end

--- Plays a moving clip at the speed that matches the ground speed `speed`.
local function pace(state: string, speed: number)
	loops[state]:AdjustSpeed(math.clamp(speed / CLIP_SPEED[state], 0.25, 3))
end

--- Walk and run, `run` of the way to running (0 to 1), at the ground speed `speed`: both take one step in the same
--- time, the time their blended stride takes at this speed, and the lighter one keeps to the heavier one's step.
local function stride(run: number, speed: number)
	local walk, jog = loops.walk, loops.run
	if walk.Length <= 0 or jog.Length <= 0 then
		pace("walk", speed)
		pace("run", speed)
		return
	end
	-- Studs a whole cycle covers, blended; cycles a second at this speed.
	local cycle = (1 - run) * CLIP_SPEED.walk * walk.Length + run * CLIP_SPEED.run * jog.Length
	local rate = math.clamp(speed / cycle, 0.25, 3)
	walk:AdjustSpeed(rate * walk.Length)
	jog:AdjustSpeed(rate * jog.Length)
	local leader, follower, from, to = walk, jog, "walk", "run"
	if run >= 0.5 then
		leader, follower, from, to = jog, walk, "run", "walk"
	end
	local phase = (leader.TimePosition / leader.Length - LEFT_STEP[from] + LEFT_STEP[to]) % 1
	follower.TimePosition = phase * follower.Length
end

-- Leaving the ground: the start of the jump, over the in-air loop.
controller.StateChanged:Connect(function(_old, new)
	if new == Enum.CharacterControllerState.Jumping then
		land:Stop(0.1)
		jumpStart:Play(0.1, 1, JUMP_START_SPEED)
		jumpStart.TimePosition = JUMP_START_SKIP
	end
end)

-- Touching down: the landing, cut short below when the character moves on.
local landedAt = -math.huge
controller.Landed:Connect(function(_fallSpeed)
	jumpStart:Stop(0.1)
	land:Play(0.1, 1, LAND_SPEED)
	landedAt = os.clock()
end)

game:GetService("RunService").Heartbeat:Connect(function()
	if not character.Parent then
		return
	end
	local speed = controller.GroundSpeed
	local crouched = controller.Height < standingHeight * CROUCHED
	if not controller.IsGrounded then
		blendTo({ fall = 1 })
		return
	end
	if land.IsPlaying and speed > MOVING and os.clock() - landedAt > LAND_ON_THE_MOVE then
		land:Stop(LAND_CUT_FADE)
	end
	if crouched then
		if speed > MOVING then
			pace("crouchWalk", speed)
			blendTo({ crouchWalk = 1 })
		else
			blendTo({ crouchIdle = 1 })
		end
	elseif speed > MOVING then
		-- Walk and run blend by how far the speed is from walking to running.
		local run = math.clamp((speed - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0, 1)
		stride(run, speed)
		blendTo({ walk = 1 - run, run = run })
	else
		blendTo({ idle = 1 })
	end
end)
