--!strict
-- Everything of a duel that is drawn flat: the invitation, the answer, the two teams at the upper edge, the big words.
local Players, UIS, RunS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("RunService")
local Shared = script.Parent.Parent.Parent.Shared
local L, Mut, Config = require(Shared.Logic), require(Shared.Mutations), require(Shared.Config)
local Kit, Fx = require(script.Parent.Kit), require(script.Parent.Parent.Fx)
local T = Kit.T
local function Power(id: string, rarity: string): string return (require(script.Parent.Parent.PetPower) :: any).name(id, rarity) end
local function clamp01(x: number): number return math.clamp(x, 0, 1) end
local M = {}
M.gui = nil :: any
local px, new = UDim2.fromOffset, Kit.new
local RED, BLUE, YELLOW = Color3.fromRGB(232, 58, 66), Color3.fromRGB(48, 128, 246), Color3.fromRGB(255, 226, 60)

-- the face of a player on a plate with studs
local function face(id: number, color: Color3, size: number): any
	local b = Kit.block(color, { Name = "Face", Look = "plate", Studs = 24, Size = px(size, size), Radius = 13, Stroke = 4 })
	if id > 0 then
		new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -10, 1, -10), Position = px(5, 5), Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150", ZIndex = 4, Parent = b }, { Kit.corner(10) })
	else
		Kit.icon("Paw", { Size = UDim2.new(1, -24, 1, -24), Position = px(12, 12), ZIndex = 4, Parent = b })
	end
	return b
end
local function petCell(x: any, w: number, h: number, plain: boolean?): any -- plain: only the colour of the rarity behind it, without its world
	local c = if plain then Kit.block(Kit.shade(T.Rarity[L.pet(x.id).rarity], 0.75), { Name = "Cell", Look = "plate", Studs = 20, Size = px(w, h), Radius = 12, Stroke = 3 }) else Kit.block(T.Cell, { Name = "Cell", Size = px(w, h), Radius = 12 })
	if not plain then Kit.scene(L.pet(x.id).world, 12).Parent = c end
	Kit.icon("pet_" .. Mut.key(x.id, x.mut), { Name = "Pic", Size = px(math.min(w, h) - 8, math.min(w, h) - 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4, Parent = c })
	return c
end
local function appear(card: any)
	local s = new("UIScale", { Name = "Grow", Scale = 0.2, Parent = card })
	Fx.tween(s, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	return s
end
local function vanish(card: any)
	if not card.Parent then return end
	local s = card:FindFirstChild("Grow") or new("UIScale", { Name = "Grow", Parent = card })
	Fx.tween(s, 0.22, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.24, function() card:Destroy() end)
end
-- one side of the invitation: who, which pet is at stake, how strong it is
local function stake(name: string, id: number, x: any, color: Color3, at: UDim2, parent: any)
	local p = Kit.block(color, { Name = "Side", Look = "plate", Studs = 26, Size = px(268, 300), Position = at, Radius = 13, Stroke = 4, ZIndex = 3, Parent = parent })
	local f = face(id, Kit.shade(color, 0.7), 62)
	f.Position, f.ZIndex, f.Parent = px(12, 12), 4, p
	Kit.text(name, Kit.fit(name, 25, 172), { Size = px(178, 62), Position = px(82, 12), ZIndex = 4, Parent = p })
	local c = petCell(x, 132, 122)
	c.Position, c.ZIndex, c.Parent = px(68, 84), 4, p
	local d = L.pet(x.id)
	local word = Kit.text(d.name, Kit.fit(d.name, 21, 250), { Size = px(256, 28), Position = px(6, 210), ZIndex = 4, Parent = p })
	if d.rarity == "Secret" then Kit.shine(word, "SecretLight") else Kit.rare(word, d.rarity) end
	Kit.rarity(d.rarity, 16, { Size = px(122, 34), Position = px(10, 250), ZIndex = 4, Parent = p })
	Kit.power(L.fmt(x.power), 18, { Size = px(118, 34), Position = px(140, 250), ZIndex = 4, Parent = p })
end

-- the menu on a player, "hold F": Roblox' own one is drawn on top of everything, this engine setting shows nothing here, so it is drawn in the look of the game.
-- Small, in the middle of the body; it grows and shrinks softly and stays on him while it goes
local prompts: { [ProximityPrompt]: () -> () } = {}
function M.prompt(q: ProximityPrompt)
	if prompts[q] then return end
	local touchy = Kit.touch
	local W, H, key_ = if touchy then 224 else 196, 52, if touchy then 64 else 36
	local big = if Kit.phone then 1.45 else 1 -- a finger has to hit it
	local card = Kit.block(T.Purple, { Name = "DuelPrompt", Look = "plate", Studs = 20, Size = px(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Radius = 11, Stroke = 4, ZIndex = 9, Parent = M.gui })
	local grow = new("UIScale", { Name = "Grow", Scale = 0.01, Parent = card })
	local key = Kit.block(Color3.fromRGB(44, 24, 84), { Name = "Key", Look = "plate", Size = px(key_, 36), Position = px(7, 7), Radius = 9, Stroke = 3, ZIndex = 3, Parent = card })
	Kit.text(if touchy then "HOLD" else "F", if touchy then 19 else 22, { Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = key })
	Kit.text(q.ActionText, Kit.fit(q.ActionText, 19, W - key_ - 20), { Size = px(W - key_ - 20, 22), Position = px(key_ + 13, 5), ZIndex = 3, Parent = card })
	local bar = Kit.bar(0, YELLOW, "", { Name = "Hold", Size = px(W - key_ - 24, 13), Position = px(key_ + 15, 29), ZIndex = 3, Parent = card })
	local touch = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 12, Parent = card })
	local function finger(i: InputObject): boolean return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 end
	touch.InputBegan:Connect(function(i) if finger(i) then q:InputHoldBegin() end end)
	touch.InputEnded:Connect(function(i) if finger(i) then q:InputHoldEnd() end end)
	local since = nil :: number?
	local a = q.PromptButtonHoldBegan:Connect(function() since = os.clock() end)
	local b = q.PromptButtonHoldEnded:Connect(function() since = nil end)
	local full, size, speed, going = 0, 0.01, 0, false
	local c: RBXScriptConnection
	c = RunS.RenderStepped:Connect(function(dt: number)
		local at, cam = q.Parent :: BasePart?, workspace.CurrentCamera
		local gone = not at or not at:IsA("BasePart")
		-- a soft spring: up with a tiny swing, down without one
		dt = math.min(dt, 0.05)
		if going or gone then size += (0 - size) * (1 - math.exp(-dt * 13)) else
			speed += ((1 - size) * 190 - speed * 21) * dt
			size += speed * dt
		end
		if (going or gone) and size < 0.03 then a:Disconnect(); b:Disconnect(); c:Disconnect(); card:Destroy(); return end
		grow.Scale = math.max(size * big, 0.01)
		if not at or gone or not cam then return end
		local p = cam:WorldToViewportPoint(at.Position)
		card.Visible = p.Z > 0
		local k = M.gui.UIScale.Scale
		card.Position = px(p.X / k, p.Y / k)
		full = if since then math.min((os.clock() - since) / q.HoldDuration, 1) else math.max(0, full - dt * 5)
		Kit.fill(bar, full)
	end)
	prompts[q] = function() going = true; prompts[q] = nil end
end
function M.unprompt(q: ProximityPrompt) if prompts[q] then prompts[q]() end end

-- the invitation. answer(true / false) is called once; nothing within the time = no
function M.ask(name: string, id: number, theirs: any, mine: any, wait: number, answer: (string) -> ()): any
	M.close()
	local me = Players.LocalPlayer
	local card = Kit.block(T.Purple, { Name = "DuelCard", Look = "plate", Studs = 30, Size = px(680, 548), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Radius = 13, Stroke = 6, ZIndex = 28, Parent = M.gui })
	Kit.text("DUEL!", 58, { Size = px(680, 66), Position = px(0, 12), TextColor3 = YELLOW, Outline = 5, ZIndex = 3, Parent = card })
	local line = name .. " wants to fight you"
	Kit.text(line, Kit.fit(line, 24, 620), { Size = px(680, 30), Position = px(0, 76), ZIndex = 3, Parent = card })
	stake(me.DisplayName, me.UserId, mine, BLUE, px(26, 114), card)
	stake(name, id, theirs, RED, px(386, 114), card)
	Kit.text("VS", 46, { Size = px(92, 60), Position = px(294, 226), TextColor3 = YELLOW, Outline = 5, ZIndex = 6, Parent = card })
	Kit.text("The winner takes this pet of the loser!", 21, { Size = px(680, 28), Position = px(0, 420), TextColor3 = Color3.fromRGB(255, 214, 120), ZIndex = 3, Parent = card })
	local said = false
	local function done(what: string)
		if said then return end
		said = true
		vanish(card)
		answer(what)
	end
	Kit.button("Decline", T.Red, { Name = "No", Size = px(250, 66), Position = px(74, 456), TextSize = 30, ZIndex = 4, Parent = card }, function() done("no") end)
	Kit.button("Accept", T.Green, { Name = "Yes", Size = px(250, 66), Position = px(356, 456), TextSize = 30, ZIndex = 4, Parent = card }, function() done("yes") end)
	appear(card)
	Fx.sound("notice", 1.1, 1.2)
	task.delay(wait, done, "no")
	return card
end
function M.close() -- the invitation is over by itself
	for _, x in M.gui:GetChildren() do if x.Name == "DuelCard" then vanish(x) end end
end
-- a small card for the one who has asked: it is on its way, or the answer was no
function M.word(title: string, text: string, id: number, color: Color3, long: number)
	M.close()
	local card = Kit.block(color, { Name = "DuelCard", Look = "plate", Studs = 28, Size = px(560, 128), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Radius = 13, Stroke = 5, ZIndex = 28, Parent = M.gui })
	local f = face(id, Kit.shade(color, 0.7), 96)
	f.Position, f.ZIndex, f.Parent = px(16, 16), 3, card
	Kit.text(title, Kit.fit(title, 34, 420), { Size = px(424, 44), Position = px(124, 18), TextColor3 = YELLOW, ZIndex = 3, Parent = card })
	Kit.text(text, Kit.fit(text, 22, 420), { Size = px(424, 34), Position = px(124, 66), ZIndex = 3, Parent = card })
	appear(card)
	task.delay(long, vanish, card)
end

-- the two teams at the upper edge while they fight
function M.teams(sides: { any }): any
	local out = { cells = { {}, {} } :: any, roots = {} }
	for s = 1, 2 do
		local q = sides[s]
		local color = if s == 1 then BLUE else RED
		local wide = 128 + 5 * 78
		local p = Kit.block(color, { Name = "Team" .. s, Look = "plate", Studs = 26, Size = px(wide, 138), AnchorPoint = Vector2.new(s - 1, 0), Position = UDim2.new(s - 1, if s == 1 then 22 else -22, 0, -190), Radius = 13, Stroke = 5, ZIndex = 12, Parent = M.gui })
		local f = face(q.id, Kit.shade(color, 0.7), 104)
		f.Position, f.ZIndex, f.Parent = if s == 1 then px(16, 17) else px(wide - 120, 17), 3, p
		local x0 = if s == 1 then 130 else 12
		Kit.text(q.name, Kit.fit(q.name, 26, 370), { Size = px(376, 32), Position = px(x0, 9), TextXAlignment = if s == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, ZIndex = 3, Parent = p })
		for i, x in q.pets do
			local at = x0 + (if s == 1 then (i - 1) * 76 else 376 - 70 - (i - 1) * 76)
			local c = petCell(x, 70, 62, true)
			c.Position, c.ZIndex, c.Parent = px(at, 44), 3, p
			local bar = Kit.bar(1, T.Green, "", { Name = "HP", Size = px(70, 18), Position = px(at, 110), ZIndex = 4, Parent = p })
			out.cells[s][i] = { cell = c, bar = bar }
		end
		out.roots[s] = p
	end
	return {
		show = function(s: number) Fx.tween(out.roots[s], 0.6, { Position = UDim2.new(s - 1, if s == 1 then 22 else -22, 0, 20) }, Enum.EasingStyle.Back) end,
		set = function(s: number, i: number, k: number)
			local q = out.cells[s][i]
			if not q then return end
			Kit.fill(q.bar, k, 0.25)
			if k <= 0 and not q.out then
				q.out = true
				new("Frame", { BackgroundColor3 = T.Ink, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = q.cell }, { Kit.corner(12) })
				Kit.text("KO", 28, { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.fromRGB(255, 96, 90), ZIndex = 7, Parent = q.cell })
			end
		end,
		hide = function()
			for s, p in out.roots do
				Fx.tween(p, 0.5, { Position = UDim2.new(s - 1, if s == 1 then 22 else -22, 0, -190) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				task.delay(0.6, function() p:Destroy() end)
			end
		end,
	}
end
-- whose special attack it is: slides in from the side of its team
function M.special(d: any, side: number, long: number, words: string)
	local left = side == 1
	local card = Kit.block(if left then BLUE else RED, { Name = "DuelSpecial", Look = "plate", Studs = 26, Size = px(430, 92), AnchorPoint = Vector2.new(if left then 0 else 1, 0.5), Position = UDim2.new(if left then 0 else 1, if left then -480 else 480, 0.86, 0), Radius = 13, Stroke = 5, ZIndex = 13, Parent = M.gui })
	Kit.text(words, Kit.fit(words, 25, 400), { Size = px(410, 34), Position = px(10, 10), TextColor3 = YELLOW, ZIndex = 3, Parent = card })
	Kit.text(d.name, Kit.fit(d.name, 29, 400), { Size = px(410, 40), Position = px(10, 44), ZIndex = 3, Parent = card })
	Fx.tween(card, 0.45, { Position = UDim2.new(if left then 0 else 1, if left then 22 else -22, 0.86, 0) }, Enum.EasingStyle.Back)
	task.delay(math.max(long, 1.4), function()
		Fx.tween(card, 0.4, { Position = UDim2.new(if left then 0 else 1, if left then -480 else 480, 0.86, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.delay(0.45, function() card:Destroy() end)
	end)
end
-- the buttons of the special attacks: 1 2 3, tap or press. The cooldown runs down as a dark curtain with the seconds, a ready one shines and breathes.
-- Only Legendary and Secret pets have a special attack; a place without one shows a lock. use(i) asks the server for the attack of pet i
function M.keys(pets: { any }, side: number, use: (number) -> boolean): any
	local C = Config.Duel
	local order = {}
	for i, x in pets do if x.special then table.insert(order, i) end end
	for i, x in pets do if not x.special and #order < 3 then table.insert(order, i) end end
	while #order > 3 do table.remove(order) end
	local S, GAP = 118, 22
	local wide = #order * (S + GAP) - GAP
	local root = new("Frame", { Name = "DuelKeys", BackgroundTransparency = 1, Size = px(wide, S + 34), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 240), ZIndex = 15, Parent = M.gui })
	local list: { any } = {}
	local now = 0
	for n, i in order do
		local x = pets[i]
		local color = if side == 1 then BLUE else RED
		local b = Kit.block(if x.special then color else T.Grey, { Name = "Key" .. n, Look = "plate", Studs = 24, Size = px(S, S), Position = px((n - 1) * (S + GAP), 0), Radius = 18, Stroke = 5, ZIndex = 15, Parent = root })
		local grow = new("UIScale", { Name = "Grow", Parent = b })
		local c = petCell(x, S - 20, S - 20, true)
		c.Position, c.ZIndex, c.Parent = px(10, 10), 3, b
		-- the curtain over the picture: as high as what is left of the cooldown
		local hole = new("Frame", { Name = "Curtain", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -20, 1, -20), Position = px(10, 10), ZIndex = 7, Parent = b })
		local dark = new("Frame", { BackgroundColor3 = T.Ink, BackgroundTransparency = 0.32, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = hole }, { Kit.corner(12) })
		local sec = Kit.text("", 44, { Size = px(S, S), ZIndex = 9, Outline = 4, Parent = b })
		local rim = new("Frame", { Name = "Rim", BackgroundTransparency = 1, Size = UDim2.new(1, -20, 1, -20), Position = px(10, 10), ZIndex = 8, Parent = b }, { Kit.corner(12) })
		local line = new("UIStroke", { Thickness = 4, Color = YELLOW, Transparency = 1, Parent = rim })
		local cap = Kit.block(Color3.fromRGB(44, 24, 84), { Name = "Cap", Look = "plate", Size = px(40, 40), Position = px(-10, -12), Radius = 10, Stroke = 4, ZIndex = 12, Parent = b })
		Kit.text(tostring(n), 25, { Size = UDim2.fromScale(1, 1), ZIndex = 13, Parent = cap })
		cap.Visible = not Kit.touch -- a finger needs no key
		local words = if x.special then Power(x.id, x.rarity) else "LEGENDARY+"
		Kit.text(words, Kit.fit(words, if Kit.phone then 19 else 14, S + GAP - 4), { Size = px(S + GAP, 24), Position = px(-GAP / 2, S + 7), TextColor3 = if x.special then YELLOW else T.Text, ZIndex = 9, Parent = b })
		if not x.special then Kit.icon("Lock", { Size = px(52, 52), Position = px(S / 2 - 26, S / 2 - 26), ZIndex = 9, Parent = b }) end
		local q: any = { i = i, b = b, till = C.intro + C.first, from = C.intro - 1, special = x.special, asked = false, out = false, pop = 0, squeeze = 0, down = 0 }
		q.press = function()
			q.down = 1 -- the button is pressed in and springs back, whatever comes of it
			if not q.special or q.out or q.asked or now < q.till then
				if q.special and not q.out then Fx.sound("error", 1.3, 0.35) end
				return
			end
			local from, till = q.from, q.till
			q.asked, q.from, q.till = true, now, now + C.cool -- at once: he sees that the press counts
			Fx.sound("click", 1.1, 0.8)
			task.spawn(function() if not use(i) then q.asked, q.from, q.till = false, from, till end end)
			task.delay(6, function() q.asked = false end)
		end
		q.draw = function()
			local left = q.till - now
			local k = clamp01(left / math.max(q.till - q.from, 0.1))
			local shut = q.out or not q.special
			dark.Size, dark.Position = UDim2.fromScale(1, if shut then 1 else k), UDim2.fromScale(0, if shut then 0 else 1 - k)
			dark.Visible = shut or k > 0
			sec.Text = if q.out then "KO" elseif q.special and left > 0 then tostring(math.ceil(left)) else ""
			sec.TextColor3 = if q.out then Color3.fromRGB(255, 96, 90) else T.Text
			local ready = not shut and left <= 0
			-- a spring under the button
			local dt = math.clamp(os.clock() - (q.tick or os.clock()), 0, 0.05)
			q.tick = os.clock()
			q.speed = (q.speed or 0) + ((-0.2 * q.down - q.squeeze) * 620 - (q.speed or 0) * 24) * dt
			q.squeeze += q.speed * dt
			q.down = math.max(0, q.down - dt * 9)
			if ready and not q.was then q.pop = 1; Fx.sound("reveal", 1.5, 0.35) end
			q.was = ready
			local beat = 0.5 + 0.5 * math.sin(os.clock() * 5)
			line.Transparency = if q.asked and not shut then 0 elseif not ready then 1 else 0.15 + 0.6 * beat
			line.Color = if q.asked then Color3.new(1, 1, 1) else YELLOW
			q.pop = math.max(0, q.pop - 0.055)
			grow.Scale = 1 + q.squeeze + 0.13 * math.sin(q.pop * math.pi) + (if ready and not q.asked then 0.025 * beat else 0)
		end
		local touch = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 14, Parent = b })
		touch.Activated:Connect(function() q.press() end)
		table.insert(list, q)
	end
	local KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.DPadLeft] = 1, [Enum.KeyCode.DPadUp] = 2, [Enum.KeyCode.DPadRight] = 3 }
	local open = false
	local link = UIS.InputBegan:Connect(function(i)
		local n = KEYS[i.KeyCode]
		if n and open and list[n] and not UIS:GetFocusedTextBox() then list[n].press() end
	end)
	local function find(i: number): any for _, q in list do if q.i == i then return q end end return nil end
	return {
		show = function()
			open = true
			Fx.tween(root, 0.6, { Position = UDim2.new(0.5, 0, 1, -22) }, Enum.EasingStyle.Back)
			local n = {}
			for _, q in list do if q.special then table.insert(n, tostring(#n + 1)) end end
			if #n > 0 then M.big(if Kit.touch then "TAP YOUR PETS FOR SPECIAL ATTACKS" else "PRESS " .. table.concat(n, "  ") .. "  FOR SPECIAL ATTACKS", T.Text, 2.6, nil, 0.7, 34) end
		end,
		step = function(t: number) now = t; for _, q in list do q.draw() end end,
		used = function(i: number, _t: number) local q = find(i); if q then q.asked = false end end,
		out = function(i: number) local q = find(i); if q then q.out = true end end,
		hide = function() open = false; Fx.tween(root, 0.45, { Position = UDim2.new(0.5, 0, 1, 240) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In) end,
		close = function() link:Disconnect(); task.delay(0.6, function() root:Destroy() end) end,
	}
end
-- the winner sees whose pet is his now: the pet itself turns around in front of him, without an outline and without a card
function M.prize(x: any, from: string, long: number)
	local d = L.pet(x.id)
	local root = new("Frame", { Name = "DuelPrize", BackgroundTransparency = 1, Size = px(900, 700), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.49), ZIndex = 20, Parent = M.gui })
	-- the world steps back behind the pet
	local dark = new("Frame", { Name = "DuelDark", BackgroundColor3 = Color3.fromRGB(14, 10, 36), BackgroundTransparency = 1, Size = UDim2.fromScale(3, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 19, Parent = M.gui })
	local TweenS = game:GetService("TweenService")
	TweenS:Create(dark, TweenInfo.new(0.45), { BackgroundTransparency = 0.42 }):Play()
	task.delay(long, function()
		TweenS:Create(dark, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		task.wait(0.55)
		dark:Destroy()
	end)
	Kit.text("YOU WON!", 76, { Size = px(900, 84), TextColor3 = YELLOW, Outline = 6, ZIndex = 22, Parent = root })
	local v = new("ViewportFrame", { Name = "Pic", BackgroundTransparency = 1, Size = px(470, 470), Position = px(215, 62), Ambient = Color3.fromRGB(206, 206, 214), LightColor = Color3.fromRGB(150, 146, 138), ZIndex = 21, Parent = root })
	if Kit.turnPet then Kit.turnPet(v, Mut.key(x.id, x.mut)) end
	local name = Kit.text(d.name, Kit.fit(d.name, 50, 860), { Size = px(900, 60), Position = px(0, 510), Outline = 5, ZIndex = 22, Parent = root })
	if d.rarity == "Secret" then Kit.shine(name, "SecretLight") else Kit.rare(name, d.rarity) end
	Kit.rarity(d.rarity, 23, { Size = px(190, 50), Position = px(252, 574), ZIndex = 22, Parent = root })
	Kit.power(L.fmt(x.power), 25, { Size = px(190, 50), Position = px(458, 574), ZIndex = 22, Parent = root })
	local line = "This pet of " .. from .. " is yours now"
	Kit.text(line, Kit.fit(line, 25, 860), { Size = px(900, 34), Position = px(0, 634), Outline = 4, ZIndex = 22, Parent = root })
	appear(root)
	task.delay(long, vanish, root)
end
-- big words in the middle: FIGHT!, who has won
function M.big(text: string, color: Color3, long: number, small: string?, y: number?, high: number?)
	local root = new("Frame", { Name = "DuelWord", BackgroundTransparency = 1, Size = px(1200, 180), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y or 0.34), ZIndex = 14, Parent = M.gui })
	Kit.text(text, Kit.fit(text, high or 84, 1160), { Size = px(1200, 104), TextColor3 = color, Outline = 6, ZIndex = 14, Parent = root })
	if small then Kit.text(small, Kit.fit(small, 34, 1100), { Size = px(1200, 46), Position = px(0, 104), Outline = 4, ZIndex = 14, Parent = root }) end
	appear(root)
	task.delay(long, vanish, root)
end
return M
