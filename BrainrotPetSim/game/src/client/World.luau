--!strict
-- Builds one world out of data: ground, collisions, props, breakables, signs, moving parts.
local RS = game:GetService("ReplicatedStorage")
local Shared = script.Parent.Parent.Shared
local Sign = require(script.Parent.ui.Sign)
local Mesh, Fx = require(script.Parent.Mesh), require(script.Parent.Fx)
local Foes = require(Shared.Foes)
local Treadmill = require(script.Parent.Treadmill)
local Config, L, Places, Theme = require(Shared.Config), require(Shared.Logic), require(Shared.Places), require(Shared.Theme)
local W = {}
W.id = 0
W.folder = nil :: Folder?
W.data = nil :: any
W.breaks = {} :: { any }
W.toys = {} :: { any } -- {kind, index, cf, part?}
W.sway = {} :: { any } -- trees and flowers that lean in the wind
W.move = {} :: { (number, number) -> () }
W.gates = {} :: { any }
W.falls = {} :: { { cf: CFrame, sc: Vector3, edge: boolean? } } -- waterfalls, see Water
W.boards = {} :: { any }
W.chest = nil :: any -- the daily chest: { cf, s, parts, items }
W.solids = {} :: { BasePart } -- the invisible bodies of everything
W.placed = {} :: { any } -- every visible thing: { name, m, cf, sc, tone }, see Soil
W.progress = 0
W.WADE = 1.75 -- depth of the water: up to the knees
W.sea = nil :: number? -- height of the water or lava
W.lab = nil :: any -- the Fusion Lab: { cf, text, anchor }

-- how the rivers of every world look. foam: colour of waves, jets and splashes; fall: model of its waterfalls
W.RIVER = {
	{ color = Color3.fromRGB(34, 172, 246), clear = 0.4, floor = Color3.fromRGB(150, 226, 236), fall = "Waterfall", drop = Color3.fromRGB(215, 240, 255) },
	{ color = Color3.fromRGB(104, 66, 255), clear = 0.3, floor = Color3.fromRGB(96, 78, 214), fall = "VoidFall", foam = Color3.fromRGB(206, 246, 255), drop = Color3.fromRGB(150, 240, 255) },
	{ color = Color3.fromRGB(64, 196, 236), clear = 0.35, floor = Color3.fromRGB(176, 232, 246), fall = "Waterfall", drop = Color3.fromRGB(230, 250, 255) },
	{ color = Color3.fromRGB(255, 90, 10), clear = 0, floor = Color3.fromRGB(80, 20, 10), fall = "LavaFall", foam = Color3.fromRGB(255, 206, 70), drop = Color3.fromRGB(255, 170, 40), lava = true },
	{ color = Color3.fromRGB(255, 204, 92), clear = 0.3, floor = Color3.fromRGB(255, 234, 178), fall = "GoldFall", drop = Color3.fromRGB(255, 246, 214) },
} :: { any }
W.river = W.RIVER[1] :: any

local Block = require(script.Parent.Block)
local Puppet, Mut = require(script.Parent.Puppet), require(Shared.Mutations)
local function solid(size: Vector3, cf: CFrame, class: string?): BasePart
	local p = Instance.new(class or "Part") :: any
	p.Anchored, p.Size, p.CFrame, p.Transparency, p.CanTouch, p.CastShadow = true, size, cf, 1, false, false
	p.CanQuery = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 0.7, 0)
	p.Parent = W.folder
	table.insert(W.solids, p)
	return p
end
-- one floor triangle -> two wedge parts with the given thickness (top face is level)
local function prism(a: Vector3, b: Vector3, c: Vector3, h: number)
	local ab, ac, bc = b - a, c - a, c - b
	local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if x > y and x > z then c, a = a, c elseif y > z and y > x then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 0.5 then return end
	right = right.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local down = Vector3.new(0, -h / 2, 0)
	for _, p in {
		solid(Vector3.new(h, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2 + down, right, up, back), "WedgePart"),
		solid(Vector3.new(h, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2 + down, -right, up, -back), "WedgePart"),
	} do p.Name, p.CanQuery = "Floor", true end -- the camera stops at everything called Floor, see Cam
end

-- h: font size in studs, width: the words are never wider than this
local TextService = game:GetService("TextService")
local function label(parent: Instance, cf: CFrame, text: string, h: number, color: Color3, width: number)
	local p = solid(Vector3.new(width, h * 1.45, 0.05), cf)
	p.CanCollide, p.Transparency = false, 1
	p.Parent = parent
	local g = Instance.new("SurfaceGui")
	local px = math.min(28, 96 / (h * 1.21)) -- Roblox draws text up to size 100
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance, g.AlwaysOnTop = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, px, 0, 1200, false
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextColor3 = 1, Theme.Font, text, color
	l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	-- the size is counted here: TextScaled without wrapping falls back to tiny letters, with wrapping it may break the line
	local function fit()
		local size, room = math.min(100, h * px), width * px * 0.94
		local ok, b = pcall(function() return TextService:GetTextSize(l.Text, size, Theme.Font, Vector2.new(1e5, 1e5)) end)
		local wide = if ok and b then b.X else #l.Text * size * 0.62
		l.TextSize = math.floor(math.max(8, size * math.min(1, room / math.max(wide, 1))))
	end
	fit()
	l:GetPropertyChangedSignal("Text"):Connect(fit)
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = h * px * 0.09, Theme.Ink, l
	l.Parent = g
	g.Parent = p
	return p, l, g
end
W.label = label

local TRUNK = { Oak = 3.6, Pine = 2.9, Palm = 2.6, CubeTree = 2.9, DeadTree = 2.8, FireTree = 2.6, SnowPine = 2.9, PinkTree = 2.5, GoldTree = 2.5, Lamp = 1.9, LampBlue = 1.9 } :: { [string]: number }
local Solids: any = require(RS:WaitForChild("Data"):WaitForChild("Solids") :: ModuleScript)
local EXACT = { Bridge = true, RopeBridge = true, Pen = true, Dock = true, Portal = true, Arch = true, Rib = true, Boat = true, Trampoline = true, Treadmill = true }
-- crooked things: boxes left holes in them, so the physics feels the model itself
local SHAPE = { Windmill = true, Hoop = true, Mushroom = true, Meteor = true, CloudRock = true, Spire = true, IceSpike = true } :: { [string]: boolean }
local function shaped(kind: string): boolean return SHAPE[kind] or string.sub(kind, 1, 4) == "Rock" and kind ~= "Rocket" or string.sub(kind, 1, 7) == "Crystal" end
local LEAN = { Oak = 0.02, Pine = 0.016, Palm = 0.035, CubeTree = 0.018, PinkTree = 0.024, GoldTree = 0.02, FlowerBlue = 0.09, FlowerPink = 0.09, FlowerYellow = 0.09, FlowerWhite = 0.09, FlowerGlow = 0.09, Bush = 0.03, SnowPine = 0.012, FireTree = 0.03, Banner = 0.05, BannerBlue = 0.05 } :: { [string]: number }
-- every tree has four forms (gen/trees.py), an own height, lean and tone, so neighbours never look like copies
local FORMS = { Oak = true, Pine = true, CubeTree = true, Palm = true, DeadTree = true, Mushroom = true, SnowPine = true, FireTree = true, GoldTree = true, PinkTree = true, Alien = true, AlienB = true } :: { [string]: boolean }
local function dice(a: number, b: number): number return math.sin(a * 12.9898 + b * 78.233) * 43758.5453 % 1 end
local TOY = { Trampoline = true, Cannon = true, Treadmill = true, Hoop = true, JumpPad = true, Windmill = true }
-- models without own solids: how much of their width is really in the way
local ROUGH = { Alien = 0.4, AlienB = 0.4, Bush = 0.9 } :: { [string]: number }
local CROWN = { Oak = 0.6, Pine = 0.42, CubeTree = 0.72, SnowPine = 0.42, GoldTree = 0.6, PinkTree = 0.6 } :: { [string]: number }
local function starts(s: string, p: string): boolean return string.sub(s, 1, #p) == p end

local step = 0
W.tick = 0
local function breathe(n: number)
	step += n
	if step > 60 or os.clock() - W.tick > 0.012 then step = 0; task.wait(); W.tick = os.clock() end
end

-- things that really shine: { colour, brightness, distance, height of the light, z }
local C3 = Color3.fromRGB
local GLOW = {
	Lamp = { C3(255, 206, 110), 1.6, 30, 12 }, LampBlue = { C3(110, 220, 255), 1.6, 30, 12 }, Portal = { C3(90, 220, 255), 2, 34, 10, 3 }, Shop = { C3(255, 210, 130), 1.6, 26, 11, 12 }, EggShop = { C3(255, 210, 130), 1.6, 26, 11, 12 }, UpgradeShop = { C3(255, 210, 130), 1.6, 26, 11, 12 },
	Altar = { C3(220, 110, 255), 1.8, 30, 11 }, Oven = { C3(255, 130, 40), 2, 36, 8, 10 }, FireTree = { C3(255, 120, 40), 1.3, 24, 9 }, NeonTower = { C3(200, 110, 255), 1.5, 34, 14 }, Crater = { C3(150, 255, 80), 1.3, 24, 3 },
	Arena1 = { C3(230, 255, 150), 1.3, 46, 13 }, Arena2 = { C3(120, 220, 255), 1.6, 50, 13 }, Arena3 = { C3(170, 250, 255), 1.2, 46, 13 }, Arena4 = { C3(255, 150, 60), 1.7, 50, 13 }, Arena5 = { C3(255, 230, 130), 1.2, 46, 13 },
} :: { [string]: { any } }
W.lights = {} :: { { l: PointLight, at: Vector3 } }

-- signs come from the model; gates and boards get live texts instead of the painted ones
local BACK = { Wheel = true, Portal = true, Board = true, Altar = true }
local function sign(kind: string, cf: CFrame, sc: Vector3, only: number?): (any, any)
	local last, second
	local back = BACK[kind] or starts(kind, "Gate") or starts(kind, "Arena")
	for i, s in W.data.signs[kind] or {} do
		if only and i > only then break end
		local _, l = label(W.folder :: Folder, cf * CFrame.new(Vector3.new(s.p[1], s.p[2], s.p[3]) * sc) * CFrame.Angles(0, math.pi, 0), s.t, s.h * sc.Y, Color3.fromHex(s.c), s.w * sc.X)
		if back then
			local _, b = label(W.folder :: Folder, cf * CFrame.new(Vector3.new(s.p[1], s.p[2], s.p[3] - 1.5) * sc), s.t, s.h * sc.Y, Color3.fromHex(s.c), s.w * sc.X)
			l:GetPropertyChangedSignal("Text"):Connect(function() b.Text = l.Text end)
		end
		if i == 1 then last = l else second = l end
	end
	return last, second
end

-- the models of the enemies are built one by one while the player is already in the game: the nearest first. There are hundreds of them:
-- only those around the player (and around the camera of a film) have a body, W.rest puts the others to sleep
local late: { [any]: number } = {}
local bringing = false
local function reach(b: any, root: Vector3?): number
	local d = (b.cf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
	return if root then math.min(d, (b.cf.Position - root).Magnitude) else d
end
local function here(): Vector3?
	local ch = game:GetService("Players").LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root and root.Position.Y > -200 then root.Position else nil
end
local function sight(): number return if Fx.low then 190 else 340 end
local function bring()
	if bringing then return end
	bringing = true
	task.spawn(function()
		while next(late) do
			local root = here()
			local best: any, bd = nil, math.huge
			for b in late do
				if W.breaks[b.i] ~= b or not b.alive then late[b] = nil continue end
				local d = reach(b, root)
				if d < bd then best, bd = b, d end
			end
			if not best then break end
			if bd > sight() then task.wait(0.25) continue end
			local tries = late[best]
			late[best] = nil
			local ok = Mesh.get("Props", if best.mut then best.model .. "#" .. best.mut else best.model)
			if W.breaks[best.i] == best and best.alive and not best.parts then
				if ok then W.breakable(best.i, true, bd > 110) elseif tries < 3 then late[best] = tries + 1; task.wait(1) end
			end
			task.wait(if bd < 160 then 0 else 0.03)
		end
		bringing = false
	end)
end
local rested = 0
function W.rest(t: number) -- twice a second: who is far away loses his body until somebody comes near again
	if t - rested < 0.5 then return end
	rested = t
	local root, far = here(), sight() + 50
	for _, b in W.breaks do
		if b.foe and not b.boss and b.alive and b.parts and not b.grow and not b.held and not b.hunt and t - (b.fight or 0) > 4 and reach(b, root) > far then
			for _, p in b.parts do p:Destroy() end
			b.parts, b.fullOf, b.full, b.mob = nil, nil, nil, nil
			if b.aura then b.aura:Destroy(); b.aura = nil end
			if b.wall then b.wall.CanCollide = false end
			late[b] = 0
			bring()
		end
	end
end
function W.breakable(i: number, alive: boolean, quick: boolean?)
	local b = W.breaks[i]
	if not b then return end
	b.alive = alive
	b.i = b.i or i
	if b.wall then b.wall.CanCollide = alive end
	if alive then
		b.hp = 1
		local look = if b.foe and not b.boss then Mut.get(b.mut) else nil
		if b.foe and not b.boss and not b.parts and (reach(b, here()) > sight() or Foes.Home[b.model] and not Mesh.has("Props", if look then b.model .. "#" .. look.id else b.model)) then
			late[b] = 0
			bring()
			return
		end
		local m = Mesh.get("Props", if look then b.model .. "#" .. look.id else b.model or b.kind)
		if not m or b.parts then return end
		b.high = math.clamp(m.center.Y + m.size.Y / 2 + 2.4, 12.6, 19) -- where its name hangs: above a halo too, see Plates
		if b.home then -- it comes back where it lives, not where it was beaten
			b.cf, b.roam, b.hunt, b.mob = b.home, nil, nil, nil
			if b.wall then b.wall.CFrame = b.cf * b.wallAt; Block.move(b, b.wall.Position.X, b.wall.Position.Z) end
		end
		b.parts, b.items = Mesh.place(m, b.cf, Vector3.one * b.s, W.folder), m.items
		if b.aura then b.aura:Destroy(); b.aura = nil end
		if look then b.aura, b.auraAt = Puppet.shell(m, look, b.s, W.folder), CFrame.new(m.center * b.s); b.aura.CFrame = b.cf * b.auraAt end
		if not b.wall then -- nobody walks through it while it stands there
			local wide = if b.foe and string.find("bird spider scorpion fly", b.foe.act) then 0.5 else 0.8 -- wings and long legs are no wall
			local size = m.size * b.s * Vector3.new(wide, 0.94, wide)
			local cf = b.cf * CFrame.new(m.center * b.s)
			b.wall, b.wallAt = solid(size, cf), CFrame.new(m.center * b.s)
			Block.add(cf, size, b.cf.Position.Y, b)
		end
		b.wall.CanCollide = true
		b.grow = not quick
		if b.grow then task.delay(0.6, function() b.grow = false end) end
		if not quick then
			local parts = b.parts
			for q, p in parts do
				local full, cf = p.Size, p.CFrame
				p.Size, p.CFrame = full * 0.1, b.cf
				Fx.tween(p, 0.55, { Size = full, CFrame = cf }, Enum.EasingStyle.Back)
			end
		end
	elseif b.parts then
		for _, p in b.parts do p:Destroy() end
		b.parts = nil
	end
	if not alive and b.aura then -- the last sparks burn out by themselves
		local a = b.aura
		b.aura = nil
		for _, e in a:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false elseif e:IsA("Light") then e:Destroy() end end
		task.delay(2.5, function() a:Destroy() end)
	end
end

-- the boss of this world comes to one of its places. Every visit is a new entry
function W.boss(i: number, zone: number, spot: number, till: number, hp: number, quick: boolean?): any
	local at = Foes.Spots[W.id][zone][spot]
	local name = Foes.Bosses[W.id]
	local pos = Places.Offset[W.id] + Vector3.new(at[1], at[2], at[3])
	local old = W.breaks[i]
	if old and old.alive then W.breakable(i, false) end
	local sp = W.data.spawn
	local b = { kind = "Boss", boss = true, model = name, foe = Foes.Kinds[name], cf = CFrame.new(pos) * CFrame.Angles(0, math.atan2(sp[1] - at[1], sp[3] - at[3]), 0), zone = zone, s = Config.Boss.size, alive = true, hp = hp, i = i, till = till } :: any
	local m = Mesh.get("Props", name)
	b.top = if m then (m.center.Y + m.size.Y / 2) * b.s else 14 * b.s -- how high its horns reach
	b.wide = if m then math.max(m.size.X, m.size.Z * 0.7) * b.s else 12 * b.s
	W.breaks[i] = b
	W.breakable(i, true, true)
	b.hp = hp
	return b
end

local token = 0
function W.clear()
	token += 1
	if W.folder then W.folder:Destroy() end
	W.folder = nil
	Block.clear()
	workspace.Terrain:Clear()
	for _, x in W.lights do if x.l.Parent then x.l.Parent:Destroy() end end
	W.lights, W.chest, W.lab, W.solids, W.placed = {}, nil, nil, {}, {}
	W.breaks, W.toys, W.sway, W.move, W.gates, W.boards, W.fences, W.falls = {}, {}, {}, {}, {}, {}, {}, {}
end
-- yields while it builds; done near the spawn first. progress goes 0..1
-- soon: call ready after so many props already
function W.build(id: number, dead: any, ready: (() -> ())?, soon: number?)
	W.clear()
	local my = token
	local data = require(RS:WaitForChild("Data"):WaitForChild("World" .. id) :: ModuleScript) :: any
	W.id, W.data, W.progress, W.river, W.near = id, data, 0, W.RIVER[id], false
	local O = Places.Offset[id]
	local F = Instance.new("Folder")
	F.Name = "World"
	F.Parent = workspace
	W.folder = F
	-- models of the other worlds are thrown away
	local used = { Player = true }
	for _, k in data.kinds do used[k] = true end
	for i, b in data.br do used[if b[1] == "PiggyBank" then Foes.of(id, b[6], i) else b[1]] = true end
	used[Foes.Bosses[id]] = true
	used[W.river.fall] = true
	Mesh.sweep(function(folder, name)
		if string.sub(name, 1, 4) == "Gust" or string.sub(name, 1, 4) == "Gear" or name == "Cube1" or name == "Cube2" or name == "CubeCoin" or name == "CubeGem" or name == "CubeStar" then return true end
		if folder == "Ground" then return starts(name, "W" .. id .. "_") end
		return used[name] or used[(string.gsub(name, "_%d$", ""))] or starts(name, "Water") or starts(name, "Guide") or false
	end)
	local function live(): boolean return my == token end
	-- floors
	for _, f in data.floors do
		local v, top = f[4], f[2]
		for t = 1, #v, 6 do
			prism(O + Vector3.new(v[t], top, v[t + 1]), O + Vector3.new(v[t + 2], top, v[t + 3]), O + Vector3.new(v[t + 4], top, v[t + 5]), math.max(top - f[3], 2))
			breathe(1)
			if not live() then return end
		end
	end
	W.progress = 0.12
	-- ground
	local ground = {}
	for _, s in RS.Assets.Ground:GetChildren() do
		if starts(s.Name, "W" .. id .. "_") then table.insert(ground, s.Name) end
	end
	local sp = Vector3.new(data.spawn[1], 0, data.spawn[3])
	-- a plate is called W1_m2_3: its place in steps of about 310 studs, m = minus. The nearest first
	local function far(name: string): number
		local x, z = string.match(name, "_(m?%d+)_(m?%d+)")
		if not x then return 0 end
		local function num(q: string): number return tonumber((string.gsub(q, "m", "-"))) or 0 end
		return (Vector3.new((num(x) + 0.5) * 310, 0, (num(z :: string) + 0.5) * 310) - sp).Magnitude
	end
	table.sort(ground, function(a, b) return far(a) < far(b) end)
	local order = {}
	for i, p in data.props do table.insert(order, i) end
	table.sort(order, function(a, b)
		local p, q = data.props[a], data.props[b]
		return (Vector3.new(p[2], 0, p[4]) - sp).Magnitude < (Vector3.new(q[2], 0, q[4]) - sp).Magnitude
	end)
	-- every model waits a few frames for the engine, so several are made at the same time, in the order they are needed
	local queue: { any } = {}
	for _, name in ground do table.insert(queue, { "Ground", name }) end
	local asked: { [string]: boolean } = {}
	for _, i in order do
		local kind = data.kinds[data.props[i][1]]
		if asked[kind] or kind == "Treadmill" or kind == "Waterfall" then continue end
		asked[kind] = true
		table.insert(queue, { "Props", kind, if EXACT[kind] or string.sub(kind, 1, 4) == "Cave" then Enum.CollisionFidelity.PreciseConvexDecomposition else nil })
	end
	local at = 0
	for _ = 1, 5 do
		task.spawn(function()
			while at < #queue and live() do
				at += 1
				local q = queue[at]
				pcall(Mesh.get, q[1], q[2], q[3])
			end
		end)
	end
	for n, name in ground do
		local m = Mesh.get("Ground", name)
		if not live() then return end
		if m then
			for _, p in Mesh.place(m, CFrame.new(O), Vector3.one, F) do
				if p.Name ~= "Water" then p.CastShadow = false end
			end
		end
		W.progress = 0.12 + 0.3 * n / #ground
		if n >= 4 then W.near = true end -- the plates around the spawn lie there
		breathe(30)
	end
	-- rivers and sea. The surface is a picture that runs; under it lies a floor, so it is only knee deep.
	-- Worlds that float in the sky have no sea: plates of water lie between their lands and pour over the edge
	local style = W.RIVER[id]
	local spots = (require(RS:WaitForChild("Data"):WaitForChild("Waves") :: ModuleScript) :: any)[tostring(id)]
	local plates: { { number } } = spots and spots.plates or {}
	if not (spots and spots.plates) then
		for x = -2, 1 do
			for z = -2, 1 do table.insert(plates, { x * 2048, z * 2048, 2048, 2048 }) end
		end
	end
	local top = O.Y + data.seaY - (if style.lava then 0.7 else 0.25)
	W.sea = top
	local waves = {}
	for _, q in plates do
		local mid = Vector3.new(O.X + q[1] + q[3] / 2, 0, O.Z + q[2] + q[4] / 2)
		local thick = if spots and spots.plates then 0.2 else 1
		local sea = solid(Vector3.new(q[3], thick, q[4]), CFrame.new(mid + Vector3.new(0, top - thick / 2, 0)))
		sea.Name, sea.CanCollide = "Sea", false
		-- not see-through: the engine draws names and signs under every see-through surface. The light floor is mixed into the colour instead
		sea.Color, sea.Material, sea.Transparency = style.color:Lerp(style.floor, style.clear * 0.7), if style.lava then Enum.Material.Neon else Enum.Material.SmoothPlastic, 0
		sea.Reflectance = if style.lava then 0 else 0.06
		local img = Mesh.waves()
		if img then
			pcall(function()
				-- the net of light goes with the current, the strokes of the stream run faster over it: one sees that it flows
				for n, x in { { 56, 0.3, img }, { 74, 0.42, Mesh.stream() } } do
					if not x[3] then continue end
					local tex = Instance.new("Texture") :: any
					tex.Face, tex.StudsPerTileU, tex.StudsPerTileV, tex.Transparency, tex.ZIndex = Enum.NormalId.Top, x[1], x[1], x[2], n
					tex.ColorMapContent = x[3]
					tex.Parent = sea
					table.insert(waves, { tex = tex, u = q[1] % x[1], v = q[2] % x[1], size = x[1], back = n == 2 }) -- the picture goes on from plate to plate
				end
			end)
		end
		if not style.lava then -- a real light floor under the water, players and pets walk on it
			local floor = O.Y + data.seaY - W.WADE
			local sand = solid(Vector3.new(q[3], 4, q[4]), CFrame.new(mid + Vector3.new(0, floor - 2, 0)))
			sand.Name, sand.Transparency, sand.CanQuery = "Sand", 0, true
			sand.Color, sand.Material = sea.Color, Enum.Material.SmoothPlastic -- like the water: from very far away it shines through the thin sea as a pale patch
			local field = Mesh.fieldImage()
			if field then
				pcall(function()
					local tex = Instance.new("Texture") :: any
					tex.Face, tex.StudsPerTileU, tex.StudsPerTileV = Enum.NormalId.Top, Mesh.Field, Mesh.Field
					tex.OffsetStudsU, tex.OffsetStudsV = q[1] % Mesh.Field, q[2] % Mesh.Field
					tex.ColorMapContent, tex.Color3 = field, sand.Color
					tex.Parent = sand
				end)
			end
		end
	end
	-- the ponds on the high lands lie in the mesh of the ground: the same net runs over them
	local net = Mesh.waves()
	for _, p in if net then F:GetChildren() else {} do
		if not p:IsA("BasePart") or p.Name ~= "Water" or p.Size.Y < 0.5 and p.Position.Y - top < 2 then continue end
		pcall(function()
			local tex = Instance.new("Texture") :: any
			tex.Face, tex.StudsPerTileU, tex.StudsPerTileV, tex.Transparency = Enum.NormalId.Top, 32, 32, 0.35
			tex.ColorMapContent = net
			tex.Parent = p
			table.insert(waves, { tex = tex, u = 0, v = 0, size = 32, back = false })
		end)
	end
	table.insert(W.move, function(_, t)
		local k = if style.lava then 0.4 else 1
		-- the net sways a little from side to side, the stream runs straight on
		local u, v = 1.5 * math.sin(t * 0.7) + 0.6 * math.sin(t * 1.7), -t * 7 * k - 0.9 * math.sin(t * 0.9)
		local u2, v2 = 0.8 * math.sin(t * 0.5 + 1), -t * 15 * k
		for _, x in waves do
			if x.back then x.tex.OffsetStudsU, x.tex.OffsetStudsV = (u2 + x.u) % x.size, (v2 + x.v) % x.size else x.tex.OffsetStudsU, x.tex.OffsetStudsV = (u + x.u) % x.size, (v + x.v) % x.size end
		end
	end)
	for _, e in spots and spots.ends or {} do -- the river falls over the edge of the world
		local m = Mesh.get("Props", style.fall)
		if not live() then return end
		local sc = Vector3.new(e[4] / 21, 2.6, 1.7)
		local cf = CFrame.new(O + Vector3.new(e[1], data.seaY - 0.35 - 30 * sc.Y, e[2])) * CFrame.Angles(0, math.rad(e[3]), 0)
		if m then Mesh.place(m, cf, sc, F) end
		table.insert(W.falls, { cf = cf, sc = sc, edge = true })
	end
	-- things that can be broken
	for i, b in data.br do
		W.breaks[i] = { kind = b[1], cf = CFrame.new(O + Vector3.new(b[2], b[3], b[4])) * CFrame.Angles(0, math.rad(b[5]), 0), zone = b[6], s = b[7], alive = true, hp = 1, i = i }
		if b[1] == "PiggyBank" then W.breaks[i].model = Foes.of(id, b[6], i); W.breaks[i].foe = Foes.Kinds[W.breaks[i].model] end
	end
	-- props, from the spawn outwards
	local count: { [string]: number } = {}
	local index: { [number]: number } = {}
	for i, p in data.props do -- the same numbering as on the server
		local k = data.kinds[p[1]]
		if starts(k, "Cave") then k = "Cave" end
		count[k] = (count[k] or 0) + 1
		index[i] = count[k]
	end
	for n, i in order do
		local p = data.props[i]
		local kind = data.kinds[p[1]]
		local fall = kind == "Waterfall"
		if fall then kind = style.fall end -- lava in the inferno, star light in space
		local cf = CFrame.new(O + Vector3.new(p[2], p[3], p[4])) * CFrame.Angles(0, math.rad(p[5]), 0)
		local sc = Vector3.new(p[6], p[7], p[8])
		if kind == "Treadmill" then -- every world has its own one, made in Treadmill.luau
			local x = Treadmill.build(id, cf, F)
			x.kind, x.i, x.sc = kind, index[i], sc
			table.insert(W.toys, x)
			breathe(30)
			if not live() then return end
			continue
		end
		local exact = EXACT[kind] or string.sub(kind, 1, 4) == "Cave" -- one walks into a cave
		local model, tone = kind, nil :: Color3?
		if FORMS[kind] then
			local form = math.floor(dice(p[2], p[4]) * 4) + 1
			if form > 1 then model = kind .. "_" .. form end
			local a, b, c = dice(p[4], p[2] + 3), dice(p[2] + 7, p[4]), dice(p[2], p[4] + 11)
			sc *= Vector3.new(0.9 + 0.22 * b, 0.86 + 0.34 * a, 0.9 + 0.22 * b)
			cf *= CFrame.Angles((b - 0.5) * 0.1, 0, (c - 0.5) * 0.1)
			tone = Color3.new(1 - 0.16 * a, 1 - 0.1 * c, 1 - 0.2 * b)
		end
		local own = shaped(kind)
		local m = Mesh.get("Props", model, if exact or own then Enum.CollisionFidelity.PreciseConvexDecomposition else nil, own)
		if not live() then return end
		if m then
			local parts = Mesh.place(m, cf, sc, F)
			table.insert(W.placed, { name = model, m = m, cf = cf, sc = sc, tone = tone })
			local size, mid = m.size * sc, m.center * sc
			if tone then for _, q in parts do if q.Name ~= "Neon" then q.Color = tone end end end
			for _, q in parts do
				if q.Name == "Neon" or q.Name == "Outline" then continue end
				if exact then q.CanCollide, q.CanQuery = true, true elseif q.Transparency < 0.3 then q.CanQuery, q.CollisionGroup = true, "Scene" end -- only the names of ui/Sign.luau look at this group
			end
			if own then
				for _, q in parts do
					local c = q:Clone()
					c.Name, c.Transparency, c.CastShadow, c.CanCollide, c.CanQuery, c.CollisionGroup, c.Parent = "Solid", 1, false, true, false, "Default", F
				end
			end
			if not exact then
				local tr = TRUNK[kind]
				if kind == "Stairs" then -- ramp: walks smoother than steps
					solid(Vector3.new(22 * sc.X, 10 * sc.Y, 20 * sc.Z), cf * CFrame.new(0, 5 * sc.Y, 10.6 * sc.Z) * CFrame.Angles(0, math.pi, 0), "WedgePart").CanQuery = true
					for _, x in { -12, 12 } do -- the grey sides (gen/props.py, stairs): a low wall with a slope on it, and the post in front
						solid(Vector3.new(2.2, 2.4, 20.6) * sc, cf * CFrame.new(Vector3.new(x, 1.2, 10.1) * sc)).CanQuery = true
						solid(Vector3.new(2.2, 9.6, 20.6) * sc, cf * CFrame.new(Vector3.new(x, 7.2, 10.1) * sc) * CFrame.Angles(0, math.pi, 0), "WedgePart").CanQuery = true
						solid(Vector3.new(3, 4.4, 3) * sc, cf * CFrame.new(Vector3.new(x, 2.2, 21) * sc)).CanQuery = true
					end
				elseif tr then
					local s2 = Vector3.new(tr * sc.X, size.Y * 0.9, tr * sc.Z)
					solid(s2, cf * CFrame.new(0, size.Y * 0.45, 0))
					Block.add(cf * CFrame.new(0, size.Y * 0.45, 0), s2, cf.Position.Y)
					Block.wall(cf * CFrame.new(0, size.Y * 0.45, 0), s2, tr > 2) -- only the trunk: the camera goes through leaves
					local cr = CROWN[kind]
					if cr then
						local d = math.min(size.X, size.Z) * cr
						local top = solid(Vector3.new(size.Y * 0.5, d, d), cf * CFrame.new(mid.X, size.Y * 0.72, mid.Z) * CFrame.Angles(0, 0, math.pi / 2)) :: any
						top.Shape = Enum.PartType.Cylinder
					end
				elseif ROUGH[kind] then
					local k = ROUGH[kind]
					local s2, at = Vector3.new(size.X * k, size.Y * 0.9, size.Z * k), cf * CFrame.new(mid.X, size.Y * 0.45, mid.Z)
					solid(s2, at)
					Block.add(at, s2, cf.Position.Y)
					if kind ~= "Bush" then Block.wall(at, Vector3.new(size.X * 0.85, size.Y * 0.9, size.Z * 0.85), true) end
				elseif kind == "Windmill" then
					Block.add(cf * CFrame.new(mid), Vector3.new(size.X * 0.42, size.Y, size.Z * 0.42), cf.Position.Y)
					Block.wall(cf * CFrame.new(mid), Vector3.new(size.X * 0.42, size.Y, size.Z * 0.42), true)
				elseif starts(kind, "ObbyPad") then
					solid(Vector3.new(10, 2.6, 10) * sc, cf).CanQuery = true
				else -- the same boxes and cylinders the model is made of (gen/solids.py)
					local walk = starts(kind, "Arena")
					local list = Solids[kind] or {}
					for _, q in list do
						local r = CFrame.fromMatrix(Vector3.zero, Vector3.new(q[8], q[11], q[14]), Vector3.new(q[9], q[12], q[15]), Vector3.new(q[10], q[13], q[16]))
						local s2, at = Vector3.new(q[5] * (r.XVector * sc).Magnitude, q[6] * (r.YVector * sc).Magnitude, q[7] * (r.ZVector * sc).Magnitude), cf * CFrame.new(Vector3.new(q[2], q[3], q[4]) * sc) * r
						if not own then
							local part = solid(s2, at)
							if q[1] == "c" then (part :: any).Shape = Enum.PartType.Cylinder end
							part.CanQuery = walk
						end
						Block.add(at, s2, cf.Position.Y)
						Block.wall(at, s2, s2.X + s2.Y + s2.Z - math.max(s2.X, s2.Y, s2.Z) - math.min(s2.X, s2.Y, s2.Z) > 2.4) -- the camera stands behind nothing but thin poles
					end
					breathe(#list)
					if walk then -- the ropes around the ring, open where the steps are; the steps and the torches beside them
						local function post(k: number): Vector3 local a = math.rad(k * 22.5 + 11.25); return Vector3.new(22 * math.cos(a), 0, -22 * math.sin(a)) end
						for k = 0, 15 do
							local a, b = post(k) * sc, post(k + 1) * sc
							solid(Vector3.new(1.4, 7, 1.4) * sc, cf * CFrame.new(a + Vector3.new(0, 5.6 * sc.Y, 0)))
							if k ~= 11 then solid(Vector3.new(0.5, 5.2 * sc.Y, (b - a).Magnitude), cf * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, 4.8 * sc.Y, 0)) end
						end
						for k, h in { 1.65, 1.1, 0.55 } do solid(Vector3.new(11, h, 1.9) * sc, cf * CFrame.new(Vector3.new(0, h / 2, 22.7 + 1.7 * k) * sc)).CanQuery = true end
						for _, x in { -15.5, 15.5 } do solid(Vector3.new(2.8, 8, 2.8) * sc, cf * CFrame.new(Vector3.new(x, 4, 26.6) * sc)) end
					end
				end
			end
			local glow = GLOW[kind]
			if glow then
				local a = Instance.new("Attachment")
				a.WorldPosition = (cf * CFrame.new(Vector3.new(0, glow[4], glow[5] or 0) * sc)).Position
				a.Parent = workspace.Terrain
				local l = Instance.new("PointLight")
				l.Color, l.Brightness, l.Range, l.Shadows, l.Enabled = glow[1], glow[2] * (if data.id == 2 or data.id == 4 then 0.8 else 0.55), math.min(glow[3] * sc.X, 60), false, false
				l.Parent = a
				table.insert(W.lights, { l = l, at = a.WorldPosition })
			end
			if LEAN[kind] then
				local off = {}
				-- of a flag only the cloth moves, it hangs on the bar; the pole stands still
				local moving, hinge = parts, 0
				if starts(kind, "Banner") then
					moving, hinge = {}, 15.6 * sc.Y
					for q, part in parts do if m.items[q].limb == "Cloth" then table.insert(moving, part) end end
				end
				local base = cf * CFrame.new(0, hinge, 0)
				for q, part in moving do off[q] = base:ToObjectSpace(part.CFrame) end
				table.insert(W.sway, { cf = base, parts = moving, off = off, k = LEAN[kind], seed = p[2] * 0.031 + p[4] * 0.017 })
			end
			if kind == "Chest" then W.chest = { cf = cf, s = sc.X, parts = parts, items = m.items } end
			if fall then
				solid(Vector3.new(22, 32.6, 3.6) * sc, cf * CFrame.new(Vector3.new(0, 14.3, -1.9) * sc)) -- nobody walks into the wall of water
				table.insert(W.falls, { cf = cf, sc = sc })
			end
			if TOY[kind] or starts(kind, "Cave") then table.insert(W.toys, { kind = if starts(kind, "Cave") then "Cave" else kind, i = index[i], cf = cf, sc = sc, parts = parts }) end
			if starts(kind, "Gate") then
				local z = Places.zone(data, Vector3.new(p[2] * 1.3, 0, p[4] * 1.3))
				local wall = solid(Vector3.new(27, 18, 0.6) * sc, cf * CFrame.new(0, 9 * sc.Y, 0))
				wall.CanCollide, wall.Material = false, Enum.Material.ForceField
				local zone = L.zone(id, z)
				local color = Color3.fromHex(zone.color)
				wall.Color = color
				local name, cost = sign(kind, cf, sc)
				name.Text = string.upper(zone.name)
				cost.Text = "CLOSED"
				-- no price here: E next to the border opens the window of the zone
				W.gates[z] = { cf = cf, wall = wall, cost = cost, name = name, zone = z }
			elseif kind == "Board" then
				local bi = index[i]
				local info = Config.Boards[bi]
				local head = sign(kind, cf, sc, 1)
				head.Text = info.name
				local face = solid(Vector3.new(20, 12.6, 0.1) * sc, cf * CFrame.new(0, 9.45 * sc.Y, 1.05) * CFrame.Angles(0, math.pi, 0))
				face.CanCollide = false
				local g = Instance.new("SurfaceGui")
				g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0
				g.Parent = face
				W.boards[info.id] = g
			elseif kind == "EggShop" then -- the second line tells what the machine is doing, see Fuse
				local _, second = sign(kind, cf, sc)
				local anchor = solid(Vector3.one, cf)
				anchor.CanCollide = false
				W.lab = { cf = cf, text = second, anchor = anchor }
			else
				sign(kind, cf, sc)
			end
		end
		breathe(3)
		if n == (soon or 260) and ready then
			ready()
			ready = nil
		end
		W.progress = 0.42 + 0.5 * n / #order
	end
	for i in W.breaks do
		W.breaks[i].mut = if dead and dead.muts then dead.muts[tostring(i)] else nil
		if not dead or dead[tostring(i)] ~= 0 then W.breakable(i, true, true) else W.breaks[i].alive = false end
		breathe(6)
		if not live() then return end
	end
	for z = 1, 4 do W.fence(z) end
	W.progress = 1
	if ready then ready() end
end

-- ---------- border of a closed zone: a tall light red wall with slanted stripes around the whole zone ----------
local stripes: any = nil
local function stripeImage(): any
	if stripes ~= nil then return stripes end
	stripes = false
	local ok, res = pcall(function()
		local n = 128
		local b = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local k = ((x + y) % n) / n -- one light and one deep stripe per tile, repeats without seams
				local d = math.min(math.abs(k - 0.25), math.abs(k - 0.75)) * n
				local deep = k > 0.25 and k < 0.75
				local a = if deep then 150 else 70
				local soft = math.clamp(d / 1.5, 0, 1)
				buffer.writeu32(b, (y * n + x) * 4, math.floor(110 + (a - 110) * soft) * 16777216 + (if deep then 0x5A5AFF else 0xD2D2FF)) -- ABGR
			end
		end
		local img = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(n, n) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		local c = Content.fromObject(img)
		local ok2, q, light = pcall(function() return game:GetService("AssetService"):CreateDataModelContentAsync(c) end)
		return if ok2 and q == Enum.CreateContentResult.Success then light else c
	end)
	if ok then stripes = res; Mesh.hold("stripes", res, "Texture") end
	return stripes
end
W.fences = {} :: { [number]: { parts: { BasePart }, tex: { any }, open: boolean } }
local HIGH = 70
function W.fence(z: number)
	local data, O, G = W.data, Places.Offset[W.id], Places.GATE
	local q = data.zones[z]
	local sx, sz = if q[1] > 0 then 1 else -1, if q[3] > 0 then 1 else -1
	-- how far the ground of this zone goes
	local mx, mz = G, G
	for _, f in data.floors do
		for t = 1, #f[4], 2 do
			local x, y = f[4][t] * sx, f[4][t + 1] * sz
			if x > 0 and y > 0 and x + y > G then mx, mz = math.max(mx, x), math.max(mz, y) end
		end
	end
	mx += 40; mz += 40
	local e = 1.2 -- a little inside, so that two closed neighbours do not share one plane
	local f: any = { parts = {}, tex = {}, open = false }
	local g = G + 9 -- behind the gate with a gap, so that the gate and its price never touch the border
	local line = { Vector2.new(g, e), Vector2.new(mx, e), Vector2.new(mx, mz), Vector2.new(e, mz), Vector2.new(e, g) }
	for i, a in line do
		local b = line[i % #line + 1]
		local p, r = O + Vector3.new(a.X * sx, 0, a.Y * sz), O + Vector3.new(b.X * sx, 0, b.Y * sz)
		local size = (r - p).Magnitude
		local cf = CFrame.lookAt((p + r) / 2, (p + r) / 2 + (r - p):Cross(Vector3.yAxis))
		local wall = solid(Vector3.new(size, HIGH, 0.6), cf + Vector3.new(0, data.seaY - 6 + HIGH / 2, 0))
		wall.Name, wall.Color, wall.Material, wall.Transparency = "Border", Color3.fromRGB(255, 120, 120), Enum.Material.SmoothPlastic, 0.8
		table.insert(f.parts, wall)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local img = stripeImage()
			if img then pcall(function()
				local tex = Instance.new("Texture") :: any
				tex.Face, tex.StudsPerTileU, tex.StudsPerTileV, tex.Transparency, tex.ColorMapContent = face, 26, 26, 0.25, img
				tex.Parent = wall
				table.insert(f.tex, tex)
			end) end
		end
		local top = solid(Vector3.new(size, 0.9, 0.9), cf + Vector3.new(0, data.seaY - 6 + HIGH, 0))
		top.CanCollide, top.Color, top.Material, top.Transparency = false, Color3.fromRGB(255, 130, 130), Enum.Material.SmoothPlastic, 0.25
		table.insert(f.parts, top)
	end
	W.fences[z] = f
	if W.bare then for _, p in f.parts do p.Parent = nil end end
	if W.opened then W.border(z, W.opened(z), true) end
end
W.bare = false -- a film is running that shows the island without these borders
W.opened = nil :: ((number) -> boolean)? -- is this zone of the world open for the player
function W.border(z: number, open: boolean, quick: boolean?)
	local f = W.fences[z]
	if not f or f.open == open then return end
	f.open = open
	for i, p in f.parts do
		p.CanCollide = not open and i % 2 == 1
		Fx.tween(p, if quick then 0.05 else 1.2, { Transparency = if open then 1 elseif i % 2 == 1 then 0.8 else 0.25 }, Enum.EasingStyle.Sine)
	end
	for _, x in f.tex do Fx.tween(x, if quick then 0.05 else 1.2, { Transparency = if open then 1 else 0.25 }, Enum.EasingStyle.Sine) end
end
local function stepFences(t: number)
	for _, f in W.fences do
		if not f.open then for _, x in f.tex do x.OffsetStudsU = t * 1.8 % 26 end end
	end
end

-- wind, only around the player
local parts, frames = {}, {}
local lampTime = 0
function W.wind(t: number, at: Vector3)
	stepFences(t)
	for _, f in W.move do f(0, t) end -- the water flows
	-- only the lamps around the player burn
	lampTime += 1
	if lampTime % 20 == 0 then
		for _, x in W.lights do x.l.Enabled = not Fx.low and (x.at - at).Magnitude < 190 end
	end
	table.clear(parts)
	table.clear(frames)
	local far = if Fx.low then 50 else 120 -- half of the trees every frame: nobody sees it, but it is half the work
	for n, s in W.sway do
		if (n + lampTime) % 2 == 0 then continue end
		local d = s.cf.Position - at
		if d.X * d.X + d.Z * d.Z < far * far then
			local a = math.sin(t * 1.3 + s.seed) * 0.6 + math.sin(t * 2.7 + s.seed * 3) * 0.3
			local cf = s.cf * CFrame.Angles(a * s.k, 0, math.cos(t * 1.1 + s.seed) * s.k)
			for i, p in s.parts do
				table.insert(parts, p)
				table.insert(frames, cf * s.off[i])
			end
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end
return W
