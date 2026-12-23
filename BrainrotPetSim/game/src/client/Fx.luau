--!strict
-- Sounds, small tweens, particles and flying numbers.
local TS, SS, Debris, RS, Lighting = game:GetService("TweenService"), game:GetService("SoundService"), game:GetService("Debris"), game:GetService("RunService"), game:GetService("Lighting")
local Shared = script.Parent.Parent.Shared
local Config, Theme = require(Shared.Config), require(Shared.Theme)
local Spark = require(script.Parent.Spark)
local Sky = require(script.Parent.Sky)
local Fx = {}
Fx.sfx, Fx.music, Fx.low = true, true, false

function Fx.tween(o: Instance, t: number, props: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local w = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	w:Play()
	return w
end
-- calls f(0..1) every frame for t seconds, then f(1)
function Fx.run(t: number, f: (number) -> ())
	local a = os.clock()
	while true do
		local k = (os.clock() - a) / t
		if k >= 1 then break end
		f(k)
		RS.RenderStepped:Wait()
	end
	f(1)
end
function Fx.smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * k * (k * (k * 6 - 15) + 10)
end

-- ---------- sound ----------
-- Sounds of the official Roblox library (Roblox UI set, Pro Sound Effects, APM): free to use in every game.
-- id, speed, volume (evens out the loudness of the recordings), from, to (seconds: silence is cut off)
local BASE: { [string]: { number } } = {
	-- interface
	click = { 15675059323, 1, 0.45 }, tab = { 15675032796, 1, 1.8 }, hover = { 15675032796, 1.25, 0.7 }, open = { 15675024286, 1.1, 0.4, 0.16, 0.7 }, close = { 15675012262, 1, 0.4, 0.025, 0.35 },
	buy = { 9113728049, 1, 1.5, 0.51, 1.5 }, error = { 17208372272, 1, 0.32, 0, 0.9 }, notice = { 17208361335, 1, 0.24, 0, 0.8 }, tick = { 15675032796, 0.85, 1.8 }, pop = { 15675055424, 1, 0.35, 0, 0.3 },
	-- the world
	coin = { 127645268874265, 1, 0.55, 0.045, 0.6 }, hit = { 9113568426, 1, 0.55 }, hit2 = { 15675055424, 1.24, 0.3, 0, 0.3 }, thump = { 9120728815, 1.15, 0.35, 0.1, 0.4 }, crit = { 9114753510, 1.1, 0.4, 0.26, 0.8 }, smash = { 9120801590, 1, 0.35, 0, 0.9 },
	crack = { 9113959343, 1, 2.4, 0.18, 0.65 }, reveal = { 15675043410, 1, 0.7 }, rare = { 1839997962, 1, 0.75, 0.06, 2.2 }, chime = { 9126073001, 1, 1.7, 0.105, 0.85 },
	whoosh = { 9120718279, 1.1, 0.5, 0.44, 1.3 }, boom = { 9114224721, 1.1, 0.5, 0, 3 }, cannon = { 3149249837, 1, 0.5, 0, 1.8 }, splash = { 9120585252, 1.1, 0.9, 0.145, 2 }, jump = { 12222124, 1, 0.5, 0.095, 0.6 }, ice = { 9114858583, 1.1, 0.5, 0.19, 1.8 },
	-- the trips: gathering power, lightning, smoke, stones, the sound barrier, the body that cuts the air
	flame = { 9120009360, 1, 0.7, 0.12, 2.1 }, rise = { 9117297453, 1, 1.7, 0.28, 2.9 }, zap = { 9116280117, 1, 0.5, 0.14, 1.3 }, zap2 = { 9116281093, 1, 0.55, 0.12, 1.5 },
	steam = { 9125579324, 1, 3, 0.05, 2.25 }, stones = { 9118693443, 1, 0.4, 0.62, 3 }, thunder = { 9120016021, 1, 1.3, 0.2, 6.5 }, sonic = { 9119382258, 1, 0.5, 0.06, 4.4 }, pass = { 9114377713, 1, 1.4, 0.95, 4.2 },
	hum = { 9125636146, 1, 4, 1, 41 }, tear = { 9120742158, 1, 2.6, 3, 12 },
	wind = { 9113287001, 1, 2.6, 2, 26.5 }, rumble = { 9112824733, 1.6, 0.8 },
	-- bosses: a voice for everyone (all five equally loud: volume * PlaybackLoudness is about 340), falling rocks, stars around the head
	roar1 = { 9113985604, 0.72, 1.65, 0, 3 }, roar2 = { 9113985604, 1.35, 2.9, 0, 3 }, howl = { 9120790529, 0.8, 0.58, 0.2, 2.6 }, roar3 = { 9113987603, 0.85, 0.95, 1, 3.6 }, roar4 = { 9113980507, 1.2, 1.25, 5.4, 8.2 },
	-- the same voices short, for every single blow
	grunt1 = { 9113985604, 0.86, 1.7, 0, 1.15 }, grunt2 = { 9113985604, 1.5, 1.5, 0, 1.15 }, grunt3 = { 9120790529, 1.05, 0.7, 0.2, 1.2 }, grunt4 = { 9113987603, 1.05, 1, 1, 2 }, grunt5 = { 9113980507, 1.4, 1.1, 5.4, 6.5 },
	-- the meteor of the welcome film: take-off, burning air, space, the blow, the swing of the bat, ringing ears, the dark figure, one voice for every world
	launch = { 9120704346, 1, 1.2, 0.1, 3 }, fireball = { 9114428742, 1, 1.2, 0.8, 3.9 }, firepass = { 9126232346, 1, 0.9, 7.2, 12.5 }, space = { 9112777364, 1, 3.2, 0, 41 }, quake = { 9120769456, 1, 1, 0.98, 6 },
	bat = { 9113305631, 1, 1.3, 0.24, 1.1 }, bat2 = { 9113305619, 1, 0.9 }, charge = { 9125980816, 1, 5, 0.1, 1.7 }, ringing = { 9116916985, 1.7, 0.7, 0.95, 3.8 }, ghost = { 9120054451, 1, 3, 4.75, 7.4 }, rattle = { 9116420641, 1, 1.6, 1.2, 2.6 },
	sparkle = { 9119447936, 1, 5, 0.35, 4 }, deep = { 9114343510, 1, 3, 2.6, 10 }, arc = { 9114237976, 1, 4, 1, 4 }, doom = { 9114352428, 1, 3, 0.66, 7 }, bell = { 9113804175, 1, 2.3, 0, 6 },
	rock = { 9118588165, 0.8, 0.9 }, dizzy = { 9126073001, 0.7, 1.2, 0.105, 0.85 },
}
local group = Instance.new("SoundGroup")
group.Name, group.Parent = "Sfx", SS
-- every effect has ready players that stay loaded: a new Sound has to be fetched and unpacked first, and that is heard as a delay
local voices: { [string]: { Sound } } = {}
local function voice(name: string): Sound
	local b, own = BASE[name], Config.Sounds[name]
	local mine = own ~= nil and own ~= 0
	local s = Instance.new("Sound")
	s.Name, s.SoundId = name, "rbxassetid://" .. (if mine then own else b[1])
	if b[4] and not mine then s.PlaybackRegionsEnabled, s.PlaybackRegion = true, NumberRange.new(b[4], b[5]) end
	s.SoundGroup, s.RollOffMaxDistance, s.Parent = group, 160, SS
	voices[name] = voices[name] or {}
	table.insert(voices[name], s)
	return s
end
local FILM: { [string]: boolean } = {} -- loaded only for the one who sees the meteor
for n in string.gmatch("launch fireball space quake bat charge ringing ghost deep arc doom", "%a+%d?") do FILM[n] = true end
function Fx.preload(film: boolean?)
	local list = {}
	for n in BASE do
		if (FILM[n] == true) ~= (film == true) then continue end
		for _ = 1, if n == "hit" or n == "hit2" or n == "coin" or n == "tick" or n == "hover" then 4 else 2 do table.insert(list, voice(n)) end
	end
	if not film then Spark.warm() end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end
-- a fight never turns into a rattle: the same blow is not heard again before this time is over
local REST: { [string]: number } = { hit = 0.2, hit2 = 0.2, thump = 0.2, splash = 0.4, ice = 0.3, stones = 0.4, boom = 0.35, zap = 0.3 }
local lastTime: { [string]: number }, lastLoud: { [string]: number } = {}, {}
function Fx.sound(name: string, pitch: number?, volume: number?, at: BasePart?): Sound?
	if not Fx.sfx then return nil end
	local b = BASE[name]
	if not b then return nil end
	local rest = REST[name]
	if rest then
		local t, loud = os.clock(), volume or 1
		if t - (lastTime[name] or 0) < rest and loud < 1.5 * (lastLoud[name] or 0) then return nil end
		lastTime[name], lastLoud[name] = t, loud
	end
	local own = Config.Sounds[name]
	local mine = own ~= nil and own ~= 0
	local s: Sound? = nil
	for i, v in voices[name] or {} do
		if not v.IsPlaying then s = table.remove(voices[name], i); table.insert(voices[name], s :: Sound) break end
	end
	if not s then
		if voices[name] and #voices[name] >= 6 then -- all are busy: the oldest one starts again
			s = table.remove(voices[name], 1)
			table.insert(voices[name], s :: Sound)
		else
			s = voice(name)
		end
	end
	assert(s)
	s.PlaybackSpeed = (if mine then 1 else b[2]) * (pitch or 1)
	s.Volume = (if mine then 0.5 else b[3]) * (volume or 1)
	if at then -- a copy of its own in the world: it may disappear together with the place
		s = s:Clone()
		Debris:AddItem(s, 8)
	end
	s.Parent = at or SS
	s:Play()
	return s
end
-- THE blow of the game: every pet, every enemy and every boss, always exactly the same sound (a fat punch with a short pop on it)
function Fx.hit(volume: number)
	Fx.sound("hit", 1, volume)
	Fx.sound("hit2", 1, volume)
end
-- 1: after a blow nearly only the deep tones are heard, 0: normal
local ears: EqualizerSoundEffect? = nil
function Fx.deaf(k: number)
	if k <= 0 then
		if ears then ears:Destroy(); ears = nil end
		return
	end
	if not ears then
		local e = Instance.new("EqualizerSoundEffect")
		e.LowGain, e.Parent = 0, group
		ears = e
	end
	local e = ears :: EqualizerSoundEffect
	e.HighGain, e.MidGain = -42 * k, -22 * k
end
-- a long sound that changes smoothly: returns set(volume, pitch) and stop(time)
function Fx.loop(name: string, at: Instance?): ((number, number) -> (), (number) -> ())
	local b = BASE[name]
	local s = Instance.new("Sound")
	s.SoundId, s.Looped, s.Volume, s.SoundGroup, s.Parent = "rbxassetid://" .. b[1], true, 0, group, SS
	if at then s.RollOffMaxDistance, s.Parent = 160, at end
	if b[4] then s.PlaybackRegionsEnabled, s.LoopRegion = true, NumberRange.new(b[4], b[5]) end
	if Fx.sfx then s:Play() end
	if b[4] and b[5] - b[4] < 15 then -- a short piece: its seam and its repeating would be heard. Two voices of different length melt into each other
		local s2 = s:Clone()
		s2.Parent = s.Parent
		if Fx.sfx then s2:Play(); s2.TimePosition = (b[4] + b[5]) / 2 end
		local vol, long = 0, b[5] - b[4]
		local function part(x: Sound): number return math.sin(math.pi * math.clamp((x.TimePosition - b[4]) / long, 0, 1)) end
		local con = RS.Heartbeat:Connect(function()
			local p1, p2 = part(s), part(s2)
			local sum = math.max(math.sqrt(p1 * p1 + p2 * p2), 0.35) -- together always equally loud
			s.Volume, s2.Volume = vol * p1 / sum, vol * p2 / sum
		end)
		return function(v, p) vol = v * b[3]; s.PlaybackSpeed, s2.PlaybackSpeed = math.max(p * b[2], 0.05), math.max(p * b[2] * 0.87, 0.05) end, function(t)
			con:Disconnect()
			for _, x in { s, s2 } do Fx.tween(x, t, { Volume = 0 }); Debris:AddItem(x, t + 0.1) end
		end
	end
	return function(v, p) s.Volume, s.PlaybackSpeed = v * b[3], math.max(p * b[2], 0.05) end, function(t)
		Fx.tween(s, t, { Volume = 0 })
		Debris:AddItem(s, t + 0.1)
	end
end

-- ---------- music: only one track plays at any moment, near a border there is silence ----------
Fx.volume = 0.7 -- 0..1, from the settings
Fx.silent = false -- no music at all: the meteor film
Fx.near = 1 -- 0 at a zone border, 1 far from it
Fx.party = 1 -- quieter beside the dancer on the spawn
local tracks: { [string]: Sound } = {}
local want, playing, duck, level = "", "", 1, 0
local NAMES = { "Meadow", "Beach", "Arcade", "Lava" }
function Fx.zoneMusic(world: number, zone: number)
	local base = if zone == 0 then "Hub" else NAMES[zone]
	local key = base
	for _, k in { "W" .. world .. base, "W" .. world } do
		if (Config.Music[k] or 0) ~= 0 then key = k; break end
	end
	want = key
	local id = Config.Music[key] or 0
	if id ~= 0 and not tracks[key] then
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Looped, s.Volume, s.Parent = key, "rbxassetid://" .. id, true, 0, SS
		tracks[key] = s
	end
end
function Fx.refreshMusic(k: number?) duck = k or 1 end -- quieter during scenes
RS.Heartbeat:Connect(function(dt)
	local s = tracks[playing]
	local goal = if playing == want and Fx.music and not Fx.silent then duck * Fx.near * Fx.party else 0
	-- fades out in about a second, comes back a little slower
	level += math.clamp(goal - level, -dt * 0.9, dt * 0.55)
	if s then s.Volume = level * level * (3 - 2 * level) * (Config.MusicVolume[playing] or 0.3) * Fx.volume * 1.4 end
	if playing ~= want and level <= 0.001 then -- the old track is silent and stops, only then the new one begins
		if s then s:Pause() end
		playing = want
		if tracks[playing] then tracks[playing]:Resume() end
	end
end)

-- ---------- particles ----------
-- Pic = name of an own picture (see Spark): glint, star, stud, soft, cloud, ring, drop, petal, flake, ember
function Fx.emitter(parent: Instance, o: any): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission, e.Rate = 0.8, 0
	local pic = Spark.get(o.Pic or "glint")
	if pic then (e :: any).TextureContent = pic end
	e.Name = o.Pic or "glint"
	if Spark.sheets[e.Name] == 4 then
		pcall(function()
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			e.FlipbookMode = if e.Name == "bolt" then Enum.ParticleFlipbookMode.Random else Enum.ParticleFlipbookMode.OneShot
			;(e :: any).FlipbookBlendFrames = e.Name ~= "bolt"
			if e.Name == "bolt" then e.FlipbookFramerate, e.FlipbookStartRandom = NumberRange.new(20), true end
		end)
	end
	for k, v in o do if k ~= "Pic" then (e :: any)[k] = v end end
	e.Parent = parent
	return e
end
local function puff(size: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(0.25, size), NumberSequenceKeypoint.new(1, 0) })
end
Fx.puff = puff
-- pic: true = dust, a name = that picture, nothing = glints together with small studs
function Fx.burst(at: Vector3, color: Color3, n: number, speed: number, size: number, pic: (boolean | string)?)
	if Fx.low then n = math.ceil(n / 3) end
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local dust = pic == true
	local list = if dust then { "smoke", "smoke2" } elseif pic then { pic :: string } elseif n > 4 then { "glint", "stud", "streak" } else { "glint" }
	for i, name in list do
		if name == "streak" then -- thin sparks fly ahead
			Fx.emitter(a, { Pic = "streak", Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.new(1, 1, 1), color), LightEmission = 1, Brightness = 2, Size = NumberSequence.new(size * 0.9, 0), Speed = NumberRange.new(speed * 0.7, speed * 1.8), Drag = 2, Lifetime = NumberRange.new(0.2, 0.55), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -speed, 0) }):Emit(math.ceil(n * 0.4))
			Fx.emitter(a, { Pic = "flare", Color = ColorSequence.new(Color3.new(1, 1, 1), color), LightEmission = 1, Brightness = 2, Size = NumberSequence.new(size * 3.4, 0), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.2), Rotation = NumberRange.new(0, 360), ZOffset = 1 }):Emit(1)
			continue
		end
		local solid = name ~= "glint" and name ~= "ember"
		local e = Fx.emitter(a, { Pic = name, Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), if solid then 0 else 0.35), color), Size = puff(if name == "stud" then size * 0.5 else size), Speed = NumberRange.new(speed * 0.4, speed), Lifetime = NumberRange.new(0.4, 0.9), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, if dust then 2 else -speed * 1.4, 0), Drag = if dust then 3 else 1.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), LightEmission = if dust then 0 elseif solid then 0.25 else 0.9 })
		if dust then e.Transparency, e.Size, e.Lifetime, e.LightInfluence = NumberSequence.new(0.15, 0.9), NumberSequence.new(size * 0.8, size * 2.2), NumberRange.new(0.6, 1.2), 0.6 end
		e:Emit(if #list == 1 then n elseif i == 1 then math.ceil(n * 0.6) else math.ceil(n * 0.4))
	end
	Debris:AddItem(a, 1.6)
end
-- flat studs that fly out and fall: breaking things, confetti
Fx.looks = {} :: { BasePart } -- coin, darker coin, blue gem, pink gem: models with studs, see Main
Fx.star = nil :: BasePart?
-- a coin or a gem that flies out of something; size = its height
function Fx.loot(gem: boolean, size: number, n: number): BasePart
	local look = if gem then n % 2 + 3 elseif n % 3 == 0 then 1 else 2
	local from = Fx.looks[look]
	local p = if from then from:Clone() else Instance.new("Part") :: any
	if not from and not gem then p.Shape = Enum.PartType.Cylinder end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = if gem then (if n % 2 == 0 then Color3.fromRGB(255, 84, 190) else Color3.fromRGB(80, 214, 255)) else (if n % 3 == 0 then Color3.fromRGB(255, 208, 96) else Color3.fromRGB(255, 180, 44))
	p.Size = if gem then Vector3.new(size, size * 0.84, size) else Vector3.new(size * 0.24, size, size)
	p.Parent = workspace.CurrentCamera
	return p
end
Fx.paint = nil :: ((Color3) -> BasePart?)? -- see Mesh.cube
-- a cube with a square stud on every side in this colour
function Fx.cube(color: Color3): BasePart
	local p = (Fx.paint and Fx.paint(color)) or Instance.new("Part") :: BasePart
	p.Material, p.Color = Enum.Material.SmoothPlastic, if p:IsA("MeshPart") then Color3.new(1, 1, 1) else color
	return p
end
function Fx.chips(at: Vector3, color: Color3, n: number, speed: number, size: number, exact: any?) -- exact: nothing is mixed into the colour; a look of Soil = pieces of this very ground or water
	if Fx.low then n = math.ceil(n / 2) end
	for _ = 1, n do
		local wet = type(exact) == "table" and exact.kind == "water"
		local neon = type(exact) == "table" and exact.neon
		local col = if exact then color else color:Lerp(Color3.new(1, 1, 1), math.random(0, 2) * 0.11)
		local p = if wet or neon then Instance.new("Part") :: BasePart else Fx.cube(col)
		p.Anchored, p.CastShadow = false, false
		p.Size = Vector3.one * size * (0.5 + math.random() * 0.8)
		if wet or neon then p.Color = col end
		p.Material, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = Enum.Material.SmoothPlastic, false, false, false, true
		if type(exact) == "table" then
			if wet then (p :: any).Shape, p.Transparency = Enum.PartType.Ball, exact.clear end
			if exact.neon then p.Material = Enum.Material.Neon end
		end
		p.CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.AssemblyLinearVelocity = Vector3.new(math.random() - 0.5, 0.5 + math.random() * 0.6, math.random() - 0.5) * speed
		p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
		p.Parent = workspace.CurrentCamera
		Fx.tween(p, 0.9, { Size = Vector3.one * 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, 0.95)
	end
end
-- bouncy number above the world
local pool: { BillboardGui } = {}
function Fx.number(at: Vector3, text: string, color: Color3, size: number)
	local g = table.remove(pool)
	if not g then
		local b = Instance.new("BillboardGui")
		b.Size, b.AlwaysOnTop, b.LightInfluence, b.MaxDistance = UDim2.fromScale(9, 3), false, 0, 220
		local l = Instance.new("TextLabel")
		l.Name, l.BackgroundTransparency, l.Size, l.AnchorPoint, l.Position, l.Font, l.TextScaled = "T", 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Theme.Font, true
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color, st.Parent = 2, Theme.Ink, l
		pcall(function() (st :: any).StrokeSizingMode = (Enum :: any).StrokeSizingMode.ScaledSize; st.Thickness = 0.06 end) -- far names keep thin outlines
		l.Parent = b
		g = b
	end
	local b = g :: BillboardGui
	local a = Instance.new("Attachment")
	a.WorldPosition = at + Vector3.new(math.random() * 4 - 2, 0, math.random() * 4 - 2)
	a.Parent = workspace.Terrain
	local l = (b :: any).T
	l.Text, l.TextColor3, l.TextTransparency, l.Size = text, color, 0, UDim2.fromScale(0.2, 0.2)
	l.UIStroke.Transparency = 0
	b.Size = UDim2.fromScale(9 * size, 3 * size)
	b.Adornee, b.StudsOffsetWorldSpace, b.Parent = a, Vector3.zero, workspace.Terrain
	Fx.tween(l, 0.28, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
	Fx.tween(b, 0.9, { StudsOffsetWorldSpace = Vector3.new(0, 6, 0) })
	task.delay(0.55, function()
		Fx.tween(l, 0.35, { TextTransparency = 1 })
		Fx.tween(l.UIStroke, 0.35, { Transparency = 1 })
		task.wait(0.4)
		b.Parent = nil
		a:Destroy()
		if #pool < 24 then table.insert(pool, b) else b:Destroy() end
	end)
end

-- ---------- camera ----------
local shake, shook = 0, os.clock()
function Fx.shake(v: number)
	if shake < 0.01 then shook = os.clock() end
	shake = math.max(shake, v)
end
function Fx.shaken(): CFrame
	if shake < 0.01 then return CFrame.identity end
	local now = os.clock()
	shake *= 0.9 ^ ((now - shook) * 60) -- by the clock, not by frames: the same on 30, 60 and 120 Hz and when two scenes ask in one frame
	shook = now
	local t = os.clock() * 28
	return CFrame.new(math.noise(t, 1) * shake, math.noise(t, 7) * shake, 0) * CFrame.Angles(math.noise(t, 13) * shake * 0.03, math.noise(t, 21) * shake * 0.03, math.noise(t, 33) * shake * 0.03)
end
RS:BindToRenderStep("BPS_Shake", Enum.RenderPriority.Camera.Value + 5, function()
	if shake >= 0.01 then
		local c = workspace.CurrentCamera
		c.CFrame *= Fx.shaken()
	end
end)

-- ---------- light and sky of a world ----------
local function get(class: string): any
	local o = Lighting:FindFirstChildOfClass(class)
	if not o then
		o = Instance.new(class)
		;(o :: Instance).Parent = Lighting
	end
	return o
end
local C = Color3.fromRGB
-- measured on screenshots of the real Studio: the sun, the ambient light and the sky add up there, more than this burns out white floors
Fx.Sky = {
	{ amb = C(112, 118, 132), out = C(122, 128, 142), top = C(255, 246, 224), fog = C(120, 190, 255), fogs = C(170, 218, 255), density = 0.24, clock = 14.2, bright = 2, tint = C(255, 253, 248), sat = 0.04, rays = 0.09, cover = 0.52, dens = 0.62, cloud = C(255, 255, 255), star = 0 },
	{ amb = C(118, 110, 156), out = C(124, 116, 162), top = C(214, 206, 255), fog = C(38, 24, 78), fogs = C(96, 60, 170), density = 0.25, clock = 14, bright = 1.1, tint = C(240, 237, 255), sat = 0.02, rays = 0, cover = 0.42, dens = 0.35, cloud = C(150, 110, 230), star = 5000 },
	{ amb = C(108, 118, 132), out = C(116, 126, 142), top = C(232, 246, 255), fog = C(196, 224, 246), fogs = C(238, 248, 255), density = 0.31, clock = 10.5, bright = 1.7, tint = C(244, 251, 255), sat = 0.02, rays = 0.06, cover = 0.7, dens = 0.75, cloud = C(240, 248, 255), star = 0 },
	{ amb = C(168, 132, 124), out = C(174, 134, 124), top = C(255, 176, 128), fog = C(74, 18, 12), fogs = C(214, 72, 26), density = 0.32, clock = 14.6, bright = 1.8, tint = C(255, 238, 228), sat = 0.02, rays = 0.1, cover = 0.78, dens = 0.85, cloud = C(120, 44, 34), star = 600 },
	{ amb = C(118, 112, 114), out = C(128, 120, 120), top = C(255, 240, 206), fog = C(255, 226, 206), fogs = C(255, 246, 230), density = 0.27, clock = 9.2, bright = 1.85, tint = C(255, 250, 244), sat = 0.02, rays = 0.12, cover = 0.6, dens = 0.5, cloud = C(255, 244, 226), star = 0 },
} :: { any }
function Fx.mood(w: number, t: number)
	local m = Fx.Sky[w]
	local q = Config.WorldLight
	if w == 2 or w == 4 then q = (1 + q) / 2 end -- space and hell are dark by themselves
	local cc, at, bloom = get("ColorCorrectionEffect"), get("Atmosphere"), get("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.1, 20, 2.1
	Lighting.EnvironmentSpecularScale = 0 -- no sky in the plastic: the floor and the trees looked wet and glossy
	-- the sky is a painted picture (Sky.luau): no clouds, sun rays or far blur that cost frames
	for _, x in { workspace.Terrain:FindFirstChildOfClass("Clouds"), Lighting:FindFirstChildOfClass("SunRaysEffect") } do x:Destroy() end
	Sky.set(w, t > 0.5)
	local function k(c: Color3): Color3 return Color3.new(math.min(c.R * q, 1), math.min(c.G * q, 1), math.min(c.B * q, 1)) end
	Fx.tween(Lighting, t, { Ambient = k(m.amb:Lerp(Color3.new(), 0.14)), OutdoorAmbient = k(m.out:Lerp(Color3.new(), 0.12)), ColorShift_Top = Color3.new(m.top.R * 0.1, m.top.G * 0.1, m.top.B * 0.1), Brightness = m.bright * q, ClockTime = m.clock }, Enum.EasingStyle.Sine)
	Fx.tween(at, t, { Density = m.density + 0.07, Color = m.fog, Decay = m.fogs, Haze = 0.6, Glare = 0 }, Enum.EasingStyle.Sine)
	Fx.tween(cc, t, { TintColor = m.tint, Saturation = m.sat - 0.06, Contrast = 0.07, Brightness = 0 }, Enum.EasingStyle.Sine)
end
return Fx
