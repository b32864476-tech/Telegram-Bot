--!strict
--!native
-- Reader of the packed models (see gen/pack.py). Pure code, tested outside Studio.
-- file = base64( u32 header length, json header, layers ); layer = vertices u16x3, palette u8x3, triangles u16x3, palette index u8
export type Layer = { name: string, limb: string?, verts: { Vector3 }, colors: { Color3 }, tris: { number }, pal: { number }, lo: Vector3, size: Vector3 }
local M = {}
M.STUD = 0.4 -- size of one stud on pets and icons, in model units
local code = table.create(256, 0)
for i = 1, 64 do code[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i) + 1] = i - 1 end
function M.base64(s: string): buffer
	local n = #s
	local out = n // 4 * 3
	if string.sub(s, -2) == "==" then out -= 2 elseif string.sub(s, -1) == "=" then out -= 1 end
	local src, b, o = buffer.fromstring(s), buffer.create(out + 3), 0
	for i = 0, n - 4, 4 do
		local v = code[buffer.readu8(src, i) + 1] * 262144 + code[buffer.readu8(src, i + 1) + 1] * 4096 + code[buffer.readu8(src, i + 2) + 1] * 64 + code[buffer.readu8(src, i + 3) + 1]
		buffer.writeu8(b, o, v // 65536); buffer.writeu8(b, o + 1, v // 256 % 256); buffer.writeu8(b, o + 2, v % 256)
		o += 3
	end
	return b
end
-- json: function(string) -> any
function M.read(text: string, json: (string) -> any): (any, { Layer })
	local b = M.base64(text)
	local h = buffer.readu32(b, 0)
	local head = json(buffer.readstring(b, 4, h))
	local o, out = 4 + h, {}
	for _, x in head.l or head do
		local L: Layer = { name = x.n, verts = table.create(x.v), colors = table.create(x.c), tris = table.create(x.t * 3), pal = table.create(x.t), lo = Vector3.new(x.lo[1], x.lo[2], x.lo[3]), size = Vector3.new(x.sz[1], x.sz[2], x.sz[3]) }
		local at = string.find(x.n, "@", 1, true)
		if at then L.name, L.limb = string.sub(x.n, 1, at - 1), string.sub(x.n, at + 1) end
		local sx, sy, sz = x.sz[1] / 65535, x.sz[2] / 65535, x.sz[3] / 65535
		for i = 1, x.v do
			L.verts[i] = Vector3.new(buffer.readu16(b, o) * sx + x.lo[1], buffer.readu16(b, o + 2) * sy + x.lo[2], buffer.readu16(b, o + 4) * sz + x.lo[3])
			o += 6
		end
		for i = 1, x.c do
			L.colors[i] = Color3.fromRGB(buffer.readu8(b, o), buffer.readu8(b, o + 1), buffer.readu8(b, o + 2))
			o += 3
		end
		for i = 1, x.t * 3 do
			L.tris[i] = buffer.readu16(b, o) + 1
			o += 2
		end
		for i = 1, x.t do
			L.pal[i] = buffer.readu8(b, o) + 1
			o += 1
		end
		table.insert(out, L)
	end
	return head, out
end
export type Shape = { v: { Vector3 }, n: { Vector3 }, uv: { Vector2 }, c: { Color3 }, fv: { { number } }, fn: { { number } }, fu: { { number } }, fc: { { number } }, center: Vector3, size: Vector3 }
-- Small loose pieces (a lock of fur, a scale, a feather, a gem, a claw) are smaller than one field of the common grid of studs and got
-- only a line of it. Each of them has a grid of its own: along the piece, with whole studs in the middle of its width.
-- -> for every vertex of such a piece its place in the picture
local function own(L: Layer, stud: number): { [number]: Vector2 }
	local up = table.create(#L.verts, 0)
	for i = 1, #L.verts do up[i] = i end
	local function root(i: number): number
		while up[i] ~= i do up[i] = up[up[i]]; i = up[i] end
		return i
	end
	for t = 1, #L.tris, 3 do
		local a = root(L.tris[t])
		up[root(L.tris[t + 1])] = a
		up[root(L.tris[t + 2])] = a
	end
	local count: { [number]: number }, wide: { [number]: Vector3 }, big: { [number]: number } = {}, {}, {}
	for t = 1, #L.tris, 3 do
		local r = root(L.tris[t])
		count[r] = (count[r] or 0) + 1
		local a = L.verts[L.tris[t]]
		local n = (L.verts[L.tris[t + 1]] - a):Cross(L.verts[L.tris[t + 2]] - a)
		if n.Magnitude > (big[r] or 0) then big[r], wide[r] = n.Magnitude, n end
	end
	local list: { [number]: { number } } = {}
	for i = 1, #L.verts do
		local r = root(i)
		if (count[r] or 99) > 40 or not wide[r] then continue end
		if not list[r] then list[r] = {} end
		table.insert(list[r], i)
	end
	local out: { [number]: Vector2 } = {}
	for r, ids in list do
		local mid = Vector3.zero
		for _, i in ids do mid += L.verts[i] end
		mid /= #ids
		local n = wide[r].Unit
		local far, along = 0, Vector3.zero
		for _, i in ids do
			local d = L.verts[i] - mid
			d -= n * d:Dot(n)
			if d.Magnitude > far then far, along = d.Magnitude, d end
		end
		if far < 1e-4 or far > stud * 2.6 then continue end -- the large ones keep the common grid
		along = along.Unit
		local side = n:Cross(along)
		local a0, a1, s0, s1 = 1e6, -1e6, 1e6, -1e6
		for _, i in ids do
			local d = L.verts[i] - mid
			local a, s = d:Dot(along), d:Dot(side)
			a0, a1, s0, s1 = math.min(a0, a), math.max(a1, a), math.min(s0, s), math.max(s1, s)
		end
		local w, h = math.max(s1 - s0, 1e-3), math.max(a1 - a0, 1e-3)
		local m = math.max(1, math.round(w / stud))
		local cell = if m == 1 then w * 1.12 else w / m -- one stud nearly as wide as the piece
		-- a lock lies under the one above it, so its stud stands a little nearer to the tip; along points there
		local ms, a2 = if m % 2 == 1 then 0.5 else 0, (a0 + a1) / 2 + (if h > w * 1.5 then h * 0.06 else 0)
		for _, i in ids do
			local d = L.verts[i] - mid
			out[i] = Vector2.new((d:Dot(side) - (s0 + s1) / 2) / cell + ms, (d:Dot(along) - a2) / cell + 0.5)
		end
	end
	return out
end
-- several layers -> one mesh centred on its box, ready for EditableMesh. plain and smooth layers get no studs, smooth ones get soft shading
function M.shape(layers: { Layer }, stud: number, each: boolean?): Shape
	local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
	for _, L in layers do lo, hi = lo:Min(L.lo), hi:Max(L.lo + L.size) end
	-- a perfectly flat piece has zero height and its light breaks (black ground): a tiny hidden triangle below gives it a body
	local flatY = hi.Y - lo.Y < 0.05
	if flatY then lo -= Vector3.yAxis end
	local center = (lo + hi) / 2
	local S: Shape = { v = {}, n = {}, uv = { Vector2.new(0.02, 0.02) }, c = {}, fv = {}, fn = {}, fu = {}, fc = {}, center = center, size = hi - lo }
	for _, L in layers do
		local base, cbase = #S.v, #S.c
		for i, p in L.verts do S.v[base + i] = p - center end
		for i, c in L.colors do S.c[cbase + i] = c end
		local plain = L.name == "Plain" or L.name == "Smooth" or L.name == "Outline" or L.name == "Neon" or L.name == "Line"
		local soft: { number }? = nil
		if L.name == "Smooth" then
			-- soft shading that keeps real corners: a corner averages only the faces around it that lean less than 40 degrees
			local faces: { Vector3 }, around: { { number } } = {}, {}
			for t = 1, #L.tris, 3 do
				local i, j, k = L.tris[t], L.tris[t + 1], L.tris[t + 2]
				table.insert(faces, (L.verts[j] - L.verts[i]):Cross(L.verts[k] - L.verts[i]))
				for q = t, t + 2 do
					local v = L.tris[q]
					around[v] = around[v] or {}
					table.insert(around[v], #faces)
				end
			end
			soft = table.create(#L.tris, 1)
			for q, v in L.tris do
				local own = faces[(q + 2) // 3]
				local sum = own
				for _, f in around[v] do
					local n = faces[f]
					if n ~= own and n:Dot(own) > 0.76 * n.Magnitude * own.Magnitude then sum += n end
				end
				table.insert(S.n, if sum.Magnitude > 1e-9 then sum.Unit else Vector3.yAxis);
				(soft :: any)[q] = #S.n
			end
		end
		local mine = if each and not plain then own(L, stud) else {}
		local seen: { [number]: number } = {}
		local flat: { [string]: number } = {}
		for t = 1, #L.tris, 3 do
			local i, j, k = L.tris[t], L.tris[t + 1], L.tris[t + 2]
			local n = (L.verts[j] - L.verts[i]):Cross(L.verts[k] - L.verts[i])
			n = if n.Magnitude > 1e-9 then n.Unit else Vector3.yAxis
			table.insert(S.fv, { base + i, base + j, base + k })
			if soft then
				local s = soft :: any
				table.insert(S.fn, { s[t], s[t + 1], s[t + 2] })
			else
				local key = string.format("%.2f,%.2f,%.2f", n.X, n.Y, n.Z)
				local id = flat[key]
				if not id then
					table.insert(S.n, n)
					id = #S.n
					flat[key] = id
				end
				table.insert(S.fn, { id, id, id })
			end
			local c = cbase + L.pal[(t + 2) // 3]
			table.insert(S.fc, { c, c, c })
			if plain then
				table.insert(S.fu, { 1, 1, 1 })
			else
				local ax, ay, az = math.abs(n.X), math.abs(n.Y), math.abs(n.Z)
				local axis = if ax >= ay and ax >= az then 0 elseif ay >= az then 1 else 2
				local f = {}
				for q, vi in { i, j, k } do
					local at = mine[vi]
					local key = if at then -vi else vi * 3 + axis
					local id = seen[key]
					if not id then
						local p = L.verts[vi]
						table.insert(S.uv, if at then at else (if axis == 0 then Vector2.new(p.Z, p.Y) elseif axis == 1 then Vector2.new(p.X, p.Z) else Vector2.new(p.X, p.Y)) / stud)
						id = #S.uv
						seen[key] = id
					end
					f[q] = id
				end
				table.insert(S.fu, f)
			end
		end
	end
	if flatY then
		local p, k = layers[1].verts[1] - center, #S.v
		local low = Vector3.new(p.X, lo.Y - center.Y, p.Z)
		S.v[k + 1], S.v[k + 2], S.v[k + 3] = low, low + Vector3.new(0.05, 0, 0), low + Vector3.new(0, 0, 0.05)
		table.insert(S.n, -Vector3.yAxis)
		table.insert(S.fv, { k + 1, k + 2, k + 3 }); table.insert(S.fn, { #S.n, #S.n, #S.n }); table.insert(S.fu, { 1, 1, 1 }); table.insert(S.fc, { 1, 1, 1 })
	end
	return S
end
return M
