--!strict
-- Small set of building blocks. Every window is made only from these, so the style stays the same everywhere.
local T = require(script.Parent.Parent.Parent.Shared.Theme)
local Kit = {}
Kit.T = T
-- set by the client: how to draw a flat icon, a pet or egg picture, and how to play sounds/animations (nil in the preview)
Kit.drawIcon = nil :: ((ImageLabel) -> ())?
Kit.drawPet = nil :: ((ViewportFrame, string) -> ())?
Kit.press = nil :: ((GuiButton) -> ())?
Kit.pop = nil :: ((GuiObject) -> ())?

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
	return math.max(math.min(size, math.floor(width / (#t * 0.54 + 0.5))), 9)
end
function Kit.text(text: string, size: number, props: Props?): any
	local p: Props = { Text = text, TextSize = size, Font = T.Font, TextColor3 = T.Text, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 6), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }
	local outline = math.clamp(size / 9, 1.4, 4)
	for k, v in props or {} do
		if k == "Outline" then outline = v else p[k] = v end
	end
	local l = new("TextLabel", p)
	if outline > 0 then
		Kit.stroke(outline, nil, true).Parent = l
	end
	return l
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

-- rounded block with outline and a darker bottom lip (matte jelly look)
function Kit.block(color: Color3, props: Props?, children: { any }?): any
	local p: Props = { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1) }
	local r, s, class = 12, 3, "Frame"
	for k, v in props or {} do
		if k == "Radius" then r = v elseif k == "Stroke" then s = v elseif k == "Class" then class = v else p[k] = v end
	end
	local f = new(class, p, { Kit.corner(r) })
	if s > 0 then
		Kit.stroke(s).Parent = f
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
	local b = Kit.block(color, p, {
		new("Frame", { Name = "Face", BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, { Kit.corner(p.Radius) }),
		new("Frame", { Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, Size = UDim2.new(1, -14, 0, 5), Position = UDim2.fromOffset(7, 5), ZIndex = 2 }, { Kit.corner(4) }),
	})
	if icon then
		new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
			Kit.icon(icon, { Size = UDim2.fromOffset(size + 14, size + 14), LayoutOrder = 1, ZIndex = 3 }),
			Kit.text(text, size, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 3 }),
		})
	else
		Kit.text(text, size, { Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b })
	end
	if click and Kit.press then
		Kit.press(b)
		b.Activated:Connect(click)
	end
	return b
end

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

-- square studs pattern for headers
function Kit.studs(color: Color3, w: number, h: number): any
	local f = new("Frame", { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.new(1, -24, 1, -8), Position = UDim2.fromOffset(12, 4), ClipsDescendants = true })
	local step = 30
	for x = 0, math.floor(w / step) do
		for y = 0, math.floor(h / step) do
			new("Frame", { BackgroundColor3 = Kit.shade(color, 0.86), BackgroundTransparency = 0.25, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(x * step + 5, y * step + 5), Parent = f }, { Kit.corner(4) })
		end
	end
	return f
end

export type Window = { root: any, body: any, close: any }
-- window with a coloured header, icon that sticks out and a round close button
function Kit.window(title: string, icon: string, color: Color3, w: number, h: number): Window
	local root = Kit.block(T.Panel, { Name = title, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Radius = 22, Stroke = 5 })
	local head = new("Frame", { Name = "Head", BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 68), Parent = root }, { Kit.corner(22) })
	new("Frame", { BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -24), Parent = head })
	Kit.studs(color, w - 40, 60).Parent = head
	new("Frame", { BackgroundColor3 = T.Ink, Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 1, -2), Parent = head })
	Kit.icon(icon, { Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0, 14, 0.5, -29), ZIndex = 3, Parent = head })
	Kit.text(title, 38, { Size = UDim2.new(1, -170, 1, 0), Position = UDim2.fromOffset(82, -1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = head })
	local close = Kit.button("X", T.Red, { Name = "Close", Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -40, 0, -14), TextSize = 28, Radius = 16, Stroke = 4, ZIndex = 4, Parent = root })
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, -32, 1, -92), Position = UDim2.fromOffset(16, 82), Parent = root })
	return { root = root, body = body, close = close }
end

function Kit.bar(value: number, color: Color3, text: string, props: Props?): any
	local b = Kit.block(T.Ink, { Radius = 10, Stroke = 3 })
	for k, v in props or {} do
		b[k] = v
	end
	new("Frame", { Name = "Fill", BackgroundColor3 = color, Size = UDim2.new(math.clamp(value, 0.03, 1), 0, 1, 0), Parent = b }, {
		Kit.corner(10),
		new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, Size = UDim2.new(1, -12, 0, 4), Position = UDim2.fromOffset(6, 4) }, { Kit.corner(3) }),
	})
	Kit.text(text, 17, { Name = "Label", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b })
	return b
end

-- tabs row; returns the row, calls pick(name)
function Kit.tabs(names: { string }, active: string, color: Color3, pick: (string) -> ()): any
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) }, { Kit.list(10, true, Enum.HorizontalAlignment.Center) })
	for i, n in names do
		Kit.button(n, if n == active then color else T.Grey, { Size = UDim2.new(1 / #names, -10, 0, 42), TextSize = 21, LayoutOrder = i, Parent = row }, function()
			pick(n)
		end)
	end
	return row
end

function Kit.clear(f: any)
	for _, c in f:GetChildren() do
		c:Destroy()
	end
end
return Kit
