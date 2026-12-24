--!strict
-- Everything a player can ask the server for. No services here: Core.act(env, state, name, ...) -> ok, message, extra
local Shared = script.Parent.Parent.Shared
local Config, L, Codes = require(Shared.Config), require(Shared.Logic), require(Shared.Codes)
local Mut = require(Shared.Mutations)
local Core = {}
export type Env = {
	now: number, session: number, random: () -> number, uid: () -> string,
	near: (what: string, world: number, zone: number) -> boolean, -- is the player really standing there
	buy: (kind: string, id: number) -> (), toy: { [string]: number },
}
local A: { [string]: (Env, any, ...any) -> (boolean, string?, any) } = {}
local function int(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= v or v % 1 ~= 0 or v < lo or v > hi then return nil end
	return v
end
local function text(v: any): string? return if type(v) == "string" and #v <= 60 then v else nil end

function A.Best(_, s) L.best(s); return true end
function A.Equip(_, s, uid) return L.equip(s, text(uid) or "") end
function A.Delete(_, s, uid) return L.remove(s, text(uid) or "") end
function A.Lock(_, s, uid)
	for _, p in s.pets do
		if p.uid == uid then p.lock = not p.lock; return true end
	end
	return false, "Pet not found"
end
function A.Upgrade(_, s, id) local k = text(id); if not k then return false end; return L.buyUpgrade(s, k) end
function Core.boost(s: any, id: string, now: number)
	for _, b in Config.Boosts do
		if b.id == id then s.boosts[id] = math.max(s.boosts[id] or 0, now) + b.time end
	end
end
local function prize(env: Env, s: any, g: any): string
	local t = {}
	if g.coins and g.coins > 0 then
		local n = g.coins * L.scale(s)
		Core.coins(s, n)
		table.insert(t, L.fmt(n) .. " coins")
	end
	if g.gems and g.gems > 0 then s.gems += g.gems; table.insert(t, g.gems .. " gems") end
	if g.boost then
		Core.boost(s, g.boost, env.now)
		for _, b in Config.Boosts do if b.id == g.boost then table.insert(t, b.name) end end
	end
	return "You got " .. table.concat(t, " + ") .. "!"
end
function Core.coins(s: any, n: number)
	s.coins = math.min(s.coins + n, 1e300)
	s.total = math.min(s.total + n, 1e300)
end
function A.Code(env, s, code)
	local c = text(code)
	c = if c then string.upper((string.gsub(c, "%s", ""))) else nil
	local g = c and (Codes :: any)[c]
	if not c or not g then return false, "This code does not exist" end
	if s.codes[c] then return false, "You already used this code" end
	s.codes[c] = true
	return true, prize(env, s, g)
end
function A.Gift(env, s, i)
	local n = int(i, 1, #Config.Gifts)
	if not n then return false end
	if s.gifts[tostring(n)] then return false, "Already claimed" end
	if env.session < Config.Gifts[n].min * 60 then return false, "Not ready yet" end
	s.gifts[tostring(n)] = true
	return true, prize(env, s, Config.Gifts[n])
end
-- the present of today: in the window or at the chest on the map
function A.Daily(env, s)
	if not L.dailyReady(s, env.now) then return false, "Next present in " .. L.clock(L.tomorrow(env.now)) end
	local i = s.streak % 7 + 1
	local g = L.calendar(s, i)
	s.daily = env.now
	s.streak += 1
	local msg = prize(env, s, g)
	if not g.pet then return true, msg, { day = i } end
	local w, z = 1, 1
	for a = 1, 5 do for b = 1, 4 do if s.unlocked[a .. "" .. b] then w, z = a, b end end end
	local pet = L.roll("W" .. w .. "E" .. z, L.boost(s, "luck", w, z, env.now), env.random())
	local mut, size, fresh = Mut.sure(env.random()), Mut.rollSize(env.random()), not s.index[pet .. 1]
	L.give(s, pet, env.uid(), 1, mut, size)
	L.bump(s, "mut", 1)
	return true, msg, { day = i, pet = pet, mut = mut, size = size, new = fresh }
end
-- new quests at midnight (UTC); a finished one that was not taken yesterday is paid now
function Core.today(env: Env, s: any): boolean
	local day, q = L.day(env.now), s.quests
	if q.day == day then return false end
	if q.day > 0 then
		for i, d in L.quests(q.day) do
			if L.questDone(s, i) and not q.got[tostring(i)] then prize(env, s, d) end
		end
	end
	s.quests = { day = day, n = {}, got = {} }
	return true
end
-- 1..3 = a quest, 4 = the present for all of them
function A.Quest(env, s, i)
	local n = int(i, 1, #Config.Quests + 1)
	if not n then return false end
	Core.today(env, s)
	local got, k = s.quests.got, tostring(n)
	if got[k] then return false, "Already claimed" end
	if n > #Config.Quests then
		for q = 1, #Config.Quests do if not L.questDone(s, q) then return false, "Finish all quests first" end end
	elseif not L.questDone(s, n) then return false, "Not finished yet" end
	got[k] = true
	return true, prize(env, s, if n > #Config.Quests then Config.QuestBonus else L.quests(s.quests.day)[n])
end
function A.Goal(env, s, id)
	for _, g in Config.Goals do
		if g.id == id then
			if not L.goalReady(s, g) then return false, "Not finished yet" end
			local k = (s.goals[g.id] or 0) + 1
			s.goals[g.id] = k
			return true, prize(env, s, { gems = Config.GoalGems[k] })
		end
	end
	return false
end
function A.Book(env, s)
	if not L.bookReady(s) then return false, "Find more pets first" end
	s.book += 1
	return true, prize(env, s, { gems = Config.Book.gems })
end
function A.Spin(env, s)
	if env.now - s.spin < Config.WheelWait then return false, "Next free spin in " .. L.clock(Config.WheelWait - (env.now - s.spin)) end
	s.spin = env.now
	s.spins += 1
	L.bump(s, "spin", 1)
	local i = L.wheelPick(env.random())
	return true, prize(env, s, Config.Wheel[i]), i
end
function A.Setting(_, s, id, on)
	if type(id) ~= "string" or s.settings[id] == nil or type(on) ~= type(s.settings[id]) then return false end
	if type(on) == "number" then
		if on ~= on then return false end
		on = math.clamp(math.floor(on * 10 + 0.5) / 10, 0, 1)
	end
	s.settings[id] = on
	return true
end
function A.Fuse(env, s, uids)
	if type(uids) ~= "table" or #uids ~= Config.FuseCount then return false, "Put in " .. Config.FuseCount .. " pets" end
	if not env.near("EggShop", s.world, 0) then return false, "Come to the Fusion Lab" end
	return L.fuse(s, uids, env.now)
end
function A.FuseSkip(env, s)
	if not env.near("EggShop", s.world, 0) then return false, "Come to the Fusion Lab" end
	return L.fuseSkip(s, env.now)
end
function A.FuseClaim(env, s)
	if not env.near("EggShop", s.world, 0) then return false, "Come to the Fusion Lab" end
	local ok, msg, out = L.fuseClaim(s, env.now, env.random(), env.random(), env.uid())
	if ok then L.bump(s, "fuse", 1) end
	return ok, msg, out
end
function A.Rebirth(_, s)
	local ok, msg = L.rebirth(s)
	return ok, if ok then "Rebirth " .. s.rebirths .. "!  +" .. s.rebirths * 50 .. "% coins" else msg
end
function A.Unlock(env, s, w, z)
	local a, b = int(w, 1, 5), int(z, 1, 4)
	if not a or not b then return false end
	local ok, msg = L.unlock(s, a, b)
	return ok, if ok then L.zone(a, b).name .. " is open!" else msg
end
function A.Travel(_, s, w, z)
	local a, b = int(w, 1, 5), int(z, 0, 4)
	if not a or not b then return false end
	if not s.unlocked[a .. "1"] or (b > 0 and not s.unlocked[a .. "" .. b]) then return false, "Unlock it first" end
	s.world, s.zone = a, math.max(b, 1)
	return true
end
function A.Hatch(env, s, eggId, count)
	local id, n = text(eggId), int(count, 1, 3)
	local e = id and L.egg(id)
	if not id or not e or n == 2 or not n then return false, "No such egg" end
	if n == 3 and not s.passes.Triple then return false, "You need the 3X Hatch pass" end
	if s.world ~= e.world or not env.near("Egg", e.world, e.zone) then return false, "Come closer to the egg" end
	local ok, msg = L.canHatch(s, id, n)
	if not ok then return false, msg end
	s.coins -= e.price * n
	local luck, out = L.boost(s, "luck", e.world, e.zone, env.now), {}
	for _ = 1, n do
		local pet = L.roll(id, luck, env.random())
		local fresh = not s.index[pet .. 1]
		local mut = Mut.roll(env.random(), luck)
		local size = Mut.rollSize(env.random())
		L.give(s, pet, env.uid(), 1, mut, size)
		s.eggs += 1
		L.bump(s, "egg", 1)
		if mut then L.bump(s, "mut", 1) end
		table.insert(out, { id = pet, new = fresh, mut = mut, size = size })
	end
	return true, nil, out
end
-- small rewards for playing with things on the map
Core.Toys = { Trampoline = 1, Cannon = 3, Treadmill = 1, Hoop = 2, JumpPad = 1, Pen = 2, Windmill = 1, Cave = 4, Peak = 6 } :: { [string]: number }
function A.Toy(env, s, kind, i)
	local k, n = text(kind), int(i, 1, 40)
	local r = k and Core.Toys[k]
	if not r or not n or not k then return false end
	local key = s.world .. k .. n
	if env.now - (env.toy[key] or -1e9) < (if k == "Treadmill" then L.runTime(s) - 1 else 45) or env.now - (env.toy.any or 0) < 1 then return false end
	if not env.near(k, s.world, n) then return false end
	env.toy[key], env.toy.any = env.now, env.now
	local coins = if k == "Pen" then L.arena(s, env.now) else L.scale(s) * r * 4
	L.bump(s, "toy", 1)
	local fast = 0
	if k == "Treadmill" then
		coins, fast = L.run(s)
		s.speed += fast
	end
	Core.coins(s, coins)
	return true, "+" .. L.fmt(coins) .. " coins" .. (if fast > 0 then "   +" .. fast .. " speed" else "")
end
-- the next level of the treadmills of this world
function A.Mill(env, s)
	local w = s.world
	local lvl = L.mill(s, w)
	local cost = L.millCost(w, lvl)
	if not cost then return false, "It is at the highest level" end
	local near = false
	for i = 1, 5 do near = near or env.near("Treadmill", w, i) == true end
	if not near then return false, "Go to a treadmill" end
	if s.coins < cost then return false, "Not enough coins" end
	s.coins -= cost
	s.mill[tostring(w)] = lvl + 1
	return true, nil, lvl + 1
end
function A.Offered(_, s) s.offered = true; return true end -- the starter pack has shown itself, never again
function A.Tutorial(_, s, step)
	local n = int(step, 0, 20)
	if not n then return false end
	if n >= 2 and (s.tutorial or 0) < 2 and s.total < 3000 then s.gems += 25 end -- a present for finishing
	s.tutorial = math.max(s.tutorial or 0, n)
	return true
end
function A.Pass(env, s, key)
	for _, p in Config.Passes do
		if p.key == key then
			if s.passes[p.key] then return false, "You already own it" end
			if p.id == 0 then return true end
			env.buy("pass", p.id)
			return true
		end
	end
	return false
end
function A.Product(env, s, key)
	for _, p in Config.Products do
		if p.key == key then
			if p.id == 0 then return true end
			-- what the button promised is what comes, also when the receipt arrives after a rebirth
			if p.coins then s.promise[p.key] = p.coins * L.scale(s) end
			env.buy("product", p.id)
			return true
		end
	end
	return false
end
function Core.act(env: Env, s: any, name: any, ...: any): (boolean, string?, any)
	local f = type(name) == "string" and A[name]
	if not f then return false, "Unknown action" end
	Core.today(env, s)
	return f(env, s, ...)
end
-- the things inside a pack
function Core.pack(s: any, p: any, coins: number?, now: number)
	if p.gems then s.gems += p.gems end
	if coins then Core.coins(s, coins) end
	for _, id in p.boosts or {} do s.boosts[id] = math.max(s.boosts[id] or 0, now) + p.time end
end
-- a pass the player really owns. New = bought right now. Things of a pack are given only the first time
function Core.own(s: any, p: any, now: number): boolean
	local new = not s.passes[p.key]
	s.passes[p.key] = true
	if p.time and not s.given[p.key] then
		s.given[p.key] = true
		Core.pack(s, p, p.coins and p.coins * L.scale(s), now)
	end
	return new
end
-- one paid product; returns false when it is unknown
function Core.product(s: any, id: number, robux: number, now: number): boolean
	for _, p in Config.Products do
		if p.id == id and id ~= 0 then
			local coins = p.coins and math.max(p.coins * L.scale(s), tonumber(s.promise[p.key]) or 0)
			s.promise[p.key] = nil
			Core.pack(s, p, coins, now)
			s.donated += if robux > 0 then robux else p.robux
			return true
		end
	end
	return false
end
Core.names = {}
for k in A do table.insert(Core.names, k) end
return Core
