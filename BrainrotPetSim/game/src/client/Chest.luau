--!strict
-- Opening of a chest: it trembles, hops, lands, the lid flies open, light shines out and coins jump like a fountain.
-- The model has two pieces (gen/props.py chest): Body and Lid, the lid turns around the hinge at the back.
local Fx, Mob = require(script.Parent.Fx), require(script.Parent.Mob)
local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, clamp, smooth = math.sin, math.clamp, Fx.smooth
local HINGE = V(0, 4.8, -3)
M.LID = 0.78 -- seconds until the lid is open: the reward waits for it
local GOLD, WHITE = Color3.fromRGB(255, 208, 60), Color3.new(1, 1, 1)

local function shape(size: Vector3, color: Color3, kind: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = size, color, Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if kind then p.Shape = kind end
	p.Parent = workspace.CurrentCamera
	return p
end
-- coins and gems that jump out of the chest, bounce on the ground and melt away
function M.fountain(at: Vector3, ground: number, n: number, gems: number, s: number)
	task.spawn(function()
		local list = {}
		for i = 1, if Fx.low then n // 3 else n do
			local gem = i <= gems
			local a = i * 2.4 + math.random()
			local out = (5 + math.random() * 9) * s
			local p = shape(if gem then V(1, 1, 1) * s else V(0.28, 1.35, 1.35) * s, if gem then (if i % 2 == 0 then Color3.fromRGB(255, 84, 190) else Color3.fromRGB(80, 214, 255)) else (if i % 3 == 0 then Color3.fromRGB(255, 228, 110) else Color3.fromRGB(255, 196, 36)), if gem then nil else Enum.PartType.Cylinder)
			p.Transparency = 1
			table.insert(list, { p = p, full = p.Size, wait = i / n * 0.55, at = at, v = V(math.cos(a) * out, (30 + math.random() * 16) * math.sqrt(s), math.sin(a) * out), spin = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22, rot = CFrame.identity })
		end
		local last, start = os.clock(), os.clock()
		Fx.run(2.3, function()
			local now = os.clock()
			local h, t = math.min(now - last, 0.05), now - start
			last = now
			for _, c in list do
				local age = t - c.wait
				if age < 0 then continue end
				c.v -= V(0, 78 * h, 0)
				c.at += c.v * h
				if c.at.Y < ground + 0.6 * s and c.v.Y < 0 then
					c.at = V(c.at.X, ground + 0.6 * s, c.at.Z)
					c.v = V(c.v.X * 0.55, -c.v.Y * 0.42, c.v.Z * 0.55)
					c.spin *= 0.6
				end
				c.rot *= A(c.spin.X * h, c.spin.Y * h, c.spin.Z * h)
				c.p.Transparency = 0
				c.p.Size = c.full * math.max(smooth(age * 9) * (1 - smooth((age - 1.25) / 0.4)), 0.03)
				c.p.CFrame = CF(c.at) * c.rot
			end
		end)
		for _, c in list do c.p:Destroy() end
	end)
end
-- rays that fan out of the open chest
local function rays(cf: CFrame, s: number, color: Color3, long: number)
	task.spawn(function()
		local list = {}
		for i = 1, if Fx.low then 4 else 9 do
			local p = shape(V(0.5, 1, 0.12), color:Lerp(WHITE, 0.3))
			p.Material, p.Transparency = Enum.Material.Neon, 1
			list[i] = p
		end
		Fx.run(long, function(k)
			local on = smooth(k * 6) * (1 - smooth((k - 0.6) / 0.4))
			for i, p in list do
				local lean = ((i - 0.5) / #list - 0.5) * 1.9 + 0.12 * sin(k * 9 + i)
				local tall = (9 + 3.5 * sin(i * 2.6)) * s * (0.3 + 0.7 * on)
				p.Size = V((0.55 + 0.3 * sin(i * 4)) * s * on + 0.05, tall, 0.1)
				p.CFrame = cf * CF(lean * 1.6 * s, 5 * s, (0.6 * sin(i * 1.7) - 0.4) * s) * A(0.18 * sin(i * 3), 0, -lean) * CF(0, tall / 2, 0)
				p.Transparency = 1 - 0.55 * on
			end
		end)
		for _, p in list do p:Destroy() end
	end)
end

-- parts: pieces of the model in the order of items. stay: the chest closes again, otherwise it vanishes.
-- alive: false as soon as the chest is gone; seen: called when the lid is open
function M.open(parts: { BasePart }, items: { any }, cf: CFrame, s: number, color: Color3, stay: boolean, loud: number, seen: () -> ())
	local full, off = {}, {}
	for i, p in parts do full[i], off[i] = (items[i].part :: BasePart).Size * s, items[i].offset * s end
	local hinge = HINGE * s
	-- up: height, lid: 0..1 open, y: squash, grow
	local function pose(up: number, tx: number, tz: number, turn: number, lid: number, y: number, grow: number)
		local w = V(1 + (1 - y) * 0.55, y, 1 + (1 - y) * 0.55) * grow
		local root = cf * CF(0, up * s, 0) * A(tx, turn, tz)
		local top = root * CF(hinge * w) * A(-lid * 2.05, 0, 0) * CF(-hinge * w)
		for i, p in parts do
			if not p.Parent then continue end
			p.Size, p.CFrame = full[i] * w, (if items[i].limb == "Lid" then top else root) * CF(off[i] * w)
		end
	end
	local base = cf.Position.Y
	Fx.sound("tick", 0.7, loud)
	-- something wants to get out
	Fx.run(0.42, function(k)
		local a = 0.35 + 0.65 * k
		pose(math.abs(sin(k * math.pi * 3)) * 0.55 * a, 0.05 * sin(k * 61) * a, 0.09 * sin(k * 47) * a, 0.05 * sin(k * 39) * a, 0.07 * math.abs(sin(k * 30)) * a, 1 - 0.07 * math.abs(sin(k * math.pi * 3 + 1.4)), 1)
	end)
	-- crouch and a high hop
	Fx.sound("jump", 0.9, loud * 0.8)
	Fx.run(0.3, function(k)
		local down = smooth(k / 0.25) * (1 - smooth((k - 0.25) / 0.15))
		local up = sin(clamp((k - 0.28) / 0.72, 0, 1) * math.pi)
		pose(up * 3.4, -0.1 * up, 0, 0, 0.12 * up, 1 - 0.3 * down + 0.14 * up, 1)
	end)
	-- it lands and the lid is thrown open
	Mob.ring(V(cf.Position.X, base + 0.3, cf.Position.Z), color:Lerp(WHITE, 0.35), 20 * s)
	Fx.burst(V(cf.Position.X, base + 0.6, cf.Position.Z), Color3.fromRGB(236, 230, 216), 8, 12, 2.4 * s, true)
	Fx.sound("smash", 1.3, loud * 0.7)
	Fx.sound("reveal", 1.1, loud)
	rays(cf, s, color, if stay then 2.2 else 1)
	seen()
	Fx.run(0.55, function(k)
		local lid = 1 - math.exp(-6.5 * k) * math.cos(15 * k)
		pose(0, 0, 0.025 * sin(k * 40) * (1 - k), 0, lid * smooth(k * 9), 1 - 0.32 * math.exp(-7 * k) * math.cos(21 * k), 1)
	end)
	if stay then
		Fx.run(1.7, function(k) pose(0, 0, 0, 0, 1 + 0.02 * sin(k * 22) * (1 - k), 1 + 0.025 * sin(k * 28) * (1 - k), 1) end)
		Fx.run(0.5, function(k) -- falls shut and bounces once
			local lid = if k < 0.6 then 1 - (k / 0.6) ^ 2.4 else 0.16 * sin((k - 0.6) / 0.4 * math.pi)
			pose(0, 0, 0, 0, lid, 1 - 0.1 * sin(clamp((k - 0.56) / 0.3, 0, 1) * math.pi), 1)
		end)
		Fx.sound("tick", 0.5, loud)
		pose(0, 0, 0, 0, 0, 1, 1)
	else
		Fx.run(0.34, function(k) -- a last little jump, it turns and shrinks to nothing
			local g = if k < 0.3 then 1 + 0.16 * smooth(k / 0.3) else 1.16 * (1 - smooth((k - 0.3) / 0.7))
			pose(2.2 * sin(k * math.pi * 0.7), 0, 0, 3.4 * k * k, 1 - 0.8 * k, 1, math.max(g, 0.03))
		end)
		Fx.burst(cf.Position + V(0, 3 * s, 0), color, 14, 16, 1.6)
		Fx.sound("pop", 1, loud)
		for _, p in parts do p:Destroy() end
	end
end
return M
