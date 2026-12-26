--!strict
-- The server owns coins, pets, breakable health and purchases. The world itself is drawn by every player's device.
local Players, RS, Market, Http = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("MarketplaceService"), game:GetService("HttpService")
local Shared = script.Parent.Parent.Shared
local Config, L, Places = require(Shared.Config), require(Shared.Logic), require(Shared.Places)
local Mut = require(Shared.Mutations)
local Core, Store = require(script.Parent.Core), require(script.Parent.Store)
local DataFolder = RS:WaitForChild("Data")
local Data = require(DataFolder:WaitForChild("Data") :: ModuleScript) :: any
L.init(Data)
local Worlds: { any } = {}
for i = 1, 5 do Worlds[i] = require(DataFolder:WaitForChild("World" .. i) :: ModuleScript) end

local Net = Instance.new("Folder")
Net.Name = "Net"
-- the models of the map are felt only by the eyes of the names (ui/Sign.luau), by nothing else
local Groups = game:GetService("PhysicsService")
Groups:RegisterCollisionGroup("Scene")
Groups:RegisterCollisionGroup("Sight")
Groups:CollisionGroupSetCollidable("Scene", "Default", false)
Groups:CollisionGroupSetCollidable("Scene", "Scene", false)
-- 16 players share one server: they walk through each other, nobody is pushed off a treadmill or shut in at an egg
Groups:RegisterCollisionGroup("People")
Groups:CollisionGroupSetCollidable("People", "People", false)
Groups:CollisionGroupSetCollidable("People", "Scene", false)
local Act = Instance.new("RemoteFunction"); Act.Name = "Act"; Act.Parent = Net
local Push = Instance.new("RemoteEvent"); Push.Name = "Push"; Push.Parent = Net
local Target = Instance.new("RemoteEvent"); Target.Name = "Target"; Target.Parent = Net
Net.Parent = RS

-- a hidden floor under every spawn, so nobody falls while their world is still being built
for w, world in Worlds do
	local pad = Instance.new("Part")
	pad.Name, pad.Anchored, pad.Transparency, pad.Size = "SpawnFloor" .. w, true, 1, Vector3.new(90, 4, 60)
	pad.CFrame = CFrame.new(Places.spawn(world, w) - Vector3.new(0, 6.0, 0)) -- top is level with the hub floor
	pad.CanQuery = false
	pad.Parent = workspace
end

type P = { s: any, save: boolean, joined: number, target: { number }?, nextHit: number, toy: any, hatch: any, calls: number, callT: number, dirty: boolean, best: number, minute: number, trip: number?, stun: number?, special: any, quiet: number?, hurt: number?, bitten: boolean?, herds: any }
local all: { [Player]: P } = {}
local boards: { [string]: { any } } = {}
local Hunt: any = {} -- see hunting()
local eventEnd = 0
local rng = Random.new()
local now = os.time

-- ---------- breakables ----------
type B = { hp: number, max: number, kind: string, zone: number, pos: Vector3, by: { [Player]: number }, back: number, hunt: Player?, till: number?, bit: number?, bites: number?, crew: { [number]: boolean }?, size: number?, mut: string?, over: number? }
local breaks: { { B } } = {}
-- an enemy comes back, now and then in the colours of a mutation: tougher and worth more
local function wake(w: number, b: B)
	if b.kind == "PiggyBank" then
		b.mut = if rng:NextNumber() < Config.Foe.mut then Mut.sure(rng:NextNumber()) else nil
		b.max = L.zone(w, b.zone).hp * Config.Breakables.PiggyBank.hp * L.foe(w, b.zone, b.mut)
	end
	b.back, b.hp, b.over = 0, b.max, nil
end
for w, world in Worlds do
	breaks[w] = {}
	for i, b in world.br do
		local hp = L.zone(w, b[6]).hp * Config.Breakables[b[1]].hp
		breaks[w][i] = { hp = hp, max = hp, kind = b[1], zone = b[6], pos = Places.Offset[w] + Vector3.new(b[2], b[3], b[4]), by = {}, back = 0 }
		wake(w, breaks[w][i])
	end
end
-- the last entry of every world is its boss: it sleeps (back = never) until the clock below calls it
local Foes = require(script.Parent.Parent.Shared.Foes)
local Herd = game:GetService("ServerStorage"):WaitForChild("Foes") -- gen/foes300.py
type Boss = { i: number, next: number, till: number, spot: number, act: number, turn: number }
local bosses: { Boss } = {}
for w in Worlds do
	table.insert(breaks[w], { hp = 0, max = 1, kind = "Boss", zone = 1, pos = Places.Offset[w], by = {}, back = math.huge })
	bosses[w] = { i = #breaks[w], next = 0, till = 0, spot = 1, act = 0, turn = 0 }
end
local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function inWorld(w: number, name: string, ...: any)
	for p, d in all do
		if d.s.world == w then Push:FireClient(p, name, ...) end
	end
end

-- ---------- player state ----------
local function tag(x: any): string return x.id .. ":" .. x.tier .. ":" .. (x.mut or "") .. ":" .. (x.size or "") end
local function look(p: Player, d: P)
	local t = {}
	for _, x in L.team(d.s) do table.insert(t, tag(x)) end
	p:SetAttribute("Pets", table.concat(t, ","))
	p:SetAttribute("World", d.s.world)
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		(ls:FindFirstChild("Coins") :: StringValue).Value = L.fmt(d.s.coins);
		(ls:FindFirstChild("Rebirths") :: IntValue).Value = d.s.rebirths
	end
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = L.walk(d.s, d.s.world, d.s.zone, now()) end
end
local function sync(p: Player, d: P)
	if Store.rich then
		if d.s.coins < Config.StudioCoins / 1000 then d.s.coins = Config.StudioCoins end
		if d.s.gems < Config.StudioGems / 1000 then d.s.gems = Config.StudioGems end
	end
	Core.today({ now = now() } :: any, d.s)
	d.dirty = false
	Push:FireClient(p, "State", d.s, now(), now() - d.joined)
	look(p, d)
end
local function near(p: Player, what: string, w: number, i: number): boolean
	local r = root(p)
	if not r then return false end
	local at = r.Position - Places.Offset[w]
	local world = Worlds[w]
	if what == "Egg" then
		local e = world.eggs[i]
		return (Vector3.new(e[2], e[3], e[4]) - at).Magnitude < Config.HatchRange + 12
	end
	if what == "Pen" then
		local e = world.pens[i]
		return e ~= nil and (Vector3.new(e[1], e[2], e[3]) - at).Magnitude < 60
	end
	if what == "Peak" then return at.Y > 80 end
	local n = 0
	for _, q in world.props do
		local kind = world.kinds[q[1]]
		if kind == what or (what == "Cave" and string.sub(kind, 1, 4) == "Cave") then
			n += 1
			if (i == 0 or n == i) and (Vector3.new(q[2], q[3], q[4]) - at).Magnitude < (if what == "Cannon" then 320 else 75) then return true end
		end
	end
	return false
end

-- the bodies for the stands of the spawn: whoever leads a table now. The players place and move their own copies
local shown = Instance.new("Folder")
shown.Name, shown.Parent = "Leaders", game:GetService("ReplicatedStorage")
local function body(name: string, user: number)
	local ok, model = pcall(function()
		local desc = if user > 0 then Players:GetHumanoidDescriptionFromUserIdAsync(user) else Instance.new("HumanoidDescription")
		if user <= 0 then -- nobody leads yet: a golden statue keeps the place
			local gold, dark = Color3.fromRGB(255, 200, 74), Color3.fromRGB(214, 150, 40)
			desc.HeadColor, desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = gold, dark, gold, gold, dark, dark
		end
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R6)
	end)
	if not ok or not model then return end -- next time
	local old = shown:FindFirstChild(name)
	if old then old:Destroy() end
	model.Name = name
	model:SetAttribute("User", user)
	model.Parent = shown
end
local function leaders()
	if not shown:FindFirstChild("Nobody") then body("Nobody", 0) end
	for _, b in Config.Boards do
		local top = (boards[b.id] or {})[1]
		local now_ = shown:FindFirstChild(b.id)
		if top and (not now_ or now_:GetAttribute("User") ~= top.id) then body(b.id, top.id) end
	end
end
task.spawn(leaders)

-- everybody gets an own place at the spawn: the middle first, then around it
local SPOTS = {}
for _, z in { 0, 7, -7 } do for _, x in { 0, -8, 8, -16, 16 } do table.insert(SPOTS, Vector3.new(x, 0, z)) end end
table.insert(SPOTS, Vector3.new(0, 0, 14))
local function place(p: Player, w: number): Vector3
	local mid = Places.spawn(Worlds[w], w)
	for _, o in SPOTS do
		local free = true
		for q in all do
			local r = q ~= p and root(q)
			if r and (r.Position - mid - o).Magnitude < 6 then free = false break end
		end
		if free then return mid + o end
	end
	return mid
end
local function person(c: Instance)
	for _, o in c:GetDescendants() do if o:IsA("BasePart") then o.CollisionGroup = "People" end end
	c.DescendantAdded:Connect(function(o) if o:IsA("BasePart") then o.CollisionGroup = "People" end end)
end
local looks: { [Player]: any } = setmetatable({}, { __mode = "k" }) :: any -- how he looks, true while Roblox is asked
local function character(p: Player)
	local d = all[p]
	if not d then return end
	-- classic six-part bodies for everybody
	local desc: HumanoidDescription? = nil
	local t = os.clock()
	while looks[p] == true and os.clock() - t < 5 do task.wait() end -- asked for when he joined
	if typeof(looks[p]) == "Instance" then desc = looks[p] looks[p] = nil else pcall(function() desc = Players:GetHumanoidDescriptionFromUserIdAsync(math.max(p.UserId, 1)) end) end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc or Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	end)
	if not p.Parent then return end
	local at = CFrame.new(place(p, d.s.world) + Vector3.new(0, 3 * (Config.BodyScale - 1), 0)) * CFrame.Angles(0, math.rad(rng:NextInteger(-25, 25)), 0)
	if ok and model and model:FindFirstChild("Torso") then
		model.Name = p.Name
		model:ScaleTo(Config.BodyScale)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and not hum:FindFirstChildOfClass("Animator") then Instance.new("Animator").Parent = hum end
		person(model)
		local old = p.Character
		p.Character = model
		model:PivotTo(at)
		model.Parent = workspace
		if old then old:Destroy() end
	else
		p:LoadCharacterAsync()
		if p.Character then person(p.Character); p.Character:PivotTo(at) end
	end
	local c = p.Character
	if not c then return end
	local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if h then
		h.JumpPower, h.UseJumpPower = 66, true
		h.CameraOffset = Vector3.new(0, 1.5 * (Config.BodyScale - 1) + 0.6, 0)
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		d.quiet = os.clock() + 12 -- nobody hunts him right after he has come
		h.Died:Once(function()
			if d.bitten and all[p] == d then -- beaten by an enemy: a part of the coins is gone
				local lost = math.floor(d.s.coins * Config.Hunt.lose)
				d.s.coins -= lost
				d.dirty = true
				Push:FireClient(p, "Fell", lost)
				task.wait(1)
			end
			d.bitten = nil
			task.wait(2)
			if p.Parent then character(p) end
		end)
	end
	look(p, d)
end

local function passes(p: Player, d: P)
	local answers, open = {}, 0 -- all at once: nobody waits for nine answers one after another
	for i, g in Config.Passes do
		if g.id == 0 then continue end
		open += 1
		task.spawn(function()
			answers[i] = table.pack(pcall(function() return Market:UserOwnsGamePassAsync(p.UserId, g.id) end))
			open -= 1
		end)
	end
	while open > 0 do task.wait() end
	for i, g in Config.Passes do
		if g.id ~= 0 then
			local ok, own = answers[i][1], answers[i][2]
			-- Roblox says that the maker of the game owns every pass. Fast Hatch would show the maker the eggs twice as fast as everybody sees them
			if g.key == "Fast" and game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId then own = false end
			if ok and own then Core.own(d.s, g, now()) elseif ok then d.s.passes[g.key] = nil end
		else
			d.s.passes[g.key] = nil
		end
	end
end
local function join(p: Player)
	if all[p] then return end
	looks[p] = true
	task.spawn(function()
		local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserIdAsync(math.max(p.UserId, 1)) end)
		looks[p] = if ok then desc else nil
	end)
	local s, can = Store.load(p.UserId, now())
	if not p.Parent then
		if s and can then Store.save(p.UserId, s, true) end
		return
	end
	if not s then p:Kick(can) return end
	s.gifts = {}
	local d: P = { s = s, save = can, joined = now(), nextHit = 0, toy = {}, hatch = {}, calls = 0, callT = 0, dirty = true, best = 0, minute = now() }
	if not s.unlocked[s.world .. "1"] then s.world = 1 end
	local ls = Instance.new("Folder"); ls.Name = "leaderstats"
	local a = Instance.new("StringValue"); a.Name = "Coins"; a.Parent = ls
	local b = Instance.new("IntValue"); b.Name = "Rebirths"; b.Parent = ls
	ls.Parent = p
	passes(p, d)
	-- decided now, before the client asks for the first time: it learns it with its first call and prepares the right welcome
	local gift, secret, long = L.comeback(s, now(), rng:NextNumber())
	if game:GetService("RunService"):IsStudio() and Config.StudioReturn ~= "" then
		gift, secret, long = L.scale(s) * 60, nil, true
		if Config.StudioReturn == "secret" then for _, q in Data.pets do if q.world == s.world and q.rarity == "Secret" then gift, secret = 0, q.id end end end
	end
	if gift > 0 then Core.coins(s, gift) end
	if secret then -- it is in the save at once, so leaving during the film loses nothing; it joins the team when the film has shown it
		local fresh = not s.index[secret .. 1]
		local mut, size = Mut.roll(rng:NextNumber(), L.boost(s, "luck", s.world, 1, now())), Mut.rollSize(rng:NextNumber())
		if mut then L.bump(s, "mut", 1) end
		local pet = L.give(s, secret, string.sub(Http:GenerateGUID(false), 1, 13), 1, mut, size)
		pet.eq = false
		d.toy.meteor = { id = secret, mut = mut, size = size, new = fresh }
		d.toy.comet = pet
	end
	s.last = now()
	d.toy.offline, d.toy.long = gift, long
	all[p] = d
	character(p)
	sync(p, d)
end
local function leave(p: Player)
	local d = all[p]
	if not d then return end
	all[p] = nil
	for _, list in breaks do
		for _, b in list do b.by[p] = nil end
	end
	d.s.last = now()
	d.s.playtime += now() - d.joined
	if d.save then Store.save(p.UserId, d.s, true) end
end
Players.CharacterAutoLoads = false
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, p in Players:GetPlayers() do task.spawn(join, p) end
game:BindToClose(function()
	local n = 0
	for p in all do
		n += 1
		task.spawn(function() leave(p); n -= 1 end)
	end
	local t = os.clock()
	while n > 0 and os.clock() - t < 25 do task.wait(0.2) end
end)

-- ---------- requests ----------
Act.OnServerInvoke = function(p: Player, name: any, ...: any): ...any
	local d = all[p]
	if not d then return false, "Loading..." end
	local t = os.clock()
	if t - d.callT > 1 then d.callT, d.calls = t, 0 end
	d.calls += 1
	if d.calls > 15 then return false, "Too fast" end
	if name == "Hello" then -- what the client needs when it has just started
		sync(p, d)
		return true, nil, { boards = boards, offline = d.toy.offline or 0, long = d.toy.long, meteor = d.toy.meteor, event = eventEnd }
	end
	if name == "Herd" then -- the models of the enemies of one zone, they are too many to be sent to everybody at the start
		local w, z = ...
		local list = type(w) == "number" and type(z) == "number" and w % 1 == 0 and z % 1 == 0 and w >= 1 and w <= 5 and z >= 1 and z <= 4 and w == d.s.world and Foes.list(w, z)
		local key = tostring(w) .. tostring(z)
		d.herds = d.herds or {}
		if not list or t - (d.herds[key] or -9) < 1.5 then return false end
		d.herds[key] = t
		local out = {}
		for _, n in list do
			local v = Herd:FindFirstChild(n)
			if v then out[n] = v.Value end
		end
		return true, nil, out
	end
	if name == "Landed" then -- the film with the secret pet is over
		local pet = d.toy.comet
		if not pet then return false end
		d.toy.comet, d.toy.meteor = nil, nil
		if table.find(d.s.pets, pet) and #L.team(d.s) < L.slots(d.s) then pet.eq = true end
		sync(p, d)
		return true
	end
	if name == "Trip" then -- the others in this world see how somebody flies away or lands
		local stage, zone = ...
		if stage ~= "go" and stage ~= "land" and stage ~= "hop" then return false end
		zone = if type(zone) == "number" and zone % 1 == 0 and zone >= 0 and zone <= 4 then zone else 0
		if t - (d.trip or -99) < 1.5 then return false end
		d.trip = t
		for q, e in all do if q ~= p and e.s.world == d.s.world then Push:FireClient(q, "Trip", p, stage, d.s.world, zone) end end
		return true
	end
	if name == "Stun" then -- the attack of a boss has caught this player or only the pets: they cannot fight for a moment, the others see the stars
		local b = breaks[d.s.world][bosses[d.s.world].i]
		if b.back ~= 0 or t - (d.stun or -99) < 0.8 then return false end
		d.stun = t
		d.nextHit = math.max(d.nextHit, t + Config.BossActs.stun)
		for q, e in all do if q ~= p and e.s.world == d.s.world then Push:FireClient(q, "Stunned", p, (...) == true) end end
		return true
	end
	if name == "Bite" then return Hunt.bite(p, d, (...)) end -- an enemy that hunts him has reached him
	if name == "World" then -- health of everything in the current world
		local out: any, muts = {}, {}
		for i, b in breaks[d.s.world] do
			if b.kind == "Boss" then continue end
			if b.back > 0 then out[tostring(i)] = 0 elseif b.hp < b.max then out[tostring(i)] = b.hp / b.max end
			if b.mut then muts[tostring(i)] = b.mut end
		end
		local q = bosses[d.s.world]
		local b = breaks[d.s.world][q.i]
		if b.back == 0 then out.boss = { q.i, b.zone, q.spot, q.till, b.hp / b.max } end
		out.muts = muts
		return true, nil, out
	end
	local env: Core.Env = {
		now = now(), session = now() - d.joined, random = function() return rng:NextNumber() end,
		uid = function() return string.sub(Http:GenerateGUID(false), 1, 13) end,
		near = function(what, w, i) return near(p, what, w, i) end,
		buy = function(kind, id) if kind == "pass" then Market:PromptGamePassPurchase(p, id) else Market:PromptProductPurchase(p, id) end end,
		toy = d.toy,
	}
	if name == "Hatch" then
		local wait = Config.HatchTime * (if d.s.settings.skip then 0.45 else 1) * (if d.s.passes.Fast then 0.5 else 1)
		if t - (d.hatch.clock or -99) < wait * 0.9 then return false, "Wait a moment" end
		local ok, msg, extra = Core.act(env, d.s, name, ...)
		if ok then d.hatch.clock = t end
		sync(p, d)
		return ok, msg, extra
	end
	local ok, msg, extra = Core.act(env, d.s, name, ...)
	if ok then
		if name == "Travel" then d.target = nil end
		sync(p, d)
	end
	return ok, msg, extra
end
Target.OnServerEvent:Connect(function(p: Player, i: any)
	local d = all[p]
	if not d then return end
	if type(i) ~= "number" or not breaks[d.s.world][i] then d.target = nil return end
	d.target = { d.s.world, i }
end)

-- ---------- enemies that hunt a player. Where they stand is known to the clients (client/Roam): here is only who hunts whom ----------
local function release(w: number, i: number, b: B)
	local p = b.hunt
	if not p then return end
	b.hunt = nil
	local d = all[p]
	if d then d.quiet = os.clock() + rng:NextNumber(Config.Hunt.rest[1], Config.Hunt.rest[2]) end
	inWorld(w, "Hunt", i, nil)
end
local function hunting()
	local H, t = Config.Hunt, os.clock()
	local busy: { [Player]: boolean } = {}
	for w, list in breaks do
		for i, b in list do
			local p = b.hunt
			if not p then continue end
			local d, r = all[p], root(p)
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if not d or d.s.world ~= w or not r or not h or h.Health <= 0 or b.back > 0 or t > (b.till or 0) or (r.Position - b.pos).Magnitude > H.leash then release(w, i, b) else busy[p] = true end
		end
	end
	for p, d in all do
		local r = root(p)
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if not r or not h or h.Health <= 0 then continue end
		if h.Health < h.MaxHealth and t - (d.hurt or -99) > H.calm then
			h.Health = math.min(h.Health + H.heal, h.MaxHealth)
			Push:FireClient(p, "Health", h.Health / h.MaxHealth, false)
		end
		if busy[p] or t < (d.quiet or 0) or (d.s.stats.foe or 0) < H.after or rng:NextNumber() > H.chance then continue end
		local w = d.s.world
		local near = {}
		for i, b in breaks[w] do
			if b.kind == "PiggyBank" and b.back == 0 and not b.hunt and b.hp == b.max and d.s.unlocked[w .. "" .. b.zone] and (r.Position - b.pos).Magnitude < H.see then table.insert(near, i) end
		end
		if #near > 0 then
			local i = near[rng:NextInteger(1, #near)]
			breaks[w][i].hunt, breaks[w][i].till, breaks[w][i].bites = p, t + H.time, 0
			inWorld(w, "Hunt", i, p)
		end
	end
end
function Hunt.bite(p: Player, d: P, i: any): boolean
	local b = if type(i) == "number" then breaks[d.s.world][i] else nil
	local t, r = os.clock(), root(p)
	local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if not b or b.hunt ~= p or b.back > 0 or t - (b.bit or -99) < 0.6 or not r or not h or h.Health <= 0 then return false end
	b.bit, d.hurt, b.bites = t, t, (b.bites or 0) + 1
	d.bitten = h.Health <= Config.Hunt.damage
	Push:FireClient(p, "Health", math.max(h.Health - Config.Hunt.damage, 0) / h.MaxHealth, true)
	h.Health = math.max(h.Health - Config.Hunt.damage, 0)
	if (b.bites or 0) >= Config.Hunt.bites then release(d.s.world, i, b) end -- enough: nobody is beaten by a single hunt
	return true
end

-- ---------- fighting ----------
-- who did the most damage to a boss (of those who are still in its world)
local function leader(w: number, b: B): Player?
	local best, most = nil :: Player?, 0
	for p, x in b.by do
		local d = all[p]
		if d and d.s.world == w and x > most then best, most = p, x end
	end
	return best
end
-- the more players in a world, the sooner everything comes back: with 16 of them three times as fast
local function crowd(w: number): number
	local n = 0
	for _, d in all do if d.s.world == w then n += 1 end end
	return 1 + math.max(n - 1, 0) / 7.5
end
local function reward(w: number, i: number, b: B)
	local sum = 0
	for _, x in b.by do sum += x end
	local top = if b.kind == "Boss" then leader(w, b) else nil
	local event = now() < eventEnd
	for p, x in b.by do
		local d = all[p]
		if d and d.s.world == w then -- a boss counts for everybody who has hurt it
			L.bump(d.s, "smash", 1)
			local what = if b.kind == "PiggyBank" then "foe" elseif b.kind == "Boss" then "boss" elseif b.kind == "Chest" or b.kind == "ChestSecret" then "chest" else nil
			if what then L.bump(d.s, what, 1) end
			d.dirty = true
		end
		if top and top ~= p then -- the whole loot of a boss belongs to the best one
			if d and d.s.world == w then Push:FireClient(p, "Note", top.DisplayName .. " did the most damage and gets the loot", false) end
		elseif d and d.s.world == w then
			local share = if top then 1 else math.clamp(x / sum, 0.25, 1)
			local coins = L.reward(d.s, b.kind, w, b.zone, now(), event) * share * (if b.kind == "PiggyBank" then L.foe(w, b.zone, b.mut) * (1 + Config.Foe.bonus * math.min(math.log(b.over or 1, 2) / 3, 1)) else 1)
			Core.coins(d.s, coins)
			local gems = 0
			if rng:NextNumber() < Config.GemChance * (if b.kind == "Chest" or b.kind == "ChestSecret" then 12 else 1) then
				gems = math.ceil((if b.kind == "ChestSecret" then 25 elseif b.kind == "Chest" then 8 else 1) * L.boost(d.s, "gems", w, b.zone, now()))
				d.s.gems += gems
			end
			local pet: string?, fresh, mut, size = nil, false, nil :: string?, nil :: string?
			if b.kind == "Boss" then
				gems = math.ceil(Config.Boss.gems * 1.6 * L.boost(d.s, "gems", w, b.zone, now()))
				d.s.gems += gems
				do
					local r = rng:NextNumber()
					local rarity = if r < Config.Boss.mythic then "Mythic" elseif r < Config.Boss.mythic + Config.Boss.secret then "Secret" else nil
					for _, q in Data.pets do
						if q.world == w and q.rarity == rarity then
							pet, fresh = q.id, not d.s.index[q.id .. 1]
							mut = Mut.roll(rng:NextNumber(), L.boost(d.s, "luck", w, b.zone, now()))
							size = Mut.rollSize(rng:NextNumber())
							if mut then L.bump(d.s, "mut", 1) end
							L.give(d.s, q.id, string.sub(Http:GenerateGUID(false), 1, 13), 1, mut, size)
						end
					end
				end
			end
			d.dirty = true
			Push:FireClient(p, "Reward", i, coins, gems, pet, fresh, mut, size)
			if pet then task.delay(0.6, function() if all[p] == d then sync(p, d) end end) end -- after the message: the player sees the pet in the film first
		end
		if d and d.target and d.target[1] == w and d.target[2] == i then d.target = nil end
	end
	b.by = {}
	b.hp = 0
	b.back = if b.kind == "Boss" then math.huge else now() + Config.Breakables[b.kind].respawn / crowd(w)
	if b.kind == "Boss" then bosses[w].next = now() + Config.Boss.every end
	inWorld(w, "Break", i)
end
local function hurt(p: Player, w: number, i: number, b: B, power: number, crit: boolean, big: number?)
	if b.kind == "Boss" and b.crew and not b.crew[p.UserId] then -- it gets stronger with everybody who really fights, not with those who only stand in the world. Its bar does not jump
		local n = b.size or 0
		local k = if n > 0 then (1 + 0.6 * n) / (1 + 0.6 * (n - 1)) else 1
		b.hp, b.max, b.size, b.crew[p.UserId] = b.hp * k, b.max * k, n + 1, true
	end
	if b.kind == "Boss" then power = math.min(power, b.max / Config.Boss.hits * (big or (if crit then 1.5 else 1))) end -- a boss is a real fight even for the strongest team; `big`: a special attack
	if b.kind == "PiggyBank" then -- the very first enemies of a new player fall quickly
		local d = all[p]
		if d and (d.s.stats.foe or 0) < Config.Foe.first then power *= L.foe(w, b.zone, b.mut) end
		-- even the strongest team needs Config.Foe.hits hits: an enemy always has time to fight back. Too much strength is paid in coins, see reward
		local cap = b.max / (if d and (d.s.stats.foe or 0) < Config.Foe.first then 3 elseif b.mut then Config.Foe.hits + 3 else Config.Foe.hits) * (if crit then 1.5 else 1)
		if power > cap then b.over = math.max(b.over or 1, power / cap); power = cap end
	end
	local dmg = math.min(power, b.hp)
	b.hp -= dmg
	b.by[p] = (b.by[p] or 0) + dmg
	if b.hunt then release(w, i, b) end -- the pets are here: it lets the player go
	local top = if b.kind == "Boss" then leader(w, b) else nil
	inWorld(w, "Hit", i, b.hp / b.max, dmg, crit, p, top and top.DisplayName)
	if b.hp <= b.max * 1e-9 then reward(w, i, b) end
end
-- Legendary and Secret pets have a special attack against a boss: everybody sees it, the damage comes when it lands
local function special(p: Player, d: P, w: number, i: number, b: B, t: number)
	local till = bosses[w].till
	if not d.special or d.special.till ~= till then d.special = { till = till, free = t + 2.5, at = {} } end
	local list = d.special
	if t < list.free then return end
	for _, x in L.team(d.s) do
		local rarity = L.pet(x.id).rarity
		local c = if rarity == "Legendary" or rarity == "Secret" then Config.Special[rarity] else nil
		if c and t >= (list.at[x.uid] or 0) then
			list.at[x.uid], list.free = t + c.every, t + Config.Special.gap
			inWorld(w, "Special", i, p, tag(x), rarity)
			task.delay(c.hit, function()
				if all[p] ~= d or d.s.world ~= w or b.back ~= 0 or bosses[w].till ~= till then return end
				hurt(p, w, i, b, L.petPower(x) * L.boost(d.s, "dmg", w, b.zone, now()) * c.mult, true, 4)
			end)
			return
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.1)
		local t = os.clock()
		for p, d in all do
			local g = d.target
			if g and t >= d.nextHit then
				local w, i = g[1], g[2]
				local b, r = breaks[w][i], root(p)
				if w ~= d.s.world or b.back > 0 or not r then
					d.target = nil
					if w == d.s.world and b.back > 0 then Push:FireClient(p, "Gone", i) end -- the player still saw it standing
				elseif not d.s.unlocked[w .. "" .. b.zone] then
					d.target = nil
					Push:FireClient(p, "Locked", w, b.zone)
				elseif L.teamPower(d.s) > 0 and (r.Position - b.pos).Magnitude <= Config.HitRange * 1.35 + (if b.kind == "PiggyBank" then 40 else 0) then -- an enemy may have walked away from its place
					d.nextHit = t + Config.HitTime / L.boost(d.s, "speed", w, b.zone, now())
					local crit = rng:NextNumber() < math.min(L.boost(d.s, "crit", w, b.zone, now()) - 0.95, 0.75)
					hurt(p, w, i, b, L.damage(d.s, w, b.zone, now()) * (if crit then Config.CritMult else 1), crit)
					if b.kind == "Boss" and b.back == 0 then special(p, d, w, i, b, t) end
				end
			end
		end
	end
end)
-- respawn, coins to the screen, saving, events, boards
task.spawn(function()
	local tick = 0
	local nextEvent = now() + Config.EventEvery
	while true do
		task.wait(0.5)
		tick += 1
		local t = now()
		hunting()
		for w, list in breaks do
			for i, b in list do
				if b.back > 0 and t >= b.back then
					wake(w, b)
					inWorld(w, "Back", i, b.mut)
				end
			end
		end
		for p, d in all do
			if L.rescue(d.s) then d.dirty = true end
			if Core.today({ now = t } :: any, d.s) then sync(p, d) end
			if t - d.minute >= 60 then d.minute = t; L.bump(d.s, "play", 1); d.dirty = true end
			if d.dirty then
				d.dirty = false
				Push:FireClient(p, "Money", d.s.coins, d.s.gems, d.s.total, d.s.stats, d.s.quests)
				look(p, d)
			end
		end
		for w, q in bosses do
			local b = breaks[w][q.i]
			local here, open = 0, {}
			for _, d in all do
				if d.s.world == w then
					here += 1
					for z = 1, 4 do if d.s.unlocked[w .. "" .. z] then open[z] = true end end
				end
			end
			if b.back == 0 and os.clock() >= q.act then -- a big attack against somebody who is near
				q.act = os.clock() + Config.BossActs.from + rng:NextNumber() * (Config.BossActs.to - Config.BossActs.from)
				local near = {}
				for p, d in all do
					local r = d.s.world == w and root(p)
					if r and (r.Position - b.pos).Magnitude < Config.BossActs.range then table.insert(near, p) end
				end
				if #near > 0 then
					local list = Config.BossActs.list[w]
					q.turn = q.turn % #list + 1
					inWorld(w, "BossAct", q.i, list[q.turn], near[rng:NextInteger(1, #near)], rng:NextInteger(1, 1000000))
				end
			end
			if b.back == 0 then -- it leaves when its time is over and nobody hurts it
				if here == 0 or (t >= q.till and (next(b.by) == nil or t >= q.till + 120)) then
					b.back, b.by, q.next = math.huge, {}, t + Config.Boss.every
					inWorld(w, "BossGone", q.i)
				end
			elseif here == 0 then -- the clock goes on: leaving the world and coming back does not call the boss sooner
				if q.next > 0 then q.next = math.max(q.next, t + 60) end
			elseif q.next == 0 then q.next = t + Config.Boss.first
			elseif t >= q.next then
				local list = {}
				for z in open do table.insert(list, z) end
				b.zone = if #list > 0 then list[rng:NextInteger(1, #list)] else 1
				q.spot = rng:NextInteger(1, #Foes.Spots[w][b.zone])
				local at = Foes.Spots[w][b.zone][q.spot]
				b.pos = Places.Offset[w] + Vector3.new(at[1], at[2], at[3])
				b.max = L.zone(w, b.zone).hp * Config.Breakables.Boss.hp * L.foe(w, b.zone) / 2
				b.crew, b.size = {}, 0
				b.hp, b.by, b.back, q.till = b.max, {}, 0, t + Config.Boss.stay
				q.act = os.clock() + 7
				inWorld(w, "Boss", q.i, b.zone, q.spot, q.till, 1)
			end
		end
		if t >= nextEvent then
			nextEvent, eventEnd = t + Config.EventEvery, t + Config.EventTime
			Push:FireAllClients("Event", eventEnd)
		end
		if tick % 240 == 0 then
			for p, d in all do
				if d.save then
					task.spawn(function()
						d.s.last = now()
						if not Store.save(p.UserId, d.s, false) and p.Parent then warn("[Save] could not save " .. p.UserId) end
					end)
				end
			end
		end
		if tick % 240 == 20 then
			task.spawn(function()
				for p, d in all do
					Store.post("Coins", p.UserId, d.s.total)
					Store.post("Rebirths", p.UserId, d.s.rebirths); Store.post("Donated", p.UserId, d.s.donated)
				end
				for _, b in Config.Boards do boards[b.id] = Store.top(b.id, 25) end
				leaders()
				Push:FireAllClients("Boards", boards)
			end)
		end
	end
end)

-- ---------- Robux ----------
Market.PromptGamePassPurchaseFinished:Connect(function(p: any, id: number, bought: boolean)
	local d = all[p]
	if not d or not bought or id == 0 then return end
	for _, g in Config.Passes do
		if g.id == id then
			-- this event can be faked by a cheater, so Roblox is asked who really owns the pass (it may need a moment to know).
			-- a test purchase in Studio is never owned for real
			local own = game:GetService("RunService"):IsStudio()
			for try = 1, 8 do
				if own or not p.Parent then break end
				local ok, res = pcall(function() return Market:UserOwnsGamePassAsync(p.UserId, id) end)
				own = ok and res == true
				if not own then task.wait(try) end
			end
			if not own or all[p] ~= d then return end -- a late answer is caught when the player joins again
			if Core.own(d.s, g, now()) then
				d.s.donated += g.robux
				sync(p, d)
				Push:FireClient(p, "Bought", g.key)
				if d.save then Store.save(p.UserId, d.s, false) end
			end
		end
	end
end)
Market.ProcessReceipt = function(r: any): Enum.ProductPurchaseDecision
	local later, done = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
	local p = Players:GetPlayerByUserId(r.PlayerId)
	local d = p and all[p]
	if not p or not d then return later end
	local key = tostring(r.PurchaseId)
	if d.s.receipts[key] then return if not d.save or Store.save(p.UserId, d.s, false) then done else later end
	if not Core.product(d.s, r.ProductId, r.CurrencySpent or 0, now()) then return later end
	d.s.receipts[key] = true
	sync(p, d)
	for _, g in Config.Products do if g.id == r.ProductId then Push:FireClient(p, "Bought", g.key) end end
	-- the purchase counts only when it is really saved
	return if not d.save or Store.save(p.UserId, d.s, false) then done else later
end
