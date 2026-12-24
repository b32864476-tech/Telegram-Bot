--!strict
-- A pet (or an egg) made of limbs that the animation code moves every frame.
local RS = game:GetService("ReplicatedStorage")
local Mesh, Spark = require(script.Parent.Mesh), require(script.Parent.Spark)
local Anim, Mut = require(script.Parent.Parent.Shared.Anim), require(script.Parent.Parent.Shared.Mutations)
local Limits: any = require(RS:WaitForChild("Data"):WaitForChild("Limits") :: ModuleScript) -- how far a limb may turn before it sinks into the body
local P = {}
P.__index = P
-- what comes out of a mutated pet: picture (Spark), size, speed, upward pull, seconds, how much it glows, share of the rate, colour (nil: both of the mutation)
local FX = {
	-- light splinters flash up on the skin itself
	glint = { { "p_shard", 0.75, 0.35, 0, 0.9, 0.35, 1, "white" }, { "p_gem", 0.4, 1.2, 0, 1.1, 0.35, 0.4 } }, ruby = { { "p_shard", 0.95, 0.35, 0, 0.9, 0.35, 1.2, "accent" }, { "p_gem", 0.5, 1.3, 0.6, 1.3, 0.35, 0.5 } },
	stud = { { "p_heart", 0.62, 1.4, 1.2, 1.3, 0.15, 0.6, "top" }, { "stud", 0.42, 2, -3, 1.1, 0.15, 0.5 } },
	bubble = { { "p_bubble", 0.62, 1, 2.6, 1.5, 0.25, 0.7 }, { "p_drop", 0.42, 0.8, -7, 0.9, 0.2, 0.4, "top" } },
	snow = { { "p_flake", 0.72, 1.2, -1.8, 1.8, 0.4, 0.8, "top" }, { "p_shard", 0.8, 0.35, 0, 0.9, 0.35, 0.5, "white" } }, ember = { { "p_flame", 0.7, 1.3, 4.5, 1.1, 0.5, 0.7 }, { "stud", 0.3, 2, 6, 1.2, 0.6, 0.5 } },
	bolt = { { "p_bolt", 0.85, 1.5, 0, 0.5, 0.6, 1 }, { "bolt", 2.4, 0, 0, 0.2, 1, 0.35, "top" } }, star = { { "p_star", 0.72, 1, 0.8, 1.8, 0.45, 0.8 }, { "stud", 0.28, 1.3, 0.4, 1.6, 0.5, 0.5, "accent" } },
	halo = { { "p_feather", 0.8, 1.2, -1.6, 2.1, 0.3, 0.5, "top" }, { "p_star", 0.55, 1.1, 2.4, 1.5, 0.5, 0.6, "low" } },
} :: { [string]: { { any } } }
local function seq(a: Color3, b: Color3): ColorSequence return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b) }) end
local function aura(on: BasePart, m: any, size: number)
	for _, f in FX[m.fx] do
		local s = Instance.new("ParticleEmitter")
		local own = if f[8] == "white" then m.top:Lerp(Color3.new(1, 1, 1), 0.7) elseif f[8] then m[f[8]] else nil
		s.Name, s.LightEmission, s.LightInfluence, s.Rate = f[1], f[6], 0, m.rate * f[7] * 2
		s.Color = if own then seq(own, own) elseif m.fx == "ember" then seq(m.accent, m.low) else seq(m.top, if m.fx == "star" then m.accent else m.low)
		s.Lifetime, s.Speed, s.Acceleration = NumberRange.new(f[5] * 0.7, f[5] * 1.2), NumberRange.new(f[3] * 0.4, f[3]), Vector3.new(0, f[4], 0)
		s.SpreadAngle = Vector2.new(180, 180)
		if f[1] == "p_flame" or f[1] == "p_drop" or f[1] == "p_heart" then s.Rotation = NumberRange.new(-14, 14) else s.Rotation, s.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60) end
		pcall(function() s.Shape, s.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume end)
		s.ZOffset = size * 0.3 -- the sparks come out of the whole body, not only of its hull: drawn in front of the fur, else it hides them
		local k = f[2] * math.clamp(size / 4, 0.75, 1.9) * (if f[1] == "bolt" then 1 else 0.64)
		s.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if f[1] == "bolt" then k else 0), NumberSequenceKeypoint.new(0.25, k), NumberSequenceKeypoint.new(0.7, k * 0.9), NumberSequenceKeypoint.new(1, 0) })
		local pic = Spark.get(f[1])
		if pic then (s :: any).TextureContent = pic end
		if Spark.sheets[f[1]] == 4 then
			pcall(function() s.FlipbookLayout, s.FlipbookMode, s.FlipbookFramerate, s.FlipbookStartRandom = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Random, NumberRange.new(20), true end)
		end
		s.Parent = on
	end
	if m.light > 0 then
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows, l.Parent = m.glow or m.top:Lerp(m.accent, 0.4), m.light * 0.22, 6 + size * 1.3, false, on -- weak: the lights of a whole team add up and bleach the colours
		-- a soft shine behind the body: it glows, but its colours stay readable
		local s = Instance.new("ParticleEmitter")
		s.Name, s.Color, s.LightEmission, s.LightInfluence, s.Rate, s.Lifetime, s.Speed = "Shine", seq(l.Color, l.Color), 1, 0, 2.5, NumberRange.new(1.4), NumberRange.new(0)
		s.LockedToPart, s.ZOffset, s.Rotation = true, -size * 0.35, NumberRange.new(0, 360)
		s.Size = NumberSequence.new(size * 1.5)
		local t = 1 - 0.1 * m.light
		s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, t), NumberSequenceKeypoint.new(1, 1) })
		local pic = Spark.get("halo")
		if pic then (s :: any).TextureContent = pic end
		s.Parent = on
	end
end
-- the particles and the light of a mutation for a body that is not a puppet (an enemy): an unseen shell as big as its whole model
function P.shell(m: any, look: any, scale: number, parent: Instance): BasePart
	local shell = Instance.new("Part")
	shell.Name, shell.Transparency, shell.Size = "Aura", 1, m.size * scale
	shell.Anchored, shell.CanCollide, shell.CanTouch, shell.CanQuery, shell.CastShadow, shell.Massless = true, false, false, false, false, true
	shell.Parent = parent
	aura(shell, look, (m.center.Y + m.size.Y / 2) * scale)
	for _, e in shell:GetChildren() do if e:IsA("ParticleEmitter") and e.Name ~= "Shine" then e.Rate *= 2.5 end end -- an enemy is much bigger than a pet
	return shell
end
local RAD = CFrame.fromOrientation

-- free inside the borders, softer and softer near them, never outside
local function soft(v: number, lo: number, hi: number): number
	local m = if v < 0 then lo else hi
	local a = math.abs(v)
	if a <= 0.6 * m then return v end
	return math.sign(v) * m * (0.6 + 0.4 * math.tanh((a / m - 0.6) / 0.4))
end
function P.new(folder: string, name: string, scale: number, parent: Instance, tier: number?, mut: string?): any
	local look = if folder == "Pets" then Mut.get(Mut.look(mut, tier)) else nil
	local m = Mesh.get(folder, if look then name .. "#" .. look.id else name)
	if not m then return nil end
	local self: any = setmetatable({ parts = {}, off = {}, limb = {}, size = {}, rows = m.rig or { { "B", "", 0, 0, 0 } }, kind = m.kind or "none", scale = scale, limits = if folder == "Pets" then Limits[name] else nil, wide = math.max(m.size.X, m.size.Z) * 0.45 * scale, height = (m.center.Y + m.size.Y / 2) * scale, model = m, tier = tier or 1, extra = {} }, P)
	local folderI = Instance.new("Folder")
	folderI.Name = name
	for _, it in m.items do
		local p = it.part:Clone()
		p.Size = it.part.Size * scale
		if look and (look.id == "Golden" or look.id == "Silver") and not it.neon then p.Reflectance = 0.12 end
		p.Parent = folderI
		table.insert(self.parts, p)
		table.insert(self.off, it.offset)
		table.insert(self.limb, it.limb or "B")
		table.insert(self.size, p.Size)
	end
	if look and self.parts[1] then
		-- an unseen shell as big as the whole pet gives the light and the particles: they come from everywhere, not from one limb
		local shell = Instance.new("Part")
		shell.Name, shell.Transparency, shell.Size = "Aura", 1, m.size * scale
		shell.Anchored, shell.CanCollide, shell.CanTouch, shell.CanQuery, shell.CastShadow, shell.Massless = true, false, false, false, false, true
		shell.Parent = folderI
		aura(shell, look, self.height)
		self.gear = { { part = shell, off = m.center, limb = "A", size = shell.Size } }
		local g = if look.chance > 0 and m.seat then Mesh.get("Props", "Gear" .. look.id) else nil
		if g then -- wings, halo, small things that fly around it
			local list = self.gear
			for _, it in g.items do
				local l = it.limb or ""
				if (string.sub(l, 1, 1) == "L" or string.sub(l, 1, 1) == "R") and not m.seat.free then continue end -- it has wings of its own
				local p = it.part:Clone()
				local grow = if string.sub(l, 1, 1) == "H" then m.seat.halo else m.seat.grow
				p.Size = it.part.Size * scale * grow
				p.Parent = folderI
				table.insert(list, { part = p, off = it.offset * grow, limb = l, size = p.Size })
			end
			self.seat, self.space = m.seat, look.id == "Galaxy"
			local top = if look.id == "Divine" then m.seat.top.Y + 0.35 * m.seat.halo elseif look.id == "Galaxy" then m.seat.top.Y + 0.55 * m.seat.halo else 0
			if m.seat.free and look.light > 0 and look.id ~= "Galaxy" then top = math.max(top, m.seat.at.Y + 1.02 * m.seat.grow) end
			self.tall = math.max(self.height, top * scale) -- with the tips of its wings
		end
	end
	if folder == "Pets" then self.span = P.reach(name, look and look.id) * 0.5 * scale end
	folderI.Parent = parent
	self.folder = folderI
	return self
end
-- an unseen point in the middle of the pet for its name and ribbon. It goes with the body but never turns with a limb: the first part of a model can be a wheel
function P.heart(self: any): BasePart
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.Size = "Heart", 1, Vector3.one * 0.2
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Parent = self.folder
	self.gear = self.gear or {}
	table.insert(self.gear, { part = p, off = Vector3.new(0, self.height * 0.5 / self.scale, 0), limb = "C", size = p.Size })
	return p
end
-- how wide and how high a pet is with everything its mutation adds, in the units of its model
function P.reach(id: string, mut: string?): (number, number)
	local look = Mut.get(mut)
	local m: any = Mesh.get("Pets", Mut.key(id, mut))
	if not m then return 4, 4 end
	local w, h, s = m.size.X, m.size.Y, m.seat
	if s and look and look.chance > 0 then
		if look.id == "Silver" or look.id == "Candy" or look.id == "Toxic" or look.id == "Galaxy" then w = math.max(w, 2 * s.wide + 0.3 * s.grow)
		elseif s.free then w, h = math.max(w, 2 * (s.at.X + 0.98 * s.grow)), math.max(h, s.at.Y + 0.95 * s.grow) end
		if look.id == "Divine" then h = math.max(h, s.top.Y + 0.35 * s.halo) elseif look.id == "Galaxy" then h = math.max(h, s.top.Y + 0.6 * s.halo) end
	end
	return w, h
end
-- fills the shared lists used by one BulkMoveTo call per frame
function P.pose(self: any, cf: CFrame, state: any, parts: { BasePart }, frames: { CFrame }, grow: number?)
	-- limbs follow the wanted pose with a small delay: no jerks when the action changes
	local old, dt = self.pose0, state.t - (self.t0 or -1e9)
	local beat, v = self.beat, state.speed or 0
	if not beat then beat = { state.t % 100 * 2.4, state.t % 100 * 8, state.t % 100 * 2.4 }; self.beat = beat end
	if dt > 0 and dt < 0.5 then beat[1] += dt * (2.4 + 4.5 * v); beat[2] += dt * (8 + 3 * v); beat[3] += dt * (2.4 + 5 * v) end
	state.beat = beat
	local pose, R = Anim.pose(self.kind, self.rows, state)
	self.t0 = state.t
	local k0 = if old and dt >= 0 and dt < 0.25 then 1 - math.exp(-dt * 17) else 1
	for l, p in pose do
		if string.sub(l, 1, 1) == "V" then continue end -- wheels turn freely
		local q = self.limits and self.limits[l]
		if q then p[1], p[2], p[3] = soft(p[1], q[1], q[2]), soft(p[2], q[3], q[4]), soft(p[3], q[5], q[6]) + q[7] end
		if k0 < 1 then
			local o = old[l]
			for i = 1, 6 do p[i] = o[i] + (p[i] - o[i]) * k0 end
		end
	end
	if k0 < 1 then for i = 1, 5 do R[i] = self.root0[i] + (R[i] - self.root0[i]) * k0 end end
	self.pose0, self.root0 = pose, R
	local k = self.scale * (grow or 1)
	local sy, sx = R[5], 1 - 0.5 * (R[5] - 1)
	local root = cf * CFrame.new(0, R[1] * k, 0) * RAD(R[2], R[3], R[4])
	local M: { [string]: CFrame } = {}
	for _, r in self.rows do -- parents always come before their children or are resolved here
		local function get(row: any): CFrame
			local done = M[row[1]]
			if done then return done end
			local up = root
			if row[2] ~= "" then
				for _, q in self.rows do
					if q[1] == row[2] then up = get(q) break end
				end
			end
			local p = pose[row[1]]
			local x, y, z = row[3] * k * sx, row[4] * k * sy, row[5] * k * sx
			local c = up * CFrame.new(x + p[4] * k, y + p[5] * k, z + p[6] * k) * RAD(p[1], p[2], p[3]) * CFrame.new(-x, -y, -z)
			M[row[1]] = c
			return c
		end
		get(r)
	end
	local squash = Vector3.new(sx, sy, sx) * k
	local resize = math.abs(sy - (self.lastSy or 1)) > 0.0015 or grow ~= self.lastGrow
	if resize then self.lastSy, self.lastGrow = sy, grow end
	for i, part in self.parts do
		if resize then part.Size = self.size[i] * Vector3.new(sx, sy, sx) * (grow or 1) end
		table.insert(parts, part)
		table.insert(frames, (M[self.limb[i]] or root) * CFrame.new(self.off[i] * squash))
	end
	if self.gear then
		local s, t = self.seat, state.t
		-- while the pet hits or cheers its arms reach further: what flies around it makes room
		local wild = math.max(if state.joy then math.sin(math.pi * math.clamp(state.joy, 0, 1)) else 0, if state.attack then math.sin(math.pi * math.clamp(state.attack, 0, 1)) else 0)
		local wide = if not s then 0 else s.wide + (0.75 * wild + 0.06 * math.clamp(state.speed or 0, 0, 1)) * s.grow
		local body = M.B or root
		local head = s and M[s.head] or body
		for _, g in self.gear do
			local l = string.sub(g.limb, 1, 1)
			local c: CFrame
			if l == "A" then
				c = body
			elseif l == "C" then
				c = CFrame.new(root.Position) * cf.Rotation
			elseif l == "H" then
				-- it floats: goes along with the head but never tips over with it and stays above whatever comes up
				local a, b = body * (s.top * k), head * (s.top * k)
				local p = a:Lerp(b, 0.5)
				local up = 0.05 * math.sin(t * 2) + (if self.space then 0.3 else 0.12) + 0.45 * wild
				c = CFrame.new(p.X, math.max(a.Y, b.Y) + up * s.halo * k, p.Z) * root.Rotation * (if self.space then CFrame.Angles(0.42, t * 0.9, 0) else CFrame.Angles(0.12, t * 0.5, 0))
			elseif l == "O" then
				local n = tonumber(string.sub(g.limb, 2, 2)) or 1
				local a = t * 1.15 + n * 2.094
				c = root * CFrame.new((s.center.X + math.cos(a) * wide) * k, (s.mid + 0.16 * math.sin(t * 1.9 + n * 2) * s.grow) * k, (s.center.Z + math.sin(a) * wide) * k) * (if self.space then CFrame.Angles(0, -a, if n == 1 then 0.45 else 0) else CFrame.Angles(0, -t * 1.6, 0.2))
			else -- the second pair hangs lower and follows a little later
				local side, second = if l == "R" then 1 else -1, #g.limb > 1
				local flap = 0.12 + 0.2 * math.sin(t * 3.1 + (state.seed or 0) - (if second then 0.7 else 0)) - (if second then 0.62 else 0)
				c = body * CFrame.new(Vector3.new(s.at.X * side, s.at.Y * sy - (if second then 0.1 * s.grow else 0), s.at.Z) * k) * CFrame.Angles(0, -0.5 * side, flap * side)
			end
			if resize then g.part.Size = g.size * (grow or 1) end
			table.insert(parts, g.part)
			table.insert(frames, c * CFrame.new(g.off * k))
		end
	end
end
function P.destroy(self: any)
	self.folder:Destroy()
	table.clear(self.parts)
end
return P
