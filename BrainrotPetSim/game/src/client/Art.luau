--!strict
-- Icons: one picture with all of them, unpacked from Assets/Sheet at the start. No upload is needed.
-- (If you upload out/icons_atlas.png yourself, put its id into Config.IconSheet and the game uses that picture.)
local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Pack = require(script.Parent.Parent.Shared.Pack)
local Config = require(script.Parent.Parent.Shared.Config)
local M = { scale = 1 } -- scale: how much the whole UI is enlarged on this screen
type Head = { w: number, h: number, p: number, cols: number, cell: number, names: { string } }
local place: { [string]: Vector2 }, small: { [string]: Vector2 } = {}, {}
local cell, content = 170, nil :: any
local waiting: { ImageLabel } = {}
-- pictures of the lucky wheel: see Shared/Disc
local Disc, Theme = require(script.Parent.Parent.Shared.Disc), require(script.Parent.Parent.Shared.Theme)
local big: { [string]: any } = {}
local function wheel(name: string): any
	if big[name] == nil then
		big[name] = false
		local ok, res = pcall(function()
			local img = AssetService:CreateEditableImage({ Size = Disc.Size[name] })
			img:WritePixelsBuffer(Vector2.zero, Disc.Size[name], Disc.draw(name, Theme.Wheel, task.wait))
			return Content.fromObject(img)
		end)
		if ok then big[name] = res end
	end
	return big[name]
end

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
	v.AncestryChanged:Connect(fit)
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
	for name in Disc.Size do wheel(name) end
end
function M.draw(v: ImageLabel)
	local name = v:GetAttribute("Icon") :: string
	if Disc.Size[name] then
		if big[name] then v.ImageContent = big[name] end
		return
	end
	if content then show(v) else table.insert(waiting, v) end
end

-- one stud on nothing: dark edge on the left and at the bottom, light edge on the top and right, the plates repeat it
local tile: any = nil
local function studTile(): any
	if tile ~= nil then return tile end
	local ok, res = pcall(function()
		local n = 64
		local b = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local white, a = 0, 0
				if x >= 12 and x < 52 and y >= 12 and y < 52 then
					if x < 18 or y >= 46 then
						a = if x < 18 and y >= 46 then 0.34 else 0.27
					elseif x >= 49 or y < 15 then
						white, a = 255, 0.26
					else
						white, a = 255, 0.09
					end
				elseif x >= 8 and x < 12 and y >= 18 and y < 56 or y >= 52 and y < 56 and x >= 8 and x < 46 then
					a = 0.1
				end
				buffer.writeu32(b, (y * n + x) * 4, math.round(a * 255) * 16777216 + white * 65793)
			end
		end
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
		return Content.fromObject(img)
	end)
	tile = if ok then res else false
	return tile
end
function M.studs(v: ImageLabel)
	local c = studTile()
	if not c then v.Visible = false; return end
	v.ImageContent = c
	local want = v:GetAttribute("Studs") :: number
	local function fit()
		local nx, ny = v:GetAttribute("Nx") :: number?, v:GetAttribute("Ny") :: number?
		if nx and ny then v.TileSize = UDim2.fromScale(1 / nx, 1 / ny) return end
		-- the interface, the windows and the top layer have different scales
		local size, scale = v.AbsoluteSize, M.scale
		local full = v:FindFirstAncestor("Full")
		local by = full and full:FindFirstChildOfClass("UIScale")
		if by then scale = by.Scale end
		if size.X > 0 and size.Y > 0 then
			v.TileSize = UDim2.fromScale(1 / math.max(math.round(size.X / scale / want), 1), 1 / math.max(math.round(size.Y / scale / want), 1))
		end
	end
	fit()
	v:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
end
return M
