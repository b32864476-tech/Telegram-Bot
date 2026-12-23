--!strict
-- All windows. Windows[name](ctx) -> Kit.Window. ctx = { s = state, act = function(name, ...), data, logic, now, ui = local view state, redraw }
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local Config = require(Shared.Config)
local L = require(Shared.Logic)
local Mut = require(Shared.Mutations)
local T = Kit.T
local new, text, icon, block, button = Kit.new, Kit.text, Kit.icon, Kit.block, Kit.button
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local W = {}
local px, sc = UDim2.fromOffset, UDim2.fromScale

local function tierColor(t: number): Color3
	return if t == 3 then T.Pink elseif t == 2 then T.Yellow else T.Cell
end
local function plural(n: number, s: string): string return n .. " " .. s .. (if n == 1 then "" else "s") end

-- square pet card
function W.petCard(ctx: any, p: any, click: (() -> ())?, props: any?): any
	local d = L.pet(p.id)
	local col = T.Rarity[d.rarity]
	local c = block(if p.mut then (Mut.get(p.mut) :: any).low:Lerp(T.Ink, 0.45) elseif p.tier > 1 then tierColor(p.tier) else Kit.shade(col, 0.55), { Class = "TextButton", Text = "", AutoButtonColor = false, Radius = 10, Stroke = 4 })
	for k, v in props or {} do c[k] = v end
	Kit.scene(d.world, 13).Parent = c
	Kit.rarity(d.rarity, 13, { Size = px(91, 21), Position = UDim2.new(0.5, -45, 1, -27), ZIndex = 5, Parent = c })
	icon("pet_" .. Mut.key(p.id, p.mut, p.tier), { Size = UDim2.new(1, -8, 1, -46), Position = px(4, 6), ZIndex = 2, Parent = c })
	Kit.power(L.fmt(L.petPower(p)), 16, { Size = px(80, 23), Position = UDim2.new(0.5, -40, 1, -51), ZIndex = 4, Parent = c })
	local label = Mut.label(p.mut, p.tier)
	if label then Kit.shine(text(label, Kit.fit(label, 14, 92), { Name = "Mutation", Size = UDim2.new(1, -8, 0, 18), Position = px(6, 3), TextXAlignment = LEFT, ZIndex = 3, Parent = c }), Mut.look(p.mut, p.tier) :: string) end
	if p.size then text(string.upper(p.size), 13, { Name = "Size", Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 1, -70), TextXAlignment = RIGHT, ZIndex = 4, Parent = c }) end
	if p.eq then
		new("Frame", { BackgroundColor3 = T.Green, Size = px(26, 26), Position = UDim2.new(1, -30, 0, 4), ZIndex = 4, Parent = c }, { Kit.corner(8), Kit.stroke(3), new("Frame", { BackgroundColor3 = T.Text, Size = px(12, 12), Position = px(7, 7), ZIndex = 5 }, { Kit.corner(4) }) })
	end
	if p.lock then icon("Lock", { Size = px(26, 26), Position = px(4, if label then 22 else 4), ZIndex = 4, Parent = c }) end
	if click and Kit.press then Kit.press(c); Kit.click(c, click) end
	return c
end

-- names stand in two lines on small cards: the longer word decides how large the letters are
local function LONG(name: string): string
	local a, b = string.match(name, "^(%S+)%s(.+)$")
	if not a then return name end
	return if #a > #b then a else b :: string
end
function W.Inventory(ctx)
	local s = ctx.s
	local w = Kit.window("PETS", "Backpack", T.Orange, 920, 570)
	local sel
	for _, p in s.pets do
		if p.uid == ctx.ui.pet then sel = p end
	end
	sel = sel or s.pets[1]
	local list = table.clone(s.pets)
	table.sort(list, function(a, b)
		if (a.eq == true) ~= (b.eq == true) then return a.eq == true end
		local x, y = L.petPower(a), L.petPower(b)
		return if x == y then a.uid < b.uid else x > y
	end)
	local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -290, 0, 44), Parent = w.body })
	text(#L.team(s) .. "/" .. L.slots(s) .. " equipped", 19, { Size = UDim2.new(0, 160, 1, 0), TextXAlignment = LEFT, Position = px(6, 0), Parent = top })
	button("+", T.Yellow, { Size = px(42, 40), Position = px(166, 1), TextSize = 27, Parent = top }, function() ctx.open("Slots") end)
	text(#s.pets .. "/" .. L.storage(s) .. " stored", 21, { Size = UDim2.new(0, 170, 1, 0), Position = px(228, 0), TextColor3 = T.Dim, TextXAlignment = LEFT, Parent = top })
	button("Equip Best", T.Green, { Size = px(170, 42), Position = UDim2.new(1, -176, 0, 0), TextSize = 21, Parent = top }, function() ctx.act("Best") end)
	local grid = Kit.scroll({ Size = UDim2.new(1, -290, 1, -54), Position = px(0, 54), Parent = w.body }, { Kit.grid(103, 136, 10) })
	for i, p in list do
		W.petCard(ctx, p, function() ctx.ui.pet = p.uid; ctx.redraw() end, { LayoutOrder = i, Parent = grid })
	end
	if #list == 0 then text("Hatch your first egg to get a pet!", 24, { Position = sc(0, 0.4), Size = UDim2.new(1, -290, 0, 40), Parent = w.body }) end
	if sel then
		local d = L.pet(sel.id)
		local side = block(T.Panel2, { Size = UDim2.new(0, 274, 1, 0), Position = UDim2.new(1, -274, 0, 0), Radius = 16, Parent = w.body })
		block(Kit.shade(T.Rarity[d.rarity], 0.5), { Size = UDim2.new(1, -24, 0, 160), Position = px(12, 12), Radius = 14, Parent = side }, { Kit.scene(d.world, 13), icon("pet_" .. Mut.key(sel.id, sel.mut, sel.tier), { Size = px(150, 150), Position = UDim2.new(0.5, -75, 0, 4), ZIndex = 2 }) })
		local label = Mut.label(sel.mut, sel.tier)
		if label then Kit.shine(text(label, Kit.fit(label, 24, 240), { Name = "Mutation", Position = px(8, 144), Size = UDim2.new(1, -16, 0, 30), ZIndex = 5, Parent = side }), Mut.look(sel.mut, sel.tier) :: string) end
		Kit.rare(text(d.name, Kit.fit(d.name, 21, 250), { Position = px(8, 178), Size = UDim2.new(1, -16, 0, 26), Parent = side }), d.rarity)
		Kit.rarity(d.rarity, 18, { Size = px(120, 34), Position = px(12, 230), Parent = side })
		Kit.power(L.fmt(L.petPower(sel)), 21, { Size = px(120, 34), Position = px(142, 230), Parent = side })
		if sel.size then text(string.upper(sel.size), 20, { Name = "Size", Position = px(20, 18), Size = px(234, 24), TextXAlignment = RIGHT, ZIndex = 5, Parent = side }) end
		block(Kit.shade(T.Teal, 0.6), { Size = UDim2.new(1, -24, 0, 54), Position = px(12, 272), Radius = 10, Stroke = 3, Parent = side }, { text(L.boostText(sel), 17, { Size = UDim2.new(1, -12, 1, 0), Position = px(6, 0), TextWrapped = true, TextColor3 = Color3.fromRGB(150, 255, 232), ZIndex = 2 }) })
		button(if sel.eq then "Unequip" else "Equip", if sel.eq then T.Grey else T.Green, { Size = UDim2.new(1, -24, 0, 46), Position = px(12, 336), Parent = side }, function() ctx.act("Equip", sel.uid) end)
		button(if sel.lock then "Unlock" else "Lock", T.Blue, { Size = UDim2.new(0.5, -17, 0, 40), Position = px(12, 390), TextSize = 19, Parent = side }, function() ctx.act("Lock", sel.uid) end)
		button(if ctx.ui.sure == sel.uid then "Sure?" else "Delete", T.Red, { Size = UDim2.new(0.5, -17, 0, 40), Position = UDim2.new(0.5, 5, 0, 390), TextSize = 19, Parent = side }, function()
			if ctx.ui.sure == sel.uid then ctx.ui.sure = nil; ctx.act("Delete", sel.uid) else ctx.ui.sure = sel.uid; ctx.redraw() end
		end)
	end
	return w
end

W.Shop = require(script.Parent.Shop).build
W.Starter = require(script.Parent.Shop).offer
local Rewards = require(script.Parent.Rewards)
W.Daily, W.Quests, W.Goals = Rewards.Daily, Rewards.Quests, Rewards.Goals

function W.Upgrades(ctx)
	local s = ctx.s
	local w = Kit.window("UPGRADES", "Bolt", T.Blue, 860, 540)
	local area = Kit.scroll({ Parent = w.body }, { Kit.grid(398, 132, 13) })
	for i, u in Config.Upgrades do
		local lvl = L.level(s, u.id)
		local max = lvl >= u.max
		local c = block(T.Panel2, { LayoutOrder = i, Radius = 16, Parent = area })
		block(T.Cell, { Size = px(104, 104), Position = px(14, 14), Radius = 14, Parent = c }, { icon(u.icon, { Size = px(74, 74), Position = px(15, 15), ZIndex = 2 }) })
		text(u.name, 24, { Position = px(130, 10), Size = px(260, 28), TextXAlignment = LEFT, Parent = c })
		text(u.text .. " per level", 17, { Position = px(130, 38), Size = px(260, 22), TextXAlignment = LEFT, TextColor3 = T.Dim, Parent = c })
		Kit.bar(lvl / u.max, T.Blue, lvl .. "/" .. u.max, { Size = px(116, 34), Position = px(132, 78), Parent = c })
		button(if max then "Max" else L.fmt(L.upgradeCost(u.id, lvl)), if max then T.Grey elseif (if u.coins then s.coins else s.gems) >= L.upgradeCost(u.id, lvl) then T.Green else T.Red, { Size = px(128, 48), Position = px(258, 70), Icon = if max then nil elseif u.coins then "Coin" else "Gem", TextSize = 22, Parent = c }, function() if not max then ctx.act("Upgrade", u.id) end end)
	end
	return w
end

-- more equipped pets: one slot at a time for coins, or three at once for Robux
function W.Slots(ctx)
	local s = ctx.s
	local w = Kit.window("PET SLOTS", "Paw", T.Purple, 680, 470)
	local n = L.slots(s)
	text("You can equip " .. n .. " pets at once", 23, { Position = px(0, 2), Parent = w.body })
	local lvl, u = L.level(s, "slots"), L.upgrade("slots")
	local max = lvl >= u.max
	local cost = L.upgradeCost("slots", lvl)
	local pass
	for _, p in Config.Passes do
		if p.key == "Slots3" then pass = p end
	end
	local own = s.passes.Slots3
	local function card(x: number, title: string, sub: string, col: Color3): any
		return block(Kit.shade(col, 0.5), { Studs = 30, Size = px(306, 318), Position = px(x, 40), Radius = 18, Parent = w.body }, {
			icon("Paw", { Size = px(108, 108), Position = px(99, 24) }), text(title, 30, { Position = px(0, 146) }), text(sub, 19, { Position = px(0, 184), TextColor3 = T.Dim }),
		})
	end
	local a = card(8, "+1 Slot", if max then "All coin slots bought" else "Bought " .. lvl .. " of " .. u.max, T.Yellow)
	button(if max then "Max" else L.fmt(cost), if max then T.Grey elseif s.coins >= cost then T.Green else T.Red, { Size = px(266, 66), Position = px(20, 232), Icon = if max then nil else "Coin", TextSize = 28, Parent = a }, function() if not max then ctx.act("Upgrade", "slots") end end)
	local b = card(332, "+3 Slots", "Stays forever", T.Purple)
	button(if own then "Owned" else tostring(pass.robux), if own then T.Grey else T.Green, { Size = px(266, 66), Position = px(20, 232), Icon = if own then nil else "Robux", TextSize = 28, Parent = b }, function() if not own and pass.id ~= 0 then ctx.act("Pass", "Slots3") end end)
	return w
end

function W.Fusion(ctx)
	local s = ctx.s
	local w = Kit.window("FUSION LAB", "PotionDamage", T.Teal, 900, 560)
	text("5 equal pets  =  1 Golden (x3).   5 Golden  =  1 Rainbow (x8)", 20, { TextColor3 = T.Dim, Parent = w.body })
	local area = Kit.scroll({ Size = UDim2.new(1, 0, 1, -38), Position = px(0, 38), Parent = w.body }, { Kit.grid(420, 128, 12) })
	local seen, rows = {}, {}
	for _, p in s.pets do
		local k = p.id .. p.tier
		if not seen[k] and p.tier < 3 then seen[k] = true; table.insert(rows, { id = p.id, tier = p.tier, n = L.count(s, p.id, p.tier) }) end
	end
	table.sort(rows, function(a, b) return if a.n == b.n then a.id .. a.tier < b.id .. b.tier else a.n > b.n end)
	for i, r in rows do
		local d, ok = L.pet(r.id), r.n >= Config.FuseCount
		local c = block(T.Panel2, { LayoutOrder = i, Radius = 16, Parent = area })
		block(if r.tier == 2 then Kit.shade(T.Yellow, 0.7) else T.Cell, { Size = px(100, 100), Position = px(14, 14), Radius = 14, Parent = c }, { Kit.scene(d.world, 13), icon("pet_" .. Mut.key(r.id, nil, r.tier), { Size = px(92, 92), Position = px(4, 4), ZIndex = 2 }) })
		Kit.rare(text(d.name, Kit.fit(d.name, 21, 284), { Position = px(126, 10), Size = px(290, 28), TextXAlignment = LEFT, Parent = c }), d.rarity)
		text("Makes " .. Config.Tiers[r.tier + 1].name, 17, { Position = px(126, 38), Size = px(280, 22), TextXAlignment = LEFT, TextColor3 = tierColor(r.tier + 1), Parent = c })
		Kit.bar(r.n / Config.FuseCount, T.Teal, r.n .. "/" .. Config.FuseCount, { Size = px(126, 34), Position = px(128, 76), Parent = c })
		button("Fuse", if ok then T.Green else T.Grey, { Size = px(136, 48), Position = px(268, 68), Parent = c }, function() ctx.act("Fuse", r.id, r.tier) end)
	end
	if #rows == 0 then text("No pets to fuse yet", 26, { Position = sc(0, 0.45), Parent = w.body }) end
	return w
end

function W.Index(ctx)
	local s = ctx.s
	local w = Kit.window("PET INDEX", "Book", T.Purple, 920, 570)
	local wid = ctx.ui.world or 1
	local names = {}
	for _, x in ctx.data.worlds do table.insert(names, x.name) end
	Kit.tabs(names, names[wid], T.Purple, function(n) ctx.ui.world = table.find(names, n); ctx.redraw() end).Parent = w.body
	local area = Kit.scroll({ Size = UDim2.new(1, 0, 1, -110), Position = px(0, 56), Parent = w.body }, { Kit.grid(164, 180, 10) })
	local got, all = 0, 0
	for i, d in ctx.data.pets do
		local has = s.index[d.id .. 1] or s.index[d.id .. 2] or s.index[d.id .. 3]
		all += 1
		if has then got += 1 end
		if d.world == wid then
			local col = T.Rarity[d.rarity]
			local c = block(if has then Kit.shade(col, 0.5) else T.Panel2, { Studs = 30, LayoutOrder = i, Radius = 14, Parent = area })
			if has then
				Kit.scene(d.world, 11, { Size = UDim2.new(1, -8, 0, 88), Position = px(4, 4), Parent = c })
				icon("pet_" .. d.id, { Size = px(92, 86), Position = px(36, 4), ZIndex = 2, Parent = c })
				Kit.rare(text((string.gsub(d.name, " ", "\n", 1)), Kit.fit(LONG(d.name), 17, 154), { Position = px(3, 90), Size = UDim2.new(1, -6, 0, 38), Parent = c }), d.rarity)
				text(d.boost.title .. " +" .. d.boost.value .. "%", 14, { Position = px(2, 126), Size = UDim2.new(1, -4, 0, 18), TextColor3 = Color3.fromRGB(150, 255, 232), Parent = c })
			else
				text("?", 68, { Position = px(0, 18), TextColor3 = T.Grey, Parent = c })
				text("Not found", 15, { Position = px(0, 110), TextColor3 = T.Dim, Parent = c })
			end
			Kit.rarity(d.rarity, 15, { Size = px(124, 25), Position = UDim2.new(0.5, -62, 1, -31), ZIndex = 3, Parent = c })
		end
	end
	-- a present for every ten different pets, and more coins forever
	local goal = math.min((s.book + 1) * Config.Book.every, all)
	local ready, over = L.bookReady(s), s.book * Config.Book.every >= all
	Kit.bar(if over then 1 else got / goal, if ready then T.Green else T.Purple, math.min(got, goal) .. " / " .. goal .. " pets", { Size = px(340, 40), Position = UDim2.new(0, 4, 1, -44), Parent = w.body })
	text("+" .. math.floor((s.book + (if over then 0 else 1)) * Config.Book.coins * 100 + 0.5) .. "% coins", 20, { Size = px(150, 40), Position = UDim2.new(0, 356, 1, -44), TextXAlignment = LEFT, TextColor3 = Color3.fromRGB(255, 226, 90), Parent = w.body })
	icon("Gem", { Size = px(38, 38), Position = UDim2.new(0, 520, 1, -43), Parent = w.body })
	text(tostring(Config.Book.gems), 20, { Size = px(60, 40), Position = UDim2.new(0, 562, 1, -44), TextXAlignment = LEFT, Parent = w.body })
	button(if ready then "Claim" elseif over then "All found" else "Find " .. goal - got .. " more", if ready then T.Green else T.Grey, { Name = "Book", Size = px(230, 46), Position = UDim2.new(1, -234, 1, -47), TextSize = 21, Parent = w.body }, function() if ready then ctx.act("Book") end end)
	return w
end

function W.Rebirth(ctx)
	local s = ctx.s
	local cost = L.rebirthCost(s.rebirths)
	local w = Kit.window("REBIRTH", "Rebirth", T.Pink, 940, 570)
	local function side(x: number, title: string, n: number, col: Color3)
		block(Kit.shade(col, 0.5), { Studs = 30, Size = px(300, 214), Position = px(x, 10), Radius = 16, Parent = w.body }, {
			text(title, 24, { Position = px(0, 12), TextColor3 = T.Dim }), icon("Rebirth", { Size = px(88, 88), Position = px(106, 42) }),
			text(plural(n, "rebirth"), 28, { Position = px(0, 136) }), text("+" .. n * 50 .. "% coins", 24, { Position = px(0, 170), TextColor3 = T.Yellow }),
		})
	end
	side(96, "Now", s.rebirths, T.Grey)
	side(512, "After", s.rebirths + 1, T.Purple)
	icon("WheelArrow", { Name = "Arrow", Size = px(60, 71), Position = px(424, 82), Rotation = -90, Parent = w.body })
	text("Your coins reset. Pets, gems and zones stay with you.", 19, { Position = px(0, 246), TextColor3 = T.Dim, Parent = w.body })
	Kit.bar(s.coins / cost, T.Yellow, L.fmt(s.coins) .. " / " .. L.fmt(cost) .. " coins", { Size = px(716, 46), Position = px(96, 292), Parent = w.body })
	button("Rebirth", if s.coins >= cost then T.Green else T.Grey, { Size = px(340, 78), Position = UDim2.new(0.5, -170, 0, 366), TextSize = 32, Parent = w.body }, function() ctx.act("Rebirth") end)
	return w
end

function W.Gifts(ctx)
	local s = ctx.s
	local w = Kit.window("FREE GIFTS", "Gift", T.Green, Rewards.Size[1], Rewards.Size[2])
	local grid = new("Frame", { BackgroundTransparency = 1, Size = sc(1, 1), Parent = w.body }, { Kit.grid(266, 226, 14) })
	for i, g in Config.Gifts do
		local done, left = s.gifts[tostring(i)], g.min * 60 - ctx.session
		local ready = not done and left <= 0
		local c = block(if ready then Kit.shade(T.Pink, 0.55) else T.Panel2, { Studs = 30, LayoutOrder = i, Radius = 16, Parent = grid })
		icon("Gift", { Size = px(96, 96), Position = px(85, 14), Parent = c })
		local parts = {}
		if g.coins and g.coins > 0 then table.insert(parts, L.fmt(g.coins * L.scale(s)) .. " coins") end
		if g.boost then table.insert(parts, "2x " .. g.boost) end
		if g.gems > 0 then table.insert(parts, g.gems .. " gems") end
		text(table.concat(parts, " + "), 18, { Position = px(4, 118), Size = UDim2.new(1, -8, 0, 24), Parent = c })
		button(if done then "Claimed" elseif ready then "Claim" else L.clock(left), if ready then T.Green else T.Grey, { Size = UDim2.new(1, -28, 0, 50), Position = px(14, 158), TextSize = 23, Parent = c }, function() ctx.act("Gift", i) end)
	end
	return w
end

function W.Teleport(ctx)
	local s = ctx.s
	local w = Kit.window("TELEPORT", "Globe", T.Blue, 940, 570)
	local wid = ctx.ui.world or s.world
	local names = {}
	for _, x in ctx.data.worlds do table.insert(names, x.name) end
	Kit.tabs(names, names[wid], T.Blue, function(n) ctx.ui.world = table.find(names, n); ctx.redraw() end).Parent = w.body
	local world = ctx.data.worlds[wid]
	text(world.tag, 19, { Position = px(0, 52), TextColor3 = T.Dim, Parent = w.body })
	local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -84), Position = px(0, 84), Parent = w.body }, { Kit.grid(446, 186, 14) })
	for i, z in world.zones do
		local open = s.unlocked[wid .. "" .. i]
		local col = Color3.fromHex(z.color)
		local c = block(if open then Kit.shade(col, 0.62) else T.Panel2, { Studs = 30, LayoutOrder = i, Radius = 18, Parent = grid })
		icon("egg_W" .. wid .. "E" .. i, { Size = px(150, 160), Position = px(10, 12), ZIndex = 2, Parent = c })
		if not open then icon("Lock", { Size = px(62, 62), Position = px(98, 100), ZIndex = 3, Parent = c }) end
		text(z.name, 28, { Position = px(172, 16), Size = px(266, 34), TextXAlignment = LEFT, ZIndex = 2, Parent = c })
		text("Zone " .. i .. "  -  egg " .. L.fmt(ctx.data.eggs[(wid - 1) * 4 + i].price), 18, { Position = px(172, 52), Size = px(266, 24), TextXAlignment = LEFT, ZIndex = 2, Parent = c })
		button(if open then "Go" else L.fmt(L.zonePrice(wid, i)), if open then T.Green elseif s.coins >= L.zonePrice(wid, i) then T.Yellow else T.Red, { Size = px(256, 58), Position = px(174, 108), TextSize = 26, ZIndex = 2, Icon = if open then nil else "Coin", Parent = c }, function() ctx.act(if open then "Travel" else "Unlock", wid, i) end)
	end
	return w
end

-- the way into a closed zone: opened with E next to its border
function W.Zone(ctx)
	local s = ctx.s
	local at = ctx.ui.gate or { s.world, 1 }
	local wid, i = at[1], at[2]
	local z = ctx.data.worlds[wid].zones[i]
	local price, open = L.zonePrice(wid, i), s.unlocked[wid .. "" .. i] == true
	local col = Color3.fromHex(z.color)
	local w = Kit.window(string.upper(z.name), "Lock", col, 620, 430)
	local card = block(Kit.shade(col, 0.62), { Studs = 30, Size = UDim2.new(1, 0, 0, 218), Radius = 18, Parent = w.body })
	icon("egg_W" .. wid .. "E" .. i, { Size = px(180, 192), Position = px(14, 13), ZIndex = 2, Parent = card })
	text("Open this zone to get:", 24, { Position = px(212, 20), Size = px(340, 30), TextXAlignment = LEFT, ZIndex = 2, Parent = card })
	for k, line in { "New egg with new pets", "Stronger enemies", "More coins from everything" } do
		text(line, 20, { Position = px(212, 28 + k * 38), Size = px(340, 28), TextXAlignment = LEFT, TextColor3 = Color3.fromRGB(255, 236, 150), ZIndex = 2, Parent = card })
	end
	local can = s.coins >= price
	text(if open then "This zone is open" elseif can then "You have enough coins!" else "You need " .. L.fmt(price - s.coins) .. " more coins", 20, { Position = px(0, 228), Size = UDim2.new(1, 0, 0, 28), TextColor3 = if can or open then Color3.fromRGB(150, 255, 150) else Color3.fromRGB(255, 170, 160), Parent = w.body })
	if not open then
		button(L.fmt(price), if can then T.Green else T.Red, { Size = px(300, 66), Position = UDim2.new(0.5, -150, 0, 264), Icon = "Coin", TextSize = 30, Parent = w.body }, function() ctx.act("Unlock", wid, i) end)
	end
	return w
end

function W.Settings(ctx)
	local s = ctx.s
	local w = Kit.window("SETTINGS", "Gear", T.Grey, 640, 100 + #Config.Settings * 69 + 64) -- as high as its lines
	local area = new("Frame", { BackgroundTransparency = 1, Size = sc(1, 1), Parent = w.body }, { Kit.list(9) })
	do -- a code: type it and take the present
		local r = block(T.Panel2, { Name = "Codes", Size = UDim2.new(1, -8, 0, 64), LayoutOrder = 100, Radius = 14, Parent = area })
		icon("Ticket", { Size = px(50, 50), Position = px(12, 7), Parent = r })
		local hole = block(Color3.fromRGB(36, 14, 58), { Name = "Hole", Size = px(360, 46), Position = px(74, 9), Radius = 10, Stroke = 3, Parent = r })
		local box = new("TextBox", { Name = "Box", BackgroundTransparency = 1, Text = ctx.ui.code or "", PlaceholderText = "Enter code", PlaceholderColor3 = Color3.fromRGB(190, 176, 226), TextColor3 = T.Text, FontFace = T.Face, TextSize = 24, ClearTextOnFocus = false, Size = sc(1, 1), ZIndex = 3, Parent = hole }, { Kit.stroke(2.5, nil, true) })
		if Kit.press then box:GetPropertyChangedSignal("Text"):Connect(function() ctx.ui.code = box.Text end) end
		button("Redeem", T.Green, { Name = "Redeem", Size = px(136, 46), Position = UDim2.new(1, -148, 0, 9), TextSize = 21, Parent = r }, function() ctx.act("Code", box.Text) end)
	end
	for i, o in Config.Settings do
		local on = s.settings[o.id]
		local r = block(T.Panel2, { Size = UDim2.new(1, -8, 0, 60), LayoutOrder = i, Radius = 14, Parent = area })
		text(o.name, 23, { Size = UDim2.new(1, -160, 1, 0), Position = px(18, 0), TextXAlignment = LEFT, Parent = r })
		if type(on) == "number" then -- ten steps: tap one of them, or use - and +
			local n = math.floor(on * 10 + 0.5)
			local function set(k: number) ctx.act("Setting", o.id, math.clamp(k, 0, 10) / 10) end
			button("-", T.Orange, { Size = px(48, 44), Position = UDim2.new(1, -352, 0, 8), TextSize = 28, Parent = r }, function() set(n - 1) end)
			for q = 1, 10 do
				local step = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = if q <= n then T.Green else T.Ink, Size = px(16, 34), Position = UDim2.new(1, -294 + (q - 1) * 21, 0, 13), Parent = r }, { new("UICorner", { CornerRadius = UDim.new(0, 5) }), Kit.stroke(2) })
				if Kit.press then Kit.click(step, function() set(q) end) end
			end
			button("+", T.Green, { Size = px(48, 44), Position = UDim2.new(1, -60, 0, 8), TextSize = 28, Parent = r }, function() set(n + 1) end)
			continue
		end
		button(if on then "On" else "Off", if on then T.Green else T.Grey, { Size = px(112, 44), Position = UDim2.new(1, -124, 0, 8), Parent = r }, function() ctx.act("Setting", o.id, not on) end)
	end
	return w
end

function W.Wheel(ctx)
	local s = ctx.s
	local w = Kit.window("LUCKY WHEEL", "Wheel", T.Purple, Rewards.Size[1], Rewards.Size[2])
	-- the disc turns, the golden ring, the star and the arrow stay
	local disc = new("Frame", { Name = "Disc", BackgroundTransparency = 1, Size = px(436, 436), Position = px(40, 22), Rotation = ctx.ui.wheel or 0, Parent = w.body }, { icon("WheelDisc", { ZIndex = 1 }) })
	for i, p in Config.Wheel do
		local a = math.rad((i - 1) * 45 - 90)
		new("Frame", { BackgroundTransparency = 1, Size = px(110, 100), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(218 + math.cos(a) * 128, 218 + math.sin(a) * 128), ZIndex = 2, Rotation = (i - 1) * 45, Parent = disc }, { text(p.text, Kit.fit(p.text, 18, 108), { Position = px(-6, 3), Size = px(122, 22), ZIndex = 3 }), icon(p.icon, { Size = px(62, 62), Position = px(24, 28), ZIndex = 3 }) })
	end
	icon("WheelRing", { Size = px(436, 436), Position = px(40, 22), ZIndex = 4, Parent = w.body })
	icon("Rebirth", { Size = px(66, 66), Position = px(225, 206), ZIndex = 5, Parent = w.body })
	icon("WheelArrow", { Name = "Pointer", Size = px(80, 95), Position = px(218, -20), ZIndex = 6, Parent = w.body })
	local free = ctx.now - s.spin >= Config.WheelWait
	text("One free spin", 25, { Position = px(516, 118), Size = px(290, 30), Parent = w.body })
	text("every hour", 25, { Position = px(516, 148), Size = px(290, 30), Parent = w.body })
	text(if free then "Ready now!" else "Next free spin in", 20, { Position = px(516, 192), Size = px(290, 28), TextColor3 = if free then Color3.fromRGB(130, 255, 140) else T.Dim, Parent = w.body })
	button(if free then "Free Spin" else L.clock(Config.WheelWait - (ctx.now - s.spin)), if free then T.Green else T.Grey, { Size = px(274, 80), Position = px(524, 230), TextSize = 28, Parent = w.body }, function() ctx.act("Spin") end)
	local sum = 0
	for _, p in Config.Wheel do sum += p.w end
	text("Best prize: 250 gems, " .. string.format("%.0f%%", 100 * Config.Wheel[8].w / sum), 17, { Position = px(516, 326), Size = px(290, 24), TextColor3 = T.Dim, Parent = w.body })
	return w
end

function W.Leaderboards(ctx)
	local w = Kit.window("LEADERBOARDS", "Trophy", T.Blue, 940, 570)
	local names, short = {}, { "Coins", "Rebirths", "Supporters" }
	for _, b in Config.Boards do table.insert(names, b.id) end
	local tab = ctx.ui.board or 1
	Kit.tabs(short, short[tab], T.Yellow, function(n) ctx.ui.board = table.find(short, n); ctx.redraw() end).Parent = w.body
	local area = Kit.scroll({ Size = UDim2.new(1, 0, 1, -56), Position = px(0, 56), Parent = w.body }, { Kit.list(7) })
	local rows = (ctx.boards or {})[names[tab]] or {}
	for i, r in rows do
		local col = if i == 1 then Color3.fromRGB(214, 152, 20) elseif i == 2 then Color3.fromRGB(136, 148, 172) elseif i == 3 then Color3.fromRGB(168, 96, 44) else T.Panel2
		block(col, { Size = UDim2.new(1, -10, 0, 48), LayoutOrder = i, Radius = 12, Parent = area }, {
			text("#" .. i, 24, { Size = UDim2.new(0, 70, 1, 0), Position = px(6, 0) }), text(r.name, 23, { Size = UDim2.new(0.6, 0, 1, 0), Position = px(84, 0), TextXAlignment = LEFT }),
			text(L.fmt(r.value), 23, { Size = UDim2.new(0, 170, 1, 0), Position = UDim2.new(1, -186, 0, 0), TextXAlignment = RIGHT }),
		})
	end
	if #rows == 0 then text("No players here yet. Be the first!", 24, { Position = sc(0, 0.45), Parent = w.body }) end
	return w
end

-- exact odds: five digits from the first one that is not 0 (rule of Roblox for paid random items)
local function odds(c: number): string
	local p = c * 100
	local s = string.format("%." .. math.clamp(4 - math.floor(math.log10(math.max(p, 1e-9))), 0, 12) .. "f", p)
	if string.find(s, ".", 1, true) then s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "") end
	return s .. "%"
end
-- opens when the player stands at an egg pedestal
function W.Egg(ctx)
	local s = ctx.s
	local e = L.egg(ctx.ui.egg or "W1E1")
	local w = Kit.window(string.upper(e.name), "egg_" .. e.id, Color3.fromHex(e.color), 850, 480)
	local luck = L.boost(s, "luck", e.world, e.zone, ctx.now)
	button(if ctx.ui.odds then "Pets" else "Odds Details", T.Blue, { Size = px(200, 48), Position = UDim2.new(1, -262, 0, 12), TextSize = 21, ZIndex = 4, Parent = w.root }, function() ctx.ui.odds = not ctx.ui.odds; ctx.redraw() end)
	if ctx.ui.odds then
		local function list(title: string, rows: any, x: number, wide: number)
			local box = block(T.Panel2, { Size = px(wide, 334), Position = px(x, 0), Radius = 14, Parent = w.body }, { text(title, 22, { Size = UDim2.new(1, 0, 0, 34), Position = px(0, 4) }) })
			for i, r in rows do
				local y = 38 + (i - 1) * 28
				text(r.name, 19, { Size = UDim2.new(0.6, 0, 0, 26), Position = px(18, y), TextXAlignment = LEFT, Parent = box })
				text(odds(r.chance), 19, { Size = UDim2.new(1, -36, 0, 26), Position = px(18, y), TextXAlignment = RIGHT, Parent = box })
			end
		end
		list("MUTATION OF THE PET", Mut.odds(luck), 0, 470)
		list("SIZE OF THE PET", Mut.sizeOdds(), 484, 334)
		text("Your luck now: x" .. string.format("%.2f", luck) .. ". All odds already include it. Pet, mutation and size are rolled separately. Probabilities are rounded; the total may not equal 100%.", 15, { Size = UDim2.new(1, 0, 0, 44), Position = px(0, 342), TextWrapped = true, Parent = w.body })
		return w
	end
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 282), Parent = w.body }, { Kit.list(10, true, Enum.HorizontalAlignment.Center) })
	for i, c in L.chances(e.id, luck) do
		local d = L.pet(c.id)
		local col = T.Rarity[d.rarity]
		local has = s.index[d.id .. 1]
		block(Kit.shade(col, 0.5), { Studs = 30, Size = px(150, 272), LayoutOrder = i, Radius = 16, Parent = row }, {
			Kit.scene(d.world, 11, { Size = px(142, 112), Position = px(4, 4) }),
			icon("pet_" .. d.id, { Size = px(116, 108), Position = px(17, 6), ZIndex = 2, ImageColor3 = if has then T.Text else Color3.fromRGB(20, 22, 34) }),
			Kit.rare(text((string.gsub(d.name, " ", "\n", 1)), Kit.fit(LONG(d.name), 18, 140), { Position = px(4, 118), Size = UDim2.new(1, -8, 0, 42) }), d.rarity), text(d.boost.text, 14, { Position = px(6, 160), Size = UDim2.new(1, -12, 0, 50), TextWrapped = true, TextColor3 = Color3.fromRGB(150, 255, 232) }),
			text(odds(c.chance), 21, { Position = px(0, 208) }), Kit.rarity(d.rarity, 17, { Size = px(126, 28), Position = UDim2.new(0.5, -63, 1, -35), ZIndex = 3 }),
		})
	end
	local can = s.coins >= e.price
	button(L.fmt(e.price), if can then T.Green else T.Red, { Size = px(250, 66), Position = UDim2.new(0.5, -404, 0, 304), Icon = "Coin", TextSize = 27, Parent = w.body }, function() ctx.act("Hatch", e.id, 1) end)
	button(if s.passes.Triple then "x3   " .. L.fmt(e.price * 3) else "Open 3", if s.passes.Triple then T.Yellow else T.Grey, { Size = px(250, 66), Position = UDim2.new(0.5, -125, 0, 304), TextSize = 27, Parent = w.body }, function() if s.passes.Triple then ctx.act("Hatch", e.id, 3) else ctx.act("Pass", "Triple") end end)
	button(if ctx.ui.auto then "Auto: On" else "Auto Hatch", if ctx.ui.auto then T.Orange else T.Blue, { Size = px(250, 66), Position = UDim2.new(0.5, 154, 0, 304), TextSize = 27, Parent = w.body }, function() ctx.ui.auto = not ctx.ui.auto; if ctx.ui.auto then ctx.act("Hatch", e.id, 1) else ctx.redraw() end end)
	return w
end
return W
