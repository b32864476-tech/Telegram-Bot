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
local done: { [string]: any } = {}
function M.get(name: string): any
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
