--!strict
-- The window of the Fusion Lab. Empty machine: pick any five pets, see the exact chances and the time. Working: the five pets, a clock, Claim when it is done.
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local Config, L, Mut = require(Shared.Config), require(Shared.Logic), require(Shared.Mutations)
local T = Kit.T
local new, text, icon, block, button = Kit.new, Kit.text, Kit.icon, Kit.block, Kit.button
local px, sc = UDim2.fromOffset, UDim2.fromScale
local LEFT = Enum.TextXAlignment.Left
local M = {}
local ROWS: { any } = { { "Almost the same", T.Blue, "Paw" }, { "Better", T.Green, "Clover" }, { "Much better", T.Orange, "Crown" } }
-- one chance: a coloured plate with studs, a picture, the name and the number in a dark field
local function odd(r: any, value: number?, props: any): any
	local c = block(r[2], { Look = "plate", Studs = 24, Radius = 11, Stroke = 3 })
	for k, v in props do c[k] = v end
	local w, h = c.Size.X.Offset, c.Size.Y.Offset
	local tall = h > 50 -- picture and number under the name
	icon(r[3], { Size = px(34, 34), Position = if tall then px(w / 2 - 50, h - 39) else px(8, h / 2 - 17), ZIndex = 5, Parent = c })
	text(r[1], if tall then 17 else 18, { Size = if tall then px(w, 24) else px(150, h), Position = if tall then px(0, 5) else px(50, 0), TextXAlignment = if tall then Enum.TextXAlignment.Center else LEFT, ZIndex = 5, Parent = c })
	local pill = new("Frame", { BackgroundColor3 = T.Ink, BackgroundTransparency = 0.35, Size = px(70, 28), Position = if tall then px(w / 2 - 10, h - 36) else px(w - 78, h / 2 - 14), ZIndex = 5, Parent = c }, { Kit.corner(8) })
	text(if value then value .. "%" else "?", 20, { Size = sc(1, 1), ZIndex = 6, Parent = pill })
	return c
end

local function key(p: any): string return "pet_" .. Mut.key(p.id, p.mut, p.tier) end
-- a cell with a pet in it; pet = nil: a plus
local function cell(p: any, size: number, props: any): any
	local c = block(if p then Kit.shade(T.Rarity[L.pet(p.id).rarity], 0.55) else T.Cell, { Class = "TextButton", Text = "", AutoButtonColor = false, Size = px(size, size), Radius = 10, Stroke = 3 })
	for k, v in props do c[k] = v end
	if p then
		Kit.scene(L.pet(p.id).world, 11).Parent = c
		icon(key(p), { Size = UDim2.new(1, -4, 1, -4), Position = px(2, 2), ZIndex = 2, Parent = c })
	else
		text("+", size * 0.55, { Size = sc(1, 1), TextColor3 = T.Dim, Parent = c })
	end
	return c
end
function M.build(ctx: any): any
	local s = ctx.s
	if s.fuse.pets then return M.work(ctx) end
	local need = Config.FuseCount
	local w = Kit.window("FUSION LAB", "PotionDamage", T.Teal, 940, 590)
	-- what is picked; a pet that is gone or locked falls out
	local list = table.clone(s.pets)
	table.sort(list, function(a, b)
		if (a.eq == true) ~= (b.eq == true) then return b.eq == true end
		local x, y = L.petPower(a), L.petPower(b)
		return if x == y then a.uid < b.uid else x > y
	end)
	local picked: { any } = {}
	for _, uid in ctx.ui.fuse or {} do
		for _, p in list do if p.uid == uid and not p.lock then table.insert(picked, p) end end
	end
	local function set(pets: { any })
		local ids = {}
		for _, p in pets do table.insert(ids, p.uid) end
		ctx.ui.fuse = ids
		ctx.redraw()
	end
	local function toggle(p: any)
		local i = table.find(picked, p)
		if i then table.remove(picked, i) elseif #picked < need then table.insert(picked, p) else return end
		set(picked)
	end
	-- left: the pets
	local top = new("Frame", { BackgroundTransparency = 1, Size = px(596, 44), Parent = w.body })
	text("Put in any " .. need .. " pets", 23, { Size = px(290, 44), Position = px(6, 0), TextXAlignment = LEFT, Parent = top })
	button("Weakest " .. need, T.Blue, { Size = px(166, 42), Position = px(300, 0), TextSize = 19, Parent = top }, function()
		local weak = {}
		for i = #list, 1, -1 do if not list[i].lock and not list[i].eq and #weak < need then table.insert(weak, list[i]) end end
		set(weak)
	end)
	button("Clear", T.Grey, { Size = px(112, 42), Position = px(476, 0), TextSize = 19, Parent = top }, function() set({}) end)
	local grid = Kit.scroll({ Size = UDim2.new(0, 596, 1, -54), Position = px(0, 54), Parent = w.body }, { Kit.grid(103, 136, 10) })
	local shown = 0
	for i, p in list do
		if p.lock then continue end
		shown += 1
		local c = ctx.petCard(ctx, p, function() toggle(p) end, { LayoutOrder = i, Parent = grid })
		local n = table.find(picked, p)
		if n then
			new("Frame", { BackgroundColor3 = T.Ink, BackgroundTransparency = 0.45, Size = sc(1, 1), ZIndex = 8, Parent = c }, { Kit.corner(10) })
			block(T.Green, { Size = px(50, 50), AnchorPoint = Vector2.new(0.5, 0.5), Position = sc(0.5, 0.45), Radius = 12, Stroke = 4, ZIndex = 9, Parent = c }, { text(tostring(n), 30, { Size = sc(1, 1), ZIndex = 10 }) })
		end
	end
	if shown == 0 then text(if #s.pets > 0 then "All your pets are locked" else "Hatch some pets first!", 24, { Position = sc(0, 0.45), Size = px(596, 40), Parent = w.body }) end
	-- right: the machine
	local side = block(T.Panel2, { Size = UDim2.new(0, 300, 1, 0), Position = UDim2.new(1, -300, 0, 0), Radius = 16, Parent = w.body })
	for i = 1, need do
		local p = picked[i]
		local c = cell(p, 52, { Position = px(11 + (i - 1) * 56.5, 14), Parent = side })
		if p then Kit.click(c, function() toggle(p) end) end
	end
	local f = if #picked == need then L.fusion(picked) else nil
	text("You get a pet that is", 17, { Size = px(300, 24), Position = px(0, 74), TextColor3 = T.Dim, Parent = side })
	for i, r in ROWS do
		odd(r, if f then f.odds[i] else nil, { Size = px(274, 36), Position = px(13, 101 + (i - 1) * 44), Parent = side })
	end
	-- the strongest of every kind; a pet nobody has seen yet stays a dark figure
	text("For example", 17, { Size = px(300, 24), Position = px(0, 234), TextColor3 = T.Dim, Parent = side })
	local show: { any } = {}
	if f then
		for i, n in { 1, 2, 2 } do
			local pool = table.clone(f.pools[i])
			table.sort(pool, function(a, b) local x, y = L.pet(a.id).power * Config.Tiers[a.tier].mult, L.pet(b.id).power * Config.Tiers[b.tier].mult; return if x == y then a.id < b.id else x > y end)
			for k = 1, n do if pool[k] then table.insert(show, pool[k]) end end
		end
	end
	for i = 1, 5 do
		local p = show[i]
		local c = cell(p and { id = p.id, tier = p.tier }, 52, { Position = px(11 + (i - 1) * 56.5, 260), Parent = side })
		if not p then c:FindFirstChildOfClass("TextLabel").Text = "?"
		elseif not (s.index[p.id .. 1] or s.index[p.id .. 2] or s.index[p.id .. 3]) then
			for _, d in c:GetChildren() do if d:IsA("ImageLabel") and d.ZIndex == 2 then d.ImageColor3 = Color3.fromRGB(20, 22, 34) end end
		end
	end
	if f and (f.top.mut or f.top.size) then
		local keep = {}
		if f.top.size then table.insert(keep, string.upper(f.top.size)) end
		if f.top.mut then table.insert(keep, (Mut.get(f.top.mut) :: any).name) end
		local words = table.concat(keep, " + ") .. " stays on it"
		text(words, Kit.fit(words, 17, 280), { Size = px(300, 26), Position = px(0, 317), TextColor3 = Color3.fromRGB(150, 255, 232), Parent = side })
	end
	icon("Clock", { Size = px(38, 38), Position = px(56, 346), Parent = side })
	text(if f then "Takes " .. L.clock(f.time) else "Rarer = longer", 21, { Size = px(200, 38), Position = px(102, 346), TextXAlignment = LEFT, Parent = side })
	button(if f then "Fuse!" else #picked .. " / " .. need, if f then T.Green else T.Grey, { Name = "Fuse", Size = px(278, 74), Position = UDim2.new(0, 11, 1, -88), TextSize = 32, Parent = side }, function()
		if f then ctx.act("Fuse", ctx.ui.fuse) end
	end)
	return w
end
-- the machine is working, or the new pet waits
function M.work(ctx: any): any
	local s = ctx.s
	local q = s.fuse
	local w = Kit.window("FUSION LAB", "PotionDamage", T.Teal, 760, 500)
	local left = L.fuseLeft(s, ctx.now) :: number
	local ready = left <= 0
	for i, p in q.pets do cell(p, 108, { Position = px(66 + (i - 1) * 122, 6), Parent = w.body }) end
	text(if ready then "YOUR NEW PET IS READY!" else "YOUR PETS ARE MIXING...", 30, { Size = UDim2.new(1, 0, 0, 44), Position = px(0, 126), TextColor3 = if ready then Color3.fromRGB(150, 255, 130) else T.Text, Parent = w.body })
	local all = math.max(q.ready - q.start, 1)
	local bar = Kit.bar(1 - left / all, if ready then T.Green else T.Purple, if ready then "Done" else L.clock(left), { Size = px(596, 48), Position = px(66, 176), Parent = w.body })
	bar.Label.TextSize = 22
	local f = L.fusion(q.pets)
	for i, r in ROWS do odd(r, f.odds[i], { Size = px(190, 68), Position = px(66 + (i - 1) * 203, 234), Parent = w.body }) end
	if not ready then text("You can play on, it also works while you are away", 18, { Size = UDim2.new(1, 0, 0, 26), Position = px(0, 306), TextColor3 = T.Dim, Parent = w.body }) end
	button("Claim", if ready then T.Green else T.Grey, { Name = "Claim", Size = px(if ready then 320 else 290, 72), Position = if ready then UDim2.new(0.5, -160, 0, 336) else px(66, 336), TextSize = 34, Parent = w.body }, function() ctx.act("FuseClaim") end)
	local skip
	if not ready then
		skip = button("Finish  " .. L.fuseCost(left), T.Blue, { Name = "Skip", Size = px(290, 72), Position = px(372, 336), TextSize = 28, Icon = "Gem", Parent = w.body }, function() ctx.act("FuseSkip") end)
	end
	if not ready then
		(w :: any).clock = function(now: number)
			local l = L.fuseLeft(ctx.s, now)
			if not l or l <= 0 then ctx.redraw() return end
			Kit.fill(bar, 1 - l / all, 0.9)
			bar.Label.Text = L.clock(l)
			for _, d in skip:GetDescendants() do if d:IsA("TextLabel") then d.Text = "Finish  " .. L.fuseCost(l) end end
		end
	end
	return w
end
return M
