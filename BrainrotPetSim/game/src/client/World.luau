--!strict
-- Builds one world out of data: ground, collisions, props, breakables, signs, moving parts.
local RS = game:GetService("ReplicatedStorage")
local Shared = script.Parent.Parent.Shared
local Sign = require(script.Parent.ui.Sign)
local Mesh, Fx = require(script.Parent.Mesh), require(script.Parent.Fx)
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
W.boards = {} :: { any }
W.progress = 0
W.sea = nil :: number? -- height of the water, lava or ice

local function solid(size: Vector3, cf: CFrame, class: string?): BasePart
	local p = Instance.new(class or "Part") :: any
	p.Anchored, p.Size, p.CFrame, p.Transparency, p.CanTouch, p.CastShadow = true, size, cf, 1, false, false
	p.CanQuery = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 0.7, 0)
	p.Parent = W.folder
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
	solid(Vector3.new(h, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2 + down, right, up, back), "WedgePart").CanQuery = true
	solid(Vector3.new(h, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2 + down, -right, up, -back), "WedgePart").CanQuery = true
end

-- h: font size in studs, width: the words are never wider than this
local TextService = game:GetService("TextService")
local function label(parent: Instance, cf: CFrame, text: string, h: number, color: Color3, width: number)
	local p = solid(Vector3.new(width, h * 1.45, 0.05), cf)
	p.CanCollide, p.Transparency = false, 1
	p.Parent = parent
	local g = Instance.new("SurfaceGui")
	local px = math.min(28, 96 / (h * 1.21)) -- Roblox draws text up to size 100
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance, g.AlwaysOnTop = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, px, 0, 420, false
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

local SOLID = { Shop = 0.8, EggShop = 0.8, UpgradeShop = 0.8, Windmill = 0.42, Lighthouse = 0.8, Oven = 0.9, SandCastle = 0.85, NeonTower = 0.8, Rocket = 0.5, Dome = 0.85, Igloo = 0.85, SkullRock = 0.8, Joystick = 0.5, WaterWheel = 0.8 } :: { [string]: number }
local TRUNK = { Oak = 2.2, Pine = 2, Palm = 1.8, CubeTree = 2.4, DeadTree = 1.8, FireTree = 1.8, SnowPine = 2, PinkTree = 2, GoldTree = 2, Lamp = 1.6, LampBlue = 1.6, Column = 5, Mushroom = 2.4, Fork = 3, Banner = 1.2, BannerBlue = 1.2, IceSpike = 4, Spire = 5, ChainPost = 3 } :: { [string]: number }
local EXACT = { Bridge = true, RopeBridge = true, Pen = true, Dock = true, Cave = true, CaveSand = true, CaveNeon = true, CaveLava = true, Portal = true, Arch = true, Rib = true, Boat = true, Trampoline = true, Treadmill = true }
local LEAN = { Oak = 0.02, Pine = 0.016, Palm = 0.035, CubeTree = 0.018, PinkTree = 0.024, GoldTree = 0.02, FlowerBlue = 0.09, FlowerPink = 0.09, FlowerYellow = 0.09, FlowerWhite = 0.09, FlowerGlow = 0.09, Bush = 0.03, SnowPine = 0.012, FireTree = 0.03, Banner = 0.02, BannerBlue = 0.02 } :: { [string]: number }
local TOY = { Trampoline = true, Cannon = true, Treadmill = true, Hoop = true, JumpPad = true, Windmill = true }
local function starts(s: string, p: string): boolean return string.sub(s, 1, #p) == p end
local function mountain(n: string): boolean return starts(n, "Mount") end

local step = 0
local function breathe(n: number)
	step += n
	if step > 60 then step = 0; task.wait() end
end

-- signs come from the model; gates and boards get live texts instead of the painted ones
local function sign(kind: string, cf: CFrame, sc: Vector3, only: number?): (any, any)
	local last, second
	for i, s in W.data.signs[kind] or {} do
		if only and i > only then break end
		local _, l = label(W.folder :: Folder, cf * CFrame.new(Vector3.new(s.p[1], s.p[2], s.p[3]) * sc) * CFrame.Angles(0, math.pi, 0), s.t, s.h * sc.Y, Color3.fromHex(s.c), s.w * sc.X)
		if i == 1 then last = l else second = l end
	end
	return last, second
end

function W.breakable(i: number, alive: boolean, quick: boolean?)
	local b = W.breaks[i]
	if not b then return end
	b.alive = alive
	if alive then
		b.hp = 1
		local m = Mesh.get("Props", b.kind)
		if not m or b.parts then return end
		b.parts, b.items = Mesh.place(m, b.cf, Vector3.one * b.s, W.folder), m.items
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
end

local token = 0
function W.clear()
	token += 1
	if W.folder then W.folder:Destroy() end
	W.folder = nil
	workspace.Terrain:Clear()
	W.breaks, W.toys, W.sway, W.move, W.gates, W.boards = {}, {}, {}, {}, {}, {}
end
-- yields while it builds; done near the spawn first. progress goes 0..1
function W.build(id: number, dead: any, ready: (() -> ())?)
	W.clear()
	local my = token
	local data = require(RS:WaitForChild("Data"):WaitForChild("World" .. id) :: ModuleScript) :: any
	W.id, W.data, W.progress = id, data, 0
	local O = Places.Offset[id]
	local F = Instance.new("Folder")
	F.Name = "World"
	F.Parent = workspace
	W.folder = F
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
	table.sort(ground)
	for n, name in ground do
		local m = Mesh.get("Ground", name)
		if not live() then return end
		if m then
			for _, p in Mesh.place(m, CFrame.new(O), Vector3.one, F) do
				if p.Name ~= "Water" then p.CastShadow = false end
			end
		end
		W.progress = 0.12 + 0.3 * n / #ground
		breathe(30)
	end
	-- sea. The surface is one picture, the water in it is real (Terrain): players swim there and do not drown
	W.sea = nil
	if data.sea ~= "void" and data.sea ~= "cloud" then
		local top = O.Y + data.seaY - 0.7
		W.sea = top
		local waves = {}
		for x = -2, 1 do
			for z = -2, 1 do
				local sea = solid(Vector3.new(2048, 1, 2048), CFrame.new(O.X + x * 2048 + 1024, top - 0.5, O.Z + z * 2048 + 1024))
				-- frozen sea: a floor to slide on
				sea.CanCollide = data.sea == "ice"
				sea.CanQuery = sea.CanCollide
				if data.sea == "ice" then sea.CustomPhysicalProperties = PhysicalProperties.new(1, 0.08, 0, 100, 1) end
				local c = if type(data.seaColor) == "string" then Color3.fromHex(data.seaColor) else Color3.new(data.seaColor[1], data.seaColor[2], data.seaColor[3])
				local h, sat, v = c:ToHSV()
				sea.Color = if data.sea == "lava" then c else Color3.fromHSV(h, sat * 0.82, v)
				sea.Material = if data.sea == "lava" then Enum.Material.Neon else Enum.Material.SmoothPlastic
				sea.Transparency = if data.sea == "water" then 0.12 else 0
				sea.Reflectance = if data.sea == "lava" then 0 else 0.06
				local img = Mesh.waves()
				if img then
					pcall(function()
						local tex = Instance.new("Texture") :: any
						tex.Face, tex.StudsPerTileU, tex.StudsPerTileV, tex.Transparency = Enum.NormalId.Top, 64, 64, if data.sea == "ice" then 0.55 else 0.35
						tex.ColorMapContent = img
						tex.Parent = sea
						table.insert(waves, tex)
					end)
				end
			end
		end
		if data.sea ~= "ice" then
			table.insert(W.move, function(_, t)
				for _, x in waves do x.OffsetStudsU, x.OffsetStudsV = t * 1.6 % 64, (t * 0.9 + 3 * math.sin(t * 0.5)) % 64 end
			end)
		end
		if data.sea == "water" then
			local T = workspace.Terrain
			pcall(function()
				T.WaterTransparency, T.WaterReflectance, T.WaterWaveSize, T.WaterWaveSpeed = 1, 0, 0.05, 8
				T.WaterColor = Color3.fromRGB(60, 150, 220)
			end)
			for x = -3, 2 do
				for z = -3, 2 do
					T:FillBlock(CFrame.new(O.X + x * 512 + 256, top - 12, O.Z + z * 512 + 256), Vector3.new(512, 24, 512), Enum.Material.Water)
				end
				breathe(30)
				if not live() then return end
			end
		end
	end
	-- things that can be broken
	for i, b in data.br do
		W.breaks[i] = { kind = b[1], cf = CFrame.new(O + Vector3.new(b[2], b[3], b[4])) * CFrame.Angles(0, math.rad(b[5]), 0), zone = b[6], s = b[7], alive = true, hp = 1, i = i }
	end
	-- props, from the spawn outwards
	local order = {}
	for i, p in data.props do table.insert(order, i) end
	local sp = Vector3.new(data.spawn[1], 0, data.spawn[3])
	table.sort(order, function(a, b)
		local p, q = data.props[a], data.props[b]
		return (Vector3.new(p[2], 0, p[4]) - sp).Magnitude < (Vector3.new(q[2], 0, q[4]) - sp).Magnitude
	end)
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
		local cf = CFrame.new(O + Vector3.new(p[2], p[3], p[4])) * CFrame.Angles(0, math.rad(p[5]), 0)
		local sc = Vector3.new(p[6], p[7], p[8])
		local exact = EXACT[kind]
		local m = Mesh.get("Props", kind, if exact then Enum.CollisionFidelity.PreciseConvexDecomposition else nil)
		if not live() then return end
		if m then
			local parts = Mesh.place(m, cf, sc, F)
			local size, mid = m.size * sc, m.center * sc
			for _, q in parts do
				if q.Name == "Neon" or q.Name == "Outline" then continue end
				if exact then q.CanCollide, q.CanQuery = true, true end
			end
			if not exact then
				local k, tr = SOLID[kind], TRUNK[kind]
				if kind == "Stairs" then -- ramp: walks smoother than steps
					solid(Vector3.new(22 * sc.X, 10 * sc.Y, 20 * sc.Z), cf * CFrame.new(0, 5 * sc.Y, 10.6 * sc.Z) * CFrame.Angles(0, math.pi, 0), "WedgePart").CanQuery = true
				elseif k then
					solid(Vector3.new(size.X * k, size.Y, size.Z * k), cf * CFrame.new(mid))
				elseif tr then
					solid(Vector3.new(tr * sc.X, size.Y * 0.9, tr * sc.Z), cf * CFrame.new(0, size.Y * 0.45, 0))
				elseif mountain(kind) then
					solid(Vector3.new(size.X * 0.8, size.Y * 0.5, size.Z * 0.8), cf * CFrame.new(mid.X, size.Y * 0.18, mid.Z))
					solid(Vector3.new(size.X * 0.45, size.Y * 0.9, size.Z * 0.45), cf * CFrame.new(mid.X, size.Y * 0.35, mid.Z))
				elseif starts(kind, "Gate") then
					for _, x in { -16, 16 } do solid(Vector3.new(6, 24, 6) * sc, cf * CFrame.new(x * sc.X, 12 * sc.Y, 0)) end
				elseif starts(kind, "Pedestal") then
					solid(Vector3.new(16, 3, 16) * sc, cf * CFrame.new(0, 1.5 * sc.Y, 0)); solid(Vector3.new(8, 8.4, 8) * sc, cf * CFrame.new(0, 4.2 * sc.Y, 0))
				elseif starts(kind, "Stand") then
					solid(Vector3.new(10, 3.2, 10) * sc, cf * CFrame.new(0, 1.6 * sc.Y, 0))
				elseif starts(kind, "ObbyPad") then
					solid(Vector3.new(10, 2.6, 10) * sc, cf).CanQuery = true
				elseif kind == "Fountain" or kind == "Altar" or kind == "Pot" or starts(kind, "Rock") or starts(kind, "Crystal") or kind == "Planter" or kind == "Bench" or starts(kind, "Stall") or starts(kind, "Arcade") or kind == "Board" or kind == "Wheel" or kind == "Chest" or kind == "Cannon" or kind == "Gear" or kind == "Pipe" or kind == "Snowman" or kind == "Dish" or kind == "Meteor" or kind == "Cherub" or kind == "BigHarp" then
					solid(Vector3.new(size.X * 0.8, size.Y * (if kind == "Fountain" then 0.35 elseif kind == "Altar" then 0.12 else 0.9), size.Z * 0.75), cf * CFrame.new(mid.X, size.Y * (if kind == "Fountain" then 0.17 elseif kind == "Altar" then 0.06 else 0.45), mid.Z))
				end
			end
			if LEAN[kind] then
				local off = {}
				for q, part in parts do off[q] = cf:ToObjectSpace(part.CFrame) end
				table.insert(W.sway, { cf = cf, parts = parts, off = off, k = LEAN[kind], seed = p[2] * 0.031 + p[4] * 0.017 })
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
				-- the price hangs in the gate until it is open
				local held = solid(Vector3.new(16, 4.6, 0.05) * sc, cf * CFrame.new(0, 9 * sc.Y, 1) * CFrame.Angles(0, math.pi, 0))
				held.CanCollide = false
				local pg = Instance.new("SurfaceGui")
				pg.Face, pg.SizingMode, pg.PixelsPerStud, pg.LightInfluence, pg.MaxDistance, pg.ZIndexBehavior = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0, 420, Enum.ZIndexBehavior.Sibling
				local plate, price = Sign.price({ f = pg, w = 480, h = 138 }, 10, 10, 460, 118, "")
				pg.Parent = held
				W.gates[z] = { cf = cf, wall = wall, price = price, cost = cost, name = name, zone = z, plate = plate.f }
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
			else
				sign(kind, cf, sc)
			end
		end
		breathe(3)
		if n == 260 and ready then
			ready()
			ready = nil
		end
		W.progress = 0.42 + 0.5 * n / #order
	end
	for i in W.breaks do
		if not dead or dead[tostring(i)] ~= 0 then W.breakable(i, true, true) else W.breaks[i].alive = false end
		breathe(6)
		if not live() then return end
	end
	W.progress = 1
	if ready then ready() end
end

-- wind, only around the player
local parts, frames = {}, {}
function W.wind(t: number, at: Vector3)
	table.clear(parts)
	table.clear(frames)
	local far = if Fx.low then 60 else 170
	for _, s in W.sway do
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
