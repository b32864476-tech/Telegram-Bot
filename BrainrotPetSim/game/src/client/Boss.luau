--!strict
-- Bosses: they fall out of the sky, carry their name and the time that is left, and end in a film: a last roar, power bursts out of them,
-- everything flies apart in slow motion, treasure rains down and, with luck, their pet climbs out of the crater.
local Players = game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local L, Theme, Places = require(Shared.Logic), require(Shared.Theme), require(Shared.Places)
local World, Pets = require(script.Parent.World), require(script.Parent.Pets)
local Fx, Vfx, Mob, Chest = require(script.Parent.Fx), require(script.Parent.Vfx), require(script.Parent.Mob), require(script.Parent.Chest)
local Travel, Hatch, Puppet, Mesh, Block = require(script.Parent.Travel), require(script.Parent.Hatch), require(script.Parent.Puppet), require(script.Parent.Mesh), require(script.Parent.Block)
local Kit = require(script.Parent.ui.Kit)
local Acts = require(script.Parent.BossActs)
local Cam = require(script.Parent.Cam)
local M = {}
M.gui = nil :: Frame?
M.now = os.time :: () -> number -- the clock of the server
M.BOOM = 2.9 -- seconds until it bursts: the reward waits for it
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, smooth, clamp = math.sin, math.cos, math.pi, Fx.smooth, math.clamp
local WHITE = Color3.new(1, 1, 1)

-- how much stands in the way of a camera that looks at the boss from the angle a: trees, rocks, shops, hills
local function crowd(b: any, foot: Vector3): (number, number) -> number
	local list = {}
	local O = foot - Places.Offset[World.id]
	for _, p in World.data.props do
		local x, z = p[2] - O.X, p[4] - O.Z
		if x * x + z * z > 80 * 80 then continue end
		local m = Mesh.get("Props", World.data.kinds[p[1]])
		if not m then continue end
		local size = m.size * V(p[6], p[7], p[8])
		if size.Y > 3 then table.insert(list, { x = x, z = z, r = math.max(size.X, size.Z) / 2 + 2.5, y = p[3] - O.Y, h = p[3] - O.Y + size.Y + 2 }) end
	end
	return function(a: number, far: number): number
		local n = 0
		for i = 4, 10 do
			local d = far * i / 10
			local p = V(sin(a) * d, 3 + d * 0.22, cos(a) * d)
			for _, q in list do if p.Y < q.h and p.Y > q.y - 2 and (p.X - q.x) ^ 2 + (p.Z - q.z) ^ 2 < q.r * q.r then n += 1 end end
			local g = Pets.ground(foot + p + V(0, 12, 0)) -- a hill
			if g and g > foot.Y + p.Y - 2 then n += 1.5 end
		end
		return n + Block.between(foot + V(0, 4, 0), foot + V(sin(a) * far, 4, cos(a) * far), b)
	end
end
local function loud(at: Vector3): number return clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 260, 0.35, 1) end -- a boss is heard in its whole world
-- name and clock above the boss
local function plate(b: any, at: Vector3)
	local g = Instance.new("BillboardGui")
	g.Name, g.Size, g.AlwaysOnTop, g.LightInfluence, g.MaxDistance, g.StudsOffsetWorldSpace = "BossName", UDim2.fromScale(34, 12), false, 0, 900, Vector3.zero
	local a = Instance.new("Attachment")
	a.Name = "BossName"
	a.Parent = workspace.Terrain
	a.WorldPosition = at + V(0, b.top + 9, 0)
	g.Adornee, g.Parent = a, Players.LocalPlayer:WaitForChild("PlayerGui")
	local function line(text: string, y: number, h: number, color: Color3): TextLabel
		local l = Kit.new("TextLabel", { BackgroundTransparency = 1, FontFace = Theme.Face, TextScaled = true, Text = text, TextColor3 = color, Size = UDim2.fromScale(1, h), Position = UDim2.fromScale(0, y), Parent = g }, { Kit.stroke(3, nil, true) })
		pcall(function() l.UIStroke.StrokeSizingMode = (Enum :: any).StrokeSizingMode.ScaledSize; l.UIStroke.Thickness = 0.1 end)
		return l
	end
	line(string.upper(b.foe.title), 0, 0.42, Color3.fromHex(b.foe.light):Lerp(WHITE, 0.25))
	local clock = line("BOSS", 0.44, 0.27, WHITE)
	local first = line("", 0.73, 0.25, Color3.fromRGB(255, 226, 60)) -- who gets the loot if it ends now
	b.sign = { g = g, a = a }
	task.spawn(function()
		while b.alive and b.parts and g.Parent do
			local left = b.till - M.now()
			clock.Text = if left > 0 then "BOSS   " .. L.clock(left) else "BOSS   ENRAGED"
			first.Text = if b.top1 then "TOP DAMAGE: " .. b.top1 else ""
			task.wait(0.5)
		end
		g:Destroy()
		a:Destroy()
	end)
end

-- quick: it was already here when the player came
function M.arrive(b: any, quick: boolean)
	local foot = b.cf.Position
	if quick or not b.parts then plate(b, foot) return end
	b.held = true
	local color = Color3.fromHex(b.foe.light)
	local root, limb = Mob.pose(b, 0, os.clock())
	local parts, items = b.parts, b.items
	local function put(up: number, k: any, turn: number)
		if b.parts ~= parts then return end
		Mob.put(b, items, b.cf * CF(0, up, 0) * A(0, turn, 0), limb, k, function(i, cf) parts[i].CFrame = cf end)
	end
	put(400, 1, 0)
	task.spawn(function()
		local v = loud(foot)
		Fx.sound("rumble", 0.8, 0.8 * v)
		for i = 1, 3 do -- a warning on the ground
			Mob.ring(foot + V(0, 0.4, 0), Color3.fromRGB(255, 60, 50), 26 * b.s)
			Fx.sound("notice", 0.6, 0.6 * v)
			task.wait(0.45)
		end
		Fx.sound("pass", 1.2, 1.3 * v); Fx.sound("tear", 0.7, 0.3 * v) -- it cuts through the air
		Fx.run(0.55, function(k) put(260 * (1 - k * k), 1, (1 - k) * 2) end)
		put(0, 1, 0)
		Vfx.blast(foot, color, 1.1, false)
		Fx.sound("boom", 0.7, 1.2 * v); Fx.sound("stones", 0.85, v); Fx.sound("smash", 0.6, v); Fx.sound("thunder", 1, 0.8 * v)
		task.delay(0.55, function() Fx.sound(Acts.roar(World.id), 1, 1.3 * v) end) -- the first roar
		Fx.shake(1.2 * v)
		local c = Travel.broken(foot, color, 3)
		c.set(1, 1)
		Travel.heal(c, {}, foot, color, 1)
		b.held = false
		plate(b, foot)
	end)
end
function M.gone(b: any) -- time is over: it jumps away
	local d = Mob.take(b)
	if not d then return end
	task.spawn(function()
		Fx.sound(Acts.roar(World.id), 1.2, loud(d.c)); Mob.feel(b, "wind")
		Fx.sound("jump", 0.6, loud(d.c))
		Fx.run(0.9, function(k) Mob.draw(d, d.root * CF(0, 300 * k * k, 0), d.limb, V(1 - 0.2 * k, 1 + 0.3 * k, 1 - 0.2 * k)) end)
		d.box:Destroy()
	end)
end

-- mine: with the camera. prize: { pet: string?, new: boolean }
function M.death(b: any, mine: boolean, prize: any?)
	local d = Mob.take(b)
	if not d then return end
	local s, foot, color = b.s, b.cf.Position, Color3.fromHex(b.foe.light)
	local cam = workspace.CurrentCamera
	local gui = M.gui :: Frame
	local v = loud(foot)
	local back, fov0 = cam.CFrame, cam.FieldOfView
	-- the side with the freest view
	local yaw0 = math.atan2(d.root.LookVector.X, d.root.LookVector.Z) + pi
	local best, hits = yaw0, math.huge
	local full = crowd(b, foot)
	-- the same test with real walls: how much of the way from the boss to the camera is free (1: all). room: the camera stands that much closer
	local reach, room = math.max(b.top * 1.75, b.wide * 1.5) * 1.22, 1
	local function open(a: number): number
		local least = 1
		for _, up in { 0.2, 0.6 } do
			local at = foot + V(0, b.top * 0.6, 0)
			local way = foot + V(sin(a) * reach, b.top * up, cos(a) * reach) - at
			least = math.min(least, Block.sight(at, way.Unit, way.Magnitude) / way.Magnitude)
		end
		return least
	end
	for i = 0, 15 do
		local a = yaw0 + (if i % 2 == 0 then 1 else -1) * (i + 1) // 2 * pi / 8
		local n = i * 0.2
		for j = -1, 2 do n += full(a + j * 0.4, (if j == 2 then 18 else 14) * s) end -- the whole way of the camera
		local free = 1
		for j = 0, 4 do free = math.min(free, open(a - 0.35 + j * 0.3)) end
		n += (1 - free) * 30 -- a sign or a wall in front of the lens is the worst
		if n < hits then best, hits, room = a, n, free end
	end
	room = math.max(room, 0.55)
	local function eye(a: number, far: number, up: number): Vector3 return foot + V(sin(a) * far, up, cos(a) * far) * s end
	-- to the other side of the boss the camera flies around it, never through it
	local turn = (best - 0.35 - math.atan2(back.X - foot.X, back.Z - foot.Z) + pi) % (2 * pi) - pi
	local arrive = 0.6 + 0.4 * math.abs(turn) / pi
	local function around(to: CFrame, k: number)
		local p, q = back.Position - foot, to.Position - foot
		local r0, r1 = (p * V(1, 0, 1)).Magnitude, (q * V(1, 0, 1)).Magnitude
		local r = r0 + (r1 - r0) * k
		r += math.max(r1 * 0.95 - r, 0) * sin(pi * k)
		local a = math.atan2(p.X, p.Z) + turn * k
		local at = foot + V(sin(a) * r, p.Y + (q.Y - p.Y) * k, cos(a) * r):Lerp(q, smooth(k * 3 - 2))
		local look = CFrame.lookAt(at, foot + V(0, 0.62 * b.top, 0)).Rotation
		look = back.Rotation:Lerp(look, smooth(k * 3)):Lerp(to.Rotation, smooth(k * 3 - 2))
		cam.CFrame = CFrame.new(at) * look * Fx.shaken()
	end
	local bars, title, flash = {}, nil :: any, nil :: any
	local function film(from: CFrame, to: CFrame, k: number)
		if mine then cam.CFrame = from:Lerp(to, k) * Fx.shaken() end
	end
	if mine then
		cam.CameraType = Enum.CameraType.Scriptable
		Fx.refreshMusic(0.3)
		for i = 0, 1 do
			local q = Kit.new("Frame", { BackgroundColor3 = Theme.Ink, Size = UDim2.new(1, 0, 0.11, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, if i == 0 then -0.12 else 1.25), ZIndex = 20, Parent = gui })
			Kit.edge(q, i)
			Fx.tween(q, 0.5, { Position = UDim2.fromScale(0, i) }, Enum.EasingStyle.Quint)
			bars[i + 1] = q
		end
		flash = Kit.new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 19, Parent = gui })
	end
	local power, calm = Vfx.charge(foot, color, s * 1.1)
	local c = Travel.broken(foot, color, 5)
	local hum, stopHum = Fx.loop("hum")
	Fx.sound("thunder", 0.8, 0.8 * v)
	Fx.sound("rumble", 0.7, v)
	Fx.sound(Acts.roar(World.id), 0.8, 1.2 * v)
	-- 1. the last roar, 2. light bursts out of it and lifts it up
	local start, bolt = os.clock(), 0
	local wild: { [string]: CFrame } = {}
	Fx.run(M.BOOM, function()
		local t = os.clock() - start
		local one, two = clamp(t / 0.95, 0, 1), clamp((t - 0.95) / (M.BOOM - 0.95), 0, 1)
		local rear = smooth(one * 1.5) * (1 - smooth(two * 2))
		local w = sin(t * 46) * (0.25 + two)
		wild.Head = A(-0.7 * rear - 0.55 * two + 0.1 * w, 0.18 * sin(t * 31), 0.12 * w)
		wild.Tail = A(-0.5 * two, 0.5 * sin(t * 24), 0)
		wild.FL, wild.FR = A(-0.55 * rear - 0.7 * two + 0.12 * w, 0.35 * two, 0), A(-0.55 * rear - 0.7 * two - 0.12 * w, -0.35 * two, 0)
		wild.BL, wild.BR = A(0.3 * rear + 0.7 * two + 0.1 * w, 0, 0), A(0.3 * rear + 0.7 * two - 0.1 * w, 0, 0)
		local wing = 0.5 * rear + 0.9 * two + 0.15 * w
		wild.WL, wild.WR = A(0, 0, wing), A(0, 0, -wing)
		local mid = CF(0, 4.4 * s, 0)
		local up = 3.4 * s * smooth(two) + 0.3 * s * rear
		Mob.draw(d, d.root * CF(0, up, 0) * mid * A(-0.24 * rear - 0.2 * two, 0, 0.03 * w) * mid:Inverse(), wild, 1 + 0.12 * two * two + 0.012 * w)
		d.flash.FillColor, d.flash.FillTransparency = color:Lerp(WHITE, two), 1 - 0.9 * two ^ 2.2
		power.set(math.max(one * 0.5, two), two)
		c.set(smooth((t - 0.6) / 1.9), two)
		hum(0.5 * v * math.max(two, 0.2), 0.7 + 0.7 * two)
		if t > 0.9 and t > bolt then
			bolt = t + 0.26 - 0.17 * two
			power.bolt(1 + 2 * two)
			Fx.sound(if math.random() < 0.5 then "zap" else "zap2", 0.8 + 0.5 * two, 0.6 * v)
			Fx.shake((0.2 + 0.5 * two) * v)
			local p = d.at[math.random(#d.at)]
			if p then Fx.burst(p.Position, color, 8, 26, 1.6) end
		end
		if mine then
			local T = b.top -- the whole head with its horns stays in the picture
			local a = best - 0.35 + 0.9 * smooth(two)
			local R = math.max(T * 1.75, b.wide * 1.5) / s * room -- how far the camera stands
			local close = CFrame.lookAt(eye(best - 0.35, R, 0.6 * T / s), foot + V(0, 0.64 * T + up, 0))
			local low = CFrame.lookAt(eye(a, R * (1.12 + 0.1 * two), 0.16 * T / s), foot + V(0, 0.56 * T + up * 0.85, 0))
			local want = close:Lerp(low, smooth((t - 0.8) / 0.9))
			if t < arrive then around(want, smooth(t / arrive)) else film(back, want, 1) end
			cam.FieldOfView = fov0 + (52 - fov0) * smooth(t / arrive) - 8 * two
		end
	end)
	-- 3. it bursts
	stopHum(0.2)
	calm()
	d.c = foot + V(0, 7.6 * s, 0)
	Vfx.blast(foot + V(0, 1, 0), color, 1.5, true)
	Vfx.ring(d.c, color, 60)
	Fx.burst(d.c, color, 60, 60, 2.4); Fx.burst(d.c, Color3.fromRGB(255, 226, 120), 40, 44, 2, "star")
	Fx.sound("boom", 0.6, 1.4 * v); Fx.sound("sonic", 0.9, v); Fx.sound("smash", 0.7, v); Fx.sound("thunder", 1.2, 0.8 * v)
	Fx.shake(1.8 * v)
	Fx.tween(d.flash, 0.5, { FillTransparency = 1 })
	if mine then
		flash.BackgroundTransparency = 0
		Fx.tween(flash, 0.7, { BackgroundTransparency = 1 })
		title = Kit.new("Frame", { Name = "Title", BackgroundTransparency = 1, Size = UDim2.fromOffset(1100, 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.26), ZIndex = 22, Parent = gui })
		local name = string.upper(b.foe.title)
		Kit.text(name, Kit.fit(name, 74, 1060), { Size = UDim2.new(1, 0, 0, 92), TextColor3 = color:Lerp(WHITE, 0.2), Outline = 4, ZIndex = 22, Parent = title })
		Kit.text("DEFEATED!", 50, { Size = UDim2.new(1, 0, 0, 64), Position = UDim2.fromOffset(0, 92), Outline = 3, ZIndex = 22, Parent = title })
		local grow = Kit.new("UIScale", { Scale = 0, Parent = title })
		task.delay(0.35, function() Fx.tween(grow, 0.5, { Scale = 1 }, Enum.EasingStyle.Back); Fx.sound("rare") end)
	end
	Chest.fountain(foot + V(0, 5 * s, 0), foot.Y, 44, 12, s * 0.8)
	task.delay(0.5, function() Chest.fountain(foot + V(0, 3 * s, 0), foot.Y, 34, 10, s * 0.7) end)
	Travel.heal(c, {}, foot, color, 2.5)
	task.spawn(function() -- the pieces hang in the air for a moment, then time runs again
		Mob.scatter(d, 40, 34, 2.8, function(k) return if k < 0.03 then 1 else 0.22 + 0.78 * smooth((k - 0.22) / 0.2) end)
		d.box:Destroy()
	end)
	if not mine then return end
	local from, fov = cam.CFrame, cam.FieldOfView
	local a = best + 0.55
	Fx.run(2.5, function(k)
		local far = CFrame.lookAt(eye(a + 0.25 * k, 16.5 + 1.5 * k, 5 + 2 * k), foot + V(0, 5 * s, 0))
		film(from, far, 1 - (1 - math.min(k * 2.2, 1)) ^ 3)
		cam.FieldOfView = fov + (62 - fov) * smooth(k * 2)
	end)
	Fx.tween(title, 0.35, { Position = UDim2.fromScale(0.5, -0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	-- 4. the pet climbs out of the crater
	if prize and prize.pet then M.pet(foot, eye(a + 0.25, 1, 0) - foot, prize, fov0) end
	from, fov = cam.CFrame, cam.FieldOfView
	for i, q in bars do Fx.tween(q, 0.5, { Position = UDim2.fromScale(0, if i == 1 then -0.12 else 1.25) }, Enum.EasingStyle.Quint) end
	Fx.run(0.8, function(k)
		film(from, back, smooth(k))
		cam.FieldOfView = fov + (fov0 - fov) * smooth(k)
	end)
	Cam.back(fov0)
	for _, q in bars do q:Destroy() end
	flash:Destroy()
	title:Destroy()
	Fx.refreshMusic()
end
function M.pet(foot: Vector3, side: Vector3, prize: any, fov0: number)
	local cam, gui = workspace.CurrentCamera, M.gui :: Frame
	local def = L.pet(prize.pet)
	local color = Theme.Glow[def.rarity] or Theme.Rarity[def.rarity]
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Prize", workspace
	local m = Mesh.get("Pets", if prize.mut then prize.pet .. "#" .. prize.mut else prize.pet)
	local fit = if m then math.min(1.7, 7 / m.size.Y, 11 / m.size.X) else 1.5
	local rig = Puppet.new("Pets", prize.pet, fit, folder, 1, prize.mut)
	local dir = (side * V(1, 0, 1)).Unit
	local face = math.atan2(-dir.X, -dir.Z)
	local at = foot + V(0, 2.2, 0)
	local shot = CFrame.lookAt(at + dir * 17 + V(0, 5, 0), at + V(0, 2.4, 0))
	local from, fov = cam.CFrame, cam.FieldOfView
	local rays = {}
	for q = 1, 9 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Material, p.Transparency = true, false, false, false, Enum.Material.Neon, 1
		p.Color, p.Size, p.Parent = color, V(0.9, 26, 0.1), folder
		rays[q] = p
	end
	Fx.sound("rise", 1, 0.8)
	local card = nil :: any
	local boom = false
	local start = os.clock()
	Fx.run(4.4, function(k)
		local t = os.clock() - start
		local e = smooth(t / 0.9)
		cam.CFrame = from:Lerp(shot * CF(0, 0, -1.4 * smooth(t / 4.4)), e) * Fx.shaken()
		cam.FieldOfView = fov + (46 - fov) * e
		if t > 0.85 and not boom then
			boom = true
			Fx.sound("rare"); Fx.sound("boom", 1.5, 0.7)
			Fx.shake(0.7)
			Fx.burst(at + V(0, 2, 0), color, 60, 36, 2); Fx.burst(at + V(0, 2, 0), WHITE, 24, 26, 1.6, "star")
			card = Hatch.card(gui, { id = prize.pet, new = prize.new, mut = prize.mut, size = prize.size }, 1, 1)
		end
		local j = clamp((t - 0.85) / 0.7, 0, 1)
		local gone = smooth((t - 3.95) / 0.45)
		local pop = 1 + 2.70158 * (j - 1) ^ 3 + 1.70158 * (j - 1) ^ 2
		for q, p in rays do
			p.CFrame = CFrame.lookAt(at + V(0, 2.4, 0) - dir * 5, shot.Position) * A(0, 0, q / 9 * pi * 2 + os.clock() * 0.5) * CF(0, 14, 0)
			p.Transparency = 0.74 + 0.26 * (1 - smooth(j * 2) * (1 - gone))
		end
		local parts, frames = {}, {}
		rig:pose(CF(at + V(0, 4 * j * (1 - j) * 4 - 6 * (1 - smooth(j * 3)) + 8 * gone, 0)) * A(0, face + (1 - smooth(j)) * 7 + 0.25 * sin(t * 1.5) + gone * 6, 0), { t = t, speed = 0, phase = 0, seed = 1, joy = if t > 1.6 and t < 2.6 then t - 1.6 else nil }, parts, frames, math.max(pop * (1 - gone), 0.03))
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		if t > 3.9 and card then Fx.tween(card, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In); card = nil end
	end)
	folder:Destroy()
	for _, x in gui:GetChildren() do if x.Name == "Card" then x:Destroy() end end
end
return M
