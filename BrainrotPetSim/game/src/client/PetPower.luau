--!strict
-- Special attacks of Legendary and Secret pets against a boss. The server says who and when (Config.Special) and counts the damage;
-- here it is only shown. Every pet has an attack of its own that fits to it (ULT). x = a pet of Pets.team; x.power has its body while
-- it lasts: lift (studs from its place), pitch, spin, attack. b.react moves the boss that is hit (see Mob.pose).
local Shared = script.Parent.Parent.Shared
local Config, L = require(Shared.Config), require(Shared.Logic)
local Fx, Vfx, Mob, Pets, Mesh = require(script.Parent.Fx), require(script.Parent.Vfx), require(script.Parent.Mob), require(script.Parent.Pets), require(script.Parent.Mesh)
local Debris = game:GetService("Debris")
local M = {}
local V, CF, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, smooth, clamp, abs = math.sin, math.cos, math.pi, Fx.smooth, math.clamp, math.abs
local WHITE, DARK, GOLD = Color3.new(1, 1, 1), C(43, 48, 60), C(255, 196, 40)
local FLAT = V(1, 0, 1)

-- pet = { attack, its name over the head, colours }
local ULT: { [string]: { any } } = {
	VolpinoLampadino = { "Bolt", "LAMP STORM!", C(255, 225, 60) },
	SqualoOmbrellone = { "Spout", "SHARK TWISTER!", C(52, 150, 235), C(150, 226, 255) },
	GufoRadiolufo = { "Sound", "NIGHT RADIO!", C(57, 230, 130), C(122, 96, 200) },
	LeonePizzaione = { "Disc", "PIZZA SLICER!", C(255, 196, 60), pizza = true },
	TitanoStuddone = { "Hammer", "BLOCK HAMMER!", C(255, 214, 46) },
	PolpoDiscolpo = { "Disco", "DISCO FEVER!", C(255, 79, 196) },
	CoccodrilloCassillo = { "Coins", "JACKPOT RAIN!", C(255, 196, 40) },
	PavoneSpettrone = { "Sound", "BASS DROP!", C(40, 200, 180), C(40, 100, 220) },
	TigreTeletrasportigre = { "Slash", "PORTAL STRIKES!", C(79, 227, 255), C(255, 122, 26) },
	BalenaBuconera = { "Hole", "BLACK HOLE!", C(150, 80, 255), C(255, 79, 196) },
	YetiFrullatini = { "Spout", "ICE BLENDER!", C(190, 236, 255), C(255, 255, 255), ice = true },
	GolemGhiacciolem = { "Spikes", "ICE FANGS!", C(120, 214, 255), C(214, 246, 255) },
	SoldatoSchiaccianoci = { "Cannon", "FIRE AT WILL!", C(255, 170, 50) },
	BalenaBufalena = { "Roll", "GIANT SNOWBALL!", C(196, 236, 255) },
	MammutoNucleuto = { "Sun", "ATOM CRUSH!", C(57, 230, 140), C(150, 255, 190), atom = true },
	CapraInfernacapra = { "Geyser", "LAVA SOUP!", C(255, 106, 20) },
	IenaMotosiena = { "Disc", "MEGA SAW!", C(255, 138, 42) },
	GolemCatenolem = { "Chains", "LAVA CHAINS!", C(255, 90, 20) },
	FeniceFiammice = { "Comet", "FIRE DIVE!", C(255, 120, 26), C(255, 210, 60) },
	CerberoTrombonero = { "Trumpets", "TRUMPETS OF DOOM!", C(255, 60, 36), C(255, 180, 40) },
	UnicornoGelatorno = { "Rainbow", "RAINBOW SMASH!", C(255, 120, 210) },
	PavoneAngelone = { "Halos", "HOLY HALOS!", C(255, 222, 70) },
	LeoneSoleone = { "Sun", "FALLING SUN!", C(255, 176, 30), C(255, 224, 90) },
	FeniceDorice = { "Comet", "GOLDEN DIVE!", C(255, 200, 50), C(255, 155, 224), gold = true },
	SerafinoOrologino = { "Clock", "TIME IS UP!", C(255, 206, 80), C(80, 240, 180) },
}
type Attack = any -- { x, b, p, s, color, c2, o, hit, v, mine, junk, airs, start, mid(), me(), feet(), floor() }

-- ---------- pieces ----------
local function seq(...: number): NumberSequence
	local q, out = { ... }, {}
	for i = 1, #q, 2 do table.insert(out, NumberSequenceKeypoint.new(q[i], q[i + 1])) end
	return NumberSequence.new(out)
end
local function own(a: Attack, p: BasePart): BasePart
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame = true, false, false, false, false, CF(0, -500, 0)
	p.Parent = workspace.CurrentCamera
	table.insert(a.junk, p)
	return p
end
local function cube(a: Attack, color: Color3): BasePart -- with studs
	return own(a, Fx.cube(color))
end
local function ball(a: Attack, color: Color3, studs: number): BasePart return own(a, Mesh.ball(color, studs) or Instance.new("Part") :: BasePart) end
-- light has studs too: beams, lightning, lava. tall: how many studs lie along a bar
local function glow(a: Attack, color: Color3, shape: Enum.PartType?, tall: number?): BasePart
	if shape == Enum.PartType.Block then return cube(a, color) end
	if shape == Enum.PartType.Cylinder then return own(a, Mesh.rod(color, tall or 1) or Instance.new("Part") :: BasePart) end
	return ball(a, color, 4)
end
local function hoop(a: Attack, color: Color3, inner: number?): BasePart return own(a, Mesh.hoop(color, inner or 0.39, 0.5, 0.1, 16, if inner and inner < 0.2 then 3 else 1) or Instance.new("Part") :: BasePart) end
local function put(p: BasePart, cf: CFrame, size: Vector3)
	p.Size, p.CFrame = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05)), cf
end
local function one(s: number): Vector3 return V(s, s, s) end
-- a stream of particles at a point that can be moved: returns the attachment and its emitters
local function air(a: Attack, list: { any }): (Attachment, { ParticleEmitter })
	local at, out = Instance.new("Attachment"), {}
	at.Parent = workspace.Terrain
	at.WorldPosition = a.feet()
	for i, o in list do
		o.Rate = (o.Rate or 20) * (if Fx.low then 0.35 else 1)
		out[i] = Fx.emitter(at, o)
	end
	table.insert(a.airs, at)
	return at, out
end
local R = NumberRange.new
local function fire(color: Color3, size: number, rate: number): any
	return { Pic = "flame", Color = ColorSequence.new(color:Lerp(WHITE, 0.35), color), LightEmission = 0.7, Brightness = 1.4, Rate = rate, Size = seq(0, size * 0.6, 0.4, size, 1, size * 0.3), Transparency = seq(0, 0.25, 0.6, 0.45, 1, 1), Speed = R(2, 7), Lifetime = R(0.35, 0.65), SpreadAngle = Vector2.new(180, 180), Rotation = R(0, 360) }
end
local function sparks(color: Color3, size: number, rate: number, speed: number): any
	return { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(WHITE, color), LightEmission = 0.9, Brightness = 1.6, Rate = rate, Size = seq(0, size, 1, 0), Speed = R(speed * 0.5, speed), Lifetime = R(0.25, 0.6), SpreadAngle = Vector2.new(180, 180), Drag = 1.5 }
end
local LONG = { wind = 1.6, hum = 1.6, tear = 1.1, rumble = 1.6, sparkle = 1.6, firepass = 1.6, bell = 2.5 } :: { [string]: number } -- long recordings fade away
local function say(a: Attack, name: string, pitch: number, volume: number)
	local s = Fx.sound(name, pitch, volume * a.v)
	local long = LONG[name]
	if s and long then
		task.delay(long, function() Fx.tween(s, 0.5, { Volume = 0 }); task.wait(0.55); s:Stop() end)
	end
end

-- ---------- time ----------
-- runs f(0..1, seconds) from one second of the attack to another; false = the boss or the pet is gone
local function phase(a: Attack, from: number, to: number, f: (number, number) -> ()): boolean
	while true do
		if not a.b.alive or not a.b.parts or not a.x.rig.folder.Parent then return false end
		local t = os.clock() - a.start
		f(clamp((t - from) / (to - from), 0, 1), t)
		if t >= to then return true end
		game:GetService("RunService").RenderStepped:Wait()
	end
end
-- a small blow on the way to the big one
local function jab(a: Attack, at: Vector3, color: Color3?, pic: string?)
	a.b.hurt = 0.7
	Fx.burst(at, color or a.color, 8, 26, 1.7, pic)
	Mob.hurtVoice(a.b)
	if a.mine then Fx.shake(0.16) end
end
-- the moment that counts: the damage of the server comes now
local function strike(a: Attack, power: number, at: Vector3?)
	local p, floor = at or a.mid(), a.floor()
	a.b.hurt = 1.6
	Fx.burst(p, a.color, math.floor(26 * power), 38, 2.4 * power)
	Fx.burst(p, a.c2, math.floor(12 * power), 30, 1.6 * power, "star")
	Fx.chips(p, Color3.fromHex(a.b.foe.chip), math.floor(9 * power), 46, 1.7)
	Vfx.blast(floor, a.color, 0.55 * power, false)
	Mob.ring(floor + V(0, 0.4, 0), a.color, 60 * power)
	Mob.grunt(a.b, 1.2)
	if a.mine then Fx.shake(0.65 * power) end
end
-- how the boss takes it: f(pose, seconds since the start)
local function react(a: Attack, f: ((any, number) -> ())?)
	a.b.react = f
	a.b.reactAt = a.start -- its seconds count from the start of the attack
	a.reacted = f
end
local function shiver(a: Attack, w: number)
	react(a, function(c, t) c.roll += 0.07 * w * sin(t * 43); c.nod += 0.05 * w * sin(t * 37); c.hz += 0.25 * w * sin(t * 31); c.hx -= 0.2 * w; c.wing += 0.5 * w; c.fl -= 0.2 * w * sin(t * 29); c.fr += 0.2 * w * sin(t * 29) end)
end
local function floating(a: Attack, k: number, t: number, high: number) a.p.lift = V(0, high * smooth(k) + 0.35 * sin(t * 6), 0) end
-- crouch, then a jump; for the start of nearly every attack
local function windup(a: Attack, to: number): boolean
	local set, stop = Vfx.charge(a.feet(), a.color, clamp(a.x.rig.wide * 0.32, 0.8, 1.7))
	say(a, "rise", 1.5, 0.5)
	local ok = phase(a, 0, to, function(k, t)
		set.set(0.6 * smooth(k * 3), 0.8 * k)
		a.p.lift = V(0.1 * k * sin(t * 61), -0.5 * sin(k * pi), 0.1 * k * cos(t * 53))
		a.p.pitch = 0.24 * smooth(k)
	end)
	stop()
	return ok
end
local function away(a: Attack): Vector3 -- from the boss to the pet
	local d = (a.feet() - a.floor()) * FLAT
	return if d.Magnitude > 0.5 then d.Unit else V(0, 0, 1)
end

local DO: { [string]: (Attack) -> boolean } = {}
-- a twister of studded rings: water with spray or ice. It walks over the boss and turns it around, the pet rides on top
function DO.Spout(a: Attack): boolean
	local n, H, ice = if Fx.low then 7 else 13, a.hit, a.o.ice
	local rings, bits = {}, {}
	for i = 1, n do rings[i] = hoop(a, if i % 2 == 0 then a.color else a.c2); rings[i].Transparency = if ice then 0.08 else 0.12 end
	for i = 1, if Fx.low then 5 else 14 do bits[i] = cube(a, if i % 2 == 0 then a.color else a.c2); bits[i].Transparency = if ice then 0.1 else 0.25 end
	local spray = air(a, { { Pic = if ice then "glint" else "drop", Color = ColorSequence.new(WHITE, a.color), LightEmission = 0.3, Rate = 90, Size = seq(0, 1.7, 1, 0.3), Transparency = seq(0, 0.1, 1, 0.8), Speed = R(22, 44), SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, -60, 0), Lifetime = R(0.5, 1) },
		{ Pic = "wind", Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Color = ColorSequence.new(WHITE), LightEmission = 0.4, Rate = 14, Size = seq(0, 12, 1, 30), Transparency = seq(0, 1, 0.3, 0.55, 1, 1), Speed = R(10, 26), SpreadAngle = Vector2.new(4, 4), Lifetime = R(0.5, 0.9), RotSpeed = R(500, 800) } })
	say(a, if ice then "ice" else "splash", 0.7, 1); say(a, "tear", 1.5, 0.25)
	local home, last = a.feet(), 0
	local function draw(at: Vector3, big: number, t: number, clear: number?)
		for i, q in rings do
			local h = (i - 1) / (n - 1)
			local w = t * 13 - i * 0.7
			local sway = (0.4 + 2.2 * h) * big
			local r = (3 + 11 * h ^ 1.2) * big
			put(q, CF(at + V(cos(t * 4 + h * 5) * sway, (0.8 + 33 * h) * big, sin(t * 4 + h * 5) * sway)) * A(0.09 * sin(t * 7 + i), w, 0.09 * cos(t * 6 + i)), V(r * 2, 2.9 * big, r * 2))
			if clear then q.Transparency = clear end
		end
		for i, q in bits do
			local h = (i * 0.37 + t * 0.7) % 1
			local r, w = (4 + 11 * h) * big, t * 11 + i * 2.3
			put(q, CF(at + V(cos(w) * r, (1 + 33 * h) * big, sin(w) * r)) * A(t * 7 + i, t * 5, i), one((0.9 + i % 3 * 0.5) * big * math.min(h * 6, (1 - h) * 5, 1)))
			if clear then q.Transparency = clear end
		end
		spray.WorldPosition = at + V(0, 2, 0)
	end
	local function ride(at: Vector3, big: number, t: number)
		a.p.lift, a.p.spin, a.p.pitch = at + V(cos(t * 4 + 5) * 2, 34 * big, sin(t * 4 + 5) * 2) - a.x.pos, t * 12, -0.15
	end
	if not phase(a, 0, H * 0.32, function(k, t) local big = 0.55 * smooth(k); draw(home, big, t); ride(home, big, t) end) then return false end
	say(a, "whoosh", 0.6, 1); say(a, "wind", 1.3, 0.35)
	react(a, function(c, t) local w = smooth((t - H * 0.42) / 0.4); c.turn += 7 * (t - H * 0.42) * w; c.y += 2.4 * w; c.roll += 0.16 * sin(t * 9) * w; c.fl -= 1 * w; c.fr -= 0.7 * w; c.bl += 0.8 * w; c.br += 1 * w; c.hx -= 0.4 * w; c.wing += 0.9 * w end)
	if not phase(a, H * 0.32, H, function(k, t)
		local go = smooth(k * 2.2)
		local at = home:Lerp(a.floor(), go) + away(a):Cross(Vector3.yAxis) * 7 * sin(go * pi)
		local big = 0.55 + 0.75 * smooth(k * 1.6)
		draw(at, big, t); ride(at, big, t)
		if go > 0.8 and t - last > 0.2 then last = t; jab(a, a.mid() + V(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6)), a.c2, if ice then "stud" else "drop"); say(a, if ice then "ice" else "splash", 1.2 + 0.3 * k, 0.35) end
	end) then return false end
	strike(a, 1.1)
	say(a, if ice then "ice" else "splash", 0.6, 1.4); say(a, "boom", 1.1, 0.8)
	Fx.burst(a.mid(), a.c2, 40, 50, 2.4, if ice then "stud" else "drop")
	local at = a.floor()
	return phase(a, H, H + 0.5, function(k, t) draw(at, 1.3 + 1.1 * smooth(k), t, 0.25 + 0.75 * k); a.p.spin = t * 12 * (1 - k) end)
end
-- a dark cloud gathers over the boss, lightning strikes it again and again
local function lightning(a: Attack, from: Vector3, to: Vector3, wide: number, color: Color3)
	local p, n = from, 9
	local list = {}
	for i = 1, n do
		local q = from:Lerp(to, i / n) + (if i < n then V(math.random(-30, 30) / 10, 0, math.random(-30, 30) / 10) else Vector3.zero)
		local s = glow(a, if i % 3 == 0 then WHITE else color, Enum.PartType.Block)
		put(s, CFrame.lookAt((p + q) / 2, q), V(wide, wide, (q - p).Magnitude + wide * 0.6))
		table.insert(list, s)
		if i % 4 == 2 then
			local f = glow(a, color, Enum.PartType.Block)
			local e = q + V(math.random(-60, 60) / 10, -5, math.random(-60, 60) / 10)
			put(f, CFrame.lookAt((q + e) / 2, e), V(wide * 0.5, wide * 0.5, (e - q).Magnitude))
			table.insert(list, f)
		end
		p = q
	end
	task.spawn(function()
		Fx.run(0.24, function(k) for i, s in list do s.Transparency = if (k * 9 + i * 0.3) % 1 < 0.25 then 0.85 else 0.1 + 0.9 * k * k end end)
		for _, s in list do s:Destroy() end
	end)
end
function DO.Bolt(a: Attack): boolean
	local H, last, n = a.hit, 0, 0
	local puffs = {}
	for i = 1, if Fx.low then 7 else 15 do puffs[i] = ball(a, if i % 2 == 0 then C(128, 134, 164) else C(98, 104, 136), 5) end
	local lamp = glow(a, a.color)
	local fog = air(a, { { Pic = "smoke2", Color = ColorSequence.new(C(96, 102, 134), C(70, 74, 104)), Rate = 26, LightEmission = 0.05, LightInfluence = 0.5, Size = seq(0, 7, 1, 17), Transparency = seq(0, 1, 0.25, 0.25, 1, 1), Speed = R(3, 9), SpreadAngle = Vector2.new(180, 25), Lifetime = R(0.8, 1.3), Rotation = R(0, 360), RotSpeed = R(-40, 40) } })
	say(a, "thunder", 1.3, 0.5); say(a, "zap2", 0.8, 0.5)
	local function sky(): Vector3 return a.floor() + V(0, 17 * a.s, 0) end
	shiver(a, 0.4)
	if not phase(a, 0, H, function(k, t)
		floating(a, k * 3, t, 7)
		a.p.pitch, a.p.spin = -0.2, 0.25 * sin(t * 5)
		fog.WorldPosition = sky()
		put(lamp, CF(a.me() + V(0, a.x.rig.height * 0.75, 0)), one((1 + 1.6 * abs(sin(t * 14))) * smooth(k * 4)))
		for i, q in puffs do
			local w = i * 2.4 + t * 0.9
			local r = (2 + (i * 0.618 % 1) * 13) * (2.2 - 1.2 * smooth(k * 2.6))
			local s = (6.5 + i % 4 * 1.7) * smooth(k * 3.2 - i * 0.03)
			put(q, CF(sky() + V(cos(w) * r, sin(i * 1.7 + t * 2) * 1.6, sin(w) * r)) * A(0, i, 0), V(s * 1.35, s * 0.85, s * 1.35))
		end
		if k > 0.32 and k < 0.94 and t - last > 0.2 then
			last = t; n += 1
			local to = a.mid() + V(math.random(-5, 5), 3, math.random(-5, 5))
			lightning(a, sky(), to, 0.9, a.color)
			lightning(a, a.me() + V(0, 2, 0), sky(), 0.55, a.color)
			say(a, "zap", 1 + 0.08 * (n % 4), 0.55); jab(a, to)
		end
	end) then return false end
	for i = -1, 1 do lightning(a, sky() + V(i * 5, 0, 0), a.floor() + V(i * 4, 1, i * 3), 2.1, a.color) end
	strike(a, 1.15)
	say(a, "thunder", 1.1, 1.2); say(a, "boom", 1, 0.9); say(a, "zap", 0.6, 0.9)
	return phase(a, H, H + 0.5, function(k) for i, q in puffs do q.Transparency = k; q.CFrame += V(0, 0.05, 0) end; lamp.Transparency = 0.2 + 0.8 * k; a.p.pitch = 0 end)
end
-- the music takes shape: rings of sound and notes, louder with every beat
function DO.Sound(a: Attack): boolean
	local H, beats = a.hit, 6
	local waves, notes = {}, {}
	for i = 1, beats do waves[i] = hoop(a, if i % 2 == 0 then a.color else a.c2, 0.43) end
	for i = 1, if Fx.low then 3 else 6 do
		local col = if i % 2 == 0 then a.color:Lerp(WHITE, 0.25) else a.c2:Lerp(WHITE, 0.25)
		notes[i] = { ball(a, col, 2), cube(a, col), cube(a, col) }
	end
	if not windup(a, H * 0.22) then return false end
	local first, gap = H * 0.22, (H * 0.78 - 0.34) / (beats - 1)
	local done = 0
	shiver(a, 0.5)
	if not phase(a, first, H, function(_, t)
		local beat = ((t - first) / gap) % 1
		a.p.lift = V(0, 5 * smooth((t - first) * 3) + 1.6 * abs(sin((t - first) / gap * pi)), 0)
		a.p.pitch, a.p.spin = 0.3 * (1 - beat) - 0.12, 0.35 * sin((t - first) / gap * pi)
		local me, to = a.me(), a.mid()
		local face = CFrame.lookAt(me, to)
		for i, q in waves do
			local k = clamp((t - first - (i - 1) * gap) / 0.34, 0, 1)
			if k > 0 and k < 1 then
				local r = (2 + 9 * k) * (0.8 + 0.12 * i)
				put(q, CF(me:Lerp(to, k)) * face.Rotation * A(pi / 2, k * 3, 0), V(r * 2, 1.1, r * 2))
			else put(q, CF(0, -500, 0), one(0.05)) end
			if k >= 1 and done < i then
				done = i
				if i < beats then jab(a, to); say(a, "thump", 0.5 + 0.05 * i, 1.4); say(a, "chime", 0.7 + 0.12 * i, 0.5) end
				Vfx.ring(to, a.color, 22 + 4 * i)
			end
		end
		for i, q in notes do
			local k = ((t - first) * 1.1 + i / #notes) % 1
			local at = me:Lerp(to, k) + V(0, 4 * sin(k * pi) + sin(t * 8 + i), 0) + face.RightVector * 6 * sin(k * pi) * (if i % 2 == 0 then 1 else -1)
			local s = 1.7 * math.min(k * 6, (1 - k) * 6, 1)
			local cf = CF(at) * CFrame.lookAt(Vector3.zero, (workspace.CurrentCamera.CFrame.Position - at) * FLAT + V(0.01, 0, 0)).Rotation * A(0, 0, 0.25 * sin(t * 9 + i))
			put(q[1], cf, V(1.3, 1, 1) * s); put(q[2], cf * CF(0.55 * s, 1.4 * s, 0), V(0.25, 2.8, 0.25) * s); put(q[3], cf * CF(1 * s, 2.6 * s, 0), V(1, 0.5, 0.25) * s)
		end
	end) then return false end
	strike(a, 1.1)
	say(a, "boom", 0.7, 1.1); say(a, "sonic", 1.3, 0.6); say(a, "smash", 0.7, 0.7)
	for i = 0, 2 do task.delay(i * 0.09, Vfx.ring, a.mid() + V(0, i * 3, 0), if i % 2 == 0 then a.color else a.c2, 60) end
	local seen = H
	return phase(a, H, H + 0.3, function(k, t) local less = 0.9 ^ ((t - seen) * 60); seen = t; for _, q in notes do for _, p in q do p.Size *= less end end; a.p.pitch = -0.1 * (1 - k) end)
end
-- something round and sharp is thrown like a disc, flies around the boss and cuts right through: a pizza or a saw
function DO.Disc(a: Attack): boolean
	local H, pizza = a.hit, a.o.pizza
	local bits = {} -- part, place, size (for the radius 1)
	local function add(p: BasePart, cf: CFrame, s: Vector3) table.insert(bits, { p, cf, s }) end
	if pizza then
		add(hoop(a, C(196, 122, 52), 0.38), CF(), V(2, 0.3, 2)); add(hoop(a, C(255, 200, 74), 0.02), CF(), V(1.7, 0.2, 1.7))
		for i = 1, 8 do local w = i * 2.4; local r = 0.22 + 0.5 * (i * 0.618 % 1); add(hoop(a, C(206, 48, 40), 0.02), CF(cos(w) * r, 0.02, sin(w) * r), V(0.3, 0.24, 0.3)) end
		for i = 1, 6 do local w = i * 2.4 + 1; add(cube(a, C(70, 160, 60)), CF(cos(w) * 0.45, 0.1, sin(w) * 0.45) * A(0, i, 0), V(0.16, 0.08, 0.09)) end
	else
		add(hoop(a, C(176, 184, 200), 0.1), CF(), V(1.76, 0.16, 1.76)); add(hoop(a, a.color, 0.02), CF(), V(0.7, 0.3, 0.7))
		for i = 1, 14 do local w = i / 14 * 2 * pi; add(cube(a, if i % 2 == 0 then C(230, 234, 242) else C(214, 59, 47)), CF(cos(w) * 0.92, 0, sin(w) * 0.92) * A(0, -w + 0.5, 0), V(0.3, 0.13, 0.24)) end
	end
	local function draw(cf: CFrame, r: number) for _, q in bits do put(q[1], cf * CF(q[2].Position * r) * q[2].Rotation, q[3] * r) end end
	local trail = air(a, { sparks(a.color, 1.6, 90, 30), if pizza then { Pic = "ember", Color = ColorSequence.new(C(255, 210, 90)), Rate = 40, Size = seq(0, 1, 1, 0), Speed = R(4, 12), SpreadAngle = Vector2.new(180, 180), Lifetime = R(0.4, 0.8) } else fire(a.color, 3, 30) })
	local out, last = away(a), 0
	say(a, if pizza then "rise" else "tear", 1.4, if pizza then 0.6 else 0.4); say(a, "whoosh", 1, 0.6)
	local function over(t: number): CFrame return CF(a.me() + V(0, a.x.rig.height * 0.7 + 5, 0)) * A(0.3 * sin(t * 9), t * 14, 0.3 * cos(t * 9)) end
	-- juggles it over the head while it grows
	if not phase(a, 0, H * 0.34, function(k, t)
		a.p.lift, a.p.spin = V(0, 3 * smooth(k), 0) + out * 6 * smooth(k), smooth(k) * pi * 4
		draw(over(t), 6.4 * smooth(k)); trail.WorldPosition = over(t).Position; draw(over(t), 8.5 * smooth(k * 1.6))
	end) then return false end
	local from = over(H * 0.34).Position
	local w0 = math.atan2(out.Z, out.X)
	say(a, "whoosh", 0.7, 1)
	shiver(a, 0.7)
	-- twice around, closer and closer
	if not phase(a, H * 0.34, H * 0.8, function(k, t)
		local w, r = w0 + k * 4 * pi, 21 - 5 * k
		local at = a.mid() + V(cos(w) * r, 5 * sin(k * 9), sin(w) * r)
		at = from:Lerp(at, smooth(k * 5))
		draw(CF(at) * A(0.75 * sin(w), 0, -0.75 * cos(w)) * A(0, t * 15, 0), 8.5); trail.WorldPosition = at
		a.p.lift, a.p.spin, a.p.pitch = V(0, 3, 0) + out * 6, 0.3 * sin(t * 8), -0.12
		if t - last > 0.19 then last = t; jab(a, a.mid():Lerp(at, 0.55), nil, if pizza then "drop" else nil); say(a, "whoosh", 1.2 + 0.3 * k, 0.6); if not pizza then say(a, "zap2", 1.6, 0.3) end end
	end) then return false end
	-- up and straight down through the middle
	local top = a.mid() + V(0, 26, 0)
	local was = bits[1][1].Position
	if not phase(a, H * 0.8, H, function(k, t)
		local at = if k < 0.5 then was:Lerp(top, smooth(k * 2)) else top:Lerp(a.floor() + V(0, 5, 0), ((k - 0.5) * 2) ^ 2)
		draw(CFrame.lookAt(at, at + out) * A(0, 0, pi / 2 * smooth(k * 3)) * A(0, t * 20, 0), 8.5 + 3 * k); trail.WorldPosition = at
	end) then return false end
	strike(a, 1.1)
	say(a, "smash", 0.8, 1); say(a, "boom", 1.1, 0.8); say(a, "stones", 1.2, 0.5)
	-- it falls into pieces
	local v = {}
	for i, q in bits do v[i] = { q[1].CFrame, V(math.random(-24, 24), math.random(18, 40), math.random(-24, 24)), q[1].Size } end
	return phase(a, H, H + 0.6, function(k)
		local t = k * 0.6
		for i, q in bits do put(q[1], v[i][1] * A(k * 6, k * 4, i) + v[i][2] * t - V(0, 60 * t * t, 0), v[i][3] * (1 - k * k)) end
	end)
end
-- Titano: blocks fly together from the ground to a giant hammer, a big swing, a crater
function DO.Hammer(a: Attack): boolean
	local H, U = a.hit, 3.6
	local COLOR = { C(226, 52, 44), C(40, 122, 232), C(255, 206, 40), C(46, 176, 70) }
	local list = {}
	for x = -2, 2 do for y = -1, 1 do for z = -1, 1 do -- the head, hollow
		if abs(x) == 2 or abs(y) + abs(z) > 0 then
			if Fx.low and (x + y + z) % 2 == 0 and abs(x) < 2 then continue end
			table.insert(list, { cube(a, if abs(x) == 2 then COLOR[3] else COLOR[(x + y * 2 + z * 3 + 12) % 4 + 1]), V(x, y + 8, z) * U })
		end
	end end end
	for i = 0, 6 do table.insert(list, { cube(a, if i % 2 == 0 then C(120, 78, 44) else C(154, 104, 60)), V(0, i, 0) * U }) end
	local out, floor = away(a), a.floor()
	local side = out:Cross(Vector3.yAxis)
	local spot = floor + out * 27 -- where its handle ends
	local home = {}
	for i, q in list do local w = i * 2.4; home[i] = floor + out * 27 + V(cos(w), 0, sin(w)) * (8 + i % 7 * 2.6) - V(0, 3, 0) end
	local function grip(lean: number): CFrame return CFrame.fromMatrix(spot + V(0, 3, 0), side, Vector3.yAxis) * A(lean, 0, 0) * A(0, pi / 2, 0) end
	-- a positive lean must fall onto the boss
	local sign = if (grip(0.5) * V(0, 8, 0) - spot):Dot(-out) > 0 then 1 else -1
	local dust = air(a, { sparks(a.color, 1.8, 60, 26) })
	say(a, "rumble", 1, 0.9); say(a, "rise", 0.9, 0.7)
	local clicks = 0
	if not phase(a, 0, H * 0.55, function(k, t)
		a.p.lift = (spot - a.x.pos) * FLAT * smooth(k * 2) + V(0, 9 * smooth(k * 2), 0)
		a.p.spin, a.p.pitch = smooth(k) * pi * 2, -0.3 * smooth(k * 2)
		local cf = grip(-0.35 * sign * smooth((k - 0.5) * 2))
		local set = 0
		for i, q in list do
			local e = smooth((k * 1.35 - i / #list * 0.55) / 0.6)
			local goal = cf * CF(q[2])
			local w = (1 - e) * 5
			local at = home[i]:Lerp(goal.Position, e) + V(sin(w + i) * 9, 0, cos(w + i) * 9) * sin(e * pi)
			put(q[1], CF(at) * goal.Rotation * A(w, w * 1.3, 0), one(U * (0.35 + 0.65 * e)))
			if e >= 1 then set += 1 end
		end
		if set >= clicks + 6 then clicks = set; say(a, "pop", 0.8 + 0.5 * set / #list, 0.8) end -- block after block snaps in
		dust.WorldPosition = cf * V(0, 8 * U, 0)
	end) then return false end
	say(a, "crit", 0.7, 0.8)
	react(a, function(c, t) local w = smooth((t - H * 0.5) * 4) * (1 - smooth((t - H) * 1.4)); c.y -= 1.5 * w; c.hx -= 0.6 * w; c.nod -= 0.1 * w; c.roll += 0.03 * sin(t * 40) * w; if t > H then c.y -= 1.6 * w; c.hx += 1.3 * w end end) -- it looks up and ducks
	local swung = false
	if not phase(a, H * 0.55, H, function(k, t)
		local back, fall = smooth(k / 0.62), clamp((k - 0.62) / 0.38, 0, 1)
		if fall > 0 and not swung then swung = true; say(a, "whoosh", 0.45, 1.3); say(a, "pass", 1.2, 0.9) end
		local lean = (-0.35 - 0.55 * back + (0.9 + 1.18) * fall ^ 2.4) * sign
		local cf = grip(lean + 0.012 * sin(t * 50) * back * (1 - fall))
		for _, q in list do put(q[1], cf * CF(q[2]), one(U)) end
		dust.WorldPosition = cf * V(0, 8 * U, 0)
		a.p.lift = (spot - a.x.pos) * FLAT + V(0, 9 + 3 * back - 6 * fall, 0)
		a.p.pitch, a.p.spin, a.p.attack = 0.5 * back - 1.1 * fall, 0, if fall > 0 then 0.3 + 0.16 * fall else nil
	end) then return false end
	strike(a, 1.8)
	say(a, "boom", 0.65, 1.3); say(a, "smash", 0.6, 1); say(a, "stones", 0.8, 1); say(a, "thunder", 1.2, 0.6)
	if a.mine then Fx.shake(1.3) end
	local v = {}
	for i, q in list do local o = q[1].Position - a.mid(); v[i] = { q[1].CFrame, V(o.X * 2 + math.random(-16, 16), math.random(20, 52), o.Z * 2 + math.random(-16, 16)) } end
	return phase(a, H, H + 0.85, function(k)
		local t = math.max(k * 0.85 - 0.1, 0)
		for i, q in list do put(q[1], v[i][1] * A(t * 5, t * 4, 0) + v[i][2] * t - V(0, 55 * t * t, 0), one(U * (1 - smooth((k - 0.4) / 0.6)))) end
	end)
end
-- a mirror ball comes down, beams of light in all colours turn, and the boss has to dance
function DO.Disco(a: Attack): boolean
	local H, last, n = a.hit, 0, if Fx.low then 4 else 8
	local LIGHT = { C(255, 70, 190), C(70, 220, 255), C(255, 225, 60), C(120, 90, 255), C(80, 240, 130) }
	local mirror, rope, beams, spots = ball(a, C(206, 214, 232), 5), cube(a, DARK), {}, {}
	for i = 1, n do
		beams[i], spots[i] = glow(a, LIGHT[i % 5 + 1], Enum.PartType.Cylinder, 14), glow(a, LIGHT[i % 5 + 1], Enum.PartType.Cylinder)
		beams[i].Transparency, spots[i].Transparency = 0.5, 0.35
	end
	say(a, "chime", 1.3, 0.9); say(a, "sparkle", 1.2, 0.3)
	react(a, function(c, t) -- dances on the beat
		local w, q = smooth((t - 0.35) * 4), t * 9.5
		c.roll += 0.2 * sin(q) * w; c.turn += 0.55 * sin(q / 2) * w; c.y += 1.3 * abs(sin(q)) * w; c.hz += 0.4 * sin(q) * w; c.hx -= 0.25 * w
		c.fl -= 0.9 * math.max(sin(q), 0) * w; c.fr -= 0.9 * math.max(-sin(q), 0) * w; c.tail += 0.5 * sin(q) * w; c.wing += 0.8 * abs(sin(q)) * w
	end)
	local function draw(t: number, k: number, join: number)
		local top = a.floor() + V(0, 16.5 * a.s + 30 * (1 - smooth(k * 3.4)), 0)
		put(mirror, CF(top) * A(0, t * 3, 0), one(10)); put(rope, CF(top + V(0, 20, 0)), V(0.5, 30, 0.5))
		for i = 1, n do
			local w, r = t * (if i % 2 == 0 then 2.6 else -2.1) + i / n * 2 * pi, (13 + 6 * sin(t * 3 + i)) * (1 - join)
			local to = a.floor() + V(cos(w) * r, 0.25, sin(w) * r)
			local wide = (1.6 + 2.6 * join) * smooth(k * 4 - 0.6)
			put(beams[i], CFrame.lookAt((top + to) / 2, to) * A(0, pi / 2, 0), V((top - to).Magnitude, wide, wide))
			put(spots[i], CF(to) * A(0, 0, pi / 2), V(0.2, wide * 4, wide * 4))
		end
	end
	if not phase(a, 0, H, function(k, t)
		draw(t, k, smooth((k - 0.8) / 0.2))
		a.p.lift = V(0, 5 + 1.4 * abs(sin(t * 9.5)), 0) * smooth(k * 4); a.p.spin = t * 5; a.p.pitch = 0.2 * sin(t * 9.5)
		if k > 0.25 and t - last > 0.33 then last = t; say(a, "thump", 0.75, 1.3); say(a, "chime", 0.9 + 0.25 * (math.floor(t / 0.33) % 4), 0.5); jab(a, a.mid() + V(math.random(-6, 6), 4, math.random(-6, 6)), LIGHT[math.random(5)], "star") end
	end) then return false end
	strike(a, 1.1)
	for i = 1, 5 do Fx.burst(a.mid() + V(0, i * 2, 0), LIGHT[i], 12, 44, 1.8, if i % 2 == 0 then "star" else "stud") end
	say(a, "boom", 1.1, 0.9); say(a, "smash", 1.3, 0.8); say(a, "crit", 1, 0.8)
	return phase(a, H, H + 0.45, function(k, t)
		mirror.Size, mirror.Transparency, rope.Transparency = one(10 + 6 * k), k, k
		for i, q in beams do q.Transparency, spots[i].Transparency = 0.5 + 0.5 * k, 0.35 + 0.65 * k end
	end)
end
-- the cash register opens: coins shoot up like a fountain and hail on the boss, the last one is a giant
function DO.Coins(a: Attack): boolean
	local H, n = a.hit, if Fx.low then 12 else 34
	local list = {}
	for i = 1, n do local p = Fx.loot(false, 3, i); table.insert(a.junk, p); p.CFrame = CF(0, -500, 0); list[i] = { p = p } end
	local big = Fx.loot(false, 15, 1); table.insert(a.junk, big); big.CFrame = CF(0, -500, 0)
	say(a, "buy", 1, 1); say(a, "rise", 1.6, 0.4)
	shiver(a, 0.5)
	local first, fly = H * 0.12, H * 0.42
	local step = (H * 0.8 - first - fly) / n
	if not phase(a, 0, H, function(k, t)
		a.p.lift = V(0, 1.2 * abs(sin(t * 13)), 0); a.p.pitch = -0.35; a.p.spin = 0.12 * sin(t * 26)
		for i, q in list do
			local e = (t - first - (i - 1) * step) / fly
			if e <= 0 or q.done then continue end
			if not q.from then
				q.from, q.off = a.me(), V(math.random(-90, 90) / 10, math.random(-20, 60) / 10, math.random(-90, 90) / 10)
				if i % 3 == 0 then say(a, "coin", 0.9 + 0.5 * i / n, 0.8) end
			end
			if e >= 1 then
				q.done, q.p.Transparency = true, 1
				if i % 3 == 0 then jab(a, q.p.Position, GOLD); say(a, "hit", 1.4, 0.5) end
			else
				q.p.CFrame = CF((q.from :: Vector3):Lerp(a.mid() + q.off, e) + V(0, 100 * e * (1 - e), 0)) * A(t * 9 + i, t * 13, i)
			end
		end
		local e = clamp((k - 0.68) / 0.32, 0, 1)
		if e > 0 then
			if not a.fell then a.fell = true; say(a, "pass", 1.3, 0.9) end
			big.CFrame = CF(a.floor() + V(0, 12 * a.s + 62 * (1 - e * e), 0)) * A(0, e * 9, 0) * A(0, 0, pi / 2)
		end
	end) then return false end
	strike(a, 1.15)
	Fx.burst(a.mid(), GOLD, 40, 46, 2, "stud")
	say(a, "bat2", 0.8, 0.9); say(a, "boom", 1.1, 0.8); say(a, "coin", 0.6, 1); say(a, "smash", 1.2, 0.6)
	local at = big.CFrame
	react(a, function(c, t) local w = 1 - smooth((t - H) / 0.7); c.y -= 2.2 * w; c.hx += 0.7 * w; c.hz += 0.5 * sin(t * 14) * w end) -- flattened by it
	return phase(a, H, H + 0.6, function(k) big.CFrame = CF(at.Position + away(a) * 22 * k + V(0, 34 * k - 60 * k * k, 0)) * at.Rotation * A(k * 8, 0, 0); big.Transparency = smooth((k - 0.6) / 0.4) end)
end
-- the tiger jumps into a portal and comes out of another one, again and again, every time with a cut
function DO.Slash(a: Attack): boolean
	local H, n = a.hit, 6
	local first = H * 0.2
	local long = (H - first) / n
	local gates = {}
	for i = 1, 2 do gates[i] = { hoop(a, a.color, 0.4), glow(a, a.color:Lerp(DARK, 0.35), Enum.PartType.Cylinder), at = CF(), born = -9 }; gates[i][2].Transparency = 0.35 end
	local function gate(i: number, at: Vector3, to: Vector3, t: number) gates[i].at, gates[i].born = CFrame.lookAt(at, to), t end
	local function draw(t: number)
		for _, g in gates do
			local e = t - g.born
			local s = if e < 0 or e > 0.5 then 0 else math.min(e / 0.09, 1, (0.5 - e) / 0.14)
			put(g[1], g.at * A(pi / 2, 0, 0) * A(0, t * 9, 0), V(15, 1.6, 15) * s); put(g[2], g.at * A(0, pi / 2, 0), V(0.3, 12, 12) * s)
		end
	end
	local function cut(p: Vector3, q: Vector3, col: Color3)
		local c = glow(a, col, Enum.PartType.Block)
		local mid, d = (p + q) / 2, (q - p).Magnitude
		put(c, CFrame.lookAt(mid, q), V(0.7, 2.4, d))
		task.spawn(Fx.run, 0.3, function(k: number) if c.Parent then put(c, CFrame.lookAt(mid, q), V(0.5 * (1 - k), 2 * (1 - k), d * (1 + 0.25 * k))); c.Transparency = 0.1 + 0.9 * k end end)
	end
	local tail = air(a, { sparks(a.color, 1.7, 110, 16), sparks(a.c2, 1.4, 60, 12) })
	say(a, "zap2", 0.8, 0.8); say(a, "rise", 1.7, 0.4)
	local home = a.x.pos
	gate(1, home + V(0, 14, 0), home, 0)
	if not phase(a, 0, first, function(k, t) draw(t); a.p.lift = V(0, 13 * k * k, 0); a.p.spin = k * 9; a.p.pitch = 0.6 * k; tail.WorldPosition = a.me() end) then return false end
	shiver(a, 0.6)
	local now, from, to = 0, Vector3.zero, Vector3.zero
	if not phase(a, first, H, function(_, t)
		local i = math.min(math.floor((t - first) / long) + 1, n)
		local k = clamp((t - first - (i - 1) * long) / long, 0, 1)
		if i ~= now then
			now = i
			local w = i * 2.4
			local d = if i == n then V(0.12, 1, 0.12).Unit else V(cos(w), 0.35 * sin(i * 2), sin(w)).Unit
			from, to = a.mid() + d * 23, a.mid() - d * (if i == n then 9 else 23)
			gate(1, from, a.mid(), t); if i < n then gate(2, to, a.mid(), t + long * 0.35) end
			say(a, "zap", 1.3 + 0.06 * i, 0.5); say(a, "whoosh", 1.3, 0.7)
		end
		local e = smooth(k)
		local at = from:Lerp(to, e)
		a.p.lift = at - a.x.pos - V(0, a.x.rig.height / 2, 0)
		local look = CFrame.lookAt(from, to)
		a.p.face = math.atan2(-look.LookVector.X, -look.LookVector.Z) - a.x.yaw
		a.p.spin, a.p.pitch, a.p.attack = a.p.face, look.LookVector.Y * 0.9, 0.36
		tail.WorldPosition = at
		if k > 0.5 and a.cuts ~= i and i < n then a.cuts = i; cut(from, to, if i % 2 == 0 then a.color else a.c2); jab(a, a.mid(), if i % 2 == 0 then a.color else a.c2); say(a, "crit", 1.2, 0.5) end
		draw(t)
	end) then return false end
	for i = 0, 2 do local w = i * pi / 3; local d = V(cos(w), 0.4, sin(w)) * 20; cut(a.mid() - d, a.mid() + d, if i % 2 == 0 then a.color else a.c2) end
	strike(a, 1.15)
	say(a, "smash", 1, 0.9); say(a, "boom", 1.2, 0.8); say(a, "zap", 0.7, 0.9)
	return phase(a, H, H + 0.4, function(_, t) draw(t) end)
end
-- a black hole over the boss: everything is pulled in, the boss is stretched upwards; it collapses and bursts
function DO.Hole(a: Attack): boolean
	local H, last = a.hit, 0
	local heart, rings, bits = ball(a, C(14, 8, 24), 4), {}, {}
	local rim = glow(a, a.color)
	rim.Transparency = 0.86
	for i = 1, 4 do rings[i] = hoop(a, if i % 2 == 0 then a.color else a.c2, 0.42) end
	for i = 1, if Fx.low then 12 else 34 do bits[i] = cube(a, if i % 3 == 0 then a.c2 elseif i % 3 == 1 then a.color else C(70, 52, 120)) end
	local pull = air(a, { { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Shape = Enum.ParticleEmitterShape.Sphere, Color = ColorSequence.new(a.c2, a.color), LightEmission = 0.9, Brightness = 1.5, Rate = 70, Size = seq(0, 0, 0.3, 2.6, 1, 0.4), Speed = R(-46, -30), Lifetime = R(0.5, 0.7), SpreadAngle = Vector2.new(180, 180) } })
	local set, stop = Fx.loop("hum")
	say(a, "sonic", 0.6, 0.7); say(a, "rise", 0.7, 0.9)
	react(a, function(c, t) local w = smooth((t - H * 0.25) / (H * 0.6)) * (1 - smooth((t - H) * 3)); c.y += (6.5 + 0.4 * sin(t * 30)) * w; c.nod -= 0.5 * w; c.roll += 0.2 * sin(t * 6) * w; c.turn += 1.2 * sin(t * 2.2) * w; c.hx -= 0.6 * w; c.fl += (0.9 + 0.4 * sin(t * 15)) * w; c.fr += (0.9 - 0.4 * sin(t * 15)) * w; c.bl += (0.8 + 0.4 * sin(t * 13)) * w; c.br += (0.8 - 0.4 * sin(t * 13)) * w; c.tail += 0.8 * w; c.wing += w end)
	local function sky(): Vector3 return a.floor() + V(0, 17.5 * a.s, 0) end
	local function draw(t: number, s: number)
		local at = sky()
		put(heart, CF(at) * A(t, t * 2, 0), one(15 * s * (1 + 0.03 * sin(t * 40)))); put(rim, CF(at), one(17 * s))
		for i, q in rings do
			local r = (10.5 + i * 4.2) * s
			put(q, CF(at) * A(0.42 + 0.06 * sin(t * 3 + i), 0, 0.2 * i - 0.4) * A(0, t * (9 - i * 1.4), 0), V(r * 2, 0.9 * s, r * 2))
		end
		pull.WorldPosition = at
	end
	local ok = phase(a, 0, H * 0.88, function(k, t)
		set(0.5 * a.v * k, 0.8 + 0.7 * k)
		draw(t, smooth(k * 2.2) * (0.75 + 0.35 * k))
		floating(a, k * 2, t, 12); a.p.spin = t * 3; a.p.pitch = 0.3
		for i, q in bits do -- stones rise from the ground and spiral into it
			local e = (t * 0.75 + i * 0.618) % 1
			local w, r = i * 2.4 + e * 7, 30 * (1 - e) ^ 1.2
			local at = a.floor():Lerp(sky(), e ^ 1.4)
			put(q, CF(at + V(cos(w) * r, 0.5, sin(w) * r)) * A(t * 4 + i, t * 3, i), one((1.1 + i % 4 * 0.6) * math.min(e * 5, 1) * (1 - e) ^ 0.5 * smooth(k * 3)))
		end
		if k > 0.35 and t - last > 0.25 then last = t; jab(a, a.mid(), a.c2); Vfx.ring(sky(), a.color, 40 - 20 * k); say(a, "zap2", 0.6 + 0.6 * k, 0.4) end
	end)
	stop(0.2)
	if not ok then return false end
	for _, q in bits do q.Transparency = 1 end
	-- silence, it becomes tiny, then everything bursts out
	if not phase(a, H * 0.88, H, function(k, t) draw(t, 1.1 * (1 - smooth(k)) + 0.03) end) then return false end
	strike(a, 1.8)
	Fx.burst(sky(), a.c2, 50, 70, 3); Fx.burst(sky(), a.color, 40, 54, 3, "star")
	for i = 0, 3 do task.delay(i * 0.07, Vfx.ring, sky(), if i % 2 == 0 then a.color else a.c2, 38 + i * 12) end
	say(a, "boom", 0.55, 1.4); say(a, "sonic", 0.8, 1); say(a, "thunder", 0.9, 0.8); say(a, "stones", 0.8, 0.6)
	if a.mine then Fx.shake(1.2) end
	rim.Transparency = 0.4
	return phase(a, H, H + 0.4, function(k) put(rim, CF(sky()), one(44 * smooth(k))); rim.Transparency = 0.4 + 0.6 * k; for _, q in rings do q.Transparency = 1 end; heart.Transparency = 1 end)
end
-- ice breaks out of the ground in a row, then a whole crown of it under the boss
function DO.Spikes(a: Attack): boolean
	local H = a.hit
	local list = {}
	local function add(at: Vector3, born: number, high: number, wide: number, lean: CFrame) table.insert(list, { a = cube(a, a.color), b = cube(a, a.c2), at = at, born = born, high = high, wide = wide, lean = lean }) end
	if not windup(a, H * 0.2) then return false end
	local out, floor = away(a), a.floor()
	local from = floor + out * 34
	a.p.pitch = 0
	for i = 1, 8 do add(from:Lerp(floor + out * 9, (i - 1) / 7) + V(math.random(-25, 25) / 10, 0, math.random(-25, 25) / 10), H * 0.34 + i * 0.055, 5 + i * 1.1, 2.4 + i * 0.15, A(0.2 * sin(i * 3), i, 0.2 * cos(i * 5))) end
	local m = if Fx.low then 7 else 13
	for i = 1, m do local w = i / m * 2 * pi; local d = V(cos(w), 0, sin(w)); add(floor + d * (11 + i % 2 * 4), H * 0.62 + i * 0.03, 15 + i % 3 * 5, 4, CFrame.fromMatrix(Vector3.zero, V(0, 1, 0):Cross(d):Cross(-(V(0, 1, 0) - d * 0.42).Unit).Unit * -1, (V(0, 1, 0) - d * 0.42).Unit)) end
	local rise = 0
	say(a, "jump", 0.7, 0.8)
	local function draw(t: number)
		for i, q in list do
			local e = clamp((t - q.born) / 0.13, 0, 1)
			if e <= 0 then continue end
			if not q.up then q.up = true; Fx.burst(q.at + V(0, 1, 0), a.c2, 5, 22, 1.4, "stud"); if i % 2 == 0 then say(a, "ice", 1 + 0.05 * (i % 6), 0.5) end; if i > 8 and i % 3 == 0 then jab(a, a.mid(), a.c2) end end
			local h = q.high * (1 + 0.2 * sin(e * pi)) * e
			local cf = CF(q.at) * q.lean
			put(q.a, cf * CF(0, h * 0.35, 0), V(q.wide, h * 0.7, q.wide)); put(q.b, cf * CF(0, h * 0.8, 0) * A(0, pi / 4, 0), V(q.wide * 0.55, h * 0.45, q.wide * 0.55))
		end
	end
	react(a, function(c, t) local w = smooth((t - H * 0.62) * 5) * (1 - smooth((t - H) * 2)); c.y += 3 * w; c.nod -= 0.4 * w; c.fl -= 0.9 * w; c.fr -= 0.6 * w; c.bl += 0.6 * w; c.br += 0.8 * w; c.hx -= 0.4 * w; c.roll += 0.03 * sin(t * 50) * w end)
	if not phase(a, H * 0.2, H, function(k, t)
		-- a jump, and both fists into the ground
		local e = clamp((t - H * 0.2) / (H * 0.14), 0, 1)
		rise = 9 * sin(e * pi)
		a.p.lift = V(0, rise, 0); a.p.pitch, a.p.attack = if e < 1 then -0.7 * e else -0.35 * (1 - k), if e < 1 then 0.2 + 0.25 * e else nil
		if e >= 1 and not a.down then a.down = true; say(a, "boom", 1.3, 0.7); say(a, "rumble", 1.2, 0.7); Vfx.blast(a.feet(), a.color, 0.4, false); if a.mine then Fx.shake(0.4) end end
		draw(t)
	end) then return false end
	strike(a, 1.15)
	say(a, "ice", 0.6, 1.4); say(a, "smash", 1, 1); say(a, "crack", 0.8, 1)
	Fx.chips(a.mid(), a.c2, 24, 60, 2.6)
	return phase(a, H, H + 0.5, function(k) for _, q in list do q.a.Transparency, q.b.Transparency = k, k; q.a.CFrame -= V(0, 0.25, 0); q.b.CFrame -= V(0, 0.25, 0) end end)
end
-- the pot boils over: columns of lava shoot out of the ground around the boss and at last under it
function DO.Geyser(a: Attack): boolean
	local H, n = a.hit, 7
	local list = {}
	if not windup(a, H * 0.2) then return false end
	for i = 1, n do
		local w = i / (n - 1) * 2 * pi
		local last = i == n
		local at = a.floor() + (if last then Vector3.zero else V(cos(w), 0, sin(w)) * 15)
		list[i] = { at = at, born = if last then H - 0.02 else H * 0.3 + (i - 1) * H * 0.09, wide = if last then 9 else 4.4, high = if last then 46 else 22, pool = hoop(a, C(110, 34, 20), 0.36), lava = glow(a, a.color, Enum.PartType.Cylinder), col = {}, air = air(a, { fire(a.color, if last then 11 else 6, 46), sparks(C(255, 200, 80), 2, 60, 46) }) }
		for q = 1, 4 do list[i].col[q] = glow(a, if q % 2 == 0 then C(255, 104, 20) else C(255, 168, 44), Enum.PartType.Cylinder, 5); list[i].col[q].Transparency = 0.12 end
		list[i].lava.Transparency = 0.05
	end
	local function draw(t: number)
		for i, q in list do
			local warn = smooth((t - q.born + 0.45) / 0.35)
			local e, die = clamp((t - q.born) / 0.12, 0, 1), smooth((t - q.born - 0.32) / 0.3)
			local r = q.wide * warn * (1 - die)
			put(q.pool, CF(q.at + V(0, 0.4, 0)) * A(0, t, 0), V(r * 2.7, 1, r * 2.7)); put(q.lava, CF(q.at + V(0, 0.45, 0)) * A(0, 0, pi / 2), V(0.6, r * 2, r * 2))
			if e > 0 and not q.up then
				q.up = true
				Fx.chips(q.at + V(0, 3, 0), a.color, 9, 60, 2, { neon = true })
				Fx.burst(q.at + V(0, 5, 0), a.color, 16, 44, 3, "flame"); say(a, "flame", 1 + 0.06 * i, 0.9); say(a, "boom", 1.5, 0.35)
				jab(a, a.mid():Lerp(q.at, 0.4))
			end
			q.air.WorldPosition = if e > 0 and die < 0.6 then q.at + V(0, q.high * e * (0.25 + 0.6 * abs(sin(t * 17 + i))), 0) else V(0, -400, 0)
			local h = q.high * e * (1 - die) * (1 + 0.05 * sin(t * 40 + i))
			for w, p in q.col do
				local f = w / 4
				local wide = r * (1.25 - 0.75 * f) * (1 + 0.14 * sin(t * 31 + w * 2)) -- wide below, thin above, it trembles
				put(p, CF(q.at + V(0.5 * f * sin(t * 20 + w), h * f / 2, 0.5 * f * cos(t * 23 + w))) * A(0, 0, pi / 2), if h < 0.5 then one(0.05) else V(h * f, wide, wide))
			end
		end
	end
	shiver(a, 0.7)
	if not phase(a, H * 0.2, H, function(k, t) draw(t); a.p.lift = V(0, 1.6 * abs(sin(t * 10)), 0); a.p.pitch, a.p.spin = 0.35 * sin(t * 10), 0.5 * sin(t * 5) end) then return false end
	react(a, function(c, t) local w = sin(clamp((t - H) / 0.75, 0, 1) * pi); c.y += 7 * w; c.nod -= 0.5 * w; c.turn += 2 * w; c.fl -= w; c.fr += w; c.bl += w; c.br -= w end) -- thrown up by it
	strike(a, 1.15)
	say(a, "flame", 0.7, 1.4); say(a, "boom", 0.9, 1); say(a, "stones", 1.1, 0.6)
	return phase(a, H, H + 0.8, function(_, t) draw(t) end)
end
-- a volley: five balls in high arcs, the sixth is as big as a house
function DO.Cannon(a: Attack): boolean
	local H, n = a.hit, 6
	local out, list = away(a), {}
	for i = 1, n do list[i] = { p = ball(a, if i == n then C(60, 24, 30) else C(52, 58, 72), if i == n then 4 else 2), born = H * 0.2 + (i - 1) * H * 0.075 } end
	list[n].born = H * 0.62
	local trail = air(a, { sparks(a.color, 1.8, 60, 14), { Pic = "smoke", Rate = 40, LightInfluence = 0.6, LightEmission = 0.1, Size = seq(0, 2, 1, 6), Transparency = seq(0, 0.35, 1, 1), Speed = R(1, 4), Lifetime = R(0.4, 0.8), Rotation = R(0, 360) } })
	say(a, "tick", 0.7, 1); say(a, "rise", 1.4, 0.5)
	local kick, seen = 0, 0
	shiver(a, 0.4)
	if not phase(a, 0, H, function(k, t)
		kick *= 0.86 ^ ((t - seen) * 60); seen = t -- by the clock, not by frames
		a.p.lift = out * (7 * smooth(k * 5) + 3 * kick) + V(0, 1.5 * kick, 0); a.p.pitch = 0.3 + 0.5 * kick; a.p.spin = 0
		for i, q in list do
			local fly = H - 0.02 - H * 0.62
			local e = (t - q.born) / (if i == n then fly else 0.55)
			if e < 0 or q.done then continue end
			if not q.from then
				q.from, q.off = a.me() + V(0, 2, 0) - out * 2, if i == n then Vector3.zero else V(math.random(-6, 6), math.random(-2, 8), math.random(-6, 6))
				kick = if i == n then 1.6 else 0.8
				Fx.burst(q.from, a.color, 12, 30, 2, "flame"); Fx.burst(q.from, WHITE, 5, 12, 3, true)
				say(a, "cannon", if i == n then 0.7 else 1.2 + 0.05 * i, if i == n then 1.3 else 0.8)
			end
			if e >= 1 and i < n then
				q.done, q.p.Transparency = true, 1
				jab(a, q.p.Position); Fx.burst(q.p.Position, WHITE, 5, 14, 3, true); say(a, "boom", 1.4 + 0.05 * i, 0.5)
			else
				local s = if i == n then 11 * smooth(e * 4) else 3.6
				put(q.p, CF((q.from :: Vector3):Lerp(a.mid() + q.off, math.min(e, 1)) + V(0, (if i == n then 90 else 60) * e * (1 - e), 0)) * A(-t * 9, i, 0), one(s))
				trail.WorldPosition = q.p.Position
			end
		end
	end) then return false end
	list[n].p.Transparency = 1
	strike(a, 1.3)
	Fx.burst(a.mid(), a.color, 40, 40, 4, "flame"); Fx.burst(a.mid(), WHITE, 16, 22, 5, true)
	say(a, "boom", 0.7, 1.2); say(a, "cannon", 0.6, 0.9); say(a, "stones", 1, 0.6)
	return phase(a, H, H + 0.3, function(k) a.p.lift = out * 7 * (1 - 0.2 * k) end)
end
-- a snowball rolls and rolls, grows as big as the boss and runs it over
function DO.Roll(a: Attack): boolean
	local H, out, floor = a.hit, away(a), a.floor()
	local snow = ball(a, C(236, 246, 255), 5)
	local trail = air(a, { { Pic = "smoke2", Rate = 60, LightEmission = 0.2, LightInfluence = 0.6, Size = seq(0, 3, 1, 9), Transparency = seq(0, 0.3, 1, 1), Speed = R(4, 14), SpreadAngle = Vector2.new(70, 70), Lifetime = R(0.5, 1), Rotation = R(0, 360) }, { Pic = "stud", Color = ColorSequence.new(WHITE), Rate = 40, Size = seq(0, 1, 1, 0.2), Speed = R(12, 30), SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, -60, 0), Lifetime = R(0.4, 0.9) } })
	local side = out:Cross(Vector3.yAxis)
	local w0, turn = math.atan2(out.Z, out.X), 0
	say(a, "jump", 0.8, 0.8); say(a, "rumble", 1.4, 0.7); say(a, "wind", 1.2, 0.35)
	-- round the boss once while it grows, the pet runs on top of it
	local last = floor + out * 30
	local function draw(at: Vector3, r: number, t: number)
		local step = (at - last) * FLAT
		last = at
		turn += step.Magnitude / math.max(r, 1)
		local d = if step.Magnitude > 0.01 then step.Unit else -out
		put(snow, CFrame.lookAt(at + V(0, r, 0), at + V(0, r, 0) + d) * A(-turn, 0, 0), one(r * 2))
		trail.WorldPosition = at + V(0, 1, 0)
		a.p.lift = at + V(0, r * 2 - 0.2 + 0.7 * abs(sin(t * 16)), 0) - a.x.pos
		a.p.spin, a.p.pitch = math.atan2(-d.X, -d.Z) - a.x.yaw, -0.12
	end
	react(a, function(c, t) c.hx -= 0.2; c.turn += 0.8 * sin(t * 4); c.y += 0.4 * abs(sin(t * 14)); c.fl += 0.3 * sin(t * 14); c.fr -= 0.3 * sin(t * 14) end) -- looks around and stamps
	if not phase(a, 0, H * 0.72, function(k, t) local w = w0 + 2 * pi * smooth(k); draw(floor + V(cos(w), 0, sin(w)) * (30 - 2 * k), 1 + 8.5 * smooth(k), t) end) then return false end
	say(a, "pass", 0.9, 0.9); say(a, "howl", 1.4, 0.3)
	local from = last
	if not phase(a, H * 0.72, H, function(k, t) draw(from:Lerp(floor + out * 8, k * k), 9.5 + 1.5 * k, t) end) then return false end
	strike(a, 1.25)
	Fx.chips(a.mid(), WHITE, 34, 62, 3.4, true); Fx.burst(a.mid(), WHITE, 26, 34, 6, true); Fx.burst(a.mid(), a.color, 30, 44, 2, "star")
	say(a, "boom", 0.9, 1.1); say(a, "smash", 0.7, 0.9); say(a, "ice", 0.8, 0.8)
	snow.Transparency = 1
	react(a, function(c, t) local w = 1 - smooth((t - H) / 0.7); c.nod -= 0.8 * w; c.z -= 2.5 * w; c.fl -= 1.2 * w; c.fr -= w; c.hx -= 0.4 * w end) -- bowled over
	return phase(a, H, H + 0.6, function(k) a.p.lift = a.p.lift + V(0, 0.5 * (1 - 2 * k), 0); a.p.pitch = smooth(k) * pi * 2 end)
end
-- a studded sun with rays, or a glowing atom with its rings: grows over the boss and falls on it
function DO.Sun(a: Attack): boolean
	local H, atom, last = a.hit, a.o.atom, 0
	local heart, rays, dots = ball(a, a.color, 5), {}, {}
	local skin = glow(a, a.c2)
	skin.Transparency = 0.9
	if atom then
		for i = 1, 3 do rays[i] = hoop(a, if i == 2 then C(43, 48, 60) else C(226, 236, 246), 0.45); dots[i] = ball(a, a.c2, 2) end
	else for i = 1, if Fx.low then 8 else 14 do rays[i] = cube(a, if i % 2 == 0 then a.color else a.c2) end end
	local flames = air(a, { fire(a.color, 7, 50), sparks(a.c2, 2, 60, 34) })
	local set, stop = Vfx.charge(a.feet(), a.color, 1.4)
	say(a, "rise", 0.85, 0.9); say(a, "hum", 1.3, 0.2)
	local function draw(at: Vector3, r: number, t: number)
		put(heart, CF(at) * A(t * 0.8, t * 1.4, 0), one(r * 2)); put(skin, CF(at), one(r * 2.35 * (1 + 0.03 * sin(t * 34))))
		for i, q in rays do
			if atom then
				local cf = CF(at) * A(0, i * pi / 3 + t * 0.7, 0) * A(1.15, 0, 0)
				put(q, cf * A(0, t * 5, 0), V(r * 4, 0.9, r * 4)); put(dots[i], cf * A(0, t * (7 + i), 0) * CF(r * 1.9, 0, 0), one(r * 0.62))
			else
				local cf = CF(at) * A(0.35, 0, 0) * A(0, 0, i / #rays * 2 * pi + t * 1.6)
				local long = r * (0.55 + 0.2 * sin(t * 12 + i * 2))
				put(q, cf * CF(0, r * 1.15 + long / 2, 0) * A(0, pi / 4, 0), V(r * 0.36, long, r * 0.36))
			end
		end
		flames.WorldPosition = at
	end
	local function sky(): Vector3 return a.floor() + V(0, 21 * a.s, 0) end
	react(a, function(c, t) local w = smooth((t - H * 0.3) * 2); c.hx -= 0.7 * w; c.nod -= 0.12 * w; c.y -= 1.2 * w; c.z -= w; c.roll += 0.02 * sin(t * 44) * w; c.fl += 0.2 * w; c.fr += 0.2 * w end) -- it looks up and backs away
	local ok = phase(a, 0, H * 0.8, function(k, t)
		set.set(0.6 * smooth(k * 3), 0.7 * k)
		draw(sky(), 9.5 * smooth(k) + 0.1, t)
		a.p.lift = V(0, 13 * smooth(k * 1.6) + 0.5 * sin(t * 6), 0); a.p.spin = smooth(k) * pi * 6; a.p.pitch = 0.3 * smooth(k * 2)
		if t - last > 0.28 then last = t; Vfx.ring(a.me(), a.color, 18); say(a, if atom then "zap2" else "flame", 0.8 + 0.7 * k, 0.4) end
	end)
	stop()
	if not ok then return false end
	say(a, "pass", 0.9, 1.1); say(a, "firepass", 1.2, 0.3)
	if not phase(a, H * 0.8, H, function(k, t)
		draw(sky():Lerp(a.mid(), k * k), 9.5 + 1.5 * k, t)
		a.p.pitch, a.p.lift, a.p.attack = 0.3 - 0.9 * smooth(k * 3), V(0, 13 - 4 * smooth(k), 0), 0.4
	end) then return false end
	local power = if atom then 1.8 else 1.25
	strike(a, power)
	if atom then Vfx.blast(a.floor(), a.color, 1, true) end
	Fx.burst(a.mid(), a.color, 40, 50, 5, "flame"); Fx.chips(a.mid(), a.color, 18, 60, 2.6)
	say(a, "boom", if atom then 0.55 else 0.8, 1.3); say(a, "thunder", 1.2, 0.6); say(a, "flame", 0.7, 1)
	for i = 0, 2 do task.delay(i * 0.08, Vfx.ring, a.mid() + V(0, i * 4, 0), if i == 1 then a.c2 else a.color, 64 * power) end
	if a.mine and atom then Fx.shake(1.2) end
	local at = a.mid()
	return phase(a, H, H + 0.4, function(k, t)
		draw(at, 11 + 7 * smooth(k), t)
		heart.Transparency, skin.Transparency = k, 0.9 + 0.1 * k
		for _, q in rays do q.Transparency = k end
		for _, q in dots do q.Transparency = k end
	end)
end
-- chains shoot out of burning holes, tighten and pull the boss down
function DO.Chains(a: Attack): boolean
	local H, n, m = a.hit, if Fx.low then 4 else 6, if Fx.low then 7 else 11
	if not windup(a, H * 0.2) then return false end
	local list, floor, last = {}, a.floor(), 0
	for i = 1, n do
		local w = i / n * 2 * pi + 0.4
		local links = {}
		for q = 1, m do links[q] = hoop(a, if q % 2 == 0 then C(98, 104, 122) else C(140, 146, 166), 0.3) end
		list[i] = { at = floor + V(cos(w), 0, sin(w)) * 25, links = links, hole = hoop(a, C(90, 30, 26), 0.34), lava = glow(a, a.color, Enum.PartType.Cylinder), born = H * 0.22 + i * H * 0.045 }
		list[i].lava.Transparency = 0.05
	end
	local function draw(t: number, tight: number)
		for i, q in list do
			local e = clamp((t - q.born) / 0.2, 0, 1)
			local open = smooth((t - q.born + 0.3) / 0.25)
			put(q.hole, CF(q.at + V(0, 0.4, 0)), V(9, 1, 9) * open); put(q.lava, CF(q.at + V(0, 0.4, 0)) * A(0, 0, pi / 2), V(0.5, 6.4, 6.4) * open)
			if e > 0 and not q.up then q.up = true; say(a, "whoosh", 1.3, 0.6); say(a, "rattle", 1.2, 0.8); Fx.burst(q.at + V(0, 2, 0), a.color, 8, 30, 2, "flame") end
			if e >= 1 and not q.got then q.got = true; jab(a, a.mid():Lerp(q.at, 0.3)); say(a, "bat2", 1.3, 0.5) end
			local to = a.mid() + V(0, 3 - 7 * tight, 0) + ((q.at - floor) * FLAT).Unit * 5
			local d = to - q.at
			for p, l in q.links do
				local f = p / m * e
				local at = q.at + d * f + V(0, (9 * (1 - tight) + 0.5 * sin(t * 34 + p)) * sin(f * pi), 0)
				put(l, CFrame.lookAt(at, at + d) * A(0, 0, if p % 2 == 0 then pi / 2 else 0), if e <= 0 then one(0.05) else V(2.5, 0.8, 4))
			end
		end
	end
	react(a, function(c, t) local w, q = smooth((t - H * 0.5) * 3), smooth((t - H * 0.85) / (H * 0.15)) * (1 - smooth((t - H) * 1.6)); c.roll += 0.14 * sin(t * 12) * w * (1 - q); c.turn += 0.4 * sin(t * 7) * w * (1 - q); c.hz += 0.5 * sin(t * 13) * w; c.y += 0.8 * abs(sin(t * 11)) * w * (1 - q) - 3 * q; c.fl += 0.7 * q; c.fr += 0.7 * q; c.bl -= 0.7 * q; c.br -= 0.7 * q; c.hx += 0.8 * q end) -- pulls at them, then it is dragged down
	if not phase(a, H * 0.2, H, function(k, t)
		draw(t, smooth((k - 0.45) / 0.4) * 0.6 + 0.4 * smooth((k - 0.88) / 0.12))
		a.p.lift = V(0, 6 * smooth(k * 4), 0) + away(a) * 3 * smooth((k - 0.8) / 0.2); a.p.pitch = 0.15 + 0.4 * smooth((k - 0.8) / 0.2); a.p.spin = 0.2 * sin(t * 9)
		if k > 0.55 and t - last > 0.24 then last = t; jab(a, a.mid()); say(a, "rattle", 1.4, 0.6) end
	end) then return false end
	strike(a, 1.15)
	Fx.burst(a.mid(), a.color, 34, 40, 4, "flame")
	say(a, "boom", 0.8, 1.1); say(a, "smash", 0.7, 0.9); say(a, "bat2", 0.7, 0.8); say(a, "stones", 1, 0.6)
	return phase(a, H, H + 0.45, function(k, t) draw(t, 1); for _, q in list do for _, l in q.links do l.Transparency = k; l.CFrame += V(0, -0.3 * k, 0) end; q.hole.Transparency, q.lava.Transparency = k, k end end)
end
-- flies up in a spiral on burning wings and dives through the boss
function DO.Comet(a: Attack): boolean
	local H, x, p, gold = a.hit, a.x, a.p, a.o.gold
	if not windup(a, H * 0.18) then return false end
	local W = clamp(x.rig.wide, 2, 6)
	local body = air(a, { fire(a.color, 5, 60), sparks(a.c2, 1.8, 70, 20), { Pic = if gold then "star" else "ember", Color = ColorSequence.new(a.c2, a.color), LightEmission = 0.5, Rate = 50, Size = seq(0, 1.5, 1, 0), Speed = R(3, 12), SpreadAngle = Vector2.new(180, 180), Lifetime = R(0.6, 1.2), RotSpeed = R(-200, 200) } })
	local wings = {}
	for i = 1, 12 do wings[i] = cube(a, if i % 2 == 0 then a.color else a.c2) end -- feathers of light, six on each side
	local function draw(cf: CFrame, t: number, open: number)
		for i, q in wings do
			local s = if i > 6 then -1 else 1
			local n = (i - 1) % 6
			local flap = 0.55 * sin(t * 13) * open
			local w = cf * CF(s * W * 0.4, 0.4 * W, 0) * A(0, 0, s * (0.35 + flap)) * CF(s * (1 + n * 1.25) * W * 0.42 * open, 0, 0.18 * n * W * 0.5) * A(0, 0, s * -0.1 * n)
			put(q, w * A(0.25, 0, 0), V(W * 0.5, W * 0.12, W * (1.5 - 0.16 * n)) * math.max(open, 0.02))
		end
		body.WorldPosition = cf.Position
	end
	local out = away(a)
	local w0, r0 = math.atan2(out.Z, out.X), ((x.pos - a.floor()) * FLAT).Magnitude
	say(a, "jump", 0.8, 0.9); say(a, "howl", 1.7, 0.45); say(a, if gold then "chime" else "flame", 1, 0.8)
	local last = x.pos
	local flaps = 0
	local function at(k: number): Vector3 local w = w0 + k * 2.5 * pi; local r = r0 + (20 - r0) * smooth(k * 2) - 14 * smooth((k - 0.7) / 0.3); return a.floor() + V(cos(w) * r, 46 * smooth(k), sin(w) * r) end
	react(a, function(c, t) c.hx -= 0.45; c.turn += 0.5 * sin(t * 5) end)
	if not phase(a, H * 0.18, H * 0.76, function(k, t)
		local pos = at(k)
		local d = pos - last
		last = pos
		if d.Magnitude > 0.02 then p.spin = math.atan2(-d.X, -d.Z) - x.yaw end
		p.lift, p.pitch = pos - x.pos, 0.35
		draw(CF(a.me()) * A(0, x.yaw + p.spin, 0) * A(0.35, 0, 0.35), t, smooth(k * 4))
		if t - flaps > 0.24 then flaps = t; say(a, "whoosh", 1.1, 0.45) end
	end) then return false end
	say(a, "pass", 1.3, 1.1); say(a, "firepass", 1.4, 0.35)
	local from = p.lift
	if not phase(a, H * 0.76, H, function(k, t)
		local goal = a.mid() - x.pos - V(0, x.rig.height / 2, 0)
		local e = clamp((k - 0.25) / 0.75, 0, 1)
		p.lift = from:Lerp(goal, e ^ 2) + V(0, 3 * sin(math.min(k / 0.25, 1) * pi), 0)
		p.pitch, p.spin, p.attack = 0.35 - 1.75 * smooth(k * 3), p.spin + 0.28 * e, if e > 0 then 0.3 + 0.16 * e else nil
		draw(CF(a.me()) * A(0, x.yaw + p.spin, 0) * A(-1.3 * smooth(k * 3), 0, 0), t, 1 - 0.55 * e) -- the wings fold for the dive
	end) then return false end
	strike(a, 1.25)
	Fx.burst(a.mid(), a.color, 44, 48, 5, "flame"); Fx.burst(a.mid(), a.c2, 30, 40, 2, if gold then "star" else "ember")
	say(a, "boom", 0.85, 1.1); say(a, "flame", 0.7, 1.1); say(a, "smash", 0.9, 0.7)
	return phase(a, H, H + 0.3, function(k) for _, q in wings do q.Transparency = k; q.Size *= 1.03 end end)
end
-- three burning rings like the mouths of three trumpets: one blast after the other, then all together
function DO.Trumpets(a: Attack): boolean
	local H, list = a.hit, {}
	local out = away(a)
	for i = 1, 3 do
		local parts = {}
		for q = 1, 5 do parts[q] = hoop(a, if q % 2 == 0 then C(224, 150, 30) else C(255, 200, 70), 0.4) end
		local beam, core = glow(a, a.color, Enum.PartType.Cylinder, 7), glow(a, a.c2:Lerp(WHITE, 0.3), Enum.PartType.Cylinder, 7)
		beam.Transparency = 0.3
		local fl = air(a, { fire(a.color, 4.5, 34) })
		list[i] = { parts = parts, beam = beam, core = core, fire = fl, off = ({ V(-13, 11, 0), V(0, 21, 0), V(13, 11, 0) })[i], shot = 99, wide = 1, long = 1 }
	end
	local set, stop = Vfx.charge(a.feet(), a.color, 1.5)
	say(a, "rise", 0.7, 0.9); say(a, "rumble", 0.8, 0.8)
	local function draw(t: number, grow: number, fade: number)
		local face = CFrame.lookAt(a.floor() + out * 27, a.floor())
		for i, q in list do
			local to = a.mid() + V(0, 2, 0)
			local at = face * q.off + V(0, 0.8 * sin(t * 3 + i), 0)
			local e = t - q.shot
			local kick = if e >= 0 then math.exp(-e * 7) else 0
			local cf = CFrame.lookAt(at, to) * CF(0, 0, 4 * kick)
			local s = grow * (1 + 0.25 * kick)
			for w, p in q.parts do -- a bell that opens to the boss
				local r = (1.3 + 0.55 * w ^ 1.5) * s
				put(p, cf * CF(0, 0, 5 - w * 2.1 * s) * A(pi / 2, t * 2, 0), V(r * 2, 2.2 * s, r * 2))
				p.Transparency = fade
			end
			local mouth = (cf * CF(0, 0, -6 * s)).Position
			q.fire.WorldPosition = mouth
			local on = if e < 0 then 0 else math.min(e / 0.05, 1) * (1 - smooth((e - q.long * 0.5) / (q.long * 0.5)))
			if on > 0 then
				local d, bcf = (to - mouth).Magnitude, CFrame.lookAt((mouth + to) / 2, to) * A(0, pi / 2, 0)
				local wide = q.wide * on * (1 + 0.08 * sin(t * 60))
				put(q.beam, bcf, V(d, wide, wide)); put(q.core, bcf, V(d, wide * 0.5, wide * 0.5))
			else put(q.beam, CF(0, -500, 0), one(0.05)); put(q.core, CF(0, -500, 0), one(0.05)) end
		end
	end
	local function shoot(i: number, t: number, wide: number, long: number)
		local q = list[i]
		q.shot, q.wide, q.long = t, wide, long
		say(a, "howl", 0.62 + 0.13 * i, 0.9); say(a, "flame", 0.9, 0.8); say(a, "boom", 1.3, 0.5)
		jab(a, a.mid()); Vfx.ring(a.mid(), a.color, 34)
	end
	local n = 0
	react(a, function(c, t) local w = smooth((t - H * 0.36) * 6); c.z -= 1.6 * w; c.nod -= 0.16 * w; c.hx += 0.3 * w; c.roll += 0.05 * sin(t * 47) * w; c.fl -= 0.3 * w; c.wing += 0.7 * w end) -- it leans against the fire
	local ok = phase(a, 0, H, function(k, t)
		set.set(0.6 * smooth(k * 3), k)
		a.p.lift = V(0, 9 * smooth(k * 3) + 0.5 * sin(t * 6), 0); a.p.pitch = 0.25 * smooth(k * 3); a.p.spin = 0.15 * sin(t * 4)
		draw(t, smooth(k * 3.2), 0)
		if n < 6 and k > 0.36 + n * 0.085 then n += 1; shoot((n - 1) % 3 + 1, t, 2.6, 0.32); a.p.pitch = 0.6 end
	end)
	stop()
	if not ok then return false end
	for i = 1, 3 do shoot(i, H, 5.2, 0.7) end
	strike(a, 1.8)
	Fx.burst(a.mid(), a.color, 50, 50, 5, "flame")
	say(a, "boom", 0.6, 1.3); say(a, "roar3", 1.2, 0.8); say(a, "thunder", 1, 0.7)
	if a.mine then Fx.shake(1.2) end
	return phase(a, H, H + 0.8, function(k, t) draw(t, 1, smooth((k - 0.6) / 0.4)); if k < 0.7 then a.b.hurt = 0.3 end end)
end
-- a rainbow of blocks grows from the horn over the sky and falls on the boss
function DO.Rainbow(a: Attack): boolean
	local H, n = a.hit, if Fx.low then 9 else 16
	local BAND = { C(255, 72, 88), C(255, 150, 50), C(255, 222, 64), C(84, 214, 104), C(70, 170, 255), C(176, 110, 255) }
	local list, out = {}, away(a)
	for b = 1, 6 do for i = 1, n do table.insert(list, { cube(a, BAND[b]), b, i }) end end
	local star = air(a, { { Pic = "star", Color = ColorSequence.new(C(255, 240, 150), a.color), LightEmission = 0.4, Rate = 70, Size = seq(0, 1.8, 1, 0), Speed = R(6, 20), SpreadAngle = Vector2.new(180, 180), Lifetime = R(0.5, 1), RotSpeed = R(-200, 200) } })
	if not windup(a, H * 0.2) then return false end
	say(a, "chime", 0.9, 1); say(a, "sparkle", 1, 0.4)
	local from = a.floor() + out * 34
	local side = out:Cross(Vector3.yAxis)
	local tones = 0
	local function draw(grow: number, drop: number, t: number, small: number)
		local to = a.floor() - out * 6
		local mid, half = (from + to) / 2, (from - to).Magnitude / 2
		for _, q in list do
			local f = (q[3] - 0.5) / n
			local e = smooth((grow * 1.25 - f) / 0.2)
			local w, r = f * pi, half + (3.5 - q[2]) * 1.3
			local high = r * 1.25 * (1 - 0.85 * drop)
			local at = mid + out * cos(w) * r + V(0, sin(w) * high + 0.4 * sin(t * 6 + f * 9), 0) + side * (q[2] - 3.5) * 2.7
			local tangent = (-out * sin(w) * r + V(0, cos(w) * high, 0)).Unit
			local long = pi * r / n * 1.12
			put(q[1], CFrame.lookAt(at, at + tangent, side), V(1.9 * e, 2.7 * e, long * e) * small)
		end
		local f = clamp(grow, 0, 1) * pi
		star.WorldPosition = mid + out * cos(f) * half + V(0, sin(f) * half * 1.25 * (1 - 0.85 * drop), 0)
	end
	react(a, function(c, t) c.hx -= 0.5; c.hy += 0.4 * sin(t * 3); c.y -= 0.5 end)
	if not phase(a, H * 0.2, H * 0.78, function(k, t) -- the unicorn runs on it
		draw(k, 0, t, 1)
		a.p.lift = star.WorldPosition + V(0, 6 + abs(sin(t * 14)), 0) - a.x.pos
		a.p.spin, a.p.pitch = math.atan2(out.X, out.Z) - a.x.yaw, 0.7 * cos(k * pi)
		if k * 8 > tones then tones += 1; say(a, "chime", 0.7 + 0.11 * tones, 0.6) end
	end) then return false end
	say(a, "whoosh", 0.6, 1.2)
	local lift = a.p.lift
	if not phase(a, H * 0.78, H, function(k, t) draw(1, k ^ 2.5, t, 1); a.p.lift = lift + V(0, 14 * sin(k * pi), 0); a.p.spin = a.p.spin + 0.35 end) then return false end
	strike(a, 1.2)
	for i, c in BAND do Fx.burst(a.mid() + V(0, i * 1.5 - 5, 0), c, 10, 44, 1.9, if i % 2 == 0 then "star" else "stud") end
	say(a, "boom", 1, 1); say(a, "crit", 1.2, 0.7); say(a, "smash", 1.2, 0.6)
	return phase(a, H, H + 0.45, function(k, t) draw(1, 1, t, 1 - smooth(k)) end)
end
-- golden halos come down over the boss, tighten and light up
function DO.Halos(a: Attack): boolean
	local H, n = a.hit, if Fx.low then 4 else 6
	local list, set = {}, 0
	for i = 1, n do list[i] = hoop(a, if i % 2 == 0 then C(255, 244, 206) else a.color, 0.42) end
	local pillar, core = glow(a, a.color, Enum.PartType.Cylinder, 12), glow(a, C(255, 250, 226), Enum.PartType.Cylinder, 24)
	pillar.Transparency, core.Transparency = 0.45, 0.2
	local dust = air(a, { { Pic = "glint", Color = ColorSequence.new(WHITE, a.color), LightEmission = 0.8, Rate = 60, Size = seq(0, 0, 0.3, 1.4, 1, 0), Speed = R(6, 22), SpreadAngle = Vector2.new(60, 60), Lifetime = R(0.6, 1.2) } })
	say(a, "rise", 1.3, 0.6); say(a, "sparkle", 0.9, 0.5)
	local function draw(t: number, tight: number, big: number)
		for i, q in list do
			local e = clamp((t - H * 0.12 - (i - 1) * H * 0.085) / (H * 0.22), 0, 1)
			local r = (15 - 6.5 * tight + 1.2 * sin(t * 4 + i)) * big
			local y = 2.5 + (i - 1) / n * 11.5 * a.s
			put(q, CF(a.floor() + V(0, y + 60 * (1 - smooth(e)), 0)) * A(0.16 * sin(t * 5 + i * 2) * (1 - tight), t * (if i % 2 == 0 then 6 else -6), 0.16 * cos(t * 4 + i) * (1 - tight)), V(r * 2, 1.8, r * 2))
			if e >= 1 and set < i then set = i; jab(a, a.floor() + V(0, y, 0), nil, "glint"); say(a, "chime", 0.7 + 0.12 * i, 0.9); say(a, "thump", 0.9, 0.7) end
		end
	end
	react(a, function(c, t) local w = smooth((t - H * 0.3) * 2); c.fl += 0.25 * w; c.fr -= 0.25 * w; c.roll += 0.1 * sin(t * 14) * w; c.y += (1.5 + 0.4 * sin(t * 12)) * w; c.hx -= 0.4 * w; c.turn += 0.3 * sin(t * 8) * w; c.wing -= 0.4 * w end)
	if not phase(a, 0, H, function(k, t)
		draw(t, smooth((k - 0.62) / 0.38), 1)
		floating(a, k * 3, t, 10); a.p.spin = smooth(k) * pi * 4; a.p.pitch = 0.2
		local e = smooth((k - 0.7) / 0.3)
		put(pillar, CF(a.floor() + V(0, 45, 0)) * A(0, 0, pi / 2), if e <= 0 then one(0.05) else V(90, 3 * e, 3 * e))
		dust.WorldPosition = a.floor() + V(0, 2, 0)
	end) then return false end
	strike(a, 1.2)
	Fx.burst(a.mid(), a.color, 40, 46, 2.2, "star")
	say(a, "boom", 1, 0.9); say(a, "bell", 1.2, 0.7); say(a, "thunder", 1.5, 0.4); say(a, "crit", 1.1, 0.7)
	return phase(a, H, H + 0.55, function(k, t)
		draw(t, 1 - k, 1 + 1.4 * smooth(k))
		local w = sin(math.min(k * 4, 1) * pi / 2) * (1 - smooth((k - 0.4) / 0.6))
		put(pillar, CF(a.floor() + V(0, 45, 0)) * A(0, 0, pi / 2), V(90, 19 * w, 19 * w)); put(core, CF(a.floor() + V(0, 45, 0)) * A(0, 0, pi / 2), V(90, 9 * w, 9 * w))
		for _, q in list do q.Transparency = k end
	end)
end
-- Serafino: a giant clock on the ground. The hands run faster and faster, at twelve the time of the boss is up
function DO.Clock(a: Attack): boolean
	local H, hours, last = a.hit, {}, 0
	local rim, face = hoop(a, a.color, 0.44), own(a, Mesh.hoop(C(255, 246, 220), 0.02, 0.5, 0.02, 24, 7) or Instance.new("Part") :: BasePart)
	face.Transparency = 0.1
	for i = 1, 12 do hours[i] = cube(a, if i % 3 == 0 then a.color else C(255, 250, 236)) end
	local long, short, pin = cube(a, DARK), cube(a, a.c2), ball(a, a.color, 2)
	local out = away(a)
	local base = math.atan2(-out.Z, -out.X)
	local gleam = air(a, { { Pic = "glint", Color = ColorSequence.new(WHITE, a.color), LightEmission = 0.8, Rate = 50, Size = seq(0, 0, 0.3, 1.5, 1, 0), Speed = R(8, 26), SpreadAngle = Vector2.new(60, 60), Lifetime = R(0.6, 1.2) } })
	say(a, "rise", 0.8, 0.8); say(a, "bell", 1, 0.5)
	local function draw(t: number, open: number, turn: number, up: number)
		local at = a.floor() + V(0, 0.7, 0)
		local r = 27 * open
		put(rim, CF(at) * A(0, turn * 0.05, 0), V(r * 2, 1.5, r * 2)); put(face, CF(at), V(r * 1.8, 0.4, r * 1.8))
		for i, q in hours do
			local w = base + i / 12 * 2 * pi
			local d = V(cos(w), 0, sin(w))
			local big = if i % 3 == 0 then 1.5 else 1
			local fly = smooth(up * 1.4 - i / 12 * 0.4) -- the hours rise and point at the boss
			local pos = at + d * r * (0.83 - 0.25 * fly) + V(0, 20 * fly, 0)
			put(q, if fly > 0 then CFrame.lookAt(pos, a.mid() + V(0, 0.01, 0)) else CFrame.lookAt(pos, pos + d), V(1.5, 1.5, 4.2) * big * open)
		end
		for i, h in { long, short } do
			local w = base + turn / (if i == 1 then 1 else 12)
			local d, l = V(cos(w), 0, sin(w)), r * (if i == 1 then 0.74 else 0.48)
			put(h, CFrame.lookAt(at + d * l / 2 + V(0, 0.5 + 0.4 * i, 0), at + d * l + V(0, 0.5 + 0.4 * i, 0)), V(if i == 1 then 1.7 else 2.4, 0.8, l) * V(open, 1, 1))
		end
		put(pin, CF(at + V(0, 1.2, 0)), one(4 * open))
		gleam.WorldPosition = at
	end
	-- its time runs slower and stops: the pose jumps like the hand of a clock, then it is frozen
	react(a, function(c, t)
		local w = smooth((t - H * 0.25) * 2)
		local q = math.floor(t * 5) / 5
		c.fl -= 0.8 * sin(q * 5) * w; c.fr += 0.8 * sin(q * 5) * w; c.hx -= 0.35 * w; c.hz += 0.4 * sin(q * 7) * w; c.roll += 0.12 * sin(q * 4) * w; c.y += 1.6 * w; c.wing += 0.6 * w
	end)
	local ok = phase(a, 0, H * 0.72, function(k, t)
		local turn = 12 * 2 * pi * k ^ 2.4 -- whole turns, ends at twelve
		draw(t, smooth(k * 3.2), turn, 0)
		a.p.lift = V(0, 15 * smooth(k * 2) + 0.5 * sin(t * 5), 0); a.p.spin = smooth(k) * pi * 4; a.p.pitch = 0.2
		local beat = 0.3 - 0.22 * k
		if t - last > beat then last = t; say(a, "tick", if (t * 7) % 2 < 1 then 0.8 else 1, 1); if k > 0.35 then a.b.hurt = 0.25 end end
	end)
	if not ok then return false end
	say(a, "bell", 0.8, 1.1); say(a, "sonic", 1.4, 0.4)
	Vfx.ring(a.floor() + V(0, 2, 0), a.color, 80)
	if not phase(a, H * 0.72, H * 0.93, function(k, t) draw(t, 1, 0, k); a.p.pitch = -0.3 * k end) then return false end
	say(a, "whoosh", 0.8, 1.2)
	local from = {}
	for i, q in hours do from[i] = q.CFrame end
	if not phase(a, H * 0.93, H, function(k) for i, q in hours do q.CFrame = from[i].Rotation + from[i].Position:Lerp(a.mid(), k * k) end end) then return false end
	strike(a, 1.8)
	Fx.burst(a.mid(), a.c2, 40, 50, 2.4, "star"); Fx.burst(a.mid(), a.color, 40, 56, 2.6, "stud")
	say(a, "bell", 0.6, 1.3); say(a, "boom", 0.65, 1.2); say(a, "thunder", 1.2, 0.7); say(a, "smash", 0.9, 0.8)
	if a.mine then Fx.shake(1.2) end
	for _, q in hours do q.Transparency = 1 end
	return phase(a, H, H + 0.5, function(k, t)
		draw(t, 1 + 0.5 * smooth(k), k * 2, 0)
		for _, q in { rim, long, short, pin } do q.Transparency = k end
		face.Transparency = 0.1 + 0.9 * k
	end)
end
local SPARE = { "Comet", "Bolt", "Sound" } -- for pets without an entry
function M.play(x: any, b: any, rarity: string, mine: boolean, kind: string?)
	local id = string.match(x.key, "^[^:]+") or ""
	local pet, c = L.pet(id), Config.Special[rarity]
	if not pet or not c or x.power then return end
	local o = ULT[id] or { if rarity == "Secret" then "Sun" else SPARE[#id % 3 + 1], string.upper(rarity) .. " POWER!", Color3.fromHex(pet.c[3]) }
	local p: any = { lift = Vector3.zero, pitch = 0, spin = 0, attack = nil }
	x.power = p
	local a: Attack = {
		x = x, b = b, p = p, s = b.s, o = o, color = o[3], c2 = o[4] or (o[3] :: Color3):Lerp(WHITE, 0.45), hit = c.hit, mine = mine, junk = {}, airs = {}, start = os.clock(),
		v = clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - x.pos).Magnitude / 190, 0.1, 1) * (if mine then 1 else 0.6),
		floor = function() return (b.cf + (b.shift or Vector3.zero)).Position end,
		mid = function() return (b.cf + (b.shift or Vector3.zero)).Position + V(0, 5 * b.s, 0) end,
		me = function() return x.pos + p.lift + V(0, x.rig.height * 0.5, 0) end,
		feet = function() return x.pos end,
	}
	if mine and not b.duel then Fx.number(x.pos + V(0, x.rig.height + 6, 0), o[2], a.color:Lerp(WHITE, 0.2), 2.3) end
	local ok, res = pcall(DO[kind or o[1]], a)
	if not ok then warn("[PetPower] " .. o[1] .. ": " .. tostring(res)) end
	if b.react == a.reacted then b.react = nil end
	for _, q in a.junk do q:Destroy() end
	for _, at in a.airs do -- the last particles may die in peace
		for _, e in at:GetChildren() do (e :: ParticleEmitter).Rate = 0 end
		Debris:AddItem(at, 1.4)
	end
	-- softly home in an arc, whatever has happened
	local from, pitch, spin = p.lift, p.pitch, (p.spin + pi) % (2 * pi) - pi
	p.attack = nil
	Fx.run(clamp(from.Magnitude / 45, 0.45, 0.8), function(k)
		local e = smooth(k)
		p.lift, p.pitch, p.spin = from * (1 - e) + V(0, 9 * sin(k * pi) * (1 - k), 0), pitch * (1 - e), spin * (1 - e)
	end)
	if x.power == p then x.power = nil end
	x.joy = 1
end
function M.name(id: string, rarity: string): string return if ULT[id] then ULT[id][2] else string.upper(rarity) .. " POWER!" end
M.List, M.Ults = DO, ULT
return M
