--!strict
-- Pets that run after every player, and pets that live on stands and in pens.
local Players = game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Puppet, Fx, World = require(script.Parent.Puppet), require(script.Parent.Fx), require(script.Parent.World)
local L, Places, Theme, Anim = require(Shared.Logic), require(Shared.Places), require(Shared.Theme), require(Shared.Anim)
local Config = require(Shared.Config)
local Sign = require(script.Parent.ui.Sign)
local M = {}
M.others = true
M.target = nil :: any -- breakable my pets are attacking
M.enemy = {} :: { [Player]: { i: number, t: number } }
M.hidden = false
local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Pets", workspace
local SIZE = 1.15
type Pet = { trail: Trail?, near: boolean, lunge: number, push: Vector3, kick: Vector3, hop: number, rig: any, pos: Vector3, vel: Vector3, yaw: number, phase: number, seed: number, attack: number, joy: number, born: number, key: string }
local squads: { [Player]: { key: string, pets: { Pet } } } = {}
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local groundCache = 0
function M.ground(p: Vector3): number?
	if not World.folder then return nil end
	ray.FilterDescendantsInstances = { World.folder :: any }
	local r = workspace:Raycast(p + Vector3.new(0, 7, 0), Vector3.new(0, -26, 0), ray)
	return r and r.Position.Y
end
local function loadSquad(p: Player, key: string, at: Vector3)
	local old = squads[p]
	local keep: { [string]: { Pet } } = {}
	if old then
		for _, x in old.pets do
			keep[x.key] = keep[x.key] or {}
			table.insert(keep[x.key], x)
		end
	end
	local squad = { key = key, pets = {} :: { Pet } }
	squads[p] = squad
	for w in string.gmatch(key, "[^,]+") do
		local same = keep[w]
		if same and #same > 0 then
			table.insert(squad.pets, table.remove(same) :: Pet)
			continue
		end
		local id, tier = string.match(w, "^(.-):(%d)$")
		if not id then continue end
		local rig = Puppet.new("Pets", id, SIZE, folder, tonumber(tier))
		if not rig then continue end
		local a = math.random() * 6.28
		-- a light ribbon in the colours of the pet
		local trail: Trail? = nil
		local core = rig.parts[1]
		if core then
			local info = L.pet(id)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, rig.height * 0.17, 0), Vector3.new(0, -rig.height * 0.17, 0)
			a0.Parent, a1.Parent = core, core
			local q = Instance.new("Trail")
			q.Attachment0, q.Attachment1, q.FaceCamera, q.Lifetime, q.MinLength = a0, a1, true, 0.42, 0.12
			q.Color = ColorSequence.new(Color3.fromHex(info.c[1]):Lerp(Color3.new(1, 1, 1), 0.25), Color3.fromHex(info.c[3] or info.c[1]))
			q.Transparency, q.WidthScale = NumberSequence.new(0.35, 1), NumberSequence.new(1, 0.1)
			q.LightEmission, q.LightInfluence, q.Enabled = 0.55, 0, false
			q.Parent = core
			trail = q
		end
		table.insert(squad.pets, { trail = trail, near = false, lunge = 0, push = Vector3.zero, kick = Vector3.zero, hop = 0, rig = rig, pos = at + Vector3.new(math.cos(a) * 5, 0, math.sin(a) * 5), vel = Vector3.zero, yaw = 0, phase = math.random() * 6, seed = math.random() * 100, attack = 0, joy = 1, born = os.clock(), key = w })
		if squads[p] ~= squad then return end
	end
	for _, l in keep do
		for _, x in l do x.rig:destroy() end
	end
end
local loading: { [Player]: boolean } = {}
local function drop(p: Player)
	local s = squads[p]
	if s then
		for _, x in s.pets do x.rig:destroy() end
		squads[p] = nil
	end
end
Players.PlayerRemoving:Connect(drop)
function M.celebrate()
	local s = squads[me]
	if s then
		for _, x in s.pets do x.joy = 1 end
	end
end
local function angle(a: number, b: number, k: number): number
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * k
end
local function hitNow(p: Player): any
	if p == me then return M.target end
	local e = M.enemy[p]
	return if e and os.clock() - e.t < 1.2 then World.breaks[e.i] else nil
end
-- one of the pets that attack this breakable: { pos, push, hop }
function M.foe(b: any, n: number): any
	local list = {}
	for p, s in squads do
		if hitNow(p) == b then for _, x in s.pets do if x.near then table.insert(list, x) end end end
	end
	return list[n % math.max(#list, 1) + 1]
end
local COLS = 3
function M.step(dt: number, t: number, parts: { BasePart }, frames: { CFrame })
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local key = p:GetAttribute("Pets") :: string? or ""
		local show = root ~= nil and not M.hidden and p:GetAttribute("World") == World.id and (p == me or (M.others and (root.Position - cam).Magnitude < 220))
		if not show then
			if squads[p] and (p ~= me or root) then drop(p) end
			continue
		end
		local r = root :: BasePart
		if (not squads[p] or squads[p].key ~= key) and not loading[p] then
			loading[p] = true
			task.spawn(function()
				loadSquad(p, key, r.Position)
				loading[p] = nil
			end)
		end
		local s = squads[p]
		if not s then continue end
		local look = r.CFrame.LookVector
		look = Vector3.new(look.X, 0, look.Z)
		look = if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis
		local side = Vector3.new(-look.Z, 0, look.X)
		local enemy = hitNow(p)
		if enemy and not enemy.alive then enemy = nil end
		local n = #s.pets
		for i, x in s.pets do
			local goal: Vector3
			local face: Vector3? = nil
			if enemy then
				local a = i / n * math.pi * 2 + 0.6
				local d = 5.2 * enemy.s + 1.5
				d += x.rig.height * 0.35 -- big pets need more room
				goal = enemy.cf.Position + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
				face = enemy.cf.Position
			else
				local row, col = (i - 1) // COLS, (i - 1) % COLS
				local inRow = math.min(COLS, n - row * COLS)
				goal = r.Position - look * (6.5 + row * 5.4) + side * ((col - (inRow - 1) / 2) * 5.6) - Vector3.new(0, 3 * Config.BodyScale, 0)
			end
			local to = goal - x.pos
			local flat = Vector3.new(to.X, 0, to.Z)
			local d = flat.Magnitude
			if d > 90 then
				x.pos, x.vel = goal, Vector3.zero -- the player was teleported
				if x.trail then x.trail:Clear() end
			else
				-- soft spring with a dead zone: pets do not twitch when the player only turns around
				local want = if d > 1.1 then flat.Unit * math.min((d - 0.9) * 4.2, 70) else Vector3.zero
				x.vel = x.vel:Lerp(want, 1 - math.exp(-dt * 9))
				x.pos += x.vel * dt
			end
			local v = x.vel.Magnitude
			local y = M.ground(Vector3.new(x.pos.X, math.max(x.pos.Y, r.Position.Y - 4), x.pos.Z)) or math.max(goal.Y, (World.sea or -1e6) - 0.7) -- they swim on the water
			x.pos = Vector3.new(x.pos.X, x.pos.Y + (y - x.pos.Y) * (1 - math.exp(-dt * 14)), x.pos.Z)
			-- close to the enemy: it stays "near" until the pet really leaves, so nothing flickers at the border
			x.near = enemy ~= nil and d < (if x.near then 7 else 2.4)
			local dir = if x.near and face then face - x.pos elseif v > 1.5 then x.vel elseif face then face - x.pos elseif v < 0.4 then look else x.vel
			local old = x.yaw
			x.yaw = angle(x.yaw, math.atan2(-dir.X, -dir.Z), 1 - math.exp(-dt * (if v > 1.5 then 10 else 4)))
			local size = math.max(x.rig.height, 2)
			x.phase += v * dt / (size * (0.9 + 1.7 * math.clamp(v / 24, 0, 1))) -- longer strides when running
			-- the blow: slowly back, fast forward into the enemy, softly home. A blow that has begun is always finished
			if x.near or x.attack > 0 then
				local was = x.attack
				x.attack += dt * (1.55 + 0.25 * math.sin(x.seed))
				if was < 0.46 and x.attack >= 0.46 and enemy and x.near and not Fx.low and (r.Position - cam).Magnitude < 120 then
					local at = x.pos + (enemy.cf.Position - x.pos) * 0.62
					Fx.burst(Vector3.new(at.X, x.pos.Y + x.rig.height * 0.55, at.Z), Color3.fromRGB(255, 240, 190), 3, 12, 0.9)
				end
				if x.attack >= 1 then x.attack = if x.near then x.attack - 1 else 0 end
			end
			local a = x.attack
			local lunge = 0
			if a > 0 then
				local reach = 2.6 + 0.25 * x.rig.height
				if a < 0.32 then lunge = -1.1 * Fx.smooth(a / 0.32)
				elseif a < 0.46 then lunge = -1.1 + (reach + 1.1) * Fx.smooth((a - 0.32) / 0.14)
				else lunge = reach * (1 - Fx.smooth((a - 0.46) / 0.54)) end
			end
			x.lunge = lunge
			local air = if a > 0.3 and a < 0.7 then math.sin((a - 0.3) / 0.4 * math.pi) * 0.9 else 0
			-- thrown back by the enemy: slides away, hops and comes home
			x.kick += x.push * dt
			x.push *= math.exp(-dt * 7)
			x.kick *= math.exp(-dt * 4)
			x.hop = math.max(0, x.hop - dt * 2.4)
			air += 4 * x.hop * (1 - x.hop) * 2.6
			if x.trail then x.trail.Enabled = v > 3 or a > 0.3 and a < 0.6 or x.hop > 0 end
			x.joy = math.max(0, x.joy - dt * 0.9)
			local grow = math.clamp((os.clock() - x.born) / 0.45, 0.02, 1)
			grow = 1 + 2.2 * (grow - 1) ^ 3 + 1.2 * (grow - 1) ^ 2
			local turn = math.clamp((x.yaw - old) / math.max(dt, 1e-3) / 5, -1, 1)
			x.rig:pose(CFrame.new(x.pos + x.kick + Vector3.new(0, air, 0)) * CFrame.Angles(0, x.yaw, 0) * CFrame.new(0, 0, -x.lunge), { t = t + x.seed, speed = math.clamp(v / 24, 0, 1), phase = x.phase, seed = x.seed, turn = turn, joy = if x.joy > 0 then 1 - x.joy else nil, attack = if x.attack > 0 then x.attack else nil }, parts, frames, grow)
		end
	end
end

-- ---------- stands, pedestals, pens ----------
local stands: { any } = {}
local function spot(parent: Instance, p: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = workspace.Terrain
	a.WorldPosition = p
	table.insert(stands, { gone = a })
	return a
end
function M.clearStands()
	for _, s in stands do
		if s.rig then s.rig:destroy() end
		if s.gone then s.gone:Destroy() end
	end
	stands = {}
end
M.eggs = {} :: { [number]: any }
function M.fill(data: any)
	M.clearStands()
	M.eggs = {}
	local w = World.data
	local O = Places.Offset[World.id]
	local mine = World.folder
	for _, e in w.eggs do
		local egg = data.eggs[(World.id - 1) * 4 + e[1]]
		local rig = Puppet.new("Eggs", egg.id, 1.5, folder)
		if World.folder ~= mine then if rig then rig:destroy() end return end
		if rig then
			local at = O + Vector3.new(e[2], e[3] - 2.0, e[4])
			local s = { rig = rig, egg = egg, pos = at, yaw = math.rad(e[5]), seed = e[1] * 7.3, zone = e[1], info = nil :: BillboardGui? }
			table.insert(stands, s)
			M.eggs[e[1]] = s
			local a = spot(folder, at + Vector3.new(0, rig.height + 4.6, 0))
			local best = L.pet(egg.pets[5].id)
			s.info = Sign.egg(a, egg.name, L.fmt(egg.price), best.name, Theme.Rarity[best.rarity])
			local glow = Instance.new("Attachment")
			glow.Parent, glow.WorldPosition = workspace.Terrain, at + Vector3.new(0, 1, 0)
			table.insert(stands, { gone = glow })
			Fx.emitter(glow, { Color = ColorSequence.new(Color3.fromHex(egg.color)), Rate = 9, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(70, 70), Size = Fx.puff(0.8), Acceleration = Vector3.new(0, 2, 0) })
		end
	end
	for _, q in w.show do
		local egg = data.eggs[(World.id - 1) * 4 + q[1]]
		local pet = L.pet(egg.pets[q[2]].id)
		local rig = Puppet.new("Pets", pet.id, 1.5, folder)
		if World.folder ~= mine then if rig then rig:destroy() end return end
		if rig then
			local at = O + Vector3.new(q[3], q[4], q[5])
			table.insert(stands, { rig = rig, pos = at, yaw = math.rad(q[6]), seed = q[3] % 17, spin = true })
			Sign.pet(spot(folder, at + Vector3.new(0, rig.height + 3.6, 0)), pet.name, pet.rarity, pet.boost.text)
		end
	end
	-- animals of this world live in the pens
	local pool = {}
	for _, p in data.pets do
		if p.world == World.id and (p.rarity == "Common" or p.rarity == "Uncommon") then table.insert(pool, p.id) end
	end
	for i, c in w.pens do
		for k = 1, if Fx.low then 1 else 3 do
			local rig = Puppet.new("Pets", pool[(i * 3 + k) % #pool + 1], 0.95, folder)
			if World.folder ~= mine then if rig then rig:destroy() end return end
			if rig then
				local at = O + Vector3.new(c[1], c[2], c[3])
				table.insert(stands, { rig = rig, home = at, pos = at + Vector3.new(k * 4 - 8, 0, k * 3 - 6), goal = at, yaw = k, seed = i * 3.1 + k, wait = k, phase = 0, v = 0 })
			end
		end
	end
end
function M.stepStands(dt: number, t: number, at: Vector3, parts: { BasePart }, frames: { CFrame })
	for _, s in stands do
		if not s.rig or s.off then continue end
		if (s.pos - at).Magnitude > 240 then continue end
		if s.egg then
			local h, rx, rz, sq = Anim.egg(t, s.seed)
			local k = 1 + (sq - 1)
			s.rig:pose(CFrame.new(s.pos + Vector3.new(0, h * 1.4, 0)) * CFrame.Angles(0, t * 0.8 + s.seed, 0) * CFrame.Angles(rx, 0, rz), { t = 0, speed = 0, phase = 0, seed = 0 }, parts, frames, k)
		elseif s.spin then
			s.rig:pose(CFrame.new(s.pos) * CFrame.Angles(0, t * 0.55 + s.seed, 0), { t = t + s.seed * 9, speed = 0, phase = 0, seed = s.seed }, parts, frames)
		else
			s.wait -= dt
			if s.wait < 0 then
				s.wait = 2 + math.random() * 5
				local a = math.random() * 6.28
				s.goal = s.home + Vector3.new(math.cos(a) * 11 * math.random(), 0, math.sin(a) * 8 * math.random())
			end
			local to = s.goal - s.pos
			local want = if to.Magnitude > 1 then 7 else 0
			s.v += (want - s.v) * (1 - math.exp(-dt * 4))
			if to.Magnitude > 0.2 then
				s.yaw = angle(s.yaw, math.atan2(-to.X, -to.Z), 1 - math.exp(-dt * 4))
				s.pos += to.Unit * math.min(s.v * dt, to.Magnitude)
			end
			s.phase += s.v * dt / (math.max(s.rig.height, 2) * 1.2)
			s.rig:pose(CFrame.new(s.pos) * CFrame.Angles(0, s.yaw, 0), { t = t + s.seed * 5, speed = s.v / 24, phase = s.phase, seed = s.seed }, parts, frames)
		end
	end
end
return M
