--!strict
-- Living water: flat cartoon waves that swim down the rivers and roll to the banks, running jets, foam, rings and drops of the waterfalls.
-- Everything is a flat mesh (gen/water.py) moved by hand, so it looks the same in every world and needs no uploaded pictures.
local RS = game:GetService("ReplicatedStorage")
local Mesh, Fx, World = require(script.Parent.Mesh), require(script.Parent.Fx), require(script.Parent.World)
local Places = require(script.Parent.Parent.Shared.Places)
local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, floor, clamp, sqrt = math.sin, math.floor, math.clamp, math.sqrt
type Piece = { p: { BasePart }, off: { CFrame }, full: { Vector3 }, s: Vector3, fade: number }
type Wave = { q: Piece, kind: string, seed: number, life: number, turn: number, at: { number }? }
type Fall = { cf: CFrame, w: number, h: number, z: number, low: boolean, edge: boolean, on: boolean, tick: number?, jets: { Piece }, puffs: { Piece }, rings: { Piece }, drops: { Piece } }
local folder: Folder? = nil
local waves: { Wave }, falls: { Fall } = {}, {}
local spots: any = nil
local near: { [string]: { { number } } } = { flow = {}, shore = {} }
local seen = V(1e6, 0, 0)
local neon: Color3? = nil
local world = 0

local function dice(a: number, b: number): number return sin(a * 12.9898 + b * 78.233) * 43758.5453 % 1 end
local function ease(x: number): number x = clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function ends(k: number, a: number): number return ease(k / a) * ease((1 - k) / a) end -- grows at the start, shrinks at the end
local function piece(name: string, tint: Color3?): Piece?
	local m = Mesh.get("Props", name)
	if not m then return nil end
	local parts = Mesh.place(m, CF(0, -500, 0), Vector3.one, folder :: any)
	local q: Piece = { p = parts, off = {}, full = {}, s = Vector3.one, fade = 0 }
	for i, p in parts do
		p.CastShadow, p.CanCollide, p.CanQuery = false, false, false
		q.full[i], q.off[i] = m.items[i].part.Size, CF(m.items[i].offset)
		if tint then p.Color = tint end
		end
	return q
end
local function put(q: Piece, cf: CFrame, s: Vector3, parts: { BasePart }, frames: { CFrame })
	local new = (q.s - s).Magnitude > 0.012
	if new then q.s = s end
	for i, p in q.p do
		if new then p.Size = (q.full[i] * s):Max(V(0.05, 0.05, 0.05)) end
		table.insert(parts, p)
		table.insert(frames, cf * CF(q.off[i].Position * s))
	end
end
local function fade(q: Piece, x: number)
	x = floor(x * 16 + 0.5) / 16
	if q.fade ~= x then
		q.fade = x
		for _, p in q.p do p.Transparency = x end
	end
end
local function many(n: number, name: string, tint: Color3?): { Piece }
	local out = {}
	for _ = 1, n do local q = piece(name, tint) if q then table.insert(out, q) end end
	return out
end

function M.clear()
	if folder then folder:Destroy() end
	folder, waves, falls, spots, seen = nil, {}, {}, nil, V(1e6, 0, 0)
end
-- called when a world is built
function M.set(w: number)
	M.clear()
	world = w
	local F = Instance.new("Folder")
	F.Name = "Water"
	F.Parent = World.folder
	folder = F
	local all = require(RS:WaitForChild("Data"):WaitForChild("Waves") :: ModuleScript) :: any
	spots = all[tostring(w)]
	neon = World.river.foam
	if spots then
		local k = if Fx.low then 0.35 else 1
		for _, x in { { "WaterFlow", "flow", 32, 5 }, { "WaterArc", "flow", 24, 4.2 }, { "WaterShore", "shore", 30, 3.6 } } :: { any } do
			for i, q in many(math.ceil(x[3] * k), x[1], neon) do
				if World.id ~= w then return end
				table.insert(waves, { q = q, kind = x[2], seed = i * 1.37 + x[3], life = x[4] * (0.85 + 0.3 * dice(i, 3)), turn = -1, at = nil })
			end
		end
	end
	neon = nil
	for _, f in World.falls do
		table.insert(falls, { cf = f.cf, w = 22 * f.sc.X, h = 30 * f.sc.Y, z = f.sc.Z, low = f.cf.Position.Y - Places.Offset[w].Y < 2, edge = f.edge == true, on = false, jets = {}, puffs = {}, rings = {}, drops = {} })
	end
end

-- the face of a waterfall: height (0..1) -> how far the water stands in front of the rock
local function face(y: number): number return if y > 0.6 then 2.35 - 1.65 * (y - 0.6) / 0.4 else 3.1 - 0.75 * y / 0.6 end
local function stepFall(f: Fall, n: number, t: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	local cf, h = f.cf, f.h
	-- jets: every column has three of them, one after the other, they get faster on the way down
	local time = 0.55 + sqrt(h) * 0.13
	local cols = #f.jets / 3
	local len = clamp(h * 0.55, 6, 34)
	for i, q in f.jets do
		local c = (i - 1) // 3
		local x = t / time + dice(c, n) + (i % 3) / 3
		local turn, k = floor(x), x % 1
		local y = 1 - 0.35 * k - 0.65 * k * k
		local grow = ends(k, 0.16)
		local half = len / h * 0.5 * grow
		y = clamp(y, half * 0.6, 1 - half)
		local at = (c + 0.5 + 0.7 * (dice(i, turn) - 0.5)) / cols * f.w - f.w / 2
		local z = face(y) * f.z
		local lean = math.atan((face(math.max(y - 0.05, 0)) - face(math.min(y + 0.05, 1))) * f.z / (0.1 * h))
		local wide = clamp(f.w / cols * 0.62, 1.1, 2.6) * (0.7 + 0.6 * dice(i, turn + 9))
		put(q, cf * CF(at, y * h, z) * A(-lean, 0, 0), V(wide * (0.4 + 0.6 * grow), len / 8 * (0.35 + 0.65 * grow), 1), parts, frames)
	end
	-- foam jumps where the water lands
	local base = if f.low then 0 else 0.5
	for i, q in f.puffs do
		local x = t * (0.9 + 0.3 * dice(i, n)) + dice(i, 5)
		local k = x % 1
		local s = 2.2 + 1.5 * dice(i, floor(x))
		local grow = sin(k * math.pi)
		local at = (cf * CF(((i - 0.5) / #f.puffs - 0.5) * f.w * 1.04 + (dice(i, floor(x) + 2) - 0.5) * 3, base + 0.6 + 1.5 * k, 3.9 * f.z + 0.5 * (i % 3))).Position
		put(q, CF(at) * A(0, math.atan2(eye.X - at.X, eye.Z - at.Z), 0.3 * sin(i + t)), V(1, 1, 1) * s * (0.25 + 0.75 * grow), parts, frames)
	end
	for i, q in f.rings do
		local x = t * 0.62 + i / #f.rings
		local turn, k = floor(x), x % 1
		local out = 1 - (1 - k) ^ 2
		fade(q, 0.1 + 0.9 * k * k)
		local s = 1.5 + 6.5 * out
		put(q, cf * CF((dice(i, turn) - 0.5) * f.w * 0.85, if f.low then 0.42 else 0.8, 4.6 * f.z + 5 * dice(i, turn + 4)), V(s, 1, s), parts, frames)
	end
	for i, q in f.drops do
		local x = t * (1.05 + 0.4 * dice(i, 1)) + dice(i, 8)
		local turn, k = floor(x), x % 1
		local up, out = 7 + 6 * dice(i, turn), 3 + 7 * dice(i, turn + 3)
		local at = (cf * CF((dice(i, turn + 6) - 0.5) * f.w + (dice(i, turn + 7) - 0.5) * 7 * k, base + up * 4 * k * (1 - k), 4 * f.z + out * k)).Position
		put(q, CF(at) * A(0, math.atan2(eye.X - at.X, eye.Z - at.Z), if k > 0.5 then 0 else math.pi), V(1, 1, 1) * (0.9 + 0.8 * dice(i, turn + 5)) * ends(k, 0.2), parts, frames)
	end
end
local FAR = CF(0, -600, 0) -- not deeper: the engine deletes what falls too far
function M.step(t: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	if not folder or World.id ~= world then return end
	local O = Places.Offset[world]
	if spots and World.sea then
		if (V(eye.X, 0, eye.Z) - seen).Magnitude > 22 then -- the places around the camera
			seen = V(eye.X, 0, eye.Z)
			for kind, all in spots do
				local out = {}
				for _, s in all do
					local x, z = O.X + s[1] - eye.X, O.Z + s[2] - eye.Z
					if x * x + z * z < 15000 then table.insert(out, s) end
				end
				near[kind] = out
			end
		end
		for _, w in waves do
			local x = t / w.life + w.seed
			local turn, k = floor(x), x % 1
			if turn ~= w.turn then
				w.turn = turn
				local list = near[w.kind]
				w.at = if #list > 0 then list[floor(dice(w.seed, turn % 997) * #list) + 1] else nil
				if not w.at then put(w.q, FAR, w.q.s, parts, frames) end
			end
			local s = w.at
			if s then
				local base = CF(O.X + s[1], World.sea, O.Z + s[2]) * A(0, math.rad(s[3]), 0)
				if w.kind == "flow" then
					local g = ends(k, 0.28)
					put(w.q, base * CF(0.5 * sin(t * 1.3 + w.seed), 0.16, (k - 0.5) * 17) * A(0, math.pi + 0.09 * sin(t * 2 + w.seed), 0), V(g, 1, 0.3 + 0.7 * g), parts, frames)
				else -- rolls to the bank, gets thin and slides back a little
					local far = if k < 0.7 then 9 - 6 * ease(k / 0.7) else 3 + 1.6 * ease((k - 0.7) / 0.3)
					put(w.q, base * CF(0, 0.68, -far), V(ends(k, 0.25), 1, 0.35 + 0.9 * sin(k * math.pi)), parts, frames)
				end
			end
		end
	end
	for n, f in falls do
		local on = (f.cf.Position - eye).Magnitude < (if Fx.low then 110 else 230)
		if on and #f.jets == 0 then
			local k = if Fx.low then 0.5 else 1
			neon = World.river.foam
			f.jets = many(clamp(math.ceil(f.w / 3.2 * k), 3, 24) * 3, "WaterJet", neon)
			f.puffs = if f.edge then {} else many(math.ceil(clamp(f.w / 5, 4, 16) * k), "WaterPuff", neon)
			f.rings = if f.edge then {} else many(math.ceil(clamp(f.w / 12, 3, 7) * k), "WaterRing", neon)
			for i, q in f.jets do
				if (i - 1) // 3 % 2 == 1 then for _, p in q.p do p.Color = p.Color:Lerp(World.river.color, 0.42) end end -- every second stream is deeper
			end
			f.drops = many(math.ceil(clamp(f.w / 5, 6, 14) * k), "WaterDrop", neon)
			neon = nil
		end
		if on then
			f.tick = (f.tick or n) + 1 -- a far one gets every second frame
			if f.tick % 2 == 0 or (f.cf.Position - eye).Magnitude < 110 then stepFall(f, n, t, eye, parts, frames) end
		elseif f.on then
			for _, list in { f.jets, f.puffs, f.rings, f.drops } do for _, q in list do put(q, FAR, q.s, parts, frames) end end
		end
		f.on = on
	end
end
return M
