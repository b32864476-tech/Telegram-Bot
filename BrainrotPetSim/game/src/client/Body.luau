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
-- Whole poses for scenes. R6 has no knees: a crouching leg slides up into the body, a kneeling one lies on the ground behind it (so do the R6 animations of Roblox).
-- high: the middle of the torso over the ground (3 = stands), nod: how far the torso leans forward, roll
-- ra, la (arms), rl, ll (legs): the angle to the ground, 0 = hangs straight down, + = forward; ro, lo: arms away from the body
-- rp, lp: where the top of a leg is (forward, height); nil = where it grows. drop: how far the left arm reaches down; head, turn: of the neck
local function build(q: any): { number }
	local a = q.nod or 0
	local s, c = sin(a), math.cos(a)
	local out = { q.ro or 0.05, (q.ra or 0) + a, q.lo or 0.05, (q.la or 0) + a, q.rx or 0.02, (q.rl or 0) + a, q.lx or 0.02, (q.ll or 0) + a, 3 - q.high, -0, q.roll or 0, q.head or 0, q.turn or 0, 0, 0, 0, 0, q.drop or 0 }
	out[10] = a
	for i, p in { q.rp or false, q.lp or false } do
		if p then
			local x, y = p[1] + s, p[2] - (q.high - c)
			out[12 + 2 * i], out[13 + 2 * i] = x * c - y * s, x * s + y * c
		end
	end
	return out
end
local N = 18
M.POSE = {
	stand = build({ high = 3 }),
	-- after the blow: on the back, lifts the head, elbows, sits, one knee, up
	lie = build({ high = 0.55, nod = -1.5, ra = 1.25, la = 1.3, ro = 0.9, lo = 1.1, rl = 1.57, ll = 1.5, rx = 0.2, lx = 0.16, head = 0.1, turn = 0.25 }),
	head = build({ high = 0.58, nod = -1.42, ra = 1.15, la = 1.2, ro = 0.8, lo = 1, rl = 1.57, ll = 1.52, rx = 0.2, lx = 0.16, roll = 0.03, head = 0.55, turn = 0.1 }),
	elbows = build({ high = 0.85, nod = -0.95, ra = 0.15, la = 0.25, ro = 0.45, lo = 0.4, rl = 1.57, ll = 1.55, rx = 0.18, lx = 0.12, rp = { 0.8, 0.5 }, lp = { 0.8, 0.5 }, roll = 0.05, head = 0.5, turn = -0.1 }),
	sit = build({ high = 1.35, nod = -0.3, ra = -0.45, la = -0.3, ro = 0.3, lo = 0.35, rl = 1.57, ll = 1.57, rx = 0.12, lx = 0.1, rp = { 0.2, 0.5 }, lp = { 0.15, 0.5 }, roll = -0.04, head = 0.2 }),
	sit2 = build({ high = 1.38, nod = 0.15, ra = 0.35, la = -0.3, ro = 0.12, lo = 0.3, rl = 1.5, ll = 1.57, rx = 0.12, lx = 0.08, rp = { 0.1, 0.55 }, lp = { 0.05, 0.5 }, roll = 0.05, head = 0.45 }),
	kneel = build({ high = 1.95, nod = 0.4, ra = 0.55, la = -0.1, ro = 0.08, lo = 0.2, rl = 0.05, ll = -1.5, rp = { 0.45, 2 }, lp = { -0.05, 0.55 }, roll = 0.04, head = 0.1 }),
	kneel2 = build({ high = 2, nod = 0.5, ra = 0.6, la = -0.15, ro = 0.06, lo = 0.2, rl = 0, ll = -1.45, rp = { 0.4, 2 }, lp = { -0.1, 0.62 }, roll = -0.03, head = 0.05 }),
	bent = build({ high = 2.65, nod = 0.38, ra = 0.05, la = -0.05, ro = 0.08, lo = 0.12, rl = 0.12, ll = -0.35, rp = { 0, 1.98 }, lp = { -0.35, 1.88 }, roll = 0.03, head = 0.1 }),
	-- the trip: gathers strength, still lower, shoots up with one fist ahead, lands on one knee
	gather = build({ high = 2.35, nod = 0.42, ra = -0.55, la = -0.6, ro = 0.32, lo = 0.32, rl = 0, ll = -0.55, rp = { 0.2, 2 }, lp = { -0.35, 1.72 }, head = -0.3 }),
	load = build({ high = 1.98, nod = 0.68, ra = -1, la = -1.05, ro = 0.28, lo = 0.28, rl = 0, ll = -0.85, rp = { 0.35, 2 }, lp = { -0.45, 1.34 }, head = -0.05 }),
	fly = build({ high = 3, nod = 0.04, ra = 3.08, la = -0.12, ro = -0.05, lo = 0.12, rl = 0.02, ll = -0.16, head = -0.5 }),
	land = build({ high = 1.72, nod = 0.72, ra = -0.95, la = 0.1, ro = 0.5, lo = 0.05, rl = 0, ll = -1.5, rp = { 0.5, 2 }, lp = { -0.1, 0.55 }, drop = 0.55, head = 0.3 }),
	landLow = build({ high = 1.55, nod = 0.85, ra = -1.15, la = 0.1, ro = 0.55, lo = 0.05, rl = 0, ll = -1.52, rp = { 0.55, 2 }, lp = { -0.1, 0.52 }, drop = 0.5, head = 0.4 }),
	landLook = build({ high = 1.78, nod = 0.66, ra = -0.8, la = 0.1, ro = 0.42, lo = 0.05, rl = 0, ll = -1.5, rp = { 0.48, 2 }, lp = { -0.1, 0.55 }, drop = 0.5, head = -0.35 }),
	rise = build({ high = 2.3, nod = 0.42, ra = -0.25, la = 0.1, ro = 0.2, lo = 0.12, rl = 0.02, ll = -0.75, rp = { 0.2, 2 }, lp = { -0.35, 1.5 }, head = -0.25 }),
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
	local out = table.create(N, 0)
	for j = 1, N do
		out[j] = (2 * x3 - 3 * x2 + 1) * at(i, j) + (x3 - 2 * x2 + x) * long * slope(i, j) + (3 * x2 - 2 * x3) * at(i + 1, j) + (x3 - x2) * long * slope(i + 1, j)
	end
	return out
end
-- ---------- dances: closed rings of poses, one pose on every beat
local function swap(q: any): any -- the same pose seen in a mirror
	return { high = q.high, nod = q.nod, roll = -(q.roll or 0), ra = q.la, la = q.ra, ro = q.lo, lo = q.ro, rl = q.ll, ll = q.rl, rx = q.lx, lx = q.rx, rp = q.lp, lp = q.rp, head = q.head, turn = -(q.turn or 0), face = -(q.face or 0), side = -(q.side or 0) }
end
local FOOT = { 0, 2 } -- the leg keeps standing on the ground while the body sinks
local step_ = { high = 2.84, nod = 0.06, roll = 0.09, ra = 1.75, la = -0.45, ro = 0.35, lo = 0.3, rl = 0, ll = 0.12, rx = 0.14, lx = 0.1, rp = FOOT, lp = FOOT, head = 0.08, turn = 0.3, face = 0.28, side = 0.3 }
local dip = { high = 2.6, nod = 0.16, ra = 0.75, la = 0.75, ro = 0.45, lo = 0.45, rl = 0, ll = 0, rx = 0.2, lx = 0.2, rp = FOOT, lp = FOOT, head = 0.1 }
local up = { high = 2.98, nod = -0.05, roll = 0.06, ra = 2.95, la = 2.6, ro = 0.3, lo = 0.45, rl = 0, ll = 0.35, rx = 0.08, lx = 0.06, lp = { 0.05, 2.25 }, rp = FOOT, head = -0.22, turn = 0.15, side = 0.12 }
local wing = { high = 2.94, nod = 0, ra = 0.1, la = 0.1, ro = 1.45, lo = 1.45, rl = 0, ll = 0.3, rx = 0.05, lx = 0.05, lp = { 0.05, 2.2 }, rp = FOOT, head = -0.05 }
local roll_ = { high = 2.8, nod = 0.1, roll = -0.05, ra = 1.35, la = 1.1, ro = -0.1, lo = -0.1, rl = 0.05, ll = -0.05, rx = 0.12, lx = 0.12, rp = FOOT, lp = FOOT, head = 0.12, turn = -0.2, face = -0.2, side = -0.15 }
local function with(q: any, x: any): any local o = table.clone(q) for k, v in x do o[k] = v end return o end
local function ring(beat: number, list: { any }): any
	local keys = {}
	for i, q in list do
		local p = build(q)
		p[N + 1], p[N + 2] = q.face or 0, q.side or 0
		keys[i] = p
	end
	return { beat = beat, keys = keys }
end
local T2 = math.pi * 2
M.DANCE = ring(0.5, {
	step_, swap(step_), step_, swap(step_), -- from side to side
	roll_, swap(roll_), roll_, swap(roll_), -- the arms roll in front of the chest
	dip, up, dip, swap(up), -- down and up to the sky
	dip, with(wing, { face = T2 * 0.33 }), with(swap(wing), { face = T2 * 0.75 }), with(dip, { face = T2, high = 2.75 }), -- one turn on the spot
})
-- the others stand proudly, look around and greet
local calm = { high = 3, nod = -0.02, ra = -0.2, la = -0.2, ro = 0.28, lo = 0.28, rx = 0.07, lx = 0.07 }
local hello = with(calm, { ra = 2.75, ro = 0.25, roll = 0.03, head = -0.05, turn = 0.1 })
M.GREET = ring(0.42, { calm, calm, with(calm, { turn = 0.35 }), with(calm, { turn = 0.35, high = 2.99 }), calm, with(calm, { turn = -0.35 }), with(calm, { turn = -0.35 }), calm, hello, with(hello, { ro = 0.75 }), hello, with(hello, { ro = 0.75 }), hello, with(hello, { ro = 0.75 }), hello, calm })
-- the pose at a moment, how far the body is turned, how far it steps aside
function M.ring(d: any, t: number): ({ number }, number, number)
	local keys, n = d.keys, #d.keys
	local x = t / d.beat
	local i = math.floor(x)
	local k = x - i
	local a, b, c, e = keys[(i - 1) % n + 1], keys[i % n + 1], keys[(i + 1) % n + 1], keys[(i + 2) % n + 1]
	local k2, k3 = k * k, k * k * k
	local out = table.create(N + 2, 0)
	for j = 1, N + 2 do
		local p0, p1, p2, p3 = a[j], b[j], c[j], e[j]
		if j == N + 1 then -- whole turns are the same direction: always the short way
			p0 = p1 + (p0 - p1 + math.pi) % T2 - math.pi
			p2 = p1 + (p2 - p1 + math.pi) % T2 - math.pi
			p3 = p2 + (p3 - p2 + math.pi) % T2 - math.pi
		end
		local d0, d1, d2 = p1 - p0, p2 - p1, p3 - p2
		-- goes through a pose without stopping, rests a moment where it turns back
		local m1 = if d0 * d1 <= 0 then 0 else 2 * d0 * d1 / (d0 + d1)
		local m2 = if d1 * d2 <= 0 then 0 else 2 * d1 * d2 / (d1 + d2)
		out[j] = (2 * k3 - 3 * k2 + 1) * p1 + (k3 - 2 * k2 + k) * m1 + (3 * k2 - 2 * k3) * p2 + (k3 - k2) * m2
	end
	return out, out[N + 1], out[N + 2]
end
local posed: { [Model]: boolean } = {}
local function apply(char: Model, f: any)
	local t, w, k = os.clock(), f.wave, math.clamp(f.k, 0, 1)
	local torso, root = char:FindFirstChild("Torso"), char:FindFirstChild("HumanoidRootPart")
	local p = f.pose
	if p then
		joint(torso, "Right Shoulder", A(-p[1], 0, p[2]), k)
		local z = char:GetScale()
		joint(torso, "Left Shoulder", CFrame.new(-p[18] * sin(p[10]) * z, -p[18] * math.cos(p[10]) * z, 0) * A(-p[3], 0, -p[4]), k)
		joint(torso, "Right Hip", CFrame.new(p[14] * z, p[15] * z, 0) * A(-p[5], 0, p[6]), k)
		joint(torso, "Left Hip", CFrame.new(-p[16] * z, p[17] * z, 0) * A(-p[7], 0, -p[8]), k)
		joint(root, "RootJoint", CFrame.new(0, 0, -p[9] * z) * A(p[10], p[11], 0), k)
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
