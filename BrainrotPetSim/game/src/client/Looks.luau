--!strict
-- The levels of the treadmills: every level is a machine of its own, with its own colours and shape. Nothing of the level before stays but the belt and the screen.
-- The runner looks along -Z. The screen ends at a height of 11.6, the machine is 10.6 wide; a level has room up to 8.8 on both sides.
local Fx, Mesh = require(script.Parent.Fx), require(script.Parent.Mesh)
local V, CF, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = {}
local INK, WHITE = C(38, 38, 48), C(248, 248, 252)
local GOLD, GOLD2 = C(255, 200, 52), C(236, 160, 30)
-- which machine a level is, for the worlds 1-5. Level 1 is the machine of the world itself
M.List = {
	{ "garden", "race", "castle" },
	{ "arcade", "race", "crystal", "cosmic" },
	{ "race", "crystal", "castle", "dragon", "temple" },
	{ "arcade", "race", "crystal", "castle", "dragon", "temple" },
	{ "garden", "race", "arcade", "crystal", "castle", "dragon", "cosmic" },
} :: { { string } }

type Look = { name: string, main: Color3, trim: Color3, belt: Color3, mark: Color3, glow: Color3, build: (any) -> () }
local T: { [string]: Look } = {}
M.T = T
local soft, light = { soft = true }, { neon = true, soft = true }
local function kit(k: any): (any, any, any)
	local function b(color: Color3, sx: number, sy: number, sz: number, x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): any
		return k.skin(k.box(V(sx, sy, sz), CF(x, y, z) * A(rx or 0, ry or 0, rz or 0), color, soft))
	end
	local function at(color: Color3, sx: number, sy: number, sz: number, cf: CFrame): any return k.skin(k.box(V(sx, sy, sz), cf, color, soft)) end
	local function lamp(color: Color3, sx: number, sy: number, sz: number, cf: CFrame): any return k.box(V(sx, sy, sz), cf, color, light) end
	return b, at, lamp
end
local function flame(p: any, up: number, a: Color3, z: Color3, size: number)
	local q = Instance.new("Attachment")
	q.Position, q.Parent = V(0, up, 0), p
	Fx.emitter(q, { Pic = "flame", Color = ColorSequence.new(a, z), LightEmission = 0.5, Rate = 8, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0.2) }), Speed = NumberRange.new(2.5, 4), Lifetime = NumberRange.new(0.5, 0.9), EmissionDirection = Enum.NormalId.Top })
end

-- an apple tree grows over the screen, hedges with flowers on both sides
T.garden = { name = "GARDEN TRAIL", main = C(112, 190, 76), trim = C(150, 98, 58), belt = C(92, 66, 48), mark = C(255, 226, 130), glow = C(255, 236, 140), build = function(k)
	local b = kit(k)
	local leaf, leaf2, wood = C(66, 160, 74), C(92, 186, 82), C(132, 86, 52)
	for _, s in { -1, 1 } do
		for i = 0, 5 do
			local z = -6.6 + i * 2.5
			local h = 2.6 + (i % 2) * 0.7
			b(if i % 2 == 0 then leaf else leaf2, 2, h, 2.5, 6.9 * s, h / 2, z)
			local c = ({ C(255, 110, 160), C(255, 214, 70), WHITE })[(i + (if s > 0 then 1 else 0)) % 3 + 1]
			b(c, 0.9, 0.7, 0.9, 6.9 * s, h + 0.35, z)
			b(GOLD, 0.45, 0.45, 0.45, 6.9 * s, h + 0.8, z)
		end
		for i = 0, 4 do b(if i % 2 == 0 then wood else wood:Lerp(INK, 0.15), 2 - i * 0.12, 2.8, 2 - i * 0.12, (7.2 - i * 0.3) * s, 1.4 + i * 2.8, -10.4) end
		b(C(250, 236, 214), 0.9, 2, 0.9, 6.7 * s, 1, 9.2) -- toadstools
		b(C(232, 58, 58), 2.6, 0.9, 2.6, 6.7 * s, 2.3, 9.2)
		b(C(232, 58, 58), 1.7, 0.7, 1.7, 6.7 * s, 3.1, 9.2)
		for _, q in { { -0.8, 0.6 }, { 0.7, -0.7 } } do b(WHITE, 0.55, 0.3, 0.55, 6.7 * s + q[1], 2.85, 9.2 + q[2]) end
	end
	b(leaf, 18, 3, 6, 0, 14.4, -10.2); b(leaf2, 15, 3, 7.4, 0, 16.6, -10); b(leaf, 11, 2.8, 5.6, 0, 19, -10.2); b(leaf2, 6, 2, 3.8, 0, 21, -10.2)
	for i, q in { { -7, 13.2, -7 }, { -3.4, 14.8, -6.4 }, { 1.2, 16.4, -6 }, { 4.8, 14.6, -6.3 }, { 7.6, 13, -7 }, { -1.6, 18.6, -7.2 }, { 3.4, 19.2, -7.2 } } do
		b(if i % 3 == 0 then GOLD else C(236, 56, 56), 1.2, 1.2, 1.2, q[1], q[2], q[3]); b(wood, 0.3, 0.6, 0.3, q[1], q[2] + 0.8, q[3])
	end
end }

-- a racing car with four big wheels, a wing and exhaust pipes
T.race = { name = "TURBO RACER", main = C(232, 40, 48), trim = C(250, 250, 252), belt = C(46, 46, 54), mark = C(255, 255, 255), glow = C(255, 220, 90), build = function(k)
	local b, at, lamp = kit(k)
	local red, dark = C(232, 40, 48), C(176, 24, 36)
	for _, s in { -1, 1 } do
		for _, z in { -8.4, 5.6 } do
			k.post(2.2, 5.6, CF(7 * s, 2.8, z), INK); k.post(2.4, 3, CF(7 * s, 2.8, z), WHITE); k.post(2.6, 1.3, CF(7 * s, 2.8, z), red)
			b(red, 3, 0.7, 6.4, 7 * s, 6, z); b(red, 3, 1.6, 0.8, 7 * s, 5.2, z - 3.2); b(red, 3, 1.6, 0.8, 7 * s, 5.2, z + 3.2)
		end
		b(dark, 1.7, 2.4, 7.4, 6.4 * s, 1.6, -1.4); b(GOLD, 1.8, 0.5, 7.4, 6.4 * s, 2.2, -1.4)
		at(C(150, 156, 170), 0.9, 0.9, 5, CF(7.6 * s, 1.2, 9.2) * A(0.12, 0, 0)) -- pipes
		local p = lamp(C(255, 140, 40), 0.7, 0.7, 0.3, CF(7.6 * s, 0.95, 11.7))
		flame(p, 0, C(255, 190, 70), C(240, 80, 20), 1)
		b(INK, 0.9, 4, 1.4, 4.4 * s, 12.6, -10) -- the wing
		b(GOLD, 0.7, 3.6, 5, 8.4 * s, 15, -9.6)
		lamp(C(255, 244, 190), 2.3, 1.1, 0.4, CF(3.4 * s, 1.9, -14.3)); b(INK, 2.8, 1.6, 0.6, 3.4 * s, 1.9, -14)
	end
	b(red, 17, 0.8, 4.4, 0, 15, -9.6, 0.16); b(WHITE, 17.05, 0.5, 1.2, 0, 15.5, -8.6, 0.16)
	b(red, 9.6, 2.4, 4.2, 0, 1.5, -12.3); b(WHITE, 2.2, 0.4, 4.3, 0, 2.8, -12.3); b(dark, 11.6, 0.7, 2.4, 0, 0.6, -14.2)
	for i = 0, 9 do for j = 0, 1 do b(if (i + j) % 2 == 0 then WHITE else INK, 1.2, 1.2, 0.6, -5.4 + i * 1.2, 12.4 + j * 1.2, -8.8) end end -- the flag of the finish
	for _, s in { -1, 1 } do for i = 0, 2 do b(if i % 2 == 0 then WHITE else INK, 1.1, 0.4, 1.1, 4.5 * s, 2.35, 7 - i * 1.1) end end
end }

-- a neon arcade machine with a pixel heart, speakers and coins
T.arcade = { name = "ARCADE RUSH", main = C(72, 48, 160), trim = C(255, 76, 186), belt = C(28, 22, 62), mark = C(90, 240, 255), glow = C(90, 240, 255), build = function(k)
	local b, at, lamp = kit(k)
	local pink, blue, box = C(255, 76, 186), C(60, 200, 250), C(50, 34, 120)
	for _, s in { -1, 1 } do
		b(box, 1.3, 15, 6, 6.6 * s, 7.5, -10); b(pink, 1.5, 15.2, 0.7, 6.6 * s, 7.6, -6.9)
		b(blue, 1.5, 0.7, 6.4, 6.6 * s, 15.3, -10)
		-- a tower of speakers
		b(INK, 2.8, 5, 2.8, 7.2 * s, 2.5, 2.4); b(box, 2.8, 3.2, 2.8, 7.2 * s, 6.6, 2.4)
		k.post(0.4, 2.2, CF(7.2 * s, 2.4, 3.8) * A(0, math.pi / 2, 0), pink); k.post(0.6, 1.1, CF(7.2 * s, 2.4, 3.9) * A(0, math.pi / 2, 0), INK)
		k.post(0.4, 1.7, CF(7.2 * s, 6.6, 3.8) * A(0, math.pi / 2, 0), blue); k.post(0.6, 0.8, CF(7.2 * s, 6.6, 3.9) * A(0, math.pi / 2, 0), INK)
		-- a joystick and buttons
		b(box, 2.6, 1.6, 4.4, 7.2 * s, 0.8, 7.4)
		at(C(200, 204, 220), 0.5, 2.6, 0.5, CF(7.2 * s, 2.8, 8.2) * A(-0.25, 0, 0)); b(C(240, 50, 60), 1.4, 1.4, 1.4, 7.2 * s, 4.3, 8.55)
		b(GOLD, 0.9, 0.5, 0.9, 6.6 * s, 1.85, 6.2); b(C(70, 220, 110), 0.9, 0.5, 0.9, 7.8 * s, 1.85, 6.2)
	end
	b(box, 14.4, 3.4, 3, 0, 13.6, -9.6); b(pink, 14.6, 0.6, 3.2, 0, 15.5, -9.6)
	for i = 0, 8 do lamp(({ C(255, 214, 70), C(90, 240, 255), C(255, 100, 190) })[i % 3 + 1], 0.8, 0.8, 0.3, CF(-5.6 + i * 1.4, 13.6, -8)) end
	for y, row in { "0110110", "1121111", "1211111", "0111110", "0011100", "0001000" } do
		for x = 1, 7 do
			local c = string.sub(row, x, x)
			if c ~= "0" then b(if c == "2" then WHITE else C(255, 60, 96), 1.1, 1.1, 1.1, (x - 4) * 1.1, 23.4 - y * 1.1, -9.6) end
		end
	end
end }

-- a cave of crystals: they stand like a crown behind the screen, splinters float around
T.crystal = { name = "CRYSTAL SPRINT", main = C(70, 84, 176), trim = C(120, 226, 240), belt = C(34, 40, 92), mark = C(170, 250, 255), glow = C(140, 240, 255), build = function(k)
	local _, at = kit(k)
	local ink = { C(110, 224, 246), C(176, 120, 250), C(250, 130, 214), C(120, 160, 255) }
	local function crystal(cf: CFrame, long: number, thick: number, color: Color3)
		at(color, thick, long, thick, cf * A(0, 0.78, 0) * CF(0, long / 2, 0))
		at(color:Lerp(WHITE, 0.25), thick * 0.72, long * 0.16, thick * 0.72, cf * A(0, 0.78, 0) * CF(0, long * 1.07, 0))
		at(color:Lerp(WHITE, 0.45), thick * 0.4, long * 0.12, thick * 0.4, cf * A(0, 0.78, 0) * CF(0, long * 1.2, 0))
	end
	local rock = C(84, 88, 128)
	for i = -4, 4 do
		crystal(CF(i * 1.35, 8.5, -11.4 + (i % 2) * 0.7) * A(0, 0, -i * 0.15), 11.5 - math.abs(i) * 1.15, 2.1 - math.abs(i) * 0.1, ink[(i + 4) % 4 + 1])
	end
	at(rock, 12.4, 9, 3, CF(0, 4.5, -11.8))
	for _, s in { -1, 1 } do
		for i, z in { -6, -0.6, 4.8, 9 } do
			at(rock, 3, 1.1, 3.4, CF(7 * s, 0.55, z) * A(0, i * 0.5, 0))
			local h = ({ 7.4, 4.4, 5.6, 3 })[i]
			crystal(CF(7.1 * s, 0.6, z) * A(0, 0, -0.1 * s), h, 1.7, ink[i])
			crystal(CF(7.5 * s, 0.6, z + 1) * A(0.38, 0, -0.3 * s), h * 0.55, 1.1, ink[i % 4 + 1])
			crystal(CF(7 * s, 0.6, z - 1) * A(-0.4, 0, 0.1 * s), h * 0.45, 1, ink[(i + 1) % 4 + 1])
		end
	end
	for i = 0, 5 do
		local p = at(ink[i % 4 + 1]:Lerp(WHITE, 0.2), 0.9, 1.9, 0.9, CF(0, 23 + (i % 2) * 1.4, -10.5))
		table.insert(k.spin, { p = p, at = CF(0, 23 + (i % 2) * 1.4, -10.5), a = i * math.pi / 3, r = 5.4 })
	end
end }

-- a stone castle: four towers with blue roofs, walls with battlements and flags
T.castle = { name = "ROYAL CASTLE", main = C(168, 174, 190), trim = C(140, 96, 62), belt = C(120, 40, 52), mark = C(255, 214, 90), glow = C(255, 214, 120), build = function(k)
	local b, _, lamp = kit(k)
	local stone, dark, roof = C(168, 174, 190), C(128, 134, 154), C(52, 92, 214)
	for _, s in { -1, 1 } do
		for _, q in { { -10.2, 6, 3.4 }, { 8.4, 2, 2.6 } } do
			local z, n, w = q[1], q[2], q[3]
			local x = 7.1 * s
			for i = 0, n - 1 do b(if i % 2 == 0 then stone else dark, w, 2.4, w, x, 1.2 + i * 2.4, z) end
			local top = n * 2.4
			b(stone, w + 0.8, 0.9, w + 0.8, x, top + 0.45, z)
			for _, i in { -1, 1 } do for _, j in { -1, 1 } do b(stone, 0.95, 1, 0.95, x + i * (w - 0.1) / 2, top + 1.4, z + j * (w - 0.1) / 2) end end
			for i = 0, 3 do b(roof:Lerp(WHITE, i * 0.07), (w - 0.4) * (1 - i * 0.24), 1.2, (w - 0.4) * (1 - i * 0.24), x, top + 1.5 + i * 1.2, z) end
			b(C(120, 84, 56), 0.35, 3, 0.35, x, top + 7.2, z)
			b(C(232, 52, 60), 2, 1.3, 0.3, x + 1.1 * s, top + 8, z)
			lamp(C(255, 220, 130), 0.9, 1.5, 0.2, CF(x, top - 2.4, z + w / 2 + 0.02))
		end
		for i = 0, 5 do
			local z = -7 + i * 2.5
			b(if i % 2 == 0 then stone else dark, 1.5, 3, 2.5, 7.1 * s, 1.5, z)
			b(stone, 1.5, 1, 1.25, 7.1 * s, 3.5, z)
		end
		b(C(232, 52, 60), 2, 5.6, 0.3, 7.1 * s, 7.6, -8.35); b(GOLD, 1, 1, 0.3, 7.1 * s, 8, -8.2, 0, 0, 0.78)
	end
	for i = -5, 5 do if i % 2 ~= 0 then b(stone, 1.2, 1.4, 2, i * 1.1, 15.3, -9.8) end end
	b(dark, 11, 3.2, 2, 0, 13, -9.8)
	b(GOLD, 2.6, 2.2, 0.6, 0, 13.2, -8.6); b(C(232, 52, 60), 1.5, 1.2, 0.6, 0, 13.3, -8.4)
end }

-- a dragon holds the screen: its head looks down at the runner, the wings stand up, the spikes run along the sides
T.dragon = { name = "DRAGON CHASE", main = C(40, 158, 104), trim = C(255, 206, 92), belt = C(36, 66, 60), mark = C(255, 220, 110), glow = C(255, 150, 50), build = function(k)
	local hell = k.world == 4
	local skin1 = if hell then C(196, 44, 40) else C(40, 158, 104)
	local skin2, belly, bone, wing = skin1:Lerp(INK, 0.28), C(255, 206, 92), C(255, 240, 214), if hell then C(255, 132, 44) else C(130, 222, 130)
	local b, at, lamp = kit(k)
	b(skin2, 5, 5, 3.6, 0, 11, -11.4); b(skin1, 4.4, 4, 3.4, 0, 14.6, -10.9); b(belly, 2.8, 5, 0.6, 0, 13.6, -9.1)
	local head = CF(0, 18.4, -8.6) * A(0.2, 0, 0) -- +Z is where it looks
	at(skin1, 6.4, 4.4, 5, head); at(skin1, 4.6, 2, 4, head * CF(0, -0.3, 4)); at(skin2, 4.2, 0.9, 3.6, head * CF(0, -2.6, 3.5) * A(0.22, 0, 0)); at(C(200, 40, 70), 3, 0.4, 3, head * CF(0, -1.9, 3.4) * A(0.12, 0, 0))
	for _, s in { -1, 1 } do
		at(bone, 1.6, 1.7, 0.5, head * CF(1.9 * s, 0.9, 2.5)); lamp(C(255, 160, 40), 0.9, 1.1, 0.4, head * CF(1.7 * s, 0.85, 2.7)); at(INK, 0.35, 1, 0.3, head * CF(1.6 * s, 0.85, 2.85))
		at(skin2, 2.7, 0.8, 1.3, head * CF(1.8 * s, 1.85, 2.6) * A(0, 0, 0.42 * s)) -- the inner end is low: an angry look
		at(INK, 0.6, 0.5, 0.3, head * CF(1.1 * s, 0.35, 6)); for i = 0, 2 do at(WHITE, 0.6, 0.9, 0.6, head * CF(1.9 * s, -1.6, 5.4 - i * 1.3)) end
		at(bone, 1.2, 2.6, 1.2, head * CF(2.2 * s, 3, -1.4) * A(-0.5, 0, -0.35 * s)); at(bone, 0.85, 2.2, 0.85, head * CF(3 * s, 4.8, -2.7) * A(-0.75, 0, -0.35 * s)); at(bone, 0.5, 1.4, 0.5, head * CF(3.5 * s, 6.1, -4.1) * A(-0.95, 0, -0.35 * s))
		-- a wing: a long bone and three fingers with skin between them
		b(skin2, 1.3, 11, 1.3, 6.3 * s, 14, -12.6, 0, 0, -0.32 * s)
		for i = 0, 3 do
			b(if i % 2 == 0 then wing else wing:Lerp(skin1, 0.3), 1.9, 8.6 - i * 1.7, 0.6, (6.2 + i * 1.5 - 1) * s, 16.2 - i * 1.5, -12.9 + i * 0.1, 0, 0, -0.5 * s)
			b(bone, 0.6, 1, 0.6, (7.9 + i * 0.55) * s, 19.8 - i * 2.9, -12.8, 0, 0, -0.5 * s)
		end
		for i = 0, 6 do -- spikes on the back
			local z = -6.6 + i * 2.3
			b(if i % 2 == 0 then skin1 else skin2, 2.2, 2 + (i % 2) * 0.4, 2.3, 6.7 * s, 1.1, z)
			b(belly, 0.9, 1.2, 1.2, 6.8 * s, 2.8, z); b(belly, 0.7, 0.9, 0.7, 6.9 * s, 3.7, z)
		end
		b(skin1, 3.2, 1.6, 3.4, 6.9 * s, 0.8, 9.9); for i = -1, 1 do b(bone, 0.6, 0.8, 1.2, 6.9 * s + i, 0.45, 12) end -- claws
	end
	for i = 0, 2 do at(belly, 1, 1.8 - i * 0.35, 1.2, head * CF(0, 2.9 - i * 0.15, 0.6 - i * 1.7) * A(-0.3, 0, 0)) end
end }

-- a golden temple: white pillars carry a roof, treasure lies in front of it
T.temple = { name = "GOLDEN TEMPLE", main = C(255, 200, 60), trim = C(250, 246, 236), belt = C(112, 48, 150), mark = C(255, 226, 120), glow = C(255, 236, 160), build = function(k)
	local b, at = kit(k)
	local white, purple = C(250, 246, 236), C(130, 62, 178)
	for _, s in { -1, 1 } do
		for _, z in { -12, -6.4 } do
			b(GOLD, 2.8, 1, 2.8, 7.1 * s, 0.5, z); for i = 0, 3 do b(if i % 2 == 0 then white else white:Lerp(GOLD2, 0.12), 1.9, 3.2, 1.9, 7.1 * s, 2.6 + i * 3.2, z) end; b(GOLD, 2.8, 1, 2.8, 7.1 * s, 14.3, z)
		end
		-- heaps of coins and a gem
		for i, q in { { 0, 0, 2.4 }, { -0.4, 1, 1.9 }, { 0.3, -0.2, 3.2 }, { 0.1, 0.3, 4 } } do b(if i % 2 == 0 then GOLD else GOLD2, 3.2 - i * 0.5, 1, 4.4 - i * 0.7, (7 + q[1] * 0.4) * s, i * 1 - 0.5, 5.4 + q[2] * 0.5, 0, i * 0.4, 0) end
		at(({ C(236, 50, 84), C(60, 170, 250) })[if s > 0 then 1 else 2], 1.5, 1.5, 1.5, CF(7 * s, 5, 5.6) * A(0.62, 0.78, 0))
		b(purple, 1.9, 1, 9, 6.9 * s, 0.5, -0.4); b(GOLD, 0.6, 1.2, 9, 8 * s, 0.6, -0.4)
		b(purple, 2, 7, 0.3, 4.2 * s, 10.6, -12.6)
	end
	b(white, 17.4, 1.4, 9.4, 0, 15.5, -9.2)
	for i = 0, 4 do b(if i % 2 == 0 then GOLD else GOLD2, 16.6 - i * 3.4, 1.3, 8.8 - i * 0.5, 0, 16.8 + i * 1.3, -9.2) end
	at(C(236, 50, 84), 2.4, 2.4, 0.8, CF(0, 18.2, -4.7) * A(0, 0, 0.78)); at(white, 1.2, 1.2, 0.9, CF(0, 18.2, -4.5) * A(0, 0, 0.78))
	for i = -1, 1 do b(GOLD, 0.9, 2 + (if i == 0 then 1.4 else 0), 0.9, i * 1.4, 24, -9.2) end
end }

-- the last one: two rings of light turn around it, a crown and cubes of every colour above
T.cosmic = { name = "COSMIC THRONE", main = C(52, 34, 104), trim = C(190, 130, 255), belt = C(26, 16, 58), mark = C(255, 190, 250), glow = C(220, 150, 255), build = function(k)
	local b, at, lamp = kit(k)
	local night, lilac = C(52, 34, 104), C(190, 130, 255)
	for _, q in { { 9.4, 10.4, GOLD, 0.2 }, { 7, 7.9, lilac, -0.25 } } do
		local ring = k.put(Mesh.hoop(q[3], q[1], q[2], 0.9, 44, 1), nil, CF(0, 13, -12))
		if ring then table.insert(k.spin, { p = ring, at = CF(0, 13, -12) * A(math.pi / 2 + q[4], 0, 0), a = 0, r = 0 }) end
	end
	for _, s in { -1, 1 } do
		for i = 0, 4 do b(if i % 2 == 0 then night else lilac, 2.6 - i * 0.3, 2.6, 2.6 - i * 0.3, 7 * s, 1.3 + i * 2.6, -9.6) end
		at(GOLD, 1.7, 1.7, 1.7, CF(7 * s, 15, -9.6) * A(0.62, 0.78, 0))
		for i = 0, 3 do
			local z = -5.6 + i * 4.2
			b(night, 2.2, 1.4 + i * 0, 3.2, 7 * s, 0.7, z)
			local star = CF(7 * s, 3.4, z)
			at(GOLD, 1.5, 1.5, 0.7, star * A(0, 0, 0)); at(GOLD, 1.5, 1.5, 0.7, star * A(0, 0, 0.78)); lamp(C(255, 240, 180), 0.7, 0.7, 0.8, star * A(0, 0, 0.4))
		end
	end
	for i = 0, 7 do -- the crown
		local c = CF(0, 14, -9.6) * A(0, i * math.pi / 4, 0) * CF(0, 0, 3)
		at(GOLD, 2.6, 1.8, 0.8, c)
		if i % 2 == 0 then at(GOLD, 1.5, 2.4, 0.7, c * CF(0, 1.8, 0)); at(({ C(236, 50, 84), C(60, 170, 250), C(70, 214, 120), C(190, 90, 250) })[i / 2 + 1], 1, 1, 1, c * CF(0, 3.5, 0) * A(0.62, 0.78, 0)) end
	end
	for i = 0, 7 do
		local p = at(Color3.fromHSV(i / 8, 0.62, 1), 1.3, 1.3, 1.3, CF(0, 20.5, -9.6))
		table.insert(k.spin, { p = p, at = CF(0, 20.5, -9.6), a = i * math.pi / 4, r = 6.4 })
	end
end }

local hell = table.clone(T.dragon) -- the one of the fourth world is red
hell.name, hell.main, hell.belt = "FIRE DRAGON", C(196, 44, 40), C(66, 32, 36)
T.hell = hell
M.List[4][5] = "hell"
function M.of(world: number, lvl: number): Look? return T[(M.List[world] or M.List[1])[lvl - 1] or ""] end
return M
