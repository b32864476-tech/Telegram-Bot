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
W.WADE = 1.75 -- depth of the water: up to the knees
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

local TRUNK = { Oak = 2.2, Pine = 2, Palm = 1.8, CubeTree = 2.4, DeadTree = 1.8, FireTree = 1.8, SnowPine = 2, PinkTree = 2, GoldTree = 2, Lamp = 1.6, LampBlue = 1.6 } :: { [string]: number }
local Solids: any = require(RS:WaitForChild("Data"):WaitForChild("Solids") :: ModuleScript)
local EXACT = { Bridge = true, RopeBridge = true, Pen = true, Dock = true, Cave = true, CaveSand = true, CaveNeon = true, CaveLava = true, Portal = true, Arch = true, Rib = true, Boat = true, Trampoline = true, Treadmill = true }
local LEAN = { Oak = 0.02, Pine = 0.016, Palm = 0.035, CubeTree = 0.018, PinkTree = 0.024, GoldTree = 0.02, FlowerBlue = 0.09, FlowerPink = 0.09, FlowerYellow = 0.09, FlowerWhite = 0.09, FlowerGlow = 0.09, Bush = 0.03, SnowPine = 0.012, FireTree = 0.03, Banner = 0.05, BannerBlue = 0.05 } :: { [string]: number }
local TOY = { Trampoline = true, Cannon = true, Treadmill = true, Hoop = true, JumpPad = true, Windmill = true }
local function starts(s: string, p: string): boolean return string.sub(s, 1, #p) == p end

local step = 0
local function breathe(n: number)
	step += n
	if step > 60 then step = 0; task.wait() end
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
	for _, x in W.lights do if x.l.Parent then x.l.Parent:Destroy() end end
	W.lights = {}
	W.breaks, W.toys, W.sway, W.move, W.gates, W.boards, W.fences = {}, {}, {}, {}, {}, {}, {}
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
	-- sea. The surface is one picture; under water lies a floor, so it is only knee deep
	W.sea = nil
	if data.sea ~= "void" and data.sea ~= "cloud" then
		local top = O.Y + data.seaY - (if data.sea == "water" then 0.25 else 0.7)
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
				sea.Color = if data.sea == "lava" then c elseif data.sea == "water" then Color3.fromRGB(34, 172, 246) else Color3.fromHSV(h, sat * 0.82, v)
				sea.Material = if data.sea == "lava" then Enum.Material.Neon else Enum.Material.SmoothPlastic
				sea.Transparency = if data.sea == "water" then 0.4 else 0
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
			-- knee deep: a real light floor under the water, players and pets walk on it
			local floor = O.Y + data.seaY - W.WADE
			for x = -2, 1 do
				for z = -2, 1 do
					local sand = solid(Vector3.new(2048, 4, 2048), CFrame.new(O.X + x * 2048 + 1024, floor - 2, O.Z + z * 2048 + 1024))
					sand.Name, sand.Transparency, sand.CanQuery = "Sand", 0, true
					sand.Color, sand.Material = Color3.fromRGB(150, 226, 236), Enum.Material.SmoothPlastic
					local img = Mesh.fieldImage()
					if img then
						pcall(function()
							local tex = Instance.new("Texture") :: any
							tex.Face, tex.StudsPerTileU, tex.StudsPerTileV = Enum.NormalId.Top, Mesh.Field, Mesh.Field
							tex.ColorMapContent, tex.Color3 = img, sand.Color
							tex.Parent = sand
						end)
					end
				end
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
				local tr = TRUNK[kind]
				if kind == "Stairs" then -- ramp: walks smoother than steps
					solid(Vector3.new(22 * sc.X, 10 * sc.Y, 20 * sc.Z), cf * CFrame.new(0, 5 * sc.Y, 10.6 * sc.Z) * CFrame.Angles(0, math.pi, 0), "WedgePart").CanQuery = true
				elseif tr then
					solid(Vector3.new(tr * sc.X, size.Y * 0.9, tr * sc.Z), cf * CFrame.new(0, size.Y * 0.45, 0))
				elseif kind == "Windmill" then
					solid(Vector3.new(size.X * 0.42, size.Y, size.Z * 0.42), cf * CFrame.new(mid))
				elseif starts(kind, "ObbyPad") then
					solid(Vector3.new(10, 2.6, 10) * sc, cf).CanQuery = true
				else -- the same boxes and cylinders the model is made of (gen/solids.py)
					local walk = starts(kind, "Arena")
					local list = Solids[kind] or {}
					for _, q in list do
						local r = CFrame.fromMatrix(Vector3.zero, Vector3.new(q[8], q[11], q[14]), Vector3.new(q[9], q[12], q[15]), Vector3.new(q[10], q[13], q[16]))
						local part = solid(Vector3.new(q[5] * (r.XVector * sc).Magnitude, q[6] * (r.YVector * sc).Magnitude, q[7] * (r.ZVector * sc).Magnitude), cf * CFrame.new(Vector3.new(q[2], q[3], q[4]) * sc) * r)
						if q[1] == "c" then (part :: any).Shape = Enum.PartType.Cylinder end
						part.CanQuery = walk
					end
					breathe(#list)
				end
			end
			local glow = GLOW[kind]
			if glow then
				local a = Instance.new("Attachment")
				a.WorldPosition = (cf * CFrame.new(Vector3.new(0, glow[4], glow[5] or 0) * sc)).Position
				a.Parent = workspace.Terrain
				local l = Instance.new("PointLight")
				l.Color, l.Brightness, l.Range, l.Shadows, l.Enabled = glow[1], glow[2] * (if data.id == 2 or data.id == 4 then 1.25 else 0.7), math.min(glow[3] * sc.X, 60), false, false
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
				pg.Face, pg.SizingMode, pg.PixelsPerStud, pg.LightInfluence, pg.MaxDistance, pg.ZIndexBehavior = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0, 1200, Enum.ZIndexBehavior.Sibling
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
	if ok then stripes = res end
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
	local line = { Vector2.new(G + e * 2, e), Vector2.new(mx, e), Vector2.new(mx, mz), Vector2.new(e, mz), Vector2.new(e, G + e * 2) }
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
		top.CanCollide, top.Color, top.Material, top.Transparency = false, Color3.fromRGB(255, 110, 110), Enum.Material.Neon, 0.25
		table.insert(f.parts, top)
	end
	W.fences[z] = f
	if W.opened then W.border(z, W.opened(z), true) end
end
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
	-- only the lamps around the player burn
	lampTime += 1
	if lampTime % 20 == 0 then
		for _, x in W.lights do x.l.Enabled = not Fx.low and (x.at - at).Magnitude < 190 end
	end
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
