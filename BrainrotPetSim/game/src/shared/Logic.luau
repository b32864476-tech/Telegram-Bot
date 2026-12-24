--!strict
-- Pure rules of the game: no Roblox services here, so everything can be tested outside Studio.
local Config = require(script.Parent.Config)
local Mut = require(script.Parent.Mutations)
local L = {}

export type OwnedPet = { uid: string, id: string, tier: number, mut: string?, size: string?, eq: boolean?, lock: boolean? }
export type State = {
	coins: number, gems: number, speed: number, rebirths: number, world: number, zone: number, total: number, donated: number,
	pets: { OwnedPet }, index: { [string]: boolean }, up: { [string]: number }, boosts: { [string]: number },
	gifts: { [string]: boolean }, codes: { [string]: boolean }, settings: { [string]: any }, passes: { [string]: boolean },
	daily: number, spin: number, spins: number, unlocked: { [string]: boolean }, joined: number, last: number, playtime: number,
	receipts: { [string]: boolean }, eggs: number, tutorial: number, offered: boolean, -- offered: the starter pack has shown itself
	streak: number, stats: { [string]: number }, quests: any, goals: { [string]: number }, book: number,
	fuse: any, -- {} or { pets, start, ready }: what lies in the machine of the Fusion Lab
}
local Data: any = nil
local PET: { [string]: any } = {}
local EGG: { [string]: any } = {}
function L.init(data: any)
	Data = data
	for _, p in data.pets do PET[p.id] = p end
	for _, e in data.eggs do EGG[e.id] = e end
end
function L.pet(id: string): any return PET[id] end
function L.pets(): { any } return Data.pets end
function L.egg(id: string): any return EGG[id] end
function L.zone(w: number, z: number): any
	local world = Data.worlds[w]
	return world and world.zones[z]
end

local SUF = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td", "Qad", "Qid" }
function L.fmt(n: number): string
	if n ~= n or n < 0 then return "0" end
	if n < 1000 then return tostring(math.floor(n)) end
	local i = math.floor(math.log10(n) / 3 + 1e-9)
	i = math.min(i, #SUF - 1)
	local v = math.floor(n / 10 ^ (3 * i) * 100) / 100
	if v >= 1000 and i < #SUF - 1 then i += 1; v = math.floor(n / 10 ^ (3 * i) * 100) / 100 end
	local s = if v >= 100 then string.format("%d", v) elseif v >= 10 then string.format("%.1f", math.floor(v * 10) / 10) else string.format("%.2f", v)
	if string.find(s, "%.") then s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "") end
	return s .. SUF[i + 1]
end
function L.comma(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local r, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = r
		if k == 0 then return s end
	end
end
function L.clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then return string.format("%dh %02dm", sec // 3600, sec % 3600 // 60) end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

function L.new(now: number): State
	return { coins = 100, gems = 10, speed = 0, rebirths = 0, world = 1, zone = 1, total = 0, donated = 0, pets = {}, offered = false, fuse = {}, mill = {}, index = {}, up = {}, boosts = {}, gifts = {}, codes = {}, settings = { music = true, musicVol = 0.7, sfx = true, fast = false, others = true, auto = false, skip = false, speed = true }, passes = {}, daily = 0, spin = 0, spins = 0, unlocked = { ["11"] = true }, joined = now, last = now, playtime = 0, receipts = {}, given = {}, promise = {}, eggs = 0, tutorial = 0, streak = 0, stats = {}, quests = { day = 0, n = {}, got = {} }, goals = {}, book = 0 }
end
-- fills fields that old saves do not have yet
function L.repair(s: any, now: number): State
	local d: any = L.new(now)
	for k, v in d do
		if type(s[k]) ~= type(v) then s[k] = v end
	end
	for k, v in d.settings do
		if type(s.settings[k]) ~= type(v) then s.settings[k] = v end
	end
	for _, list in { s.pets, s.fuse.pets or {} } do
		for i = #list, 1, -1 do
			local p = list[i]
			if type(p) ~= "table" or not PET[p.id] or not Config.Tiers[p.tier] then table.remove(list, i) else
				if not Mut.real(p.mut) then p.mut = nil end
				if not Mut.size(p.size) then p.size = nil end
			end
		end
	end
	if s.fuse.pets and (#s.fuse.pets == 0 or type(s.fuse.ready) ~= "number" or type(s.fuse.start) ~= "number") then s.fuse = {} end
	if type(s.quests.day) ~= "number" or type(s.quests.n) ~= "table" or type(s.quests.got) ~= "table" then s.quests = { day = 0, n = {}, got = {} } end
	L.rescue(s)
	return s
end
-- only pets earn coins, so a player without pets always has enough for the first egg
function L.rescue(s: State): boolean
	if #s.pets > 0 or s.coins >= 100 then return false end
	s.coins = 100
	return true
end

function L.level(s: State, id: string): number return s.up[id] or 0 end
function L.upgrade(id: string): any
	for _, u in Config.Upgrades do
		if u.id == id then return u end
	end
	return nil
end
function L.upgradeCost(id: string, lvl: number): number
	local u = L.upgrade(id)
	return math.floor(u.cost * u.grow ^ lvl + 0.5)
end
-- pays coins for one level
function L.buyUpgrade(s: State, id: string): (boolean, string?)
	local u = L.upgrade(id)
	if not u then return false, "No such upgrade" end
	local lvl = L.level(s, id)
	if lvl >= u.max then return false, "Already at max" end
	local cost = L.upgradeCost(id, lvl)
	if s.coins < cost then return false, "Not enough coins" end
	s.coins -= cost
	s.up[id] = lvl + 1
	return true
end
function L.slots(s: State): number
	return Config.StartSlots + L.level(s, "slots") + (if s.passes.Slots3 then 3 else 0)
end
function L.storage(s: State): number
	return Config.StartStorage + Config.StorageStep * L.level(s, "storage")
end
function L.rebirthCost(n: number): number return Config.RebirthBase * Config.RebirthStep ^ n end
function L.petPower(p: OwnedPet): number
	return PET[p.id].power * Config.Tiers[p.tier].mult * Mut.power(p.mut, PET[p.id].rarity) * Mut.strong(p.size)
end
-- percents this very pet gives: its own boost, stronger with every fusion with its mutation and its size
function L.petBoost(p: OwnedPet): number
	local d = PET[p.id]
	local top = if d.boost.kind == "walk" then 120 elseif d.boost.kind == "speed" then 300 elseif d.boost.kind == "magnet" then 400 else math.huge
	return math.min(top, math.floor(d.boost.value * (1 + 0.5 * (p.tier - 1)) * Mut.boost(p.mut, d.rarity) * math.sqrt(Mut.strong(p.size)) + 0.5))
end
-- the words of a boost with the real number of this pet
function L.boostText(p: OwnedPet): string
	local b = PET[p.id].boost
	return (string.gsub(b.text, "%+" .. b.value .. "%%", "+" .. L.petBoost(p) .. "%%", 1))
end
function L.team(s: State): { OwnedPet }
	local t = {}
	for _, p in s.pets do
		if p.eq then table.insert(t, p) end
	end
	return t
end

-- total multiplier of one boost kind in a zone: every pet has its own boost
function L.boost(s: State, kind: string, w: number, z: number, now: number): number
	local add = 0
	for _, p in s.pets do
		if p.eq then
			local b = PET[p.id].boost
			if b.kind == kind and (b.scope == "all" or b.scope == "w" .. w or b.scope == "z" .. w .. z) then
				add += L.petBoost(p) / 100
			end
		end
	end
	local m = 1 + add
	for _, b in Config.Boosts do
		if b.kind == kind and (s.boosts[b.id] or 0) > now then m *= b.mult end
	end
	if kind == "dmg" then m *= 1 + L.level(s, "power") * 0.10 end
	if kind == "luck" then m *= (1 + L.level(s, "luck") * 0.06) * (if s.passes.Luck2 then 2 else 1) end
	if kind == "magnet" then m *= 1 + L.level(s, "magnet") * 0.15 end
	if kind == "coins" then m *= (1 + s.rebirths * Config.RebirthBonus) * (1 + s.book * Config.Book.coins) * (if s.passes.Coins2 then 2 else 1) end
	if kind == "gems" and s.passes.GemsX2 or kind == "dmg" and s.passes.Damage2 then m *= 2 end
	if s.passes.VIP and (kind == "coins" or kind == "gems" or kind == "dmg") then m *= 1.25 end
	-- faster than this nobody can play
	return if kind == "walk" then math.min(m, 2.6) elseif kind == "speed" then math.min(m, 5) elseif kind == "magnet" then math.min(m, 8) else m
end
-- how fast the player walks; what he has trained on the treadmills can be switched off (settings.speed)
function L.walk(s: State, w: number, z: number, now: number): number
	local own = math.min(Config.Speed.base * L.boost(s, "walk", w, z, now), 90)
	return math.min(own + (if s.settings.speed then Config.Speed.gain * (math.clamp(s.speed, 0, Config.Speed.max) / Config.Speed.max) ^ Config.Speed.bend else 0), Config.Speed.top)
end
-- the level of the treadmills of a world, and what the next one costs (nil: it is the last one)
function L.mill(s: State, w: number): number return math.clamp(math.floor(tonumber(s.mill[tostring(w)]) or 1), 1, Config.Mill.max[w] or 1) end
function L.millCost(w: number, lvl: number): number?
	local max = Config.Mill.max[w]
	if not max or lvl >= max then return nil end
	local z = math.clamp(math.ceil(lvl / (max - 1) * 4), 1, 4)
	return math.floor(L.zone(w, z).reward * Config.Mill.price * Config.Mill.step ^ lvl)
end
-- seconds of running for one reward
function L.runTime(s: State, lvl: number?): number return Config.Mill.time / (1 + Config.Mill.fast * ((lvl or L.mill(s, s.world)) - 1)) end
-- one reward of a treadmill: coins, speed. lvl: as if it had this level
function L.run(s: State, lvl: number?): (number, number)
	local n = (lvl or L.mill(s, s.world)) - 1
	return L.scale(s) * 2 * (1 + Config.Mill.coins * n), math.clamp(Config.Speed.max - s.speed, 0, (Config.Speed.step[s.world] or 2) + (Config.Mill.speed[s.world] or 1) * n)
end
function L.teamPower(s: State): number
	local n = 0
	for _, p in s.pets do
		if p.eq then n += L.petPower(p) end
	end
	return n
end
function L.damage(s: State, w: number, z: number, now: number): number
	if L.teamPower(s) <= 0 then return 0 end -- only pets fight
	return (L.teamPower(s) + Config.ClickDamage) * L.boost(s, "dmg", w, z, now)
end
-- how much tougher an enemy or a boss is than the plain health of its zone, and how many more coins it gives
function L.foe(w: number, z: number, mut: string?): number
	local k = Config.Foe.k[w][z]
	local m = Mut.get(mut)
	return if m then k * (1 + (m.mult - 1) * Config.Foe.tough) else k
end
function L.reward(s: State, kind: string, w: number, z: number, now: number, event: boolean): number
	local base = L.zone(w, z).reward * Config.Breakables[kind].reward * Config.Ease.coins
	local m = L.boost(s, "coins", w, z, now) * (if event then Config.EventMult else 1)
	if kind == "Chest" or kind == "ChestSecret" then m *= L.boost(s, "chest", w, z, now) end
	return base * m
end
-- coins for a win in an arena: grows with the pets, the upgrades and the zones of the player
function L.arena(s: State, now: number): number
	local A = Config.Arena
	local bw, bz = 1, 1
	for k in s.unlocked do
		local w, z = tonumber(string.sub(k, 1, 1)) :: number, tonumber(string.sub(k, 2)) :: number
		if L.zone(w, z).reward > L.zone(bw, bz).reward then bw, bz = w, z end
	end
	local q = L.zone(bw, bz)
	local perSecond = L.damage(s, bw, bz, now) * L.boost(s, "speed", bw, bz, now) / Config.HitTime
	return math.floor(math.clamp(perSecond * A.time / q.hp, A.least, A.most) * q.reward * Config.Ease.coins * L.boost(s, "coins", bw, bz, now))
end

-- luck moves weight from Common to the rest; the table always sums to 1
function L.chances(eggId: string, luck: number): { { id: string, chance: number } }
	local e, out, sum, prev = EGG[eggId], {}, 0, 0
	for i, p in e.pets do
		-- a rarer pet never becomes more common than the one before it
		local c = if i == 1 then p.chance else math.min(p.chance * luck, prev * 0.9)
		prev = c
		sum += c
		table.insert(out, { id = p.id, chance = c })
	end
	for _, c in out do c.chance /= sum end
	return out
end
function L.roll(eggId: string, luck: number, r: number): string
	local t = L.chances(eggId, luck)
	local acc = 0
	for _, c in t do
		acc += c.chance
		if r < acc then return c.id end
	end
	return t[1].id
end
function L.give(s: State, id: string, uid: string, tier: number?, mut: string?, size: string?): OwnedPet
	local p: OwnedPet = { uid = uid, id = id, tier = tier or 1, mut = mut, size = size, eq = #L.team(s) < L.slots(s) }
	table.insert(s.pets, p)
	s.index[id .. (tier or 1)] = true
	return p
end
function L.canHatch(s: State, eggId: string, count: number): (boolean, string?)
	local e = EGG[eggId]
	if not e then return false, "No such egg" end
	if not s.unlocked[e.world .. "" .. e.zone] then return false, "Unlock this zone first" end
	if s.coins < e.price * count then return false, "Not enough coins" end
	if #s.pets + count > L.storage(s) then return false, "Pet storage is full" end
	return true
end
function L.best(s: State)
	local t = table.clone(s.pets)
	table.sort(t, function(a, b)
		local x, y = L.petPower(a), L.petPower(b)
		return if x == y then a.uid < b.uid else x > y
	end)
	local n = L.slots(s)
	for i, p in t do p.eq = i <= n end
end
function L.equip(s: State, uid: string): (boolean, string?)
	for _, p in s.pets do
		if p.uid == uid then
			if not p.eq and #L.team(s) >= L.slots(s) then return false, "All pet slots are used" end
			p.eq = not p.eq
			return true
		end
	end
	return false, "Pet not found"
end
function L.count(s: State, id: string, tier: number): number
	local n = 0
	for _, p in s.pets do
		if p.id == id and p.tier == tier and not p.lock then n += 1 end
	end
	return n
end
-- ---------- the Fusion Lab ----------
-- what these pets can become: time = seconds of work, top = the strongest of them (its mutation and size stay), odds = whole percents of the pools: almost the same, better, much better
function L.fusion(pets: { OwnedPet }): any
	local F, top, best, sum, time = Config.Fuse, pets[1], 0, 0, 0
	for _, p in pets do
		local v = L.petPower(p)
		sum += v
		time += F.time[PET[p.id].rarity]
		if v > best then top, best = p, v end
	end
	local pools: { { any } } = { {}, {}, {} }
	local high = PET[top.id].rarity == "Secret" or PET[top.id].rarity == "Mythic"
	for _, d in Data.pets do
		for tier = 1, #Config.Tiers do
			local k = L.petPower({ uid = "", id = d.id, tier = tier, mut = top.mut, size = top.size }) / best
			local n = if k < F.low then 0 elseif k <= F.same then 1 elseif k <= F.better then 2 elseif k <= F.much then 3 else 0
			if n == 0 or d.id == top.id and tier == top.tier then continue end
			if not high and (d.rarity == "Mythic" or d.rarity == "Secret" and n < 3) then continue end -- secret pets are only for the greatest luck
			table.insert(pools[n], { id = d.id, tier = tier, w = 1 / tier })
		end
	end
	if #pools[1] == 0 then pools[1] = { { id = top.id, tier = top.tier, w = 1 } } end
	local share = math.clamp((sum / best / Config.FuseCount - 0.2) / 0.8, 0, 1)
	local better = math.floor(F.oddsBetter[1] + (F.oddsBetter[2] - F.oddsBetter[1]) * share + 0.5)
	local much = math.floor(F.oddsMuch[1] + (F.oddsMuch[2] - F.oddsMuch[1]) * share + 0.5)
	if #pools[3] == 0 then better, much = better + much, 0 end
	if #pools[2] == 0 then better = 0 end
	return { time = time, top = top, odds = { 100 - better - much, better, much }, pools = pools }
end
function L.fuseLeft(s: State, now: number): number? return if s.fuse.pets then math.max(s.fuse.ready - now, 0) else nil end
-- gems to finish the work at once
function L.fuseCost(left: number): number return math.max(math.ceil(left / Config.Fuse.gem), 3) end
function L.fuseSkip(s: State, now: number): (boolean, string?)
	local left = L.fuseLeft(s, now)
	if not left then return false, "The machine is empty" end
	if left <= 0 then return true end
	local cost = L.fuseCost(left)
	if s.gems < cost then return false, "Not enough gems" end
	s.gems -= cost
	s.fuse.ready = now
	return true
end
-- five pets go into the machine
function L.fuse(s: State, uids: { any }, now: number): (boolean, string?)
	if s.fuse.pets then return false, "The machine is busy" end
	local list, seen = {}, {}
	for _, uid in uids do
		for _, p in s.pets do
			if p.uid == uid and not seen[p] then
				if p.lock then return false, "Locked pets stay with you" end
				seen[p] = true
				table.insert(list, p)
			end
		end
	end
	if #list ~= Config.FuseCount then return false, "Put in " .. Config.FuseCount .. " pets" end
	if #s.pets <= #list then return false, "Keep one more pet for yourself" end
	for _, p in list do table.remove(s.pets, table.find(s.pets, p) :: number) end
	for _, p in list do p.eq = nil end
	if #L.team(s) == 0 then L.best(s) end
	s.fuse = { pets = list, start = now, ready = now + L.fusion(list).time }
	return true
end
-- the player comes back for the new pet. r, r2: luck, 0..1
function L.fuseClaim(s: State, now: number, r: number, r2: number, uid: string): (boolean, string?, any)
	local left = L.fuseLeft(s, now)
	if not left then return false, "The machine is empty" end
	if left > 0 then return false, "Ready in " .. L.clock(left) end
	if #s.pets >= L.storage(s) then return false, "Pet storage is full" end
	local f = L.fusion(s.fuse.pets)
	local rank = if r * 100 < f.odds[3] then 3 elseif r * 100 < f.odds[3] + f.odds[2] then 2 else 1
	local pool, sum, acc = f.pools[rank], 0, 0
	for _, q in pool do sum += q.w end
	local pick = pool[1]
	for _, q in pool do
		acc += q.w / sum
		if r2 < acc then pick = q break end
	end
	local out = { id = pick.id, tier = pick.tier, mut = f.top.mut, size = f.top.size, rank = rank, new = not s.index[pick.id .. pick.tier], from = s.fuse.pets }
	L.give(s, pick.id, uid, pick.tier, f.top.mut, f.top.size)
	s.fuse = {}
	return true, nil, out
end
function L.remove(s: State, uid: string): (boolean, string?)
	for i, p in s.pets do
		if p.uid == uid then
			if p.lock then return false, "This pet is locked" end
			if #s.pets == 1 then return false, "Keep at least one pet" end
			table.remove(s.pets, i)
			return true
		end
	end
	return false, "Pet not found"
end
function L.zonePrice(w: number, z: number): number
	local p = if z == 1 then Config.Ease.world[w] else L.zone(w, z).price * Config.Ease.zone
	if p <= 0 then return 0 end
	local k = 10 ^ (math.floor(math.log10(p)) - 1) -- two digits are enough
	return math.floor(p / k + 0.5) * k
end
function L.unlock(s: State, w: number, z: number): (boolean, string?)
	local zone = L.zone(w, z)
	if not zone then return false, "No such zone" end
	if s.unlocked[w .. "" .. z] then return false, "Already open" end
	local pw, pz = if z > 1 then w else w - 1, if z > 1 then z - 1 else 4
	if pw >= 1 and not s.unlocked[pw .. "" .. pz] then return false, "Open the zone before it first" end
	local price = L.zonePrice(w, z)
	if s.coins < price then return false, "Not enough coins" end
	s.coins -= price
	s.unlocked[w .. "" .. z] = true
	return true
end
-- rebirth keeps pets, gems, index, worlds; resets coins and zones of the current run
function L.rebirth(s: State): (boolean, string?)
	local c = L.rebirthCost(s.rebirths)
	if s.coins < c then return false, "Not enough coins" end
	s.coins = 0
	s.rebirths += 1
	return true, nil
end
function L.wheelPick(r: number): number
	local sum = 0
	for _, w in Config.Wheel do sum += w.w end
	local acc = 0
	for i, w in Config.Wheel do
		acc += w.w / sum
		if r < acc then return i end
	end
	return 1
end
-- coins for gifts scale with the best open zone, so they stay useful
function L.scale(s: State): number
	local best = L.zone(1, 1).reward
	for k in s.unlocked do
		local z = L.zone(tonumber(string.sub(k, 1, 1)) :: number, tonumber(string.sub(k, 2)) :: number)
		if z then best = math.max(best, z.reward) end
	end
	return best * Config.Ease.gift
end

-- ---------- reasons to come back ----------
function L.day(now: number): number return now // 86400 end
function L.tomorrow(now: number): number return 86400 - now % 86400 end
function L.dailyReady(s: State, now: number): boolean return L.day(now) > L.day(s.daily) end
-- the box of the calendar that comes next (or that was opened today) and the present in box i of that week
function L.calendar(s: State, i: number): any
	local g = table.clone(Config.Calendar[i])
	g.gems = math.floor(g.gems * (1 + 0.1 * math.min(s.streak // 7, 10)) + 0.5)
	return g
end
-- the three quests of a day
function L.quests(day: number): { any }
	local out = {}
	for i, row in Config.Quests do out[i] = row[(day + i * 5) % #row + 1] end
	return out
end
-- something was done: counts for the goals and for the quests of today (they are made by Core.today)
function L.bump(s: State, kind: string, n: number)
	s.stats[kind] = (s.stats[kind] or 0) + n
	for i, q in L.quests(s.quests.day) do
		if q.kind == kind then
			local k = tostring(i)
			s.quests.n[k] = math.min((s.quests.n[k] or 0) + n, q.need)
		end
	end
end
function L.questDone(s: State, i: number): boolean
	return (s.quests.n[tostring(i)] or 0) >= L.quests(s.quests.day)[i].need
end
function L.found(s: State): number
	local n = 0
	for _, d in Data.pets do
		for t = 1, #Config.Tiers do if s.index[d.id .. t] then n += 1 break end end
	end
	return n
end
function L.bookReady(s: State): boolean
	local goal = (s.book + 1) * Config.Book.every
	return goal <= #Data.pets and L.found(s) >= goal
end
-- how far a long goal is
function L.value(s: State, id: string): number
	if id == "days" then return s.streak elseif id == "egg" then return s.eggs elseif id == "rebirth" then return s.rebirths elseif id == "zone" then
		local n = 0
		for _ in s.unlocked do n += 1 end
		return n
	end
	return s.stats[id] or 0
end
function L.goalReady(s: State, g: any): boolean
	local need = g.steps[(s.goals[g.id] or 0) + 1]
	return need ~= nil and L.value(s, g.id) >= need
end
-- how many presents wait in every window
function L.waiting(s: State, now: number, session: number): { [string]: number }
	local r = { Daily = if L.dailyReady(s, now) then 1 else 0, Quests = 0, Gifts = 0, Wheel = if now - s.spin >= Config.WheelWait then 1 else 0, Goals = 0, Index = if L.bookReady(s) then 1 else 0, Fusion = if L.fuseLeft(s, now) == 0 then 1 else 0 }
	if s.quests.day == L.day(now) then
		for i = 1, #Config.Quests do if L.questDone(s, i) and not s.quests.got[tostring(i)] then r.Quests += 1 end end
	end
	for i, g in Config.Gifts do if not s.gifts[tostring(i)] and g.min * 60 <= session then r.Gifts += 1 end end
	for _, g in Config.Goals do if L.goalReady(s, g) then r.Goals += 1 end end
	return r
end
function L.offline(s: State, now: number): number
	local t = math.clamp(now - s.last, 0, Config.Return.most)
	if t < 300 or #L.team(s) == 0 then return 0 end
	return L.scale(s) * t / 60 * Config.Return.rate * L.boost(s, "offline", 1, 1, now)
end
-- what waits for a player who comes back: coins, or a secret pet instead of them; and is it long enough for WELCOME BACK? luck: 0..1
function L.comeback(s: State, now: number, luck: number): (number, string?, boolean)
	local gift = L.offline(s, now)
	local long = gift > 0 and now - s.last >= Config.Return.away
	if long and luck < Config.Return.secret then
		for _, q in Data.pets do if q.world == s.world and q.rarity == "Secret" then return 0, q.id, true end end
	end
	return gift, nil, long
end
return L
