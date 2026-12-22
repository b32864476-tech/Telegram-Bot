--!strict
-- Living R6 bodies: idle, run, jump, fall and flight are computed every frame, so no animation assets are needed.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local M = {}
M.fly = nil :: any -- { arms, legs, head, wave, k } while a cinematic moves my own body
type Mem = { phase: number, run: number, air: number, vy: number, seed: number, land: number, lean: number }
local mem: { [Model]: Mem } = setmetatable({}, { __mode = "k" }) :: any
local sin, cos, clamp = math.sin, math.cos, math.clamp
local A = CFrame.Angles
-- Transform axes of R6 joints: shoulders and hips swing around Z (right side +, left side - is forward), X lifts sideways; neck and root: X nods forward, Z turns, Y rolls
local function joint(from: Instance?, name: string, cf: CFrame)
	local m = from and from:FindFirstChild(name)
	if m and m:IsA("Motor6D") then m.Transform = cf end
end
local function step(char: Model, dt: number, t: number, mine: boolean)
	local torso, root, hum = char:FindFirstChild("Torso"), char:FindFirstChild("HumanoidRootPart") :: BasePart?, char:FindFirstChildOfClass("Humanoid")
	if not torso or not root or not hum then return end
	local m = mem[char]
	if not m then
		m = { phase = 0, run = 0, air = 0, vy = 0, seed = math.random() * 50, land = 0, lean = 0 }
		mem[char] = m
	end
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z).Magnitude
	local up = hum.FloorMaterial == Enum.Material.Air and math.abs(v.Y) > 2
	local ease = 1 - math.exp(-dt * 11)
	local was = m.air
	m.run += (clamp(flat / 24, 0, 1.3) - m.run) * ease
	m.air += ((if up then 1 else 0) - m.air) * ease
	m.vy += (clamp(v.Y / 60, -1, 1) - m.vy) * ease
	if was > 0.4 and not up then m.land = 1 end
	m.land = math.max(0, m.land - dt * 3.6)
	m.phase += dt * (3 + flat * 0.34)
	local side = root.CFrame.RightVector:Dot(root.AssemblyAngularVelocity:Cross(root.CFrame.LookVector))
	m.lean += (clamp(side * 0.03, -0.22, 0.22) * m.run - m.lean) * ease
	local r, still, air = math.min(m.run, 1) * (1 - m.air), (1 - math.min(m.run * 2, 1)) * (1 - m.air), m.air
	local p, b = m.phase * 2, sin(t * 1.9 + m.seed)
	local look = sin(t * 0.43 + m.seed) * 0.32 * still
	local land = sin(m.land * math.pi) * 0.5
	-- arms
	local swing = sin(p) * 1.05 * r
	local lift = 0.09 + 0.05 * b * still + 0.12 * r
	local fall = air * (if m.vy > 0 then 0.5 else 2.5)
	local wave = sin(t * 11) * 0.2 * air * (if m.vy < 0 then 1 else 0.2)
	joint(torso, "Right Shoulder", A(-lift - air * 0.35, 0, swing + fall + wave + 0.35 * land + 0.04 * b * still))
	joint(torso, "Left Shoulder", A(-lift - air * 0.35, 0, swing - fall + wave - 0.35 * land - 0.04 * b * still))
	-- legs: knees are impossible in R6, so the foot is lifted by moving the hip a little
	local lr, ll = sin(p) * 0.95 * r, sin(p + math.pi) * 0.95 * r
	joint(torso, "Right Hip", CFrame.new(0, math.max(0, cos(p + math.pi)) * 0.22 * r + 0.3 * air + 0.22 * land, 0) * A(0, 0, -lr + 0.35 * air + 0.03 * still))
	joint(torso, "Left Hip", CFrame.new(0, math.max(0, cos(p)) * 0.22 * r + 0.12 * air + 0.22 * land, 0) * A(0, 0, ll + 0.25 * air + 0.03 * still))
	-- body: bounce, forward lean, shoulders against hips
	joint(root, "RootJoint", CFrame.new(0, 0, math.abs(cos(p)) * 0.16 * r - 0.02 * (1 - b) * still - 0.3 * land) * A(0.13 * r - 0.12 * m.vy * air + 0.2 * land, m.lean, sin(p) * 0.09 * r))
	joint(torso, "Neck", A(-0.1 * r - 0.3 * air * m.vy + 0.05 * b * still - 0.15 * land, -m.lean * 0.6, look - sin(p) * 0.07 * r))
	local f = if mine then M.fly else nil
	if f then
		local k, w = f.k, f.wave
		joint(torso, "Right Shoulder", A(-0.25 * k, 0, f.arms * k + sin(t * 7) * w))
		joint(torso, "Left Shoulder", A(-0.25 * k, 0, -f.arms * k + sin(t * 7 + 1.4) * w))
		joint(torso, "Right Hip", A(-0.08 * k, 0, f.legs * k + sin(t * 6) * w * 0.7))
		joint(torso, "Left Hip", A(-0.08 * k, 0, f.legs * 0.6 * k + sin(t * 6 + 2) * w * 0.7))
		joint(root, "RootJoint", A(0, 0, 0))
		joint(torso, "Neck", A(f.head * k, 0, 0))
	end
end
RunS.PreSimulation:Connect(function(dt: number)
	local t = os.clock()
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if c and root and (root.Position - cam).Magnitude < 260 then step(c, math.min(dt, 0.1), t, p == Players.LocalPlayer) end
	end
end)
return M
