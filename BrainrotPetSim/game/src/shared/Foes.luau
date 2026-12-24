--!strict
-- Which animal stands where. Names, joints, attacks and places of the bosses come from gen/foes.py (data/Foes.json).
local D: any = require(game:GetService("ReplicatedStorage"):WaitForChild("Data"):WaitForChild("Foes") :: ModuleScript)
local M = {}
M.Kinds, M.Spots, M.Bosses = D.kinds, D.spots, D.boss
-- the second animal of every zone; the models come from gen/smith.luau
local SLIME = { Head = { 0, 3.6, 1.5 } }
local BIRD = { Head = { 0, 6.6, 1.2 }, Tail = { 0, 4.9, -2.5 }, WL = { 2, 5.7, 0 }, WR = { -2, 5.7, 0 }, BL = { 1.15, 2.9, 0 }, BR = { -1.15, 2.9, 0 } }
local SPIDER = { Head = { 0, 4, 1.8 }, FL = { 1.3, 4.1, 1.2 }, FR = { -1.3, 4.1, 1.2 }, BL = { 1.3, 4.1, -0.7 }, BR = { -1.3, 4.1, -0.7 } }
local GHOST = { Head = { 0, 6, 0.8 }, Tail = { 0, 4.4, -1 }, FL = { 2.3, 6, 0.4 }, FR = { -2.3, 6, 0.4 } }
local GOLEM = { Head = { 0, 7.7, 0.2 }, FL = { 3.1, 7.1, 0 }, FR = { -3.1, 7.1, 0 }, BL = { 1.3, 3.7, 0 }, BR = { -1.3, 3.7, 0 } }
local SHROOM = { Head = { 0, 5, 0 }, FL = { 1.9, 3.4, 0.4 }, FR = { -1.9, 3.4, 0.4 }, BL = { 0.9, 1.7, 0 }, BR = { -0.9, 1.7, 0 } }
local NEW: { [string]: { any } } = { -- name, how it moves, how it ends, colour of its light, colour of its chips, joints
	ShroomStud = { "Stud Shroom", "shroom", "spores", "#ff8a7a", "#d8342c", SHROOM }, SlimeMeatball = { "Meatball Blob", "hop", "deflate", "#ffd35a", "#8a3f22", SLIME },
	GhostArcade = { "Joystick Ghost", "ghost", "glitch", "#d98aff", "#c02bff", GHOST }, GolemMagma = { "Magma Golem", "golem", "topple", "#ff8a2a", "#4a2f38", GOLEM },
	SlimeBurger = { "Burger Blob", "hop", "eaten", "#ffd23a", "#e0a050", SLIME }, SpiderMeteor = { "Meteor Spider", "spider", "curl", "#ff8a2a", "#5a4c60", SPIDER },
	GhostDisco = { "Disco Ghost", "ghost", "disco", "#ff7ad6", "#ff4fc4", GHOST }, GolemVoid = { "Void Golem", "golem", "implode", "#c07aff", "#3a2090", GOLEM },
	GolemSnow = { "Snow Golem", "golem", "thaw", "#bfeaff", "#eef5fc", GOLEM }, SpiderIce = { "Icicle Spider", "spider", "freeze", "#bfeaff", "#5aa8e8", SPIDER },
	SlimeGift = { "Gift Blob", "hop", "party", "#ff8098", "#e23b5a", SLIME }, BirdAurora = { "Aurora Owl", "bird", "feathers", "#39ffb0", "#2f6a86", BIRD },
	BirdAsh = { "Ash Raven", "bird", "burn", "#ff8a4a", "#5c5458", BIRD }, SpiderBone = { "Bone Spider", "spider", "collapse", "#fff0d0", "#e8dcc0", SPIDER },
	GolemAnvil = { "Anvil Golem", "golem", "hammer", "#ffd23a", "#565e70", GOLEM }, GhostFire = { "Flame Ghost", "ghost", "vanish", "#ff8a2a", "#c2281e", GHOST },
	SlimeCloud = { "Cloud Blob", "hop", "rain", "#cfe4ff", "#f4f8ff", SLIME }, ShroomHarp = { "Garden Shroom", "shroom", "float", "#ff9fd0", "#8fe8a0", SHROOM },
	GolemDonut = { "Donut Golem", "golem", "thaw", "#ff8fcc", "#d99446", GOLEM }, BirdHalo = { "Halo Dove", "bird", "heaven", "#ffe27a", "#fffaf0", BIRD },
}
for name, q in NEW do M.Kinds[name] = { title = q[1], act = q[2], die = q[3], light = q[4], chip = q[5], j = q[6] } end
local SECOND = {
	{ "ShroomStud", "SlimeMeatball", "GhostArcade", "GolemMagma" }, { "SlimeBurger", "SpiderMeteor", "GhostDisco", "GolemVoid" }, { "GolemSnow", "SpiderIce", "SlimeGift", "BirdAurora" },
	{ "BirdAsh", "SpiderBone", "GolemAnvil", "GhostFire" }, { "SlimeCloud", "ShroomHarp", "GolemDonut", "BirdHalo" },
}
-- 15 more for every zone, 300 in all, made by gen/foes300.py (data/Foes2.json). Their models are sent to a player only for the world he is in
local E: any = require(game:GetService("ReplicatedStorage"):WaitForChild("Data"):WaitForChild("Foes2") :: ModuleScript)
M.Home = {} :: { [string]: { number } } -- name -> world and zone
for name, k in E.kinds do M.Kinds[name] = k end
for w = 1, 5 do for z = 1, 4 do for _, name in E.zones[w .. "." .. z] do M.Home[name] = { w, z } end end end
function M.list(world: number, zone: number): { string }
	local list = table.clone(E.zones[world .. "." .. zone])
	table.insert(list, 4, D.zones[world][zone])
	table.insert(list, 11, SECOND[world][zone])
	return list
end
-- who lives at place i of a world: every kind of the zone once, then again from the start; neighbours are never the same
local living: { [number]: { [number]: string } } = {}
function M.of(world: number, _zone: number, i: number): string
	local by = living[world]
	if not by then
		by = {}
		living[world] = by
		local data: any = require(game:GetService("ReplicatedStorage"):WaitForChild("Data"):WaitForChild("World" .. world) :: ModuleScript)
		local n, lists = { 0, 0, 0, 0 }, {}
		for z = 1, 4 do lists[z] = M.list(world, z) end
		for q, b in data.br do
			if b[1] == "PiggyBank" then
				local list = lists[b[6]]
				by[q] = list[n[b[6]] * 7 % #list + 1]
				n[b[6]] += 1
			end
		end
	end
	return by[i]
end
return M
