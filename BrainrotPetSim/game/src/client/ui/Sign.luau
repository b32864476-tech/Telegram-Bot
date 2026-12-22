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
local function board(at: Instance, w: number, h: number, studs: number): (BillboardGui, Box)
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.MaxDistance, g.ZIndexBehavior = UDim2.fromScale(w / studs, h / studs), 0, 520, Enum.ZIndexBehavior.Sibling
	;(g :: any).DistanceLowerLimit = 34 -- a name right in front of the camera does not cover the screen
	g.Adornee = at :: any
	return g, { f = g, w = w, h = h }
end
function M.egg(at: Instance, name: string, price: string, best: string, bestColor: Color3): BillboardGui
	local g, b = board(at, 680, 256, 40)
	local p = M.plate(b, 10, 10, 660, 236, T.Purple, 30)
	M.text(p, 24, 16, 612, 60, name)
	M.price(p, 185, 82, 290, 78, price)
	M.text(p, 24, 172, 612, 46, "Best: " .. best, bestColor:Lerp(WHITE, 0.25))
	g.Parent = at
	return g
end
function M.pet(at: Instance, name: string, rarity: string, boost: string): BillboardGui
	local g, b = board(at, 600, 200, 40)
	local col = T.Rarity[rarity]
	local p = M.plate(b, 10, 10, 580, 180, Kit.shade(col, 0.7), 30)
	M.text(p, 20, 12, 540, 56, name)
	local band = M.plate(p, 175, 74, 230, 46, col, nil, 3)
	M.text(band, 10, 6, 210, 34, rarity)
	M.text(p, 20, 128, 540, 36, boost, Color3.fromRGB(180, 255, 238))
	g.Parent = at
	return g
end
-- over the head of a pet that follows a player: name and boost without a plate, both in the colour of the boost
function M.tag(on: BasePart, up: number, name: string, boost: string, color: Color3, far: number): BillboardGui
	local g, b = board(on, 460, 124, 44)
	g.MaxDistance, g.StudsOffsetWorldSpace = far, Vector3.new(0, up, 0)
	;(g :: any).DistanceLowerLimit = 26
	g.Name = "PetTag"
	local edge = Kit.shade(color, 0.3)
	for i, q in { { name, 6, 58, color:Lerp(WHITE, 0.5) }, { boost, 66, 50, color:Lerp(WHITE, 0.08) } } :: { any } do
		local t = M.text(b, 14, q[2], 432, q[3], q[1], q[4])
		local s = t:FindFirstChildOfClass("UIStroke") :: UIStroke
		s.Color = edge
		t.Name = if i == 1 then "Name" else "Boost"
	end
	g.Parent = on
	return g
end
return M
