--!strict
-- The window of the treadmills: the way of levels of this world, what a run brings now and with the next level, the price.
local Kit = require(script.Parent.Kit)
local Shared = script.Parent.Parent.Parent.Shared
local Config, L = require(Shared.Config), require(Shared.Logic)
local T = Kit.T
local new, text, icon, block, button = Kit.new, Kit.text, Kit.icon, Kit.block, Kit.button
local px, sc = UDim2.fromOffset, UDim2.fromScale
local LEFT = Enum.TextXAlignment.Left
local M = {}
local Looks = require(script.Parent.Parent.Looks)
function M.build(ctx: any): any
	local s = ctx.s
	local w_ = s.world
	local lvl, max = L.mill(s, w_), Config.Mill.max[w_]
	local cost = L.millCost(w_, lvl)
	local function ink(i: number): Color3 local q = Looks.of(w_, i); return if q then q.main else T.Orange end
	local w = Kit.window("TREADMILL", "Boot", T.Blue, 680, 542)
	-- the way: one coloured block for every level, a line runs through them
	local wide = 636
	local step = math.min(wide / max, 104)
	local x0 = (648 - step * max) / 2
	local line = new("Frame", { BackgroundColor3 = T.Ink, BackgroundTransparency = 0.35, Size = px(step * (max - 1), 14), Position = px(x0 + step / 2, 45), Parent = w.body }, { Kit.corner(7) })
	new("Frame", { BackgroundColor3 = T.Green, Size = sc((lvl - 1) / (max - 1), 1), Parent = line }, { Kit.corner(7) })
	for i = 1, max do
		local has, next_ = i <= lvl, i == lvl + 1
		local d = if i == lvl then 70 elseif next_ then 62 else 54
		local b = block(if has then ink(i) elseif next_ then Kit.shade(ink(i), 0.6) else T.Panel2, { Look = "plate", Studs = 18, Size = px(d, d), AnchorPoint = Vector2.new(0.5, 0.5), Position = px(x0 + step * (i - 0.5), 52), Radius = 13, Stroke = 4, ZIndex = 3, Parent = w.body })
		text(tostring(i), if i == lvl then 40 else 30, { Size = sc(1, 1), TextColor3 = if has or next_ then Color3.new(1, 1, 1) else T.Dim, ZIndex = 5, Parent = b })
	end
	-- one line: picture, what it is now, what it will be
	local function row(y: number, pic: string, name: string, a: string, b: string?, color: Color3)
		local c = block(color, { Look = "plate", Studs = 24, Size = px(632, 66), Position = px(8, y), Radius = 13, Stroke = 4, Parent = w.body })
		icon(pic, { Size = px(56, 56), Position = px(8, 5), ZIndex = 5, Parent = c })
		text(name, 24, { Size = px(200, 66), Position = px(74, 0), TextXAlignment = LEFT, ZIndex = 5, Parent = c })
		local field = new("Frame", { BackgroundColor3 = T.Ink, BackgroundTransparency = 0.35, Size = px(344, 46), Position = px(276, 9), ZIndex = 4, Parent = c }, { Kit.corner(10) })
		if b then
			text(a, 23, { Size = px(150, 46), Position = px(4, 0), ZIndex = 5, Parent = field })
			text(">", 26, { Size = px(30, 46), Position = px(156, 0), ZIndex = 5, Parent = field })
			text(b, 25, { Size = px(154, 46), Position = px(186, 0), TextColor3 = Color3.fromRGB(150, 255, 130), ZIndex = 5, Parent = field })
		else text(a, 25, { Size = sc(1, 1), ZIndex = 5, Parent = field }) end
	end
	local c1, f1 = L.run(s, lvl)
	local c2, f2 = L.run(s, lvl + 1)
	local full = f1 <= 0 and f2 <= 0
	row(104, "Coin", "Coins a run", "+" .. L.fmt(c1), if cost then "+" .. L.fmt(c2) else nil, Color3.fromRGB(240, 164, 24))
	row(178, "Boot", "Speed a run", if full then "MAX" else "+" .. f1, if cost and not full then "+" .. f2 else nil, Color3.fromRGB(60, 128, 244))
	local function secs(v: number): string return string.format("%.1f", v):gsub("%.0$", "") .. " s" end
	row(252, "Clock", "One run", secs(L.runTime(s, lvl)), if cost then secs(L.runTime(s, lvl + 1)) else nil, Color3.fromRGB(150, 84, 236))
	local y = 328
	if cost then
		text("Next: " .. (Looks.of(w_, lvl + 1) :: any).name, 22, { Size = px(632, 30), Position = px(8, y), TextColor3 = Color3.fromRGB(255, 238, 150), Parent = w.body })
		local rich = s.coins >= cost
		button("UPGRADE   " .. L.fmt(cost), if rich then T.Green else T.Red, { Size = px(400, 76), Position = px(124, y + 38), Icon = "Coin", TextSize = 32, Parent = w.body }, function() ctx.act("Mill") end)
	else
		block(T.Green, { Look = "plate", Studs = 24, Size = px(400, 76), Position = px(124, y + 24), Radius = 14, Stroke = 4, Parent = w.body }, { text("MAX LEVEL!", 34, { Size = sc(1, 1), ZIndex = 5 }) })
	end
	return w
end
return M
