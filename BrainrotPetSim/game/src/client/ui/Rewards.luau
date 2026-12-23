--!strict
-- Pages of the Rewards button: the present of the day, the quests of the day, the long goals. (Gifts and the wheel are in Windows.)
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local Config = require(Shared.Config)
local L = require(Shared.Logic)
local T = Kit.T
local new, text, icon, block, button = Kit.new, Kit.text, Kit.icon, Kit.block, Kit.button
local px = UDim2.fromOffset
local LEFT = Enum.TextXAlignment.Left
local M = {}
M.Size = { 860, 570 } -- all windows of the group, so the tabs stay at their place

local function bestEgg(s: any): string
	local id = "W1E1"
	for w = 1, 5 do for z = 1, 4 do if s.unlocked[w .. "" .. z] then id = "W" .. w .. "E" .. z end end end
	return "egg_" .. id
end
-- one present: small picture and number, side by side
local function things(s: any, g: any, x: number, y: number, size: number, parent: any, align: any?): any
	local row = new("Frame", { BackgroundTransparency = 1, Size = px(330, size + 8), Position = px(x, y), Parent = parent }, { Kit.list(10, true, align or Enum.HorizontalAlignment.Left) })
	local n = 0
	local function add(ic: string, t: string, col: Color3)
		n += 1
		local wide = math.ceil(#t * (size - 3) * 0.66) + 6
		new("Frame", { BackgroundTransparency = 1, Size = px(size + 12 + wide, size + 8), LayoutOrder = n, Parent = row }, {
			icon(ic, { Size = px(size + 8, size + 8) }), text(t, size - 3, { Size = px(wide, size + 8), Position = px(size + 12, 0), TextXAlignment = LEFT, TextColor3 = col }),
		})
	end
	if g.coins then add("Coin", L.fmt(g.coins * L.scale(s)), Color3.fromRGB(255, 222, 84)) end
	if g.gems then add("Gem", tostring(g.gems), Color3.fromRGB(140, 230, 255)) end
	if g.boost then
		for _, b in Config.Boosts do if b.id == g.boost then add(b.icon, "10 min", T.Text) end end
	end
	return row
end

function M.Daily(ctx: any): any
	local s = ctx.s
	local w: any = Kit.window("DAILY REWARDS", "Calendar", T.Red, M.Size[1], M.Size[2])
	local ready = L.dailyReady(s, ctx.now)
	-- after a claim the opened boxes stay until tomorrow, also at the end of a week
	local open = if ready then s.streak % 7 elseif s.streak > 0 then (s.streak - 1) % 7 + 1 else 0
	local week = if ready then s.streak // 7 + 1 else math.max(s.streak - 1, 0) // 7 + 1
	local view = if ready then s else setmetatable({ streak = (week - 1) * 7 }, { __index = s })
	text("Week " .. week .. (if week > 1 then "   +" .. math.min(week - 1, 10) * 10 .. "% gems" else "") .. "    Miss a day? Your presents wait for you", 19, { Position = px(0, 0), Size = UDim2.new(1, 0, 0, 28), TextColor3 = T.Dim, Parent = w.body })
	for i = 1, 7 do
		local g = L.calendar(view, i)
		local last = i == 7
		local now, done = ready and i == open + 1, i <= open
		local x, y = (i - 1) % 4 * 208, 36 + (i - 1) // 4 * 176
		local wide, high = if last then 404 else 196, 166
		local c = block(if now then T.Orange elseif done then T.Panel2 elseif last then T.Purple else Kit.shade(T.Red, 0.62), { Name = "Day" .. i, Studs = if done then nil else 28, Size = px(wide, high), Position = px(x + 4, y), Radius = 12, Stroke = 4, Parent = w.body })
		text(if now then "TODAY" elseif not ready and i == open % 7 + 1 and open < 7 then "TOMORROW" else "DAY " .. i, 20, { Size = UDim2.new(1, 0, 0, 28), Position = px(0, 5), TextColor3 = if now then Color3.fromRGB(255, 244, 120) else T.Text, ZIndex = 3, Parent = c })
		local pic = if g.pet then bestEgg(s) else g.icon
		icon(pic, { Name = "Pic", Size = px(84, 84), Position = if last then px(40, 40) else px(wide / 2 - 42, 34), ZIndex = 2, ImageTransparency = if done and not g.pet then 0.45 else 0, Parent = c })
		if last then
			text("MUTATED PET", 27, { Size = px(250, 34), Position = px(140, 44), TextColor3 = Color3.fromRGB(255, 236, 96), ZIndex = 3, Parent = c })
			text("from your best egg", 18, { Size = px(250, 24), Position = px(140, 78), ZIndex = 3, Parent = c })
			things(s, { gems = g.gems }, 100, 116, 24, c, Enum.HorizontalAlignment.Center)
		else
			local row = things(s, { coins = g.coins, gems = g.gems }, 0, 126, if g.coins then 18 else 22, c, Enum.HorizontalAlignment.Center)
			row.Size = px(wide, 30)
		end
		if done then icon("Check", { Name = "Done", Size = px(74, 74), AnchorPoint = Vector2.new(0.5, 0.5), Position = if last then px(82, 82) else px(wide / 2, 78), ZIndex = 5, Parent = c }) end
	end
	local b = button(if ready then "Claim" else "Next in " .. L.clock(L.tomorrow(ctx.now)), if ready then T.Green else T.Grey, { Name = "Claim", Size = px(360, 70), Position = UDim2.new(0.5, -180, 0, 398), TextSize = 30, Parent = w.body }, function() ctx.act("Daily") end)
	if not ready then
		w.clock = function(now: number)
			for _, x in b:GetDescendants() do if x:IsA("TextLabel") then x.Text = "Next in " .. L.clock(L.tomorrow(now)) end end
		end
	end
	return w
end

function M.Quests(ctx: any): any
	local s = ctx.s
	local w: any = Kit.window("DAILY QUESTS", "Scroll", T.Blue, M.Size[1], M.Size[2])
	local clock = text("New quests in " .. L.clock(L.tomorrow(ctx.now)), 19, { Position = px(0, 0), Size = UDim2.new(1, 0, 0, 28), TextColor3 = T.Dim, Parent = w.body })
	local list = L.quests(s.quests.day)
	local full = 0
	local function row(i: number, y: number, ic: string, name: string, n: number, need: number, g: any, col: Color3?)
		local got, ready = s.quests.got[tostring(i)], n >= need
		local c = block(col or T.Panel2, { Name = "Quest" .. i, Studs = if col then 30 else nil, Size = px(820, 104), Position = px(4, y), Radius = 12, Stroke = 4, Parent = w.body })
		block(T.Cell, { Size = px(84, 84), Position = px(10, 10), Radius = 12, Parent = c }, { icon(if ic == "egg" then bestEgg(s) else ic, { Size = px(72, 72), Position = px(6, 6), ZIndex = 2 }) })
		text(name, Kit.fit(name, 25, 500), { Size = px(500, 32), Position = px(108, 8), TextXAlignment = LEFT, ZIndex = 3, Parent = c })
		Kit.bar(n / need, if ready then T.Green else T.Yellow, math.min(n, need) .. " / " .. need, { Size = px(228, 34), Position = px(108, 54), ZIndex = 3, Parent = c })
		things(s, g, 350, 56, 21, c)
		if got then icon("Check", { Name = "Done", Size = px(70, 70), Position = px(700, 17), ZIndex = 3, Parent = c })
		else button(if ready then "Claim" else "Not yet", if ready then T.Green else T.Grey, { Name = "Claim", Size = px(150, 60), Position = px(658, 22), TextSize = 24, ZIndex = 3, Parent = c }, function() if ready then ctx.act("Quest", i) end end) end
	end
	for i, q in list do
		local n = s.quests.n[tostring(i)] or 0
		if n >= q.need then full += 1 end
		row(i, 36 + (i - 1) * 114, q.icon, q.text, n, q.need, q)
	end
	row(#list + 1, 36 + #list * 114, "GemChest", "Finish all " .. #list .. " quests", full, #list, Config.QuestBonus, T.Purple)
	w.clock = function(now: number) clock.Text = "New quests in " .. L.clock(L.tomorrow(now)) end
	return w
end

function M.Goals(ctx: any): any
	local s = ctx.s
	local w = Kit.window("GOALS", "Medal", T.Orange, M.Size[1], M.Size[2])
	local area = Kit.scroll({ Parent = w.body }, { Kit.grid(400, 148, 10) })
	for i, g in Config.Goals do
		local k = s.goals[g.id] or 0
		local need, have = g.steps[k + 1], L.value(s, g.id)
		local ready = need ~= nil and have >= need
		local c = block(if ready then Kit.shade(T.Green, 0.62) else T.Panel2, { Name = "Goal_" .. g.id, Studs = if ready then 28 else nil, LayoutOrder = if ready then i else i + 20, Radius = 12, Stroke = 4, Parent = area })
		block(T.Cell, { Size = px(84, 84), Position = px(10, 10), Radius = 12, Parent = c }, { icon(if g.icon == "egg" then bestEgg(s) else g.icon, { Size = px(72, 72), Position = px(6, 6), ZIndex = 2 }) })
		text(g.name, Kit.fit(g.name, 23, 280), { Size = px(286, 28), Position = px(104, 8), TextXAlignment = LEFT, ZIndex = 3, Parent = c })
		local what = if need == 1 and g.one then g.one else string.format(g.text, L.fmt(need or g.steps[#g.steps]))
		text(what, Kit.fit(what, 17, 280), { Size = px(286, 22), Position = px(104, 36), TextXAlignment = LEFT, TextColor3 = T.Dim, ZIndex = 3, Parent = c })
		Kit.bar(if need then have / need else 1, if need and not ready then T.Yellow else T.Green, if need then L.fmt(math.min(have, need)) .. " / " .. L.fmt(need) else "All done", { Size = px(284, 30), Position = px(104, 64), ZIndex = 3, Parent = c })
		-- a small light for every step
		for q = 1, #g.steps do
			new("Frame", { BackgroundColor3 = if q <= k then T.Yellow else Color3.fromRGB(36, 14, 58), Size = px(16, 16), Position = px(16 + (q - 1) * 24, 114), ZIndex = 3, Parent = c }, { Kit.corner(8), Kit.stroke(2.5) })
		end
		if need then
			new("Frame", { BackgroundTransparency = 1, Size = px(90, 34), Position = px(166, 104), ZIndex = 3, Parent = c }, { icon("Gem", { Size = px(34, 34), ZIndex = 3 }), text(tostring(Config.GoalGems[k + 1]), 21, { Size = px(54, 34), Position = px(38, 0), TextXAlignment = LEFT, ZIndex = 3 }) })
			button(if ready then "Claim" else "Not yet", if ready then T.Green else T.Grey, { Name = "Claim", Size = px(126, 40), Position = px(262, 100), TextSize = 19, ZIndex = 3, Parent = c }, function() if ready then ctx.act("Goal", g.id) end end)
		else icon("Check", { Name = "Done", Size = px(42, 42), Position = px(340, 100), ZIndex = 3, Parent = c }) end
	end
	return w
end
return M
