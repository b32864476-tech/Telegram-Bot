--!strict
-- Sounds, small tweens, particles and flying numbers.
local TS, SS, Debris, RS, Lighting = game:GetService("TweenService"), game:GetService("SoundService"), game:GetService("Debris"), game:GetService("RunService"), game:GetService("Lighting")
local Shared = script.Parent.Parent.Shared
local Config, Theme = require(Shared.Config), require(Shared.Theme)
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
-- Built-in Roblox sounds shaped by pitch, so the game is not silent before you upload your own files (Config.Sounds)
local A = "rbxasset://sounds/"
local BASE: { [string]: { any } } = {
	click = { A .. "clickfast.wav", 1.5, 0.35 }, coin = { A .. "electronicpingshort.wav", 1.9, 0.22 }, hit = { A .. "swordslash.wav", 1.5, 0.12 }, crit = { A .. "swordlunge.wav", 1.2, 0.25 },
	crack = { A .. "snap.mp3", 0.8, 0.7 }, reveal = { A .. "victory.wav", 1.15, 0.5 }, rare = { A .. "victory.wav", 0.8, 0.7 }, buy = { A .. "electronicpingshort.wav", 1.25, 0.5 }, error = { A .. "clickfast.wav", 0.5, 0.6 },
	whoosh = { A .. "action_falling.mp3", 1.3, 0.6 }, rumble = { A .. "action_falling.mp3", 0.35, 0.9 }, boom = { A .. "collide.wav", 0.35, 1 }, splash = { A .. "impact_water.mp3", 1, 0.6 }, jump = { A .. "action_jump.mp3", 1.1, 0.5 },
	chime = { A .. "electronicpingshort.wav", 0.75, 0.5 }, wind = { A .. "action_falling.mp3", 0.75, 0.45 }, tick = { A .. "clickfast.wav", 2.1, 0.3 }, ice = { A .. "snap.mp3", 1.9, 0.6 },
}
local group = Instance.new("SoundGroup")
group.Name, group.Parent = "Sfx", SS
function Fx.sound(name: string, pitch: number?, volume: number?, at: BasePart?): Sound?
	if not Fx.sfx then return nil end
	local b = BASE[name]
	if not b then return nil end
	local s = Instance.new("Sound")
	local own = Config.Sounds[name]
	s.SoundId = if own and own ~= 0 then "rbxassetid://" .. own else b[1]
	s.PlaybackSpeed = (if own and own ~= 0 then 1 else b[2]) * (pitch or 1)
	s.Volume = b[3] * (volume or 1)
	s.SoundGroup = group
	s.RollOffMaxDistance = 160
	s.Parent = at or SS
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
	Debris:AddItem(s, 12)
	return s
end
-- a long sound that changes smoothly: returns set(volume, pitch) and stop(time)
function Fx.loop(name: string): ((number, number) -> (), (number) -> ())
	local b = BASE[name]
	local s = Instance.new("Sound")
	s.SoundId, s.Looped, s.Volume, s.SoundGroup, s.Parent = b[1], true, 0, group, SS
	if Fx.sfx then s:Play() end
	return function(v, p) s.Volume, s.PlaybackSpeed = v, math.max(p, 0.05) end, function(t)
		Fx.tween(s, t, { Volume = 0 })
		Debris:AddItem(s, t + 0.1)
	end
end

-- ---------- music: one track per zone, crossfade ----------
local tracks: { [string]: Sound } = {}
local current = ""
local NAMES = { "Meadow", "Beach", "Arcade", "Lava" }
function Fx.zoneMusic(world: number, zone: number)
	local base = if zone == 0 then "Hub" else NAMES[zone]
	local key = if Config.Music["W" .. world .. base] then "W" .. world .. base else base
	if key == current then return end
	current = key
	local id = Config.Music[key] or 0
	if id ~= 0 and not tracks[key] then
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Looped, s.Volume, s.Parent = key, "rbxassetid://" .. id, true, 0, SS
		-- every world plays the same calm themes in its own mood
		s.PlaybackSpeed = 1
		s:Play()
		tracks[key] = s
	end
	Fx.refreshMusic()
end
function Fx.refreshMusic(duck: number?)
	for k, s in tracks do
		Fx.tween(s, 2.5, { Volume = if k == current and Fx.music then 0.32 * (duck or 1) else 0 }, Enum.EasingStyle.Sine)
	end
end

-- ---------- particles ----------
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
function Fx.emitter(parent: Instance, o: any): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.Rate = SPARK, 0.8, 0
	for k, v in o do (e :: any)[k] = v end
	e.Parent = parent
	return e
end
Fx.SPARK, Fx.SMOKE = SPARK, SMOKE
local function puff(size: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(0.25, size), NumberSequenceKeypoint.new(1, 0) })
end
Fx.puff = puff
function Fx.burst(at: Vector3, color: Color3, n: number, speed: number, size: number, smoke: boolean?)
	if Fx.low then n = math.ceil(n / 3) end
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local e = Fx.emitter(a, { Color = ColorSequence.new(color), Size = puff(size), Speed = NumberRange.new(speed * 0.4, speed), Lifetime = NumberRange.new(0.4, 0.9), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -speed * 1.4, 0), Drag = 1.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Texture = if smoke then SMOKE else SPARK, LightEmission = if smoke then 0 else 0.8 })
	e:Emit(n)
	Debris:AddItem(a, 1.2)
end
-- flat studs that fly out and fall: breaking things, confetti
function Fx.chips(at: Vector3, color: Color3, n: number, speed: number, size: number)
	if Fx.low then n = math.ceil(n / 2) end
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Size = Vector3.one * size * (0.5 + math.random() * 0.8)
		p.Color = color:Lerp(Color3.new(1, 1, 1), math.random() * 0.25)
		p.Material, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = Enum.Material.SmoothPlastic, false, false, false, true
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
		b.Size, b.AlwaysOnTop, b.LightInfluence, b.MaxDistance = UDim2.fromScale(9, 3), true, 0, 220
		local l = Instance.new("TextLabel")
		l.Name, l.BackgroundTransparency, l.Size, l.AnchorPoint, l.Position, l.Font, l.TextScaled = "T", 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Theme.Font, true
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color, st.Parent = 2.5, Theme.Ink, l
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
local shake = 0
function Fx.shake(v: number) shake = math.max(shake, v) end
function Fx.shaken(): CFrame
	if shake < 0.01 then return CFrame.identity end
	shake *= 0.9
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
Fx.Sky = {
	{ amb = C(178, 184, 200), out = C(186, 192, 206), top = C(255, 246, 224), fog = C(168, 210, 255), fogs = C(214, 235, 255), density = 0.16, clock = 14.2, bright = 3.2, tint = C(255, 252, 245), sat = 0.24 },
	{ amb = C(150, 142, 196), out = C(158, 152, 204), top = C(214, 206, 255), fog = C(38, 24, 78), fogs = C(96, 60, 170), density = 0.15, clock = 0, bright = 2.7, tint = C(236, 232, 255), sat = 0.28 },
	{ amb = C(176, 192, 212), out = C(184, 200, 220), top = C(232, 246, 255), fog = C(196, 224, 246), fogs = C(238, 248, 255), density = 0.2, clock = 10.5, bright = 2.8, tint = C(240, 250, 255), sat = 0.2 },
	{ amb = C(190, 134, 122), out = C(196, 138, 122), top = C(255, 176, 128), fog = C(74, 18, 12), fogs = C(214, 72, 26), density = 0.22, clock = 17.6, bright = 2.7, tint = C(255, 232, 218), sat = 0.26 },
	{ amb = C(188, 178, 180), out = C(200, 190, 190), top = C(255, 240, 206), fog = C(255, 226, 206), fogs = C(255, 246, 230), density = 0.16, clock = 9.2, bright = 3.1, tint = C(255, 248, 240), sat = 0.22 },
} :: { any }
function Fx.mood(w: number, t: number)
	local m = Fx.Sky[w]
	local cc, at, bloom = get("ColorCorrectionEffect"), get("Atmosphere"), get("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.45, 22, 1.7
	Fx.tween(Lighting, t, { Ambient = m.amb, OutdoorAmbient = m.out, ColorShift_Top = m.top, Brightness = m.bright, ClockTime = m.clock }, Enum.EasingStyle.Sine)
	Fx.tween(at, t, { Density = m.density, Color = m.fog, Decay = m.fogs, Haze = 0.6, Glare = 0.1 }, Enum.EasingStyle.Sine)
	Fx.tween(cc, t, { TintColor = m.tint, Saturation = m.sat, Contrast = 0.1, Brightness = 0.02 }, Enum.EasingStyle.Sine)
end
return Fx
