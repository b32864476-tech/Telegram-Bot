--!strict
-- Trips between worlds. The camera backs far away, the player takes the stance of a fighter and gathers power, the ground breaks around
-- the feet and shakes. Then the body snaps straight and is gone upwards almost at once, torn air behind it, and the shaking camera hardly keeps up. Black screen while the next world is being built. There the player has just hit
-- the ground, stands up, and the broken ground heals slowly.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.ui.Kit)
local Body = require(script.Parent.Body)
local Vfx, Mesh = require(script.Parent.Vfx), require(script.Parent.Mesh)
local Soil = require(script.Parent.Soil)
local Theme = require(Shared.Theme)
local Places = require(Shared.Places)
local BODY = require(Shared.Config).BodyScale
local World = require(script.Parent.World)
local Cam = require(script.Parent.Cam)
local FEET = 3 * BODY -- from the middle of the player down to the ground
local T = {}
T.busy = false
T.tell = nil :: ((string, number?) -> ())? -- lets the server show my trip to the others
T.gui = nil :: Frame?
T.quiet = nil :: (() -> ())?
T.show = nil :: (() -> ())?
local smooth = Fx.smooth
local C = Color3.fromRGB
local STYLE = {
	{ name = "STUD ISLAND", a = C(60, 200, 90), b = C(255, 214, 60), fade = C(150, 225, 255), text = "Riding the stud storm" },
	{ name = "METEOR STATION", a = C(150, 90, 255), b = C(80, 220, 255), fade = C(20, 8, 48), text = "Leaving the atmosphere" },
	{ name = "FROST FACTORY", a = C(130, 220, 255), b = C(255, 255, 255), fade = C(226, 244, 255), text = "Frozen solid" },
	{ name = "INFERNO", a = C(255, 90, 20), b = C(255, 200, 40), fade = C(40, 6, 2), text = "Falling into the abyss" },
	{ name = "PARADISO", a = C(255, 220, 110), b = C(255, 255, 255), fade = C(255, 250, 232), text = "Rising above the clouds" },
}
T.Style = STYLE
local folder: Folder
local trip: Frame? = nil
local function part(size: Vector3, color: Color3, neon: boolean?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = size, color, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end
-- a cube with the square studs of the game: 1 or 2 x 2 on every side
local function min3(s: Vector3): number return math.min(s.X, s.Y, s.Z) end
local function cube(n: number, size: Vector3, color: Color3): BasePart
	local m = Mesh.get("Props", "Cube" .. n)
	if not m then return part(size, color) end
	local p = m.items[1].part:Clone() :: BasePart
	p.Size, p.Color, p.Parent = size, color, folder
	return p
end
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
-- a piece of whatever lies at this place: a cube of the ground with the same colour, picture and material, or a drop of the water
local function piece(l: Soil.Look, n: number, size: Vector3): BasePart
	if l.kind ~= "water" then
		local p = cube(n, size, l.color)
		if l.neon then p.Material = Enum.Material.Neon end
		return p
	end
	local s = min3(size)
	local p = part(V(s, s, s), l.color, l.neon, Enum.PartType.Ball)
	p.Transparency = l.clear
	return p
end
local sin, cos, pi, floor, max, min = math.sin, math.cos, math.pi, math.floor, math.max, math.min
local function dice(a: number, b: number): number return sin(a * 12.9898 + b * 78.233) * 43758.5453 % 1 end
local function floorAt(p: Vector3, y: number): number return Soil.height(p, y, 7) or y end

-- ---------- the broken ground: plates of the floor stand up around the feet
type Crack = { set: (number, number, number?) -> (), box: Folder, plan: any }
local function crack(foot: Vector3, color: Color3, seed: number, big: number?): Crack -- big: how many times wider than under a player
	local B = big or 1
	local home = folder
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Crack", workspace
	local box = folder
	local plan = Soil.plan(foot)
	-- plates of the floor: each one looks like the very place where it lies, and lies only where the whole of it has ground under it
	local plates = {}
	for ring = 1, if not plan.ok then 0 elseif B > 1 then 3 else 2 do
		local n = if ring == 1 then 9 elseif ring == 2 then 13 else 19
		for i = 1, n do
			local a = (i + 0.5 * dice(i, ring)) / n * pi * 2
			local r = (ring * 2.7 + 0.8 + dice(i, ring + 2)) * B
			local s = V(1.9 + dice(i, 1), 0.7, 1.5 + 0.8 * dice(i, 2)) * (if ring == 1 then 1 else 1.25) * B
			local out = V(cos(a), 0, sin(a))
			local at = foot + out * r
			local l = Soil.at(at, foot.Y)
			local edge, under = Soil.height(at + out * 1.1 * B, foot.Y)
			if not l or l.kind == "water" or math.abs(l.y - foot.Y) > 1.3 or not edge or math.abs(edge - l.y) > 0.8 or under and under.Name == "Sand" then continue end
			table.insert(plates, { p = piece(l, 2, s), cf = CF(V(at.X, l.y, at.Z)) * A(0, -a + pi / 2, 0), t = r, lean = 0.35 + 0.3 * dice(i, 8), up = (0.1 + 0.5 * dice(i, 9)) * B })
		end
	end
	local lamp = part(Vector3.one, color)
	lamp.Transparency, lamp.CFrame = 1, CF(foot + V(0, 2, 0))
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows, glow.Parent = color, math.min(26 * B, 60), 0, false, lamp
	folder = home
	-- open: how far the ground has broken (0..1), light: how strong they shine
	-- gone: 0 whole .. 1 everything is see-through and has sunk into the ground
	local function set(open: number, light: number, gone: number?)
		local g = gone or 0
		local far = open * 26 * B
		for _, q in plates do
			local k = smooth((far - q.t) / 5)
			q.p.CFrame = q.cf * CF(0, -0.5 * B + (0.32 * B + q.up) * k - 1.5 * B * g, 0) * A(-q.lean * k, 0, 0)
			q.p.Transparency = if k > 0.01 then g else 1
		end
		glow.Brightness = 1.1 * light * open * (1 - g) -- brighter lamps bleach the floor in the real engine
	end
	set(0, 0)
	return { set = set, box = box, plan = plan }
end

-- small pieces that fly away from the feet: of the ground, drops of the water, or none
local function chips(foot: Vector3, plan: any, n: number, speed: number, size: number)
	local l: Soil.Look? = plan.water or if plan.ok then plan.here else nil
	if not l then return end
	Fx.chips(V(foot.X, l.y, foot.Z), l.color, n, speed, size, l)
end
-- a crown of drops and rings on the water
local function splash(foot: Vector3, l: Soil.Look, n: number)
	local at = V(foot.X, l.y + 0.1, foot.Z)
	local foam = World.river.foam or Color3.new(1, 1, 1)
	for i = 0, 2 do
		local p = part(V(0.1, 1, 1), foam, false, Enum.PartType.Cylinder)
		p.CFrame, p.Transparency = CF(at + V(0, 0.03 * i, 0)) * A(0, 0, pi / 2), 0.55
		task.delay(0.12 * i, function() Fx.tween(p, 0.9, { Size = V(0.1, (10 + n) * (1 + 0.5 * i), (10 + n) * (1 + 0.5 * i)), Transparency = 1 }, Enum.EasingStyle.Quart) end)
		game:GetService("Debris"):AddItem(p, 1.3)
	end
	Fx.burst(at, foam, n, 20, 1.6, "drop")
end

-- what everybody sees of the start: the stance, the light, the broken ground, the shot into the sky. mine: it is my own trip
local CROUCH, GO, UP = 1.25, 3.5, 1.75
local function near(at: Vector3): number -- far away the ground shakes less
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 170, 0, 1)
end
local function rubble(foot: Vector3, color: Color3, n: number, big: number?): { any } -- stones that lie around the crater
	local B = big or 1
	local out = {}
	if not Soil.plan(foot).ok then return out end
	for i = 1, if Fx.low then n // 2 else n do
		local a, r = dice(i, 21) * pi * 2, (6 + 13 * dice(i, 22) ^ 1.5) * (0.4 + 0.6 * B)
		local q = foot + V(cos(a) * r, 0, sin(a) * r)
		local s = (0.5 + 1.1 * dice(i, 23)) * (0.5 + 0.5 * B)
		local l = Soil.at(q, foot.Y, 5)
		if l and l.kind ~= "water" then table.insert(out, { p = piece(l, 1, V(s, s * 0.9, s * 1.1)), at = V(q.X, l.y + s * 0.3, q.Z), r = A(i, i * 2, i * 3), clear = 0 }) end
	end
	return out
end
-- the end of a broken place: for some seconds it gets more and more see-through and sinks into the ground
local function heal(c: Crack, stones: { any }, foot: Vector3, color: Color3, wait: number)
	task.spawn(function()
		task.wait(wait)
		Fx.run(16, function(k)
			if not c.box.Parent then return end
			local g = smooth(k)
			c.set(1, (0.6 + 0.2 * sin(k * 30)) * (1 - g), g)
			for i, q in stones do
				local x = smooth(k * 1.35 - 0.35 * dice(i, 3))
				q.p.CFrame, q.p.Transparency = CF(q.at - V(0, 1.3 * x, 0)) * q.r, q.clear + (1 - q.clear) * x
			end
		end)
		c.box:Destroy()
	end)
end
local CHARGE: { any } = { { 0, "stand" }, { 0.3, "stand" }, { 0.95, "breath" }, { CROUCH + 0.55, "gather" }, { 2.15, "surge" }, { 2.5, "gather" }, { 2.8, "surge" }, { GO - 0.16, "load" }, { GO, "fly" } }
local FLIGHT: { any } = { { 0, "fly" }, { UP, "fly" } }
-- the blow presses the body down, it lifts the head, pushes itself up
local LANDING: { any } = { { 0, "land" }, { 0.1, "landLow" }, { 0.45, "land" }, { 1.1, "land" }, { 1.55, "landLook" }, { 1.9, "landLook" }, { 2.45, "push" }, { 2.95, "rise" }, { 3.55, "stand" }, { 3.9, "stand" } }
local function power(char: Model, root: BasePart, at: CFrame, foot: Vector3, dye: Color3, mine: boolean): any
	local first = root.CFrame
	Body.stay[char] = at * CF(0, 0, 13) -- the pets step back and wait on the ground
	local pose: any = { arms = 0.1, legs = 0, head = 0, wave = 0, k = 0, low = 0, hand = 0, power = 0 }
	if mine then Body.fly = pose else Body.others[char] = pose end
	local function jolt(v: number) Fx.shake(if mine then v else v * 0.7 * near(foot)) end
	local function snd(n: string, pitch: number, v: number) Fx.sound(n, pitch, v, if mine then nil else root) end
	local c = crack(foot, dye, 1)
	local home = folder
	folder = c.box
	local pebbles, plan = {}, c.plan
	local wet: Soil.Look? = plan.water
	for i = 1, if not plan.ok and not wet then 0 elseif Fx.low then 12 else 34 do
		local a, r = dice(i, 1) * pi * 2, 3 + 15 * dice(i, 2)
		local q = foot + V(cos(a) * r, 0, sin(a) * r)
		local l = Soil.at(q, foot.Y, 5)
		if l then table.insert(pebbles, { p = piece(l, 1, Vector3.one * (0.5 + 0.9 * dice(i, 3))), at = V(q.X, l.y, q.Z), t = dice(i, 5), clear = l.clear }) end
	end
	local energy, calm = Vfx.charge(foot, dye, BODY)
	local hum, quiet = Fx.loop("hum", if mine then nil else root)
	folder = home
	local steps, torn, zap = 0, 0, CROUCH + 0.2
	local wake: (() -> ())?, along = nil, nil :: any
	local high = 0
	local me: any = { pose = pose, crack = c }
	snd("whoosh", 0.5, 0.4)
	-- t: 0 .. GO
	function me.charge(t: number): (number, number)
		local f = pose
		local low = smooth((t - CROUCH) / 0.9)
		local load = smooth((t - 2.9) / 0.6) -- the last moment before the start: still lower, trembling
		if f then
			f.k = smooth(t / 0.4)
			f.pose = Body.track(CHARGE, t)
			local tense = (0.02 * low + 0.05 * load) * (1 - smooth((t - GO + 0.13) / 0.1)) -- the arms tremble
			f.pose[2] += tense * sin(t * 57); f.pose[4] += tense * sin(t * 61); f.pose[10] += 0.02 * low * sin(t * 3.1)
		end
		energy.set(low * (1 - 0.6 * load) + load, load)
		hum(low * (0.35 + 0.65 * smooth((t - 1.2) / 2.2)), 0.6 + 0.9 * smooth((t - 0.6) / 2.9) + 0.35 * load)
		if low > 0 and me.lit == nil then -- the energy catches fire, from now on it rises
			me.lit = true
			snd("flame", 0.8, 1); snd("rise", 0.82, 1)
		end
		if t > zap and t < GO - 0.1 then -- lightning runs over the body, faster and faster
			zap = t + (0.5 - 0.36 * smooth((t - CROUCH) / 2)) * (0.6 + 0.8 * dice(t, 3))
			energy.bolt(1 + load)
			snd(if dice(t, 7) > 0.5 then "zap" else "zap2", 0.85 + 0.5 * dice(t, 9), 0.45 + 0.5 * smooth((t - CROUCH) / 2.2))
		end
		local shiver = 0.05 * low + 0.12 * load
		root.CFrame = first:Lerp(at, smooth(t / 0.4)) * CF(sin(t * 71) * shiver, 0, cos(t * 83) * shiver)
		-- the ground breaks in jumps, every jump is heard
		local x = math.clamp((t - CROUCH - 0.25) / 1.9, 0, 1) * 5
		local open = (floor(x) + smooth((x % 1) * 2.6)) / 5 * 0.86
		if floor(x) > steps or (steps == 0 and x > 0) then
			steps = floor(x) + (if x > 0 and steps == 0 and floor(x) == 0 then 1 else 0)
			if plan.ok then snd("crack", 0.7 + 0.12 * steps, 0.6 + 0.08 * steps) elseif wet then snd("splash", 0.7 + 0.1 * steps, 0.5 + 0.08 * steps); splash(foot, wet, 5) end
			jolt(0.35 + 0.12 * steps)
			if plan.ok then snd("stones", 0.9 + 0.08 * steps, 0.35 + 0.12 * steps) end
			energy.puff()
			chips(foot, plan, 5 + steps * 2, 16 + 4 * steps, 0.6)
		end
		c.set(open, smooth((t - CROUCH) / 2) * (0.6 + 0.2 * sin(t * 21)))
		if t > CROUCH then jolt(0.05 + 0.3 * smooth((t - CROUCH) / 2.2)) end
		for _, p in pebbles do
			local q = smooth((t - CROUCH - 0.5 - p.t) / 1.4)
			p.p.CFrame = CF(p.at + V(0, 0.2 - 1.3 * (1 - smooth((t - CROUCH + 0.4 - 0.5 * p.t) / 0.5)) + q * (2 + 5 * p.t) + 0.25 * sin(t * 5 + p.t * 20) * q, 0)) * A(t * 2 * q + p.t * 6, p.t * 9, t * q)
		end
		return low, load
	end
	function me.start()
		local home = folder
		folder = c.box
		c.set(1, 1)
		-- the blow, the thunder of the light that breaks free, the sound barrier, the smoke, and the body that rips through the air
		snd("boom", 0.7, 1.2); snd("sonic", 1, 1); snd("thunder", 1.1, 1); snd("steam", 0.8, 1); snd("pass", 1.15, 1.3)
		if plan.ok then snd("stones", 0.8, 0.9) elseif wet then snd("splash", 0.6, 1.3); splash(foot, wet, 16) end
		jolt(2.4)
		calm(); quiet(0.15)
		energy.bolt(3)
		Vfx.blast(foot, dye, 1, true, wet and wet.color)
		wake, along = Vfx.wake(root, dye, BODY)
		chips(foot, plan, 26, 62, 1.1)
		folder = home
	end
	-- t: 0 .. UP, returns where the player is
	function me.fly(t: number): Vector3
		local home = folder
		folder = c.box
		local y = 760 * t + 60 * t * t -- gone at once
		local p = foot + V(0, FEET + max(y, 0), 0)
		local f = pose
		if f then -- one fist ahead, the legs close together, they tremble in the wind
			local q = Body.track(FLIGHT, t)
			q[6] += 0.05 * sin(t * 31); q[8] += 0.05 * sin(t * 31 + 2); q[4] += 0.04 * sin(t * 37)
			f.k, f.pose = 1, q
		end
		root.CFrame = CF(p) * at.Rotation * A(0, 1.8 * t, 0)
		if along then along(p, max(y - high, 1)) end
		high = max(y, 0)
		while torn < 7 and y > 25 + torn * 85 do
			Vfx.ring(foot + V(0, 25 + torn * 85, 0), if torn % 2 == 0 then Color3.new(1, 1, 1) else dye, 62)
			torn += 1
		end
		for _, q in pebbles do -- the loose stones fall back
			q.p.CFrame = CF(q.at + V(0, max(0.2, 2 + 5 * q.t - 40 * t * t), 0)) * A(q.t * 6, q.t * 9, 0)
		end
		folder = home
		return p
	end
	-- the broken place stays for a while, fades and sinks away; now: at once
	function me.stop(now: boolean?)
		if wake then wake() end
		calm(); quiet(0.2)
		Body.stay[char] = nil
		if mine then if Body.fly == pose then Body.fly = nil end else Body.others[char] = nil end
		if now then c.box:Destroy() return end
		local list = {}
		for i, q in pebbles do list[i] = { p = q.p, at = q.at + V(0, 0.2, 0), r = A(q.t * 6, q.t * 9, 0), clear = q.clear } end
		heal(c, list, foot, dye, 0.8)
	end
	return me
end
-- what everybody sees of the end: the blow, the dust, the crater
local function impact(root: BasePart, foot: Vector3, a: Color3, b: Color3, mine: boolean): (Crack, { any })
	local home = folder
	local c = crack(foot, b, 2)
	folder = c.box
	c.set(1, 1)
	local stones = rubble(foot, b, 22)
	for _, q in stones do q.p.CFrame = CF(q.at) * q.r end
	local function snd(n: string, pitch: number, v: number) Fx.sound(n, pitch, v, if mine then nil else root) end
	snd("boom", 0.8, 1.3); snd("steam", 0.95, 1.1)
	if c.plan.ok then snd("crack", 0.6, 1); snd("stones", 0.9, 1) elseif c.plan.water then snd("splash", 0.6, 1.4); splash(foot, c.plan.water, 18) end
	 snd("thunder", 1.3, 0.5)
	Fx.shake(if mine then 2.2 else 1.5 * near(foot))
	Vfx.blast(foot, a, 0.8, false, c.plan.water and c.plan.water.color)
	chips(foot, c.plan, 22, 50, 0.9)
	folder = home
	return c, stones
end
-- another player leaves or lands beside me
function T.watch(char: Model, stage: string, w: number)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or near(root.Position) <= 0 and (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > 420 then return end
	local y = root.Position.Y - FEET
	local foot = V(root.Position.X, (floorAt(V(root.Position.X, y, root.Position.Z), y)), root.Position.Z)
	local at = CF(foot + V(0, FEET, 0)) * A(0, select(2, root.CFrame:ToOrientation()), 0)
	if not folder or not folder.Parent then folder = Instance.new("Folder"); folder.Name = "Travel"; folder.Parent = workspace end
	if stage == "go" then
		local st = STYLE[w]
		local p = power(char, root, at, foot, st.b, false)
		local function here(): boolean return root.Parent ~= nil and Body.others[char] == p.pose end
		Fx.run(GO, function(k) if here() then p.charge(k * GO) end end)
		if here() then
			p.start()
			Fx.run(UP, function(k) if here() then p.fly(k * UP) end end)
		end
		p.stop()
		local sky = root.Position
		task.delay(6, function() if root.Parent and sky.Y > at.Y + 50 and (root.Position - sky).Magnitude < 1 then root.CFrame = at end end) -- the trip did not happen after all
	else
		local st = STYLE[w]
		local pose: any = { k = 1, pose = Body.POSE.land }
		Body.others[char] = pose
		local c, stones = impact(root, foot, st.a, st.b, false)
		Fx.run(3.8, function(k)
			local t = k * 3.8
			pose.pose, pose.k = Body.track(LANDING, t), 1 - smooth((t - 3.2) / 0.55)
		end)
		if Body.others[char] == pose then Body.others[char] = nil end
		heal(c, stones, foot, st.b, 0.6)
	end
end
function T.reset() -- after an error nothing stays on the screen
	T.busy, Body.fly = false, nil
	if T.quiet then T.quiet() end
	table.clear(Body.stay)
	for _, x in workspace:GetChildren() do if x.Name == "Crack" then x:Destroy() end end
	if trip then trip:Destroy() end
	if folder then folder:Destroy() end
end
-- go: changes the world (server + build), returns the landing CFrame. It may take as long as it needs.
function T.play(from: number, w: number, go: () -> CFrame?): boolean
	if T.busy then return false end
	local me = Players.LocalPlayer
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not char or not root then return false end
	T.busy = true
	if T.tell then T.tell("go") end -- everybody around sees it
	local cam = workspace.CurrentCamera
	local gui = Kit.new("Frame", { Name = "Trip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = T.gui }) :: Frame
	trip = gui
	local st = STYLE[w]
	local dye = if STYLE[from] then STYLE[from].b else st.b -- the light under the ground has the colour of the world it belongs to
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Travel", workspace
	local home = folder
	root.Anchored = true
	local set, stop = Fx.loop("rumble")
	local air, still = Fx.loop("wind")
	local rip, hush = Fx.loop("tear") -- the air that is torn by the body
	T.quiet = function() stop(0.3); still(0.3); hush(0.3) end
	Fx.refreshMusic(0.12)
	local at = CF(root.Position) * A(0, select(2, root.CFrame:ToOrientation()), 0)
	local foot = V(at.X, (floorAt(at.Position - V(0, FEET, 0), at.Y - FEET)), at.Z)
	at = CF(foot + V(0, FEET, 0)) * at.Rotation
	local start, fov0 = cam.CFrame, cam.FieldOfView
	local zoom = math.clamp((start.Position - root.Position).Magnitude, 9, 34)
	local cover = Kit.new("Frame", { Name = "Black", BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = gui })
	local bars = {} -- two dark bars like in the cinema
	for i = 0, 1 do bars[i + 1] = Kit.new("Frame", { Name = "Bar", BackgroundColor3 = Color3.new(), Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), ZIndex = 31, Parent = gui }) end
	local function frame(k: number) for i, b in bars do b.Size, b.Position = UDim2.fromScale(1, 0.09), UDim2.fromScale(0, if i == 1 then -0.18 * (1 - k) else 1 + 0.18 * (1 - k)) end end
	for i, b in bars do Kit.edge(b, i - 1) end
	frame(0)
	local title = Kit.text(st.name, 78, { Position = UDim2.new(0, 0, 0.5, -70), Outline = 5, TextTransparency = 1, ZIndex = 32, Parent = gui })
	local sub = Kit.text(st.text, 27, { Position = UDim2.new(0, 0, 0.5, 22), TextTransparency = 1, ZIndex = 32, Parent = gui })
	for _, l in { title, sub } do l.UIStroke.Transparency = 1 end
	cam.CameraType = Enum.CameraType.Scriptable

	-- ---------- 1: the camera backs away, the player gathers power, the ground breaks
	local p = power(char, root, at, foot, dye, true)
	-- the direction from which the shot is taken: from the side where the camera already is, but free of walls
	local back = V(start.X - at.X, 0, start.Z - at.Z)
	back = if back.Magnitude > 2 then back.Unit else -at.LookVector
	local best, score = back, -1
	local w0 = workspace:FindFirstChild("World")
	local swing = 0
	local look = math.atan2(at.LookVector.X, at.LookVector.Z) - math.atan2(back.X, back.Z)
	for i = 0, 8 do -- the camera goes to the front of the player, wherever it was: only there the stance is seen
		local turn = (look + (if i % 2 == 0 then 1 else -1) * (0.5 + 0.22 * (i // 2)) + pi) % (2 * pi) - pi
		local d = A(0, turn, 0) * back
		local hit = nil
		if w0 then ray.FilterDescendantsInstances = { w0 }; hit = workspace:Raycast(foot + V(0, 8, 0), d * 56 + V(0, 15, 0), ray) end
		local free = (if hit then (hit.Position - foot).Magnitude else 60) - math.abs(turn) * 3 - (i // 2)
		if free > score then best, score, swing = d, free, turn end
	end
	local far = math.clamp(score - 6, 15, 22) -- near enough to see how the player stands
	local wide = foot + best * far + V(0, 3 + far * 0.2, 0)
	Body.stay[char] = CFrame.lookAt(foot + V(0, FEET, 0) - best * 9, foot + V(0, FEET, 0)) -- the pets step back behind the player, out of the picture
	Fx.run(GO, function(k)
		local t = k * GO
		local low, load = p.charge(t)
		-- camera: a long way back, then a slow push while the tension grows
		local go = smooth(t / 1.7)
		local flat0 = V(start.X - foot.X, 0, start.Z - foot.Z).Magnitude
		local eye = foot + A(0, swing * smooth(t / 2.1), 0) * back * (flat0 + (far - flat0) * go) + V(0, start.Y - foot.Y + (wide.Y - start.Y) * go + 5 * sin(go * pi), 0)
		eye = eye:Lerp(foot + V(0, 5, 0), 0.22 * smooth((t - 1.8) / 1.7))
		local aim = foot + V(0, FEET + 1.5 * (1 - low), 0)
		cam.CFrame = start.Rotation:Lerp(CFrame.lookAt(eye, aim).Rotation, smooth(t / 0.7)) + eye
		cam.FieldOfView = fov0 + (58 - fov0) * go - 6 * load
		frame(smooth(t / 1.2))
		set(0.95 * smooth((t - 0.9) / 2), 0.6 + 0.35 * k); air(0.1 + 0.2 * k, 0.6)
	end)

	-- ---------- 2: straight up; the camera hardly keeps up
	p.start()
	local speed, slow = Vfx.speed()
	local eye, look = cam.CFrame.Position, foot.Y + FEET
	local last = os.clock()
	Fx.run(UP, function(k)
		local t = k * UP
		local now = os.clock()
		local dt = min(now - last, 0.05)
		last = now
		local p = p.fly(t)
		-- the look follows late, the camera itself even later; both tremble
		look += (p.Y - look) * (1 - math.exp(-dt * (0.6 + 15 * smooth((t - 0.2) / 0.5) + 30 * smooth((t - 0.7) / 0.4))))
		local goal = V(wide.X, p.Y - 40, wide.Z):Lerp(V(p.X, p.Y - 16 + 34 * smooth((t - 0.8) / 0.6), p.Z) + best * 13, smooth((t - 0.45) / 0.7))
		local lag = 1 - math.exp(-dt * (0.15 + 11 * smooth((t - 0.3) / 0.6) + 40 * smooth((t - 0.7) / 0.6)))
		eye += (goal - eye) * lag
		local tremble = (0.9 - 0.35 * k) * (1 + 0.5 * sin(t * 31))
		local jog = V(math.noise(now * 19, 1), math.noise(now * 21, 5), math.noise(now * 17, 9)) * tremble * 1.6
		cam.CFrame = CFrame.lookAt(eye + jog, V(p.X, look, p.Z)) * A(0, 0, 0.16 * math.noise(now * 9, 3) * tremble)
		cam.FieldOfView = 52 + 40 * smooth((t - 0.15) / 0.7)
		speed(CF(eye), smooth((t - 0.55) / 0.4))
		set(0.95 * (1 - k), 1.1); air(0.4 + 0.6 * smooth(k * 2), 0.8 + 1.1 * k); rip(smooth(t / 0.15) * (1 - 0.35 * k), 0.8 + 0.7 * k)
		cover.BackgroundTransparency = 1 - smooth((k - 0.8) / 0.2)
	end)

	-- ---------- 3: black, the next world is being built
	cover.BackgroundTransparency = 0
	home:ClearAllChildren()
	slow()
	p.stop(true)
	air(0.25, 0.7); set(0, 1); rip(0.1, 0.6)
	Fx.sound("reveal", 0.6, 0.6)
	for i, l in { title, sub } do
		task.delay(0.12 + 0.25 * i, function()
			Fx.tween(l, 0.6, { TextTransparency = 0 })
			Fx.tween(l.UIStroke, 0.6, { Transparency = 0 })
		end)
	end
	local t0 = os.clock()
	Fx.mood(w, 0.6)
	local landing = go()
	while os.clock() - t0 < 1.9 do RunS.RenderStepped:Wait() end
	for _, l in { title, sub } do
		Fx.tween(l, 0.35, { TextTransparency = 1 })
		Fx.tween(l.UIStroke, 0.35, { Transparency = 1 })
	end
	local ok = landing ~= nil
	at = landing or at
	foot = V(at.X, (floorAt(at.Position - V(0, FEET, 0), at.Y - FEET)), at.Z)
	at = CF(foot + V(0, FEET, 0)) * at.Rotation
	air(0.8, 1.7); rip(1, 1.5); Fx.sound("pass", 1.3, 1.2) -- coming down
	task.wait(0.35)

	-- ---------- 4: hits the ground, kneels in the crater, stands up; the camera ends in the place of the player's own camera
	if landing and T.tell then T.tell("land") end
	local c2, stones = impact(root, foot, st.a, st.b, true)
	root.CFrame = at
	Body.fly = { k = 1, pose = Body.POSE.land }
	air(0, 1); rip(0, 1)
	local pitch = math.rad(18)
	local aim = (at.LookVector * cos(pitch) - V(0, sin(pitch), 0)).Unit
	local focus = at.Position + V(0, 1.5, 0)
	local final = CFrame.lookAt(focus - aim * zoom, focus)
	local LAND = 3.9
	Body.stay[char] = at * CF(0, 0, zoom + 14) -- they wait behind the camera and run past it to the player in the end
	task.delay(1.35, function() if T.show then T.show() end end)
	Fx.run(LAND, function(k)
		local t = k * LAND
		local f = Body.fly
		if f then f.pose, f.k = Body.track(LANDING, t), 1 - smooth((t - 3.25) / 0.55) end
		root.CFrame = at
		c2.set(1, 0.75 + 0.25 * cos(t * 9) * (1 - k))
		-- low in front of the player, around the side and up behind
		local a = 2.5 * (1 - smooth(t / 3.6))
		local r = 11 + (zoom * cos(pitch) - 11) * smooth(t / 3.5)
		local h = 1.6 + (zoom * sin(pitch) + 1.5 - 1.6) * smooth((t - 0.5) / 3.1)
		local e = at.Position + A(0, a, 0) * (-at.LookVector * r) + V(0, h - (1 - smooth(t / 1.5)) * 1.2, 0)
		local shot = CFrame.lookAt(e, (at.Position - V(0, 0.8, 0)):Lerp(focus, smooth((t - 0.9) / 1.6)))
		cam.CFrame = shot:Lerp(final, smooth((t - 2.9) / 1))
		cam.FieldOfView = 62 + 8 * smooth((t - 0.8) / 2.8)
		cover.BackgroundTransparency = smooth(t / 0.28)
		frame(1 - smooth((t - 2.9) / 0.9))
	end)
	stop(0.5); still(0.5); hush(0.5)
	T.quiet = nil
	Body.fly = nil
	task.spawn(function() -- the pets keep away until the ground is whole again or the player walks on
		local t1, wait_ = os.clock(), Body.stay[char]
		while os.clock() - t1 < 5 and root.Parent and (root.Position - at.Position).Magnitude < 4 do task.wait(0.1) end
		if Body.stay[char] == wait_ then Body.stay[char] = nil end
	end)
	root.CFrame = at
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = false
	cam.CFrame, cam.FieldOfView = final, 70
	Cam.back()
	Fx.refreshMusic()
	T.busy = false
	gui:Destroy()
	task.delay(1.1, function() home:Destroy() end)
	heal(c2, stones, foot, st.b, 1)
	return ok
end
-- ---------- inside one world: a leap over the island like a comet. He crouches, the ground cracks with light, he shoots up, flies head first
-- in a high arc over the zones, rolls once around himself, turns over in the dive and lands on one knee. Everything is counted from the time, no black screen
local SET = 0.85 -- seconds of the crouch
local DOWN = 1.75 -- of the landing
local SPRING: { any } = { { 0, "stand" }, { 0.32, "gather" }, { 0.5, "surge" }, { 0.76, "load" }, { SET, "fly" } }
local function leap(char: Model, root: BasePart, to: CFrame, dye: Color3, mine: boolean, each: (string, number, Vector3, Vector3) -> ())
	local a = CF(root.Position) * A(0, select(2, root.CFrame:ToOrientation()), 0)
	local footA, footB = a.Position - V(0, FEET, 0), to.Position - V(0, FEET, 0)
	local way = V(to.X - a.X, 0, to.Z - a.Z)
	local dir = if way.Magnitude > 3 then way.Unit else a.LookVector
	local long = math.clamp(0.95 + way.Magnitude / 420, 1.25, 2.2)
	local high = math.clamp(34 + way.Magnitude * 0.2, 46, 130)
	local face = CFrame.lookAt(Vector3.zero, dir)
	local pose: any = { k = 0, pose = Body.POSE.stand }
	if mine then Body.fly = pose else Body.others[char] = pose end
	local function snd(n: string, pitch: number, v: number) Fx.sound(n, pitch, v, if mine then nil else root) end
	-- the crouch
	local energy, calm = Vfx.charge(footA, dye, BODY)
	snd("rise", 1.5, 0.7)
	Fx.run(SET, function(k)
		local t = k * SET
		pose.k, pose.pose = smooth(t / 0.16), Body.track(SPRING, t)
		local low = smooth((t - 0.1) / 0.5)
		energy.set(low, smooth((t - 0.45) / 0.35))
		local shiver = 0.05 * low
		root.CFrame = CF(a.Position) * a.Rotation:Lerp(face, smooth(t / 0.45)) * CF(sin(t * 71) * shiver, 0, 0)
		each("set", t, a.Position, dir)
	end)
	-- the leap: two ribbons of light behind him
	calm()
	Vfx.blast(footA, dye, 0.55, true)
	snd("boom", 1.15, 0.8); snd("pass", 1.3, 1); snd("whoosh", 0.8, 1)
	if mine then Fx.shake(1.1) end
	local own: { Instance } = {}
	for i = -1, 1, 2 do
		local p, q = Instance.new("Attachment"), Instance.new("Attachment")
		p.Position, q.Position = V(0.95 * i * BODY, -1.6 * BODY, 0), V(0.4 * i * BODY, -1.6 * BODY, 0)
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.LightEmission, tr.LightInfluence, tr.FaceCamera, tr.MinLength = p, q, 0.42, 0.35, 0, true, 0.05
		tr.Color = ColorSequence.new(dye:Lerp(Color3.new(1, 1, 1), 0.3), dye)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1) })
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		p.Parent, q.Parent, tr.Parent = root, root, root
		for _, x in { p, q, tr } do table.insert(own, x) end
	end
	local function at(e: number): Vector3 return a.Position:Lerp(to.Position, e) + V(0, high * 4 * e * (1 - e), 0) end
	local rings, was = 0, a.Position
	Fx.run(long, function(k)
		local e = k + 0.09 * sin(k * 2 * pi) -- quick away, a breath at the top, quick down
		local p = at(e)
		local v = at(min(e + 0.01, 1)) - at(max(e - 0.01, 0))
		local climb = math.atan2(v.Y, V(v.X, 0, v.Z).Magnitude)
		-- leans into its way; in the last third it goes on over the head until the feet are below again
		local lean = (pi / 2 - climb) * smooth(k / 0.12)
		lean += (2 * pi - lean) * smooth((k - 0.66) / 0.31)
		local roll = 2 * pi * smooth((k - 0.2) / 0.4)
		pose.k = 1
		local open = smooth((k - 0.62) / 0.1)
		local list = { { 0, "fly" }, { 0.66, "fly" }, { 0.8, "tuck" }, { 0.92, "touch" }, { 1, "land" } }
		pose.pose = if open > 0 then Body.track(list, k) else Body.track({ { 0, "fly" }, { 1, "fly" } }, k)
		root.CFrame = CF(p) * face:Lerp(to.Rotation, smooth((k - 0.7) / 0.3)) * A(-lean, 0, 0) * A(0, roll, 0)
		if rings < 3 and k > 0.07 + rings * 0.09 then
			rings += 1
			Vfx.ring(p, if rings % 2 == 1 then Color3.new(1, 1, 1) else dye, 20)
		end
		was = p
		each("fly", k, p, dir)
	end)
	-- down on one knee
	root.CFrame = to
	for _, x in own do if x:IsA("Trail") then x.Enabled = false end end
	task.delay(0.8, function() for _, x in own do x:Destroy() end end)
	Vfx.blast(footB, dye, 0.5, false)
	Vfx.ring(footB + V(0, 0.4, 0), dye, 34)
	Fx.burst(footB + V(0, 0.6, 0), Color3.fromRGB(226, 214, 190), 16, 20, 2.2, true)
	snd("boom", 1.2, 0.9); snd("stones", 1.2, 0.5)
	if mine then Fx.shake(1.2) end
	Fx.run(DOWN, function(k)
		local t = k * DOWN
		pose.pose, pose.k = Body.track(LANDING, t * 2.15), 1 - smooth((t - 1.4) / 0.34)
		root.CFrame = to
		each("land", t, to.Position, dir)
	end)
	if mine then Body.fly = nil elseif Body.others[char] == pose then Body.others[char] = nil end
end
-- somebody else leaps
function T.seen(char: Model, to: CFrame, dye: Color3)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or near(root.Position) <= 0 and near(to.Position) <= 0 then return end
	pcall(leap, char, root, to, dye, false, function() end)
	Body.others[char] = nil
end
-- my own leap, with the camera: it falls back, flies behind him over the island and comes to rest in his own camera
function T.hop(to: CFrame, z: number, dye: Color3)
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if T.busy or not char or not root then return end
	T.busy = true
	if T.tell then T.tell("hop", z) end
	root.Anchored = true
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local start, fov0 = cam.CFrame, cam.FieldOfView
	local zoom = math.clamp((start.Position - root.Position).Magnitude, 9, 34)
	local air, still = Fx.loop("wind")
	T.quiet = function() still(0.3) end
	local speed, slow = Vfx.speed()
	local pitch = math.rad(18)
	local aim = (to.LookVector * cos(pitch) - V(0, sin(pitch), 0)).Unit
	local focus = to.Position + V(0, 1.5, 0)
	local final = CFrame.lookAt(focus - aim * zoom, focus)
	local flat0 = V(start.X - root.Position.X, 0, start.Z - root.Position.Z)
	local eye, look = start.Position, root.Position
	local last, moved = os.clock(), false
	local from, fromFov = start, fov0
	local rest0 = final.Position - to.Position
	Body.stay[char] = root.CFrame -- the pets stay on the ground
	leap(char, root, to, dye, true, function(stage: string, t: number, p: Vector3, dir: Vector3)
		local now = os.clock()
		local dt = min(now - last, 0.05)
		last = now
		if stage == "set" then -- only a little nearer: it turns behind him in the air, where nothing is in its way
			local k = smooth(t / SET)
			local d0 = if flat0.Magnitude > 1 then flat0.Unit else -dir
			local r = max(flat0.Magnitude, 4) * (1 - k) + 17 * k
			eye = V(p.X, 0, p.Z) + d0 * r + V(0, start.Y + (p.Y + 8 - start.Y) * k, 0)
			look = p + V(0, 1.5 - 1.2 * k, 0)
			cam.CFrame = start.Rotation:Lerp(CFrame.lookAt(eye, look).Rotation, smooth(t / 0.4)) + eye
			cam.FieldOfView = fov0 + (60 - fov0) * k
			air(0.15 * k, 0.8)
		elseif stage == "fly" then
			if not moved and t > 0.3 then moved = true; Body.stay[char] = to * CF(0, 0, zoom + 14) end -- the pets wait over there and come running
			local far = smooth(t / 0.25)
			local side = V(-dir.Z, 0, dir.X)
			local rest = smooth((t - 0.6) / 0.4)
			-- always the same distance to him: only the side from which he is seen turns, until it is the side of his own camera
			local flat1 = V(rest0.X, 0, rest0.Z)
			local turn = math.atan2((-dir):Cross(flat1.Unit).Y, (-dir):Dot(flat1.Unit))
			local d0 = if flat0.Magnitude > 1 then flat0.Unit else -dir
			local turn0 = math.atan2(d0:Cross(-dir).Y, d0:Dot(-dir))
			local wide = 16 + 3 * far
			local goal = p + A(0, turn * rest - turn0 * (1 - smooth(t / 0.4)), 0) * -dir * (wide + (flat1.Magnitude - wide) * rest) + side * 5 * sin(t * pi) * (1 - rest) + V(0, 4 + 5 * smooth((t - 0.12) / 0.4) + (rest0.Y - 9) * rest, 0)
			eye += (goal - eye) * (1 - math.exp(-dt * (3.5 + 9 * smooth(t / 0.35))))
			look += (p + dir * 6 * (1 - rest) - look) * (1 - math.exp(-dt * 16))
			local x = 0.25 * (1 - rest) * smooth(t / 0.1)
			local jog = V(math.noise(now * 15, 1), math.noise(now * 17, 5), math.noise(now * 13, 9)) * x
			cam.CFrame = CFrame.lookAt(eye + jog, look) * A(0, 0, -0.1 * sin(t * 2 * pi))
			cam.FieldOfView = 60 + 18 * sin(min(t * 1.25, 1) * pi) ^ 0.7
			speed(CF(eye) * CFrame.lookAt(Vector3.zero, dir) * A(-pi / 2, 0, 0), smooth(t / 0.15) * (1 - smooth((t - 0.7) / 0.2)) * 0.8)
			air(0.35 + 0.6 * sin(t * pi), 0.8 + 0.7 * t)
			from, fromFov = cam.CFrame, cam.FieldOfView
		else
			if T.show and t > 0.5 then T.show() end
			if t < 0.05 then slow() end
			air(0, 1)
			local k = smooth(t / (DOWN - 0.15))
			local low = CFrame.lookAt(focus - (to.LookVector * cos(pitch * 0.5) - V(0, sin(pitch * 0.5), 0)).Unit * zoom * 0.8 , to.Position)
			cam.CFrame = from:Lerp(low, smooth(t / 0.7)):Lerp(final, k)
			cam.FieldOfView = fromFov + (70 - fromFov) * smooth(t / 0.9)
		end
	end)
	still(0.4)
	T.quiet = nil
	root.CFrame = to
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = false
	cam.CFrame, cam.FieldOfView = final, 70
	Cam.back()
	Body.stay[char] = nil
	T.busy = false
end
T.broken, T.heal, T.rubble, T.splash = crack, heal, rubble, splash
return T
