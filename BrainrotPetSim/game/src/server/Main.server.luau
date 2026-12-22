--!strict
-- The server owns coins, pets, breakable health and purchases. The world itself is drawn by every player's device.
local Players, RS, Market, Http = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("MarketplaceService"), game:GetService("HttpService")
local Shared = script.Parent.Parent.Shared
local Config, L, Places = require(Shared.Config), require(Shared.Logic), require(Shared.Places)
local Core, Store = require(script.Parent.Core), require(script.Parent.Store)
local DataFolder = RS:WaitForChild("Data")
local Data = require(DataFolder:WaitForChild("Data") :: ModuleScript) :: any
L.init(Data)
local Worlds: { any } = {}
for i = 1, 5 do Worlds[i] = require(DataFolder:WaitForChild("World" .. i) :: ModuleScript) end

local Net = Instance.new("Folder")
Net.Name = "Net"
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

type P = { s: any, save: boolean, joined: number, target: { number }?, nextHit: number, toy: any, hatch: any, calls: number, callT: number, dirty: boolean, best: number, trip: number? }
local all: { [Player]: P } = {}
local boards: { [string]: { any } } = {}
local eventEnd = 0
local rng = Random.new()
local now = os.time

-- ---------- breakables ----------
type B = { hp: number, max: number, kind: string, zone: number, pos: Vector3, by: { [Player]: number }, back: number }
local breaks: { { B } } = {}
for w, world in Worlds do
	breaks[w] = {}
	for i, b in world.br do
		local hp = L.zone(w, b[6]).hp * Config.Breakables[b[1]].hp
		breaks[w][i] = { hp = hp, max = hp, kind = b[1], zone = b[6], pos = Places.Offset[w] + Vector3.new(b[2], b[3], b[4]), by = {}, back = 0 }
	end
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
local function look(p: Player, d: P)
	local t = {}
	for _, x in L.team(d.s) do table.insert(t, x.id .. ":" .. x.tier) end
	p:SetAttribute("Pets", table.concat(t, ","))
	p:SetAttribute("World", d.s.world)
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		(ls:FindFirstChild("Coins") :: StringValue).Value = L.fmt(d.s.coins);
		(ls:FindFirstChild("Rebirths") :: IntValue).Value = d.s.rebirths
	end
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = math.min(26 * L.boost(d.s, "walk", d.s.world, d.s.zone, now()), 90) end
end
local function sync(p: Player, d: P)
	if Store.rich then
		if d.s.coins < Config.StudioCoins / 1000 then d.s.coins = Config.StudioCoins end
		if d.s.gems < Config.StudioGems / 1000 then d.s.gems = Config.StudioGems end
	end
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

local function character(p: Player)
	local d = all[p]
	if not d then return end
	-- classic six-part bodies for everybody
	local desc: HumanoidDescription? = nil
	pcall(function() desc = Players:GetHumanoidDescriptionFromUserIdAsync(math.max(p.UserId, 1)) end)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc or Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	end)
	if not p.Parent then return end
	local at = CFrame.new(Places.spawn(Worlds[d.s.world], d.s.world) + Vector3.new(0, 3 * (Config.BodyScale - 1), 0)) * CFrame.Angles(0, math.rad(rng:NextInteger(-25, 25)), 0)
	if ok and model and model:FindFirstChild("Torso") then
		model.Name = p.Name
		model:ScaleTo(Config.BodyScale)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and not hum:FindFirstChildOfClass("Animator") then Instance.new("Animator").Parent = hum end
		local old = p.Character
		p.Character = model
		model:PivotTo(at)
		model.Parent = workspace
		if old then old:Destroy() end
	else
		p:LoadCharacterAsync()
		if p.Character then p.Character:PivotTo(at) end
	end
	local c = p.Character
	if not c then return end
	local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if h then
		h.JumpPower, h.UseJumpPower = 66, true
		h.CameraOffset = Vector3.new(0, 1.5 * (Config.BodyScale - 1) + 0.6, 0)
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		h.Died:Once(function()
			task.wait(2)
			if p.Parent then character(p) end
		end)
	end
	look(p, d)
end

local function passes(p: Player, d: P)
	for _, g in Config.Passes do
		if g.id ~= 0 then
			local ok, own = pcall(function() return Market:UserOwnsGamePassAsync(p.UserId, g.id) end)
			if ok then d.s.passes[g.key] = own or nil end
		else
			d.s.passes[g.key] = nil
		end
	end
end
local function join(p: Player)
	if all[p] then return end
	local s, can = Store.load(p.UserId, now())
	if not p.Parent then
		if s and can then Store.save(p.UserId, s, true) end
		return
	end
	if not s then p:Kick(can) return end
	s.gifts = {}
	local d: P = { s = s, save = can, joined = now(), nextHit = 0, toy = {}, hatch = {}, calls = 0, callT = 0, dirty = true, best = 0 }
	if not s.unlocked[s.world .. "1"] then s.world = 1 end
	local ls = Instance.new("Folder"); ls.Name = "leaderstats"
	local a = Instance.new("StringValue"); a.Name = "Coins"; a.Parent = ls
	local b = Instance.new("IntValue"); b.Name = "Rebirths"; b.Parent = ls
	ls.Parent = p
	passes(p, d)
	local gift = L.offline(s, now())
	if gift > 0 then Core.coins(s, gift) end
	s.last = now()
	all[p] = d
	character(p)
	sync(p, d)
	d.toy.offline = gift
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
		return true, nil, { boards = boards, offline = d.toy.offline or 0, event = eventEnd }
	end
	if name == "Trip" then -- the others in this world see how somebody flies away or lands
		local stage = ...
		if stage ~= "go" and stage ~= "land" then return false end
		if t - (d.trip or -99) < 1.5 then return false end
		d.trip = t
		for q, e in all do if q ~= p and e.s.world == d.s.world then Push:FireClient(q, "Trip", p, stage, d.s.world) end end
		return true
	end
	if name == "World" then -- health of everything in the current world
		local out = {}
		for i, b in breaks[d.s.world] do
			if b.back > 0 then out[tostring(i)] = 0 elseif b.hp < b.max then out[tostring(i)] = b.hp / b.max end
		end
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

-- ---------- fighting ----------
local function reward(w: number, i: number, b: B)
	local sum = 0
	for _, x in b.by do sum += x end
	local event = now() < eventEnd
	for p, x in b.by do
		local d = all[p]
		if d and d.s.world == w then
			local share = math.clamp(x / sum, 0.25, 1)
			local coins = L.reward(d.s, b.kind, w, b.zone, now(), event) * share
			Core.coins(d.s, coins)
			local gems = 0
			if rng:NextNumber() < Config.GemChance * (if b.kind == "Chest" or b.kind == "ChestSecret" then 12 else 1) then
				gems = math.ceil((if b.kind == "ChestSecret" then 25 elseif b.kind == "Chest" then 8 else 1) * L.boost(d.s, "gems", w, b.zone, now()))
				d.s.gems += gems
			end
			d.dirty = true
			Push:FireClient(p, "Reward", i, coins, gems)
		end
		if d and d.target and d.target[1] == w and d.target[2] == i then d.target = nil end
	end
	b.by = {}
	b.hp = 0
	b.back = now() + Config.Breakables[b.kind].respawn
	inWorld(w, "Break", i)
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
				elseif not d.s.unlocked[w .. "" .. b.zone] then
					d.target = nil
					Push:FireClient(p, "Locked", w, b.zone)
				elseif L.teamPower(d.s) > 0 and (r.Position - b.pos).Magnitude <= Config.HitRange * 1.35 then
					d.nextHit = t + Config.HitTime / L.boost(d.s, "speed", w, b.zone, now())
					local crit = rng:NextNumber() < math.min(L.boost(d.s, "crit", w, b.zone, now()) - 0.95, 0.75)
					local dmg = math.min(L.damage(d.s, w, b.zone, now()) * (if crit then Config.CritMult else 1), b.hp)
					b.hp -= dmg
					b.by[p] = (b.by[p] or 0) + dmg
					inWorld(w, "Hit", i, b.hp / b.max, dmg, crit, p)
					if b.hp <= b.max * 1e-9 then reward(w, i, b) end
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
		for w, list in breaks do
			for i, b in list do
				if b.back > 0 and t >= b.back then
					b.back, b.hp = 0, b.max
					inWorld(w, "Back", i)
				end
			end
		end
		for p, d in all do
			if L.rescue(d.s) then d.dirty = true end
			if d.dirty then
				d.dirty = false
				Push:FireClient(p, "Money", d.s.coins, d.s.gems, d.s.total)
				look(p, d)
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
					Store.post("Coins", p.UserId, d.s.total); Store.post("Power", p.UserId, L.teamPower(d.s))
					Store.post("Rebirths", p.UserId, d.s.rebirths); Store.post("Donated", p.UserId, d.s.donated)
				end
				for _, b in Config.Boards do boards[b.id] = Store.top(b.id, 25) end
				Push:FireAllClients("Boards", boards)
			end)
		end
	end
end)

-- ---------- Robux ----------
Market.PromptGamePassPurchaseFinished:Connect(function(p: any, id: number, bought: boolean)
	local d = all[p]
	if not d or not bought then return end
	for _, g in Config.Passes do
		if g.id == id and id ~= 0 then
			d.s.passes[g.key] = true
			d.s.donated += g.robux
			sync(p, d)
			Push:FireClient(p, "Note", g.name .. " is yours. Thank you!", true)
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
	if not Core.product(d.s, r.ProductId, r.CurrencySpent or 0) then return later end
	d.s.receipts[key] = true
	sync(p, d)
	Push:FireClient(p, "Note", "Thank you for your support!", true)
	-- the purchase counts only when it is really saved
	return if not d.save or Store.save(p.UserId, d.s, false) then done else later
end
