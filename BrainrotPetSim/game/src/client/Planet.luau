--!strict
-- Space above the map for the meteor film: the planet Earth with the island of world 1 on it (pictures of gen/planet.py), its air, and a dome of stars.
-- Everything is made on the device while the loading screen is up. M.free() throws it away.
local AssetService = game:GetService("AssetService")
local Pack = require(script.Parent.Parent.Shared.Pack)
local M = {}
M.R = 300 -- radius of the planet in studs
M.DOME = 1000
local V = Vector3.new
local pi, sin, cos, _asin = math.pi, math.sin, math.cos, math.asin
local SQ, EDGE, ISLE = 0.8, math.rad(100), math.rad(20) -- the same projection as in gen/planet.py
type Shape = { v: { Vector3 }, n: { Vector3 }, uv: { Vector2 }, f: { { number } } }
-- never holds a frame for long
local clock = os.clock()
local function rest()
	if os.clock() - clock > 0.012 then task.wait() clock = os.clock() end
end
function M.picture(name: string, n: number, pixels: buffer): any -- name: only for the tests
	local size = Vector2.new(n, n)
	local img = AssetService:CreateEditableImage({ Size = size })
	img:WritePixelsBuffer(Vector2.zero, size, pixels)
	local c = Content.fromObject(img)
	local ok, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
	return if ok and r == Enum.CreateContentResult.Success then light else c
end
-- The points are moved so that the middle of their box is 0: the real engine keeps the 0 of the mesh as the middle of the part.
-- second result: where that middle was
function M.mesh(name: string, s: Shape): (MeshPart, Vector3)
	local lo, hi = s.v[1], s.v[1]
	for _, p in s.v do lo, hi = lo:Min(p), hi:Max(p) end
	local mid = (lo + hi) / 2
	for i, p in s.v do s.v[i] = p - mid end
	local em = AssetService:CreateEditableMesh()
	assert(em, "editable mesh budget is used up")
	local A = Enum.MeshAttribute
	local v, n, u = em:BatchAdd(A.Vertex, s.v), em:BatchAdd(A.Normal, s.n), em:BatchAdd(A.UV, s.uv)
	local function ids(map: any): any
		local out = table.create(#s.f)
		for i, t in s.f do out[i] = { map[t[1]], map[t[2]], map[t[3]] } end
		return out
	end
	local f = em:BatchAdd(A.Face, ids(v))
	em:BatchSetFaceAttributes(f, ids(n))
	em:BatchSetFaceAttributes(f, ids(u))
	local content = Content.fromObject(em)
	local ok, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	local good = ok and r == Enum.CreateContentResult.Success
	local p = AssetService:CreateMeshPartAsync(if good then light else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	if good then em:Destroy() end
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	return p, mid
end
-- pictures are stored in blocks of 4 x 4 points with two colours each (DXT1)
local function unpack_(name: string, n: number, files: number): buffer
	local dir = game:GetService("ReplicatedStorage"):WaitForChild("Assets"):WaitForChild("Sheet")
	local text = {}
	for i = 1, files do text[i] = (dir:WaitForChild(name .. "_" .. i) :: StringValue).Value end
	local out = buffer.create(n * n * 4)
	local at, wide = 0, n // 4
	local pal = table.create(4, 0)
	for _, t in text do -- every file but the last has 180000 letters: whole bytes, and whole blocks after the rest of the file before
		local raw = Pack.base64(t)
		rest()
		for i = 0, buffer.len(raw) // 8 * 8 - 1, 8 do -- the last file ends with a few empty bytes
			if at >= wide * wide then break end
			local a, b, bits = buffer.readu16(raw, i), buffer.readu16(raw, i + 2), buffer.readu32(raw, i + 4)
			local r0, g0, b0 = (a // 2048) * 255 / 31, (a // 32 % 64) * 255 / 63, (a % 32) * 255 / 31
			local r1, g1, b1 = (b // 2048) * 255 / 31, (b // 32 % 64) * 255 / 63, (b % 32) * 255 / 31
			for k = 0, 3 do
				local w = if k == 0 then 0 elseif k == 1 then 1 elseif k == 2 then 1 / 3 else 2 / 3
				pal[k + 1] = 0xFF000000 + (r0 + (r1 - r0) * w) // 1 + (g0 + (g1 - g0) * w) // 1 * 256 + (b0 + (b1 - b0) * w) // 1 * 65536
			end
			local corner = (at // wide * 4 * n + at % wide * 4) * 4
			for y = 0, 3 do
				local row = corner + y * n * 4
				buffer.writeu32(out, row, pal[bits % 4 + 1])
				buffer.writeu32(out, row + 4, pal[bits // 4 % 4 + 1])
				buffer.writeu32(out, row + 8, pal[bits // 16 % 4 + 1])
				buffer.writeu32(out, row + 12, pal[bits // 64 % 4 + 1])
				bits //= 256
			end
			at += 1
			if at % 256 == 0 then rest() end
		end
	end
	assert(at == wide * wide, "picture is not complete")
	return out
end
-- a cap of the ball, its middle looks along +Z
local function cap(radius: number, edge: number, rings: number, slices: number): Shape
	local s: Shape = { v = { V(0, 0, radius) }, n = { V(0, 0, 1) }, uv = { Vector2.new(0.5, 0.5) }, f = {} }
	for i = 1, rings do
		local th = edge * i / rings
		local r = sin(SQ * th) / sin(SQ * edge)
		for j = 0, slices - 1 do
			local a = j / slices * 2 * pi
			local d = V(cos(a) * sin(th), sin(a) * sin(th), cos(th))
			table.insert(s.v, d * radius)
			table.insert(s.n, d)
			table.insert(s.uv, Vector2.new(0.5 + cos(a) * r * 0.498, 0.5 - sin(a) * r * 0.498))
			local p, q = 2 + (i - 1) * slices + j, 2 + (i - 1) * slices + (j + 1) % slices
			if i == 1 then table.insert(s.f, { 1, p, q }) else
				table.insert(s.f, { p - slices, p, q })
				table.insert(s.f, { p - slices, q, q - slices })
			end
		end
		rest()
	end
	return s
end
-- six sides seen from inside. All normals look away from the sun: the sky is lit evenly and never shows a white shine
local function dome(radius: number, sun: Vector3): Shape
	local s: Shape = { v = {}, n = { sun }, uv = {}, f = {} }
	local side = { { V(1, 0, 0), V(0, 0, 1) }, { V(-1, 0, 0), V(0, 0, -1) }, { V(0, 0, 1), V(-1, 0, 0) }, { V(0, 0, -1), V(1, 0, 0) }, { V(0, 1, 0), V(1, 0, 0) }, { V(0, -1, 0), V(1, 0, 0) } }
	local n = 12
	for k, q in side do
		local out, right = q[1], q[2]
		local up = right:Cross(out)
		local o = #s.v
		for y = 0, n do
			for x = 0, n do
				local a, b = math.tan((x / n - 0.5) * pi / 2), math.tan((y / n - 0.5) * pi / 2)
				table.insert(s.v, (out + right * a + up * b).Unit * radius)
				local u, v = x / n, y / n
				if k % 2 == 0 then u, v = v, u end -- the same picture, turned
				if k > 2 then u = 1 - u end
				if k > 4 then v = 1 - v end
				table.insert(s.uv, Vector2.new(0.001 + u * 0.998, 0.001 + v * 0.998))
				if x < n and y < n then
					local i = o + y * (n + 1) + x + 1
					table.insert(s.f, { i, i + n + 1, i + 1 })
					table.insert(s.f, { i + 1, i + n + 1, i + n + 2 })
				end
			end
		end
	end
	-- seen from inside: every face has to look at the middle
	local a, b, c = s.v[s.f[1][1]], s.v[s.f[1][2]], s.v[s.f[1][3]]
	if (b - a):Cross(c - a):Dot(a) > 0 then for _, t in s.f do t[2], t[3] = t[3], t[2] end end
	for i = 2, #s.v do s.n[i] = sun end
	return s
end
-- dark blue and violet mist with stars of all sizes; fades to one colour at the border, so the sides fit together
local function stars(n: number): buffer
	local out = buffer.create(n * n * 4)
	local g = 65 -- the mist is coarse, drawn softly in between
	local mist = {}
	for y = 0, g - 1 do
		for x = 0, g - 1 do
			local u, v = x / (g - 1), y / (g - 1)
			local rim = math.clamp(math.min(u, v, 1 - u, 1 - v) * 5, 0, 1)
			local a = math.noise(u * 3.1, v * 3.1, 3) + 0.5 * math.noise(u * 7.3, v * 7.3, 9) + 0.25 * math.noise(u * 17, v * 17, 5)
			local b = math.noise(u * 2.3 + 40, v * 2.3, 21) + 0.5 * math.noise(u * 6, v * 6, 31)
			local m, w = math.clamp(a * 0.9 + 0.12, 0, 1) * rim, math.clamp(b * 0.9 + 0.35, 0, 1)
			mist[y * g + x] = { 13 + m * (62 + 104 * w), 16 + m * (74 + 4 * w), 46 + m * (168 + 10 * w) }
		end
	end
	for y = 0, n - 1 do
		local fy = y / n * (g - 1)
		local y0 = fy // 1
		fy -= y0
		for x = 0, n - 1 do
			local fx = x / n * (g - 1)
			local x0 = fx // 1
			fx -= x0
			local a, b, c, d = mist[y0 * g + x0], mist[y0 * g + x0 + 1], mist[(y0 + 1) * g + x0], mist[(y0 + 1) * g + x0 + 1]
			local p, q, r, s = (1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy
			local grain = (x * 7 + y * 13) % 5 / 5 -- no visible steps between the shades
			buffer.writeu32(out, (y * n + x) * 4, 0xFF000000 + (a[1] * p + b[1] * q + c[1] * r + d[1] * s + grain) // 1 + (a[2] * p + b[2] * q + c[2] * r + d[2] * s + grain) // 1 * 256 + (a[3] * p + b[3] * q + c[3] * r + d[3] * s + grain) // 1 * 65536)
		end
		if y % 8 == 0 then rest() end
	end
	local rnd = Random.new(7)
	local TINT = { { 255, 255, 255 }, { 200, 222, 255 }, { 255, 236, 200 }, { 214, 196, 255 } }
	for i = 1, 1900 do
		local big = i <= 34
		local r = if big then rnd:NextNumber(2, 3.6) elseif i <= 420 then rnd:NextNumber(1.1, 1.7) else rnd:NextNumber(0.7, 1.05)
		local cx, cy, c, power = rnd:NextNumber(18, n - 18), rnd:NextNumber(18, n - 18), TINT[rnd:NextInteger(1, 4)], if big then 1 else rnd:NextNumber(0.35, 1)
		local w = math.ceil(r * (if big then 4 else 2))
		for y = cy // 1 - w, cy // 1 + w do
			for x = cx // 1 - w, cx // 1 + w do
				local dx, dy = x - cx, y - cy
				local d = math.sqrt(dx * dx + dy * dy)
				local k = math.exp(-(d / r) ^ 2 * 1.4)
				if big then k += 0.5 * math.exp(-math.abs(dx) * 1.3 - math.abs(dy) / r * 0.55) + 0.5 * math.exp(-math.abs(dy) * 1.3 - math.abs(dx) / r * 0.55) end -- a small cross of light
				k = math.min(k * power, 1)
				if k > 0.02 then
					local at = (y * n + x) * 4
					for q = 0, 2 do local o = buffer.readu8(out, at + q); buffer.writeu8(out, at + q, o + (c[q + 1] - o) * k) end
				end
			end
		end
		if i % 100 == 0 then rest() end
	end
	return out
end
-- the shining air around the planet: 1/1.5 of the picture is the edge of the ball
M.RIM = 1.5
local function halo(n: number): buffer
	local out = buffer.create(n * n * 4)
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local u, v = (x + 0.5) / n * 2 - 1, (y + 0.5) / n * 2 - 1
			local r = math.sqrt(u * u + v * v) * M.RIM
			local a, w = 0, 0 -- how strong, how white
			if r < 1 then
				a = 0.12 + 0.68 * r ^ 9
				w = 0.62 * r ^ 22
			else
				local h = r - 1
				a = 0.95 * math.exp(-h * 21) + 0.2 * math.exp(-h * 6)
				w = 0.75 * math.exp(-h * 42)
				a *= math.clamp((M.RIM - r) * 5, 0, 1)
			end
			buffer.writeu32(out, (y * n + x) * 4, (math.clamp(a, 0, 1) * 255) // 1 * 16777216 + (70 + 185 * w) // 1 + (150 + 105 * w) // 1 * 256 + 255 * 65536)
		end
		if y % 16 == 0 then rest() end
	end
	return out
end
export type Space = { box: Folder, planet: { MeshPart }, dome: MeshPart, halo: Part, light: ImageLabel, at: Vector3, face: CFrame, view: (Space, Vector3, number) -> (), free: (Space) -> () }
-- at: the middle of the planet, axis: where its island looks, sun: direction to the sun
function M.make(at: Vector3, axis: Vector3, sun: Vector3): Space
	clock = os.clock()
	local box = Instance.new("Folder")
	box.Name = "Space"
	local ok, res = pcall(function()
		local z = axis.Unit
		local x = Vector3.yAxis:Cross(z).Unit
		local face = CFrame.fromMatrix(at, x, z:Cross(x), z)
		local balls = {}
		for i, q in { { "Earth", 1024, 4, M.R, EDGE, 60, 96 }, { "Isle", 512, 1, M.R + 0.25, ISLE, 16, 96 } } :: { any } do
			local part, mid = M.mesh(q[1], cap(q[4], q[5], q[6], q[7]))
			;(part :: any).TextureContent = M.picture(q[1], q[2], unpack_(q[1], q[2], q[3]))
			part.CFrame = face * CFrame.new(mid)
			part.Parent = box
			balls[i] = part
		end
		local sky = M.mesh("Stars", dome(M.DOME, -sun.Unit))
		;(sky :: any).TextureContent = M.picture("Stars", 1024, stars(1024))
		sky.CFrame, sky.Transparency, sky.Parent = CFrame.new(at), 1, box
		local air = Instance.new("Part")
		air.Name, air.Anchored, air.CanCollide, air.CanQuery, air.CanTouch, air.CastShadow, air.Transparency = "Air", true, false, false, false, false, 1
		air.Size, air.CFrame, air.Parent = V(100, 100, 0.05), CFrame.new(at), box
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.SizingMode, gui.CanvasSize, gui.LightInfluence, gui.Brightness, gui.MaxDistance = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512), 0, 1.15, 0
		gui.Parent = air
		local label = Instance.new("ImageLabel")
		label.Name, label.BackgroundTransparency, label.Size, label.ImageTransparency = "Halo", 1, UDim2.fromScale(1, 1), 1
		;(label :: any).ImageContent = M.picture("Halo", 512, halo(512))
		label.Parent = gui
		return { box = box, planet = balls, dome = sky, halo = air, light = label, at = at, face = face, view = M.view, free = M.free } :: Space
	end)
	if not ok then box:Destroy(); error(res) end
	return res
end
-- every frame: the stars stand around the camera, the air turns to it. fade: 1 = the stars cover everything, 0 = they are gone
function M.view(s: Space, eye: Vector3, fade: number)
	s.dome.CFrame, s.dome.Transparency = CFrame.new(eye), 1 - fade
	local d = eye - s.at
	local far = d.Magnitude
	local near = 1.02 * M.R
	if far < near + 6 then s.light.ImageTransparency = 1 return end
	local r = (far - near) * M.R / math.sqrt(far * far - M.R * M.R) * M.RIM * 2
	s.halo.Size = V(math.min(r, 2040), math.min(r, 2040), 0.05)
	s.halo.CFrame = CFrame.lookAt(s.at + d.Unit * near, eye)
	s.light.ImageTransparency = 1 - math.clamp((far - near) / 40, 0, 1) * fade
end
-- somewhere else, turned another way: face.ZVector is where the island looks
function M.place(s: Space, face: CFrame)
	for _, p in s.planet do p.CFrame = face * s.face:ToObjectSpace(p.CFrame) end
	s.at, s.face = face.Position, face
end
-- 1: the ball is there, 0: it has dissolved in the haze
function M.solid(s: Space, k: number)
	for _, p in s.planet do p.Transparency = 1 - k end
end
function M.free(s: Space) s.box:Destroy() end
return M
