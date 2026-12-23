-- lune run tests/logic : every server action, save repair, balance of all 20 zones
local process = require("@lune/process")
local E = require("./env")
local L, Config, Core = E.load("src/shared/Logic"), E.load("src/shared/Config"), E.load("src/server/Core")
local Mut = E.load("src/shared/Mutations")
L.init(E.data)
local fails, n = 0, 0
local function ok(name: string, v: any)
	n += 1
	if not v then fails += 1; print("FAIL", name) end
end
local now, id, rnd = 2e9, 0, 0.3
local bought = {}
local toy = {}
local function env(session: number?): any
	return { now = now, session = session or 0, random = function() return rnd end, uid = function() id += 1; return "p" .. id end, near = function() return true end, buy = function(k, i) table.insert(bought, k .. i) end, toy = toy }
end
local s = L.new(now)
local function act(name, ...) return Core.act(env(), s, name, ...) end
-- garbage from an exploiter must never throw or give anything
local junk = { false, true, -1, 0, 0 / 0, math.huge, 1.5, "x", "", {}, 99 }
for _, name in Core.names do
	for _, a in junk do
		for _, b in junk do
			local c, g = s.coins, s.gems
			local good, err = pcall(Core.act, env(), s, name, a, b)
			ok("junk " .. name .. " " .. tostring(err), good)
			if name ~= "Spin" and name ~= "Daily" and name ~= "Quest" and name ~= "Gift" and name ~= "Tutorial" then ok("junk pays " .. name, s.coins <= c and s.gems <= g) end
		end
	end
end
do -- somebody comes back: coins, or a secret pet of the world instead of them
	local b = L.new(now)
	L.give(b, E.data.pets[1].id, "back", 1)
	L.best(b)
	local function back(away, luck) b.last = now - away; return L.comeback(b, now, luck) end
	local c, p = back(299, 0); ok("too early", c == 0 and p == nil)
	local long
	c, p, long = back(36000 - 1, 0); ok("less than 10 hours: only coins, no card", c > 0 and p == nil and not long)
	c, p, long = back(36000, Config.Return.secret); ok("coins", c > 0 and p == nil and long)
	c = (back(7200, 1))
	ok("two hours give twice as much as one", math.abs(c / (back(3600, 1)) - 2) < 1e-6)
	ok("not more than 12 hours", (back(12 * 3600, 1)) == (back(80 * 3600, 1)))
	for w = 1, 5 do
		b.world = w
		c, p = back(36000, 0)
		local d = p and L.pet(p)
		ok("secret of world " .. w, c == 0 and d and d.rarity == "Secret" and d.world == w)
	end
	b.pets = {}
	c, p = back(36000, 0); ok("nothing without pets", c == 0 and p == nil)
	ok("the chance", Config.Return.secret == 0.03)
end
ok("unknown", not (Core.act(env(), s, "Nope")))
s = L.new(now)
toy = {}
s.coins = 99
ok("no money", not (act("Hatch", "W1E1", 1)))
s.coins = 1000
local good, _, out = act("Hatch", "W1E1", 1)
ok("hatch", good and #out == 1 and out[1].new and s.coins == 900 and #s.pets == 1 and s.pets[1].eq)
ok("triple needs pass", not (act("Hatch", "W1E1", 3)))
s.passes.Triple = true
ok("triple", (act("Hatch", "W1E1", 3)) and #s.pets == 4 and s.coins == 600)
ok("limit", #L.team(s) == Config.StartSlots)
ok("equip over limit", not (act("Equip", s.pets[4].uid)))
ok("unequip", (act("Equip", s.pets[1].uid)) and (act("Equip", s.pets[4].uid)))
ok("locked zone egg", not (act("Hatch", "W1E2", 1)))
ok("lock", (act("Lock", s.pets[1].uid)) and not (act("Delete", s.pets[1].uid)))
ok("delete", (act("Delete", s.pets[2].uid)) and #s.pets == 3)
local five = {}
for _ = 1, 5 do L.give(s, "CapybarelloTosterino", "f" .. id, 1); table.insert(five, "f" .. id); id += 1 end
s.pets[1].lock = nil
ok("four are too few", not (act("Fuse", { five[1], five[2], five[3], five[4] })))
ok("one pet twice", not (act("Fuse", { five[1], five[1], five[2], five[3], five[4] })))
ok("fuse", (act("Fuse", five)) and s.fuse.pets ~= nil)
ok("busy", not (act("Fuse", five)))
ok("claim too early", not (act("FuseClaim")))
s.gems = 1000
ok("skip", (act("FuseSkip")) and s.gems < 1000)
ok("claim", (act("FuseClaim")) and s.fuse.pets == nil)
ok("arena grows", L.arena(s, now) >= 15 * L.scale(s))
s.gems = 1e6
s.coins = 1e30
for _, u in Config.Upgrades do
	local k = 0
	while (act("Upgrade", u.id)) do k += 1 end
	ok("upgrade " .. u.id, k == u.max)
end
ok("slots", L.slots(s) == 8)
for _, b in Config.Boosts do ok("boosts are not for gems", not (act("Boost", b.id))) end
for _, c in { "RELEASE", " brainrot ", "lucky", "studs" } do ok("code " .. c, (act("Code", c)) and not (act("Code", c))) end
for i, g in Config.Gifts do ok("gift early", not (act("Gift", i))); ok("gift", (Core.act(env(g.min * 60), s, "Gift", i))) end
ok("daily", (act("Daily")) and not (act("Daily")))
do -- a month of coming back: calendar, quests, goals, index
	local s0, now0 = s, now
	s = L.new(now)
	ok("no quest yet", not (act("Quest", 1)) and not (act("Quest", 4)) and not (act("Goal", "foe")) and not (act("Book")))
	local gems = 0
	for d = 1, 30 do
		local fine, _, x = act("Daily")
		ok("day " .. d, fine and s.streak == d and x.day == (d - 1) % 7 + 1)
		ok("pet on day seven " .. d, (x.pet ~= nil) == (d % 7 == 0) and (x.pet == nil or Mut.real(x.mut)))
		ok("only once a day", not (act("Daily")) and L.waiting(s, now, 0).Daily == 0)
		local g = L.calendar(s, 1).gems
		ok("weeks grow", g >= gems); gems = g
		for i, q in L.quests(L.day(now)) do
			if q.kind == "mut" and d % 7 == 0 then continue end -- the pet of the seventh day has done it already
			ok("quest early", not (act("Quest", i)))
			L.bump(s, q.kind, q.need - 1)
			ok("quest almost", L.questDone(s, i) == false)
			L.bump(s, q.kind, 1)
		end
		ok("three wait", L.waiting(s, now, 0).Quests == 3)
		if d % 3 > 0 then
			local c = s.gems
			for i = 1, 4 do ok("quest", (act("Quest", i)) and not (act("Quest", i))) end
			ok("quest gems", s.gems > c and s.boosts.luck and s.boosts.luck > now)
			now += 86400
		else -- not taken: they are paid on the next day
			local c = s.gems
			now += 86400 * (if d % 2 == 0 then 1 else 5) -- some days are missed
			act("Setting", "sfx", true)
			ok("paid later", s.gems > c and s.quests.day == L.day(now) and next(s.quests.n) == nil)
		end
	end
	ok("a missed day takes nothing", s.streak == 30)
	for _, g in Config.Goals do
		ok("gems for every step", #g.steps <= #Config.GoalGems)
		for i = 2, #g.steps do ok("steps grow", g.steps[i] > g.steps[i - 1]) end
	end
	s.goals, s.stats.foe = {}, 260
	ok("goal", (act("Goal", "foe")) and (act("Goal", "foe")) and not (act("Goal", "foe")) and s.goals.foe == 2)
	s.stats.foe = 1e9
	for _ = 1, 9 do act("Goal", "foe") end
	ok("goal ends", s.goals.foe == 5 and not L.goalReady(s, Config.Goals[2]))
	s.index = {}
	for i, d in E.data.pets do s.index[d.id .. (i % 3 + 1)] = true end
	ok("all found", L.found(s) == #E.data.pets)
	local before = L.boost(s, "coins", 1, 1, now + 1e6)
	local k = 0
	while (act("Book")) do k += 1 end
	ok("book", k == #E.data.pets // 10 and math.abs(L.boost(s, "coins", 1, 1, now + 1e6) / before - 1 - k * Config.Book.coins) < 1e-9)
	local old = L.new(now); for _, x in { "streak", "stats", "quests", "goals", "book" } do (old :: any)[x] = nil end
	old = L.repair(old, now)
	ok("old save", old.streak == 0 and old.book == 0 and (Core.act(env(), old, "Daily")))
	local sick = L.new(now); (sick :: any).quests = { day = "x" }
	ok("sick save", (Core.act(env(), L.repair(sick, now), "Daily")))
	s, now = s0, now0
end
ok("spin", (act("Spin", false)) and not (act("Spin", false)) and not (act("Spin", true)))
for w = 1, 5 do
	for z = 1, 4 do
		if w > 1 and z == 1 then s.coins = E.data.worlds[w].price * 0.999; ok("world needs all coins", not (act("Unlock", w, z))) end
		if w + z > 2 then s.coins = 1e40; ok("unlock " .. w .. z, (act("Unlock", w, z))) end
		ok("travel " .. w .. z, (act("Travel", w, z)) and s.world == w)
		for _, e in E.data.eggs do if e.world == w and e.zone == z then
			local sum = 0
			for _, luck in { 1, 2, 9 } do
				local t = L.chances(e.id, luck)
				sum = 0
				for q, c in t do sum += c.chance; if q > 1 then ok("order " .. e.id .. " luck " .. luck, c.chance <= t[q - 1].chance + 1e-9) end end
				ok("sum", math.abs(sum - 1) < 1e-9)
			end
			s.pets = {}
			ok("egg " .. e.id, (act("Hatch", e.id, 1)))
		end end
	end
end
s.coins = 0
ok("rebirth poor", not (act("Rebirth")))
s.coins = L.rebirthCost(s.rebirths)
local r = s.rebirths
ok("rebirth", (act("Rebirth")) and s.rebirths == r + 1 and s.coins == 0)
ok("toy", (act("Toy", "Trampoline", 1)) and not (act("Toy", "Trampoline", 1)))
-- Robux: nothing without an id, nothing without a purchase, everything promised after it
s = L.new(now)
act("Pass", "Coins2"); act("Product", "CoinPack5"); act("Product", "GemPack5"); act("Pass", "Starter")
ok("no id: nothing", #bought == 0 and next(s.passes) == nil and s.coins == 100 and s.gems == 10 and next(s.boosts) == nil)
ok("id 0 is no product", not Core.product(s, 0, 100, now) and s.donated == 0)
for i, p in Config.Passes do p.id = 100 + i end
for i, p in Config.Products do p.id = 900 + i end
for _, p in Config.Products do
	s = L.new(now)
	act("Product", p.key)
	ok("prompt " .. p.key, #bought == 1 and bought[1] == "product" .. p.id and s.coins == 100 and s.gems == 10 and next(s.boosts) == nil)
	table.clear(bought)
	ok("paid " .. p.key, Core.product(s, p.id, p.robux, now) and s.donated == p.robux)
	ok("coins " .. p.key, s.coins == 100 + (p.coins or 0) * L.scale(s))
	ok("gems " .. p.key, s.gems == 10 + (p.gems or 0))
	local k = 0
	for id, t in s.boosts do k += 1; ok("time " .. p.key, table.find(p.boosts, id) and t == now + p.time) end
	ok("boosts " .. p.key, k == #(p.boosts or {}))
end
do
	local text = {}
	for _, p in Config.Products do ok("own icon " .. p.key, not text[p.icon]); text[p.icon] = true end
	for _, p in Config.Passes do ok("own icon " .. p.key, not text[p.icon]); text[p.icon] = true end
end
local before = { coins = L.boost(s, "coins", 1, 1, now + 9e4), gems = L.boost(s, "gems", 1, 1, now + 9e4), dmg = L.boost(s, "dmg", 1, 1, now + 9e4), luck = L.boost(s, "luck", 1, 1, now + 9e4) }
for key, kind in { Coins2 = "coins", GemsX2 = "gems", Damage2 = "dmg", Luck2 = "luck" } do
	for _, p in Config.Passes do if p.key == key then
		act("Pass", key)
		ok("not yet " .. key, not s.passes[key] and L.boost(s, kind, 1, 1, now + 9e4) == before[kind])
		ok("new " .. key, Core.own(s, p, now) and not Core.own(s, p, now))
		ok("double " .. key, L.boost(s, kind, 1, 1, now + 9e4) == before[kind] * 2)
	end end
end
s = L.new(now)
local star = Config.Passes[1]
Core.own(s, star, now); Core.own(s, star, now); s.passes.Starter = nil; Core.own(s, star, now)
ok("starter once", s.gems == 10 + star.gems and s.coins == 100 + star.coins * L.scale(s) and s.boosts.luck == now + 3600)
-- the receipt comes after a rebirth, when coins are worth less: the promised number counts
s = L.new(now); s.unlocked["14"] = true
act("Product", "CoinPack1")
local promised = 1000 * L.scale(s)
s.unlocked = { ["11"] = true }
for _, p in Config.Products do if p.key == "CoinPack1" then Core.product(s, p.id, 49, now) end end
ok("promise", s.coins == 100 + promised and s.promise.CoinPack1 == nil)
ok("repair", #L.repair({ coins = "bad", pets = { { id = "Nope", tier = 1 }, { id = "GattinoCactusini", tier = 9 } } }, now).pets == 0)
for _, v in { 0, 999, 1000, 1234, 99999, 1e6, 1.5e9, 1e33 } do ok("fmt", type(L.fmt(v)) == "string") end
-- everybody has their own boost
local seen = {}
for _, p in E.data.pets do ok("boost of " .. p.id, not seen[p.boost.text]); seen[p.boost.text] = true end
do -- mutations and sizes
	local Mut = E.load("src/shared/Mutations")
	local hits, sizes, n = {}, {}, 60000
	for k = 1, n do local m = Mut.roll(k / n, 1) or "none"; hits[m] = (hits[m] or 0) + 1; local z = Mut.rollSize(k / n) or "none"; sizes[z] = (sizes[z] or 0) + 1 end
	local last = 1e9
	for _, m in Mut.List do
		ok("chance " .. m.id, math.abs((hits[m.id] or 0) / n - m.chance) < 0.0002 and hits[m.id] < last and hits[m.id] > 0)
		last = hits[m.id]
		for _, r in { "Common", "Rare", "Mythic" } do ok("stronger", Mut.power(m.id, r) > 1 and Mut.boost(m.id, r) > 1) end
		for k = 0, 100 do local c = Mut.gradient(m.id, k * 0.013, 0.3, 0.4); ok("letters", #c.Keypoints <= 20 and c.Keypoints[1].Time == 0 and c.Keypoints[#c.Keypoints].Time == 1) end
	end
	ok("most are plain", hits.none > n * 0.75 and sizes.none > n * 0.7)
	for _, d in L.pets() do
		local a = { uid = "a", id = d.id, tier = 1 }
		local b = { uid = "b", id = d.id, tier = 1, mut = "Ruby" }
		local c = { uid = "c", id = d.id, tier = 1, mut = "Ruby", size = "Huge" }
		ok("order " .. d.id, L.petPower(a) < L.petPower(b) and L.petPower(b) < L.petPower(c) and L.petBoost(a) == d.boost.value and L.petBoost(b) > L.petBoost(a) and L.petBoost(c) >= L.petBoost(b))
		ok("words " .. d.id, string.find(L.boostText(c), tostring(L.petBoost(c)), 1, true) ~= nil and L.boostText(a) == d.boost.text)
	end
	local q = L.new(now)
	for k = 1, 5 do L.give(q, "GattinoCactusini", "f" .. k, 1, if k == 2 then "Ruby" else nil, if k == 4 then "Large" else nil) end
	L.give(q, "GattinoCactusini", "stay", 1)
	ok("goes in", (L.fuse(q, { "f1", "f2", "f3", "f4", "f5" }, now)))
	ok("fusion keeps the best", (L.fuseClaim(q, now + 1e5, 0.99, 0.5, "new")) and #q.pets == 2 and q.pets[2].mut == "Ruby")
	q.pets[1].mut, q.pets[1].size = "Golden", "Tiny"
	L.repair(q, now)
	ok("unknown ones are cleaned", q.pets[1].mut == nil and q.pets[1].size == nil)
end
print(n, "checks,", fails, "failed")
-- balance: a greedy player with auto farm on ordinary piles, no passes, no codes
local st = L.new(now)
rnd = 0
local rng = 7
local function rand() rng = (rng * 16807) % 2147483647; return rng / 2147483647 end
local t, lines = 0, {}
local w, z = 1, 1
local piles = { { "Coins", 6 }, { "Crate", 3 }, { "PiggyBank", 1 } }
local guard = 0
while guard < 3000000 do
	guard += 1
	local pick = rand()
	local kind = if pick < 0.6 then "Coins" elseif pick < 0.9 then "Crate" else "PiggyBank"
	local zone = L.zone(w, z)
	local hp = zone.hp * Config.Breakables[kind].hp
	local dmg = L.damage(st, w, z, now)
	if dmg > 0 then -- without a pet nobody fights: first the egg
		t += math.ceil(hp / dmg) * Config.HitTime + 0.8
		st.coins += L.reward(st, kind, w, z, now, false)
	end
	if rand() < Config.GemChance then st.gems += 1 end
	if st.coins >= 3 * L.upgradeCost("power", L.level(st, "power")) then L.buyUpgrade(st, "power") end
	if L.level(st, "slots") < 5 and st.coins > L.upgradeCost("slots", L.level(st, "slots")) * 2 then L.buyUpgrade(st, "slots") end
	local e
	for _, x in E.data.eggs do if x.world == w and x.zone == z then e = x end end
	-- next zone first, eggs while saving
	local nw, nz = if z < 4 then w else w + 1, if z < 4 then z + 1 else 1
	if nw > 5 then break end
	local need = L.zonePrice(nw, nz)
	-- a rebirth is worth it while it is cheap compared with the next goal
	if z == 4 and L.rebirthCost(st.rebirths) < need * 0.12 and st.coins < need then
		if (L.rebirth(st)) then table.insert(lines, string.format("   rebirth %d at %.0f min", st.rebirths, t / 60)) continue end
	elseif st.coins >= need and (L.unlock(st, nw, nz)) then
		table.insert(lines, string.format("W%dZ%d %.0f min (rebirths %d)", nw, nz, t / 60, st.rebirths))
		w, z = nw, nz
	end
	local low = math.huge
	for _, p in L.team(st) do low = math.min(low, L.petPower(p)) end
	local want = #L.team(st) < L.slots(st) or low < L.pet(e.pets[3].id).power
	if want and st.coins >= e.price then
		st.coins -= e.price
		t += 3
		id += 1
		L.give(st, L.roll(e.id, L.boost(st, "luck", w, z, now), rand()), "b" .. id, 1)
		L.best(st)
		while #st.pets > 40 do -- keep the best
			for i = #st.pets, 1, -1 do if not st.pets[i].eq then table.remove(st.pets, i) break end end
		end
	end
end
print("progress of a free player:")
for _, l in lines do print("  " .. l) end
if fails > 0 then process.exit(1) end
