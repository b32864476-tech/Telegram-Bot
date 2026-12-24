--!strict
-- A flat map of everything solid. Pets are moved by script and do not feel the physics, so they ask here and walk around things.
local M = {}
export type Item = { x: number, z: number, u: Vector2, hx: number, hz: number, lo: number, hi: number, owner: any? }
local CELL = 14
local grid: { [number]: { Item } } = {}
M.count = 0
local function key(x: number, z: number): number return (x // CELL) * 65536 + z // CELL end
local moving: { [any]: { q: Item, cells: { number } } } = {} -- things with an owner that may walk away
-- everything the camera must not look into: boxes in space, on a coarser map
type Wall = { cf: CFrame, half: Vector3, big: boolean }
local WIDE, SKIN = 28, 0.7 -- cell, studs between the camera and a wall
local walls: { [number]: { Wall } } = {}
function M.clear()
	grid, moving, walls = {}, {}, {}
	M.count = 0
end
-- big: hides the player when the camera stands behind it, so the camera stays in front of it (everything but thin poles)
function M.wall(cf: CFrame, size: Vector3, big: boolean)
	local h = size / 2 + Vector3.one * SKIN
	local ex = math.abs(cf.XVector.X) * h.X + math.abs(cf.YVector.X) * h.Y + math.abs(cf.ZVector.X) * h.Z
	local ez = math.abs(cf.XVector.Z) * h.X + math.abs(cf.YVector.Z) * h.Y + math.abs(cf.ZVector.Z) * h.Z
	local q = { cf = cf, half = h, big = big }
	local p = cf.Position
	for i = (p.X - ex) // WIDE, (p.X + ex) // WIDE do
		for j = (p.Z - ez) // WIDE, (p.Z + ez) // WIDE do
			local k = i * 65536 + j
			local c = walls[k]
			if not c then c = {}; walls[k] = c end
			table.insert(c, q)
		end
	end
end
local function cross(o: number, d: number, h: number, a: number, b: number): (number, number)
	if math.abs(d) < 1e-6 then return if math.abs(o) > h then math.huge else a, b end
	local s, t = (-h - o) / d, (h - o) / d
	return math.max(a, math.min(s, t)), math.min(b, math.max(s, t))
end
-- how far the camera can stand from `from` in the direction `dir`, at most `far`, without being inside something
function M.sight(from: Vector3, dir: Vector3, far: number): number
	local near: { [Wall]: boolean } = {}
	local spans: { { number } } = {}
	for i = 0, math.ceil(far / 9) do
		local p = from + dir * math.min(i * 9, far)
		for _, q in walls[(p.X // WIDE) * 65536 + p.Z // WIDE] or {} do
			if near[q] then continue end
			near[q] = true
			local o, d = q.cf:PointToObjectSpace(from), q.cf:VectorToObjectSpace(dir)
			local a, b = cross(o.X, d.X, q.half.X, -math.huge, math.huge)
			a, b = cross(o.Y, d.Y, q.half.Y, a, b)
			a, b = cross(o.Z, d.Z, q.half.Z, a, b)
			if a < b and a > 0.2 and a < far then table.insert(spans, { a, if q.big then math.huge else b }) end
		end
	end
	table.sort(spans, function(x, y) return x[1] > y[1] end)
	for _, s in spans do -- from the far end: out of one thing the camera may come into the next one
		if far > s[1] and far < s[2] then far = s[1] end
	end
	for _, s in spans do if far > s[1] and far < s[2] then far = s[1] end end
	return far
end
local function put(q: Item)
	M.count += 1
	local cells = {}
	if q.owner then moving[q.owner] = { q = q, cells = cells } end
	local ex = math.abs(q.u.X) * q.hx + math.abs(q.u.Y) * q.hz + 5
	local ez = math.abs(q.u.Y) * q.hx + math.abs(q.u.X) * q.hz + 5
	for i = (q.x - ex) // CELL, (q.x + ex) // CELL do
		for j = (q.z - ez) // CELL, (q.z + ez) // CELL do
			local k = i * 65536 + j
			local c = grid[k]
			if not c then c = {}; grid[k] = c end
			table.insert(c, q)
			if q.owner then table.insert(cells, k) end
		end
	end
end
-- the thing of this owner stands somewhere else now
function M.move(owner: any, x: number, z: number)
	local w = moving[owner]
	if not w then return end
	local q = w.q
	local same = q.x // 3 == x // 3 and q.z // 3 == z // 3
	q.x, q.z = x, z
	if same then return end -- the cells reach 5 studs further than the thing
	for _, k in w.cells do
		local c = grid[k]
		local i = c and table.find(c, q)
		if i then table.remove(c, i) end
	end
	M.count -= 1
	put(q)
end
-- base: height of the ground there. What is lower than a step or hangs over the heads is no obstacle
function M.add(cf: CFrame, size: Vector3, base: number, owner: any?)
	local a, b, c = cf.XVector * size.X / 2, cf.YVector * size.Y / 2, cf.ZVector * size.Z / 2
	local h = math.abs(a.Y) + math.abs(b.Y) + math.abs(c.Y)
	local lo, hi = cf.Position.Y - h, cf.Position.Y + h
	if hi < base + 1.5 or lo > base + 5 then return end
	local best = Vector2.xAxis
	local len = 0
	for _, v in { cf.XVector, cf.YVector, cf.ZVector } do
		local f = Vector2.new(v.X, v.Z)
		if f.Magnitude > len + 0.01 then best, len = f.Unit, f.Magnitude end
	end
	local hx, hz = 0, 0
	for _, v in { a, b, c } do
		hx += math.abs(v.X * best.X + v.Z * best.Y)
		hz += math.abs(-v.X * best.Y + v.Z * best.X)
	end
	put({ x = cf.Position.X, z = cf.Position.Z, u = best, hx = hx, hz = hz, lo = lo, hi = hi, owner = owner })
end
-- a body with the radius r at p that wants to go to goal. returns the way out of everything it touches and the direction of the touched side
-- side: remembers on which side the body goes around (1 or -1)
function M.push(p: Vector3, r: number, height: number, goal: Vector3, side: number, skip: any?): (Vector3, Vector3?, number)
	local c = grid[key(p.X, p.Z)]
	if not c then return Vector3.zero, nil, side end
	local out, touch, deep = Vector3.zero, nil :: Vector3?, 0
	for _, q in c do
		if q.hi < p.Y + 1.4 or q.lo > p.Y + height then continue end
		local o = q.owner
		if o and (not o.alive or o == skip) then continue end
		local dx, dz = p.X + out.X - q.x, p.Z + out.Z - q.z
		local x, z = dx * q.u.X + dz * q.u.Y, -dx * q.u.Y + dz * q.u.X
		local ax, az = math.abs(x) - q.hx, math.abs(z) - q.hz
		if ax >= r or az >= r then continue end
		local nx, nz, d = 0, 0, 0
		if ax <= 0 and az <= 0 then -- inside: out through the nearest wall
			if ax > az then nx, d = if x < 0 then -1 else 1, r - ax else nz, d = if z < 0 then -1 else 1, r - az end
		else
			local cx, cz = math.max(ax, 0) * (if x < 0 then -1 else 1), math.max(az, 0) * (if z < 0 then -1 else 1)
			local m = math.sqrt(cx * cx + cz * cz)
			if m >= r then continue end
			nx, nz, d = cx / m, cz / m, r - m
		end
		local n = Vector3.new(nx * q.u.X - nz * q.u.Y, 0, nx * q.u.Y + nz * q.u.X)
		out += n * d
		if d > deep then touch, deep = n, d end
	end
	if touch then
		local t = Vector3.new(-touch.Z, 0, touch.X)
		local way = Vector3.new(goal.X - p.X, 0, goal.Z - p.Z)
		if way.Magnitude > 0.1 then
			local k = way.Unit:Dot(t)
			if math.abs(k) > 0.45 then side = math.sign(k) end
		end
		return out, touch, side
	end
	return out, nil, side
end
-- does a body with the radius r touch something solid here
function M.inside(p: Vector3, r: number, height: number, skip: any?): boolean
	for _, q in grid[key(p.X, p.Z)] or {} do
		if q.hi < p.Y + 1.4 or q.lo > p.Y + height then continue end
		local o = q.owner
		if o and (not o.alive or o == skip) then continue end
		local dx, dz = p.X - q.x, p.Z - q.z
		if math.abs(dx * q.u.X + dz * q.u.Y) < q.hx + r and math.abs(-dx * q.u.Y + dz * q.u.X) < q.hz + r then return true end
	end
	return false
end
-- how many solid things stand between two points (for cameras)
function M.between(a: Vector3, b: Vector3, skip: any?): number
	local n, last = 0, nil :: Item?
	local steps = math.ceil((b - a).Magnitude / 3)
	for i = 1, steps do
		local p = a:Lerp(b, i / steps)
		for _, q in grid[key(p.X, p.Z)] or {} do
			if q ~= last and q.owner ~= skip and p.Y > q.lo and p.Y < q.hi + 6 then
				local dx, dz = p.X - q.x, p.Z - q.z
				if math.abs(dx * q.u.X + dz * q.u.Y) < q.hx + 2 and math.abs(-dx * q.u.Y + dz * q.u.X) < q.hz + 2 then n += 1; last = q end
			end
		end
	end
	return n
end
return M
