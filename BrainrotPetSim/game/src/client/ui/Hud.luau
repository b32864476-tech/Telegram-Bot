--!strict
-- Everything that is always on the screen. Hud.build(ctx) -> table with parts that change.
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local L = require(Shared.Logic)
local Config = require(Shared.Config)
local Mut = require(Shared.Mutations)
local T = Kit.T
local new, text, icon, block = Kit.new, Kit.text, Kit.icon, Kit.block
local px = UDim2.fromOffset
local Hud = {}
local BOOST: { [string]: Color3 } = { coins = T.Yellow, luck = T.Green, damage = T.Red, speed = T.Blue }
-- four buttons, everything else is a page inside them (see Rail)
Hud.Menu = { { "Pets", "Backpack", T.Orange }, { "Shop", "Cart", T.Red }, { "Rewards", "Gift", T.Green }, { "Settings", "Gear", T.Grey } }

function Hud.build(ctx: any): any
	local s = ctx.s
	local root = new("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local h: any = { root = root }
	-- in the middle of the left side: the menu. The corner above belongs to the Roblox buttons and the chat
	-- with fingers the stick lies in the corner below: the money begins above it, the menu stands over the money, two and two
	local touch, low = Kit.touch, Kit.low
	local step = if touch then 60 else 70
	local menu = new("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = if touch then px(258, 260) else px(122, 534), AnchorPoint = Vector2.new(0, if touch then 1 else 0.5), Position = if touch then UDim2.new(0, 18, 1, -low - step * 3 - 12) else UDim2.new(0, 18, 0.5, 0), Parent = root }, { Kit.grid(122, 123, 14) })
	h.badges = {}
	for i, m in Hud.Menu do
		local b = block(m[3], { Class = "TextButton", Text = "", AutoButtonColor = false, Name = m[1], LayoutOrder = i, Studs = 27, Look = if m[1] == "Shop" then "rainbow" else "tile", Radius = 12, Stroke = 5, Parent = menu }, {
			icon(m[2], { Size = px(90, 90), Position = px(16, 3), ZIndex = 2 }), text(m[1], Kit.fit(m[1], 26, 116), { Size = UDim2.new(1, 0, 0, 32), Position = UDim2.new(0, 0, 1, -37), ZIndex = 3 }),
		})
		if Kit.press then Kit.press(b); Kit.click(b, function() ctx.menu(m[1]) end) end
	end
	-- how many presents wait: a red glossy badge on the corner of the button
	for _, name in { "Pets", "Rewards" } do
		local host = menu:FindFirstChild(name)
		host.ZIndex = 6 -- the badge hangs over the neighbours, so this button lies above them
		local badge = block(Color3.fromRGB(255, 48, 62), { Name = "Badge", Look = "plate", Studs = 14, Visible = false, Size = px(50, 38), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 12), Radius = 19, Stroke = 4, ZIndex = 8, Parent = host })
		h.badges[name] = { root = badge, scale = new("UIScale", { Scale = 0, Parent = badge }), n = 0, text = text("+1", 24, { Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = badge }) }
	end
	-- money in the corner below: only the picture and fat outlined letters. Gems above, coins under them with a plus that opens the shop
	local function money(name: string, ic: string, value: string, col: Color3, y: number, pic: number?, size: number?)
		local p = new("Frame", { Name = name, BackgroundTransparency = 1, Size = px(460, 64), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, y), Parent = root }, {
			-- pic: the drawing of some icons is small in its square, those are drawn bigger around the same middle
			Kit.list(10, true), new("Frame", { Name = "Pic", BackgroundTransparency = 1, Size = px(64, 64), LayoutOrder = 1, ZIndex = 3 }, { icon(ic, { Size = px(pic or 64, pic or 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }) }),
		})
		h[name] = text(value, size or 44, { FontFace = T.Round, Outline = 5, TextColor3 = col, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
		local under = new("Frame", { Name = "Under", BackgroundTransparency = 1, Size = UDim2.fromScale(0, 1), ZIndex = 1 })
		new("Frame", { Name = "Number", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 3, Parent = p }, { under, h[name] })
		Kit.number(h[name], under)
		return p
	end
	money("gems", "Gem", L.fmt(s.gems), Color3.fromRGB(64, 206, 255), if touch then -low - step else -86)
	local coins = money("coins", "Coin", L.fmt(s.coins), Color3.fromRGB(255, 200, 36), if touch then -low else -16)
	local more = new("TextButton", { Name = "More", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = px(44, 44), LayoutOrder = 3, ZIndex = 3, Parent = coins }, { icon("Plus", { ZIndex = 3 }) })
	if Kit.press then Kit.press(more); Kit.click(more, function() ctx.open("Shop", "Coins") end) end
	-- speed from the treadmills, in the colour of its boot; it is switched on and off with the last button beside the pets
	money("speed", "Boot", L.fmt(s.speed), Color3.fromRGB(62, 130, 250), if touch then -low - step * 2 else -156, 78, 49)
	-- zone name and progress to the next one; the globe says that a tap opens the travel window
	local goal = block(T.Purple, { Class = "TextButton", Text = "", AutoButtonColor = false, Look = "plate", Name = "Goal", Studs = 25, Size = px(400, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Radius = 18, Stroke = 4, Parent = root })
	h.zone = text(ctx.zoneName, 25, { Size = UDim2.new(1, -72, 0, 34), Position = px(58, 5), Parent = goal })
	h.goal = Kit.bar(ctx.goal, T.Yellow, ctx.goalText, { Size = UDim2.new(1, -72, 0, 28), Position = px(58, 43), Parent = goal })
	icon("Globe", { Size = px(84, 84), Position = px(-34, -8), ZIndex = 5, Parent = goal })
	if Kit.press then Kit.press(goal); Kit.click(goal, function() ctx.open("Teleport") end) end
	h.event = block(T.Orange, { Name = "Event", Studs = 20, Visible = ctx.event == true, Size = px(400, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 116), Radius = 14, Stroke = 4, Parent = root }, { text("BRAINROT HOUR   2x COINS   " .. (ctx.eventLeft or ""), 20, { Name = "Label", Size = UDim2.fromScale(1, 1) }) })
	-- team
	local team = new("Frame", { Name = "Team", BackgroundTransparency = 1, Size = px(820, 104), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Parent = root })
	h.team = team
	Hud.team(h, ctx)
	-- right side: auto farm in the middle of the edge
	local right = new("Frame", { Name = "Right", BackgroundTransparency = 1, Size = px(206, 490), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0.5, -36), Parent = root }, { Kit.list(15, false, Enum.HorizontalAlignment.Right) })
	-- the farm button changes its colour, so it is built again
	h.repaint = function(on: boolean)
		if h.auto then h.auto:Destroy() end
		h.auto = Kit.button(if on then "Auto: On" else "Auto Farm", if on then T.Green else T.Orange, { Size = px(202, 66), LayoutOrder = 1, Icon = "Sword", TextSize = 23, Parent = right }, function() ctx.act("Setting", "auto", not ctx.s.settings.auto) end)
	end
	h.repaint(s.settings.auto)
	-- everything that works for a while stands in the corner below: the first at the bottom, the next above it, a full column goes on to the left. On a phone the jump button is there: it begins above it
	local under = if touch then low else 20
	h.boosts = new("Frame", { Name = "Boosts", BackgroundTransparency = 1, Size = UDim2.new(0, 460, 0.5, -48 - under), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -under), Parent = root })
	Hud.boosts(h, ctx)
	return h
end

-- appears with a soft jump, goes away softly; tween: Fx.tween
function Hud.badge(h: any, name: string, n: number, tween: any)
	local b = h.badges[name]
	if not b or b.n == n then return end
	local was = b.n
	b.n = n
	if n > 0 then
		b.text.Text = "+" .. n
		b.root.Visible = true
		if was > 0 then b.scale.Scale = 1.3 end
		tween(b.scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		tween(b.scale, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.37, function() if b.n == 0 then b.root.Visible = false end end)
	end
end

function Hud.team(h: any, ctx: any)
	local t, n = L.team(ctx.s), L.slots(ctx.s)
	local z = if n > 7 then 66 else 88
	local k = z / 88
	local function place(i: number): UDim2 return px(410 - ((n + 1) * (z + 9) - 9) / 2 + (i - 1) * (z + 9), 50 - z / 2) end
	local born = h.plates ~= n
	if born then -- the empty places lie below all the time, the pets glide over them
		Kit.clear(h.team)
		h.plates, h.tiles, h.speedOn, h.places = n, {}, nil, {}
		for i = 1, n do
			local add = block(T.Grey, { Class = "TextButton", Text = "", AutoButtonColor = false, Size = px(z, z + 4), Position = place(i), Radius = 16, Stroke = 4, Look = "plate", Studs = 22, Parent = h.team }, { text("+", 48, { Size = UDim2.fromScale(1, 1), ZIndex = 3 }) })
			if Kit.press then Kit.press(add); Kit.click(add, function() ctx.open("Inventory") end) end
			h.places[i] = add
		end
	end
	local moved = born
	if h.speedOn ~= ctx.s.settings.speed then
		h.speedOn = ctx.s.settings.speed
		local old = h.team:FindFirstChild("Speed")
		Hud.speed(h, ctx).Position = place(n + 1)
		if old then old:Destroy() end
	end
	-- where the card of a pet lies in the open window: from there it flies into its slot, and back there when it is taken off
	local function card(uid: string): UDim2?
		local c = h.card and h.card(uid)
		if not c then return nil end
		local q = (c.AbsolutePosition - h.team.AbsolutePosition) / math.max(h.team.AbsoluteSize.X / 820, 0.01)
		return px(q.X, q.Y)
	end
	local had = h.tiles
	h.tiles = {}
	for i = 1, n do
		local p = t[i]
		if not p then break end
		local look = p.uid .. Mut.key(p.id, p.mut, p.tier) .. L.fmt(L.petPower(p))
		local q = had[p.uid]
		if q and q.look == look then
			had[p.uid] = nil
			h.tiles[p.uid] = q
			if q.i ~= i then q.i = i; moved = true; Kit.tween(q.b, 0.4, { Position = place(i) }, Enum.EasingStyle.Back) end
			continue
		end
		do
			moved = true
			local d = L.pet(p.id)
			local b = block(Kit.shade(T.Rarity[d.rarity], 0.6), { Class = "TextButton", Text = "", AutoButtonColor = false, Studs = 22, Size = px(z, z + 4), Position = place(i), ZIndex = 3, Radius = 16, Stroke = 4, Parent = h.team }, { icon("pet_" .. Mut.key(p.id, p.mut, p.tier), { Size = px(78 * k, 68 * k), Position = px(5 * k, 3), ZIndex = 2 }), Kit.power(L.fmt(L.petPower(p)), 17 * k, { Size = px(76 * k, 24 * k), Position = UDim2.new(0.5, -38 * k, 1, -29 * k), ZIndex = 3 }) })
			if Kit.press then Kit.press(b); Kit.click(b, function() ctx.open("Inventory") end) end
			h.tiles[p.uid] = { b = b, i = i, look = look }
			if not born and not q then
				local s = b:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = b }) -- only one of them works at a time
				s.Scale = 0.5
				b.Position = card(p.uid) or place(i) + px(z / 4, 90)
				Kit.tween(b, 0.5, { Position = place(i) }, Enum.EasingStyle.Quint)
				Kit.tween(s, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end
	end
	for uid, q in had do
		if h.tiles[uid] then q.b:Destroy() continue end -- the same pet with a new look
		moved = true
		q.b.ZIndex = 2
		Kit.tween(q.b, 0.36, { Position = card(uid) or q.b.Position + px(z / 4, 90) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Kit.tween(q.b:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = q.b }), 0.36, { Scale = 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.37, function() q.b:Destroy() end)
	end
	if moved then -- the empty place under a pet is hidden as soon as the pet lies on it: it must not look out from below when the pet grows under the mouse
		local turn = (h.turn or 0) + 1
		h.turn = turn
		for _, a in h.places do a.Visible = true end
		task.delay(0.55, function()
			if h.turn ~= turn then return end
			for i, a in h.places do a.Visible = t[i] == nil end
		end)
	end
end
-- the last slot: the speed from the treadmills on or off, so a very fast player can walk normally
function Hud.speed(h: any, ctx: any): any
	local on, z = ctx.s.settings.speed, if L.slots(ctx.s) > 7 then 66 else 88
	local k = z / 88
	local b = block(if on then T.Green else T.Grey, { Name = "Speed", Class = "TextButton", Text = "", AutoButtonColor = false, Size = px(z, z + 4), Radius = 16, Stroke = 4, Look = "plate", Studs = 22, Parent = h.team }, {
		icon("Boot", { Size = px(66 * k, 66 * k), Position = px(11 * k, 0), ImageTransparency = 0, ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(170, 170, 180), ZIndex = 3 }),
		text(if on then "ON" else "OFF", 22 * k, { Size = UDim2.new(1, 0, 0, 26 * k), Position = UDim2.new(0, 0, 1, -29 * k), ZIndex = 4 }),
	})
	if Kit.press then Kit.press(b); Kit.click(b, function() ctx.act("Setting", "speed", not ctx.s.settings.speed) end) end
	return b
end
function Hud.boosts(h: any, ctx: any)
	Kit.clear(h.boosts)
	new("UIGridLayout", { CellSize = px(140, 50), CellPadding = px(14, 14), FillDirection = Enum.FillDirection.Vertical, StartCorner = Enum.StartCorner.BottomRight, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder, Parent = h.boosts })
	for i, b in Config.Boosts do
		local left = (ctx.s.boosts[b.id] or 0) - ctx.now
		if left > 0 then
			block(Kit.shade(BOOST[b.id] or T.Blue, 0.92), { Studs = 22, Size = px(140, 50), LayoutOrder = i, Radius = 12, Parent = h.boosts }, { icon(b.icon, { Size = px(54, 54), Position = px(-4, -4) }), text(L.clock(left), 25, { Size = UDim2.new(1, -54, 1, 0), Position = px(48, 0) }) })
		end
	end
end
return Hud
