--!strict
-- Duels: one player asks another one, the server plays the whole fight at once, both screens show it as a film (client/Duel), then the winner gets the pet at stake.
-- At stake is always the strongest pet of the team that fights; both see both stakes before anybody accepts. A draw costs nothing.
local Players, RunS = game:GetService("Players"), game:GetService("RunService")
local Shared = script.Parent.Parent.Shared
local Config, L, Places = require(Shared.Config), require(Shared.Logic), require(Shared.Places)
local Store = require(script.Parent.Store)
local Spots = require(script.Parent.DuelPlaces)
local C = Config.Duel
local rng = Random.new()
local M = {}
type Side = { p: Player?, d: any, name: string, id: number, char: Model, team: { any }, key: string }
type Ask = { from: Side, to: Side, till: number }
local env: any = nil -- what the main script lends: all, push, sync, tag, uid, worlds, boss
local asks: { [Player]: Ask } = {} -- by the one who is asked
local rest: { [string]: number } = {} -- nobody is asked again and again
local busy: { [Player]: any } = {}
local fights: { [any]: boolean } = {}
local rival: Model? = nil -- only in Studio: a sparring partner, so that one person can see a duel

function M.start(e: any) env = e end
function M.busy(p: Player): boolean return busy[p] ~= nil end

local function team(d: any): { any }
	local t = L.team(d.s)
	table.sort(t, function(a, b) return L.petPower(a) > L.petPower(b) end)
	while #t > C.team do table.remove(t) end
	return t
end
local function keyOf(t: { any }): string
	local k = {}
	for _, x in t do table.insert(k, x.uid .. x.id .. x.tier) end
	return table.concat(k, ",")
end
local function side(p: Player): Side?
	local d, char = env.all[p], p.Character
	if not d or not char or not char:FindFirstChild("HumanoidRootPart") then return nil end
	local t = team(d)
	return { p = p, d = d, name = p.DisplayName, id = p.UserId, char = char, team = t, key = keyOf(t) }
end
local function rivalSide(like: Side): Side? -- as strong as the one who asks
	if not rival or not RunS:IsStudio() then return nil end
	local t = {}
	for i, x in like.team do
		local q = table.clone(x)
		q.uid = "RIVAL" .. i
		local pool = {}
		for _, e in L.pets() do table.insert(pool, e.id) end
		local function far(id: string): number q.id = id return math.abs(math.log(L.petPower(q) / L.petPower(x))) end
		table.sort(pool, function(m, n) return far(m) < far(n) end)
		while #pool > 5 do table.remove(pool) end
		q.id = pool[rng:NextInteger(1, #pool)]
		table.insert(t, q)
	end
	table.sort(t, function(a, b) return L.petPower(a) > L.petPower(b) end)
	return { p = nil, d = nil, name = "Rivalino", id = 0, char = rival, team = t, key = "" }
end
local function rootOf(c: Model): BasePart? return c:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function stake(s: Side): any
	local x = s.team[1]
	return { id = x.id, tier = x.tier, mut = x.mut, size = x.size, power = L.petPower(x) }
end
local function able(s: Side): string?
	if #s.team == 0 then return "needs a pet to fight" end
	if s.d and #s.d.s.pets < 2 then return "needs at least 2 pets" end
	return nil
end

-- ---------- the fight ----------
-- strength is squeezed: a pet with ten times the power is much better, but a fight still looks like one
local function strong(x: any): number return L.petPower(x) ^ C.squeeze end
-- a fight goes on blow by blow: M.new makes it, M.next says what happens at the second `at`. want[side] = the pets whose special attacks their owner has asked for, in turn
function M.new(a: { any }, b: { any }): any
	local st: any = { teams = { a, b }, hp = { {}, {} }, max = { {}, {} }, turn = { 0, 0 }, ready = { {}, {} }, seen = {}, s = rng:NextInteger(1, 2), count = 0, want = { {}, {} } }
	local tough = math.clamp(20 / (#a + #b) + 2.2, 3.6, 8)
	for s, t in st.teams do for i, x in t do
		st.hp[s][i] = strong(x) * tough
		st.max[s][i] = st.hp[s][i]
		st.ready[s][i] = C.intro + C.first
	end end
	return st
end
function M.special(x: any): boolean local r = L.pet(x.id).rarity return (r == "Legendary" or r == "Secret") and Config.Special[r] ~= nil end
function M.next(st: any, at: number): any
	local teams, hp, max = st.teams, st.hp, st.max
	local function alive(s: number): { number }
		local o = {}
		for i in teams[s] do if hp[s][i] > 0 then table.insert(o, i) end end
		return o
	end
	local all = { alive(1), alive(2) }
	if #all[1] == 0 or #all[2] == 0 then return { k = "end", at = at, out = if #all[1] > 0 then 1 else 2 } end
	st.count += 1
	if st.count > 110 then return { k = "end", at = at, out = 0 } end
	-- a special attack comes at once and does not cost the turn
	local s, i, ult = st.s, nil :: number?, false
	for _, q in { st.s, 3 - st.s } do
		while not ult and #st.want[q] > 0 do
			local w = table.remove(st.want[q], 1)
			if hp[q][w] > 0 then s, i, ult = q, w, true end
		end
	end
	local o = 3 - s
	local mine, theirs = all[s], all[o]
	if not ult and #mine == 1 and #theirs == 1 then -- the last two, both nearly down: they run into each other
		local m, n = mine[1], theirs[1]
		local x, y = strong(teams[s][m]), strong(teams[o][n])
		if hp[s][m] <= y * 1.15 and hp[o][n] <= x * 1.15 then
			local chance = x * x / (x * x + y * y)
			local out = if chance > 0.3 and chance < 0.7 and rng:NextNumber() < C.draw then 0 elseif rng:NextNumber() < chance then s else o
			for q = 1, 2 do if out ~= q then hp[q][if q == s then m else n] = 0 end end
			st.out = out
			return { k = "clash", s = s, i = m, j = n, out = out, at = at, long = C.clash }
		end
	end
	if not ult then
		st.turn[s] += 1
		i = mine[(st.turn[s] - 1) % #mine + 1]
		st.s = o
	end
	local j = if rng:NextNumber() < 0.7 then theirs[1] else theirs[rng:NextInteger(1, #theirs)]
	local x = teams[s][i :: number]
	if not ult and rng:NextNumber() < C.dodge then return { k = "dodge", s = s, i = i, j = j, at = at, long = C.hit } end
	local crit = not ult and rng:NextNumber() < C.crit
	local mult = (if ult then C.ult else 1) * (if crit then 1.6 else 1) * (0.85 + 0.3 * rng:NextNumber())
	hp[o][j] = math.max(0, hp[o][j] - strong(x) * mult)
	if hp[o][j] < max[o][j] * 0.02 then hp[o][j] = 0 end
	local ko = hp[o][j] == 0
	local look = ko and not st.seen[o] -- the camera shows how the owner takes it
	if ko then st.seen[o] = true end
	local rarity = L.pet(x.id).rarity
	return { k = if ult then "ult" else "hit", s = s, i = i, j = j, crit = crit, dmg = math.ceil(L.petPower(x) * mult), left = hp[o][j] / max[o][j], rarity = rarity, look = look, at = at,
		long = (if ult then Config.Special[rarity].hit + C.after else C.hit) + (if look then C.look else 0) }
end

-- ---------- asking ----------
local function say(s: Side, name: string, ...: any) if s.p and s.p.Parent then env.push(s.p, name, ...) end end
-- everybody sees who is worth an invitation: the power of the team (0 = cannot fight) and whether he has one already
local function mark()
	local open: { [Instance]: boolean } = {}
	for _, a in asks do open[if a.to.p then a.to.p else a.to.char] = true end
	for p, d in env.all do
		local t = team(d)
		local sum = 0
		if #d.s.pets >= 2 and d.s.settings.duel ~= false then for _, x in t do sum += L.petPower(x) end end
		if p:GetAttribute("DuelPower") ~= sum then p:SetAttribute("DuelPower", sum) end
		if (p:GetAttribute("DuelAsked") == true) ~= (open[p] == true) then p:SetAttribute("DuelAsked", open[p]) end
	end
end
local function drop(k: Player, why: string)
	local a = asks[k]
	if not a then return end
	asks[k] = nil
	mark()
	say(a.from, "DuelNo", a.to.name, a.to.id, why)
	if a.to.p and why ~= "no" and why ~= "busy" then env.push(a.to.p, "DuelOff") end
end
local function place(a: Side, b: Side, w: number): ({ number }?)
	local r1, r2 = rootOf(a.char), rootOf(b.char)
	if not r1 or not r2 then return nil end
	local mid = (r1.Position + r2.Position) / 2 - Places.Offset[w]
	local best, far = nil :: { number }?, C.reach
	for _, q in Spots[w] do
		local d = (Vector3.new(q[1], q[2], q[3]) - mid).Magnitude
		if d >= far then continue end
		local z = Places.zone(env.worlds[w], Vector3.new(q[1], q[2], q[3]))
		local open = z == 0
		if z > 0 then
			open = true
			for _, s in { a, b } do if s.d and not s.d.s.unlocked[w .. "" .. z] then open = false end end
		end
		if not open then continue end
		local boss = env.boss(w) :: Vector3?
		if boss and (boss - Places.Offset[w] - Vector3.new(q[1], q[2], q[3])).Magnitude < 95 then continue end
		local free = true
		for f in fights do if f.w == w and (Vector3.new(f.spot[1], f.spot[2], f.spot[3]) - Vector3.new(q[1], q[2], q[3])).Magnitude < 70 then free = false end end
		if free then best, far = q, d end
	end
	return best
end

-- the pet at stake changes its owner. Called once: at the end of the film, or at once when somebody leaves
local function settle(f: any)
	if f.done then return end
	f.done = true
	if f.out == 0 then return end
	local win, lose = f.sides[f.out] :: Side, f.sides[3 - f.out] :: Side
	local x = lose.team[1]
	if lose.d then
		local list, found = lose.d.s.pets, nil :: number?
		for i, q in list do if q.uid == x.uid then found = i end end
		if not found then return end -- it is not there any more: nothing is given twice
		table.remove(list, found)
	end
	if win.d and lose.d then -- a pet of the sparring partner is only for looking
		local pet = L.give(win.d.s, x.id, env.uid(), x.tier, x.mut, x.size)
		pet.lock = nil
	end
	for _, s in { win, lose } do
		if s.p and s.d and env.all[s.p] == s.d then
			env.sync(s.p, s.d)
			if s.d.save and win.d and lose.d then task.spawn(function() Store.save((s.p :: Player).UserId, s.d.s, false) end) end
		end
	end
end
local function finish(f: any)
	settle(f)
	fights[f] = nil
	for _, s in f.sides do
		if s.p and busy[s.p] == f then busy[s.p] = nil; s.p:SetAttribute("Duel", nil) end
		local r = rootOf(s.char)
		if r and s.p then r.Anchored = false end
	end
end
local function begin(a: Side, b: Side): string?
	local w = (a.d or b.d).s.world
	local q = place(a, b, w)
	if not q then return "There is no free place for a duel here" end
	local f: any = { w = w, spot = q, sides = { a, b }, out = 0, done = false, st = M.new(a.team, b.team), start = os.clock() }
	fights[f] = true
	local at = Places.Offset[w] + Vector3.new(q[1], q[2], q[3])
	local yaw = q[4] * math.pi / 6
	local look = Vector3.new(math.sin(yaw), 0, math.cos(yaw))
	local right = -look:Cross(Vector3.yAxis)
	local homes = { at - right * C.stand + look * C.front, at + right * C.stand + look * C.front } -- in front of the pets for the camera: nobody covers them
	local info: any = { at = at, yaw = yaw, sides = {} }
	for i, s in { a, b } do
		if s.p then busy[s.p] = f; s.p:SetAttribute("Duel", true); s.d.target = nil end
		local r = rootOf(s.char)
		if r then r.Anchored = true end
		local pets = {}
		for _, x in s.team do table.insert(pets, { key = env.tag(x), id = x.id, tier = x.tier, mut = x.mut, size = x.size, rarity = L.pet(x.id).rarity, power = L.petPower(x), special = M.special(x) }) end
		info.sides[i] = { who = s.p, char = s.char, name = s.name, id = s.id, pets = pets, home = homes[i] }
	end
	for p, d in env.all do if d.s.world == w then env.push(p, "Duel", info) end end
	task.delay(3.6, function() -- by then the film holds the bodies: nobody sees them jump
		if not fights[f] then return end
		for i, s in f.sides do
			local r = rootOf(s.char)
			local dir = if i == 1 then right else -right
			local foot = homes[i]
			if r then r.CFrame = CFrame.lookAt(foot, foot + dir + look * 0.12) + Vector3.new(0, 3 * Config.BodyScale, 0) end
		end
	end)
	task.spawn(function()
		local function tell(e: any) for p, d in env.all do if d.s.world == w then env.push(p, "DuelStep", at, e) end end end
		local st, t = f.st, C.intro
		local think = { C.intro + C.first + 1, C.intro + C.first + 1 } -- the sparring partner presses his buttons himself
		while true do
			while os.clock() - f.start < t - C.lead and not f.done do task.wait() end
			if f.done then break end -- somebody has left
			for i, s in f.sides do
				if not s.p and t > think[i] and #st.want[i] == 0 then
					for n, x in s.team do if M.special(x) and st.hp[i][n] > 0 and st.ready[i][n] <= t then table.insert(st.want[i], n); st.ready[i][n] = t + C.cool; think[i] = t + 2 + 4 * rng:NextNumber() break end end
				end
			end
			local e = if st.out then { k = "end", at = t, out = st.out } else M.next(st, t)
			if e.k == "end" then f.out, f.over = e.out, true; break end
			tell(e)
			t += e.long
		end
		t = math.max(t, os.clock() - f.start + 0.2)
		local total = t + (if f.out == 0 then C.tie else C.win)
		tell({ k = "end", at = t, out = f.out, total = total })
		task.delay(total + 0.4 - (os.clock() - f.start), finish, f) -- a little later than the film
	end)
	return nil
end

function M.act(p: Player, what: any, arg: any): (boolean, string?)
	local t = os.clock()
	if what == "ask" then
		if busy[p] then return false, "You are in a duel" end
		local me = side(p)
		if not me then return false end
		local why = able(me)
		if why then return false, if #me.team == 0 then "Equip a pet first" else "You need at least 2 pets for a duel" end
		for _, a in asks do if a.from.p == p then return false, "You have already asked " .. a.to.name end end
		if arg == "rival" then
			local r = rivalSide(me)
			if not r then return false end
			env.push(p, "DuelSent", r.name, r.id, stake(me), stake(r))
			r.char:SetAttribute("DuelAsked", true)
			task.delay(4, function() r.char:SetAttribute("DuelAsked", nil) end)
			task.delay(2, function()
				if not busy[p] and env.all[p] == me.d then
					local bad = begin(me, r)
					if bad then env.push(p, "DuelNo", r.name, r.id, bad) end
				end
			end)
			return true
		end
		if arg == "rivalAsks" then -- the other way round, to see the invitation
			local r = rivalSide(me)
			if not r or asks[p] then return false end
			asks[p] = { from = r, to = me, till = t + C.wait }
			env.push(p, "DuelAsk", r.name, r.id, stake(r), stake(me), C.wait)
			return true
		end
		local q: Player? = nil
		for _, x in Players:GetPlayers() do if x ~= p and x.UserId == arg then q = x end end
		if not q then return false end
		local you = side(q)
		if not you or you.d.s.world ~= me.d.s.world then return false, "This player is not here" end
		local r1, r2 = rootOf(me.char), rootOf(you.char)
		if not r1 or not r2 or (r1.Position - r2.Position).Magnitude > 40 then return false, "Come closer" end
		if you.d.s.settings.duel == false then return false, you.name .. " does not want duels" end
		if busy[q] or asks[q] then return false, you.name .. " is busy" end
		local a1, a2 = 0, 0
		for _, x in me.team do a1 += L.petPower(x) end
		for _, x in you.team do a2 += L.petPower(x) end
		if a2 < a1 * C.fair then return false, you.name .. " is too weak for you" end
		why = able(you)
		if why then return false, you.name .. " " .. why end
		local pair = p.UserId .. ">" .. q.UserId
		if t < (rest[pair] or 0) then return false, "Wait a little before you ask again" end
		rest[pair] = t + C.again
		asks[q] = { from = me, to = you, till = t + C.wait }
		mark()
		env.push(p, "DuelSent", you.name, you.id, stake(me), stake(you))
		env.push(q, "DuelAsk", me.name, me.id, stake(me), stake(you), C.wait)
		return true
	end
	if what == "ult" then -- a button of the fight: this pet, now
		local f = busy[p]
		if not f or f.done or type(arg) ~= "number" then return false end
		local n = if f.sides[1].p == p then 1 else 2
		local st, x = f.st, f.sides[n].team[arg]
		local now = t - f.start
		if not x or not M.special(x) or st.hp[n][arg] <= 0 or table.find(st.want[n], arg) or now < C.intro or now < st.ready[n][arg] - 0.25 then return false end
		table.insert(st.want[n], arg); st.ready[n][arg] = now + C.cool -- the cooldown starts with the press
		return true
	end
	local a = asks[p]
	if not a then return false, "The invitation is over" end
	if what == "no" or what == "busy" then drop(p, what) return true end
	if what ~= "yes" then return false end
	asks[p] = nil
	mark()
	-- everything is looked at again: a team that has changed since the invitation does not fight for a stake nobody has seen
	local you = side(p)
	local from = if a.from.p then side(a.from.p) else a.from
	local bad: string? = nil
	if not you or not from or a.from.p and env.all[a.from.p] ~= a.from.d then bad = "The duel was cancelled"
	elseif busy[p] or a.from.p and busy[a.from.p] then bad = "The duel was cancelled"
	elseif from.d and from.d.s.world ~= you.d.s.world then bad = "The duel was cancelled"
	elseif you.key ~= a.to.key or from.key ~= a.from.key then bad = "The team has changed, ask again"
	elseif able(you) or able(from) then bad = "The duel was cancelled"
	else bad = begin(from, you) end
	if bad then
		say(a.from, "DuelNo", a.to.name, a.to.id, bad)
		return false, bad
	end
	return true
end
-- somebody goes: what is decided already counts, before his save is written
function M.leave(p: Player)
	drop(p, "gone")
	for q, a in asks do if a.from.p == p then drop(q, "gone") end end
	local f = busy[p]
	if f and not f.done then -- who runs away in the middle of a fight has lost it
		if not f.over then f.out = f.st.out or (if f.sides[1].p == p then 2 else 1) end
		settle(f)
	end
	busy[p] = nil
end
task.spawn(function() -- invitations nobody has answered
	while true do
		task.wait(0.5)
		if env then mark() end
		for p, a in asks do if os.clock() > a.till + 1 then drop(p, "late") end end
	end
end)
-- only in Studio (Config.StudioRival)
function M.rival(world: any, w: number)
	if not RunS:IsStudio() or not Config.StudioRival then return end
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = Color3.fromRGB(255, 204, 153), Color3.fromRGB(255, 204, 153), Color3.fromRGB(255, 204, 153)
	desc.TorsoColor, desc.LeftLegColor, desc.RightLegColor = Color3.fromRGB(226, 60, 70), Color3.fromRGB(50, 70, 160), Color3.fromRGB(50, 70, 160)
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R6) end)
	if not ok or not m then return end
	m.Name = "Rivalino"
	m:ScaleTo(Config.BodyScale)
	local hum, r = m:FindFirstChildOfClass("Humanoid"), rootOf(m)
	if hum then hum.DisplayName = "Rivalino" end
	if r then r.Anchored = true end
	m:SetAttribute("Rival", true)
	m:SetAttribute("DuelPower", 1e30)
	local head = m:FindFirstChild("Head")
	if head and not head:FindFirstChildOfClass("Decal") then
		local f = Instance.new("Decal")
		f.Texture, f.Face, f.Parent = "rbxasset://textures/face.png", Enum.NormalId.Front, head
	end
	m:PivotTo(CFrame.new(Places.spawn(world, w) + Vector3.new(24, 3 * (Config.BodyScale - 1), 14)))
	m.Parent = workspace
	rival = m
end
return M
