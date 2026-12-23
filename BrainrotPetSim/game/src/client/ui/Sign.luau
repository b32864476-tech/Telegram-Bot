--!strict
-- Signs that hang in the world, above eggs and pets and in the gates: the same glossy studded plates as the windows.
-- Everything is measured in shares of the sign, so that it looks the same from near and from far.
local Kit = require(script.Parent.Kit)
local T = Kit.T
local M = {}
local WHITE = Color3.new(1, 1, 1)
type Box = { f: any, w: number, h: number }

local function stroke(o: any, share: number, px: number, color: Color3?)
	local s = Kit.stroke(px, color, o:IsA("TextLabel"))
	pcall(function()
		s.StrokeSizingMode = (Enum :: any).StrokeSizingMode.ScaledSize
		s.Thickness = share
	end)
	s.Parent = o
end
local function place(o: any, b: Box, x: number, y: number, w: number, h: number)
	o.Size, o.Position = UDim2.fromScale(w / b.w, h / b.h), UDim2.fromScale(x / b.w, y / b.h)
end
function M.plate(b: Box, x: number, y: number, w: number, h: number, color: Color3, studs: number?, z: number?): Box
	local low, layer = math.min(w, h), z or 1
	local f = Kit.new("Frame", { Name = "Plate", BackgroundColor3 = WHITE, ZIndex = layer }, {
		Kit.new("UICorner", { CornerRadius = UDim.new(16 / low, 0) }),
		Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(WHITE, 0.2), Kit.shade(color, 0.7)) }),
	})
	stroke(f, 7 / low, 3)
	local rim = Kit.new("Frame", { Name = "Rim", BackgroundTransparency = 1, ZIndex = 2, Parent = f }, { Kit.new("UICorner", { CornerRadius = UDim.new(13 / low, 0) }) })
	place(rim, { f = f, w = w, h = h }, 4, 4, w - 8, h - 8)
	stroke(rim, 4 / low, 1.5, color:Lerp(WHITE, 0.62))
	if studs then
		local nx, ny = math.max(math.round((w - 20) / studs), 1), math.max(math.round((h - 20) / studs), 1)
		local s = Kit.studs(studs)
		s:SetAttribute("Nx", nx)
		s:SetAttribute("Ny", ny)
		s.TileSize = UDim2.fromScale(1 / nx, 1 / ny)
		place(s, { f = f, w = w, h = h }, 10, 10, w - 20, h - 20)
		s.Parent = f
	end
	place(f, b, x, y, w, h)
	f.Parent = b.f
	return { f = f, w = w, h = h }
end
function M.text(b: Box, x: number, y: number, w: number, h: number, words: string, color: Color3?, left: boolean?): any
	local t = Kit.new("TextLabel", { BackgroundTransparency = 1, FontFace = T.Face, TextScaled = true, Text = words, TextColor3 = color or WHITE, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, ZIndex = 4 })
	place(t, b, x, y, w, h)
	stroke(t, 0.085, 2)
	t.Parent = b.f
	return t
end
function M.icon(b: Box, x: number, y: number, size: number, name: string)
	local i = Kit.icon(name, { ZIndex = 4 })
	place(i, b, x, y, size, size)
	i.Parent = b.f
end
-- coin and price on a green plate
function M.price(b: Box, x: number, y: number, w: number, h: number, words: string): (Box, any)
	local p = M.plate(b, x, y, w, h, T.Green, 26, 3)
	M.icon(p, w * 0.07, h * 0.08, h * 0.84, "Coin")
	return p, M.text(p, w * 0.1 + h * 0.84, h * 0.13, w * 0.84 - h * 0.84, h * 0.74, words)
end
-- Water, the zone borders and smoke are see-through, and the engine paints them over a name that hangs in front of them.
-- So a name that the camera really sees is drawn on top of everything; as soon as something solid stands before it, it hides behind it as usual.
local boards: { BillboardGui } = {}
local turn = 0
game:GetService("RunService").Heartbeat:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local eye = cam.CFrame.Position
	for _ = 1, math.min(#boards, 5) do -- a few in every frame
		turn = turn % #boards + 1
		local g = boards[turn]
		if not g.Parent then
			boards[turn] = boards[#boards]
			boards[#boards] = nil
			if #boards == 0 then return end
			continue
		end
		local on = g.Adornee :: any
		if not on or not g.Enabled then continue end
		local way = (if on:IsA("Attachment") then on.WorldPosition else on.Position) + g.StudsOffsetWorldSpace - eye
		local far = way.Magnitude
		if far > g.MaxDistance + 30 or far < 1 then continue end
		local free = true
		local from, left = eye, way
		for _ = 1, 3 do -- looks through glass and borders
			local hit = workspace:Raycast(from, left)
			if not hit then break end
			if hit.Instance and hit.Instance.Transparency < 0.3 then free = false break end
			from = hit.Position + way.Unit * 0.5
			left = eye + way - from
			if left:Dot(way) <= 0 then break end
		end
		if g.AlwaysOnTop ~= free then g.AlwaysOnTop = free end
	end
end)
local function board(at: Instance, w: number, h: number, studs: number): (BillboardGui, Box)
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.MaxDistance, g.ZIndexBehavior = UDim2.fromScale(w / studs, h / studs), 0, 520, Enum.ZIndexBehavior.Sibling
	;(g :: any).DistanceLowerLimit = 34 -- a name right in front of the camera does not cover the screen
	g.Adornee = at :: any
	g.AlwaysOnTop = true
	table.insert(boards, g)
	return g, { f = g, w = w, h = h }
end
function M.egg(at: Instance, name: string, price: string, best: string, rarity: string): BillboardGui
	local g, b = board(at, 680, 256, 40)
	local p = M.plate(b, 10, 10, 660, 236, T.Purple, 30)
	M.text(p, 24, 16, 612, 60, name)
	M.price(p, 185, 82, 290, 78, price)
	Kit.rare(M.text(p, 24, 172, 612, 46, "Best: " .. best), rarity)
	g.Parent = at
	return g
end
-- lines without a plate, fat round letters with a black outline, one close under the other
local function lines(b: Box, list: { any })
	local y = 4
	for _, q in list do
		local t = M.text(b, 14, y, b.w - 28, q.h, q.t, q.c)
		t.FontFace, t.Name = T.Round, q.n
		t:SetAttribute("Round", true)
		local s = t:FindFirstChildOfClass("UIStroke") :: any
		s.Color = Color3.new(0, 0, 0)
		pcall(function() s.Thickness = 0.1 end)
		if q.rare then Kit.rare(t, q.rare) elseif q.shine then Kit.shine(t, q.shine) end
		y += q.h * 0.94
	end
end
-- a pet on a stand: name, rarity, boost
function M.pet(at: Instance, name: string, rarity: string, boost: string): BillboardGui
	local g, b = board(at, 760, 172, 40)
	lines(b, { { n = "Name", t = name, h = 72, rare = rarity }, { n = "Rarity", t = string.upper(rarity), h = 46, c = WHITE }, { n = "Boost", t = boost, h = 50, c = Color3.fromRGB(140, 255, 92) } })
	g.Parent = at
	return g
end
-- over a leader on a stand: what for, the name, how much; the last line has the colours and the light of a legendary pet
function M.star(at: Instance, what: string, name: string, much: string): BillboardGui
	local g, b = board(at, 620, 176, 40)
	g.Name = "Star"
	lines(b, { { n = "What", t = what, h = 40, c = Color3.fromRGB(190, 214, 255) }, { n = "Name", t = name, h = 64, c = WHITE }, { n = "Much", t = much, h = 66, shine = "Legendary" } })
	g.Parent = at
	return g
end
-- over the head of a pet that follows a player: mutation, name in the colours of the rarity, size, boost. What it does not have is not written
function M.tag(on: BasePart, up: number, x: { name: string, rarity: string, boost: string, color: Color3, far: number, label: string?, look: string?, size: string? }): BillboardGui
	local list = {}
	if x.label then table.insert(list, { n = "Mutation", t = x.label, h = 46, shine = x.look }) end
	table.insert(list, { n = "Name", t = x.name, h = 62, rare = x.rarity })
	if x.size then table.insert(list, { n = "Size", t = x.size, h = 40, c = WHITE }) end
	table.insert(list, { n = "Boost", t = x.boost, h = 48, c = x.color:Lerp(WHITE, 0.12) })
	local h = 10
	for _, q in list do h += q.h * 0.94 end
	local g, b = board(on, 460, h, 44)
	g.MaxDistance, g.StudsOffsetWorldSpace = x.far, Vector3.new(0, up + (h - 124) / 88, 0) -- the lowest line always keeps its place
	;(g :: any).DistanceLowerLimit = 26
	g.Name = "PetTag"
	lines(b, list)
	g.Parent = on
	return g
end
return M
