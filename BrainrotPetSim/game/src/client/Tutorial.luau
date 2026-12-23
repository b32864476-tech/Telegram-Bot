--!strict
-- The way into the game and the first steps with arrows.
local Players, RunS = game:GetService("Players"), game:GetService("RunService")
local Shared = script.Parent.Parent.Shared
local Fx, World, Pets = require(script.Parent.Fx), require(script.Parent.World), require(script.Parent.Pets)
local Cam = require(script.Parent.Cam)
local Block = require(script.Parent.Block)
local Kit = require(script.Parent.ui.Kit)
local L, Places, Theme = require(Shared.Logic), require(Shared.Places), require(Shared.Theme)
local T = {}
T.gui = nil :: Frame?
T.step = 0
T.point = nil :: GuiObject? -- button the 2D arrow shows
local smooth = Fx.smooth

-- ---------- the name of the game, for the pictures of the page (tests/film) ----------
-- straight letters that drop in one after another
local WIDE: { [string]: number } = { B = 0.769, R = 0.74, A = 0.786, I = 0.339, N = 0.806, O = 0.846, T = 0.635, P = 0.737, E = 0.672, S = 0.647, M = 0.954, U = 0.786, L = 0.61, [" "] = 0.29 } -- real widths of the letters, so that they never touch
-- the name of the game in the blue and violet of the loading screen. BRAINROT: pictures with studs (gen/logo.py), PET SIMULATOR: text with a thick rim,
-- a deep side and a bright face. Every layer is a line of its own, so the rim of one letter never lies on the face of the next one
local INK, SIDE = Color3.fromRGB(16, 8, 46), Color3.fromRGB(66, 24, 176)
local function key(k: number, r: number, g: number, b: number): ColorSequenceKeypoint return ColorSequenceKeypoint.new(k, Color3.fromRGB(r, g, b)) end
local FACE = ColorSequence.new({ key(0, 255, 255, 255), key(0.4, 255, 255, 255), key(0.6, 206, 220, 255), key(0.8, 176, 150, 255), key(1, 176, 150, 255) }) -- a letter fills its box from 0.2 to 0.8
-- words: { text, size, y, pictures? }
function T.logo(parent: GuiObject, words: { { any } }): { any }
	local all = {}
	for row, w in words do
		local size, deep, pics = w[2], w[2] * 0.075, w[4]
		local list = {}
		for i = 1, #w[1] do list[i] = { all = {}, d = (row - 1) * 0.35 + i * 0.045 } end
		local layers: { any } = if pics then { { 0, "LogoB" }, { 0, "LogoF" } } else { { deep, INK, size * 0.1 }, { 0, INK, size * 0.1 }, { deep, SIDE, 0 }, { 0, Color3.new(1, 1, 1), 0 } }
		for z, q in layers do
			local line = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size * 1.15), Position = UDim2.fromOffset(0, w[3] + q[1]), ZIndex = 40 + row * 6 + z, Parent = parent }, { Kit.list(0, true, Enum.HorizontalAlignment.Center) })
			for i, x in list do
				local ch = string.sub(w[1], i, i)
				local wide = size * ((WIDE[ch] or 0.75) + if pics then 0.05 else 0.045)
				local box = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(wide, size * 1.15), LayoutOrder = i, Parent = line })
				if ch == " " then continue end
				local l: any
				if pics then -- the picture is 0.15 of the size larger than the letter on every side
					local move = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, -900 / (size * 1.15)), Parent = box })
					Kit.icon(q[2] .. i, { Size = UDim2.fromOffset(wide + 0.3 * size, 1.3 * size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = move })
					l = move
				else
					l = Kit.text(ch, size, { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, -900 / (size * 1.15)), TextColor3 = q[2], Outline = 0, Parent = box })
					if q[3] > 0 then Kit.stroke(q[3], INK, true).Parent = l end
					if z == 4 then Kit.new("UIGradient", { Rotation = 90, Color = FACE, Parent = l }) end
				end
				table.insert(x.all, l)
			end
		end
		for _, x in list do table.insert(all, x) end
	end
	return all
end
T.name = { { "BRAINROT", 126, 0, true }, { "PET SIMULATOR", 68, 142 } } :: { { any } }
-- moves one letter with all its layers
function T.move(x: any, time: number, y: number, style: Enum.EasingStyle, dir: Enum.EasingDirection?)
	for _, l in x.all do Fx.tween(l, time, { Position = UDim2.fromScale(0, y) }, style, dir) end
end
-- the way into the game, without a menu: the first look goes to the sky over the island, and as soon as the ground is there (ready) the camera glides down behind the player.
-- The world goes on growing meanwhile, the nearest things first.
-- film: begins right in the sky instead and ends behind the player (home); false: it could not be shown
-- still: no look at the sky and no glide: the first picture is the player himself, or the first frame of the film
function T.enter(sky: () -> boolean, ready: () -> boolean, film: ((home: CFrame) -> boolean)?, still: boolean?)
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer
	local spawn_ = nil :: CFrame?
	local function body(): CFrame?
		local c = me.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if r then spawn_ = r.CFrame + (if h then h.CameraOffset else Vector3.zero) end
		return spawn_
	end
	-- exactly the place where the camera of Roblox takes over
	local function home(): CFrame
		local r = body() :: CFrame
		local look = Vector3.new(r.LookVector.X, 0, r.LookVector.Z).Unit
		local focus = r.Position + Vector3.new(0, 1.5, 0)
		return CFrame.lookAt(focus - (look * math.cos(math.rad(15)) - Vector3.new(0, math.sin(math.rad(15)), 0)) * 12.5, focus)
	end
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	while not (body() and World.data) and os.clock() - t0 < 25 do RunS.RenderStepped:Wait() end
	if not body() then cam.CameraType = Enum.CameraType.Custom return end
	local function high(t: number): CFrame
		t = math.min(t, 25)
		local h = home()
		return CFrame.new(h.Position - Vector3.new(h.LookVector.X, 0, h.LookVector.Z).Unit * 16 + Vector3.new(0, 34 + t * 0.8, 0)) * h.Rotation * CFrame.Angles(math.rad(48 - 0.6 * t), 0, 0)
	end
	local boot = me.PlayerGui:FindFirstChild("Boot")
	local clear = false
	t0 = os.clock()
	while not (ready() and (sky() or os.clock() - t0 > 6)) do
		cam.CFrame = if still then home() else high(os.clock() - t0)
		if boot and not clear and not still and sky() then clear = true; T.melt(boot) end
		RunS.RenderStepped:Wait()
	end
	if boot and not clear then T.melt(boot) end
	if film and film(home()) then return end
	cam.CameraType = Enum.CameraType.Scriptable
	if still then cam.CFrame, cam.FieldOfView = home(), 70; Cam.back(nil, home()) return end
	local wait_ = os.clock() - t0
	Fx.run(2.1, function(k)
		local m = smooth(k)
		cam.CFrame = high(wait_ + k * 2.1 * (1 - k * 0.5)):Lerp(home(), m)
		cam.FieldOfView = 70
	end)
	Cam.back(nil, home())
end
function T.melt(boot: Instance)
	local back = boot:FindFirstChildOfClass("Frame") :: Frame
	Fx.tween(back, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	task.delay(0.6, function() boot:Destroy() end)
end

-- ---------- arrows ----------
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Guide", workspace
local Mesh = require(script.Parent.Mesh)
type Piece = { parts: { BasePart }, off: { CFrame }, size: { Vector3 } }
local arrow: Piece? = nil
local trail: { Piece } = {}
local state = "off"
local AWAY = CFrame.new(0, -5000, 0)
local function piece(name: string): Piece?
	local m = Mesh.get("Props", name)
	if not m then return nil end
	local out: Piece = { parts = Mesh.place(m, CFrame.identity, Vector3.one, folder), off = {}, size = {} }
	for i, p in out.parts do p.CastShadow = false; out.off[i], out.size[i] = p.CFrame, p.Size end
	return out
end
local function put(q: Piece, cf: CFrame, k: Vector3, clear: number?)
	for i, p in q.parts do
		p.CFrame, p.Size = cf * CFrame.new(q.off[i].Position * k), q.size[i] * k
		if clear then p.Transparency = clear end
	end
end
local function arrows(on: boolean): boolean
	if on and state == "off" then
		state = "load"
		task.spawn(function()
			local a = piece("GuideArrow")
			local l = {}
			for i = 1, 14 do l[i] = piece("GuideMark") :: Piece end
			if state ~= "load" then folder:ClearAllChildren() return end
			arrow, trail, state = a, l, "on"
		end)
	elseif not on and state ~= "off" then
		folder:ClearAllChildren()
		arrow, trail, state = nil, {}, "off"
	end
	return state == "on"
end
local shownAt = 0
local lastGoal: Vector3? = nil
-- a thick golden arrow hops over the goal and looks at the camera, marks run to it on the ground
function T.guide(t: number, from: Vector3, goal: Vector3?)
	if not arrows(goal ~= nil) or not goal then return end
	if not lastGoal or (lastGoal - goal).Magnitude > 3 then shownAt = t end
	lastGoal = goal
	local grow = math.clamp((t - shownAt) / 0.4, 0.05, 1)
	grow = 1 + 2.7 * (grow - 1) ^ 3 + 1.7 * (grow - 1) ^ 2
	local eye = workspace.CurrentCamera.CFrame.Position
	local far = math.clamp((eye - goal).Magnitude / 60, 0.85, 3.2) -- stays visible from far away
	local x = t * 1.5 % 1
	local hop = 4 * x * (1 - x) -- falls and springs up again; at the lowest point it is squeezed
	local soft = math.max(0, 1 - hop * 3.2)
	local w = Vector3.new(1 + 0.22 * soft, 1 - 0.26 * soft, 1 + 0.22 * soft) * far * grow
	local yaw = math.atan2(eye.X - goal.X, eye.Z - goal.Z) + 0.38 * math.sin(t * 2.4)
	if arrow then put(arrow, CFrame.new(goal + Vector3.new(0, 2.4 * hop * far, 0)) * CFrame.Angles(0, yaw, 0.05 * math.sin(t * 3.1)), w) end
	local to = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	local d = to.Magnitude
	local dir = if d > 0.1 then to.Unit else Vector3.zAxis
	for i, c in trail do -- marks run to the goal like a wave
		local s = 4 + (i - 1) * 4.6 + (t * 8) % 4.6
		local p = from + dir * s
		local g = if s < d - 6 then Pets.ground(p) else nil
		local k = math.clamp(math.min(s - 4, 64 - s) / 7, 0.02, 1)
		local up = math.max(0, math.sin(t * 6 - i * 0.75)) * 0.5
		put(c, if g then CFrame.lookAt(Vector3.new(p.X, g + 0.15 + up, p.Z), Vector3.new(p.X, g + 0.15 + up, p.Z) - dir) else AWAY, Vector3.new(k, 1, k))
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
	-- places are measured from below the top bar of Roblox, this layer begins at the very top of the screen
	local p, s = b.AbsolutePosition - (gui :: any).AbsolutePosition, b.AbsoluteSize
	hand.Position = UDim2.fromOffset((p.X + s.X) / k + 6 + 12 * math.abs(math.sin(t * 5)), (p.Y + s.Y / 2) / k)
end

-- ---------- steps ----------
-- { text, goal(state) -> world point or nil, done(state) -> bool, button = hud button name }
-- a new player sees the guide (client/Tour) right after joining. Then the first egg, the first enemy, the first upgrade, a run, the first present and the way to the second zone.
-- text may be a function of the state. tour: the guide is shown when this step is done
T.beat = false -- the first enemy is defeated, see On.Reward
T.Steps = {
	{ text = "Go to the spinning egg and open it!", goal = "egg", done = function(s: any) return #s.pets > 0 or (s.eggs or 0) > 0 end },
	{ text = "Tap an enemy: your pets fight and bring you coins!", goal = "foe", done = function(_: any) return T.beat end },
	{ text = "Open Rewards: daily present!", goal = "menu", soft = 45, done = function(s: any) return s.daily > 0 end },
	{ text = function(s: any) local c = L.upgradeCost("power", s.up.power or 0); return if s.coins >= c then "Go to UPGRADES and buy Pet Power!" else "Beat enemies: " .. L.fmt(s.coins) .. " / " .. L.fmt(c) .. " coins for Pet Power" end, goal = "power", done = function(s: any) return (s.up.power or 0) > 0 end },
	{ text = "Run on a treadmill: it gives coins and speed!", goal = "run", soft = 120, done = function(s: any) return s.speed > 0 end },
	{ text = function(s: any) local c = L.zonePrice(1, 2); return if s.coins >= c then "Go to the gate and unlock the new zone!" else "New zone: " .. L.fmt(s.coins) .. " / " .. L.fmt(c) .. " coins. Beat enemies, open eggs!" end, goal = "gate", done = function(s: any) return s.unlocked["12"] == true end },
} :: { any }
T.since = nil :: number?
return T
