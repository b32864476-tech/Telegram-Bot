--!strict
-- What a boss does with the people around it. The server only says what comes and who is meant (Config.BossActs); every client shows it
-- and decides for its own player and pets. Everything is announced on the ground in red, so it can be dodged: walk out of it or jump over a wave.
local Players = game:GetService("Players")
local Fx, Vfx, Mob, Pets, World, Body = require(script.Parent.Fx), require(script.Parent.Vfx), require(script.Parent.Mob), require(script.Parent.Pets), require(script.Parent.World), require(script.Parent.Body)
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
function M.loud(at: Vector3): number return clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 260, 0.3, 1) end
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
local function stars(time: number, where: () -> Vector3?, r: number, size: number)
	task.spawn(function()
		local list = {}
		for i = 1, 4 do
			local p = if Fx.star then Fx.star:Clone() else Instance.new("Part") :: BasePart
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color = true, false, false, false, false, Enum.Material.SmoothPlastic, Color3.fromRGB(255, 214, 40)
			p.Parent = workspace.CurrentCamera
			list[i] = p
		end
		Fx.run(time, function(k)
			local at, t = where(), os.clock()
			local s = size * math.min(k * 8, 1, (1 - k) * 6) + 0.05
			for i, p in list do
				local a = t * 5 + i * pi / 2
				p.Size = V(0.32, 1, 1) * s
				p.CFrame = CF((at or V(0, -500, 0)) + V(cos(a) * r, 0.25 * sin(t * 7 + i), sin(a) * r)) * A(0, -a, 0)
			end
		end)
		for _, p in list do p:Destroy() end
	end)
end
-- full: the player cannot walk either. Shown for everybody, my own body is also held
function M.stun(p: Player, full: boolean)
	local char, root = p.Character, bodyOf(p)
	if not char or not root then return end
	Pets.dizzy[p] = os.clock() + M.STUN
	for i, x in Pets.team(p) do
		if i <= (if Fx.low then 2 else 6) then stars(M.STUN, function() return x.pos + V(0, x.rig.height + 1.2, 0) end, math.max(x.rig.wide * 0.45, 1), 1) end
	end
	if not full then return end
	local size = char:GetScale()
	stars(M.STUN, function() return if root.Parent then root.Position + V(0, 3.1 * size, 0) else nil end, 1.5 * size, 0.9 * size)
	local first = (till[p] or 0) < os.clock()
	till[p] = os.clock() + M.STUN
	if p ~= me then
		local f = { arms = 0.15, legs = 0, head = 0.5, wave = 0.16, k = 0, low = 0.25 }
		if not Body.others[char] then
			Body.others[char] = f
			task.spawn(function()
				Fx.run(M.STUN, function(k) f.k = math.min(k * 10, 1, (1 - k) * 6) end)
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
	local f: any = { arms = 0.15, legs = 0, head = 0.5, wave = 0.16, k = 0, low = 0.25 }
	if not Body.fly then Body.fly = f end
	task.spawn(function()
		local start = os.clock()
		while os.clock() < till[me] and hum.Parent do
			if hum.WalkSpeed > 0 then speed = hum.WalkSpeed; hum.WalkSpeed = 0 end -- the server may change it meanwhile
			hum.JumpPower = 0
			f.k = math.min((os.clock() - start) * 6, 1, (till[me] - os.clock()) * 4)
			game:GetService("RunService").RenderStepped:Wait()
		end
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
	Mob.ring(at + V(0, 0.4, 0), x.color, 40 * power * 1.6)
	Fx.burst(at + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 26, 20, 3, true)
	Fx.chips(at + V(0, 1, 0), Color3.fromHex(x.b.foe.chip), 10, 40, 1.6)
	Fx.sound("boom", 0.85, 1.1 * x.v); Fx.sound("stones", 1, 0.7 * x.v)
	Fx.shake(1.1 * x.v)
end
-- up on the hind legs, k 0..1
local function rear(c: any, up: number, t: number)
	c.nod -= 0.6 * up; c.y += 2 * up; c.hx += 0.3 * up
	c.fl -= (1 + 0.4 * sin(t * 20)) * up; c.fr -= (1 - 0.4 * sin(t * 20)) * up; c.bl += 0.5 * up; c.br += 0.5 * up
	c.wing += 0.7 * up
end
-- the big stomp: everybody near it who stands on the ground is dizzy, and all pets that attack it
function DO.Stomp(x: any, on: () -> boolean)
	local R = 34
	disc(x.foot + V(0, 0.25, 0), R, 1.35)
	Fx.sound(x.roar, 1.1, 0.9 * x.v)
	if not act(x, on, 1.35, function(k, c, t) rear(c, bump(k, 0, 0.72, 1.001) * (if k > 0.94 then 0.4 else 1), t) end) then return end
	slam(x, x.foot, 1.3)
	blow(x.b, function(p) return flat(p, x.foot) < R end, { over = 2.6, pets = true, push = 26 })
	act(x, on, 0.5, function(k, c) c.y -= 0.5 * (1 - k); c.hx += 0.3 * (1 - k) end)
end
-- three stomps, each sends a wave over the ground: jump over it
function DO.Quake(x: any, on: () -> boolean)
	Fx.sound("rumble", 1, 0.8 * x.v)
	for i = 1, 3 do
		if not act(x, on, if i == 1 then 1.1 else 0.75, function(k, c, t) rear(c, 0.75 * bump(k, 0, 0.7, 1.001), t) end) then return end
		Vfx.blast(x.foot, x.color, 0.7, false)
		Fx.sound("boom", 0.9 + 0.12 * i, 0.9 * x.v); Fx.shake(0.7 * x.v)
		task.spawn(function() -- the wave: a ring of stones that jump up one after another
			local hit, ring = false, {}
			for q = 1, if Fx.low then 14 else 28 do
				local p = if Fx.cube then Fx.cube:Clone() else Instance.new("Part") :: BasePart
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color = true, false, false, false, false, Enum.Material.SmoothPlastic, if q % 2 == 0 then x.color else Color3.fromHex(x.b.foe.chip)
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
	act(x, on, 0.6, function() end)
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
	Fx.sound("tear", 1.6, 0.15 * x.v)
	if not act(x, on, 0.65, function(k, c) c.y -= 1.1 * smooth(k); c.nod += 0.12 * smooth(k) end) then return end
	Fx.sound("jump", 0.55, x.v); Fx.sound("pass", 1.3, 0.8 * x.v)
	local function hop(from: Vector3, dest: Vector3, time: number, high: number): boolean
		return act(x, on, time, function(k, c, t)
			b.shift = (from:Lerp(dest, k) - x.foot) + V(0, high * 4 * k * (1 - k), 0)
			c.nod += -0.4 * (1 - k) + 0.25 * k
			c.fl -= 0.8; c.fr -= 0.8; c.bl += 0.7; c.br += 0.7; c.wing += 0.6 + 0.4 * sin(t * 22)
		end)
	end
	if not hop(x.foot, goal, 1.1, 30) then return end
	b.shift = goal - x.foot
	slam(x, goal, 1)
	blow(b, function(p) return flat(p, goal) < R end, { over = 2.6, push = 34 })
	if not act(x, on, 0.55, function(k, c) c.y -= 0.6 * (1 - k); c.hx += 0.3 * (1 - k) end) then return end
	if not hop(goal, x.foot, 0.8, 18) then return end
	b.shift = nil
	Fx.sound("boom", 1.3, 0.5 * x.v)
end
-- runs over everything in a straight lane and back
function DO.Charge(x: any, on: () -> boolean)
	local to = (x.at - x.foot) * V(1, 0, 1)
	local dir = if to.Magnitude > 1 then to.Unit else x.b.cf.LookVector
	local L, W, b = 56, 15, x.b
	lane(x.foot + V(0, 0.25, 0), dir, L, W, 1.2)
	Fx.sound(x.roar, 1.25, 0.8 * x.v)
	if not act(x, on, 1.2, function(k, c, t) -- scrapes the ground
		c.z -= 1.4 * smooth(k * 2); c.nod += 0.16; c.hx += 0.45; c.fr -= 0.35 + 0.5 * sin(t * 13); c.y += 0.08 * sin(t * 40)
	end) then return end
	Fx.sound("whoosh", 0.6, x.v); Fx.sound("rumble", 1.2, 0.9 * x.v)
	local hit = false
	local function run(from: number, dest: number, time: number): boolean
		return act(x, on, time, function(k, c, t)
			local d = from + (dest - from) * smooth(k)
			b.shift = dir * d
			c.nod += if dest > from then 0.16 else -0.05
			c.fl -= 0.9 * sin(t * 17); c.fr += 0.9 * sin(t * 17); c.bl += 0.9 * sin(t * 17); c.br -= 0.9 * sin(t * 17)
			c.y += 0.4 * math.abs(sin(t * 17))
			if dest > from and not hit then
				hit = blow(b, function(p) local q = p - x.foot; local along = q.X * dir.X + q.Z * dir.Z; return math.abs(along - d) < 9 and math.abs(q.X * dir.Z - q.Z * dir.X) < W / 2 end, { push = 52 })
				if math.random() < 0.4 then Fx.burst(x.foot + dir * (d - 6) + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 3, 10, 3, true) end
			end
		end)
	end
	if not run(0, L - 9, 0.75) then return end
	Fx.sound("smash", 0.8, x.v); Fx.shake(0.7 * x.v)
	if not run(L - 9, 0, 1.3) then return end
	b.shift = nil
end
-- rocks (or crystals, ice, burning stones, stars of light) fall on the places where the players stand
function DO.Rain(x: any, on: () -> boolean)
	Fx.sound(x.roar, 1, x.v)
	local rng, spots = Random.new(x.seed), {}
	for _, p in Players:GetPlayers() do
		local r = bodyOf(p)
		if r and flat(r.Position, x.foot) < 95 then
			table.insert(spots, r)
		end
	end
	task.spawn(function()
		for i = 1, 10 do
			if not on() then return end
			for n, r in spots do
				local a, d = rng:NextNumber() * 2 * pi, if i % 3 == 1 then 0 else 7 + 15 * rng:NextNumber()
				if n > 4 or not r.Parent then continue end
				local at = r.Position + V(cos(a) * d, 0, sin(a) * d)
				at = V(at.X, Pets.ground(at) or x.foot.Y, at.Z)
				local R = 6.5
				disc(at + V(0, 0.25, 0), R, 1.15)
				task.delay(0.55, function()
					if not on() then return end
					local p = if Fx.cube then Fx.cube:Clone() else Instance.new("Part") :: BasePart
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Color = true, false, false, false, Enum.Material.SmoothPlastic, Color3.fromHex(x.b.foe.chip):Lerp(x.color, 0.35)
					p.Size, p.Parent = V(5, 5, 5), workspace.CurrentCamera
					Fx.run(0.6, function(k) p.CFrame = CF(at + V(8 * (1 - k), 2 + 90 * (1 - k * k), 0)) * A(k * 5 + i, i, k * 3) end)
					p:Destroy()
					local v = M.loud(at)
					Fx.sound("rock", 0.85 + 0.3 * (i % 3) / 2, 0.9 * v)
					Fx.chips(at + V(0, 1.5, 0), p.Color, 8, 34, 1.5)
					Fx.burst(at + V(0, 1, 0), x.color, 10, 20, 1.3)
					Mob.ring(at + V(0, 0.3, 0), x.color, 20)
					Fx.shake(0.35 * v)
					blow(x.b, function(q) return flat(q, at) < R end, {})
				end)
			end
			task.wait(0.27)
		end
	end)
	act(x, on, 3.4, function(k, c, t)
		local w = bump(k, 0, 0.18, 1)
		c.nod -= 0.22 * w; c.hx -= 0.45 * w; c.hz += 0.09 * sin(t * 30) * w; c.wing += 0.6 * w
		c.fr -= 0.5 * w * math.abs(sin(t * 9))
	end)
end
-- a roar that throws everybody back
function DO.Roar(x: any, on: () -> boolean)
	local R = 42
	if not act(x, on, 0.7, function(k, c) c.nod += 0.16 * smooth(k); c.hx += 0.35 * smooth(k); c.z -= smooth(k) end) then return end
	Fx.sound(x.roar, 0.85, 1.4 * x.v); Fx.sound("sonic", 1.1, 0.7 * x.v)
	Fx.shake(0.9 * x.v)
	for i = 0, 3 do task.delay(i * 0.16, function() if on() then Vfx.ring(x.foot + V(0, (3 + i) * x.s, 0), x.color, R * 1.6) end end) end
	blow(x.b, function(p) return flat(p, x.foot) < R end, { soft = true, pets = true, push = 78 })
	act(x, on, 1.2, function(k, c, t)
		local w = 1 - smooth((k - 0.6) / 0.4)
		c.nod -= 0.25 * w; c.hx -= 0.5 * w; c.hz += 0.1 * sin(t * 44) * w; c.z += 0.8 * w; c.wing += 0.8 * w; c.tail += 0.4 * w
	end)
end
-- turns around with everything it has
function DO.Spin(x: any, on: () -> boolean)
	local R = 26
	disc(x.foot + V(0, 0.25, 0), R, 1.1)
	Fx.sound("tear", 1.3, 0.15 * x.v)
	if not act(x, on, 1.1, function(k, c) c.turn -= 0.9 * smooth(k); c.y -= 0.5 * smooth(k) end) then return end
	local hit, last = false, 0
	act(x, on, 1.7, function(k, c, t)
		c.turn += -0.9 + (0.9 + 8 * pi) * smooth(k)
		c.fl -= 0.9; c.fr -= 0.9; c.flz += 0.5; c.frz -= 0.5; c.tail += 0.3; c.wing += 0.8
		c.y += 0.8 * sin(k * pi)
		if t > last then
			last = t + 0.22
			Fx.sound("whoosh", 0.8 + 0.3 * sin(k * pi), 0.7 * x.v)
			Mob.ring(x.foot + V(0, 2.5, 0), x.color, R * 2)
			Fx.burst(x.foot + V(0, 1, 0), Color3.fromRGB(214, 200, 170), 5, 26, 3, true)
		end
		if not hit and k > 0.12 and k < 0.9 then hit = blow(x.b, function(p) return flat(p, x.foot) < R end, { push = 60 }) end
	end)
end
-- a breath that sweeps from one side to the other
function DO.Breath(x: any, on: () -> boolean)
	local L, b = 44, x.b
	local to = b.cf:PointToObjectSpace(x.at)
	local yaw = math.atan2(to.X, to.Z)
	local function dir(q: number): Vector3 return b.cf:VectorToWorldSpace(V(sin(yaw + q), 0, cos(yaw + q))) end
	for i = -1, 1 do lane(x.foot + V(0, 0.25, 0), dir(i * 0.5), L, 13, 1.2) end
	Fx.sound("rise", 1.2, 0.7 * x.v)
	if not act(x, on, 1.2, function(k, c) c.turn -= 0.7 * smooth(k); c.hx -= 0.5 * smooth(k); c.nod -= 0.2 * smooth(k); c.wing += 0.6 * smooth(k) end) then return end
	local set, stop = Fx.loop("flame")
	set(1.4 * x.v, 0.8)
	Fx.sound(x.roar, 1, 0.8 * x.v)
	local hit = false
	act(x, on, 1.9, function(k, c)
		local q = -0.7 + 1.4 * smooth(k)
		c.turn += q; c.hx += 0.16; c.nod += 0.12; c.fire = 1; c.wing += 0.5
		if not hit and k > 0.08 then
			local d = dir(q)
			hit = blow(b, function(p) local o = (p - x.foot) * V(1, 0, 1); return o.Magnitude < L and o.Magnitude > 1 and o.Unit:Dot(d) > 0.95 end, { push = 22 })
		end
	end)
	stop(0.3)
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
	local ok, err = pcall(f, x, on)
	if not ok then warn("[Boss] " .. kind .. ": " .. tostring(err)) end
	b.busy, b.move, b.shift, b.aim = nil, nil, nil, nil
end
return M
