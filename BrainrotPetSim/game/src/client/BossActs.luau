--!strict
-- What a boss does with the people around it. The server only says what comes and who is meant (Config.BossActs); every client shows it
-- and decides for its own player and pets. Everything is announced on the ground in red, so it can be dodged: walk out of it or jump over a wave.
local Players = game:GetService("Players")
local Fx, Vfx, Mob, Pets, World, Body = require(script.Parent.Fx), require(script.Parent.Vfx), require(script.Parent.Mob), require(script.Parent.Pets), require(script.Parent.World), require(script.Parent.Body)
local Mesh = require(script.Parent.Mesh)
local M = {}
M.STUN = 2 -- seconds
M.free = nil :: (() -> boolean)? -- false while a film runs: nobody is hurt then
M.report = nil :: ((boolean) -> ())? -- tells the server: true = the player too, false = only the pets
local me = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, smooth, clamp = math.sin, math.cos, math.pi, Fx.smooth, math.clamp
local RED = Color3.fromRGB(255, 52, 44)

local function bodyOf(p: Player): BasePart? return p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function feet(r: BasePart): number return r.Position.Y - 3 * (r.Parent :: Model):GetScale() end
local function flat(a: Vector3, b: Vector3): number return V(a.X - b.X, 0, a.Z - b.Z).Magnitude end
function M.loud(at: Vector3): number return clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 260, 0.12, 1) end -- from the other end of the island only a murmur
-- the closest player: the boss looks at them
function M.eyes(b: any): Vector3?
	local best, far = nil :: Vector3?, 120
	for _, p in Players:GetPlayers() do
		local r = bodyOf(p)
		if r then
			local d = flat(r.Position, b.cf.Position)
			if d < far then best, far = r.Position, d end
		end
	end
	return best
end
Mob.eyes = M.eyes

-- ---------- red signs on the ground ----------
local function part(color: Color3, clear: number): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material = true, false, false, false, false, Enum.Material.Neon
	p.Color, p.Transparency, p.Parent = color, clear, workspace.CurrentCamera
	return p
end
local function disc(at: Vector3, r: number, time: number)
	local rim, fill = part(RED, 0.72), part(RED, 0.5)
	for _, p in { rim, fill } do p.Shape, p.CFrame = Enum.PartType.Cylinder, CF(at) * A(0, 0, pi / 2) end
	rim.Size, fill.Size = V(0.3, r * 2, r * 2), V(0.4, 0.5, 0.5)
	Fx.tween(fill, time, { Size = V(0.4, r * 2, r * 2) }, Enum.EasingStyle.Linear)
	task.delay(time, function() rim:Destroy(); fill:Destroy() end)
end
local function lane(from: Vector3, dir: Vector3, long: number, wide: number, time: number)
	local cf = CFrame.lookAt(from, from + dir)
	local rim, fill = part(RED, 0.72), part(RED, 0.5)
	rim.Size, rim.CFrame = V(wide, 0.3, long), cf * CF(0, 0, -long / 2)
	fill.Size, fill.CFrame = V(wide, 0.4, 0.5), cf
	Fx.tween(fill, time, { Size = V(wide, 0.4, long), CFrame = cf * CF(0, 0, -long / 2) }, Enum.EasingStyle.Linear)
	task.delay(time, function() rim:Destroy(); fill:Destroy() end)
end

-- ---------- dizzy: stars around the heads ----------
local till: { [Player]: number } = {}
local function stars(p: Player, where: () -> Vector3?, r: number, size: number)
	task.spawn(function()
		local list = {}
		for i = 1, 4 do
			local p = if Fx.star then Fx.star:Clone() else Instance.new("Part") :: BasePart
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color = true, false, false, false, false, Enum.Material.SmoothPlastic, Color3.fromRGB(255, 214, 40)
			p.Parent = workspace.CurrentCamera
			list[i] = p
		end
		local grow, last = 0, os.clock()
		while true do -- as long as the stun lasts, also when a second one comes on top
			local at, t = where(), os.clock()
			local on = at ~= nil and t < (Pets.dizzy[p] or 0) - 0.15
			grow = clamp(grow + (t - last) * (if on then 4 else -3), 0, 1)
			last = t
			if grow <= 0 and not on then break end
			local s = size * smooth(grow) + 0.05
			for i, p in list do
				local a = t * 3.4 + i * pi / 2
				p.Size = V(0.32, 1, 1) * s
				p.CFrame = CF((at or V(0, -500, 0)) + V(cos(a) * r, 0.25 * sin(t * 4 + i), sin(a) * r)) * A(0, -a, 0)
			end
			game:GetService("RunService").RenderStepped:Wait()
		end
		for _, p in list do p:Destroy() end
	end)
end
-- a body goes softly into the pose of a stunned one, stays there until `till` and comes softly out of it. put: where the pose lies (nil = away)
local function hold(p: Player, char: Model, f: any, each: (() -> ())?)
	local k, last, born = 0, os.clock(), os.clock()
	while char.Parent do
		local now = os.clock()
		local left = (till[p] or 0) - now
		k = clamp(k + (now - last) * (if left > 0.45 then 1 / 0.3 else -1 / 0.5), 0, 1)
		last = now
		if k <= 0 and left <= 0.45 then break end
		f.k, f.pose = smooth(k), Body.daze(now - born)
		if each then each() end
		game:GetService("RunService").RenderStepped:Wait()
	end
end
-- full: the player cannot walk either. Shown for everybody, my own body is also held
function M.stun(p: Player, full: boolean)
	local char, root = p.Character, bodyOf(p)
	if not char or not root then return end
	local again = os.clock() < (Pets.dizzy[p] or 0)
	Pets.dizzy[p] = os.clock() + M.STUN
	for i, x in Pets.team(p) do
		if not again and i <= (if Fx.low then 2 else 6) then stars(p, function() return x.pos + V(0, x.rig.height + 1.2, 0) end, math.max(x.rig.wide * 0.45, 1), 1) end
	end
	if not full then return end
	local size = char:GetScale()
	local first = (till[p] or 0) < os.clock()
	if first then stars(p, function() return if root.Parent then root.Position + V(0, 3.1 * size, 0) else nil end, 1.5 * size, 0.9 * size) end
	till[p] = os.clock() + M.STUN
	if p ~= me then
		local f = { k = 0, wave = 0, pose = Body.daze(0) }
		if not Body.others[char] then
			Body.others[char] = f
			task.spawn(function()
				hold(p, char, f)
				if Body.others[char] == f then Body.others[char] = nil end
			end)
		end
		return
	end
	Fx.sound("dizzy", 1, 0.9)
	if not first then return end
	local hum = char:FindFirstChildOfClass("Humanoid") :: Humanoid?
	if not hum then return end
	local speed, jump = hum.WalkSpeed, hum.JumpPower
	local f: any = { k = 0, wave = 0, pose = Body.daze(0) }
	if not Body.fly then Body.fly = f end
	task.spawn(function()
		hold(me, char, f, function()
			if hum.WalkSpeed > 0 then speed = hum.WalkSpeed; hum.WalkSpeed = 0 end -- the server may change it meanwhile
			hum.JumpPower = 0
		end)
		hum.WalkSpeed, hum.JumpPower = speed, jump
		if Body.fly == f then Body.fly = nil end
	end)
end

-- does it reach me? inside: for a place on the ground. over: how high the feet must be to be safe (jump), nil = no help.
-- soft: only pushes away. pets: my pets that fight the boss are caught in any case
type Blow = { over: number?, soft: boolean?, pets: boolean?, push: number? }
local function blow(b: any, inside: (Vector3) -> boolean, o: Blow): boolean
	if M.free and not M.free() then return false end
	local r = bodyOf(me)
	local caught = false
	if r and inside(r.Position) and math.abs(r.Position.Y - b.cf.Position.Y) < 26 then
		local g = Pets.ground(r.Position) or b.cf.Position.Y
		if not o.over or feet(r) < g + o.over then
			caught = true
			b.won = true
			local away = (r.Position - b.cf.Position) * V(1, 0, 1)
			away = if away.Magnitude > 0.5 then away.Unit else V(1, 0, 0)
			if o.push and not r.Anchored then r.AssemblyLinearVelocity = away * o.push + V(0, o.push * 0.55, 0) end
			Fx.shake(0.9)
			Fx.burst(r.Position, Color3.fromHex(b.foe.light), 14, 22, 1.4)
		end
	end
	local fights = Pets.target == b
	if fights and (o.pets or caught) then
		for _, x in Pets.team(me) do
			local away = (x.pos - b.cf.Position) * V(1, 0, 1)
			if away.Magnitude > 0.1 then x.push = away.Unit * 46 end
			x.hop = 1
		end
	end
	if not o.soft and (caught or fights and o.pets) then
		M.stun(me, caught)
		if M.report then M.report(caught) end
	end
	return caught
end

-- ---------- the attacks: f(x, on). x = { b, foot, s, color, v, at = the player that is meant, seed }; on() = the boss still lives
local DO: { [string]: (any, () -> boolean) -> () } = {}
local function bump(x: number, a: number, b: number, c: number): number
	return if x <= a or x >= c then 0 elseif x < b then smooth((x - a) / (b - a)) else 1 - smooth((x - b) / (c - b))
end
-- moves the body for t seconds: f(k, c) changes the pose c (see Mob.pose); returns false when it died
local function act(x: any, on: () -> boolean, t: number, f: (number, any, number) -> ()): boolean
	local a = os.clock()
	local function move(c: any) f(clamp((os.clock() - a) / t, 0, 1), c, os.clock() - a) end
	x.b.move = move
	while os.clock() - a < t do
		if not on() then return false end
		game:GetService("RunService").RenderStepped:Wait()
	end
	if x.b.move == move then x.b.move = nil end
	return on()
end
local function slam(x: any, at: Vector3, power: number)
	Vfx.blast(at, x.color, power, false)
	Mob.feel(x.b, "hit", 1.2)
	Mob.ring(at + V(0, 0.4, 0), x.color, 40 * power * 1.6)
	Fx.burst(at + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 26, 20, 3, true)
	Fx.chips(at + V(0, 1, 0), Color3.fromHex(x.b.foe.chip), 10, 40, 1.6)
	Fx.sound("boom", 0.85, 1.1 * x.v); Fx.sound("stones", 1, 0.7 * x.v)
	Fx.shake(1.1 * x.v)
end
-- up on the hind legs, k 0..1: the head goes back, the tail holds the balance, the forelegs beat the air
local function rear(c: any, up: number, t: number)
	c.nod -= 0.66 * up; c.y += 2.2 * up; c.hx += (0.3 - 0.75 * up) * up; c.hz += 0.08 * sin(t * 17) * up
	c.fl -= (1.05 + 0.4 * sin(t * 13)) * up; c.fr -= (1.05 - 0.4 * sin(t * 13)) * up; c.bl += 0.55 * up; c.br += 0.55 * up
	c.wing += 0.9 * up; c.tail += 0.45 * up; c.z -= 0.7 * up
end
-- the weight has come down: the knees give way, the head dips, then it shakes itself and stands proud again
local function land(c: any, k: number, t: number, power: number)
	local w = (1 - smooth(k)) * power
	local proud = bump(k, 0.35, 0.65, 1) * power
	c.y -= 0.75 * w; c.nod += 0.12 * w; c.hx += 0.5 * w - 0.35 * proud; c.hz += 0.2 * sin(t * 24) * bump(k, 0.15, 0.4, 0.8) * power
	c.fl += 0.3 * w; c.fr += 0.3 * w; c.bl -= 0.25 * w; c.br -= 0.25 * w; c.wing += 0.5 * proud - 0.4 * w; c.tail -= 0.3 * w
end
-- the big stomp: everybody near it who stands on the ground is dizzy, and all pets that attack it
function DO.Stomp(x: any, on: () -> boolean)
	local R = 34
	disc(x.foot + V(0, 0.25, 0), R, 1.35)
	Mob.roar(x.b, x.roar, 1.1, 0.9 * x.v)
	if not act(x, on, 1.35, function(k, c, t) rear(c, bump(k, 0, 0.72, 1.001) * (if k > 0.94 then 0.4 else 1), t) end) then return end
	slam(x, x.foot, 1.3)
	blow(x.b, function(p) return flat(p, x.foot) < R end, { over = 2.6, pets = true, push = 26 })
	act(x, on, 0.9, function(k, c, t) land(c, k, t, 1) end)
end
-- three stomps, each sends a wave over the ground: jump over it
function DO.Quake(x: any, on: () -> boolean)
	Mob.roar(x.b, x.roar, 1.05, 0.8 * x.v)
	Fx.sound("rumble", 1, 0.8 * x.v)
	for i = 1, 3 do
		local side = if i % 2 == 0 then -1 else 1 -- once with the left, once with the right leg, the last time with both
		if not act(x, on, if i == 1 then 1.1 else 0.75, function(k, c, t)
			local up = bump(k, 0, 0.7, 1.001)
			rear(c, (if i == 3 then 1 else 0.62) * up, t)
			if i < 3 then c.roll += 0.2 * side * up; c.turn += 0.22 * side * up; c[if side > 0 then "fl" else "fr"] -= 0.8 * up end
		end) then return end
		Vfx.blast(x.foot, x.color, 0.7, false)
		Mob.feel(x.b, "hit"); Fx.sound("boom", 0.9 + 0.12 * i, 0.9 * x.v); Fx.shake(0.7 * x.v)
		task.spawn(function() -- the wave: a ring of stones that jump up one after another
			local hit, ring = false, {}
			for q = 1, if Fx.low then 14 else 28 do
				local p = Fx.cube(if q % 2 == 0 then x.color else Color3.fromHex(x.b.foe.chip))
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Parent = workspace.CurrentCamera
				ring[q] = p
			end
			local far = 0
			Fx.run(1.5, function(k)
				local was = far
				far = 8 + 58 * k
				for q, p in ring do
					local a = q / #ring * 2 * pi + i
					local s = (2.2 + sin(q * 2.4) * 0.6) * math.min((1 - k) * 4, 1) + 0.05
					p.Size = V(s, s, s)
					p.CFrame = CF(x.foot + V(cos(a) * far, 0.3 + 1.1 * math.abs(sin(k * 26 + q)), sin(a) * far)) * A(k * 9 + q, q, 0)
				end
				if not hit and on() then
					hit = blow(x.b, function(p) local d = flat(p, x.foot); return d > was - 2 and d < far + 1.5 end, { over = 2.2 })
				end
			end)
			for _, p in ring do p:Destroy() end
		end)
		if i == 1 then blow(x.b, function() return false end, { pets = true }) end
	end
	act(x, on, 0.9, function(k, c, t) land(c, k, t, 0.9) end)
end
-- jumps on the player it looks at and back home
function DO.Leap(x: any, on: () -> boolean)
	local to = (x.at - x.foot) * V(1, 0, 1)
	if to.Magnitude > 58 then to = to.Unit * 58 end
	local goal = x.foot + to
	local g = Pets.ground(goal + V(0, 6, 0))
	goal = V(goal.X, if g and math.abs(g - x.foot.Y) < 14 then g else x.foot.Y, goal.Z)
	local R, b = 17, x.b
	disc(goal + V(0, 0.25, 0), R, 1.75)
	Mob.roar(x.b, x.roar, 1.2, 0.8 * x.v)
	if not act(x, on, 0.65, function(k, c, t) -- crouches and trembles before the jump
		local w = smooth(k * 1.4)
		c.y -= 1.35 * w; c.z -= 1.1 * w; c.nod += 0.14 * w; c.hx -= 0.3 * w; c.tail += 0.5 * w; c.wing -= 0.35 * w; c.y += 0.07 * sin(t * 42) * w
		c.bl -= 0.35 * w; c.br -= 0.35 * w; c.fl += 0.3 * w; c.fr += 0.3 * w
	end) then return end
	Fx.sound("jump", 0.55, x.v); Fx.sound("pass", 1.3, 0.8 * x.v)
	local function hop(from: Vector3, dest: Vector3, time: number, high: number, back: boolean?): boolean
		return act(x, on, time, function(k, c, t)
			b.shift = (from:Lerp(dest, k) - x.foot) + V(0, high * 4 * k * (1 - k), 0)
			-- stretched on the way up, legs pulled in at the top, paws forward on the way down
			local mid = sin(k * pi)
			c.nod += -0.5 * (1 - k) + 0.34 * k
			c.fl -= 1.15 * (1 - k) + 0.75 * k - 0.5 * mid; c.fr -= 1.0 * (1 - k) + 0.85 * k - 0.5 * mid
			c.bl += 1.1 * (1 - k) - 0.5 * k; c.br += 1.0 * (1 - k) - 0.4 * k
			c.hx += -0.35 * (1 - k) + 0.4 * k; c.tail += 0.5 * sin(k * 9); c.wing += 0.7 + 0.5 * sin(t * 18)
			if back then c.turn += pi * bump(k, -0.45, 0.4, 1.02) end
		end)
	end
	if not hop(x.foot, goal, 1.1, 30) then return end
	b.shift = goal - x.foot
	slam(x, goal, 1)
	blow(b, function(p) return flat(p, goal) < R end, { over = 2.6, push = 34 })
	if not act(x, on, 0.8, function(k, c, t) land(c, k, t, 1.1); c.turn += pi * smooth((k - 0.55) / 0.45) * 0.5 end) then return end
	Fx.sound("jump", 0.6, 0.7 * x.v)
	if not hop(goal, x.foot, 1.05, 20, true) then return end
	b.shift = nil
	Fx.sound("boom", 1.3, 0.5 * x.v); Mob.feel(b, "step", 1.3)
	Fx.burst(x.foot + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 12, 16, 2.6, true)
	act(x, on, 0.6, function(k, c, t) land(c, k, t, 0.7) end)
end
-- runs over everything in a straight lane and back
function DO.Charge(x: any, on: () -> boolean)
	local to = (x.at - x.foot) * V(1, 0, 1)
	local dir = if to.Magnitude > 1 then to.Unit else x.b.cf.LookVector
	local L, W, b = 56, 15, x.b
	local dig = 0.1
	lane(x.foot + V(0, 0.25, 0), dir, L, W, 1.2)
	Mob.roar(b, x.roar, 1.25, 0.8 * x.v)
	if not act(x, on, 1.2, function(k, c, t) -- scrapes the ground
		local w = smooth(k * 2.5)
		c.z -= 1.7 * w; c.nod += 0.17 * w; c.hx += 0.5 * w; c.hz += 0.12 * sin(t * 9) * w; c.y -= 0.35 * w; c.y += 0.07 * sin(t * 40) * w
		c.fr -= (0.4 + 0.65 * sin(t * 11)) * w; c.tail += 0.4 * w; c.roll += 0.05 * sin(t * 11) * w
		if t > dig then dig = t + 0.55; Fx.sound("stones", 1.6, 0.5 * x.v); Fx.burst(x.foot + V(0, 0.6, 0) - dir * 3, Color3.fromRGB(214, 200, 170), 5, 14, 2.2, true) end
	end) then return end
	dig = 0
	Fx.sound("whoosh", 0.6, x.v); Fx.sound("rumble", 1.2, 0.9 * x.v)
	local hit = false
	local function run(from: number, dest: number, time: number): boolean
		return act(x, on, time, function(k, c, t)
			local d = from + (dest - from) * smooth(k)
			b.shift = dir * d
			if dest > from then -- a gallop: the forelegs reach out together, then the hind legs; it brakes at the end
				local g, brake = d * 0.34, smooth((k - 0.72) / 0.28) -- the stride follows the ground
				c.nod += (0.16 + 0.13 * sin(g)) * (1 - brake) - 0.3 * brake
				c.fl -= (0.95 * sin(g)) * (1 - brake) + 0.75 * brake; c.fr -= (0.95 * sin(g + 0.5)) * (1 - brake) + 0.6 * brake
				c.bl += 0.95 * sin(g + 0.9) * (1 - brake) - 0.5 * brake; c.br += 0.95 * sin(g + 1.4) * (1 - brake) - 0.4 * brake
				if t > dig then dig = t + 0.15; Mob.feel(b, "step", 1.2) end
				c.y += 0.75 * math.abs(sin(g / 2)) * (1 - brake) - 0.5 * brake; c.hx += 0.4 * (1 - brake); c.tail += 0.5
			else -- turns around and trots home, then faces the players again
				-- turns on its hind legs first, trots home and turns to the players again. The stride follows the ground, so no foot slides
				local round, home = smooth(k / 0.3), smooth((k - 0.74) / 0.26)
				c.turn += pi * (round + home)
				local lift = sin(round * pi) + sin(home * pi)
				c.nod -= 0.24 * lift; c.y += 0.7 * lift; c.fl -= 0.55 * lift; c.fr -= 0.7 * lift; c.roll += 0.08 * sin(round * pi) - 0.08 * sin(home * pi)
				local pace = math.min(4.4 * k * (1 - k), 1)
				local a = (from - d) * 0.36
				local g = sin(a) * pace
				c.fl -= 0.62 * g; c.br -= 0.62 * g; c.fr += 0.62 * g; c.bl += 0.62 * g
				c.y += 0.4 * math.abs(cos(a)) * pace; c.hx += 0.09 * sin(2 * a) * pace + 0.1 * pace; c.roll += 0.045 * g; c.tail += 0.2 * sin(a) * pace
				local foot = math.floor(a / pi)
				if foot ~= dig and pace > 0.3 then dig = foot; Mob.feel(b, "step", 0.6) end
			end
			if dest > from and not hit then
				hit = blow(b, function(p) local q = p - x.foot; local along = q.X * dir.X + q.Z * dir.Z; return math.abs(along - d) < 9 and math.abs(q.X * dir.Z - q.Z * dir.X) < W / 2 end, { push = 52 })
				if math.random() < 0.4 then Fx.burst(x.foot + dir * (d - 6) + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 3, 10, 3, true) end
			end
		end)
	end
	if not run(0, L - 9, 0.75) then return end
	Fx.sound("smash", 0.8, x.v); Fx.sound("stones", 1, 0.6 * x.v); Fx.shake(0.7 * x.v)
	if not act(x, on, 0.45, function(k, c, t) land(c, k, t, 0.8) end) then return end
	dig = 0
	if not run(L - 9, 0, 2.3) then return end
	b.shift = nil
end
-- rocks (or crystals, ice, burning stones, stars of light) fall on the places where the players stand
function DO.Rain(x: any, on: () -> boolean)
	Mob.roar(x.b, x.roar, 1, x.v)
	local rng, spots = Random.new(x.seed), {}
	for _, p in Players:GetPlayers() do
		local r = bodyOf(p)
		if r and flat(r.Position, x.foot) < 95 then
			table.insert(spots, r)
		end
	end
	table.sort(spots, function(a, b) return a.Parent.Name < b.Parent.Name end) -- the same order on every screen
	task.spawn(function()
		for i = 1, 10 do
			if not on() then return end
			for n = 1, math.min(#spots, 4) do -- four at a time; when more players are here, they take turns
				local r = spots[if #spots > 4 then ((i - 1) * 4 + n - 1) % #spots + 1 else n]
				local a, d = rng:NextNumber() * 2 * pi, if i % 3 == 1 then 0 else 7 + 15 * rng:NextNumber()
				if not r.Parent then continue end
				local at = r.Position + V(cos(a) * d, 0, sin(a) * d)
				at = V(at.X, Pets.ground(at) or x.foot.Y, at.Z)
				local R = 6.5
				disc(at + V(0, 0.25, 0), R, 1.15)
				task.delay(0.55, function()
					if not on() then return end
					local tint = Color3.fromHex(x.b.foe.chip):Lerp(x.color, 0.35)
					local p = Fx.cube(tint)
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					p.Size, p.Parent = V(5, 5, 5), workspace.CurrentCamera
					Fx.run(0.6, function(k) p.CFrame = CF(at + V(8 * (1 - k), 2 + 90 * (1 - k * k), 0)) * A(k * 5 + i, i, k * 3) end)
					p:Destroy()
					local v = M.loud(at)
					Fx.sound("rock", 0.85 + 0.3 * (i % 3) / 2, 0.9 * v)
					Fx.chips(at + V(0, 1.5, 0), tint, 8, 34, 1.5)
					Fx.burst(at + V(0, 1, 0), x.color, 10, 20, 1.3)
					Mob.ring(at + V(0, 0.3, 0), x.color, 20)
					Fx.shake(0.35 * v)
					blow(x.b, function(q) return flat(q, at) < R end, {})
				end)
			end
			task.wait(0.27)
		end
	end)
	local step = 0
	act(x, on, 3.4, function(k, c, t)
		local w = bump(k, 0, 0.18, 1)
		-- roars at the sky and calls the stones down: a heavy step for every wave
		local beat = math.abs(sin(t * 4.6))
		c.nod -= (0.2 + 0.14 * beat) * w; c.hx -= (0.4 + 0.15 * beat) * w; c.hz += 0.09 * sin(t * 30) * w; c.wing += (0.4 + 0.7 * beat) * w
		c[if sin(t * 4.6) > 0 then "fr" else "fl"] -= 1.1 * w * beat
		c.y += 0.5 * beat * w; c.roll += 0.07 * sin(t * 4.6) * w; c.tail += 0.4 * w * sin(t * 6)
		if t > step then step = t + pi / 4.6; if t > 0.3 then Fx.sound("thump", 0.5, 0.6 * x.v) end end
	end)
end
-- a roar that throws everybody back
function DO.Roar(x: any, on: () -> boolean)
	local R = 42
	if not act(x, on, 0.8, function(k, c, t) -- breathes in: low, small, wings folded
		local w = smooth(k)
		c.nod += 0.2 * w; c.hx += 0.45 * w; c.z -= 1.3 * w; c.y -= 0.7 * w; c.wing -= 0.45 * w; c.tail -= 0.3 * w; c.y += 0.05 * sin(t * 38) * w
		c.fl += 0.25 * w; c.fr += 0.25 * w
	end) then return end
	Mob.roar(x.b, x.roar, 0.85, 1.3 * x.v, true); Fx.sound("sonic", 1.1, 0.7 * x.v)
	Fx.shake(0.9 * x.v)
	for i = 0, 3 do task.delay(i * 0.16, function() if on() then Vfx.ring(x.foot + V(0, (3 + i) * x.s, 0), x.color, R * 1.6) end end) end
	blow(x.b, function(p) return flat(p, x.foot) < R end, { soft = true, pets = true, push = 78 })
	act(x, on, 1.6, function(k, c, t)
		local w = 1 - smooth((k - 0.62) / 0.38)
		c.nod -= 0.2 * w; c.hx -= 0.55 * w; c.hz += 0.12 * sin(t * 44) * w; c.hy += 0.4 * sin(t * 5) * w; c.z += 1.3 * w; c.y += 0.6 * w
		c.wing += (1.1 + 0.25 * sin(t * 20)) * w; c.tail += (0.5 + 0.3 * sin(t * 13)) * w; c.roll += 0.03 * sin(t * 40) * w
		c.fl -= 0.45 * w; c.fr -= 0.35 * w; c.bl += 0.3 * w; c.br += 0.25 * w
	end)
end
-- turns around with everything it has
function DO.Spin(x: any, on: () -> boolean)
	local R = 26
	disc(x.foot + V(0, 0.25, 0), R, 1.1)
	Mob.roar(x.b, x.roar, 1.2, 0.8 * x.v)
	if not act(x, on, 1.1, function(k, c, t) -- winds itself up like a spring
		local w = smooth(k)
		c.turn -= 1.1 * w; c.y -= 0.8 * w; c.hy += 0.55 * w; c.tail -= 0.5 * w; c.roll += 0.12 * w; c.flz -= 0.2 * w; c.frz += 0.2 * w; c.y += 0.06 * sin(t * 40) * w
	end) then return end
	local hit, last, n = false, 0, 0
	act(x, on, 1.7, function(k, c, t)
		c.turn += -1.1 + (1.1 + 8 * pi) * smooth(k)
		c.roll += 0.1 * sin(k * 8 * pi) * sin(k * pi)
		c.fl -= 0.9; c.fr -= 0.9; c.flz += 0.5; c.frz -= 0.5; c.tail += 0.3; c.wing += 0.8
		c.y += 0.8 * sin(k * pi)
		if t > last then
			last = t + 0.22
			n += 1
			if n % 2 == 1 then Fx.sound("whoosh", 0.8 + 0.3 * sin(k * pi), 0.5 * x.v) end
			Mob.ring(x.foot + V(0, 2.5, 0), x.color, R * 2)
			Fx.burst(x.foot + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 5, 26, 3, true)
		end
		if not hit and k > 0.12 and k < 0.9 then hit = blow(x.b, function(p) return flat(p, x.foot) < R end, { push = 60 }) end
	end)
	Fx.sound("dizzy", 0.8, 0.5 * x.v)
	act(x, on, 1, function(k, c, t) -- it is dizzy itself for a moment
		local w = 1 - smooth(k)
		c.roll += 0.2 * sin(t * 8) * w; c.nod += 0.1 * cos(t * 8) * w; c.hz += 0.4 * sin(t * 8 + 1) * w; c.fl -= 0.25 * sin(t * 8) * w; c.fr += 0.25 * sin(t * 8) * w; c.y -= 0.4 * w
	end)
end
-- a breath that sweeps from one side to the other
-- a stream of fire: studded blocks of flame tumble out of the mouth, grow, roll over the ground to the end of the red field and burn out dark
local HOT = { Color3.fromRGB(255, 226, 92), Color3.fromRGB(255, 160, 32), Color3.fromRGB(255, 92, 22) }
local function stream(b: any, foot: Vector3, L: number, dir: () -> Vector3): (() -> ())
	local pool, live, going, left = {}, {}, true, 0
	for i = 1, if Fx.low then 20 else 48 do
		local p = Mesh.cube(HOT[i % 3 + 1])
		if p then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material, p.Transparency, p.Size, p.Parent = Enum.Material.SmoothPlastic, 1, V(1, 1, 1), workspace.CurrentCamera
			table.insert(pool, p)
		end
	end
	local rng, link = Random.new(), nil :: any
	link = game:GetService("RunService").RenderStepped:Connect(function(dt: number)
		left += dt
		while going and b.mouth and left > 0.017 do
			left -= 0.017
			local p = table.remove(pool)
			if not p then left = 0 break end
			local d = dir()
			local side = V(-d.Z, 0, d.X)
			table.insert(live, { p = p, a = b.mouth, t = os.clock(), to = foot + d * L * rng:NextNumber(0.8, 1) + side * rng:NextNumber(-7, 7) + V(0, 1.6, 0), s = rng:NextNumber(0.75, 1.25), r = CFrame.fromOrientation(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), v = rng:NextNumber(-7, 7) })
		end
		for i = #live, 1, -1 do
			local q = live[i]
			local k = (os.clock() - q.t) / 0.72
			if k >= 1 then
				q.p.Transparency = 1; table.insert(pool, q.p); table.remove(live, i)
			else
				local e = 1 - (1 - k) ^ 1.5
				local at = q.a:Lerp(q.to, e)
				at = V(at.X, q.a.Y + (q.to.Y - q.a.Y) * math.min(1, e * 1.5) + 3 * k * k, at.Z) -- it meets the ground after two thirds and rises at the end
				local z = (0.9 + 3.6 * math.min(1, k * 1.7)) * q.s * (if k > 0.65 then 1 - ((k - 0.65) / 0.35) ^ 2 * 0.96 else 1) -- burns down to nothing
				q.p.Size, q.p.CFrame = V(z, z, z), CF(at) * q.r * A(q.v * k, 0, q.v * k * 0.6)
				q.p.Transparency = 0
			end
		end
		if not going and #live == 0 then
			link:Disconnect()
			for _, p in pool do p:Destroy() end
		end
	end)
	return function() going = false end
end
function DO.Breath(x: any, on: () -> boolean)
	local L, b = 44, x.b
	local to = b.cf:PointToObjectSpace(x.at)
	local yaw = math.atan2(to.X, to.Z)
	local function dir(q: number): Vector3 return b.cf:VectorToWorldSpace(V(sin(yaw + q), 0, cos(yaw + q))) end
	for i = -1, 1 do lane(x.foot + V(0, 0.25, 0), dir(i * 0.5), L, 13, 1.2) end
	Fx.sound("rise", 1.2, 0.6 * x.v)
	if not act(x, on, 1.2, function(k, c, t) -- sucks the air in, the chest rises
		local w = smooth(k)
		c.turn -= 0.7 * w; c.hx -= 0.65 * w; c.nod -= 0.28 * w; c.wing += 0.9 * w; c.z -= 1.2 * w; c.y += 0.7 * w; c.tail += 0.4 * w; c.fl -= 0.35 * w; c.fr -= 0.35 * w; c.hz += 0.05 * sin(t * 34) * w
	end) then return end
	local set, stop = Fx.loop("flame")
	set(1.4 * x.v, 0.8)
	Mob.roar(b, x.roar, 1, 0.8 * x.v)
	local hit, now = false, -0.7
	b.mouth = nil
	local quiet = stream(b, x.foot, L, function() return dir(now) end)
	act(x, on, 1.9, function(k, c, t)
		local q = -0.7 + 1.4 * smooth(k)
		now = q
		c.turn += q; c.hy += 0.25 * sin(k * 9); c.hx += 0.2 + 0.06 * sin(t * 31); c.nod += 0.14; c.fire = 1; c.wing += 0.6 + 0.3 * sin(t * 9)
		c.z += 0.9 - 0.5 * k; c.y -= 0.4; c.tail += 0.4 * sin(t * 6); c.fl -= 0.3; c.br += 0.3
		if not hit and k > 0.08 then
			local d = dir(q)
			hit = blow(b, function(p) local o = (p - x.foot) * V(1, 0, 1); return o.Magnitude < L and o.Magnitude > 1 and o.Unit:Dot(d) > 0.95 end, { push = 22 })
		end
	end)
	stop(0.3)
	quiet()
	Fx.sound("steam", 1, 0.4 * x.v)
	act(x, on, 0.7, function(k, c, t) land(c, k, t, 0.6) end)
end
M.List = DO

local ROAR = { "roar1", "roar2", "howl", "roar3", "roar4" }
function M.roar(world: number): string return ROAR[world] or "roar1" end
function M.play(b: any, kind: string, who: Player?, seed: number)
	local f = DO[kind]
	if not f or not b.alive or not b.parts or b.held or b.busy then return end
	local parts, root = b.parts, who and bodyOf(who)
	local function on(): boolean return b.alive == true and b.parts == parts end
	b.busy = true
	local foot = b.cf.Position
	b.aim = if root then root.Position else M.eyes(b) or foot + b.cf.LookVector * 20
	local x = { b = b, foot = foot, s = b.s, color = Color3.fromHex(b.foe.light), v = M.loud(foot), at = b.aim, seed = seed, roar = M.roar(World.id) }
	b.won = nil
	Mob.feel(b, "wind", 1.2)
	local ok, err = pcall(f, x, on)
	if ok and on() then
		if b.won then -- it got me: it laughs with its whole body
			Mob.grunt(b, 0.8)
			act(x, on, 1.25, function(k, c, t)
				local w = bump(k, 0, 0.12, 1.001)
				local beat = math.abs(sin(t * 13))
				c.nod -= (0.2 + 0.1 * beat) * w; c.hx -= (0.35 + 0.3 * beat) * w; c.y += 0.7 * beat * w; c.hz += 0.15 * sin(t * 6.5) * w
				c.wing += 0.9 * beat * w; c.tail += 0.6 * sin(t * 13) * w; c.fr -= 0.7 * beat * w
			end)
		else -- it calms down: breathes out deeply, shakes its head, stamps once with a hoof and stands proudly again
			Mob.feel(b, "rest", 0.7)
			local stamp = false
			act(x, on, 1.5, function(k, c, t)
				local out, shake, foot = bump(k, 0, 0.22, 0.55), bump(k, 0.28, 0.45, 0.68), bump(k, 0.6, 0.76, 0.88)
				local proud = bump(k, 0.62, 0.85, 1.001)
				c.y -= 0.35 * out; c.hx += 0.38 * out - 0.24 * proud; c.nod += 0.07 * out - 0.05 * proud; c.wing -= 0.3 * out; c.tail -= 0.2 * out
				c.hz += 0.24 * sin(t * 15) * shake; c.hy += 0.18 * sin(t * 15 + 0.8) * shake; c.wing += 0.5 * shake + 0.35 * proud; c.roll += 0.03 * sin(t * 15) * shake
				c.fr -= 0.75 * foot; c.tail += 0.25 * proud
				if not stamp and k > 0.87 then stamp = true; Mob.feel(b, "step", 0.8); Fx.burst(x.foot + V(0, 0.5, 0) + b.cf.LookVector * 3 * x.s, Color3.fromRGB(214, 200, 170), 5, 9, 1.8, true) end
			end)
		end
	end
	if not ok then warn("[Boss] " .. kind .. ": " .. tostring(err)) end
	b.busy, b.move, b.shift, b.aim = nil, nil, nil, nil
end
return M
