--!strict
-- Everything that is always on the screen. Hud.build(ctx) -> table with parts that change.
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local L = require(Shared.Logic)
local Config = require(Shared.Config)
local T = Kit.T
local new, text, icon, block = Kit.new, Kit.text, Kit.icon, Kit.block
local px = UDim2.fromOffset
local Hud = {}
Hud.Menu = { { "Pets", "Backpack", T.Orange, "Inventory" }, { "Shop", "Cart", T.Red, "Shop" }, { "Index", "Book", T.Purple, "Index" }, { "Rebirth", "Rebirth", T.Pink, "Rebirth" }, { "Gifts", "Gift", T.Green, "Gifts" }, { "Travel", "Globe", T.Blue, "Teleport" }, { "Codes", "Ticket", T.Yellow, "Codes" }, { "Settings", "Gear", T.Grey, "Settings" } }

function Hud.build(ctx: any): any
	local s = ctx.s
	local root = new("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local h: any = { root = root }
	local menu = new("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = px(196, 430), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 26), Parent = root }, { Kit.grid(92, 98, 10) })
	for i, m in Hud.Menu do
		local b = block(m[3], { Class = "TextButton", Text = "", AutoButtonColor = false, Name = m[4], LayoutOrder = i, Radius = 18, Stroke = 4, Parent = menu }, {
			new("Frame", { BackgroundColor3 = Kit.shade(m[3], 0.72), Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34) }, { Kit.corner(18) }), new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, Size = UDim2.new(1, -20, 0, 6), Position = px(10, 6) }, { Kit.corner(4) }),
			icon(m[2], { Size = px(74, 70), Position = px(9, 1), ZIndex = 2 }), text(m[1], 19, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -29), ZIndex = 3 }),
		})
		if Kit.press then Kit.press(b); b.Activated:Connect(function() ctx.open(m[4]) end) end
	end
	local function pill(name: string, ic: string, value: string, col: Color3, y: number, click: string)
		local p = block(T.Panel, { Name = name, Size = px(230, 54), Position = px(34, y), Radius = 18, Stroke = 4, Parent = root }, { icon(ic, { Size = px(66, 66), Position = px(-22, -7), ZIndex = 3 }) })
		h[name] = text(value, 28, { Size = UDim2.new(1, -104, 1, 0), Position = px(50, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = col, ZIndex = 3, Parent = p })
		Kit.button("+", T.Green, { Size = px(40, 40), Position = UDim2.new(1, -47, 0, 7), TextSize = 28, Radius = 12, Parent = p }, function() ctx.ui.shop = click; ctx.open("Shop") end)
	end
	pill("coins", "Coin", L.fmt(s.coins), Color3.fromRGB(255, 218, 84), 16, "Boosts")
	pill("gems", "Gem", L.fmt(s.gems), Color3.fromRGB(128, 220, 255), 82, "Gems")
	-- zone name and progress to the next one
	local goal = block(T.Panel, { Name = "Goal", Size = px(400, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Radius = 18, Stroke = 4, Parent = root })
	h.zone = text(ctx.zoneName, 25, { Size = UDim2.new(1, 0, 0, 34), Position = px(0, 5), Parent = goal })
	h.goal = Kit.bar(ctx.goal, T.Yellow, ctx.goalText, { Size = UDim2.new(1, -28, 0, 28), Position = px(14, 43), Parent = goal })
	h.event = block(T.Orange, { Name = "Event", Visible = ctx.event == true, Size = px(400, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 108), Radius = 14, Stroke = 4, Parent = root }, { text("BRAINROT HOUR   2x COINS   " .. (ctx.eventLeft or ""), 20, { Name = "Label", Size = UDim2.fromScale(1, 1) }) })
	-- team
	local team = new("Frame", { Name = "Team", BackgroundTransparency = 1, Size = px(820, 104), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Parent = root }, { Kit.list(9, true, Enum.HorizontalAlignment.Center) })
	h.team = team
	Hud.team(h, ctx)
	-- right side
	local right = new("Frame", { Name = "Right", BackgroundTransparency = 1, Size = px(170, 400), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Parent = root }, { Kit.list(12, false, Enum.HorizontalAlignment.Right) })
	h.auto = Kit.button(if s.settings.auto then "Auto: On" else "Auto Farm", if s.settings.auto then T.Green else T.Grey, { Size = px(166, 58), LayoutOrder = 1, Icon = "Sword", TextSize = 21, Parent = right }, function() ctx.act("Setting", "auto", not ctx.s.settings.auto) end)
	Kit.button("Top", T.Yellow, { Size = px(166, 54), LayoutOrder = 2, Icon = "Trophy", TextSize = 21, Parent = right }, function() ctx.open("Leaderboards") end)
	Kit.button("Wheel", T.Purple, { Size = px(166, 54), LayoutOrder = 3, Icon = "Wheel", TextSize = 21, Parent = right }, function() ctx.open("Wheel") end)
	h.boosts = new("Frame", { BackgroundTransparency = 1, Size = px(166, 200), LayoutOrder = 4, Parent = right }, { Kit.list(6, false, Enum.HorizontalAlignment.Right) })
	Hud.boosts(h, ctx)
	return h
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
			block(Kit.shade(T.Rarity[d.rarity], 0.6), { Size = px(z, z + 4), LayoutOrder = i, Radius = 16, Stroke = 4, Parent = h.team }, { icon("pet_" .. p.id, { Size = px(74 * k, 70 * k), Position = px(7 * k, 2) }), text(L.fmt(L.petPower(p)), 18 * k, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -25), ZIndex = 3 }) })
		else
			local add = block(T.Panel, { Class = "TextButton", Text = "", AutoButtonColor = false, Size = px(z, z + 4), LayoutOrder = i, Radius = 16, Stroke = 4, BackgroundTransparency = 0.35, Parent = h.team }, { text("+", 44, { Size = UDim2.fromScale(1, 1), TextColor3 = T.Grey }) })
			if Kit.press then add.Activated:Connect(function() ctx.open("Inventory") end) end
		end
	end
end
function Hud.boosts(h: any, ctx: any)
	Kit.clear(h.boosts)
	Kit.list(6, false, Enum.HorizontalAlignment.Right).Parent = h.boosts
	for i, b in Config.Boosts do
		local left = (ctx.s.boosts[b.id] or 0) - ctx.now
		if left > 0 then
			block(T.Panel, { Size = px(118, 42), LayoutOrder = i, Radius = 12, Parent = h.boosts }, { icon(b.icon, { Size = px(38, 38), Position = px(3, 2) }), text(L.clock(left), 19, { Size = UDim2.new(1, -44, 1, 0), Position = px(42, 0) }) })
		end
	end
end
return Hud
