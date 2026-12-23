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
local Cam, World = require(script.Parent.Cam), require(script.Parent.World)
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
-- the striped borders of the closed zones are not in the film: from above they look like strange walls around the island
-- the floor under the sea goes too: from so far the engine draws it through the water as a patch
local sand: { BasePart } = {}
local function borders(on: boolean)
	if on then
		for _, p in sand do p.Parent = World.folder end
		table.clear(sand)
	else
		for _, p in if World.folder then World.folder:GetChildren() else {} do if p.Name == "Sand" then table.insert(sand, p :: BasePart); p.Parent = nil end end
	end
	for _, f in World.fences do
		for _, p in f.parts do p.Parent = if on then World.folder else nil end
	end
end
function M.reset()
	running += 1
	for _, stop in loops do pcall(stop, 0.3) end
	table.clear(loops)
	for _, o in stuff do o:Destroy() end
	Lighting.ExposureCompensation = 0
	table.clear(stuff)
	borders(true)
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
		Cam.back()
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
	local flame = make({ Pic = "flame", Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hot), ColorSequenceKeypoint.new(0.3, look.fire), ColorSequenceKeypoint.new(1, dim(look.fire, 0.45)) }), LightEmission = 0.5, Brightness = 1.2, Size = seq(0, BIG * 1.1, 0.25, BIG * 1.7, 1, BIG * 0.3), Transparency = seq(0, 0.25, 0.6, 0.45, 1, 1), Speed = R(BIG * 3, BIG * 9), Lifetime = R(0.3, 0.75) })
	local skin = make({ Pic = "flame", LockedToPart = true, Color = ColorSequence.new(hot, look.fire), LightEmission = 0.5, Brightness = 1.2, Size = seq(0, BIG * 0.7, 0.4, BIG * 1.5, 1, BIG * 0.6), Transparency = seq(0, 1, 0.2, 0.4, 0.6, 0.55, 1, 1), Speed = R(BIG * 2.5, BIG * 7), Lifetime = R(0.25, 0.55), SpreadAngle = Vector2.new(14, 14), ZOffset = 1 })
	local smoke = make({ Pic = "smoke2", Color = ColorSequence.new(look.fire:Lerp(C(120, 112, 124), 0.5), C(96, 92, 108)), LightEmission = 0.25, LightInfluence = 0.4, Size = seq(0, BIG * 0.7, 0.4, BIG * 2, 1, BIG * 3.4), Transparency = seq(0, 0.7, 0.2, 0.45, 1, 1), Speed = R(BIG, BIG * 3), Lifetime = R(0.9, 1.9), ZOffset = -2 })
	local bit = make({ Pic = "ember", Color = ColorSequence.new(look.fire, dim(look.fire, 0.6)), LightEmission = 0.5, Brightness = 1.4, Size = seq(0, BIG * 0.24, 0.6, BIG * 0.17, 1, 0), Speed = R(BIG, BIG * 7), Lifetime = R(0.7, 1.7), SpreadAngle = Vector2.new(26, 26) })
	local spark = make({ Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(hot, look.fire), LightEmission = 0.8, Brightness = 1.4, Size = seq(0, BIG * 0.5, 1, 0), Squash = NumberSequence.new(-1), Speed = R(BIG * 5, BIG * 14), Lifetime = R(0.25, 0.6), Rotation = R(0), RotSpeed = R(0), SpreadAngle = Vector2.new(20, 20) })
	local star = make({ Pic = "flare", Color = ColorSequence.new(look.fire), LightEmission = 0.8, Brightness = 0.8, LockedToPart = true, Size = seq(0, BIG * 4, 0.5, BIG * 5.4, 1, BIG * 4), Transparency = seq(0, 1, 0.3, 0.45, 0.7, 0.45, 1, 1), Speed = R(0), Lifetime = R(0.16), RotSpeed = R(0), ZOffset = -1 })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Shadows, lamp.Brightness, lamp.Parent = hot, 60, false, 0, core
	return function(cf, k, thick)
		core.CFrame = cf
		local flick = 0.85 + 0.15 * sin(os.clock() * 47)
		flame.Rate, smoke.Rate, bit.Rate, spark.Rate = many(120) * k, many(46) * thick, many(38) * (0.35 + 0.65 * k), many(80) * k
		skin.Rate = many(70) * k
		if thick > 2 and smoke.Lifetime.Max < 2 then smoke.Lifetime, smoke.Size = R(1.6, 3.2), seq(0, BIG * 0.9, 0.4, BIG * 3, 1, BIG * 5) end -- a long track over the whole sky
		star.Rate = 14
		lamp.Brightness = 2.5 * flick * (0.3 + 0.7 * k)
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
	local function frame(k: number) for i, b in bars do b.Size, b.Position = UDim2.fromScale(1, 0.09), UDim2.fromScale(0, if i == 1 then -0.18 * (1 - k) else 1 + 0.18 * (1 - k)) end end
	for i, b in bars do Kit.edge(b, i - 1) end
	frame(0)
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
	borders(false)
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
	-- under the white cloud everything is exchanged
	root.CFrame = face
	Body.stay[char] = CFrame.lookAt(home - u * 13, home)
	fog(0)
	local day = { Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top } :: { any }
	Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = 14, 2.2, C(140, 146, 168), C(140, 146, 168), BLACK
	-- the planet hangs exactly over the real island, so the whole flight is one line without a cut: birth -> entry (into the air) -> grave
	local HIGH, WIDE = 1200, 640
	local birth0, entry0, BOW, AIR = V(1150, 598, 1100), V(6, 4, 331), 60, 0.985
	local grave = hit + V(0, BIG * 0.42, 0)
	local h = -(u * 0.91 + side * 0.41).Unit -- the way it flies over the ground: towards the player
	local far = hit - h * WIDE + V(0, HIGH, 0)
	local face0
	do
		local d = entry0 - birth0 - V(0, BOW * (2 * AIR - 1), 0)
		local n = math.sqrt(d.X * d.X + d.Y * d.Y)
		local x = h * (d.X / n) - Y:Cross(h) * (d.Y / n)
		face0 = CFrame.fromMatrix(V(), x, Y:Cross(x), Y)
		face0 += far - face0 * (birth0:Lerp(entry0, AIR) + V(0, BOW * AIR * (1 - AIR), 0))
	end
	local far_ = {}
	Planet.place(space, face0)
	-- from up there one sees the end of the sea: more of it all around, up to the haze
	local seas = {}
	local map = workspace:FindFirstChild("World")
	for _, x in if map then map:GetChildren() else {} do if x.Name == "Sea" and x:IsA("BasePart") and x.Size.X > 2000 then table.insert(seas, x) end end
	if seas[1] then
		local lo, hi = V(1, 0, 1) * 1e9, V(-1, 0, -1) * 1e9
		for _, x in seas do
			local a, b = x.Position - x.Size / 2, x.Position + x.Size / 2
			lo, hi = V(math.min(lo.X, a.X), a.Y, math.min(lo.Z, a.Z)), V(math.max(hi.X, b.X), b.Y, math.max(hi.Z, b.Z))
		end
		local m, w2, d2 = (lo + hi) / 2, hi.X - lo.X, hi.Z - lo.Z
		for i = -2, 2 do
			for j = -2, 2 do
				if i ~= 0 or j ~= 0 then
					for a = 0, math.ceil(w2 / 2048) - 1 do
						for b = 0, math.ceil(d2 / 2048) - 1 do
							local p = Instance.new("Part")
							local n1, n2 = w2 / math.ceil(w2 / 2048), d2 / math.ceil(d2 / 2048)
							p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Color, p.Material = "FarSea", true, false, false, false, false, seas[1].Color, seas[1].Material
							p.Reflectance, p.Size, p.CFrame = seas[1].Reflectance, V(n1, 1, n2), CF(lo.X + i * w2 + (a + 0.5) * n1, m.Y, lo.Z + j * d2 + (b + 0.5) * n2)
							p.Parent = space.box
							table.insert(far_, p)
						end
					end
				end
			end
		end
	end
	local P = face0.Position
	local function sp(x: number, y: number, z: number): Vector3 return P + face0:VectorToWorldSpace(V(x, y, z)) end
	local up = face0.YVector
	local stand = sp(555, 179, 700)
	-- the camera turns in the plane of the flight: the meteor crosses the picture level and nothing rolls over
	local level = (sp(birth0.X, birth0.Y, birth0.Z) - stand):Cross(sp(entry0.X, entry0.Y, entry0.Z) - stand).Unit
	if level.Y < 0 then level = -level end
	-- out of the clouds of the planet, slower and slower, until the whole Earth hangs there
	run("out", 2.3, function(t, k)
		local s = 1 - (1 - k) ^ 4
		local eye = sp(-30, 12, 352):Lerp(stand, s)
		cam.CFrame = CFrame.lookAt(eye, P + (sp(20, 0, 300) - P) * (1 - s), level) * jog(0.5 * (1 - s)) * A(0, 0, 0.1 * (1 - s))
		cam.FieldOfView = 92 - 44 * smooth(k * 1.2)
		space:view(eye, 1)
		flash.BackgroundTransparency = smooth(t / 0.55)
		wind(0.9 * (1 - smooth(k * 1.8)), 1.8 - k); tear(0.5 * (1 - smooth(k * 1.6)), 1.2); rumble(0.6 * (1 - s), 1); deep(0.9 * s, 1)
	end)

	-- ---------- 2: far away something burns. The camera only looks at it
	-- one long calm arc from the depth of space to the island; the camera stands at its side
	local birth, entry = sp(birth0.X, birth0.Y, birth0.Z), sp(entry0.X, entry0.Y, entry0.Z)
	local T1, T2, T3 = 4.1, 4.6, 4.9 -- seconds: the camera waits, flies along, it falls on the real map
	local NEAR = 0.565 -- share of the way when the camera starts
	local EVEN = (AIR - NEAR) / T2 -- one speed from there through the air; over the island it only grows, slowly
	local function mix(a: number, b: number, va: number, vb: number, q_: number): number -- from a to b with these speeds at the ends
		local q2, q3 = q_ * q_, q_ * q_ * q_
		return (2 * q3 - 3 * q2 + 1) * a + (q3 - 2 * q2 + q_) * va + (3 * q2 - 2 * q3) * b + (q3 - q2) * vb
	end
	local fwd1 = ((entry - birth) - up * (BOW * (2 * AIR - 1)))
	local turnAt = far + fwd1.Unit * 400
	local function way(s: number): Vector3 -- where it is after s seconds; neither the speed nor the direction ever jumps
		if s < T1 + T2 then
			local x = if s < T1 then mix(0, NEAR, NEAR * 1.1, EVEN * T1, s / T1) else NEAR + EVEN * (s - T1)
			return birth:Lerp(entry, x) + up * (BOW * x * (1 - x))
		end
		local x = mix(0, 1, EVEN * fwd1.Magnitude * T3 / 800, 1.3, math.min((s - T1 - T2) / T3, 1))
		return far:Lerp(turnAt, x):Lerp(turnAt:Lerp(grave, x), x)
	end
	local spin = CFrame.identity
	local last = birth
	local out = CFrame.lookAt(birth, way(0.01))
	local function meteor(p: Vector3, turn: number, k: number, smoke: number)
		local d = p - last
		if d.Magnitude > 0.01 then out = CFrame.lookAt(p, p + d) else out = out.Rotation + p end
		last, M.look = p, p
		spin = A(turn * 0.9, turn, 0)
		put(q.rock, out.Rotation * spin + p)
		fire(out, k, smoke)
	end
	local from = cam.CFrame
	Fx.sound(look.cry, look.pitch * 0.7, 0.5)
	local watch = foot - u * 104 - side * 50 + V(0, 190, 0) -- high: the blow is seen from above
	M.way, M.span = way, { T1, T2, T3 } -- for the tests
	local eye1, step, cried = stand, 0, false
	local function once(n: number): boolean if step < n then step = n return true end return false end
	-- stages 2-5 are one single movement with one clock: a new stage never stops the camera for a frame
	run("wait", T1 + T2 + T3, function(s)
		local p = way(s)
		meteor(p, s * 1.6, 0.7 + 0.3 * smooth((s - T1) / T2), if s < T1 then 0.5 else 0.5 + 0.5 * smooth((s - T1) / T2) + 2.2 * smooth((s - T1 - T2) / 0.8))
		if s < T1 then
			local k = s / T1
			cam.CFrame = from:Lerp(CFrame.lookAt(stand, p, level), smooth(s / 1.9)) * jog(0.12)
			cam.FieldOfView = 48 - 6 * smooth(s / 2) + 20 * smooth((s - 1.9) / 2.2)
			space:view(stand, 1)
			burn(0.05 + 0.9 * k ^ 3, 0.7 + 0.4 * k); tear(0.7 * k ^ 4, 0.6 + 0.5 * k); deep(0.9 - 0.4 * k, 1); rumble(0.5 * k ^ 4, 0.9)
			if s > 2.45 and once(1) then Fx.sound("firepass", 1.05, 1.2) end
			return
		end
		-- the camera catches up with it, stays at its side and lets go only over the island
		local t = s - T1
		local fwd = out.LookVector
		local right = fwd:Cross(Y).Unit
		local g, q_ = smooth(t / 2.6), math.min(t / T2, 1)
		eye1 = stand:Lerp(p - right * (30 - 8 * smooth(q_)) - fwd * 9 + V(0, 8, 0), g)
		local see, tilt = p + fwd * (8 * g), level:Lerp(Y, g)
		if t < T2 then
			cam.CFrame = CFrame.lookAt(eye1, see, tilt) * jog(0.12 + 0.12 * q_)
			cam.FieldOfView = 62 + 10 * smooth((q_ - 0.4) / 0.6)
			-- into the air: the meteor burns up brighter and brighter until its fire covers the whole picture. Behind the fire space is exchanged for the real island
			local k = math.clamp((t - 2.7) / (T2 - 2.7), 0, 1)
			M.stage = if k > 0 then "air" else "beside"
			if k > 0 and once(2) then Fx.sound("sonic", 0.75, 1.5); Fx.sound("thunder", 1.2, 0.9) end
			local heat_ = if k < 0.5 then smooth(k / 0.46) ^ 1.6 else 1 - smooth((k - 0.54) / 0.46)
			local gone = if k < 0.5 then 0 else 1
			flash.BackgroundColor3 = look.fire:Lerp(WHITE, 0.2 + 0.4 * heat_)
			flash.BackgroundTransparency = 1 - heat_
			blur.Size = 20 * heat_
			cam.FieldOfView += 16 * heat_
			cam.CFrame *= jog(0.9 * heat_)
			if gone == 0 then space:view(eye1, 1) elseif once(3) then
				for _, p in far_ do p.Parent = folder end -- the sea stays until the camera is low
				space.box.Parent = nil
			end
			Lighting.ClockTime, Lighting.Brightness = 14 + (day[1] - 14) * gone, 2.2 + (day[2] - 2.2) * gone
			Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = C(140, 146, 168):Lerp(day[3], gone), C(140, 146, 168):Lerp(day[4], gone), BLACK:Lerp(day[5], gone)
			fog(0.25 * gone) -- thin: in the real engine a thicker air hides the whole island
			burn(0.75 + 0.55 * q_, 0.9 + 0.4 * q_); tear(0.45 + 0.75 * q_, 0.8 + 0.6 * q_); deep(0.5 * (1 - q_), 1); rumble(0.3 + 0.8 * q_, 0.9 + 0.2 * q_); wind(0.9 * k, 1.2 + 0.4 * k)
			return
		end
		t -= T2
		if once(4) then
			M.stage = "fall"
			flash.BackgroundTransparency, blur.Size = 1, 0
			Fx.sound("pass", 1, 1.3)
		end
		local k = t / T3
		-- for a while still at its side, then the camera stays behind over the island and only looks
		local rest = smooth((t - 1.5) / 3.2)
		local eye = eye1:Lerp(watch, rest) + V(0, 1300 * rest * (1 - rest), 0) -- in a bow, always over the meteor
		local d1, d2 = (see - eye).Unit, (hit - eye).Unit
		local wide = math.acos(math.clamp(d1:Dot(d2), -1, 1))
		-- it looks a little under the meteor, so the island is in the picture and not only the empty sky
		local low = if wide > 0.01 then math.min(0.6, math.rad(cam.FieldOfView) * 0.27 / wide) * smooth((t - 0.6) / 1.4) else 0
		cam.CFrame = CFrame.lookAt(eye, eye + d1:Lerp(d2, low)) * jog(0.24 + 0.8 * smooth((k - 0.85) / 0.15))
		cam.FieldOfView = 72 - 28 * smooth((k - 0.5) / 0.5)
		fog(0.25 + 0.39 * smooth(k))
		burn(1.3 - 0.4 * rest + 0.3 * k ^ 3, 1.3 - 0.2 * rest); tear(1.2 - 0.6 * rest + 0.3 * k ^ 4, 1.4 - 0.4 * k); wind(0.9, 1.6 - 0.6 * rest); rumble(0.8 + 0.3 * k ^ 3, 1.1 - 0.1 * k)
		if t > T3 - 1.25 and not cried then cried = true; Fx.sound("firepass", 1.35, 1) end
	end)

	-- ---------- 6: the blow
	Fx.sound("quake", 1, 0.65); Fx.sound("boom", 0.6, 0.8); Fx.sound("thunder", 0.8, 0.65); Fx.sound("stones", 0.8, 0.8); Fx.sound("crack", 0.45, 0.7) -- together just under the limit: louder only crackles
	cold()
	burn(0.25, 0.8); tear(0, 1); wind(0.15, 0.8); rumble(0.45, 0.8)
	local crater = Travel.broken(hit, look.glow, 5, 2.3)
	keep(crater.box)
	borders(true) -- behind the flash of the blow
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
		lamp.Brightness = 1.2 * (1 - 0.6 * k)
		if Body.fly then Body.fly.k = smooth(t / 0.18) end
		rumble(1.2 - 0.9 * k, 0.8); burn(0.35 - 0.2 * k, 0.8)
		Lighting.ExposureCompensation = -0.35 * k -- the light ground does not burn out next to the glowing stone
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
		sun.Size, sun.CFrame, sun.Color = V(wide, wide, wide), CF(mid), look.glow:Lerp(WHITE, 0.3 * g)
		glare.Rate = 26 * smooth((k - 0.35) / 0.5)
		if bloom then bloom.Intensity, bloom.Threshold = 0.22 + 0.1 * g, 2.1 end
		Lighting.ExposureCompensation = -0.35 - 0.4 * k
		put(q.rock, (lie * A(math.noise(t * 23, 1) * 0.16 * k * k, math.noise(t * 21, 4) * 0.16 * k * k, 0)) + grave + V(math.noise(t * 29, 2), math.noise(t * 31, 6), math.noise(t * 27, 8)) * sh)
		local eye = n1:Lerp(mid + (n1 - mid).Unit * 19, smooth(k))
		eye = mid + A(0, 0.35 * k, 0) * (eye - mid)
		cam.CFrame = CFrame.lookAt(eye, mid) * jog(0.1 + 1.1 * k ^ 3)
		cam.FieldOfView = 54 - 10 * smooth(k)
		lamp.Brightness, lamp.Range = 0.4 + 0.5 * g, 34
		crater.set(1, 0.35 + 0.25 * g)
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
	local back = CFrame.lookAt(V(), -u) -- it looks at the player
	local facing = 0.7 * (if (A(0, 0.1, 0) * -u):Dot(side) > 0 then 1 else -1) -- to the camera, which stands at the side
	-- like on a pedestal: it hangs in the air, turns evenly and does not walk. t: seconds since it came out; at 6.4 its face is in the picture
	local TURN = 1.9
	local function float(t: number): CFrame return CF(0, 0.35 * sin(t * 2.2), 0) * back * A(0, (t - 6.4) * TURN + facing, 0) end
	local function pet(cf: CFrame, t: number, grow: number)
		local parts, frames = {}, {}
		rig:pose(cf, { t = t, speed = 0, phase = 0, seed = 1 }, parts, frames, grow)
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local tall = rig.tall or rig.height or 5
	local HOVER = 2.4 -- it never stands on the ground
	local goal = foot + u * 9.5 + V(0, HOVER, 0)
	local spot = Soil.height(foot + u * 9.5, foot.Y, 7)
	if spot then goal = V(goal.X, math.max(spot, foot.Y) + HOVER, goal.Z) end
	local h1 = home - u * 11 + side * 5 + V(0, 4.2, 0)
	task.wait(0.35)

	-- ---------- 10: the sight comes back; something dark comes out of the smoke
	-- the player: thrown on the back, comes to and gets up slowly, not understanding what has happened. One movement through the next three stages
	Body.fly = { k = 1, pose = Body.POSE.lie }
	local GETUP: { any } = { { 0, "lie" }, { 1.3, "lie" }, { 2, "head" }, { 2.9, "elbows" }, { 3.8, "sit" }, { 4.7, "sit2" }, { 5.6, "hands" }, { 6.4, "hands2" }, { 7.2, "kneel" }, { 7.7, "kneel2" }, { 8.4, "bent" }, { 9, "stand" }, { 9.2, "stand" } }
	local function getup(s: number)
		local f = Body.fly
		if not f then return end
		local p_ = Body.track(GETUP, s)
		local up_ = smooth((s - 1.6) / 1)
		p_[13] += up_ * (0.42 * sin((s - 1.6) * 1.55) * (1 - smooth((s - 7.8) / 1))) -- looks around slowly
		p_[10] += 0.03 * sin(s * 2.3); p_[11] += 0.05 * sin(s * 1.25 + 1) * up_ * (1 - smooth((s - 8) / 0.9)) -- breathes, sways a little
		f.pose = p_
		f.k = 1 - smooth((s - 8.7) / 0.5)
	end
	local flown = false
	run("figure", 4.3, function(t, k)
		local see = smooth(t / 2.3)
		flash.BackgroundTransparency = smooth(t / 1.7)
		blur.Size = 44 * (1 - see) + 5 * (1 - see) * sin(t * 6)
		Fx.deaf(1 - smooth((t - 0.6) / 2.6))
		ring(1 - smooth(t / 3), 1)
		local come = smooth((t - 1.35) / 2.6)
		local p = (hit + V(0, 3, 0)):Lerp(goal, come) + V(0, 4.5 * sin(pi * come), 0) + side * (2.2 * sin(come * pi * 2) * (1 - come))
		pet(CF(p) * float(t), t, 0.35 + 0.65 * smooth((t - 1) / 1.6))
		local eye = h1 + side * (1.5 * k) + u * (2.4 * smooth(k)) + V(0, 0.4 * sin(t * 1.4), 0)
		cam.CFrame = CFrame.lookAt(eye, (foot + u * 3):Lerp((hit + V(0, 3, 0)):Lerp(p + V(0, tall * 0.35, 0), 0.35 + 0.5 * come), smooth((t - 1.9) / 1.7))) * A(0, 0, 0.06 * sin(t * 1.7) * (1 - see)) * jog(0.12)
		cam.FieldOfView = 60 - 6 * smooth(k)
		getup(t)
		lamp.Brightness, lamp.Range = 0.35 * (1 - 0.6 * k), 32 -- more than this burns the picture out in the real engine
		crater.set(1, 0.4 - 0.2 * k)
		Lighting.ExposureCompensation = -0.6 + 0.1 * k
		deep(0.5 * see, 1.3); rumble(0.15 + 0.15 * see, 0.6)
		if t > 1.3 and not flown then flown = true; Fx.sound("ghost", 0.75, 1.6); Fx.sound(look.cry, look.pitch * 0.8, 0.6) end
	end)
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
		pet(CF(goal + V(math.noise(n, 1), math.noise(n, 5) * 0.6, math.noise(n, 9)) * (0.25 + 1.5 * g)) * float(4.3 + t) * A(math.noise(n, 13) * 0.5 * g, math.noise(n, 17) * 0.8 * g, math.noise(n, 21) * 0.5 * g), 4.3 + t, 1 + 0.1 * g + 0.05 * k * sin(t * 50))
		getup(4.3 + t)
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
	Vfx.treasure(CF(goal - V(0, HOVER, 0)), look.glow, 0.8, 1.2)
	local card = Hatch.card(gui, gift, 1, 1)
	local dof = keep(Instance.new("DepthOfFieldEffect")) :: DepthOfFieldEffect
	dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius, dof.Parent = 0, 0, (h2 - core).Magnitude, 7, Lighting
	glints.Rate, fumes.Rate = 0, many(10)
	run("secret", 3.15, function(t, k)
		local pop = 1 + 0.35 * exp(-t * 5) * cos(t * 17)
		pet(CF(goal) * float(6.05 + t), 6.05 + t, pop)
		getup(6.05 + t)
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
		lamp.Brightness = 0.14 * (1 - gone)
		Lighting.ExposureCompensation = -0.5 + 0.2 * k
	end)
	fumes.Rate = 0
	for _, p in q.half.parts do p.CFrame = FAR end
	table.remove(stuff, assert(table.find(stuff, crater.box))) -- the ground heals by itself, slowly
	Travel.heal(crater, stones, hit, look.glow, 0.3)

	Body.fly = nil
	-- ---------- 13: into the bag; the interface comes back, the camera goes behind the player
	Fx.tween(card, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, HEAD)
	Fx.sound("whoosh", 1.5, 0.8)
	if M.show then M.show() end
	local c2, v2 = cam.CFrame, cam.FieldOfView
	local w1 = goal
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
		Lighting.ExposureCompensation = -0.3 * (1 - m)
		frame(1 - smooth(t / 0.9))
		local f = math.clamp(t / 1.15, 0, 1)
		if f < 1 then
			local b = (M.bag and M.bag()) or Vector2.new(cam.ViewportSize.X * 0.05, cam.ViewportSize.Y * 0.5)
			local ray = cam:ViewportPointToRay(b.X, b.Y)
			local e = f * f * (3 - 2 * f)
			local p = w1:Lerp(ray.Origin + ray.Direction * 7, e) + V(0, 3.2 * sin(pi * f), 0)
			pet(CF(p) * float(9.2 + t) * A(0, 7 * e, 0), 9.2 + t, math.max(1 - e, 0.04))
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
M.way, M.span, M.look = nil :: any, nil :: any, nil :: any -- for the tests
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
