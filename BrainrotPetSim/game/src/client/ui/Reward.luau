--!strict
-- "You won" card: the same glossy plate with studs as the windows, the prize in the middle. It goes away by itself.
local Kit = require(script.Parent.Kit)
local T = Kit.T
local M = {}
-- msg is the answer of the server: "You got 1.2K coins + 5 gems!"
function M.build(title: string, icon: string, msg: string, color: Color3, small: string?): any
	local new, px = Kit.new, UDim2.fromOffset
	local root = new("TextButton", { Name = "Reward", Text = "", AutoButtonColor = false, BackgroundColor3 = T.Ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 20 })
	local more = if small then 30 else 0 -- a small line under the title
	local card = Kit.block(color, { Name = "Card", Look = "plate", Studs = 30, Size = px(470, 346 + more), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Radius = 13, Stroke = 6, ZIndex = 22, Parent = root })
	Kit.text(title, Kit.fit(title, 50, 370), { Name = "Title", Size = px(470, 60), Position = px(0, 16), TextColor3 = Color3.fromRGB(255, 232, 70), Outline = 5, ZIndex = 3, Parent = card })
	if small then Kit.text(small, Kit.fit(small, 20, 440), { Name = "Small", Size = px(470, 26), Position = px(0, 76), ZIndex = 3, Parent = card }) end
	local cell = Kit.block(T.Cell, { Name = "Cell", Size = px(190, 176), Position = px(140, 88 + more), ZIndex = 3, Parent = card })
	local pic = Kit.icon(icon, { Name = "Pic", Size = px(156, 156), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4, Parent = cell })
	local what: string = string.gsub(string.gsub(string.gsub(msg, "^You got ", ""), "!$", ""), "%u?%l%l%l+", string.upper) -- 5Qi coins: only the word grows
	Kit.text(what, Kit.fit(what, 38, 430), { Name = "What", Size = px(470, 50), Position = px(0, 274 + more), ZIndex = 3, Parent = card })
	return { root = root, card = card, pic = pic }
end
return M
