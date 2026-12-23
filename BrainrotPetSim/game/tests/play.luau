-- lune run tests/play : starts the real server and client scripts in the fake engine and plays the game like a person
-- lune run tests/play 2 3 : only these worlds (parts can run at the same time)
-- PART=back … coins|short|secret|cut|bare|gone|leave : only somebody who comes back
-- PART=toys|trip|solid|foes|worlds before it: only this long part, for running them side by side
local process, roblox = require("@lune/process"), require("@lune/roblox")
local E = require("./engine")
local V, CF = roblox.Vector3.new, roblox.CFrame.new
local real = os.clock()
local function part(n) local only = process.env.PART; return not only or only == n end
local function say(...) print(string.format("[%5.1fs | game %6.1f]", os.clock() - real, E.now), ...) end
local function problems()
	local n = 0
	for e, c in E.errors do n += 1; if n < 12 then print("ERROR x" .. c .. ": " .. e) end end
	for i, w in E.warns do if i < 8 then print("WARN: " .. w) end end
	return n
end
E.project()
local root, S = E.root, E.S
local me = E.join(101, "Tester")
E.me = me
E.set(S("Players"), "LocalPlayer", me)
local srv, cli
for _, s in E.scripts do if s:IsA("LocalScript") and s.Name ~= "Boot" then cli = s elseif s.Name == "Main" then srv = s end end
E.ray = function(from, dir) -- ground: exact floors of the world data, by triangles
	return nil
end
local Places = E.run(S("ServerScriptService").Game.Shared.Places, "src/shared/Places.luau")
local floors: { [number]: any } = {}
local function floorsOf(w)
	if floors[w] then return floors[w] end
	local d = require("@lune/serde").decode("json", require("@lune/fs").readFile("data/World" .. w .. ".json"))
	local g = {}
	for _, f in d.floors do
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
	return g
end
E.ray = function(from, dir)
	for w = 1, 5 do
		local p = from - Places.Offset[w]
		if math.abs(p.X) < 2500 and math.abs(p.Z) < 2500 then
			local best
			for _, t in floorsOf(w)[(p.X // 40) * 1000 + p.Z // 40] or {} do
				if t[1] <= p.Y and t[1] >= p.Y + dir.Y and (not best or t[1] > best) then
					local function s(ax, az, bx, bz) return (bx - ax) * (p.Z - az) - (bz - az) * (p.X - ax) end
					local a, b, c = s(t[2], t[3], t[4], t[5]), s(t[4], t[5], t[6], t[7]), s(t[6], t[7], t[2], t[3])
					if (a >= 0 and b >= 0 and c >= 0) or (a <= 0 and b <= 0 and c <= 0) then best = t[1] end
				end
			end
			-- the parts named Sand: the bed under the water
			if not best and E.workspace:FindFirstChild("World") then
				for _, x in E.workspace.World:GetChildren() do
					if x.Name == "Sand" and x.CanQuery and x.CanCollide ~= false then
						local top = x.Position.Y + x.Size.Y / 2 - Places.Offset[w].Y
						if math.abs(from.X - x.Position.X) <= x.Size.X / 2 and math.abs(from.Z - x.Position.Z) <= x.Size.Z / 2 and top <= p.Y and top >= p.Y + dir.Y then best = top break end
					end
				end
			end
			return if best then { Position = V(from.X, best + Places.Offset[w].Y, from.Z) } else nil
		end
	end
	return nil
end
if process.env.PART == "back" then -- somebody who was away: coins | short (9 hours: no card) | secret | cut (the film breaks) | bare (it cannot be built) | gone (the body disappears in it) | leave (the player leaves in it)
	local G = S("ServerScriptService").Game
	local St, Lo = E.need(G.Server.Store), E.need(G.Shared.Logic)
	local load_ = St.load
	St.load = function(id, now)
		local s, can = load_(id, now)
		s.coins, s.total, s.tutorial, s.streak, s.last = 5200, 90000, 3, 2, now - (if process.args[1] == "short" then 9 * 3600 else 11 * 3600)
		for i, p in { "CapybarelloTosterino", "GattinoCactusini" } do Lo.give(s, p, "old" .. i) end
		return s, can
	end
	E.need(G.Shared.Config).Return.secret = if process.args[1] == "coins" then 0 else 1
end
E.task.spawn(function() E.run(srv, "src/server/Main.server.luau") end)
E.go(2)
if problems() > 0 then process.exit(1) end
say("server started, character:", me.Character ~= nil)
E.task.spawn(function() E.run(cli, "src/client/Main.client.luau") end)
if process.env.PART == "back" and process.args[1] == "bare" then E.module(root.StarterPlayer.StarterPlayerScripts.Game.Client.Planet).make = function() error("no memory on purpose") end end
local gui = me.PlayerGui
local function find(text, where) -- a visible button with this text
	for _, d in (where or gui):GetDescendants() do
		if d:IsA("TextLabel") and d.Text == text then
			local b = d
			while b and not b:IsA("GuiButton") do b = b.Parent end
			if b then return b end
		end
	end
	return nil
end
local function press(b, what) if not b then E.errors["TEST: no button " .. what] = 1 say("no button", what) return false end E.fire(E.sig(b, "Activated")); return true end
for w = 1, 5 do floorsOf(w) end
local ok = E.go(200, 1 / 15, function() return find("PLAY") ~= nil end)
say("world built and welcome screen:", ok, "meshes", E.meshes)
if problems() > 0 or not ok then process.exit(1) end
E.go(3)
if process.env.PART == "back" then
	local C = root.StarterPlayer.StarterPlayerScripts.Game.Client
	local Me, Pl, Fx = E.module(C.Meteor), E.module(C.Planet), E.module(C.Fx)
	local Tr = E.module(C.Travel)
	local mode = process.args[1]
	local D = E.need(S("ReplicatedStorage").Data.Data)
	local cam = E.workspace.CurrentCamera
	local function expect(ok_, what) if not ok_ then E.errors["TEST: " .. what] = 1 end end
	local function hud() return gui.Hud end
	local state: any
	S("ReplicatedStorage").Net.Push.OnClientEvent:Connect(function(n, a) if n == "State" then state = a end end)
	if mode == "coins" or mode == "short" then expect(not Me.ready, "a film is built for coins")
	elseif mode == "bare" then expect(not Me.ready, "the film is ready without its meshes")
	else expect(Me.ready, "no film for the secret pet") end
	if mode == "cut" then local v, n = Fx.sound, 0; Fx.sound = function(...) if Me.stage == "blow" and n == 0 then n = 1; error("broken on purpose") end return v(...) end end
	local NAMES = { "Boom", "Heart", "Air", "Planet", "Stars", "Earth", "Isle" }
	local function count(k) local n = 0; for _, d in E.workspace:GetDescendants() do if d.Name == k and d:IsA("BasePart") then n += 1 end end return n end
	local lights = S("Lighting")
	local before = { fog = lights.FogEnd, clock = lights.ClockTime, kids = #lights:GetChildren() }
	press(find("PLAY"), "PLAY")
	local seen, first, t0 = {}, false, E.now
	local quiet = true
	E.go(60, 1 / 30, function()
		if Me.stage ~= "" and not seen[Me.stage] then seen[Me.stage] = E.now - t0 end
		if Me.busy and not Fx.silent then quiet = false end
		if mode == "gone" and seen.fall and not first then first = true; E.fire(E.sig(me, "CharacterRemoving"), me.Character) end
		if mode == "leave" and seen.air then return true end
		return find("CLAIM") ~= nil or seen.over ~= nil or mode == "short" and E.now - t0 > 6
	end)
	say(mode, "film", seen.up, "stage", Me.stage, "over", seen.over, "card", find("CLAIM") ~= nil)
	if mode == "leave" then
		E.errors = {}
		E.quit(me); E.go(5)
		local save, n = E.stores["Brainrot_v1"].u101, 0
		for _, p in save.data.pets do for _, q in D.pets do if q.id == p.id and q.rarity == "Secret" then n += 1 end end end
		say("secret pets in the save", n)
		process.exit(if n == 1 then 0 else 1)
	end
	expect(quiet, "music plays in the film")
	if mode == "secret" then
		for _, k in { "up", "out", "wait", "beside", "air", "fall", "blow", "swing", "glow", "figure", "tremble", "secret", "end", "over" } do expect(seen[k], "no stage " .. k) end
		expect(not find("CLAIM"), "a card after the film")
		do -- the meteor: one smooth line, after the camera has started it never brakes; no jump of speed or direction
			local T, last, v0 = Me.span, nil, nil
			for i = 0, (T[1] + T[2] + T[3]) * 20 do
				local p = Me.way(i / 20)
				if last then
					local v = (p - last) * 20
					if v0 then
						expect(math.abs(v.Magnitude / v0.Magnitude - 1) < 0.08, string.format("the speed of the meteor jumps at %.2f: %.0f -> %.0f", i / 20, v0.Magnitude, v.Magnitude))
						expect(v.Unit:Dot(v0.Unit) > 0.995, string.format("the meteor turns sharply at %.2f", i / 20))
						if i / 20 > T[1] + 0.1 then expect(v.Magnitude > v0.Magnitude * 0.99, string.format("the meteor brakes at %.2f", i / 20)) end
					end
					v0 = v
				end
				last = p
			end
		end
		expect(Fx.silent, "the music is back at once")
		E.go(4); expect(Fx.silent, "the music is back before 5 seconds")
		E.go(2)
	elseif mode == "short" then
		expect(not find("CLAIM"), "a card after a short time")
	else
		expect(find("CLAIM"), "no card")
		E.go(1)
		press(find("CLAIM"), "CLAIM")
	end
	E.go(8)
	expect(not find("CLAIM"), "the card stays")
	expect(not Fx.silent, "the music does not come back")
	expect(not Me.busy, "the film is busy for ever")
	expect(tostring(cam.CameraType) == "Enum.CameraType.Custom", "the camera is not free: " .. tostring(cam.CameraType))
	expect(find("Pets", hud()), "no button Pets")
	expect(lights.ClockTime == before.clock, "the time of day is changed")
	for _, k in NAMES do local n = count(k); expect(n == 0, string.format("left in the world: %s %d", k, n)) end
	E.task.spawn(function() S("ReplicatedStorage").Net.Act:InvokeServer("Setting", "sfx", true) end) E.go(0.3)
	for _, e in lights:GetChildren() do if e:IsA("DepthOfFieldEffect") and e.Name ~= "Blur" and (e.FarIntensity or 0) > 0.3 then expect(false, "the picture stays blurred") end end
	expect(state, "no state")
	local team, secret = 0, 0
	for _, p in state and state.pets or {} do
		if p.eq then team += 1 end
		for _, q in D.pets do if q.id == p.id and q.rarity == "Secret" then secret += 1; expect(p.eq, "the secret pet is not in the team") end end
	end
	expect(secret == (if mode == "coins" or mode == "short" then 0 else 1), "secret pets: " .. secret)
	say("coins", state and state.coins, "team", team, "secret", secret)
	-- the game goes on: a window opens
	press(find("Pets", hud()), "Pets"); E.go(0.8)
	expect(#gui.Windows.Full:GetChildren() > 0, "the inventory does not open")
	local n = 0
	for w = 1, #E.warns do if mode == "coins" or mode == "short" or mode == "secret" then print("WARN: " .. E.warns[w]) end end
	for e, c in E.errors do n += 1; print("ERROR x" .. c .. ": " .. e) end
	say(n, "problems")
	process.exit(if n > 0 then 1 else 0)
end
press(find("PLAY"), "PLAY")
E.go(4)
local folder = root.StarterPlayer.StarterPlayerScripts.Game.Client
local M = {}
-- the same module objects the client uses
M.World, M.Pets = E.module(folder.World), E.module(folder.Pets)
local L, Config, Data = E.module(root.StarterPlayer.StarterPlayerScripts.Game.Shared.Logic), E.module(root.StarterPlayer.StarterPlayerScripts.Game.Shared.Config), E.module(S("ReplicatedStorage").Data.Data)
local hrp = me.Character.HumanoidRootPart
local function server(name, ...) local a = { ... }; local out; E.task.spawn(function() out = table.pack(S("ReplicatedStorage").Net.Act:InvokeServer(name, table.unpack(a))) end); E.go(0.3); return out end
local state: any
S("ReplicatedStorage").Net.Push.OnClientEvent:Connect(function(n, a) if n == "State" then state = a end end)
local function go(p, t) hrp = me.Character.HumanoidRootPart; me.Character:PivotTo(CF(p)); E.go(t or 0.8) end
local function win() local w = gui.Windows.Full for _, c in w:GetChildren() do if c:IsA("Frame") or c:IsA("CanvasGroup") then return c end end return nil end
local function near(b) return b.cf.Position + V(9, 3, 0) end
-- the test looks over the shoulder of the server (to give coins) and of the UI (to open windows)
local saved: any, ctx: any
local Core = E.module(S("ServerScriptService").Game.Server.Core)
local realAct = Core.act
Core.act = function(env, s, ...) saved = s; return realAct(env, s, ...) end
local Win = E.module(folder.ui.Windows)
local realInv = Win.Inventory
Win.Inventory = function(c) ctx = c; return realInv(c) end
press(find("Pets", gui.Hud), "Pets")
E.go(0.6)
assert(ctx, "inventory key does not work")
function E.ctxOpen(n) ctx.open(n) end
function E.ctxAct(...) local a = { ... }; E.task.spawn(function() ctx.act(table.unpack(a)) end) end
function E.ctxClose() E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.Gamepad1, KeyCode = E.Enum.KeyCode.ButtonB }, false); E.go(0.4) end
function E.give(c, g) saved.coins, saved.gems = c, g; server("Setting", "sfx", true) end
E.ctxClose()
-- 1. break the first pile by tapping it
local cam = E.workspace.CurrentCamera
local function fight(b, t)
	go(near(b), 0.2)
	E.aim = (b.cf.Position + V(0, 2.5 * b.s, 0) - cam.CFrame.Position).Unit
	E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.MouseButton1, KeyCode = E.Enum.KeyCode.Space }, false)
	return E.go(t or 12, 1 / 30, function() return not b.alive end)
end
local function piles(kind, zone) local out = {}; for _, x in M.World.breaks do if x.kind == kind and x.zone == zone and x.alive then table.insert(out, x) end end return out end
-- 0. without pets a tap does nothing; E far from everything opens nothing
E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.Keyboard, KeyCode = E.Enum.KeyCode.E }, false); E.go(0.6)
assert(not win(), "the E key opens a window far from everything")
server("Setting", "sfx", true)
assert(state.coins >= 100 and state.coins <= 160, "a new player has no coins for the first egg")
do
	local b = piles("Coins", 1)[1]
	cam.CFrame = CF(b.cf.Position + V(20, 20, 20))
	fight(b, 3)
	if b.hp < 1 or M.Pets.target then E.errors["TEST: a tap without pets does something"] = 1 end
end
-- 2. every code, then the egg through the window
for _, c in { "RELEASE", "BRAINROT", "LUCKY", "STUDS" } do server("Code", c) end
say("coins after codes", state.coins, "gems", state.gems)
local egg = M.Pets.eggs[1]
assert(egg, "egg is not on its pedestal")
go(egg.pos + V(0, 3, 14), 1)
assert(not win(), "a window opened by itself")
local function keyE() E.fire(E.sig(S("UserInputService"), "InputBegan"), { UserInputType = E.Enum.UserInputType.Keyboard, KeyCode = E.Enum.KeyCode.E }, false); E.go(0.6) end
assert(find("Open Eggs", gui.Hud), "no button near the egg")
keyE()
local w = win()
assert(w, "egg window did not open")
press(find("100", w), "egg price")
E.go(9)
say("pets after one egg", #state.pets, "best", state.pets[1] and state.pets[1].id)
assert(#state.pets == 1, "egg gave no pet")
E.ctxClose()
go(V(0, 14, 60), 2)
say("moved parts per frame", E.moved)
server("Setting", "sfx", true)
cam.CFrame = CF(piles("Coins", 1)[1].cf.Position + V(20, 20, 20))
local first = piles("Coins", 1)[1]
say("tap breaks a pile:", fight(first))
E.go(1.5)
server("Hello")
say("coins", state.coins, "tutorial step", state.tutorial)
do -- second lesson: beat an enemy
	local q = gui.Hud:FindFirstChild("Quest", true)
	if state.tutorial ~= 1 or not (q and q.Visible) then E.errors["TEST: no lesson about enemies after the first egg"] = 1 end
	local best, far = nil, math.huge
	for _, x in M.World.breaks do if x.foe and not x.boss and x.alive and x.zone == 1 and (x.cf.Position - hrp.Position).Magnitude < far then best, far = x, (x.cf.Position - hrp.Position).Magnitude end end
	local t0, gems = E.now, state.gems
	cam.CFrame = CF(best.cf.Position + V(20, 20, 20))
	local won = fight(best, 60)
	say("first enemy beaten:", won, "seconds", math.floor((E.now - t0) * 10) / 10)
	E.go(2.5); server("Hello")
	if state.tutorial ~= 2 or not q.Visible or state.gems < gems + 25 then E.errors["TEST: no lesson about the presents after the first enemy"] = 1 end
end
do -- third lesson and all pages of the Rewards button, only with buttons that are on the screen
	local function bad(t) E.errors["TEST: " .. t] = 1 end
	local function title() local x = win(); return if x then x.Name else "nothing" end
	local function claim(where) return press(find("Claim", where or win()), "Claim in " .. title()) end
	E.fire(E.sig(S("UserInputService"), "InputEnded"), { UserInputType = E.Enum.UserInputType.MouseButton1, Position = V(0, 0, 0) }, false); E.go(0.2) -- the finger of the fight is lifted
	local n = 0
	for _, x in gui.Hud:FindFirstChild("Menu", true):GetChildren() do if x:IsA("GuiButton") then n += 1 end end
	if n ~= 4 then bad("there are " .. n .. " buttons on the left") end
	local badge = gui.Hud:FindFirstChild("Menu", true).Rewards.Badge
	if not badge.Visible then bad("no number on Rewards") end
	press(find("Rewards", gui.Hud), "Rewards"); E.go(0.6)
	if title() ~= "DAILY REWARDS" then bad("Rewards opens " .. title()) end
	local coins, gems = state.coins, state.gems
	claim(); E.go(1.5); server("Hello")
	if state.streak ~= 1 or state.coins <= coins or state.gems < gems + 25 then bad("the daily present does not come") end
	if find("Claim", win()) then bad("the daily present can be taken twice") end
	if state.tutorial ~= 3 or gui.Hud:FindFirstChild("Quest", true).Visible then bad("the tutorial does not end after the present") end
	local seen = {}
	for _, x in { "Quests", "Gifts", "Wheel", "Goals", "Daily" } do
		press(win():FindFirstChild("Tab" .. x), "tab " .. x); E.go(0.5)
		table.insert(seen, title())
	end
	-- quests: the enemy above was counted; the rest is filled here
	if (saved.stats.foe or 0) < 1 or saved.stats.smash < 2 or saved.eggs ~= 1 then bad("fights and eggs are not counted") end
	for i, q in L.quests(saved.quests.day) do saved.quests.n[tostring(i)] = q.need end
	server("Setting", "sfx", true)
	press(win():FindFirstChild("TabQuests"), "tab Quests"); E.go(0.5)
	gems = state.gems
	for _ = 1, 4 do claim(); E.go(0.8) end
	if find("Claim", win()) or state.gems < gems + 60 then bad("quests are not paid, gems " .. gems .. " -> " .. state.gems) end
	saved.stats.foe = 60
	server("Setting", "sfx", true)
	press(win():FindFirstChild("TabGoals"), "tab Goals"); E.go(0.5)
	claim(); E.go(0.8)
	if state.goals.foe ~= 1 then bad("the goal is not paid") end
	-- the seventh day: a pet with a mutation and its card
	saved.streak, saved.daily = 6, 0
	server("Setting", "sfx", true)
	press(win():FindFirstChild("TabDaily"), "tab Daily"); E.go(0.5)
	local had = #state.pets
	claim(); E.go(0.7)
	local card = gui.Top:FindFirstChild("Reward", true)
	local pet = state.pets[#state.pets]
	if not card or #state.pets ~= had + 1 or not pet.mut then bad("no pet on the seventh day") else say("seventh day:", card:FindFirstChild("What", true).Text, pet.mut) end
	E.go(3.5)
	saved.pets[#saved.pets] = nil -- the next tests want the first pet alone
	server("Setting", "sfx", true)
	E.ctxClose()
	-- a code in the settings, the travel window behind the plate of the zone
	press(find("Settings", gui.Hud), "Settings"); E.go(0.5)
	saved.codes = {}
	gems = state.gems
	E.set(win():FindFirstChild("Box", true), "Text", "release")
	press(find("Redeem", win()), "Redeem"); E.go(0.8)
	if state.gems ~= gems + 25 or not state.codes.RELEASE then bad("a code in the settings") end
	E.ctxClose()
	press(gui.Hud:FindFirstChild("Goal", true), "Goal"); E.go(0.5)
	table.insert(seen, title())
	for _, x in { "Rebirth", "Leaderboards" } do press(win():FindFirstChild("Tab" .. x), "tab " .. x); E.go(0.5); table.insert(seen, title()) end
	E.ctxClose()
	press(find("Pets", gui.Hud), "Pets"); E.go(0.5)
	press(win():FindFirstChild("TabIndex"), "tab Index"); E.go(0.5)
	table.insert(seen, title())
	E.ctxClose()
	say("pages:", table.concat(seen, ", "))
	if #seen ~= 9 or table.concat(seen, ","):find("nothing") then bad("a page does not open") end
end
assert(state.coins > 0, "no coins")
-- 3. every window opens and draws
local menu = gui.Hud:GetDescendants()
local opened = {}
local Windows = E.module(folder.ui.Windows)
local pics = 0
function E.emptyIn(where, name)
	for _, d in where:GetDescendants() do
		if d:IsA("ViewportFrame") then
			pics += 1
			if not d.CurrentCamera or #d:GetDescendants() < 2 then E.errors["TEST: empty picture in " .. name .. ": " .. d.Name] = 1 end
		end
	end
end
for name in Windows do if name ~= "petCard" then opened[name] = false end end
for name in opened do
	local ok2, err = pcall(function() E.ctxOpen(name) end)
	if not ok2 then E.errors["window " .. name .. ": " .. tostring(err)] = 1 end
	E.go(0.6)
	opened[name] = win() ~= nil
	if win() then E.emptyIn(win(), name) end
end
local list = {}
for k, v in opened do table.insert(list, k .. (if v then "" else " (NOT OPEN)")) end
say("windows:", table.concat(list, ", "), "pictures", pics)
E.emptyIn(gui.Hud, "Hud")
-- 4. rich player: unlock everything, then try all toys
E.give(1e24, 1e6)
for wd = 1, 5 do
	for z = 1, 4 do if wd + z > 2 then server("Unlock", wd, z) end end
end
say("unlocked", (function() local n = 0 for _ in state.unlocked do n += 1 end return n end)())
local h = me.Character.Humanoid
E.set(h, "MoveDirection", V(0, 0, 1))
local paid = {}
-- the wheel: spin, prize card, claim; the card goes away by itself too
for k = 1, 2 do
	E.ctxClose()
	E.ctxOpen("Wheel"); E.go(0.5)
	saved.spin = 0; E.ctxAct("Spin")
	E.go(5)
	local card = gui.Top:FindFirstChild("Reward", true)
	if not card then E.errors["TEST: no prize card after spin " .. k] = 1 else
		local what = card:FindFirstChild("What", true)
		say("wheel prize", what.Text)
		E.go(4)
		if gui.Top:FindFirstChild("Reward", true) then E.errors["TEST: prize card stays " .. k] = 1 end
	end
end
E.ctxClose()
local act0 = Core.act
Core.act = function(env, s, n, ...) local a, b, c = act0(env, s, n, ...); if n == "Toy" and a then local k = ...; paid[k] = (paid[k] or 0) + 1 end return a, b, c end
E.ctxClose()
E.go(0.5)
if part("toys") then
for _, t in M.World.toys do
	if t.kind == "Windmill" then continue end
	local at = t.cf.Position + V(0, if t.kind == "Hoop" then 0 elseif t.kind == "Trampoline" then 6 else 4, 0)
	go(at, 0.3)
	E.go(if t.kind == "Cannon" then 6 else 0.9)
end
for i, c in M.World.data.pens do go(Places.Offset[1] + V(c[1], c[2] + 3, c[3]), if i == 1 then 8 else 0.5) end
local t = {}
for _, k in { "Trampoline", "Cannon", "Treadmill", "Hoop", "JumpPad", "Pen", "Cave" } do table.insert(t, k .. "=" .. (paid[k] or 0)); if not paid[k] then E.errors["TEST: toy never paid: " .. k] = 1 end end
say("toys paid:", table.concat(t, " "))
end
-- 4b. another player flies away beside me: I see the cracks, the smoke and the pose, and everything is gone afterwards
if part("trip") then
	local raw = E.raw
	local friend = E.join(202, "Friend")
	E.fire(E.sig(S("Players"), "PlayerAdded"), friend)
	E.go(2)
	local c = friend.Character
	local root = c.HumanoidRootPart
	E.set(root, "CFrame", me.Character.HumanoidRootPart.CFrame * roblox.CFrame.new(20, 0, 0))
	local y = root.Position.Y
	local call = raw[S("ReplicatedStorage").Net.Act].p.OnServerInvoke
	local function cracks() local n = 0; for _, x in E.workspace:GetChildren() do if x.Name == "Crack" and x:GetChildren()[1] and (x:GetChildren()[1].Position * V(1, 0, 1) - root.Position * V(1, 0, 1)).Magnitude < 60 then n += 1 end end return n end
	local base = cracks()
	E.task.spawn(function() call(friend, "Trip", "go") end)
	E.go(3.2)
	local mid, up = cracks() - base, 0
	E.go(2, nil, function() up = math.max(up, root.Position.Y - y) return false end)
	E.go(18)
	local after = cracks() - base
	E.task.spawn(function() call(friend, "Trip", "land") end)
	E.go(1)
	local land = cracks() - base
	E.go(24)
	say("friend's trip: cracks", mid, "height", math.floor(up), "left", after, "landing", land, "left", cracks() - base, "back on the ground", math.abs(root.Position.Y - y) < 3)
	if mid ~= 1 or up < 500 or after ~= 0 or land ~= 1 or cracks() ~= base or math.abs(root.Position.Y - y) > 3 then E.errors["TEST: the trip of another player"] = 1 end
end
-- 4c. pets walk around solid things: the player runs between trees, shops and piles
if part("solid") then
	local Block = E.module(folder.Block)
	local h = me.Character.HumanoidRootPart
	local O = Places.Offset[M.World.id]
	local list = M.World.data.props
	local bad, all, late, tries, i = 0, 0, 0, 0, 0
	for n = 1, 14 do
		local p, q = nil, nil
		while not q do
			i = (i * 37 + 101) % #list + 1
			p = list[i]
			local at = O + V(p[2] + 9, p[3], p[4] + 9)
			local g = M.Pets.ground(at)
			if g and math.abs(g - at.Y) < 2 and math.abs(p[2]) < 420 and math.abs(p[4]) < 420 then q = V(at.X, g + 3, at.Z) end
		end
		E.set(h, "CFrame", roblox.CFrame.new(q)); E.go(1.2)
		for k = 1, 26 do -- runs 60 studs along a circle
			local a2 = k / 26 * 4
			local at = q + V(math.sin(a2) * 22, 0, 22 - math.cos(a2) * 22)
			local g = M.Pets.ground(at)
			if g and math.abs(g - q.Y) < 6 then E.set(h, "CFrame", roblox.CFrame.new(at.X, g + 3, at.Z)) end
			E.go(0.1)
			for _, x in M.Pets.team(me) do
				local out = Block.push(x.pos, math.min(x.rig.wide * 0.8, 4.5), x.rig.height, x.pos, 1)
				all += 1
				if out.Magnitude > 1.6 then bad += 1 end
			end
		end
		E.go(1.5)
		for _, x in M.Pets.team(me) do tries += 1; if (x.pos - h.Position).Magnitude > 45 then late += 1 end end
	end
	say(string.format("pets and solid things: %d obstacles, inside something %.1f%% of the time, left behind %d of %d", Block.count, bad / math.max(all, 1) * 100, late, tries))
	if bad / math.max(all, 1) > 0.08 or late > tries * 0.1 then E.errors["TEST: pets go through solid things"] = 1 end
end
-- 4d. every animal: all its attacks and its own end, nothing stays behind. Then a boss: it lands, the pets beat it, the film runs, the pet is mine
if part("foes") or process.env.PART == "acts" then
	local Mob, Foes, Mesh = E.module(folder.Mob), E.module(root.StarterPlayer.StarterPlayerScripts.Game.Shared.Foes), E.module(folder.Mesh)
	local at = me.Character.HumanoidRootPart.CFrame * roblox.CFrame.new(0, 0, -40)
	local foe0, kinds, shown = Mob.foe, 0, {}
	Mob.foe = function() return { pos = at.Position + V(6, 0, 8), push = V(0, 0, 0), hop = 0 } end
	for name, k in if process.env.PART == "acts" then {} else Foes.Kinds do
		local m = Mesh.get("Props", name)
		if not m then E.errors["TEST: no model " .. name] = 1 continue end
		for n in k.j do
			local has = false
			for _, it in m.items do if it.limb == n then has = true end end
			if not has then E.errors["TEST: " .. name .. " has no " .. n] = 1 end
		end
		local b = { kind = "PiggyBank", model = name, foe = k, cf = at, s = 1, alive = true, hp = 0.3, i = kinds, items = m.items } :: any
		b.parts = Mesh.place(m, at, roblox.Vector3.one, M.World.folder)
		b.fight = os.clock()
		for q = 1, 60 do
			b.fight = E.now
			Mob.pose(b, 0.1, q * 0.1)
			if q % 9 == 0 then b.hurt = 1 end
			local r, l = Mob.pose(b, 0.02, q * 0.1)
			Mob.put(b, b.items, r, l, 1, function(i, cf)
				if cf.X ~= cf.X or (cf.Position - at.Position).Magnitude > 45 then E.errors["TEST: " .. name .. " falls apart"] = 1 end
				b.parts[i].CFrame = cf
			end)
			if q % 12 == 0 then E.go(0.05) end
		end
		local seen = false
		Mob.burst(b, function() seen = true end)
		E.go(2.4)
		for _, x in cam:GetChildren() do if x.ClassName == "Model" and not shown[name] then shown[name] = true; print("stays", name, k.die) end end
		if not seen or b.parts then E.errors["TEST: no end of " .. name] = 1 end
		kinds += 1
	end
	Mob.foe = foe0
	E.go(1)
	local left, names = 0, {}
	for _, x in cam:GetChildren() do if x.ClassName == "Model" then left += 1; names[#x:GetChildren() .. x.Name] = true end end
	say("animals", kinds, "left behind", left, require("@lune/serde").encode("json", names))
	if left > 0 then E.errors["TEST: pieces of animals stay"] = left end
	local C = E.module(S("ServerScriptService").Game.Shared.Config)
	local i = #M.World.data.br + 1
	local function here() local b = M.World.breaks[i]; return b ~= nil and b.alive and b.parts ~= nil and not b.held end
	if here() then -- the first one has come by itself: it must go when its time is over
		E.go(C.Boss.stay + 20, 1 / 5, function() return not here() end)
		if here() then E.errors["TEST: the boss does not leave"] = 1 end
	end
	C.Boss.secret, C.Boss.mythic = 1, 0
	C.Breakables.Boss.hp = 0.001
	local pets = #saved.pets
	E.go(C.Boss.every + 20, 1 / 5, here)
	local b = M.World.breaks[i]
	if not here() then E.errors["TEST: no boss"] = 1 else
		local ground = M.Pets.ground(b.cf.Position + V(0, 3, 0))
		say("boss", b.foe.title, "zone", b.zone, "ground under it", ground and math.floor((b.cf.Position.Y - ground) * 10) / 10)
		if not ground or math.abs(b.cf.Position.Y - ground) > 1 then E.errors["TEST: the boss hangs in the air"] = 1 end
		go(b.cf.Position + V(24, 4, 0), 1)
		if process.env.PART == "acts" then
		-- every big attack: the player who stands there is caught, nothing stays behind, the boss is home again
		local Acts, Pets, hum = E.module(folder.BossActs), M.Pets, me.Character.Humanoid
		C.BossActs.range = 0 -- the server is quiet meanwhile
		E.go(7)
		local speed = hum.WalkSpeed
		for _, kind in string.split(process.env.ACTS, ",") do
			go(b.cf.Position + V(18, 4, 0), 0.5)
			Pets.target = b
			Pets.dizzy[me] = 0
			local n0, stunned, moved = #cam:GetChildren(), false, 0
			E.task.spawn(Acts.play, b, kind, me, 7)
			E.go(9.5, 1 / 20, function()
				cam.CFrame = CF(b.cf.Position + V(40, 30, 40))
				stunned = stunned or (Pets.dizzy[me] or 0) > E.now
				if b.shift then moved = math.max(moved, b.shift.Magnitude) end
				me.Character:PivotTo(CF(b.cf.Position + V(18, 4, 0)))
				return false
			end)
			Pets.target = nil
			say("boss act", kind, "caught", stunned, "moved", math.floor(moved), "left", #cam:GetChildren() - n0, "speed", hum.WalkSpeed)
			if (kind ~= "Roar" and not stunned) or b.busy or b.shift or b.move or #cam:GetChildren() > n0 or math.abs(hum.WalkSpeed - speed) > 0.1 then E.errors["TEST: boss act " .. kind] = 1 end
		end
		print("ERRORS", problems()) process.exit(if next(E.errors) then 1 else 0)
		end
		local film, back = false, cam.CameraType
		local got = {}
		local link = S("ReplicatedStorage").Net.Push.OnClientEvent:Connect(function(n, a, c, g, pet) if n == "Reward" and a == i then got = { c, g, pet } end end)
		local _ = nil
		cam.CFrame = CF(b.cf.Position + V(50, 40, 50))
		fight(b, 60)
		E.go(1, 1 / 15, function() film = film or cam.CameraType == E.Enum.CameraType.Scriptable return false end)
		E.go(16)
		say("boss beaten", not b.alive, "film", film, "coins", got[1], "gems", got[2], "pet", got[3], "pets", pets, "->", #saved.pets)
		if b.alive or not film or not got[3] or #saved.pets ~= pets + 1 then E.errors["TEST: the end of the boss"] = 1 end
		if cam.CameraType ~= back or gui.Top:FindFirstChild("Card", true) or gui.Top:FindFirstChild("Title", true) then E.errors["TEST: the film of the boss does not clean up"] = 1 end
		if not gui.Hud.Enabled then E.errors["TEST: the HUD is gone after the boss"] = 1 end
	end
end
-- 5. all worlds
local todo = {}
for _, a in process.args do table.insert(todo, tonumber(a)) end
if not part("worlds") then print("ERRORS", problems()) process.exit(if next(E.errors) then 1 else 0) end
if #todo == 0 then todo = { 2, 3, 4, 5 } end
local whole: { [number]: { [string]: number } } = {} -- a world must look the same on every visit
for _, wd in todo do
	E.ctxAct("Travel", wd, 1)
	local done = E.go(40, 1 / 15, function() return M.World.id == wd and M.World.progress >= 1 and gui.Hud.Enabled end)
	E.go(3)
	say("world", wd, done, "meshes", E.meshes, "on ground", M.Pets.ground(me.Character.HumanoidRootPart.Position) ~= nil)
	if not done then E.errors["TEST: world " .. wd .. " did not finish"] = 1 end
	do
		local c = {}
		for _, x in M.World.folder:GetChildren() do
			local k = x.ClassName
			if k == "Folder" then continue end
			c[k] = (c[k] or 0) + 1
		end
		if whole[wd] then
			for k, v in whole[wd] do if math.abs((c[k] or 0) - v) > v * 0.03 + 3 then E.errors[string.format("TEST: world %d second visit: %s %d instead of %d", wd, k, c[k] or 0, v)] = 1 end end
			say("second visit, same world: MeshPart", c.MeshPart, "Part", c.Part)
		end
		whole[wd] = whole[wd] or c
		if E.workspace.Kept and #E.workspace.Kept:GetChildren() < 50 then E.errors["TEST: models are not kept"] = 1 end
	end
	-- a text without a plate has its outline around the letters, never around the box
	for _, root in { gui, E.workspace } do
		for _, x in root:GetDescendants() do
			if x.ClassName == "UIStroke" and x.Parent and x.Parent.ClassName == "TextLabel" and x.Parent.BackgroundTransparency == 1 and string.find(tostring(x.ApplyStrokeMode), "Border") then E.errors["TEST: frame around the text: " .. x.Parent.Name .. " / " .. tostring(x.Parent.Text)] = 1 end
		end
	end
	do -- living water and air in every world, also in the one the game starts with
		local n = 0
		for _, x in M.World.folder:GetChildren() do if x.Name == "Water" and x.ClassName == "Folder" then n = #x:GetChildren() end end
		if n < 80 then E.errors["TEST: no waves in world " .. wd .. ": " .. n] = 1 end
		if #M.World.falls < 11 then E.errors["TEST: waterfalls " .. #M.World.falls] = 1 end
		if not E.workspace:FindFirstChild("Air") then E.errors["TEST: no air particles in world " .. wd] = 1 end
		local was = me.Character.HumanoidRootPart.CFrame
		local f = M.World.falls[1]
		cam.CFrame = f.cf * CF(0, 20, 60)
		E.go(1.5)
		local m = 0
		for _, x in M.World.folder:GetChildren() do if x.Name == "Water" and x.ClassName == "Folder" then m = #x:GetChildren() end end
		if m < n + 30 then E.errors["TEST: the waterfall does not run in world " .. wd .. ": " .. m - n] = 1 end
		say("water parts", n, "+ falls", m - n, "moved per frame", E.moved)
		me.Character:PivotTo(was)
	end
	if M.World.data.sea == "water" or M.World.data.sea == "ice" then
		local O = Places.Offset[wd]
		local bed = M.Pets.ground(O + V(1500, 2, 1500))
		if not bed or math.abs(O.Y + M.World.data.seaY - bed - M.World.WADE) > 0.1 then E.errors["TEST: no floor under the water"] = 1 end
		-- walk through the river: no throwing back, the pets come along and stay out of the ground
		local spot = O + V(1500, M.World.data.seaY - M.World.WADE + 4.5, 1500)
		local back = me.Character.HumanoidRootPart.CFrame
		go(spot, 2.5)
		if (me.Character.HumanoidRootPart.Position - spot).Magnitude > 12 then E.errors["TEST: thrown out of the water"] = 1 end
		me.Character:PivotTo(back) E.go(1)
		say("water: floor", bed, "surface", M.World.sea)
	end
	for z = 1, 4 do
		E.ctxAct("Travel", wd, z)
		E.go(2.5)
		do local q = 0 for _ in E.music do q += 1 end if q > 1 then E.errors["TEST: " .. q .. " tracks at once"] = 1 end end
		local e = M.Pets.eggs[z]
		if not e then E.errors["TEST: no egg " .. wd .. "/" .. z] = 1 continue end
		local d = (e.pos - me.Character.HumanoidRootPart.Position).Magnitude
		if d > 90 then E.errors[string.format("TEST: arrival far from egg %d/%d: %.0f", wd, z, d)] = 1 end
		local n = #state.pets
		go(e.pos + V(0, 3, 12), 0.4)
		E.ctxAct("Hatch", Data.eggs[(wd - 1) * 4 + z].id, 1)
		E.go(8)
		if #state.pets <= n then E.errors[string.format("TEST: egg %d/%d gave nothing", wd, z)] = 1 end
	end
	server("Best")
end
-- 6. leaving saves the game
local pets = #state.pets
local n = problems() -- after this the player's screen is gone, only the save matters
E.errors = {}
E.quit(me)
E.go(5)
local save = E.stores["Brainrot_v1"].u101
say("saved pets", save and #save.data.pets, "of", pets, "lock released", save and save.lock == nil)
if not save or #save.data.pets ~= pets or save.lock then n += 1; print("ERROR: the save is wrong") end
say(n, "problems, sounds played", E.sounds)
process.exit(if n > 0 then 1 else 0)
