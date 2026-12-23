-- lune run tests/film/film <outdir> <part> : plays the real game scripts like an actor and writes every frame down (see rec.luau). part: 1 = first world, 2..5 = trip to that world
local fs, process, roblox, serde = require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local E = require("../engine")
local V, CF, A = roblox.Vector3.new, roblox.CFrame.new, roblox.CFrame.Angles
local OUT, PART, ONLY = process.args[1], tonumber(process.args[2]) or 1, process.args[3]
math.randomseed(7)
E.viewport = roblox.Vector2.new(1280, 720)
local R = require("./rec")(E, OUT)
E.project()
local root, S = E.root, E.S
local me = E.join(101, "NovaPlays")
pcall(function() E.set(me, "DisplayName", "Nova") end)
E.me = me
E.set(S("Players"), "LocalPlayer", me)
local srv, cli
for _, s in E.scripts do if s:IsA("LocalScript") and s.Name ~= "Boot" then cli = s elseif s.Name == "Main" then srv = s end end
local Places = E.run(S("ServerScriptService").Game.Shared.Places, "")
local floors: { [number]: any } = {}
for w = 1, 5 do
	local g = {}
	for _, f in serde.decode("json", fs.readFile("data/World" .. w .. ".json")).floors do
		local v = f[4]
		for t = 1, #v, 6 do
			local tri = { f[2], v[t], v[t + 1], v[t + 2], v[t + 3], v[t + 4], v[t + 5] }
			for x = math.min(tri[2], tri[4], tri[6]) // 40, math.max(tri[2], tri[4], tri[6]) // 40 do
				for z = math.min(tri[3], tri[5], tri[7]) // 40, math.max(tri[3], tri[5], tri[7]) // 40 do
					local k = x * 1000 + z; g[k] = g[k] or {}; table.insert(g[k], tri)
				end
			end
		end
	end
	floors[w] = g
end
E.ray = function(from, dir)
	for w = 1, 5 do
		local p = from - Places.Offset[w]
		if math.abs(p.X) < 2500 and math.abs(p.Z) < 2500 then
			local best
			for _, t in floors[w][(p.X // 40) * 1000 + p.Z // 40] or {} do
				if t[1] <= p.Y and t[1] >= p.Y + dir.Y and (not best or t[1] > best) then
					local function s(ax, az, bx, bz) return (bx - ax) * (p.Z - az) - (bz - az) * (p.X - ax) end
					local a, b, c = s(t[2], t[3], t[4], t[5]), s(t[4], t[5], t[6], t[7]), s(t[6], t[7], t[2], t[3])
					if (a >= 0 and b >= 0 and c >= 0) or (a <= 0 and b <= 0 and c <= 0) then best = t[1] end
				end
			end
			return if best then { Position = V(from.X, best + Places.Offset[w].Y, from.Z) } else nil
		end
	end
	return nil
end
-- ---------- the stage ----------
local F: any = { cam = nil, dist = 23, up = 9, turn = 0, cap = nil, cursor = nil, blend = 1 }
local dt = 1 / 30
local raw = E.raw
local function smooth(k) k = math.clamp(k, 0, 1) return k * k * k * (k * (k * 6 - 15) + 10) end
local body: any = { yaw = 0, vy = 0, air = false, path = nil, speed = 32, camYaw = 0 }
local M: any = {}
local cam = E.workspace.CurrentCamera
local gui = me.PlayerGui
local HRP = function() return me.Character.HumanoidRootPart end
local cf = CF
local SEEN = {}
local JOINT = {
	{ "HumanoidRootPart", "RootJoint", "Torso", cf(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), cf(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0) },
	{ "Torso", "Neck", "Head", cf(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), cf(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0) },
	{ "Torso", "Right Shoulder", "Right Arm", cf(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), cf(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0) },
	{ "Torso", "Left Shoulder", "Left Arm", cf(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), cf(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0) },
	{ "Torso", "Right Hip", "Right Leg", cf(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), cf(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0) },
	{ "Torso", "Left Hip", "Left Leg", cf(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), cf(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0) },
}
local SCALE = 1
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function actor()
	local c = me.Character
	if not c or not M.Pets then return end
	local h = c.HumanoidRootPart
	local hum = c.Humanoid
	if h.Anchored then body.path = nil; body.air = false; local _, y = h.CFrame:ToOrientation(); body.yaw = y return end
	local p = h.CFrame.Position
	local v = h.AssemblyLinearVelocity
	if v.Y > 60 and not body.air then body.air = true; body.vy = v.Y; body.kick = V(v.X, 0, v.Z) end
	local flat = V(0, 0, 0)
	if body.path then
		local goal = body.path[1]
		local d = V(goal.X - p.X, 0, goal.Z - p.Z)
		if d.Magnitude < 1.2 then table.remove(body.path, 1); if #body.path == 0 then body.path = nil end
		else
			flat = d.Unit * math.min(body.speed, d.Magnitude * 6)
			body.yaw += wrap(math.atan2(-d.X, -d.Z) - body.yaw) * (1 - math.exp(-dt * 9))
		end
	elseif body.face then
		local d = body.face - p
		body.yaw += wrap(math.atan2(-d.X, -d.Z) - body.yaw) * (1 - math.exp(-dt * 6))
	end
	local g = M.Pets.ground(p)
	if body.air then
		flat += body.kick or V(0, 0, 0)
		body.vy -= 196.2 * dt
		p += V(flat.X, body.vy, flat.Z) * dt
		if g and p.Y <= g + 3 and body.vy < 0 then p = V(p.X, g + 3, p.Z); body.air = false; body.vy = 0; body.kick = nil end
	else
		p += flat * dt
		if g then p = V(p.X, p.Y + (g + 3 - p.Y) * (1 - math.exp(-dt * 16)), p.Z) end
	end
	E.set(hum, "FloorMaterial", if body.air then E.Enum.Material.Air else E.Enum.Material.Grass)
	E.set(hum, "MoveDirection", if flat.Magnitude > 1 then flat.Unit else V(0, 0, 0))
	h.AssemblyLinearVelocity = V(flat.X, if body.air then body.vy else 0, flat.Z)
	h.CFrame = CF(p) * A(0, body.yaw, 0)
end
local function follow()
	if tostring(cam.CameraType) == "Enum.CameraType.Scriptable" then F.blend, F.from = 0, cam.CFrame; body.camYaw = body.yaw return end
	local c = me.Character
	if not c or not M.Pets then return end
	local h = HRP()
	if F.view then body.camYaw += wrap(F.view - body.camYaw) * (1 - math.exp(-dt * 3)) else body.camYaw += wrap(body.yaw - body.camYaw) * (1 - math.exp(-dt * 2)) end
	local p = h.CFrame.Position
	F.py = (F.py or p.Y) + (p.Y - (F.py or p.Y)) * (1 - math.exp(-dt * 8))
	if math.abs(F.py - p.Y) > 60 then F.py = p.Y end
	p = V(p.X, F.py, p.Z)
	local back = A(0, body.camYaw, 0) * V(0, 0, 1)
	local want = E.lookAt(p + back * F.dist + V(0, F.up, 0), p + V(0, 1.5, 0))
	F.blend = math.min(1, F.blend + dt / 0.7)
	cam.CFrame = if F.blend < 1 and F.from then F.from:Lerp(want, smooth(F.blend)) else want
	if F.blend >= 1 then cam.FieldOfView = 70 end
end
local clock = 0
local function tick()
	clock += dt
	actor()
	if not F.cam then follow() end
	E.step(dt)
	R.step(dt)
	if F.cam then local c, fov = F.cam(clock); cam.CFrame = c; cam.FieldOfView = fov or 62 end
	local c = me.Character
	if c and c:FindFirstChild("Torso") then
		for _, j in JOINT do
			local a, b = c:FindFirstChild(j[1]), c:FindFirstChild(j[3])
			local m = a:FindFirstChild(j[2])
			local q = SCALE
			local c0 = j[4].Rotation + j[4].Position * q
			if m and not SEEN[m] then SEEN[m] = true; m.C0 = c0 end
			b.CFrame = a.CFrame * (m and m.C0 or c0) * (m and m.Transform or CF()) * (j[5].Rotation + j[5].Position * q):Inverse()
		end
	end
	R.frame({ cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, cur = F.cursor, cap = F.cap, finger = M.Tutorial and M.Tutorial.point and raw[M.Tutorial.point].id or nil, w = M.World and M.World.id or 1, l = F.hum and F.hum() or {} })
	local n = 0
	for e, k in E.errors do n += 1; print("ERROR x" .. k .. ": " .. e) end
	if n > 0 then process.exit(1) end
end
local function go(t: number, stop: (() -> boolean)?): boolean
	local e = E.now + t
	while E.now < e do tick(); if stop and stop() then return true end end
	return false
end
local function find(text, where)
	for _, d in (where or gui):GetDescendants() do
		if d:IsA("TextLabel") and d.Text == text then
			local b = d
			while b and not b:IsA("GuiButton") do b = b.Parent end
			if b then return b end
		end
	end
	return nil
end
local function click(b, after)
	assert(b, "no button to click " .. debug.traceback())
	F.cursor = { i = raw[b].id, d = false }
	go(0.55)
	E.fire(E.sig(b, "MouseEnter"))
	go(0.12)
	F.cursor = { i = raw[b].id, d = true }
	E.fire(E.sig(b, "MouseButton1Down"))
	go(0.1)
	F.cursor = { i = raw[b].id, d = false }
	E.fire(E.sig(b, "MouseButton1Up"))
	E.fire(E.sig(b, "Activated"))
	go(after or 1)
end
local function cap(big, small, top) F.cap = if big and not process.env.NOCAP then { big, small or "", top == true } else nil end
-- curve through points
local function spline(P, k)
	local n = #P
	local x = math.clamp(k, 0, 1) * (n - 1)
	local i = math.min(math.floor(x), n - 2)
	local t = x - i
	local a, b, c, d = P[math.max(i, 1)], P[i + 1], P[i + 2], P[math.min(i + 3, n)]
	return ((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t * t * t) * 0.5
end
-- flight: list of { eye, look } in the coordinates of the first world; the other worlds are mirrored copies
local function fly(t, list, fov, stop)
	local w = M.World.id
	local mx, mz = if w == 2 or w == 4 then -1 else 1, if w >= 3 and w < 5 then -1 else 1
	local O = Places.Offset[w]
	local e, l = {}, {}
	for i, q in list do e[i] = O + V(q[1] * mx, q[2], q[3] * mz); l[i] = O + V(q[4] * mx, q[5], q[6] * mz) end
	local a = clock
	F.cam = function(now)
		local k = (now - a) / t
		k = 0.88 * k + 0.12 * smooth(k)
		return E.lookAt(spline(e, k), spline(l, k)), fov
	end
	go(t, stop)
end
-- ---------- start of the game ----------
E.rec = R
if process.env.AWAY then -- an old player comes back after so many seconds
	local G = S("ServerScriptService").Game
	local St, Lo = E.need(G.Server.Store), E.need(G.Shared.Logic)
	local real = St.load
	St.load = function(id, now)
		local s, can = real(id, now)
		s.coins, s.total, s.tutorial, s.streak, s.last = 5200, 90000, 3, 2, now - (tonumber(process.env.AWAY) :: number)
		for i, p in { "CapybarelloTosterino", "GattinoCactusini", "PinguinoGelatoni" } do Lo.give(s, p, "old" .. i) end
		if process.env.WORLD then -- in this world
			s.world = tonumber(process.env.WORLD) :: number
			for w = 1, s.world do s.unlocked[w .. "1"] = true end
		end
		return s, can
	end
end
if process.env.AWAY then E.need(S("ServerScriptService").Game.Shared.Config).Return.secret = if ONLY == "meteor" then 1 else 0 end
if process.env.WORLD == "3" or process.env.WORLD == "4" then E.sun = V(1.2, 2.2, 1.3).Unit end -- the sun of the painter
E.task.spawn(function() E.run(srv, "") end)
E.go(2)
if process.args[3] == "load" then R.start("load") end
E.task.spawn(function() E.run(cli, "") end)
local client = root.StarterPlayer.StarterPlayerScripts.Game.Client
for _, k in { "World", "Pets", "Mesh", "Fx", "Tutorial", "Hatch", "Travel", "Sky" } do M[k] = E.module(client[k]) end
local Kit = E.module(client.ui.Kit)
M.Sky.Size = 32
do -- the small pictures of particles for the painter
	local Spark = E.module(client.Spark)
	for n, f in Spark.shapes do
		local b = buffer.create(48 * 48 * 2)
		for y = 1, 46 do for x = 1, 46 do
			local a, l = f((x + 0.5) / 24 - 1, (y + 0.5) / 24 - 1)
			buffer.writeu8(b, y * 48 + x, math.clamp(a, 0, 1) * 255); buffer.writeu8(b, 2304 + y * 48 + x, math.clamp(l, 0, 1) * 255)
		end end
		fs.writeFile(OUT .. "/pic_" .. n .. ".raw", buffer.tostring(b))
	end
end
SCALE = E.module(client.Parent.Shared.Config).BodyScale
Kit.drawPet = function() end -- the painter shows ready pictures of the same models
local get = M.Mesh.get
local Mut = E.module(client.Parent.Shared.Mutations)
local paint = Mut.paint
local painted: any = nil
local later = {} -- writing files stops the thread, so they are written between the scenes
Mut.paint = function(id, layers) local out = paint(id, layers); painted = out; return out end
M.Mesh.get = function(f, n, c) painted = nil; local m = get(f, n, c)
	if painted and string.find(n, "#") then
		local t = {}
		for i, L in painted do local k = {}; for j, q in L.colors do k[j] = { math.round(q.R * 255), math.round(q.G * 255), math.round(q.B * 255) } end; local c = {}; for j, q in L.pal do c[j] = q - 1 end; t[i] = { K = k, c = c } end
		later[OUT .. "/mut_" .. n .. ".raw"] = serde.encode("json", t)
	end
	if m then R.tag(m, f .. "/" .. n) end return m end
do -- the planet and the stars are made by the game itself: written down for the painter
	local P = E.module(client.Planet)
	local mesh, picture = P.mesh, P.picture
	local dyn: { [string]: any } = {}
	local function flat(t) local o = table.create(#t * 3); for _, v in t do table.insert(o, v.X); table.insert(o, v.Y); if E.typeof(v) == "Vector3" then table.insert(o, v.Z) end end return o end
	P.mesh = function(n, s)
		local p, mid = mesh(n, s)
		raw[p].p.Dyn = n
		local f = {}
		for _, q in s.f do for i = 1, 3 do table.insert(f, q[i]) end end
		dyn[n] = { v = flat(s.v), nr = flat(s.n), uv = flat(s.uv), f = f }
		return p, mid
	end
	P.picture = function(n, size, b)
		local d = dyn[n] or {}
		d.n = size
		later[OUT .. "/dyn_" .. n .. ".raw"], later[OUT .. "/pix_" .. n .. ".raw"] = serde.encode("json", d), buffer.tostring(b)
		return picture(n, size, b)
	end
end
local L = E.module(root.StarterPlayer.StarterPlayerScripts.Game.Shared.Logic)
local Data = E.module(S("ReplicatedStorage").Data.Data)
-- names of the sounds
local play = M.Fx.sound
M.Fx.sound = function(n, p, v, at) R.name1 = n .. ":" .. (p or 1) .. ":" .. (v or 1); local s = play(n, p, v, at); R.name1 = nil; return s end
local loop0, loops = M.Fx.loop, {}
M.Fx.loop = function(n, at)
	local set, stop = loop0(n, at)
	local x = { n = n, v = 0, p = 1 }
	table.insert(loops, x)
	return function(v, p) x.v, x.p = v, p; set(v, p) end, function(t) x.stop, x.t, x.v0 = E.now, t, x.v; stop(t) end
end
F.hum = function()
	local out = {}
	for i = #loops, 1, -1 do
		local x = loops[i]
		if x.stop then x.v = x.v0 * math.max(0, 1 - (E.now - x.stop) / x.t); if x.v <= 0 then table.remove(loops, i) continue end end
		table.insert(out, { x.n, x.v, x.p })
	end
	return out
end
local saved: any
local Core = E.module(S("ServerScriptService").Game.Server.Core)
local realAct = Core.act
local lucky: number? = nil
Core.act = function(env, s, ...)
	saved = s
	if lucky and ... == "Hatch" then
		local r = env.random
		env.random = function() local v = lucky :: number; if F.luckList then v = table.remove(F.luckList, 1) or v end return v end
		local a = table.pack(realAct(env, s, ...))
		env.random = r
		return table.unpack(a, 1, a.n)
	end
	return realAct(env, s, ...)
end
local function server(name, ...) local a = { ... }; E.task.spawn(function() S("ReplicatedStorage").Net.Act:InvokeServer(name, table.unpack(a)) end); go(0.3) end
local function give(c, g) saved.coins, saved.gems = c, g or saved.gems; server("Setting", "sfx", true) end
local function put(p, look) -- cut: the player stands there
	local g = M.Pets.ground(p) or p.Y - 3
	local at = V(p.X, g + 3, p.Z)
	local d = look - at
	body.yaw, body.path, body.air = math.atan2(-d.X, -d.Z), nil, false
	body.camYaw, F.py, F.blend = body.yaw, at.Y, 1
	HRP().CFrame = CF(at) * A(0, body.yaw, 0)
end
local function walk(list, speed, t) body.path = list; body.speed = speed or 32; go(t or 20, function() return body.path == nil end) end
-- a free straight way to the target, checked against every prop
local function way(target, len, avoid)
	local O = Places.Offset[M.World.id]
	local d = M.World.data
	local best, score = nil, -1
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		local dir = V(math.cos(a), 0, math.sin(a))
		local clear = 60
		local y0 = M.Pets.ground(target)
		for s = 0, len + 18, 6 do local y = M.Pets.ground(target + dir * s); if not y or not y0 or math.abs(y - y0) > 1 then clear = -1 break end end
		if clear > 0 then
			local from = target - O
			for _, b in M.World.breaks do
				local q = b.cf.Position - target
				if b.alive and q.Magnitude > 1 then
					local along = math.clamp(V(q.X, 0, q.Z):Dot(dir), 0, len + 22)
					clear = math.min(clear, (V(q.X, 0, q.Z) - dir * along).Magnitude - 5 * b.s)
				end
			end
			for _, p in d.props do
				local m = get("Props", d.kinds[p[1]])
				if not m then continue end
				local size = m.size * V(p[6], p[7], p[8])
				if size.Y < 1.5 then continue end
				local q = V(p[2] - from.X, 0, p[4] - from.Z)
				local along = math.clamp(q:Dot(dir), 7, len + 18)
				local off = (q - dir * along).Magnitude - math.min(size.X, size.Z) * 0.5
				clear = math.min(clear, off)
			end
		end
		if avoid then clear -= 8 * math.max(0, dir:Dot(avoid)) end
		if clear > score then best, score = dir, clear end
	end
	return best or V(0, 0, 1), score
end
local function piles(zone, near) local out = {}; for _, x in M.World.breaks do if x.zone == zone and x.alive then table.insert(out, x) end end; table.sort(out, function(a, b) return (a.cf.Position - near).Magnitude < (b.cf.Position - near).Magnitude end) return out end
local function hud(on) gui.Hud.Enabled = on end
local function on(name) return not ONLY or ONLY == name end
local function scene(name, f) if on(name) then R.start(name); f(); R.stop(); for k, v in later do fs.writeFile(k, v) end; F.cam, F.cap, F.cursor = nil, nil, nil end end
local function closeWin() F.cursor = nil; E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.Gamepad1, KeyCode = E.Enum.KeyCode.ButtonB }, false); go(0.35) end
local function menu(name) for _, x in gui.Hud:GetDescendants() do if x.Name == name and x.Parent.Name == "Menu" then return x end end return nil end
local function press(key) E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.Keyboard, KeyCode = E.Enum.KeyCode[key] }, false); go(0.5) end
local function window() for _, c in gui.Windows.Full:GetChildren() do if c:IsA("Frame") then return c end end return nil end

if ONLY == "meteor" then -- somebody comes back and gets the secret pet: from the last moments of the menu to the free game
	go(90, function() return find("PLAY") ~= nil end)
	go(tonumber(process.env.WAIT) or 7)
	local Me = E.module(client.Meteor)
	Me.bag = function() return roblox.Vector2.new(cam.ViewportSize.X * 0.042, cam.ViewportSize.Y * 0.305) end -- the fake engine does not know where the button Pets is
	F.dist, F.up = 12.07, 4.74
	R.start("meteor")
	go(0.5)
	click(find("PLAY"), 0.3)
	F.cursor = nil
	local stage, marks = "", {}
	local out_
	if not Me.ready then for _, v in E.warns do print("WARN", v) end end
	go(60, function()
		if Me.stage ~= stage then stage = Me.stage; table.insert(marks, stage .. "=" .. R.n) end
		if Me.look and (stage == "fall" or stage == "wait" or stage == "beside" or stage == "air") then -- where the meteor is in the picture: 0 = the middle, 1 = the edge
			local q = cam.CFrame:PointToObjectSpace(Me.look)
			local e = math.abs(q.Y / -q.Z) / math.tan(math.rad(cam.FieldOfView / 2)) / 0.82
			if stage == "fall" and R.n % 6 == 0 then table.insert(marks, string.format("%.2f", e)) end
			out_ = math.max(out_ or 0, if stage == "wait" then 0 else e)
		end
		return stage == "over"
	end)
	go(3)
	R.stop()
	for k, v in later do fs.writeFile(k, v) end
	for _, v in E.warns do print("WARN", v) end
	if Me.way then local o, a = {}, Me.way(0); for i = 1, 27 do local b = Me.way(i / 2); table.insert(o, math.floor((b - a).Magnitude * 2)); a = b end print("speed " .. table.concat(o, " ")) end
	print("stages " .. table.concat(marks, " "))
	print("done meteor") process.exit(0)
end
if ONLY == "load" then -- the loading screen, then the menu and the start
	local slow = E.now
	go(60, function() return find("PLAY") ~= nil and E.now - slow > 5 end)
	go(tonumber(process.env.WAIT) or 9)
	F.dist, F.up = 12.07, 4.74 -- the default camera of Roblox
	click(find("PLAY"), 4)
	if process.env.AWAY then
		print("card", find("CLAIM") ~= nil)
		go(1)
		click(find("CLAIM"), 4)
	end
	R.stop()
	print("done load") process.exit(0)
end
go(60, function() return M.World.progress >= 1 end)
assert(find("PLAY") or go(5, function() return find("PLAY") ~= nil end), "no welcome")
local function intro()
	go(5.6)
	click(find("PLAY"), 2.6)
end
local function team(list) for i, q in list do L.give(saved, q[1], "demo" .. i, q[2]) end; L.best(saved); server("Best") end
if ONLY == "top" then -- the map of world 1 from straight above: the big island of the planet (gen/planet.py)
	intro()
	S("Lighting"):FindFirstChildOfClass("Atmosphere").Density = 0.001
	for _, x in gui:GetChildren() do if x:IsA("ScreenGui") then x.Enabled = false end end
	R.start("top")
	F.cam = function() return E.lookAt(V(0, 3000, 0.01), V(0, 0, 0)) , 54 end
	go(0.2)
	R.stop()
	print("done top") process.exit(0)
end
if ONLY == "shop" then -- money in the corner, the plus button, the page glides to the coins, every section, a price is pressed
	intro()
	server("Setting", "sfx", true)
	give(12500, 391)
	team({ { "CapybarelloTosterino" }, { "VolpinoLampadino" }, { "GattinoCactusini" } })
	put(Places.spawn(M.World.data, 1), Places.Offset[1])
	go(1)
	scene("shop", function()
		go(1)
		click(gui.Hud:FindFirstChild("More", true), 2.6)
		local function price(i) local k = 0; for _, x in window():GetDescendants() do if x.Name == "Buy" then k += 1; if k == i then return x end end end return nil end
		click(price(2), 1.2)
		click(find("Gems", window()), 1.7)
		click(find("Passes", window()), 1.7)
		click(find("Boosts", window()), 1.7)
		closeWin()
		go(0.8)
	end)
	print("done shop") process.exit(0)
end
if PART == 1 then scene("01_intro", intro) end
if not (PART == 1 and on("01_intro")) then intro() end
for _, c in { "RELEASE" } do server("Code", c) end
local function rare(w, z, i) return Data.eggs[(w - 1) * 4 + z].pets[i].id end

if PART == 1 then
	local egg = M.Pets.eggs[1]
	local near = piles(1, egg.pos)
	local function pick(kind, len) -- the pile with the clearest way to it
		local b, dir, sc = nil, nil, -1
		for i = 1, math.min(#near, 40) do
			local x = near[i]
			if x.kind == kind and x.alive then local d, s = way(x.cf.Position, len); if s > sc then b, dir, sc = x, d, s end end
		end
		return b, dir
	end
	-- only by name: lune run tests/film/film <outdir> 1 water
	if ONLY == "water" then
		scene("water", function()
			hud(false); M.Pets.hidden = true
			local O = Places.Offset[1]
			local function shot(e, l, t) F.cam = function() return E.lookAt(O + e, O + l), 60 end; go(t) end
			shot(V(20, 34, -830), V(0, 22, -960), 4)
			shot(V(-14, 16, -905), V(-50, 6, -958), 3)
			shot(V(30, 24, -560), V(0, 0, -480), 4)
			shot(V(-640, 22, 425), V(-690, 14, 465), 3)
		end)
		process.exit(0)
	end
	scene("02_fly", function()
		hud(false); M.Pets.hidden = true
		cap("STUD ISLAND", "The first of five worlds")
		fly(13, { { 0, 150, 420, 0, 20, 0 }, { 30, 44, 190, 0, 16, 0 }, { 62, 26, 70, -50, 14, -70 }, { -20, 30, 60, 60, 14, -76 }, { -120, 60, 130, -300, 20, 330 }, { -260, 70, 330, -364, 18, 479 }, { -420, 70, 380, -560, 30, 560 }, { -560, 120, 470, -800, 50, 520 } }, 62)
		cap("4 ZONES ON EVERY WORLD", "Rivers, waterfalls, caves, mountains")
		fly(12, { { 180, 90, 420, 353, 15, 310 }, { 300, 60, 420, 390, 15, 300 }, { 470, 70, 200, 420, 15, 0 }, { 420, 60, -40, 357, 15, -194 }, { 230, 70, -250, 0, 20, -330 }, { -180, 70, -300, -364, 18, -164 }, { -300, 55, -60, -400, 20, -230 } }, 62)
		hud(true); M.Pets.hidden = false
	end)
	scene("03_farm", function()
		saved.coins = 0; saved.pets = {}; saved.tutorial = 0; saved.total = 0; M.Tutorial.step = 0
		server("Setting", "sfx", true); go(0.5); M.Tutorial.step = 1
		local b, dir = pick("Coins", 34)
		put(b.cf.Position + dir * 34, b.cf.Position)
		R.start("03_farm")
		cap("BREAK COINS", "Tap a pile and earn", true)
		go(1.2)
		walk({ b.cf.Position + dir * 8 }, 26)
		body.face = b.cf.Position
		E.aim = (b.cf.Position + V(0, 2.5, 0) - cam.CFrame.Position).Unit
		E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.MouseButton1, KeyCode = E.Enum.KeyCode.Space }, false)
		go(8, function() return not b.alive end)
		go(1.7)
		body.face = nil
	end)
	scene("09_rewards", function() -- the reasons to come back: presents of the day, quests, goals
		saved.daily, saved.streak, saved.tutorial = 0, 0, 2
		saved.stats = { foe = 49 }
		for i, q in L.quests(saved.quests.day) do saved.quests.n[tostring(i)] = if i == 3 then q.need - 1 else q.need end
		give(1240, 60)
		M.Tutorial.step = 3
		go(2.5)
		R.start("09_rewards")
		go(1.4)
		click(menu("Rewards"), 1)
		click(find("Claim", window()), 1.8)
		click(window():FindFirstChild("TabQuests"), 0.7)
		click(find("Claim", window()), 1.4)
		saved.stats.foe = 50
		server("Setting", "sfx", true)
		click(window():FindFirstChild("TabGoals"), 0.7)
		click(find("Claim", window()), 1.4)
		click(window():FindFirstChild("TabGifts"), 0.8)
		saved.daily, saved.streak = 0, 6
		server("Setting", "sfx", true)
		click(window():FindFirstChild("TabDaily"), 0.8)
		click(find("Claim", window()), 3.4)
		closeWin()
		go(1)
	end)
	M.Tutorial.step = 0
	scene("04_egg", function()
		saved.pets = {}; saved.index = {}
		give(1240, 60)
		local dir = way(egg.pos, 40)
		put(egg.pos + dir * 44, egg.pos)
		R.start("04_egg")
		cap("OPEN EGGS", "Every pet has its own boost", true)
		walk({ egg.pos + dir * 15 }, 26)
		go(0.9)
		if not window() then press("E") end
		lucky = 0.995
		if process.env.LUCK1 then F.luckList = {}; for x in string.gmatch(process.env.LUCK1, "[%d%.]+") do table.insert(F.luckList, tonumber(x)) end end
		click(find("100", window()), 0.2)
		cap(nil)
		F.cursor = nil
		go(1); go(9, function() return not E.module(client.Hatch).busy and window() ~= nil end)
		go(1.2)
		closeWin()
		-- three at once from the most expensive egg of the island
		saved.passes.Triple = true
		saved.unlocked["12"], saved.unlocked["13"], saved.unlocked["14"] = true, true, true
		give(9.5e6, 60)
		local e4 = M.Pets.eggs[4]
		local d4 = way(e4.pos, 24)
		put(e4.pos + d4 * 14, e4.pos)
		go(1.6)
		if not window() then press("E") end
		R.stop(); R.start("05_triple")
		cap("TRIPLE HATCH", "From Common to Mythic", true)
		go(0.7)
		F.luckList = { 0.93, 0.999999, 0.8 }
		if process.env.LUCK3 then F.luckList = {}; for x in string.gmatch(process.env.LUCK3, "[%d%.]+") do table.insert(F.luckList, tonumber(x)) end end
		click(find("x3   " .. L.fmt(Data.eggs[4].price * 3), window()), 0.2)
		cap(nil); F.cursor = nil
		go(1); go(10, function() return not E.module(client.Hatch).busy and window() ~= nil end)
		go(0.8)
		closeWin()
	end)
	saved.unlocked["12"], saved.unlocked["13"], saved.unlocked["14"] = nil, nil, nil
	saved.up.slots = 3
	team({ { rare(1, 1, 5), 1 }, { rare(1, 2, 4), 1 }, { rare(1, 2, 5), 2 }, { rare(1, 3, 5), 1 }, { rare(1, 4, 4), 3 }, { rare(1, 4, 5), 1 } })
	give(5120, 340)
	scene("06_team", function()
		near = piles(1, egg.pos)
		local b, dir = pick("Coins", 60)
		put(b.cf.Position + dir * 60, b.cf.Position)
		go(1.5)
		R.start("06_team")
		cap("PETS RUN WITH YOU", "And fight on their own", true)
		F.view = body.yaw + 2.5; body.camYaw = F.view; F.dist = 21; F.up = 6
		walk({ b.cf.Position + dir * 26 }, 21)
		F.view = body.yaw + 0.5
		server("Setting", "auto", true)
		walk({ b.cf.Position + dir * 13 }, 21)
		body.face = b.cf.Position
		F.view = body.yaw + 0.6; F.dist = 19; F.up = 9
		go(5.5)
		F.view = nil; F.dist = 23; F.up = 9; body.face = nil
		server("Setting", "auto", false)
	end)
	scene("07_gate", function()
		local g = M.World.gates[2]
		local c = (Places.Offset[1] - g.cf.Position) * V(1, 0, 1)
		local inn = c.Unit
		give(8450, 340)
		put(g.cf.Position + inn * 46, g.cf.Position)
		go(1.5)
		R.start("07_gate")
		cap("OPEN NEW ZONES", "Each one costs more coins", true)
		go(0.6)
		walk({ g.cf.Position + inn * 12, g.cf.Position - inn * 6 }, 24)
		walk({ g.cf.Position - inn * 60 }, 30, 3)
		body.path = nil
		go(0.4)
	end)
	scene("08_shop", function()
		local at = V(0, 11, 34)
		put(V(20, 11, 60), V(-59, 11, -76))
		saved.gems = 5400; give(3.4e6, 5400)
		-- made-up rows, only to show how a filled board looks
		local demo = {}
		for b, top in { Coins = 8.4e9, Power = 2.6e6, Rebirths = 41, Donated = 1200 } do
			demo[b] = {}
			for i = 1, 8 do demo[b][i] = { name = "Player " .. i, value = math.floor(top * 0.72 ^ (i - 1)), id = i } end
		end
		S("ReplicatedStorage").Net.Push:FireClient(me, "Boards", demo)
		go(1)
		R.start("08_shop")
		local function see(name, big, small, f, t)
			cap(big, small, true)
			-- a page inside a button: the button first, then its tab
			local group = ({ Index = "Pets", Gifts = "Rewards", Quests = "Rewards", Goals = "Rewards", Wheel = "Rewards", Daily = "Rewards", Rebirth = "Goal", Leaderboards = "Goal" } :: any)[name]
			click(menu(group or name) or gui.Hud:FindFirstChild(group or name, true), 0.6)
			if group and window():FindFirstChild("Tab" .. name) then click(window():FindFirstChild("Tab" .. name), 0.5) end
			if f then f() end
			go(t or 0.7)
			closeWin()
		end
		see("Pets", "PETS", "Equip the best, more slots for coins", function() click(find("Equip Best", window()), 0.8) end)
		see("Shop", "SHOP", "Boosts, passes and gems", function() click(find(tostring(80), window()) or find("Passes", window()), 0.7) end)
		see("Index", "INDEX", "110 pets to collect", nil, 1)
		see("Rebirth", "REBIRTH", "Start again with bigger rewards")
		see("Gifts", "FREE GIFTS", "For every minute in the game")
		see("Quests", "DAILY QUESTS", "Three new ones every day")
		see("Goals", "GOALS", "Always something to reach")
		see("Leaderboards", "LEADERBOARDS", "The richest and the strongest")
		cap("LUCKY WHEEL", "One free spin every hour", true)
		saved.spin = 0
		click(menu("Rewards"), 0.6)
		click(window():FindFirstChild("TabWheel"), 0.6)
		click(find("Free Spin", window()), 5.4)
		closeWin()
		local place = function(x, y, z, dx, dz, big, small, f)
			cap(big, small, true)
			put(V(x + dx, y, z + dz), V(x, y, z)); go(0.05)
			go(1.1)
			if f then f() end
			closeWin()
		end
		place(102, 7, -29, -28, 15, "UPGRADES", "Power, luck, speed, magnet", function() for _ = 1, 2 do click(find(L.fmt(L.upgradeCost("power", saved.up.power or 0)), window()), 0.35) end end)
		for i = 1, 5 do L.give(saved, rare(1, 1, 1), "f" .. i, 1) end
		server("Setting", "sfx", true)
		place(59, 7, -76, -11, 19, "FUSION", "Five pets make one golden", function() click(find("Fuse", window()), 1.8) end)
	end)
	if on("extra") then -- the chests of the world and of the daily gift, a closed gate with its price
		local ch = nil
		for _, x in M.World.breaks do if (x.kind == "Chest" or x.kind == "ChestSecret") and x.alive and x.zone == 1 then ch = x end end
		local O = Places.Offset[1]
		M.Tutorial.step = 0
		team({ { rare(1, 4, 5), 1 }, { rare(1, 4, 4), 1 } })
		if ch then put(ch.cf.Position + V(0, 0, 16), ch.cf.Position); go(1.5) end
		local dc = M.World.chest
		hud(false)
		scene("extra", function()
			if ch then
				local look = E.lookAt(ch.cf.Position + V(13, 9, 17), ch.cf.Position + V(0, 4, 0))
				F.cam = function() return look, 60 end
				go(0.1)
				E.aim = (ch.cf.Position + V(0, 2.5, 0) - cam.CFrame.Position).Unit
				E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.MouseButton1, KeyCode = E.Enum.KeyCode.Space }, false)
				go(12, function() return not ch.alive end)
				go(3)
			end
			F.cam = nil
			local cp = dc.cf.Position
			put((dc.cf * CF(0, 0, 9)).Position, cp); go(0.8)
			local l2 = E.lookAt((dc.cf * CF(12, 9, 19)).Position, cp + V(0, 4, 0))
			F.cam = function() return l2, 60 end
			go(0.4)
			E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.Keyboard, KeyCode = E.Enum.KeyCode.E }, false)
			go(5)
			for i = 2, 4 do
				local g = M.World.gates[i]
				local c = ((O - g.cf.Position) * V(1, 0, 1)).Unit
				put(g.cf.Position + c * 40, g.cf.Position)
				local l3 = E.lookAt(g.cf.Position + c * 46 + V(12, 12, 0), g.cf.Position + V(0, 8, 0))
				F.cam = function() return l3, 60 end
				go(1.2)
			end
		end)
		print("done extra") process.exit(0)
	end
	scene("09_toys", function()
		cap("THINGS TO PLAY WITH", "Trampolines, cannons, hoops, treadmills", true)
		local t = {}
		for _, x in M.World.toys do t[x.kind] = t[x.kind] or {}; table.insert(t[x.kind], x) end
		for z = 2, 4 do saved.unlocked["1" .. z] = true end
		give(6.2e6, 5400)
		local tr = t.Trampoline[1]
		put(tr.cf.Position + V(0, 0, 24), tr.cf.Position); go(1)
		R.start("09_toys")
		F.dist = 26; F.up = 12
		body.path = { tr.cf.Position }; body.speed = 24
		go(3.4)
		R.stop()
		local cn = t.Cannon[2]
		local out = cn.cf.LookVector
		put(cn.cf.Position + out * 20, cn.cf.Position); F.view = body.yaw + 0.9; body.camYaw = F.view; go(1)
		R.start("10_cannon")
		cap("THINGS TO PLAY WITH", "Trampolines, cannons, hoops, treadmills", true)
		F.dist = 22; F.view = body.yaw + 0.9
		body.path = { cn.cf.Position + out * 6 }
		go(3, function() return HRP().Anchored end)
		F.view = body.yaw + 0.9
		go(6, function() return not HRP().Anchored end)
		go(0.8)
		F.view = nil; F.dist = 23; F.up = 9
	end)
	scene("99_end", function()
		hud(false); M.Pets.hidden = true
		local box = Kit.new("Frame", { BackgroundTransparency = 1, Size = roblox.UDim2.fromOffset(1100, 330), AnchorPoint = roblox.Vector2.new(0.5, 0.5), Position = roblox.UDim2.fromScale(0.5, 0.42), Parent = gui.Top })
		local letters = M.Tutorial.logo(box, M.Tutorial.name)
		for _, x in letters do E.task.delay(0.4 + x.d, function() M.Tutorial.move(x, 0.55, 0, E.Enum.EasingStyle.Bounce); M.Fx.sound("tick", 0.8 + x.d * 0.5, 0.6) end) end
		fly(7.5, { { -260, 190, 420, 0, 20, 0 }, { 0, 150, 380, 0, 20, 0 }, { 240, 130, 280, 0, 20, 0 } }, 60)
	end)
else
	local w = PART
	M.Tutorial.step = 0
	saved.up.slots = 4
	saved.unlocked["12"], saved.unlocked["13"], saved.unlocked["14"] = true, true, true
	for v = 2, w - 1 do for z = 1, 4 do saved.unlocked[v .. "" .. z] = true end end
	team({ { rare(w - 1, 4, 5), 1 }, { rare(w - 1, 4, 4), 2 }, { rare(w - 1, 3, 5), 1 }, { rare(w - 1, 3, 4), 3 }, { rare(w - 1, 2, 5), 1 }, { rare(w - 1, 2, 4), 1 } })
	give((Data.worlds[w] or Data.worlds[5]).price * 1.24, 900)
	-- the trip starts in the world before
	if w > 2 then
		server("Travel", w - 1, 1)
		E.task.spawn(function() E.module(client.World).build(w - 1, nil) end)
		go(30, function() return M.World.id == w - 1 and M.World.progress >= 1 end)
		M.Pets.fill(Data); M.Fx.mood(w - 1, 0.1)
	end
	local O = Places.Offset[w - 1]
	put(Places.spawn(M.World.data, w - 1), O)
	go(2)
	if ONLY == "foes" or ONLY == "boss" or ONLY == "acts" then -- animals of the world before and their ends; its boss from the landing to the film
		local W, Conf = M.World, E.module(S("ServerScriptService").Game.Shared.Config)
		E.module(client.Water).set(w - 1)
		Conf.Boss.mythic, Conf.Boss.secret = 1, 0
		Conf.Boss.first = 4
		Conf.Breakables.Boss.hp = tonumber(process.env.HP) or if ONLY == "acts" then 90000 else 30
		F.dist, F.up = 27, 13
		if ONLY == "foes" then
			local seen = {}
			hud(false)
			scene("foes", function()
				for z = 1, 4 do
					saved.pets = {}
					team({ { rare(w - 1, z, 4), 1 }, { rare(w - 1, z, 3), 1 } })
					local best, dir, score = nil, nil, -1
					for _, x in W.breaks do
						if x.foe and not x.boss and x.alive and x.zone == z and not seen[x.model] then
							local d, c = way(x.cf.Position, 16)
							if c > score then best, dir, score = x, d, c end
						end
					end
					if not best then continue end
					seen[best.model] = true
					put(best.cf.Position + dir * 17, best.cf.Position)
					cap(string.upper(best.foe.title), Data.worlds[w - 1].zones[z].name)
					local side, a = dir:Cross(V(0, 1, 0)), clock
					go(0.7)
					F.cam = function(now) local k = math.min((now - a) / 7, 1); return E.lookAt(best.cf.Position + dir * (19 - 6 * k) + side * (21 + 3 * k) + V(0, 9, 0), best.cf.Position + V(0, 5.5, 0)), 50 end
					body.face = best.cf.Position
					go(0.1)
					E.aim = (best.cf.Position + V(0, 2.5 * best.s, 0) - cam.CFrame.Position).Unit
					E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.MouseButton1, KeyCode = E.Enum.KeyCode.Space }, false)
										go(14, function() return not best.alive end)
					go(2)
				end
			end)
		else
			local i = #W.data.br + 1
			local function b() return W.breaks[i] end
			go(200, function() return b() ~= nil and b().alive end)
			local x = b()
			local dir = way(x.cf.Position, 40)
			put(x.cf.Position + dir * 42, x.cf.Position)
			if ONLY == "acts" then -- all big attacks of this boss
				Conf.BossActs.range = 0
				hud(false)
				scene("acts", function()
					go(3.6)
					local side = dir:Cross(V(0, 1, 0))
					F.cam = function() return E.lookAt(x.cf.Position + dir * 74 + side * 40 + V(0, 34, 0), x.cf.Position + dir * 8 + V(0, 6, 0)), 60 end
					for _, kind in Conf.BossActs.list[w - 1] do
						cap(string.upper(kind), x.foe.title)
						put(x.cf.Position + dir * 24, x.cf.Position)
						M.Pets.target = x
						E.task.spawn(E.module(client.BossActs).play, x, kind, me, 7)
						go(1); go(8, function() return not x.busy end); cap(nil); go(1.4)
					end
				end)
				print("done acts") process.exit(0)
			end
			scene("boss", function()
				local side, a0 = dir:Cross(V(0, 1, 0)), clock
				F.cam = function(now) local k = smooth((now - a0) / 12); return E.lookAt(x.cf.Position + dir * (62 - 8 * k) + side * (6 + 26 * k) + V(0, 9, 0), x.cf.Position + V(0, 17, 0)), 60 end
				go(3.4)
				walk({ x.cf.Position + dir * 27 }, 18)
				body.face = x.cf.Position
				E.aim = (x.cf.Position + V(0, 7, 0) - cam.CFrame.Position).Unit
				E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.MouseButton1, KeyCode = E.Enum.KeyCode.Space }, false)
				go(25, function() return not x.alive end)
				F.cam = nil
				go(13.5)
			end)
		end
		print("done " .. ONLY) process.exit(0)
	end
	if ONLY == "zoo" then -- every pet with one mutation (MUT), twelve in a picture
		hud(false); M.Pets.hidden = true
		local P = E.module(client.Puppet)
		local list = {}
		for _, p in Data.pets do if (process.env.PICK or "") == "" or string.find(process.env.PICK, p.id, 1, true) then table.insert(list, p.id) end end; if process.env.PART2 then local a, b = string.match(process.env.PART2, "(%d+)-(%d+)"); list = table.move(list, tonumber(a), math.min(tonumber(b), #list), 1, {}) end
		local at = Places.spawn(M.World.data, w - 1) + V(0, 900, 0); local near = process.env.PICK and process.env.PICK ~= ""
		if process.env.AUDIT then -- does anything a mutation adds touch the body? while standing, running, hitting, cheering
			local Pack = E.module(client.Parent.Shared.Pack)
			local MUTS = string.split(process.env.MUT, ",")
			local bad, all = 0, 0
			local T0 = os.clock()
			for _, id in list do
				local p = P.new("Pets", id, 1, E.workspace, 1, MUTS[1])
				local layers = select(2, Pack.read(require("@lune/fs").readFile("assets/Pets/" .. id .. ".txt"), function(s) return require("@lune/serde").decode("json", s) end))
				local pts = {} -- limb -> points on its surface
				for _, L in layers do
					if L.name == "Outline" then continue end
					local q = pts[L.limb or "B"] or {}; pts[L.limb or "B"] = q
					for n = 1, #L.tris - 2, 3 do
						local a, b, c = L.verts[L.tris[n]], L.verts[L.tris[n + 1]], L.verts[L.tris[n + 2]]
						table.insert(q, a); table.insert(q, (a + b + c) / 3)
					end
				end
				P.destroy(p)
				local sum = 0
				for _, q in pts do sum += #q end
				local step = math.max(1, math.floor(sum / 900))
				if step > 1 then for l, q in pts do local w = {}; for n = 1, #q, step do table.insert(w, q[n]) end; pts[l] = w end end
				for _, mut in MUTS do
					p = P.new("Pets", id, 1, E.workspace, 1, mut)
					local s, worst, what, first = p.seat, 1e9, "", nil
					for i = 0, 11 do
						local st = { t = i * 0.41, seed = 3, phase = i * 0.9, speed = if i % 4 == 1 then 1 else 0, attack = if i % 4 == 2 then (i % 5) / 5 else nil, joy = if i % 4 == 3 then (i % 5) / 5 else nil, turn = 0 }
						p.pose0 = nil
						local parts, frames = {}, {}
						P.pose(p, CF(), st, parts, frames)
						local M, base = {}, #p.parts
						for j = 1, base do M[p.limb[j]] = frames[j] * CF(p.off[j]):Inverse() end
						for j, g in p.gear do
							local l = string.sub(g.limb, 1, 1)
							if (l ~= "H" and l ~= "O") or (first and first[g.limb] == false) then continue end
							local f = (frames[base + j] * CF(g.off):Inverse()):Inverse()
							for limb, list in pts do
								local m = f * (M[limb] or CF())
								for _, v in list do
									local q = m * v
									local r = math.sqrt(q.X * q.X + q.Z * q.Z)
									local gap
									if l == "H" then
										local h = s.halo
										gap = (if mut == "Divine" then math.sqrt(math.max(0.29 * h - r, 0, r - 0.55 * h) ^ 2 + math.max(math.abs(q.Y) - 0.05 * h, 0) ^ 2) else math.sqrt(math.max(0, r - 0.57 * h) ^ 2 + math.max(math.abs(q.Y) - 0.09 * h, 0) ^ 2)) / h
									else
										local n = string.sub(g.limb, 2, 2)
										gap = (if mut == "Galaxy" and n == "2" then math.sqrt(q.X * q.X + q.Y * q.Y + (q.Z - math.clamp(q.Z, -0.42 * s.grow, 0.02 * s.grow)) ^ 2) - 0.06 * s.grow else q.Magnitude - (if mut == "Galaxy" and n == "1" then 0.25 elseif mut == "Toxic" then 0.2 else 0.13) * s.grow) / s.grow
									end
									if gap < worst then worst, what = gap, g.limb .. "/" .. limb .. " frame " .. i end
								end
							end
						end
					end
					all += 1
					if worst < 0.02 then bad += 1; print("TOUCH", id, mut, string.format("%.2f", worst), what) end
					P.destroy(p)
					if process.env.TIME then print(id, mut, string.format("%.1f", os.clock() - T0)); T0 = os.clock() end
				end
			end
			print("audit", all, "touching", bad) process.exit(0)
		end
		scene("zoo", function()
			for from = 1, #list, 12 do
				local all, names = {}, {}
				for i = from, math.min(from + 11, #list) do
					local n = i - from
					local p = P.new("Pets", list[i], 1, E.workspace, 1, process.env.MUT)
					local q = math.max(p.wide / 0.45, p.height)
					P.destroy(p)
					p = P.new("Pets", list[i], 7 / q, E.workspace, 1, process.env.MUT)
					table.insert(all, { p = p, cf = CF(at + V((n % 4 - 1.5) * 13, -(n // 4) * 13, 0)) * A(0, 0.5, 0) })
					table.insert(names, list[i])
				end
				print(F.frame, table.concat(names, " "))
				F.cam = function(t)
					for i, x in all do
						local parts, frames = {}, {}
						P.pose(x.p, x.cf, { t = t + i * 0.7, seed = i, phase = 0, speed = 0, air = 0 }, parts, frames)
						for j, part in parts do part.CFrame = frames[j] end
					end
					return E.lookAt(at + V(0, -4, if near then -52 else -64), at + V(0, -9.5, 0)), 40
				end
				go(0.5)
				for _, x in all do P.destroy(x.p) end
			end
		end)
		print("done zoo") process.exit(0)
	end
	if ONLY == "caves" then -- the four caves of the world from their mouths
		local O = Places.Offset[M.World.id]
		scene("caves", function()
			hud(false)
			for _, p in M.World.data.props do
				local kind = M.World.data.kinds[p[1]]
				if string.sub(kind, 1, 4) ~= "Cave" then continue end
				local cf = CF(O + V(p[2], p[3], p[4])) * A(0, math.rad(p[5]), 0)
				put(cf * V(0, 5, 34), cf.Position)
				F.cam = function() return E.lookAt(cf * V(26, 26, 74), cf * V(0, 8, 0)) end
				go(0.8)
			end
		end)
		print("done caves") process.exit(0)
	end
	if ONLY == "team" then -- six pets of all sizes follow the player, the camera of the player behind them
		local list = process.env.PETS or "VolpinoLampadino:1:Divine:Huge,CapybarelloTosterino:1::,DragoPentolago:1:Galaxy:Large,LeonePizzaione:2::,GattinoCactusini:1:Frozen:Big,PinguinoGelatoni:1:Magma:"
		local at = Places.spawn(M.World.data, w - 1)
		put(at + V(-10, 0, 6), at + V(30, 0, -30))
		scene("team", function()
			F.set = true
			E.task.spawn(function() while F.set do if me:GetAttribute("Pets") ~= list then me:SetAttribute("Pets", list) end; E.task.wait() end end)
			go(3)
			walk({ at + V(30, 0, -20), at + V(60, 0, -60) }, 24); go(1.5)
			walk({ at + V(20, 0, -80) }, 24); go(1.5)
		end)
		print("done team") process.exit(0)
	end
	if ONLY == "mut" then -- pets with mutations, sizes and names of every rarity
		hud(false)
		local at = Places.spawn(M.World.data, w - 1) + V(0, 0, -16)
		local function id(r, n) local k = 0; for _, p in Data.pets do if p.rarity == r then k += 1; if k == n then return p.id end end end end
		local sets = {
			{ id("Common", 1) .. ":1:Silver:", id("Rare", 2) .. ":1:Candy:Big", id("Epic", 1) .. ":1:Toxic:" },
			{ id("Legendary", 1) .. ":1:Frozen:Large", id("Legendary", 2) .. ":1:Ruby:", id("Mythic", 1) .. ":1:Magma:Big" },
			{ id("Secret", 1) .. ":1:Electric:", id("Mythic", 2) .. ":1:Galaxy:Large", id("Secret", 2) .. ":1:Divine:Huge" },
			{ id("Uncommon", 1) .. ":1::", id("Legendary", 3) .. ":2::", id("Epic", 3) .. ":3:Ruby:" },
		}
		local pick = process.env.SET -- only some of them: "3" or "1,3"; close: the camera comes nearer
		if process.env.PETS then sets = {}; for s in string.gmatch(process.env.PETS, "[^/]+") do table.insert(sets, string.split(s, ",")) end end
		if pick then local q = {}; for k in string.gmatch(pick, "%d") do table.insert(q, sets[tonumber(k)]) end; sets = q end
		at += V(-14, 0, 30); put(at, at + V(10, 0, -7)) -- the sun stands behind the camera
		scene("mut", function()
			for i, set in sets do
				F.set = i
				E.task.spawn(function() while F.set == i do if me:GetAttribute("Pets") ~= table.concat(set, ",") then me:SetAttribute("Pets", table.concat(set, ",")) end; E.task.wait() end end)
				local c = me.Character:FindFirstChild("HumanoidRootPart").Position
				local look = me.Character:FindFirstChild("HumanoidRootPart").CFrame.LookVector
				local b = c - look * 9
				F.cam = function(t) return E.lookAt(b + look * 7 + V(math.sin(t * 0.4) * 4 + 5, 13, 0) + look * (if string.find(table.concat(set), "Huge") then 30 else 14) + V(0, 2, 0), b + V(0, if string.find(table.concat(set), "Huge") then 11 else 7, 0)), 60 end
				go(5.6)
				print(i, me:GetAttribute("Pets"), "|", table.concat(set, ","), #M.Pets.team(me), M.Pets.keep); if i == 1 then for _, v in E.warns do print("WARN", v) end end
			end
		end)
		print("done mut") process.exit(0)
	end
	if ONLY == "soil" then -- the broken ground on everything somebody can stand on
		local W, Me, Soil, Tr = M.World, E.module(client.Mesh), E.module(client.Soil), M.Travel or E.module(client.Travel)
		local base = E.ray
		E.ray = require("../ray")(E, base, W, Me, Places)
		hud(false); M.Pets.hidden = true
		local spots = {}
		local names, done = {}, {}
		for _, q in W.placed do local d = q.cf.Position - Places.spawn(W.data, w - 1); if d.Magnitude < 260 then names[q.name] = (names[q.name] or 0) + 1 end end
		local s = {}; for k, n in names do table.insert(s, k .. n) end; print(table.concat(s, " "))
		local function top(p, y) return Soil.height(p, y, 60) end
		local at = Places.spawn(W.data, w - 1)
		local function add(name, p, y) local h = top(p, y); if h then table.insert(spots, { name, V(p.X, h, p.Z) }) else print("no ground", name) end end
		add("plaza", at, at.Y); add("plaza2", at + V(7, 0, 5), at.Y)
		for _, k in string.split(process.env.THINGS or "Fountain,Bridge,Shop,Bench,Dock,Lamp,EggShop,Planter,Altar", ",") do
			for _, q in W.placed do
				if q.name == k and not done[k] then
					done[k] = true
					local best = nil
					for a = 0, 40 do -- something of it to stand on
						local r, b = (a // 8) * 0.12, a * 0.785
						local o = q.cf * CF(q.m.center * q.sc) .Position + V(math.cos(b) * r * q.m.size.X * q.sc.X, 0, math.sin(b) * r * q.m.size.Z * q.sc.Z)
						for up = 12, 1, -1 do
							local h, u = Soil.height(o, q.cf.Y + up, 0.9)
							if h and h > q.cf.Y + 0.5 then best = V(o.X, h, o.Z) break end
						end
						if best then break end
					end
					if best then table.insert(spots, { k, best }) else print("nothing to stand on", k) end
				end
			end
		end
		for _, b in { 1, 40, 90, 140, 200 } do local x = W.breaks[b]; if x then add("zone" .. x.zone, x.cf.Position + V(9, 0, 9), x.cf.Position.Y + 1) end end
		for _, q in W.solids do if q.Name == "Sand" then
			for _, o in { V(0, 0, 0), V(0.3, 0, 0), V(0, 0, 0.3), V(-0.3, 0, 0) } do
				local p = q.Position + V(o.X * q.Size.X, 0, o.Z * q.Size.Z)
				local l = Soil.at(V(p.X, W.sea - 1.7, p.Z), W.sea - 1.7)
				if l and l.kind == "water" and not done.water and Soil.plan(V(p.X, W.sea - 1.75, p.Z)).water then done.water = true; table.insert(spots, { "water", V(p.X, W.sea - 1.75, p.Z) }) end
			end
		end end
		scene("soil", function()
			for _, q in spots do
				local foot = q[2]
				put(foot, foot + V(0, 0, 9))
				local t0 = os.clock()
				local plan = Soil.plan(foot)
				F.cam = function() return E.lookAt(foot + V(11, 15, 17), foot), 60 end
				go(0.2)
				E.task.spawn(Tr.watch, me.Character, "land", w - 1)
				print(q[1], "ok", plan.ok, "water", plan.water ~= nil, plan.here and plan.here.kind, "ms", math.floor((os.clock() - t0) * 1000), "frame", F.frame)
				go(3.8)
				for _, x in E.workspace:GetChildren() do if x.Name == "Travel" or x.Name == "Crack" then x:ClearAllChildren() end end
			end
		end)
		print("done soil") process.exit(0)
	end
	if ONLY == "look" then -- stills of the world before: waterfall, egg places, crystals and trees, a gate
		E.module(client.Water).set(w - 1)
		local W = M.World
		hud(false)
		scene("look", function()
			local function shot(e, l, t, fov) F.cam = function() return E.lookAt(e, l), fov or 60 end; go(t) end
			local O = Places.Offset[w - 1]
			local f = W.falls[1]
			for _, x in W.falls do if not x.edge and x.sc.X > f.sc.X * 0.8 then f = x end end
			local p = f.cf.Position
			shot((f.cf * CF(30, 22, 62)).Position, p + V(0, 26, 0), 1)
			for _, z in { 3, 4, 2 } do
				local e = W.data.eggs[z]
				local a = O + V(e[2], e[3], e[4])
				local d = A(0, math.rad(e[5]), 0) * V(0, 0, 1)
				shot(a + d * 70 + V(0, 46, 0), a, 0.4)
			end
			local n = 0
			for _, q in W.data.props do
				local k = W.data.kinds[q[1]]
				if string.find(k, "Crystal") and q[6] > 0.8 and n < 1 and q[3] < 60 then n += 1; local a = O + V(q[2], q[3], q[4]); shot(a + V(26, 14, 30), a + V(0, 5, 0), 0.4) end
			end
			local g = W.gates[2]
			shot((g.cf * CF(16, 14, 40)).Position, (g.cf * CF(0, 8, 0)).Position, 0.4)
		end)
		print("done look") process.exit(0)
	end
	scene(w .. "0_trip", function()
		if process.env.FACE then body.yaw += math.pi end -- the player looks into the camera when it starts
		if not process.env.CLEAN then cap("WORLD " .. w, "Opens for " .. L.fmt(Data.worlds[w].price) .. " coins", true) end
		go(0.8)
		click(gui.Hud:FindFirstChild("Goal", true), 0.5)
		click(find(Data.worlds[w].name, window()), 0.6)
		click(find(L.fmt(Data.worlds[w].price), window()), 0.1)
		F.cursor = nil; cap(nil)
		go(12)
		if M.World.id ~= w then for _, v in E.warns do print("WARN", v) end; print("no trip", M.World.id, M.Travel and M.Travel.busy) process.exit(1) end
		go(28, function() return M.World.id == w and M.World.progress >= 1 and gui.Hud.Enabled end)
		go(8)
		R.stop(); R.start(w .. "1_world")
		hud(false); M.Pets.hidden = true
		cap(string.upper(Data.worlds[w].name), Data.worlds[w].tag)
		local paths = {
			[2] = { { 0, 110, 380, 0, 20, 0 }, { 40, 40, 150, 0, 16, -20 }, { 10, 34, 40, -90, 18, -120 }, { -150, 60, 110, -364, 18, 420 }, { -300, 55, 380, -364, 18, 479 }, { -470, 80, 470, -800, 50, 560 } },
			[3] = { { -200, 120, 330, 0, 20, 0 }, { -50, 40, 140, 20, 16, -30 }, { 60, 40, 60, 200, 16, 220 }, { 230, 60, 250, 373, 16, 338 }, { 420, 60, 270, 420, 16, 60 }, { 470, 70, 60, 357, 16, -190 } },
			[4] = { { 220, 120, 340, 0, 20, 0 }, { 50, 40, 140, -20, 16, -30 }, { 40, 40, -30, -180, 16, -170 }, { -190, 60, -110, -364, 16, -164 }, { -330, 60, -40, -470, 20, -300 }, { -500, 90, -120, -700, 40, -500 } },
			[5] = { { 0, 170, 430, 0, 20, 0 }, { -60, 44, 160, 10, 16, -20 }, { 40, 40, 40, 200, 16, -120 }, { 220, 60, -90, 357, 16, -190 }, { 300, 80, -330, 0, 40, -420 }, { -120, 90, -330, -385, 40, -433 } },
		}
		fly(8.5, paths[w], 62)
		cap(nil)
		R.stop()
		hud(true); M.Pets.hidden = false
	end)
	if w == 5 then
		scene("52_hatch", function()
			local e = M.Pets.eggs[4]
			for z = 2, 4 do saved.unlocked["5" .. z] = true end
			give(Data.eggs[20].price * 7, 900)
			local d = way(e.pos, 24)
			put(e.pos + d * 15, e.pos); go(1)
			R.start("52_hatch")
			cap("110 PETS", "Mythic ones are the rarest", true)
			go(0.4)
			lucky = 0.9999999
			click(find(L.fmt(Data.eggs[20].price), window()), 0.2)
			cap(nil); F.cursor = nil
			go(1); go(10, function() return not E.module(client.Hatch).busy and window() ~= nil end)
			go(0.4)
		end)
	end
end
print("done", PART, "errors", next(E.errors) ~= nil)
process.exit(0)
