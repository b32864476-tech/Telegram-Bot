--!strict
-- The lesson about a button: the screen gets dark, only the button stays bright, a golden rim breathes around it,
-- a huge arrow hops to it, a plate says what to do.
-- Spot.step(t, gui, target) every frame. target: { b = button, words, hold = taps beside it are swallowed (so many times), dark = false: only the arrow, any = function: a tap anywhere goes on }
local Kit = require(script.Parent.Kit)
local T = Kit.T
local M = {}
M.on = false
export type Target = { b: GuiObject, words: string?, hold: number?, dark: boolean?, any: (() -> ())?, side: string?, pad: number? }
local DARK, GOLD, PAD = 0.38, Color3.fromRGB(255, 214, 40), 9
local new = Kit.new
local ui: any = nil
local now: Target? = nil
local fade, misses, last, since, hit = 0, 0, 0, 0, 0
local at, size = Vector2.zero, Vector2.zero -- the bright place, glides from one button to the next
local function build(gui: any): any
	local root = new("Frame", { Name = "Spot", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = gui })
	local u: any = { root = root, wall = {} }
	-- the dark is the endless outline of the hole, so its corners are round
	u.hole = new("Frame", { Name = "Hole", BackgroundTransparency = 1, Parent = root }, { Kit.corner(16) })
	u.dark = new("UIStroke", { Thickness = 2400, Color = Color3.fromRGB(8, 4, 22), Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = u.hole })
	u.ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, ZIndex = 2, Parent = root }, { Kit.corner(16) })
	u.rim = new("UIStroke", { Thickness = 6, Color = GOLD, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = u.ring })
	for i = 1, 5 do -- around the hole, the fifth over it: they swallow the taps
		local b = new("TextButton", { Name = "Wall", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Visible = false, ZIndex = 1, Parent = root })
		b.Activated:Connect(function()
			local q = now
			if not q or os.clock() - since < 0.35 then return end
			if q.any then q.any() return end
			misses += 1
			hit = os.clock()
		end)
		u.wall[i] = b
	end
	for i, z in { 118 } do
		u[i] = Kit.icon("WheelArrow", { Name = "Arrow" .. i, Size = UDim2.fromOffset(z, z * 1.18), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4, Parent = root })
	end
	u.plate = Kit.block(T.Blue, { Name = "Words", Look = "plate", Studs = 24, Size = UDim2.fromOffset(300, 56), AnchorPoint = Vector2.new(0.5, 0.5), Radius = 13, Stroke = 5, ZIndex = 5, Parent = root })
	u.label = Kit.text("", 25, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextWrapped = true, ZIndex = 6, Parent = u.plate })
	return u
end
local function same(a: Target?, b: Target?): boolean return a == b or a ~= nil and b ~= nil and a.words == b.words and a.b.Name == b.b.Name end
function M.step(t: number, gui: any, target: Target?)
	local dt = math.clamp(t - last, 0, 0.1)
	last = t
	if target and not (target.b.Parent and target.b.AbsoluteSize.X > 4) then target = nil end
	if not target then misses = 0 end
	if target and not same(target, now) then misses = 0; since = os.clock() end
	if target and target.hold and misses >= target.hold then target = nil else now = target or now end
	if not target and fade <= 0.01 and misses == 0 then now = nil end
	M.on = target ~= nil
	if not target and fade <= 0.01 then
		fade = 0
		if ui then ui.root:Destroy(); ui = nil end
		return
	end
	ui = ui or build(gui)
	local was = fade
	fade = math.clamp(fade + (if target then dt / 0.22 else -dt / 0.16), 0, 1)
	local k = (gui :: any).UIScale.Scale
	local full = gui.AbsoluteSize / k
	if target then
		local b = target.b
		local pad = Vector2.one * (target.pad or PAD)
		local p, s = (b.AbsolutePosition - gui.AbsolutePosition) / k - pad, b.AbsoluteSize / k + pad * 2
		if was == 0 then at, size = p - s * 0.9, s * 2.8 end -- a wide light closes around the button
		local m = 1 - math.exp(-dt * 13)
		at, size = at:Lerp(p, m), size:Lerp(s, m)
	end
	local q = target or now :: any
	if not q then return end
	local e = fade * fade * (3 - 2 * fade)
	local ox, oy, w, h = at.X, at.Y, size.X, size.Y
	ui.hole.Position, ui.hole.Size = UDim2.fromOffset(ox, oy), UDim2.fromOffset(w, h)
	ui.dark.Transparency = if q.dark == false then 1 else 1 - (1 - DARK) * e
	local shake = math.max(0, 1 - (os.clock() - hit) / 0.4) -- a tap beside it: look here!
	local grow = 3 + 3 * math.sin(t * 5) + 12 * shake
	ui.ring.Position, ui.ring.Size = UDim2.fromOffset(ox - grow, oy - grow), UDim2.fromOffset(w + 2 * grow, h + 2 * grow)
	ui.rim.Transparency = 1 - e
	local hold = target ~= nil and (q.hold ~= nil or q.any ~= nil)
	for i, r in { { 0, 0, full.X, oy }, { 0, oy + h, full.X, full.Y - oy - h }, { 0, oy, ox, h }, { ox + w, oy, full.X - ox - w, h }, { ox, oy, w, h } } do
		local b = ui.wall[i]
		b.Visible = hold and (i < 5 or q.any ~= nil) and r[3] > 0 and r[4] > 0
		b.Position, b.Size = UDim2.fromOffset(r[1], r[2]), UDim2.fromOffset(r[3], r[4])
	end
	-- the arrow stands where there is room: above, else on the right, on the left, below
	local side = q.side or (if oy > 215 then "top" elseif full.X - ox - w > 230 then "right" elseif ox > 230 then "left" else "bottom")
	local dir = if side == "top" then Vector2.new(0, -1) elseif side == "right" then Vector2.new(1, 0) elseif side == "left" then Vector2.new(-1, 0) else Vector2.new(0, 1)
	local mid = Vector2.new(ox + w / 2, oy + h / 2)
	local edge = mid + Vector2.new(dir.X * w / 2, dir.Y * h / 2)
	for i, far in { 76 } do
		local hop = math.abs(math.sin(t * 4.4))
		local c = edge + dir * (far + hop * 20 + (1 - e) * 120)
		ui[i].Position = UDim2.fromOffset(c.X, c.Y)
		ui[i].Rotation = if side == "top" then 0 elseif side == "right" then 90 elseif side == "left" then -90 else 180
		ui[i].ImageTransparency = 1 - e
	end
	ui.plate.Visible = q.words ~= nil and fade > 0.5
	if q.words then
		local long, rows = 0, 0
		for line in string.gmatch(q.words, "[^\n]+") do long, rows = math.max(long, #line), rows + 1 end
		local wide, tall = math.clamp(long * 15 + 50, 220, 700), 26 + rows * 30
		if ui.label.Text ~= q.words then ui.label.Text = q.words; ui.plate.Size = UDim2.fromOffset(wide, tall) end
		local over, under = oy > tall + 34, oy + h + tall + 34 < full.Y
		local y = if side == "top" then (if under then oy + h + 26 + tall / 2 else oy - 190) elseif over or side == "bottom" then oy - 26 - tall / 2 else oy + h + 26 + tall / 2
		local x = mid.X
		if side == "right" then x = ox + w + 26 + wide / 2; y = mid.Y - 92 - tall / 2 end -- over the arrow, so that it covers nothing around the button
		ui.plate.Position = UDim2.fromOffset(math.clamp(x, wide / 2 + 14, full.X - wide / 2 - 14), math.clamp(y, tall / 2 + 10, full.Y - tall / 2 - 10))
	end
end
return M
