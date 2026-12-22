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
Hud.Menu = { { "Pets", "Backpack", T.Orange, "Inventory" }, { "Shop", "Cart", T.Red, "Shop" }, { "Index", "Book", T.Purple, "Index" }, { "Rebirth", "Rebirth", T.Pink, "Rebirth" }, { "Gifts", "Gift", T.Green, "Gifts" }, { "Travel", "Globe", T.Blue, "Teleport" }, { "Codes", "Ticket", T.Yellow, "Codes" }, { "Settings", "Gear", T.Grey, "Settings" } }

function Hud.build(ctx: any): any
	local s = ctx.s
	local root = new("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local h: any = { root = root }
	-- one column in the middle of the left side: the menu. The corner above belongs to the Roblox buttons and the chat
	local menu = new("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = px(230, 490), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Parent = root }, { Kit.grid(108, 112, 14) })
	for i, m in Hud.Menu do
		local b = block(m[3], { Class = "TextButton", Text = "", AutoButtonColor = false, Name = m[4], LayoutOrder = i, Studs = 27, Look = if m[1] == "Shop" then "rainbow" else "tile", Radius = 12, Stroke = 5, Parent = menu }, {
			icon(m[2], { Size = px(82, 82), Position = px(13, 3), ZIndex = 2 }), text(m[1], Kit.fit(m[1], 27, 108), { Size = UDim2.new(1, 0, 0, 32), Position = UDim2.new(0, 0, 1, -37), ZIndex = 3 }),
		})
		if Kit.press then Kit.press(b); Kit.click(b, function() ctx.open(m[4]) end) end
	end
	-- how many gifts wait: a red glossy badge on the corner of the button
	do
		local host = menu:FindFirstChild("Gifts")
		host.ZIndex = 6 -- the badge hangs over the neighbours, so this button lies above them
		local badge = block(Color3.fromRGB(255, 48, 62), { Name = "Badge", Look = "plate", Studs = 14, Visible = false, Size = px(50, 38), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 12), Radius = 19, Stroke = 4, ZIndex = 8, Parent = host })
		h.badge = { root = badge, scale = new("UIScale", { Scale = 0, Parent = badge }), n = 0, text = text("+1", 24, { Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = badge }) }
	end
	-- money in the corner below: only the picture and fat outlined letters. Gems above, coins under them with a plus that opens the shop
	local function money(name: string, ic: string, value: string, col: Color3, y: number)
		local p = new("Frame", { Name = name, BackgroundTransparency = 1, Size = px(460, 92), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, y), Parent = root }, {
			Kit.list(14, true), icon(ic, { Size = px(92, 92), LayoutOrder = 1, ZIndex = 3 }),
		})
		h[name] = text(value, 64, { FontFace = T.Round, Outline = 6.5, TextColor3 = col, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, ZIndex = 3, Parent = p })
		return p
	end
	money("gems", "Gem", L.fmt(s.gems), Color3.fromRGB(64, 206, 255), -112)
	local coins = money("coins", "Coin", L.fmt(s.coins), Color3.fromRGB(255, 200, 36), -14)
	local more = new("TextButton", { Name = "More", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = px(62, 62), LayoutOrder = 3, ZIndex = 3, Parent = coins }, { icon("Plus", { ZIndex = 3 }) })
	if Kit.press then Kit.press(more); Kit.click(more, function() ctx.open("Shop", "Coins") end) end
	-- zone name and progress to the next one
	local goal = block(T.Purple, { Name = "Goal", Studs = 25, Size = px(400, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Radius = 18, Stroke = 4, Parent = root })
	h.zone = text(ctx.zoneName, 25, { Size = UDim2.new(1, 0, 0, 34), Position = px(0, 5), Parent = goal })
	h.goal = Kit.bar(ctx.goal, T.Yellow, ctx.goalText, { Size = UDim2.new(1, -28, 0, 28), Position = px(14, 43), Parent = goal })
	h.event = block(T.Orange, { Name = "Event", Studs = 20, Visible = ctx.event == true, Size = px(400, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 116), Radius = 14, Stroke = 4, Parent = root }, { text("BRAINROT HOUR   2x COINS   " .. (ctx.eventLeft or ""), 20, { Name = "Label", Size = UDim2.fromScale(1, 1) }) })
	-- team
	local team = new("Frame", { Name = "Team", BackgroundTransparency = 1, Size = px(820, 104), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Parent = root }, { Kit.list(9, true, Enum.HorizontalAlignment.Center) })
	h.team = team
	Hud.team(h, ctx)
	-- right side: the three buttons stand exactly in the middle of the edge, running boosts hang below them
	local right = new("Frame", { Name = "Right", BackgroundTransparency = 1, Size = px(206, 490), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0.5, -114), Parent = root }, { Kit.list(15, false, Enum.HorizontalAlignment.Right) })
	-- the farm button changes its colour, so it is built again
	h.repaint = function(on: boolean)
		if h.auto then h.auto:Destroy() end
		h.auto = Kit.button(if on then "Auto: On" else "Auto Farm", if on then T.Green else T.Orange, { Size = px(202, 66), LayoutOrder = 1, Icon = "Sword", TextSize = 23, Parent = right }, function() ctx.act("Setting", "auto", not ctx.s.settings.auto) end)
	end
	h.repaint(s.settings.auto)
	Kit.button("Top", T.Blue, { Size = px(202, 66), LayoutOrder = 2, Icon = "Trophy", TextSize = 23, Parent = right }, function() ctx.open("Leaderboards") end)
	Kit.button("Wheel", T.Purple, { Size = px(202, 66), LayoutOrder = 3, Icon = "Wheel", TextSize = 23, Parent = right }, function() ctx.open("Wheel") end)
	h.boosts = new("Frame", { BackgroundTransparency = 1, Size = px(202, 230), LayoutOrder = 4, Parent = right }, { Kit.list(6, false, Enum.HorizontalAlignment.Right) })
	Hud.boosts(h, ctx)
	return h
end

-- appears with a soft jump, goes away softly; tween: Fx.tween
function Hud.gifts(h: any, n: number, tween: any)
	local b = h.badge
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
	Kit.clear(h.team)
	Kit.list(9, true, Enum.HorizontalAlignment.Center).Parent = h.team
	local t, n = L.team(ctx.s), L.slots(ctx.s)
	local z = if n > 7 then 66 else 88
	local k = z / 88
	for i = 1, n do
		local p = t[i]
		if p then
			local d = L.pet(p.id)
			block(Kit.shade(T.Rarity[d.rarity], 0.6), { Studs = 22, Size = px(z, z + 4), LayoutOrder = i, Radius = 16, Stroke = 4, Parent = h.team }, { icon("pet_" .. Mut.key(p.id, p.mut, p.tier), { Size = px(74 * k, 70 * k), Position = px(7 * k, 2) }), text(L.fmt(L.petPower(p)), 22 * k, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -27), ZIndex = 3 }) })
		else
			local add = block(T.Grey, { Class = "TextButton", Text = "", AutoButtonColor = false, Size = px(z, z + 4), LayoutOrder = i, Radius = 16, Stroke = 4, Look = "plate", Studs = 22, Parent = h.team }, { text("+", 48, { Size = UDim2.fromScale(1, 1), ZIndex = 3 }) })
			if Kit.press then Kit.press(add); Kit.click(add, function() ctx.open("Inventory") end) end
		end
	end
end
function Hud.boosts(h: any, ctx: any)
	Kit.clear(h.boosts)
	Kit.list(12, false, Enum.HorizontalAlignment.Right).Parent = h.boosts
	for i, b in Config.Boosts do
		local left = (ctx.s.boosts[b.id] or 0) - ctx.now
		if left > 0 then
			block(Kit.shade(BOOST[b.id] or T.Blue, 0.92), { Studs = 22, Size = px(140, 48), LayoutOrder = i, Radius = 12, Parent = h.boosts }, { icon(b.icon, { Size = px(54, 54), Position = px(-4, -4) }), text(L.clock(left), 25, { Size = UDim2.new(1, -54, 1, 0), Position = px(48, 0) }) })
		end
	end
end
return Hud
