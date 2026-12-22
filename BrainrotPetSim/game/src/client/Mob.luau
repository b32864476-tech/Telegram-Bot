--!strict
-- Living piggy banks: they breathe and look around, turn to the attackers, ram, kick and stomp back,
-- and at the end jump up, swell and burst. The pieces and their names come from gen/props.py (pig).
local Fx, World = require(script.Parent.Fx), require(script.Parent.World)
local M = {}
M.foe = nil :: ((any, number) -> any)? -- a pet that is attacking this breakable
local sin, abs, clamp, A = math.sin, math.abs, math.clamp, CFrame.Angles
-- joints in model units; the pig looks along +Z
local JOINT: { [string]: Vector3 } = {
	Head = Vector3.new(0, 5.6, 2.6), Tail = Vector3.new(0, 5.4, -4.9),
	FL = Vector3.new(2.1, 4.2, 2.1), FR = Vector3.new(-2.1, 4.2, 2.1), BL = Vector3.new(2.1, 4.2, -3.3), BR = Vector3.new(-2.1, 4.2, -3.3),
}
local LIFT = { "Ram", "Stomp", "Kick" }
local function bump(x: number, a: number, b: number, c: number): number -- 0 at a, 1 at b, 0 at c, soft
	return if x <= a or x >= c then 0 elseif x < b then Fx.smooth((x - a) / (b - a)) else 1 - Fx.smooth((x - b) / (c - b))
end
local function dust(at: Vector3, n: number) Fx.burst(at, Color3.fromRGB(214, 200, 170), n, 13, 2.2, true) end
-- a flat ring that runs over the ground
function M.ring(at: Vector3, color: Color3, size: number)
	local p = Instance.new("Part")
	p.Shape, p.Material, p.Color, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Enum.PartType.Cylinder, Enum.Material.Neon, color, true, false, false, false, false
	p.Size, p.CFrame, p.Transparency = Vector3.new(0.16, 2, 2), CFrame.new(at) * A(0, 0, math.pi / 2), 0.35
	p.Parent = workspace.CurrentCamera
	Fx.tween(p, 0.42, { Size = Vector3.new(0.16, size, size), Transparency = 1 }, Enum.EasingStyle.Quart)
	game:GetService("Debris"):AddItem(p, 0.5)
end
function M.hit(b: any, crit: boolean)
	b.hurt, b.fight = if crit then 1.5 else 1, os.clock()
end

local function pose(b: any, dt: number, t: number)
	local m = b.mob
	if not m then
		m = { yaw = 0, act = 0, n = b.i % 3, seed = b.i * 1.7, hurt = 0, done = true, calm = 0 }
		b.mob = m
	end
	local now = os.clock()
	local fight = b.fight ~= nil and now - b.fight < 1.6
	local seed, weak = m.seed, fight and b.hp < 0.35
	m.calm += ((if fight then 0 else 1) - m.calm) * (1 - math.exp(-dt * 6))
	local foe = if fight and M.foe then M.foe(b, m.n) else nil
	if foe then -- turn to the attacker, smoothly
		local to = b.cf:PointToObjectSpace(foe.pos)
		local want = math.atan2(to.X, to.Z)
		local d = (want - m.yaw + math.pi) % (2 * math.pi) - math.pi
		m.yaw += clamp(d, -9 * dt, 9 * dt)
	end
	-- the body: height, forward, nod, roll; then every limb
	local y, z, nod, roll, turn = 0.05 * sin(t * 2.1 + seed), 0, 0, 0, 0
	local hx, hy, hz = 0.05 * sin(t * 1.6 + seed), 0.42 * sin(t * 0.7 + seed) * m.calm, 0.06 * sin(t * 1.1 + seed)
	local fl, fr, bl, br = 0, 0, 0, 0
	local ty, tz = 0.45 * sin(t * 6 + seed), 0.2 * sin(t * 4.1 + seed)
	-- calm: now and then it scrapes the ground with a hoof and sniffs
	local q = (t * 0.13 + seed) % 1
	if q > 0.8 then
		local k = bump(q, 0.8, 0.86, 1) * m.calm
		hx += 0.42 * k + 0.06 * sin(t * 15) * k
		fr -= (0.35 + 0.4 * sin(t * 9)) * k
		nod += 0.05 * k
	end
	if fight then
		local long = if weak then 0.95 else 1.35
		m.act += dt / long
		if m.act >= 1 then m.act = 0; m.n += 1; m.done = false end
		local x, kind = m.act, LIFT[m.n % 3 + 1]
		if kind == "Ram" then -- lean back, then butt with the snout
			local back, hit = bump(x, 0, 0.3, 0.44), bump(x, 0.32, 0.46, 0.85)
			z += -1.1 * back + 3.1 * hit
			nod += -0.16 * back + 0.13 * hit
			hx += 0.3 * back - 0.5 * hit
			fl -= 0.5 * back - 0.7 * hit; fr -= 0.5 * back - 0.4 * hit; bl += 0.4 * back - 0.7 * hit; br += 0.4 * back - 0.5 * hit
			if x > 0.44 and not m.done then m.done = true; M.strike(b, m, foe) end
		elseif kind == "Stomp" then -- up on the hind legs and down
			local up = bump(x, 0.05, 0.36, 0.52)
			nod -= 0.62 * up; y += 1.7 * up
			hx += 0.25 * up
			fl -= (0.9 + 0.5 * sin(t * 22)) * up; fr -= (0.9 - 0.5 * sin(t * 22)) * up; bl += 0.55 * up; br += 0.55 * up
			y -= 0.28 * bump(x, 0.5, 0.56, 0.72)
			if x > 0.52 and not m.done then m.done = true; M.strike(b, m, foe) end
		else -- turn round and kick with the hind legs
			local round = bump(x, 0, 0.3, 0.95)
			turn = math.pi * round
			local kick = bump(x, 0.34, 0.46, 0.66)
			nod += 0.5 * kick; y += 1.3 * kick
			bl += 1.35 * kick; br += 1.2 * kick; fl -= 0.45 * kick; fr -= 0.45 * kick
			hx -= 0.3 * kick
			if x > 0.45 and not m.done then m.done = true; M.strike(b, m, foe) end
		end
		if weak then -- almost broken: it shivers and staggers
			roll += 0.05 * sin(t * 47) + 0.09 * sin(t * 5)
			y += 0.05 * sin(t * 53)
		end
	else
		m.act, m.done = 0, true
	end
	-- a hit throws it back a little
	if b.hurt then m.hurt = math.min(m.hurt + b.hurt, 1.6); b.hurt = nil end
	m.hurt *= math.exp(-dt * 9)
	z -= 0.55 * m.hurt; nod -= 0.13 * m.hurt; hx -= 0.25 * m.hurt; roll += 0.1 * m.hurt * sin(seed + m.n * 2)
	local s = b.s
	local mid = CFrame.new(0, 4.4 * s, 0)
	local root = b.cf * A(0, m.yaw + turn, 0) * CFrame.new(0, y * s, z * s) * mid * A(nod, 0, roll) * mid:Inverse()
	return root, { Head = A(hx, hy, hz), Tail = A(tz, ty, 0), FL = A(fl, 0, 0), FR = A(fr, 0, 0), BL = A(bl, 0, 0), BR = A(br, 0, 0) }
end
function M.strike(b: any, m: any, foe: any)
	if not foe then return end
	local at = foe.pos + Vector3.new(0, 1.5, 0)
	local away = foe.pos - b.cf.Position
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude > 0.1 then foe.push = away.Unit * 26 end
	foe.hop = 1
	Fx.burst(at, Color3.fromRGB(255, 236, 150), 8, 18, 1.1)
	if LIFT[m.n % 3 + 1] == "Stomp" then
		M.ring(b.cf.Position + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 220, 150), 22 * b.s)
		dust(b.cf.Position + Vector3.new(0, 0.6, 0), 9)
	end
	Fx.sound("hit", 0.6, 0.6)
end
-- where every piece stands for this pose
local function put(b: any, items: { any }, root: CFrame, limb: { [string]: CFrame }, k: number, each: (number, CFrame) -> ())
	local s = b.s * k
	for i, it in items do
		local j = JOINT[it.limb or ""]
		each(i, if j then root * CFrame.new(j * s) * limb[it.limb] * CFrame.new((it.offset - j) * s) else root * CFrame.new(it.offset * s))
	end
end
function M.step(dt: number, t: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	local far = if Fx.low then 60 else 150
	for _, b in World.breaks do
		if b.kind == "PiggyBank" and b.parts and b.items and not b.grow and (b.cf.Position - eye).Magnitude < far then
			local root, limb = pose(b, dt, t)
			put(b, b.items, root, limb, 1, function(i, cf)
				table.insert(parts, b.parts[i])
				table.insert(frames, cf)
			end)
		end
	end
end

-- the end of a pig: it is thrown up, turns over, swells, flashes and bursts into pieces
local PINK = Color3.fromRGB(255, 130, 170)
function M.burst(b: any, seen: () -> ())
	local parts, items = b.parts, b.items
	b.parts = nil -- the world does not own them any more
	if not parts or not items then return end
	local root, limb = pose(b, 0, os.clock())
	b.mob, b.fight, b.hurt = nil, nil, nil
	local box = Instance.new("Model")
	local size = {}
	for i, p in parts do size[i] = p.Size; p.Parent = box end
	box.Parent = workspace.CurrentCamera
	local flash = Instance.new("Highlight")
	flash.FillColor, flash.FillTransparency, flash.OutlineTransparency, flash.DepthMode = Color3.new(1, 1, 1), 1, 1, Enum.HighlightDepthMode.Occluded
	flash.Parent = box
	task.spawn(function()
		local s = b.s
		local mid = CFrame.new(0, 4.4 * s, 0)
		local at: { CFrame } = {}
		Fx.sound("jump", 0.7, 0.6)
		Fx.run(0.62, function(k)
			local up = sin(math.min(k / 0.92, 1) * math.pi * 0.62) * 6.5 * s
			local spin = Fx.smooth(k / 0.85) * math.pi * 2
			local grow = 1 + 0.42 * Fx.smooth((k - 0.45) / 0.55) + 0.05 * sin(k * 60) * k
			local w = sin(k * 44) * (1 - k * 0.5)
			local l = { Head = A(-0.5 * k + 0.2 * w, 0, 0.25 * w), Tail = A(0, w, 0), FL = A(-0.9 * k + 0.6 * w, 0, 0.5 * k), FR = A(-0.9 * k - 0.6 * w, 0, -0.5 * k), BL = A(0.9 * k - 0.6 * w, 0, 0.5 * k), BR = A(0.9 * k + 0.6 * w, 0, -0.5 * k) }
			for n, c in limb do l[n] = c:Lerp(l[n], math.min(k * 5, 1)) end
			put(b, items, root * CFrame.new(0, up, 0) * mid * A(-spin, 0, 0.12 * w) * mid:Inverse(), l, grow, function(i, cf)
				parts[i].Size, parts[i].CFrame = size[i] * grow, cf
				at[i] = cf
			end)
			flash.FillTransparency = 1 - 0.95 * clamp((k - 0.5) / 0.5, 0, 1)
		end)
		seen()
		local c = b.cf.Position + Vector3.new(0, 4.4 * s + 6 * s, 0)
		M.ring(b.cf.Position + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 226, 120), 34 * s)
		Fx.burst(c, Color3.fromRGB(255, 222, 90), 34, 34, 1.7)
		Fx.burst(c, Color3.new(1, 1, 1), 10, 14, 4.4, true)
		Fx.chips(c, PINK, 14, 46, 1)
		Fx.tween(flash, 0.16, { FillTransparency = 1 })
		-- the pieces fly apart, bounce once and shrink
		local v, spin, floor = {}, {}, b.cf.Position.Y + 0.7
		for i, cf in at do
			local d = cf.Position - c
			d = if d.Magnitude > 0.2 then d.Unit else Vector3.yAxis
			v[i] = Vector3.new(d.X * 24 + math.random(-9, 9), 16 + d.Y * 14 + math.random() * 12, d.Z * 24 + math.random(-9, 9))
			spin[i] = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16
		end
		local last = os.clock()
		Fx.run(0.95, function(k)
			local now = os.clock()
			local h = math.min(now - last, 0.05)
			last = now
			local small = math.max(1.3 * (1 - Fx.smooth((k - 0.45) / 0.55)), 0.02)
			for i, p in parts do
				v[i] -= Vector3.new(0, 78 * h, 0)
				local n = at[i].Position + v[i] * h
				if n.Y < floor and v[i].Y < 0 then
					n = Vector3.new(n.X, floor, n.Z)
					v[i] = Vector3.new(v[i].X * 0.6, -v[i].Y * 0.45, v[i].Z * 0.6)
				end
				at[i] = CFrame.new(n) * at[i].Rotation * A(spin[i].X * h, spin[i].Y * h, spin[i].Z * h)
				p.CFrame, p.Size = at[i], size[i] * small
			end
		end)
		box:Destroy()
	end)
end
-- crates, chests and coins: a short squeeze and a jump before they fall to pieces
function M.pop(b: any, seen: () -> ())
	local parts = b.parts
	b.parts = nil
	if not parts then return end
	local from, size = {}, {}
	for i, p in parts do from[i], size[i] = b.cf:ToObjectSpace(p.CFrame), p.Size; p.Parent = workspace.CurrentCamera end
	task.spawn(function()
		Fx.run(0.2, function(k)
			local y = if k < 0.45 then 1 - 0.3 * Fx.smooth(k / 0.45) else 0.7 + 0.65 * Fx.smooth((k - 0.45) / 0.55)
			local x = 1 + (1 - y) * 0.6
			for i, p in parts do
				local o = from[i]
				local w = Vector3.new(x, y, x)
				p.CFrame = b.cf * CFrame.new(o.Position * w) * o.Rotation
				p.Size = size[i] * (if abs(o.UpVector.Y) > 0.9 then w else Vector3.one)
			end
		end)
		seen()
		for _, p in parts do p:Destroy() end
	end)
end
return M
