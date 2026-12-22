--!strict
-- Own pictures for all particles, drawn once when the game starts: white shapes with a soft shade, the emitter gives them the colour.
local AssetService = game:GetService("AssetService")
local M = {}
local N = 96
local sqrt, abs, sin, cos, atan2, exp, clamp = math.sqrt, math.abs, math.sin, math.cos, math.atan2, math.exp, math.clamp
local function edge(d: number): number return clamp(0.5 - d * N * 0.42, 0, 1) end -- distance (below 0 = inside) -> smooth border
local function len(x: number, y: number): number return sqrt(x * x + y * y) end
-- a filled shape with a light upper left and a darker thin rim, like the buttons of the game
local function body(d: number, x: number, y: number): (number, number)
	local rim = clamp((d + 0.09) / 0.05, 0, 1)
	return edge(d), clamp(0.93 - 0.16 * (x + y) - 0.3 * rim, 0, 1)
end
-- a flat plate with a raised square stud in cx, cy (r: half of its side)
local function plate(d: number, x: number, y: number, cx: number, cy: number, r: number): (number, number)
	if r == 0 then return body(d, x, y) end -- no stud on thin shapes
	local a, l = edge(d), if d > -0.08 then 0.7 else 0.86
	local s = math.max(abs(x - cx), abs(y - cy))
	if s < r then
		l = if s > r - 0.05 and x + y < cx + cy then 1 else 0.98
	elseif math.max(abs(x - cx - 0.05), abs(y - cy - 0.06)) < r + 0.015 then l = 0.58 end -- its shadow
	return a, l
end
-- every picture: point (-1..1, y down) -> how solid it is, how light it is
M.shapes = {
	glint = function(x: number, y: number): (number, number) -- four rays and a bright heart
		local a, b = abs(x), abs(y)
		local d = sqrt(a) + sqrt(b)
		return clamp((0.93 - d) * 7, 0, 1) + 0.5 * exp(-(x * x + y * y) * 9), 1
	end,
	star = function(x: number, y: number): (number, number)
		local a = (atan2(x, -y) / (2 * math.pi) * 5 + 0.5) % 1 - 0.5
		local r, h = len(x, y), abs(a) * 2 * math.pi / 5 -- the straight edge between a tip and an inner corner
		return body(r * sin(h + 0.42) / sin(0.42) - 0.86, x, y)
	end,
	stud = function(x: number, y: number): (number, number) -- a square plate with a square stud, like everything here
		local r = 0.16
		local qx, qy = math.max(abs(x) - 0.74 + r, 0), math.max(abs(y) - 0.74 + r, 0)
		local a, l = body(len(qx, qy) - r, x, y)
		local s = math.max(abs(x), abs(y))
		if s < 0.36 then l = 1 elseif math.max(abs(x - 0.06), abs(y - 0.06)) < 0.4 then l *= 0.76 end
		return a, l
	end,
	soft = function(x: number, y: number): (number, number) -- fog: round, with uneven lighter and darker clouds inside
		local r = len(x, y)
		local n = 0.5 + 0.2 * sin(x * 5.1 + 1.3 * sin(y * 3.7)) + 0.17 * sin(y * 6.3 + 1.7 * sin(x * 4.1 + 1)) + 0.1 * sin(x * 11 + y * 9)
		local k = clamp(1 - r, 0, 1)
		return k * k * (3 - 2 * k) * (0.6 + 0.6 * n), 0.9 + 0.1 * n
	end,
	cloud = function(x: number, y: number): (number, number) -- a cartoon puff of dust
		local d = 1e9
		for _, c in { { 0, 0.12, 0.5 }, { -0.42, 0.22, 0.36 }, { 0.42, 0.2, 0.38 }, { -0.2, -0.26, 0.4 }, { 0.26, -0.22, 0.36 } } do d = math.min(d, len(x - c[1], y - c[2]) - c[3]) end
		return clamp(-d * 7, 0, 1), clamp(1 - 0.24 * clamp((y + 0.1) * 1.3, 0, 1), 0, 1)
	end,
	ring = function(x: number, y: number): (number, number)
		return clamp(1.15 - abs(len(x, y) - 0.76) * 9, 0, 1), 1
	end,
	drop = function(x: number, y: number): (number, number)
		local h = clamp((y + 0.86) / 1.2, 0, 1) -- narrow at the top
		local d = if y < 0.3 then abs(x) - 0.5 * h ^ 1.15 else len(x, y - 0.3) - 0.5
		local a, l = body(d, x, y)
		if len(x + 0.16, y - 0.26) < 0.12 then l = 1 end
		return a, l
	end,
	petal = function(x: number, y: number): (number, number)
		local u, v = (x + y) * 0.707, (y - x) * 0.707
		local d = if abs(u) > 0.86 then 1 else abs(v) - 0.44 * clamp(1 - (u / 0.86) ^ 2, 0, 1) ^ 0.75
		local a, l = body(d, x, y)
		return a, l * (if abs(v) < 0.035 and u < 0.45 then 0.8 else 1)
	end,
	-- cartoon shapes (stars and gems carry a square stud) for what flies around the mutated pets
	p_star = function(x: number, y: number): (number, number)
		local a = (atan2(x, -y) / (2 * math.pi) * 5 + 0.5) % 1 - 0.5
		local r, h = len(x, y), abs(a) * 2 * math.pi / 5
		return plate(r * sin(h + 0.62) / sin(0.62) - 0.92, x, y, 0, 0.02, 0.2)
	end,
	p_shard = function(x: number, y: number): (number, number) -- a splinter: a long triangle, one half in the shade
		local d = math.max(y * 1 - 0.62, abs(x + (y + 0.8) * 0.12) * 0.93 + (-y) * 0.36 - 0.34 + (if x > 0 then 0.06 else 0))
		return edge(d), if x > -(y + 0.8) * 0.12 + 0.04 then 0.8 else 1
	end,
	p_gem = function(x: number, y: number): (number, number)
		local d = math.max((abs(x) + abs(y)) * 0.707 - 0.6, abs(x) - 0.66, abs(y) - 0.8)
		return plate(d, x, y, 0, 0, 0.22)
	end,
	p_flake = function(x: number, y: number): (number, number) -- a snowflake of blocks
		local a, b = math.max(abs(x), abs(y)), math.min(abs(x), abs(y))
		local u, v = abs(x + y) * 0.707, abs(x - y) * 0.707
		local p, q = math.max(u, v), math.min(u, v)
		local d = math.min(math.max(b - 0.11, a - 0.86), math.max(b - 0.27, abs(a - 0.58) - 0.09), math.max(q - 0.1, p - 0.62), a - 0.3)
		return plate(d, x, y, 0, 0, 0)
	end,
	p_drop = function(x: number, y: number): (number, number)
		local h = clamp((y + 0.9) / 1.15, 0, 1)
		return plate(if y < 0.25 then abs(x) - 0.6 * h ^ 1.1 else len(x, y - 0.25) - 0.6, x, y, 0, 0.25, 0)
	end,
	p_bubble = function(x: number, y: number): (number, number)
		local d = len(x, y) - 0.76
		local a, l = plate(d, x, y, 0, 0, 0)
		return a * (if d < -0.13 and math.max(abs(x), abs(y)) > 0.24 then 0.55 else 1), l
	end,
	p_flame = function(x: number, y: number): (number, number)
		local k = clamp((y + 0.92) / 1.2, 0, 1)
		local mid = 0.2 * sin((y + 0.9) * 2.6) * (1 - k)
		return plate(if y < 0.28 then abs(x - mid) - 0.6 * k ^ 0.85 else len(x, y - 0.28) - 0.6, x, y, 0, 0.3, 0)
	end,
	p_bolt = function(x: number, y: number): (number, number)
		local d = 1e9 -- two slanted bars that overlap in the middle
		for _, s in { -1, 1 } do
			local px, py = x * s, y * s
			d = math.min(d, math.max(abs(px + 0.46 * py - 0.14) - 0.24, -py - 0.12, py - 0.92, (px * 0.9 + py * 0.42) - 0.42))
		end
		return plate(d, x, y, 0, 0, 0)
	end,
	p_heart = function(x: number, y: number): (number, number)
		local a = abs(x)
		local d = if y < -0.16 then len(a - 0.38, y + 0.16) - 0.44 else math.max((a * 0.8 + y * 0.6) - 0.52, a - 0.82)
		return plate(d, x, y, 0, -0.06, 0)
	end,
	p_feather = function(x: number, y: number): (number, number)
		local u, v = (x + y) * 0.707, (y - x) * 0.707
		local d = if abs(u) > 0.95 then 1 else abs(v) - 0.42 * clamp(1 - (u / 0.95) ^ 2, 0, 1) ^ 0.6
		d = math.max(d, 0.07 - abs(u - v * 0.7 - 0.45) - (if v > 0 then 0 else 1)) -- a notch in the blade
		local a, l = plate(d, u, v, -0.05, 0, 0)
		return a, l * (if abs(v) < 0.03 and abs(u + 0.05) > 0.17 then 0.8 else 1)
	end,
	halo = function(x: number, y: number): (number, number) -- soft light behind a glowing pet
		local k = clamp(1 - len(x, y), 0, 1)
		return k * k * (3 - 2 * k), 1
	end,
	flake = function(x: number, y: number): (number, number)
		local r = len(x, y)
		local a = (atan2(y, x) / (math.pi / 3) + 0.5) % 1 - 0.5
		local t = a * math.pi / 3
		local px, py = r * cos(t), abs(r * sin(t))
		local d = math.max(py - 0.055, px - 0.86)
		for _, k in { 0.42, 0.66 } do -- small twigs
			local q = px - k
			d = math.min(d, math.max(abs(q - py) * 0.707 - 0.05, py - 0.2, -q))
		end
		return edge(math.min(d, r - 0.17)), 1
	end,
	ember = function(x: number, y: number): (number, number)
		local r = abs(x) * 0.9 + abs(y)
		return clamp((0.6 - r) * 9, 0, 1) + 0.55 * exp(-(x * x + y * y) * 6), 1
	end,
} :: { [string]: (number, number) -> (number, number) }
M.size = N
function M.draw(name: string): buffer
	local f = M.shapes[name]
	local b = buffer.create(N * N * 4)
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			local a, l = f((x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1)
			if x == 0 or y == 0 or x == N - 1 or y == N - 1 then a = 0 end
			buffer.writeu32(b, (y * N + x) * 4, math.floor(clamp(a, 0, 1) * 255) * 16777216 + math.floor(l * 255) * 65793)
		end
	end
	return b
end
-- film quality sheets (gen/vfx.py), 4 x 4 frames or one picture; stored small, drawn twice as large with smooth steps between the points
M.sheets = { smoke = 4, smoke2 = 4, flame = 4, shock = 4, bolt = 4, flare = 1, streak = 1, dot = 1, wind = 1 } :: { [string]: number }
local function sheet(name: string): (number, buffer)
	local src = (game:GetService("ReplicatedStorage"):WaitForChild("Assets"):WaitForChild("Vfx"):WaitForChild(name) :: StringValue).Value
	local raw = require(script.Parent.Parent.Shared.Pack).base64(src)
	local n = buffer.readu16(raw, 2)
	local out = buffer.create(n * n * 16)
	local clock = os.clock()
	for y = 0, n * 2 - 1 do
		local v = math.clamp((y - 0.5) / 2, 0, n - 1)
		local y0 = math.floor(v)
		local y1, fy = math.min(y0 + 1, n - 1), v - y0
		for x = 0, n * 2 - 1 do
			local u = math.clamp((x - 0.5) / 2, 0, n - 1)
			local x0 = math.floor(u)
			local x1, fx = math.min(x0 + 1, n - 1), u - x0
			local a, b, c, d = 4 + y0 * n + x0, 4 + y0 * n + x1, 4 + y1 * n + x0, 4 + y1 * n + x1
			local p, q, r, s = (1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy
			local al = buffer.readu8(raw, a) * p + buffer.readu8(raw, b) * q + buffer.readu8(raw, c) * r + buffer.readu8(raw, d) * s
			local m = n * n
			local li = buffer.readu8(raw, a + m) * p + buffer.readu8(raw, b + m) * q + buffer.readu8(raw, c + m) * r + buffer.readu8(raw, d + m) * s
			buffer.writeu32(out, (y * n * 2 + x) * 4, math.floor(al) * 16777216 + math.floor(li) * 65793)
		end
		if os.clock() - clock > 0.005 then task.wait() clock = os.clock() end
	end
	return n * 2, out
end
-- all sheets one after the other in the background, so that no effect ever waits for its picture
function M.warm() task.spawn(function() for name in M.sheets do M.get(name) end end) end
local done: { [string]: any } = {}
local wait_: { [string]: { thread } } = {}
function M.get(name: string): any
	if wait_[name] then
		table.insert(wait_[name], coroutine.running())
		coroutine.yield()
	elseif done[name] == nil and M.sheets[name] then
		wait_[name] = {}
		local ok, res = pcall(function()
			local n, b = sheet(name)
			local size = Vector2.new(n, n)
			local img = AssetService:CreateEditableImage({ Size = size })
			img:WritePixelsBuffer(Vector2.zero, size, b)
			local c = Content.fromObject(img)
			local ok2, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
			return if ok2 and r == Enum.CreateContentResult.Success then light else c
		end)
		done[name] = if ok then res else false
		if ok then require(script.Parent.Mesh).hold("spark_" .. name, res, "ParticleEmitter") end
		local w = wait_[name]
		wait_[name] = nil :: any
		for _, th in w do task.spawn(th) end
	end
	if done[name] == nil then
		done[name] = false
		local ok, res = pcall(function()
			local size = Vector2.new(N, N)
			local img = AssetService:CreateEditableImage({ Size = size })
			img:WritePixelsBuffer(Vector2.zero, size, M.draw(name))
			local c = Content.fromObject(img)
			local ok2, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
			return if ok2 and r == Enum.CreateContentResult.Success then light else c
		end)
		if ok then done[name] = res; require(script.Parent.Mesh).hold("spark_" .. name, res, "ParticleEmitter") end
	end
	return done[name]
end
return M
