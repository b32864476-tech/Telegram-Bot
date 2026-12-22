--!strict
-- Welcome flight over the island and the first steps with arrows.
local Players, UIS, RunS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("RunService")
local Shared = script.Parent.Parent.Shared
local Fx, World, Pets = require(script.Parent.Fx), require(script.Parent.World), require(script.Parent.Pets)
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
function T.logo(parent: GuiObject, words: { { any } }): { any }
	local all = {}
	for row, w in words do
		local line = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, w[2] * 1.15), Position = UDim2.fromOffset(0, w[4]), ZIndex = 41, Parent = parent }, { Kit.list(0, true, Enum.HorizontalAlignment.Center) })
		for i = 1, #w[1] do
			local ch = string.sub(w[1], i, i)
			local box = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(w[2] * ((WIDE[ch] or 0.75) + 0.035), w[2] * 1.15), LayoutOrder = i, ZIndex = 41, Parent = line })
			local l = Kit.text(ch, w[2], { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, -5), TextColor3 = w[3], Outline = w[2] / 20, ZIndex = 42, Parent = box })
			table.insert(all, { l = l, d = (row - 1) * 0.35 + i * 0.045 })
		end
	end
	return all
end
T.News = {
	{ "Sword", "BOSSES HAVE LANDED!", "One falls into every world. Beat it for a Secret or Mythic pet" },
	{ "Paw", "20 NEW ANIMALS", "Every zone has its own. They all fight back" },
	{ "Globe", "5 WORLDS", "Fly from the island to space, ice, hell and heaven" },
	{ "Wheel", "FREE SPIN", "The Lucky Wheel is free once an hour" },
	{ "Gift", "GIFTS", "The longer you play, the better they get" },
}
-- the menu before the game. info: { index = found pets, cheer = function, music = function(): boolean (turns it on or off) }
function T.welcome(first: boolean, name: string, offline: number, info: any)
	local gui = T.gui :: Frame
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer
	local O = Places.Offset[World.id]
	local function body(): BasePart? return me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
	local shade = Kit.new("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = gui })
	local logo = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(1100, 330), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.05), ZIndex = 41, Parent = shade })
	local letters = T.logo(logo, { { "BRAINROT", 128, Color3.fromRGB(255, 226, 60), 0 }, { "PET SIMULATOR", 82, Color3.new(1, 1, 1), 150 } })
	-- the greeting on a plate
	local hello = Kit.block(Theme.Blue, { Name = "Hello", Look = "plate", Studs = 27, Size = UDim2.fromOffset(640, if offline > 0 then 104 else 66), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.05, 268), Radius = 13, Stroke = 5, ZIndex = 41, Parent = shade })
	local words = if first then "Welcome, " .. name .. "!" else "Welcome back, " .. name .. "!"
	Kit.text(words, Kit.fit(words, 32, 600), { Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 10), ZIndex = 42, Parent = hello })
	if offline > 0 then Kit.text("Your pets earned " .. L.fmt(offline) .. " coins", 24, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 56), TextColor3 = Color3.fromRGB(255, 232, 70), ZIndex = 42, Parent = hello }) end
	local grow = Kit.new("UIScale", { Scale = 0, Parent = hello })
	local go = false
	local play = Kit.button("PLAY", Theme.Green, { Size = UDim2.fromOffset(320, 92), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1.2), TextSize = 46, Radius = 22, Stroke = 5, ZIndex = 43, Parent = shade }, function() go = true end)
	-- left: the news, one after another. A tap shows the next one
	local px = UDim2.fromOffset
	local function card(title: string, color: Color3, side: number, h: number): any
		local c = Kit.block(color, { Name = title, Class = "TextButton", Text = "", AutoButtonColor = false, Look = "plate", Studs = 26, Size = px(340, h), AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.new(side, if side == 0 then -420 else 420, 0.6, 0), Radius = 16, Stroke = 5, ZIndex = 41, Parent = shade })
		local tag = Kit.block(Theme.Yellow, { Name = "Tag", Look = "plate", Size = px(200, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2), Radius = 10, Stroke = 4, ZIndex = 44, Parent = c })
		Kit.text(title, 23, { Size = UDim2.fromScale(1, 1), ZIndex = 45, Parent = tag })
		return c
	end
	local news = card("NEWS", Theme.Purple, 0, 250)
	local index = card("COLLECT!", Theme.Blue, 1, 300)
	local newsN, petN, nextNews, nextPet = 0, 0, 0, 0
	local function page(host: any): any -- the new page grows in, the old one is thrown away
		local old = host:FindFirstChild("Page")
		if old then old:Destroy() end
		local f = Kit.new("Frame", { Name = "Page", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 42, Parent = host })
		local z = Kit.new("UIScale", { Scale = 0.86, Parent = f })
		Fx.tween(z, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		return f
	end
	local function showNews()
		newsN = newsN % #T.News + 1
		nextNews = os.clock() + 5
		local n = T.News[newsN]
		local f = page(news)
		Kit.icon(n[1], { Size = px(92, 92), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), ZIndex = 43, Parent = f })
		Kit.text(n[2], Kit.fit(n[2], 27, 310), { Size = UDim2.new(1, 0, 0, 36), Position = px(0, 114), TextColor3 = Color3.fromRGB(255, 232, 70), ZIndex = 43, Parent = f })
		Kit.text(n[3], 20, { Size = UDim2.new(1, -36, 0, 56), Position = px(18, 150), TextWrapped = true, ZIndex = 43, Parent = f })
		for i = 1, #T.News do Kit.new("Frame", { BackgroundColor3 = if i == newsN then Theme.Yellow else Color3.new(1, 1, 1), BackgroundTransparency = if i == newsN then 0 else 0.6, Size = px(12, 12), Position = UDim2.new(0.5, (i - (#T.News + 1) / 2) * 22 - 6, 0, 222), ZIndex = 43, Parent = f }, { Kit.corner(6) }) end
	end
	local pool = {}
	for _, d in L.pets() do if d.world == World.id or d.rarity == "Secret" or d.rarity == "Mythic" then table.insert(pool, d.id) end end
	local function showPet()
		petN = math.random(#pool)
		nextPet = os.clock() + 3.4
		local d = L.pet(pool[petN])
		local f = page(index)
		local have = info.index and info.index[d.id]
		Kit.icon("pet_" .. d.id, { Size = px(180, 160), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), ZIndex = 43, Parent = f })
		Kit.text(d.name, Kit.fit(d.name, 27, 310), { Size = UDim2.new(1, 0, 0, 36), Position = px(0, 178), ZIndex = 43, Parent = f })
		local band = Kit.block(Theme.Rarity[d.rarity], { Name = "Rarity", Look = "plate", Size = px(150, 34), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 216), Radius = 9, Stroke = 3, ZIndex = 43, Parent = f })
		Kit.text(d.rarity, 20, { Size = UDim2.fromScale(1, 1), ZIndex = 44, Parent = band })
		Kit.text(if have then "Already yours!" else "Not found yet", 20, { Size = UDim2.new(1, 0, 0, 30), Position = px(0, 256), TextColor3 = if have then Color3.fromRGB(150, 255, 140) else Color3.fromRGB(214, 224, 255), ZIndex = 43, Parent = f })
	end
	if Kit.press then Kit.press(news); Kit.press(index); Kit.click(news, showNews); Kit.click(index, showPet) end
	-- who has no pets yet stands among those that can be won
	local cheer = 0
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
			local joy = math.clamp((os.clock() - cheer - g.i * 0.06) / 1.1, 0, 1)
			local own = (t * 0.21 + g.i * 0.37) % 1 -- jumps for joy now and then
			g.rig:pose(CFrame.new(Vector3.new(g.at.X, g.y, g.at.Z)) * CFrame.Angles(0, math.pi + a + side * 0.12, 0), { t = t + g.i * 3.1, speed = 0, phase = 0, seed = g.i * 1.7, joy = if joy < 1 and cheer > 0 then joy elseif own > 0.8 then (own - 0.8) / 0.2 else nil }, parts, frames, math.clamp((t - 1.5 - g.i * 0.1) * 3, 0.02, 1))
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- small round toys beside PLAY
	local extra = {}
	local function toy(label: string, pic: string, color: Color3, x: number, click: () -> ())
		local b = Kit.button(label, color, { Name = label, Size = px(190, 66), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 1.2, 0), Icon = pic, TextSize = 25, Radius = 16, Stroke = 5, ZIndex = 41, Parent = shade }, click)
		table.insert(extra, { b = b, x = x })
		return b
	end
	toy("Cheer", "Paw", Theme.Pink, -285, function()
		Pets.celebrate()
		cheer = os.clock()
		Fx.sound("reveal", 1.3, 0.5)
		local r = body()
		if r then
			for i, c in { Theme.Yellow, Theme.Pink, Theme.Green, Theme.Blue } do Fx.chips(r.Position + Vector3.new(0, 5, 0), c, 7, 38, 0.6); Fx.burst(r.Position + Vector3.new(0, 5, 0), c, 8, 24, 1.2, if i % 2 == 0 then "star" else "stud") end
		end
	end)
	toy("Music", "Bolt", Theme.Orange, 285, function() info.music() end)
	-- a tap into the world throws stars
	local tap = UIS.InputBegan:Connect(function(i, used)
		if used or (i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch) then return end
		local p = UIS:GetMouseLocation()
		local ray = cam:ViewportPointToRay(p.X, p.Y)
		local c = Color3.fromHSV(math.random(), 0.6, 1)
		Fx.burst(ray.Origin + ray.Direction * 22, c, 9, 12, 0.8, "star")
		Fx.sound("chime", 0.9 + math.random() * 0.7, 0.25)
	end)
	cam.CameraType = Enum.CameraType.Scriptable
	for _, x in letters do
		task.delay(0.5 + x.d, function()
			Fx.tween(x.l, 0.55, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Bounce)
			Fx.sound("tick", 0.8 + x.d * 0.5, 0.6)
		end)
	end
	showNews()
	showPet()
	task.delay(1.9, function()
		Fx.tween(grow, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		Fx.tween(play, 0.7, { Position = UDim2.fromScale(0.5, 0.87) }, Enum.EasingStyle.Back)
		for i, q in extra do task.delay(0.12 * i, function() if not go then Fx.tween(q.b, 0.6, { Position = UDim2.new(0.5, q.x, 0.87, 0) }, Enum.EasingStyle.Back) end end) end
		if not go then
			Fx.tween(news, 0.6, { Position = UDim2.new(0, 34, 0.6, 0) }, Enum.EasingStyle.Back)
			Fx.tween(index, 0.6, { Position = UDim2.new(1, -34, 0.6, 0) }, Enum.EasingStyle.Back)
		end
	end)
	-- the camera falls from the sky and then sways in front of the player and the pets, on the side with the freest view
	local t0, wave = os.clock(), 0
	local angle: number? = nil
	local function hero(t: number): CFrame?
		local r = body()
		if not r then return nil end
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
		return CFrame.lookAt(at + Vector3.new(math.sin(a) * 31, 6.5 + 1.5 * math.sin(t * 0.31), math.cos(a) * 31), at + Vector3.new(0, 3, 0))
	end
	while not go do
		local t = os.clock() - t0
		local a = 0.9 + t * 0.12
		local far = 620 - 330 * smooth(t / 6)
		local high = CFrame.lookAt(O + Vector3.new(math.cos(a) * far, 330 - 170 * smooth(t / 6), math.sin(a) * far), O + Vector3.new(0, 20, 0))
		local near = if t > 1 then hero(t) else nil
		if angle then guestStep(t, angle) end
		cam.CFrame = if near then high:Lerp(near, smooth((t - 1.4) / 4.4)) else high
		cam.FieldOfView = 60 - 8 * smooth((t - 1.4) / 4.4)
		if t > 2.6 then play.Size = px(320 + 10 * math.sin(t * 4), 92 + 5 * math.sin(t * 4)) end
		if t > 4 and t - wave > 5 then -- a wave runs through the logo
			wave = t
			for i, x in letters do
				task.delay(i * 0.045, function()
					if go then return end
					Fx.tween(x.l, 0.16, { Position = UDim2.fromScale(0, -0.14) }, Enum.EasingStyle.Quad)
					task.wait(0.17)
					if not go then Fx.tween(x.l, 0.5, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Bounce) end
				end)
			end
		end
		if os.clock() > nextNews then showNews() end
		if os.clock() > nextPet then showPet() end
		RunS.RenderStepped:Wait()
	end
	tap:Disconnect()
	for i, x in letters do task.delay(i * 0.012, function() Fx.tween(x.l, 0.35, { Position = UDim2.fromScale(0, -6) }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end) end
	Fx.tween(play, 0.3, { Position = UDim2.fromScale(0.5, 1.25) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	for _, q in extra do Fx.tween(q.b, 0.3, { Position = UDim2.new(0.5, q.x, 1.25, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end
	Fx.tween(news, 0.35, { Position = UDim2.new(0, -420, 0.6, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Fx.tween(index, 0.35, { Position = UDim2.new(1, 420, 0.6, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Fx.tween(grow, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Fx.sound("whoosh", 1, 0.7)
	Pets.celebrate()
	for _, g in guests do Fx.burst(g.at + Vector3.new(0, 3, 0), Theme.Yellow, 9, 16, 1.2, "star") end
	yard:Destroy()
	-- around the player to the place behind the back
	local r0 = body()
	if r0 then
		local from, fov = cam.CFrame, cam.FieldOfView
		local d = from.Position - r0.Position
		local a0, r1, h0 = math.atan2(d.X, d.Z), Vector3.new(d.X, 0, d.Z).Magnitude, d.Y
		Fx.run(1.7, function(k)
			local r = body() or r0
			local m = smooth(k)
			local look = r.CFrame.LookVector
			local goal = math.atan2(-look.X, -look.Z)
			local turn = (goal - a0 + math.pi) % (2 * math.pi) - math.pi
			local a = a0 + turn * m
			local far = r1 + (15 - r1) * m
			local eye = r.Position + Vector3.new(math.sin(a) * far, h0 + (6 - h0) * m, math.cos(a) * far)
			local want = CFrame.lookAt(eye, r.Position + Vector3.new(0, 3 + (1.5 - 3) * m, 0))
			cam.CFrame = from:Lerp(want, smooth(k * 3)) -- the first moment keeps the old look
			cam.FieldOfView = fov + (70 - fov) * m
		end)
	end
	cam.CameraType = Enum.CameraType.Custom
	yard:Destroy()
	shade:Destroy()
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
	local p, s = b.AbsolutePosition, b.AbsoluteSize
	hand.Position = UDim2.fromOffset((p.X + s.X) / k + 6 + 12 * math.abs(math.sin(t * 5)), (p.Y + s.Y / 2) / k)
end

-- ---------- steps ----------
-- { text, goal(state) -> world point or nil, done(state) -> bool, button = hud button name }
-- one step: the tutorial is over as soon as the first egg is bought
T.Steps = {
	{ text = "Go to the spinning egg and open it!", goal = "egg", done = function(s: any) return #s.pets > 0 or (s.eggs or 0) > 0 end },
}
T.since = nil :: number?
return T
