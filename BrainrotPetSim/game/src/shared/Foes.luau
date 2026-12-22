--!strict
-- Which animal stands where. Names, joints, attacks and places of the bosses come from gen/foes.py (data/Foes.json).
local D: any = require(game:GetService("ReplicatedStorage"):WaitForChild("Data"):WaitForChild("Foes") :: ModuleScript)
local M = {}
M.Kinds, M.Spots, M.Bosses = D.kinds, D.spots, D.boss
-- every zone has its own animal; now and then a guest from another zone of the same world walks in
function M.of(world: number, zone: number, i: number): string
	local list = D.zones[world]
	return if i % 4 == 0 then list[i // 4 % 4 + 1] else list[zone]
end
return M
