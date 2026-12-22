--!strict
-- What is under a point: how high it is there and exactly how it looks. Everything that breaks out of the ground (trips, landings, bosses) asks here,
-- so a plate has the colour of the very field it lies on, whatever it is: checkered plaza, grass, path, bridge, steps of a shop, snow, lava rock.
local Mesh, World = require(script.Parent.Mesh), require(script.Parent.World)
local Places = require(script.Parent.Parent.Shared.Places)
local M = {}
export type Look = { y: number, color: Color3, kind: string, clear: number, neon: boolean } -- kind: "ground", "thing", "water"
local V = Vector3.new
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local DARK, THING = 0.874, 0.95 -- the pieces carry the light field of the floor picture; the dark field and the picture of the things are darker

-- what stands around a place: collected once, used for all questions nearby
local around: any = { at = V(1e9, 0, 0), n = 0, solids = {}, placed = {} }
local function region(p: Vector3): any
	local a = around
	if math.abs(a.at.X - p.X) < 26 and math.abs(a.at.Z - p.Z) < 26 and a.n == #World.solids + #World.placed and a.world == World.folder then return a end
	a = { at = p, n = #World.solids + #World.placed, world = World.folder, solids = {}, placed = {} }
	for _, q in World.solids do
		local s, at = q.Size, q.Position
		local far = (s.X + s.Y + s.Z) / 2 + 28
		if q.CanQuery or not q.CanCollide or q.ClassName == "WedgePart" or math.abs(at.X - p.X) > far or math.abs(at.Z - p.Z) > far then continue end
		table.insert(a.solids, q)
	end
	for _, q in World.placed do
		local s, c = q.m.size * q.sc, q.m.center * q.sc
		local far = (s.X + s.Z) / 2 + math.abs(c.X) + math.abs(c.Z) + 30
		if math.abs(q.cf.X - p.X) < far and math.abs(q.cf.Z - p.Z) < far then table.insert(a.placed, q) end
	end
	around = a
	return a
end
-- the highest top at p that is not higher than y + 1.6 and not deeper than y - reach. nil: nothing there, or p is inside a wall
function M.height(p: Vector3, y: number, reach: number?): (number?, BasePart?)
	local w = workspace:FindFirstChild("World")
	if not w then return nil, nil end
	local up, down = y + 1.6, y - (reach or 2)
	ray.FilterDescendantsInstances = { w }
	local r = workspace:Raycast(V(p.X, up, p.Z), V(0, down - up, 0), ray)
	local best: number?, under: BasePart? = if r then r.Position.Y else nil, if r then r.Instance else nil
	-- the bodies of the things do not answer rays, they are asked one by one
	for _, q in region(p).solids do
		if not q.Parent then continue end
		local s = q.Size
		local far = (s.X + s.Y + s.Z) / 2
		local at = q.Position
		if math.abs(at.X - p.X) > far or math.abs(at.Z - p.Z) > far then continue end
		-- the upright line through p against the turned box
		local cf = q.CFrame
		local o = cf:PointToObjectSpace(V(p.X, y, p.Z))
		local d = cf:VectorToObjectSpace(Vector3.yAxis)
		local a, b = -1e9, 1e9
		for _, k in { { o.X, d.X, s.X / 2 }, { o.Y, d.Y, s.Y / 2 }, { o.Z, d.Z, s.Z / 2 } } do
			if math.abs(k[2]) < 1e-5 then
				if math.abs(k[1]) > k[3] then a = 1e9 end
			else
				local t0, t1 = (-k[3] - k[1]) / k[2], (k[3] - k[1]) / k[2]
				a, b = math.max(a, math.min(t0, t1)), math.min(b, math.max(t0, t1))
			end
		end
		if a >= b then continue end
		if (q :: any).Shape == Enum.PartType.Cylinder and math.abs(d.X) > 0.9 and o.Y * o.Y + o.Z * o.Z > (s.Y / 2) ^ 2 then continue end -- a standing cylinder is round
		if y + a < up + 1 and y + b > up then return nil, q end -- a wall
		if b + y <= up and b + y >= down and (not best or b + y > best) then best, under = b + y, q end
	end
	return best, under
end
-- colour of a thing at p, near the height y; also tells whether water lies there (a fountain)
local function thing(p: Vector3, y: number): (Color3?, number, boolean, boolean)
	local color, top, wet, neon = nil :: Color3?, -1e9, false, false
	for _, q in region(p).placed do
		local s = q.m.size * q.sc
		local far = (s.X + s.Z) / 2 + 2
		if math.abs(q.cf.X - p.X) > far + math.abs(q.m.center.X * q.sc.X) or math.abs(q.cf.Z - p.Z) > far + math.abs(q.m.center.Z * q.sc.Z) then continue end
		local o = q.cf:PointToObjectSpace(V(p.X, y, p.Z)) / q.sc
		local d = o - q.m.center
		local h = q.m.size / 2
		if math.abs(d.X) > h.X + 0.05 or math.abs(d.Z) > h.Z + 0.05 or d.Y > h.Y + 2 or d.Y < -h.Y - 1 then continue end
		local c, t, w, n = Mesh.propColor(q.name, o, 0.9 / q.sc.Y)
		if c and y + (t - o.Y) * q.sc.Y > top then
			local k = c :: Color3
			color, top, wet, neon = c, y + (t - o.Y) * q.sc.Y, w or q.name == "Fountain" and k.B > k.R * 2 and k.B > k.G * 1.05, n -- the water of the fountain is painted
			if q.tone and not n then color = Color3.new((c :: Color3).R * q.tone.R, (c :: Color3).G * q.tone.G, (c :: Color3).B * q.tone.B) end
		end
	end
	return color, top, wet, neon
end
local function dim(c: Color3, k: number): Color3 return Color3.new(c.R * k, c.G * k, c.B * k) end
-- nil: nothing to stand on
function M.at(p: Vector3, y: number, reach: number?): Look?
	local h, under = M.height(p, y, reach)
	local river = World.river
	local sea = World.sea
	if h == nil then
		if river.lava and sea and not under and math.abs(sea - y) < 2.5 then return { y = sea, color = river.color, kind = "water", clear = river.clear, neon = true } end
		return nil
	end
	if under and under.Name == "Sand" and sea then return { y = sea, color = river.color, kind = "water", clear = river.clear, neon = river.lava == true } end
	local c, top, wet, neon = thing(p, h)
	if c and wet then return { y = top, color = c, kind = "water", clear = 0.4, neon = false } end
	local o = p - Places.Offset[World.id]
	local g, gy = Mesh.floorColor(World.id, V(o.X, h - Places.Offset[World.id].Y, o.Z))
	if g and (not c or gy + Places.Offset[World.id].Y >= top - 0.02) then
		local F = Mesh.Field
		local light = ((o.X / F) % 1 < 0.5) == ((o.Z / F) % 1 < 0.5)
		return { y = h, color = if light then g else dim(g, DARK), kind = "ground", clear = 0, neon = false }
	end
	if c then return { y = h, color = if neon then c else dim(c, THING), kind = "thing", clear = 0, neon = neon } end
	return nil
end
-- the place around the feet. ok: there is a platform that can break; water: the feet stand in water
function M.plan(foot: Vector3): { ok: boolean, water: Look?, here: Look? }
	local here = M.at(foot, foot.Y)
	-- the feet of a wader are far below the surface
	if here and here.kind == "water" then return { ok = false, water = here, here = here } end
	local n = 0
	for i = 0, 7 do
		local a = i * math.pi / 4
		local h, under = M.height(foot + V(math.cos(a) * 3.2, 0, math.sin(a) * 3.2), foot.Y, 1.3)
		if h and h > foot.Y - 1.3 and not (under and under.Name == "Sand") then n += 1 end
	end
	return { ok = here ~= nil and n >= 5, water = nil, here = here }
end
return M
