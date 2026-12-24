--!strict
-- Small set of building blocks. Every window is made only from these, so the style stays the same everywhere.
local T = require(script.Parent.Parent.Parent.Shared.Theme)
local Mut = require(script.Parent.Parent.Parent.Shared.Mutations)
local Kit = {}
Kit.T = T
-- set by the client: how to draw a flat icon, a pet or egg picture, and how to play sounds/animations (nil in the preview)
Kit.drawIcon = nil :: ((ImageLabel) -> ())?
Kit.drawPet = nil :: ((ViewportFrame, string) -> ())?
-- a soft change of something on the screen (the same as Fx.tween, for the modules of the interface)
function Kit.tween(o: Instance, t: number, props: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	game:GetService("TweenService"):Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end
Kit.press = nil :: ((GuiButton) -> ())?
Kit.pop = nil :: ((GuiObject) -> ())?
-- fingers instead of a mouse; phone = a small screen in the hand; low = so many units above the lower edge begin the stick and the jump button
Kit.touch, Kit.phone, Kit.low = false, false, 0

type Props = { [any]: any }

function Kit.new(class: string, props: Props?, children: { any }?): any
	local o = Instance.new(class) :: any
	local parent
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local new = Kit.new

function Kit.shade(c: Color3, k: number): Color3
	return if k >= 1 then c:Lerp(Color3.new(1, 1, 1), k - 1) else c:Lerp(Color3.new(0, 0, 0), 1 - k)
end
function Kit.corner(r: number): any
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end
function Kit.stroke(t: number, c: Color3?, text: boolean?): any
	return new("UIStroke", { Thickness = t, Color = c or T.Ink, ApplyStrokeMode = if text then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round })
end
function Kit.pad(x: number, y: number?): any
	local v = y or x
	return new("UIPadding", { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, v), PaddingBottom = UDim.new(0, v) })
end

-- outlined cartoon text
-- font size at which one line surely fits into the width
function Kit.fit(t: string, size: number, width: number): number
	return math.max(math.min(size, math.floor(width / (#t * 0.62 + 0.4))), 9)
end
function Kit.text(text: string, size: number, props: Props?): any
	local p: Props = { Text = text, TextSize = size, FontFace = T.Face, TextColor3 = T.Text, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 6), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }
	local outline = math.clamp(size / 11, 1.4, 4)
	for k, v in props or {} do
		if k == "Outline" then outline = v else p[k] = v end
	end
	local l = new("TextLabel", p)
	if p.FontFace == T.Round then l:SetAttribute("Round", true) end -- for the preview pictures
	if outline > 0 then
		Kit.stroke(outline, nil, true).Parent = l
	end
	return l
end

-- Big numbers of the screen, drawn letter by letter: the letters stand a little apart, all outlines lie under all colours, so no outline
-- covers its neighbour. A dark patch hidden behind the letter fills the holes of 0, 4, 6, 8, 9. l stays the label the rest of the game writes to
local HOLES: { [string]: { { number } } } = { -- place and size of the holes, in shares of the letter and of the text size: x, y, wide, high
	["0"] = { { 0, 0.02, 0.5, 0.36 } }, O = { { 0, 0.02, 0.56, 0.4 } }, D = { { 0, 0.02, 0.45, 0.34 } }, Q = { { 0, 0.02, 0.56, 0.4 } }, ["4"] = { { -0.04, 0.05, 0.34, 0.2 } },
	["6"] = { { 0, 0.12, 0.4, 0.18 } }, ["9"] = { { 0, -0.08, 0.4, 0.18 } }, ["8"] = { { 0, -0.1, 0.34, 0.14 }, { 0, 0.14, 0.38, 0.16 } }, B = { { 0, -0.09, 0.3, 0.12 }, { 0, 0.13, 0.32, 0.14 } },
	a = { { 0, 0.12, 0.36, 0.16 } }, p = { { 0, 0.12, 0.36, 0.16 } }, o = { { 0, 0.12, 0.36, 0.16 } },
}
function Kit.number(l: any, under: any) -- under: a frame at the left side of l, as high and without a width
	local size, face, col = l.TextSize, l.FontFace, l.TextColor3
	local thick = l:FindFirstChildOfClass("UIStroke")
	local line = thick:GetAttribute("Base") or thick.Thickness
	thick:Destroy()
	l.TextTransparency, l.AutomaticSize = 1, Enum.AutomaticSize.None
	local gap = size * 0.05
	local cells: { any } = {}
	local function letter(): any
		local f = new("Frame", { Name = "Letter", BackgroundTransparency = 1, Size = UDim2.fromScale(0, 1), ZIndex = 1, Parent = under }) -- its outline
		local g = new("Frame", { Name = "Colour", BackgroundTransparency = 1, Size = UDim2.fromScale(0, 1), ZIndex = 2, Parent = under }) -- above the outlines of all letters
		local function one(c: Color3, z: number, down: number): any
			return new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, down), Size = UDim2.new(1, size, 1, 0), TextSize = size, FontFace = face, TextColor3 = c, TextYAlignment = l.TextYAlignment, Text = "", ZIndex = z, Parent = if z == 3 then g else f })
		end
		local a, b, c = one(T.Ink, 1, size * 0.05), one(T.Ink, 1, 0), one(Color3.new(1, 1, 1), 3, 0)
		Kit.stroke(line, nil, true).Parent = a
		Kit.stroke(line, nil, true).Parent = b
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, col:Lerp(Color3.new(1, 1, 1), 0.45)), ColorSequenceKeypoint.new(0.5, col), ColorSequenceKeypoint.new(1, Kit.shade(col, 0.86)) }), Parent = c })
		return { frame = f, top = g, texts = { a, b, c }, holes = {}, ch = "" }
	end
	local function draw()
		local x, n = 0, 0
		for _, code in utf8.codes(l.Text) do
			n += 1
			local ch = utf8.char(code)
			local q = cells[n]
			if not q then q = letter(); cells[n] = q end
			if q.ch ~= ch then
				q.ch = ch
				q.wide = game:GetService("TextService"):GetTextSize(ch, size, Enum.Font.FredokaOne, Vector2.new(1e4, 1e4)).X
				for _, t in q.texts do t.Text = ch end
				for _, h in q.holes do h:Destroy() end
				q.holes = {}
				for _, h in HOLES[ch] or {} do
					local p = new("Frame", { Name = "Hole", BackgroundColor3 = T.Ink, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5 + h[1], 0, 0.5, h[2] * size), Size = UDim2.new(h[3], 0, 0, h[4] * size), ZIndex = 2, Parent = q.frame })
					Kit.corner(size).Parent = p
					table.insert(q.holes, p)
				end
			end
			for _, f in { q.frame, q.top } do f.Visible, f.Position, f.Size = true, UDim2.fromOffset(x, 0), UDim2.new(0, q.wide, 1, 0) end
			x += q.wide + gap
		end
		for i = n + 1, #cells do cells[i].frame.Visible, cells[i].top.Visible = false, false end
		l.Size = UDim2.new(0, math.max(x - gap, 0), 1, 0)
	end
	l:GetPropertyChangedSignal("Text"):Connect(draw)
	draw()
end

-- letters in the colours of a mutation; a white light runs over them every five seconds.
-- a gradient of Roblox covers the whole label, the word is often shorter: so the colours are squeezed to where the letters really stand
local shining: { any } = {}
local function squeeze(label: any): (number, number)
	local ok, share = pcall(function() return label.TextBounds.X / label.AbsoluteSize.X end)
	if not ok or share ~= share or share <= 0.02 or share > 1 then share = 1 end
	return if label.TextXAlignment == Enum.TextXAlignment.Left then 0 elseif label.TextXAlignment == Enum.TextXAlignment.Right then 1 - share else (1 - share) / 2, share
end
local function dye(label: any, id: string, moving: boolean)
	label.TextColor3 = Color3.new(1, 1, 1)
	local g = new("UIGradient", { Color = Mut.gradient(id, 2) })
	g.Parent = label
	table.insert(shining, { g = g, label = label, id = id, moving = moving, seed = (#shining * 1.37) % 5, share = 1 })
end
function Kit.shine(label: any, id: string) dye(label, id, true) end
-- a name in the colours of its rarity; the three rarest shine too. Black letters get a light outline
function Kit.rare(label: any, rarity: string): any
	dye(label, rarity, Mut.Shine[rarity] == true)
	if rarity == "Secret" then
		local s = label:FindFirstChildOfClass("UIStroke")
		if s then
			s.Color = Color3.fromRGB(236, 238, 250)
			new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1)), Parent = s }) -- else Roblox paints the outline with the black gradient of the letters too
		end
	end
	return label
end
local shineAt = 0
function Kit.stepShine(t: number)
	local all = t - shineAt > 0.1 or t < shineAt -- the light itself moves in every frame, only the resting words are looked at less often
	if all then shineAt = t end
	for i = #shining, 1, -1 do
		local q = shining[i]
		if not all and not q.ran and not (q.moving and (t + q.seed) % 5 < 0.75) then continue end
		if not q.g.Parent or not q.g:FindFirstAncestorWhichIsA("LayerCollector") then
			q.lost = (q.lost or 0) + 1
			if q.lost > 60 and all then table.remove(shining, i) end -- its window or its pet is gone
			continue
		end
		q.lost = 0
		local at = if q.moving then t + q.seed else 2
		local runs = q.moving and at % 5 < 0.75
		local from, share = squeeze(q.label)
		if runs or q.ran or math.abs(share - q.share) > 0.01 then -- nothing to do while the light rests
			q.g.Color = Mut.gradient(q.id, at, from, share)
			q.share = share
		end
		q.ran = runs
	end
end
-- 3D picture: coin, gem, potion, egg_W1E1, pet_<Id> ...
function Kit.icon(name: string, props: Props?): any
	-- pets and eggs are shown as models, everything else is a flat picture
	local model = string.sub(name, 1, 4) == "pet_" or string.sub(name, 1, 4) == "egg_"
	local v = if model
		then new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(176, 180, 196), LightColor = Color3.fromRGB(150, 146, 138), LightDirection = Vector3.new(0.7, -1.5, 1.2) })
		else new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit })
	for k, x in props or {} do
		v[k] = x
	end
	v:SetAttribute("Icon", name)
	if model and Kit.drawPet then
		Kit.drawPet(v, name)
	elseif not model and Kit.drawIcon then
		Kit.drawIcon(v)
	end
	return v
end

-- a clean soft light behind the picture of a pet, so that it is seen clearly: fills the block it is put into. r: corner of the block
Kit.drawScene = nil :: ((ImageLabel) -> ())?
function Kit.scene(r: number, props: Props?): any
	local v = new("ImageLabel", { Name = "Scene", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch, ZIndex = 1 }, { Kit.corner(r) })
	for k, x in props or {} do v[k] = x end
	if Kit.drawScene then Kit.drawScene(v) end
	return v
end
-- plate with the rarity: its two colours from the left to the right, a bright rim, a light runs over the rare ones
function Kit.rarity(rarity: string, size: number, props: Props?): any
	local c = Mut.Names[rarity]
	local p = Kit.block(c[1]:Lerp(c[2], 0.45), { Name = "Rarity", Look = "plate", Radius = 8, Stroke = 3 })
	for k, x in props or {} do p[k] = x end
	p.BackgroundColor3 = Color3.new(1, 1, 1)
	local g = p:FindFirstChild("Body") :: any
	g.Rotation, g.Color = 20, ColorSequence.new(c[1]:Lerp(c[2], 0.25), c[2])
	local w = (p.Size :: UDim2).X.Offset
	Kit.text(string.upper(rarity), if w > 0 then Kit.fit(string.upper(rarity), size, w - 14) else size, { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = p })
	return p
end
-- plate with the power: a sword and the number on deep red
function Kit.power(words: string, size: number, props: Props?): any
	local p = Kit.block(Color3.fromRGB(232, 52, 58), { Name = "Power", Look = "plate", Radius = 8, Stroke = 3 })
	for k, x in props or {} do p[k] = x end
	local h = (p.Size :: UDim2).Y.Offset
	Kit.icon("Sword", { Size = UDim2.fromOffset(h + 2, h + 2), Position = UDim2.new(0, 2, 0.5, -h / 2 - 1), ZIndex = 4, Parent = p })
	Kit.text(words, size, { Size = UDim2.new(1, -h - 6, 1, 0), Position = UDim2.fromOffset(h + 1, 0), ZIndex = 4, Parent = p })
	return p
end

-- stud texture over a button or a plate: one tiled picture (light from the top right, shade on the left and lower edge).
-- whole studs only, their number follows the size of the plate; they get weaker towards the bottom
Kit.drawStuds = nil :: ((ImageLabel) -> ())?
function Kit.studs(tile: number): any
	local v = new("ImageLabel", { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.new(1, -14, 1, -14), Position = UDim2.fromOffset(7, 7), ScaleType = Enum.ScaleType.Tile })
	v:SetAttribute("Studs", tile)
	if Kit.drawStuds then Kit.drawStuds(v) end
	return v
end

local function ramp(list: { { any } }): any
	local k = {}
	for i, x in list do k[i] = ColorSequenceKeypoint.new(x[1], x[2]) end
	return ColorSequence.new(k)
end
local WHITE = Color3.new(1, 1, 1)
local RAINBOW = ramp({ { 0, Color3.fromRGB(255, 196, 40) }, { 0.22, Color3.fromRGB(120, 226, 60) }, { 0.45, Color3.fromRGB(30, 206, 226) }, { 0.68, Color3.fromRGB(50, 120, 255) }, { 1, Color3.fromRGB(206, 60, 255) } })
local SUNSET = ramp({ { 0, Color3.fromRGB(255, 176, 20) }, { 0.5, Color3.fromRGB(255, 62, 120) }, { 1, Color3.fromRGB(150, 60, 255) } })
local SKY = ramp({ { 0, Color3.fromRGB(84, 190, 255) }, { 0.5, Color3.fromRGB(84, 118, 255) }, { 1, Color3.fromRGB(150, 66, 246) } })
-- the look of every plate: light on the top that sinks into a deep colour, a bright rim inside the black outline, soft shadow under it
-- how: "tile" = also a darker strip at the bottom, "rainbow" = tile with all colours, "sunset" = plate from gold to violet, "sky" = plate from blue to violet like the loading screen, "plate" = nothing more
function Kit.finish(f: any, color: Color3, r: number, stroke: number, how: string)
	if how == "rainbow" then
		f.BackgroundColor3 = WHITE
		new("UIGradient", { Name = "Body", Rotation = 55, Color = RAINBOW, Parent = f })
	elseif how == "sunset" then
		f.BackgroundColor3 = WHITE
		new("UIGradient", { Name = "Body", Rotation = 0, Color = SUNSET, Parent = f })
	elseif how == "sky" then
		f.BackgroundColor3 = WHITE
		new("UIGradient", { Name = "Body", Rotation = 90, Color = SKY, Parent = f })
	else
		local top = color:Lerp(WHITE, 0.2)
		f.BackgroundColor3 = top
		new("UIGradient", { Name = "Body", Rotation = 90, Color = ramp({ { 0, WHITE }, { 0.5, Color3.new(0.88 * color.R / top.R + 0.08, 0.88 * color.G / top.G + 0.08, 0.88 * color.B / top.B + 0.08) }, { 1, Color3.new(0.76 * color.R / top.R, 0.76 * color.G / top.G, 0.76 * color.B / top.B) } }), Parent = f })
	end
	if how == "tile" or how == "rainbow" then
		new("Frame", { Name = "Strip", BackgroundColor3 = color:Lerp(Color3.fromRGB(30, 0, 40), 0.62), BackgroundTransparency = 0.45, Size = UDim2.new(1, -8, 0, 17), Position = UDim2.new(0, 4, 1, -21), Parent = f })
	end
	local w = if r > 9 then 3 else 2
	new("Frame", { Name = "Rim", BackgroundTransparency = 1, Size = UDim2.new(1, -2 * w, 1, -2 * w), Position = UDim2.fromOffset(w, w), Parent = f }, {
		Kit.corner(math.max(r - w, 3)),
		new("UIStroke", { Thickness = w, Color = color:Lerp(WHITE, 0.62), Transparency = 0.12, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	f:SetAttribute("Shadow", stroke)
	pcall(function()
		new("UIShadow", { Color = Color3.new(0, 0, 0), Transparency = 0.55, BlurRadius = UDim.new(0, 4), Offset = UDim2.fromOffset(0, 4), Spread = UDim2.fromOffset(stroke, stroke), ZIndex = -1, Parent = f })
	end)
end
-- red number in the corner: something waits here
function Kit.badge(n: number): any
	local b = Kit.block(T.Red, { Name = "Badge", Look = "plate", Radius = 8, Stroke = 4, Size = UDim2.fromOffset(38, 36), Position = UDim2.new(1, -30, 0, -8), ZIndex = 8 })
	Kit.text(tostring(n), 23, { Name = "N", Size = UDim2.fromScale(1, 1), Parent = b })
	return b
end

-- rounded block. Look: "tile" / "rainbow" / "plate" (see Kit.finish), "flat" = only a colour; buttons are plates by themselves.
-- Studs = size of one stud. T.Panel2 and T.Cell are not colours but "a darker place in the window": see-through black with a thinner outline
function Kit.block(color: Color3, props: Props?, children: { any }?): any
	local p: Props = { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1) }
	local r, s, class, tile, look = 12, 4, "Frame", nil :: number?, nil :: string?
	local inset = color == T.Panel2 or color == T.Cell
	if inset then
		p.BackgroundColor3, p.BackgroundTransparency, s = Color3.fromRGB(24, 4, 44), if color == T.Cell then 0.74 else 0.6, 3
	end
	for k, v in props or {} do
		if k == "Radius" then r = v elseif k == "Studs" then tile = v elseif k == "Look" then look = v elseif k == "Stroke" then s = if inset and v > 0 then 3 else v elseif k == "Class" then class = v else p[k] = v end
	end
	r = math.min(r, if r > 40 then r else 13)
	local f = new(class, p, { Kit.corner(r) })
	if s > 0 then
		Kit.stroke(s).Parent = f
	end
	if not look then look = if inset or class == "TextBox" or p.BackgroundTransparency then "flat" elseif class == "TextButton" or tile then "plate" else "flat" end
	if look ~= "flat" then
		Kit.finish(f, color, r, s, look :: string)
		if tile or class == "TextButton" then Kit.studs(tile or 24).Parent = f end
	end
	for _, c in children or {} do
		c.Parent = f
	end
	return f
end

function Kit.button(text: string, color: Color3, props: Props?, click: (() -> ())?): any
	local size, icon = 22, nil
	local p: Props = { Class = "TextButton", Text = "", AutoButtonColor = false, Radius = 12 }
	for k, v in props or {} do
		if k == "TextSize" then size = v elseif k == "Icon" then icon = v else p[k] = v end
	end
	local b = Kit.block(color, p)
	-- as large as the button allows
	local side: UDim2 = p.Size or UDim2.fromScale(1, 1)
	if side.Y.Scale == 0 then size = math.min(math.round(size * 1.25), math.floor(side.Y.Offset * 0.6)) end
	if side.X.Scale == 0 and #text > 1 then size = Kit.fit(text, size, side.X.Offset - (if icon then size + 36 else 26)) end
	if icon then
		new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
			Kit.icon(icon, { Size = UDim2.fromOffset(size + 12, size + 12), LayoutOrder = 1, ZIndex = 3 }),
			Kit.text(text, size, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 3 }),
		})
	else
		Kit.text(text, size, { Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b })
	end
	if click and Kit.press then
		Kit.press(b)
		Kit.click(b, click)
	end
	return b
end

-- One tap is always enough. A finger that slips a little, or a button that shrinks under it, makes the engine drop "Activated";
-- then the tap counts anyway if it ended on (or right beside) the place where the button stood when it was pressed.
Kit.down = false -- a finger or the mouse is held: nothing may be rebuilt under it
Kit.later = nil :: (() -> ())?
local UIS = game:GetService("UserInputService")
local held: { b: GuiButton, at: Vector2, size: Vector2, f: () -> () }? = nil
local function pointer(i: InputObject): boolean return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
UIS.InputBegan:Connect(function(i) if pointer(i) then Kit.down = true end end)
UIS.InputEnded:Connect(function(i)
	if not pointer(i) then return end
	Kit.down = false
	local h = held
	held = nil
	task.defer(function() -- first the engine may report the click itself
		if h then
			local p, near = Vector2.new(i.Position.X, i.Position.Y), 14
			if h.b.Parent and p.X > h.at.X - near and p.Y > h.at.Y - near and p.X < h.at.X + h.size.X + near and p.Y < h.at.Y + h.size.Y + near then h.f() end
		end
		local f = Kit.later
		Kit.later = nil
		if f and not Kit.down then f() end
	end)
end)
function Kit.click(b: GuiButton, f: () -> ())
	local last = 0
	local function go()
		if os.clock() - last < 0.12 then return end -- one tap, one action
		last = os.clock()
		f()
	end
	b.MouseButton1Down:Connect(function() held = { b = b, at = b.AbsolutePosition, size = b.AbsoluteSize, f = go } end)
	b.Activated:Connect(go)
end
-- runs now, or after the finger is lifted
function Kit.calm(f: () -> ()) if Kit.down then Kit.later = f else f() end end

function Kit.list(gap: number, horizontal: boolean?, align: any?): any
	return new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, HorizontalAlignment = align or (if horizontal then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center), VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top })
end
function Kit.grid(w: number, h: number, gap: number): any
	return new("UIGridLayout", { CellSize = UDim2.fromOffset(w, h), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder })
end
function Kit.scroll(props: Props?, children: { any }?): any
	local p: Props = { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = T.Ink, ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = true }
	for k, v in props or {} do
		p[k] = v
	end
	local s = new("ScrollingFrame", p, { Kit.pad(5) })
	for _, c in children or {} do
		c.Parent = s
	end
	return s
end

export type Window = { root: any, body: any, close: any }
-- a big coloured plate with the name on it, an icon that sticks out and a close button
function Kit.window(title: string, icon: string, color: Color3, w: number, h: number): Window
	local root = Kit.block(color, { Name = title, Look = "plate", Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Radius = 13, Stroke = 6 })
	Kit.icon(icon, { Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(-20, -26), ZIndex = 3, Parent = root })
	Kit.text(title, 42, { Size = UDim2.new(1, -170, 0, 66), Position = UDim2.fromOffset(82, 4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = root })
	local close = Kit.button("X", T.Red, { Name = "Close", Size = UDim2.fromOffset(58, 58), Position = UDim2.new(1, -44, 0, -16), TextSize = 30, Radius = 10, Stroke = 5, ZIndex = 4, Parent = root })
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, -32, 1, -88), Position = UDim2.fromOffset(16, 74), Parent = root })
	return { root = root, body = body, close = close }
end

-- a black bar of a film (i = 0 above, 1 below) also covers what lies outside the safe area of a phone: beside the camera hole and under the lower edge
function Kit.edge(bar: any, i: number)
	new("Frame", { Name = "Edge", BackgroundColor3 = bar.BackgroundColor3, Size = UDim2.new(3, 0, 1, 300), AnchorPoint = Vector2.new(0.5, 1 - i), Position = UDim2.fromScale(0.5, 1 - i), ZIndex = bar.ZIndex, Parent = bar })
end
-- progress bar: a dark groove with a glossy strip inside, like a tube of paint. Kit.fill(bar, 0..1, seconds?) moves it
function Kit.bar(value: number, color: Color3, text: string, props: Props?): any
	local b = Kit.block(Color3.fromRGB(36, 14, 58), { Radius = 10, Stroke = 3 })
	for k, v in props or {} do
		b[k] = v
	end
	local tall = b.Size.Y.Offset
	local track = new("Frame", { Name = "Track", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), Parent = b })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), Parent = track }, {
		Kit.corner(7),
		new("UIGradient", { Rotation = 90, Color = ramp({ { 0, color:Lerp(WHITE, 0.45) }, { 0.45, color }, { 1, Kit.shade(color, 0.66) } }) }),
		new("UISizeConstraint", { MinSize = Vector2.new(math.max(tall - 8, 14), 0) }), -- never a thin splinter
		new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, Size = UDim2.new(1, -10, 0.2, 0), Position = UDim2.new(0, 5, 0.12, 0) }, { Kit.corner(4) }),
	})
	local _ = fill
	Kit.text(text, 17, { Name = "Label", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b })
	Kit.fill(b, value)
	return b
end
function Kit.fill(bar: any, value: number, time: number?)
	local f, v = bar.Track.Fill, math.clamp(value, 0, 1)
	f.Visible = v > 0.001
	if time then game:GetService("TweenService"):Create(f, TweenInfo.new(time), { Size = UDim2.fromScale(v, 1) }):Play() else f.Size = UDim2.fromScale(v, 1) end
end

-- tabs row; returns the row, calls pick(name)
function Kit.tabs(names: { string }, active: string, _color: Color3, pick: (string) -> ()): any
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) }, { Kit.list(10, true, Enum.HorizontalAlignment.Center) })
	for i, n in names do
		local b = Kit.button(n, if n == active then T.Yellow else T.Grey, { Size = UDim2.new(1 / #names, -10, 0, 44), TextSize = if #names > 4 then 15 elseif #n > 8 then 18 else 21, LayoutOrder = i, Parent = row }, function()
			pick(n)
		end)
		b:SetAttribute("Sound", "tab")
	end
	return row
end

function Kit.clear(f: any)
	for _, c in f:GetChildren() do
		c:Destroy()
	end
end
return Kit
