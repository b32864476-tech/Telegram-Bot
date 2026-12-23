--!strict
-- A cartoon sky for every world, painted by the game itself on the six sides of the sky box: flat clouds, planets, aurora, volcanoes, rainbow.
-- Nothing crosses the edge of a side and the shading depends only on the height, so the sides always fit together.
local Lighting, AssetService = game:GetService("Lighting"), game:GetService("AssetService")
local M = {}
local C = Color3.fromRGB
local floor, sqrt, abs, min, max, exp, sin, cos, pi = math.floor, math.sqrt, math.abs, math.min, math.max, math.exp, math.sin, math.cos, math.pi
type RGB = { number }
local function rgb(c: Color3): RGB return { c.R * 255, c.G * 255, c.B * 255 } end
M.Size = 768
-- sky: colours from under the horizon up to the top, { height -1..1, colour }
local LOOK: { any } = {
	{ sky = { { -1, C(120, 196, 244) }, { -0.05, C(196, 238, 255) }, { 0.12, C(142, 216, 255) }, { 0.42, C(62, 160, 250) }, { 1, C(24, 104, 226) } } },
	{ sky = { { -1, C(18, 8, 44) }, { -0.1, C(116, 56, 190) }, { 0.1, C(84, 42, 168) }, { 0.4, C(40, 20, 100) }, { 1, C(14, 8, 46) } } },
	{ sky = { { -1, C(186, 218, 242) }, { -0.05, C(228, 246, 255) }, { 0.14, C(172, 222, 250) }, { 0.45, C(92, 164, 226) }, { 1, C(44, 104, 186) } } },
	{ sky = { { -1, C(44, 8, 12) }, { -0.9, C(44, 8, 12) }, { -0.06, C(255, 138, 40) }, { 0.08, C(226, 74, 28) }, { 0.32, C(128, 26, 26) }, { 1, C(44, 8, 20) } } },
	{ sky = { { -1, C(255, 226, 190) }, { -0.05, C(255, 246, 220) }, { 0.12, C(255, 222, 176) }, { 0.36, C(255, 184, 190) }, { 0.7, C(158, 168, 246) }, { 1, C(110, 140, 236) } } },
}
-- ---------- the brush: one side of the box is n x n points, u to the right, v up, both -1..1
type Side = { n: number, b: buffer, f: number }
local clock = 0
local budget = 0.006
local function rest() -- never holds a frame for long
	if os.clock() - clock > budget then task.wait() clock = os.clock() end
end
local function put(s: Side, x: number, y: number, c: RGB, a: number)
	local i = (y * s.n + x) * 4
	local b = s.b
	if a >= 0.995 then
		buffer.writeu8(b, i, c[1]); buffer.writeu8(b, i + 1, c[2]); buffer.writeu8(b, i + 2, c[3])
	else
		local p, q, r = buffer.readu8(b, i), buffer.readu8(b, i + 1), buffer.readu8(b, i + 2)
		buffer.writeu8(b, i, p + (c[1] - p) * a); buffer.writeu8(b, i + 1, q + (c[2] - q) * a); buffer.writeu8(b, i + 2, r + (c[3] - r) * a)
	end
end
-- runs over a rectangle, f(u, v) gives colour and strength
local function area(s: Side, u0: number, v0: number, u1: number, v1: number, f: (number, number) -> (RGB?, number))
	local n = s.n
	local k = 2 / n
	for y = max(floor((1 - v1) / k), 0), min(floor((1 - v0) / k), n - 1) do
		local v = 1 - (y + 0.5) * k
		for x = max(floor((u0 + 1) / k), 0), min(floor((u1 + 1) / k), n - 1) do
			local c, a = f((x + 0.5) * k - 1, v)
			if c and a > 0.004 then put(s, x, y, c, if a > 1 then 1 else a) end
		end
		rest()
	end
end
local function edge(d: number, s: Side): number return d * s.n * 0.5 + 0.5 end -- soft border, one point wide
local function disc(s: Side, u: number, v: number, r: number, c: RGB, a: number?)
	area(s, u - r - 0.01, v - r - 0.01, u + r + 0.01, v + r + 0.01, function(x, y)
		local d = edge(r - sqrt((x - u) ^ 2 + (y - v) ^ 2), s)
		return c, min(d, 1) * (a or 1)
	end)
end
local function glow(s: Side, u: number, v: number, r: number, c: RGB, a: number)
	area(s, u - r, v - r, u + r, v + r, function(x, y)
		local d = 1 - sqrt((x - u) ^ 2 + (y - v) ^ 2) / r
		return c, if d > 0 then d * d * a else 0
	end)
end
-- a puffy cloud with a flat bottom in three flat tones; w: half of its width
local function cloud(s: Side, r: Random, u: number, v: number, w: number, light: RGB, mid: RGB, dark: RGB, a: number?)
	local balls = {}
	local n = 5 + floor(w * 7)
	for i = 0, n do
		local k = i / n * 2 - 1
		local top = (1 - abs(k) ^ 1.7) * w * 0.42 + w * 0.08
		table.insert(balls, { k * w * 0.86, top * (0.25 + 0.55 * r:NextNumber()), max(w * (0.13 + 0.17 * (1 - k * k)) * (0.85 + 0.4 * r:NextNumber()), 0.012) })
	end
	local low, high, wide = -w * 0.1, 0, 0
	for _, b in balls do high = max(high, b[2] + b[3]); wide = max(wide, abs(b[1]) + b[3]) end
	area(s, u - wide - 0.01, v + low - 0.01, u + wide + 0.01, v + high + 0.01, function(x, y)
		x -= u; y -= v
		local d1, d2, d3 = -1, -1, -1
		for _, b in balls do
			local p, q, R = x - b[1], y - b[2], b[3]
			local o = R - sqrt(p * p + q * q)
			if o > d1 then d1 = o end
			local e = R * 0.93 - sqrt((p + R * 0.1) ^ 2 + (q - R * 0.24) ^ 2)
			if e > d2 then d2 = e end
			local g = R * 0.62 - sqrt((p + R * 0.2) ^ 2 + (q - R * 0.42) ^ 2)
			if g > d3 then d3 = g end
		end
		d1 = min(d1, y - low + 0.35 * abs(x) * 0.1)
		local k = edge(d1, s)
		if k <= 0 then return nil, 0 end
		local m, l = min(max(edge(d2, s), 0), 1), min(max(edge(d3, s), 0), 1)
		local out: RGB = { 0, 0, 0 }
		for i = 1, 3 do
			local c = dark[i] + (mid[i] - dark[i]) * m
			out[i] = c + (light[i] - c) * l
		end
		return out, min(k, 1) * (a or 1)
	end)
end
-- a star with four points
local function star(s: Side, u: number, v: number, r: number, c: RGB, a: number)
	area(s, u - r, v - r, u + r, v + r, function(x, y)
		local d = sqrt(abs(x - u) / r) + sqrt(abs(y - v) / r)
		return c, if d < 1 then min((1 - d) * r * s.n * 0.6, 1) * a else 0
	end)
end
-- a chain of hills on the horizon that is flat at both edges; f(u): height
local function hills(s: Side, base: number, f: (number) -> number, c: RGB, cap: RGB?, snow: number)
	local top = 0
	for i = -50, 50 do top = max(top, f(i / 50)) end
	area(s, -1, -1, 1, base + top + 0.01, function(x, y)
		local h = f(x) + base
		local d = edge((h - y) * 0.7, s)
		if d <= 0 then return nil, 0 end
		if cap and y > base + snow + 0.028 * sin(x * 46) + 0.02 * sin(x * 91) then return cap, min(d, 1) end
		return c, min(d, 1)
	end)
end
local function rim(x: number): number local k = 1 - abs(x) ^ 6 return max(k, 0) end
local function peaks(list: { { number } }): (number) -> number
	return function(x)
		local h = 0
		for _, p in list do h = max(h, p[2] * (1 - abs(x - p[1]) / p[3])) end
		return h * rim(x)
	end
end
local W: RGB = { 255, 255, 255 }
local PAINT: { (Side, Random) -> () } = {}
PAINT[1] = function(s, r)
	local a, b, c = W, rgb(C(226, 244, 255)), rgb(C(168, 214, 248))
	for i = 1, 5 do cloud(s, r, -0.72 + i * 0.24 + r:NextNumber(-0.05, 0.05), r:NextNumber(0.05, 0.09), r:NextNumber(0.1, 0.17), b, b, rgb(C(190, 226, 250)), 0.8) end
	if s.f == 1 then
		glow(s, 0.34, 0.6, 0.38, rgb(C(255, 250, 206)), 0.75)
		disc(s, 0.34, 0.6, 0.125, rgb(C(255, 236, 130))); disc(s, 0.34, 0.6, 0.1, rgb(C(255, 248, 190)))
	end
	cloud(s, r, -0.46 + 0.1 * s.f, 0.26 + 0.04 * (s.f % 3), 0.36, a, b, c)
	cloud(s, r, 0.5 - 0.05 * s.f, if s.f == 1 then 0.2 else 0.42, 0.28, a, b, c)
	cloud(s, r, 0.02, 0.62 + 0.03 * (s.f % 2), 0.19, a, b, c)
end
PAINT[2] = function(s, r)
	for _ = 1, 3 do -- pale nebula
		local u, v, w = r:NextNumber(-0.5, 0.5), r:NextNumber(0.1, 0.5), r:NextNumber(0.3, 0.42)
		glow(s, u, v, min(w, 0.98 - abs(u)), rgb(if r:NextNumber() < 0.5 then C(226, 84, 220) else C(70, 130, 255)), 0.34)
	end
	for _ = 1, 110 do disc(s, r:NextNumber(-0.98, 0.98), r:NextNumber(-0.6, 0.98), r:NextNumber(0.0018, 0.0046), W, r:NextNumber(0.4, 1)) end
	for _ = 1, 9 do star(s, r:NextNumber(-0.9, 0.9), r:NextNumber(0, 0.9), r:NextNumber(0.025, 0.06), rgb(if r:NextNumber() < 0.5 then C(255, 244, 190) else C(190, 240, 255)), 1) end
	local function planet(u: number, v: number, R: number, c1: Color3, c2: Color3, c3: Color3, ring: Color3?)
		local a, b, d = rgb(c1), rgb(c2), rgb(c3)
		glow(s, u, v, R * 1.5, a, 0.35)
		local function band(front: boolean)
			if not ring then return end
			local q = rgb(ring)
			area(s, u - R * 2, v - R, u + R * 2, v + R, function(x, y)
				local p, o = (x - u) * 0.94 + (y - v) * 0.34, (y - v) * 0.94 - (x - u) * 0.34
				if (o < 0) ~= front then return nil, 0 end
				local e = sqrt(p * p + (o * 3.8) ^ 2) / R
				local k = min(edge((e - 1.32) * R, s), edge((1.86 - e) * R, s))
				return if e > 1.56 and e < 1.62 then b else q, min(k, 1)
			end)
		end
		band(false)
		area(s, u - R - 0.01, v - R - 0.01, u + R + 0.01, v + R + 0.01, function(x, y)
			local p, o = x - u, y - v
			local k = edge(R - sqrt(p * p + o * o), s)
			if k <= 0 then return nil, 0 end
			local stripe = sin((o + p * 0.3) / R * 7 + 0.5 * sin(p / R * 5)) > 0.35
			local dark = sqrt((p + R * 0.3) ^ 2 + (o - R * 0.3) ^ 2) > R * 1.02
			local c = if stripe then b else a
			return if dark then { c[1] * 0.62 + d[1] * 0.1, c[2] * 0.6 + d[2] * 0.1, c[3] * 0.7 + d[3] * 0.1 } else c, min(k, 1)
		end)
		band(true)
	end
	if s.f == 1 then planet(0.3, 0.5, 0.2, C(255, 158, 96), C(255, 196, 120), C(140, 60, 160), C(255, 226, 170)); planet(-0.6, 0.24, 0.07, C(120, 230, 255), C(170, 246, 255), C(60, 60, 200))
	elseif s.f == 2 then planet(-0.36, 0.42, 0.16, C(120, 226, 150), C(90, 200, 170), C(40, 80, 160))
	elseif s.f == 3 then planet(0.44, 0.32, 0.26, C(214, 110, 255), C(238, 150, 255), C(80, 40, 190)); planet(-0.52, 0.6, 0.06, C(255, 214, 90), C(255, 236, 150), C(190, 90, 60))
	else planet(-0.1, 0.58, 0.12, C(90, 160, 255), C(130, 200, 255), C(50, 40, 170), C(210, 230, 255)) end
	for i = 1, 4 do cloud(s, r, -0.6 + i * 0.25, r:NextNumber(-0.02, 0.05), r:NextNumber(0.14, 0.2), rgb(C(176, 108, 240)), rgb(C(142, 78, 214)), rgb(C(104, 52, 180)), 0.75) end
end
PAINT[3] = function(s, r)
	for i = 1, 3 do -- aurora
		local c, base, ph = rgb(if i % 2 == 0 then C(120, 255, 214) else C(150, 214, 255)), 0.34 + i * 0.16, s.f * 2 + i
		area(s, -1, base - 0.12, 1, base + 0.36, function(x, y)
			local k = (y - base - 0.06 * sin(x * 5 + ph) - 0.03 * sin(x * 11 + ph)) / 0.3
			if k < 0 or k > 1 then return nil, 0 end
			local ray = 0.75 + 0.25 * sin(x * 60 + 9 * sin(x * 7 + ph))
			return c, min(k * 14, 1) * (1 - k) ^ 1.7 * 0.6 * ray * rim(x) * max(1 - x * x, 0)
		end)
	end
	hills(s, -0.02, peaks({ { -0.6, 0.22, 0.3 }, { -0.2, 0.3, 0.36 }, { 0.24, 0.24, 0.3 }, { 0.62, 0.32, 0.34 } }), rgb(C(148, 190, 226)), rgb(C(236, 247, 255)), 0.14)
	hills(s, -0.03, peaks({ { -0.74, 0.1, 0.24 }, { -0.4, 0.16, 0.24 }, { 0.02, 0.13, 0.26 }, { 0.42, 0.17, 0.26 }, { 0.8, 0.1, 0.18 } }), rgb(C(186, 218, 242)), W, 0.075)
	local a, b, c = W, rgb(C(232, 244, 255)), rgb(C(186, 214, 240))
	cloud(s, r, -0.4 + 0.12 * s.f, 0.44, 0.24, a, b, c, 0.95)
	cloud(s, r, 0.5 - 0.1 * s.f, 0.62, 0.18, a, b, c, 0.95)
	if s.f == 2 then glow(s, -0.3, 0.72, 0.24, W, 0.7); disc(s, -0.3, 0.72, 0.075, rgb(C(255, 252, 226))) end
end
PAINT[4] = function(s, r)
	if s.f == 1 then
		glow(s, 0.1, 0.24, 0.6, rgb(C(255, 190, 70)), 0.6)
		disc(s, 0.1, 0.24, 0.22, rgb(C(255, 176, 60))); disc(s, 0.1, 0.24, 0.185, rgb(C(255, 214, 96)))
	end
	hills(s, -0.02, peaks({ { -0.7, 0.18, 0.24 }, { -0.34, 0.12, 0.2 }, { 0.3, 0.14, 0.26 }, { 0.74, 0.2, 0.24 } }), rgb(C(134, 34, 24)), nil, 0)
	-- a volcano with rivers of lava
	local u, hot, dark = (if s.f % 2 == 1 then -0.36 else 0.3), rgb(C(255, 176, 40)), rgb(C(76, 16, 18))
	glow(s, u, 0.34, 0.3, rgb(C(255, 120, 30)), 0.7)
	area(s, u - 0.62, -0.6, u + 0.62, 0.34, function(x, y)
		local h = 0.32 - 0.5 * max(abs(x - u) - 0.06, 0) ^ 0.72
		h = min(h, 0.3 + 0.012 * sin(x * 70))
		local d = edge((h - y) * 0.6, s)
		if d <= 0 then return nil, 0 end
		for i = -1, 1 do
			local mid = u + i * (0.03 + (0.3 - y) * 0.26) + 0.014 * sin(y * 34 + i * 2)
			if abs(x - mid) < 0.012 + 0.01 * (0.3 - y) and y > 0.02 + 0.07 * abs(i) then return hot, min(d, 1) end
		end
		return dark, min(d, 1)
	end)
	hills(s, -0.05, peaks({ { -0.86, 0.09, 0.14 }, { -0.5, 0.1, 0.16 }, { -0.1, 0.12, 0.18 }, { 0.2, 0.08, 0.14 }, { 0.56, 0.13, 0.17 }, { 0.84, 0.08, 0.14 } }), rgb(C(44, 8, 12)), nil, 0)
	local a, b, c = rgb(C(150, 52, 40)), rgb(C(112, 32, 32)), rgb(C(76, 18, 26))
	cloud(s, r, -0.44, 0.62, 0.3, a, b, c); cloud(s, r, 0.46, 0.5 + 0.06 * (s.f % 2), 0.27, a, b, c); cloud(s, r, 0.04, 0.8, 0.2, a, b, c)
	for _ = 1, 34 do disc(s, r:NextNumber(-0.95, 0.95), r:NextNumber(0.06, 0.9), r:NextNumber(0.002, 0.006), hot, r:NextNumber(0.5, 1)) end
end
PAINT[5] = function(s, r)
	if s.f == 1 then
		area(s, -1, -0.1, 1, 1, function(x, y) -- wide rays
			local p, q = x - 0.05, y - 0.3
			local d = sqrt(p * p + q * q)
			local k = sin(math.atan2(q, p) * 14) > 0.1
			return W, if k then max(1 - d / 0.68, 0) * 0.42 else 0
		end)
		glow(s, 0.05, 0.3, 0.4, rgb(C(255, 252, 214)), 0.9); disc(s, 0.05, 0.3, 0.13, rgb(C(255, 232, 140))); disc(s, 0.05, 0.3, 0.105, rgb(C(255, 250, 214)))
	elseif s.f == 3 then -- rainbow
		local list = { C(255, 112, 112), C(255, 176, 88), C(255, 236, 110), C(140, 230, 130), C(110, 190, 255), C(190, 140, 255) }
		area(s, -0.9, 0, 0.9, 0.9, function(x, y)
			local d = (0.86 - sqrt(x * x + (y + 0.06) ^ 2)) / 0.034
			if d < 0 or d >= 6 then return nil, 0 end
			return rgb(list[floor(d) + 1]), 0.62 * min(d * 8, (6 - d) * 8, 1)
		end)
	end
	local a, b, c = W, rgb(C(255, 244, 232)), rgb(C(250, 206, 206))
	for i = 1, 4 do cloud(s, r, -0.62 + i * 0.25, r:NextNumber(0.12, 0.18), r:NextNumber(0.16, 0.22), b, b, rgb(C(255, 220, 200)), 0.9) end
	cloud(s, r, -0.52, 0.4 + 0.05 * (s.f % 2), 0.3, a, b, c); cloud(s, r, 0.54, 0.5, 0.26, a, b, c)
	for i = 1, 5 do cloud(s, r, -0.72 + i * 0.24, r:NextNumber(-0.06, -0.01), r:NextNumber(0.18, 0.25), a, b, c) end
	for _ = 1, 8 do star(s, r:NextNumber(-0.9, 0.9), r:NextNumber(0.5, 0.92), r:NextNumber(0.02, 0.045), W, 0.9) end
end
-- paints one side: 1..4 walls, 5 top, 6 bottom. returns size and pixels
function M.paint(w: number, f: number, size: number?): (number, buffer)
	local n = if f == 6 then 32 elseif f == 5 then 256 else size or M.Size
	local s: Side = { n = n, b = buffer.create(n * n * 4), f = f }
	local sky = {}
	for i, q in LOOK[w].sky do sky[i] = { q[1], rgb(q[2]) } end
	-- colour of every height, looked up in a table
	local table_ = {}
	for i = 0, 1024 do
		local h, out = i / 512 - 1, sky[#sky][2]
		for k = 1, #sky - 1 do
			local a, b = sky[k], sky[k + 1]
			if h <= b[1] then
				local x = max((h - a[1]) / (b[1] - a[1]), 0)
				x = x * x * (3 - 2 * x)
				out = { a[2][1] + (b[2][1] - a[2][1]) * x, a[2][2] + (b[2][2] - a[2][2]) * x, a[2][3] + (b[2][3] - a[2][3]) * x }
				break
			end
		end
		table_[i] = floor(out[1]) + floor(out[2]) * 256 + floor(out[3]) * 65536 + 0xFF000000
	end
	for y = 0, n - 1 do
		local v = 1 - (y + 0.5) * 2 / n
		for x = 0, n - 1 do
			local u = (x + 0.5) * 2 / n - 1
			local l = sqrt(1 + u * u + v * v)
			local h = if f == 5 then 1 / l elseif f == 6 then -1 / l else v / l
			buffer.writeu32(s.b, (y * n + x) * 4, table_[floor((h + 1) * 512)])
		end
		rest()
	end
	if f <= 4 then PAINT[w](s, Random.new(w * 100 + f)) end
	if f == 5 and w == 2 then
		local r = Random.new(9)
		for _ = 1, 120 do disc(s, r:NextNumber(-0.98, 0.98), r:NextNumber(-0.98, 0.98), r:NextNumber(0.003, 0.007), W, r:NextNumber(0.4, 1)) end
	end
	return n, s.b
end
local NAMES = { "Front", "Left", "Back", "Right", "Up", "Down" }
local shown, wanted = 0, 0
-- shows the sky of a world: paints it in the background, then puts it on. The one before stays until then
function M.set(w: number, fast: boolean?)
	if wanted == w then return end
	wanted = w
	task.spawn(function()
		local out = {}
		for f = 1, 6 do
			clock, budget = os.clock(), if fast then 0.014 else 0.006
			local n, b = M.paint(w, f)
			if wanted ~= w then return end -- already on the way somewhere else
			local ok, res = pcall(function()
				local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
				img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
				local c = Content.fromObject(img)
				local ok2, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
				return if ok2 and r == Enum.CreateContentResult.Success then light else c
			end)
			if not ok then shown = w return end -- pictures are not allowed here: the plain sky stays
			out[f] = res
		end
		if wanted ~= w then return end
		local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
		pcall(function()
			for i, name in NAMES do (sky :: any)["Skybox" .. name .. "Content"] = out[i] end
			sky.CelestialBodiesShown, sky.StarCount = false, 0
		end)
		sky.Parent = Lighting
		shown = w
	end)
end
-- a small picture of a world for the cards of its pets: its sky, and in front its chequered ground with studs
local GROUND: { any } = {
	{ C(126, 226, 84), C(98, 202, 70), 1 }, { C(136, 116, 222), C(108, 88, 196), 1 }, { C(232, 246, 255), C(196, 226, 248), 2 }, { C(176, 62, 44), C(140, 44, 36), 3 }, { C(255, 238, 196), C(250, 216, 156), 1 },
}
local scenes: { any } = {}
function M.scene(w: number): any
	while scenes[w] == true do task.wait() end
	if scenes[w] ~= nil then return scenes[w] end
	scenes[w] = true
	clock, budget = os.clock(), 0.005
	local q = GROUND[w]
	local n, b = M.paint(w, q[3], 256)
	local s: Side = { n = n, b = b, f = q[3] }
	local a, d = rgb(q[1]), rgb(q[2])
	area(s, -1, -1, 1, 0.02, function(x, y)
		local far = 0.34 / (0.1 - y) -- the ground runs away to the horizon
		local u, v = x * far * 5, far * 5
		local c = if (floor(u) + floor(v)) % 2 == 0 then a else d
		local p, r = u % 1, v % 1
		local stud = p > 0.3 and p < 0.7 and r > 0.3 and r < 0.7 and y < -0.1
		local k = (if stud then 1.07 else 1) * (1 + 0.12 * y)
		return { min(c[1] * k, 255), min(c[2] * k, 255), min(c[3] * k, 255) }, 1
	end)
	local ok, res = pcall(function()
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		local c = Content.fromObject(img)
		local ok2, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
		return if ok2 and r == Enum.CreateContentResult.Success then light else c
	end)
	scenes[w] = if ok then res else false
	return scenes[w]
end
function M.done(w: number): boolean return shown == w end
return M
