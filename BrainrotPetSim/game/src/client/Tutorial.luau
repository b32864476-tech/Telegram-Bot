--!strict
-- Welcome flight over the island and the first steps with arrows.
local Players = game:GetService("Players")
local Shared = script.Parent.Parent.Shared
local Fx, World, Pets = require(script.Parent.Fx), require(script.Parent.World), require(script.Parent.Pets)
local Kit = require(script.Parent.ui.Kit)
local L, Places, Theme = require(Shared.Logic), require(Shared.Places), require(Shared.Theme)
local T = {}
T.gui = nil :: Frame?
T.step = 0
T.point = nil :: GuiObject? -- button the 2D arrow shows
local smooth = Fx.smooth

-- ---------- welcome ----------
-- straight letters that drop in one after another
local WIDE: { [string]: number } = { B = 0.769, R = 0.74, A = 0.786, I = 0.339, N = 0.806, O = 0.846, T = 0.635, P = 0.737, E = 0.672, S = 0.647, M = 0.954, U = 0.786, L = 0.61, [" "] = 0.29 } -- real widths of the letters, so that they never touch
function T.logo(parent: GuiObject, words: { { any } }): { any }
	local all = {}
	for row, w in words do
		local line = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, w[2] * 1.15), Position = UDim2.fromOffset(0, w[4]), ZIndex = 41, Parent = parent }, { Kit.list(0, true, Enum.HorizontalAlignment.Center) })
		for i = 1, #w[1] do
			local ch = string.sub(w[1], i, i)
			local box = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(w[2] * ((WIDE[ch] or 0.75) + 0.035), w[2] * 1.15), LayoutOrder = i, ZIndex = 41, Parent = line })
			local l = Kit.text(ch, w[2], { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, -5), TextColor3 = w[3], Outline = w[2] / 20, ZIndex = 42, Parent = box })
			table.insert(all, { l = l, d = (row - 1) * 0.35 + i * 0.045 })
		end
	end
	return all
end
function T.welcome(first: boolean, name: string, offline: number)
	local gui = T.gui :: Frame
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer
	local O = Places.Offset[World.id]
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local shade = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = gui })
	local logo = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(1100, 330), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), ZIndex = 41, Parent = shade })
	local letters = T.logo(logo, { { "BRAINROT", 128, Color3.fromRGB(255, 226, 60), 0 }, { "PET SIMULATOR", 82, Color3.new(1, 1, 1), 150 } })
	-- the greeting on a plate
	local hello = Kit.block(Theme.Blue, { Name = "Hello", Look = "plate", Studs = 27, Size = UDim2.fromOffset(640, if offline > 0 then 104 else 66), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 268), Radius = 13, Stroke = 5, ZIndex = 41, Parent = shade })
	local words = if first then "Welcome, " .. name .. "!" else "Welcome back, " .. name .. "!"
	Kit.text(words, Kit.fit(words, 32, 600), { Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 10), ZIndex = 42, Parent = hello })
	if offline > 0 then Kit.text("Your pets earned " .. L.fmt(offline) .. " coins", 24, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 56), TextColor3 = Color3.fromRGB(255, 232, 70), ZIndex = 42, Parent = hello }) end
	local grow = Kit.new("UIScale", { Scale = 0, Parent = hello })
	local go = false
	local play = Kit.button("PLAY", Theme.Green, { Size = UDim2.fromOffset(320, 92), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1.2), TextSize = 46, Radius = 22, Stroke = 5, ZIndex = 41, Parent = shade }, function() go = true end)
	cam.CameraType = Enum.CameraType.Scriptable
	for _, x in letters do
		task.delay(0.5 + x.d, function()
			Fx.tween(x.l, 0.55, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Bounce)
			Fx.sound("tick", 0.8 + x.d * 0.5, 0.6)
		end)
	end
	task.delay(1.9, function()
		Fx.tween(grow, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		Fx.tween(play, 0.7, { Position = UDim2.fromScale(0.5, 0.8) }, Enum.EasingStyle.Back)
	end)
	local t0, last = os.clock(), nil :: CFrame?
	while not go do -- slow circle around the whole island until PLAY
		local t = os.clock() - t0
		local a = 0.9 + t * 0.07
		local far = 620 - 330 * smooth(t / 14)
		local want = CFrame.lookAt(O + Vector3.new(math.cos(a) * far, 330 - 170 * smooth(t / 14), math.sin(a) * far), O + Vector3.new(0, 20, 0))
		cam.CFrame = want
		cam.FieldOfView = 60
		last = want
		if t > 2.6 then play.Size = UDim2.fromOffset(320 + 10 * math.sin(t * 4), 92 + 5 * math.sin(t * 4)) end
		game:GetService("RunService").RenderStepped:Wait()
	end
	for i, x in letters do task.delay(i * 0.012, function() Fx.tween(x.l, 0.35, { Position = UDim2.fromScale(0, -6) }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end) end
	Fx.tween(play, 0.3, { Position = UDim2.fromScale(0.5, 1.25) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Fx.tween(grow, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Fx.sound("whoosh", 1, 0.7)
	-- dive to the player
	root = root or (me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?)
	if root then
		local from = last :: CFrame
		Fx.run(1.9, function(k)
			local r = root :: BasePart
			local eye = CFrame.lookAt(r.Position - r.CFrame.LookVector * 15 + Vector3.new(0, 6, 0), r.Position + Vector3.new(0, 1.5, 0))
			local m = smooth(k)
			local mid = from:Lerp(eye, m)
			cam.CFrame = mid + Vector3.new(0, 60 * math.sin(math.pi * m) * (1 - m), 0)
			cam.FieldOfView = 60 + 10 * m
		end)
	end
	cam.CameraType = Enum.CameraType.Custom
	shade:Destroy()
end

-- ---------- arrows ----------
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Guide", workspace
local GOLD = Color3.fromRGB(255, 214, 40)
local function chip(size: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color, p.Size = true, false, false, false, false, Enum.Material.Neon, GOLD, size
	p.Parent = folder
	return p
end
local head: { Part } = {}
local trail: { { Part } } = {}
local function arrows(on: boolean)
	if on and #head == 0 then
		head = { chip(Vector3.new(1.3, 3.4, 1.3)), chip(Vector3.new(1.3, 3, 1.3)), chip(Vector3.new(1.3, 3, 1.3)) }
		for i = 1, 14 do trail[i] = { chip(Vector3.new(0.6, 0.15, 1.7)), chip(Vector3.new(0.6, 0.15, 1.7)) } end
	elseif not on and #head > 0 then
		folder:ClearAllChildren()
		head, trail = {}, {}
	end
end
function T.guide(t: number, from: Vector3, goal: Vector3?)
	if not goal then arrows(false) return end
	arrows(true)
	local y = goal.Y + 1.2 * math.abs(math.sin(t * 3.4))
	local base = CFrame.new(goal.X, y, goal.Z) * CFrame.Angles(0, t * 2.2, 0)
	head[1].CFrame = base * CFrame.new(0, 3.4, 0)
	head[2].CFrame = base * CFrame.new(-0.85, 1.35, 0) * CFrame.Angles(0, 0, math.rad(45))
	head[3].CFrame = base * CFrame.new(0.85, 1.35, 0) * CFrame.Angles(0, 0, math.rad(-45))
	local to = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	local d = to.Magnitude
	local dir = if d > 0.1 then to.Unit else Vector3.zAxis
	for i, c in trail do -- moving chevrons on the ground
		local s = 4 + (i - 1) * 4.2 + (t * 7) % 4.2
		local on = s < d - 5
		local p = from + dir * s
		local g = if on then Pets.ground(p) else nil
		local cf = if g then CFrame.lookAt(Vector3.new(p.X, g + 0.25, p.Z), Vector3.new(p.X, g + 0.25, p.Z) + dir) else CFrame.new(0, -5000, 0)
		local fade = math.clamp(math.min(s - 4, 60 - s) / 8, 0, 1)
		for k, q in c do
			q.CFrame = cf * CFrame.new(if k == 1 then -0.55 else 0.55, 0, 0) * CFrame.Angles(0, if k == 1 then -0.75 else 0.75, 0)
			q.Transparency = 1 - 0.85 * fade
		end
	end
end
-- 2D hand next to a button
local hand: any = nil
function T.finger(t: number)
	local gui = T.gui
	local b = T.point
	if not b or not b.Parent or not gui then
		if hand then hand:Destroy(); hand = nil end
		return
	end
	if not hand then
		hand = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(90, 60), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 50, Parent = gui }, { Kit.icon("WheelArrow", { Name = "Pic", Size = UDim2.fromOffset(62, 73), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 90, ZIndex = 51 }) })
	end
	local k = (gui :: any).UIScale.Scale
	local p, s = b.AbsolutePosition, b.AbsoluteSize
	hand.Position = UDim2.fromOffset((p.X + s.X) / k + 6 + 12 * math.abs(math.sin(t * 5)), (p.Y + s.Y / 2) / k)
end

-- ---------- steps ----------
-- { text, goal(state) -> world point or nil, done(state) -> bool, button = hud button name }
T.Steps = {
	{ text = "Tap the coins to break them!", goal = "coins", done = function(s: any) return s.total > 0 end },
	{ text = "Collect 100 coins for your first egg", goal = "coins", done = function(s: any) return s.coins >= 100 or #s.pets > 0 end },
	{ text = "Go to the spinning egg and open it!", goal = "egg", done = function(s: any) return #s.pets > 0 end },
	{ text = "Turn on Auto Farm - your pets fight for you", goal = "auto", done = function(s: any) return s.settings.auto end },
	{ text = "Open one more egg to make the team stronger", goal = "egg", done = function(s: any) return #s.pets > 1 end },
	{ text = "Equip your best pets in the PETS menu", goal = "menu", done = function(_: any) return T.opened end },
	{ text = "Save 6.3K coins and open the gate to Pasta Beach!", goal = "gate", done = function(s: any) return s.unlocked["12"] == true end, soft = 14 },
}
T.opened = false
T.since = nil :: number?
return T
