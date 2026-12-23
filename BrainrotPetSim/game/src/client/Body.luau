--!strict
-- R6 bodies move with the default Roblox animations (stand, walk, jump, fall, climb, sit).
-- A cinematic can take my own body over for a while: it blends from the default animation into a flight pose and back.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local M = {}
M.fly = nil :: any -- { arms, legs, head, wave, k } while a cinematic moves my own body
M.stay = {} :: { [Model]: CFrame } -- where the pets of a player wait while the body is not on the ground
M.others = {} :: { [Model]: any } -- the same for other players whose trip is shown here
local me = Players.LocalPlayer
local sin, A = math.sin, CFrame.Angles
-- the same animations that the standard R6 "Animate" script plays
local IDS: { [string]: number } = { idle = 180435571, look = 180435792, walk = 180426354, jump = 125750702, fall = 180436148, climb = 180436334, sit = 178130996 }
type Rig = { char: Model, hum: Humanoid, tracks: { [string]: AnimationTrack }, now: string, jump: number, posed: number }
local rig: Rig? = nil

local function setup(char: Model)
	rig = nil
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then return end
	local animator = hum:WaitForChild("Animator", 10) :: Animator?
	if not animator or hum.RigType ~= Enum.HumanoidRigType.R6 or not char:IsDescendantOf(workspace) then return end
	-- the standard script would play its own animations over the poses of the cinematics
	local old = char:FindFirstChild("Animate")
	if old then
		old:Destroy()
		for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0) end
	end
	local tracks: { [string]: AnimationTrack } = {}
	for name, id in IDS do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local t = animator:LoadAnimation(a)
		t.Priority, t.Looped = Enum.AnimationPriority.Core, name ~= "jump" and name ~= "look"
		tracks[name] = t
	end
	rig = { char = char, hum = hum, tracks = tracks, now = "", jump = 0, posed = 0 }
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
	-- a cinematic holds the body: under its pose the player simply stands. Without this the arms went up (falling) when the pose let go
	if M.fly then r.posed = os.clock() end
	local held = os.clock() - r.posed < 0.7
	if M.fly or held and flat <= 0.75 and state ~= Enum.HumanoidStateType.Jumping then
		play(r, "idle", 0.1)
	elseif state == Enum.HumanoidStateType.Seated then
		play(r, "sit", 0.3)
	elseif state == Enum.HumanoidStateType.Climbing then
		play(r, "climb", 0.1)
		r.tracks.climb:AdjustSpeed(v.Y / 12 / size)
	elseif state == Enum.HumanoidStateType.Jumping then
		r.jump = os.clock()
		play(r, "jump", 0.1)
	elseif state == Enum.HumanoidStateType.Freefall then
		if os.clock() - r.jump > 0.3 and not held then play(r, "fall", 0.3) end
	elseif flat > 0.75 then
		play(r, "walk", 0.1)
		r.tracks.walk:AdjustSpeed(flat / 14.5 / size) -- the steps match the ground
	else
		play(r, "idle", 0.1)
	end
end)

-- Transform axes of R6 joints: shoulders and hips swing around Z (right side +, left side - is forward), X lifts sideways; neck and root: X nods forward, Z turns, Y rolls
-- The pose goes into C0, not into Transform: Transform belongs to the running animation, which may write it again. C0 is divided by it, so only the pose is seen
local rest: { [Motor6D]: CFrame } = {}
local function joint(from: Instance?, name: string, pose: CFrame, k: number)
	local m = from and from:FindFirstChild(name)
	if not m then return end
	if m:IsA("Motor6D") then
		local c = rest[m]
		if not c then c = m.C0; rest[m] = c end
		local now = m.Transform
		m.C0 = c * now:Lerp(pose, k) * now:Inverse()
	elseif m:IsA("AnimationConstraint") then -- the newer kind of joint
		m.Transform = m.Transform:Lerp(pose, k)
	end
end
local function release(char: Model) -- the joints as they were
	for m, c in rest do
		if not m.Parent then rest[m] = nil elseif m:IsDescendantOf(char) then m.C0 = c; rest[m] = nil end
	end
end
-- whole poses for scenes: how far each limb goes forward (and out), then the body.
-- 1-2 right arm out, forward; 3-4 left arm; 5-6 right leg; 7-8 left leg; 9 how much lower (studs), 10 nods forward, 11 rolls; 12-13 head nods, turns
M.POSE = {
	stand = { 0.05, 0, 0.05, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
	lie = { 0.9, -0.15, 1.1, -0.1, 0.22, 0.05, 0.16, 0.12, 2.45, -1.5, 0, 0.1, 0.25 }, -- on the back
	head = { 0.8, -0.2, 1, -0.15, 0.2, 0.1, 0.16, 0.2, 2.42, -1.42, 0.03, 0.55, 0.1 }, -- lifts the head
	elbows = { 0.5, -0.75, 0.45, -0.6, 0.18, 0.55, 0.14, 0.4, 2.3, -0.95, 0.05, 0.5, -0.1 },
	sit = { 0.3, -0.7, 0.35, -0.45, 0.14, 1.3, 0.1, 1.05, 2, -0.28, -0.04, 0.2, 0 },
	sit2 = { 0.15, 0.35, 0.3, -0.35, 0.14, 1.65, 0.1, 1.2, 1.95, 0.12, 0.05, 0.45, 0 }, -- the head hangs
	kneel = { 0.1, 0.85, 0.2, 0.15, 0, 1.35, 0, -1.1, 1.3, 0.42, 0.04, 0.15, 0 },
	kneel2 = { 0.08, 0.95, 0.2, 0.1, 0, 1.4, 0, -1, 1.2, 0.5, -0.03, 0.05, 0 },
	bent = { 0.08, 0.35, 0.12, 0.2, 0.04, 0.55, 0.04, -0.45, 0.35, 0.38, 0.03, 0.1, 0 },
} :: { [string]: { number } }
-- keys: { second, name }; softly from one pose to the next
function M.track(keys: { any }, t: number): { number }
	local n, i = #keys, 1
	while i < n - 1 and keys[i + 1][1] <= t do i += 1 end
	local function at(k: number, j: number): number return M.POSE[keys[k][2]][j] end
	-- the speed at a key: goes through it without stopping, never swings over it
	local function slope(k: number, j: number): number
		if k <= 1 or k >= n then return 0 end
		local d0, d1 = at(k, j) - at(k - 1, j), at(k + 1, j) - at(k, j)
		if d0 * d1 <= 0 then return 0 end
		d0 /= keys[k][1] - keys[k - 1][1]; d1 /= keys[k + 1][1] - keys[k][1]
		return 2 * d0 * d1 / (d0 + d1)
	end
	local long = keys[i + 1][1] - keys[i][1]
	local x = math.clamp((t - keys[i][1]) / long, 0, 1)
	local x2, x3 = x * x, x * x * x
	local out = table.create(13, 0)
	for j = 1, 13 do
		out[j] = (2 * x3 - 3 * x2 + 1) * at(i, j) + (x3 - 2 * x2 + x) * long * slope(i, j) + (3 * x2 - 2 * x3) * at(i + 1, j) + (x3 - x2) * long * slope(i + 1, j)
	end
	return out
end
local posed: { [Model]: boolean } = {}
local function apply(char: Model, f: any)
	local t, w, k = os.clock(), f.wave, math.clamp(f.k, 0, 1)
	local torso, root = char:FindFirstChild("Torso"), char:FindFirstChild("HumanoidRootPart")
	local p = f.pose
	if p then
		joint(torso, "Right Shoulder", A(-p[1], 0, p[2]), k)
		joint(torso, "Left Shoulder", A(-p[3], 0, -p[4]), k)
		joint(torso, "Right Hip", A(-p[5], 0, p[6]), k)
		joint(torso, "Left Hip", A(-p[7], 0, -p[8]), k)
		joint(root, "RootJoint", CFrame.new(0, 0, -p[9] * char:GetScale()) * A(p[10], p[11], 0), k)
		joint(torso, "Neck", A(p[12], 0, p[13]), k)
		return
	end
	-- low: 0 stands .. 1 kneels on one knee, the right hand goes to the ground when it lands (hand = 1)
	-- power: a fighter who gathers strength: legs wide, a little lower, fists at the sides, the chest forward
	local low, hand, pow = f.low or 0, f.hand or 0, f.power or 0
	joint(torso, "Right Shoulder", A(-0.25 - 0.42 * pow, 0, f.arms + sin(t * 7) * w + (0.95 - f.arms) * hand - 0.45 * pow), k)
	joint(torso, "Left Shoulder", A(-0.25 - 0.5 * hand - 0.42 * pow, 0, -f.arms + sin(t * 7 + 1.4) * w + (1.15 + f.arms) * hand + 0.9 * low * (1 - hand) + 0.45 * pow), k)
	joint(torso, "Right Hip", A(-0.08 - 0.58 * pow, 0, f.legs + sin(t * 6) * w * 0.7 + 1.35 * low + 0.3 * pow), k)
	joint(torso, "Left Hip", A(-0.08 - 0.58 * pow, 0, f.legs * 0.6 + sin(t * 6 + 2) * w * 0.7 + 1.15 * low + 0.26 * pow), k)
	joint(root, "RootJoint", CFrame.new(0, 0, (-1.25 * low - 0.32 * pow) * char:GetScale()) * A(0.5 * low + 0.2 * pow, 0, 0), k)
	joint(torso, "Neck", A(f.head, 0, 0), k)
end
RunS.PreSimulation:Connect(function()
	for char in posed do
		if not (M.fly and char == me.Character) and not M.others[char] then release(char); posed[char] = nil end
	end
	if M.fly and me.Character then posed[me.Character] = true; apply(me.Character, M.fly) end
	for char, f in M.others do if char.Parent then posed[char] = true; apply(char, f) else M.others[char] = nil end end
end)
return M
