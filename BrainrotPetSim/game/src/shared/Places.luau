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
function M.spawn(world: any, w: number): Vector3
	return M.Offset[w] + Vector3.new(world.spawn[1], world.spawn[2], world.spawn[3])
end
return M
