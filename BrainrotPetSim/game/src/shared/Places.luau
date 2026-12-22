--!strict
-- Where the five worlds stand and which zone a point belongs to.
local M = {}
M.Offset = { Vector3.new(0, 0, 0), Vector3.new(6000, 0, 0), Vector3.new(0, 0, 6000), Vector3.new(-6000, 0, 0), Vector3.new(0, 0, -6000) }
M.GATE = 526 -- |x|+|z| of the line behind the zone gates
-- 1..4, or 0 for the hub and the ring road around it. p is relative to the world centre
function M.zone(world: any, p: Vector3): number
	if math.abs(p.X) + math.abs(p.Z) < M.GATE then return 0 end
	for i, z in world.zones do
		if (z[1] > 0) == (p.X > 0) and (z[3] > 0) == (p.Z > 0) then return i end
	end
	return 0
end
-- how far a point is from the nearest border between two zones (studs)
function M.border(p: Vector3): number
	local u, v = math.abs(p.X), math.abs(p.Z)
	local d = (u + v - M.GATE) / math.sqrt(2)
	return if d <= 0 then -d else math.min(d, u, v)
end
-- how far a point is from one zone; below zero = inside
function M.toZone(world: any, i: number, p: Vector3): number
	local z = world.zones[i]
	local u, v = if z[1] > 0 then p.X else -p.X, if z[3] > 0 then p.Z else -p.Z
	return math.max(-u, -v, (M.GATE - u - v) / math.sqrt(2))
end
function M.spawn(world: any, w: number): Vector3
	return M.Offset[w] + Vector3.new(world.spawn[1], world.spawn[2], world.spawn[3])
end
return M
