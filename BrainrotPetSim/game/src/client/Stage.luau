--!strict
-- The run on the loading screen: three pets race over a strip of the world that is being built. A tap makes them jump for coins.
-- It stands high above everything and is taken down when the world is ready.
local UIS, RunS = game:GetService("UserInputService"), game:GetService("RunService")
local Shared = script.Parent.Parent.Shared
local Foes = require(Shared.Foes)
local Mesh, Fx, Puppet, Mob = require(script.Parent.Mesh), require(script.Parent.Fx), require(script.Parent.Puppet), require(script.Parent.Mob)
local M = {}
M.caught, M.row, M.best = 0, 0, 0 -- coins of this run, how many without a miss
M.onCatch = nil :: ((number, number, Vector3) -> ())? -- (all, row, where)
M.ready = false
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local HOME = V(0, 9000, 0)
local TILE, LONG, DEEP = 9, 20, 6
local LOOK: { { tall: { string }, low: { string }, zones: { Color3 } } } = {
	{ tall = { "Oak", "Pine", "CubeTree", "Palm", "Oak_2", "Pine_3" }, low = { "Bush", "FlowerPink", "FlowerYellow", "Mushroom", "Rock", "CrystalPink" }, zones = {} },
	{ tall = { "Alien", "AlienB", "Alien_2", "AlienB_3", "Dish" }, low = { "FlowerGlow", "CrystalGreen", "RockMoon", "Meteor", "CrystalPink" }, zones = {} },
	{ tall = { "SnowPine", "SnowPine_2", "SnowPine_4", "Snowman" }, low = { "FlowerBlue", "CrystalMint", "IceSpike", "RockIce", "CrystalBlue" }, zones = {} },
	{ tall = { "FireTree", "FireTree_2", "FireTree_4", "Spire", "DeadTree" }, low = { "CrystalRed", "RockHell", "CrystalOrange", "RockRed" }, zones = {} },
	{ tall = { "GoldTree", "PinkTree", "GoldTree_3", "PinkTree_2", "Column" }, low = { "FlowerWhite", "FlowerPink", "CrystalGold", "CloudRock", "FlowerYellow" }, zones = {} },
}
local folder: Folder? = nil
local links: { RBXScriptConnection } = {}
type Thing = { parts: { BasePart }, off: { CFrame }, x: number, z: number, y: number, yaw: number, kind: string, s: number, got: number?, foe: any?, items: any? }
local function piece(size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Size, p.Color, p.CFrame = true, false, false, false, Enum.Material.SmoothPlastic, size, color, CF(0, -5000, 0)
	return p
end
-- colors: the ground of the four zones, pets: ids of the runners
function M.start(world: number, colors: { Color3 }, pets: { string })
	M.stop()
	M.caught, M.row, M.best, M.ready = 0, 0, 0, false
	local box = Instance.new("Folder")
	box.Name, box.Parent = "Stage", workspace
	folder = box
	local look = LOOK[world] or LOOK[1]
	local run, speed = 0, 0
	-- the strip: cubes with the studs of the floor, two shades like a chessboard
	local tiles: { { p: BasePart, i: number, j: number, n: number } } = {}
	local function shade(n: number, j: number): Color3 -- the colour changes from zone to zone
		local c = colors[(n // 34) % #colors + 1]
		return c:Lerp(if (n + j) % 2 == 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), if (n + j) % 2 == 0 then 0.06 else 0.1)
	end
	local things: { Thing } = {}
	local runners: { any } = {}
	local fly = false
	task.spawn(function()
		local m = Mesh.get("Props", "Cube2")
		if folder ~= box then return end
		for i = 0, LONG - 1 do
			for j = 0, DEEP - 1 do
				local p: BasePart = if m then m.items[1].part:Clone() else piece(Vector3.one, Color3.new(1, 1, 1))
				p.Size = V(TILE, TILE, TILE)
				p.Parent = box
				table.insert(tiles, { p = p, i = i, j = j, n = -1 })
			end
		end
		for i, id in pets do
			local rig = Puppet.new("Pets", id, 1, box)
			if folder ~= box then return end
			if rig then
				local big = math.min(1.5, 7.4 / rig.height, 8 / rig.wide / 2)
				local r = Puppet.new("Pets", id, big, box)
				rig:destroy()
				table.insert(runners, { rig = r, x = (i - 2) * -13, z = (i - 2) * 2.5, y = 0, v = 0, phase = i * 0.3, seed = i * 1.7, wait = -1, joy = 0 })
			end
			if i == 1 then M.ready = true end
		end
	end)
	-- scenery comes as soon as its model is there
	local models: { [string]: any } = {}
	task.spawn(function()
		local names = {}
		for k = 1, math.max(#look.tall, #look.low) do table.insert(names, look.low[k]); table.insert(names, look.tall[k]) end
		for _, n in Foes.of(world, 1, 1) and { Foes.of(world, 1, 1), Foes.of(world, 2, 1), Foes.of(world, 3, 1), Foes.of(world, 4, 1) } or {} do table.insert(names, n) end
		for _, n in names do
			if folder ~= box then return end
			models[n] = Mesh.get("Props", n)
		end
	end)
	local function add(kind: string, name: string?, x: number, y: number, z: number, s: number, yaw: number)
		local t: Thing = { parts = {}, off = {}, x = x, y = y, z = z, yaw = yaw, kind = kind, s = s }
		local m = name and models[name]
		if kind == "coin" then
			local p = piece(V(0.55, 3.1, 3.1), Color3.fromRGB(255, 206, 40))
			p.Shape, p.Reflectance = Enum.PartType.Cylinder, 0.08
			local q = piece(V(0.7, 2.1, 2.1), Color3.fromRGB(255, 236, 120))
			q.Shape = Enum.PartType.Cylinder
			t.parts, t.off = { p, q }, { CF(), CF() }
		elseif m then
			for _, it in m.items do
				local p = it.part:Clone()
				p.Size = it.part.Size * s
				p.CanCollide, p.CanQuery = false, false
				table.insert(t.parts, p)
				table.insert(t.off, CF(it.offset * s))
			end
			local k = Foes.Kinds[name :: string]
			if k then t.foe, t.items = { foe = k, s = s, i = #things, hp = 1, cf = CF() }, m.items end
		else return end
		for _, p in t.parts do p.Parent = box end
		table.insert(things, t)
	end
	local rng = Random.new()
	local nextBack, nextLow, nextCoin, nextFoe = -80, -80, 60, 90
	local function pick(list: { string }): string? -- one that is ready
		local n = rng:NextInteger(1, #list)
		for i = 0, #list - 1 do
			local x = list[(n + i - 1) % #list + 1]
			if models[x] then return x end
		end
		return nil
	end
	local function scenery(edge: number)
		while nextBack < edge do
			local n = pick(look.tall)
			if n then
				local m = models[n]
				local s = rng:NextNumber(12, 19) / math.max(m.size.Y, 1)
				add("tree", n, nextBack, 0, -21 - rng:NextNumber(0, 9), s, rng:NextNumber(0, 6))
			end
			nextBack += rng:NextNumber(9, 17)
		end
		while nextLow < edge do
			local n = pick(look.low)
			if n then add("low", n, nextLow, 0, if rng:NextNumber() < 0.6 then -13 - rng:NextNumber(0, 3) else 14 + rng:NextNumber(0, 3), math.min(4.5 / math.max(models[n].size.Y, 1), 1.6), rng:NextNumber(0, 6)) end
			nextLow += rng:NextNumber(6, 13)
		end
		while nextFoe < edge do -- the animals of the zone look on
			local n = Foes.of(world, (nextFoe // (34 * TILE)) % 4 + 1, 1)
			if models[n] then add("foe", n, nextFoe, 0, -15.5, 0.95, rng:NextNumber(-0.4, 0.4)) end
			nextFoe += rng:NextNumber(70, 110)
		end
		while nextCoin < edge do -- rows, arcs and stairs of coins
			local shape = rng:NextInteger(1, 3)
			local n = rng:NextInteger(3, 5)
			for i = 1, n do
				local k = (i - 1) / (n - 1)
				add("coin", nil, nextCoin + i * 5.5, if shape == 1 then 3.4 elseif shape == 2 then 6 + 7.5 * math.sin(k * math.pi) else 4 + 9 * k, 0, 1, 0)
			end
			nextCoin += n * 5.5 + rng:NextNumber(24, 40)
		end
	end
	local function hop()
		if #runners == 0 or fly then return end
		fly = true
		Fx.sound("jump", 1.1 + math.random() * 0.15, 0.6)
		for i, r in runners do r.wait = (i - 1) * 0.11 end
	end
	table.insert(links, UIS.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then hop() end
	end))
	local clock = os.clock()
	table.insert(links, RunS.RenderStepped:Connect(function(dt: number)
		dt = math.min(dt, 0.1)
		local t = os.clock() - clock
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 46
		local sway = math.sin(t * 0.33)
		cam.CFrame = CFrame.lookAt(HOME + V(9 + 7 * sway, 10.5 + 1.5 * math.sin(t * 0.21), 39), HOME + V(1 + 3 * sway, 7.2, -4))
		if not M.ready then return end
		speed += (27 - speed) * (1 - math.exp(-dt * 1.4))
		run += speed * dt
		scenery(run + 110)
		local parts, frames = {}, {}
		-- ground: cubes that leave on the left come back on the right
		local first = math.floor(run / TILE) - LONG // 2
		for _, q in tiles do
			local n = first + (q.i - first) % LONG
			if n ~= q.n then q.n = n; q.p.Color = shade(n, q.j) end
			table.insert(parts, q.p)
			table.insert(frames, CF(HOME + V((n + 0.5) * TILE - run, -TILE / 2 - 0.02 * q.j, (q.j - DEEP + 2.6) * TILE)))
		end
		-- pets
		for i, r in runners do
			if r.wait >= 0 then
				r.wait -= dt
				if r.wait < 0 then r.v, r.y = 36, math.max(r.y, 0.01) end
			end
			if r.y > 0 then
				r.v -= 74 * dt
				r.y += r.v * dt
				if r.y <= 0 then
					r.y, r.v = 0, 0
					if i == 1 then Fx.burst(HOME + V(r.x, 0.4, r.z), colors[1], 5, 9, 1.4, true) end
				end
			end
			r.joy = math.max(0, r.joy - dt)
			r.phase += speed / (math.max(r.rig.height, 3) * 2.5) * dt
			r.rig:pose(CF(HOME + V(r.x + 1.2 * math.sin(t * 0.9 + i * 2), r.y, r.z)) * A(0, -math.pi / 2, 0) * A(math.clamp(r.v * 0.009, -0.3, 0.35), 0, 0), { t = t + r.seed, speed = math.clamp(speed / 27, 0, 1) * 0.9, phase = r.phase, seed = r.seed }, parts, frames, 1 + 0.12 * r.joy)
		end
		local calm = true
		for _, r in runners do if r.y > 0 or r.wait >= 0 then calm = false end end
		if calm then fly = false end
		-- scenery and coins
		for n = #things, 1, -1 do
			local q = things[n]
			local x = q.x - run
			if x < -95 or (q.got and q.got > 0.45) then
				if q.kind == "coin" and not q.got and M.row > 0 then M.row = 0 end
				for _, p in q.parts do p:Destroy() end
				table.remove(things, n)
				continue
			end
			local at = HOME + V(x, q.y, q.z)
			if q.kind == "coin" then
				if q.got then
					q.got += dt
					local k = q.got / 0.45
					at += V(0, 9 * k, 6 * k)
					for _, p in q.parts do p.Transparency = k end
				else
					for _, r in runners do
						if math.abs(x - r.x) < 3.4 and math.abs(q.y - (r.y + r.rig.height * 0.5)) < r.rig.height * 0.5 + 1.7 then
							q.got = 0
							r.joy = 1
							M.caught += 1
							M.row += 1
							M.best = math.max(M.best, M.row)
							Fx.sound("coin", 0.95 + math.min(M.row, 16) * 0.05, 0.7)
							Fx.burst(at, Color3.fromRGB(255, 220, 80), 7, 14, 1.1)
							if M.onCatch then M.onCatch(M.caught, M.row, at) end
							break
						end
					end
				end
				local spin = CF(at) * A(0, t * 3.4 + q.x * 0.1, 0)
				for i, p in q.parts do table.insert(parts, p); table.insert(frames, spin * q.off[i]) end
			elseif q.foe then
				q.foe.cf = CF(at) * A(0, q.yaw, 0)
				local root, limb = Mob.pose(q.foe, dt, t)
				Mob.put(q.foe, q.items, root, limb, 1, function(i, cf) table.insert(parts, q.parts[i]); table.insert(frames, cf) end)
			else
				local wind = if q.kind == "tree" then 0.025 * math.sin(t * 1.7 + q.x) else 0
				local cf = CF(at) * A(0, q.yaw, wind)
				for i, p in q.parts do table.insert(parts, p); table.insert(frames, cf * q.off[i]) end
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end))
end
function M.stop()
	for _, c in links do c:Disconnect() end
	table.clear(links)
	if folder then folder:Destroy() end
	folder = nil
	M.ready = false
end
return M
