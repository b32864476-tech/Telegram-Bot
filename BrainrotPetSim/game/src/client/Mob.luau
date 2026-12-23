--!strict
-- Living enemies: they breathe and look around, turn to the attackers and fight back, every kind in its own way (ACTS),
-- and every kind has its own end (DIE). Pieces, joints and names come from gen/foes.py and gen/props.py (pig).
local Fx, World = require(script.Parent.Fx), require(script.Parent.World)
local M = {}
M.foe = nil :: ((any, number) -> any)? -- a pet that is attacking this breakable
M.struck = nil :: ((any) -> ())? -- a blow against a player lands, see Roam
M.eyes = nil :: ((any) -> Vector3?)? -- the player a boss looks at, see BossActs
local sin, abs, clamp, A = math.sin, math.abs, math.clamp, CFrame.Angles
local function bump(x: number, a: number, b: number, c: number): number -- 0 at a, 1 at b, 0 at c, soft
	return if x <= a or x >= c then 0 elseif x < b then Fx.smooth((x - a) / (b - a)) else 1 - Fx.smooth((x - b) / (c - b))
end
local function dust(at: Vector3, n: number) Fx.burst(at, Color3.fromRGB(214, 200, 170), n, 13, 2.2, true) end
-- a flat ring that runs over the ground
function M.ring(at: Vector3, color: Color3, size: number)
	local p = Instance.new("Part")
	p.Shape, p.Material, p.Color, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Enum.PartType.Cylinder, Enum.Material.Neon, color, true, false, false, false, false
	p.Size, p.CFrame, p.Transparency = Vector3.new(0.16, 2, 2), CFrame.new(at) * A(0, 0, math.pi / 2), 0.35
	p.Parent = workspace.CurrentCamera
	Fx.tween(p, 0.42, { Size = Vector3.new(0.16, size, size), Transparency = 1 }, Enum.EasingStyle.Quart)
	game:GetService("Debris"):AddItem(p, 0.5)
end
function M.hit(b: any, crit: boolean)
	b.hurt, b.fight = if crit then 1.5 else 1, os.clock()
end

-- one blow: function(x 0..1, c = pose of the body, t) and the moment it lands
type Act = { hit: number, long: number, f: (number, any, number) -> (), ring: boolean? }
local ACTS: { [string]: Act } = {}
ACTS.Ram = { hit = 0.44, long = 1.35, f = function(x: number, c: any, _t: number)
	local back, hit = bump(x, 0, 0.3, 0.44), bump(x, 0.32, 0.46, 0.85)
	c.z += -1.1 * back + 3.1 * hit
	c.nod += -0.16 * back + 0.13 * hit
	c.hx += 0.3 * back - 0.5 * hit
	c.fl -= 0.5 * back - 0.7 * hit; c.fr -= 0.5 * back - 0.4 * hit; c.bl += 0.4 * back - 0.7 * hit; c.br += 0.4 * back - 0.5 * hit
end }
ACTS.Stomp = { hit = 0.52, long = 1.35, ring = true, f = function(x: number, c: any, t: number)
	local up = bump(x, 0.05, 0.36, 0.52)
	c.nod -= 0.62 * up; c.y += 1.7 * up
	c.hx += 0.25 * up
	c.fl -= (0.9 + 0.5 * sin(t * 22)) * up; c.fr -= (0.9 - 0.5 * sin(t * 22)) * up; c.bl += 0.55 * up; c.br += 0.55 * up
	c.y -= 0.28 * bump(x, 0.5, 0.56, 0.72)
	c.wing += 1.1 * up - 0.9 * bump(x, 0.42, 0.54, 0.9)
end }
ACTS.Kick = { hit = 0.45, long = 1.35, f = function(x: number, c: any, _t: number)
	c.turn = math.pi * bump(x, 0, 0.3, 0.95)
	local kick = bump(x, 0.34, 0.46, 0.66)
	c.nod += 0.5 * kick; c.y += 1.3 * kick
	c.bl += 1.35 * kick; c.br += 1.2 * kick; c.fl -= 0.45 * kick; c.fr -= 0.45 * kick
	c.hx -= 0.3 * kick
end }
-- a bull digs with its hoof, storms forward with lowered horns and throws the head up
ACTS.Charge = { hit = 0.56, long = 1.7, f = function(x: number, c: any, t: number)
	local dig, run, toss = bump(x, 0, 0.16, 0.36), bump(x, 0.34, 0.56, 0.95), bump(x, 0.5, 0.62, 0.9)
	c.hx += 0.55 * dig + 0.62 * bump(x, 0.2, 0.45, 0.58) - 0.85 * toss
	c.fr -= (0.5 + 0.55 * sin(t * 19)) * dig
	c.z += -1.4 * dig + 4.6 * run
	local gait = sin(t * 34) * run * 0.75
	c.fl += gait; c.br += gait; c.fr -= gait; c.bl -= gait
	c.y += abs(sin(t * 34)) * 0.35 * run + 0.6 * toss
	c.nod -= 0.22 * toss
end }
-- up on the hind legs like a tower, then all the weight falls into the horns
ACTS.Butt = { hit = 0.5, long = 1.45, f = function(x: number, c: any, _t: number)
	local up, down = bump(x, 0.02, 0.3, 0.5), bump(x, 0.38, 0.52, 0.88)
	c.nod += -0.85 * up + 0.24 * down; c.y += 2 * up
	c.z += -0.6 * up + 3.2 * down
	c.hx += 0.7 * up + 0.35 * down
	c.fl -= 1.15 * up; c.fr -= 0.8 * up; c.bl += 0.75 * up - 0.35 * down; c.br += 0.75 * up - 0.35 * down
end }
ACTS.Bite = { hit = 0.4, long = 1.05, f = function(x: number, c: any, t: number)
	local back, snap = bump(x, 0, 0.24, 0.4), bump(x, 0.28, 0.41, 0.75)
	c.z += -0.8 * back + 2.6 * snap
	c.hx += -0.5 * back + 0.25 * snap; c.hz += 0.35 * back - 0.5 * snap * sin(x * 60)
	c.nod += 0.08 * snap; c.y -= 0.35 * back
	c.fl += 0.35 * back - 0.6 * snap; c.fr += 0.35 * back - 0.3 * snap; c.bl += 0.5 * snap; c.br += 0.35 * snap
end }
-- crouches, flies over and lands with both paws
ACTS.Pounce = { hit = 0.55, long = 1.4, ring = true, f = function(x: number, c: any, _t: number)
	local low, fly = bump(x, 0, 0.2, 0.32), bump(x, 0.26, 0.42, 0.58)
	c.y += -0.8 * low + 4.4 * fly; c.z += -0.8 * low + 3.6 * bump(x, 0.26, 0.55, 0.98)
	c.nod += 0.16 * low - 0.4 * bump(x, 0.26, 0.36, 0.48) + 0.4 * bump(x, 0.42, 0.54, 0.7)
	c.fl += 0.5 * low - 1.2 * fly; c.fr += 0.5 * low - 1.2 * fly; c.bl += -0.5 * low + 1.1 * fly; c.br += -0.5 * low + 1.1 * fly
	c.hx -= 0.3 * fly
	c.wing += 0.9 * fly
end }
ACTS.Claw = { hit = 0.42, long = 1.15, f = function(x: number, c: any, _t: number)
	local up, hit = bump(x, 0, 0.27, 0.42), bump(x, 0.3, 0.44, 0.8)
	c.fr -= 1.75 * up + 0.35 * hit; c.frz += 0.8 * up - 1.0 * hit
	c.nod -= 0.28 * up; c.roll += 0.2 * up - 0.24 * hit; c.turn += -0.35 * up + 0.6 * hit
	c.z += 1.7 * hit; c.y += 0.5 * up; c.hy += 0.3 * up - 0.3 * hit
	c.bl += 0.25 * up; c.br += 0.25 * up
end }
ACTS.Whip = { hit = 0.5, long = 1.4, f = function(x: number, c: any, _t: number)
	local k = Fx.smooth(clamp((x - 0.2) / 0.56, 0, 1))
	c.turn = k * math.pi * 2
	local mid = bump(x, 0.2, 0.48, 0.78)
	c.tail += -0.9 * bump(x, 0, 0.18, 0.36) + 1.1 * mid
	c.y -= 0.4 * mid; c.roll -= 0.14 * mid
	c.fl -= 0.35 * mid; c.br += 0.35 * mid
	c.hy -= 0.5 * mid
end }
-- a turtle pulls everything in and spins like a top
ACTS.Shell = { hit = 0.55, long = 1.9, ring = true, f = function(x: number, c: any, _t: number)
	local tuck = bump(x, 0, 0.22, 1)
	local k = Fx.smooth(clamp((x - 0.16) / 0.62, 0, 1))
	c.tuck = math.min(tuck * 1.6, 1)
	c.turn = k * math.pi * 6
	c.y -= 2.5 * c.tuck
	c.z += 2.4 * bump(x, 0.3, 0.55, 0.85)
	c.roll += 0.1 * sin(x * 50) * tuck
end }
ACTS.Snap = { hit = 0.42, long = 1.2, f = function(x: number, c: any, _t: number)
	local open, shut = bump(x, 0, 0.26, 0.42), bump(x, 0.3, 0.43, 0.8)
	c.flz += 0.55 * open - 0.3 * shut; c.frz -= 0.55 * open - 0.3 * shut
	c.fl -= 0.5 * open + 0.1 * shut; c.fr -= 0.5 * open + 0.1 * shut
	c.z += -0.9 * open + 2.9 * shut; c.y += 0.4 * open
end }
ACTS.Slam = { hit = 0.5, long = 1.4, ring = true, f = function(x: number, c: any, _t: number)
	local up, hit = bump(x, 0, 0.32, 0.5), bump(x, 0.42, 0.52, 0.86)
	c.fl -= 1.5 * up - 0.25 * hit; c.fr -= 1.5 * up - 0.25 * hit
	c.nod += -0.35 * up + 0.2 * hit; c.y += 0.9 * up - 0.4 * hit
	c.hx -= 0.3 * up
end }
ACTS.Pinch = { hit = 0.42, long = 1.1, f = function(x: number, c: any, _t: number)
	local back, hit = bump(x, 0, 0.26, 0.42), bump(x, 0.3, 0.43, 0.82)
	c.turn += 0.6 * back - 0.55 * hit; c.fl -= 0.9 * back + 0.2 * hit; c.flz += 0.5 * back - 0.6 * hit
	c.z += 1.8 * hit; c.roll += 0.12 * back - 0.12 * hit
end }
-- a drake breathes in and lets the fire out over everybody in front
ACTS.Breath = { hit = 0.46, long = 2, f = function(x: number, c: any, t: number)
	local suck, blow = bump(x, 0, 0.32, 0.46), bump(x, 0.4, 0.5, 0.95)
	c.hx += -0.75 * suck + 0.3 * blow; c.hy += 0.35 * sin(t * 5) * blow
	c.nod -= 0.24 * suck - 0.1 * blow; c.y += 0.6 * suck; c.z -= 0.5 * blow
	c.wing += 0.8 * suck + 0.15 * sin(t * 40) * blow
	c.fl -= 0.3 * suck; c.fr -= 0.3 * suck
	c.fire = blow
end }
local STYLE: { [string]: { string } } = {
	pig = { "Ram", "Stomp", "Kick" }, bull = { "Charge", "Stomp", "Butt", "Charge" }, goat = { "Butt", "Kick", "Ram" }, crab = { "Snap", "Slam", "Pinch" },
	rat = { "Bite", "Pounce", "Whip" }, turtle = { "Shell", "Ram", "Stomp" }, lizard = { "Whip", "Bite", "Pounce" }, wolf = { "Pounce", "Claw", "Bite" },
	drake = { "Breath", "Whip", "Stomp", "Bite" }, bear = { "Claw", "Stomp", "Bite" },
}
local function act(b: any, m: any): Act
	local list = STYLE[b.foe.act]
	return ACTS[list[m.n % #list + 1]]
end
-- the short voice of the boss: with every blow, always a little different
-- it never shouts all the time: one voice for everything, seconds of silence in between (b.quiet = until when)
function M.roar(b: any, name: string, pitch: number, volume: number, must: boolean?)
	if b.duel then return end -- a pet in a duel has no voice of a boss
	local now = os.clock()
	if now < (b.quiet or 0) and not must then return end
	b.quiet = now + 9
	Fx.sound(name, pitch, volume)
end
function M.grunt(b: any, volume: number?)
	if b.duel then return end
	local now = os.clock()
	if now < (b.quiet or 0) then return end
	b.quiet = now + 5 + 3 * math.random()
	b.said = (b.said or 0) + 1
	local far = (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude
	local v = (volume or 1) * clamp(1.25 - far / 160, 0, 1)
	if v > 0.04 then Fx.sound("grunt" .. World.id, 0.92 + 0.07 * (b.said * 2 % 5) / 2, v) end
end
-- every world has its own sound for whatever its boss does: a step, taking a swing, the swing, the blow, standing around, calming down
local FEEL: { any } = {
	{ step = { "thump", 0.5, 1.2 }, wind = { "flame", 1.35, 0.6 }, swing = { "whoosh", 0.6, 0.9 }, hit = { "stones", 1, 0.6 }, idle = { "steam", 1.3, 0.5 }, rest = { "steam", 0.9, 0.5 } }, -- magma
	{ step = { "thump", 1.3, 0.9 }, wind = { "zap2", 1.3, 0.5 }, swing = { "whoosh", 1.15, 0.8 }, hit = { "zap", 0.7, 0.6 }, idle = { "crack", 1.25, 0.6 }, rest = { "crack", 0.9, 0.6 } }, -- claws and current
	{ step = { "thump", 0.8, 1 }, wind = { "ice", 1.6, 0.45 }, swing = { "whoosh", 0.85, 0.9 }, hit = { "ice", 0.75, 0.8 }, idle = { "steam", 1.7, 0.4 }, rest = { "ice", 1.25, 0.35 } }, -- ice
	{ step = { "thump", 0.42, 1.3 }, wind = { "flame", 0.75, 0.8 }, swing = { "pass", 1.7, 0.5 }, hit = { "thunder", 1.7, 0.4 }, idle = { "steam", 0.75, 0.6 }, rest = { "flame", 0.6, 0.5 } }, -- fire and wings
	{ step = { "thump", 0.95, 1 }, wind = { "rise", 1.8, 0.4 }, swing = { "whoosh", 0.95, 0.9 }, hit = { "chime", 0.55, 1.3 }, idle = { "chime", 1.15, 0.45 }, rest = { "chime", 0.8, 0.6 } }, -- bells
}
local GAP: { [string]: number } = { step = 0.2, wind = 6, swing = 1.5, hit = 0.5, idle = 7, rest = 6 } -- seconds between two sounds of the same kind
function M.feel(b: any, what: string, volume: number?)
	local now, heard = os.clock(), b.heard or {}
	b.heard = heard
	if now - (heard[what] or 0) < GAP[what] then return end
	heard[what] = now
	local q = (FEEL[World.id] or FEEL[1])[what]
	local v = (volume or 1) * clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude / 150, 0, 1)
	if v > 0.04 then Fx.sound(q[1], q[2] * (0.95 + 0.1 * math.random()), q[3] * v) end
end
function M.hurtVoice(b: any) -- cries out under the special attacks, not at every blow
	local now = os.clock()
	if now - (b.cried or 0) < 6 then return end
	b.cried = now
	M.grunt(b, 0.7)
end
-- heavy bodies do not jump from pose to pose: everything follows on a spring, swings over a little and comes to rest
local function settle(m: any, c: any, dt: number, heavy: boolean, ease: number)
	if not m.sp then m.sp, m.sv = table.clone(c), {} return end
	local n = math.max(1, math.ceil(dt / 0.008))
	local h = dt / n
	for key, to in c do
		if key == "fire" or key == "tuck" then continue end
		local x, s = m.sp[key], m.sv[key] or 0
		if key == "turn" then x = to - ((to - x + math.pi) % (2 * math.pi) - math.pi) end -- a whole turn is no way back
		local loose = key == "tail" or key == "wing" -- tail and wings swing longer
		local w, soft = (if loose then 15 elseif heavy then 25 else 36) * ease, if loose then 0.5 else 0.72 + 0.28 * (1 - ease)
		for _ = 1, n do
			s += (w * w * (to - x) - 2 * soft * w * s) * h
			x += s * h
		end
		m.sp[key], m.sv[key], c[key] = x, s, x
	end
end
-- the pose of a blow, as strong as m.with
local function blow(a: Act, m: any, c: any, t: number)
	local k = m.with
	if k > 0.985 then a.f(m.act, c, t) return end
	local to = table.clone(c)
	a.f(m.act, to, t)
	to.turn = (to.turn + math.pi) % (2 * math.pi) - math.pi
	for key, v in to do c[key] += (v - c[key]) * k end
end
local function pose(b: any, dt: number, t: number)
	local m = b.mob
	if not m then
		m = { yaw = 0, act = 0, n = b.i % 3, seed = b.i * 1.7, hurt = 0, done = true, calm = 0 }
		b.mob = m
	end
	local now = os.clock()
	local prey = if b.fight ~= nil and now - b.fight < 1.6 then nil else b.prey -- a player it hunts; pets come first
	local fight = prey ~= nil or b.fight ~= nil and now - b.fight < 1.6
	local seed, weak = m.seed, fight and b.hp < 0.35
	local big = if b.boss then 0.72 else 1 -- heavy ones are slower
	m.calm += ((if fight then 0 else 1) - m.calm) * (1 - math.exp(-dt * 6))
	-- a boss turns to the players: always while it waits, every second blow in a fight goes to them, the others to the pets. b.aim = the goal of a big attack
	local eyes: Vector3? = b.aim or if b.boss and M.eyes and not (fight and m.n % 4 ~= 3) then M.eyes(b) else nil
	-- somebody else to fight with (the player, the pets, nobody): the blow it is in fades away, it takes a breath, turns, and only then begins a new one
	local who = if prey then 1 elseif fight then 2 else 0
	if who ~= m.who then
		if not b.boss and (m.who or 0) ~= 0 then m.gap, m.done = 0.5, true end
		m.who, m.mark = who, nil
	end
	m.gap = math.max((m.gap or 0) - dt, 0)
	if who == 2 and M.foe and not eyes and (b.boss or m.act < 0.05 or not m.mark) then m.mark = M.foe(b, m.n // 2) end -- one blow, one pet
	local foe = if prey then prey elseif who == 2 and not eyes then m.mark else nil
	local steps = 0 -- it lifts its feet while it turns
	local goal: Vector3? = eyes or if b.face then b.face elseif foe then foe.pos else nil
	local pace = b.pace or 0 -- 0 stands, 1 walks, 2 runs
	if goal then -- turn there, smoothly
		local to = b.cf:PointToObjectSpace(goal)
		local want = math.atan2(to.X, to.Z)
		local d = (want - m.yaw + math.pi) % (2 * math.pi) - math.pi
		if b.boss then -- a heavy body gets going slowly and comes to rest slowly
			m.rate = (m.rate or 0) + (clamp(d * 5, -5, 5) - (m.rate or 0)) * (1 - math.exp(-dt * 7))
			steps = clamp(abs(m.rate) * 0.45, 0, 1)
		else m.rate = (m.rate or 0) + (clamp(d * 6, -6, 6) - (m.rate or 0)) * (1 - math.exp(-dt * 15)) end -- the turn begins and ends softly too
	end
	if not goal then m.rate = (m.rate or 0) * math.exp(-dt * 7) end
	m.yaw += (m.rate or 0) * dt
	local crab = b.foe.act == "crab"
	-- the body: height, forward, nod, roll; then every limb
	local c = { y = 0.05 * sin(t * 2.1 + seed), z = 0, nod = 0, roll = 0, turn = 0, tuck = 0, tail = 0, fire = 0, flz = 0, frz = 0, wing = 0.16 * sin(t * 2.4 + seed),
		hx = 0.05 * sin(t * 1.6 + seed), hy = 0.42 * sin(t * 0.7 + seed) * m.calm, hz = 0.06 * sin(t * 1.1 + seed), fl = 0, fr = 0, bl = 0, br = 0 }
	local ty, tz = 0.45 * sin(t * 6 + seed), 0.2 * sin(t * 4.1 + seed)
	-- calm: now and then it scrapes the ground with a hoof and sniffs; a crab steps from side to side and snaps
	local q = (t * 0.13 + seed) % 1
	if pace > 0.03 and not b.boss then -- the legs go two and two, the body rocks with them
		local k, run = math.min(pace, 1), clamp(pace - 1, 0, 1)
		m.gait = (m.gait or 0) + dt * (6.5 * k + 8 * run) * (b.way or 1) -- backwards the legs go backwards
		local w = sin(m.gait)
		local wide = (0.5 + 0.35 * run) * k
		if b.foe.act == "hop" then -- rabbits, frogs, slimes: whole jumps
			local up = abs(sin(m.gait * 0.6))
			c.y += 2.1 * up * k; c.nod += (0.16 - 0.3 * up) * k
			c.fl -= 0.7 * up * k; c.fr -= 0.7 * up * k; c.bl += 0.9 * up * k; c.br += 0.9 * up * k
		else
			c.fl += wide * w; c.br += wide * w; c.fr -= wide * w; c.bl -= wide * w
			c.y += (0.16 + 0.3 * run) * abs(w) * k; c.roll += 0.035 * w * k; c.nod += 0.05 * run * sin(m.gait * 2)
			c.hx += 0.06 * sin(m.gait * 2) * k - 0.1 * run; c.wing += 0.35 * run * sin(m.gait * 1.5)
		end
		if crab then c.roll += 0.06 * w * k; c.y += 0.12 * abs(w) * k end
		ty *= 1 + 0.6 * k
		local foot = math.floor(m.gait / math.pi)
		if foot ~= m.foot and run > 0.25 and b.hunt then -- one hears it coming
			local near = clamp(1 - (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude / 70, 0, 1)
			if near > 0.1 then Fx.sound("thump", 0.9, 0.7 * near) end
			dust(b.cf.Position + Vector3.new(0, 0.4, 0), 2)
		end
		m.foot = foot
	end
	if crab then
		c.y += 0.12 * sin(t * 4 + seed); c.roll += 0.05 * sin(t * 2 + seed) * m.calm
		c.fl -= 0.25 + 0.2 * sin(t * 1.9 + seed); c.fr -= 0.25 + 0.2 * sin(t * 1.9 + seed + 1.4)
		c.hy *= 0.4
	elseif q > 0.8 then
		local k = bump(q, 0.8, 0.86, 1) * m.calm * clamp(1 - pace * 2, 0, 1)
		c.hx += 0.42 * k + 0.06 * sin(t * 15) * k
		c.fr -= (0.35 + 0.4 * sin(t * 9)) * k
		c.nod += 0.05 * k
	end
	if b.boss then
		local breath = sin(t * 1.7 + seed)
		c.y += 0.1 * breath; c.nod += 0.014 * breath; c.wing += 0.07 * breath; c.hx -= 0.03 * breath
		m.steps = (m.steps or 0) + (steps - (m.steps or 0)) * (1 - math.exp(-dt * 8))
		local w = 0.42 * m.steps * sin(t * 11)
		c.fl += w; c.br += w; c.fr -= w; c.bl -= w
		local foot = math.floor(t * 11 / math.pi)
		if m.steps > 0.25 and foot ~= m.foot then M.feel(b, "step", 0.8 * m.steps) end
		m.foot = foot
		local round = math.floor(t * 0.13 + seed)
		if q > 0.8 and m.round ~= round and not b.move and not fight then m.round = round; M.feel(b, "idle"); M.grunt(b, 0.35) end -- snorts, snaps, rings
		if q > 0.82 and m.calm > 0.5 and not crab and not b.move then -- the hoof scrapes the ground
			local scrape = math.floor(t * 9 / (2 * math.pi))
			if scrape ~= m.scrape then m.scrape = scrape; M.feel(b, "step", 0.5) end
		end
		c.y += 0.16 * m.steps * abs(sin(t * 11)); c.roll += 0.035 * m.steps * sin(t * 11)
	end
	if b.move then -- a big attack of a boss has the whole body, see BossActs
		b.move(c)
		m.act, m.done = 0, true
	elseif fight and m.gap <= 0 then
		local a = act(b, m)
		m.act += dt * big / (a.long * (if weak then 0.72 else 1))
		if m.act >= 1 then
			m.act = 0; m.n += 1; m.done = false
			m.swung = false
			if b.boss then M.grunt(b, 0.5); M.feel(b, "wind", 0.7) end
			a = act(b, m)
		end
		m.with = if b.boss then 1 else (m.with or 0) + (1 - (m.with or 0)) * (1 - math.exp(-dt * 10))
		blow(a, m, c, t)
		if b.boss and not m.swung and m.act > a.hit - 0.14 then m.swung = true; M.feel(b, "swing") end
		if m.act > a.hit and not m.done then m.done = true; M.strike(b, m, foe, a.ring == true) end
		if weak then -- almost broken: it shivers and staggers
			c.roll += 0.05 * sin(t * 47) + 0.09 * sin(t * 5)
			c.y += 0.05 * sin(t * 53)
		end
	elseif (m.with or 0) > 0.03 and m.act > 0 and not b.boss then -- the last blow swings out
		m.with *= math.exp(-dt * 8)
		local a = act(b, m)
		m.act = math.min(m.act + dt / a.long, 0.999)
		blow(a, m, c, t)
	else
		m.act, m.done, m.with = 0, true, 0
	end
	if b.react then b.react(c, t - (b.reactAt or t)) end -- under a special attack of a pet, see PetPower
	-- a hit throws it back a little
	if b.hurt then m.hurt = math.min(m.hurt + b.hurt, 1.6); b.hurt = nil end
	m.hurt *= math.exp(-dt * 9)
	local h = m.hurt * (if b.boss then 0.35 else 1)
	c.z -= 0.55 * h; c.nod -= 0.13 * h; c.hx -= 0.25 * h; c.roll += 0.1 * h * sin(seed + m.n * 2)
	-- when one thing ends and another begins the spring is soft for a moment: the body flows from the attack back into standing
	local doing = if b.react then 1 elseif b.move then 2 elseif fight then 3 else 4
	if doing ~= m.doing then m.doing, m.ease = doing, 0 end
	m.ease = math.min((m.ease or 1) + dt / 0.6, 1)
	settle(m, c, dt, b.boss == true, 0.34 + 0.66 * Fx.smooth(m.ease))
	local s = b.s
	local mid = CFrame.new(0, 4.4 * s, 0)
	local root = (if b.shift then b.cf + b.shift else b.cf) * A(0, m.yaw + c.turn, 0) * CFrame.new(0, c.y * s, c.z * s) * mid * A(c.nod, 0, c.roll) * mid:Inverse()
	local limb = { Head = A(c.hx, c.hy, c.hz), Tail = A(tz + c.tail, ty, 0), FL = A(c.fl, c.flz, 0), FR = A(c.fr, c.frz, 0), BL = A(c.bl, 0, 0), BR = A(c.br, 0, 0), WL = A(0, 0.25 * c.wing, c.wing), WR = A(0, -0.25 * c.wing, -c.wing) }
	if crab then -- the legs of a crab go up and down on the sides
		limb.BL, limb.BR = A(c.bl, 0, 0.07 * sin(t * 8 + seed)), A(c.br, 0, 0.07 * sin(t * 8 + seed + 2))
	end
	m.tuck = c.tuck
	if c.fire > 0.05 and now - (m.fire or 0) > (if Fx.low then 0.12 else 0.05) then -- the breath
		m.fire = now
		local j = b.foe.j.Head
		local mouth = root * CFrame.new(Vector3.new(j[1], j[2], j[3]) * s) * limb.Head * CFrame.new(0, 0.5 * s, 4.6 * s)
		b.mouth = mouth.Position
		M.breath(mouth, Color3.fromHex(b.foe.light), s)
	end
	return root, limb
end
-- one puff of fire that flies out of the mouth
local jaws: Attachment? = nil
local flames: { ParticleEmitter } = {}
function M.breath(mouth: CFrame, color: Color3, s: number)
	if not jaws or not jaws.Parent then
		jaws = Instance.new("Attachment")
		;(jaws :: Attachment).Parent = workspace.Terrain
		local N, K = NumberSequence.new, NumberSequenceKeypoint.new
		flames = {}
		for i, pic in { "flame", "smoke2", "dot" } do
			flames[i] = Fx.emitter(jaws :: Attachment, { Pic = pic, LightEmission = if i == 2 then 0.1 else 1, Brightness = if i == 2 then 1 else 2.5, EmissionDirection = Enum.NormalId.Top, Size = N({ K(0, if i == 3 then 0.5 else 1.4), K(0.5, if i == 3 then 0.4 else 5), K(1, if i == 3 then 0 else 7) }), Transparency = N({ K(0, if i == 2 then 0.8 else 0.1), K(0.6, 0.5), K(1, 1) }), Speed = NumberRange.new(26, 44), Drag = 1.6, Lifetime = NumberRange.new(0.4, 0.8), SpreadAngle = Vector2.new(13, 13), Rotation = NumberRange.new(0, 360) })
		end
	end
	(jaws :: Attachment).WorldCFrame = mouth * A(math.pi / 2 + 0.2, 0, 0)
	for i, e in flames do
		if i ~= 2 then e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4), color) end
		e:Emit(if i == 1 then 3 else 1)
	end
end
function M.strike(b: any, m: any, foe: any, ring: boolean)
	local light = Color3.fromHex(b.foe.light)
	if ring then
		M.ring(b.cf.Position + Vector3.new(0, 0.3, 0), light, 22 * b.s)
		dust(b.cf.Position + Vector3.new(0, 0.6, 0), if b.boss then 20 else 9)
	end
	if b.boss then
		local far = (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude
		Fx.shake(0.35 * clamp(1.3 - far / 90, 0, 1))
		local v = clamp(1.2 - far / 130, 0, 1)
		Fx.sound(if ring then "boom" else "whoosh", if ring then 1.3 else 0.7, 0.7 * v)
		M.feel(b, "hit", 0.8)
		if ring then Fx.sound("stones", 1.3, 0.4 * v) else Fx.sound("thump", 0.55, 0.9 * v) end
		if m.fire and os.clock() - m.fire < 0.3 then Fx.sound("flame", 0.9, 0.9 * v) end
	end
	if not foe then return end
	if foe == b.prey and foe.me and M.struck then M.struck(b) end
	local at = foe.pos + Vector3.new(0, 1.5, 0)
	local away = foe.pos - b.cf.Position
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude > 0.1 then foe.push = away.Unit * (if b.boss then 38 else 26) end
	foe.hop = 1
	Fx.burst(at, light, if b.boss then 16 else 8, 18, if b.boss then 1.7 else 1.1)
	Fx.sound("thump", 0.6, 0.6)
end
-- where every piece stands for this pose. k: size, a number or one for every direction
local function put(b: any, items: { any }, root: CFrame, limb: { [string]: CFrame }, k: any, each: (number, CFrame) -> ())
	local s = k * b.s
	local J = b.joint
	if not J then
		J = {}
		for n, j in b.foe.j do J[n] = Vector3.new(j[1], j[2], j[3]) end
		b.joint = J
	end
	local tuck = if b.mob then b.mob.tuck or 0 else 0
	for i, it in items do
		local j = J[it.limb or ""]
		if j then
			local home = if tuck > 0 then j:Lerp(Vector3.new(0, 5, 0), tuck * 0.62) else j
			each(i, root * CFrame.new(home * s) * limb[it.limb] * CFrame.new((it.offset - j) * s))
		else each(i, root * CFrame.new(it.offset * s)) end
	end
end
M.pose, M.put = pose, put
function M.step(dt: number, t: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	local far = if Fx.low then 60 else 150
	for _, b in World.breaks do
		if b.foe and b.parts and b.items and not b.grow and not b.held and (b.cf.Position - eye).Magnitude < (if b.boss then 420 else far) then
			local root, limb = pose(b, dt, t)
			put(b, b.items, root, limb, 1, function(i, cf)
				table.insert(parts, b.parts[i])
				table.insert(frames, cf)
			end)
		end
	end
end

-- ---------- the ends. Every one gets d = { b, s, parts, items, size, root, limb, at, flash, box, c = middle } and calls seen() when it is over with the enemy
local V, WHITE = Vector3.new, Color3.new(1, 1, 1)
local function draw(d: any, root: CFrame, limb: any, k: any)
	local flat = typeof(k) == "Vector3"
	put(d.b, d.items, root, limb, k, function(i, cf)
		d.parts[i].Size, d.parts[i].CFrame = d.size[i] * (if flat then V(k.X, k.Y, k.Z) else k), cf
		d.at[i] = cf
	end)
end
local function turned(d: any, x: number, z: number, up: number): CFrame -- the body turns around its middle
	local mid = CFrame.new(0, 4.4 * d.s, 0)
	return d.root * CFrame.new(0, up, 0) * mid * A(x, 0, z) * mid:Inverse()
end
local function shiver(d: any, w: number, far: number): any
	local l = {}
	for n, c in d.limb do l[n] = c end
	l.Head = A(-0.3 * far + 0.2 * w, 0, 0.25 * w)
	l.FL, l.FR, l.BL, l.BR = A(-0.9 * far + 0.5 * w, 0, 0), A(-0.9 * far - 0.5 * w, 0, 0), A(0.9 * far - 0.5 * w, 0, 0), A(0.9 * far + 0.5 * w, 0, 0)
	return l
end
-- the pieces fly apart, bounce on the ground and shrink. push: how strongly, slow: time runs slower (films)
local function scatter(d: any, push: number, up: number, life: number, slow: ((number) -> number)?)
	local v, spin, floor = {}, {}, d.b.cf.Position.Y + 0.5 * d.s
	for i, cf in d.at do
		local o = cf.Position - d.c
		o = if o.Magnitude > 0.2 then o.Unit else Vector3.yAxis
		v[i] = V(o.X * push + math.random(-9, 9) * push / 24, up + o.Y * up * 0.8 + math.random() * up * 0.7, o.Z * push + math.random(-9, 9) * push / 24)
		spin[i] = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16
	end
	local last = os.clock()
	Fx.run(life, function(k)
		local now = os.clock()
		local h = math.min(now - last, 0.05) * (if slow then slow(k) else 1)
		last = now
		local small = math.max(1 - Fx.smooth((k - 0.55) / 0.45), 0.02)
		for i, p in d.parts do
			v[i] -= V(0, 78 * h, 0)
			local n = d.at[i].Position + v[i] * h
			if n.Y < floor and v[i].Y < 0 then
				n = V(n.X, floor, n.Z)
				v[i] = V(v[i].X * 0.6, -v[i].Y * 0.45, v[i].Z * 0.6)
				spin[i] *= 0.7
			end
			d.at[i] = CFrame.new(n) * d.at[i].Rotation * A(spin[i].X * h, spin[i].Y * h, spin[i].Z * h)
			p.CFrame, p.Size = d.at[i], d.size[i] * small
		end
	end)
end
M.scatter, M.draw = scatter, draw
local function light(d: any): Color3 return Color3.fromHex(d.b.foe.light) end
local DIE: { [string]: (any, () -> ()) -> () } = {}
function DIE.burst(d: any, seen: () -> ()) -- a pig: thrown up, turns over, swells, bursts
	local s = d.s
	Fx.sound("jump", 0.7, 0.6)
	Fx.run(0.62, function(k)
		local w = sin(k * 44) * (1 - k * 0.5)
		draw(d, turned(d, -Fx.smooth(k / 0.85) * math.pi * 2, 0.12 * w, sin(math.min(k / 0.92, 1) * math.pi * 0.62) * 6.5 * s), shiver(d, w, k), 1 + 0.42 * Fx.smooth((k - 0.45) / 0.55) + 0.05 * sin(k * 60) * k)
		d.flash.FillTransparency = 1 - 0.95 * clamp((k - 0.5) / 0.5, 0, 1)
	end)
	seen()
	d.c = d.b.cf.Position + V(0, 10.4 * s, 0)
	M.ring(d.b.cf.Position + V(0, 0.3, 0), light(d), 34 * s)
	Fx.burst(d.c, light(d), 34, 34, 1.7)
	Fx.burst(d.c, WHITE, 10, 14, 4.4, true)
	Fx.tween(d.flash, 0.16, { FillTransparency = 1 })
	scatter(d, 24, 16, 0.95)
end
function DIE.splat(d: any, seen: () -> ()) -- soft food: jumps and is squashed flat like dough
	local s = d.s
	Fx.sound("jump", 1, 0.6)
	Fx.run(0.5, function(k)
		local up = sin(k * math.pi) * 7 * s
		draw(d, turned(d, 0, 0.3 * sin(k * 20), up), shiver(d, sin(k * 40), 0.4), V(1 - 0.18 * sin(k * math.pi), 1 + 0.3 * sin(k * math.pi), 1 - 0.18 * sin(k * math.pi)))
	end)
	seen()
	Fx.sound("splash", 1.3, 0.35)
	M.ring(d.b.cf.Position + V(0, 0.3, 0), light(d), 30 * s)
	Fx.burst(d.b.cf.Position + V(0, 1.5, 0), light(d), 24, 26, 2)
	Fx.run(0.9, function(k)
		local q = math.exp(-k * 5) * math.cos(k * 26)
		local flat = 0.14 + 0.12 * q
		local end_ = 1 - Fx.smooth((k - 0.6) / 0.4)
		draw(d, d.root, d.limb, V((1.55 - 0.25 * q) * end_ + 0.01, flat * end_ + 0.01, (1.55 - 0.25 * q) * end_ + 0.01))
	end)
end
function DIE.glitch(d: any, seen: () -> ()) -- a broken game figure: jumps between places, flickers, falls into pixels
	local c = light(d)
	local next_ = 0
	Fx.run(0.62, function(k)
		if k < next_ then return end
		next_ = k + 0.07
		Fx.sound("zap2", 1.5 + math.random(), 0.12)
		local r = V(math.random() - 0.5, 0, math.random() - 0.5) * 5 * d.s * k
		draw(d, d.root * CFrame.new(r), shiver(d, math.random() * 2 - 1, k), V(0.7 + math.random() * 0.7, 0.7 + math.random() * 0.7, 0.7 + math.random() * 0.7))
		for i, p in d.parts do
			p.Transparency = if math.random() < 0.35 * k + 0.1 then 0.8 else 0
			if i % 2 == 0 then p.CFrame *= CFrame.new((math.random() - 0.5) * 3 * d.s * k, 0, 0) end
		end
		d.flash.FillColor, d.flash.FillTransparency = (if math.random() < 0.5 then c else Color3.fromRGB(255, 60, 160)), 0.35 + 0.5 * math.random()
	end)
	seen()
	for i, p in d.parts do
		p.Transparency = 1
		if i <= 8 then Fx.chips(d.at[i].Position, if i % 2 == 0 then c else Color3.fromRGB(255, 60, 160), 5, 24, 0.9) end
	end
	Fx.burst(d.c, c, 24, 26, 1.2, "stud")
	task.wait(0.2)
end
function DIE.burn(d: any, seen: () -> ()) -- glows up, turns to coal, the ash sinks and smokes
	local s, c = d.s, light(d)
	Fx.sound("flame", 1.1, 0.6)
	local full = {}
	for i, p in d.parts do full[i] = p.Color end
	d.flash.FillColor = c
	Fx.run(0.66, function(k)
		draw(d, turned(d, -0.25 * sin(k * math.pi), 0.06 * sin(k * 70), 0.8 * s * sin(k * math.pi)), shiver(d, sin(k * 50) * 0.5, 0.3 * k), 1 + 0.06 * sin(k * 40))
		d.flash.FillTransparency = 1 - 0.75 * sin(k * math.pi)
		for i, p in d.parts do p.Color = full[i]:Lerp(Color3.fromRGB(34, 28, 32), Fx.smooth(k * 1.2)) end
		if math.random() < 0.5 then Fx.burst(d.b.cf.Position + V((math.random() - 0.5) * 6, 2 + math.random() * 6, (math.random() - 0.5) * 6) * s, c, 2, 9, 2) end
	end)
	seen()
	Fx.burst(d.c, Color3.fromRGB(70, 62, 70), 16, 12, 4, true)
	Fx.burst(d.c, c, 26, 20, 0.9)
	Fx.sound("steam", 1.2, 0.35)
	Fx.run(0.95, function(k)
		local m = Fx.smooth(k)
		draw(d, d.root * CFrame.new(0, -1.2 * s * m, 0), shiver(d, 0, -0.6 * m), V(1 + 0.25 * m, math.max(1 - m, 0.02), 1 + 0.25 * m))
		for _, p in d.parts do p.Transparency = Fx.smooth((k - 0.4) / 0.6) end
	end)
end
function DIE.freeze(d: any, seen: () -> ()) -- ice runs over it, it stands still, a crack, and it flies apart as ice
	local c = light(d)
	Fx.sound("ice", 1.2, 0.6)
	d.flash.FillColor = Color3.fromRGB(150, 226, 255)
	for _, p in d.parts do Fx.tween(p, 0.4, { Color = p.Color:Lerp(Color3.fromRGB(150, 220, 255), 0.8) }) end
	Fx.run(0.64, function(k)
		draw(d, d.root * CFrame.new(if k > 0.55 then 0.12 * sin(k * 150) else 0, 0, 0), d.limb, 1 + 0.05 * Fx.smooth(k * 2))
		d.flash.FillTransparency = 1 - 0.55 * Fx.smooth(k * 2.4)
		if k > 0.55 and not d.cracked then d.cracked = true; Fx.sound("crack", 1.3, 1) end
	end)
	seen()
	Fx.sound("ice", 0.85, 0.7)
	for i = 1, math.min(#d.at, 8) do Fx.chips(d.at[i].Position, Color3.fromRGB(190, 238, 255), 4, 30, 1.1) end
	Fx.burst(d.c, c, 26, 26, 1.4, "glint")
	M.ring(d.b.cf.Position + V(0, 0.3, 0), c, 30 * d.s)
	scatter(d, 30, 9, 0.85)
end
function DIE.implode(d: any, seen: () -> ()) -- a hole in space swallows it
	local s, c = d.s, light(d)
	Fx.sound("rise", 1.5, 0.5)
	d.flash.FillColor = Color3.fromRGB(60, 10, 110)
	Fx.run(0.66, function(k)
		local m = k * k * k
		draw(d, d.b.cf * CFrame.new(0, 5 * s * Fx.smooth(k * 1.3), 0) * A(0.6 * k, k * k * 22, 0.4 * k) * CFrame.new(0, -4.4 * s * (1 - m) * 0.4 * k, 0), shiver(d, sin(k * 40) * 0.6, k), V(math.max(1 - m, 0.02), math.max(1 - m, 0.02) * (1 + 0.8 * m), math.max(1 - m, 0.02)))
		d.flash.FillTransparency = 1 - 0.9 * k
	end)
	seen()
	local at = d.b.cf.Position + V(0, 6 * s, 0)
	for _, p in d.parts do p.Transparency = 1 end
	M.ring(at, c, 40 * s)
	Fx.sound("sonic", 1.7, 0.3)
	Fx.burst(at, c, 40, 40, 1.5)
	Fx.burst(at, Color3.fromRGB(40, 10, 80), 12, 16, 4, true)
	task.wait(0.3)
end
function DIE.float(d: any, seen: () -> ()) -- loses its weight, turns slowly in the air and pops like a bubble
	local s, c = d.s, light(d)
	Fx.sound("chime", 0.8, 0.5)
	d.flash.FillColor = c
	Fx.run(0.7, function(k)
		draw(d, turned(d, -0.9 * k, 0.5 * k, 8 * s * Fx.smooth(k)), shiver(d, sin(k * 12) * 0.7, 0.5 * k), 1 + 0.2 * k * k)
		d.flash.FillTransparency = 1 - 0.7 * k * k
	end)
	seen()
	d.c = d.b.cf.Position + V(0, 12 * s, 0)
	Fx.sound("pop", 0.8, 1)
	Fx.burst(d.c, c, 34, 22, 1.5, "star")
	Fx.burst(d.c, WHITE, 16, 30, 1)
	for i, p in d.parts do Fx.tween(p, 0.5, { Size = p.Size * 0.02, CFrame = CFrame.new(d.c + (d.at[i].Position - d.c) * 2.6) * A(i, i * 2, 0), Transparency = 1 }, Enum.EasingStyle.Quart) end
	task.wait(0.5)
end
function DIE.heaven(d: any, seen: () -> ()) -- a beam of light takes it up
	local s, c = d.s, light(d)
	Fx.sound("chime", 1.1, 0.7)
	local beam = Instance.new("Part")
	beam.Shape, beam.Material, beam.Color, beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = Enum.PartType.Cylinder, Enum.Material.Neon, c, true, false, false, false, false
	beam.Size, beam.CFrame, beam.Transparency = V(90, 0.4, 0.4) * s, d.b.cf * CFrame.new(0, 44 * s, 0) * A(0, 0, math.pi / 2), 0.55
	beam.Parent = d.box
	Fx.tween(beam, 0.4, { Size = V(90, 11, 11) * s, Transparency = 0.72 }, Enum.EasingStyle.Back)
	d.flash.FillColor = c
	local calm = shiver(d, 0, 0.25)
	Fx.run(0.66, function(k)
		draw(d, d.root * CFrame.new(0, 5 * s * Fx.smooth(k), 0) * A(0, k * k * 3, 0), calm, 1)
		d.flash.FillTransparency = 1 - 0.7 * k
	end)
	seen()
	Fx.sound("reveal", 1.3, 0.4)
	Fx.burst(d.c, c, 26, 16, 1.3, "star")
	Fx.tween(beam, 0.9, { Size = V(90, 0.1, 0.1) * s, Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Fx.run(0.95, function(k)
		draw(d, d.root * CFrame.new(0, (5 + 34 * k * k) * s, 0) * A(0, 3 + 7 * k, 0), calm, math.max(1 - Fx.smooth((k - 0.5) / 0.5), 0.02))
		for _, p in d.parts do p.Transparency = 0.85 * k end
	end)
end
function DIE.crumble(d: any, seen: () -> ()) -- a rock on legs: sinks to its knees and falls into stones
	local s, c = d.s, light(d)
	Fx.sound("stones", 1.3, 0.5)
	Fx.run(0.62, function(k)
		local m = Fx.smooth(k)
		draw(d, d.root * CFrame.new(0.1 * s * sin(k * 60), -2 * s * m, 0) * A(0.12 * m, 0, 0.16 * m), shiver(d, 0.2 * sin(k * 50), 1.2 * m), 1)
	end)
	seen()
	Fx.sound("smash", 0.7, 0.7)
	Fx.burst(d.b.cf.Position + V(0, 2 * s, 0), Color3.fromRGB(190, 180, 176), 18, 18, 4.4, true)
	Fx.burst(d.c, c, 14, 24, 1.1)
	for i = 1, math.min(#d.at, 7) do Fx.chips(d.at[i].Position, Color3.fromHex(d.b.foe.chip), 5, 22, 1.5) end
	scatter(d, 12, 5, 1.1)
end
function DIE.collapse(d: any, seen: () -> ()) -- bones and armour: one piece after the other drops off
	local s = d.s
	local fall = {}
	Fx.run(0.72, function(k)
		put(d.b, d.items, d.root * CFrame.new(0.05 * s * sin(k * 70), 0, 0), shiver(d, 0.15 * sin(k * 60), 0), 1, function(i, cf)
			local start = (i - 1) / #d.parts * 0.6
			local q = math.max(k - start, 0) * 0.72
			if q > 0 and not fall[i] then fall[i] = true; Fx.sound("crack", 1.1 + 0.08 * i, 0.4) end
			local y = math.max(cf.Position.Y - 60 * q * q, d.b.cf.Position.Y + 0.8 * s)
			d.at[i] = CFrame.new(cf.Position.X, y, cf.Position.Z) * cf.Rotation * A(q * 3, 0, q * (if i % 2 == 0 then 4 else -4))
			d.parts[i].CFrame = d.at[i]
		end)
	end)
	seen()
	dust(d.b.cf.Position + V(0, 1, 0), 16)
	Fx.burst(d.b.cf.Position + V(0, 2 * s, 0), light(d), 16, 20, 1.2)
	d.c = d.b.cf.Position
	scatter(d, 16, 13, 0.95)
end
function DIE.party(d: any, seen: () -> ()) -- blown up like a balloon until it pops into confetti
	local s = d.s
	Fx.sound("rise", 1.7, 0.5)
	Fx.run(0.68, function(k)
		local g = Fx.smooth(k)
		draw(d, turned(d, 0, 0.16 * sin(k * 22), 2.4 * s * g), shiver(d, 0.3 * sin(k * 30), 0.9 * g), V(1 + 0.75 * g + 0.05 * sin(k * 50), 1 + 0.6 * g, 1 + 0.75 * g - 0.05 * sin(k * 50)))
	end)
	seen()
	Fx.sound("pop", 0.7, 1.2); Fx.sound("reveal", 1.6, 0.35)
	for _, p in d.parts do p.Transparency = 1 end
	for i, c in { Color3.fromRGB(255, 84, 120), Color3.fromRGB(255, 214, 70), Color3.fromRGB(90, 220, 255), Color3.fromRGB(150, 240, 110), Color3.fromRGB(210, 120, 255) } do
		Fx.chips(d.c + V(0, 2 * s, 0), c, 6, 44, 0.8)
		Fx.burst(d.c + V(0, 2 * s, 0), c, 7, 30, 1.2, if i % 2 == 0 then "star" else "stud")
	end
	task.wait(0.3)
end
M.DIE = DIE
-- takes the model out of the world and gets it ready for its end
function M.take(b: any): any
	local parts, items = b.parts, b.items
	b.parts = nil -- the world does not own them any more
	if not parts or not items then return nil end
	b.move, b.shift, b.aim = nil, nil, nil
	local root, limb = pose(b, 0, os.clock())
	put(b, items, root, limb, 1, function(i, cf) parts[i].CFrame = cf end)
	b.fight, b.hurt = nil, nil
	if b.mob then b.mob.tuck = 0 end
	local box = Instance.new("Model")
	local size = {}
	for i, p in parts do size[i] = p.Size; p.Parent = box end
	box.Parent = workspace.CurrentCamera
	local flash = Instance.new("Highlight")
	flash.FillColor, flash.FillTransparency, flash.OutlineTransparency, flash.DepthMode = WHITE, 1, 1, Enum.HighlightDepthMode.Occluded
	flash.Parent = box
	return { b = b, s = b.s, parts = parts, items = items, size = size, root = root, limb = limb, at = {}, flash = flash, box = box, c = b.cf.Position + V(0, 4.4 * b.s, 0) }
end
function M.burst(b: any, seen: () -> ())
	local d = M.take(b)
	if not d then return end
	task.spawn(function()
		local ok, err = pcall(DIE[b.foe.die] or DIE.burst, d, seen)
		if not ok then warn(err) end
		b.mob = nil
		d.box:Destroy()
	end)
end
-- crates and coins: a short squeeze and a jump before they fall to pieces
function M.pop(b: any, seen: () -> ())
	local parts = b.parts
	b.parts = nil
	if not parts then return end
	local from, size = {}, {}
	for i, p in parts do from[i], size[i] = b.cf:ToObjectSpace(p.CFrame), p.Size; p.Parent = workspace.CurrentCamera end
	task.spawn(function()
		Fx.run(0.2, function(k)
			local y = if k < 0.45 then 1 - 0.3 * Fx.smooth(k / 0.45) else 0.7 + 0.65 * Fx.smooth((k - 0.45) / 0.55)
			local x = 1 + (1 - y) * 0.6
			for i, p in parts do
				local o = from[i]
				local w = Vector3.new(x, y, x)
				p.CFrame = b.cf * CFrame.new(o.Position * w) * o.Rotation
				p.Size = size[i] * (if abs(o.UpVector.Y) > 0.9 then w else Vector3.one)
			end
		end)
		seen()
		for _, p in parts do p:Destroy() end
	end)
end
return M
