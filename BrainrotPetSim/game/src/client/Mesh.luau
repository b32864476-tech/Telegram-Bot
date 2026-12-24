--!strict
-- Packed text -> real MeshParts, built on the player's device. Every model is built once and then cloned.
local AssetService, Http, RS = game:GetService("AssetService"), game:GetService("HttpService"), game:GetService("ReplicatedStorage")
local Pack = require(script.Parent.Parent.Shared.Pack)
local Config = require(script.Parent.Parent.Shared.Config)
local Mut = require(script.Parent.Parent.Shared.Mutations)
local Foes = require(script.Parent.Parent.Shared.Foes)
local M = {}
export type Item = { part: BasePart, offset: Vector3, limb: string?, neon: boolean, rest: Instance? }
export type Model = { items: { Item }, rig: { any }?, kind: string?, size: Vector3, center: Vector3, view: Vector3?, depth: number?, span: number?, floor: { any }? }
local Assets = RS:WaitForChild("Assets")
local cache: { [string]: Model } = {}
local busy: { [string]: { thread } } = {}
M.fetch = nil :: ((string) -> string?)? -- asks the server for the model of an enemy, see Main
local sent: { [string]: { Value: string } } = {} -- what has come from the server
function M.has(folder: string, name: string): boolean return cache[folder .. "/" .. name] ~= nil end
function M.sent(name: string): boolean return sent[name] ~= nil end
function M.store(name: string, text: string) sent[name] = { Value = text } end
M.broken = nil :: string? -- reason why real meshes are not available
M.built = 0
-- Models and pictures made on the device live only as long as something in the world uses them: the engine throws unused ones away,
-- and a copy placed later is empty. So every original stands, tiny, far under the map, and what the next world does not need is
-- forgotten and built again when it is needed.
local kept: Folder? = nil
local function shelf(): Folder
	if not kept or not kept.Parent then
		kept = Instance.new("Folder")
		;(kept :: Folder).Name, (kept :: Folder).Parent = "Kept", workspace
	end
	return kept :: Folder
end
local board: { [string]: Instance } = {}
-- keeps a picture in use. kind: "Texture" or "ParticleEmitter"
function M.hold(name: string, content: any, kind: string)
	if board[name] or not content then return end
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Size, p.CFrame = "Picture", true, false, false, false, false, Vector3.one * 0.05, CFrame.new(0, -700, 0)
	pcall(function()
		local t = Instance.new(kind) :: any
		if kind == "Texture" then t.ColorMapContent = content else t.TextureContent = content; t.Rate = 0 end
		t.Parent = p
	end)
	p.Parent = shelf()
	board[name] = p
end
-- need(folder, name): is this model used in the world that is built now
function M.sweep(need: (string, string) -> boolean)
	for key, m in cache do
		local folder, name = string.match(key, "^(%a+)/(.+)$")
		if folder and (folder == "Ground" or folder == "Props") and not need(folder, name :: string) then
			cache[key] = nil
			for _, it in m.items do it.part:Destroy(); if it.rest then it.rest:Destroy() end end
		end
	end
	for name in sent do if not need("Props", name) then sent[name] = nil end end
	M.broken = nil -- memory is free again
end

-- one square stud with a soft shade, drawn once
M.Yaw, M.Tilt = { Pets = math.rad(32), Eggs = 0.3 } :: { [string]: number }, 0.15
-- brightness of one plate with a square stud, x and y 0..1: a light upper edge, a short shade below it
local function plate(x: number, y: number): number
	local d = math.max(math.abs(x - 0.48), math.abs(y - 0.48))
	if d <= 0.25 then return if d > 0.225 and x + y < 0.96 then 1 else 0.965 end
	local s = math.max(math.abs(x - 0.52), math.abs(y - 0.53))
	return if s <= 0.255 then 0.77 + 0.13 * math.clamp((s - 0.225) / 0.03, 0, 1) else 0.915
end
-- the floor: a chessboard of two shades, every field has 6 x 6 studs
local field: any = nil
M.Field = 18 -- studs per picture, so one field is 9 studs wide
local function fieldImage(): any
	if field ~= nil then return field end
	field = false
	local ok, res = pcall(function()
		local n = 1024
		local b = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local v = plate(x * 12 / n % 1, y * 12 / n % 1) * (if (x < n / 2) == (y < n / 2) then 1.03 else 0.9)
				buffer.writeu32(b, (y * n + x) * 4, 0xFF000000 + math.min(255, math.floor(v * 255)) * 65793)
			end
			if y % 128 == 0 then task.wait() end
		end
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		local c = Content.fromObject(img)
		local ok2, q, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
		return if ok2 and q == Enum.CreateContentResult.Success then light else c
	end)
	if ok then field = res; M.hold("field", res, "Texture") end
	return field
end
M.fieldImage = fieldImage
local stud: any = nil
local function studImage(): any
	if stud ~= nil then return stud end
	local ok, res = pcall(function()
		local n = 512 -- fine enough to stand close to it
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		local b = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				-- plate, light rim, stud; the shade under it is soft on the outside
				local d = math.max(math.abs(x - 248), math.abs(y - 248))
				local s = math.max(math.abs(x - 266), math.abs(y - 266))
				local v = if d <= 138 then 250 elseif d <= 150 then 250 + 5 * math.min((d - 138) / 3, 1) elseif s <= 150 then 172 + 50 * math.clamp((s - 138) / 12, 0, 1) ^ 2 else 230
				buffer.writeu32(b, (y * n + x) * 4, 0xFF000000 + math.floor(v) * 65793)
			end
		end
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		return Content.fromObject(img)
	end)
	stud = if ok then res else false
	if ok then
		local ok2, r, c = pcall(function() return AssetService:CreateDataModelContentAsync(res) end)
		if ok2 and r == Enum.CreateContentResult.Success then stud = c end
	end
	return stud
end
M.studImage = studImage
-- ---------- pictures of the water, both repeat without seams
local function wrapped(a: number, n: number): number local d = math.abs(a) return math.min(d, n - d) end
-- soft hills that repeat after n: a sum of waves with whole numbers of periods
local function hills(n: number, seed: number, few: number, many: number): (number, number) -> number
	local r = Random.new(seed)
	local list = {}
	for i = 1, 9 do
		local kx, ky = r:NextInteger(-many, many), r:NextInteger(few, many)
		list[i] = { kx * 2 * math.pi / n, ky * 2 * math.pi / n, r:NextNumber(0, 6.28), 1 / (1 + 0.5 * math.sqrt(kx * kx + ky * ky)) }
	end
	return function(x, y)
		local v = 0
		for _, q in list do v += q[4] * math.sin(q[1] * x + q[2] * y + q[3]) end
		return v
	end
end
-- the net of light: thin bright lines with a soft glow, thick and thin places, and darker deep spots between them
local wave: any = nil
function M.waves(): any
	if wave ~= nil then return wave end
	wave = false
	local ok, res = pcall(function()
		local n, m = 512, 8
		local px, py = {}, {}
		local r = Random.new(5)
		for i = 1, m * m do px[i], py[i] = ((i - 1) % m + r:NextNumber(0.08, 0.92)) / m * n, ((i - 1) // m + r:NextNumber(0.08, 0.92)) / m * n end
		local bend, bend2, thick = hills(n, 3, 1, 4), hills(n, 8, 1, 4), hills(n, 12, 1, 3)
		local b = buffer.create(n * n * 4)
		local clock = os.clock()
		for y0 = 0, n - 1 do
			for x0 = 0, n - 1 do
				local x, y = (x0 + 5 * bend(x0, y0)) % n, (y0 + 5 * bend2(x0, y0)) % n -- the lines are bent, not straight
				local a1, c1 = 1e9, 1e9 -- the two nearest points; a line runs where they are equally far
				local cx, cy = x * m // n, y * m // n
				for j = -1, 1 do
					for i = -1, 1 do
						local k = (cy + j) % m * m + (cx + i) % m + 1
						local dx, dy = wrapped(px[k] - x, n), wrapped(py[k] - y, n)
						local q = dx * dx + dy * dy
						if q < a1 then a1, c1 = q, a1 elseif q < c1 then c1 = q end
					end
				end
				local gap = math.sqrt(c1) - math.sqrt(a1)
				local w = math.clamp(3.4 + 1.6 * thick(x0, y0), 1.6, 6.5)
				local line, glow = math.clamp(1 - gap / w, 0, 1), math.clamp(1 - gap / (w * 4.5), 0, 1)
				local light = line ^ 1.4 * 0.78 + glow * glow * 0.24
				local deep = math.clamp((gap - 16) / 40, 0, 1) * 0.13 -- the middle of a cell
				if light > deep then
					buffer.writeu32(b, (y0 * n + x0) * 4, math.floor(math.min(light, 1) * 255) * 16777216 + 0xFFFFFF)
				else
					buffer.writeu32(b, (y0 * n + x0) * 4, math.floor(deep * 255) * 16777216 + 0x5A1E00) -- ABGR: deep blue
				end
			end
			if os.clock() - clock > 0.012 then task.wait() clock = os.clock() end
		end
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		local c = Content.fromObject(img)
		local ok2, q, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
		return if ok2 and q == Enum.CreateContentResult.Success then light else c
	end)
	if ok then wave = res; M.hold("wave", res, "Texture") end
	return wave
end
-- the current: long bent strokes of light and little bubbles, they run over the net and show where the water flows
local stream: any = nil
function M.stream(): any
	if stream ~= nil then return stream end
	stream = false
	local ok, res = pcall(function()
		local n = 512
		local sum = table.create(n * n, 0)
		local r = Random.new(11)
		local clock = os.clock()
		for i = 1, 74 do
			local dot = i > 52
			local x0, y0 = r:NextNumber(0, n), r:NextNumber(0, n)
			local long, wide, power = if dot then r:NextNumber(3, 5) else r:NextNumber(44, 128), if dot then r:NextNumber(2.6, 4.4) else r:NextNumber(1.8, 4.2), r:NextNumber(0.45, 0.95)
			local sway, turn = r:NextNumber(3, 10), r:NextNumber(0, 6.28)
			for y = -math.floor(long), math.floor(long) do
				local t = y / long
				local w = wide * math.sqrt(1 - t * t) + 0.4 -- pointed at both ends
				local mid = x0 + (if dot then 0 else sway * math.sin(t * 2.6 + turn))
				for x = math.floor(mid - w * 2), math.ceil(mid + w * 2) do
					local v = math.exp(-((x - mid) / w) ^ 2 * 1.6) * power * (1 - t ^ 4)
					local at = (math.floor(y0 + y) % n) * n + x % n + 1
					if v > sum[at] then sum[at] = v end
				end
			end
			if os.clock() - clock > 0.012 then task.wait() clock = os.clock() end
		end
		local b = buffer.create(n * n * 4)
		for i = 1, n * n do
			buffer.writeu32(b, (i - 1) * 4, math.floor(math.min(sum[i], 1) * 255) * 16777216 + 0xFFFFFF)
			if i % 16384 == 0 then task.wait() end
		end
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		local c = Content.fromObject(img)
		local ok2, q, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
		return if ok2 and q == Enum.CreateContentResult.Success then light else c
	end)
	if ok then stream = res; M.hold("stream", res, "Texture") end
	return stream
end

-- trees, stones and mountains of blocks have small studs; shops and toys keep the big ones
local NATURE: { [string]: boolean } = {}
for n in string.gmatch("Alien AlienB Bush CloudRock CubeTree DeadTree FireTree FlowerBlue FlowerGlow FlowerPink FlowerWhite FlowerYellow GoldTree IceSpike Meteor MountA MountB MountDark MountHeaven MountHell MountIce MountLava MountMoon MountNeon MountSand Mushroom Oak Palm Pine PinkTree Rock RockDark RockHell RockIce RockMoon RockRed RockSand SnowPine Spire", "%a+") do NATURE[n] = true end
local function wild(n: string): boolean return NATURE[(string.gsub(n, "_%d$", ""))] == true end
-- the world is painted in deep colours; on the map they are lifted: brighter and juicier, black outlines stay black
local function vivid(c: Color3): Color3
	local h, s, v = c:ToHSV()
	if v < 0.1 then return c end
	if h > 0.29 and h < 0.43 then h -= 0.05 * math.min(1, (0.43 - h) / 0.04) end -- fresh grass instead of cold green
	return Color3.fromHSV(h, if s > 0.1 then math.min(1, s * 0.95) else s, v ^ 0.66)
end
-- pets and eggs are lifted too, so that they are as bright as the world around them; black noses, claws and tyres stay black
local LIFT = { Pets = { 0.24, 1.35, 0.12 }, Eggs = { 0.45, 1.12, 0.06 } } :: { [string]: { number } }
local function ground(c: Color3): Color3 -- the floor is the brightest thing of the map
	local h, s, v = c:ToHSV()
	if h > 0.29 and h < 0.43 then h -= 0.035 * math.min(1, (0.43 - h) / 0.04) end
	return Color3.fromHSV(h, if s > 0.1 then math.min(1, s * 1.06) else s, v ^ 0.46)
end
local function lift(folder: string): (Color3) -> Color3
	if folder == "Ground" then return ground end
	local q = LIFT[folder]
	if not q then return vivid end
	return function(c)
		local h, s, v = c:ToHSV()
		if v < 0.16 then return c end
		return Color3.fromHSV(h, if s > 0.1 then math.min(1, s * q[2] + q[3]) else s, v ^ q[1])
	end
end
-- where wings, a halo and things that fly around a pet belong; all in the units of its model
local UP = { walk2 = true, hop2 = true, hop = true, waddle = true, ride = true }
local function seatOf(layers: { any }, head: any, lo: Vector3, hi: Vector3): any
	local size = hi - lo
	local function box(limb: string): (Vector3?, Vector3?)
		local a, b = Vector3.one * 1e6, Vector3.one * -1e6
		for _, L in layers do if L.limb == limb and L.name ~= "Outline" and L.name ~= "Line" and L.name ~= "Neon" then a, b = a:Min(L.lo), b:Max(L.lo + L.size) end end
		if a.X > b.X then return nil, nil end
		return a, b
	end
	local a, b = box("B")
	if not a or not b then a, b = lo, hi end
	local d = b - a
	local up = UP[head.k] == true
	local y, z = a.Y + d.Y * 0.7, a.Z + d.Z * 0.38
	local x, back = 0, -1e6
	for _, L in layers do
		if L.limb ~= "B" or L.name == "Outline" or L.name == "Line" or L.name == "Neon" then continue end
		for _, v in L.verts do
			if math.abs(v.Y - y) > d.Y * 0.14 then continue end
			if math.abs(v.Z - z) < d.Z * 0.16 then x = math.max(x, math.abs(v.X)) end
			if math.abs(v.X) < d.X * 0.3 then back = math.max(back, v.Z) end
		end
	end
	local at = if up then Vector3.new(d.X * 0.2, y, (if back > -1e5 then back else b.Z) - 0.06 * d.Z) else Vector3.new(if x > 0 then x * 0.86 else d.X * 0.4, y, z)
	local own = false
	for _, r in head.r or {} do if r[1] == "WL" then own = true end end
	local ha, hb = box("H")
	local limb = if ha then "H" else "B"
	if not ha or not hb then ha, hb = Vector3.new(a.X, b.Y, a.Z), Vector3.new(b.X, b.Y, a.Z + d.Z * 0.4) end
	local mid = (ha + hb) / 2
	local top = hb.Y -- above the hat too
	local grow = size.Y * 0.5 + math.max(size.X, size.Z) * 0.22
	-- the halo is as wide as the head, not as the whole animal; it becomes smaller where something high stands next to the head
	local wish = math.clamp(math.max(hb.X - ha.X, hb.Z - ha.Z) * 1.5, 0.45 * grow, grow)
	local halo = wish
	for _, part in { 1, 0.85, 0.7, 0.58, 0.5 } do
		halo = wish * part
		local far = (0.72 * halo) ^ 2
		top = hb.Y
		for _, L in layers do
			if L.name == "Outline" then continue end
			for n = 1, #L.tris - 2, 3 do -- with the sides that only cross the circle
				local a, b, c = L.verts[L.tris[n]], L.verts[L.tris[n + 1]], L.verts[L.tris[n + 2]]
				local high = math.max(a.Y, b.Y, c.Y)
				if high <= top then continue end
				for q = 0, 6 do
					local p = if q < 3 then a:Lerp(b, q / 2) elseif q < 5 then b:Lerp(c, (q - 2) / 2) else c:Lerp(a, (q - 4) / 2)
					if p.Y > top and (p.X - mid.X) ^ 2 + (p.Z - mid.Z) ^ 2 < far then top = p.Y end
				end
			end
		end
		if top - hb.Y < 0.1 * grow then break end
	end
	-- how far the pet reaches from its middle at this height: what flies around it stays outside
	local center = (lo + hi) / 2
	local function reach(level: number, thick: number): number
		local r = 0
		for _, L in layers do
			if L.name == "Outline" then continue end
			for i = 1, #L.tris - 2, 3 do -- a long side may cross the height although none of its ends lies in it
				local a, b, c = L.verts[L.tris[i]], L.verts[L.tris[i + 1]], L.verts[L.tris[i + 2]]
				if math.min(a.Y, b.Y, c.Y) > level + thick or math.max(a.Y, b.Y, c.Y) < level - thick then continue end
				for _, v in { a, b, c } do r = math.max(r, math.sqrt((v.X - center.X) ^ 2 + (v.Z - center.Z) ^ 2)) end
			end
		end
		return r
	end
	local belt = lo.Y + size.Y * 0.55
	return { halo = halo, center = Vector3.new(center.X, 0, center.Z), at = at, free = not own, head = limb, top = Vector3.new(mid.X, top + 0.15 * halo, mid.Z), grow = grow, wide = reach(belt, 0.32 * grow) * 1.05 + 0.27 * grow, mid = belt }
end
local function build(shape: any, collide: Enum.CollisionFidelity, paint: (Color3) -> Color3, sharp: boolean): MeshPart
	local em = AssetService:CreateEditableMesh()
	assert(em, "editable mesh budget is used up")
	local A = Enum.MeshAttribute
	local v, n, u, c = em:BatchAdd(A.Vertex, shape.v), em:BatchAdd(A.Normal, shape.n), em:BatchAdd(A.UV, shape.uv), {}
	for i, col in shape.c do c[i] = em:AddColor(paint(col), 1) end
	local function ids(list: { { number } }, map: any): any
		local out = table.create(#list)
		for i, t in list do out[i] = { map[t[1]], map[t[2]], map[t[3]] } end
		return out
	end
	local f = em:BatchAdd(A.Face, ids(shape.fv, v))
	em:BatchSetFaceAttributes(f, ids(shape.fn, n))
	em:BatchSetFaceAttributes(f, ids(shape.fu, u))
	em:BatchSetFaceAttributes(f, ids(shape.fc, c))
	local content = Content.fromObject(em)
	local ok, r, opaque = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	local light = ok and r == Enum.CreateContentResult.Success
	local part = AssetService:CreateMeshPartAsync(if light then opaque else content, { CollisionFidelity = collide, RenderFidelity = if sharp then Enum.RenderFidelity.Precise else Enum.RenderFidelity.Automatic })
	if light then em:Destroy() end
	return part
end
-- The memory for meshes under construction is small: a few at a time, and when it is full for a moment, wait and try again.
-- Without this a pet got a black box instead of its body
local making = 0
local function patient(...: any): (boolean, any)
	local ok, res = false, nil :: any
	for try = 1, 14 do
		while making >= 5 do task.wait() end
		making += 1
		ok, res = pcall(build, ...)
		making -= 1
		if ok or M.built == 0 then break end
		task.wait(math.min(0.15 * try, 0.8))
	end
	return ok, res
end
-- What glows in the models of the map keeps glowing, but with a calmer colour: Neon burns as bright as its colour is.
-- Pets, eggs and the strokes of the scenes keep their full glow
local function calm(folder: string, name: string): boolean
	return folder == "Ground" or folder == "Props" and string.sub(name, 1, 4) ~= "Gust" and string.sub(name, 1, 5) ~= "Comet" and string.sub(name, 1, 4) ~= "Gear"
end
local function sea(c: Color3): Color3 -- a clear blue or violet instead of a pure one, which looks like a hole in the picture
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(if h > 0.64 and h < 0.7 then 0.69 else h, s * 0.66, math.max(v, 0.95))
end
local function soft(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s * 0.8, v * 0.64)
end
local function dress(p: BasePart, neon: boolean)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.CastShadow = not neon
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
end
-- folder: Pets, Props, Ground, Eggs. collide: the shape the physics feels, all: its glowing pieces too
local function make(key: string, src: any, folder: string, name: string, collide: Enum.CollisionFidelity?, all: boolean?): Model
	local base, mut = string.match(name, "^(.-)#(%a+)$") -- "Pet#Ruby": the same model in the colours of a mutation
	local plain, hex = string.match(name, "^(.-)@(%x+)$") -- "CubeCoin@ffb42c": the model in one colour, because a part with a picture cannot be painted
	local head, layers = Pack.read(src.Value, function(s) return Http:JSONDecode(s) end)
	if mut then layers = Mut.paint(mut, layers) end
	local dye = if hex then function(_: Color3): Color3 return Color3.fromHex(hex) end elseif mut or string.sub(name, 1, 4) == "Gear" then function(c: Color3): Color3 return c end else lift(folder)
	-- body, spikes and outline of one limb become one mesh; every glow colour is its own Neon part
	local groups: { any }, by: { [string]: any } = {}, {}
	for _, L in layers do
		if (L.name == "Outline" or L.name == "Line") and not Config.Outline then continue end
		local neon = L.name == "Neon"
		local id = (L.limb or "") .. (if neon then "#" .. L.colors[1]:ToHex() elseif L.name == "Water" or L.name == "Glass" then "#" .. L.name else "")
		if not by[id] then
			by[id] = { limb = L.limb, neon = neon, name = L.name, layers = {} }
			table.insert(groups, by[id])
		end
		table.insert(by[id].layers, L)
	end
	local model: Model = { items = {}, rig = head.r, kind = head.k, size = Vector3.one, center = Vector3.zero }
	local lo: Vector3, hi: Vector3 = Vector3.one * 1e6, Vector3.one * -1e6
	-- how the model fills a picture: the camera of the pictures looks from slightly above (see Kit.drawIcon)
	local yaw = M.Yaw[folder]
	local a, b = Vector3.one * 1e6, Vector3.one * -1e6
	local poor = false
	local beast = folder == "Props" and Foes.Kinds[string.match(name, "^[^#@]+") :: string] ~= nil -- an enemy or a boss
	-- pets and enemies too: every lock of fur caught the sun for itself and looked like a white splinter. Gold and silver may shine
	-- the things of the map as well: the leaves of a tree near the camera had a big white glare. Only the wings and crystals of a mutation shine
	-- water stays smooth: on cloth the falls turned into grey rags
	local falls = folder == "Props" and (string.find(name, "^Water") or string.find(name, "Fall$")) ~= nil
	local matt = folder == "Props" and not falls and not string.find(name, "^Gear%u") or folder == "Pets" and mut ~= "Golden" and mut ~= "Silver"
	for _, g in groups do
		local shape = Pack.shape(g.layers, if folder == "Pets" or folder == "Eggs" then Pack.STUD elseif beast then 1.1 elseif folder == "Ground" then M.Field elseif string.sub(name, 1, 4) == "Cube" then M.Field / 0.75 elseif name == "PiggyBank" then 1 elseif wild(name) then 1.05 else 2, beast or folder == "Pets")
		lo, hi = lo:Min(shape.center - shape.size / 2), hi:Max(shape.center + shape.size / 2)
		if yaw then
			local turn, tilt = CFrame.Angles(0, yaw, 0), CFrame.Angles(-M.Tilt, 0, 0)
			for _, v in shape.v do
				local q = tilt * (turn * (v + shape.center))
				a, b = a:Min(q), b:Max(q)
			end
		end
		local part: BasePart
		if not M.broken then
			local ok, res = patient(shape, if g.neon and not all then Enum.CollisionFidelity.Box else collide or Enum.CollisionFidelity.Box, dye, folder == "Eggs" or folder == "Pets")
			if ok then
				part = res
				local img = if folder == "Ground" or string.sub(name, 1, 4) == "Cube" then fieldImage() else studImage()
				if img and not g.neon and g.name ~= "Water" then pcall(function() (part :: any).TextureContent = img end) end
			else
				poor = true
				if M.built == 0 then M.broken = tostring(res) end
				do warn("[Brainrot Pet Simulator] Meshes are switched off, showing simple blocks. Turn on: Game Settings > Security > Allow Mesh / Image APIs. Reason: " .. tostring(res)) end
			end
		end
		if not part then
			part = Instance.new("Part")
			part.Size = shape.size:Max(Vector3.one * 0.05)
			part.Color = dye(g.layers[1].colors[1] or Color3.new(1, 1, 1))
		else
			part.Color = Color3.new(1, 1, 1)
		end
		local still = g.neon and calm(folder, base or name)
		local wet = still and (string.find(name, "^Water") or name == "VoidFall" or name == "GoldFall") -- water never burns, it is the same in all worlds
		-- the ground is cloth to the light: on smooth plastic the sun left a big white glare
		part.Material = if g.neon and not wet then Enum.Material.Neon elseif g.name ~= "Water" and g.name ~= "Glass" and (folder == "Ground" or matt) then Enum.Material.Fabric else Enum.Material.SmoothPlastic
		if g.neon then part.Color = if wet then sea(g.layers[1].colors[1]) elseif still and name == "LavaFall" then (if part.Size.Y > part.Size.Z then Color3.fromRGB(255, 170, 48) else Color3.fromRGB(255, 140, 30)) elseif still then soft(g.layers[1].colors[1]) else g.layers[1].colors[1] end
		if g.name == "Glass" then part.Transparency = 0.65 end
		if g.name == "Water" then part.Transparency, part.Reflectance = 0, 0.05 end
		part.Name = if g.neon then "Neon" else g.name
		dress(part, g.neon)
		local rest: Instance? = nil
		if part:IsA("MeshPart") then
			local copy = part:Clone()
			copy.Size, copy.CFrame, copy.CastShadow = copy.Size * 0.004, CFrame.new((M.built % 40) * 0.5, -700, 4), false
			copy.Parent = shelf()
			rest = copy
		end
		table.insert(model.items, { part = part, offset = shape.center, limb = g.limb, neon = g.neon, rest = rest })
	end
	model.size, model.center = hi - lo, (lo + hi) / 2
	if mut then model.seat = seatOf(layers, head, lo, hi) end
	if yaw then model.view, model.depth, model.span = CFrame.Angles(M.Tilt, 0, 0) * ((a + b) / 2), (b.Z - a.Z) / 2, math.max(b.X - a.X, b.Y - a.Y) / 2 end
	if folder == "Ground" then model.floor = layers end
	if not poor or M.broken then cache[key] = model end -- a model with a box in it is built again next time
	M.built += 1
	return model
end
function M.get(folder: string, name: string, collide: Enum.CollisionFidelity?, all: boolean?): Model?
	local key = folder .. "/" .. name
	if cache[key] then return cache[key] end
	if busy[key] then
		table.insert(busy[key], coroutine.running())
		return coroutine.yield()
	end
	busy[key] = {}
	local file = string.match(name, "^[^#@]+") :: string
	local function find(): any
		local dir = Assets:FindFirstChild(folder)
		return dir and dir:FindFirstChild(file) or sent[file]
	end
	local src = find()
	if not src and Foes.Home[file] and M.fetch then
		for try = 1, 4 do
			if pcall(M.fetch, file) and sent[file] then break end
			task.wait(0.6 * try)
		end
		src = find()
	end
	-- the player is in the game before everything has arrived: a model that is not here yet comes in a moment. Without this some slots stayed empty
	while not src and not Foes.Home[file] and not game:IsLoaded() do
		task.wait(0.1)
		src = find()
	end
	local model: Model? = nil
	for try = 1, if src then 3 else 0 do
		local ok, res = pcall(make, key, src, folder, name, collide, all)
		if ok then model = res break end
		warn("[mesh] " .. key .. ": " .. tostring(res))
		task.wait(0.5 * try)
	end
	local w = busy[key]
	busy[key] = nil -- whatever happened: nobody waits for ever
	for _, th in w do task.spawn(th, model) end
	return model
end
-- ---------- round things with square studs: a ball and a flat ring. The parts of Roblox cannot carry the picture on a round side
local rounds: { [string]: any } = {}
local function round(key: string, color: Color3, fill: ((Vector3, Vector3, Vector3, Vector3, { Vector2 }, { Vector3 }?) -> ()) -> ()): MeshPart?
	local id = key .. color:ToHex()
	local old = rounds[id]
	if old and old.Parent then return old:Clone() end
	if M.broken then return nil end
	local s: any = { v = {}, n = {}, uv = {}, c = { color }, fv = {}, fn = {}, fu = {}, fc = {} }
	-- one square: its corners in a circle, the picture on them, the directions of the light (nil: flat)
	fill(function(a, b, c, e, uv, normals)
		local flat = (b - a):Cross(c - a).Unit
		local k = #s.v
		for i, p in { a, b, c, e } do s.v[k + i], s.n[k + i], s.uv[k + i] = p, if normals then normals[i] else flat, uv[i] end
		for _, t in { { 1, 2, 3 }, { 1, 3, 4 } } do
			local f = { k + t[1], k + t[2], k + t[3] }
			table.insert(s.fv, f); table.insert(s.fn, f); table.insert(s.fu, f); table.insert(s.fc, { 1, 1, 1 })
		end
	end)
	local ok, part = patient(s, Enum.CollisionFidelity.Box, function(c: Color3): Color3 return c end, true)
	if not ok then warn("[mesh] " .. key .. ": " .. tostring(part)) return nil end
	local img = studImage()
	if img then pcall(function() part.TextureContent = img end) end
	part.Color, part.Material, part.Name = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, key
	dress(part, false)
	local copy = part:Clone() -- keeps the model in use
	copy.CFrame, copy.CastShadow, copy.Parent = CFrame.new(0, -700, 8), false, shelf()
	rounds[id] = copy
	return part
end
-- a cube blown up to a ball, so the studs stay square everywhere. Diameter 1 before it is sized
function M.ball(color: Color3, studs: number): MeshPart?
	local n = studs * 3
	return round("Ball" .. studs, color, function(quad)
		for _, q in { { Vector3.xAxis, Vector3.yAxis }, { -Vector3.xAxis, Vector3.yAxis }, { Vector3.zAxis, Vector3.yAxis }, { -Vector3.zAxis, Vector3.yAxis }, { Vector3.yAxis, Vector3.zAxis }, { -Vector3.yAxis, Vector3.zAxis } } do
			local out, up = q[1], q[2]
			local right = up:Cross(out)
			local function at(i: number, j: number): Vector3 return (out + right * math.tan((i / n - 0.5) * math.pi / 2) + up * math.tan((j / n - 0.5) * math.pi / 2)).Unit end
			for i = 0, n - 1 do
				for j = 0, n - 1 do
					local list, uv, half = {}, {}, {}
					for k, o in { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } } do
						list[k], uv[k] = at(i + o[1], j + o[2]), Vector2.new((i + o[1]) / 3, 1 - (j + o[2]) / 3)
						half[k] = list[k] * 0.5
					end
					quad(half[1], half[2], half[3], half[4], uv, list)
				end
			end
		end
	end)
end
-- a cube with one square stud on every side. The engine does not paint a part that has a picture, so every colour is a mesh of its own;
-- there are only so many of them, later the nearest colour is taken
local cubes: { Color3 } = {}
function M.cube(color: Color3): MeshPart?
	local function step(v: number): number return math.round(v * 24) / 24 end
	local c = Color3.new(step(color.R), step(color.G), step(color.B))
	if not table.find(cubes, c) then
		if #cubes >= 72 then
			local best, far = c, math.huge
			for _, q in cubes do
				local e = math.abs(q.R - c.R) + math.abs(q.G - c.G) + math.abs(q.B - c.B)
				if e < far then best, far = q, e end
			end
			c = best
		else table.insert(cubes, c) end
	end
	return round("Cube", c, function(quad)
		local uv = { Vector2.new(0, 1), Vector2.new(1, 1), Vector2.new(1, 0), Vector2.new(0, 0) }
		for _, q in { { Vector3.xAxis, Vector3.yAxis }, { -Vector3.xAxis, Vector3.yAxis }, { Vector3.zAxis, Vector3.yAxis }, { -Vector3.zAxis, Vector3.yAxis }, { Vector3.yAxis, Vector3.zAxis }, { -Vector3.yAxis, Vector3.zAxis } } do
			local out, up = q[1] * 0.5, q[2] * 0.5
			local right = q[2]:Cross(q[1]) * 0.5
			quad(out - right - up, out + right - up, out + right + up, out - right + up, uv)
		end
	end)
end
-- a round bar along X like the cylinder of the engine, but with studs: tall = how many of them lie one behind the other. Length and thickness 1
function M.rod(color: Color3, tall: number): MeshPart?
	return round("Rod" .. tall, color, function(quad)
		local n, around = 24, 8
		local function at(i: number, r: number, x: number): Vector3 local a = i / n * 2 * math.pi return Vector3.new(x, math.cos(a) * r, math.sin(a) * r) end
		for i = 0, n - 1 do
			local u0, u1 = i / n * around, (i + 1) / n * around
			quad(at(i, 0.5, -0.5), at(i + 1, 0.5, -0.5), at(i + 1, 0.5, 0.5), at(i, 0.5, 0.5), { Vector2.new(u0, tall), Vector2.new(u1, tall), Vector2.new(u1, 0), Vector2.new(u0, 0) })
			for _, s in { -1, 1 } do
				local a, b, c = Vector3.new(s / 2, 0, 0), at(i, 0.5, s / 2), at(i + 1, 0.5, s / 2)
				local function uv(p: Vector3): Vector2 return Vector2.new(p.Z * 4 + 2, p.Y * 4 + 2) end
				if s > 0 then quad(a, b, c, a, { uv(a), uv(b), uv(c), uv(a) }) else quad(a, c, b, a, { uv(a), uv(c), uv(b), uv(a) }) end
			end
		end
	end)
end
-- a flat ring around Y; around: how many studs go round, rows: how many lie side by side
function M.hoop(color: Color3, inner: number, outer: number, high: number, around: number, rows: number): MeshPart?
	local n = math.max(around * 2, 40)
	return round(string.format("Hoop%g_%g_%g_%d", inner, outer, high, around), color, function(quad)
		local h = high / 2
		local function at(i: number, r: number, y: number): Vector3 local a = i / n * 2 * math.pi return Vector3.new(math.cos(a) * r, y, math.sin(a) * r) end
		for i = 0, n - 1 do
			local u0, u1, tall = i / n * around, (i + 1) / n * around, high * around / (math.pi * 2 * outer)
			tall = if tall < 0.5 then 0 else math.max(math.round(tall), 1) -- a thin edge has no studs
			local top = { Vector2.new(u0, 0), Vector2.new(u0, rows), Vector2.new(u1, rows), Vector2.new(u1, 0) }
			quad(at(i, outer, h), at(i, inner, h), at(i + 1, inner, h), at(i + 1, outer, h), top)
			quad(at(i, inner, -h), at(i, outer, -h), at(i + 1, outer, -h), at(i + 1, inner, -h), top)
			local edge = { Vector2.new(u0, tall), Vector2.new(u0, 0), Vector2.new(u1, 0), Vector2.new(u1, tall) }
			quad(at(i, outer, -h), at(i, outer, h), at(i + 1, outer, h), at(i + 1, outer, -h), edge)
			quad(at(i, inner, h), at(i, inner, -h), at(i + 1, inner, -h), at(i + 1, inner, h), edge)
		end
	end)
end
-- a black shell around a model, for its pictures in the windows (never on the map): all faces pushed outwards and turned inside out
type Rim = { part: BasePart, offset: Vector3 }
local rims: { [string]: Rim | false } = {}
local making: { [string]: boolean } = {}
function M.rim(folder: string, name: string, thick: number): Rim?
	local key = folder .. "/" .. name
	while making[key] do task.wait() end
	if rims[key] ~= nil then return rims[key] or nil end
	rims[key] = false -- without mesh rights
	local dir = Assets:FindFirstChild(folder)
	local src = dir and dir:FindFirstChild(name)
	if not src or M.broken then return nil end
	local _, layers = Pack.read((src :: StringValue).Value, function(s) return Http:JSONDecode(s) end)
	local at: { [string]: number }, P: { Vector3 }, N: { Vector3 }, tris = {}, {}, {}, {}
	for _, L in layers do
		if L.name == "Outline" or L.name == "Line" or L.name == "Glass" or L.name == "Water" then continue end
		local own = {}
		for i, v in L.verts do
			local k = string.format("%.2f,%.2f,%.2f", v.X, v.Y, v.Z)
			if not at[k] then
				table.insert(P, v)
				table.insert(N, Vector3.zero)
				at[k] = #P
			end
			own[i] = at[k]
		end
		for t = 1, #L.tris, 3 do
			local a, b, c = own[L.tris[t]], own[L.tris[t + 1]], own[L.tris[t + 2]]
			if a == b or b == c or a == c then continue end
			local n = (P[b] - P[a]):Cross(P[c] - P[a])
			if n.Magnitude < 1e-9 then continue end
			for _, q in { a, b, c } do N[q] += n.Unit end
			table.insert(tris, a); table.insert(tris, c); table.insert(tris, b)
		end
	end
	local lo, hi, pal = Vector3.one * 1e6, Vector3.one * -1e6, table.create(#tris // 3, 1)
	for i, n in N do
		if n.Magnitude > 1e-6 then P[i] += n.Unit * thick end
		lo, hi = lo:Min(P[i]), hi:Max(P[i])
	end
	local shape = Pack.shape({ { name = "Outline", verts = P, tris = tris, pal = pal, colors = { Color3.new() }, lo = lo, size = hi - lo } :: any }, Pack.STUD)
	making[key] = true
	local ok, part = pcall(build, shape, Enum.CollisionFidelity.Box, function(c: Color3): Color3 return c end, true)
	making[key] = nil
	if not ok then return nil end
	part.Name, part.Material, part.Color = "Rim", Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	dress(part, false)
	rims[key] = { part = part, offset = shape.center }
	return rims[key] or nil
end
-- the triangles of a layer around a point; asked again nearby, the same list is used
local function close(L: any, p: Vector3): { number }
	local q = L.close
	if q and math.abs(q.x - p.X) < 18 and math.abs(q.z - p.Z) < 18 then return q.list end
	local V, T, list = L.verts, L.tris, {}
	local x, z = p.X, p.Z
	for t = 1, #T, 3 do
		local a, b, c = V[T[t]], V[T[t + 1]], V[T[t + 2]]
		if math.min(a.X, b.X, c.X) < x + 20 and math.max(a.X, b.X, c.X) > x - 20 and math.min(a.Z, b.Z, c.Z) < z + 20 and math.max(a.Z, b.Z, c.Z) > z - 20 then table.insert(list, t) end
	end
	L.close = { x = x, z = z, list = list }
	return list
end
-- colour of the floor under a point, exactly as it is painted there. p: in the coordinates of the world
function M.floorColor(world: number, p: Vector3): (Color3?, number)
	local best, top = nil :: Color3?, -1e9 -- paths lie a little above the grass: the uppermost layer counts
	local from = "Ground/W" .. world .. "_"
	for key, m in cache do
		if not m.floor or string.sub(key, 1, #from) ~= from then continue end
		local d, h = p - m.center, m.size / 2
		if math.abs(d.X) > h.X + 0.1 or math.abs(d.Z) > h.Z + 0.1 then continue end
		for _, L in m.floor do
			if L.name == "Neon" or L.name == "Water" or L.name == "Outline" or L.name == "Line" then continue end
			if p.X < L.lo.X - 0.1 or p.Z < L.lo.Z - 0.1 or p.X > L.lo.X + L.size.X + 0.1 or p.Z > L.lo.Z + L.size.Z + 0.1 then continue end
			local V, T = L.verts, L.tris
			for _, t in close(L, p) do
				local a, b, c = V[T[t]], V[T[t + 1]], V[T[t + 2]]
				local k = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
				if math.abs(k) < 1e-6 then continue end
				local u = ((b.Z - c.Z) * (p.X - c.X) + (c.X - b.X) * (p.Z - c.Z)) / k
				local v = ((c.Z - a.Z) * (p.X - c.X) + (a.X - c.X) * (p.Z - c.Z)) / k
				if u < -0.001 or v < -0.001 or u + v > 1.001 then continue end
				local y = u * a.Y + v * b.Y + (1 - u - v) * c.Y
				if y > top and math.abs(y - p.Y) < 1.6 then best, top = ground(L.colors[L.pal[(t + 2) // 3]]), y end
			end
		end
	end
	return best, top
end
-- the same for a thing: p in its own coordinates, not higher than p.Y + up. Returns colour, height, is it water, does it glow
local drawn: { [string]: any } = {}
local order: { string } = {}
function M.propColor(name: string, p: Vector3, up: number): (Color3?, number, boolean, boolean)
	local layers = drawn[name]
	if not layers then
		local dir = Assets:FindFirstChild("Props")
		local src = dir and dir:FindFirstChild(name)
		if not src then return nil, -1e9, false, false end
		local _, l = Pack.read((src :: StringValue).Value, function(s) return Http:JSONDecode(s) end)
		layers = l
		drawn[name] = l
		table.insert(order, name)
		if #order > 12 then drawn[table.remove(order, 1) :: string] = nil end
	end
	local best, top, wet, neon = nil :: Color3?, -1e9, false, false
	for _, L in layers do
		if L.name == "Outline" or L.name == "Line" then continue end
		local a, b = L.lo, L.lo + L.size
		if p.X < a.X - 0.01 or p.X > b.X + 0.01 or p.Z < a.Z - 0.01 or p.Z > b.Z + 0.01 or a.Y > p.Y + up then continue end
		local V, T = L.verts, L.tris
		local water = L.name == "Water"
		for _, t in close(L, p) do
			local a, b, c = V[T[t]], V[T[t + 1]], V[T[t + 2]]
			local k = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
			if math.abs(k) < 1e-6 then continue end
			local u = ((b.Z - c.Z) * (p.X - c.X) + (c.X - b.X) * (p.Z - c.Z)) / k
			local v = ((c.Z - a.Z) * (p.X - c.X) + (a.X - c.X) * (p.Z - c.Z)) / k
			if u < -0.001 or v < -0.001 or u + v > 1.001 then continue end
			local y = u * a.Y + v * b.Y + (1 - u - v) * c.Y
			if y > top and y < p.Y + (if water then 3 else up) then
				local q = L.colors[L.pal[(t + 2) // 3]]
				best, top, wet, neon = if L.name == "Neon" then q else lift("Props")(q), y, water, L.name == "Neon"
			end
		end
	end
	return best, top, wet, neon
end
-- a copy of the model that stands still. returns Model and the list of its parts
function M.place(m: Model, cf: CFrame, scale: Vector3, parent: Instance?): { BasePart }
	local out = {}
	for _, it in m.items do
		local p = it.part:Clone()
		p.Size = it.part.Size * scale
		p.CFrame = cf * CFrame.new(it.offset * scale)
		p.Parent = parent
		table.insert(out, p)
	end
	return out
end
return M
