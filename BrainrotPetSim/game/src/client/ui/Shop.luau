--!strict
-- The shop: one long page with sections (starter pack, coins, gems, passes, boosts). Shop.build(ctx) -> Kit.Window + scroll + sections.
-- Everything stands at counted places, so the page can glide to a section.
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local Config = require(Shared.Config)
local L = require(Shared.Logic)
local T = Kit.T
local new, icon, block = Kit.new, Kit.icon, Kit.block
local px = UDim2.fromOffset
local LEFT = Enum.TextXAlignment.Left
local M = {}
-- moves every frame (see client/Main): white rays and the pictures of the main offers
M.live = {} :: { { rays: any, pic: any, at: UDim2 } }
M.Tabs = { "Coins", "Gems", "Passes", "Boosts" }
local NAVY = Color3.fromRGB(34, 22, 92)
local WIDE, GAP = 828, 12
local GOLD, SKY = Color3.fromRGB(255, 176, 16), Color3.fromRGB(26, 150, 255)
local PASS: { [string]: Color3 } = { Coins2 = Color3.fromRGB(255, 170, 14), GemsX2 = SKY, Damage2 = T.Red, Luck2 = Color3.fromRGB(58, 196, 40), Slots3 = T.Orange, Triple = T.Pink, Fast = T.Purple, VIP = Color3.fromRGB(116, 70, 255) }
local BOOST: { [string]: Color3 } = { BoostCoins = GOLD, BoostLuck = Color3.fromRGB(58, 196, 40), BoostPower = T.Red, BoostParty = T.Purple, coins = GOLD, luck = Color3.fromRGB(58, 196, 40), damage = T.Red, speed = T.Blue }
local TAG: { [string]: Color3 } = { ["Good Value"] = T.Blue, ["Great Value"] = T.Orange, ["Most Value"] = T.Pink, ["Best Deal"] = T.Red }

local function text(t: string, size: number, props: any): any
	props.FontFace, props.Outline = T.Round, props.Outline or math.clamp(size / 9, 2, 5)
	return Kit.text(t, size, props)
end
-- one line that surely fits
local function fit(t: string, size: number, w: number): number return math.min(size, math.floor(w / (#t * 0.56 + 0.6))) end

-- coloured card with quiet white rays behind the picture
local function card(area: any, x: number, y: number, w: number, h: number, col: Color3, cx: number, cy: number): any
	local c = block(col, { Look = "plate", Size = px(w, h), Position = px(x, y), Radius = 13, Stroke = 4, Parent = area })
	local z = math.max(w, h) * 1.25
	new("Frame", { Name = "Back", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -10, 1, -10), Position = px(5, 5), Parent = c }, {
		icon("Rays", { Size = px(z, z), Position = px(cx - 5 - z / 2, cy - 5 - z / 2), ImageTransparency = 0.72 }),
	})
	return c
end
local function tag(c: any, t: string, x: number, y: number, w: number)
	local best = t == "Best Deal" or t == "Most Value"
	block(TAG[t] or T.Blue, { Name = "Tag", Look = if best then "sunset" else "plate", Size = px(w, 32), Position = px(x, y), Radius = 13, Stroke = 4, ZIndex = 6, Parent = c }, { text(t, 20, { Size = UDim2.fromScale(1, 1), ZIndex = 7 }) })
end
-- price button. own: bought already; gems: costs gems instead of Robux
local function price(c: any, n: number, own: boolean, gems: boolean, size: UDim2, pos: UDim2, z: number, click: () -> ())
	local b = Kit.block(if own then T.Grey elseif gems then T.Blue else T.Green, { Class = "TextButton", Name = "Buy", Text = "", AutoButtonColor = false, Look = "tile", Size = size, Position = pos, Radius = 12, Stroke = 4, ZIndex = 5, Parent = c })
	new("Frame", { Name = "Price", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -3), ZIndex = 6, Parent = b }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		if own then nil else icon(if gems then "Gem" else "Robux", { Size = px(z + 6, z + 6), LayoutOrder = 1, ZIndex = 6 }),
		text(if own then "Owned" else L.comma(n), z, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 6 }),
	} :: any)
	if Kit.press then Kit.press(b); Kit.click(b, click) end
end
-- what you get: picture and number, nothing behind them
local function amount(c: any, t: string, ic: string?, x: number, y: number, w: number, h: number, z: number, left: boolean?)
	new("Frame", { Name = "Amount", BackgroundTransparency = 1, Size = px(w, h), Position = px(x, y), ZIndex = 4, Parent = c }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if left then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
		if ic then icon(ic, { Size = px(h - 2, h - 2), LayoutOrder = 1, ZIndex = 5 }) else nil,
		text(t, z, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 5 }),
	} :: any)
end
-- small upright card, four in a row
local function small(area: any, i: number, y: number, col: Color3, o: any): any
	local w, h = (WIDE - 3 * GAP) / 4, 246
	local c = card(area, (i - 1) * (w + GAP), y, w, h, col, w / 2, 92)
	local top = if o.title then 34 else 16
	if o.title then text(o.title, fit(o.title, 24, w - 16), { Size = px(w, 28), Position = px(0, if o.tag then 14 else 8), ZIndex = 4, Parent = c }) end
	local side = if o.title then 112 else 132
	icon(o.icon, { Name = "Pic", Size = px(side, side), Position = px((w - side) / 2, top + (if o.title and o.tag then 6 else 0)), ZIndex = 3, Parent = c })
	amount(c, o.amount, o.unit, 14, 154, w - 28, 32, fit(o.amount, 23, w - 28 - (if o.unit then 38 else 12)))
	price(c, o.price, false, o.gems == true, px(w - 20, 46), px(10, 191), 25, o.click)
	if o.tag then tag(c, o.tag, (w - 142) / 2, -17, 142) end
	return c
end
-- the big offer of a section: rays turn around its picture
local function main(area: any, y: number, h: number, col: Color3, o: any)
	local cx, cy = 128, h / 2
	local c = block(col, { Look = "plate", Size = px(WIDE, h), Position = px(0, y), Radius = 13, Stroke = 5, Parent = area })
	-- a CanvasGroup also cuts things that are turned
	local z = 900
	local rays = icon("Rays", { Name = "Rays", Size = px(z, z), AnchorPoint = Vector2.new(0.5, 0.5), Position = px(cx - 5, cy - 5), ImageTransparency = 0.18 })
	new("CanvasGroup", { Name = "Shine", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -10, 1, -10), Position = px(5, 5), Parent = c }, { Kit.corner(9), rays })
	local at = px(cx, cy)
	local side = h - 26
	local pic = icon(o.icon, { Name = "Pic", Size = px(side, side), AnchorPoint = Vector2.new(0.5, 0.5), Position = at, ZIndex = 3, Parent = c })
	table.insert(M.live, { rays = rays, pic = pic, at = at })
	text(o.title, fit(o.title, 42, 330), { Size = px(340, 50), Position = px(258, 20), TextXAlignment = LEFT, ZIndex = 4, Parent = c })
	if o.text then
		text(o.text, 20, { Size = px(306, h - 88), Position = px(258, 72), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4, Parent = c })
	else
		amount(c, o.amount, o.unit, 256, h - 98, 300, 64, 44, true)
	end
	price(c, o.price, o.own == true, false, px(222, 74), px(WIDE - 244, h - 98), 38, o.click)
	if o.tag then tag(c, o.tag, WIDE - 222, 22, 178) end
end
local function heading(area: any, t: string, y: number): any
	local w = 250
	for _, x in { 0, WIDE / 2 + w / 2 + 6 } do
		new("Frame", { Name = "Line", BackgroundColor3 = Color3.fromRGB(164, 150, 255), Size = px(WIDE / 2 - w / 2 - 6, 3), Position = px(x, y + 21), Parent = area }, { Kit.corner(2) })
	end
	return block(Color3.fromRGB(74, 52, 190), { Name = "Heading", Look = "plate", Size = px(w, 44), Position = px(WIDE / 2 - w / 2, y), Radius = 13, Stroke = 3, Parent = area }, { text(t, 27, { Size = UDim2.fromScale(1, 1), ZIndex = 2 }) })
end

function M.build(ctx: any): any
	local s = ctx.s
	table.clear(M.live)
	local w: any = Kit.window("SHOP", "Cart", T.Purple, 916, 590)
	-- the four sections as buttons: the page glides to them
	local row = new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), Position = px(0, -4), Parent = w.body }, { Kit.list(10, true, Enum.HorizontalAlignment.Center) })
	for i, n in M.Tabs do
		local col = ({ Coins = T.Orange, Gems = T.Blue, Passes = T.Pink, Boosts = T.Green } :: any)[n]
		local b = Kit.button(n, col, { Size = UDim2.new(0.25, -10, 0, 42), TextSize = 20, LayoutOrder = i, Parent = row }, function() ctx.jump(n) end)
		b:SetAttribute("Sound", "tab")
	end
	local floor = block(NAVY, { Name = "Floor", Look = "flat", Size = UDim2.new(1, 0, 1, -48), Position = px(0, 48), Radius = 13, Stroke = 4, Parent = w.body })
	local area = Kit.scroll({ Name = "Page", Size = UDim2.new(1, -8, 1, -10), Position = px(4, 5), AutomaticCanvasSize = Enum.AutomaticSize.None, ScrollBarThickness = 10, ScrollBarImageColor3 = Color3.fromRGB(164, 150, 255), Parent = floor })
	local pad = area:FindFirstChildOfClass("UIPadding")
	pad.PaddingLeft, pad.PaddingTop = UDim.new(0, 14), UDim.new(0, 0)
	w.scroll, w.sections, w.heads = area, {}, {}
	local y = 12
	local function pass(key: string): any
		for _, p in Config.Passes do if p.key == key then return p end end
		return nil
	end
	local function buyPass(p: any): () -> () return function() if not s.passes[p.key] and p.id ~= 0 then ctx.act("Pass", p.key) end end end
	local function buy(p: any): () -> () return function() if p.id ~= 0 then ctx.act("Product", p.key) end end end

	local st = pass("Starter")
	main(area, y, 206, Color3.fromRGB(255, 60, 120), { icon = st.icon, title = st.name, text = st.text, price = st.robux, own = s.passes.Starter, tag = "Best Deal", click = buyPass(st) })
	y += 206 + 22

	for _, kind in { "Coins", "Gems" } do
		w.sections[kind] = y - 8
		w.heads[kind] = heading(area, kind, y)
		y += 60
		local field, unit = string.lower(kind), if kind == "Coins" then "Coin" else "Gem"
		local function many(p: any): string return "+" .. (if kind == "Coins" then L.fmt(p.coins * L.scale(s)) else L.comma(p.gems)) end
		for _, p in Config.Products do
			if (p :: any)[field] and p.main then
				main(area, y, 196, if kind == "Coins" then Color3.fromRGB(255, 150, 0) else Color3.fromRGB(112, 60, 255), { icon = p.icon, title = p.name, amount = many(p), unit = unit, price = p.robux, tag = p.tag, click = buy(p) })
			end
		end
		y += 196 + 32
		local i = 0
		for _, p in Config.Products do
			if (p :: any)[field] and not p.main then
				i += 1
				small(area, i, y, if kind == "Coins" then GOLD else SKY, { icon = p.icon, amount = many(p), unit = unit, price = p.robux, tag = p.tag, click = buy(p) })
			end
		end
		y += 246 + 24
	end

	w.sections.Passes = y - 8
	w.heads.Passes = heading(area, "Passes", y)
	y += 60
	local i = 0
	for _, p in Config.Passes do
		if p.key ~= "Starter" then
			local cw, ch = (WIDE - GAP) / 2, 142
			local x, cy = (i % 2) * (cw + GAP), y + i // 2 * (ch + GAP)
			i += 1
			local c = card(area, x, cy, cw, ch, PASS[p.key] or T.Blue, 72, 84)
			text(p.name, 25, { Size = px(cw - 28, 30), Position = px(14, 6), TextXAlignment = LEFT, ZIndex = 4, Parent = c })
			icon(p.icon, { Name = "Pic", Size = px(94, 94), Position = px(23, 38), ZIndex = 3, Parent = c })
			if p.badge then text(p.badge, 30, { Size = px(60, 32), Position = px(80, 104), TextColor3 = Color3.fromRGB(255, 226, 60), ZIndex = 4, Parent = c }) end
			text(p.text, 18, { Size = px(cw - 160, 44), Position = px(148, 37), TextWrapped = true, ZIndex = 4, Parent = c })
			price(c, p.robux, s.passes[p.key] == true, false, px(cw - 164, 48), px(150, 84), 27, buyPass(p))
		end
	end
	y += math.ceil(i / 2) * (142 + GAP) + 12

	w.sections.Boosts = y - 8
	w.heads.Boosts = heading(area, "Boosts", y)
	y += 78
	i = 0
	for _, p in Config.Products do
		if p.boosts then
			i += 1
			small(area, i, y, BOOST[p.key], { icon = p.icon, title = p.name, amount = p.text, price = p.robux, tag = p.tag, click = buy(p) })
		end
	end
	y += 246 + GAP
	for n, b in Config.Boosts do
		local left = (s.boosts[b.id] or 0) - ctx.now
		small(area, n, y, BOOST[b.id], { icon = b.icon, title = b.name, amount = if left > 0 then "Active " .. L.clock(left) else "10 minutes", price = b.cost, gems = true, click = function() ctx.act("Boost", b.id) end })
	end
	y += 246 + 16
	area.CanvasSize = px(0, y)
	return w
end
-- the starter pack alone, on a window of its own: slides in after two minutes of playing (client/Main, `offer`).
-- w.pops: the things that pop up one after another when the window has arrived
function M.offer(ctx: any): any
	local s = ctx.s
	table.clear(M.live)
	local st: any = nil
	for _, p in Config.Passes do if p.key == "Starter" then st = p end end
	local w: any = Kit.window("STARTER PACK", "StarterPack", Color3.fromRGB(255, 60, 120), 800, 512)
	w.pops = {}
	local function pop(o: any): any
		table.insert(w.pops, new("UIScale", { Name = "Pop", Parent = o }))
		return o
	end
	-- left: the present in front of turning rays
	local side, tall = 318, 408
	local c = block(Color3.fromRGB(255, 150, 0), { Name = "Show", Look = "plate", Size = px(side, tall), Radius = 13, Stroke = 5, Parent = w.body })
	local rays = icon("Rays", { Name = "Rays", Size = px(900, 900), AnchorPoint = Vector2.new(0.5, 0.5), Position = px(side / 2 - 5, 174), ImageTransparency = 0.18 })
	new("CanvasGroup", { Name = "Shine", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -10, 1, -10), Position = px(5, 5), Parent = c }, { Kit.corner(9), rays })
	local at = px(side / 2, 184)
	local pic = icon(st.icon, { Name = "Pic", Size = px(286, 286), AnchorPoint = Vector2.new(0.5, 0.5), Position = at, ZIndex = 3, Parent = c })
	table.insert(M.live, { rays = rays, pic = pic, at = at })
	pop(pic)
	text("Only once per player!", 23, { Size = px(side - 20, 34), Position = px(10, tall - 46), ZIndex = 4, Parent = c })
	tag(w.root, "Best Deal", 460, 21, 178)
	-- right: what is inside
	local x, wide, h = side + 18, 768 - side - 18, 90
	local function line(i: number, col: Color3): any
		return pop(block(col, { Name = "Line" .. i, Look = "plate", Studs = 24, Size = px(wide, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = px(x + wide / 2, (i - 1) * (h + 12) + h / 2), Radius = 13, Stroke = 4, Parent = w.body }))
	end
	for i, o in { { "Gem", "+" .. L.comma(st.gems) .. " Gems", SKY }, { "Coin", "+" .. L.fmt(st.coins * L.scale(s)) .. " Coins", GOLD } } :: { any } do
		local l = line(i, o[3])
		icon(o[1], { Size = px(74, 74), Position = px(14, 8), ZIndex = 3, Parent = l })
		text(o[2], fit(o[2], 38, wide - 116), { Size = px(wide - 116, h), Position = px(102, 0), TextXAlignment = LEFT, ZIndex = 4, Parent = l })
	end
	local l = line(3, T.Purple)
	for i, n in { "PotionCoins", "PotionLuck", "PotionDamage", "PotionSpeed" } do icon(n, { Size = px(60, 60), Position = px(10 + (i - 1) * 54, 14), ZIndex = 3, Parent = l }) end
	text("All boosts", 27, { Size = px(wide - 246, 34), Position = px(238, 12), TextXAlignment = LEFT, ZIndex = 4, Parent = l })
	text("for 1 hour", 23, { Size = px(wide - 246, 30), Position = px(238, 46), TextXAlignment = LEFT, ZIndex = 4, Parent = l })
	local buy = pop(new("Frame", { Name = "Deal", BackgroundTransparency = 1, Size = px(wide, 90), AnchorPoint = Vector2.new(0.5, 0.5), Position = px(x + wide / 2, tall - 45), Parent = w.body }))
	price(buy, st.robux, s.passes.Starter == true, false, UDim2.fromScale(1, 1), px(0, 0), 46, function() if not s.passes.Starter and st.id ~= 0 then ctx.act("Pass", "Starter") end end)
	local b: any = buy:FindFirstChild("Buy")
	b.AnchorPoint, b.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5) -- it grows from its middle under the mouse
	return w
end
return M
