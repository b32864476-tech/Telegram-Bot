--!strict
-- Enemies walk around their place, now and then one hunts a player who is near, and it steps back and fights the pets as soon as they come.
-- Where an enemy wanders is counted from the clock of the server, so everybody sees about the same. Whom it hunts is decided by the server (Hunt),
-- the player who is hunted tells it when a blow has reached him (Bite). The poses are in Mob.
local Players = game:GetService("Players")
local C = script.Parent
local Fx, World, Block, Kit = require(C.Fx), require(C.World), require(C.Block), require(C.ui.Kit)
local Shared = C.Parent.Shared
local Places, Config, Theme, L = require(Shared.Places), require(Shared.Config), require(Shared.Theme), require(Shared.Logic)
local me = Players.LocalPlayer
local V = Vector3.new
local H = Config.Hunt
local M = {}
M.gui = nil :: any
M.ground = nil :: any -- height of the ground at a point, see Pets
M.mine = nil :: any -- the enemy my pets fight with
M.free = nil :: any -- can the player be attacked now: no film, no window of the game that holds him
M.bite = nil :: any -- tells the server

local function body(p: Player): (BasePart?, Humanoid?)
	local c = p.Character
	if not c then return nil, nil end
	return c:FindFirstChild("HumanoidRootPart") :: BasePart?, c:FindFirstChildOfClass("Humanoid")
end
local function flat(v: Vector3): Vector3 return V(v.X, 0, v.Z) end
-- the server says: this enemy hunts p (nil: no more)
function M.hunt(i: number, p: Player?)
	local b = World.breaks[i]
	if not b or not b.foe then return end
	if not p then b.hunt = nil return end
	b.hunt = { p = p, at = os.clock() }
	if p == me and b.alive then
		Fx.number(b.cf.Position + V(0, 13 * b.s, 0), "!", Color3.fromRGB(255, 86, 60), 1.9)
		Fx.sound("notice", 0.7, 1.2)
	end
end
-- one body on its way to goal. returns false when something is in the way
local function go(b: any, r: any, goal: Vector3?, fast: number, dt: number, root: BasePart?): boolean
	local want = Vector3.zero
	if goal then
		local d = flat(goal - r.pos)
		if d.Magnitude > 0.5 then want = d.Unit * math.min(fast, d.Magnitude * 3) end
	end
	r.pull += (want - r.v - r.pull) * (1 - math.exp(-dt * 14)) -- the push itself grows softly: no jerk when it starts, stops or turns back
	r.v += r.pull * (1 - math.exp(-dt * 6))
	local free = true
	if r.v.Magnitude > 0.15 then
		local new = r.pos + r.v * dt
		local wide = 3.1 * b.s
		local out, touch, side = Block.push(new, wide, 6 * b.s, goal or new, r.side, b)
		r.side = side
		if touch then
			new += out * math.min(1, dt * 12) + V(-touch.Z, 0, touch.X) * side * fast * dt * 0.75
			free = false
		end
		local y = if M.ground then M.ground(new) else nil
		local zone = Places.zone(World.data, new - Places.Offset[World.id])
		local ok = y ~= nil and math.abs(y - r.pos.Y) < 1.9 and not (World.sea and y < World.sea + 0.25) and (zone == b.zone or zone == r.zone)
		if ok and root and math.abs(root.Position.Y - new.Y) < 9 then -- it never walks into the player
			local d = flat(root.Position - new)
			if d.Magnitude < wide + 1.6 and flat(root.Position - r.pos).Magnitude > d.Magnitude then ok = false end
		end
		if ok then r.pos = V(new.X, r.pos.Y + ((y :: number) - r.pos.Y) * (1 - math.exp(-dt * 12)), new.Z) else r.v *= math.exp(-dt * 20); free = false end
	end
	return free
end
local function move(b: any, dt: number, clock: number, root: BasePart?)
	local now = os.clock()
	if not b.home then b.home = b.cf end
	local r = b.roam
	if not r then
		r = { pos = b.cf.Position, v = Vector3.zero, pull = Vector3.zero, side = 1, n = -1, dest = nil, stuck = 0, seed = b.i * 1.37 % 5, zone = Places.zone(World.data, b.home.Position - Places.Offset[World.id]) } -- some live just in front of the line of their zone
		b.roam = r
	end
	b.prey, b.face = nil, nil
	local pets = b.fight ~= nil and now - b.fight < 1.7
	local goal: Vector3?, fast = nil, H.walk * (0.75 + 0.1 * r.seed)
	local hunt = b.hunt
	if hunt then r.last = { p = hunt.p, at = now } end -- the server may end the hunt a moment before the pets are seen
	if pets or M.mine and M.mine() == b then
		b.hunt = nil
		if r.last then -- it leaves the owner alone, walks some steps back with its eyes on him, and then turns to the pets
			local who = body(r.last.p)
			if who and now - r.last.at < 1.2 and flat(r.pos - who.Position).Magnitude < 26 then
				local away = flat(r.pos - who.Position)
				r.back = { goal = r.pos + (if away.Magnitude > 0.2 then away.Unit else Vector3.zAxis) * H.back, till = now + 1.3, who = who }
			end
			r.last = nil
		end
		if r.back and now < r.back.till and r.back.who.Parent then
			goal, fast = r.back.goal, 12
			if now < r.back.till - 0.45 then b.face = r.back.who.Position end
		else r.back = nil end
		r.rest = now + 1.4
	elseif hunt then
		local who, hum = body(hunt.p)
		r.back, r.rest = nil, now + 1.8
		if who and hum and hum.Health > 0 and (hunt.p ~= me or not M.free or M.free()) then
			b.face = who.Position
			if now - hunt.at > 0.75 then -- first it only looks: the player sees what comes
				local d = flat(who.Position - r.pos).Magnitude
				local reach = 3.1 * b.s + (if string.find("crab spider scorpion", b.foe.act) then 6.5 else 4.6)
				if d < (if r.near then reach + 2.5 else reach) and math.abs(who.Position.Y - r.pos.Y) < 11 then
					r.near = true
					b.prey = { pos = who.Position - V(0, 3 * Config.BodyScale, 0), me = hunt.p == me }
				else
					r.near = false
					goal, fast = who.Position, H.run
				end
			end
		end
	else
		local every = 3.6 + r.seed * 0.5
		local n = math.floor((clock + b.i * 3.1) / every)
		if n ~= r.n then
			r.n, r.stuck = n, 0
			local rnd = Random.new(b.i * 7919 + n % 100000)
			local a, far = rnd:NextNumber(0, 2 * math.pi), rnd:NextNumber(0.35, 1) * H.roam
			r.dest = if rnd:NextNumber() < 0.07 then nil else b.home.Position + V(math.cos(a) * far, 0, math.sin(a) * far)
		end
		goal = r.dest
		if r.last then -- the player is gone: it looks after him for a moment
			local who = body(r.last.p)
			if who and now - r.last.at < 1.2 then b.face = who.Position else r.last = nil end
		end
		if flat(r.pos - b.home.Position).Magnitude > H.roam + 6 then goal, fast = b.home.Position, H.walk * 1.8 end
		if r.rest and now < r.rest then goal = nil else r.rest = nil end -- after a fight it stands and breathes before it walks on
	end
	if not go(b, r, goal, fast, dt, root) and not hunt then
		r.stuck += dt
		if r.stuck > 0.7 then r.dest = nil end
	end
	local v = r.v.Magnitude
	b.pace = (b.pace or 0) + (math.clamp(v / 9, 0, 2) - (b.pace or 0)) * (1 - math.exp(-dt * 8))
	if not b.face and v > 0.7 and not r.back then b.face = r.pos + r.v.Unit * 20 end
	if v > 0.7 and b.mob then b.way = if (b.cf.Rotation * CFrame.Angles(0, b.mob.yaw, 0)).LookVector:Dot(r.v.Unit) > 0.35 then -1 else 1 end -- the models look along +Z
	if (r.pos - b.cf.Position).Magnitude > 0.002 then
		b.cf = b.cf.Rotation + r.pos
		if b.aura then b.aura.CFrame = b.cf * b.auraAt end
		if b.wall and b.wallAt then
			b.wall.CFrame = b.cf * b.wallAt
			Block.move(b, b.wall.Position.X, b.wall.Position.Z)
		end
	end
end
local turn = 0
function M.step(dt: number, eye: Vector3)
	if not World.data or World.progress < 1 then return end
	local root = body(me)
	local clock = workspace:GetServerTimeNow()
	-- everybody who can be seen walks. Those far away are moved in every second or third picture only (b.lap: the time since the last one, Mob uses it too)
	local near, far = if Fx.low then 60 else 130, if Fx.low then 170 else 330
	World.rest(os.clock())
	turn += 1
	for i, b in World.breaks do
		if not b.foe or b.boss then continue end
		b.lap = nil
		if b.alive and b.parts and not b.grow and not b.held then
			local d = if b.hunt then 0 else (b.cf.Position - eye).Magnitude
			if d < far then
				b.late = (b.late or 0) + dt
				if d < near or (turn + i) % (if d < near * 1.7 then 2 else 3) == 0 then
					b.lap, b.late = math.min(b.late, 0.1), 0
					move(b, b.lap, clock, root)
				end
				continue
			end
		end
		b.prey, b.pace, b.face, b.late = nil, 0, nil, nil
	end
end
-- a blow of an enemy lands (from Mob): does it still reach me?
function M.struck(b: any)
	local root, hum = body(me)
	if not root or not hum or hum.Health <= 0 or not b.hunt or b.hunt.p ~= me or M.free and not M.free() then return end
	if flat(root.Position - b.cf.Position).Magnitude > 3.1 * b.s + 10.5 or root.Position.Y - b.cf.Position.Y > 9 then return end -- he has run or jumped away
	if M.bite then M.bite(b.i) end
	local away = flat(root.Position - b.cf.Position)
	if away.Magnitude > 0.1 and not root.Anchored then root.AssemblyLinearVelocity = away.Unit * 24 + V(0, 17, 0) end
	Fx.shake(0.55)
end

-- ---------- the health of the player: a bar under the zone plate while he is hurt, a red edge with every blow, the end ----------
local bar: any, edge: any, shade: any = nil, nil, nil
local shown, told = 1, 0
local quiet = false -- a film is on: no bar over it
local function build()
	if bar or not M.gui then return end
	bar = Kit.bar(1, Theme.Red, "100 HP", { Name = "Life", Size = UDim2.fromOffset(300, 36), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), Visible = false, Parent = M.gui })
	Kit.new("UIScale", { Name = "Grow", Scale = 0, Parent = bar })
	Kit.icon("Heart", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(-20, -5), ZIndex = 5, Parent = bar })
	edge = Kit.new("Frame", { Name = "Hurt", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = M.gui })
	for i, q in { { 0, 0, 1, 0.13, 90 }, { 0, 0.87, 1, 0.13, 270 }, { 0, 0, 0.08, 1, 0 }, { 0.92, 0, 0.08, 1, 180 } } do
		local f = Kit.new("Frame", { Name = "E" .. i, BackgroundColor3 = Color3.fromRGB(230, 24, 40), BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromScale(q[1], q[2]), Size = UDim2.fromScale(q[3], q[4]), ZIndex = 0, Parent = edge })
		Kit.new("UIGradient", { Rotation = q[5], Transparency = NumberSequence.new(0, 1), Parent = f })
	end
end
function M.health(k: number, blow: boolean)
	build()
	if not bar then return end
	if blow then
		told = os.clock()
		for _, f in edge:GetChildren() do
			f.BackgroundTransparency = 0.45
			Fx.tween(f, 0.7, { BackgroundTransparency = 1 })
		end
		Fx.sound("thump", 0.8, 1.6)
	end
	shown = k
	Kit.fill(bar, k, 0.2)
	bar.Label.Text = math.ceil(k * 100) .. " HP"
	local on = k < 0.995 and k > 0 and not quiet
	if on and not bar.Visible then
		bar.Visible = true
		Fx.tween(bar.Grow, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	elseif not on and bar.Visible then
		Fx.tween(bar.Grow, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.4, function() if shown >= 0.995 or shown <= 0 or quiet then bar.Visible = false end end)
	end
end
function M.film(on: boolean)
	quiet = on
	if bar then M.health(shown, false) end
end
-- beaten: the picture gets dark, says what was lost, and opens again at the spawn
function M.fell(lost: number)
	if shade or not M.gui then return end
	for _, b in World.breaks do if b.hunt and b.hunt.p == me then b.hunt = nil end end
	shade = Kit.new("Frame", { Name = "Beaten", BackgroundColor3 = Color3.fromRGB(34, 6, 26), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 120), Position = UDim2.fromOffset(0, -60), ZIndex = 40, Parent = M.gui })
	local card = Kit.block(Theme.Red, { Look = "plate", Studs = 30, Size = UDim2.fromOffset(620, 250), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 41, Parent = shade })
	local pop = Kit.new("UIScale", { Scale = 0, Parent = card })
	Kit.icon("Heart", { Size = UDim2.fromOffset(120, 120), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(6, 10), Rotation = -14, ZIndex = 44, Parent = card })
	local a = Kit.text("OUCH!", 88, { FontFace = Theme.Round, Size = UDim2.new(1, 0, 0, 110), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 18), TextColor3 = Theme.Yellow, Outline = 7, ZIndex = 45, Parent = card })
	local row = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 92), ZIndex = 42, Parent = card }, { Kit.list(12, true, Enum.HorizontalAlignment.Center) })
	Kit.text("You lost " .. L.fmt(lost), 36, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, ZIndex = 42, Parent = row })
	Kit.icon("Coin", { Size = UDim2.fromOffset(56, 56), LayoutOrder = 2, ZIndex = 42, Parent = row })
	local tip = Kit.text("Send your pets when an enemy comes!", 24, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 176), ZIndex = 42, Parent = card })
	local grow = Kit.new("UIScale", { Scale = 0, Parent = a })
	local grow2 = Kit.new("UIScale", { Scale = 0, Parent = row })
	local grow3 = Kit.new("UIScale", { Scale = 0, Parent = tip })
	Fx.sound("boom", 0.7, 0.6)
	Fx.tween(shade, 0.6, { BackgroundTransparency = 0.5 })
	Fx.tween(pop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	Fx.tween(grow, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.35, function() Fx.tween(grow2, 0.45, { Scale = 1 }, Enum.EasingStyle.Back) end)
	task.delay(0.4, function() Fx.tween(grow3, 0.45, { Scale = 1 }, Enum.EasingStyle.Back) end)
	local f = shade
	task.delay(3.1, function()
		Fx.tween(f, 0.6, { BackgroundTransparency = 1 })
		for _, g in { pop } do Fx.tween(g, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end
		task.wait(0.65)
		f:Destroy()
		shade = nil
		M.health(1, false)
	end)
end
return M
