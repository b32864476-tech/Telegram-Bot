--!strict
-- The very first picture, shown before the game itself has been downloaded. The big loading screen replaces it.
local Players, First = game:GetService("Players"), game:GetService("ReplicatedFirst")
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "Boot", true, 4, false
local back = Instance.new("Frame")
back.Size, back.BackgroundColor3, back.BorderSizePixel, back.Parent = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 0, gui
local g = Instance.new("UIGradient")
g.Rotation, g.Color, g.Parent = 90, ColorSequence.new(Color3.fromRGB(46, 132, 255), Color3.fromRGB(134, 54, 236)), back
pcall(function() -- the same studs as on the big loading screen (client/Art.luau)
	local n = 64
	local b = buffer.create(n * n * 4)
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local white, a = 0, 0
			if x >= 12 and x < 52 and y >= 12 and y < 52 then
				if x < 18 or y >= 46 then a = 0.27 elseif x >= 49 or y < 15 then white, a = 255, 0.26 else white, a = 255, 0.09 end
			elseif x >= 8 and x < 12 and y >= 18 and y < 56 or y >= 52 and y < 56 and x >= 8 and x < 46 then a = 0.1 end
			buffer.writeu32(b, (y * n + x) * 4, math.round(a * 255) * 16777216 + white * 65793)
		end
	end
	local img = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(n, n) })
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
	local v = Instance.new("ImageLabel")
	v.Name, v.BackgroundTransparency, v.Size, v.ImageTransparency, v.ScaleType, v.TileSize = "Studs", 1, UDim2.fromScale(1, 1), 0.35, Enum.ScaleType.Tile, UDim2.fromOffset(64, 64)
	v.ImageContent = Content.fromObject(img)
	v.Parent = back
end)
local l = Instance.new("TextLabel")
l.Size, l.BackgroundTransparency, l.Text, l.TextSize, l.TextColor3, l.Parent = UDim2.fromScale(1, 1), 1, "LOADING...", 44, Color3.new(1, 1, 1), back
l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local s = Instance.new("UIStroke")
s.Thickness, s.Color, s.LineJoinMode, s.Parent = 3, Color3.fromRGB(14, 10, 24), Enum.LineJoinMode.Round, l
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
First:RemoveDefaultLoadingScreen()
