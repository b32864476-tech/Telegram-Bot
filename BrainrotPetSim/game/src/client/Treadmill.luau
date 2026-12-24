--!strict
-- Treadmills: every world has its own one. The player steps on the belt and runs by himself, a panel at the bottom shows speed, metres and the next coins.
-- He leaves with a step, a jump or the red button. Coins come from the server (A.Toy), once in L.runTime seconds of running.
local UIS, Players = game:GetService("UserInputService"), game:GetService("Players")
local Fx, Mesh, Planet, Body = require(script.Parent.Fx), require(script.Parent.Mesh), require(script.Parent.Planet), require(script.Parent.Body)
local Shared = script.Parent.Parent.Shared
local Theme, Config = require(Shared.Theme), require(Shared.Config)
local Kit, L = require(script.Parent.ui.Kit), require(Shared.Logic)
local Looks = require(script.Parent.Looks)
local M = {}
local V, CF, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local DECK = 1.7 -- how high the belt is
local on: any = nil -- the treadmill under the player
local FEET = 3 * Config.BodyScale
-- main: the frame, trim: edges and posts, belt, mark: arrows on it, glow: thin light strips
local LOOK: { any } = {
	{ name = "BRICK RUNNER", main = C(48, 132, 236), trim = C(255, 204, 40), belt = C(46, 52, 74), mark = C(255, 226, 90), glow = C(255, 214, 70), panel = C(48, 132, 236) },
	{ name = "ORBIT RUNNER", main = C(92, 62, 190), trim = C(196, 176, 255), belt = C(30, 22, 66), mark = C(110, 226, 255), glow = C(96, 206, 240), panel = C(112, 70, 224) },
	{ name = "ICE SPRINTER", main = C(126, 200, 240), trim = C(246, 251, 255), belt = C(48, 92, 144), mark = C(214, 244, 255), glow = C(140, 222, 250), panel = C(60, 160, 226) },
	{ name = "LAVA DASH", main = C(74, 52, 58), trim = C(196, 52, 34), belt = C(44, 26, 30), mark = C(255, 132, 34), glow = C(250, 112, 30), panel = C(214, 66, 34) },
	{ name = "HEAVEN STRIDE", main = C(250, 243, 228), trim = C(244, 194, 76), belt = C(226, 184, 120), mark = C(255, 250, 232), glow = C(255, 224, 130), panel = C(236, 178, 62) },
}
-- arrows that point against the way of the belt; repeats without seams
local arrow: any = nil
local function arrows(): any
	if arrow ~= nil then return arrow end
	arrow = false
	local ok, res = pcall(function()
		local n = 128
		local b = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local k = ((y - math.abs(x - n / 2 + 0.5) * 0.7) % n) / n
				local side = math.clamp((n * 0.36 - math.abs(x - n / 2 + 0.5)) / 1.5, 0, 1)
				local a = math.clamp((0.17 - math.abs(k - 0.5)) * n / 1.5, 0, 1) * side
				buffer.writeu32(b, (y * n + x) * 4, math.floor(a * 255) * 16777216 + 0xFFFFFF)
			end
		end
		return Planet.picture("Arrows", n, b)
	end)
	if ok then arrow = res; Mesh.hold("arrows", res, "Texture") end
	return arrow
end

-- ---------- the model. The runner looks along -Z of it ----------
function M.build(world: number, cf: CFrame, folder: Instance): any
	local look = LOOK[world] or LOOK[1]
	local parts: { BasePart } = {}
	local metal: { { p: BasePart, role: string } } = {} -- the machine itself stays, a level only gives it other colours
	local roll = look.belt:Lerp(Color3.new(), 0.25)
	local extra = false -- true: what is built now belongs to one level only
	local shade = look.main:Lerp(Color3.new(), 0.28)
	local function box(size: Vector3, at: CFrame, color: Color3, o: any?): any
		local p = Instance.new((o and o.class) or "Part") :: any
		if o and o.shape then p.Shape = o.shape end
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Treadmill", true, not (o and o.soft), false, not (o and o.soft), not (o and o.neon)
		p.Size, p.CFrame, p.Color, p.Material = size, cf * at, color, if o and o.neon then NEON else SMOOTH
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = folder
		table.insert(parts, p)
		if extra then return p end
		local role = if o and o.neon then "glow" elseif color == look.main then "main" elseif color == look.trim then "trim" elseif color == shade then "shade" elseif color == look.belt then "belt" elseif color == roll then "roll" else nil
		if role then table.insert(metal, { p = p, role = role }) end
		return p
	end
	local stud = Mesh.studImage()
	local function studs(p: any, tile: number, faces: { any }?)
		if not stud then return end
		for _, f in faces or { Enum.NormalId.Top } do
			pcall(function()
				local t = Instance.new("Texture") :: any
				t.Face, t.StudsPerTileU, t.StudsPerTileV, t.ColorMapContent, t.Color3 = f, tile, tile, stud, Color3.new(math.min(p.Color.R * 1.3, 1.25), math.min(p.Color.G * 1.3, 1.25), math.min(p.Color.B * 1.3, 1.25)) -- the picture is a little dark
				t.Parent = p
			end)
		end
	end
	-- studs on every side of a block, always whole ones: their size bends a little to the size of the side
	local N6 = Enum.NormalId
	local function skin(p: any): any
		if not stud then return p end
		local z = p.Size
		for f, q in { [N6.Top] = { z.X, z.Z }, [N6.Front] = { z.X, z.Y }, [N6.Back] = { z.X, z.Y }, [N6.Left] = { z.Z, z.Y }, [N6.Right] = { z.Z, z.Y } } do
			if math.min(q[1], q[2]) < 0.45 then continue end -- too thin, one would only see noise
			pcall(function()
				local t = Instance.new("Texture") :: any
				t.Face, t.StudsPerTileU, t.StudsPerTileV = f, q[1] / math.max(math.round(q[1]), 1), q[2] / math.max(math.round(q[2]), 1)
				t.ColorMapContent, t.Color3 = stud, Color3.new(math.min(p.Color.R * 1.3, 1.25), math.min(p.Color.G * 1.3, 1.25), math.min(p.Color.B * 1.3, 1.25))
				t.Parent = p
			end)
		end
		return p
	end
	local ball, cyl = Enum.PartType.Ball, Enum.PartType.Cylinder
	-- a round model with square studs, or nil if the device cannot build meshes
	local function put(p: any, size: Vector3?, at: CFrame): any
		if not p then return nil end
		if size then p.Size = size end
		p.CFrame, p.Parent = cf * at, folder
		table.insert(parts, p)
		return p
	end
	-- a round post along X, like a cylinder of Roblox
	local function post(long: number, thick: number, at: CFrame, color: Color3)
		local p = put(Mesh.hoop(color, 0.05, thick / 2, long, math.max(math.round(thick * math.pi), 3), 1), nil, at * A(0, 0, math.pi / 2))
		if not p then box(V(long, thick, thick), at, color, { shape = cyl, soft = true }) end
	end
	local function cloud(size: number, at: CFrame, color: Color3)
		if not put(Mesh.ball(color, 3), V(1, 1, 1) * size, at) then box(V(1, 1, 1) * size, at, color, { shape = ball, soft = true }) end
	end
	local soft = { soft = true }
	-- the deck with the running belt between two rollers
	box(V(10.6, 1.1, 18), CF(0, 0.55, 0), shade)
	local belt = box(V(7.4, 0.5, 16.4), CF(0, DECK - 0.25, 0.4), look.belt)
	for _, z in { -7.8, 8.6 } do box(V(7.4, 1.2, 1.2), CF(0, DECK - 0.6, z), roll, { shape = cyl, soft = true }) end
	local tex: any = nil
	local img = arrows()
	if img then
		pcall(function()
			tex = Instance.new("Texture") :: any
			tex.Face, tex.StudsPerTileU, tex.StudsPerTileV, tex.ColorMapContent, tex.Color3, tex.Transparency = Enum.NormalId.Top, 7.4, 4.1, img, look.mark, 0.1
			tex.Parent = belt
		end)
	end
	for _, s in { -1, 1 } do
		local rail = box(V(1.7, 2.1, 18), CF(4.5 * s, 1.05, 0), look.main)
		studs(rail, 1.7)
		box(V(0.34, 0.24, 15), CF(3.62 * s, 2, 0.4), look.glow:Lerp(look.belt, 0.35), -- calm, it must not burn the eyes
			 { neon = true, soft = true })
		-- feet
		for _, z in { -7.4, 7.4 } do skin(box(V(2.3, 0.9, 2.3), CF(4.6 * s, 0.45, z), look.trim)) end
	end
	-- the front: hood, posts, handles and the console
	local hood = box(V(10.6, 2.9, 3), CF(0, 1.45, -9.2), look.main)
	studs(hood, 1.5, { Enum.NormalId.Top, Enum.NormalId.Front })
	for _, s in { -1, 1 } do
		if world == 5 then
			post(5.2, 1.3, CF(4.5 * s, 4.9, -8.7) * A(0, 0, math.pi / 2), look.main)
			for _, y in { 3.2, 6.9 } do post(0.7, 1.9, CF(4.5 * s, y, -8.7) * A(0, 0, math.pi / 2), look.trim) end
		else
			skin(box(V(1.1, 5.4, 1.1), CF(4.5 * s, 5, -8.7), look.trim))
		end
		skin(box(V(0.75, 0.75, 6.4), CF(4.6 * s, 6.1, -5.6), look.trim, soft))
		skin(box(V(1, 1, 1.9), CF(4.6 * s, 6.1, -3.1), look.belt, soft))
	end
	local head = CF(0, 9.3, -8.7) * A(math.rad(-12), 0, 0)
	local console = box(V(11.4, 4.6, 1.3), head, look.main, soft)
	studs(console, 1.5, { Enum.NormalId.Front, Enum.NormalId.Top })
	box(V(9.6, 3.5, 0.2), head * CF(0, 0, 0.68), look.trim, soft)
	local screen = box(V(9, 2.9, 0.2), head * CF(0, 0, 0.76), C(20, 14, 40), soft)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0, 220
	gui.Parent = screen
	local big = Kit.text(look.name, 44, { Size = UDim2.new(1, -16, 0.56, 0), Position = UDim2.new(0, 8, 0.02, 0), TextColor3 = look.mark, Parent = gui })
	local small = Kit.text("STEP ON AND RUN", 26, { Size = UDim2.new(1, -16, 0.38, 0), Position = UDim2.new(0, 8, 0.56, 0), Parent = gui })
	-- what only this world has. The next levels take it away
	local own: { any } = {}
	if world == 5 then -- its round posts
		for _, p in parts do if p:IsA("MeshPart") then table.insert(own, p) end end
	end
	local first = #parts + 1
	extra = true
	local spin: { any } = {}
	if world == 1 then -- a wall of coloured bricks
		local ink = { C(232, 52, 52), C(255, 204, 40), C(58, 190, 84), C(48, 132, 236), C(255, 128, 34) }
		for i = -2, 2 do
			local high = 2 - math.abs(i) // 2 + (if i == 0 then 1 else 0)
			for k = 1, high do studs(box(V(2.1, 1.2, 2.1), CF(i * 2.2, 10.7 + k * 1.2, -9.1), ink[(i + k * 2 + 7) % 5 + 1], soft), 1.05, { Enum.NormalId.Top, Enum.NormalId.Back, Enum.NormalId.Front }) end
		end
		for _, s in { -1, 1 } do for k = 0, 1 do studs(box(V(1.9 - k * 0.5, 1.1, 1.9 - k * 0.5), CF(4.6 * s, 2.65 + k * 1.1, 7.9), ink[(k * 2 + s + 2) % 5 + 1], soft), 0.95) end end
	elseif world == 2 then -- a little rocket of blocks ready to start, antennas and engines
		local hull, tip, fin = C(226, 218, 250), C(236, 60, 140), C(40, 158, 170)
		local base = CF(0, 0, -9)
		skin(box(V(1.5, 0.6, 1.5), base * CF(0, 11.9, 0), look.belt, soft))
		skin(box(V(2.5, 3.2, 2.5), base * CF(0, 13.7, 0), hull, soft))
		skin(box(V(2.7, 0.6, 2.7), base * CF(0, 15.1, 0), tip, soft))
		skin(box(V(2, 0.9, 2), base * CF(0, 15.85, 0), hull, soft))
		skin(box(V(1.4, 0.8, 1.4), base * CF(0, 16.7, 0), tip, soft))
		skin(box(V(0.7, 0.7, 0.7), base * CF(0, 17.4, 0), tip, soft))
		for i = 0, 3 do -- four fins in two steps
			local side = base * A(0, i * math.pi / 2 + math.pi / 4, 0)
			skin(box(V(0.6, 1.7, 1.1), side * CF(0, 13, -2.1), fin, soft))
			skin(box(V(0.6, 1.1, 0.9), side * CF(0, 12.3, -3), fin, soft))
		end
		box(V(1.3, 1.3, 0.3), base * CF(0, 14, 1.2), look.trim, soft) -- the window looks at the runner
		box(V(0.9, 0.9, 0.3), base * CF(0, 14, 1.28), look.glow:Lerp(look.belt, 0.2), { neon = true, soft = true })
		for _, s in { -1, 1 } do
			box(V(0.28, 3.4, 0.28), CF(4.6 * s, 13, -8.8), look.trim, soft)
			box(V(0.95, 0.95, 0.95), CF(4.6 * s, 14.9, -8.8), look.glow, { shape = ball, neon = true, soft = true })
			post(3.4, 1.9, CF(5.9 * s, 1.5, 5.6) * A(0, math.pi / 2, 0), look.trim)
			box(V(0.3, 1.4, 1.4), CF(5.9 * s, 1.5, 7.4) * A(0, math.pi / 2, 0), look.glow, { shape = cyl, neon = true, soft = true })
		end
	elseif world == 3 then -- snow on everything, icicles and ice crystals
		local snow, ice = C(250, 253, 255), C(150, 222, 250)
		skin(box(V(11.9, 0.8, 1.9), head * CF(0, 2.5, 0), snow, soft))
		skin(box(V(11, 0.6, 3.3), CF(0, 3.1, -9.2), snow, soft))
		for i, x in { -4.9, -3.4, -2.1, 2.3, 3.5, 5 } do
			local h = 1 + (i * 7 % 4) * 0.35
			for _, s in { -1, 1 } do box(V(0.4, h, 0.35), head * CF(x + 0.175 * s, -2.3 - h / 2, 0.2) * A(math.pi, if s > 0 then math.pi / 2 else -math.pi / 2, 0), ice, { class = "WedgePart", soft = true }) end
		end
		for _, s in { -1, 1 } do
			for k, q in { { 0, 3.4, 0 }, { 0.8, 2.3, 0.3 }, { -0.7, 1.9, -0.32 } } do
				skin(box(V(1, q[2], 1), CF(5.6 * s + q[1] * s, 0.8 + q[2] / 2, 8 + k * 0.35) * A(0, 0.7, q[3] * -s), ice, soft))
				skin(box(V(0.72, 0.72, 0.72), CF(5.6 * s + q[1] * s, 0.8 + q[2] / 2, 8 + k * 0.35) * A(0, 0.7, q[3] * -s) * CF(0, q[2] / 2, 0) * A(0.78, 0, 0.62), ice, soft))
			end
		end
	elseif world == 4 then -- horns and little fires
		for _, s in { -1, 1 } do
			for k, q in { { 5.2, 12, 2.2, 2, 0.5 }, { 6.3, 13.6, 1.9, 1.5, 0.15 }, { 6.7, 15.2, 1.8, 0.95, -0.25 }, { 6.4, 16.5, 1.3, 0.5, -0.5 } } do
				skin(box(V(q[4], q[3], q[4]), CF(q[1] * s, q[2], -8.9) * A(0, 0, -q[5] * s), if k > 2 then C(255, 214, 160) else C(236, 176, 120), soft))
			end
			local bowl = skin(box(V(2.6, 1.2, 2.6), CF(4.7 * s, 2.7, 7.6), look.trim, soft))
			box(V(2, 0.3, 2), CF(4.7 * s, 3.3, 7.6), look.glow, { neon = true, soft = true })
			local at = Instance.new("Attachment")
			at.Position, at.Parent = V(0, 0.7, 0), bowl
			Fx.emitter(at, { Pic = "flame", Color = ColorSequence.new(C(255, 176, 60), C(240, 70, 20)), LightEmission = 0.5, Rate = 7, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0.2) }), Speed = NumberRange.new(2.5, 4), Lifetime = NumberRange.new(0.5, 0.9), EmissionDirection = Enum.NormalId.Top })
		end
		for i = -2, 2 do skin(box(V(0.9, 1.4 + (i % 2) * 0.6, 0.9), CF(i * 1.7, 12.1, -9) * A(0, 0.78, 0), look.trim, soft)) end
	else -- wings, a golden ring and clouds
		for _, s in { -1, 1 } do
			for k = 0, 4 do
				skin(box(V(4.8 - k * 0.55, 1.05, 0.5), CF((7.4 - k * 0.15) * s, 11.9 - k * 1.05, -9 - k * 0.12) * A(0, 0, (0.62 - k * 0.17) * s), if k % 2 == 0 then C(255, 253, 246) else C(238, 230, 216), soft))
			end
			for _, q in { { 5.6, 1.1, 8, 2.8 }, { 6.6, 0.9, 6.4, 2.2 }, { 5.9, 0.8, 9.3, 1.9 } } do cloud(q[4], CF(q[1] * s, q[2], q[3]), C(240, 236, 232)) end
		end
		local halo = put(Mesh.hoop(look.trim, 2.3, 2.9, 0.45, 28, 1), nil, CF(0, 14, -8.9))
		if halo then table.insert(spin, { p = halo, at = CF(0, 14, -8.9) * A(0.3, 0, 0), a = 0, r = 0 }) end
	end
	local function turn(t: number)
		for _, q in spin do q.p.CFrame = cf * q.at * A(0, q.a + t, 0) * CF(0, 0, q.r) end
	end
	turn(0)
	local x: any = { cf = cf, look = look, world = world, parts = parts, tex = tex, big = big, small = small, turn = if #spin > 0 then turn else nil, run = 0, metres = 0, lvl = 1 }
	for i = first, #parts do table.insert(own, parts[i]) end
	x.metal, x.own = metal, own
	function x.paint(p: any, color: Color3)
		p.Color = color
		for _, t in p:GetChildren() do if t:IsA("Texture") and t ~= tex then t.Color3 = Color3.new(math.min(color.R * 1.3, 1.25), math.min(color.G * 1.3, 1.25), math.min(color.B * 1.3, 1.25)) end end
	end
	function x.color(lvl: number, role: string): Color3
		local q = Looks.of(world, lvl) or look
		if role == "shade" then return q.main:Lerp(Color3.new(), 0.28) elseif role == "roll" then return q.belt:Lerp(Color3.new(), 0.25) end
		return if role == "glow" then q.glow:Lerp(q.belt, 0.35) else (q :: any)[role]
	end
	-- builds the machine of a level; gives back the pieces of the old one (they are still there) and the new ones
	function x.add(lvl: number): ({ BasePart }, { BasePart })
		local old, n = x.own, #parts
		table.clear(spin)
		local q = Looks.of(world, lvl)
		if q then
			if world == 5 then for _, s in { -1, 1 } do skin(box(V(1.1, 5.4, 1.1), CF(4.5 * s, 5, -8.7), q.trim)) end end
			q.build({ skin = skin, box = box, put = put, post = post, spin = spin, world = world })
		end
		local new = {}
		for i = n + 1, #parts do table.insert(new, parts[i]) end
		x.own, x.lvl = new, lvl
		x.turn = if #spin > 0 then turn else nil
		x.look = if q then q else look
		small.Text = "LEVEL " .. lvl .. "  -  STEP ON"
		return old, new
	end
	function x.drop(old: { any }) -- the pieces of the level before are gone
		local dead = {}
		for _, p in old do dead[p] = true; p:Destroy() end
		for i = #parts, 1, -1 do if dead[parts[i]] then table.remove(parts, i) end end
	end
	function x.title()
		big.Text, big.TextColor3 = x.look.name, x.look.mark
		if tex then tex.Color3 = x.look.mark end
	end
	function x.set(lvl: number) -- at once, without a film
		x.drop((x.add(lvl)))
		for _, m in metal do x.paint(m.p, x.color(lvl, m.role)) end
		x.title()
	end
	small.Text = "LEVEL 1  -  STEP ON"
	return x
end
-- the film of a new level: the camera swings round, the old machine takes a breath, the new pieces fly in one after the other and click into place
M.film = nil :: any -- the treadmill that is being rebuilt
function M.upgrade(x: any, lvl: number, landed: () -> ())
	M.film = x
	local cam = workspace.CurrentCamera
	local from, fov = cam.CFrame, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	local gone, new = x.add(lvl)
	local out, dead = {}, {}
	for i, p in gone do -- the old machine flies apart
		dead[p] = true
		local at = x.cf:ToObjectSpace(p.CFrame)
		out[i] = { p = p, cf = at, size = p.Size, far = CF(at.Position * V(2.1, 1, 1.5) + V(0, 9 + i % 5 * 2, 0)) * A(i, i * 1.7, 0), t = 0.75 + 0.5 * (i - 1) / math.max(#gone, 1) }
	end
	local fresh, old = {}, {}
	for _, p in new do fresh[p] = true end
	for _, p in x.parts do if not dead[p] and not fresh[p] then table.insert(old, { p = p, cf = x.cf:ToObjectSpace(p.CFrame), size = p.Size }) end end
	if x.turn then x.turn(x.at or 0) end
	local turn = x.turn
	x.turn = nil
	local fly = {}
	for i, p in new do
		local at = x.cf:ToObjectSpace(p.CFrame)
		local a = i * 2.4
		fly[i] = { p = p, cf = at, size = p.Size, far = CF(at.Position + V(math.cos(a) * 15, 13 + 5 * math.sin(i * 1.7), math.sin(a) * 15)) * A(a, a * 1.3, 0), t = 1.4 + 1.5 * (i - 1) / math.max(#new, 1) }
		p.Size, p.CFrame = p.Size * 0.01, x.cf * fly[i].far
	end
	local color, metal = x.look.main, {}
	for i, m in x.metal do
		local z = x.cf:PointToObjectSpace(m.p.Position)
		metal[i] = { p = m.p, was = m.p.Color, to = x.color(lvl, m.role), t = 1.1 + 1.3 * math.clamp((9 - z.Z) / 20, 0, 1) }
	end
	local T = 5
	local body = Players.LocalPlayer.Character
	local done, hum, clicks = false, false, 0
	Fx.sound("whoosh", 0.9, 0.5)
	local ok, err = pcall(Fx.run, T, function(q)
		local t = q * T
		-- the camera
		local a = 0.75 - 1.5 * Fx.smooth(t / T)
		local eye = x.cf * V(math.sin(a) * 34, 15 - 2 * Fx.smooth(t / T), math.cos(a) * 34 - 4)
		local want = CFrame.lookAt(eye, x.cf * V(0, 9, -3.5))
		local k = Fx.smooth(t / 1.05)
		cam.CFrame, cam.FieldOfView = from:Lerp(want, k), fov + (58 - fov) * k
		-- the player does not stand in the picture
		if body then for _, p in body:GetDescendants() do if p:IsA("BasePart") or p:IsA("Decal") then (p :: any).LocalTransparencyModifier = Fx.smooth(t / 0.5) * (1 - Fx.smooth((t - T + 0.5) / 0.5)) end end end
		-- the machine takes a breath and jumps a little when everything has landed
		if t > 0.7 and not hum then hum = true; Fx.sound("rise", 1.4, 0.35) end
		local b = 1 - 0.07 * Fx.smooth((t - 0.6) / 0.5) * (1 - Fx.smooth((t - 3.45) / 0.12)) + (if t > 3.5 then 0.09 * math.exp(-(t - 3.5) * 6) * math.sin((t - 3.5) * 20) else 0)
		if t > 0.55 and t < 4.6 then for _, o in old do o.p.Size, o.p.CFrame = o.size * b, x.cf * (CF(o.cf.Position * b) * o.cf.Rotation) end end
		for _, m in metal do
			local c = Fx.smooth((t - m.t) / 0.35)
			if c > 0 and not m.done then
				m.done = c >= 1
				x.paint(m.p, m.was:Lerp(m.to, c):Lerp(Color3.new(1, 1, 1), 0.7 * math.sin(c * math.pi)))
			end
		end
		for _, f in out do
			local c = math.clamp((t - f.t) / 0.6, 0, 1)
			if c > 0 and not f.done then
				f.done = c >= 1
				local e = c * c * (3 - 2 * c)
				f.p.Size, f.p.CFrame = f.size * math.max(1 - e, 0.01), x.cf * f.cf:Lerp(f.far, e)
				if f.done then f.p.Transparency = 1 end
			end
		end
		for _, f in fly do
			local c = (t - f.t) / 0.55
			if c <= 0 or f.done then continue end
			if c >= 1 then
				f.done = true
				clicks += 1
				if clicks % 3 == 1 then Fx.sound("tick", 0.8 + 0.9 * clicks / #fly, 1) end
			end
			local e = Fx.smooth(math.min(c, 1))
			local over = 1 + 0.35 * math.sin(e * math.pi)
			f.p.Size, f.p.CFrame = f.size * math.max(math.min(e * 1.6, 1) * over, 0.01), x.cf * f.far:Lerp(f.cf, e)
		end
		if t > 3.55 and not done then
			done = true
			for i = 1, 3 do Fx.burst((x.cf * CF(0, 4 + i * 3, -4)).Position, if i == 2 then color else x.look.glow, 22, 34, 1.5, if i == 2 then "star" else nil) end
			Fx.sound("boom", 1.7, 0.35); Fx.sound("reveal", 1.1, 0.8); Fx.shake(0.25)
			x.title()
			x.big.Text = "LEVEL " .. lvl .. "!"
			landed()
		end
	end)
	if not ok then warn(err) end
	for _, o in old do o.p.Size, o.p.CFrame = o.size, x.cf * o.cf end
	for _, f in fly do f.p.Size, f.p.CFrame = f.size, x.cf * f.cf end
	x.drop(gone)
	for _, m in x.metal do x.paint(m.p, x.color(lvl, m.role)) end
	x.turn, x.rate = turn, 0
	x.title()
	M.film = nil
	if body then for _, p in body:GetDescendants() do if p:IsA("BasePart") or p:IsA("Decal") then (p :: any).LocalTransparencyModifier = 0 end end end
	task.delay(2, function() if x.big.Parent and on ~= x then x.big.Text = x.look.name end end)
end

-- ---------- the panel at the bottom ----------
local panel: any = nil
local leave = false
M.buy = nil :: (() -> ())? -- the button of the next level
local function open(parent: Instance, x: any, s: any)
	if panel then panel.root:Destroy() end
	local look = x.look
	local root = Kit.new("Frame", { Name = "Run", BackgroundTransparency = 1, Size = UDim2.fromOffset(620, 146), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -128), Parent = parent })
	if Kit.phone then Kit.new("UIScale", { Scale = 1.3, Parent = root }) end
	local plate = Kit.block(look.panel or look.main, { Look = "plate", Studs = 26, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 330), Radius = 18, Stroke = 5, Parent = root })
	-- the boot stands out of the plate, like the globe of the zone
	local boot = Kit.icon("Boot", { Size = UDim2.fromOffset(112, 112), Position = UDim2.fromOffset(-34, -20), ZIndex = 6, Parent = plate })
	Kit.text(look.name, 27, { Size = UDim2.fromOffset(270, 38), Position = UDim2.fromOffset(86, 7), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = plate })
	local function chip(ic: string?, words: string, color: Color3, px_: number, py: number, w: number): any
		local c = Kit.block(Color3.fromRGB(36, 14, 58), { Size = UDim2.fromOffset(w, 36), Position = UDim2.fromOffset(px_, py), Radius = 11, Stroke = 3, ZIndex = 3, Parent = plate })
		if ic then Kit.icon(ic, { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(2, 0), ZIndex = 5, Parent = c }) end
		return Kit.text(words, Kit.fit(words, 21, w - (if ic then 44 else 12)), { Size = UDim2.new(1, if ic then -42 else -8, 1, 0), Position = UDim2.fromOffset(if ic then 38 else 4, 0), TextColor3 = color, ZIndex = 5, Parent = c })
	end
	local fast = chip(nil, "0 / " .. Config.Speed.max, Color3.fromRGB(140, 176, 255), 352, 9, 142)
	local way = chip(nil, "0 m", Theme.Yellow, 506, 9, 98)
	-- a small belt that runs like the big one
	local edge = Kit.new("Frame", { Name = "Belt", BackgroundColor3 = look.belt, Size = UDim2.new(1, -102, 0, 30), Position = UDim2.fromOffset(86, 54), ZIndex = 3, Parent = plate }, { Kit.corner(11), Kit.stroke(3) })
	-- a Frame cuts only along a rectangle: the arrows would stick out of the round corners. A CanvasGroup cuts along its UICorner
	local strip = Kit.new("CanvasGroup", { BackgroundColor3 = look.belt, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = edge }, { Kit.corner(11) })
	local marks = {}
	local img = arrows()
	if img then
		for i = 0, 13 do
			local l = Kit.new("ImageLabel", { BackgroundTransparency = 1, Rotation = 90, Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, i * 42, 0.5, 0), ImageColor3 = look.mark, ZIndex = 4, Parent = strip })
			pcall(function() l.ImageContent = img end)
			marks[i + 1] = l
		end
	end
	-- what the next reward brings, how long it takes, and the way out
	local coins, more = L.run(s)
	chip("Coin", "+" .. L.fmt(coins), Color3.fromRGB(255, 200, 36), 16, 97, 122)
	chip("Boot", if more > 0 then "+" .. more else "MAX", Color3.fromRGB(140, 176, 255), 146, 97, 94)
	local bar = Kit.bar(0, Theme.Green, "", { Size = UDim2.fromOffset(208, 36), Position = UDim2.fromOffset(250, 97), ZIndex = 3, Parent = plate })
	Kit.button("STEP OFF", Theme.Red, { Name = "Off", Size = UDim2.fromOffset(136, 42), Position = UDim2.fromOffset(468, 93), TextSize = 18, ZIndex = 4, Parent = plate }, function() leave = true end)
	if Kit.touch then -- a finger is wider than the button: around it counts too
		Kit.click(Kit.new("TextButton", { Name = "Finger", Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(180, 84), Position = UDim2.fromOffset(446, 72), ZIndex = 3, Parent = plate }), function() leave = true end)
	end
	-- the next level can be bought while he runs. The button is green when he has enough coins
	local up: any, was = nil, nil :: boolean?
	local cost = L.millCost(x.world, x.lvl)
	local function offer(s_: any)
		local rich = cost ~= nil and s_.coins >= cost
		if was == rich and up then return end
		if up then up:Destroy() end
		was = rich
		if cost then
			up = Kit.button("LEVEL " .. x.lvl + 1 .. "   " .. L.fmt(cost), if rich then Theme.Green else Theme.Grey, { Name = "Upgrade", Size = UDim2.fromOffset(330, 62), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -14), Icon = "Coin", TextSize = 27, ZIndex = 7, Parent = plate }, function() if M.buy then M.buy() end end)
		else
			up = Kit.block(Theme.Yellow, { Name = "Upgrade", Look = "plate", Studs = 24, Size = UDim2.fromOffset(240, 48), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -14), Radius = 13, Stroke = 4, ZIndex = 7, Parent = plate }, { Kit.text("MAX LEVEL", 25, { Size = UDim2.fromScale(1, 1), ZIndex = 9 }) })
		end
	end
	offer(s)
	Fx.tween(plate, 0.45, { Position = UDim2.new() }, Enum.EasingStyle.Back)
	panel = { offer = offer, root = root, plate = plate, way = way, fast = fast, boot = boot, marks = marks, bar = bar, at = 0 }
end
local function close()
	local p = panel
	panel = nil
	if not p then return end
	Fx.tween(p.plate, 0.3, { Position = UDim2.fromOffset(0, 320) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.35, function() p.root:Destroy() end)
end

-- ---------- running ----------
local off: any = nil -- he has just left this one: it takes him again only after he was away from it
local speed, since, free, jump = 0, 0, false, false
-- leaving: seconds when he pushes off, when he lands, when it is over
local JUMP, UP, OFF = 0.6, 1.2, 2
local EDGE, LAND, REST = 6.2, 13.2, 14 -- where on the way back this happens (studs behind the middle)
local FALL = 74 -- the pull to the ground of this jump: softer than the one of the game, one can see the pose
local LEAVE = { { 0, "sway" }, { 0.24, "sway" }, { 0.5, "squat" }, { 0.66, "spring" }, { 0.9, "tuck" }, { 1.17, "touch" }, { 1.36, "soft" }, { 1.46, "soft" }, { 1.74, "ease" }, { 2, "stand" } }
UIS.JumpRequest:Connect(function() jump = true end)
local function inside(x: any, p: Vector3, more: number): boolean
	local r = x.cf:PointToObjectSpace(p)
	return math.abs(r.X) < 3.6 + more and math.abs(r.Z - 0.4) < 7.4 + more and r.Y > DECK - 0.8 and r.Y < DECK + 4
end
function M.running(): boolean return on ~= nil end
function M.holds(x: any, root: BasePart): boolean return inside(x, root.Position - V(0, FEET, 0), 0.6) end
function M.mine(x: any): boolean return on == x end
function M.again() off = nil end -- after the film of a new level he runs on
local pose: any = nil -- the run; after the belt it melts into the normal animation
local hop = false
function M.stop(root: BasePart?, soft: boolean?)
	if pose and not soft then
		if Body.fly == pose then Body.fly = nil end
		pose = nil
	end
	local x = on
	if not x then return end
	on, off, Body.run = nil, x, nil
	if root then root.Anchored = false end
	x.big.Text, x.small.Text = x.look.name, "LEVEL " .. x.lvl .. "  -  STEP ON"
	close()
end
-- list: all treadmills of the world; gui: where the panel lives; pay: asks the server for the coins
function M.step(dt: number, t: number, list: { any }, root: BasePart, hum: Humanoid, gui: Instance?, pay: (any) -> (), s: any)
	local feet = root.Position - V(0, FEET, 0)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, x in list do
		if s and M.film == nil and x.lvl < L.mill(s, x.world) then x.set(L.mill(s, x.world)) end
		if x.turn and (x.cf.Position - eye).Magnitude < 220 then -- faster while he runs, and never a jump
			x.rate = (x.rate or 0) + ((if x == on then 1.6 else 0.5) - (x.rate or 0)) * (1 - math.exp(-dt * 2))
			x.at = (x.at or 0) + dt * x.rate
			x.turn(x.at)
		end
		if x.tex and x ~= on and (x.cf.Position - eye).Magnitude < 160 then x.tex.OffsetStudsV = -t * 1.6 % 4.1 end
	end
	if pose and not on and not hop then
		pose.k -= dt * 5
		if pose.k <= 0 then
			if Body.fly == pose then Body.fly = nil end
			pose = nil
		end
	end
	if hop then return end
	if off and (not inside(off, feet, 1.5)) then off = nil end
	if not on then
		if hum.Health <= 0 or root.Anchored or not gui then return end
		for _, x in list do
			if x ~= off and inside(x, feet, 0) then
				on, speed, since, free, jump, leave = x, 0, t, false, false, false
				x.metres, x.from = 0, root.CFrame
				if not Body.fly or Body.fly == pose then
					pose = { k = 0, pose = Body.sprint(0, 0) }
					Body.fly = pose
				end
				x.phase = 0
				Fx.sound("whoosh", 1.7, 0.4)
				open(gui, x, s)
				break
			end
		end
		if not on then return end
	end
	local x = on
	local moving = hum.MoveDirection.Magnitude > 0.1
	if not moving and t - since > 0.35 then free = true end -- the keys that brought him here do not count
	if hum.Health <= 0 or not gui then M.stop(root) return end
	if (jump or leave) and t - since > 0.4 then
		local z0 = (x.cf:ToObjectSpace(root.CFrame)).Z
		local a0, w0, f0 = x.phase, 4.5 + speed * 0.31, math.clamp((speed - 6) / 22, 0, 1)
		M.stop(root, true)
		root.Anchored, hop = true, true
		local f = pose
		task.spawn(function()
			local jumped, landed = false, false
			local side = (LAND - EDGE) / (UP - JUMP) -- the speed over the ground in the air; the belt brings him up to it, so there is no jerk
			local air = UP - JUMP
			local vy = FALL * air / 2 - DECK / air
			pcall(Fx.run, OFF, function(q)
				local t_ = q * OFF
				if hum.Health <= 0 or f and Body.fly ~= f then error("stopped") end
				if landed and t_ > UP + 0.3 and hum.MoveDirection.Magnitude > 0.1 then error("walks") end -- he may go on at once
				-- the run gets slower and slower for two more steps and melts into the jump
				if f then
					local p = Body.track(LEAVE, t_)
					local k = Fx.smooth((t_ - 0.04) / 0.4)
					if k < 1 then
						local u = math.min(t_, 0.44)
						local run = Body.sprint(a0 + w0 * (u - u * u / 0.88 * 0.7), f0 * (1 - t_))
						for i = 1, #run do p[i] = run[i] + ((p[i] or 0) - run[i]) * k end
					end
					f.pose, f.k = p, 1
				end
				local z, y = REST, 0
				if t_ < JUMP then
					local k = t_ / JUMP
					z, y = z0 + (EDGE - z0) * (3 * k * k - 2 * k * k * k) + side * JUMP * (k * k * k - k * k), DECK
				elseif t_ < UP then
					local w = t_ - JUMP
					z, y = EDGE + side * w, DECK + vy * w - FALL * w * w / 2
				else
					z = REST - (REST - LAND) * math.exp(-(t_ - UP) * side / (REST - LAND)) -- the shoes slide out
				end
				root.CFrame = x.cf * CF(0, FEET + y, z)
				if t_ > JUMP and not jumped then jumped = true; Fx.sound("jump", 1.1, 0.7) end
				if t_ > UP and not landed then
					landed = true
					Fx.burst(root.Position - V(0, FEET - 0.3, 0), C(226, 228, 236), 12, 13, 1.6, true)
				end
			end)
			root.Anchored, hop = false, false
		end)
		return
	end
	-- at the start the camera glides behind him, so the big screen is never in front of it
	local cam = workspace.CurrentCamera
	if t - since < 0.9 and cam.CameraType == Enum.CameraType.Custom then
		local focus = root.Position + V(0, 1.5, 0)
		local want = x.cf:VectorToWorldSpace(V(-0.5, -0.36, -1).Unit)
		local dir = cam.CFrame.LookVector:Lerp(want, 1 - math.exp(-dt * 7))
		if dir.Magnitude > 0.2 then cam.CFrame = CFrame.lookAt(focus - dir.Unit * math.max((cam.CFrame.Position - focus).Magnitude, 8), focus) end
	end
	jump = false
	if moving and free then M.stop(root, true) return end
	-- he gets faster and faster, and the belt with him
	if t - since > 0.7 and not root.Anchored then root.Anchored = true end -- not at once: first the server has to see that he is here
	if not root.Anchored then root.AssemblyLinearVelocity = Vector3.zero end
	speed += (30 - speed) * (1 - math.exp(-dt * 0.55))
	-- he glides to the middle once and then stands there like nailed: only his body runs
	local spot = x.cf * CF(0, DECK + FEET, 0.6)
	root.CFrame = if t - since < 0.3 then x.from:Lerp(spot, Fx.smooth((t - since) / 0.3)) else spot
	Body.run = math.max(speed, 5)
	local fast = math.clamp((speed - 6) / 22, 0, 1)
	x.phase += dt * (4.5 + speed * 0.31)
	if pose and Body.fly == pose then pose.pose, pose.k = Body.sprint(x.phase, fast), math.min(pose.k + dt * 4, 1) end
	x.metres += speed * dt * 0.28
	x.run += dt
	x.belt = ((x.belt or 0) + speed * dt) % 4.1
	if x.tex then x.tex.OffsetStudsV = -x.belt end
	local goal = L.runTime(s, x.lvl)
	if x.run >= goal then
		x.run = 0
		pay(x)
		Fx.burst(root.Position + V(0, 2, 0), Theme.Yellow, 16, 20, 1.1)
	end
	x.big.Text = math.floor(x.metres) .. " m"
	x.small.Text = "SPEED " .. math.floor(speed + 0.5)
	local p = panel
	if p then
		p.way.Text, p.fast.Text = math.floor(x.metres) .. " m", s.speed .. " / " .. Config.Speed.max
		p.boot.Rotation, p.boot.Position = -8 + 7 * math.sin(x.phase), UDim2.fromOffset(-34, -20 - 6 * math.abs(math.cos(x.phase)))
		p.at = (p.at + speed * dt * 9) % 42
		for i, l in p.marks do l.Position = UDim2.new(0, (i - 1) * 42 - 21 + p.at, 0.5, 0) end
		p.offer(s)
		Kit.fill(p.bar, x.run / goal)
		p.bar.Label.Text = "Reward in " .. math.ceil(goal - x.run) .. "s"
	end
end
return M
