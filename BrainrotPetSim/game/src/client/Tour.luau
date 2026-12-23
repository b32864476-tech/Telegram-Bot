--!strict
-- The guide: one long flight of the camera over the island that shows where everything is and what it is for.
-- The camera never stands still and never jumps: every shot is a slow drift, and one drift flows into the next one.
local Players, RunS = game:GetService("Players"), game:GetService("RunService")
local Shared = script.Parent.Parent.Shared
local Config, L, Places, Theme, Foes = require(Shared.Config), require(Shared.Logic), require(Shared.Places), require(Shared.Theme), require(Shared.Foes)
local Fx, World, Block, Cam = require(script.Parent.Fx), require(script.Parent.World), require(script.Parent.Block), require(script.Parent.Cam)
local Kit = require(script.Parent.ui.Kit)
local V = Vector3.new
local px = UDim2.fromOffset
local M = {}
M.gui = nil :: Frame?
M.on = false
M.data = nil :: any
local smooth = Fx.smooth
local FLY, STAY = 1.9, 4.6 -- seconds of the way between two shots, seconds of one shot with its way
type Pose = (number) -> (Vector3, Vector3) -- time -> eye, what it looks at
type Shot = { pose: Pose, icon: string, title: string, text: string, color: Color3, prizes: { { any } }? }

-- a drift around a thing: from the side of `yaw` where the least stands in the way
local function around(at: Vector3, yaw: number, far: number, high: number): Pose
	local best, few = 0, math.huge
	for _, a in { 0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9 } do
		local n = math.abs(a) * 0.8
		for _, d in { -0.16, 0, 0.16 } do
			local y = yaw + a + d
			n += Block.between(at, at + V(math.sin(y) * far, high, math.cos(y) * far))
		end
		if n < few then best, few = a, n end
	end
	local y0 = yaw + best
	local side = if best > 0 then -1 else 1
	return function(t: number)
		local y = y0 + side * (0.055 * (t - STAY / 2))
		local r = far * (1.06 - 0.022 * t)
		return at + V(math.sin(y) * r, high, math.cos(y) * r), at
	end
end
local function yawOf(v: Vector3): number return math.atan2(v.X, v.Z) end

-- the first shot needs only the land: it can begin while the world is still growing
local function overview(): Shot
	local O = Places.Offset[World.id]
	return { icon = "Globe", title = "4 ZONES", text = "Every new zone has stronger enemies, better eggs and more coins!", color = Theme.Purple, pose = function(t: number)
		local y = 0.35 + 0.075 * t
		return O + V(math.sin(y) * 560, 330 - 9 * math.min(t, 16), math.cos(y) * 560), O + V(0, 10, 0)
	end }
end
local ALL = 8 -- how many shots there are
local function shots(s: any): { Shot }
	local d, w = World.data, World.id
	local O = Places.Offset[w]
	local at: { [string]: CFrame } = {}
	for _, p in d.props do
		local kind = d.kinds[p[1]]
		if not at[kind] then at[kind] = CFrame.new(O + V(p[2], p[3], p[4])) * CFrame.Angles(0, math.rad(p[5]), 0) end
	end
	local list: { Shot } = {}
	-- the front of every place is its +Z side
	local function place(kind: string, far: number, high: number, up: number, q: any)
		local cf = at[kind]
		if not cf then return end
		q.pose = around(cf.Position + V(0, up, 0), yawOf(cf.ZVector), far, high)
		table.insert(list, q)
	end
	local C = Theme
	local g = World.gates[2]
	if g then
		local p = g.cf.Position
		table.insert(list, { icon = "Lock", title = "OPEN A ZONE", text = "Save " .. L.fmt(L.zonePrice(w, 2)) .. " coins, walk to this gate and press Unlock!", color = C.Yellow, pose = around(p + V(0, 9, 0), yawOf(O - p), 46, 9) })
	end
	place("UpgradeShop", 44, 13, 8, { icon = "Bolt", title = "UPGRADES", text = "Spend coins here: stronger pets, egg luck and more pet slots!", color = C.Blue })
	place("Treadmill", 40, 16, 5, { icon = "Boot", title = "TREADMILLS", text = "Run here for coins and speed. Every level is faster and pays more!", color = C.Orange })
	local b: any = nil
	for _, q in World.breaks do if q.boss and q.alive then b = q end end
	if not b and M.boss then b = M.boss end
	if b then
		local pet = nil
		for _, q in M.data.pets do if q.world == w and q.rarity == "Secret" then pet = "pet_" .. q.id break end end
		local prizes: { { any } } = { { "CoinBag", "Coins" }, { "Gem", tostring(Config.Boss.gems) } }
		if pet then table.insert(prizes, { pet, math.floor(Config.Boss.secret * 100 + 0.5) .. "%" }) end
		table.insert(list, { icon = "Crown", title = "BOSSES", text = "A boss comes every " .. math.floor(Config.Boss.every / 60) .. " minutes. Hit it the most and take the prizes!", color = C.Red, prizes = prizes, pose = around(b.cf.Position + V(0, b.top * 0.22, 0), yawOf(b.cf.ZVector) + 0.35, 30 + b.top * 1.25, 9) })
	end
	place("EggShop", 48, 13, 8, { icon = "PotionDamage", title = "FUSION LAB", text = "Put in any " .. Config.FuseCount .. " pets and get a stronger one!", color = C.Teal })
	place("Portal", 46, 10, 10, { icon = "Globe", title = "NEW WORLDS", text = "Open all 4 zones, then travel to the next world through the portal!", color = C.Blue })
	place("Altar", 42, 12, 7, { icon = "Rebirth", title = "REBIRTH", text = "Trade " .. L.fmt(L.rebirthCost(s.rebirths)) .. " coins for +" .. math.floor(Config.RebirthBonus * 100) .. "% coins forever. Your pets stay!", color = C.Pink })
	return list
end

-- the plate below: picture, name, what to do
local function card(q: Shot, n: number, all: number): any
	local box = Kit.block(q.color, { Name = "Tour", Look = "plate", Studs = 28, Size = px(860, 132), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 170), Radius = 15, Stroke = 5, ZIndex = 44, Parent = M.gui })
	local cell = Kit.block(Kit.shade(q.color, 0.62), { Look = "plate", Size = px(100, 100), Position = px(16, 16), Radius = 13, Stroke = 4, ZIndex = 45, Parent = box })
	Kit.icon(q.icon, { Size = px(88, 88), Position = px(6, 6), ZIndex = 46, Parent = cell })
	Kit.text(q.title, 42, { Size = px(700, 52), Position = px(134, 10), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 46, Parent = box })
	Kit.text(q.text, 27, { Size = px(716, 66), Position = px(134, 60), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 46, Parent = box })
	for i = 1, all do -- how far the guide is
		Kit.new("Frame", { BackgroundColor3 = if i <= n then Color3.new(1, 1, 1) else Theme.Ink, BackgroundTransparency = if i <= n then 0 else 0.55, Size = px(16, 10), Position = px(844 - (all - i + 1) * 21, 14), ZIndex = 46, Parent = box }, { Kit.corner(5) })
	end
	for i, p in q.prizes or {} do
		local c = Kit.block(({ Theme.Yellow, Theme.Blue, Theme.Purple })[i], { Look = "plate", Studs = 24, Size = px(124, 132), Position = px(860 / 2 - 204 + (i - 1) * 142, -152), Radius = 14, Stroke = 4, ZIndex = 44, Parent = box })
		Kit.icon(p[1], { Size = px(84, 84), Position = px(20, 6), ZIndex = 46, Parent = c })
		Kit.text(p[2], 25, { Size = px(124, 36), Position = px(0, 90), ZIndex = 46, Parent = c })
	end
	Fx.tween(box, 0.7, { Position = UDim2.new(0.5, 0, 1, -34) }, Enum.EasingStyle.Back)
	return box
end
local function leave(box: any)
	if not box then return end
	Fx.tween(box, 0.45, { Position = UDim2.new(0.5, 0, 1, 330) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.5, function() box:Destroy() end)
end

-- yields until the camera is behind the player again. The interface has to be away already.
-- home_: where the film ends, if the camera is not the one of the player now (the first film, right after joining)
function M.play(s: any, home_: CFrame?)
	if M.on or not World.data then return end
	M.on = true
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then M.on = false return end
	-- a boss for the film, if none is here
	local actor = 99991
	local here = false
	for _, q in World.breaks do if q.boss and q.alive then here = true end end
	local list: { Shot } = { overview() }
	local full, over = false, false -- all shots are known; it is on the way back to the player
	task.spawn(function()
		local t0, w = os.clock(), World.id
		while World.progress < 1 and os.clock() - t0 < 30 do task.wait() end
		if not over and World.id == w then
			if not here and Foes.Spots[w][1] then M.boss = World.boss(actor, 1, 1, 0, 1, true) end
			local fine, more = pcall(shots, s)
			if fine then for _, q in more do table.insert(list, q) end else warn(more) end
		end
		full = true
	end)
	-- the film ends exactly where the camera of the player was: Roblox goes on from there and nothing moves twice
	local home: CFrame? = if home_ then home_ elseif cam.CameraType == Enum.CameraType.Custom then cam.CFrame else nil
	local behind: Pose = function()
		if home then return home.Position, home.Position + home.LookVector * 14 end
		local look = root.CFrame.LookVector
		local focus = root.Position + V(0, 1.5, 0)
		local dir = (V(look.X, 0, look.Z).Unit) * math.cos(math.rad(15)) - V(0, math.sin(math.rad(15)), 0)
		return focus - dir * 12.5, focus
	end
	local skip = false
	local button = Kit.button("SKIP", Theme.Grey, { Size = px(150, 60), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 200, 0, 24), TextSize = 26, ZIndex = 47, Parent = M.gui }, function() skip = true end)
	Fx.tween(button, 0.6, { Position = UDim2.new(1, -30, 0, 24) }, Enum.EasingStyle.Back)
	local anchored = root.Anchored
	root.Anchored = true
	cam.CameraType = Enum.CameraType.Scriptable
	local e0, l0 = cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 14
	local prev: Pose = function() return e0, l0 end
	local prevAt = 0 -- the time of the shot before when this one began
	local fov = cam.FieldOfView
	local i, t = 1, 0
	local box: any = nil
	local eye, look, speed, turn = e0, l0, V(0, 0, 0), V(0, 0, 0)
	Fx.sound("whoosh", 0.7, 0.5)
	local ok, err = pcall(function()
		while true do
			local dt = math.min(RunS.RenderStepped:Wait(), 0.05)
			t += dt
			local last = over
			local now: Pose = if last then behind else list[i].pose
			local fly = if last then 3.4 elseif i == 1 then 2.6 else FLY
			local k = smooth(t / fly)
			local a, la = prev(prevAt + t)
			local b, lb = now(t)
			local hump = math.min((b - a).Magnitude * 0.16, 90) * math.sin(math.pi * k) -- over the trees
			local e, l = a:Lerp(b, k) + V(0, hump, 0), la:Lerp(lb, k)
			if dt > 0 then speed, turn = (e - eye) / dt, (l - look) / dt end
			eye, look = e, l
			if last or i == 1 then -- close to the player the point it looks at would swing around: here only the direction turns
				cam.CFrame = CFrame.lookAt(a, la).Rotation:Lerp(CFrame.lookAt(b, lb).Rotation, k) + e
				look = e + cam.CFrame.LookVector * (la - a).Magnitude
			else cam.CFrame = CFrame.lookAt(e, l) end
			cam.FieldOfView = if last then fov + (70 - fov) * k elseif i == 1 then fov + (62 - fov) * k else 62
			if not last and not box and t > fly * 0.62 then
				box = card(list[i], i, if full then #list else ALL)
				Fx.sound("pop", 0.9 + i * 0.04, 1)
			end
			if last then
				if t >= fly then break end
			elseif skip or full and t >= (if i == 1 then STAY + 0.9 else STAY) then
				leave(box); box = nil
				if skip then -- from here back to the player, with the speed it has now
					local e1, l1, v, q, T = eye, look, speed, turn, 0
					prev = function(x: number) T = (1 - math.exp(-x * 3)) / 3; return e1 + v * T, l1 + q * T end
					prevAt, i = 0, #list + 1
				else
					prev, prevAt, i = now, t, i + 1
				end
				if i > #list then
					over = true
					fov = cam.FieldOfView
					Fx.tween(button, 0.4, { Position = UDim2.new(1, 200, 0, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
				t = 0
				Fx.sound("whoosh", 0.8, 0.35)
			end
		end
	end)
	if not ok then warn(err) end
	leave(box)
	button:Destroy()
	root.Anchored = anchored
	over = true
	while M.boss == nil and not full and World.progress >= 1 do task.wait() end
	if M.boss then
		local wall = M.boss.wall
		World.breakable(actor, false)
		if wall then wall:Destroy() end
		World.breaks[actor] = nil
		M.boss = nil
	end
	Cam.back(nil, home)
	M.on = false
end
M.boss = nil :: any
return M
