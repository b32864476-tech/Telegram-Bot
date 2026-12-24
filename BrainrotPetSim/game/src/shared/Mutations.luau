--!strict
-- Mutations: a pet can come out of an egg (or from a boss) in special colours and with much stronger boosts. Pure code, tested outside Studio.
local M = {}
export type Mutation = {
	id: string, name: string, chance: number, mult: number, -- chance per hatch without luck; how much stronger it is on a Rare pet
	top: Color3, low: Color3, accent: Color3, -- the body runs from low (feet) to top (head), the other parts get the accent
	fx: string, rate: number, light: number, glow: Color3?, -- particles (Puppet); how strong and in which colour it shines
	eye: Color3?, -- the glowing parts, the eyes too, when the accent is too dark for them: a dark eye between black lids looks closed
}
local rgb = Color3.fromRGB
-- from usual to nearly impossible
M.List = {
	{ id = "Silver", name = "SILVER", chance = 1 / 14, mult = 1.5, top = rgb(240, 246, 255), low = rgb(142, 158, 190), accent = rgb(86, 102, 140), eye = rgb(96, 224, 255), fx = "glint", rate = 3, light = 0 },
	{ id = "Candy", name = "CANDY", chance = 1 / 22, mult = 2, top = rgb(255, 132, 206), low = rgb(110, 216, 255), accent = rgb(255, 240, 150), fx = "stud", rate = 3, light = 0 },
	{ id = "Toxic", name = "TOXIC", chance = 1 / 35, mult = 2.5, top = rgb(190, 255, 40), low = rgb(24, 160, 52), accent = rgb(132, 48, 226), eye = rgb(238, 112, 255), fx = "bubble", rate = 5, light = 0 },
	{ id = "Frozen", name = "FROZEN", chance = 1 / 55, mult = 3, top = rgb(214, 250, 255), low = rgb(52, 160, 255), accent = rgb(24, 92, 214), eye = rgb(236, 253, 255), fx = "snow", rate = 6, light = 0.6 },
	{ id = "Ruby", name = "RUBY", chance = 1 / 90, mult = 4, top = rgb(255, 66, 128), low = rgb(190, 6, 56), accent = rgb(255, 190, 212), fx = "ruby", rate = 6, light = 0.8 },
	{ id = "Magma", name = "MAGMA", chance = 1 / 180, mult = 6, top = rgb(196, 26, 10), low = rgb(255, 132, 10), accent = rgb(255, 206, 40), fx = "ember", rate = 10, light = 1.4 },
	{ id = "Electric", name = "ELECTRIC", chance = 1 / 400, mult = 8, top = rgb(255, 238, 50), low = rgb(20, 170, 255), accent = rgb(255, 255, 255), fx = "bolt", rate = 5, light = 1.6 },
	{ id = "Galaxy", name = "GALAXY", chance = 1 / 1000, mult = 12, top = rgb(216, 60, 255), low = rgb(40, 24, 140), accent = rgb(70, 226, 255), fx = "star", rate = 9, light = 1.6 },
	{ id = "Divine", name = "DIVINE", chance = 1 / 3000, mult = 20, top = rgb(255, 255, 255), low = rgb(255, 246, 222), accent = rgb(255, 196, 40), glow = rgb(255, 232, 150), fx = "halo", rate = 9, light = 1.8 },
} :: { Mutation }
-- the pets of the Fusion Lab wear their colours in the same way
M.Tier = {
	[2] = { id = "Golden", name = "GOLDEN", chance = 0, mult = 1, top = rgb(255, 226, 70), low = rgb(244, 150, 8), accent = rgb(196, 96, 6), eye = rgb(255, 92, 40), fx = "glint", rate = 5, light = 0 },
	[3] = { id = "Rainbow", name = "RAINBOW", chance = 0, mult = 1, top = rgb(255, 90, 200), low = rgb(90, 200, 255), accent = rgb(255, 255, 255), fx = "glint", rate = 7, light = 0.8 },
} :: { [number]: Mutation }
local BY: { [string]: Mutation } = {}
for _, m in M.List do BY[m.id] = m end
for _, m in M.Tier do BY[m.id] = m end
function M.get(id: string?): Mutation? return if id then BY[id] else nil end
function M.real(id: any): boolean return type(id) == "string" and BY[id] ~= nil and BY[id].chance > 0 end
-- a rarer pet makes more out of the same mutation
M.Rarity = { Common = 0.8, Uncommon = 0.9, Rare = 1, Epic = 1.15, Legendary = 1.3, Secret = 1.5, Mythic = 1.75 } :: { [string]: number }
function M.power(id: string?, rarity: string): number
	local m = if id then BY[id] else nil
	return if m and m.chance > 0 then 1 + (m.mult - 1) * (M.Rarity[rarity] or 1) else 1
end
-- the percents of a boost grow slower than the damage
function M.boost(id: string?, rarity: string): number return math.sqrt(M.power(id, rarity)) end
-- r: 0..1. Luck helps, but slowly
function M.roll(r: number, luck: number): string?
	local k, acc = math.clamp(math.sqrt(luck), 1, 3), 0
	for i = #M.List, 1, -1 do
		acc += M.List[i].chance * k
		if r < acc then return M.List[i].id end
	end
	return nil
end
-- the same chances as in M.roll, for the list the player reads before he buys an egg
function M.odds(luck: number): { { name: string, chance: number } }
	local k, out, sum = math.clamp(math.sqrt(luck), 1, 3), {}, 0
	for _, m in M.List do sum += m.chance * k; table.insert(out, { name = m.name, chance = m.chance * k }) end
	table.insert(out, 1, { name = "NO MUTATION", chance = 1 - sum })
	return out
end
function M.sizeOdds(): { { name: string, chance: number } }
	local out, sum = {}, 0
	for _, m in M.Sizes do sum += m.chance; table.insert(out, { name = m.name, chance = m.chance }) end
	table.insert(out, 1, { name = "NORMAL", chance = 1 - sum })
	return out
end
-- always one of them, the rare ones stay rare
function M.sure(r: number): string
	local sum, acc = 0, 0
	for _, m in M.List do sum += m.chance end
	for i = #M.List, 1, -1 do
		acc += M.List[i].chance / sum
		if r < acc then return M.List[i].id end
	end
	return M.List[1].id
end
-- what a pet looks like: its mutation, else the colours of its fusion
function M.look(mut: string?, tier: number?): string?
	return if mut and BY[mut] then mut elseif tier and M.Tier[tier] then M.Tier[tier].id else nil
end
-- name of a model in special colours: "LeoneX#Ruby"
function M.key(id: string, mut: string?, tier: number?): string
	local l = M.look(mut, tier)
	return if l then id .. "#" .. l else id
end
-- the words over the name, nil = nothing is written there
function M.label(mut: string?, tier: number?): string?
	local a, b = if tier then M.Tier[tier] else nil, if mut then BY[mut] else nil
	return if a and b then a.name .. " " .. b.name elseif a then a.name elseif b then b.name else nil
end

-- size of a pet: usually plain (nothing is written), sometimes bigger, never smaller. The bigger, the stronger (mult: damage; the boost grows half as fast)
M.Sizes = { { id = "Big", name = "BIG", chance = 0.16, mult = 1.3, scale = 1.25 }, { id = "Large", name = "LARGE", chance = 0.07, mult = 1.8, scale = 1.5 }, { id = "Huge", name = "HUGE", chance = 0.02, mult = 3, scale = 1.85 } }
function M.size(id: string?): any
	for i, s in M.Sizes do if s.id == id then return s, i end end
	return nil, 0
end
function M.strong(id: string?): number
	local s = M.size(id)
	return if s then s.mult else 1
end
function M.rollSize(r: number): string?
	local acc = 0
	for i = #M.Sizes, 1, -1 do
		acc += M.Sizes[i].chance
		if r < acc then return M.Sizes[i].id end
	end
	return nil
end

-- letters: from the left to the right colour. The name of a pet has the colours of its rarity
M.Names = {
	Common = { rgb(226, 234, 250), rgb(158, 174, 210) }, Uncommon = { rgb(168, 255, 96), rgb(44, 200, 48) }, Rare = { rgb(104, 222, 255), rgb(36, 118, 255) }, Epic = { rgb(226, 140, 255), rgb(140, 56, 250) },
	Legendary = { rgb(255, 236, 54), rgb(255, 126, 8) }, Mythic = { rgb(255, 96, 96), rgb(196, 0, 26) }, Secret = { rgb(84, 84, 98), rgb(6, 6, 10) },
	SecretLight = { rgb(248, 232, 255), rgb(182, 106, 255) }, -- the same name on a dark plate, where black letters get lost
} :: { [string]: { Color3 } }
-- a light runs over these and over all mutations every five seconds
M.Shine = { Legendary = true, Mythic = true, Secret = true } :: { [string]: boolean }
local LETTERS: { [string]: { Color3 } } = table.clone(M.Names)
for id, m in BY do LETTERS[id] = { m.top, m.low } end
-- the signs over the stands of the spawn
LETTERS.StandDonated = M.Names.Legendary
LETTERS.StandCoins = { rgb(196, 255, 90), rgb(20, 206, 110) }
LETTERS.StandRebirths = { rgb(255, 156, 236), rgb(176, 74, 255) }
LETTERS.Golden = { rgb(255, 226, 60), rgb(255, 150, 8) }
LETTERS.Ruby = { rgb(255, 60, 116), rgb(178, 0, 34) }
LETTERS.Magma = { rgb(255, 196, 30), rgb(224, 34, 8) }
LETTERS.Galaxy = { rgb(236, 90, 255), rgb(86, 70, 255) }
LETTERS.Divine = { rgb(255, 250, 214), rgb(255, 186, 40) }
function M.letters(id: string, a: Color3, b: Color3) LETTERS[id] = { a, b } end -- two more colours for shining letters
local WHITE = Color3.new(1, 1, 1)
local RUN, WIDE = 0.6, 0.24 -- seconds the light needs; half of its width
-- from, share: which part of the label the word covers
function M.gradient(id: string, t: number, from: number?, share: number?): ColorSequence
	local x0, wide = from or 0, share or 1
	local c = LETTERS[id]
	local function base(x: number): Color3
		return if id == "Rainbow" then Color3.fromHSV(x * 0.82, 0.8, 1) else c[1]:Lerp(c[2], x)
	end
	local at = if id == "Rainbow" then { 0, 0.17, 0.34, 0.5, 0.67, 0.84, 1 } else { 0, 1 }
	local p = (t % 5) / RUN * (1 + 2 * WIDE) - WIDE
	local on = p < 1 + WIDE
	if on then
		for _, d in { -WIDE, -WIDE * 0.35, WIDE * 0.35, WIDE } do
			local x = p + d
			if x > 0.004 and x < 0.996 then table.insert(at, x) end
		end
		table.sort(at)
	end
	local keys, last = {}, -1
	for _, x in at do
		if x - last < 0.003 then continue end
		last = x
		local w = if on then math.clamp((WIDE - math.abs(x - p)) / (WIDE * 0.65), 0, 1) * 0.78 else 0 -- a little transparent
		table.insert(keys, ColorSequenceKeypoint.new(math.clamp(x0 + x * wide, 0, 1), base(x):Lerp(WHITE, w)))
	end
	local a, b = keys[1], keys[#keys]
	if a.Time > 0.001 then table.insert(keys, 1, ColorSequenceKeypoint.new(0, a.Value)) else keys[1] = ColorSequenceKeypoint.new(0, a.Value) end
	if b.Time < 0.999 then table.insert(keys, ColorSequenceKeypoint.new(1, b.Value)) else keys[#keys] = ColorSequenceKeypoint.new(1, b.Value) end
	return ColorSequence.new(keys)
end

-- ---------- the body ----------
local BANDS = 10
-- from the feet to the head; colours that would turn grey between each other get a bright one in the middle or a short step
local MID: { [string]: Color3 } = { Candy = rgb(206, 146, 255), Magma = rgb(255, 66, 10), Galaxy = rgb(132, 34, 226) }
local function blend(m: Mutation, k: number): Color3
	if m.id == "Electric" then k = math.clamp((k - 0.42) / 0.12, 0, 1) end
	local mid = MID[m.id]
	if not mid then return m.low:Lerp(m.top, k) end
	return if k < 0.5 then m.low:Lerp(mid, k * 2) else mid:Lerp(m.top, k * 2 - 1)
end
local SKIP: { [string]: boolean } = { Outline = true, Line = true, Glass = true, Water = true }
-- layers of Pack.read -> the same layers in the colours of a mutation. Black noses, eyes and small light parts stay what they are
function M.paint(id: string, layers: { any }): { any }
	local m = BY[id]
	local area: { [string]: any } = {}
	local all, lo, hi = 0, 1e9, -1e9
	for _, L in layers do
		if SKIP[L.name] then continue end
		lo, hi = math.min(lo, L.lo.Y), math.max(hi, L.lo.Y + L.size.Y)
		if L.name == "Neon" then continue end
		for t = 1, #L.tris, 3 do
			local a, b, c = L.verts[L.tris[t]], L.verts[L.tris[t + 1]], L.verts[L.tris[t + 2]]
			local n = (b - a):Cross(c - a).Magnitude
			local col = L.colors[L.pal[(t + 2) // 3]]
			local k = col:ToHex()
			local q = area[k]
			if not q then
				local h, s, v = col:ToHSV()
				q = { n = 0, h = h, s = s, v = v, kind = if v < 0.16 then "black" elseif s < 0.17 then "grey" else "hue" }
				area[k] = q
			end
			q.n += n
			all += n
		end
	end
	-- the main colour of the body is the family of hues with the largest skin
	local sum = { black = 0, grey = 0, hue = 0 } :: { [string]: number }
	if id == "Divine" then for _, q in area do if q.kind == "black" and q.v < 0.055 then q.line = true; sum.black -= q.n end end end -- the drawn lines of the face stay
	local best, main = -1, 0
	for _, q in area do
		sum[q.kind] += q.n
		if q.kind ~= "hue" then continue end
		local n = 0
		for _, o in area do
			if o.kind == "hue" and math.abs((o.h - q.h + 0.5) % 1 - 0.5) < 0.09 then n += o.n end
		end
		if n > best then best, main = n, q.h end
	end
	local mean, count = 0, 0
	-- a second colour that covers a lot of the body is body too
	local family: { [number]: number } = {}
	for _, q in area do if q.kind == "hue" then local k = math.floor(q.h * 12 + 0.5) % 12; family[k] = (family[k] or 0) + q.n end end
	-- shades of one thing get one role: before, a small shade of a red brick stayed red on a silver pet
	local order: { any } = {}
	for hex, q in area do q.hex = hex; table.insert(order, q) end
	table.sort(order, function(x, y) return if x.n ~= y.n then x.n > y.n else x.hex < y.hex end)
	local heads: { any } = {}
	for _, q in order do
		q.all = q.n
		if q.line then continue end
		for _, o in heads do
			if o.kind == q.kind and math.abs(o.v - q.v) < (if o.v < 0.42 then 0.12 else 0.25) and (q.kind ~= "hue" or math.abs((o.h - q.h + 0.5) % 1 - 0.5) < 0.04 and math.abs(o.s - q.s) < 0.25) then q.head = o; break end
		end
		if q.head then q.head.all += q.n else table.insert(heads, q) end
	end
	for _, q in order do -- the largest shade always comes before its smaller ones
		if q.line then q.role = "keep"
		elseif q.head then q.role = q.head.role
		elseif q.kind == "black" then q.role = if sum.black > all * (if id == "Divine" then 0.12 else 0.35) then "main" else "keep"
		elseif q.kind == "grey" then q.role = if sum.grey > all * 0.22 or id == "Divine" then "main" else "keep"
		elseif math.abs((q.h - main + 0.5) % 1 - 0.5) < 0.09 or family[math.floor(q.h * 12 + 0.5) % 12] > all * 0.24 then q.role = "main"
		else q.role = if q.all > all * 0.0006 then "accent" else "keep" end -- gems, bracelets, red noses: nothing keeps the colour of the old skin
		if not q.head and q.kind == "hue" and q.v < 0.42 and q.all < all * 0.03 and q.role ~= "main" then q.role = "dark" end -- brows and other small dark parts: dark in the colour of the mutation, not of the old skin
		if not q.head and q.role == "keep" and q.kind == "hue" then -- a very dark or very light shade of a painted thing
			for _, o in heads do
				if o == q then break end
				if o.role == "accent" and o.kind == "hue" and math.abs((o.h - q.h + 0.5) % 1 - 0.5) < 0.04 and math.abs(o.s - q.s) < 0.25 and math.abs(o.v - q.v) < 0.45 then q.role = "accent"; break end
			end
		end
		if q.role == "main" then mean += q.v * q.n; count += q.n end
	end
	mean = if count > 0 then mean / count else 0.6
	local function tone(c: Color3, f: number): Color3
		f = math.clamp(f, if id == "Divine" then 0.97 else 0.72, 1.5)
		return if f <= 1 then Color3.new(c.R * f, c.G * f, c.B * f) else c:Lerp(WHITE, (f - 1) * 0.7)
	end
	local out = {}
	for _, L in layers do
		if SKIP[L.name] then table.insert(out, L) continue end
		local new = table.clone(L)
		new.colors, new.pal = {}, table.create(#L.pal, 1)
		local seen: { [string]: number } = {}
		local function put(key: string, c: () -> Color3): number
			local i = seen[key]
			if not i then
				table.insert(new.colors, c())
				i = #new.colors
				seen[key] = i :: number
			end
			return i :: number
		end
		if L.name == "Neon" then -- glowing parts glow in the accent
			for i in L.pal do new.pal[i] = 1 end
			new.colors = { m.eye or m.accent }
			table.insert(out, new)
			continue
		end
		for t = 1, #L.tris, 3 do
			local i = (t + 2) // 3
			local col = L.colors[L.pal[i]]
			local k = col:ToHex()
			local q = area[k]
			local y = (L.verts[L.tris[t]].Y + L.verts[L.tris[t + 1]].Y + L.verts[L.tris[t + 2]].Y) / 3
			local band = math.clamp(math.floor((y - lo) / math.max(hi - lo, 0.01) * BANDS), 0, BANDS - 1)
			if q.role == "keep" then new.pal[i] = put(k, function() return col end)
			elseif q.role == "dark" then new.pal[i] = put("dark", function() return m.low:Lerp(Color3.new(), if id == "Divine" then 0.45 else 0.68) end)
			elseif q.role == "accent" then new.pal[i] = put(k, function() return tone(m.accent, 0.5 + 0.6 * q.v / math.max(mean, 0.3)) end)
			else
				new.pal[i] = put(k .. band, function()
					local h = (band + 0.5) / BANDS
					local base = if m.id == "Rainbow" then Color3.fromHSV((h * 0.85 + 0.55) % 1, 0.72, 1) else blend(m, math.clamp((h - 0.1) / 0.75, 0, 1))
					return tone(base, 0.5 + 0.6 * q.v / math.max(mean, 0.12))
				end)
			end
		end
		table.insert(out, new)
	end
	return out
end
return M
