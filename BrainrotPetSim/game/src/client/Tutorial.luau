--!strict
-- Welcome flight over the island and the first steps with arrows.
local Players, RunS = game:GetService("Players"), game:GetService("RunService")
local Shared = script.Parent.Parent.Shared
local Fx, World, Pets = require(script.Parent.Fx), require(script.Parent.World), require(script.Parent.Pets)
local Cam = require(script.Parent.Cam)
local Block, Puppet = require(script.Parent.Block), require(script.Parent.Puppet)
local Kit = require(script.Parent.ui.Kit)
local L, Places, Theme = require(Shared.Logic), require(Shared.Places), require(Shared.Theme)
local T = {}
T.gui = nil :: Frame?
T.step = 0
T.point = nil :: GuiObject? -- button the 2D arrow shows
local smooth = Fx.smooth

-- ---------- welcome ----------
-- straight letters that drop in one after another
local WIDE: { [string]: number } = { B = 0.769, R = 0.74, A = 0.786, I = 0.339, N = 0.806, O = 0.846, T = 0.635, P = 0.737, E = 0.672, S = 0.647, M = 0.954, U = 0.786, L = 0.61, [" "] = 0.29 } -- real widths of the letters, so that they never touch
-- the name of the game in the blue and violet of the loading screen. BRAINROT: pictures with studs (gen/logo.py), PET SIMULATOR: text with a thick rim,
-- a deep side and a bright face. Every layer is a line of its own, so the rim of one letter never lies on the face of the next one
local INK, SIDE = Color3.fromRGB(16, 8, 46), Color3.fromRGB(66, 24, 176)
local function key(k: number, r: number, g: number, b: number): ColorSequenceKeypoint return ColorSequenceKeypoint.new(k, Color3.fromRGB(r, g, b)) end
local FACE = ColorSequence.new({ key(0, 255, 255, 255), key(0.4, 255, 255, 255), key(0.6, 206, 220, 255), key(0.8, 176, 150, 255), key(1, 176, 150, 255) }) -- a letter fills its box from 0.2 to 0.8
-- words: { text, size, y, pictures? }
function T.logo(parent: GuiObject, words: { { any } }): { any }
	local all = {}
	for row, w in words do
		local size, deep, pics = w[2], w[2] * 0.075, w[4]
		local list = {}
		for i = 1, #w[1] do list[i] = { all = {}, d = (row - 1) * 0.35 + i * 0.045 } end
		local layers: { any } = if pics then { { 0, "LogoB" }, { 0, "LogoF" } } else { { deep, INK, size * 0.1 }, { 0, INK, size * 0.1 }, { deep, SIDE, 0 }, { 0, Color3.new(1, 1, 1), 0 } }
		for z, q in layers do
			local line = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size * 1.15), Position = UDim2.fromOffset(0, w[3] + q[1]), ZIndex = 40 + row * 6 + z, Parent = parent }, { Kit.list(0, true, Enum.HorizontalAlignment.Center) })
			for i, x in list do
				local ch = string.sub(w[1], i, i)
				local wide = size * ((WIDE[ch] or 0.75) + if pics then 0.05 else 0.045)
				local box = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(wide, size * 1.15), LayoutOrder = i, Parent = line })
				if ch == " " then continue end
				local l: any
				if pics then -- the picture is 0.15 of the size larger than the letter on every side
					local move = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, -900 / (size * 1.15)), Parent = box })
					Kit.icon(q[2] .. i, { Size = UDim2.fromOffset(wide + 0.3 * size, 1.3 * size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = move })
					l = move
				else
					l = Kit.text(ch, size, { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, -900 / (size * 1.15)), TextColor3 = q[2], Outline = 0, Parent = box })
					if q[3] > 0 then Kit.stroke(q[3], INK, true).Parent = l end
					if z == 4 then Kit.new("UIGradient", { Rotation = 90, Color = FACE, Parent = l }) end
				end
				table.insert(x.all, l)
			end
		end
		for _, x in list do table.insert(all, x) end
	end
	return all
end
T.name = { { "BRAINROT", 126, 0, true }, { "PET SIMULATOR", 68, 142 } } :: { { any } }
-- moves one letter with all its layers
function T.move(x: any, time: number, y: number, style: Enum.EasingStyle, dir: Enum.EasingDirection?)
	for _, l in x.all do Fx.tween(l, time, { Position = UDim2.fromScale(0, y) }, style, dir) end
end
-- the menu before the game: the camera flies down to the player, the name of the game and PLAY under it in the middle,
-- the world behind them is blurred. After PLAY they fly past the camera, the blur goes away and the camera goes behind the player. ready: called when the interface may come
-- ready: the menu is gone. scene: a film that begins where the camera of the menu is, and ends behind the player
function T.welcome(ready: () -> (), scene: ((CFrame, Vector3) -> boolean)?)
	local gui = T.gui :: Frame
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer
	local O = Places.Offset[World.id]
	local function body(): BasePart? return me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
	local shade = Kit.new("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = gui })
	local logo = Kit.new("Frame", { Name = "Logo", BackgroundTransparency = 1, Size = UDim2.fromOffset(1100, 356), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 41, Parent = shade })
	local zoom = Kit.new("UIScale", { Parent = logo })
	local blur = Instance.new("BlurEffect")
	blur.Name, blur.Size, blur.Parent = "Menu", 18, game:GetService("Lighting")
	local letters = T.logo(logo, T.name)
	local go = false
	local FLY = 2 -- seconds of the flight behind the back after PLAY
	local play = Kit.button("PLAY", Theme.Green, { Size = UDim2.fromOffset(320, 92), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 800), TextSize = 46, Radius = 22, Stroke = 5, ZIndex = 60, Parent = logo }, function() go = true end)
	-- who has no pets yet stands among those that can be won
	local guests: { any } = {}
	local yard = Instance.new("Folder")
	yard.Name, yard.Parent = "Guests", workspace
	if (me:GetAttribute("Pets") or "") == "" then
		task.spawn(function()
			local list = {}
			for z = 1, 4 do local e = L.egg("W" .. World.id .. "E" .. z); if e then table.insert(list, e.pets[#e.pets].id); table.insert(list, 1, e.pets[#e.pets - 1].id) end end
			for i = 1, math.min(#list, 6) do
				local rig = Puppet.new("Pets", list[i], 1, yard)
				if not yard.Parent then return end
				if rig then
					local k = math.min(7 / rig.height, 4.2 / rig.wide, 1.6)
					rig:destroy()
					table.insert(guests, { rig = Puppet.new("Pets", list[i], k, yard), i = i })
				end
			end
		end)
	end
	local function guestStep(t: number, a: number) -- a: the side of the camera
		local r = body()
		if not r or #guests == 0 then return end
		local parts, frames = {}, {}
		for _, g in guests do
			local side = if g.i % 2 == 0 then 1 else -1
			local n = (g.i + 1) // 2
			local q = a + side * (math.pi / 2 + (n - 1) * 0.5) -- a half circle behind the player
			local p = r.Position + Vector3.new(math.sin(q), 0, math.cos(q)) * (6 + 5.5 * n)
			g.y = g.y or Pets.ground(p) or (r.Position.Y - 3)
			g.at = g.at or p
			local own = (t * 0.21 + g.i * 0.37) % 1 -- jumps for joy now and then
			g.rig:pose(CFrame.new(Vector3.new(g.at.X, g.y, g.at.Z)) * CFrame.Angles(0, math.pi + a + side * 0.12, 0), { t = t + g.i * 3.1, speed = 0, phase = 0, seed = g.i * 1.7, joy = if own > 0.8 then (own - 0.8) / 0.2 else nil }, parts, frames, math.clamp((t - 1.5 - g.i * 0.1) * 3, 0.02, 1))
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	cam.CameraType = Enum.CameraType.Scriptable
	for _, x in letters do
		task.delay(0.5 + x.d, function()
			T.move(x, 0.55, 0, Enum.EasingStyle.Bounce)
			Fx.sound("tick", 0.8 + x.d * 0.5, 0.6)
		end)
	end
	task.delay(1.9, function()
		if not go then Fx.tween(play, 0.7, { Position = UDim2.new(0.5, 0, 0, 300) }, Enum.EasingStyle.Back) end
	end)
	-- the camera falls from the sky and then sways in front of the player and the pets, on the side with the freest view
	local t0, wave = os.clock(), 0
	local angle: number? = nil
	local function hero(t: number): (Vector3?, Vector3?)
		local r = body()
		if not r then return nil, nil end
		local at = r.Position
		if not angle then
			local best, few = 0, math.huge
			local look = r.CFrame.LookVector
			local front = math.atan2(look.X, look.Z)
			for i = 0, 11 do
				local a = front + (if i % 2 == 0 then 1 else -1) * (i + 1) // 2 * math.pi / 6
				local n = i * 0.4
				for j = -2, 2 do n += Block.between(at, at + Vector3.new(math.sin(a + j * 0.25) * 36, 2, math.cos(a + j * 0.25) * 36)) end
				if n < few then best, few = a, n end
			end
			angle = best
		end
		local a = (angle :: number) + 0.42 * math.sin(t * 0.23)
		return at + Vector3.new(math.sin(a) * 31, 6.5 + 1.5 * math.sin(t * 0.31), math.cos(a) * 31), at + Vector3.new(0, 3, 0)
	end
	local eye1, look1, seen, speed = nil :: Vector3?, Vector3.zero, 0, Vector3.zero
	while not go do
		local t = os.clock() - t0
		if not angle then hero(t) end
		local a = math.pi / 2 - (angle or 0.7) + (t - 4) * 0.09 -- it comes down on the side where it will stand
		local far = 620 - 330 * smooth(t / 6)
		local eye, look = O + Vector3.new(math.cos(a) * far, 330 - 170 * smooth(t / 6), math.sin(a) * far), O + Vector3.new(0, 20, 0)
		local eye2, look2 = nil :: Vector3?, nil :: Vector3?
		if t > 1 then eye2, look2 = hero(t) end
		if angle then guestStep(t, angle) end
		local k = math.clamp((t - 1.4) / 5, 0, 1)
		k = k * k * (3 - 2 * k) -- softly out of the sky; the eyes stay on the goal the whole way
		if eye2 and look2 then eye, look = eye:Lerp(eye2, k), look:Lerp(look2, math.min(k * 1.4, 1)) end
		local now = os.clock()
		if eye1 and now > seen then speed = speed:Lerp((eye - eye1) / (now - seen), 0.35) end -- how fast it flies, for the moment PLAY is pressed
		eye1, look1, seen = eye, look, now
		cam.CFrame = CFrame.lookAt(eye, look)
		cam.FieldOfView = 60 - 8 * k
		if t > 3 then -- it stands still first, then breathes softly from its own size upwards
			local w = (1 - math.cos((t - 3) * 2.6)) / 2
			play.Size = UDim2.fromOffset(320 + 16 * w, 92 + 6 * w)
		end
		if t > 4 and t - wave > 5 then -- a wave runs through the logo
			wave = t
			for i, x in letters do
				task.delay(i * 0.045, function()
					if go then return end
					T.move(x, 0.16, -0.14, Enum.EasingStyle.Quad)
					task.wait(0.17)
					if not go then T.move(x, 0.5, 0, Enum.EasingStyle.Bounce) end
				end)
			end
		end
		RunS.RenderStepped:Wait()
	end
	-- everything grows towards the camera, melts away and is gone behind it
	local fade: { any } = {}
	for _, o in logo:GetDescendants() do
		for _, n in if o:IsA("TextLabel") or o:IsA("TextButton") then { "TextTransparency", "BackgroundTransparency" } elseif o:IsA("ImageLabel") then { "ImageTransparency" } elseif o:IsA("Frame") then { "BackgroundTransparency" } elseif o:IsA("UIStroke") or o.ClassName == "UIShadow" then { "Transparency" } else {} do
			local v = (o :: any)[n]
			if v < 1 then table.insert(fade, { o, n, v }) end
		end
	end
	local soft = blur.Size
	task.spawn(function()
		Fx.run(0.75, function(k)
			zoom.Scale = 1 + 5.5 * k ^ 2.6
			local a = smooth((k - 0.35) / 0.6)
			for _, q in fade do q[1][q[2]] = q[3] + (1 - q[3]) * a end
		end)
		shade:Destroy()
	end)
	task.spawn(function()
		Fx.run(1.3, function(k) blur.Size = soft * (1 - smooth(k)) end)
		blur:Destroy()
	end)
	if not scene then task.delay(FLY - 0.75 + 0.8 * math.clamp(((eye1 or cam.CFrame.Position) - (body() and (body() :: BasePart).Position or O)).Magnitude / 300 - 0.13, 0, 1), ready) end
	Fx.sound("whoosh", 1, 0.7)
	Pets.celebrate()
	for _, g in guests do Fx.burst(g.at + Vector3.new(0, 3, 0), Theme.Yellow, 9, 16, 1.2, "star") end
	yard:Destroy()
	if scene then
		scene(if eye1 then CFrame.lookAt(eye1, look1) else cam.CFrame, speed)
		ready()
		return
	end
	-- to the place behind the back from wherever the camera is now: it keeps the speed it has, hurries more from far away and lands softly
	local r0 = body()
	while not r0 and os.clock() - seen < 15 do RunS.RenderStepped:Wait(); r0 = body() end
	if r0 then
		local start, fov = eye1 or cam.CFrame.Position, cam.FieldOfView
		local d = start - r0.Position
		local a0, r1, h0 = math.atan2(d.X, d.Z), Vector3.new(d.X, 0, d.Z).Magnitude, d.Y
		local sight = look1 - r0.Position
		local away = math.clamp((d.Magnitude - 40) / 300, 0, 1)
		local ZOOM, DOWN = 12.5, math.rad(15) -- exactly where the camera of Roblox takes over, so nothing jumps
		local long = FLY + 0.8 * away
		Fx.run(long, function(k)
			local r = body() or r0
			local m = smooth(k)
			local near = smooth(k / (1 - 0.12 * away)) -- from far away it comes closer first and turns then
			local look = r.CFrame.LookVector
			local goal = math.atan2(-look.X, -look.Z)
			local turn = (goal - a0 + math.pi) % (2 * math.pi) - math.pi
			local q = away * 0.22
			local a = a0 + turn * smooth((k - q) / (1 - q))
			local far = r1 + (ZOOM * math.cos(DOWN) - r1) * near
			local eye = r.Position + Vector3.new(math.sin(a) * far, h0 + (1.5 + ZOOM * math.sin(DOWN) - h0) * near, math.cos(a) * far)
			eye += speed * (1 - math.exp(-k * long * 3)) / 3 * (1 - m)
			cam.CFrame = CFrame.lookAt(eye, r.Position + sight:Lerp(Vector3.new(0, 1.5, 0), smooth(k * 1.3)))
			cam.FieldOfView = fov + (70 - fov) * m
		end)
	end
	Cam.back()
end

-- ---------- arrows ----------
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Guide", workspace
local Mesh = require(script.Parent.Mesh)
type Piece = { parts: { BasePart }, off: { CFrame }, size: { Vector3 } }
local arrow: Piece?, ring: Piece? = nil, nil
local trail: { Piece } = {}
local state = "off"
local AWAY = CFrame.new(0, -5000, 0)
local function piece(name: string): Piece?
	local m = Mesh.get("Props", name)
	if not m then return nil end
	local out: Piece = { parts = Mesh.place(m, CFrame.identity, Vector3.one, folder), off = {}, size = {} }
	for i, p in out.parts do p.CastShadow = false; out.off[i], out.size[i] = p.CFrame, p.Size end
	return out
end
local function put(q: Piece, cf: CFrame, k: Vector3, clear: number?)
	for i, p in q.parts do
		p.CFrame, p.Size = cf * CFrame.new(q.off[i].Position * k), q.size[i] * k
		if clear then p.Transparency = clear end
	end
end
local function arrows(on: boolean): boolean
	if on and state == "off" then
		state = "load"
		task.spawn(function()
			local a, r = piece("GuideArrow"), piece("GuideRing")
			local l = {}
			for i = 1, 14 do l[i] = piece("GuideMark") :: Piece end
			if state ~= "load" then folder:ClearAllChildren() return end
			arrow, ring, trail, state = a, r, l, "on"
		end)
	elseif not on and state ~= "off" then
		folder:ClearAllChildren()
		arrow, ring, trail, state = nil, nil, {}, "off"
	end
	return state == "on"
end
local shownAt = 0
local lastGoal: Vector3? = nil
-- a thick golden arrow hops over the goal and looks at the camera, a ring turns around its feet, marks run to it on the ground
function T.guide(t: number, from: Vector3, goal: Vector3?)
	if not arrows(goal ~= nil) or not goal then return end
	if not lastGoal or (lastGoal - goal).Magnitude > 3 then shownAt = t end
	lastGoal = goal
	local grow = math.clamp((t - shownAt) / 0.4, 0.05, 1)
	grow = 1 + 2.7 * (grow - 1) ^ 3 + 1.7 * (grow - 1) ^ 2
	local eye = workspace.CurrentCamera.CFrame.Position
	local far = math.clamp((eye - goal).Magnitude / 60, 0.85, 3.2) -- stays visible from far away
	local x = t * 1.5 % 1
	local hop = 4 * x * (1 - x) -- falls and springs up again; at the lowest point it is squeezed
	local soft = math.max(0, 1 - hop * 3.2)
	local w = Vector3.new(1 + 0.22 * soft, 1 - 0.26 * soft, 1 + 0.22 * soft) * far * grow
	local yaw = math.atan2(eye.X - goal.X, eye.Z - goal.Z) + 0.38 * math.sin(t * 2.4)
	if arrow then put(arrow, CFrame.new(goal + Vector3.new(0, 2.4 * hop * far, 0)) * CFrame.Angles(0, yaw, 0.05 * math.sin(t * 3.1)), w) end
	if ring then
		local g = Pets.ground(goal - Vector3.new(0, 6, 0))
		put(ring, if g then CFrame.new(goal.X, g + 0.12, goal.Z) * CFrame.Angles(0, -t * 1.3, 0) else AWAY, Vector3.new(1, 1, 1) * (1.15 + 0.1 * math.sin(t * 5)) * grow, 0.15)
	end
	local to = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	local d = to.Magnitude
	local dir = if d > 0.1 then to.Unit else Vector3.zAxis
	for i, c in trail do -- marks run to the goal like a wave
		local s = 4 + (i - 1) * 4.6 + (t * 8) % 4.6
		local p = from + dir * s
		local g = if s < d - 6 then Pets.ground(p) else nil
		local k = math.clamp(math.min(s - 4, 64 - s) / 7, 0.02, 1)
		local up = math.max(0, math.sin(t * 6 - i * 0.75)) * 0.5
		put(c, if g then CFrame.lookAt(Vector3.new(p.X, g + 0.15 + up, p.Z), Vector3.new(p.X, g + 0.15 + up, p.Z) - dir) else AWAY, Vector3.new(k, 1, k))
	end
end
-- 2D hand next to a button
local hand: any = nil
function T.finger(t: number)
	local gui = T.gui
	local b = T.point
	if not b or not b.Parent or not gui then
		if hand then hand:Destroy(); hand = nil end
		return
	end
	if not hand then
		hand = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(90, 60), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 50, Parent = gui }, { Kit.icon("WheelArrow", { Name = "Pic", Size = UDim2.fromOffset(62, 73), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 90, ZIndex = 51 }) })
	end
	local k = (gui :: any).UIScale.Scale
	-- places are measured from below the top bar of Roblox, this layer begins at the very top of the screen
	local p, s = b.AbsolutePosition - (gui :: any).AbsolutePosition, b.AbsoluteSize
	hand.Position = UDim2.fromOffset((p.X + s.X) / k + 6 + 12 * math.abs(math.sin(t * 5)), (p.Y + s.Y / 2) / k)
end

-- ---------- steps ----------
-- { text, goal(state) -> world point or nil, done(state) -> bool, button = hud button name }
-- the first egg, the first enemy, the first present: after that the player knows everything that is needed
T.beat = false -- the first enemy is defeated, see On.Reward
T.Steps = {
	{ text = "Go to the spinning egg and open it!", goal = "egg", done = function(s: any) return #s.pets > 0 or (s.eggs or 0) > 0 end },
	{ text = "Tap an enemy to attack it!", goal = "foe", done = function(_: any) return T.beat end },
	{ text = "Open Rewards: daily present!", goal = "menu", soft = 45, done = function(s: any) return s.daily > 0 end },
} :: { any }
T.since = nil :: number?
return T
