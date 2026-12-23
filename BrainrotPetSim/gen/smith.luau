--!strict
-- gen/smith.luau: builds the second set of enemies right in Studio and writes them into ReplicatedStorage.Assets.Props in the format of gen/pack.py.
-- Not a part of the game: put it into ServerStorage as a ModuleScript, run require(...).all() in the command bar, take it out again.
-- x: to the side, y: up, z: to the front; about 9 studs high like the animals of gen/foes.py
local V, CF, rad, sin, cos = Vector3.new, CFrame.new, math.rad, math.sin, math.cos
local INKY = "#1a0f1c"
local S = {}
type Soup = { t: { Vector3 }, c: { Vector3 }, neon: { [string]: { Vector3 } } }
local function lin(hex: string): Vector3 local c = Color3.fromHex(hex) return V(c.R ^ 2.2, c.G ^ 2.2, c.B ^ 2.2) end
-- convex hull: starts with four points, every further one replaces the faces it can see
local function hull(P: { Vector3 }): { { number } }
	local r = Random.new(#P * 31)
	local Q = {}
	for i, p in P do Q[i] = p + r:NextUnitVector() * 0.0004 end
	local a, b, c, d = 1, 1, 1, 1
	for i, p in Q do if p.X < Q[a].X then a = i end end
	for i, p in Q do if (p - Q[a]).Magnitude > (Q[b] - Q[a]).Magnitude then b = i end end
	local far = 0
	for i, p in Q do local v = (p - Q[a]):Cross(Q[b] - Q[a]).Magnitude; if v > far then far, c = v, i end end
	far = 0
	local n0 = (Q[b] - Q[a]):Cross(Q[c] - Q[a])
	for i, p in Q do local v = math.abs((p - Q[a]):Dot(n0)); if v > far then far, d = v, i end end
	local mid = (Q[a] + Q[b] + Q[c] + Q[d]) / 4
	local F: { any } = {}
	local function face(i: number, j: number, k: number)
		local n = (Q[j] - Q[i]):Cross(Q[k] - Q[i])
		if n:Dot(mid - Q[i]) > 0 then j, k = k, j; n = -n end
		table.insert(F, { i, j, k, n = n.Unit, d = n.Unit:Dot(Q[i]) })
	end
	face(a, b, c); face(a, b, d); face(a, c, d); face(b, c, d)
	for i, p in Q do
		if i == a or i == b or i == c or i == d then continue end
		local keep, edge, seen = {}, {}, false
		for _, f in F do
			if p:Dot(f.n) - f.d > 1e-6 then
				seen = true
				for e = 1, 3 do local u, v = f[e], f[e % 3 + 1]; edge[u * 4096 + v] = { u, v } end
			else table.insert(keep, f) end
		end
		if not seen then continue end
		F = keep
		for _, e in edge do if not edge[e[2] * 4096 + e[1]] then face(e[1], e[2], i) end end
	end
	return F
end
local M = {}
M.__index = M
local function soup(): any return setmetatable({ t = {}, c = {}, neon = {} }, M) end
function M.hull(s: any, P: { Vector3 }, col: string, neon: boolean?, var: number?): any
	local rnd, tint = Random.new(#P * 7 + math.floor(math.abs(P[1].X + P[1].Y * 3 + P[1].Z * 5) * 13)), {}
	local base = lin(col)
	local to = s.t
	if neon then s.neon[col] = s.neon[col] or {}; to = s.neon[col] end
	for _, f in hull(P) do
		for e = 1, 3 do table.insert(to, P[f[e]]) end
		if not neon then
			local k = string.format("%.1f %.1f %.1f", f.n.X, f.n.Y, f.n.Z)
			tint[k] = tint[k] or 1 + rnd:NextNumber(-1, 1) * (var or 0.05)
			table.insert(s.c, base * tint[k])
		end
	end
	return s
end
function M.box(s: any, at: Vector3, size: Vector3, col: string, turn: Vector3?, bev: number?, neon: boolean?): any
	local h, P = size / 2, {}
	local b = math.min(bev or 0.18, math.min(size.X, size.Y, size.Z) * 0.3)
	local cf = CF(at) * (if turn then CFrame.Angles(rad(turn.X), rad(turn.Y), rad(turn.Z)) else CFrame.identity)
	for _, x in { 1, -1 } do for _, y in { 1, -1 } do for _, z in { 1, -1 } do
		for _, q in { V(0, 1, 1), V(1, 0, 1), V(1, 1, 0) } do table.insert(P, cf * V(x * (h.X - q.X * b), y * (h.Y - q.Y * b), z * (h.Z - q.Z * b))) end
	end end end
	return s:hull(P, col, neon)
end
function M.ball(s: any, at: Vector3, r: number, col: string, sq: Vector3?, n: number?, neon: boolean?, low: number?, var: number?): any
	local P, g, m, q = {}, math.pi * (3 - math.sqrt(5)), n or 24, sq or Vector3.one
	for i = 0, m - 1 do
		local y = 1 - 2 * (i + 0.5) / m
		local w = math.sqrt(1 - y * y)
		local p = at + V(w * cos(g * i), y, w * sin(g * i)) * q * r
		if low and p.Y < low then p = V(p.X, low, p.Z) end
		P[i + 1] = p
	end
	return s:hull(P, col, neon, var)
end
function M.rod(s: any, a: Vector3, b: Vector3, r: number, col: string, r1: number?, n: number?, neon: boolean?): any
	local d = (b - a).Unit
	local u = d:Cross(if math.abs(d.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
	local v, P, m = d:Cross(u), {}, n or 7
	for k, p in { a, b } do
		local q = if k == 1 then r else math.max(r1 or r, 0.02)
		for i = 0, m - 1 do local w = i / m * 2 * math.pi; table.insert(P, p + (u * cos(w) + v * sin(w)) * q) end
	end
	return s:hull(P, col, neon)
end
function M.path(s: any, P: { Vector3 }, r: number, col: string, r1: number?, neon: boolean?): any
	for i = 1, #P - 1 do local a, b = r + ((r1 or r) - r) * (i - 1) / (#P - 1), r + ((r1 or r) - r) * i / (#P - 1); s:rod(P[i], P[i + 1], a, col, b, 7, neon) end
	return s
end
function M.ring(s: any, at: Vector3, R: number, r: number, col: string, n: number?, up: Vector3?, neon: boolean?): any
	local cf = CFrame.lookAt(at, at + (up or Vector3.yAxis), if up then Vector3.yAxis else Vector3.xAxis)
	local P, m = {}, n or 12
	for i = 0, m do local w = i / m * 2 * math.pi; P[i + 1] = cf * V(cos(w) * R, sin(w) * R, 0) end
	return s:path(P, r, col, r, neon)
end
function M.gem(s: any, p: Vector3, d: Vector3, l: number, r: number, col: string, neon: boolean?): any
	local q = d.Unit
	s:rod(p, p + q * l * 0.6, r * 0.7, col, r, 5, neon)
	return s:rod(p + q * l * 0.6, p + q * l, r, col, 0.02, 5, neon)
end
-- angry eyes: dark socket, glowing iris, heavy brow
function M.eyes(s: any, x: number, y: number, z: number, k: number, iris: string, brow: string?): any
	for _, w in { 1, -1 } do
		s:box(V(w * x, y, z), V(1.35, 1.05, 0.6) * k, INKY, V(0, w * 14, w * 16), 0.15)
		s:box(V(w * x * 0.97, y - 0.04, z + 0.3 * k), V(0.86, 0.56, 0.3) * k, iris, V(0, w * 14, w * 16), 0.1, true)
		if brow then s:box(V(w * x * 1.03, y + 0.72 * k, z + 0.12 * k), V(1.8, 0.48, 0.8) * k, brow, V(0, w * 14, w * 20), 0.12) end
	end
	return s
end
function M.mouth(s: any, y: number, z: number, wide: number, teeth: string?): any
	s:box(V(0, y, z), V(wide, 0.62, 0.4), INKY, nil, 0.12)
	for i = 1, 4 do s:rod(V((i - 2.5) * wide / 4.6, y + 0.3, z + 0.18), V((i - 2.5) * wide / 4.6, y - 0.32, z + 0.22), 0.17, teeth or "#ffffff", 0.02, 4) end
	return s
end

-- ---------- six bodies ----------
type Limbs = { [string]: any }
local function slime(o: any): Limbs
	local b, h = soup(), soup()
	b:ball(V(0, 3.5, 0), 1, o.c, V(3.9, 3.7, 3.7), 72, false, 0.15, 0.04)
	for i = 0, 9 do local a = i / 10 * 2 * math.pi + 0.3; b:ball(V(cos(a) * 3.5, 0.75, sin(a) * 3.3), 1.05 + 0.3 * sin(i * 2.4), o.c2, nil, 16, false, 0.1) end
	for i, p in { V(-2.4, 5.6, -1), V(2.7, 4.6, -1.4), V(0.4, 4, -3.5), V(-3.4, 3, 0.8), V(3.5, 2.6, 0.9) } do b:ball(p, 0.42 + 0.1 * i % 3, o.dot, V(1, 1, 1), 12, o.neon) end
	h:eyes(1.25, 4.6, 3.15, 1.1, o.eye, o.dark):mouth(2.95, 3.5, 2.5)
	if o.top then o.top(b, h) end
	return { Body = b, Head = h }
end
local function bird(o: any): Limbs
	local b, h, t = soup(), soup(), soup()
	b:ball(V(0, 4.6, -0.2), 1, o.c, V(2.7, 2.7, 3.2), 60, false, nil, 0.05):ball(V(0, 4.2, 0.55), 1, o.c3, V(2.2, 2.2, 2.7), 36)
	for i = 0, 6 do b:rod(V((i - 3) * 0.55, 5.6 - math.abs(i - 3) * 0.12, 2.1), V((i - 3) * 0.62, 4.5, 3.15 - math.abs(i - 3) * 0.16), 0.42, o.c2, 0.05, 5) end
	h:ball(V(0, 7.9, 1.7), 1.95, o.c, V(1.05, 1, 1), 46):ball(V(0, 7.4, 2.6), 1.1, o.c3, V(1.3, 0.8, 0.8), 22)
	h:rod(V(0, 7.55, 3.2), V(0, 7.1, 5), 0.62, o.beak, 0.04, 6):rod(V(0, 7.1, 3.2), V(0, 6.85, 4.3), 0.4, o.beak, 0.04, 6)
	h:eyes(0.95, 8.15, 3.2, 0.85, o.eye, o.dark)
	for i = -1, 1 do h:rod(V(i * 0.5, 9.4, 1.4), V(i * 1.1, 11 - math.abs(i) * 0.5, 0.3), 0.42, if o.neon then o.dot else o.c2, 0.04, 5, o.neon) end
	for i = -2, 2 do t:hull({ V(i * 0.3, 4.9, -2.6), V(i * 0.3 + 0.3, 4.6, -2.7), V(i * 1 + 0.6, 6.1, -5.4), V(i * 1 - 0.6, 6, -5.4), V(i * 1.1, 6.6, -6.2), V(i * 0.7, 5.2, -4) }, if i % 2 == 0 then o.c2 else o.c) end
	local L: Limbs = { Body = b, Head = h, Tail = t }
	for n, k in { WL = 1, WR = -1 } do
		local w = soup()
		for i = 0, 4 do
			local a, l = rad(18 - i * 22), 5.6 - i * 0.55
			local p, d = V(k * 2.2, 5.9 - 0.25 * i, 0.6 - 0.55 * i), V(k * cos(a), sin(a), -0.28).Unit
			local u = d:Cross(Vector3.zAxis).Unit * 0.62
			local f = Vector3.zAxis * 0.16
			w:hull({ p + u + f, p - u - f, p + d * l * 0.7 + u * 1.2 + f, p + d * l * 0.7 - u * 1.2 - f, p + d * l, p + d * l * 0.5 + f * 2, p + d * l * 0.5 - f * 2 }, if i % 2 == 0 then o.c else o.c2)
		end
		if o.neon then w:rod(V(k * 2.6, 6.1, 0.9), V(k * 6.2, 7.2, 0), 0.16, o.dot, 0.05, 5, true) end
		L[n] = w
	end
	for n, k in { BL = 1, BR = -1 } do
		local w = soup()
		w:ball(V(k * 1.15, 2.7, -0.1), 1.05, o.c2, nil, 18):rod(V(k * 1.15, 2.4, 0), V(k * 1.25, 0.4, -0.1), 0.34, o.beak, 0.28, 6)
		for i = -1, 1 do w:rod(V(k * 1.25, 0.3, -0.1), V(k * 1.25 + i * 0.8, 0.14, 1.3), 0.26, o.beak, 0.05, 5) end
		w:rod(V(k * 1.25, 0.3, -0.1), V(k * 1.25, 0.14, -1), 0.24, o.beak, 0.05, 5)
		L[n] = w
	end
	if o.top then o.top(b, h) end
	return L
end
local function spider(o: any): Limbs
	local b, h = soup(), soup()
	b:ball(V(0, 4.9, -2.6), 1, o.c, V(2.9, 2.6, 3.2), 60, false, nil, 0.06):ball(V(0, 4, 1), 1.75, o.c2, V(1.05, 0.9, 1.1), 34)
	for i, p in { V(0, 7.45, -2.4), V(1.3, 7, -3.2), V(-1.3, 7, -3.2), V(0.9, 7.1, -1.2), V(-0.9, 7.1, -1.2), V(0, 6.8, -4.4) } do
		if o.gems then b:gem(p - V(0, 0.3, 0), V(p.X * 0.35, 1, (p.Z + 2.4) * 0.25), 2.3 - 0.18 * i, 0.55, o.dot, o.neon) else b:ball(p, 0.55, o.dot, V(1, 0.5, 1), 12, o.neon) end
	end
	h:ball(V(0, 4.1, 2.9), 1.6, o.c, V(1.1, 0.95, 1), 36)
	h:eyes(0.72, 4.75, 4, 0.78, o.eye, o.dark)
	for _, k in { 1, -1 } do
		h:ball(V(k * 1.35, 5.2, 3.6), 0.3, o.eye, nil, 10, true):ball(V(k * 0.35, 5.6, 3.85), 0.26, o.eye, nil, 10, true)
		h:path({ V(k * 0.65, 3.5, 4.1), V(k * 0.85, 2.9, 4.7), V(k * 0.4, 1.9, 4.8) }, 0.4, o.fang, 0.04)
	end
	local L: Limbs = { Body = b, Head = h }
	for n, q in { FL = { 1, 1.7, 0.7 }, FR = { -1, 1.7, 0.7 }, BL = { 1, -0.2, -1.2 }, BR = { -1, -0.2, -1.2 } } do
		local w = soup()
		for i = 2, 3 do
			local z, k = q[i], q[1]
			local a, j, e = V(k * 1.3, 4.1, z), V(k * 4.3, 7.3 - 0.4 * i, z * 2.1), V(k * 5.5, 3, z * 2.9)
			w:rod(a, j, 0.5, o.c2, 0.42, 7):ball(j, 0.58, o.c, nil, 14):rod(j, e, 0.44, o.c, 0.36, 7):rod(e, V(k * 6.1, 0, z * 3.3), 0.38, o.fang, 0.05, 6)
		end
		L[n] = w
	end
	if o.top then o.top(b, h) end
	return L
end
local function ghost(o: any): Limbs
	local b, h, t = soup(), soup(), soup()
	b:ball(V(0, 6.2, 0), 1, o.c, V(2.9, 3, 2.7), 64, false, nil, 0.03)
	for i = 0, 8 do
		local a = i / 9 * 2 * math.pi
		local d = V(cos(a), 0, sin(a))
		b:rod(V(0, 5.4, 0) + d * 1.9, V(0, 1.8 + 0.5 * (i % 2), -0.3) + d * 2.5, 1.05, if i % 2 == 0 then o.c2 else o.c, 0.08, 6)
	end
	t:path({ V(0, 4.6, -1.2), V(0, 3.2, -2.4), V(0, 2.4, -3.8), V(0, 2.5, -5.2) }, 1.5, o.c2, 0.06)
	h:eyes(1.05, 6.8, 2.4, 1.15, o.eye, o.dark):ball(V(0, 5.1, 2.35), 0.78, INKY, V(1, 1.25, 0.5), 18)
	local L: Limbs = { Body = b, Head = h, Tail = t }
	for n, k in { FL = 1, FR = -1 } do
		local w = soup()
		w:path({ V(k * 2.4, 6, 0.5), V(k * 3.5, 5.2, 1.3), V(k * 3.7, 4.9, 2.2) }, 0.7, o.c, 0.55):ball(V(k * 3.7, 4.9, 2.6), 0.95, o.c2, nil, 20)
		for i = -1, 1 do w:rod(V(k * 3.7 + i * 0.5, 4.9, 3.1), V(k * 3.7 + i * 0.75, 4.5, 4.4), 0.32, o.c2, 0.04, 5) end
		L[n] = w
	end
	if o.top then o.top(b, h) end
	return L
end
local function golem(o: any): Limbs
	local b, h = soup(), soup()
	b:box(V(0, 6, 0), V(5.2, 3.6, 3.3), o.c, nil, 0.5):box(V(0, 4, 0), V(3.6, 1.4, 2.7), o.c2, nil, 0.3):box(V(0, 6.3, 1.55), V(3, 2.2, 0.5), o.c3, nil, 0.25)
	b:gem(V(0, 5.8, 1.7), V(0, 0.2, 1), 1.1, 0.7, o.dot, true)
	for _, k in { 1, -1 } do
		b:box(V(k * 1.7, 7.9, -0.3), V(1.6, 0.9, 2), o.c2, V(0, 0, k * -14), 0.2)
		if o.neon then b:path({ V(k * 2.3, 7.2, 1.7), V(k * 1.7, 6.2, 1.75), V(k * 2.2, 5.4, 1.72), V(k * 1.8, 4.6, 1.5) }, 0.14, o.dot, 0.1, true) end
	end
	h:box(V(0, 8.9, 0.5), V(2.9, 2.2, 2.6), o.c, nil, 0.4):box(V(0, 7.95, 1.1), V(2.5, 0.8, 2), o.c2, nil, 0.2)
	h:eyes(0.72, 9.1, 1.85, 0.85, o.eye, o.dark)
	local L: Limbs = { Body = b, Head = h }
	for n, k in { FL = 1, FR = -1 } do
		local w = soup()
		w:ball(V(k * 3.4, 7.1, 0), 1.45, o.c2, nil, 26, false, nil, 0.08):rod(V(k * 3.6, 6.8, 0), V(k * 4.1, 4.4, 0.3), 0.95, o.c, 0.85, 7):box(V(k * 4.2, 3, 0.5), V(2.3, 2.7, 2.5), o.c2, V(0, 0, k * 4), 0.45)
		for i = -1, 1 do w:box(V(k * 4.2 + i * 0.72, 1.75, 1.2), V(0.62, 0.9, 1.1), o.c, nil, 0.15) end
		w:ring(V(k * 4.1, 4.5, 0.3), 1.05, 0.2, o.dot, 9, nil, o.neon)
		L[n] = w
	end
	for n, k in { BL = 1, BR = -1 } do
		L[n] = soup():rod(V(k * 1.3, 3.8, 0), V(k * 1.4, 1.4, 0), 0.95, o.c, 1.05, 7):box(V(k * 1.45, 0.75, 0.3), V(2.1, 1.5, 2.9), o.c2, nil, 0.35)
	end
	if o.top then o.top(b, h, L) end
	return L
end
local function shroom(o: any): Limbs
	local b, h = soup(), soup()
	b:ball(V(0, 3.2, 0), 1, o.c3, V(2.2, 2.9, 2.1), 48, false, nil, 0.03)
	b:eyes(0.82, 3.9, 1.95, 0.9, o.eye, o.dark):mouth(2.6, 2.1, 1.7)
	b:ring(V(0, 5.1, 0), 2, 0.4, o.c3, 12)
	h:ball(V(0, 5.6, 0), 1, o.c, V(4.7, 3.9, 4.6), 84, false, 5.5, 0.05):ball(V(0, 5.5, 0), 1, o.c2, V(3.7, 0.5, 3.6), 30)
	for i, q in { { 0, 90 }, { 20, 42 }, { 92, 48 }, { 160, 40 }, { 232, 46 }, { 300, 40 }, { 55, 14 }, { 130, 16 }, { 200, 14 }, { 268, 16 }, { 335, 14 } } do
		local a, e = rad(q[1]), rad(q[2])
		local d = V(cos(a) * cos(e), sin(e), sin(a) * cos(e))
		h:ball(V(0, 5.6, 0) + d * V(4.6, 3.8, 4.5), if i == 1 then 1 else 0.72, o.dot, V(1, 0.6, 1), 16, o.neon)
	end
	local L: Limbs = { Body = b, Head = h }
	for n, k in { FL = 1, FR = -1 } do L[n] = soup():path({ V(k * 1.9, 3.4, 0.4), V(k * 3, 2.7, 0.9), V(k * 3.3, 2.2, 1.7) }, 0.5, o.c3, 0.45):ball(V(k * 3.35, 2.1, 1.9), 0.75, o.c2, nil, 18) end
	for n, k in { BL = 1, BR = -1 } do L[n] = soup():rod(V(k * 0.9, 1.6, 0), V(k * 1.05, 0.6, 0.1), 0.6, o.c3, 0.6, 7):ball(V(k * 1.1, 0.55, 0.5), 0.95, o.c2, V(0.95, 0.6, 1.45), 20, false, 0.05) end
	if o.top then o.top(b, h) end
	return L
end
local J: { [any]: { [string]: { number } } } = {
	[slime] = { Head = { 0, 3.6, 1.5 } },
	[bird] = { Head = { 0, 6.6, 1.2 }, Tail = { 0, 4.9, -2.5 }, WL = { 2, 5.7, 0 }, WR = { -2, 5.7, 0 }, BL = { 1.15, 2.9, 0 }, BR = { -1.15, 2.9, 0 } },
	[spider] = { Head = { 0, 4, 1.8 }, FL = { 1.3, 4.1, 1.2 }, FR = { -1.3, 4.1, 1.2 }, BL = { 1.3, 4.1, -0.7 }, BR = { -1.3, 4.1, -0.7 } },
	[ghost] = { Head = { 0, 6, 0.8 }, Tail = { 0, 4.4, -1 }, FL = { 2.3, 6, 0.4 }, FR = { -2.3, 6, 0.4 } },
	[golem] = { Head = { 0, 7.7, 0.2 }, FL = { 3.1, 7.1, 0 }, FR = { -3.1, 7.1, 0 }, BL = { 1.3, 3.7, 0 }, BR = { -1.3, 3.7, 0 } },
	[shroom] = { Head = { 0, 5, 0 }, FL = { 1.9, 3.4, 0.4 }, FR = { -1.9, 3.4, 0.4 }, BL = { 0.9, 1.7, 0 }, BR = { -0.9, 1.7, 0 } },
}

-- ---------- what they wear ----------
local function noodles(b: any, y: number)
	for i = 0, 8 do
		local a, P = i / 9 * 2 * math.pi, {}
		for k = 0, 5 do local w = a + k * 0.32; P[k + 1] = V(cos(w) * (0.7 + 0.62 * k), y + 0.5 - 0.09 * k * k + 0.2 * sin(k * 2 + i), sin(w) * (0.7 + 0.58 * k)) end
		b:path(P, 0.3, "#ffd35a")
	end
end
local function flame(s: any, at: Vector3, k: number, a: string, c: string) for i = 0, 4 do local w = i / 5 * 6.283; s:gem(at + V(cos(w), 0, sin(w)) * 0.8 * k, V(cos(w) * 0.35, 1, sin(w) * 0.35 - 0.2), (2 + 0.7 * (i % 2)) * k, 0.62 * k, if i % 2 == 0 then a else c, true) end end
local function crystals(s: any, col: string, neon: boolean?) for _, q in { { 0, 8, -1.2, 2.6 }, { 1.6, 7.7, -1, 2 }, { -1.6, 7.7, -1, 2.1 } } do s:gem(V(q[1], q[2], q[3]), V(q[1] * 0.3, 1, -0.3), q[4], 0.6, col, neon) end end
local function halo(s: any, y: number, z: number) s:ring(V(0, y, z), 1.7, 0.2, "#ffe27a", 14, nil, true) end
local BLACK, GOLD, BONE = "#1c1838", "#d9981c", "#f3e6c4"
-- body, colours
S.LIST = {
	ShroomStud = { shroom, { c = "#d8342c", c2 = "#a8231f", c3 = "#ffe9c8", dot = "#ffffff", eye = "#7dff5a", dark = "#7a1a16" } },
	SlimeMeatball = { slime, { c = "#8a3f22", c2 = "#c9341f", dot = "#6a2c16", eye = "#ffd35a", dark = "#4a1d0e", top = function(b: any) noodles(b, 7); b:ball(V(0, 7.9, 0), 0.9, "#3fae3a", V(1.4, 0.35, 0.8), 14) end } },
	GhostArcade = { ghost, { c = "#c02bff", c2 = "#8a1fd0", eye = "#4fe3ff", dark = "#4a0f7a", top = function(b: any, h: any) b:box(V(0, 9.4, -0.2), V(3, 1, 2.2), BLACK, nil, 0.2):rod(V(0, 9.8, -0.2), V(0.4, 11.2, -0.2), 0.2, "#c9ced8"):ball(V(0.45, 11.5, -0.2), 0.62, "#ff2a4a", nil, 18, true); h:box(V(0, 9.4, 0.95), V(2.2, 0.55, 0.2), "#4fe3ff", nil, 0.05, true) end } },
	GolemMagma = { golem, { c = "#4a2f38", c2 = "#35202a", c3 = "#5e3b42", dot = "#ff6a14", eye = "#ffd21a", dark = "#26151c", neon = true, top = function(_: any, h: any) flame(h, V(0, 9.8, 0.2), 0.9, "#ff6a14", "#ffb01a") end } },
	SlimeBurger = { slime, { c = "#e0a050", c2 = "#4fae3a", dot = "#fff0c8", eye = "#ff4a3a", dark = "#8a5a1e", top = function(b: any) b:ring(V(0, 2.2, 0), 3.9, 0.6, "#6a2c16", 18); b:ring(V(0, 3, 0), 4, 0.28, "#ffd23a", 18); for i = 0, 12 do local a = i * 2.4; b:ball(V(cos(a) * i * 0.2, 7.15 - 0.018 * i * i, sin(a) * i * 0.2), 0.2, "#fff6dc", V(1, 0.6, 1.6), 8) end end } },
	SpiderMeteor = { spider, { c = "#5a4c60", c2 = "#4a3f52", dot = "#ff8a2a", eye = "#ff8a2a", dark = "#2c2430", fang = "#8a7466", neon = true } },
	GhostDisco = { ghost, { c = "#ff4fc4", c2 = "#d02a9a", eye = "#4fe3ff", dark = "#8a1f7a", top = function(b: any) b:ball(V(0, 10, 0), 1.5, "#c9ced8", nil, 60, false, nil, 0.3); b:rod(V(0, 11.3, 0), V(0, 12, 0), 0.2, "#8a90a6"); for i = 0, 5 do local a = i / 6 * 6.283; b:ball(V(cos(a) * 1.5, 10, sin(a) * 1.5), 0.26, if i % 2 == 0 then "#4fe3ff" else "#ffe12e", nil, 8, true) end end } },
	GolemVoid = { golem, { c = "#3a2090", c2 = "#2a1666", c3 = "#5a38c0", dot = "#c07aff", eye = "#ff4fe0", dark = "#170b3a", neon = true, top = function(b: any) crystals(b, "#a45cff") end } },
	GolemSnow = { golem, { c = "#eef5fc", c2 = "#c4d8ea", c3 = "#ffffff", dot = "#4fa8e8", eye = "#2f9aff", dark = "#86a4c4", top = function(_: any, h: any) h:box(V(0, 10.2, 0.4), V(3.5, 0.4, 3.2), BLACK, nil, 0.1):box(V(0, 11.2, 0.3), V(2.3, 1.9, 2.1), BLACK, nil, 0.2):box(V(0, 10.7, 0.3), V(2.4, 0.45, 2.2), "#e23b5a", nil, 0.05); h:rod(V(0, 8.5, 1.8), V(0, 8.35, 3.7), 0.34, "#ff8a2a", 0.03, 6) end } },
	SpiderIce = { spider, { c = "#5aa8e8", c2 = "#2a5f9a", dot = "#bfeaff", eye = "#ffffff", dark = "#1f4a7a", fang = "#d8f4ff", gems = true } },
	SlimeGift = { slime, { c = "#e23b5a", c2 = "#ffffff", dot = "#ffd23a", eye = "#ffe12e", dark = "#8a1a30", top = function(b: any) b:ring(V(0, 3.6, 0), 3.85, 0.5, "#ffd23a", 18, V(1, 0, 0)):ball(V(0, 7.6, 0), 0.7, "#ffd23a", nil, 14); for _, k in { 1, -1 } do b:ball(V(k * 1.5, 8.3, 0), 1.2, "#ffd23a", V(1.25, 0.75, 0.6), 22):rod(V(k * 0.4, 7.4, 0.4), V(k * 1.7, 6.6, 1.9), 0.4, "#d9a01c", 0.3, 5) end end } },
	BirdAurora = { bird, { c = "#24506a", c2 = "#2f6a86", c3 = "#a8f0e0", dot = "#39ffb0", eye = "#39ffb0", dark = "#12303f", beak = "#ffd23a", neon = true } },
	BirdAsh = { bird, { c = "#3a3438", c2 = "#2c2629", c3 = "#5c5458", dot = "#ff5a1f", eye = "#ff5a1f", dark = "#1a1618", beak = "#8a8088", neon = true } },
	SpiderBone = { spider, { c = "#e8dcc0", c2 = "#c9b896", dot = "#5a3a3a", eye = "#ff3b2a", dark = "#8a7a5a", fang = "#fffbe8", top = function(b: any) for i = 0, 3 do local P = {}; for k = 0, 6 do local a = rad(-75 + k * 25); P[k + 1] = V(sin(a) * 3.05, 4.9 + cos(a) * 2.75, -1 - i * 1.05) end; b:path(P, 0.26, "#fffbe8") end end } },
	GolemAnvil = { golem, { c = "#565e70", c2 = "#3a4150", c3 = "#747d90", dot = "#ffb03a", eye = "#ffd21a", dark = "#2b303c", neon = true, top = function(_: any, h: any) h:hull({ V(-2.6, 10.1, -0.6), V(2.6, 10.1, -0.6), V(-2.6, 10.1, 1.6), V(2.6, 10.1, 1.6), V(-3.2, 11.3, -0.7), V(2.6, 11.3, -0.7), V(-3.2, 11.3, 1.7), V(2.6, 11.3, 1.7), V(4.4, 11.1, 0.5) }, "#2b303c") end } },
	GhostFire = { ghost, { c = "#c2281e", c2 = "#ff7a2a", eye = "#ffe12e", dark = "#5a0f12", top = function(b: any) flame(b, V(0, 8.6, -0.2), 1.25, "#ff5a14", "#ffb01a") end } },
	SlimeCloud = { slime, { c = "#f4f8ff", c2 = "#d8e4f8", dot = "#8fc4ff", eye = "#5ab8ff", dark = "#8a90b8", top = function(b: any) for i = 0, 7 do local a = i / 8 * 6.283; b:ball(V(cos(a) * 2, 6.2, sin(a) * 2 - 0.3), 1.35, "#ffffff", nil, 18) end; b:ball(V(0, 7.2, -0.2), 1.7, "#ffffff", nil, 22); halo(b, 10, 0) end } },
	ShroomHarp = { shroom, { c = "#8fe8a0", c2 = "#4f9a4a", c3 = "#fff4dc", dot = "#ff7fc0", eye = "#ff7fc0", dark = "#3a7a3a", top = function(_: any, h: any) for i = 0, 5 do local a = i / 6 * 6.283; h:ball(V(cos(a) * 0.95, 10.1, sin(a) * 0.95), 0.75, "#ffffff", V(1, 0.45, 1), 14) end; h:ball(V(0, 10.3, 0), 0.6, "#ffd23a", nil, 14) end } },
	GolemDonut = { golem, { c = "#d99446", c2 = "#b8722c", c3 = "#ffe0b0", dot = "#ff7fc0", eye = "#fff4c0", dark = "#6a3a12", top = function(b: any, h: any) h:ring(V(0, 10.7, 0.4), 1.5, 0.85, "#ff8fcc", 12); for i = 0, 9 do local a = i / 10 * 6.283; h:box(V(cos(a) * 1.5, 11.6, 0.4 + sin(a) * 1.5), V(0.55, 0.2, 0.2), ({ "#ffe12e", "#4fe3ff", "#ffffff" })[i % 3 + 1], V(0, i * 50, 0), 0.05) end; b:box(V(0, 7.7, 0), V(5.4, 0.7, 3.5), "#ff8fcc", nil, 0.3) end } },
	BirdHalo = { bird, { c = "#fffaf0", c2 = "#ffe9a8", c3 = "#ffffff", dot = "#ffd23a", eye = "#ffb01a", dark = "#c99a3a", beak = "#ffb01a", top = function(_: any, h: any) halo(h, 11.6, 0.6) end } },
} :: { [string]: { any } }

-- ---------- into the file format ----------
local function layer(name: string, t: { Vector3 }, c: { Vector3 }?, one: Vector3?): (any, any)
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in t do lo, hi = lo:Min(p), hi:Max(p) end
	local sz = (hi - lo):Max(V(1e-3, 1e-3, 1e-3))
	local at, P, ix = {}, {}, {}
	for i, p in t do
		local q = (p - lo) / sz * 65535
		local x, y, z = math.round(q.X), math.round(q.Y), math.round(q.Z)
		local k = x .. "," .. y .. "," .. z
		if not at[k] then table.insert(P, { x, y, z }); at[k] = #P end
		ix[i] = at[k] - 1
	end
	local pal, no, ci = {}, {}, {}
	local step = 8
	repeat
		pal, no, ci = {}, {}, {}
		for i = 1, #t / 3 do
			local v = if one then one else (c :: { Vector3 })[i]
			local r, g, b = math.clamp(v.X, 0, 1) ^ (1 / 2.2) * 255, math.clamp(v.Y, 0, 1) ^ (1 / 2.2) * 255, math.clamp(v.Z, 0, 1) ^ (1 / 2.2) * 255
			local k = r // step .. "," .. g // step .. "," .. b // step
			if not no[k] then table.insert(pal, { math.round(r), math.round(g), math.round(b) }); no[k] = #pal end
			ci[i] = no[k] - 1
		end
		step *= 1.4
	until #pal <= 255
	local n = #t / 3
	local b = buffer.create(#P * 6 + #pal * 3 + n * 7)
	local o = 0
	for _, p in P do for e = 1, 3 do buffer.writeu16(b, o, p[e]); o += 2 end end
	for _, p in pal do for e = 1, 3 do buffer.writeu8(b, o, p[e]); o += 1 end end
	for _, v in ix do buffer.writeu16(b, o, v); o += 2 end
	for _, v in ci do buffer.writeu8(b, o, v); o += 1 end
	return { n = name, v = #P, t = n, c = #pal, lo = { lo.X, lo.Y, lo.Z }, sz = { sz.X, sz.Y, sz.Z } }, b
end
function S.make(name: string): string
	local q = S.LIST[name]
	local limbs, head, blobs, size = q[1](q[2]), {}, {}, 0
	for limb, s in limbs do
		if #s.t > 0 then local h, b = layer("Body@" .. limb, s.t, s.c); table.insert(head, h); table.insert(blobs, b); size += buffer.len(b) end
		for col, t in s.neon do local h, b = layer("Neon@" .. limb, t, nil, lin(col)); table.insert(head, h); table.insert(blobs, b); size += buffer.len(b) end
	end
	local h = game:GetService("HttpService"):JSONEncode(head)
	local all = buffer.create(4 + #h + size)
	buffer.writeu32(all, 0, #h)
	buffer.writestring(all, 4, h)
	local o = 4 + #h
	for _, b in blobs do buffer.copy(all, o, b); o += buffer.len(b) end
	return buffer.tostring(game:GetService("EncodingService"):Base64Encode(all))
end
function S.joints(name: string): { [string]: { number } } return J[S.LIST[name][1]] end
function S.all(): string
	local props, out = game:GetService("ReplicatedStorage").Assets.Props, {}
	for name in S.LIST do
		local text = S.make(name)
		local v = props:FindFirstChild(name) or Instance.new("StringValue")
		v.Name, v.Value, v.Parent = name, text, props
		table.insert(out, name .. " " .. #text)
		task.wait()
	end
	return table.concat(out, "\n")
end
return S
