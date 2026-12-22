--!strict
-- Icons: one picture with all of them, unpacked from Assets/Sheet at the start. No upload is needed.
local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Pack = require(script.Parent.Parent.Shared.Pack)
local M = { scale = 1 } -- scale: how much the whole UI is enlarged on this screen
type Head = { w: number, h: number, p: number, names: { string } }
-- the first sheets hold the big pictures (9 on each), the last ones the middle and the small copies (32 of each)
local order: { [string]: number } = {}
local sheet: { any } = {}
local ready, BIG = false, 0
-- the name of the game: pictures of its letters (gen/logo.py), "LogoB1" = rim of the first one, "LogoF1" = its face
local logo: any, logoRect: any = nil, nil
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

local function unpackSheet(n: number | string): (Head, buffer)
	local folder = RS:WaitForChild("Assets"):WaitForChild("Sheet")
	local parts = {}
	while folder:FindFirstChild(n .. "_" .. #parts + 1) do table.insert(parts, (folder:FindFirstChild(n .. "_" .. #parts + 1) :: StringValue).Value) end
	local b = Pack.base64(table.concat(parts))
	local long = buffer.readu32(b, 0)
	local head: Head = HttpService:JSONDecode(buffer.readstring(b, 4, long))
	local o = 4 + long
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
	local name = v:GetAttribute("Icon") :: string
	local at_ = logoRect and logoRect[string.match(name, "^Logo(%u%d)$") or ""]
	if at_ then
		v.ImageContent, v.ImageRectOffset, v.ImageRectSize = logo, Vector2.new(at_[1], at_[2]), Vector2.new(at_[3], at_[4])
		return
	end
	local i = order[if name == "Shop" then "Cart" else name]
	if not i then return end
	-- there is a copy for every size: shrinking a big picture much makes its edges rough. AbsoluteSize is in points,
	-- sharp screens (Retina, phones) have 2 pixels and more in each, so the copy is always taken larger than the place
	local function fit()
		local side = math.min(v.AbsoluteSize.X, v.AbsoluteSize.Y)
		local n, at, size
		if side > 0 and side <= 30 then
			local q = i % 32
			n, at, size = BIG + i // 32 + 1, Vector2.new(q % 16 * 64, 512 + q // 16 * 64), 64
		elseif side > 0 and side <= 62 then
			local q = i % 32
			n, at, size = BIG + i // 32 + 1, Vector2.new(q % 8 * 128, q // 8 * 128), 128
		else
			n, at, size = i // 9 + 1, Vector2.new(i % 9 % 3 * 341, i % 9 // 3 * 341), 340
		end
		if not sheet[n] then return end
		v.ImageContent = sheet[n]
		v.ImageRectOffset, v.ImageRectSize = at, Vector2.new(size, size)
	end
	fit()
	v:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	v.AncestryChanged:Connect(fit)
end
function M.load()
	local folder, last = RS:WaitForChild("Assets"):WaitForChild("Sheet"), 1
	while folder:FindFirstChild(last + 1 .. "_1") do last += 1 end
	for n = last, 1, -1 do
		local head, pixels = unpackSheet(n)
		if n == last then
			for i, name in head.names do order[name] = i - 1 end
			BIG = math.ceil(#head.names / 9)
		end
		local ok, err = pcall(function()
			local size = Vector2.new(head.w, head.h)
			local img = AssetService:CreateEditableImage({ Size = size })
			img:WritePixelsBuffer(Vector2.zero, size, pixels)
			local c = Content.fromObject(img)
			sheet[n] = c
			-- a finished picture is kept by the engine in a lighter form
			local ok2, r, light = pcall(function() return AssetService:CreateDataModelContentAsync(c) end)
			if ok2 and r == Enum.CreateContentResult.Success then sheet[n] = light end
		end)
		if not ok then warn("[Brainrot Pet Simulator] Icons are switched off: " .. tostring(err)); return end
		task.wait()
	end
	pcall(function()
		local head, pixels = unpackSheet("Logo")
		local size = Vector2.new(head.w, head.h)
		local img = AssetService:CreateEditableImage({ Size = size })
		img:WritePixelsBuffer(Vector2.zero, size, pixels)
		logo = Content.fromObject(img)
		logoRect = (head :: any).rect
	end)
	ready = true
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
	if ready then show(v) else table.insert(waiting, v) end
end

-- one stud on nothing: dark edge on the left and at the bottom, light edge on the top and right, the plates repeat it
local tile: any = nil
local function studTile(): any
	if tile ~= nil then return tile end
	local ok, res = pcall(function()
		local n = 256 -- four times finer than the drawing below, so that the edges stay sharp on big screens
		local b = buffer.create(n * n * 4)
		for py = 0, n - 1 do
			for px = 0, n - 1 do
				local x, y = px / 4, py / 4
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
				buffer.writeu32(b, (py * n + px) * 4, math.round(a * 255) * 16777216 + white * 65793)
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
