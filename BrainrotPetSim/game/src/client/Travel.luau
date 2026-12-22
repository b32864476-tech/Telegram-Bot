--!strict
-- Trips between worlds. Every world takes the player in its own way, a themed tunnel plays while the next world is being built,
-- and the landing continues the same movement. Nothing cuts: camera, light, sound and colours always blend.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.ui.Kit)
local Body = require(script.Parent.Body)
local Theme = require(Shared.Theme)
local BODY = require(Shared.Config).BodyScale
local FEET = 3 * BODY -- from the middle of the player down to the ground
local T = {}
T.busy = false
T.gui = nil :: ScreenGui?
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

type Ctx = { root: BasePart, at: CFrame, cam: Camera, w: number, sound: (number, number) -> () }
-- the first two and a half seconds: how the world grabs the player. f(k) moves everything, k = 0..1
local Leave: { (Ctx) -> ((number) -> (CFrame, CFrame, number)) } = {}
local function ringAt(p: Vector3, i: number, n: number, r: number, a: number): Vector3
	local q = i / n * math.pi * 2 + a
	return p + Vector3.new(math.cos(q) * r, 0, math.sin(q) * r)
end
local function around(c: Ctx, yaw: number, up: number, d: number, look: Vector3): CFrame
	local base = c.at.Position
	local dir = (c.at * CFrame.Angles(0, yaw, 0)).LookVector
	return CFrame.lookAt(base + dir * d * (0.5 + 0.5 * BODY) + Vector3.new(0, up, 0), look)
end
-- 1: studs from the ground spin into a tornado
Leave[1] = function(c)
	local studs = {}
	for i = 1, if Fx.low then 24 else 60 do studs[i] = part(Vector3.one * (0.7 + math.random() * 1.1), (if i % 3 == 0 then STYLE[1].b elseif i % 3 == 1 then STYLE[1].a else C(60, 150, 255))) end
	hold(2.6, 0.3, 0.2, 0.25)
	return function(k: number): (CFrame, CFrame, number)
		local lift = 26 * k * k * k
		local p = c.at.Position + Vector3.new(0, lift, 0)
		for i, s in studs do
			local h = (i / #studs * 14 + os.clock() * 9) % 14
			local grow = smooth(k * 3 - i / #studs)
			s.CFrame = CFrame.new(ringAt(c.at.Position + Vector3.new(0, h - FEET + lift * 0.9, 0), i * 7, #studs, (3 + h * 0.45) * grow, os.clock() * (6 + 6 * k))) * CFrame.Angles(os.clock() * 4 + i, i, 0)
			s.Transparency = 1 - grow
		end
		return CFrame.new(p) * c.at.Rotation * CFrame.Angles(0, 22 * k * k, 0), around(c, 0.5 + k * 1.6, 3 + 6 * k, 15 + 3 * k, p), 70 + 14 * k
	end
end
-- 2: gravity switches off, everything floats, then space pulls
Leave[2] = function(c)
	local rocks, streaks = {}, {}
	for i = 1, 22 do rocks[i] = part(Vector3.new(1, 0.8, 1.2) * (0.5 + math.random()), C(90, 80, 120)) end
	for i = 1, if Fx.low then 14 else 36 do streaks[i] = part(Vector3.new(0.12, 9, 0.12), if i % 2 == 0 then STYLE[2].a else STYLE[2].b, true) end
	local hole = part(Vector3.new(0.6, 5, 5), C(10, 4, 26), false, Enum.PartType.Cylinder)
	local halo = part(Vector3.new(0.4, 6, 6), STYLE[2].a, true, Enum.PartType.Cylinder)
	hold(1.5, 0.35, -0.4, 0.18)
	return function(k: number): (CFrame, CFrame, number)
		local float = 4 * smooth(k / 0.55)
		local pull = smooth((k - 0.55) / 0.45)
		local p = c.at.Position + Vector3.new(math.sin(k * 6) * 0.6, float + 62 * pull * pull, 0)
		for i, r in rocks do
			local d = 5 + (i * 37 % 11)
			r.CFrame = CFrame.new(ringAt(c.at.Position, i * 5, 22, d * (1 - 0.7 * pull), k * 1.5) + Vector3.new(0, 0.5 - FEET + float * (0.6 + i % 3 * 0.4) + 70 * pull * pull, 0)) * CFrame.Angles(k * 3 + i, i, k * 2)
			r.Transparency = 1 - smooth(k * 6)
		end
		local up = c.at.Position + Vector3.new(0, 95, 0)
		local s = smooth(k / 0.6)
		hole.Size, halo.Size = Vector3.new(0.6, 34 * s, 34 * s), Vector3.new(0.4, 40 * s, 40 * s)
		hole.CFrame, halo.CFrame = CFrame.new(up) * CFrame.Angles(0, 0, math.pi / 2), CFrame.new(up + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		for i, q in streaks do
			local h = (i * 13.7 + os.clock() * (12 + 150 * pull)) % 90
			q.CFrame = CFrame.new(ringAt(c.at.Position + Vector3.new(0, h, 0), i * 3, 36, 9 + i % 4 * 3 - 6 * pull, i))
			q.Transparency = 1 - smooth((k - 0.2) * 2.5) * 0.9
		end
		return CFrame.new(p) * c.at.Rotation * CFrame.Angles(-1.1 * smooth(k * 1.3), 0, math.sin(k * 5) * 0.25), around(c, math.pi * 0.85, 1.2, 12 - 5 * pull, p + Vector3.new(0, 2 + 6 * pull, 0)), 70 + 26 * pull
	end
end
-- 3: frost climbs up the legs until the player stands in a block of ice
Leave[3] = function(c)
	local ice = part(Vector3.one, C(170, 226, 255))
	ice.Material, ice.Transparency = Enum.Material.Glass, 0.45
	local spikes = {}
	for i = 1, 26 do spikes[i] = part(Vector3.new(0.9, 5, 0.9), if i % 3 == 0 then C(255, 255, 255) else C(140, 214, 255)) end
	hold(0.5, 0.1, 0.35, 0.05)
	local done = false
	return function(k: number): (CFrame, CFrame, number)
		local g = smooth(k / 0.62)
		if g > 0.98 and not done then done = true; Fx.sound("ice", 0.8, 1); Fx.shake(0.5); Fx.burst(c.at.Position, C(255, 255, 255), 40, 20, 1.4) end
		if Body.fly then Body.fly.wave = 0.09 * (1 - g) end
		local lift = 34 * smooth((k - 0.68) / 0.32) ^ 2
		local p = c.at.Position + Vector3.new(math.sin(os.clock() * 60) * 0.06 * (1 - g), lift, 0)
		ice.Size = Vector3.new(6.4, 7.4 * math.max(g, 0.02), 5) * BODY
		ice.CFrame = CFrame.new(p + Vector3.new(0, (-3.4 + 3.7 * g) * BODY, 0)) * c.at.Rotation
		for i, s in spikes do
			local a = smooth(k * 3.2 - i / 26 * 1.6)
			local at = ringAt(c.at.Position, i, 26, 5.5 * BODY + i % 4 * 1.6, 0)
			s.Size = Vector3.new(1.1, (3 + i % 5) * math.max(a, 0.02), 1.1)
			s.CFrame = CFrame.new(at + Vector3.new(0, s.Size.Y / 2 - FEET, 0)) * CFrame.Angles(math.sin(i) * 0.35, i, math.cos(i * 2) * 0.35)
			s.Transparency = 1 - a * 0.9
		end
		return CFrame.new(p) * c.at.Rotation * CFrame.Angles(0, 3 * smooth((k - 0.66) / 0.34), 0), around(c, -0.5 + k * 0.9, 1.5 + 3 * k, 15 - 4 * g, p), 70 - 14 * g + 22 * smooth((k - 0.7) / 0.3)
	end
end
-- 4: the floor cracks, glows and falls away under the player
Leave[4] = function(c)
	local tiles, glow = {}, part(Vector3.new(27, 0.3, 27), C(255, 90, 10), true)
	local y = c.at.Position.Y - FEET
	local pit = part(Vector3.new(60, 27, 27), C(22, 4, 2), false, Enum.PartType.Cylinder)
	pit.CFrame = CFrame.new(c.at.Position.X, y - 30.2, c.at.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	for x = -4, 4 do
		for z = -4, 4 do
			local d = math.sqrt(x * x + z * z)
			if d < 4.6 then
				local p = part(Vector3.new(2.9, 1.4, 2.9), C(66, 26, 22):Lerp(C(30, 12, 12), math.random()))
				table.insert(tiles, { p = p, at = Vector3.new(c.at.Position.X + x * 3, y - 0.45, c.at.Position.Z + z * 3), t = 0.42 + d * 0.055 + math.random() * 0.05, r = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5 })
			end
		end
	end
	hold(0.9, 0.3, 0.5, 0.1)
	local gone = false
	return function(k: number): (CFrame, CFrame, number)
		local open = smooth(k / 0.4)
		glow.CFrame = CFrame.new(c.at.Position.X, y - 1 - 40 * smooth((k - 0.42) / 0.58), c.at.Position.Z)
		glow.Transparency = 1 - open
		if k < 0.45 then Fx.shake(0.15 + k * 1.3) end
		if k > 0.45 and not gone then
			gone = true
			hold(2.7, 0.5, -0.3, 0.55)
			Fx.sound("boom", 0.9, 1)
			Fx.sound("crack", 0.5, 1)
			Fx.burst(Vector3.new(c.at.Position.X, y, c.at.Position.Z), C(255, 130, 30), 60, 40, 2)
		end
		for _, q in tiles do
			local f = math.max(0, k - q.t) * 2.6
			local crack = if f == 0 then math.sin(os.clock() * 40 + q.t * 90) * 0.12 * open else 0
			q.p.CFrame = CFrame.new(q.at + Vector3.new(0, 0.12 * open + crack - 46 * f * f, 0)) * CFrame.Angles(q.r.X * f, q.r.Y * f * 0.3, q.r.Z * f)
			q.p.Transparency = 1 - smooth(k * 9)
		end
		local f = math.max(0, k - 0.5) * 2
		local p = c.at.Position + Vector3.new(0, -52 * f * f, 0)
		local e = smooth((k - 0.5) * 2)
		local eye = around(c, 2.6 + 0.5 * k, 7 - 2 * open, 14, c.at.Position)
		return CFrame.new(p) * c.at.Rotation * CFrame.Angles(1.0 * e, 0, 0.3 * e), CFrame.lookAt(eye.Position:Lerp(c.at.Position + Vector3.new(0.5, 8, 0.5), e), p), 70 + 24 * e
	end
end
-- 5: a beam of light, golden rings, wings, slow ascent
Leave[5] = function(c)
	local beam = part(Vector3.new(120, 0.1, 0.1), C(255, 236, 160), true, Enum.PartType.Cylinder)
	local rings, plumes = {}, {}
	for i = 1, 5 do
		for q = 1, 14 do
			rings[(i - 1) * 14 + q] = part(Vector3.new(1.5, 0.28, 0.5), STYLE[5].a, true)
		end
	end
	for s = -1, 1, 2 do
		for i = 1, 6 do table.insert(plumes, { p = part(Vector3.new(0.5, 3.4 + i * 0.5, 0.14), C(255, 252, 240), true), s = s, i = i }) end
	end
	hold(1.1, 0.12, -0.35, 0.08)
	return function(k: number): (CFrame, CFrame, number)
		local g = smooth(k * 2.4)
		beam.Size = Vector3.new(120, 11 * g + 0.1, 11 * g + 0.1)
		beam.CFrame = CFrame.new(c.at.Position + Vector3.new(0, 56, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		beam.Transparency = 1 - 0.28 * g
		local p = c.at.Position + Vector3.new(0, 1.5 * g + 44 * smooth((k - 0.35) / 0.65) ^ 2, 0)
		for n, r in rings do
			local i, q = (n - 1) // 14, (n - 1) % 14
			local a = q / 14 * math.pi * 2 + os.clock() * (if i % 2 == 0 then 1.4 else -1.4)
			local rad = 7 - i * 0.6
			r.CFrame = CFrame.new(p + Vector3.new(math.cos(a) * rad, (i * 3.2 + os.clock() * 5) % 16 - 7, math.sin(a) * rad)) * CFrame.Angles(0, -a + math.pi / 2, 0)
			r.Transparency = 1 - g * 0.95
		end
		local body = CFrame.new(p) * c.at.Rotation * CFrame.Angles(0, 5 * k * k, 0)
		local wing = smooth((k - 0.2) / 0.3)
		for _, w in plumes do
			local a = (0.35 + w.i * 0.24) * wing + math.sin(os.clock() * 5) * 0.16
			w.p.CFrame = body * CFrame.new(w.s * 0.6, 0.8, 0.7) * CFrame.Angles(0, 0, -w.s * a) * CFrame.new(0, w.p.Size.Y / 2 * wing, 0.05 * w.i)
			w.p.Transparency = 1 - wing
		end
		return body, around(c, 0.3 - k * 0.9, 1 + 4 * (1 - k), 14 + 5 * k, p + Vector3.new(0, 1, 0)), 70 + 8 * k
	end
end

local PLACE = Vector3.new(0, 9000, 0) -- the tunnel stands far above all worlds
-- moving tunnel; returns a function of (time, speed)
local function tunnel(w: number, c: Ctx): (number, number) -> CFrame
	local st = STYLE[w]
	local axis = if w == 4 then Vector3.new(0, 1, 0) elseif w == 2 or w == 1 then Vector3.new(0, 0, 1) else Vector3.new(0, -1, 0) -- where the walls run to
	local frame = CFrame.lookAt(PLACE, PLACE - axis, if math.abs(axis.Y) > 0.5 then Vector3.zAxis else Vector3.yAxis)
	local bits = {}
	local N, SEG = if Fx.low then 10 else 18, 12
	for i = 1, N do
		for q = 1, SEG do
			if (i + q) % 3 == 0 and w ~= 2 then continue end
			local neon = (i + q) % 4 == 0 or w == 2 or w == 5
			local size = if w == 1 then Vector3.new(4, 4, 4) elseif w == 2 then Vector3.new(0.35, 0.35, 12) elseif w == 3 then Vector3.new(2.6, 2.6, 9) elseif w == 4 then Vector3.new(6, 3, 8) else Vector3.new(5, 0.5, 1.4)
			local col = if neon then (if q % 2 == 0 then st.a else st.b) elseif w == 4 then C(58, 20, 16) elseif w == 3 then C(150, 206, 240) else (if q % 2 == 0 then st.a else C(60, 130, 240))
			local p = part(size * (0.75 + math.random() * 0.5), col, neon)
			table.insert(bits, { p = p, i = i, a = q / SEG * math.pi * 2 + (if w == 1 then i * 0.35 elseif w == 2 then math.random() * 0.5 else 0), r = (if w == 2 then 10 + math.random() * 16 else 17 + math.random() * 3), s = math.random() * 6 })
		end
	end
	local gap = 15
	return function(run: number, _: number): CFrame
		for _, b in bits do
			local z = (b.i * gap + run) % (N * gap) - N * gap * 0.55
			local a = b.a + (if w == 1 then os.clock() * 0.9 elseif w == 5 then os.clock() * 0.5 else os.clock() * 0.12)
			b.p.CFrame = frame * CFrame.new(math.cos(a) * b.r, math.sin(a) * b.r, z) * CFrame.Angles(0, 0, a) * (if w == 1 then CFrame.Angles(os.clock() * 2 + b.s, b.s, 0) elseif w == 3 then CFrame.Angles(0.5, 0, 0) else CFrame.identity)
		end
		return frame
	end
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
	local gui = T.gui :: ScreenGui
	local st = STYLE[w]
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Travel", workspace
	root.Anchored = true
	local set, stop = Fx.loop(if w == 4 then "rumble" else "wind")
	Fx.refreshMusic(0.25)
	local c: Ctx = { root = root, at = CFrame.new(root.Position) * CFrame.Angles(0, select(2, root.CFrame:ToOrientation()), 0), cam = cam, w = w, sound = set }
	local cover = Kit.new("Frame", { BackgroundColor3 = st.fade, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = gui })
	local title = Kit.text(st.name, 74, { Position = UDim2.new(0, 0, 0.5, -210), Outline = 5, TextTransparency = 1, ZIndex = 32, Parent = gui })
	local sub = Kit.text(st.text, 27, { Position = UDim2.new(0, 0, 0.5, -126), TextTransparency = 1, ZIndex = 32, Parent = gui })
	for _, l in { title, sub } do l.UIStroke.Transparency = 1 end
	local start, fov0 = cam.CFrame, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	Body.fly = { arms = 0, legs = 0, head = 0, wave = 0, k = 0 }
	local move = Leave[w](c)
	if w == 5 then Fx.sound("chime", 1, 1); Fx.sound("chime", 1.5, 0.7) elseif w == 3 then Fx.sound("ice", 1.2, 0.8) elseif w == 2 then Fx.sound("chime", 0.5, 1) end
	Fx.run(if w == 4 then 3 else 2.8, function(k)
		if Body.fly then Body.fly.k = smooth(k * 3) end
		local body, eye, fov = move(k)
		root.CFrame = body
		local blend = smooth(k / 0.3) -- from the player's own camera into the shot
		cam.CFrame = start:Lerp(eye, blend)
		cam.FieldOfView = fov0 + (fov - fov0) * blend
		set(0.15 + 0.75 * k, (if w == 4 then 0.3 else 0.6) + 0.9 * k * k)
		cover.BackgroundTransparency = 1 - smooth((k - 0.8) / 0.2)
	end)
	-- tunnel
	folder:ClearAllChildren()
	local steps = tunnel(w, c)
	hold(if w == 3 then 0.6 else 2.2, 0.4, -0.2, if w == 4 then 0.5 elseif w == 5 then 0.12 else 0.3)
	Fx.sound("whoosh", 0.8, 0.9)
	local landing: CFrame? = nil
	local ready = false
	task.spawn(function()
		landing = go()
		ready = true
	end)
	Fx.mood(w, 1.6)
	for _, l in { title, sub } do
		Fx.tween(l, 0.7, { TextTransparency = 0 })
		Fx.tween(l.UIStroke, 0.7, { Transparency = 0 })
	end
	local t0, last, run, out = os.clock(), os.clock(), 0, nil :: number?
	while true do
		local now = os.clock()
		local t, dt = now - t0, math.min(now - last, 0.05)
		last = now
		run += dt * (150 + 90 * math.sin(t * 0.8)) * (if w == 5 then 0.45 else 1)
		local frame = steps(run, dt)
		local spin = t * (if w == 4 then 0.9 elseif w == 1 then 2 else 0.35)
		root.CFrame = frame * CFrame.new(math.sin(t * 1.7) * 1.4, math.cos(t * 1.3) * 1.1, -6) * CFrame.Angles(if w == 2 then -1.2 else -math.pi / 2, 0, 0) * CFrame.Angles(0, spin, 0)
		cam.CFrame = frame * CFrame.new(math.sin(t * 0.9) * 2, math.cos(t * 0.7) * 2, 9) * CFrame.Angles(0, 0, math.sin(t * 0.6) * 0.25)
		cam.FieldOfView = 84 + 8 * math.sin(t * 1.1)
		if w == 4 then Fx.shake(0.12) end
		if not out and ready and t > 2.6 then out = now end
		local fade = smooth(t / 0.55)
		if out then fade = math.min(fade, 1 - smooth((now - out) / 0.6)) end
		cover.BackgroundTransparency = fade
		if out and now - out > 0.62 then break end
		RunS.RenderStepped:Wait()
	end
	for _, l in { title, sub } do
		Fx.tween(l, 0.9, { TextTransparency = 1 })
		Fx.tween(l.UIStroke, 0.9, { Transparency = 1 })
	end
	-- landing: the same movement ends on the ground of the new world
	folder:ClearAllChildren()
	local ok = landing ~= nil
	local at = landing or c.at
	local from = at.Position + Vector3.new(0, if w == 4 then 70 else 90, 0)
	hold(if w == 5 then 1.1 else 2.5, 0.3, 0.3, if w == 5 then 0.08 else 0.4)
	local block: Part? = nil
	if w == 3 then
		block = part(Vector3.new(6.4, 7.4, 5), C(170, 226, 255));
		(block :: Part).Material, (block :: Part).Transparency = Enum.Material.Glass, 0.45
	end
	local back = -at.LookVector
	Fx.run(if w == 5 then 2.6 else 1.35, function(k)
		local f = if w == 5 then 1 - (1 - k) ^ 3 else k * k
		local p = from:Lerp(at.Position, f)
		root.CFrame = CFrame.new(p) * at.Rotation * CFrame.Angles(0, (1 - f) * 7, 0)
		if block then block.CFrame = root.CFrame * CFrame.new(0, 0.3, 0) end
		local eye = at.Position + back * (17 + 9 * (1 - k)) + Vector3.new(0, 7 + 10 * (1 - k), 0)
		cam.CFrame = CFrame.lookAt(eye, at.Position:Lerp(p, 0.55 * (1 - k)) + Vector3.new(0, 1.5, 0))
		cam.FieldOfView = 84 + (70 - 84) * smooth(k)
		cover.BackgroundTransparency = smooth(k * 3)
		set(0.8 * (1 - k), 1.5 - 0.6 * k)
		if Body.fly then Body.fly.k = 1 - smooth((k - 0.75) / 0.25) end
	end)
	stop(0.4)
	local foot = at.Position - Vector3.new(0, 2.8, 0)
	if w ~= 5 then
		Fx.sound("boom", if w == 3 then 1.6 else 1.1, 0.9)
		Fx.shake(1.2)
		Fx.burst(foot, st.a, 46, 34, 2.2)
		Fx.burst(foot, C(220, 220, 230), 22, 22, 4, true)
		Fx.chips(foot, if w == 3 then C(190, 234, 255) else st.a, 18, 46, 0.9)
		if block then Fx.sound("ice", 1, 1.2) end
		-- shock wave
		local ring = part(Vector3.new(0.35, 2, 2), st.b, true, Enum.PartType.Cylinder)
		ring.CFrame = CFrame.new(foot) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Transparency = 0.3
		Fx.tween(ring, 0.7, { Size = Vector3.new(0.35, 60, 60), Transparency = 1 }, Enum.EasingStyle.Quint)
	else
		Fx.sound("chime", 1.2, 0.8)
		Fx.burst(foot, st.a, 40, 12, 1.6)
	end
	Body.fly = nil
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = false
	-- hand the camera back exactly where the shot ended
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	Fx.refreshMusic()
	T.busy = false
	task.delay(0.9, function()
		title:Destroy(); sub:Destroy(); cover:Destroy()
		if not T.busy and folder then folder:Destroy() end
	end)
	return ok
end
return T
