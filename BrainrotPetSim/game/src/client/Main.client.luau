--!strict
-- Starts everything on the player's device and connects input, UI, pets, world and the server.
local Players, RS, RunS, UIS, Prox, StarterGui = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("ProximityPromptService"), game:GetService("StarterGui")
local me = Players.LocalPlayer
local Shared = script.Parent.Parent:WaitForChild("Shared")
local Config, L, Places, Theme = require(Shared.Config), require(Shared.Logic), require(Shared.Places), require(Shared.Theme)
local Data = require(RS:WaitForChild("Data"):WaitForChild("Data") :: ModuleScript) :: any
L.init(Data)
local C = script.Parent
local Mesh, Fx, World, Pets, Puppet, Hatch, Travel, Tutorial = require(C.Mesh), require(C.Fx), require(C.World), require(C.Pets), require(C.Puppet), require(C.Hatch), require(C.Travel), require(C.Tutorial)
local Foes = require(C.Parent.Shared.Foes)
local Meteor, Sky = require(C.Meteor), require(C.Sky)
local Cam, Tour = require(C.Cam), require(C.Tour)
local Fuse = require(C.Fuse)
local Roam, Plates, Block = require(C.Roam), require(C.Plates), require(C.Block)
local Treadmill, Veil = require(script.Parent.Treadmill), require(C.Veil)
require(C.Body)
-- the server builds R6 characters itself, so the camera is told whom to follow
local function follow(c: Model)
	local h = c:WaitForChild("Humanoid", 10)
	if h and workspace.CurrentCamera then workspace.CurrentCamera.CameraSubject = h :: Humanoid end
end
me.CharacterAdded:Connect(follow)
if me.Character then task.spawn(follow, me.Character) end
local Kit, Art = require(C.ui.Kit), require(C.Art)
local Net = RS:WaitForChild("Net")
local Act, Push, Target = Net:WaitForChild("Act") :: RemoteFunction, Net:WaitForChild("Push") :: RemoteEvent, Net:WaitForChild("Target") :: RemoteEvent
local px = UDim2.fromOffset

-- ---------- screens ----------
-- every picture lies in a frame which is made 1/k big and then scaled by k: it always covers the whole screen exactly
local function screen(name: string, order: number): (ScreenGui, any)
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder, g.ZIndexBehavior = name, false, true, order, Enum.ZIndexBehavior.Sibling
	local s = Instance.new("UIScale")
	local full = Instance.new("Frame")
	full.Name, full.BackgroundTransparency, full.Size = "Full", 1, UDim2.fromScale(1, 1)
	s.Parent, full.Parent = full, g
	-- outlines are measured in screen pixels, UIScale does not touch them: they follow the scale here
	full.DescendantAdded:Connect(function(x)
		if x:IsA("UIStroke") then
			local base = x:GetAttribute("Base") or x.Thickness
			x:SetAttribute("Base", base)
			x.Thickness = base * s.Scale
		end
	end)
	g.Parent = me:WaitForChild("PlayerGui")
	return g, full
end
local hudGui, hudFull = screen("Hud", 1)
Kit.touch = UIS.TouchEnabled and UIS.PreferredInput == Enum.PreferredInput.Touch
local _, winFull = screen("Windows", 2)
local topGui, topFull = screen("Top", 5)
topGui.ClipToDeviceSafeArea = false -- the bars of the films reach the real edge of a phone
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	local k = math.clamp(math.min(v.X / 1280, v.Y / 720), 0.36, 2)
	Art.scale = k
	-- a phone is small and close: everything is bigger there
	Kit.phone = Kit.touch and v.Y < 520
	local hq = if Kit.phone then 0.7 else 0.68
	Kit.low = if Kit.touch then (if Kit.phone then 136 else 215) / (k * hq) else 0 -- the stick and the jump button of Roblox are measured in dots
	for f, q in { [hudFull] = hq, [winFull] = if Kit.phone then 1 else 0.8, [topFull] = if Kit.phone then 0.96 else 0.8 } do
		f.UIScale.Scale, f.Size = k * q, UDim2.fromScale(1 / (k * q), 1 / (k * q))
		for _, x in f:GetDescendants() do
			if x:IsA("UIStroke") then x.Thickness = (x:GetAttribute("Base") or x.Thickness) * k * q end
		end
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
local Boss = require(script.Parent.Boss)
Hatch.gui, Travel.gui, Tutorial.gui, Boss.gui, Meteor.gui = topFull, topFull, topFull, topFull, topFull
Fuse.gui, Roam.gui, Tour.gui = topFull, topFull, topFull

-- loading picture; studs and icons can be drawn from the very first frame
task.spawn(Art.load)
Kit.drawIcon, Kit.drawStuds = Art.draw, Art.studs
Kit.drawScene = function(v: any)
	local c = Sky.lamp()
	if c then v.ImageContent = c end
end
task.spawn(Fx.preload)
task.spawn(function()
	require(script.Parent.Mesh).get("Props", "Cube1")
	Fx.paint = require(script.Parent.Mesh).cube
	require(script.Parent.Mesh).get("Props", "Cube2")
	for _, x in { "GustA", "GustB", "GustC" } do require(script.Parent.Mesh).get("Props", x) end
	for i, x in { "CubeCoin@ffd060", "CubeCoin@ffb42c", "CubeGem@50d6ff", "CubeGem@ff54be" } do
		local m = require(script.Parent.Mesh).get("Props", x)
		if m then Fx.looks[i] = m.items[1].part end
	end
	local star = require(script.Parent.Mesh).get("Props", "CubeStar@ffd628")
	Fx.star = star and star.items[1].part
end)
-- the chat stands above the four buttons and is open on a computer: the messages about bosses come there
task.spawn(function()
	pcall(function() (game:GetService("TextChatService"):WaitForChild("ChatWindowConfiguration", 20) :: any).HeightScale = 0.78 end)
	if UIS.KeyboardEnabled and not UIS.TouchEnabled then
		for _ = 1, 20 do
			if pcall(function() StarterGui:SetCore("ChatActive", true) end) then break end
			task.wait(0.5)
		end
	end
end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false); StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false); StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)

-- ---------- icons, buttons ----------
local Gain, Mob, Air, Water = require(C.Gain), require(C.Mob), require(C.Air), require(C.Water)
local Chest, Stars = require(C.Chest), require(C.Stars)
Gain.layer = topFull
local RIM = 0.075 -- thickness, as a part of half the height
Kit.drawPet = function(v: any, name: string)
	task.spawn(function()
		local folder = if string.sub(name, 1, 4) == "pet_" then "Pets" else "Eggs"
		local t0 = os.clock()
		local m = Mesh.get(folder, string.sub(name, 5))
		for _ = 1, 8 do -- a picture is never given up while its window stands
			if m or os.clock() - t0 > 0.5 and not v.Parent then break end
			task.wait(1)
			m = Mesh.get(folder, string.sub(name, 5))
		end
		local late = os.clock() - t0 > 0.5
		if not m then return end
		-- a model that is ready is drawn at once, before the picture gets its parent: that is fine, only a closed window is not
		if late and not v.Parent then return end
		local cam = Instance.new("Camera")
		cam.FieldOfView = 14
		local body = Mesh.place(m, CFrame.Angles(0, Mesh.Yaw[folder], 0), Vector3.one, v)
		-- eggs get a black outline like all pictures of the interface; pets do not
		local rim = if folder == "Eggs" then Mesh.rim(folder, string.sub(name, 5), (m.span or 3) * RIM) else nil
		if not v.Parent and late then return end
		-- every picture fills its square the same way
		local mid = m.view or m.center
		local away = (m.span or 1) * (if rim then 1.05 + RIM else 1.05) / math.tan(math.rad(7)) + (m.depth or 1)
		cam.CFrame = CFrame.lookAt(mid + CFrame.Angles(Mesh.Tilt, 0, 0) * Vector3.new(0, 0, -away), mid)
		cam.Parent = v
		v.CurrentCamera = cam
		if rim then -- behind the whole egg but of the same size for the camera: only a clean line around it is seen
			local p, eye = rim.part:Clone(), cam.CFrame.Position
			local k = 1 + 3 * ((m.depth or 1) + 1) / away
			local cf = CFrame.Angles(0, Mesh.Yaw[folder], 0) * CFrame.new(rim.offset)
			p.Size *= k
			p.CFrame = cf.Rotation + eye + (cf.Position - eye) * k
			p.Parent = v
		end
		if v.ImageColor3 ~= Color3.new(1, 1, 1) then for _, p in body do p.Color = Color3.fromRGB(16, 18, 28); (p :: any).Material = Enum.Material.SmoothPlastic end end
	end)
end
Kit.press = function(b: GuiButton)
	local s = Instance.new("UIScale")
	s.Parent = b
	b.MouseEnter:Connect(function() Fx.tween(s, 0.12, { Scale = 1.05 }); Fx.sound("hover") end)
	b.MouseLeave:Connect(function() Fx.tween(s, 0.16, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() Gain.press, Gain.pressAt = b.AbsolutePosition + b.AbsoluteSize / 2, os.clock(); Fx.tween(s, 0.07, { Scale = 0.95 }); Fx.sound(b:GetAttribute("Sound") or "click") end)
	b.MouseButton1Up:Connect(function() Fx.tween(s, 0.25, { Scale = 1.03 }, Enum.EasingStyle.Back) end)
end
local Shop = require(C.ui.Shop)
local Rail, Mut = require(C.ui.Rail), require(Shared.Mutations)
local Hud, Windows = require(C.ui.Hud), require(C.ui.Windows) :: { [string]: (any) -> any }

-- ---------- messages ----------
local toastList = Kit.new("Frame", { BackgroundTransparency = 1, Size = px(620, 240), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.21, 0), ZIndex = 30, Parent = topFull }, { Kit.list(8) })
local toastN = 0
local function note(text: string, good: boolean?, alone: boolean?) -- alone: takes the place of all earlier messages (3, 2, 1)
	toastN += 1
	if not alone then Fx.sound("pop", if good == false then 0.7 else 1, 0.8) end
	if alone then
		for _, c in toastList:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	end
	local size = Kit.fit(text, 27, 580)
	local wrap = Kit.new("Frame", { BackgroundTransparency = 1, Size = px(600, 54), LayoutOrder = toastN, ZIndex = 30, Parent = toastList })
	-- a glossy plate with studs like all buttons: green = good, red = not possible, blue = news
	local pill = Kit.block(if good == false then Theme.Red elseif good then Theme.Green else Theme.Blue, { Look = "plate", Studs = 23, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(math.clamp(#text * size * 0.62 + 46, 60, 600), 50), Radius = 13, Stroke = 4, ZIndex = 30, Parent = wrap })
	Kit.text(text, size, { Size = UDim2.fromScale(1, 1), ZIndex = 31, Parent = pill })
	local s = Kit.new("UIScale", { Scale = 0.2, Parent = pill })
	Fx.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(if alone then 0.5 else 2.4, function()
		if not wrap.Parent then return end -- pushed out by newer messages
		Fx.tween(s, 0.22, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.24)
		wrap:Destroy()
	end)
	for _, c in toastList:GetChildren() do
		if c:IsA("Frame") and c.LayoutOrder < toastN - 3 then c:Destroy() end
	end
end

-- a prize: card in the middle, the picture jumps, square confetti flies out of it
local prizeCard: any = nil
-- taken: the card waits until the player claims it, then this is called; the coins fly a moment later
-- button: the card waits as well, with this word on its button
local function reward(title: string, icon: string, msg: string, color: Color3, small: string?, taken: (() -> ())?, button: string?)
	if prizeCard then prizeCard.root:Destroy() end
	local r: any
	local function shut()
		if prizeCard ~= r then return end
		prizeCard = nil
		if taken then taken(); task.delay(0.45, Gain.release) else Gain.release() end
		Fx.tween(r.root, 0.2, { BackgroundTransparency = 1 })
		Fx.tween(r.scale, 0.2, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.22, function() r.root:Destroy() end)
	end
	r = require(C.ui.Reward).build(title, icon, msg, color, small, if taken then "CLAIM" else button)
	prizeCard = r
	r.scale = Kit.new("UIScale", { Scale = 0.1, Parent = r.card })
	r.root.Parent = topFull
	Kit.click(r.root, shut)
	if r.claim then Kit.press(r.claim); Kit.click(r.claim, shut) end
	Fx.sound("rare")
	Fx.tween(r.scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	local COL = { Theme.Yellow, Theme.Red, Theme.Blue, Theme.Green, Theme.Pink, Theme.Purple }
	for i = 1, 36 do
		local a, d, z = i / 36 * math.pi * 2 + math.random() * 0.3, 280 + math.random() * 330, math.random(14, 26)
		local bit = Kit.new("Frame", { BackgroundColor3 = COL[i % #COL + 1], Size = px(z, z), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = math.random(0, 90), ZIndex = 21, Parent = r.root }, { Kit.corner(4), Kit.stroke(3) })
		Fx.tween(bit, 0.7, { Position = UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d * 0.75), Rotation = math.random(-300, 300) }, Enum.EasingStyle.Quart)
		task.delay(0.6, function() if bit.Parent then Fx.tween(bit, 0.7, { Position = bit.Position + px(0, 260), Size = px(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end)
		task.delay(1.3, function() bit:Destroy() end) -- a frame of size zero still shows its outline as a black dot
	end
	task.spawn(function()
		while r.pic.Parent do
			r.pic.Rotation = math.sin(os.clock() * 3) * 7
			task.wait()
		end
	end)
	task.delay(if taken or button then 20 else 1.9, shut) -- nobody has to click
end

-- ---------- state ----------
local s: any = nil
local shift, joined = 0, os.clock()
local eventEnd, boards = 0, {} :: any
local function now(): number return os.time() + shift end
local ctx: any = { ui = {}, data = Data, boards = {} }
local hud: any = nil
local win: { name: string, root: any, scale: any, w: any }? = nil
local zone = 0
local locked = false -- cinematics on the screen
local hatching = false -- an egg is paid, its film begins in a moment
local act: (string, ...any) -> (boolean, any)

local function goal(): (string, number, string)
	local w = World.id
	local name = if zone <= 0 then Data.worlds[w].name else Data.worlds[w].zones[zone].name
	for z = 1, 4 do
		if not s.unlocked[w .. "" .. z] then
			local p = L.zonePrice(w, z)
			return string.upper(name), math.min(s.coins / p, 1), L.fmt(s.coins) .. " / " .. L.fmt(p) .. "   " .. Data.worlds[w].zones[z].name
		end
	end
	local nxt = Data.worlds[w + 1]
	if nxt and not s.unlocked[(w + 1) .. "1"] then
		return string.upper(name), math.min(s.coins / L.zonePrice(w + 1, 1), 1), L.fmt(s.coins) .. " / " .. L.fmt(L.zonePrice(w + 1, 1)) .. "   " .. nxt.name
	end
	local c = L.rebirthCost(s.rebirths)
	return string.upper(name), math.min(s.coins / c, 1), L.fmt(s.coins) .. " / " .. L.fmt(c) .. "   Rebirth"
end
local function refreshCtx()
	ctx.s, ctx.now, ctx.session, ctx.boards = s, now(), os.clock() - joined, boards
	ctx.zoneName, ctx.goal, ctx.goalText = goal()
	ctx.waiting = L.waiting(s, ctx.now, ctx.session)
	ctx.event, ctx.eventLeft = now() < eventEnd, L.clock(eventEnd - now())
end
-- films: the whole interface glides over the edge of the screen it is nearest to, and comes back when the film is over
local SIDE = { Menu = { -1, 0, 300 }, coins = { -1, 0, 520 }, gems = { -1, 0, 520 }, speed = { -1, 0, 520 }, Right = { 1, 0, 300 }, Goal = { 0, -1, 220 }, Event = { 0, -1, 260 }, Team = { 0, 1, 220 }, Run = { 0, 1, 420 } } :: { [string]: { number } }
local away, film = 0, 0
local TOAST = UDim2.new(0.5, 0, 0.21, 0)
local function slide()
	toastList.Position = TOAST - UDim2.fromScale(0, 0.55 * away)
	if not hud then return end
	for _, x in hud.root:GetChildren() do
		local d = x:IsA("GuiObject") and SIDE[x.Name]
		if d then
			local g = x :: GuiObject
			if not g:GetAttribute("Home") then g:SetAttribute("Home", g.Position) end
			g.Position = (g:GetAttribute("Home") :: UDim2) + px(d[1] * d[3] * away, d[2] * d[3] * away)
		end
	end
end
local function cinema(on: boolean, now_: boolean?)
	film += 1
	local mine, from = film, away
	Roam.film(on)
	if Kit.touch then pcall(function() (game:GetService("GuiService") :: any).TouchControlsEnabled = not on end) end -- no stick over a film
	if not on then hudGui.Enabled = true end
	if now_ then
		away = if on then 1 else 0
		slide()
		hudGui.Enabled = not on
		return
	end
	task.spawn(function()
		Fx.run(if on then 0.5 else 0.7, function(k)
			if film ~= mine then return end
			away = from + ((if on then 1 else 0) - from) * (if on then k * k * (3 - 2 * k) else 1 - (1 - k) ^ 4)
			slide()
		end)
		if film == mine and on then hudGui.Enabled = false end
	end)
end
local shown = { coins = 0, gems = 0, speed = 0 } :: { [string]: number }
local teamKey, boostKey = "", ""
local before: { [string]: number }? = nil -- presents that were waiting a moment ago
local NEWS = { Quests = "Quest done! Your prize is in Rewards", Goals = "Goal reached! Your prize is in Rewards", Index = "Pet index: a new prize is waiting!", Fusion = "Your new pet is ready! Claim it in the Fusion Lab" } :: { [string]: string }
local function refreshHud()
	if not s or World.id == 0 then return end
	refreshCtx()
	if not hud then
		hud = Hud.build(ctx)
		hud.card = function(uid: string): any -- the card of a pet in the open window
			local c = win and win.w.cards and win.w.cards[uid]
			return c and c.b
		end
		Gain.hud = hud
		hud.root.Parent = hudFull
		slide()
	end
	Fuse.sign(L.fuseLeft(s, now()))
	hud.zone.Text = ctx.zoneName
	local bar = hud.goal
	Kit.fill(bar, ctx.goal, 0.35)
	bar.Label.Text = ctx.goalText
	hud.event.Visible = ctx.event
	hud.event.Label.Text = "BRAINROT HOUR   2x COINS   " .. ctx.eventLeft
	local k = {}
	for _, p in L.team(s) do table.insert(k, p.uid .. p.tier) end
	local tk = table.concat(k) .. L.slots(s) .. tostring(s.settings.speed)
	if tk ~= teamKey and not Kit.down then teamKey = tk; Hud.team(hud, ctx) end
	local bk = ""
	for id, t in s.boosts do if t > now() then bk ..= id .. t end end
	if bk ~= boostKey or bk ~= "" then boostKey = bk; Hud.boosts(hud, ctx) end
	for _, g in { "Pets", "Rewards" } do Hud.badge(hud, g, Rail.count(g, ctx.waiting), Fx.tween) end
	if not locked then -- after a film
		if before and not (win and Rail.of(win.name) == "Rewards") then -- there the numbers on the tabs are enough
			for k, words in NEWS do if ctx.waiting[k] > before[k] then note(words, true); Fx.sound("reveal", 1.2) end end
		end
		before = ctx.waiting
	end
	for z, g in World.gates do
		local open = s.unlocked[World.id .. "" .. z] == true
		g.wall.Transparency = if open then 1 else 0.35
		World.border(z, open)
		g.cost.Text = if open then "OPEN" else "CLOSED" -- the price stands in the window that E opens
	end
end
local function count(dt: number) -- numbers roll up instead of jumping
	if not hud or not s then return end
	for _, k in { "coins", "gems", "speed" } do
		if Gain.held(k) and s[k] > shown[k] then continue end
		local v = shown[k] + (s[k] - shown[k]) * (1 - math.exp(-dt * 9))
		if math.abs(v - s[k]) < math.max(1, s[k] * 1e-4) then v = s[k] end
		if v ~= shown[k] or hud[k].Text == "" then shown[k] = v; hud[k].Text = L.fmt(v) end
	end
end

-- ---------- windows ----------
local dim = Kit.new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = winFull })
local function close()
	local w = win
	if not w then return end
	win = nil
	ctx.ui.auto = false
	Fx.sound("close")
	Fx.tween(dim, 0.2, { BackgroundTransparency = 1 })
	if w.name == "Starter" then -- it rides away the way it came
		Fx.sound("whoosh", 1.2)
		Fx.tween(w.root, 0.45, { Position = UDim2.new(0.5, 0, 1.75, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.46, function()
			w.root:Destroy()
			if not win then dim.Visible = false end
		end)
		return
	end
	Fx.tween(w.scale, 0.18, { Scale = 0.6 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.17, function()
		w.root:Destroy()
		if not win then dim.Visible = false end
	end)
end
-- a window that is built again: the pictures of its pets need some frames to appear, so long the old one stays above it. No blink.
-- Then the cards that have another place now glide there, the one that was put on or taken off above all others
local cover: any = nil
local function renew(old: any, new: any, w: any)
	if cover then old:Destroy() else cover = old; old.ZIndex = 3; old.Interactable = false end
	local mine = {}
	if w.cards and w.old then
		for uid, c in w.cards do
			local o = w.old[uid]
			if not o or o.pos == c.at then continue end
			c.b.Position, c.b.ZIndex = o.pos, if o.eq ~= c.eq then 9 else 4
			table.insert(mine, c)
		end
	end
	task.spawn(function()
		local t0, empty = os.clock(), true
		while empty and os.clock() - t0 < 0.7 do -- a model that is still on its way
			RunS.RenderStepped:Wait()
			empty = false
			for _, v in new:GetDescendants() do if v:IsA("ViewportFrame") and not v.CurrentCamera then empty = true break end end
		end
		for _ = 1, 4 do RunS.RenderStepped:Wait() end
		if cover and (not win or win.root == new) then cover:Destroy(); cover = nil end
		for _, c in mine do if c.b.Parent then Fx.tween(c.b, 0.42, { Position = c.at }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut) end end
		task.wait(0.45)
		for _, c in mine do if c.b.Parent then c.b.ZIndex = 1 end end
	end)
end
local build: (string, boolean) -> ()
function build(name: string, animate: boolean)
	if hatching and name == "Egg" and not animate then return end -- the pets of the window would blink and the new one would be seen before the film
	if name == "Starter" and not animate then -- nothing on it changes, except that it is bought
		if s.passes.Starter then close() end
		return
	end
	if not animate and Kit.down and win and win.name == name then -- never exchange a button under the finger (another page comes at once)
		Kit.later = function() if win and win.name == name then build(name, false) end end
		return
	end
	refreshCtx()
	local keep: { [string]: Vector2 } = {}
	local old: any, cards: any = nil, nil
	if win then
		for i, d in win.root:GetDescendants() do
			if d:IsA("ScrollingFrame") then keep[tostring(#d:GetFullName())] = d.CanvasPosition end
		end
		if win.w.cards and win.name == name then
			cards = {}
			for uid, c in win.w.cards do cards[uid] = { pos = c.b.Position, eq = c.eq } end
		end
		if animate then win.root:Destroy() else old = win.root end
	end
	local w = Windows[name](ctx)
	Rail.add(w, name, ctx, function(page) ctx.open(page) end)
	-- on a phone a window fills the height of the screen
	local size = if Kit.phone then math.clamp((workspace.CurrentCamera.ViewportSize.Y - 22) / winFull.UIScale.Scale / (w.root.Size.Y.Offset + 24), 0.9, 1.2) else 1
	if Kit.phone then w.root.Position = UDim2.new(0.5, 0, 0.5, 9) end
	local scale = Kit.new("UIScale", { Scale = if animate then 0.55 * size else size, Parent = w.root })
	w.root.Parent = winFull
	Kit.click(w.close, close)
	win = { name = name, root = w.root, scale = scale, w = w }
	w.root.ZIndex = 2;
	(w :: any).old = cards
	if old then renew(old, w.root, w) end
	for _, d in w.root:GetDescendants() do
		if d:IsA("ScrollingFrame") and keep[tostring(#d:GetFullName())] then d.CanvasPosition = keep[tostring(#d:GetFullName())] end
	end
	dim.Visible = true
	if name == "Starter" then -- up from below with a spring, then the things pop up one after another
		local rest = w.root.Position
		scale.Scale = size
		w.root.Position = UDim2.new(0.5, 0, 1.75, 0)
		for _, p in (w :: any).pops do p.Scale = 0 end
		Fx.sound("whoosh")
		Fx.tween(dim, 0.35, { BackgroundTransparency = 0.55 })
		Fx.tween(w.root, 0.65, { Position = rest }, Enum.EasingStyle.Back)
		for i, p in (w :: any).pops do
			task.delay(0.36 + i * 0.11, function()
				if not p.Parent then return end
				Fx.sound("open", 1 + i * 0.08, 0.5)
				Fx.tween(p, 0.42, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
		end
	elseif animate then
		Fx.sound("open")
		Fx.tween(dim, 0.25, { BackgroundTransparency = 0.55 })
		Fx.tween(scale, 0.32, { Scale = size }, Enum.EasingStyle.Back)
	end
end
-- the page of the shop glides to a section; a finger or the mouse wheel stops it
local glide = 0
local function jump(section: string)
	glide += 1
	local mine = glide
	task.spawn(function()
		local w = win and win.w
		if not w or not w.scroll or not w.sections[section] then return end
		local from, last = w.scroll.CanvasPosition.Y, w.scroll.CanvasPosition.Y
		-- the page is measured in dots of the screen, the plan of the shop in units of the interface
		local dots = w.scroll.AbsoluteCanvasSize.Y / math.max(w.scroll.CanvasSize.Y.Offset, 1)
		local goal_ = math.clamp(w.sections[section] * dots, 0, math.max(w.scroll.AbsoluteCanvasSize.Y - w.scroll.AbsoluteWindowSize.Y, 0))
		local far = math.abs(goal_ - from) / math.max(dots, 0.1)
		Fx.run(math.clamp(0.35 + far / 3200, 0.4, 0.8), function(k)
			local a = win and win.w -- the page may be built again on the way
			if glide ~= mine or not a or not a.scroll or not a.sections then return end
			if k > 0.05 and math.abs(a.scroll.CanvasPosition.Y - last) > 6 then glide += 1 return end
			local e = k * k * k * (k * (k * 6 - 15) + 10)
			last = from + (goal_ - from) * e
			a.scroll.CanvasPosition = Vector2.new(0, last)
		end)
	end)
end
ctx.jump = jump
local function open(name: string, section: string?)
	if locked or not s or not Windows[name] then return end
	if name == "Teleport" then ctx.ui.world = World.id end
	-- pages of one group change without the jump of a new window
	local fresh = win == nil or (win.name ~= name and (Rail.of(name) == nil or Rail.of(win.name) ~= Rail.of(name)))
	build(name, fresh)
	-- first the window is there, then its page moves
	if section then task.delay(if fresh then 0.34 else 0, jump, section) end
end
local offered = 0
Kit.click(dim, function() if os.clock() - offered > 1.2 then close() end end) -- someone who is just tapping an enemy does not close the starter pack at once
ctx.open = open
-- the four buttons of the screen. Rewards opens where a present waits
ctx.menu = function(name: string)
	if locked or not s then return end
	refreshCtx()
	open(if name == "Pets" then "Inventory" elseif name == "Rewards" then Rail.first(name, ctx.waiting) else name)
end
ctx.redraw = function() if win then build(win.name, false) end end

-- ---------- trips ----------
local function character(): (Model?, BasePart?, Humanoid?)
	local c = me.Character
	return c, c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChildOfClass("Humanoid")
end
local fxFolder: { Instance } = {}
local FXSET = {
	Leaves = { Pic = "petal", Color = Color3.fromRGB(90, 200, 70), Rate = 5, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(1, -1.2, 0), Size = 0.55, up = 14, wide = 26 },
	Petals = { Pic = "petal", Color = Color3.fromRGB(255, 150, 210), Rate = 5, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(1, -1, 0), Size = 0.5, up = 14, wide = 26 },
	Sparkle = { Pic = "glint", Color = Color3.fromRGB(255, 240, 150), Rate = 6, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0, 2), Size = 0.8, up = 3, wide = 12 },
	Fireflies = { Pic = "glint", Color = Color3.fromRGB(210, 255, 110), Rate = 4, Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(1, 3), Size = 0.5, up = 4, wide = 22 },
	Embers = { Pic = "ember", Color = Color3.fromRGB(255, 120, 30), Rate = 10, Lifetime = NumberRange.new(2, 5), Speed = NumberRange.new(3, 8), Acceleration = Vector3.new(0, 3, 0), Size = 0.55, up = 1, wide = 22 },
	Steam = { Pic = "soft", Color = Color3.fromRGB(235, 240, 255), Rate = 5, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(3, 6), Size = 4, up = 1, wide = 4, smoke = true },
	Mist = { Pic = "soft", Color = Color3.fromRGB(225, 240, 255), Rate = 3, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(1, 3), Size = 9, up = 1, wide = 16, smoke = true },
	Splash = { Pic = "drop", Color = Color3.fromRGB(215, 240, 255), Rate = 16, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(6, 13), Acceleration = Vector3.new(0, -20, 0), Size = 2, up = 0, wide = 10, smoke = true },
	Foam = { Pic = "cloud", Color = Color3.fromRGB(255, 255, 255), Rate = 4, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1, 2), Size = 2.4, up = 0, wide = 9, smoke = true },
	CaveGlow = { Pic = "star", Color = Color3.fromRGB(120, 255, 230), Rate = 6, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(0.5, 2), Size = 0.7, up = 3, wide = 26 },
	Confetti = { Pic = "stud", Color = Color3.fromRGB(255, 90, 170), Rate = 5, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, -2, 0), Size = 0.5, up = 16, wide = 24 },
} :: { [string]: any }
local function ambience()
	for _, i in fxFolder do i:Destroy() end
	fxFolder = {}
	local O = Places.Offset[World.id]
	for _, f in World.data.fx do
		local d = FXSET[f[1]]
		if d then
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.new(d.wide, 0.5, d.wide)
			p.Position = O + Vector3.new(f[2], f[3] + d.up, f[4])
			Fx.emitter(p, { Color = ColorSequence.new(d.Color), Rate = d.Rate * (if Fx.low then 0.3 else 1), Lifetime = d.Lifetime, Speed = d.Speed, Acceleration = d.Acceleration or Vector3.zero, Size = Fx.puff(d.Size), Pic = d.Pic, LightEmission = if d.smoke then 0.1 else 0.8, Transparency = NumberSequence.new(if d.smoke then 0.6 else 0), SpreadAngle = Vector2.new(40, 40), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) })
			p.Parent = World.folder
			table.insert(fxFolder, p)
		end
	end
end
local bossHere: (any) -> ()
local late = false -- a boss has landed while this world was still being built: the chat tells it as soon as the player is there
local herds: { [string]: boolean } = {} -- which zone is on its way
Mesh.fetch = function(name: string): string?
	local h = Foes.Home[name]
	local key = h[1] .. "." .. h[2]
	while herds[key] do task.wait(0.05) end
	if Mesh.sent(name) then return end
	herds[key] = true
	local fine, ok, _, pack = pcall(function() return Act:InvokeServer("Herd", h[1], h[2]) end)
	if fine and ok then for n, text in pack do Mesh.store(n, text) end end
	herds[key] = nil
	return nil
end
local function enter(w: number, soon: number?): boolean -- builds a world and waits until its centre is ready
	World.id, late = 0, false
	Pets.clearStands()
	Stars.clear()
	local ok, _, dead = Act:InvokeServer("World")
	local ready = false
	task.spawn(function()
		World.build(w, if ok then dead else nil, function()
			ready = true
			task.spawn(Stars.fill, Data) -- the stands of the spawn are taken before the player lands
		end, soon)
		if World.id == w then
			refreshHud() -- which gates are open
			ambience()
			Air.set(w)
			Water.set(w)
			Pets.fill(Data)
			refreshHud()
			bossHere(w)
		end
	end)
	while not ready do task.wait() end
	return true
end
local FEET = 3 * Config.BodyScale -- from the middle of the player down to the ground
local function landing(w: number, z: number): CFrame
	local d = World.data
	local O = Places.Offset[w]
	if z == 0 or not d.zones[z] then return CFrame.lookAt(Places.spawn(d, w) + Vector3.new(0, FEET - 3, 0), O + Vector3.new(0, d.spawn[2] + FEET - 3, 0)) end
	local p, e = d.zones[z], d.eggs[z]
	-- in front of the pedestals of the egg, never on them: a clear place some steps away from every one
	local at, egg = O + Vector3.new(p[1], p[2], p[3]), O + Vector3.new(e[2], p[2], e[4])
	local out = (at - egg).Unit
	local solid = RaycastParams.new()
	solid.FilterDescendantsInstances, solid.FilterType = { World.folder }, Enum.RaycastFilterType.Include
	local function clear(q: Vector3): boolean
		for _, x in d.show do if (O + Vector3.new(x[3], q.Y - O.Y, x[5]) - q).Magnitude < 15 then return false end end
		for k = 0, 21, 7 do if Block.inside(q + (q - egg).Unit * k - Vector3.new(0, 2, 0), 3.5, 8 + k * 0.5) then return false end end -- and room for the camera behind him
		for _, side in { -0.25, 0, 0.25 } do
			local from, dir = q + Vector3.new(0, 4, 0), (CFrame.Angles(0, side, 0):VectorToWorldSpace((q - egg).Unit) + Vector3.new(0, 0.35, 0)).Unit
			if Block.sight(from, dir, 18) < 17 or workspace:Raycast(from, dir * 18, solid) then return false end
		end
		return true
	end
	at = egg + out * 47
	for n = 0, 32 do
		local turn = (n % 11 + 1) // 2 * (if n % 2 == 0 then 1 else -1) * 0.3
		local q = egg + CFrame.Angles(0, turn, 0):VectorToWorldSpace(out) * (47 + n // 11 * 7)
		if clear(q) then at = q; break end
	end
	local g = Pets.ground(at + Vector3.new(0, 4, 0))
	at = Vector3.new(at.X, (g or at.Y - 3) + FEET, at.Z)
	return CFrame.lookAt(at, Vector3.new(O.X + e[2], at.Y, O.Z + e[4]))
end
local function travel(w: number, z: number)
	if locked then return end
	close()
	Target:FireServer(nil)
	Pets.target = nil
	if w == World.id then -- same world: a great leap over the island
		local ok, msg = Act:InvokeServer("Travel", w, z)
		if not ok then note(msg or "Not now", false) return end
		locked = true
		cinema(true)
		local fine, err = pcall(Travel.hop, landing(w, z), z, Color3.fromHex(Data.worlds[w].zones[math.max(z, 1)].color))
		if not fine then
			warn(err)
			Travel.reset()
			Cam.back()
			local _, root = character()
			if root then root.Anchored = false end
		end
		cinema(false)
		locked = false
		return
	end
	if not s.unlocked[w .. "1"] then note("Unlock it first", false) return end
	locked = true
	cinema(true)
	Travel.show = function() Pets.hidden = false end -- the pets come running while the player stands up
	local old = World.id
	local fine, good = pcall(Travel.play, old, w, function()
		Pets.hidden = true
		local ok = Act:InvokeServer("Travel", w, z)
		if not ok then w = old end
		enter(w)
		return landing(w, 0) -- another world: always in the middle of its spawn
	end)
	if not fine then
		warn(good)
		Travel.reset()
		Cam.back()
		local _, root = character()
		if root then root.Anchored = false end
	elseif not good then
		note("The trip was cancelled", false)
	end
	Pets.hidden = false
	refreshHud()
	cinema(false)
	locked = false
	zone = -1
	refreshHud()
end

-- ---------- actions ----------
local spinning = false
act = function(name: string, ...: any): (boolean, any)
	if name == "Travel" then
		local w, z = ...
		travel(w, z)
		return true
	end
	if name == "Hatch" and (locked or hatching or Hatch.busy) then return false end
	if name == "FuseClaim" then
		if locked or Hatch.busy then return false end
		if L.fuseLeft(s, now()) == 0 and #s.pets < L.storage(s) then close() end -- at once: an open window would show the new pet before the film
	end
	if name == "Mill" then -- the treadmill he stands at is rebuilt before his eyes
		local _, root = character()
		if locked or not root then return false end
		local x: any, near = nil, math.huge
		for _, q in World.toys do
			local d = if q.kind == "Treadmill" then (q.cf.Position - root.Position).Magnitude else math.huge
			if d < near then x, near = q, d end
		end
		if not x then return false end
		local ran = Treadmill.running()
		Treadmill.film = x -- the new level must not appear before the film
		local ok, msg, lvl = Act:InvokeServer("Mill")
		if not ok then
			Treadmill.film = nil
			note(msg or "Not now", false); Fx.sound("error")
			return false
		end
		locked = true
		close()
		cinema(true)
		local fine, err = pcall(Treadmill.upgrade, x, lvl, function()
			local box = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(900, 190), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), ZIndex = 41, Parent = topFull })
			local pop = Kit.new("UIScale", { Scale = 0, Parent = box })
			Kit.text("LEVEL " .. lvl .. "!", 104, { FontFace = Theme.Round, Size = UDim2.new(1, 0, 0, 120), TextColor3 = x.color(lvl, "main"), Outline = 8, ZIndex = 42, Parent = box })
			Kit.text("More coins and speed for every run", 30, { FontFace = Theme.Round, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 122), Outline = 4, ZIndex = 42, Parent = box })
			Fx.tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(2, function()
				Fx.tween(pop, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
				task.wait(0.35)
				box:Destroy()
			end)
		end)
		if not fine then warn(err); Treadmill.film = nil end
		Cam.back()
		cinema(false)
		locked = false
		if ran then Treadmill.again() end
		refreshHud()
		return true
	end
	if name == "Spin" and spinning then return false end
	local args = { ... }
	if name == "Spin" then Gain.quiet = true end
	if name == "Hatch" then hatching = true end
	local ok, msg, extra = Act:InvokeServer(name, ...)
	if name == "Hatch" then hatching = false end
	if name == "Spin" and not ok then Gain.release() end
	if name == "Code" and ok then ctx.ui.code = nil end
	if name == "Hatch" then
		if ok then
			local auto = ctx.ui.auto
			Veil.auto = auto == true
			close()
			ctx.ui.auto = auto
			locked = true
			cinema(true)
			local fine, err = pcall(Hatch.play, args[1], extra, (if s.settings.skip then 0.45 else 1) * (if s.passes.Fast then 0.5 else 1))
			if not fine then
				warn(err)
				Hatch.busy = false
				Cam.back()
			end
			cinema(false)
			locked = false
			Pets.celebrate()
			if auto then task.delay(0.25, function() act("Hatch", args[1], args[2]) end) else open("Egg") end
		else
			ctx.ui.auto = false
			note(msg or "Not now", false)
			Fx.sound("error")
			ctx.redraw()
		end
		return ok, extra
	end
	if name == "FuseClaim" and ok then
		locked = true
		close()
		cinema(true)
		Fuse.play(extra)
		cinema(false)
		locked = false
		Pets.celebrate()
		note(L.pet(extra.id).name .. " joined your pets!", true)
		return ok, extra
	end
	if name == "Spin" and ok then
		spinning = true
		local disc = win and win.root:FindFirstChild("Disc", true)
		if disc then
			local a = ctx.ui.wheel or 0
			local stop = math.floor(a / 360) * 360 + 360 * 6 - (extra - 1) * 45
			local lastTick = 0
			Fx.run(4.2, function(k)
				local v = a + (stop - a) * (1 - (1 - k) ^ 4)
				if disc.Parent then disc.Rotation = v end
				local q = math.floor(v / 45)
				if q ~= lastTick then lastTick = q; Fx.sound("tick", 1, 0.8) end
			end)
			ctx.ui.wheel = stop % 360
		end
		spinning = false
		reward("YOU WON!", Config.Wheel[extra].icon, msg, Theme.Wheel[extra])
		ctx.redraw()
		return ok, extra
	end
	local gift = name == "Gift" or name == "Daily" or name == "Quest" or name == "Goal" or name == "Book"
	if ok and gift then
		Gain.pressAt = os.clock() -- the coins fly out of the button that was pressed
		Fx.sound("reveal")
		if name == "Daily" and extra.pet then -- the seventh day
			local d = L.pet(extra.pet)
			reward("NEW PET!", "pet_" .. Mut.key(extra.pet, extra.mut), d.name, Theme.Rarity[d.rarity])
		elseif name == "Book" then note("+" .. math.floor(Config.Book.coins * 100 + 0.5) .. "% coins forever!", true) end
	elseif msg then note(msg, ok) end
	if ok then
		if name == "Rebirth" then
			local _, root = character()
			if root then
				Fx.burst(root.Position, Theme.Pink, 90, 45, 2.4)
				Fx.chips(root.Position, Theme.Yellow, 24, 50, 0.8)
				Fx.shake(0.8)
			end
			Fx.sound("rare")
		elseif name == "Fuse" then
			ctx.ui.fuse = nil
			Fuse.start()
		elseif name == "Unlock" then
			Fx.sound("rare")
		elseif not gift and name ~= "Setting" and name ~= "Equip" and name ~= "Lock" then
			Fx.sound("buy")
		end
		if name == "Unlock" then
			local w, z = args[1], args[2]
			if w ~= World.id then travel(w, 0) elseif World.gates[z] then
				local g = World.gates[z]
				Fx.burst(g.cf.Position + Vector3.new(0, 9, 0), Color3.fromHex(L.zone(w, z).color), 90, 40, 2.6)
				Fx.chips(g.cf.Position + Vector3.new(0, 9, 0), Color3.fromHex(L.zone(w, z).color), 26, 55, 1)
			end
		end
	else
		Fx.sound("error")
	end
	ctx.redraw()
	refreshHud()
	return ok, extra
end
ctx.act = act

-- ---------- fighting ----------
local function setTarget(b: any)
	if Pets.target == b then return end
	if b and (me:GetAttribute("Pets") or "") == "" then return end -- without pets there is nobody to fight
	if b and Pets.spar then return end
	Pets.target, Pets.begun = b, false
	Target:FireServer(nil)
end
-- the damage starts when the first pet has run up and struck
Mob.foe = Pets.foe
Mob.struck, Roam.ground = Roam.struck, Pets.ground
Roam.mine = function() return Pets.target end
Roam.free = function() return not locked and World.progress == 1 and not Treadmill.running() and not Hatch.busy end
Roam.bite = function(i: number) task.spawn(function() Act:InvokeServer("Bite", i) end) end
World.opened = function(z: number): boolean return s ~= nil and s.unlocked[World.id .. "" .. z] == true end
Pets.onStrike = function(b: any) if b == Pets.target then Target:FireServer(b.i) end end
local function nearest(range: number, foe: boolean?): any
	local _, root = character()
	if not root or not s then return nil end
	local best, bd = nil, range
	for _, b in World.breaks do
		if b.alive and (b.parts or not b.foe) and (not foe or b.foe and not b.boss) and s.unlocked[World.id .. "" .. b.zone] then
			local d = (b.cf.Position - root.Position).Magnitude
			if d < bd then best, bd = b, d end
		end
	end
	return best
end
local function tap(at: Vector2)
	if locked or not s then return end
	local ray = workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y)
	local best, score = nil, 1
	for _, b in World.breaks do
		if b.alive then
			local c = b.cf.Position + Vector3.new(0, 2.5 * b.s, 0)
			local along = (c - ray.Origin):Dot(ray.Direction)
			if along > 0 and along < 260 then
				local off = (ray.Origin + ray.Direction * along - c).Magnitude / (4.6 * b.s + along * 0.02)
				if off < score then best, score = b, off end
			end
		end
	end
	if not best or (me:GetAttribute("Pets") or "") == "" then return end
	local _, root = character()
	if root and (root.Position - best.cf.Position).Magnitude > Config.HitRange then note("Come closer") return end
	setTarget(best)
end
local press = {} :: { go: (() -> ())? }
UIS.InputBegan:Connect(function(i, used)
	if used then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		local p = UIS:GetMouseLocation()
		tap(p)
	elseif i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonX then
		setTarget(nearest(Config.HitRange))
	elseif i.KeyCode == Enum.KeyCode.E then -- only while the button is on the screen
		if press.go then press.go() end
	elseif i.KeyCode == Enum.KeyCode.ButtonB and win then -- gamepad: back. Windows open only by the buttons on the screen
		close()
	end
end)
UIS.TouchTapInWorld:Connect(function(p, used) if not used then tap(p) end end)

-- health bar above the current target
local hpGui = Instance.new("BillboardGui")
hpGui.Size, hpGui.StudsOffsetWorldSpace, hpGui.AlwaysOnTop, hpGui.LightInfluence, hpGui.Enabled = UDim2.fromScale(9, 1.5), Vector3.new(0, 0, 0), false, 0, false
hpGui.Size = UDim2.fromScale(9, 2.9)
local FOE = { Coins = "Coin Pile", Crate = "Wooden Crate", Chest = "Treasure Chest", ChestSecret = "Secret Chest" } :: { [string]: string }
local hpName = Kit.new("TextLabel", { BackgroundTransparency = 1, FontFace = Theme.Face, TextScaled = true, Text = "", TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 0.42), Parent = hpGui }, { Kit.stroke(3, nil, true) })
pcall(function() hpName.UIStroke.StrokeSizingMode = (Enum :: any).StrokeSizingMode.ScaledSize; hpName.UIStroke.Thickness = 0.1 end)
local hpAt = Instance.new("Attachment")
hpAt.Parent = workspace.Terrain
hpGui.Adornee, hpGui.Parent = hpAt, me:WaitForChild("PlayerGui")
local hpBack = Kit.new("Frame", { BackgroundColor3 = Color3.fromRGB(36, 14, 58), Size = UDim2.fromScale(0.94, 0.42), Position = UDim2.fromScale(0.03, 0.5), Parent = hpGui }, { Kit.new("UICorner", { CornerRadius = UDim.new(0.34, 0) }), Kit.stroke(3) })
pcall(function() hpBack.UIStroke.StrokeSizingMode = (Enum :: any).StrokeSizingMode.ScaledSize; hpBack.UIStroke.Thickness = 0.14 end)
local hpTrack = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.96, 0.72), Position = UDim2.fromScale(0.02, 0.14), Parent = hpBack })
local hpFill = Kit.new("Frame", { BackgroundColor3 = Theme.Green, Size = UDim2.fromScale(1, 1), Parent = hpTrack }, {
	Kit.new("UICorner", { CornerRadius = UDim.new(0.34, 0) }),
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)) }),
	Kit.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.5, Size = UDim2.fromScale(0.94, 0.2), Position = UDim2.fromScale(0.03, 0.14) }, { Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
})

local function shakeBreak(b: any)
	if not b.parts or b.busy then return end
	b.busy = true
	local parts, home = b.parts, {}
	for i, p in parts do home[i] = p.CFrame end
	task.spawn(function()
		Fx.run(0.2, function(k)
			if b.parts ~= parts then return end
			local a = math.sin(k * 18) * 0.09 * (1 - k)
			for i, p in parts do p.CFrame = b.cf * CFrame.Angles(a, 0, a * 0.7) * b.cf:ToObjectSpace(home[i]) end
		end)
		b.busy = false
	end)
end
local CHIP = { Coins = Color3.fromRGB(255, 200, 40), Crate = Color3.fromRGB(170, 110, 50), Chest = Color3.fromRGB(150, 60, 30), ChestSecret = Color3.fromRGB(150, 70, 255) } :: { [string]: Color3 }
local On: { [string]: (...any) -> () } = {}
Push.OnClientEvent:Connect(function(name: string, ...: any)
	if On[name] then On[name](...) end
end)
function On.State(st: any, t: number, session: number)
	local first = s == nil
	if s then Gain.change("coins", st.coins - s.coins); Gain.change("gems", st.gems - s.gems); Gain.change("speed", st.speed - s.speed) end
	if s and s.settings.speed ~= st.settings.speed then
		note(if st.settings.speed then "Speed boost is ON" else "Speed boost is OFF: you walk normally", st.settings.speed)
		Fx.sound(if st.settings.speed then "whoosh" else "close", 1.3, 0.6)
	end
	s = st
	shift, joined = t - os.time(), os.clock() - session
	Fx.sfx, Fx.music, Fx.volume, Pets.others = s.settings.sfx, s.settings.music, s.settings.musicVol, s.settings.others
	if Fx.low ~= s.settings.fast then Fx.low = s.settings.fast; game:GetService("Lighting").GlobalShadows = not Fx.low; Fx.mood(World.id > 0 and World.id or 1, 0.2) end
	Fx.refreshMusic()
	if first then shown.coins, shown.gems, shown.speed = s.coins, s.gems, s.speed end
	if hud then
		local on = s.settings.auto
		if hud.autoOn ~= on then hud.autoOn = on; hud.repaint(on) end
		for _, d in hud.auto:GetDescendants() do if d:IsA("TextLabel") then d.Text = if on then "Auto: On" else "Auto Farm" end end
	end
	refreshHud()
	if win and not spinning and not locked and win.name ~= "Settings" then build(win.name, false) end
end
Travel.tell = function(stage: string, z: number?) task.spawn(function() Act:InvokeServer("Trip", stage, z) end) end
function On.Trip(p: Player, stage: string, w: number, z: number?)
	if p == me or not p.Character or World.id ~= w then return end
	if stage == "hop" then Travel.seen(p.Character, landing(w, z or 0), Color3.fromHex(Data.worlds[w].zones[math.max(z or 1, 1)].color)) else Travel.watch(p.Character, stage, w) end
end
function On.Money(c: number, g: number, total: number, stats: any, quests: any)
	if s then
		local moved = false
		for i, q in quests.n do if s.quests.n[i] ~= q then moved = true end end
		s.stats, s.quests = stats, quests
		Gain.change("coins", c - s.coins)
		Gain.change("gems", g - s.gems)
		s.coins, s.gems, s.total = c, g, total
		refreshHud()
		if moved and win and win.name == "Quests" and not locked then build("Quests", false) end
	end
end
function On.Hit(i: number, hp: number, dmg: number, crit: boolean, who: Player, top: string?)
	local b = World.breaks[i]
	if not b then return end
	b.hp = hp
	if top then b.top1 = top end
	if who ~= me then Pets.enemy[who] = { i = i, t = os.clock() } end
	local cam = workspace.CurrentCamera.CFrame.Position
	if (b.cf.Position - cam).Magnitude > 160 then return end
	if b.foe then Mob.hit(b, crit) else shakeBreak(b) end
	local chip = if b.foe then Color3.fromHex(b.foe.chip) else CHIP[b.kind] or Color3.new(1, 1, 1)
	if who == me then
		Fx.number(b.cf.Position + Vector3.new(0, 6 * b.s, 0), L.fmt(dmg) .. (if crit then "!" else ""), if crit then Color3.fromRGB(255, 90, 60) else Color3.new(1, 1, 1), if crit then 1.2 else 0.8)
		Fx.chips(b.cf.Position + Vector3.new(0, 3 * b.s, 0), chip, if crit then 5 else 2, 22, 0.45)
	end
end
function On.Break(i: number)
	local b = World.breaks[i]
	if not b then return end
	local far = (b.cf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
	if b.boss then
		b.alive = false
		local film_ = b.prize ~= nil and not locked and far < 260
		task.spawn(function()
			if film_ then locked = true; cinema(true) end
			local ok, err = pcall(Boss.death, b, film_, b.prize)
			if not ok then
				warn(err)
				if film_ then Cam.back() end
			end
			if film_ then
				cinema(false)
				locked = false
				Pets.celebrate()
			end
			if b.prize and b.prize.pet then note("New pet: " .. L.pet(b.prize.pet).name .. "!", true) end
			b.prize, Pets.keep = nil, false
		end)
		World.breakable(i, false)
		if Pets.target == b then Pets.target = nil end
		return
	end
	if far < 200 then
		local pig = b.foe ~= nil
		local chip = if b.foe then Color3.fromHex(b.foe.chip) else CHIP[b.kind] or Color3.new(1, 1, 1)
		local quiet = b.foe and b.foe.die ~= "burst" and b.foe.die ~= "splat"
		local up = if pig then 9 * b.s else 3 * b.s
		local mine = Pets.target == b
		if (b.kind == "Chest" or b.kind == "ChestSecret") and b.parts then
			local parts, rare = b.parts, b.kind == "ChestSecret"
			b.parts = nil -- the world does not own it any more
			for _, p in parts do p.Parent = workspace.CurrentCamera end
			local color = if rare then Color3.fromRGB(214, 120, 255) else Color3.fromRGB(255, 214, 80)
			task.spawn(Chest.open, parts, b.items, b.cf, b.s, color, false, math.clamp(1.2 - far / 170, 0.05, 1), function()
				Chest.fountain(b.cf.Position + Vector3.new(0, 5 * b.s, 0), b.cf.Position.Y, if rare then 30 else 20, if rare then 10 else 3, b.s)
				if mine then Fx.shake(0.3) end
			end)
		end
		local end_ = if pig then Mob.burst else Mob.pop
		end_(b, function()
			if quiet then -- it has its own sounds and pieces
				if mine then Fx.shake(0.25) end
				return
			end
			Fx.chips(b.cf.Position + Vector3.new(0, up, 0), chip, 10, 34, 0.8)
			Fx.sound(if pig then "boom" else "smash", if pig then 1.5 else 0.9 + math.random() * 0.2, math.clamp(1.2 - far / 170, 0.05, 1) * (if pig then 0.8 else 1))
			if pig then Fx.sound("smash", 1, math.clamp(1.2 - far / 170, 0.05, 1)) end
			Fx.burst(b.cf.Position + Vector3.new(0, up, 0), chip, 16, 22, 1.4)
			if mine and pig then Fx.shake(0.35) end
		end)
	end
	World.breakable(i, false)
	if Pets.target == b then Pets.target = nil; Pets.celebrate() end
end
function On.Back(i: number, mut: string?)
	local b = World.breaks[i]
	if b then b.mut = mut end
	World.breakable(i, true)
end
On.Hunt, On.Health, On.Fell = Roam.hunt, Roam.health, Roam.fell
Boss.now = now
local Acts = require(C.BossActs)
local PetPower = require(C.PetPower)
Acts.free = function() return not locked and World.progress == 1 end
Acts.report = function(full: boolean) task.spawn(function() Act:InvokeServer("Stun", full) end) end
function On.BossAct(i: number, kind: string, who: Player?, seed: number)
	local b = World.breaks[i]
	if b and b.boss and not b.prize then Acts.play(b, kind, who, seed) end
end
function On.Stunned(p: Player, full: boolean) if p ~= me then Acts.stun(p, full) end end
-- the message in the chat: who has landed, in which world and zone. The server tells it only to the players of that world
local function herald(b: any, z: number)
	task.spawn(function()
		local list = game:GetService("TextChatService"):WaitForChild("TextChannels", 20)
		local channel = list and (list:FindFirstChild("RBXSystem") or list:WaitForChild("RBXGeneral", 20)) :: TextChannel?
		if not channel then return end
		local world = Data.worlds[World.id]
		local function clean(s: string): string return (string.gsub(string.gsub(s, "&", "&amp;"), "<", "&lt;")) end
		local function ink(s: string, hex: string, size: number): string
			return string.format('<font family="%s" weight="800" size="%d" color="%s">%s</font>', Theme.Face.Family, size, hex, clean(s))
		end
		local own = "#" .. Color3.fromHex(b.foe.light):Lerp(Color3.new(1, 1, 1), 0.2):ToHex()
		channel:DisplaySystemMessage(ink("BOSS  ", "#ff5a4d", 18) .. ink(string.upper(b.foe.title), own, 18) .. ink("  HAS LANDED!", "#ffffff", 18)
			.. "\n" .. ink("World: ", "#c9d0e0", 15) .. ink(world.name, "#ffe14a", 15) .. ink("   Zone: ", "#c9d0e0", 15) .. ink(world.zones[z].name, "#7dff8a", 15))
	end)
end
local function boss(i: number, z: number, spot: number, till: number, hp: number, quick: boolean)
	local b = World.boss(i, z, spot, till, hp, quick)
	Boss.arrive(b, quick)
	if not quick or late then herald(b, z) end
	late = false
	if not quick then
		note(b.foe.title .. " has landed in " .. Data.worlds[World.id].zones[z].name .. "!", nil)
		note("Beat the boss for a chance at its rare pet", true)
	end
end
-- the boss may have come before the player, or while the world was still being built
bossHere = function(w: number)
	local ok, _, list = Act:InvokeServer("World")
	local q = ok and list and list.boss
	if q and World.id == w and World.progress == 1 then boss(q[1], q[2], q[3], q[4], q[5], true) end
end
function On.Boss(i: number, z: number, spot: number, till: number, hp: number)
	if World.progress == 1 then boss(i, z, spot, till, hp, false) else late = true end
end
function On.BossGone(i: number)
	local b = World.breaks[i]
	if not b or not b.alive then return end
	b.alive = false
	Boss.gone(b)
	World.breakable(i, false)
	if Pets.target == b then setTarget(nil) end
	note(b.foe.title .. " got bored and left", false)
end
-- a rare pet of somebody starts its special attack against the boss; the damage follows as a usual Hit
function On.Special(i: number, who: Player, key: string, rarity: string)
	local b = World.breaks[i]
	if not b or not b.boss or not b.alive or locked then return end
	for _, x in Pets.team(who) do
		if x.key == key and not x.power then
			task.spawn(PetPower.play, x, b, rarity, who == me)
			return
		end
	end
end
function On.Gone(i: number) -- it is already broken on the server: the pets do not beat an empty place
	local b = World.breaks[i]
	if not b or b.boss then return end
	World.breakable(i, false)
	if Pets.target == b then Pets.target = nil end
end
function On.Reward(i: number, coins: number, gems: number, pet: string?, fresh: boolean?, mut: string?, size: string?)
	local b = World.breaks[i]
	if not b then return end
	if b.foe then Tutorial.beat = true end
	-- the coins wait until the thing really bursts
	if b.boss then b.prize = { pet = pet, new = fresh == true, mut = mut, size = size }; Pets.keep = pet ~= nil end
	local delay = if b.boss then Boss.BOOM elseif b.foe then 0.62 elseif b.kind == "Chest" or b.kind == "ChestSecret" then Chest.LID else 0.2
	Gain.rewarded(delay + 0.95)
	task.wait(delay)
	local at = b.cf.Position + Vector3.new(0, if b.foe then 9 * b.s else 5, 0)
	Fx.number(at + Vector3.new(0, 3, 0), "+" .. L.fmt(coins), Color3.fromRGB(255, 218, 84), 1.35)
	if gems > 0 then Fx.number(at + Vector3.new(0, 6, 0), "+" .. gems .. " gems", Color3.fromRGB(128, 220, 255), 1.2) end
	-- coins jump out in the world, then fly over the screen into the balance
	for k = 1, if Fx.low then 2 else 6 do
		local gem = gems > 0 and k == 1
		local p = Fx.loot(gem, 1.8, k * 3)
		local out = at + Vector3.new(math.random() * 12 - 6, 0, math.random() * 12 - 6)
		task.spawn(function()
			Fx.run(0.38, function(q) p.CFrame = CFrame.new(at:Lerp(out, q) + Vector3.new(0, 5 * q * (1 - q) * 4 - 2 * q, 0)) * CFrame.Angles(0, q * 9, q * 5) end)
			task.wait(0.05 * k)
			local from = Gain.at(p.Position)
			p:Destroy()
			Gain.pour(if gem then "gems" else "coins", from, 1)
		end)
	end
end
function On.Locked(w: number, z: number) note("Unlock " .. L.zone(w, z).name .. " first", false); setTarget(nil) end
function On.Event(t: number) eventEnd = t; note("BRAINROT HOUR! 2x coins for a minute", true); Fx.sound("rare"); refreshHud() end
function On.Bought(key: string) -- Robux: only after Roblox has confirmed it
	for _, list in { Config.Passes, Config.Products } :: { any } do
		for _, p in list do
			if p.key == key then
				Gain.quiet = true
				reward("THANK YOU!", p.icon, p.name .. " is yours!", Theme.Purple)
			end
		end
	end
end
function On.Note(t: string, good: boolean) note(t, good) end
local function drawBoards()
	for id, g in World.boards do
		g:ClearAllChildren()
		for i = 1, 6 do
			local r = (boards[id] or {})[i]
			local y = (i - 1) / 6
			Kit.new("TextLabel", { BackgroundTransparency = 1, Font = Theme.Font, TextScaled = true, Text = "#" .. i .. "  " .. (if r then r.name else "Nobody yet"), TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromScale(0.64, 0.1), Position = UDim2.fromScale(0.05, y + 0.035), Parent = g }, { Kit.stroke(2, nil, true) })
			if r then Kit.new("TextLabel", { BackgroundTransparency = 1, Font = Theme.Font, TextScaled = true, Text = L.fmt(r.value), TextColor3 = Color3.fromRGB(255, 226, 60), TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(0.26, 0.1), Position = UDim2.fromScale(0.69, y + 0.035), Parent = g }, { Kit.stroke(2, nil, true) }) end
		end
	end
end
function On.Boards(b: any) boards = b; drawBoards(); Stars.show(b) end

-- ---------- places you can walk up to ----------
local PLACES = { { "Shop", "Shop", 25 }, { "EggShop", "Fusion", 25 }, { "UpgradeShop", "Upgrades", 25 }, { "Altar", "Rebirth", 20 }, { "Wheel", "Wheel", 20 }, { "Portal", "Teleport", 15 }, { "Chest", "", 11 } }
local spots: { any } = {}
local function findSpots()
	spots = {}
	local d, O = World.data, Places.Offset[World.id]
	for _, p in d.props do
		local kind = d.kinds[p[1]]
		for _, q in PLACES do
			if q[1] == kind then
				local cf = CFrame.new(O + Vector3.new(p[2], p[3], p[4])) * CFrame.Angles(0, math.rad(p[5]), 0)
				table.insert(spots, { kind = kind, win = q[2], at = if kind == "Chest" then cf.Position else (cf * CFrame.new(0, 0, if kind == "Portal" then 0 else 12)).Position, r = q[3], cf = cf })
			end
		end
	end
	for _, e in d.eggs do table.insert(spots, { kind = "Egg", win = "Egg", at = O + Vector3.new(e[2], e[3] - 11, e[4]), r = 23, egg = Data.eggs[(World.id - 1) * 4 + e[1]].id }) end
end
local inside: any = nil
-- nothing opens by itself: near a shop, an egg or a portal a button appears
local GO: { [string]: { any } } = {
	Shop = { "Open Shop", "Cart", Theme.Red }, Fusion = { "Fusion Lab", "PotionDamage", Theme.Teal }, Upgrades = { "Upgrades", "Bolt", Theme.Blue }, Rebirth = { "Rebirth", "Rebirth", Theme.Pink },
	Wheel = { "Spin the Wheel", "Wheel", Theme.Purple }, Teleport = { "Travel", "Globe", Theme.Blue }, Egg = { "Open Eggs", "Gift", Theme.Green }, [""] = { "Open Chest", "Chest", Theme.Yellow },
}
GO.Zone = { "Unlock Zone", "Lock", Theme.Yellow }
GO.Mill = { "Upgrade", "Boot", Theme.Blue }
-- behind a treadmill: its next level
local function millAt(p: Vector3): any
	for _, x in World.toys do
		if x.kind ~= "Treadmill" then continue end
		local r = x.cf:PointToObjectSpace(p)
		if math.abs(r.X) < 9 and r.Z > 8 and r.Z < 21 and math.abs(r.Y) < 8 then
			x.spot = x.spot or { kind = "Mill", win = "Mill" }
			return x.spot
		end
	end
	return nil
end
-- the closed zone the player stands next to: E opens the window where the way in can be bought
local closed: { [number]: any } = {}
for z = 1, 4 do closed[z] = { kind = "Zone", win = "Zone", zone = z } end
local function closedZone(p: Vector3): any
	if not s or World.id == 0 or not World.data or Treadmill.running() then return nil end
	local best, near = nil, 16
	for z = 1, 4 do
		if not s.unlocked[World.id .. "" .. z] then
			local d = Places.toZone(World.data, z, p - Places.Offset[World.id])
			if d < near then best, near = closed[z], d end
		end
	end
	return best
end
local goButton: any = nil
local goPress: (() -> ())? = nil
local offer: (any) -> ()
offer = function(at: any)
	if goButton then goButton:Destroy() end
	goButton, goPress = nil, nil
	if not at then return end
	local q = GO[at.win]
	local function go()
		if locked or inside ~= at then return end
		if at.kind == "Chest" then
			offer(nil)
			if act("Daily") then
				local x = World.chest
				if x then
					task.spawn(Chest.open, x.parts, x.items, x.cf, x.s, Color3.fromRGB(255, 214, 80), true, 1, function()
						Chest.fountain(x.cf.Position + Vector3.new(0, 5 * x.s, 0), x.cf.Position.Y, 34, 8, x.s)
						Fx.burst(at.at + Vector3.new(0, 6, 0), Theme.Yellow, 40, 30, 1.6)
						Fx.shake(0.3)
					end)
				end
			end
			return
		end
		if at.egg then ctx.ui.egg, ctx.ui.odds = at.egg, nil end
		if at.zone then ctx.ui.gate = { World.id, at.zone } end
		open(at.win)
	end
	goPress = go
	goButton = Kit.button(q[1], q[3], { Name = "Go", Size = px(330, 82), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -248), TextSize = 32, Icon = q[2], ZIndex = 8, Parent = hudFull }, go)
	if UIS.KeyboardEnabled and not Kit.touch then -- the key that does the same
		local key = Kit.block(Color3.fromRGB(240, 240, 250), { Name = "Key", Look = "plate", Size = px(50, 50), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0), Radius = 10, Stroke = 4, ZIndex = 9, Parent = goButton })
		Kit.text("E", 32, { Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = key })
	end
	local sc = goButton:FindFirstChildOfClass("UIScale")
	if sc then
		sc.Scale = 0.3
		Fx.tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end
press.go = function()
	if goButton and goPress and win == nil and not locked then
		Gain.press, Gain.pressAt = goButton.AbsolutePosition + goButton.AbsoluteSize / 2, os.clock()
		Fx.sound("click")
		goPress()
	end
end
local function walkUp(p: Vector3)
	if goButton then goButton.Visible = win == nil and not locked end
	local at = nil
	for _, q in spots do
		if (Vector3.new(q.at.X, p.Y, q.at.Z) - p).Magnitude < q.r and math.abs(q.at.Y - p.Y) < 16 then at = q break end
	end
	if Treadmill.running() then at = nil else at = at or closedZone(p) or millAt(p) end
	if at == inside then return end
	local old = inside
	inside = at
	if old and win and win.name == old.win and not locked then close() end
	if at and at.kind == "Chest" and s and not L.dailyReady(s, now()) then
		offer(nil)
		note("Next daily present in " .. L.clock(L.tomorrow(now())))
	else
		offer(at)
	end
end

-- ---------- toys ----------
local toyWait: { [any]: number } = {}
local flying = false
local function toy(kind: string, i: number)
	task.spawn(function()
		local ok, msg = Act:InvokeServer("Toy", kind, i)
		if ok and msg then note(msg, true); Fx.sound("coin") end
	end)
end
local function cannon(x: any, root: BasePart)
	flying, locked = true, true
	cinema(true)
	root.Anchored = true
	local cam = workspace.CurrentCamera
	local mouth = x.cf * CFrame.new(0, 11 * x.sc.Y, 10 * x.sc.Z)
	local a = root.CFrame
	Fx.sound("whoosh", 1.5)
	Fx.run(0.45, function(k) root.CFrame = a:Lerp(mouth, Fx.smooth(k)) + Vector3.new(0, 6 * k * (1 - k) * 4, 0) end)
	for i = 3, 1, -1 do note(tostring(i), nil, true); Fx.sound("tick", 0.6, 1.5); task.wait(0.4) end
	Fx.sound("cannon")
	Fx.shake(1)
	Fx.burst(mouth.Position, Color3.fromRGB(255, 170, 60), 60, 45, 3)
	-- lands on the ground in front of the cannon, never in the sea
	local goal, dir = nil, x.cf.LookVector * -1
	for d = 190, 40, -10 do
		local p = mouth.Position + dir * d
		local g = Pets.ground(Vector3.new(p.X, x.cf.Position.Y + 40, p.Z)) or Pets.ground(Vector3.new(p.X, x.cf.Position.Y + 16, p.Z)) or Pets.ground(Vector3.new(p.X, x.cf.Position.Y, p.Z))
		if g and g > World.data.seaY + 2 then goal = Vector3.new(p.X, g + FEET + 0.2, p.Z) break end
	end
	local to = goal or a.Position
	Fx.run(1.7, function(k)
		local p = mouth.Position:Lerp(to, k) + Vector3.new(0, 55 * k * (1 - k) * 4 * 0.6, 0)
		root.CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(-k * 12.56, 0, 0)
	end)
	root.CFrame = CFrame.lookAt(to, to + dir)
	root.Anchored = false
	Fx.burst(to - Vector3.new(0, FEET, 0), Color3.fromRGB(230, 230, 230), 30, 24, 3, true)
	Fx.sound("boom", 1.7, 0.6)
	Fx.shake(0.6)
	Cam.back()
	flying, locked = false, false
	toy("Cannon", x.i)
end
local function squash(x: any)
	for _, p in x.parts do
		local size, cf = p.Size, p.CFrame
		if x.rest == nil then x.rest = {} end
		x.rest[p] = x.rest[p] or { size, cf }
		local r = x.rest[p]
		p.Size, p.CFrame = r[1] * Vector3.new(1.08, 0.7, 1.08), r[2] - Vector3.new(0, r[1].Y * 0.15, 0)
		Fx.tween(p, 0.7, { Size = r[1], CFrame = r[2] }, Enum.EasingStyle.Elastic)
	end
end
local mills = {}
local function toys(dt: number, t: number, root: BasePart, hum: Humanoid)
	if flying or locked then Treadmill.stop(root) return end
	table.clear(mills)
	for _, x in World.toys do if x.kind == "Treadmill" then table.insert(mills, x) end end
	Treadmill.step(dt, t, mills, root, hum, hud and hud.root, function(x) toy(x.kind, x.i) end, s)
	local p = root.Position - Vector3.new(0, FEET - 3, 0)
	for _, x in World.toys do
		local rel = x.cf:PointToObjectSpace(p)
		local flat = Vector3.new(rel.X, 0, rel.Z).Magnitude
		if x.kind == "Trampoline" then
			if flat < 6.6 * x.sc.X and rel.Y < 6.6 * x.sc.Y + 1.2 and rel.Y > 0 and root.AssemblyLinearVelocity.Y < 2 and t > (toyWait[x] or 0) then
				toyWait[x] = t + 0.25
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 118, root.AssemblyLinearVelocity.Z)
				squash(x)
				Fx.sound("jump", 0.8 + math.random() * 0.3, 1.2)
				Fx.burst(x.cf.Position + Vector3.new(0, 4, 0), Theme.Pink, 14, 18, 1.2)
				toy(x.kind, x.i)
			end
		elseif x.kind == "JumpPad" then
			if flat < 5 * x.sc.X and math.abs(rel.Y - 3.5) < 3 and t > (toyWait[x] or 0) then
				toyWait[x] = t + 1
				root.AssemblyLinearVelocity = x.cf:VectorToWorldSpace(Vector3.new(0, 135, 45))
				squash(x)
				Fx.sound("whoosh", 1.6)
				Fx.burst(x.cf.Position, Theme.Green, 30, 30, 1.6)
				toy(x.kind, x.i)
			end
		elseif x.kind == "Cannon" then
			if flat < 7.5 and math.abs(rel.Y) < 9 and t > (toyWait[x] or 0) then
				toyWait[x] = t + 8
				task.spawn(function()
					local fine, err = pcall(cannon, x, root)
					if not fine then warn(err) end
					root.Anchored = false -- whatever happens, the player can move again
					Cam.back()
					flying, locked = false, false
					cinema(false)
				end)
				return
			end
		elseif x.kind == "Hoop" then
			if rel.Magnitude < 6 * x.sc.X and t > (toyWait[x] or 0) then
				toyWait[x] = t + 5
				Fx.burst(x.cf.Position, Theme.Yellow, 50, 34, 1.8)
				Fx.sound("reveal", 1.3)
				toy(x.kind, x.i)
			end
		elseif x.kind == "Cave" then
			if flat < 16 and rel.Y > -8 and rel.Y < 14 and t > (toyWait[x] or 0) then
				toyWait[x] = t + 60
				note("You found a secret cave!", true)
				toy(x.kind, x.i)
			end
		end
	end
	for i, c in World.data.pens do
		local at = Places.Offset[World.id] + Vector3.new(c[1], c[2], c[3])
		local spar: any = Pets.spar
		local flat = (Vector3.new(at.X, p.Y, at.Z) - p).Magnitude
		if spar and spar.ring == i then -- the training goes on while the player stays in the arena
			spar.t = (spar.t or 0) + dt
			if flat > 30 then
				Pets.trainEnd(i, false)
				toyWait[i] = t + 4
				note("You left the arena", false)
			elseif spar.t > 6 then
				Pets.trainEnd(i, true)
				toyWait[i] = t + 60
				Fx.sound("reveal", 1.1)
				toy("Pen", i)
			end
		elseif flat < 20 and math.abs(p.Y - at.Y) < 16 and t > (toyWait[i] or 0) and not Pets.target then
			if Pets.train(i) then
				note("Training with the champion! Stay in the ring", true)
				Fx.sound("open", 0.7)
			else
				toyWait[i] = t + 6
				note("Bring a pet to train here", false)
			end
		end
	end
	if p.Y - Places.Offset[World.id].Y > 86 and hum.FloorMaterial ~= Enum.Material.Air and t > (toyWait.peak or 0) then
		toyWait.peak = t + 90
		note("You reached the peak!", true)
		toy("Peak", 1)
	end
end

-- ---------- safety: sea, void, closed zones ----------
local safe: CFrame? = nil
local tossed, wading, ripple, leap = false, false, 0, 0
local function guard(t: number, root: BasePart, hum: Humanoid)
	if locked or World.id == 0 or World.progress < 0.4 then return end
	local O = Places.Offset[World.id]
	local rel = root.Position - O
	local z = Places.zone(World.data, rel)
	if z ~= zone then
		zone = z
		Fx.zoneMusic(World.id, z)
		refreshHud()
	end
	Fx.near = if Treadmill.running() then 1 else math.clamp((Places.border(rel) - 12) / 45, 0, 1) -- the treadmills stand close to a border, but the runner hears his music
	if z > 0 and not s.unlocked[World.id .. "" .. z] then
		if safe then
			root.CFrame = safe
			root.AssemblyLinearVelocity = Vector3.zero
		end
		return -- nothing is bought by walking into the border: see closedZone
	end
	if tossed then return end
	local kind = World.data.sea
	local feet = root.Position.Y - FEET
	local drop = World.river.drop
	local wet = kind ~= "lava" and World.sea ~= nil and feet < World.sea - 0.4 and feet > World.sea - World.WADE - 1
	if wet ~= wading then
		wading = wet
		Fx.sound("splash", if wet then 1 else 1.3, if wet then 1 else 0.6)
		local at = Vector3.new(root.Position.X, World.sea or 0, root.Position.Z)
		Fx.burst(at + Vector3.new(0, 1, 0), drop, if wet then 34 else 14, 24, 2, "drop")
		if wet then Mob.ring(at + Vector3.new(0, 0.25, 0), drop, 20) end
	end
	local onSea = wet
	if onSea and World.sea then
		local go = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
		if wet and go.Magnitude > 0.1 and t > ripple then
			ripple = t + 0.34 -- every step splashes a little
			Fx.sound("splash", 1.5 + 0.2 * math.random(), 0.16)
			Fx.burst(Vector3.new(root.Position.X, World.sea + 0.3, root.Position.Z), drop, 5, 9, 1, "drop")
			Mob.ring(Vector3.new(root.Position.X, World.sea + 0.25, root.Position.Z), drop, 9)
		end
		-- the shore is high: whoever walks against it jumps out by himself
		if go.Magnitude > 0.1 and t > leap then
			local ahead = Pets.ground(root.Position + go.Unit * 5 + Vector3.new(0, 6, 0))
			if ahead and ahead > feet + 2.5 then
				leap = t + 0.9
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
				root.AssemblyLinearVelocity = go.Unit * 22 + Vector3.new(0, math.clamp(math.sqrt(2 * workspace.Gravity * (ahead - feet + 3.5)), 45, 95), 0)
				Fx.sound("jump")
			end
		end
	end
	local deep = if kind == "void" or kind == "cloud" then 45 elseif kind == "lava" then 1 else 12
	if rel.Y < World.data.seaY - 0.5 - deep then
		-- lava, the void and the clouds throw the player back in a high arc
		tossed = true
		local lava = kind == "lava"
		Fx.sound(if lava then "splash" else "whoosh")
		Fx.burst(root.Position + Vector3.new(0, 2, 0), if lava then Color3.fromRGB(255, 120, 20) else Color3.fromRGB(200, 235, 255), 40, 30, 2.4)
		local from, to = root.CFrame, safe or landing(World.id, 0)
		local w = World.id
		root.Anchored = true
		task.spawn(function()
			local high = 16 + math.max(0, to.Position.Y - from.Position.Y) * 0.25
			Fx.run(math.clamp((to.Position - from.Position).Magnitude / 70, 0.7, 1.3), function(k)
				if World.id ~= w then return end
				local e = k * k * (3 - 2 * k)
				local p = from.Position:Lerp(to.Position, e)
				root.CFrame = CFrame.new(p.X, from.Position.Y + (to.Position.Y - from.Position.Y) * math.min(1, e * 1.6) + high * 4 * k * (1 - k), p.Z) * from.Rotation:Lerp(to.Rotation, e)
			end)
			root.Anchored = false
			root.AssemblyLinearVelocity = Vector3.zero
			if lava then Fx.burst(root.Position - Vector3.new(0, FEET, 0), Color3.fromRGB(120, 110, 110), 14, 10, 2.6, true) end
			tossed = false
		end)
		return
	end
	if hum.FloorMaterial ~= Enum.Material.Air and not onSea and Pets.ground(root.Position) then safe = root.CFrame end
end

-- ---------- tutorial ----------
local tutBox: any = nil
local tutStep = 0
-- the flight over the island, see client/Tour
local function tour()
	if locked or Tour.on or World.id == 0 or World.progress < 1 then return end
	locked = true
	close()
	cinema(true)
	Tutorial.guide(0, Vector3.zero, nil)
	local ok, err = pcall(Tour.play, s)
	if not ok then warn(err) end
	cinema(false)
	locked = false
end
ctx.tour = function() task.spawn(tour) end
Tour.data = Data
Treadmill.buy = function() task.spawn(act, "Mill") end
local function spotOf(name: string): Vector3?
	for _, q in spots do if q.win == name then return q.at end end
	return nil
end
local function nearFoe(): Vector3?
	local b = if Pets.target and Pets.target.foe then Pets.target else nearest(1000, true)
	return if b then b.cf.Position + Vector3.new(0, (if b.foe then 12 else 8.5) * b.s + (if b == Pets.target then 3.5 else 0), 0) else nil
end
-- which button the player has to press now: ui/Spot makes everything else dark and lets two arrows hop to it
local Spot = require(C.ui.Spot)
local look = { card = 1, since = 0, shut = {}, last = nil } :: any -- the upgrade that is being shown, the windows he was already told to close
local TELL = {
	power = "PET POWER: your pets hit harder", luck = "EGG LUCK: rare pets hatch more often", magnet = "MAGNET: pick up coins from farther away",
	slots = "PET SLOT: one more pet fights for you", storage = "STORAGE: room for 20 more pets",
} :: { [string]: string }
local SHUT = { foe = "Egg", power = "Daily", run = "Upgrades" } :: { [string]: string } -- the window the last step has left open
local function lesson(): any
	local def: any = Tutorial.Steps[Tutorial.step]
	if not def or not s or not hud or locked or prizeCard or hatching or Hatch.busy or World.id ~= 1 then return nil end
	local goal, rich = def.goal, s.coins >= L.upgradeCost("power", s.up.power or 0)
	local gate = goal == "gate" and s.coins >= L.zonePrice(1, 2)
	if win then
		local r, name = win.root, win.name
		if goal == "egg" and name == "Egg" and s.coins >= L.egg(ctx.ui.egg or "W1E1").price then
			local b = r:FindFirstChild("Open", true)
			return if b then { b = b, words = "Open the egg!", hold = 4 } else nil
		elseif goal == "menu" and L.dailyReady(s, now()) and Rail.of(name) == "Rewards" then
			if name == "Daily" then return { b = r:FindFirstChild("Claim", true), words = "Take your present!", hold = 4 } end
			local b = r:FindFirstChild("TabDaily", true)
			return if b then { b = b, words = "Daily present", hold = 4 } else nil
		elseif goal == "power" and name == "Upgrades" then
			local u = Config.Upgrades[look.card] -- first every upgrade is shown, then he buys one
			if u then
				if look.since == 0 then look.since = os.clock() end
				local function on() look.card += 1; look.since = os.clock(); Fx.sound("tab") end
				if os.clock() - look.since > 6 then on() end
				return { b = r:FindFirstChild("Card" .. look.card, true) or r, words = (TELL[u.id] or u.name) .. "\nTAP TO GO ON   " .. look.card .. " / " .. #Config.Upgrades, any = on }
			end
			local c = r:FindFirstChild("Card1", true)
			if rich and c then return { b = c:FindFirstChild("Buy"), words = "Buy Pet Power!", hold = 4 } end
			return { b = r:FindFirstChild("Close"), words = "Beat enemies for more coins", hold = 1 }
		elseif gate and name == "Zone" then
			local b = r:FindFirstChild("Unlock", true)
			return if b then { b = b, words = "Open the new zone!", hold = 4 } else nil
		elseif SHUT[goal] == name and not look.shut[goal] then
			look.last = goal
			return { b = r:FindFirstChild("Close"), words = "Close the window", hold = 1 }
		end
		return nil
	end
	if look.last then look.shut[look.last], look.last = true, nil end
	if Treadmill.running() then
		local b = goal ~= "run" and hudFull:FindFirstChild("Off", true)
		return if b then { b = b, words = "Step off when you have enough", dark = false, side = "right" } else nil
	end
	if goButton and goButton.Visible and inside and (goal == "egg" and inside.win == "Egg" or goal == "power" and inside.win == "Upgrades" and (rich or look.card == 1) or gate and inside.win == "Zone" and inside.zone == 2) then
		return { b = goButton, words = if UIS.KeyboardEnabled and not Kit.touch then "Press E" else "Tap here", side = "right", pad = 24 }
	end
	if goal == "menu" and L.dailyReady(s, now()) then return { b = hud.root.Menu:FindFirstChild("Rewards"), words = "Your present is here!", side = "right" } end
	return nil
end
local function tutorial(t: number, root: BasePart)
	local step = Tutorial.step
	local def: any = Tutorial.Steps[step]
	if not def or not s or locked or World.id ~= 1 then
		Tutorial.guide(t, root.Position, nil)
		if tutBox then tutBox.Visible = false end
		return
	end
	if not tutBox then
		tutBox = require(C.ui.Quest).build()
		tutBox.Parent = hudFull
	end
	tutBox.Visible = win == nil and not Treadmill.running() -- there is the panel of the treadmill
	local words = if type(def.text) == "function" then def.text(s) else def.text
	if tutStep == step then
		if tutBox.Label.Text ~= words then tutBox.Label.Text = words end -- the coins are counted
	else
		tutStep = step
		require(C.ui.Quest).show(tutBox, words, def.goal, step, #Tutorial.Steps)
		local sc = tutBox:FindFirstChildOfClass("UIScale") or Kit.new("UIScale", { Parent = tutBox })
		sc.Scale = 0.6
		Fx.tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		Tutorial.since = t
	end
	local goalAt: Vector3? = nil
	if win == nil and not Spot.on and not Treadmill.running() then -- a dark screen with a bright button needs no other arrow
		if def.goal == "coins" then
			local b = Pets.target or nearest(1000)
			if b then goalAt = b.cf.Position + Vector3.new(0, (if b.foe then 12 else 8.5) * b.s + (if b == Pets.target then 3.5 else 0), 0) end
		elseif def.goal == "egg" then
			local e = Pets.eggs[1]
			if e and s.coins >= 100 then
				goalAt = e.pos + Vector3.new(0, 17, 0)
			else
				local b = Pets.target or nearest(1000)
				if b then goalAt = b.cf.Position + Vector3.new(0, 6, 0) end
			end
		elseif def.goal == "foe" then
			local b = if Pets.target and Pets.target.foe then Pets.target else nearest(1000, true)
			if b then goalAt = b.cf.Position + Vector3.new(0, (if b.foe then 12 else 8.5) * b.s + (if b == Pets.target then 3.5 else 0), 0) end
		elseif def.goal == "gate" then
			local g = World.gates[2]
			goalAt = if g and s.coins >= L.zonePrice(1, 2) then g.cf.Position + Vector3.new(0, 14, 0) else nearFoe()
		elseif def.goal == "power" then
			local at = spotOf("Upgrades")
			goalAt = if s.coins >= L.upgradeCost("power", s.up.power or 0) then at and at + Vector3.new(0, 7, 0) else nearFoe()
		elseif def.goal == "run" then
			local near = math.huge
			for _, x in World.toys do
				local z = Places.zone(World.data, x.cf.Position - Places.Offset[World.id]) -- 0: on the ring road, open for everybody
				local open_ = x.kind == "Treadmill" and (z == 0 or s.unlocked[World.id .. "" .. z])
				local d = if open_ then (x.cf.Position - root.Position).Magnitude else math.huge
				if d < near then goalAt, near = (x.cf * CFrame.new(0, 15, 3)).Position, d end
			end
		end
	end
	Tutorial.guide(t, root.Position - Vector3.new(0, FEET, 0), goalAt)
	if def.done(s) or (def.soft and win == nil and t - (Tutorial.since or t) > def.soft) then
		Fx.sound("reveal", 1.3)
		Tutorial.step += 1
		task.spawn(function() Act:InvokeServer("Tutorial", step) end)
		if not Tutorial.Steps[Tutorial.step] then
			task.delay(0.9, function() -- the new zone is open: the tutorial ends here
				if win and win.name == "Zone" then close() end
				while win or prizeCard or locked do task.wait(0.2) end
				reward("WELL DONE!", "Trophy", "A new zone is open!", Theme.Green, "Stronger enemies and a new egg wait for you", nil, "LET'S GO!")
			end)
		end
	end
end

-- ---------- the frame ----------
local parts, frames = {}, {}
local slow = 0
local hpShown = 1
-- the measured time of a frame trembles by some milliseconds although the pictures come evenly: everything alive moves by an even clock
local beat, clock = 1 / 60, os.clock()
RunS.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	beat += (dt - beat) * 0.08
	local late = os.clock() - clock - beat
	local even = if math.abs(late) > 0.08 then math.clamp(late + beat, 0, 0.1) else math.max(beat + late * 0.06, 0.001)
	clock = if math.abs(late) > 0.08 then os.clock() else clock + even
	dt = even
	local t = clock
	count(dt)
	for _, o in Shop.live do -- the best offers shine: the rays turn, the picture breathes
		if o.rays.Parent and win then
			o.rays.Rotation = t * 16 % 360
			o.pic.Rotation = math.sin(t * 1.7) * 4
			o.pic.Position = o.at + px(0, math.sin(t * 2.3) * 4)
		end
	end
	Spot.step(t, topFull, lesson())
	local _, root, hum = character()
	if World.id == 0 or not World.data then return end
	table.clear(parts)
	table.clear(frames)
	local eye = workspace.CurrentCamera.CFrame.Position
	Kit.stepShine(t)
	Pets.step(dt, t, parts, frames)
	Stars.step(t, dt, parts, frames)
	Pets.stepStands(dt, t, eye, parts, frames)
	Roam.step(dt, eye)
	Plates.mine = Pets.target
	Plates.step(dt, t, eye, locked)
	Mob.step(dt, t, eye, parts, frames)
	Water.step(t, eye, parts, frames)
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	World.wind(t, eye)
	if not root or not hum or not s then return end
	local b = Pets.target
	if b and b.alive and (b.boss or not b.foe) then -- the other enemies always have a plate, see Plates
		hpShown += (b.hp - hpShown) * (1 - math.exp(-dt * 14))
		hpAt.WorldPosition = b.cf.Position + Vector3.new(0, if b.boss then b.top + 2.5 else 10.2 * b.s, 0)
		hpGui.Size = if b.boss then UDim2.fromScale(22, 7) else UDim2.fromScale(9, 2.9)
		hpName.Text = if b.boss then "" else FOE[b.kind] or b.kind
		hpFill.Size = UDim2.fromScale(math.clamp(hpShown, 0.02, 1), 1)
		hpFill.BackgroundColor3 = Color3.fromRGB(230, 62, 72):Lerp(Theme.Green, hpShown)
		hpGui.Enabled = not locked
	else
		hpGui.Enabled = false
		hpShown = 1
	end
	Air.step(eye, workspace.CurrentCamera.CFrame.LookVector, root.Position.Y - FEET)
	guard(t, root, hum)
	toys(dt, t, root, hum)
	tutorial(t, root)
	slow += dt
	if slow > 0.25 then
		slow = 0
		walkUp(root.Position)
		if s.settings.auto and not locked and (not b or not b.alive) then
			local def = Tutorial.Steps[Tutorial.step] -- the lesson about enemies: an enemy first
			setTarget(def and def.goal == "foe" and nearest(Config.HitRange * 2, true) or nearest(Config.HitRange))
		end
		if b and b.alive and (b.cf.Position - root.Position).Magnitude > Config.HitRange * 1.3 then setTarget(nil) end
	end
end)
task.spawn(function() -- clocks in the open window and on the HUD
	while true do
		task.wait(1)
		if s and not locked then
			refreshHud()
			local w = win
			if w and (w.name == "Gifts" or w.name == "Wheel") and not spinning then build(w.name, false) elseif w and w.w.clock then w.w.clock(now()) end
		end
	end
end)

-- ---------- start ----------
local info: any
repeat
	local ok, _, extra = Act:InvokeServer("Hello")
	info = extra
	if not ok then task.wait(0.12) end
until ok and s
boards, eventEnd = info.boards or {}, info.event or 0
local w0 = s.world
Fx.mood(w0, 0.1)
cinema(true, true) -- the interface slides in when the camera is behind the player
locked = true
-- no loading screen and no menu: the world grows around the player, the nearest things first, while the camera comes down from the sky
local grown = false
task.spawn(function()
	enter(w0, 70)
	grown = true
	Fx.zoneMusic(w0, 0)
	Stars.show(boards)
	while World.id == w0 and World.progress < 1 do task.wait(0.1) end
	if World.id == w0 then findSpots(); drawBoards() end
end)
-- the server has already decided what this return brings. The film with the meteor is prepared meanwhile, or it is not shown at all
local comet = info.meteor :: Meteor.Gift?
local film_ = nil :: boolean?
if comet then task.spawn(function()
	while World.id == 0 do task.wait() end
	film_ = Meteor.prepare(comet, w0)
end) end
local fresh = (s.tutorial or 0) == 0 and (s.eggs or 0) == 0 and not info.long -- not the coins: a pass bought on the page of the game gives some at once
-- everybody who has played before is in the game at once: no film, no flight of the camera, the interface stands in its place
local quick = not comet and not fresh
local back = false -- the interface is on the screen again
local function arrive()
	if back then return end
	back = true
	refreshHud()
	cinema(false, quick)
end
local function bagButton(): GuiObject?
	return hud and hud.root:FindFirstChild("Pets", true) :: GuiObject?
end
Meteor.show = arrive
Meteor.bag = function(): Vector2?
	local b = bagButton()
	return if b then b.AbsolutePosition + b.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset() else nil
end
Meteor.landed = function()
	local b = bagButton()
	if not b then return end
	local k = Kit.new("UIScale", { Name = "Catch", Scale = 1.25, Parent = b })
	Fx.tween(k, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.5, function() k:Destroy() end)
end
Fuse.show, Fuse.bag, Fuse.landed = function() cinema(false) end, Meteor.bag, Meteor.landed
local shownSecret = false
-- a new player sees the guide first, a lucky one at once the meteor; everybody else stands behind his player from the first picture on
Tutorial.enter(function() return Sky.done(w0) end, function()
	if quick then return World.id == w0 and World.near end -- the ground around him is there, the rest grows around him
	return grown and (not comet or film_ == false or film_ ~= nil)
end, function(home: CFrame): boolean
	if comet then
		if film_ then shownSecret = Meteor.play() end
		return shownSecret
	end
	if not fresh then return false end
	local ok, err = pcall(Tour.play, s, home)
	if not ok then warn(err) end
	return ok
end, comet ~= nil or not fresh, if quick then function()
	refreshHud()
	if not ((info.offline or 0) > 0 and info.long) then arrive() end -- with WELCOME BACK the interface waits for the coins
end else nil)
do
	local away_ = info.offline or 0
	if comet then
		if not shownSecret then -- no film on this device, or it was cut off: the pet is shown on the card
			local d = L.pet(comet.id)
			refreshHud()
			reward("WELCOME BACK!", "pet_" .. Mut.key(comet.id, comet.mut), d.name, Theme.Rarity[d.rarity], "A secret pet was waiting for you!", arrive)
		end
		task.spawn(function() Act:InvokeServer("Landed") end)
	elseif away_ > 0 then -- the interface stays away until the coins are claimed, then they fly out of the card into the balance
		refreshHud()
		shown.coins = math.max(s.coins - away_, 0)
		hud.coins.Text = L.fmt(shown.coins)
		Gain.quiet = true
		Gain.change("coins", away_)
		if not info.long then -- only a short time away: no card, the coins fly in when the interface is there
			arrive()
			note("Welcome back, " .. me.DisplayName .. "!", true)
			task.delay(0.6, Gain.release)
		else reward("WELCOME BACK!", "CoinBag", "You got " .. L.fmt(away_) .. " coins!", Theme.Orange, "Your pets worked while you were away", arrive) end
	else
		arrive()
		note(if fresh then "Welcome, " .. me.DisplayName .. "!" else "Welcome back, " .. me.DisplayName .. "!", true)
	end
end
while prizeCard or not grown do task.wait() end
arrive()
locked = false
refreshHud()
local old = (s.tutorial or 0) >= 1 and s.tutorial < #Tutorial.Steps and (s.unlocked["12"] or s.rebirths > 0) -- played before the later steps existed
if old then task.spawn(function() Act:InvokeServer("Tutorial", #Tutorial.Steps) end) end
Tutorial.step = if old or (s.tutorial or 0) >= #Tutorial.Steps then 0 else (s.tutorial or 0) + 1
-- the starter pack shows itself once in a life: to a new player on the first visit, when he has played a while and nothing else is going on
if Config.StarterOffer > 0 and fresh and not s.offered then
	task.delay(Config.StarterOffer, function()
		while locked or win or prizeCard or Hatch.busy or Treadmill.running() or Spot.on do task.wait(1) end
		task.spawn(function() Act:InvokeServer("Offered") end)
		if not s.passes.Starter then offered = os.clock(); open("Starter") end
	end)
end
local seen = World.folder
while true do -- new world: find the shops again
	task.wait(0.5)
	if World.folder ~= seen and World.progress >= 0.42 and World.data then
		seen = World.folder
		findSpots()
		task.delay(2, drawBoards)
	end
end
