--!strict
-- Flat 2D icons: one picture with all of them, unpacked from Assets/Sheet at the start. No upload is needed.
-- (If you upload out/icons_atlas.png yourself, put its id into Config.IconSheet and the game uses that picture.)
local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Pack = require(script.Parent.Parent.Shared.Pack)
local Config = require(script.Parent.Parent.Shared.Config)
local M = {}
type Head = { w: number, h: number, p: number, cols: number, cell: number, names: { string } }
local place: { [string]: Vector2 }, small: { [string]: Vector2 } = {}, {}
local cell, content = 170, nil :: any
local waiting: { ImageLabel } = {}

local function unpackSheet(): (Head, buffer)
	local folder = RS:WaitForChild("Assets"):WaitForChild("Sheet")
	local parts = {}
	for i = 1, #folder:GetChildren() do parts[i] = (folder:WaitForChild(tostring(i)) :: StringValue).Value end
	local b = Pack.base64(table.concat(parts))
	local n = buffer.readu32(b, 0)
	local head: Head = HttpService:JSONDecode(buffer.readstring(b, 4, n))
	local o = 4 + n
	local pal = table.create(head.p, 0)
	for i = 1, head.p do pal[i] = buffer.readu32(b, o); o += 4 end
	local out = buffer.create(head.w * head.h * 4)
	local at, all = 0, head.w * head.h * 4
	while at < all do
		local color, len = pal[buffer.readu8(b, o) + 1], buffer.readu8(b, o + 1)
		o += 2
		if len >= 128 then len = (len - 128) * 256 + buffer.readu8(b, o); o += 1 end
		if color ~= 0 then
			for q = at, at + len * 4 - 4, 4 do buffer.writeu32(out, q, color) end
		end
		at += len * 4
	end
	return head, out
end
local function show(v: ImageLabel)
	local p = place[v:GetAttribute("Icon") :: string]
	if not p then return end
	if type(content) == "string" then v.Image = content else v.ImageContent = content end
	-- small copies are drawn for small places: shrinking the big picture there would make the edges rough
	local function fit()
		local side = math.min(v.AbsoluteSize.X, v.AbsoluteSize.Y)
		if side > 0 and side <= 76 then
			v.ImageRectOffset, v.ImageRectSize = small[v:GetAttribute("Icon") :: string], Vector2.new(68, 68)
		else
			v.ImageRectOffset, v.ImageRectSize = p, Vector2.new(cell, cell)
		end
	end
	fit()
	v:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
end
function M.load()
	local head, pixels = unpackSheet()
	cell = head.cell
	for i, n in head.names do
		place[n] = Vector2.new((i - 1) % head.cols, (i - 1) // head.cols) * cell
		small[n] = Vector2.new((i - 1) % 15 * 68, 852 + (i - 1) // 15 * 68)
	end
	place.Shop, small.Shop = place.Cart, small.Cart
	if Config.IconSheet ~= "" then
		content = Config.IconSheet
	else
		local ok, err = pcall(function()
			local size = Vector2.new(head.w, head.h)
			local img = AssetService:CreateEditableImage({ Size = size })
			img:WritePixelsBuffer(Vector2.zero, size, pixels)
			content = Content.fromObject(img)
		end)
		if not ok then warn("[Brainrot Pet Simulator] Icons are switched off: " .. tostring(err)); return end
	end
	for _, v in waiting do show(v) end
	table.clear(waiting)
end
function M.draw(v: ImageLabel)
	if content then show(v) else table.insert(waiting, v) end
end
return M
