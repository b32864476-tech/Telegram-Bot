--!strict
--!native
-- Pictures of the lucky wheel, computed dot by dot (no upload needed): the turning disc, the golden ring with bulbs and hub, the arrow.
local M = {}
M.Size = { WheelDisc = Vector2.new(640, 640), WheelRing = Vector2.new(640, 640), WheelArrow = Vector2.new(132, 156), Rays = Vector2.new(512, 512) } :: { [string]: Vector2 }
local K = 640 / 420 -- picture dots in one point of the interface
local INK = Color3.fromRGB(11, 12, 18)
local WHITE = Color3.new(1, 1, 1)
local GOLD, LIGHT, DEEP = Color3.fromRGB(255, 190, 24), Color3.fromRGB(255, 240, 168), Color3.fromRGB(222, 120, 0)
local clamp, sqrt = math.clamp, math.sqrt
type Dot = (number, number) -> (Color3, number)
-- how much of a dot lies inside an edge, d = distance inside in dots
local function edge(d: number): number return clamp(d + 0.5, 0, 1) end

local function disc(cols: { Color3 }): Dot
	local n = #cols
	local part = math.pi * 2 / n
	return function(x, y)
		local r = sqrt(x * x + y * y) / K
		local a = (math.atan2(y, x) + math.pi / 2 + part / 2) % (math.pi * 2)
		local i = math.floor(a / part)
		local side = a - i * part
		local d = r * math.sin(math.min(side, part - side)) -- to the nearest border of the sector
		local base = cols[i + 1]
		local c = base:Lerp(INK, 0.3 * (1 - clamp(r / 150, 0, 1))):Lerp(WHITE, 0.14 * clamp((r - 90) / 110, 0, 1))
		-- square studs, they turn with their sector
		local mid = (i + 0.5) * part - math.pi / 2 - part / 2
		local u, v = (x * math.cos(mid) + y * math.sin(mid)) / K / 23, (y * math.cos(mid) - x * math.sin(mid)) / K / 23 + 0.5
		local p, q = u % 1, v % 1
		if d > 7 and p > 0.2 and p < 0.8 and q > 0.2 and q < 0.8 then
			c = if p < 0.29 or q < 0.29 then c:Lerp(INK, 0.17) elseif p > 0.75 or q > 0.75 then c:Lerp(WHITE, 0.2) else c:Lerp(WHITE, 0.07)
		end
		c = c:Lerp(base:Lerp(WHITE, 0.62), edge((4.6 - d) * K) * 0.9) -- light rim, then the black line
		c = c:Lerp(INK, edge((1.9 - d) * K))
		return c, edge((204 - r) * K)
	end
end
local function ring(): Dot
	return function(x, y)
		local r = sqrt(x * x + y * y) / K
		local shade = clamp(0.5 + (y - x * 0.35) / 640, 0, 1) -- light comes from the top right
		local gold = LIGHT:Lerp(GOLD, clamp(shade * 2, 0, 1)):Lerp(DEEP, clamp(shade * 2 - 1, 0, 1) * 0.75)
		if r > 120 then
			local alpha = math.min(edge((209.5 - r) * K), edge((r - 177) * K))
			if alpha <= 0 then return INK, 0 end
			local inside = math.min(204.5 - r, r - 182)
			local c = INK:Lerp(LIGHT, edge(inside * K)):Lerp(gold, edge((inside - 2.2) * K))
			local a = (math.atan2(y, x) + math.pi / 16) % (math.pi / 8) - math.pi / 16
			local n = math.floor((math.atan2(y, x) + math.pi / 16) / (math.pi / 8))
			local bx, by = r * math.cos(a) - 193.3, r * math.sin(a)
			local b = sqrt(bx * bx + by * by)
			c = c:Lerp(INK, edge((7.4 - b) * K)):Lerp(if n % 2 == 0 then WHITE else Color3.fromRGB(255, 84, 96), edge((5.2 - b) * K))
			return c, alpha
		end
		local c = INK:Lerp(LIGHT, edge((44 - r) * K)):Lerp(gold, edge((41 - r) * K)):Lerp(DEEP, edge((35 - r) * K) * 0.8):Lerp(Color3.fromRGB(255, 214, 74):Lerp(GOLD, shade), edge((33 - r) * K))
		return c, edge((49 - r) * K)
	end
end
-- a fat arrow that looks down, two faces like on the icons
local function arrow(): Dot
	local P = { Vector2.new(-38, -46), Vector2.new(38, -46), Vector2.new(0, 46) }
	return function(x, y)
		local best, out = 1e9, false
		for i = 1, 3 do
			local a, b = P[i], P[i % 3 + 1]
			local e, w = b - a, Vector2.new(x, y) - a
			local h = clamp(w:Dot(e) / e:Dot(e), 0, 1)
			best = math.min(best, (w - e * h).Magnitude)
			if e.X * w.Y - e.Y * w.X < 0 then out = true end
		end
		local d = (if out then -best else best) + 20 -- inside is positive, round corners
		local face = if x < 0 then Color3.fromRGB(255, 222, 40) else Color3.fromRGB(255, 176, 10)
		if y < -40 then face = Color3.fromRGB(255, 240, 130) end
		local c = INK:Lerp(LIGHT, edge(d - 9)):Lerp(face, edge(d - 13))
		return c, edge(d)
	end
end
-- white rays out of the middle, for the offers in the shop: they get wider and fade away
local function rays(): Dot
	return function(x, y)
		local r = sqrt(x * x + y * y)
		local a = (math.atan2(y, x) / (math.pi * 2) * 12) % 1
		local d = (0.25 - math.abs(a - 0.5)) * math.pi / 6 * r -- dots inside the ray
		return WHITE, clamp(d / 3 + 0.5, 0, 1) * clamp(1 - r / 256, 0, 1) ^ 0.7
	end
end
-- cols: colours of the sectors. rest(): called after every few rows, so that the game does not stop
function M.draw(name: string, cols: { Color3 }, rest: (() -> ())?): buffer
	local size = M.Size[name]
	local w, h = size.X, size.Y
	local dot = if name == "WheelDisc" then disc(cols) elseif name == "WheelRing" then ring() elseif name == "Rays" then rays() else arrow()
	local b = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local c, a = dot(x + 0.5 - w / 2, y + 0.5 - h / 2)
			if a > 0 then
				buffer.writeu32(b, (y * w + x) * 4, math.round(a * 255) * 16777216 + math.round(c.B * 255) * 65536 + math.round(c.G * 255) * 256 + math.round(c.R * 255))
			end
		end
		if rest and y % 16 == 15 then rest() end
	end
	return b
end
return M
