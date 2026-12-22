--!strict
-- Trips between worlds. A black hole opens in front of the player and pulls everything in, the flight goes through a winding wormhole
-- in the colours of the next world while that world is being built, and a second hole throws the player out above the ground.
-- One camera move from the first to the last moment; it ends exactly where the camera of the player takes over.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.ui.Kit)
local Body = require(script.Parent.Body)
local Mesh = require(script.Parent.Mesh)
local Theme = require(Shared.Theme)
local BODY = require(Shared.Config).BodyScale
local FEET = 3 * BODY -- from the middle of the player down to the ground
local T = {}
T.busy = false
T.down = false
T.gui = nil :: Frame?
local smooth = Fx.smooth
local C = Color3.fromRGB
local STYLE = {
	{ name = "STUD ISLAND", a = C(60, 200, 90), b = C(255, 214, 60), fade = C(150, 225, 255), text = "Riding the stud storm" },
	{ name = "METEOR STATION", a = C(150, 90, 255), b = C(80, 220, 255), fade = C(20, 8, 48), text = "Leaving the atmosphere" },
	{ name = "FROST FACTORY", a = C(130, 220, 255), b = C(255, 255, 255), fade = C(226, 244, 255), text = "Frozen solid" },
	{ name = "INFERNO", a = C(255, 90, 20), b = C(255, 200, 40), fade = C(40, 6, 2), text = "Falling into the abyss" },
	{ name = "PARADISO", a = C(255, 220, 110), b = C(255, 255, 255), fade = C(255, 250, 232), text = "Rising above the clouds" },
}
T.Style = STYLE
local folder: Folder
local trip: Frame? = nil
local function part(size: Vector3, color: Color3, neon: boolean?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = size, color, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end
local function hold(arms: number, legs: number, head: number, wave: number)
	Body.fly = { arms = arms, legs = legs, head = head, wave = wave, k = if Body.fly then Body.fly.k else 0 }
end

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, floor, max, min = math.sin, math.cos, math.pi, math.floor, math.max, math.min
-- things of the next world that float in the wormhole
local THINGS = { { "Crate", "CubeTree", "Rock" }, { "Meteor", "AlienB", "CrystalPink" }, { "SnowPine", "IceSpike", "CrystalMint" }, { "FireTree", "RockHell", "CrystalRed" }, { "GoldTree", "CloudRock", "CrystalGold" } }
local BLACK = C(4, 2, 10)
type Group = { p: { BasePart }, off: { CFrame } }
local function group(name: string, scale: number, a: Color3, b: Color3): Group?
	local m = Mesh.get("Props", name)
	if not m or not folder.Parent then return nil end
	local parts, off = Mesh.place(m, CF(0, 8000, 0), Vector3.one * scale, folder), {}
	for i, it in m.items do
		off[i] = CF(it.offset * scale)
		local p = parts[i]
		p.CastShadow = false
		if it.neon and string.sub(name, 1, 4) == "Worm" then
			local c = p.Color
			p.Color = if c.R > 0.9 and c.G > 0.9 then b:Lerp(Color3.new(1, 1, 1), 0.7) elseif c.R > c.G then a else b
			p.Name = if c.R > 0.9 and c.G > 0.9 then "Light" else "Arm"
		end
	end
	return { p = parts, off = off }
end
local parts, frames = {} :: { BasePart }, {} :: { CFrame }
local function put(g: Group?, cf: CFrame)
	if not g then return end
	for i, p in g.p do table.insert(parts, p); table.insert(frames, cf * g.off[i]) end
end
local function flush()
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	table.clear(parts); table.clear(frames)
end
local function dice(a: number, b: number): number return sin(a * 12.9898 + b * 78.233) * 43758.5453 % 1 end
local function resize(g: Group?, name: string, s: number)
	local m = g and Mesh.get("Props", name)
	if not m or not g then return end
	for i, it in m.items do g.p[i].Size = it.part.Size * max(s, 0.01); g.off[i] = CF(it.offset * s) end
end

-- ---------- 1: the black hole opens and swallows everything around. f(k) moves it all, k = 0..1
local function swallow(at: CFrame, start: CFrame, st: any): (number) -> (CFrame, CFrame, number)
	local P0 = at.Position
	local H = P0 + at.LookVector * 20 + V(0, 19, 0) -- the hole
	local dir = (H - P0).Unit
	local face = CFrame.lookAt(H, P0)
	local core = part(Vector3.one, BLACK, false, Enum.PartType.Ball)
	core.Reflectance = 0
	local disc, back = group("WormDisc", 1, st.a, st.b), group("WormDisc", 1, st.b, st.a)
	local bits = {}
	for i = 1, if Fx.low then 26 else 70 do
		local a, r = dice(i, 1) * pi * 2, 4 + 26 * dice(i, 2)
		bits[i] = { p = part(Vector3.one * (0.5 + 1.3 * dice(i, 3)), if i % 3 == 0 then st.b elseif i % 3 == 1 then st.a else C(236, 240, 255), i % 4 == 0), at = P0 + V(cos(a) * r, -FEET - 0.6, sin(a) * r), t = 0.08 + 0.5 * r / 30 + 0.12 * dice(i, 4), turn = (0.6 + dice(i, 5)) * 5 }
	end
	local rays = {}
	for i = 1, if Fx.low then 8 else 22 do rays[i] = part(V(0.14, 0.14, 7), if i % 2 == 0 then st.a else st.b, true) end
	local boomed = false
	hold(1.5, 0.35, -0.3, 0.3)
	return function(k: number): (CFrame, CFrame, number)
		local now = os.clock()
		local grow = smooth(k / 0.3) * (1 + 0.14 * sin(min(k / 0.42, 1) * pi)) -- jumps open with a small swing
		local pulse = 1 + 0.03 * sin(now * 9)
		core.Size = Vector3.one * max(9.4 * grow * pulse, 0.05)
		core.CFrame = CF(H)
		resize(disc, "WormDisc", grow * 1.15 * pulse); resize(back, "WormDisc", grow * 1.6)
		put(disc, face * A(0.35, 0.25, 0) * A(0, 0, now * 3.4))
		put(back, face * CF(0, 0, 0.8) * A(0.35, 0.25, 0) * A(0, 0, now * 1.7 + 1))
		if k > 0.05 and not boomed then boomed = true; Fx.sound("boom", 0.55, 0.8); Fx.shake(0.5) end
		if k < 0.8 then Fx.shake(0.06 + 0.22 * k) end
		-- pieces of the ground tear loose and spiral in
		for _, b in bits do
			local q = math.clamp((k - b.t) / 0.36, 0, 1)
			local f = q * q * (3 - 2 * q)
			local line = b.at:Lerp(H, f * f)
			local side = face * A(0, 0, now * 2 + b.turn) * V(1, 0, 0)
			b.p.CFrame = CF(line + (side - H) * 7 * sin(q * pi) + V(0, 1.4 * smooth(q * 4), 0)) * A(b.turn * q * 3, b.turn, b.turn * q * 2)
			b.p.Transparency = if q <= 0 or q >= 1 then 1 else 0
		end
		for i, r in rays do -- lines of light run into the hole
			local q = (dice(i, 7) + now * (0.9 + 1.4 * k)) % 1
			local a = i * 2.4
			local far = face * A(0, 0, a) * CF(6 + 16 * dice(i, 8), 0, -34 + 6 * dice(i, 9))
			local p = far.Position:Lerp(H, q * q)
			r.CFrame = CFrame.lookAt(p, H)
			r.Transparency = 1 - smooth((k - 0.12) * 5) * sin(q * pi) * 0.9
		end
		-- the player holds out for a moment, then flies in on a spiral
		local lift, pull = smooth(k / 0.45), math.clamp((k - 0.36) / 0.6, 0, 1)
		local f = pull * pull * (0.35 + 0.65 * pull)
		local p = (P0 + V(sin(now * 5) * 0.25 * lift, 3.2 * lift, 0)):Lerp(H, f)
		local spiral = face * A(0, 0, 9 * f) * V(1, 0, 0) - H
		p += spiral * 5.5 * sin(math.clamp(f, 0, 1) * pi)
		local tilt = CFrame.lookAt(Vector3.zero, dir) * A(-pi / 2, 0, 0) -- head first into the hole
		local turn = at.Rotation:Lerp(tilt.Rotation, smooth(pull * 1.7)) * A(0, 14 * f * f, 0)
		if Body.fly then Body.fly.arms, Body.fly.legs = 1.5 + 1.2 * pull, 0.35 - 0.1 * pull end
		-- the camera swings around the player and dives in behind
		local wide = CFrame.lookAt(P0 - at.LookVector * 17 + at.RightVector * 9 * (1 - 0.4 * k) + V(0, 6, 0), P0:Lerp(H, 0.45) + V(0, 1, 0))
		local dive = smooth((k - 0.5) / 0.5)
		local tail = H - dir * (26 * (1 - dive) + 0.5) + at.RightVector * 3 * (1 - dive)
		local shot = wide:Lerp(CFrame.lookAt(tail, H + dir * 8) * A(0, 0, 0.9 * dive), dive)
		return CF(p) * turn, start:Lerp(shot, smooth(k / 0.42)), 70 + 10 * smooth(k * 2) + 28 * dive
	end
end

-- ---------- 2: the wormhole. A real winding tube, the rings stand still and the camera flies through them
local PLACE = V(0, 9000, 0) -- far above all worlds
local LONG, TURN = 14, math.rad(40)
local function path(s: number): Vector3
	return PLACE + V(26 * sin(s / 105) + 9 * sin(s / 47 + 1), 20 * sin(s / 88 + 2) + 8 * sin(s / 39), -s)
end
local function along(s: number): CFrame
	return CFrame.lookAt(path(s), path(s + 3))
end
local function wormhole(w: number, st: any): (number, number, number) -> ()
	local N = if Fx.low then 12 else 22
	local rings: { any } = {}
	local wall = st.a:Lerp(BLACK, 0.45)
	for i = 1, N do
		local g = group("WormTube", 1, st.a, st.b)
		if g then
			for _, p in g.p do if p.Name ~= "Light" and p.Name ~= "Arm" then p.Color = wall end end
			rings[i] = { g = g, at = -1 }
		end
	end
	local things = {}
	for i = 1, if Fx.low then 6 else 15 do
		local name = THINGS[w][i % 3 + 1]
		local g = group(name, 0.32 + 0.3 * dice(i, 1), st.a, st.b)
		if g then table.insert(things, { g = g, i = i }) end
	end
	local lines = {}
	for i = 1, if Fx.low then 14 else 46 do lines[i] = part(V(0.13, 0.13, 10 + 8 * dice(i, 2)), if i % 3 == 0 then Color3.new(1, 1, 1) elseif i % 3 == 1 then st.a else st.b, true) end
	local eye = part(Vector3.one * 58, BLACK, true, Enum.PartType.Ball) -- the light at the end
	local lamp = part(Vector3.one, st.b)
	lamp.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = st.b:Lerp(Color3.new(1, 1, 1), 0.4), 46, 2.4, false, lamp
	-- s: where the camera is, light: 0 deep inside .. 1 at the exit
	return function(s: number, speed: number, light: number)
		local now = os.clock()
		local first = floor(s / LONG) - 1
		for i, r in rings do
			local n = first + (i - first) % N
			if n ~= r.at then
				r.at = n
				put(r.g, along(n * LONG) * A(0, 0, -n * TURN))
			end
			-- waves of light run through the walls
			local k = max(0, sin(n * 0.8 - now * 7)) ^ 3
			for _, p in r.g.p do if p.Name == "Light" then p.Color = st.b:Lerp(Color3.new(1, 1, 1), 0.25 + 0.75 * k) end end
		end
		for _, x in things do
			local i = x.i
			local gap = N * LONG - 20
			local at = (i / #things * gap - s * 0.82) % gap -- they drift slower than the camera
			local q = along(s + at)
			local a = i * 2.4 + now * (0.3 + 0.3 * dice(i, 4))
			local far = 9 + 5 * dice(i, 5)
			put(x.g, q * CF(cos(a) * far, sin(a) * far, 0) * A(now * (0.6 + dice(i, 6)), i, now * 0.7))
		end
		for i, p in lines do
			local gap = 190
			local at = (i / #lines * gap - s * 1.7) % gap - 6
			local a, far = i * 2.39, 6 + 11 * dice(i, 3)
			table.insert(parts, p)
			table.insert(frames, along(s + at) * CF(cos(a) * far, sin(a) * far, 0))
			p.Transparency = 1 - 0.85 * math.clamp((speed - 60) / 160, 0, 1)
		end
		eye.Color = BLACK:Lerp(st.fade, min(1, light * 2.2))
		eye.CFrame = CF(path(s + (N - 2) * LONG * (1 - 0.94 * light * light)))
		lamp.CFrame = along(s + 14)
		flush()
	end
end

function T.reset() -- after an error nothing stays on the screen
	T.busy, T.down, Body.fly = false, false, nil
	if trip then trip:Destroy() end
	if folder then folder:Destroy() end
end
-- go: changes the world (server + build), returns the landing CFrame. It may take as long as it needs.
function T.play(w: number, go: () -> CFrame?): boolean
	if T.busy then return false end
	local me = Players.LocalPlayer
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not char or not root then return false end
	T.busy = true
	local cam = workspace.CurrentCamera
	local gui = Kit.new("Frame", { Name = "Trip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = T.gui }) :: Frame
	trip = gui
	local st = STYLE[w]
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Travel", workspace
	local home = folder
	root.Anchored = true
	local set, stop = Fx.loop("wind")
	local deep, still = Fx.loop("rumble")
	Fx.refreshMusic(0.25)
	local at0 = CF(root.Position) * A(0, select(2, root.CFrame:ToOrientation()), 0)
	local start, fov0 = cam.CFrame, cam.FieldOfView
	local zoom = math.clamp((start.Position - root.Position).Magnitude, 9, 34)
	local cover = Kit.new("Frame", { BackgroundColor3 = BLACK, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = gui })
	-- two dark bars like in the cinema
	local bars = {}
	for i = 0, 1 do bars[i + 1] = Kit.new("Frame", { Name = "Bar", BackgroundColor3 = Color3.new(), Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), ZIndex = 31, Parent = gui }) end
	local function frame(k: number) for _, b in bars do b.Size = UDim2.fromScale(1, 0.085 * k) end end
	local title = Kit.text(st.name, 74, { Position = UDim2.new(0, 0, 0.5, -210), Outline = 5, TextTransparency = 1, ZIndex = 32, Parent = gui })
	local sub = Kit.text(st.text, 27, { Position = UDim2.new(0, 0, 0.5, -126), TextTransparency = 1, ZIndex = 32, Parent = gui })
	for _, l in { title, sub } do l.UIStroke.Transparency = 1 end
	cam.CameraType = Enum.CameraType.Scriptable
	Body.fly = { arms = 0, legs = 0, head = 0, wave = 0, k = 0 }
	-- the parts of the tube are made while the hole opens, so that nothing waits later
	task.spawn(function() Mesh.get("Props", "WormTube"); for _, n in THINGS[w] do Mesh.get("Props", n) end end)
	local move = swallow(at0, start, st)
	Fx.sound("chime", 0.45, 1)
	Fx.run(3.1, function(k)
		if Body.fly then Body.fly.k = smooth(k * 3) end
		local body, eye, fov = move(k)
		flush()
		root.CFrame, cam.CFrame = body, eye
		cam.FieldOfView = fov0 + (fov - fov0) * smooth(k / 0.3)
		frame(smooth(k / 0.35))
		set(0.1 + 0.8 * k, 0.5 + 0.9 * k * k); deep(0.2 + 0.7 * smooth(k * 1.6), 0.6 + 0.5 * k)
		cover.BackgroundTransparency = 1 - smooth((k - 0.9) / 0.1)
	end)
	cover.BackgroundTransparency = 0
	home:ClearAllChildren()
	local fly = wormhole(w, st)
	hold(2.5, 0.28, -0.25, 0.22)
	Fx.sound("whoosh", 0.7, 1)
	local landing: CFrame? = nil
	local ready = false
	task.spawn(function()
		landing = go()
		ready = true
	end)
	Fx.mood(w, 1.2)
	task.delay(0.5, function()
		for _, l in { title, sub } do
			Fx.tween(l, 0.7, { TextTransparency = 0 })
			Fx.tween(l.UIStroke, 0.7, { Transparency = 0 })
		end
	end)
	local t0, last, s, speed, out = os.clock(), os.clock(), 0, 40, nil :: number?
	local END = 0.95
	local beat = 0
	while true do
		local now = os.clock()
		local t, dt = now - t0, min(now - last, 0.05)
		last = now
		local light = if out then math.clamp((now - out) / END, 0, 1) else 0
		local want = if out then 330 else 175 + 55 * sin(t * 0.9)
		speed += (want - speed) * (1 - math.exp(-dt * (if out then 3.5 else 1.6)))
		s += speed * dt
		fly(s, speed, light)
		local warp = math.clamp((speed - 60) / 240, 0, 1)
		-- camera: always looks a little ahead into the bend and rolls with it
		local eye = along(s)
		local ahead = path(s + 34)
		local roll = 0.9 * cos(min(t, 1.2) / 1.2 * pi / 2) + 0.55 * sin(t * 0.75) + 0.12 * t
		cam.CFrame = CFrame.lookAt((eye * CF(3.2 * sin(t * 0.8), 2.6 * cos(t * 0.63), 0)).Position, ahead) * A(0, 0, roll)
		cam.FieldOfView = 80 + 18 * warp + 18 * (1 - smooth(t / 0.9)) + 14 * light
		-- the player tumbles in, steadies and flies head first, with a barrel roll now and then
		local near = 17 - 5 * warp + 30 * light * light
		local wild = 1 - smooth(t / 1.4)
		local spin = roll + smooth((t % 3.4 - 1.6) / 0.9) * pi * 2
		root.CFrame = along(s + near) * CF(2.6 * sin(t * 1.5), -1.6 + 1.9 * cos(t * 1.15), 0) * A(0, 0, spin) * A(-pi / 2 + 0.25 * sin(t * 1.9) + wild * 5, wild * 7, 0)
		if t - beat > 1.7 then beat = t; Fx.sound("whoosh", 0.55 + 0.25 * dice(floor(t), 1), 0.5) end
		Fx.shake(0.05 + 0.1 * warp)
		set(0.45 + 0.4 * warp, 0.7 + 0.7 * warp + 0.5 * light); deep(0.5, 0.7 + 0.5 * light)
		if not out and ready and t > 3.4 then
			out = now
			Fx.sound("chime", 0.8, 0.9)
			for _, l in { title, sub } do
				Fx.tween(l, 0.5, { TextTransparency = 1 })
				Fx.tween(l.UIStroke, 0.5, { Transparency = 1 })
			end
		end
		if out then
			cover.BackgroundColor3 = st.fade
			cover.BackgroundTransparency = 1 - smooth((light - 0.62) / 0.38)
			if light >= 1 then break end
		else
			cover.BackgroundTransparency = smooth(t / 0.7)
		end
		RunS.RenderStepped:Wait()
	end
	-- ---------- 3: out of the second hole and down to the ground, the same movement slows down and stops at the camera of the player
	cover.BackgroundTransparency = 0
	home:ClearAllChildren()
	local ok = landing ~= nil
	local at = landing or at0
	local soft = w == 5
	local tall = if soft then 74 else 92
	local H = at.Position + V(0, tall, 0) - at.LookVector * 6
	local core = part(Vector3.one, BLACK, false, Enum.PartType.Ball)
	local disc = group("WormDisc", 1, st.a, st.b)
	hold(if soft then 1.2 else 2.2, 0.3, 0.3, if soft then 0.08 else 0.35)
	local pitch = math.rad(18)
	local look = (at.LookVector * cos(pitch) - V(0, sin(pitch), 0)).Unit
	local focus = at.Position + V(0, 1.5, 0)
	local last_ = CFrame.lookAt(focus - look * zoom, focus)
	local high = H - at.LookVector * 7 + V(0, 5, 0)
	local mid = at.Position - at.LookVector * (zoom + 16) + at.RightVector * 13 + V(0, 34, 0)
	Fx.sound("whoosh", 0.9, 0.9)
	Fx.run(if soft then 3 else 2.15, function(k)
		local now = os.clock()
		local f = if soft then smooth(k) else (k / 0.86) ^ 2 -- falls faster and faster, stands a moment before the camera arrives
		f = min(f, 1)
		local p = H:Lerp(at.Position, f)
		root.CFrame = CF(p) * at.Rotation * A(-2.2 * (1 - smooth(f * 1.25)), (1 - f) * 6, 0)
		local close = 1 - smooth((k - 0.3) / 0.35)
		core.Size, core.CFrame = Vector3.one * max(13 * close, 0.05), CF(H + V(0, 4, 0))
		resize(disc, "WormDisc", 1.9 * close)
		put(disc, CF(H + V(0, 3, 0)) * A(pi / 2, 0, 0) * A(0, 0, now * 4))
		flush()
		local e = smooth(k)
		local eye = high:Lerp(mid, e):Lerp(mid:Lerp(last_.Position, e), e)
		local aim = p:Lerp(focus, smooth(k * 1.1))
		local shot = CFrame.lookAt(eye, aim, V(0, 1, 0):Lerp(at.LookVector, (1 - smooth(k * 1.6)) * 0.9))
		cam.CFrame = shot:Lerp(last_, smooth((k - 0.7) / 0.3))
		cam.FieldOfView = 106 + (70 - 106) * smooth(k * 1.15)
		cover.BackgroundTransparency = smooth(k / 0.24)
		frame(1 - smooth((k - 0.62) / 0.38))
		set(0.85 * (1 - f * 0.8), 1.4 - 0.6 * k); deep(0.4 * (1 - f), 0.8)
		if Body.fly then Body.fly.k = 1 - smooth((f - 0.8) / 0.2) end
		if f >= 1 and not T.down then
			T.down = true
			local foot = at.Position - V(0, FEET - 0.2, 0)
			Fx.sound(if soft then "chime" else "boom", if w == 3 then 1.5 else 1.1, 0.9)
			if not soft then Fx.shake(1.1) end
			Fx.burst(foot, st.a, 46, if soft then 14 else 34, 2.2)
			Fx.burst(foot, C(255, 255, 255), 22, 22, 4, true)
			Fx.chips(foot, st.b, 16, if soft then 16 else 42, 0.9)
			for i = 0, 1 do
				local ring = part(V(0.35, 2, 2), if i == 0 then st.b else Color3.new(1, 1, 1), true, Enum.PartType.Cylinder)
				ring.CFrame, ring.Transparency = CF(foot + V(0, 0.1 * i, 0)) * A(0, 0, pi / 2), 0.3
				Fx.tween(ring, 0.7 + 0.25 * i, { Size = V(0.35, 62 - 22 * i, 62 - 22 * i), Transparency = 1 }, Enum.EasingStyle.Quint)
			end
		end
	end)
	T.down = false
	stop(0.5); still(0.5)
	Body.fly = nil
	root.CFrame = at
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = false
	-- the shot has ended exactly at the place of the player's own camera
	cam.CFrame, cam.FieldOfView = last_, 70
	cam.CameraType = Enum.CameraType.Custom
	Fx.refreshMusic()
	T.busy = false
	gui:Destroy()
	task.delay(1.1, function() home:Destroy() end)
	return ok
end
return T
