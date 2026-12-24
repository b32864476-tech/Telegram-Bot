--!strict
-- Pets that run after every player, and pets that live on stands and in pens.
local Players = game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Puppet, Fx, World = require(script.Parent.Puppet), require(script.Parent.Fx), require(script.Parent.World)
local L, Places, Theme, Anim = require(Shared.Logic), require(Shared.Places), require(Shared.Theme), require(Shared.Anim)
local Config, Mut = require(Shared.Config), require(Shared.Mutations)
local Sign, Kit = require(script.Parent.ui.Sign), require(script.Parent.ui.Kit)
local M = {}
M.others = true
M.dizzy = {} :: { [Player]: number } -- until when the pets of a player are stunned by a boss
M.target = nil :: any -- breakable my pets are attacking
M.begun = false -- my pets have reached the target and hit it at least once
M.told = 0 -- when the server heard of it last
M.onStrike = nil :: ((any) -> ())?
M.enemy = {} :: { [Player]: { i: number, t: number } }
M.hidden = false
M.veil = 0 -- 1: the pets have melted away, see Veil
M.keep = false -- a new pet has been won and is about to be shown: the team waits for it
M.now = 0 -- the clock of all poses
M.film = {} :: { [Player]: boolean } -- a duel has borrowed the team: it is not loaded again until the end
M.spar = nil :: any -- the champion of an arena my pets are training with
local me = Players.LocalPlayer
local Body = require(script.Parent.Body)
local Block = require(script.Parent.Block)
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Pets", workspace
local SIZE = 2.3
type Pet = { film: boolean?, through: number?, power: any, daze: number, rate: number, going: boolean, air: number, tilt: number, pace: number, turn: number, trail: Trail?, tag: BillboardGui?, near: boolean, lunge: number, push: Vector3, kick: Vector3, hop: number, slot: number, rig: any, pos: Vector3, vel: Vector3, yaw: number, phase: number, seed: number, attack: number, joy: number, born: number, key: string }
type Squad = { skip: number?, even: number?, body: number?, run: number?, key: string, pets: { Pet }, foe: any }
local squads: { [Player]: Squad } = {}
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
	local squad: Squad = { key = key, pets = {}, foe = nil }
	squads[p] = squad
	for w in string.gmatch(key, "[^,]+") do
		local same = keep[w]
		if same and #same > 0 then
			table.insert(squad.pets, table.remove(same) :: Pet)
			continue
		end
		local id, tier, mut, size = string.match(w, "^(.-):(%d):(%a*):(%a*)$")
		if not id then continue end
		local grown = Mut.size(size)
		local big = if grown then grown.scale else 1
		local rig = Puppet.new("Pets", id, SIZE * big, folder, tonumber(tier), mut)
		if not rig then continue end
		local a = math.random() * 6.28
		-- a light ribbon in the colours of the pet
		local trail: Trail? = nil
		local tag: BillboardGui? = nil
		local core = rig.parts[1] and rig:heart()
		if core then
			local info = L.pet(id)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, rig.height * 0.17, 0), Vector3.new(0, -rig.height * 0.17, 0)
			a0.Parent, a1.Parent = core, core
			local q = Instance.new("Trail")
			q.Attachment0, q.Attachment1, q.FaceCamera, q.Lifetime, q.MinLength = a0, a1, true, 0.42, 0.12
			local dye = Mut.get(Mut.look(mut, tonumber(tier)))
			q.Color = if dye then ColorSequence.new(dye.top, dye.low) else ColorSequence.new(Color3.fromHex(info.c[1]):Lerp(Color3.new(1, 1, 1), 0.25), Color3.fromHex(info.c[3] or info.c[1]))
			q.Transparency, q.WidthScale = NumberSequence.new(0.35, 1), NumberSequence.new(1, 0.1)
			q.LightEmission, q.LightInfluence, q.Enabled = 0.55, 0, false
			q.Parent = core
			trail = q
			local boost = info.boost
			tag = Sign.tag(core, (rig.tall or rig.height) - rig.height * 0.5 + 1.9, {
				name = info.name, rarity = info.rarity, boost = "+" .. L.petBoost({ uid = "", id = id, tier = tonumber(tier) or 1, mut = mut, size = if grown then size else nil }) .. "% " .. boost.title,
				color = Theme.Boost[boost.kind] or Theme.Yellow, far = if p == me then 130 else 60,
				label = Mut.label(mut, tonumber(tier)), look = Mut.look(mut, tonumber(tier)), size = grown and grown.name,
			})
		end
		table.insert(squad.pets, { trail = trail, tag = tag, daze = 0, rate = 0, going = false, air = 0, tilt = 0, pace = 0, turn = 0, near = false, lunge = 0, push = Vector3.zero, kick = Vector3.zero, hop = 0, slot = 0, rig = rig, pos = at + Vector3.new(math.cos(a) * 5, 0, math.sin(a) * 5), vel = Vector3.zero, yaw = 0, phase = math.random() * 6, seed = math.random() * 100, attack = 0, joy = 1, born = os.clock(), key = w })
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
	if p == me then return M.spar or M.target end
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
-- a push that keeps two bodies from standing inside each other; a little sideways, so that nobody gets stuck
local function apart(p: Vector3, q: Vector3, gap: number, dt: number): Vector3
	local d = Vector3.new(p.X - q.X, 0, p.Z - q.Z)
	local m = d.Magnitude
	if m >= gap then return Vector3.zero end
	local u = if m > 0.05 then d / m else Vector3.xAxis
	return (u + Vector3.new(-u.Z, 0, u.X) * 0.45) * (gap - m) * (1 - math.exp(-dt * 11))
end
-- all pets on the screen walk around each other and around the players
local crowd: { Pet } = {}
local function spread(dt: number, eye: Vector3)
	table.clear(crowd)
	local people = {}
	for p, s in squads do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then table.insert(people, root.Position) end
		for _, x in s.pets do if (x.pos - eye).Magnitude < 160 then table.insert(crowd, x) end end
	end
	for i, a in crowd do
		for j = i + 1, #crowd do
			local b = crowd[j]
			local gap = a.rig.wide + b.rig.wide
			if math.abs(a.pos.X - b.pos.X) < gap and math.abs(a.pos.Z - b.pos.Z) < gap then
				local q = apart(a.pos, b.pos, gap, dt) * 0.5
				a.pos += q
				b.pos -= q
			end
		end
		for _, r in people do if math.abs(r.Y - a.pos.Y) < 9 then a.pos += apart(a.pos, r, a.rig.wide + 1.8, dt) end end
	end
end
function M.team(p: Player): { Pet } return if squads[p] then squads[p].pets else {} end
local RUN = 40 -- pets run to an enemy, one can see every step: faster looks like a teleport
local LANE = 2.6 * Config.BodyScale -- half of the free lane behind the player: the camera looks through it
-- the body of a player moves in steps of the physics (1/240 s), a frame lasts a little more or less than that. The camera hangs on the body:
-- a pet that moved by the time of the frame trembled before it. So pets live by the same clock as the body
local walked = 0
game:GetService("RunService").PostSimulation:Connect(function(d: number) walked += d end)
function M.step(even: number, t: number, parts: { BasePart }, frames: { CFrame })
	local body = math.min(walked, 0.1)
	walked = 0
	M.now = t
	local cam = workspace.CurrentCamera.CFrame.Position
	spread(even, cam)
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local key = p:GetAttribute("Pets") :: string? or ""
		local show = root ~= nil and not M.hidden and p:GetAttribute("World") == World.id and (p == me or (M.others and (root.Position - cam).Magnitude < 320))
		if not show and M.film[p] then continue end
		if not show then
			if squads[p] and (p ~= me or root) then drop(p) end
			continue
		end
		local r = root :: BasePart
		if (not squads[p] or squads[p].key ~= key) and not loading[p] and not M.film[p] and not (p == me and M.keep and squads[p]) then
			loading[p] = true
			task.spawn(function()
				local fine, why = pcall(loadSquad, p, key, (if c and Body.stay[c] then Body.stay[c] else r.CFrame).Position)
				loading[p] = nil
				if not fine then warn("[pets] " .. tostring(why)) end
			end)
		end
		local s = squads[p]
		if not s then continue end
		-- up to 15 teams of others: the far ones get fewer frames, on a phone sooner
		local even, body = even + (s.even or 0), body + (s.body or 0)
		if p ~= me then
			local far = (r.Position - cam).Magnitude * (if Kit.touch or Fx.low then 2 else 1)
			s.skip = (s.skip or 0) + 1
			if s.skip < (if far > 240 then 3 elseif far > 150 then 2 else 1) then
				s.even, s.body = even, body
				continue
			end
			s.skip, s.even, s.body = 0, 0, 0
		end
		-- he stands: the even time of the frames; he runs: the time of his body
		s.run = (s.run or 0) + (math.clamp(Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude / 12, 0, 1) - (s.run or 0)) * (1 - math.exp(-even * 20))
		local dt = even + (body - even) * s.run
		local rc = if c and Body.stay[c] then Body.stay[c] else r.CFrame
		local look = rc.LookVector
		look = Vector3.new(look.X, 0, look.Z)
		look = if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis
		local side = Vector3.new(-look.Z, 0, look.X)
		local enemy = hitNow(p)
		if enemy and not enemy.alive then enemy = nil end
		local n = #s.pets
		-- everybody gets own room: the biggest pet of the team decides
		local room = 2
		local span = 0 -- wings reach further than the body
		for _, x in s.pets do room, span = math.max(room, x.rig.wide), math.max(span, x.rig.span or 0) end
		span = math.max(room, math.min(span, room * 1.7))
		local foeR = if enemy then (enemy.r or 4.2 * enemy.s) else 0
		local ringR = math.max(foeR + room + 2.6, n * (room * 2 + 0.8) / (2 * math.pi))
		if s.foe ~= enemy then
			s.foe = enemy
			if enemy then -- places around the enemy in the order the pets come from, so that their ways do not cross
				local list = {}
				for i, x in s.pets do
					local d = x.pos - enemy.cf.Position
					list[i] = { x = x, a = math.atan2(d.Z, d.X) }
				end
				table.sort(list, function(a, b) return a.a < b.a end)
				local first = if list[1] then list[1].a else 0
				for i, q in list do q.x.slot = first + (i - 1) / n * math.pi * 2 end
			end
		end
		for i, x in s.pets do
			if x.film then continue end
			local goal: Vector3
			local face: Vector3? = nil
			if enemy then
				goal = enemy.cf.Position + Vector3.new(math.cos(x.slot) * ringR, 0, math.sin(x.slot) * ringR)
				face = enemy.cf.Position
			else
				-- two on each side, the middle stays free
				local row, col = (i - 1) // 4, (i - 1) % 4
				local out = LANE + span + (col // 2) * (room * 2 + 1)
				goal = rc.Position - look * (2.5 + room * 0.7 + row * (room * 2 + 1) + (col // 2) * room * 0.5) + side * (if col % 2 == 0 then -out else out) - Vector3.new(0, 3 * Config.BodyScale, 0)
			end
			local to = goal - x.pos
			local flat = Vector3.new(to.X, 0, to.Z)
			local d = flat.Magnitude
			local dizzy = os.clock() < (M.dizzy[p] or 0)
			x.daze = math.clamp((x.daze or 0) + (if dizzy then dt / 0.3 else -dt / 0.55), 0, 1) -- softly into the stun and softly out of it
			x.going = d > (if x.going then 0.7 else 2) and not dizzy -- once on its way it goes to the end: no little starts and stops
			if d > (if enemy then 260 else math.max(150, r.AssemblyLinearVelocity.Magnitude * 1.6)) then
				x.pos, x.vel = goal, Vector3.zero -- the player was teleported
				if x.trail then x.trail:Clear() end
			else
				-- soft spring with a dead zone: pets do not twitch when the player only turns around
				local want = if x.going then flat.Unit * math.min((d - 0.5) * 4.2, if enemy then RUN else math.max(RUN + 6, Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude * 1.25 + 6)) else Vector3.zero
				x.vel = x.vel:Lerp(want, 1 - math.exp(-dt * 9))
				x.pos += x.vel * dt
				if enemy and not x.near then x.pos += apart(x.pos, enemy.cf.Position, foeR + x.rig.wide, dt) end
			end
			local v = x.vel.Magnitude
			-- pets walk through trees, rocks and houses: there they are half transparent, softly in and out (painted by Veil)
			local within = Block.inside(x.pos, x.rig.wide * 0.55, x.rig.height, enemy)
			x.through = math.clamp((x.through or 0) + (if within then dt / 0.3 else -dt / 0.45), 0, 1)
			local y = M.ground(Vector3.new(x.pos.X, math.max(x.pos.Y, rc.Position.Y - 4), x.pos.Z)) or math.max(goal.Y, (World.sea or -1e6) - 0.7)
			if not World.river.lava and World.sea and M.ground(x.pos) then y = math.max(y, World.sea - math.min(World.WADE - 0.25, x.rig.height * 0.2)) end -- small ones swim, big ones wade
			if within and y > x.pos.Y + 1.5 then y = x.pos.Y end -- through it, not up onto its roof
			x.pos = Vector3.new(x.pos.X, x.pos.Y + (y - x.pos.Y) * (1 - math.exp(-dt * 14)), x.pos.Z)
			-- close to the enemy: it stays "near" until the pet really leaves, so nothing flickers at the border
			x.near = enemy ~= nil and d < (if x.near then 7 else 2.4)
			local dir = if x.near and face then face - x.pos elseif x.going or v > 2.5 then x.vel elseif face then face - x.pos else look
			if dir.X * dir.X + dir.Z * dir.Z < 0.04 or x.daze > 0.5 then dir = Vector3.new(-math.sin(x.yaw), 0, -math.cos(x.yaw)) end
			local old = x.yaw
			-- the body gets into a turn and out of it softly, it never spins round in one frame
			local off = (math.atan2(-dir.X, -dir.Z) - x.yaw + math.pi) % (2 * math.pi) - math.pi
			local quick = 5 + 4 * math.clamp(v / 6, 0, 1)
			x.rate = (x.rate or 0) + (math.clamp(off * quick, -8, 8) - (x.rate or 0)) * (1 - math.exp(-dt * 16))
			x.yaw += x.rate * dt
			local size = math.max(x.rig.height, 2)
			x.phase += math.min(v / (size * (0.9 + 1.7 * math.clamp(v / 24, 0, 1))), 1.7) * dt -- longer strides when running
			-- the blow: slowly back, fast forward into the enemy, softly home. A blow that has begun is always finished
			local power = x.power -- a special attack has the whole body, see PetPower
			if dizzy or power then x.attack = 0 end
			if (x.near or x.attack > 0) and not dizzy and not power then
				local was = x.attack
				x.attack += dt * (1.55 + 0.25 * math.sin(x.seed))
				local struck = was < 0.46 and x.attack >= 0.46 and enemy ~= nil and x.near
				if struck and p == me and enemy == M.target and (not M.begun or os.clock() - M.told > 0.6) then -- told again and again: the server may have dropped the target
					M.begun, M.told = true, os.clock()
					if M.onStrike then M.onStrike(enemy) end
				end
				if struck and enemy and enemy == M.spar then M.thud(x.pos, 1)
				elseif struck and enemy then M.blow(enemy, x.pos, p == me) end
				if struck and enemy and not Fx.low and (rc.Position - cam).Magnitude < 120 then
					local at = x.pos + (enemy.cf.Position - x.pos) * 0.62
					Fx.burst(Vector3.new(at.X, x.pos.Y + x.rig.height * 0.55, at.Z), Color3.fromRGB(255, 240, 190), 3, 12, 0.9)
				end
				if x.attack >= 1 then x.attack = if x.near then x.attack - 1 else 0 end
			end
			local a = x.attack
			local lunge = 0
			if a > 0 then
				local reach = math.max(2.4, ringR - foeR * 0.8 - x.rig.wide)
				if a < 0.32 then lunge = -1.1 * Fx.smooth(a / 0.32)
				elseif a < 0.46 then lunge = -1.1 + (reach + 1.1) * Fx.smooth((a - 0.32) / 0.14)
				else lunge = reach * (1 - Fx.smooth((a - 0.46) / 0.54)) end
			end
			x.lunge = if a > 0 then lunge else x.lunge * math.exp(-dt * 9) -- a blow that was broken off slides home
			local air = if a > 0.3 and a < 0.7 then math.sin((a - 0.3) / 0.4 * math.pi) * 0.9 else 0
			-- thrown back by the enemy: slides away, hops and comes home
			x.kick += x.push * dt
			x.push *= math.exp(-dt * 7)
			x.kick *= math.exp(-dt * 4)
			x.hop = math.max(0, x.hop - dt * 2.4)
			air += 4 * x.hop * (1 - x.hop) * 2.6
			x.air = (x.air or 0) + (air - (x.air or 0)) * (1 - math.exp(-dt * 22))
			x.tilt = (x.tilt or 0) + ((if power then power.pitch else 0) - (x.tilt or 0)) * (1 - math.exp(-dt * 14))
			x.pace = (x.pace or 0) + (math.clamp(v / 24, 0, 1) - (x.pace or 0)) * (1 - math.exp(-dt * 7)) -- the gait changes softly
			local eye = (x.pos - workspace.CurrentCamera.CFrame.Position).Magnitude
			if x.tag then x.tag.Enabled = eye > 14 and M.veil < 0.98 end -- a name right before the eyes would cover everything
			if x.trail then x.trail.Enabled = eye > 20 and M.veil < 0.25 and (v > 3 or a > 0.3 and a < 0.6 or x.hop > 0) end
			x.joy = math.max(0, x.joy - dt * 0.9)
			local grow = math.clamp((os.clock() - x.born) / 0.45, 0.02, 1)
			grow = 1 + 2.2 * (grow - 1) ^ 3 + 1.2 * (grow - 1) ^ 2
			local turn = (x.turn or 0) + (math.clamp((x.yaw - old) / math.max(dt, 1e-3) / 5, -1, 1) - (x.turn or 0)) * (1 - math.exp(-dt * 8))
			x.turn = turn
			x.rig:pose(CFrame.new(x.pos + x.kick + Vector3.new(0, x.air, 0) + (if power then power.lift else Vector3.zero)) * CFrame.Angles(0, x.yaw, 0) * CFrame.Angles(x.tilt, if power then power.spin else 0, 0) * CFrame.new(0, 0, -x.lunge), { t = t + x.seed, speed = x.pace, phase = x.phase, seed = x.seed, turn = turn, daze = if x.daze > 0 then Fx.smooth(x.daze) else nil, joy = if x.joy > 0 then 1 - x.joy else nil, attack = if power then power.attack elseif x.attack > 0 then x.attack else nil }, parts, frames, grow)
		end
	end
end

-- ---------- stands, pedestals, pens ----------
local stands: { any } = {}
local rings: { [number]: any } = {}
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
	stands, rings, M.spar = {}, {}, nil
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
			s.info = Sign.egg(a, egg.name, L.fmt(egg.price), best.name, best.rarity)
			local glow = Instance.new("Attachment")
			glow.Parent, glow.WorldPosition = workspace.Terrain, at + Vector3.new(0, 1, 0)
			table.insert(stands, { gone = glow })
			Fx.emitter(glow, { Color = ColorSequence.new(Color3.fromHex(egg.color)), Rate = 9, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(70, 70), Size = Fx.puff(0.8), Acceleration = Vector3.new(0, 2, 0) })
		end
	end
	for _, q in w.show do
		local egg = data.eggs[(World.id - 1) * 4 + q[1]]
		local pet = L.pet(egg.pets[q[2]].id)
		local rig = Puppet.new("Pets", pet.id, 2.2, folder)
		if World.folder ~= mine then if rig then rig:destroy() end return end
		if rig then
			local at = O + Vector3.new(q[3], q[4], q[5])
			table.insert(stands, { rig = rig, pos = at, yaw = math.rad(q[6]), seed = q[3] % 17, spin = true })
			Sign.pet(spot(folder, at + Vector3.new(0, rig.height + 3.6, 0)), pet.name, pet.rarity, pet.boost.text)
		end
	end
	-- animals of this world train in the arenas: two fight in the ring, the others watch
	local pool = {}
	for _, p in data.pets do
		if p.world == World.id and (p.rarity == "Common" or p.rarity == "Uncommon" or p.rarity == "Rare") then table.insert(pool, p.id) end
	end
	for i, c in w.pens do
		local at = O + Vector3.new(c[1], c[2] + 2.45, c[3])
		local ring = { at = at, i = i, n = 0, act = i * 0.13, spar = 0, wins = 0, a = nil :: any, b = nil :: any }
		for k = 1, if Fx.low then 2 else 5 do
			local rig = Puppet.new("Pets", pool[(i * 5 + k * 3) % #pool + 1], if k <= 2 then 1.8 else 1.25, folder)
			if World.folder ~= mine then if rig then rig:destroy() end return end
			if rig then
				local s = { rig = rig, pos = at, yaw = 0, seed = i * 3.1 + k, off = false, duel = k <= 2, hop = 0, attack = 0, lunge = 0, shift = Vector3.zero }
				if k > 2 then -- a place in the stands
					local side, row = if k % 2 == 0 then 1 else -1, k % 3
					s.pos = O + Vector3.new(c[1] + side * (28.4 + 3.1 * row), c[2] + 2.5 + 2 * row, c[3] - 2 + (k - 4) * 9)
					s.yaw = math.atan2(-(at.X - s.pos.X), -(at.Z - s.pos.Z))
					;(s :: any).fan = true
				elseif k == 1 then ring.a = s else ring.b = s end
				table.insert(stands, s)
			end
		end
		if ring.a and ring.b then rings[i] = ring end
	end
end
local function lungeAt(a: number, reach: number): number
	return if a <= 0 then 0 elseif a < 0.32 then -1.1 * Fx.smooth(a / 0.32) elseif a < 0.46 then -1.1 + (reach + 1.1) * Fx.smooth((a - 0.32) / 0.14) else reach * (1 - Fx.smooth((a - 0.46) / 0.54))
end
-- my team against the champion of the arena
function M.train(i: number): boolean
	local g = rings[i]
	local s = squads[me]
	if not g or not s or #s.pets == 0 or M.spar then return false end
	M.spar = { cf = CFrame.new(g.at), s = 1, r = g.a.rig.wide, alive = true, ring = i }
	g.spar = 1
	return true
end
function M.trainEnd(i: number, won: boolean)
	local g = rings[i]
	M.spar = nil
	if not g then return end
	g.spar = 0
	if won then
		g.a.hop = 1
		M.celebrate()
		Fx.burst(g.at + Vector3.new(0, 8, 0), Theme.Yellow, 40, 34, 1.8, "star")
		Fx.burst(g.at + Vector3.new(0, 8, 0), Theme.Pink, 40, 34, 1, "stud")
	end
end
-- a blow is heard exactly when the pet touches the enemy. Always the same sound (Fx.hit); only the distance makes it quieter
function M.thud(at: Vector3, loud: number)
	local v = loud * math.clamp(1.15 - (at - workspace.CurrentCamera.CFrame.Position).Magnitude / 110, 0, 1)
	if v > 0.05 then Fx.hit(v) end
end
local lastBlow = 0
function M.blow(b: any, at: Vector3, mine: boolean)
	local now = os.clock()
	if now - lastBlow < (if mine then 0.05 else 0.09) then return end
	lastBlow = now
	M.thud(at, if mine then 1 else 0.5)
	b.struck = now
end
local function stepRings(dt: number, t: number, eye: Vector3)
	for _, g in rings do
		if (g.at - eye).Magnitude > 420 then continue end
		local a, b = g.a, g.b
		local spin = t * 0.22 + g.i
		local dir = Vector3.new(math.cos(spin), 0, math.sin(spin))
		local gap = (a.rig.wide + b.rig.wide) / 2 + 2.2
		local wantA, wantB = g.at + dir * gap, g.at - dir * gap
		local lookA, lookB = wantB, wantA
		if g.spar > 0 then -- the second one steps aside
			wantA, wantB = g.at, g.at + Vector3.new(0, 0, -16)
			lookB = g.at
			local foe = M.foe(M.spar, g.n)
			if foe then lookA = foe.pos end
		end
		local k = 1 - math.exp(-dt * 4)
		a.pos, b.pos = a.pos:Lerp(wantA, k), b.pos:Lerp(wantB, k)
		for _, q in { { a, lookA }, { b, lookB } } do
			local s, d = q[1], q[2] - q[1].pos
			if Vector3.new(d.X, 0, d.Z).Magnitude > 0.5 then s.yaw = angle(s.yaw, math.atan2(-d.X, -d.Z), 1 - math.exp(-dt * 5)) end
			s.hop = math.max(0, s.hop - dt * 2.2)
		end
		local was = g.act
		g.act += dt / 1.5
		local hitter, other = if g.n % 2 == 0 or g.spar > 0 then a else b, if g.n % 2 == 0 then b else a
		if was < 0.46 and g.act >= 0.46 then
			if g.spar == 0 then other.hop = 1 end
			M.thud(g.at, if g.spar > 0 then 0.9 else 0.55)
			if (g.at - eye).Magnitude < 130 and not Fx.low then Fx.burst(g.at + Vector3.new(0, 4, 0), Color3.fromRGB(255, 240, 190), 4, 14, 1) end
		end
		a.attack, b.attack = 0, 0
		if g.act >= 1 then g.act = 0; g.n += 1 else hitter.attack = g.act end
		a.lunge, b.lunge = lungeAt(a.attack, 3), lungeAt(b.attack, 3)
	end
end
function M.stepStands(dt: number, t: number, at: Vector3, parts: { BasePart }, frames: { CFrame })
	stepRings(dt, t, at)
	for _, s in stands do
		if not s.rig or s.off then continue end
		-- everything lives up to the horizon; the farther it is, the fewer frames it gets
		local far = (s.pos - at).Magnitude
		if far > 900 then continue end
		s.skip = (s.skip or 0) + 1
		if s.skip < (if far < 180 then 1 elseif far < 380 then 3 else 7) * (if Fx.low then 2 else 1) then
			s.late = (s.late or 0) + dt
			continue
		end
		local dt = dt + (s.late or 0)
		s.skip, s.late = 0, 0
		if s.egg then
			local h, rx, rz, sq = Anim.egg(t, s.seed)
			local k = 1 + (sq - 1)
			s.rig:pose(CFrame.new(s.pos + Vector3.new(0, h * 1.4, 0)) * CFrame.Angles(0, t * 0.8 + s.seed, 0) * CFrame.Angles(rx, 0, rz), { t = 0, speed = 0, phase = 0, seed = 0 }, parts, frames, k)
		elseif s.spin then
			s.rig:pose(CFrame.new(s.pos) * CFrame.Angles(0, t * 0.55 + s.seed, 0), { t = t + s.seed * 9, speed = 0, phase = 0, seed = s.seed }, parts, frames)
		elseif s.duel then
			local hop = 4 * s.hop * (1 - s.hop)
			s.rig:pose(CFrame.new(s.pos + Vector3.new(0, hop * 2.4, 0)) * CFrame.Angles(0, s.yaw, 0) * CFrame.new(0, 0, hop * 1.6 - s.lunge), { t = t + s.seed * 5, speed = 0, phase = 0, seed = s.seed, attack = if s.attack > 0 then s.attack else nil }, parts, frames)
		else -- the crowd: jumps for joy now and then
			local q = (t * 0.17 + s.seed * 0.37) % 1
			s.rig:pose(CFrame.new(s.pos) * CFrame.Angles(0, s.yaw, 0), { t = t + s.seed * 5, speed = 0, phase = 0, seed = s.seed, joy = if q > 0.7 then (q - 0.7) / 0.3 else nil }, parts, frames)
		end
	end
end
return M
