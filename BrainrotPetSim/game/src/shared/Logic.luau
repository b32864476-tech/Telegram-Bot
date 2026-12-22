--!strict
-- Pure rules of the game: no Roblox services here, so everything can be tested outside Studio.
local Config = require(script.Parent.Config)
local L = {}

export type OwnedPet = { uid: string, id: string, tier: number, eq: boolean?, lock: boolean? }
export type State = {
	coins: number, gems: number, rebirths: number, world: number, zone: number, total: number, donated: number,
	pets: { OwnedPet }, index: { [string]: boolean }, up: { [string]: number }, boosts: { [string]: number },
	gifts: { [string]: boolean }, codes: { [string]: boolean }, settings: { [string]: any }, passes: { [string]: boolean },
	daily: number, spin: number, spins: number, unlocked: { [string]: boolean }, joined: number, last: number, playtime: number,
	receipts: { [string]: boolean }, eggs: number, tutorial: number,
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
function L.clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then return string.format("%dh %02dm", sec // 3600, sec % 3600 // 60) end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

function L.new(now: number): State
	return { coins = 100, gems = 10, rebirths = 0, world = 1, zone = 1, total = 0, donated = 0, pets = {}, index = {}, up = {}, boosts = {}, gifts = {}, codes = {}, settings = { music = true, musicVol = 0.7, sfx = true, fast = false, others = true, auto = false, skip = false }, passes = {}, daily = 0, spin = 0, spins = 0, unlocked = { ["11"] = true }, joined = now, last = now, playtime = 0, receipts = {}, eggs = 0, tutorial = 0 }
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
	for i = #s.pets, 1, -1 do
		local p = s.pets[i]
		if type(p) ~= "table" or not PET[p.id] or not Config.Tiers[p.tier] then table.remove(s.pets, i) end
	end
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
-- pays for one level; pet slots cost coins, everything else costs gems
function L.buyUpgrade(s: State, id: string): (boolean, string?)
	local u = L.upgrade(id)
	if not u then return false, "No such upgrade" end
	local lvl = L.level(s, id)
	if lvl >= u.max then return false, "Already at max" end
	local cost = L.upgradeCost(id, lvl)
	local money = if u.coins then "coins" else "gems"
	if (s :: any)[money] < cost then return false, "Not enough " .. money end;
	(s :: any)[money] -= cost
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
	return PET[p.id].power * Config.Tiers[p.tier].mult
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
				add += b.value / 100 * (1 + 0.5 * (p.tier - 1))
			end
		end
	end
	local m = 1 + add
	for _, b in Config.Boosts do
		if b.kind == kind and (s.boosts[b.id] or 0) > now then m *= b.mult end
	end
	if kind == "dmg" then m *= 1 + L.level(s, "power") * 0.10 end
	if kind == "luck" then m *= (1 + L.level(s, "luck") * 0.06) * (if s.passes.Luck2 then 2 else 1) end
	if kind == "walk" then m *= 1 + L.level(s, "speed") * 0.05 end
	if kind == "magnet" then m *= 1 + L.level(s, "magnet") * 0.15 end
	if kind == "coins" then m *= (1 + s.rebirths * Config.RebirthBonus) * (if s.passes.Coins2 then 2 else 1) end
	if s.passes.VIP and (kind == "coins" or kind == "gems" or kind == "dmg") then m *= 1.25 end
	return m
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
function L.reward(s: State, kind: string, w: number, z: number, now: number, event: boolean): number
	local base = L.zone(w, z).reward * Config.Breakables[kind].reward
	local m = L.boost(s, "coins", w, z, now) * (if event then Config.EventMult else 1)
	if kind == "Chest" or kind == "ChestSecret" then m *= L.boost(s, "chest", w, z, now) end
	return base * m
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
function L.give(s: State, id: string, uid: string, tier: number?): OwnedPet
	local p: OwnedPet = { uid = uid, id = id, tier = tier or 1, eq = #L.team(s) < L.slots(s) }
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
function L.fuse(s: State, id: string, tier: number, uid: string): (boolean, string?)
	if not PET[id] or not Config.Tiers[tier + 1] then return false, "This pet is already Rainbow" end
	if L.count(s, id, tier) < Config.FuseCount then return false, "You need " .. Config.FuseCount .. " equal pets" end
	local left, eq = Config.FuseCount, false
	for i = #s.pets, 1, -1 do
		local p = s.pets[i]
		if left > 0 and p.id == id and p.tier == tier and not p.lock then
			eq = eq or (p.eq == true)
			table.remove(s.pets, i)
			left -= 1
		end
	end
	local p = L.give(s, id, uid, tier + 1)
	p.eq = eq or p.eq
	return true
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
	return if z == 1 then Data.worlds[w].price else L.zone(w, z).price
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
	return best
end
function L.offline(s: State, now: number): number
	local t = math.clamp(now - s.last, 0, 8 * 3600)
	if t < 300 or #L.team(s) == 0 then return 0 end
	return L.scale(s) * t / 60 * 0.5 * L.boost(s, "offline", 1, 1, now)
end
return L
