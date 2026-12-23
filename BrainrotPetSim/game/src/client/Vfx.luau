--!strict
-- Film effects made of the particle sheets of gen/vfx.py: rolling smoke with its own shadow, energy, pressed air, lightning, sparks.
local Fx = require(script.Parent.Fx)
local Debris = game:GetService("Debris")
local M = {}
local V, CF, A, R, C = Vector3.new, CFrame.new, CFrame.Angles, NumberRange.new, Color3.fromRGB
local K, S = NumberSequenceKeypoint.new, NumberSequence.new
local WHITE = Color3.new(1, 1, 1)
local pi = math.pi
local function seq(...: number): NumberSequence -- time, value, time, value ...
	local q, out = { ... }, {}
	for i = 1, #q, 2 do table.insert(out, K(q[i], q[i + 1])) end
	return S(out)
end
local function many(n: number): number return if Fx.low then math.ceil(n * 0.35) else n end
local function dye(a: Color3, b: Color3): ColorSequence return ColorSequence.new(a, b) end
local function spot(parent: Instance, cf: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parent
	a.WorldCFrame = cf
	return a
end
-- everything that blows up once. foot: on the ground, color: the light, power 0..1.5, up: with a column of smoke into the sky
-- wet: colour of the water if it stands in water: then no dust, a crown of spray
function M.blast(foot: Vector3, color: Color3, power: number, up: boolean, wet: Color3?)
	local box = Instance.new("Part")
	box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.Size, box.CFrame = "Blast", true, false, false, false, 1, Vector3.one, CF(foot)
	box.Parent = workspace.CurrentCamera
	Debris:AddItem(box, 6)
	local light, dust = color:Lerp(WHITE, 0.45), color:Lerp(C(244, 242, 248), 0.93)
	-- a wall of smoke rolls away over the ground
	for i = 1, 12 do
		local a = i / 12 * pi * 2
		local out = V(math.cos(a), 0.16, math.sin(a)).Unit
		if wet then
			local rim = spot(box, CF(foot + V(0, 0.4, 0) + out * 3) * CFrame.lookAt(Vector3.zero, V(out.X, 0, out.Z)) * A(-0.55, 0, 0))
			Fx.emitter(rim, { Pic = "drop", Color = dye(WHITE, wet:Lerp(WHITE, 0.45)), LightEmission = 0.2, LightInfluence = 0.5, Size = seq(0, 1.1 * power, 0.6, 0.9 * power, 1, 0.2), Transparency = seq(0, 0.05, 0.8, 0.2, 1, 1), Speed = R(20 * power, 52 * power), Drag = 0.6, Lifetime = R(0.6, 1.2), SpreadAngle = Vector2.new(20, 14), Acceleration = V(0, -90, 0), Rotation = R(-20, 20) }):Emit(many(9))
			continue
		end
		local at = spot(box, CFrame.lookAt(foot + V(0, 0.8, 0) + out * 1.5, foot + V(0, 0.8, 0) + out * 9) * A(-pi / 2, 0, 0))
		local e = Fx.emitter(at, { Pic = if i % 2 == 0 then "smoke" else "smoke2", Color = dye(dust:Lerp(light, 0.12), dust), LightEmission = 0.08, LightInfluence = 0.7, Size = seq(0, 2.4 * power, 0.25, 7 * power, 1, 12 * power), Transparency = seq(0, 0.1, 0.5, 0.25, 1, 1), Speed = R(26 * power, 64 * power), Drag = 3.4, Lifetime = R(1.1, 2.3), SpreadAngle = Vector2.new(16, 16), Acceleration = V(0, 3.5, 0), Rotation = R(0, 360), RotSpeed = R(-50, 50) })
		if not up then -- a landing is filmed from near: thin dust that is quickly gone, the player stays visible
			e.Size, e.Transparency, e.Lifetime = seq(0, 1.4 * power, 0.25, 4 * power, 1, 7 * power), seq(0, 0.35, 0.5, 0.6, 1, 1), R(0.6, 1.1)
		end
		e:Emit(many(if up then 7 else 3))
	end
	local top = spot(box, CF(foot + V(0, 0.6, 0)))
	if wet then -- nothing burns in water
	elseif up then
		Fx.emitter(top, { Pic = "smoke2", Color = dye(dust:Lerp(light, 0.2), dust), LightEmission = 0.15, LightInfluence = 0.6, Size = seq(0, 3, 0.3, 8, 1, 13), Transparency = seq(0, 0.1, 0.6, 0.35, 1, 1), Speed = R(30, 190), Drag = 3, Lifetime = R(1.2, 2.4), SpreadAngle = Vector2.new(7, 7), Rotation = R(0, 360), RotSpeed = R(-60, 60) }):Emit(many(40))
	else
		Fx.emitter(top, { Pic = "smoke", Color = dye(dust, dust), LightEmission = 0.12, LightInfluence = 0.6, Size = seq(0, 2, 0.3, 4, 1, 6), Transparency = seq(0, 0.45, 0.6, 0.65, 1, 1), Speed = R(14, 46), Drag = 3, Lifetime = R(0.6, 1.1), SpreadAngle = Vector2.new(50, 50), Rotation = R(0, 360), RotSpeed = R(-60, 60) }):Emit(many(8))
	end
	-- fronts of pressed air: two lie on the ground, one stands
	for i = 1, 2 do
		Fx.emitter(spot(box, CF(foot + V(0, 0.35 + 0.5 * i, 0))), { Pic = "shock", Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Color = ColorSequence.new(if i == 1 then WHITE else light), LightEmission = 0.9, Brightness = 2, Size = seq(0, 10 * power, 0.35, 66 * power / i, 1, 96 * power / i), Speed = R(0.05, 0.05), Lifetime = R(0.75 + 0.2 * i), SpreadAngle = Vector2.zero, Rotation = R(0, 360) }):Emit(1)
	end
	Fx.emitter(top, { Pic = "shock", Color = ColorSequence.new(light), LightEmission = 1, Size = seq(0, 6 * power, 1, 44 * power), Transparency = S(0.35, 0.7), Speed = R(0), Lifetime = R(0.5), Rotation = R(0, 360) }):Emit(1)
	Fx.emitter(top, { Pic = "flare", Color = dye(WHITE, light), LightEmission = 0.8, Brightness = 1, Size = seq(0, 10 * power, 0.2, 24 * power, 1, 0), Transparency = seq(0, 0.45, 0.4, 0.6, 1, 1), Speed = R(0), Lifetime = R(0.3), Rotation = R(0, 360), ZOffset = -4 }):Emit(1)
	Fx.emitter(top, { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = dye(WHITE, color), LightEmission = 1, Brightness = 3, Size = seq(0, 2.4, 0.4, 1.7, 1, 0), Squash = S(-0.8), Speed = R(40 * power, 120 * power), Drag = 2.4, Lifetime = R(0.35, 0.95), SpreadAngle = Vector2.new(82, 82), Acceleration = V(0, -70, 0) }):Emit(many(46))
	Fx.emitter(top, { Pic = "dot", Color = dye(light, color), LightEmission = 1, Brightness = 2.5, Size = seq(0, 0.7, 0.5, 0.45, 1, 0), Speed = R(6, 34), Drag = 1.6, Lifetime = R(1.2, 3), SpreadAngle = Vector2.new(75, 75), Acceleration = V(0, 3, 0) }):Emit(many(40))
end
-- the gathering of power around a body: set(low, load) 0..1 every frame, bolt(n) = lightning, puff() = smoke out of the cracks; the second function lets the last particles die
function M.charge(foot: Vector3, color: Color3, body: number): (any, () -> ())
	local box = Instance.new("Part")
	box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.Size, box.CFrame = "Charge", true, false, false, false, 1, V(3.4 * body, 0.4, 3.4 * body), CF(foot + V(0, 0.2, 0))
	box.Parent = workspace.CurrentCamera
	local wide = box:Clone()
	wide.Size, wide.Parent = V(30, 0.3, 30), box
	local light, dust = color:Lerp(WHITE, 0.5), color:Lerp(C(244, 242, 248), 0.93)
	local mid = spot(box, CF(foot + V(0, 3 * body, 0)))
	local bolt = Fx.emitter(mid, { Pic = "bolt", Color = dye(WHITE, light), LightEmission = 0.8, Brightness = 1.3, Size = seq(0, 3.6 * body, 1, 5.4 * body), Transparency = seq(0, 0.25, 0.6, 0.4, 1, 1), Speed = R(0), Lifetime = R(0.08, 0.17), Rotation = R(0, 360), ZOffset = -2.5 })
	local low_ = Fx.emitter(wide, { Pic = "bolt", Color = dye(WHITE, light), LightEmission = 0.8, Brightness = 1.3, Size = seq(0, 3, 1, 4.5), Transparency = seq(0, 0.2, 0.6, 0.4, 1, 1), Speed = R(0), Lifetime = R(0.1, 0.2), Rotation = R(60, 120), ZOffset = 1 })
	local smoke = Fx.emitter(wide, { Pic = "smoke", Color = dye(dust, dust), LightEmission = 0.12, LightInfluence = 0.7, Size = seq(0, 2, 0.3, 6, 1, 10), Transparency = seq(0, 0.5, 0.5, 0.65, 1, 1), Speed = R(6, 20), Drag = 2.5, Lifetime = R(0.8, 1.6), SpreadAngle = Vector2.new(20, 20), Rotation = R(0, 360), RotSpeed = R(-50, 50), ZOffset = -5 }) -- everything pale stays behind the player: nothing may wash him out
	local list: { { any } } = {
		-- tongues of energy all around, bright at the feet
		{ Fx.emitter(box, { Pic = "flame", Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Color = dye(light, color), LightEmission = 0.95, Brightness = 1.1, Size = seq(0, 6 * body, 0.4, 9 * body, 1, 10 * body), Transparency = seq(0, 0.9, 0.2, 0.78, 1, 1), Speed = R(9, 17), Lifetime = R(0.4, 0.7), SpreadAngle = Vector2.new(4, 4), ZOffset = -3 }), 16, 4 },
		{ Fx.emitter(box, { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = dye(WHITE, color), LightEmission = 1, Brightness = 1.4, Size = seq(0, 0, 0.3, 1.7, 1, 0), Speed = R(16, 46), Lifetime = R(0.4, 0.9), SpreadAngle = Vector2.new(4, 4), Acceleration = V(0, 22, 0) }), 16, 40 },
		{ Fx.emitter(mid, { Pic = "flare", Color = dye(light, color), LightEmission = 1, Brightness = 0.8, Size = seq(0, 9 * body, 0.5, 11 * body, 1, 9 * body), Transparency = seq(0, 1, 0.5, 0.86, 1, 1), Speed = R(0), Lifetime = R(0.5), Rotation = R(0, 360), RotSpeed = R(-30, 30), ZOffset = -4 }), 4, 1 },
		-- air is pulled in over the ground and turns up around the body
		{ Fx.emitter(mid, { Pic = "wind", Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Color = dye(WHITE, light), LightEmission = 0.8, Size = seq(0, 15 * body, 1, 5 * body), Transparency = seq(0, 1, 0.3, 0.6, 1, 1), Speed = R(2, 9), SpreadAngle = Vector2.new(9, 9), Lifetime = R(0.45, 0.8), Rotation = R(0, 360), RotSpeed = R(320, 560), ZOffset = -3 }), 7, 4 },
		{ Fx.emitter(wide, { Pic = "smoke2", Color = dye(dust, dust), LightEmission = 0.1, LightInfluence = 0.7, Size = seq(0, 2.5, 0.4, 7, 1, 10), Transparency = seq(0, 0.92, 0.3, 0.78, 1, 1), Speed = R(1, 4), Lifetime = R(0.9, 1.7), SpreadAngle = Vector2.new(30, 30), Acceleration = V(0, 5, 0), Rotation = R(0, 360), RotSpeed = R(-50, 50), ZOffset = -5 }), 12, 0 },
		{ Fx.emitter(wide, { Pic = "dot", Color = dye(light, color), LightEmission = 1, Brightness = 2.5, Size = seq(0, 0, 0.2, 0.5, 1, 0), Speed = R(2, 9), Lifetime = R(1, 2), SpreadAngle = Vector2.new(10, 10), Acceleration = V(0, 5, 0) }), 18, 26 },
	}
	local k = if Fx.low then 0.35 else 1
	local me = {}
	function me.set(low: number, load: number)
		for _, q in list do q[1].Rate = (q[2] * low + q[3] * load * low) * k end
	end
	function me.bolt(n: number)
		bolt:Emit(math.ceil(n * 2))
		low_:Emit(many(math.ceil(n * 3)))
	end
	function me.puff() smoke:Emit(many(12)) end
	return me, function()
		for _, q in list do q[1].Rate = 0 end
		Debris:AddItem(box, 2)
	end
end
-- torn air behind a body that shoots away: smooth ribbons, a tail of smoke and sparks. returns stop()
function M.wake(root: BasePart, color: Color3, body: number): (() -> (), (Vector3, number) -> ())
	local own: { Instance } = {}
	local light = color:Lerp(WHITE, 0.55)
	-- wind of a cartoon: strokes of a brush with sharp ends and gaps between them. They stay where the body passed, grow thin and are gone
	local cuts: { { p: BasePart, at: Vector3, t: number, s: number, full: Vector3, lean: number } } = {}
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Gusts", workspace.CurrentCamera
	table.insert(own, folder)
	local Mesh = require(script.Parent.Mesh)
	local kinds = {}
	for _, x in { "GustA", "GustB", "GustC" } do
		local m = Mesh.get("Props", x)
		if m then table.insert(kinds, m.items[1].part) end
	end
	for i = 1, if #kinds > 0 then many(45) else 0 do
		local q = kinds[i % #kinds + 1]:Clone() :: BasePart
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
		q.Material, q.Transparency, q.Parent = Enum.Material.Neon, 1, folder
		cuts[i] = { p = q, at = root.Position, t = -9, s = 1, full = q.Size, lean = 0 }
	end
	local nextCut, n = root.Position.Y + 8, 0
	local function tear(p: Vector3)
		if #cuts == 0 then return end
		local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
		while nextCut < p.Y - 4 * body do
			n += 1
			local q = cuts[(n - 1) % #cuts + 1]
			local side = n % 5
			local a = n * 2.4
			local r = if side == 0 then 0.3 else 1.5 + 1.3 * (n * 0.618 % 1)
			q.at, q.t = V(p.X + math.cos(a) * r * body, nextCut, p.Z + math.sin(a) * r * body), now
			q.s = (if side == 0 then 2.5 else 1.3 + 0.9 * (n * 0.382 % 1)) * body
			q.lean = 0.05 * math.sin(n * 7.3)
			q.p.Color = if n % 3 == 1 then color:Lerp(WHITE, 0.35) elseif n % 3 == 2 then light else WHITE
			nextCut += (if side == 4 then 15 else 6) * body -- a few strokes together, then nothing for a while
		end
		for _, q in cuts do
			local k = (now - q.t) / 0.5
			if k >= 1 then q.p.Transparency = 1 continue end
			local w, l = q.s * (1 - k) ^ 0.8, q.s * (1 - 0.35 * k)
			q.p.Size = V(math.max(q.full.X * w, 0.05), q.full.Y * l, 0.06)
			local at = q.at + V(0, 9 * k, 0)
			q.p.CFrame = CFrame.lookAt(at, V(eye.X, at.Y, eye.Z + 0.01)) * A(0, 0, q.lean)
			q.p.Transparency = 0.06 + 0.8 * k ^ 3
		end
	end
	local at = Instance.new("Attachment")
	at.Position, at.Parent = V(0, -2.4 * body, 0), root
	table.insert(own, at)
	-- the body is faster than the frames: smoke is born along the whole way of the last moment
	local way = Instance.new("Part")
	way.Name, way.Anchored, way.CanCollide, way.CanQuery, way.CanTouch, way.Transparency, way.Size, way.CFrame = "Way", true, false, false, false, 1, V(1.4, 4, 1.4) * body, root.CFrame
	way.Parent = workspace.CurrentCamera
	table.insert(own, way)
	local smoke = Fx.emitter(way, { Pic = "smoke", Color = dye(WHITE, C(240, 240, 248)), LightEmission = 0.2, LightInfluence = 0.5, Size = seq(0, 4, 1, 17), Transparency = seq(0, 0.15, 0.5, 0.4, 1, 1), Speed = R(1, 9), Lifetime = R(0.6, 1.3), SpreadAngle = Vector2.new(180, 180), Rotation = R(0, 360), RotSpeed = R(-60, 60) })
	local sparks = Fx.emitter(at, { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = dye(WHITE, color), LightEmission = 1, Brightness = 3, Size = seq(0, 2.6, 1, 0), Speed = R(-60, -20), Lifetime = R(0.25, 0.6), SpreadAngle = Vector2.new(24, 24) })
	smoke.Rate, sparks.Rate = many(330), many(90)
	return function()
		smoke.Rate, sparks.Rate = 0, 0
		task.delay(1.4, function() for _, x in own do x:Destroy() end end)
	end, function(p, long)
		way.Size = V(1.4 * body, long, 1.4 * body)
		way.CFrame = CF(p - V(0, 2 * body + long / 2, 0))
		tear(p)
	end
end
-- lines of speed around the camera: set(where the camera is, strength 0..1), stop()
function M.speed(): ((CFrame, number) -> (), () -> ())
	local box = Instance.new("Part")
	box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.Size = "Speed", true, false, false, false, 1, V(46, 2, 46)
	box.Parent = workspace.CurrentCamera
	local e = Fx.emitter(box, { Pic = "streak", EmissionDirection = Enum.NormalId.Bottom, Orientation = Enum.ParticleOrientation.VelocityParallel, LockedToPart = true, LightEmission = 1, Color = ColorSequence.new(WHITE), Size = seq(0, 7, 1, 7), Squash = S(-1.4), Transparency = S(0.55), Speed = R(240, 340), Lifetime = R(0.3, 0.42), SpreadAngle = Vector2.zero })
	return function(cf, k)
		box.CFrame = cf * CF(0, 46, 0)
		e.Rate = many(150) * k
	end, function() box:Destroy() end
end
-- light that wells up out of an open chest: a soft glow, long thin rays and gold dust. cf: the opening, long: seconds
function M.treasure(cf: CFrame, color: Color3, s: number, long: number)
	local box = Instance.new("Part")
	box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.CFrame = "Treasure", true, false, false, false, 1, cf
	box.Size = V(5.5, 0.4, 3.4) * s
	box.Parent = workspace.CurrentCamera
	Debris:AddItem(box, long + 3)
	local light = color:Lerp(WHITE, 0.5)
	local mid = spot(box, cf)
	Fx.emitter(mid, { Pic = "flare", Color = dye(WHITE, light), LightEmission = 1, Brightness = 2.5, Size = seq(0, 4 * s, 0.2, 19 * s, 1, 0), Speed = R(0), Lifetime = R(0.45), Rotation = R(0, 360), ZOffset = 2 }):Emit(2)
	Fx.emitter(mid, { Pic = "shock", Color = ColorSequence.new(light), LightEmission = 1, Size = seq(0, 3 * s, 1, 20 * s), Transparency = S(0.45, 1), Speed = R(0), Lifetime = R(0.5), Rotation = R(0, 360) }):Emit(1)
	local on = {
		Fx.emitter(mid, { Pic = "dot", Color = ColorSequence.new(light), LightEmission = 1, Brightness = 1.6, Rate = 9, Size = seq(0, 5 * s, 0.4, 9 * s, 1, 6 * s), Transparency = seq(0, 1, 0.3, 0.45, 1, 1), Speed = R(1, 3), Lifetime = R(0.5, 0.8), Rotation = R(0, 360) }),
		Fx.emitter(mid, { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = dye(WHITE, light), LightEmission = 1, Brightness = 2, Rate = many(34), Size = seq(0, 2 * s, 0.3, 5.5 * s, 1, 4 * s), Squash = S(-1.6), Transparency = seq(0, 1, 0.2, 0.35, 1, 1), Speed = R(9 * s, 24 * s), Drag = 1.6, Lifetime = R(0.35, 0.8), SpreadAngle = Vector2.new(48, 34) }),
		Fx.emitter(box, { Pic = "dot", Color = dye(WHITE, color), LightEmission = 1, Brightness = 2.5, Rate = many(60), Size = seq(0, 0.2 * s, 0.2, 0.6 * s, 1, 0), Speed = R(5 * s, 17 * s), Drag = 1.1, Lifetime = R(0.7, 1.7), SpreadAngle = Vector2.new(34, 34), Acceleration = V(0, 2, 0) }),
	}
	task.delay(long, function() for _, e in on do if e.Parent then e.Enabled = false end end end)
end
-- a ring of torn air that hangs where the body has broken through
function M.ring(at: Vector3, color: Color3, size: number)
	local a = Instance.new("Attachment")
	a.Parent = workspace.Terrain
	a.WorldPosition = at
	Fx.emitter(a, { Pic = "shock", Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Color = dye(WHITE, color), LightEmission = 1, Brightness = 2, Size = seq(0, size * 0.25, 1, size), Speed = R(0.05), Lifetime = R(0.7), SpreadAngle = Vector2.zero, Rotation = R(0, 360) }):Emit(2)
	Debris:AddItem(a, 1.2)
end
return M
