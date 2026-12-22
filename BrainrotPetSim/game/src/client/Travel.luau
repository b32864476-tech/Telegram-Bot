--!strict
-- Trips between worlds. The camera backs far away, the player takes the stance of a fighter and gathers power, the ground breaks around
-- the feet and shakes. Then the body snaps straight and is gone upwards almost at once, torn air behind it, and the shaking camera hardly keeps up. Black screen while the next world is being built. There the player has just hit
-- the ground, stands up, and the crack under the feet heals slowly.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.ui.Kit)
local Body = require(script.Parent.Body)
local Vfx, Mesh = require(script.Parent.Vfx), require(script.Parent.Mesh)
local Theme = require(Shared.Theme)
local Places = require(Shared.Places)
local BODY = require(Shared.Config).BodyScale
local FEET = 3 * BODY -- from the middle of the player down to the ground
local T = {}
T.busy = false
T.tell = nil :: ((string) -> ())? -- lets the server show my trip to the others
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
local function cube(n: number, size: Vector3, color: Color3): BasePart
	local m = Mesh.get("Props", "Cube" .. n)
	if not m then return part(size, color) end
	local p = m.items[1].part:Clone() :: BasePart
	p.Size, p.Color, p.Parent = size, color, folder
	return p
end
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, floor, max, min = math.sin, math.cos, math.pi, math.floor, math.max, math.min
local function dice(a: number, b: number): number return sin(a * 12.9898 + b * 78.233) * 43758.5453 % 1 end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local function floorAt(p: Vector3, y: number): (number, BasePart?)
	local w = workspace:FindFirstChild("World")
	if not w then return y end
	ray.FilterDescendantsInstances = { w }
	local r = workspace:Raycast(V(p.X, y + 5, p.Z), V(0, -12, 0), ray)
	return if r then r.Position.Y else y, r and r.Instance
end

-- everything that breaks out of the ground has the colour of the floor the player stands on
local function soil(foot: Vector3): Color3
	local _, under = floorAt(foot, foot.Y)
	if under and under.Name == "Sand" then return under.Color end
	local best = nil :: Color3?
	for w, o in Places.Offset do
		for _, d in { V(0, 0, 0), V(4, 0, 0), V(-4, 0, 0), V(0, 0, 4), V(0, 0, -4), V(12, 0, 0), V(-12, 0, 0), V(0, 0, 12), V(0, 0, -12) } do
			best = best or Mesh.floorColor(w, foot - o + d)
		end
	end
	return best or C(150, 146, 158)
end

-- ---------- the broken ground: black cracks run out from the feet over the floor of the world, plates of it stand up around them
type Arm = { p: BasePart, size: Vector3, off: Vector3, cf: CFrame, far: number, late: number }
type Crack = { set: (number, number, number?) -> (), box: Folder }
local function crack(foot: Vector3, color: Color3, seed: number): Crack
	local home = folder
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Crack", workspace
	local box = folder
	-- ten black arms (gen/crack.py). Each one lies on the slope of the ground under it and ends where the ground breaks off
	local arms: { Arm } = {}
	local model = Mesh.get("Props", "Crack")
	local yaw = seed * 1.3
	for i, it in if model then model.items else {} do
		if Fx.low and i % 2 == 0 then continue end
		local mid = A(0, yaw, 0) * V(it.offset.X, 0, it.offset.Z)
		local dir = mid.Unit
		local n, sum, far = 0, 0, 0
		local hs = {}
		for r = 3, 24, 3 do
			local h = (floorAt(foot + dir * r, foot.Y)) - foot.Y
			if math.abs(h - (if n > 0 then hs[n] else 0)) > 1.3 then break end -- a step, a wall, water
			n += 1
			hs[n] = h
			sum += h / r
			far = r
		end
		local slope = if n > 0 then sum / n else 0
		local up = 0
		for k, h in hs do up = max(up, h - slope * k * 3) end
		local p = it.part:Clone() :: BasePart
		p.Color, p.Material, p.CastShadow, p.Transparency = Color3.new(), Enum.Material.Neon, false, 1
		p.Parent = box
		local cf = CF(foot + V(0, 0.2 + min(up, 0.3), 0)) * CFrame.lookAt(Vector3.zero, dir + V(0, slope, 0)) * CFrame.lookAt(Vector3.zero, dir):Inverse() * A(0, yaw, 0)
		arms[i] = { p = p, size = it.part.Size, off = it.offset, cf = cf, far = math.clamp(far / 24, 0.12, 1), late = 0.22 * dice(i, seed) }
	end
	-- plates of the floor
	local tone = soil(foot)
	local plates = {}
	for ring = 1, 2 do
		local n = if ring == 1 then 9 else 13
		for i = 1, n do
			local a = (i + 0.5 * dice(i, ring)) / n * pi * 2
			local r = ring * 2.7 + 0.8 + dice(i, ring + 2)
			local s = V(1.9 + dice(i, 1), 0.7, 1.5 + 0.8 * dice(i, 2)) * (if ring == 1 then 1 else 1.25)
			table.insert(plates, { p = cube(2, s, tone), cf = CF(foot + V(cos(a) * r, 0, sin(a) * r)) * A(0, -a + pi / 2, 0), t = r, lean = 0.35 + 0.3 * dice(i, 8), up = 0.1 + 0.5 * dice(i, 9) })
		end
	end
	local lamp = part(Vector3.one, color)
	lamp.Transparency, lamp.CFrame = 1, CF(foot + V(0, 2, 0))
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows, glow.Parent = color, 26, 0, false, lamp
	folder = home
	-- open: how far the cracks have run (0..1), light: how strong they shine
	-- gone: 0 whole .. 1 everything is see-through and has sunk into the ground
	local function set(open: number, light: number, gone: number?)
		local g = gone or 0
		local far = open * 26
		for _, a in arms do
			local k = smooth((open * 1.22 - a.late) / 1) * a.far
			local size = V(k, 1, k)
			a.p.Size = V(max(a.size.X * k, 0.05), a.size.Y, max(a.size.Z * k, 0.05))
			a.p.CFrame = CF(0, -0.5 * g, 0) * a.cf * CF(a.off * size)
			a.p.Transparency = if k > 0.02 then g else 1
		end
		for _, q in plates do
			local k = smooth((far - q.t) / 5)
			q.p.CFrame = q.cf * CF(0, -0.5 + (0.32 + q.up) * k - 1.5 * g, 0) * A(-q.lean * k, 0, 0)
			q.p.Transparency = if k > 0.01 then g else 1
		end
		glow.Brightness = 3 * light * open * (1 - g)
	end
	set(0, 0)
	return { set = set, box = box }
end

-- what everybody sees of the start: the stance, the light, the broken ground, the shot into the sky. mine: it is my own trip
local CROUCH, GO, UP = 1.25, 3.5, 1.75
local function near(at: Vector3): number -- far away the ground shakes less
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 170, 0, 1)
end
local function rubble(foot: Vector3, color: Color3, n: number): { any } -- stones that lie around the crater
	local out, tone = {}, soil(foot)
	for i = 1, if Fx.low then n // 2 else n do
		local a, r = dice(i, 21) * pi * 2, 6 + 13 * dice(i, 22) ^ 1.5
		local q = foot + V(cos(a) * r, 0, sin(a) * r)
		local s = 0.5 + 1.1 * dice(i, 23)
		out[i] = { p = cube(1, V(s, s * 0.9, s * 1.1), tone), at = V(q.X, (floorAt(q, foot.Y)) + s * 0.3, q.Z), r = A(i, i * 2, i * 3) }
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
				q.p.CFrame, q.p.Transparency = CF(q.at - V(0, 1.3 * x, 0)) * q.r, x
			end
		end)
		c.box:Destroy()
	end)
end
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
	local pebbles, tone = {}, soil(foot)
	for i = 1, if Fx.low then 12 else 34 do
		local a, r = dice(i, 1) * pi * 2, 3 + 15 * dice(i, 2)
		local q = foot + V(cos(a) * r, 0, sin(a) * r)
		pebbles[i] = { p = cube(1, Vector3.one * (0.5 + 0.9 * dice(i, 3)), tone), at = V(q.X, (floorAt(q, foot.Y)), q.Z), t = dice(i, 5) }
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
			local snap = smooth((t - GO + 0.13) / 0.13) -- the body snaps straight, that is the start
			f.k, f.power, f.arms, f.head, f.wave = smooth(t / 0.4), low * (0.8 + 0.2 * load) * (1 - snap), 0.1 * (1 - low), 0.32 * low - 0.75 * load, (0.03 * low + 0.07 * load) * (1 - snap)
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
		-- the cracks run in jumps, every jump is heard
		local x = math.clamp((t - CROUCH - 0.25) / 1.9, 0, 1) * 5
		local open = (floor(x) + smooth((x % 1) * 2.6)) / 5 * 0.86
		if floor(x) > steps or (steps == 0 and x > 0) then
			steps = floor(x) + (if x > 0 and steps == 0 and floor(x) == 0 then 1 else 0)
			snd("crack", 0.7 + 0.12 * steps, 0.6 + 0.08 * steps)
			jolt(0.35 + 0.12 * steps)
			snd("stones", 0.9 + 0.08 * steps, 0.35 + 0.12 * steps)
			energy.puff()
			Fx.chips(foot, tone, 5 + steps * 2, 16 + 4 * steps, 0.6, true)
		end
		c.set(open, smooth((t - CROUCH) / 2) * (0.6 + 0.2 * sin(t * 21)))
		if t > CROUCH then jolt(0.05 + 0.3 * smooth((t - CROUCH) / 2.2)) end
		for _, p in pebbles do
			local q = smooth((t - CROUCH - 0.5 - p.t) / 1.4)
			p.p.CFrame = CF(p.at + V(0, 0.2 + q * (2 + 5 * p.t) + 0.25 * sin(t * 5 + p.t * 20) * q, 0)) * A(t * 2 * q + p.t * 6, p.t * 9, t * q)
		end
		return low, load
	end
	function me.start()
		local home = folder
		folder = c.box
		c.set(1, 1)
		-- the blow, the thunder of the light that breaks free, the sound barrier, the smoke, and the body that rips through the air
		snd("boom", 0.7, 1.2); snd("sonic", 1, 1); snd("thunder", 1.1, 1); snd("steam", 0.8, 1); snd("pass", 1.15, 1.3); snd("stones", 0.8, 0.9)
		jolt(2.4)
		calm(); quiet(0.15)
		energy.bolt(3)
		Vfx.blast(foot, dye, 1, true)
		wake, along = Vfx.wake(root, dye, BODY)
		Fx.chips(foot, tone, 26, 62, 1.1, true)
		folder = home
	end
	-- t: 0 .. UP, returns where the player is
	function me.fly(t: number): Vector3
		local home = folder
		folder = c.box
		local y = 760 * t + 60 * t * t -- gone at once
		local p = foot + V(0, FEET + max(y, 0), 0)
		local f = pose
		if f then f.k, f.low, f.arms, f.legs, f.head, f.wave = 1, 0, 0.15, 0.05, -0.55, 0.1 end
		root.CFrame = CF(p) * at.Rotation * A(0, 5 * t, 0)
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
		for i, q in pebbles do list[i] = { p = q.p, at = q.at + V(0, 0.2, 0), r = A(q.t * 6, q.t * 9, 0) } end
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
	snd("boom", 0.8, 1.3); snd("crack", 0.6, 1); snd("steam", 0.95, 1.1); snd("stones", 0.9, 1); snd("thunder", 1.3, 0.5)
	Fx.shake(if mine then 2.2 else 1.5 * near(foot))
	Vfx.blast(foot, a, 0.8, false)
	Fx.chips(foot, soil(foot), 22, 50, 0.9, true)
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
		local pose: any = { arms = 0.3, legs = 0, head = 0.55, wave = 0, k = 1, low = 1, hand = 1 }
		Body.others[char] = pose
		local c, stones = impact(root, foot, st.a, st.b, false)
		Fx.run(3.2, function(k)
			local t = k * 3.2
			local up = smooth((t - 1.25) / 1)
			pose.low, pose.hand, pose.head, pose.arms, pose.k = 1 - up, 1 - smooth((t - 1.1) / 0.6), 0.55 * (1 - smooth((t - 0.8) / 0.8)), 0.3 * (1 - up), 1 - smooth((t - 2.3) / 0.7)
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
	local function frame(k: number) for _, b in bars do b.Size = UDim2.fromScale(1, 0.09 * k) end end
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
	for i = 0, 8 do -- the camera flies around to the front, where the stance is seen best
		local turn = 2.35 + (i + 1) // 2 * (if i % 2 == 0 then 0.3 else -0.3)
		local d = A(0, turn, 0) * back
		local hit = nil
		if w0 then ray.FilterDescendantsInstances = { w0 }; hit = workspace:Raycast(foot + V(0, 8, 0), d * 56 + V(0, 15, 0), ray) end
		local free = (if hit then (hit.Position - foot).Magnitude else 60) - i * 1.5
		if free > score then best, score, swing = d, free, turn end
	end
	local far = math.clamp(score - 6, 24, 44)
	local wide = foot + best * far + V(0, 7 + far * 0.24, 0)
	Fx.run(GO, function(k)
		local t = k * GO
		local low, load = p.charge(t)
		-- camera: a long way back, then a slow push while the tension grows
		local go = smooth(t / 1.7)
		local flat0 = V(start.X - foot.X, 0, start.Z - foot.Z).Magnitude
		local eye = foot + A(0, swing * smooth(t / 2.1), 0) * back * (flat0 + (far - flat0) * go) + V(0, start.Y - foot.Y + (wide.Y - start.Y) * go + 5 * sin(go * pi), 0)
		eye = eye:Lerp(foot + V(0, 5, 0), 0.16 * smooth((t - 1.8) / 1.7))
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
	Body.fly = { arms = 0.3, legs = 0, head = 0.55, wave = 0, k = 1, low = 1, hand = 1 }
	air(0, 1); rip(0, 1)
	local pitch = math.rad(18)
	local aim = (at.LookVector * cos(pitch) - V(0, sin(pitch), 0)).Unit
	local focus = at.Position + V(0, 1.5, 0)
	local final = CFrame.lookAt(focus - aim * zoom, focus)
	local LAND = 3.3
	Body.stay[char] = at * CF(0, 0, zoom + 14) -- they wait behind the camera and run past it to the player in the end
	task.delay(1.35, function() if T.show then T.show() end end)
	Fx.run(LAND, function(k)
		local t = k * LAND
		local up = smooth((t - 1.25) / 1)
		local f = Body.fly
		if f then f.low, f.hand, f.head, f.arms, f.k = 1 - up, 1 - smooth((t - 1.1) / 0.6), 0.55 * (1 - smooth((t - 0.8) / 0.8)), 0.3 * (1 - up), 1 - smooth((t - 2.5) / 0.7) end
		root.CFrame = at
		c2.set(1, 0.75 + 0.25 * cos(t * 9) * (1 - k))
		-- low in front of the player, around the side and up behind
		local a = 2.5 * (1 - smooth(t / 3))
		local r = 11 + (zoom * cos(pitch) - 11) * smooth(t / 2.9)
		local h = 1.6 + (zoom * sin(pitch) + 1.5 - 1.6) * smooth((t - 0.5) / 2.5)
		local e = at.Position + A(0, a, 0) * (-at.LookVector * r) + V(0, h - (1 - smooth(t / 1.5)) * 1.2, 0)
		local shot = CFrame.lookAt(e, (at.Position - V(0, 0.8, 0)):Lerp(focus, smooth((t - 0.9) / 1.6)))
		cam.CFrame = shot:Lerp(final, smooth((t - 2.3) / 1))
		cam.FieldOfView = 62 + 8 * smooth((t - 0.8) / 2.2)
		cover.BackgroundTransparency = smooth(t / 0.28)
		frame(1 - smooth((t - 2.3) / 0.9))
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
	cam.CameraType = Enum.CameraType.Custom
	Fx.refreshMusic()
	T.busy = false
	gui:Destroy()
	task.delay(1.1, function() home:Destroy() end)
	heal(c2, stones, foot, st.b, 1)
	return ok
end
T.broken, T.heal = crack, heal
return T
