--!strict
-- The film of a very lucky return: a secret pet comes down in a meteor. The server has decided it while the game was loading (Hello), M.prepare builds
-- everything before PLAY can be pressed, M.play shows it. After PLAY the camera shoots into space, a meteor flies past it towards the Earth, breaks through the
-- air, hits the ground in front of the player, glows, bursts; a dark figure comes out, trembles and turns into the pet. Then the pet flies into the bag.
-- Whatever goes wrong, M.reset() leaves a normal game.
local RunS, Players, Lighting = game:GetService("RunService"), game:GetService("Players"), game:GetService("Lighting")
local Shared = script.Parent.Parent.Shared
local L, Theme, Places, Config = require(Shared.Logic), require(Shared.Theme), require(Shared.Places), require(Shared.Config)
local Mut = require(Shared.Mutations)
local Fx, Vfx, Mesh, Puppet = require(script.Parent.Fx), require(script.Parent.Vfx), require(script.Parent.Mesh), require(script.Parent.Puppet)
local Soil, Block, Body, Travel = require(script.Parent.Soil), require(script.Parent.Block), require(script.Parent.Body), require(script.Parent.Travel)
local Planet, Hatch = require(script.Parent.Planet), require(script.Parent.Hatch)
local Kit = require(script.Parent.ui.Kit)
export type Gift = { id: string, mut: string?, size: string?, new: boolean }
local M = {}
M.busy = false
M.ready = false
M.gui = nil :: Frame?
M.bag = nil :: (() -> Vector2?)? -- where the pet flies in the end: the button of the pets on the screen
M.show = nil :: (() -> ())? -- the interface comes back
M.stage = "" -- for the tests
local V, CF, A, R, C = Vector3.new, CFrame.new, CFrame.Angles, NumberRange.new, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local Y = Vector3.yAxis
local sin, cos, pi, exp = math.sin, math.cos, math.pi, math.exp
local smooth = Fx.smooth
local FEET = 3 * Config.BodyScale
local SCALE = 3.4 -- of the meteor: it is 2 studs thick in its file
local BIG = 2 * SCALE
local HEAD = Enum.EasingDirection.In
-- fire = the burning air, glow = the light inside, bit = what flies off it, cry = the voice of the pet's world
local LOOK = {
	{ fire = C(255, 150, 40), glow = C(157, 255, 58), deep = C(29, 138, 48), bit = "stud", cry = "pop", pitch = 0.5 },
	{ fire = C(178, 96, 255), glow = C(192, 77, 255), deep = C(255, 79, 196), bit = "star", cry = "deep", pitch = 1.2 },
	{ fire = C(90, 255, 190), glow = C(57, 255, 176), deep = C(223, 233, 245), bit = "bolt", cry = "arc", pitch = 1 },
	{ fire = C(255, 84, 20), glow = C(255, 106, 26), deep = C(255, 42, 31), bit = "ember", cry = "doom", pitch = 1 },
	{ fire = C(255, 206, 96), glow = C(125, 255, 216), deep = C(255, 200, 74), bit = "star", cry = "bell", pitch = 1 },
}
M.Look = LOOK
type Rock = { parts: { BasePart }, off: { Vector3 }, limb: { string }, neon: { boolean }, color: { Color3 }, box: Folder }
local set: { gift: Gift, w: number, box: Folder, rock: Rock, half: Rock, space: Planet.Space, pet: any, model: Model }? = nil
local FAR = CF(0, -3000, 0)
local function seq(...: number): NumberSequence
	local q, out = { ... }, {}
	for i = 1, #q, 2 do table.insert(out, NumberSequenceKeypoint.new(q[i], q[i + 1])) end
	return NumberSequence.new(out)
end
local function many(n: number): number return if Fx.low then n * 0.4 else n end
local function dim(c: Color3, k: number): Color3 return Color3.new(c.R * k, c.G * k, c.B * k) end
local function rock(name: string, parent: Instance): Rock
	local m = Mesh.get("Props", name)
	assert(m, name .. " is missing")
	local box = Instance.new("Folder")
	box.Name, box.Parent = name, parent
	local r: Rock = { parts = {}, off = {}, limb = {}, neon = {}, color = {}, box = box }
	for i, it in m.items do
		local p = it.part:Clone()
		p.Size = it.part.Size * SCALE
		p.CFrame, p.Parent = FAR, box
		r.parts[i], r.off[i], r.limb[i], r.neon[i], r.color[i] = p, (it.offset - V(0, 2.4, 0)) * SCALE, it.limb or "", it.neon, p.Color
	end
	return r
end
local function put(r: Rock, cf: CFrame, limb: string?)
	local parts, frames = {}, {}
	for i, p in r.parts do
		if not limb or r.limb[i] == limb then table.insert(parts, p); table.insert(frames, cf * CF(r.off[i])) end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end
-- 0 cold .. 1 white hot
local function heat(r: Rock, k: number, hot: Color3)
	for i, p in r.parts do
		p.Color = if r.neon[i] then r.color[i]:Lerp(WHITE, k * 0.85) else r.color[i]:Lerp(hot, k)
	end
end
-- ---------- before PLAY ----------
-- takes as long as it needs, false: the film cannot be shown on this device
function M.prepare(gift: Gift, w: number): boolean
	M.reset()
	local done, good = false, false
	local box = Instance.new("Folder")
	box.Name, box.Parent = "MeteorFilm", workspace
	task.spawn(function()
		local ok, err = pcall(function()
			assert(LOOK[w], "no look")
			local a, b = rock("Comet" .. w, box), rock("Comet" .. w .. "_open", box)
			assert(not Mesh.broken, "no meshes")
			-- the sun of the film stands where the sun of an early afternoon stands
			local clock = Lighting.ClockTime
			Lighting.ClockTime = 14
			local sun = Lighting:GetSunDirection()
			Lighting.ClockTime = clock
			local flat = V(sun.X, 0, sun.Z)
			flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis
			local space = Planet.make(Places.Offset[w] + V(0, 12000, 0), flat + V(0, 0.3, 0), sun)
			space.box.Parent = box
			local model = Instance.new("Model")
			model.Name, model.Parent = "Secret", box
			local wide, high = Puppet.reach(gift.id, gift.mut)
			local pet = Puppet.new("Pets", gift.id, math.min(1.5, 7.4 / high, 11 / wide) * (1 + 0.05 * select(2, Mut.size(gift.size))), model, 1, gift.mut)
			assert(pet, "no pet")
			for _, p in pet.parts do p.CFrame = FAR end
			for _, g in pet.gear or {} do g.part.CFrame = FAR end
			Fx.preload(true)
			if done then box:Destroy() return end -- came too late
			set = { gift = gift, w = w, box = box, rock = a, half = b, space = space, pet = pet, model = model }
			good = true
		end)
		if not ok then warn("[Brainrot Pet Simulator] The meteor film is skipped: " .. tostring(err)); box:Destroy() end
		done = true
	end)
	local t = os.clock()
	while not done and os.clock() - t < 25 do task.wait() end
	done = true
	M.ready = good
	return good
end
-- ---------- everything back ----------
local loops: { (number) -> () } = {}
local stuff: { Instance } = {}
local function keep(o: any): any table.insert(stuff, o) return o end
local running, hush = 0, 0
function M.reset()
	running += 1
	for _, stop in loops do pcall(stop, 0.3) end
	table.clear(loops)
	for _, o in stuff do o:Destroy() end
	table.clear(stuff)
	if set then set.box:Destroy(); set = nil end
	Fx.deaf(0)
	local me = Players.LocalPlayer
	if M.busy then
		M.busy = false
		Body.fly = nil
		if me.Character then
			Body.stay[me.Character] = nil
			local root = me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then root.Anchored = false end
		end
		workspace.CurrentCamera.CameraType, workspace.CurrentCamera.FieldOfView = Enum.CameraType.Custom, 70
		hush += 1
		local mine = hush
		task.delay(5, function() if hush == mine then Fx.silent = false end end) -- the music of the world comes back later
	end
	M.ready = false
end
-- a free flat place in front of the player that is big enough for the meteor
local function target(from: Vector3): Vector3
	local best, score = nil :: Vector3?, -1e9
	for _, far in { 27, 32, 23 } do
		for i = 0, 15 do
			local a = i / 16 * 2 * pi
			local q = from + V(sin(a), 0, cos(a)) * far
			local h = Soil.height(q, from.Y, 7)
			if not h then continue end
			local at = V(q.X, h, q.Z)
			local plan = Soil.plan(at)
			local n = (if plan.ok then 14 else 0) - math.abs(h - from.Y) * 2 - Block.between(from + V(0, 3, 0), at + V(0, 3, 0)) * 6
			for j = 0, 7 do
				local b = j * pi / 4
				local e = at + V(cos(b), 0, sin(b)) * 8
				local g = Soil.height(e, h, 7)
				if g and math.abs(g - h) < 0.25 then n += 2.5 end
				local g2 = Soil.height(at + V(cos(b), 0, sin(b)) * 12, h, 7)
				if g2 and math.abs(g2 - h) < 0.25 then n += 1.5 end
				n -= 2.5 * math.min(Block.between(e + V(0, 2, 0), e + V(0.5, 2, 0)), 2)
			end
			-- the view from behind the player has to be free as well
			local back = from - V(sin(a), 0, cos(a)) * 14 + V(0, 6, 0)
			n -= 3 * Block.between(from + V(0, 4, 0), back)
			if n > score then best, score = at, n end
		end
	end
	return best or from + V(0, 0, 27)
end
-- burning air around the meteor. set(where, direction of flight, strength 0..1, how much smoke)
local function blaze(look: any, parent: Instance): ((CFrame, number, number) -> (), () -> ())
	local core = Instance.new("Part")
	core.Name, core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow, core.Transparency = "Blaze", true, false, false, false, false, 1
	core.Size, core.CFrame, core.Parent = V(1.5, 1.5, 0.6) * BIG, FAR, parent
	local hot = look.fire:Lerp(WHITE, 0.4)
	local tail = { Orientation = Enum.ParticleOrientation.FacingCamera, EmissionDirection = Enum.NormalId.Back, Rotation = R(0, 360), RotSpeed = R(-60, 60), SpreadAngle = Vector2.new(8, 8) }
	local function make(o: any): ParticleEmitter
		for k, v in tail do if o[k] == nil then o[k] = v end end
		return Fx.emitter(core, o)
	end
	local flame = make({ Pic = "flame", Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hot), ColorSequenceKeypoint.new(0.3, look.fire), ColorSequenceKeypoint.new(1, dim(look.fire, 0.45)) }), LightEmission = 0.55, Brightness = 2, Size = seq(0, BIG * 1.1, 0.25, BIG * 1.7, 1, BIG * 0.3), Transparency = seq(0, 0.25, 0.6, 0.45, 1, 1), Speed = R(BIG * 3, BIG * 9), Lifetime = R(0.3, 0.75) })
	local skin = make({ Pic = "flame", LockedToPart = true, Color = ColorSequence.new(hot, look.fire), LightEmission = 0.55, Brightness = 2, Size = seq(0, BIG * 0.7, 0.4, BIG * 1.5, 1, BIG * 0.6), Transparency = seq(0, 1, 0.2, 0.4, 0.6, 0.55, 1, 1), Speed = R(BIG * 2.5, BIG * 7), Lifetime = R(0.25, 0.55), SpreadAngle = Vector2.new(14, 14), ZOffset = 1 })
	local smoke = make({ Pic = "smoke2", Color = ColorSequence.new(look.fire:Lerp(C(120, 112, 124), 0.5), C(96, 92, 108)), LightEmission = 0.25, LightInfluence = 0.4, Size = seq(0, BIG * 0.7, 0.4, BIG * 2, 1, BIG * 3.4), Transparency = seq(0, 0.7, 0.2, 0.45, 1, 1), Speed = R(BIG, BIG * 3), Lifetime = R(0.9, 1.9), ZOffset = -2 })
	local bit = make({ Pic = look.bit, Color = ColorSequence.new(look.glow:Lerp(WHITE, 0.35), look.glow), LightEmission = 0.7, Brightness = 2, Size = seq(0, BIG * 0.24, 0.6, BIG * 0.17, 1, 0), Speed = R(BIG, BIG * 7), Lifetime = R(0.7, 1.7), SpreadAngle = Vector2.new(26, 26) })
	local spark = make({ Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(hot, look.fire), LightEmission = 1, Brightness = 2.5, Size = seq(0, BIG * 0.5, 1, 0), Squash = NumberSequence.new(-1), Speed = R(BIG * 5, BIG * 14), Lifetime = R(0.25, 0.6), Rotation = R(0), RotSpeed = R(0), SpreadAngle = Vector2.new(20, 20) })
	local star = make({ Pic = "flare", Color = ColorSequence.new(hot), LightEmission = 1, Brightness = 2, LockedToPart = true, Size = seq(0, BIG * 4, 0.5, BIG * 5.4, 1, BIG * 4), Transparency = seq(0, 1, 0.3, 0.45, 0.7, 0.45, 1, 1), Speed = R(0), Lifetime = R(0.16), RotSpeed = R(0), ZOffset = -1 })
	local bow = make({ Pic = "dot", Color = ColorSequence.new(hot, look.fire), LightEmission = 1, Brightness = 2.6, LockedToPart = true, Size = seq(0, BIG * 2.2, 1, BIG * 3.4), Transparency = seq(0, 0.75, 0.4, 0.6, 1, 1), Speed = R(BIG * 2, BIG * 5), Lifetime = R(0.12, 0.3), SpreadAngle = Vector2.new(30, 30) })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Shadows, lamp.Brightness, lamp.Parent = hot, 60, false, 0, core
	return function(cf, k, thick)
		core.CFrame = cf
		local flick = 0.85 + 0.15 * sin(os.clock() * 47)
		flame.Rate, smoke.Rate, bit.Rate, spark.Rate = many(120) * k, many(46) * thick, many(38) * (0.35 + 0.65 * k), many(80) * k
		skin.Rate = many(70) * k
		if thick > 2 and smoke.Lifetime.Max < 2 then smoke.Lifetime, smoke.Size = R(1.6, 3.2), seq(0, BIG * 0.9, 0.4, BIG * 3, 1, BIG * 5) end -- a long track over the whole sky
		star.Rate, bow.Rate = 14, many(60) * math.max(k - 0.45, 0) / 0.55
		lamp.Brightness = 6 * flick * (0.3 + 0.7 * k)
	end, function() for _, e in core:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false elseif e:IsA("PointLight") then e.Brightness = 0 end end end
end
-- a ball of fire with a column of smoke over it
local function boom(at: Vector3, look: any, power: number)
	local box = Instance.new("Part")
	box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.Size, box.CFrame = "Boom", true, false, false, false, 1, V(6, 2, 6), CF(at)
	box.Parent = workspace.CurrentCamera
	game:GetService("Debris"):AddItem(box, 7)
	local hot = look.fire:Lerp(WHITE, 0.5)
	local up = { Rotation = R(0, 360), RotSpeed = R(-40, 40), EmissionDirection = Enum.NormalId.Top }
	local function make(o: any, n: number)
		for k, v in up do o[k] = v end
		Fx.emitter(box, o):Emit(math.ceil(many(n)))
	end
	make({ Pic = "flame", Color = ColorSequence.new(hot, look.fire), LightEmission = 0.9, Brightness = 2.2, Size = seq(0, 8 * power, 0.3, 24 * power, 1, 10 * power), Transparency = seq(0, 0.1, 0.5, 0.35, 1, 1), Speed = R(14 * power, 74 * power), Drag = 2.6, Lifetime = R(0.5, 1.2), SpreadAngle = Vector2.new(85, 85) }, 46)
	make({ Pic = "smoke2", Color = ColorSequence.new(look.fire:Lerp(C(120, 112, 124), 0.55), C(104, 100, 114)), LightEmission = 0.15, LightInfluence = 0.6, Size = seq(0, 10 * power, 0.35, 28 * power, 1, 44 * power), Transparency = seq(0, 0.3, 0.5, 0.45, 1, 1), Speed = R(24 * power, 130 * power), Drag = 2.2, Lifetime = R(1.4, 2.8), SpreadAngle = Vector2.new(24, 24) }, 30)
	make({ Pic = "ember", Color = ColorSequence.new(hot, look.glow), LightEmission = 1, Brightness = 2.5, Size = seq(0, 1.8 * power, 0.6, 1.1 * power, 1, 0), Speed = R(50 * power, 170 * power), Drag = 1.2, Acceleration = V(0, -60, 0), Lifetime = R(0.9, 2.2), SpreadAngle = Vector2.new(70, 70) }, 60)
end
local function curve(p: { Vector3 }, k: number): Vector3 -- through all points
	local n = #p - 1
	local x = math.clamp(k, 0, 1) * n
	local i = math.min(math.floor(x), n - 1)
	local t = x - i
	local a, b, c, d = p[math.max(i, 1)], p[i + 1], p[i + 2], p[math.min(i + 3, n + 1)]
	return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5
end
-- ---------- the film ----------
local function film(root: BasePart, eye0: CFrame, drift: Vector3, mine: number)
	local q = set :: any
	local cam = workspace.CurrentCamera
	local gift, w, space, rig = q.gift, q.w, q.space :: Planet.Space, q.pet
	local look = LOOK[w]
	local char = root.Parent :: Model
	local folder = keep(Instance.new("Folder"))
	folder.Name, folder.Parent = "Meteor", workspace
	local gui = keep(Kit.new("Frame", { Name = "MeteorScreen", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = M.gui })) :: Frame
	local flash = Kit.new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 32, Parent = gui })
	local bars = {}
	for i = 0, 1 do bars[i + 1] = Kit.new("Frame", { Name = "Bar", BackgroundColor3 = BLACK, Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), ZIndex = 31, Parent = gui }) end
	local function frame(k: number) for _, b in bars do b.Size = UDim2.fromScale(1, 0.09 * k) end end
	local blur = keep(Instance.new("BlurEffect")) :: BlurEffect
	blur.Name, blur.Size, blur.Parent = "Meteor", 0, Lighting
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local mood = Fx.Sky[w]
	local thick = mood.density + 0.07
	local function fog(k: number) if air then air.Density = thick * k end end
	local function loop(name: string): (number, number) -> ()
		local put_, stop = Fx.loop(name)
		table.insert(loops, stop)
		return put_
	end
	-- every step of the film asks first whether it is still wanted
	local function run(name: string, t: number, f: (number, number) -> ())
		M.stage = name
		Fx.run(t, function(k)
			if running ~= mine then error("stopped") end
			f(k * t, k)
		end)
	end
	local function jog(v: number): CFrame
		local t = os.clock()
		return CF(math.noise(t * 17, 1) * v, math.noise(t * 19, 5) * v, 0) * A(math.noise(t * 13, 9) * v * 0.02, math.noise(t * 14, 3) * v * 0.02, math.noise(t * 9, 7) * v * 0.04)
	end
	local rumble, wind, tear, hum, burn, deep = loop("rumble"), loop("wind"), loop("tear"), loop("hum"), loop("fireball"), loop("space")
	cam.CameraType = Enum.CameraType.Scriptable
	root.Anchored = true
	local home = root.Position
	local foot = V(home.X, Soil.height(home - V(0, FEET, 0), home.Y - FEET, 7) or home.Y - FEET, home.Z)
	home = foot + V(0, FEET, 0)
	local hit = target(foot)
	local u = V(hit.X - foot.X, 0, hit.Z - foot.Z).Unit -- from the player to the meteor
	local side = V(-u.Z, 0, u.X)
	if Block.between(home, home + side * 9) > Block.between(home, home - side * 9) then side = -side end
	local face = CFrame.lookAt(home, home + u)
	local fire, cold = blaze(look, folder)
	local lines, noLines = Vfx.speed()
	table.insert(loops, function() noLines() end)

	-- ---------- 1: from the player straight up into space
	local e0, t0 = eye0.Position, cam.FieldOfView
	local top = V(e0.X, math.max(foot.Y + 1000, e0.Y + 300), e0.Z)
	Fx.sound("launch", 1, 1); Fx.sound("rise", 0.8, 0.7)
	run("up", 1.7, function(t, k)
		local go = k ^ 3.1
		local eye = e0:Lerp(top, go) + drift * (1 - exp(-t * 3)) / 3 * (1 - go) - V(0, 1.6 * sin(math.min(t / 0.5, 1) * pi), 0) -- it crouches before the jump
		cam.CFrame = eye0.Rotation:Lerp(CFrame.lookAt(eye, home).Rotation, smooth(t / 0.55)) + eye
		cam.CFrame *= jog(0.5 * go + 0.12)
		cam.FieldOfView = t0 + (92 - t0) * smooth(k * 1.15)
		frame(smooth(t / 0.8))
		fog(1 - 0.85 * smooth(k * 1.3))
		lines(CF(eye), smooth((k - 0.45) / 0.4) * 0.8)
		wind(0.2 + 0.9 * go, 0.8 + k); rumble(0.25 + 0.4 * k, 0.8 + 0.3 * k); tear(smooth((k - 0.4) / 0.5) * 0.7, 0.9 + 0.5 * k)
		flash.BackgroundTransparency = 1 - smooth((k - 0.86) / 0.14)
	end)
	noLines()
	Fx.sound("sonic", 1.1, 0.8)
	-- under the white cloud everything is exchanged
	root.CFrame = face
	Body.stay[char] = CFrame.lookAt(home - u * 13, home)
	fog(0)
	Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = 14, 3, C(140, 146, 168), C(140, 146, 168), BLACK
	local P, face0 = space.at, space.face
	local function sp(x: number, y: number, z: number): Vector3 return P + face0:VectorToWorldSpace(V(x, y, z)) end
	local up = face0.YVector
	local stand = sp(-128, 84, 540)
	-- out of the clouds of the planet, slower and slower, until the whole Earth hangs there
	run("out", 2.3, function(t, k)
		local s = 1 - (1 - k) ^ 4
		local eye = sp(-30, 12, 352):Lerp(stand, s)
		cam.CFrame = CFrame.lookAt(eye, P + (sp(20, 0, 300) - P) * (1 - s), up) * jog(0.5 * (1 - s)) * A(0, 0, 0.1 * (1 - s))
		cam.FieldOfView = 92 - 34 * smooth(k * 1.2)
		space:view(eye, 1)
		flash.BackgroundTransparency = smooth(t / 0.55)
		wind(0.9 * (1 - smooth(k * 1.8)), 1.8 - k); tear(0.5 * (1 - smooth(k * 1.6)), 1.2); rumble(0.6 * (1 - s), 1); deep(0.9 * s, 1)
	end)

	-- ---------- 2: far away something burns. The camera only looks at it
	local pass = stand + face0.XVector * 34 - up * 9 - face0.ZVector * 30
	local path = { sp(720, 380, 150), sp(440, 270, 260), sp(130, 150, 420), pass, sp(-52, 40, 410), sp(6, 4, 331) }
	local spin = CFrame.identity
	local last = path[1]
	local out = CFrame.lookAt(last, path[2])
	local function meteor(p: Vector3, turn: number, k: number, smoke: number)
		local d = p - last
		if d.Magnitude > 0.01 then out = CFrame.lookAt(p, p + d) else out = out.Rotation + p end
		last = p
		spin = A(turn * 0.9, turn, 0)
		put(q.rock, out.Rotation * spin + p)
		fire(out, k, smoke)
	end
	local from = cam.CFrame
	Fx.sound(look.cry, look.pitch * 0.7, 0.5)
	local passed = false
	local reach = 3 / 5 -- where on the path the camera is passed
	run("wait", 4.1, function(t, k)
		local p = curve(path, reach * (0.12 * k + 0.88 * k ^ 1.7))
		meteor(p, t * 1.4, 0.7 + 0.2 * k, 0.5)
		local see = CFrame.lookAt(stand, p + (P - p) * 0.1 * (1 - k), up)
		cam.CFrame = from:Lerp(see, smooth(t / 1.7)) * jog(0.9 * smooth((k - 0.7) / 0.3))
		cam.FieldOfView = 58 - 20 * smooth((t - 0.9) / 1.3) + 34 * smooth((k - 0.66) / 0.34)
		space:view(stand, 1)
		burn(0.05 + 0.9 * k ^ 3, 0.7 + 0.4 * k); tear(0.7 * k ^ 4, 0.6 + 0.5 * k); deep(0.9 - 0.4 * k, 1); rumble(0.5 * k ^ 4, 0.9)
		if t > 2.45 and not passed then passed = true; Fx.sound("firepass", 1.05, 1.2) end
	end)

	-- ---------- 3: it has flown past, the camera goes along at its side, the Earth grows
	local eye1 = stand
	local fov1 = cam.FieldOfView
	run("beside", 2.9, function(t, k)
		local p = curve(path, reach + (0.955 - reach) * (0.45 * k + 0.55 * k * k))
		meteor(p, 5.7 + t * 1.8, 0.7 + 0.3 * k, 0.4 + 0.5 * k)
		local fwd = out.LookVector
		local right = fwd:Cross(up).Unit
		local want = p - right * (30 - 7 * k) - fwd * (17 - 13 * k) + up * (9 - 4 * k)
		local s = smooth(t / 1.25)
		eye1 = stand:Lerp(want, s)
		cam.CFrame = CFrame.lookAt(eye1, p + fwd * (13 * s), up) * jog(0.25 + 0.7 * (1 - s) + 0.5 * k * k) * A(0, 0, -0.12 * s * (1 - k))
		cam.FieldOfView = fov1 + (62 - fov1) * smooth(t / 1.1)
		space:view(eye1, 1)
		burn(0.75 + 0.25 * k, 0.9 + 0.2 * k); tear(0.45 + 0.4 * k, 0.8 + 0.3 * k); deep(0.5 * (1 - k), 1); rumble(0.3 + 0.5 * k, 0.9 + 0.2 * k)
	end)

	-- ---------- 4: into the air. The stars go out, the sky of the world comes through
	Fx.sound("sonic", 0.75, 1.5); Fx.sound("thunder", 1.2, 0.9)
	Vfx.ring(last, look.fire:Lerp(WHITE, 0.6), 70)
	Fx.shake(1.2)
	local again = false
	local p0, d0 = last, out.LookVector
	run("air", 1.7, function(t, k)
		local p = p0 + d0 * (13 * k) -- slowed down for the eye: the fire is the action now
		meteor(p, 11 + t * 2.4, 1, 1)
		local right = d0:Cross(up).Unit
		local eye = p - right * (23 - 5 * k) - d0 * (4 + 9 * k) + up * (5 + 5 * k)
		cam.CFrame = CFrame.lookAt(eye, p + d0 * 5, up) * jog(0.9 + 1.4 * k)
		cam.FieldOfView = 62 + 16 * k
		space:view(eye, 1 - smooth((k - 0.1) / 0.75))
		fog(0.12 * k)
		burn(1.3, 1.1 + 0.3 * k); tear(1.2, 1 + 0.6 * k); wind(0.9 * k, 1.2 + 0.5 * k); rumble(1.1, 1.1)
		if t > 0.85 and not again then again = true; Fx.sound("sonic", 1, 1); Vfx.ring(p, WHITE, 60); Fx.shake(1) end
		flash.BackgroundColor3 = look.fire:Lerp(WHITE, 0.55 + 0.45 * k)
		flash.BackgroundTransparency = 1 - smooth((k - 0.8) / 0.2)
	end)

	-- ---------- 5: over the real map
	space.box.Parent = nil
	Fx.mood(w, 0.05)
	task.wait(0.1)
	local far = hit + u * 470 + side * 210 + V(0, 760, 0) -- it comes out of the sky in front of the player
	local grave = hit + V(0, BIG * 0.42, 0)
	local watch = foot - u * 62 - side * 30 + V(0, 96, 0)
	local dir = (grave - far).Unit
	local right = dir:Cross(Y).Unit
	last = far - dir
	Fx.sound("pass", 1, 1.3)
	local cried = false
	run("fall", 3.1, function(t, k)
		local s = 0.75 * k + 0.25 * k * k
		local p = far:Lerp(grave, s) + V(0, 60 * s * (1 - s), 0)
		meteor(p, 15 + t * 2.6, 1, 3.2)
		local d = out.LookVector
		local along = p - right * 30 - d * 6 + V(0, 11, 0)
		-- for a while at its side, then the camera stays behind over the island and only looks
		local rest = smooth((t - 0.75) / 1.35)
		local eye = along:Lerp(watch, rest)
		cam.CFrame = CFrame.lookAt(eye, (p + d * (10 * (1 - rest))):Lerp(hit, 0.42 * rest + 0.3 * smooth((k - 0.93) / 0.07))) * jog(1.1 - 0.6 * rest + 0.7 * smooth((k - 0.7) / 0.3))
		cam.FieldOfView = 78 - 8 * rest - 8 * smooth((k - 0.62) / 0.3)
		fog(0.14 + 0.5 * smooth(k * 1.2))
		flash.BackgroundTransparency = smooth(t / 0.4)
		burn(1.2 - 0.4 * rest + 0.6 * k ^ 3, 1.2 - 0.1 * rest); tear(1.1 - 0.6 * rest + 0.6 * k ^ 4, 1.5 - 0.5 * k); wind(0.8, 1.6 - 0.6 * rest); rumble(0.6 + 0.8 * k ^ 3, 1)
		if t > 1.85 and not cried then cried = true; Fx.sound("firepass", 1.35, 1.3) end
	end)

	-- ---------- 6: the blow
	Fx.sound("quake", 1, 1.5); Fx.sound("boom", 0.6, 1.8); Fx.sound("thunder", 0.8, 1.3); Fx.sound("stones", 0.8, 1.4); Fx.sound("crack", 0.45, 1.2)
	cold()
	burn(0.25, 0.8); tear(0, 1); wind(0.15, 0.8); rumble(1.2, 0.8)
	local crater = Travel.broken(hit, look.glow, 5, 2.3)
	keep(crater.box)
	local stones = Travel.rubble(hit, look.glow, 30, 2.3)
	for _, x in stones do x.p.CFrame, x.p.Parent = CF(x.at) * x.r, crater.box end
	crater.set(1, 1)
	local lie = out.Rotation * spin -- how it lies in the ground
	put(q.rock, lie + grave)
	local wet = crater.plan.water
	for i = 0, 1 do Vfx.blast(hit + V(0, i * 2, 0), look.fire, 1.5, i == 0, wet and wet.color) end
	Vfx.ring(hit + V(0, 14, 0), look.fire:Lerp(WHITE, 0.5), 150)
	boom(hit + V(0, 4, 0), look, 1)
	if wet then Travel.splash(hit, wet, 40) elseif crater.plan.here then Fx.chips(hit + V(0, 1, 0), crater.plan.here.color, 46, 150, 2, crater.plan.here) end
	Fx.burst(hit + V(0, 3, 0), look.glow, 60, 90, 3.4, look.bit)
	Fx.shake(3)
	flash.BackgroundColor3 = look.fire:Lerp(WHITE, 0.7)
	local e2, f2 = cam.CFrame, cam.FieldOfView
	local lamp = Instance.new("PointLight")
	local ember = Instance.new("Attachment")
	ember.Parent, ember.WorldPosition = keep(Instance.new("Part")), grave
	do
		local b = ember.Parent :: Part
		b.Name, b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.Transparency, b.Size, b.CFrame, b.Parent = "Ember", true, false, false, false, 1, V(1.7, 1.2, 1.7) * BIG, CF(grave), folder
		ember.Position = V()
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = look.glow, 40, 0, false, ember
	end
	local fumes = Fx.emitter(ember.Parent, { Pic = "smoke", Color = ColorSequence.new(C(150, 146, 158):Lerp(look.glow, 0.15), C(176, 174, 186)), LightEmission = 0.1, LightInfluence = 0.6, Size = seq(0, 2, 0.4, 6, 1, 10), Transparency = seq(0, 1, 0.15, 0.55, 1, 1), Speed = R(5, 14), Lifetime = R(1, 2), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24), Rotation = R(0, 360), Rate = many(16) })
	local glints = Fx.emitter(ember.Parent, { Pic = look.bit, Color = ColorSequence.new(look.glow:Lerp(WHITE, 0.35), look.glow), LightEmission = 0.7, Brightness = 2, Size = seq(0, 0.5, 0.5, 0.8, 1, 0), Speed = R(6, 20), Lifetime = R(0.7, 1.6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(55, 55), Rotation = R(0, 360), Rate = many(20) })
	Body.fly = { arms = 0.7, legs = 0.1, head = 0.25, wave = 0, k = 0, low = 0.55, hand = 0 } -- the player ducks
	run("blow", 1.9, function(t, k)
		cam.CFrame = e2:Lerp(CFrame.lookAt(e2.Position + (e2.Position - hit).Unit * 7, hit + V(0, 5, 0)), smooth(k)) * jog(1.6 * (1 - k) ^ 2)
		cam.FieldOfView = f2 + 9 * exp(-t * 5)
		flash.BackgroundTransparency = 0.25 + 0.75 * smooth(t / 0.35)
		fog(0.64 + 0.36 * k)
		lamp.Brightness = 5 * (1 - 0.6 * k)
		if Body.fly then Body.fly.k = smooth(t / 0.18) end
		rumble(1.2 - 0.9 * k, 0.8); burn(0.35 - 0.2 * k, 0.8)
	end)

	-- ---------- 7: swing! The camera is thrown at the meteor and brakes softly in front of it
	local n1 = hit - u * 21 + side * 14 + V(0, 8.5, 0)
	local mid = grave + V(0, 0.6, 0)
	local a1 = cam.CFrame
	local f1 = cam.FieldOfView
	Fx.sound("bat", 0.92, 1.6); Fx.sound("bat2", 0.8, 1)
	run("swing", 1.45, function(t)
		-- the loudest moment of the swing is 0.15 s after its start: there the camera is fastest
		local x = math.clamp((t - 0.04) / 1.3, 0, 1)
		local s = if t < 0.04 then 0 else 1 - (1 - x) ^ 5.5
		s = s * (1 - exp(-(t / 0.11) ^ 2.2))
		local eye = a1.Position:Lerp(n1, s) + V(0, -10 * sin(math.min(s, 1) * pi), 0) * 0.6
		cam.CFrame = a1.Rotation:Lerp(CFrame.lookAt(eye, mid).Rotation, math.min(s * 1.15, 1)) + eye
		cam.CFrame *= A(0, 0, 0.32 * sin(pi * math.min(s, 1)) * (1 - s)) * jog(0.5 * (1 - x))
		local fast = exp(-((t - 0.17) / 0.12) ^ 2)
		cam.FieldOfView = f1 + (54 - f1) * s + 30 * fast
		blur.Size = 16 * fast
		wind(0.15 + 0.9 * fast, 1.4)
		rumble(0.3, 0.7)
	end)
	blur.Size = 0

	-- ---------- 8: it glows, more and more
	Fx.sound("charge", 0.8, 1.1)
	local TICKS = { 0.5, 1.1, 1.55, 1.95, 2.25, 2.5, 2.7, 2.85, 2.98, 3.08 }
	local ticks, risen = 0, false
	local white = look.glow:Lerp(WHITE, 0.4)
	-- the light inside grows until it covers the stone
	local sun = Instance.new("Part")
	sun.Name, sun.Shape, sun.Anchored, sun.CanCollide, sun.CanQuery, sun.CanTouch, sun.CastShadow, sun.Material, sun.Parent = "Heart", Enum.PartType.Ball, true, false, false, false, false, Enum.Material.Neon, folder
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	local glare = Fx.emitter(ember.Parent, { Pic = "flare", LockedToPart = true, Color = ColorSequence.new(white), LightEmission = 1, Brightness = 2, Size = seq(0, BIG * 3, 0.5, BIG * 5, 1, BIG * 3), Transparency = seq(0, 1, 0.4, 0.5, 1, 1), Speed = R(0), Lifetime = R(0.3), Rotation = R(0, 360), ZOffset = 3 })
	run("glow", 3.2, function(t, k)
		local g = k * k
		heat(q.rock, g * (0.9 + 0.1 * sin(t * 40)), white)
		local sh = 0.05 + 0.75 * k ^ 3
		local wide = BIG * (1.74 + 0.5 * smooth((k - 0.2) / 0.8) + 0.03 * k * sin(t * 47))
		sun.Size, sun.CFrame, sun.Color = V(wide, wide, wide), CF(mid), look.glow:Lerp(WHITE, 0.75 * g)
		glare.Rate = 26 * smooth((k - 0.35) / 0.5)
		if bloom then bloom.Intensity, bloom.Threshold = 0.22 + 1.1 * g, 2.1 - 1.1 * g end
		put(q.rock, (lie * A(math.noise(t * 23, 1) * 0.16 * k * k, math.noise(t * 21, 4) * 0.16 * k * k, 0)) + grave + V(math.noise(t * 29, 2), math.noise(t * 31, 6), math.noise(t * 27, 8)) * sh)
		local eye = n1:Lerp(mid + (n1 - mid).Unit * 19, smooth(k))
		eye = mid + A(0, 0.35 * k, 0) * (eye - mid)
		cam.CFrame = CFrame.lookAt(eye, mid) * jog(0.1 + 1.1 * k ^ 3)
		cam.FieldOfView = 54 - 10 * smooth(k)
		lamp.Brightness, lamp.Range = 2 + 12 * g, 40 + 20 * k
		crater.set(1, 0.6 + 1.6 * g)
		glints.Rate, fumes.Rate = many(20) + many(130) * g, many(16) + many(30) * k
		hum(0.25 + 0.9 * k, 0.8 + 1.7 * g); rumble(0.3 + 0.8 * g, 0.7 + 0.5 * k); burn(0.15 + 0.6 * g, 0.8 + 0.5 * k)
		if t > (TICKS[ticks + 1] or 99) then
			ticks += 1
			Fx.sound("crack", 0.7 + 0.09 * ticks, 0.35 + 0.08 * ticks)
			Fx.chips(mid + (eye - mid).Unit * BIG * 0.8 + V(math.random() - 0.5, math.random(), math.random() - 0.5) * 4, look.deep, 3 + ticks // 2, 26 + 3 * ticks, 0.6)
			Fx.shake(0.1 * ticks)
		end
		if t > 0.75 and not risen then risen = true; Fx.sound("rise", 1, 1.3) end
		flash.BackgroundColor3 = WHITE
		flash.BackgroundTransparency = 1 - 0.55 * smooth((k - 0.86) / 0.14)
	end)

	-- ---------- 9: white. While nothing can be seen the meteor breaks
	flash.BackgroundTransparency = 0
	Fx.sound("boom", 1.2, 2); Fx.sound("quake", 1.4, 1.2); Fx.sound("smash", 0.6, 1.6); Fx.sound("thunder", 1.4, 1)
	Fx.shake(2.5)
	hum(0, 1); burn(0, 1); rumble(0.15, 0.7); wind(0, 1)
	sun:Destroy(); glare:Destroy()
	if bloom then bloom.Intensity, bloom.Threshold = 0.22, 2.1 end
	Fx.deaf(1)
	local ring = loop("ringing")
	ring(1, 1)
	for _, p in q.rock.parts do p.CFrame = FAR end
	Fx.burst(mid, look.glow, 70, 80, 3, look.bit)
	Fx.chips(mid, look.deep, 26, 80, 1.3)
	glints.Rate, fumes.Rate = many(26), many(24)
	local Z = side -- the halves fall apart to the left and to the right of the player's view
	local turn = CFrame.fromMatrix(V(), Z, Y, Z:Cross(Y))
	local base = hit + V(0, BIG * 0.36, 0)
	local rest: { { any } } = { { "Top", turn * A(0.25, 0.3, -0.95) + base + Z * (BIG * 0.95) }, { "Bot", turn * A(0.2, -0.35, 1.05) + base - Z * (BIG * 0.95) + u * 1.2 } }
	heat(q.half, 0.35, white)
	for _, x in rest do put(q.half, x[2], x[1]) end
	-- the pet as a black figure with a grey line that shines through everything
	local plain: { { any } } = {}
	local quiet: { any } = {}
	for _, p in rig.folder:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(plain, { p, p.Color, p.Material, p.Reflectance })
			p.Color, p.Material, p.Reflectance = BLACK, Enum.Material.SmoothPlastic, 0
		elseif p:IsA("ParticleEmitter") or p:IsA("Light") or p:IsA("Trail") then
			if (p :: any).Enabled then table.insert(quiet, p); (p :: any).Enabled = false end
		end
	end
	local mark = Instance.new("Highlight")
	mark.FillColor, mark.FillTransparency, mark.OutlineColor, mark.OutlineTransparency, mark.DepthMode = BLACK, 0, C(172, 176, 188), 0, Enum.HighlightDepthMode.AlwaysOnTop
	mark.Adornee, mark.Parent = q.model, q.model
	local function pet(cf: CFrame, t: number, grow: number, joy: number?, speed: number?)
		local parts, frames = {}, {}
		rig:pose(cf, { t = t, speed = speed or 0, phase = t * 9, seed = 1, joy = joy }, parts, frames, grow)
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local tall = rig.tall or rig.height or 5
	local back = CFrame.lookAt(V(), -u) -- it looks at the player
	local goal = foot + u * 9.5 + V(0, 1.2, 0)
	local spot = Soil.height(foot + u * 9.5, foot.Y, 7)
	if spot then goal = V(goal.X, math.max(spot, foot.Y) + 1.2, goal.Z) end
	local h1 = home - u * 11 + side * 5 + V(0, 4.2, 0)
	task.wait(0.35)

	-- ---------- 10: the sight comes back; something dark comes out of the smoke
	Body.fly = { arms = 0.7, legs = 0.1, head = 0.3, wave = 0, k = 1, low = 0.55, hand = 0 }
	local flown = false
	run("figure", 4.3, function(t, k)
		local see = smooth(t / 2.3)
		flash.BackgroundTransparency = smooth(t / 1.7)
		blur.Size = 44 * (1 - see) + 5 * (1 - see) * sin(t * 6)
		Fx.deaf(1 - smooth((t - 0.6) / 2.6))
		ring(1 - smooth(t / 3), 1)
		local come = smooth((t - 1.35) / 2.6)
		local p = (hit + V(0, 3, 0)):Lerp(goal, come) + V(0, 4.5 * sin(pi * come) + 0.35 * sin(t * 3), 0) + side * (2.2 * sin(come * pi * 2) * (1 - come))
		pet(CF(p) * back * A(0.15 * sin(t * 2.3), (1 - come) * 3.4, 0.1 * sin(t * 1.9)), t, 0.35 + 0.65 * smooth((t - 1) / 1.6), nil, 1 - come)
		local eye = h1 + side * (1.5 * k) + u * (2.4 * smooth(k)) + V(0, 0.4 * sin(t * 1.4), 0)
		cam.CFrame = CFrame.lookAt(eye, (hit + V(0, 3, 0)):Lerp(p + V(0, tall * 0.35, 0), 0.35 + 0.5 * come)) * A(0, 0, 0.06 * sin(t * 1.7) * (1 - see)) * jog(0.12)
		cam.FieldOfView = 60 - 6 * smooth(k)
		if Body.fly then Body.fly.k = 1 - smooth((t - 1.1) / 1.3) end
		lamp.Brightness = 4 * (1 - 0.6 * k)
		crater.set(1, 0.9 - 0.5 * k)
		deep(0.5 * see, 1.3); rumble(0.15 + 0.15 * see, 0.6)
		if t > 1.3 and not flown then flown = true; Fx.sound("ghost", 0.75, 1.6); Fx.sound(look.cry, look.pitch * 0.8, 0.6) end
	end)
	Body.fly = nil
	ring(0, 1)

	-- ---------- 11: it trembles, harder and harder
	local wide2 = math.max(1, tall / 5) -- a tall pet needs more room
	local h2 = goal - u * (8.2 * wide2) + side * (7 * wide2) + V(0, 1.5 + tall * 0.55, 0)
	local c1, v1 = cam.CFrame, cam.FieldOfView
	local core = goal + V(0, tall * 0.45, 0)
	local shook = 0
	Fx.sound("charge", 1, 1)
	run("tremble", 1.75, function(t, k)
		local g = k * k
		local n = os.clock() * 34
		pet(CF(goal + V(math.noise(n, 1), math.noise(n, 5) * 0.6, math.noise(n, 9)) * (0.25 + 1.5 * g) + V(0, 0.8 * k, 0)) * back * A(math.noise(n, 13) * 0.5 * g, math.noise(n, 17) * 0.8 * g, math.noise(n, 21) * 0.5 * g), 4.3 + t, 1 + 0.1 * g + 0.05 * k * sin(t * 50))
		mark.OutlineColor = C(172, 176, 188):Lerp(WHITE, g)
		local s = smooth(k)
		cam.CFrame = CFrame.lookAt(c1.Position:Lerp(h2, s), (c1.Position + c1.LookVector * (core - c1.Position).Magnitude):Lerp(core, s)) * jog(0.1 + 0.7 * g)
		cam.FieldOfView = v1 + (57 - v1) * s
		hum(0.2 + 0.9 * k, 1 + 1.6 * g); rumble(0.2 + 0.5 * g, 1)
		if t > shook * 0.24 then shook += 1; Fx.sound("rattle", 0.9 + 0.07 * shook, 0.3 + 0.1 * shook); Fx.shake(0.05 * shook) end
		flash.BackgroundTransparency = 1 - 0.5 * smooth((k - 0.88) / 0.12)
	end)

	-- ---------- 12: the secret pet!
	hum(0, 1); rumble(0, 1); deep(0, 1)
	mark:Destroy()
	for _, x in plain do x[1].Color, x[1].Material, x[1].Reflectance = x[2], x[3], x[4] end
	for _, x in quiet do x.Enabled = true end
	flash.BackgroundTransparency = 0.05
	Fx.sound("boom", 1.6, 0.9); Fx.sound("rare", 1, 1.2); Fx.sound("reveal", 1, 1); Fx.sound(look.cry, look.pitch, 1.2); Fx.sound("sparkle", 1, 1.4)
	Fx.shake(1.1)
	Fx.burst(core, look.glow, 60, 40, 2)
	Fx.burst(core, look.deep, 30, 30, 1.8, look.bit)
	Fx.burst(core, C(255, 236, 120), 24, 26, 1.5, "star")
	Vfx.ring(core, look.glow, 44)
	Vfx.treasure(CF(goal - V(0, 1, 0)), look.glow, 0.8, 1.2)
	local card = Hatch.card(gui, gift, 1, 1)
	local dof = keep(Instance.new("DepthOfFieldEffect")) :: DepthOfFieldEffect
	dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius, dof.Parent = 0, 0, (h2 - core).Magnitude, 7, Lighting
	glints.Rate, fumes.Rate = 0, many(10)
	local turn = 0 -- the pet turns after the camera, so its face is seen
	run("secret", 3.15, function(t, k)
		local d1, d2 = -u, cam.CFrame.Position - core
		turn = 0.85 * math.atan2(d1.Z * d2.X - d1.X * d2.Z, d1.X * d2.X + d1.Z * d2.Z) * smooth(t / 0.8)
		local j = math.clamp(t / 0.6, 0, 1)
		local pop = 1 + 0.35 * exp(-t * 5) * cos(t * 17)
		pet(CF(goal + V(0, 0.8 * (1 - smooth(t / 0.5)) - 1.2 * smooth(t / 0.5) + 1.6 * 4 * j * (1 - j), 0)) * back * A(0, turn + (1 - smooth(t / 0.7)) * 6.28, 0), 6 + t, pop, if t > 0.8 and t < 1.8 then t - 0.8 elseif t > 2 and t < 3 then t - 2 else nil)
		-- the camera goes round the pet: the crater leaves the picture and is out of focus, there the halves sink into the ground
		local a = 0.72 * smooth(t / 2.6) * (if (A(0, 0.1, 0) * -u):Dot(side) > 0 then 1 else -1)
		local eye = core + A(0, a, 0) * (h2 - core) * (1 + 0.3 / wide2 * smooth(t / 1.2)) + V(0, 0.5 * k, 0)
		cam.CFrame = CFrame.lookAt(eye, core - V(0, 0.36 * tall * smooth(t / 0.8), 0)) -- the pet stands above its card
		cam.FieldOfView = 57
		dof.FarIntensity = 0.8 * smooth(t / 0.5)
		flash.BackgroundTransparency = 0.05 + 0.95 * smooth(t / 0.55)
		local gone = smooth((t - 0.35) / 2.3)
		for i, x in rest do put(q.half, x[2] - V(0, BIG * 1.5 * gone * gone, 0), x[1]) end
		for _, p in q.half.parts do p.Transparency = smooth((gone - 0.35) / 0.65) end
		lamp.Brightness = 1.6 * (1 - gone)
	end)
	fumes.Rate = 0
	for _, p in q.half.parts do p.CFrame = FAR end
	table.remove(stuff, assert(table.find(stuff, crater.box))) -- the ground heals by itself, slowly
	Travel.heal(crater, stones, hit, look.glow, 0.3)

	-- ---------- 13: into the bag; the interface comes back, the camera goes behind the player
	Fx.tween(card, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, HEAD)
	Fx.sound("whoosh", 1.5, 0.8)
	if M.show then M.show() end
	local c2, v2 = cam.CFrame, cam.FieldOfView
	local w1 = goal - V(0, 1.2, 0)
	local ZOOM, DOWN = 12.5, math.rad(15) -- exactly where the camera of Roblox takes over
	local landed = false
	run("end", 1.9, function(t, k)
		local m = smooth(k)
		local r = root.CFrame.LookVector
		local focus = root.Position + V(0, 1.5, 0)
		local end_ = focus - r * (ZOOM * cos(DOWN)) + V(0, ZOOM * sin(DOWN), 0)
		cam.CFrame = c2:Lerp(CFrame.lookAt(end_, focus), m)
		cam.FieldOfView = v2 + (70 - v2) * m
		dof.FarIntensity = 0.8 * (1 - smooth(t / 0.8))
		frame(1 - smooth(t / 0.9))
		local f = math.clamp(t / 1.15, 0, 1)
		if f < 1 then
			local b = (M.bag and M.bag()) or Vector2.new(cam.ViewportSize.X * 0.05, cam.ViewportSize.Y * 0.5)
			local ray = cam:ViewportPointToRay(b.X, b.Y)
			local e = f * f * (3 - 2 * f)
			local p = w1:Lerp(ray.Origin + ray.Direction * 7, e) + V(0, 3.2 * sin(pi * f), 0)
			pet(CF(p) * back * A(0, turn + 9 * e, 0), 9 + t, math.max(1 - e, 0.04))
		elseif not landed then
			landed = true
			for _, x in rig.parts do x.CFrame = FAR end
			for _, g in rig.gear or {} do g.part.CFrame = FAR end
			Fx.sound("pop", 1, 1.2); Fx.sound("chime", 1.2, 0.8)
			if M.landed then M.landed() end
		end
	end)
	M.stage = "over"
end
M.landed = nil :: (() -> ())? -- the pet is in the bag
-- from: where the camera of the menu is, drift: how fast it moves. false: something went wrong, the camera is free already
function M.play(from: CFrame, drift: Vector3): boolean
	if not set or M.busy then return false end
	local me = Players.LocalPlayer
	local t = os.clock()
	local root: BasePart? = nil
	while not root and os.clock() - t < 15 do -- the body can come late
		root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then RunS.RenderStepped:Wait() end
	end
	if not root then M.reset() return false end
	M.busy, Fx.silent = true, true
	hush += 1
	local w = (set :: any).w
	running += 1
	local mine = running
	-- whatever happens, nobody stays in the film for ever
	local over = false
	local dead = me.CharacterRemoving:Connect(function() if not over then running += 1 end end)
	local ok, err = pcall(film, root, from, drift, mine)
	over = true
	dead:Disconnect()
	if not ok then
		warn("[Brainrot Pet Simulator] The meteor film was cut off at '" .. M.stage .. "': " .. tostring(err))
		Fx.mood(w, 0.3)
	end
	M.reset()
	return ok
end
return M
