--!strict
-- R6 bodies move with the default Roblox animations (stand, walk, jump, fall, climb, sit).
-- A cinematic can take my own body over for a while: it blends from the default animation into a flight pose and back.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local M = {}
M.fly = nil :: any -- { arms, legs, head, wave, k } while a cinematic moves my own body
local me = Players.LocalPlayer
local sin, A = math.sin, CFrame.Angles
-- the same animations that the standard R6 "Animate" script plays
local IDS: { [string]: number } = { idle = 180435571, look = 180435792, walk = 180426354, jump = 125750702, fall = 180436148, climb = 180436334, sit = 178130996 }
type Rig = { char: Model, hum: Humanoid, tracks: { [string]: AnimationTrack }, now: string, jump: number }
local rig: Rig? = nil

local function setup(char: Model)
	rig = nil
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then return end
	local animator = hum:WaitForChild("Animator", 10) :: Animator?
	if not animator or char:FindFirstChild("Animate") or hum.RigType ~= Enum.HumanoidRigType.R6 or not char:IsDescendantOf(workspace) then return end
	local tracks: { [string]: AnimationTrack } = {}
	for name, id in IDS do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local t = animator:LoadAnimation(a)
		t.Priority, t.Looped = Enum.AnimationPriority.Core, name ~= "jump" and name ~= "look"
		tracks[name] = t
	end
	rig = { char = char, hum = hum, tracks = tracks, now = "", jump = 0 }
	-- now and then the player looks around while standing
	tracks.idle.DidLoop:Connect(function()
		if rig and rig.char == char and rig.now == "idle" and math.random() < 0.1 then tracks.look:Play(0.2) end
	end)
end
local function play(r: Rig, name: string, fade: number)
	if r.now == name then return end
	if r.now ~= "" then r.tracks[r.now]:Stop(fade) end
	r.tracks.look:Stop(fade)
	r.now = name
	r.tracks[name]:Play(fade)
end
if me.Character then task.spawn(setup, me.Character) end
me.CharacterAdded:Connect(setup)

RunS.PreAnimation:Connect(function()
	local r = rig
	if not r or not r.char.Parent then return end
	local root = r.char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local v, state, size = root.AssemblyLinearVelocity, r.hum:GetState(), r.char:GetScale()
	local flat = Vector3.new(v.X, 0, v.Z).Magnitude
	if state == Enum.HumanoidStateType.Swimming then
		play(r, "idle", 0.25) -- the strokes are added below
	elseif state == Enum.HumanoidStateType.Seated then
		play(r, "sit", 0.3)
	elseif state == Enum.HumanoidStateType.Climbing then
		play(r, "climb", 0.1)
		r.tracks.climb:AdjustSpeed(v.Y / 12 / size)
	elseif state == Enum.HumanoidStateType.Jumping then
		r.jump = os.clock()
		play(r, "jump", 0.1)
	elseif state == Enum.HumanoidStateType.Freefall then
		if os.clock() - r.jump > 0.3 then play(r, "fall", 0.3) end
	elseif flat > 0.75 then
		play(r, "walk", 0.1)
		r.tracks.walk:AdjustSpeed(flat / 14.5 / size) -- the steps match the ground
	else
		play(r, "idle", 0.1)
	end
end)

-- Transform axes of R6 joints: shoulders and hips swing around Z (right side +, left side - is forward), X lifts sideways; neck and root: X nods forward, Z turns, Y rolls
local function joint(from: Instance?, name: string, pose: CFrame, k: number)
	local m = from and from:FindFirstChild(name)
	if m and m:IsA("Motor6D") then m.Transform = m.Transform:Lerp(pose, k) end
end
local wet, crawl = 0, 0
local last = os.clock()
local function swim(char: Model) -- crawl while moving, treading water while still
	local now = os.clock()
	local dt = math.min(now - last, 0.1)
	last = now
	local hum = char:FindFirstChildOfClass("Humanoid")
	local on = hum ~= nil and hum:GetState() == Enum.HumanoidStateType.Swimming
	wet += ((if on then 1 else 0) - wet) * (1 - math.exp(-dt * 7))
	if wet < 0.01 or not hum then return end
	local go = if hum.MoveDirection.Magnitude > 0.1 then 1 else 0
	crawl += (go - crawl) * (1 - math.exp(-dt * 5))
	local c, a = crawl, now * 6.5
	local torso, root = char:FindFirstChild("Torso"), char:FindFirstChild("HumanoidRootPart")
	joint(root, "RootJoint", A(0.15 + 1.05 * c, 0, 0.12 * sin(a) * c), wet)
	joint(torso, "Neck", A(-0.75 * c, 0, 0), wet)
	local calm = 0.55 + 0.35 * sin(now * 3)
	joint(torso, "Right Shoulder", A(-0.9 * (1 - c), 0, (if c > 0.5 then -a % (2 * math.pi) else calm)), wet)
	joint(torso, "Left Shoulder", A(-0.9 * (1 - c), 0, (if c > 0.5 then (a + math.pi) % (2 * math.pi) else -calm)), wet)
	local kick = sin(now * (5 + 8 * c)) * 0.42
	joint(torso, "Right Hip", A(0, 0, kick), wet)
	joint(torso, "Left Hip", A(0, 0, kick), wet)
end
RunS.PreSimulation:Connect(function()
	local f, char = M.fly, me.Character
	if char and not f then swim(char) end
	if not f or not char then return end
	local t, w, k = os.clock(), f.wave, math.clamp(f.k, 0, 1)
	local torso, root = char:FindFirstChild("Torso"), char:FindFirstChild("HumanoidRootPart")
	joint(torso, "Right Shoulder", A(-0.25, 0, f.arms + sin(t * 7) * w), k)
	joint(torso, "Left Shoulder", A(-0.25, 0, -f.arms + sin(t * 7 + 1.4) * w), k)
	joint(torso, "Right Hip", A(-0.08, 0, f.legs + sin(t * 6) * w * 0.7), k)
	joint(torso, "Left Hip", A(-0.08, 0, f.legs * 0.6 + sin(t * 6 + 2) * w * 0.7), k)
	joint(root, "RootJoint", CFrame.identity, k)
	joint(torso, "Neck", A(f.head, 0, 0), k)
end)
return M
