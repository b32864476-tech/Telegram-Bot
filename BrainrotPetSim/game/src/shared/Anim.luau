--!strict
-- Procedural animation of a rigged pet. Pure maths: no instances, so the same code runs in the game and in the tests.
-- pose(kind, rows, s) -> { [limb] = {rx, ry, rz, px, py, pz} }, root {y, rx, ry, rz, squash}
export type State = {
	t: number, -- seconds
	speed: number, -- 0 standing .. 1 running
	phase: number, -- stride phase, advance it by the travelled distance
	seed: number,
	turn: number?, -- -1..1, how sharply the pet is turning
	joy: number?, -- 0..1 happy jump after a break / a hatch
	attack: number?, -- 0..1 progress of a hit
	beat: { number }?, -- the clocks of tail, wings and fins. Their tempo depends on the speed: t * tempo would leap whenever the speed changes
	daze: number?, -- 0..1 how stunned it is
	look: number?, -- yaw of the head towards something interesting
}
local sin, cos, pi, abs, max, min, exp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp
local M = {}
local function smooth(x: number): number x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function window(x: number, a: number, b: number): number -- eases in at a and out at b
	return smooth((x - a) / 0.12) * (1 - smooth((x - b + 0.12) / 0.12))
end
local function up(x: number): number return if x > 0 then x * x * (1.5 - 0.5 * x) else 0 end -- lifts off softly, without a kink
local function hash(n: number): number return (sin(n * 12.9898) * 43758.5453) % 1 end
local function wobble(t: number, seed: number): number return sin(t * 0.73 + seed) * 0.55 + sin(t * 1.31 + seed * 2.1) * 0.3 + sin(t * 2.17 + seed * 0.7) * 0.15 end
M.fidgets = { "look", "sniff", "shake", "stretch", "scratch", "yawn", "hop", "tail", "look" }
-- which small action plays now, and how far it is (0..1)
function M.fidget(t: number, seed: number): (string, number)
	local period = 4.2
	local x = t / period + hash(seed) * 7
	local k = math.floor(x)
	return M.fidgets[1 + math.floor(hash(k + seed * 3.7) * #M.fidgets)], x - k
end

function M.pose(kind: string, rows: { any }, s: State): ({ [string]: { number } }, { number })
	local P: { [string]: { number } } = {}
	local has: { [string]: any } = {}
	for _, r in rows do
		P[r[1]] = { 0, 0, 0, 0, 0, 0 }
		has[r[1]] = r
	end
	local function add(l: string, rx: number, ry: number?, rz: number?, px: number?, py: number?, pz: number?)
		local p = P[l]
		if p then
			p[1] += rx; p[2] += ry or 0; p[3] += rz or 0; p[4] += px or 0; p[5] += py or 0; p[6] += pz or 0
		end
	end
	local function both(l: string, rx: number, ry: number?, rz: number?) -- mirrored: outwards is outwards on both sides
		add((string.gsub(l, "%*", "L")), rx, -(ry or 0), -(rz or 0))
		add((string.gsub(l, "%*", "R")), rx, ry, rz)
	end
	local t, v, w, seed = s.t, s.speed, s.phase * 2 * pi, s.seed
	local still = 1 - smooth(v * 3)
	local run = smooth((v - 0.45) / 0.4)
	local turn = s.turn or 0
	local R = { 0, 0, 0, 0, 1 } -- height, pitch, yaw, roll, squash
	-- breathing: chest rises, head follows a moment later
	local br = sin(t * 2.1 + seed)
	local late = sin(t * 2.1 + seed - 0.6)
	R[1] += 0.03 * (br + 1) * 0.5 * still
	R[5] += 0.012 * br * still
	add("H", 0.035 * late * still, 0, 0)
	add("J", -0.03 - 0.03 * max(0, late) - 0.14 * run)
	-- head: slow curious look, counter-turns against the body
	add("H", 0.05 * wobble(t * 1.3, seed + 4) * still, 0.32 * wobble(t * 0.8, seed) * still + 0.35 * turn + (s.look or 0), 0.05 * wobble(t, seed + 9) * still)
	-- tail: root leads, tip drags behind
	local tw = 2.4 + 4.5 * v
	local ta = 0.24 + 0.1 * v
	local beat = s.beat
	local wag = if beat then beat[1] else t * tw
	add("T", 0.07 * sin(t * 1.7 + seed) + 0.18 * run, ta * sin(wag + seed) - 0.4 * turn, 0)
	add("T2", 0.09 * sin(t * 1.7 + seed - 0.9), ta * 1.3 * sin(wag + seed - 0.95) - 0.4 * turn, 0)
	-- object on the back or head: a loose spring
	add("O", 0.02 * late, 0, 0.022 * sin(t * 1.9 + seed), 0, 0.012 * late, 0)
	local gait = v > 0.02 and min(1, v * 2.2) or 0

	if kind == "walk" then
		-- four legs: trot (diagonal pairs) that blends into a gallop (front and hind pairs with a spine wave)
		local amp = (0.42 + 0.3 * v) * gait
		local legs = { FL = { 0, 0 }, FR = { pi, 0.55 }, BL = { pi, pi + 0.35 }, BR = { 0, pi + 0.95 } }
		for l, o in legs do
			local p = w + o[1] + (o[2] - o[1]) * run
			local swing = up(cos(p))
			local hind = string.sub(l, 1, 1) == "B"
			add(l, amp * sin(p) + (hind and 0.06 or 0.1) * swing * gait)
			add(l .. "2", -(hind and 0.75 or 0.95) * swing * gait * (0.6 + 0.5 * v) + (hind and 0.12 or 0.05) * up(-sin(p)) * gait)
		end
		local bob = (1 - run) * abs(sin(w)) * 0.09 + run * max(0, sin(w + 0.7)) * 0.34
		R[1] += bob * gait
		R[2] += (0.13 * sin(w + 2.0) * run + 0.018 * sin(2 * w) * (1 - run)) * gait
		R[4] += (0.035 * sin(w) * (1 - run)) * gait - 0.12 * turn * v
		add("H", (-0.09 * sin(w + 1.5) * run + 0.05 * sin(2 * w + 0.6) * (1 - run)) * gait - 0.06 * gait)
		add("T", 0.25 * sin(w + 0.3) * run)
		add("T2", 0.3 * sin(w - 0.6) * run)
		add("O", -0.09 * sin(w + 1.2) * gait * (0.4 + run), 0, 0.03 * sin(w) * gait)
		both("A*", 0, 0.16 * sin(t * 1.4 + seed) + 0.25 * gait * abs(sin(w)), 0) -- elephant ears
		add("N", 0.12 * sin(t * 1.3 + seed) + 0.1 * sin(w) * gait, 0.12 * sin(t * 0.9 + seed), 0)
		add("N2", 0.2 * sin(t * 1.3 + seed - 0.8) + 0.16 * sin(w - 0.7) * gait, 0.16 * sin(t * 0.9 + seed - 0.6), 0)
		both("W*", 0, 0.1 * sin(t * 2 + seed), 0.12 * sin(t * 2.2 + seed) + 0.35 * sin(w) * run)
		both("W*2", 0, 0.25, 0.1 * sin(t * 2.2 + seed - 0.7) + 0.4 * sin(w - 0.8) * run)
		-- weight shift while standing
		R[4] += 0.02 * wobble(t * 0.7, seed + 2) * still
	elseif kind == "walk2" or kind == "waddle" then
		local wad = kind == "waddle" and 1 or 0
		local amp = (0.5 + 0.35 * v) * gait * (1 - 0.35 * wad)
		for i, l in { "L", "R" } do
			local p = w + (i - 1) * pi
			local swing = up(cos(p))
			add("G" .. l, amp * sin(p) + 0.18 * swing * gait)
			add("G" .. l .. "2", -(0.75 + 0.45 * run) * swing * gait * (1 - 0.5 * wad) - 0.05 * gait)
			-- arms swing against the legs, elbows bent more when running
			add("A" .. l, -amp * 0.85 * sin(p) * (1 - 0.6 * wad), 0, 0)
			add("A" .. l .. "2", 0.12 * gait + 0.55 * run + 0.25 * up(-sin(p)) * gait)
			add("W" .. l, 0, 0, 0)
		end
		both("A*", 0.03 * sin(t * 2.1 + seed - 0.8), 0, 0.04 + 0.03 * br + 0.1 * run + (0.35 + 0.25 * sin(2 * w)) * wad * gait)
		both("A*2", 0.05 * sin(t * 2.1 + seed - 1.4) + 0.08)
		both("W*", 0, 0, 0.03 * br + (0.3 + 0.3 * sin(2 * w)) * run)
		both("W*2", 0, 0, 0.25 * sin(2 * w - 0.6) * run)
		R[1] += abs(sin(w)) * (0.08 + 0.16 * run) * gait
		R[2] -= (0.05 + 0.16 * run) * gait * (1 - wad) -- lean into the run
		R[3] += 0.09 * sin(w) * gait
		R[4] += (0.04 + 0.16 * wad) * sin(w) * gait - 0.1 * turn * v
		add("H", (0.05 + 0.12 * run) * gait * (1 - wad) + 0.045 * sin(2 * w + 0.6) * gait, -0.08 * sin(w) * gait, -(0.03 + 0.12 * wad) * sin(w) * gait)
		add("O", 0.05 * sin(2 * w - 0.7) * gait, 0, -0.06 * sin(w - 0.5) * gait)
		R[4] += 0.025 * wobble(t * 0.6, seed + 2) * still
	elseif kind == "hop" or kind == "hop2" then
		-- crouch -> take-off stretch -> hang -> soft landing with squash
		local x = s.phase % 1
		local air = x > 0.22 and x < 0.86 and sin((x - 0.22) / 0.64 * pi) or 0
		local crouch = (smooth(x / 0.16) * (1 - smooth((x - 0.16) / 0.1))) + smooth((x - 0.84) / 0.06) * (1 - smooth((x - 0.9) / 0.1)) * 0.9
		local rise = window(x, 0.18, 0.5)
		R[1] += (air * (0.75 + 0.55 * v)) * gait
		R[5] += (0.13 * rise - 0.2 * crouch) * gait * (kind == "hop" and 1 or 0.45)
		R[2] += (0.16 * cos((x - 0.22) / 0.64 * pi) * (air > 0 and 1 or 0)) * gait
		add("H", (-0.12 * crouch + 0.1 * rise) * gait)
		both("A*", (0.5 * rise - 0.35 * crouch) * gait, 0, (0.75 * air + 0.05) * gait + 0.05 * br)
		both("A*2", 0.35 * air * gait + 0.05 * late)
		-- jumping legs unfold, trail in the air and reach for the ground
		local push, reach = window(x, 0.16, 0.52), window(x, 0.6, 0.95)
		both("G*", (-0.95 * push + 0.55 * reach + 0.12 * crouch) * gait)
		both("G*2", (0.85 * push - 0.35 * reach - 0.2 * crouch) * gait)
		add("O", (0.14 * crouch - 0.12 * rise) * gait, 0, 0, 0, (0.08 * air) * gait)
		add("T", (0.4 * air) * gait)
		R[4] += 0.03 * wobble(t * 0.8, seed) * still
	elseif kind == "fly" then
		local f = (if beat then beat[2] else t * (8 + 3 * v)) + seed
		local down = sin(f) + 0.25 * sin(2 * f)
		both("W*", 0.12 * cos(f), 0.12 * cos(f), 0.12 + 0.62 * down) -- strong downstroke, folding upstroke
		both("W*2", 0, 0.1, 0.5 * sin(f - 1.0) + 0.1)
		R[1] += 0.55 + 0.16 * sin(t * 2.2 + seed) - 0.07 * down
		R[2] -= 0.22 * v + 0.03 * sin(t * 2.2 + seed + 1)
		R[4] += -0.3 * turn * v + 0.05 * sin(t * 1.3 + seed)
		add("H", 0.18 * v + 0.04 * sin(f - 0.8))
		both("G*", -0.35 - 0.5 * v + 0.08 * sin(t * 2.2 + seed), 0, 0.05)
		both("G*2", -0.35 - 0.25 * v + 0.12 * sin(t * 2.2 + seed - 0.8))
		for i = 1, 4 do both("Q" .. i .. "*", -0.25 * v + 0.12 * sin(t * 2.4 + seed + i), 0, 0.05) end
		add("T", 0.12 * sin(f - 1.2) - 0.1 * v)
		add("O", -0.12 * v, 0, 0.05 * sin(t * 2.2 + seed - 1))
	elseif kind == "swim" then
		local f = (if beat then beat[3] else t * (2.4 + 5 * v)) + seed
		R[1] += 0.7 + 0.18 * sin(t * 1.6 + seed)
		R[2] += 0.05 * cos(t * 1.6 + seed)
		R[3] += (0.05 + 0.06 * v) * sin(f + 1.2)
		R[4] += -0.3 * turn * v + 0.05 * sin(f)
		add("T", 0, (0.22 + 0.16 * v) * sin(f))
		add("T2", 0, (0.34 + 0.22 * v) * sin(f - 0.9))
		both("A*", 0.1 * cos(t * 2 + seed), 0.18 * sin(t * 2 + seed), 0.22 * sin(t * 2 + seed) - 0.15 * v)
		add("O", 0, 0, 0.05 * sin(f - 1.2))
	elseif kind == "crawl" then
		for i = 1, 4 do
			for k, l in { "L", "R" } do
				local n = "Q" .. i .. l
				if P[n] then
					local p = w * 1.5 + (i + k) % 2 * pi + i * 0.35
					local lift = up(cos(p)) * gait
					local sd = k == 1 and -1 or 1
					local rest = 0.05 * sin(t * 1.6 + seed + i * 1.3 + k) -- resting legs never freeze completely
					add(n, 0, sd * 0.38 * sin(p) * gait * 1 + 0.03 * rest, sd * (0.3 * lift + rest * 0.7))
					add(n .. "2", 0, 0, sd * (-0.34 * lift + rest * 1.4))
				end
			end
		end
		R[1] += (0.05 * abs(sin(w * 1.5)) + 0.02) * gait + 0.04 * (br + 1) * 0.5 * still
		R[4] += 0.03 * sin(w * 1.5) * gait
		both("A*", 0.1 * sin(t * 1.5 + seed) + 0.12 * gait, 0.1 * sin(t * 1.1 + seed), 0.06 * br)
		both("A*2", 0.16 * sin(t * 1.5 + seed - 0.7), 0.14 * sin(t * 1.1 + seed - 0.6), 0)
		if not has.J then add("T", 0.1 * sin(t * 1.4 + seed)) end
	elseif kind == "slither" then
		R[3] += 0.16 * sin(w) * gait
		R[4] += 0.05 * sin(w + 1) * gait + 0.03 * sin(t * 1.2 + seed)
		R[2] -= 0.08 * v
		add("H", 0.08 * sin(t * 1.4 + seed) + 0.1 * v, -0.2 * sin(w) * gait + 0.12 * sin(t * 1.1 + seed), 0.06 * sin(t * 1.4 + seed + 1))
	elseif kind == "ride" then
		add("VF", -s.phase * 2 * pi * 1.4)
		add("VB", -s.phase * 2 * pi * 1.4)
		R[1] += 0.02 * abs(sin(t * 17)) * (0.35 + v)
		R[2] += 0.07 * run
		R[3] += 0
		R[4] += -0.38 * turn * v + 0.02 * sin(t * 1.4 + seed)
		add("H", -0.1 * v + 0.04 * sin(t * 2.2), 0, 0.2 * turn)
	end

	-- small actions while standing: every few seconds the pet does something of its own
	local daze = s.daze or 0
	still *= (1 - daze) * (if s.attack then 0 else 1)
	if still > 0.01 then
		local name, x = M.fidget(t, seed)
		local k = window(x, 0.1, 0.75) * still
		local legsKind = kind == "walk" or kind == "walk2"
		if name == "look" then
			local a = smooth((x - 0.1) / 0.12) * 0.75 - smooth((x - 0.36) / 0.14) * 1.5 + smooth((x - 0.62) / 0.14) * 0.75
			add("H", 0.06 * k, a * still, -0.12 * a * still)
			add("T", 0, 0.2 * sin(t * 9) * k)
		elseif name == "sniff" then
			add("H", (-0.42 + 0.07 * sin(t * 11)) * k, 0.12 * sin(t * 2.6) * k)
			add("J", -0.05 * abs(sin(t * 11)) * k)
			R[2] -= 0.05 * k * (legsKind and 1 or 0)
		elseif name == "shake" then
			local q = window(x, 0.12, 0.5) * still
			add("H", 0, 0.26 * sin(t * 13) * q, 0.2 * sin(t * 13 + 0.6) * q)
			R[4] += 0.07 * sin(t * 13 - 0.6) * q
			add("T", 0, 0.45 * sin(t * 13 - 1.4) * q); add("T2", 0, 0.5 * sin(t * 13 - 2.2) * q)
			both("A*", 0, 0, 0.14 * q); add("O", 0, 0, 0.08 * sin(t * 13 - 1) * q)
		elseif name == "stretch" then
			if kind == "walk" and P.FL then -- front goes down, hips up
				R[2] -= 0.2 * k; R[1] -= 0.04 * k
				both("F*", 0.62 * k); both("F*2", 0.1 * k); both("B*", 0.2 * k); add("H", 0.34 * k); add("T", 0.4 * k)
			else
				both("A*", 0.5 * k, 0, 1.25 * k); both("A*2", 0.25 * k); add("H", 0.22 * k); R[5] += 0.05 * k
				both("W*", 0, 0, 0.7 * k + 0.15 * sin(t * 12) * k); both("W*2", 0, 0, 0.35 * k)
			end
		elseif name == "scratch" then
			if P.BR and kind == "walk" then
				R[4] -= 0.1 * k
				add("BR", 0.75 * k); add("BR2", (-0.9 + 0.35 * sin(t * 13)) * k); add("H", 0.05 * k, -0.35 * k, -0.3 * k)
			elseif P.AR and P.AR2 then
				add("AR", 1.5 * k, 0, 0.75 * k); add("AR2", (1.2 + 0.25 * sin(t * 13)) * k, 0, -0.5 * k); add("H", 0, 0, -0.2 * k)
			else
				add("H", 0, 0.2 * k, 0.28 * k)
			end
		elseif name == "yawn" then
			add("J", -0.62 * k); add("H", 0.3 * k, 0, 0); R[5] += 0.03 * k; both("A*", 0, 0, 0.12 * k)
		elseif name == "hop" then
			for _, at in { 0.2, 0.42 } do
				local y = (x - at) / 0.18
				if y > 0 and y < 1 then
					local a = sin(y * pi) * still
					R[1] += 0.42 * a; R[5] += 0.07 * a
					both("F*", 0.35 * a); both("F*2", -0.6 * a); both("B*", -0.3 * a); both("B*2", -0.2 * a)
					both("G*", 0.25 * a); both("G*2", -0.5 * a); both("A*", 0, 0, 0.8 * a); both("W*", 0, 0, 0.6 * a); add("H", 0.12 * a)
				elseif y > -0.35 and y <= 0 or y >= 1 and y < 1.35 then
					local c = (y <= 0 and sin((y + 0.35) / 0.35 * pi) or sin((y - 1) / 0.35 * pi)) * still
					R[5] -= 0.09 * c
				end
			end
		elseif name == "tail" then
			add("T", 0.25 * k, 0.55 * sin(t * 11) * k); add("T2", 0, 0.6 * sin(t * 11 - 0.9) * k); add("H", 0.12 * k, 0, 0.16 * k)
			R[3] += 0.05 * sin(t * 11) * k; both("W*", 0, 0, 0.3 * abs(sin(t * 8)) * k)
		end
	end
	local a = s.attack or 0
	if a > 0 then -- wind up, strike, recover
		local back, hit = window(a, 0, 0.4), smooth((a - 0.32) / 0.12) * (1 - smooth((a - 0.5) / 0.5))
		R[2] += 0.2 * back - 0.34 * hit; R[1] += 0.12 * back
		add("H", 0.24 * back - 0.3 * hit); add("J", -0.5 * hit)
		both("A*", 1.3 * back + 0.5 * hit); both("A*2", 0.5 * back - 0.2 * hit); both("F*", 0.7 * back - 0.2 * hit); both("F*2", -0.6 * back)
		add("T2", 0.5 * back - 0.8 * hit)
	end
	local joy = s.joy or 0 -- the way through the cheer: swells and fades, never cut off
	joy = smooth(joy / 0.18) * (1 - smooth((joy - 0.62) / 0.38))
	if joy > 0 then
		local y = abs(sin(t * 6.2)) * joy
		R[1] += 0.7 * y; R[3] += 0.35 * sin(t * 3.1) * joy; R[5] += (y - 0.45) * 0.14 * joy
		both("A*", 0.6 * joy, 0, (1.3 + 0.3 * sin(t * 12)) * joy); both("W*", 0, 0, 0.6 * sin(t * 14) * joy); add("H", 0.2 * joy, 0, 0.16 * sin(t * 6.2) * joy); add("J", -0.35 * joy)
		add("T", 0, 0.5 * sin(t * 13) * joy); both("F*", 0.3 * y); both("F*2", -0.5 * y); both("B*", -0.25 * y); both("G*2", -0.4 * y)
	end
	if daze > 0 then -- stunned: the whole body circles slowly over the feet, the heavy head follows later, everything hangs
		local q = t * 2.5 + seed
		local up = if kind == "fly" or kind == "swim" then 1 else 0
		R[1] -= (0.05 + 0.3 * up) * daze; R[5] -= 0.03 * daze
		R[2] += (0.07 * cos(q) - 0.05) * daze; R[4] += 0.11 * sin(q) * daze
		add("H", (-0.2 + 0.15 * cos(q - 0.8)) * daze, 0.24 * sin(q - 0.8) * daze, 0.26 * sin(q - 0.6) * daze)
		add("J", -0.24 * daze); add("T", -0.3 * daze, 0.2 * sin(q - 1.2) * daze); add("T2", -0.2 * daze)
		add("O", 0.06 * cos(q - 1) * daze, 0, 0.07 * sin(q - 1) * daze); add("N", -0.12 * daze); both("A*", 0.1 * cos(q - 1) * daze, 0, 0.1 * daze)
		both("F*", 0.08 * daze, 0, 0.05 * daze); both("B*", -0.05 * daze, 0, 0.05 * daze); both("G*", 0, 0, 0.06 * daze)
		both("W*", 0, 0, -0.25 * daze)
	end
	return P, R
end
-- incubating egg: slow sway, sometimes it knocks from the inside. -> height, rx, rz, squash
function M.egg(t: number, seed: number): (number, number, number, number)
	local x = (t / 3.4 + hash(seed)) % 1
	local k = exp(-((x - 0.55) / 0.11) ^ 2)
	local q = sin(t * 27) * k
	return 0.18 * sin(t * 1.7 + seed) + 0.25 * k * abs(sin(t * 13.5)), 0.05 * sin(t * 1.3 + seed) + 0.1 * q, 0.05 * cos(t * 1.1 + seed) + 0.17 * q, 1 + 0.02 * sin(t * 1.7 + seed) - 0.05 * k * abs(sin(t * 13.5))
end
return M
