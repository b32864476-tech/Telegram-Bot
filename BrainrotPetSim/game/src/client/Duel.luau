--!strict
-- The film of a duel. The server has already played the fight (server/Duel): info.ev says who does what and when, here it is shown.
-- Everybody in the world sees the fight; the two players see it as a film with a camera. The bodies and the pets are the real ones, only borrowed.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Config, L, Theme = require(Shared.Config), require(Shared.Logic), require(Shared.Theme)
local C = script.Parent
local Fx, Vfx, Pets, Puppet, Body, Power, Cam = require(C.Fx), require(C.Vfx), require(C.Pets), require(C.Puppet), require(C.Body), require(C.PetPower), require(C.Cam)
local UI = require(C.ui.Duel)
local Net = game:GetService("ReplicatedStorage"):WaitForChild("Net") :: any
local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, smooth, clamp = math.sin, math.cos, math.pi, Fx.smooth, math.clamp
local FEET = 3 * Config.BodyScale
local FLAT = V(1, 0, 1)
local HIT = 0.46 -- the moment of a blow in the pose "attack" of a pet
local WHITE, YELLOW = Color3.new(1, 1, 1), Color3.fromRGB(255, 226, 60)

-- how somebody stands who watches his pets. Quiet: he feels with them, but does not jump around
local function mood(high: number, nod: number, ra: number, la: number, ro: number, lo: number, head: number, roll: number?): any
	return { high = high, nod = nod, ra = ra, la = la, ro = ro, lo = lo, head = head, roll = roll or 0, turn = 0, face = 0 }
end
local MOOD: { [string]: any } = {
	calm = mood(2.98, 0, -0.08, -0.08, 0.16, 0.16, 0),
	tense = mood(2.86, 0.14, 0.42, 0.34, 0.2, 0.2, 0.02), -- fists ready, leans in
	urge = mood(2.84, 0.2, 1.35, -0.25, 0.12, 0.22, -0.05), -- points: go!
	flinch = mood(2.82, -0.16, 0.62, 0.5, 0.4, 0.42, 0.16), -- draws back
	worry = mood(2.92, 0.12, 0.2, 1.7, 0.1, -0.35, 0.3), -- a hand to the head
	sad = mood(2.9, 0.2, 0.1, 0.1, 0.05, 0.05, 0.5),
	nod = mood(2.97, 0.05, -0.02, -0.02, 0.12, 0.12, 0.2),
	glad = mood(2.96, -0.04, 2.35, 0.15, 0.18, 0.2, -0.16), -- one fist up
	shrug = mood(2.95, 0.02, 0.45, 0.45, 0.62, 0.62, 0.06, 0.04),
	hello = mood(2.98, -0.02, 2.7, -0.05, 0.3, 0.16, -0.05),
}

local function angle(a: number, b: number, k: number): number return a + ((b - a + pi) % (2 * pi) - pi) * k end
local function yawTo(d: Vector3): number return math.atan2(-d.X, -d.Z) end
local function floorAt(p: Vector3, y: number): number
	local g = Pets.ground(V(p.X, math.max(p.Y, y) + 1, p.Z))
	return if g and math.abs(g - y) < 14 then g else y
end

-- the life of a bar over the head of a pet
local function hpBar(): any
	local g = Instance.new("BillboardGui")
	g.Name, g.Size, g.AlwaysOnTop, g.LightInfluence, g.MaxDistance = "DuelHP", UDim2.fromScale(6.5, 0.95), false, 0, 260
	local back = Instance.new("Frame")
	back.BackgroundColor3, back.Size, back.BorderSizePixel, back.Parent = Theme.Ink, UDim2.fromScale(1, 1), 0, g
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.35, 0)
	local fill = Instance.new("Frame")
	fill.BackgroundColor3, fill.Size, fill.Position, fill.BorderSizePixel, fill.Parent = Theme.Green, UDim2.fromScale(0.95, 0.66), UDim2.fromScale(0.025, 0.17), 0, back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.35, 0)
	local shade = Instance.new("UIGradient")
	shade.Rotation, shade.Color, shade.Parent = 90, ColorSequence.new(WHITE, Color3.fromRGB(150, 150, 150)), fill
	local a = Instance.new("Attachment")
	a.Parent = workspace.Terrain
	g.Adornee, g.Parent = a, Players.LocalPlayer:WaitForChild("PlayerGui")
	return { g = g, a = a, fill = fill, now = 1 }
end

local running: { any } = {} -- the films that are shown now
function M.step(at: Vector3, e: any) -- the server has decided the next blow
	for _, i in running do if i.at == at then table.insert(i.ev, e) end end
end
function M.play(info: any, mine: number?)
	local start = os.clock()
	info.ev, info.long, info.total, info.out = {}, 1e9, 1e9, nil
	table.insert(running, info)
	local O: Vector3 = info.at
	local out = V(sin(info.yaw), 0, cos(info.yaw)) -- to the camera
	local right = -out:Cross(Vector3.yAxis)
	local dirs = { right, -right }
	local cam = workspace.CurrentCamera
	local fov0 = 70
	local sides: { any } = {}
	local ended = false
	local shots = nil :: any
	local panel = if mine then UI.teams(info.sides) else nil
	local keys: any = nil -- the buttons of my special attacks

	-- ---------- the actors ----------
	for s, q in info.sides do
		local dir = dirs[s]
		local root = q.char and q.char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local home = q.home
		local e: any = { q = q, dir = dir, root = root, char = q.char, home = home, from = if root then root.CFrame else CFrame.lookAt(home + V(0, FEET, 0), home + V(0, FEET, 0) + dir), pets = {}, pose = table.clone(MOOD.calm), mood = "calm", till = 0, look = 0 }
		sides[s] = e
		if q.who then Pets.film[q.who] = true end
		local free = if q.who then table.clone(Pets.team(q.who)) else {}
		local room = 2
		for i, x in q.pets do
			local got: any = nil
			for k, y in free do if y.key == x.key then got = table.remove(free, k) break end end
			local rig, own, pos, yaw = nil :: any, false, home + out * (i * 5 - 24) - dir * 9, yawTo(dir)
			if got then
				rig, pos, yaw = got.rig, got.pos, got.yaw
				-- his name shrinks away, it does not vanish
				if got.tag then got.tagSize = got.tagSize or got.tag.Size; Fx.tween(got.tag, 0.35, { Size = UDim2.new() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
				got.film = true
				if got.trail then got.trail.Enabled = false end
			else
				rig, own = Puppet.new("Pets", x.id, 2.3, workspace:FindFirstChild("Pets") or workspace, x.tier, x.mut), true
			end
			if not rig then continue end
			local f: any = { s = s, i = i, x = x, borrowed = got, rig = rig, own = own, key = x.key, pos = pos, from = pos, yaw = yaw, seed = if got then got.seed else s * 3.1 + i * 1.7, phase = if got then got.phase else 0, pace = if got then got.pace or 0 else 0, rate = if got then got.rate or 0 else 0, swing = if got then got.attack else 0, off = if got then got.kick + V(-sin(yaw), 0, -cos(yaw)) * got.lunge else Vector3.zero, ghost = if own then 1 else 0, barK = 0, hp = 1, ko = nil, up = nil, act = nil, push = Vector3.zero, slide = Vector3.zero, roll = 0, tilt = if got then got.tilt or 0 else 0, air = if got then got.air or 0 else 0, daze = if got then got.daze or 0 else 0, joy = 0, power = nil, last = pos, wide = math.min(rig.wide, 5) }
			e.pets[i] = f
			room = math.max(room, f.wide)
			f.bar = hpBar()
		end
		local gap = room * 2 + 1
		local n = #q.pets
		for i, f in e.pets do
			local row, col, many = (i - 1) // 3, (i - 1) % 3, if i <= 3 then math.min(n, 3) else n - 3
			f.home = O - dir * (9.5 + room * 0.5 + row * (room * 2 + 1)) + out * ((col - (many - 1) / 2) * gap - 9)
			f.home = V(f.home.X, floorAt(f.home, O.Y), f.home.Z)
		end
	end
	local function pet(s: number, i: number): any return sides[s].pets[i] end
	local function feel(s: number, name: string, long: number) sides[s].mood, sides[s].till = name, os.clock() - start + long end
	local function loud(at: Vector3): number return clamp(1.2 - (at - cam.CFrame.Position).Magnitude / 190, 0, 1) * (if mine then 1 else 0.5) end

	-- ---------- what can happen ----------
	local function fall(f: any, from: Vector3)
		if f.ko then return end
		f.ko, f.act = os.clock() - start, nil
		f.away = ((f.pos - from) * FLAT)
		f.away = if f.away.Magnitude > 0.1 then f.away.Unit else -sides[f.s].dir
		f.away = (f.away - out * 0.7).Unit -- not towards the camera and not onto the owner
		f.side = if f.i % 2 == 0 then 1 else -1
		Fx.sound("smash", 1.1, 0.6 * loud(f.pos))
		feel(f.s, if f.i == 1 then "worry" else "sad", 2.2)
	end
	local function land(e: any, a: any, b: any) -- a blow has arrived
		local dir = ((b.pos - a.pos) * FLAT)
		dir = if dir.Magnitude > 0.1 then dir.Unit else sides[a.s].dir
		local mid = b.pos + V(0, b.rig.height * 0.55, 0)
		local big = if e.crit then 1.5 else 1
		Fx.burst(mid - dir * b.wide * 0.6, Color3.fromRGB(255, 240, 190), math.floor(10 * big), 26, 1.4)
		task.spawn(Fx.chips, mid, Color3.fromHex(L.pet(b.x.id).c[1]), math.floor(5 * big), 34, 1.1) -- the first pieces of a colour are built and take a moment: the film never waits for them
		Fx.number(mid + V(0, b.rig.height * 0.5, 0), (if e.crit then "CRIT " else "") .. L.fmt(e.dmg), if e.crit then YELLOW else WHITE, 0.9 * big)
		Pets.thud(b.pos, if e.crit then 1.2 else 1)
		if mine then Fx.shake(0.22 * big) end
		b.push += dir * 26 * big
		b.hp = e.left
		if panel then panel.set(b.s, b.i, e.left) end
		if keys and b.s == mine and e.left <= 0 then keys.out(b.i) end
		if e.left <= 0 then fall(b, a.pos) else feel(b.s, "flinch", 0.7) end
	end
	local function go(e: any)
		local a = pet(e.s, e.i)
		local b = pet(3 - e.s, e.j)
		if not a or not b then return end
		local t = os.clock() - start
		if e.k == "ult" then
			feel(e.s, "urge", 1.6); feel(3 - e.s, "tense", 2)
			if keys and e.s == mine then keys.used(e.i, t) end
			if mine then UI.special(L.pet(a.x.id), e.s, Config.Special[e.rarity].hit, Power.name(a.x.id, e.rarity)) end
			local c = L.pet(b.x.id).c
			local fake: any = { duel = true, alive = true, parts = true, cf = CF(b.pos) * A(0, b.yaw, 0), shift = Vector3.zero, s = clamp(b.rig.height / 9, 0.6, 1.1), foe = { chip = c[1], light = c[3] or c[1] } }
			b.under = { b = fake, at = os.clock(), till = t + e.long }
			task.spawn(Power.play, a, fake, e.rarity, mine ~= nil)
			task.delay(Config.Special[e.rarity].hit, function()
				if ended then return end
				b.hp = e.left
				Fx.number(b.pos + V(0, b.rig.height + 2, 0), L.fmt(e.dmg), Color3.fromRGB(255, 150, 60), 1.7)
				if panel then panel.set(b.s, b.i, e.left) end
				if keys and b.s == mine and e.left <= 0 then keys.out(b.i) end
				Pets.thud(b.pos, 1.3)
				if e.left <= 0 then fall(b, a.pos) else feel(b.s, "flinch", 1) end
			end)
		elseif e.k == "clash" then
			feel(1, "tense", 3); feel(2, "tense", 3)
			local mid = (a.pos + b.pos) / 2
			for _, q in { { a, b }, { b, a } } do q[1].act = { k = "clash", at = t, foe = q[2], mid = mid, e = e } end
		else
			a.act = { k = e.k, at = t, foe = b, e = e }
			if e.k == "dodge" then b.act = { k = "aside", at = t, foe = a } end
			feel(e.s, "tense", 0.8)
		end
	end

	-- ---------- one frame of a pet ----------
	local parts, frames = {}, {}
	local function stepPet(f: any, dt: number, t: number)
		if not f.rig.folder.Parent then return end
		local e = sides[f.s]
		local foe = sides[3 - f.s]
		local pos, attack, face = f.home, nil :: number?, foe.home
		local air = 0
		if f.leave then -- the film is over: back behind the owner
			pos = f.leave
		elseif t < 4 then -- runs to its place while the owner jumps
			local k = clamp((t - 0.5 - 0.09 * f.i) / 2.7, 0, 1)
			local w = smooth(k)
			pos = f.from:Lerp(f.home, w)
			pos = V(pos.X, floorAt(pos, O.Y), pos.Z)
			if k < 0.97 then face = f.home end
		end
		local act = f.act
		if act and not f.ko then
			local b, k = act.foe, 0
			if act.k == "clash" then
				k = t - act.at
				local dir = sides[f.s].dir
				local meet = act.mid - dir * f.wide * 0.8
				local w = if k < 1.1 then -2.2 * smooth(k / 1) else 0
				if k >= 1.1 then local z = clamp((k - 1.1) / 0.42, 0, 1); pos = (f.home - dir * 2.2):Lerp(meet, z * z); attack = z * HIT; air = 1.5 * sin(z * pi)
				else pos = f.home + dir * w; attack = 0.3 * smooth(k / 1.1) end
				if k >= 1.52 and not act.done then
					act.done = true
					do
						if f.s == 1 then
							Fx.burst(act.mid + V(0, 4, 0), YELLOW, 50, 50, 2.4, "star"); Fx.burst(act.mid + V(0, 4, 0), WHITE, 30, 40, 2)
							task.spawn(Vfx.blast, V(act.mid.X, O.Y, act.mid.Z), YELLOW, 0.6, false)
							Fx.sound("boom", 1.1, loud(f.pos)); Fx.hit(1.2 * loud(f.pos))
							if mine then Fx.shake(0.9) end
						end
					end
					local lost = act.e.out ~= f.s -- a draw: both
					f.act = nil
					f.slide = pos - f.home
					f.hp = if lost then 0 else f.hp
					if panel and lost then panel.set(f.s, f.i, 0) end
					if keys and lost and f.s == mine then keys.out(f.i) end
					if lost then fall(f, act.mid + dir * 4) else f.push -= dir * 40 end
				end
			elseif act.k == "aside" then -- jumps out of the way
				k = clamp((t - act.at - 0.18) / 0.8, 0, 1)
				local w = sin(k * pi)
				pos = f.home + out * (f.wide * 1.7 + 2) * w * (if f.i % 2 == 0 then -1 else 1)
				air = 3 * sin(clamp(k * 1.25, 0, 1) * pi)
				if k >= 1 then f.act = nil end
			else
				k = (t - act.at) / Config.Duel.hit
				local d = (b.pos - f.home) * FLAT
				local dir = if d.Magnitude > 0.1 then d.Unit else e.dir
				if act.k == "hit" or not act.goal then act.goal = b.home - dir * (b.wide + f.wide) * 0.85 end
				face = b.home
				if k < 0.2 then pos = f.home - dir * 1.6 * smooth(k / 0.2)
				elseif k < HIT then
					local z = (k - 0.2) / (HIT - 0.2)
					pos = (f.home - dir * 1.6):Lerp(act.goal, z * z * (2 - z)); air = 1.6 * sin(z * pi)
				else
					local z = clamp((k - HIT - 0.06) / (0.94 - HIT), 0, 1)
					pos = act.goal:Lerp(f.home, smooth(z)); air = 2.6 * sin(smooth(z) * pi)
				end
				attack = clamp(k, 0.001, 0.999)
				if k >= HIT and not act.done then
					act.done = true
					if act.k == "hit" then land(act.e, f, b) else
						Fx.sound("whoosh", 1.2, loud(b.pos)); Fx.number(b.pos + V(0, b.rig.height + 1, 0), "DODGE!", Color3.fromRGB(150, 235, 255), 1)
						feel(3 - f.s, "nod", 0.8)
					end
				end
				if k >= 1 then f.act = nil; attack = nil end
			end
		end
		-- pushed by a blow: slides back and comes home
		f.slide += f.push * dt
		f.push *= math.exp(-dt * 8)
		if not f.ko then f.slide *= math.exp(-dt * 4) end
		local roll, tilt, lift, turn, daze, lying = 0, 0, 0, 0, 0, 0
		if f.ko and not f.up then -- thrown back, falls on its side and stays there
			local k = clamp((t - f.ko) / 0.75, 0, 1)
			f.slide += f.away * dt * 9 * (1 - k)
			air = 4.2 * sin(math.min(k * 1.1, 1) * pi)
			roll = f.side * 1.42 * smooth(k * 1.15)
			lying = smooth(k * 1.15)
			daze = smooth(k * 2)
			face = f.pos - f.away
			pos = f.home
		elseif f.up then -- everybody is well again
			local k = clamp((t - f.up) / 0.9, 0, 1)
			roll = f.side * 1.42 * (1 - smooth(k))
			lying = 1 - smooth(k)
			air = 1.8 * sin(k * pi)
			f.slide *= math.exp(-dt * 3)
			daze = 1 - smooth(k * 1.4)
		end
		-- a special attack holds it
		if f.under then
			local u = f.under
			local c = setmetatable({}, { __index = function() return 0 end }) :: any
			if t > u.till or f.ko then u.gone = u.gone or t end
			local w = if u.gone then 1 - smooth((t - u.gone) / 0.4) else 1
			if u.b.react then pcall(u.b.react, c, os.clock() - u.at); u.keep = c else c = u.keep or c end
			lift += math.max(c.y, -1) * w; turn += c.turn * w; roll += c.roll * w; tilt -= c.nod * w * 0.6
			if u.gone and t - u.gone > 0.4 then f.under = nil end
			u.b.cf = CF(f.pos) * A(0, f.yaw, 0)
		end
		if f.goal and not f.ko then pos, face = f.goal(t) end
		local p = pos + f.slide
		local y = floorAt(V(p.X, O.Y, p.Z), O.Y)
		p = V(p.X, y, p.Z)
		f.pos = p
		local v = ((p - f.last) * FLAT).Magnitude / math.max(dt, 1e-3)
		f.last = p
		f.pace += (clamp(v / 24, 0, 1) - f.pace) * (1 - math.exp(-dt * 8))
		local size = math.max(f.rig.height, 2)
		f.phase += math.min(v / (size * (0.9 + 1.7 * f.pace)), 1.7) * dt
		local d = (face - p) * FLAT
		-- turns like something with weight: the turning itself begins and ends softly
		local want = if d.Magnitude > 0.5 then clamp(((yawTo(d) - f.yaw + pi) % (2 * pi) - pi) * 7, -7, 7) else 0
		f.rate += (want - f.rate) * (1 - math.exp(-dt * 11))
		f.yaw += f.rate * dt
		-- a blow from before the duel is still finished
		if f.swing > 0 then f.swing += dt * 1.6; if f.swing >= 1 then f.swing = 0 end end
		if f.swing > 0 and not attack then attack = f.swing end
		f.off *= math.exp(-dt * 6)
		f.daze += (daze - f.daze) * (1 - math.exp(-dt * 9))
		f.air += (air - f.air) * (1 - math.exp(-dt * 24))
		local power = f.power
		f.tilt += ((if power then power.pitch else 0) - f.tilt) * (1 - math.exp(-dt * 14))
		if f.joy > 0 then f.joy = math.max(0, f.joy - dt * 0.9) end
		local root = CF(p + f.off + V(0, f.air + lift, 0) + (if power then power.lift else Vector3.zero)) * A(0, f.yaw + turn, 0) * A(f.tilt + tilt, if power then power.spin else 0, roll)
		local first = #parts + 1
		f.rig:pose(root, { t = Pets.now + f.seed, speed = f.pace, phase = f.phase, seed = f.seed, daze = if f.daze > 0.02 then f.daze else nil, joy = if f.joy > 0 then 1 - f.joy else nil, attack = if power then power.attack else attack }, parts, frames)
		if lying > 0 then -- its lowest point lies exactly on the ground, whatever shape it has
			local low = math.huge
			for i = first, #parts do
				local c, z = frames[i], parts[i].Size
				low = math.min(low, c.Y - (math.abs(c.RightVector.Y) * z.X + math.abs(c.UpVector.Y) * z.Y + math.abs(c.LookVector.Y) * z.Z) / 2)
			end
			if low < math.huge then
				local by = V(0, (p.Y + f.air - 0.1 - low) * lying, 0)
				for i = first, #parts do frames[i] += by end
			end
		end
		if f.borrowed and (f.borrowed.through or 0) > 0 then f.borrowed.through = math.max(0, f.borrowed.through - dt * 2.5) end
		if f.fade then f.ghost += (f.fade - f.ghost) * (1 - math.exp(-dt * 7)) elseif f.own then f.ghost = 1 - smooth((t - 0.5) / 1) end
		if f.ghost ~= f.shownGhost then
			f.shownGhost = if f.ghost < 0.01 then 0 else f.ghost
			f.ghost = f.shownGhost
			for _, o in f.rig.parts do o.LocalTransparencyModifier = f.ghost end
			for _, g in f.rig.gear or {} do g.part.LocalTransparencyModifier = f.ghost end
		end
		if f.bar then
			-- the bars grow out of nothing before the fight and shrink away after it
			f.barK += ((if t > Config.Duel.intro - 1.3 and t < info.long + 0.3 and not f.ko then 1 else 0) - f.barK) * (1 - math.exp(-dt * 7))
			f.bar.g.Enabled = f.barK > 0.02
			f.bar.g.Size = UDim2.fromScale(5.4 * f.barK, 0.8 * f.barK)
			f.bar.a.WorldPosition = p + V(0, (f.rig.tall or f.rig.height) * 1.02 + 1.6 + f.air, 0)
			f.bar.now += (f.hp - f.bar.now) * (1 - math.exp(-dt * 10))
			f.bar.fill.Size = UDim2.fromScale(0.95 * math.max(f.bar.now, 0.02), 0.66)
			f.bar.fill.BackgroundColor3 = Color3.fromRGB(230, 62, 72):Lerp(Theme.Green, f.bar.now)
		end
	end

	-- ---------- one frame of a player ----------
	local focus = O
	for _, e in sides do -- a far leap takes longer
		local fly = clamp(0.8 + ((e.home - e.from.Position) * FLAT).Magnitude / 70, 0.95, 2.2)
		e.fly, e.landed = fly, 0.75 + fly
		e.jump = { { 0, "stand" }, { 0.5, "squat" }, { 0.85, "spring" }, { 0.75 + fly * 0.5, "tuck" }, { 0.72 + fly, "touch" }, { 0.95 + fly, "soft" }, { 1.35 + fly, "ease" }, { 1.85 + fly, "stand" } }
	end
	local function stepBody(s: number, dt: number, t: number)
		local e = sides[s]
		if not e.root or not e.root.Parent then return end
		local a, b = e.from.Position - V(0, FEET, 0), e.home
		b = V(b.X, floorAt(b, O.Y), b.Z)
		local k = clamp((t - 0.75) / e.fly, 0, 1)
		local w = smooth(k) * 0.55 + k * 0.45
		local flat = (b - a) * FLAT
		local far = flat.Magnitude
		local p = a:Lerp(b, w) + V(0, clamp(far * 0.22, 3, 13) * 4 * k * (1 - k), 0)
		local y0 = yawTo(e.from.LookVector * FLAT)
		local y1 = if far > 4 then yawTo(flat) else y0
		local y2 = yawTo(e.dir + out * 0.12)
		-- always the short way round, and never another way in the middle of it
		y1 = y0 + (y1 - y0 + pi) % (2 * pi) - pi
		y2 = y1 + (y2 - y1 + pi) % (2 * pi) - pi
		local yaw = y0 + (y1 - y0) * smooth(t / 0.8) + (y2 - y1) * smooth((t - 0.9) / (e.fly + 0.5))
		e.cf = CF(p + V(0, FEET, 0)) * A(0, yaw, 0)
		e.root.CFrame = e.cf
		if t > 0.75 and not e.off then e.off = true; Fx.sound("jump", 0.9, loud(a)) end
		if k >= 1 and not e.down then e.down = true; Fx.sound("thump", 0.9, loud(b)); Fx.burst(b, Color3.fromRGB(220, 220, 200), 10, 12, 1.6, true) end
		-- feelings follow softly
		local name = if t < e.till then e.mood elseif t < info.long then "calm" else e.rest or "calm"
		local want, now = MOOD[name], e.pose
		local r = 1 - math.exp(-dt * (if name == "flinch" then 11 else 5.5))
		for key, x in want do now[key] += (x - now[key]) * r end
		local to = (focus - e.root.Position) * FLAT
		local turn = if to.Magnitude > 1 then clamp((yawTo(to) - yaw + pi) % (2 * pi) - pi, -0.75, 0.75) else 0
		e.look += (turn - e.look) * (1 - math.exp(-dt * 5))
		local breath = sin(os.clock() * 2.1 + s * 2)
		local q = table.clone(now)
		q.high -= 0.02 + 0.02 * breath
		q.nod += 0.012 * breath
		q.ra += 0.03 * breath; q.la += 0.03 * sin(os.clock() * 2.1 + s * 2 - 0.5)
		if name == "glad" then q.ra += 0.14 * sin(os.clock() * 6) elseif name == "hello" then q.ro += 0.28 * sin(os.clock() * 7) elseif name == "nod" then q.head += 0.13 * sin(os.clock() * 6.5) end
		q.turn = e.look
		local pose = Body.plant(q)
		if t < e.landed + 1.1 then
			local j = Body.track(e.jump, t)
			local m = smooth((t - e.landed - 0.6) / 0.5)
			for i = 1, #j do pose[i] = j[i] + (pose[i] - j[i]) * m end
			pose[20] = (pose[20] or 0) * m
		end
		local held = { pose = pose, k = smooth(t / 0.45) * (1 - smooth((t - info.total + 0.7) / 0.65)), wave = 0 }
		if s == mine then Body.fly = held else Body.others[e.char] = held end
	end

	-- ---------- the camera: always on one side, always on the way, never a cut ----------
	local eye, look, fov = cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 30, cam.FieldOfView
	local vEye, vLook = Vector3.zero, Vector3.zero
	local toEye, toLook = eye, look -- the goal itself glides too: a new shot never pulls at the camera
	local function damp(x: Vector3, v: Vector3, to: Vector3, time: number, dt: number): (Vector3, Vector3)
		local o = 2 / time
		local z = o * dt
		local ex = 1 / (1 + z + 0.48 * z * z + 0.235 * z * z * z)
		local c = x - to
		local tmp = (v + c * o) * dt
		return to + (c + tmp) * ex, (v - tmp * o) * ex
	end
	local shot = { eye = O + out * 46 + V(0, 17, 0), look = O + V(0, 5, 0), fov = 60, time = 1.2 }
	local function face_(s: number, near: number?): any -- the owner from the front
		local e = sides[s]
		local h = e.home + V(0, FEET + 1.2, 0)
		return { eye = h + e.dir * (near or 11) + out * 6.5 + V(0, 1.2, 0), look = h + e.dir * 0.4 - V(0, 0.8, 0), fov = 52, time = 0.95 }
	end
	local function stepCam(dt: number, t: number)
		if not mine or not shots then return end
		local s = shots(t) or shot
		local g0 = 1 - math.exp(-dt * 5)
		toEye, toLook = toEye:Lerp(s.eye, g0), toLook:Lerp(s.look, g0)
		eye, vEye = damp(eye, vEye, toEye, s.time, dt)
		look, vLook = damp(look, vLook, toLook, s.time * 0.9, dt)
		fov += (s.fov - fov) * (1 - math.exp(-dt * 2.2))
		-- never through the ground
		local g = Pets.ground(eye)
		local up = if g and eye.Y < g + 2 then V(eye.X, g + 2, eye.Z) else eye
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(up, look) * Fx.shaken()
		cam.FieldOfView = fov
	end

	-- ---------- the film ----------
	local current: any = nil
	shots = function(t: number): any
		if t < 3.1 then return { eye = O + out * 54 + V(0, 18, 0), look = O + V(0, 4, 0), fov = 60, time = 1.3 } end
		if t < 4.9 then return face_(1) end
		if t < 6.6 then return face_(2) end
		if t < info.long then
			local e = current
			if not e then return { eye = O + out * 48 + V(0, 14, 0), look = O + V(0, 4, 0), fov = 58, time = 1 } end
			local a, b = pet(e.s, e.i), pet(3 - e.s, e.j)
			if not a or not b then return nil end
			local k = t - e.at
			local own = if e.k == "ult" then Config.Special[e.rarity].hit + 0.9 else Config.Duel.hit
			if e.look and k > own - 0.15 then return face_(3 - e.s, 9.5) end
			local mid = (a.home + b.home) / 2
			if e.k == "ult" then return { eye = O:Lerp(b.home, 0.35) + out * 48 + V(0, 17, 0) + right * 5 * sin(k * 0.5), look = O:Lerp(b.home, 0.45) + V(0, 9, 0), fov = 62, time = 1 } end
			if e.k == "clash" then return { eye = mid + out * (if k < 1.5 then 30 else 40) + V(0, 7.5, 0), look = mid + V(0, 3.6, 0), fov = 54, time = 1 } end
			return { eye = O:Lerp(mid, 0.35) + out * 39 + V(0, 12, 0) + right * 4 * sin(t * 0.4), look = O:Lerp(mid, 0.4) + V(0, 4, 0), fov = 56, time = 1.15 }
		end
		return nil
	end
	local acted = 0
	local win = 0
	local prize: any = nil
	local steps: { any } = { -- { second, what }
		{ 3.2, function() if panel then panel.show(1) end; Fx.sound("whoosh", 1.2, 0.7) end },
		{ 5, function() if panel then panel.show(2) end; Fx.sound("whoosh", 1.1, 0.7) end },
	}
	local function at(t: number, f: () -> ()) table.insert(steps, { t, f }) end
	if mine then
		at(3.7, function() UI.big(info.sides[1].name, Color3.fromRGB(120, 190, 255), 1.2, nil, 0.8) end)
		at(5.5, function() UI.big(info.sides[2].name, Color3.fromRGB(255, 140, 140), 1.2, nil, 0.8) end)
		at(6.9, function() UI.big("FIGHT!", YELLOW, 0.8); Fx.sound("bell", 1.2, 0.5) end)
	end
	at(6.7, function() feel(1, "tense", 1.2); feel(2, "tense", 1.2) end)
	-- the server says how it has ended: from here on the rest of the film is known
	local function finale(e: any)
	info.long, info.total, info.out = e.at, e.total, e.out
	win = e.out
	local z = info.long
	at(z, function() if panel then task.delay(0.9, panel.hide) end; if keys then keys.hide() end end)
	if win == 0 then -- nobody is left standing: both get up, laugh about it and greet each other
		at(z + 0.1, function() feel(1, "worry", 1.2); feel(2, "worry", 1.2) end)
		at(z + 0.9, function() if mine then UI.big("DRAW!", YELLOW, 3, "Both teams were equally strong. Everybody keeps the pets") end; Fx.sound("reveal", 0.9, 0.8) end)
		at(z + 1.4, function() feel(1, "shrug", 1.4); feel(2, "shrug", 1.4) end)
		at(z + 2.6, function() for _, e in sides do for _, f in e.pets do if f.ko and not f.up then f.up = (os.clock() - start) + 0.12 * f.i; f.joy = 0 end end end; Fx.sound("sparkle", 1, 0.4) end)
		at(z + 3, function() feel(1, "hello", 2.4); feel(2, "hello", 2.4) end)
		at(z + 3.8, function() for _, e in sides do for _, f in e.pets do f.joy = 1; f.ko = nil end end end)
		at(z + 5.4, function() sides[1].rest, sides[2].rest = "nod", "nod" end)
		local before = shots
		shots = function(t: number): any
			if t < z then return before(t) end
			if t < info.total - 2.8 then return { eye = O + out * 50 + V(0, 9, 0) + right * 6 * sin((t - z) * 0.35), look = O + V(0, 4.5, 0), fov = 60, time = 1 } end
			return nil
		end
	else
		local W, D = sides[win], sides[3 - win]
		prize = pet(3 - win, 1)
		W.rest, D.rest = "calm", "sad"
		at(z + 0.15, function()
			feel(win, "glad", 2.6); feel(3 - win, "sad", 3)
			for _, f in W.pets do if not f.ko then f.joy = 1 end end
			if mine then UI.big(string.upper(info.sides[win].name) .. " WINS!", YELLOW, 2.3, nil, 0.8) end
			Fx.sound("rare", 1, 0.8)
			Fx.burst(W.home + V(0, 9, 0), YELLOW, 40, 34, 1.8, "star"); Fx.burst(W.home + V(0, 9, 0), Theme.Pink, 40, 34, 1, "stud")
		end)
		at(z + 1.6, function() for _, f in W.pets do if not f.ko then f.joy = 1 end end end)
		at(z + 2.5, function() for _, e in sides do for _, f in e.pets do if f.ko and not f.up then f.up = (os.clock() - start) + 0.1 * f.i end end end; Fx.sound("sparkle", 1, 0.4) end)
		at(z + 3.5, function()
			for _, e in sides do for _, f in e.pets do f.ko = nil end end
			if not prize then return end
			-- the pet at stake goes over to its new owner: looks back once, then runs
			local from, T0 = prize.home, (os.clock() - start)
			local to = W.home - W.dir * (4 + prize.wide) + out * 1.5
			prize.goal = function(t: number): (Vector3, Vector3)
				local k = clamp((t - T0 - 0.5) / 2.3, 0, 1)
				local p = from:Lerp(to, smooth(k)) + out * 16 * sin(smooth(k) * pi)
				return p, if t - T0 < 0.5 then D.home elseif k < 0.96 then to + out * (if k > 0.5 then 0 else 20) else W.home
			end
			feel(3 - win, "worry", 1.6); feel(win, "hello", 1.9)
		end)
		at(z + 6.4, function()
			feel(win, "nod", 1.6); D.rest, W.rest = "nod", "nod"
			if not prize then return end
			prize.joy = 1
			local c = Theme.Glow[prize.x.rarity] or Theme.Rarity[prize.x.rarity]
			Fx.burst(prize.pos + V(0, 5, 0), c, 40, 30, 1.8, "star"); Fx.sound("reveal", 1.1, 0.9)
			if mine == win then
				UI.prize(prize.x, info.sides[3 - win].name, 3)
			elseif mine then
				UI.big("GOOD FIGHT!", Color3.fromRGB(150, 220, 255), 2.2, L.pet(prize.x.id).name .. " goes to " .. info.sides[win].name, 0.8)
			end
		end)
		local before = shots
		shots = function(t: number): any
			if t < z then return before(t) end
			if t < z + 2.6 then return face_(win, 10) end
			if t < z + 4 then local h = prize and prize.home or O; return { eye = h + out * 32 + V(0, 9, 0), look = h + V(0, 3, 0) + D.dir * -3, fov = 54, time = 1.1 } end
			if t < info.total - 2.8 then return { eye = W.home + W.dir * 5 + out * 27 + V(0, 8, 0), look = W.home - W.dir * 2 + V(0, 4.2, 0), fov = 54, time = 1.2 } end
			return nil
		end
	end
	-- the last seconds: the camera is already on its way behind my own player, there the game takes it over
	local film = shots
	shots = function(t: number): any
		if mine and t > info.total - 2.8 then
			local e = sides[mine]
			local h = e.home + V(0, FEET + 1.5, 0)
			-- exactly where the camera of the game will stand (Cam.back): it only has to be let go
			local d = (e.dir - out * 0.45).Unit * cos(0.3) - V(0, sin(0.3), 0)
			return { eye = h - d * 12.5, look = h + d * 4, fov = fov0, time = 1.15 }
		end
		return film(t)
	end
	at(info.total - 0.75, function() for _, e in sides do for _, f in e.pets do if f.own or f == prize then f.fade = 1 end end end end)
	at(info.total - 2.4, function()
		for _, e in sides do for i, f in e.pets do
			-- to both sides of the owner: the camera comes from behind and has a free way
			local w, at = e, i
			if f == prize then w = sides[win]; at = #w.pets + 1 end
			local d = (w.dir - out * 0.45).Unit
			local side = d:Cross(Vector3.yAxis)
			f.goal, f.leaveFrom, f.leaveAt = nil, f.pos, os.clock() - start
			f.away2 = w.home + d * (5 + 7 * ((at - 1) // 2)) + side * ((at - 1) % 2 * 2 - 1) * (7 + f.wide)
		end end
	end)
	table.sort(steps, function(a, b) return a[1] < b[1] end)
	end
	table.sort(steps, function(a, b) return a[1] < b[1] end)
	if mine then
		keys = UI.keys(info.sides[mine].pets, mine, function(i: number): boolean
			local ok = Net.Act:InvokeServer("Duel", "ult", i)
			if ok then feel(mine, "urge", 1) end -- he sends the pet at once, the pet needs a moment
			return ok == true
		end)
		at(Config.Duel.intro - 0.6, function() keys.show() end)
		table.sort(steps, function(a, b) return a[1] < b[1] end)
	end
	-- the server also writes into the bodies (it holds them): what comes from there is put right in the same frame
	local function keep() for _, e in sides do if e.cf and e.root and e.root.Parent and not ended then e.root.CFrame = e.cf end end end
	local held = { RunS.PreAnimation:Connect(keep), RunS.PreSimulation:Connect(keep), RunS.Heartbeat:Connect(keep) }
	if mine and sides[mine].root then sides[mine].root.Anchored = true end
	local n = 0
	start = os.clock() -- everything is loaded: only now the clock of the film starts, nothing is skipped
	local last = start
	local fine, err = pcall(function()
		while true do
			RunS.RenderStepped:Wait()
			local now = os.clock()
			local dt, t = clamp(now - last, 1e-3, 0.1), now - start
			last = now
			if t >= info.total then break end
			while steps[n + 1] and t >= steps[n + 1][1] do n += 1; task.spawn(steps[n][2]) end
			local pair = current and pet(current.s, current.i)
			focus = if pair and t < info.long then (pair.pos + O) / 2 else O
			while not info.out and info.ev[acted + 1] and t >= info.ev[acted + 1].at do acted += 1; local e = info.ev[acted]; if e.k == "end" then break end; current = e; go(e) end
			local tail = info.ev[#info.ev]
			if tail and tail.k == "end" and not info.out then finale(tail) end
			if keys then keys.step(t) end
			table.clear(parts); table.clear(frames)
			for s, e in sides do
				for _, f in e.pets do
					if f.away2 then f.leave = f.leaveFrom:Lerp(f.away2, smooth((t - f.leaveAt) / 2)) end
					stepPet(f, dt, t)
				end
				stepBody(s, dt, t)
			end
			if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
			stepCam(dt, t)
		end
	end)
	if not fine then warn("[Duel] " .. tostring(err)) end
	-- everything goes back to the game exactly where it stands
	ended = true
	table.remove(running, table.find(running, info) or #running + 1)
	if keys then keys.close() end
	for _, c in held do c:Disconnect() end
	Body.fly = if mine then nil else Body.fly
	for s, e in sides do
		if e.char then Body.others[e.char] = nil end
		for _, f in e.pets do
			if f.bar then f.bar.g:Destroy(); f.bar.a:Destroy() end
			if f.own then f.rig:destroy() elseif f.borrowed then
				local x = f.borrowed
				x.pos, x.yaw, x.vel, x.rate, x.phase, x.film = f.pos, f.yaw, Vector3.zero, f.rate, f.phase, nil
				x.air, x.tilt, x.pace, x.daze, x.rate, x.through = f.air, f.tilt, f.pace, 0, f.rate, 0
				if x.tag then x.tag.Size = UDim2.new(); Fx.tween(x.tag, 0.45, { Size = x.tagSize }, Enum.EasingStyle.Back) end
				if f.ghost > 0 then -- the pet has a new owner: gone. Is it still here, then it comes back softly
					task.delay(0.6, Fx.run, 0.4, function(k)
						for _, o in x.rig.parts do o.LocalTransparencyModifier = 1 - k end
						for _, g in x.rig.gear or {} do g.part.LocalTransparencyModifier = 1 - k end
					end)
				end
				x.lunge, x.attack, x.kick, x.push, x.hop, x.power = 0, 0, Vector3.zero, Vector3.zero, 0, nil
			end
		end
		if e.q.who then Pets.film[e.q.who] = nil end
	end
	if panel then panel.hide() end
	if mine then Cam.back(fov0) end
end
return M
