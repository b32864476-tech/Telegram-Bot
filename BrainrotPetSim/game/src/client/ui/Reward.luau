--!strict
-- "You won" card: the same glossy plate with studs as the windows, the prize in the middle. It goes away by itself.
local Kit = require(script.Parent.Kit)
local T = Kit.T
local L = require(script.Parent.Parent.Parent.Shared.Logic)
local M = {}
-- msg is the answer of the server: "You got 1.2K coins + 5 gems!"
-- button: a word on a big button under the prize, then the card waits for the player
function M.build(title: string, icon: string, msg: string, color: Color3, small: string?, button: string?): any
	local new, px = Kit.new, UDim2.fromOffset
	local root = new("TextButton", { Name = "Reward", Text = "", AutoButtonColor = false, BackgroundColor3 = T.Ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 20 })
	local more = if small then 30 else 0 -- a small line under the title
	local wide = if #title > 10 then 580 else 470 -- a long title needs air on both sides
	local card = Kit.block(color, { Name = "Card", Look = "plate", Studs = 30, Size = px(wide, 346 + more + (if button then 96 else 0)), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Radius = 13, Stroke = 6, ZIndex = 22, Parent = root })
	Kit.text(title, Kit.fit(title, 50, wide - 110), { Name = "Title", Size = px(wide, 60), Position = px(0, 16), TextColor3 = Color3.fromRGB(255, 232, 70), Outline = 5, ZIndex = 3, Parent = card })
	if small then Kit.text(small, Kit.fit(small, 20, 440), { Name = "Small", Size = px(wide, 26), Position = px(0, 76), ZIndex = 3, Parent = card }) end
	local cell = Kit.block(T.Cell, { Name = "Cell", Size = px(190, 176), Position = px((wide - 190) / 2, 88 + more), ZIndex = 3, Parent = card })
	local id = string.match(icon, "^pet_(%w+)")
	local pet = id and L.pet(id)
	if pet then Kit.scene(pet.world, 13).Parent = cell end
	local pic = Kit.icon(icon, { Name = "Pic", Size = px(156, 156), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4, Parent = cell })
	local what: string = string.gsub(string.gsub(string.gsub(msg, "^You got ", ""), "!$", ""), "%u?%l%l%l+", string.upper) -- 5Qi coins: only the word grows
	Kit.text(what, Kit.fit(what, 38, wide - 60), { Name = "What", Size = px(wide, 50), Position = px(0, 274 + more), ZIndex = 3, Parent = card })
	local claim = nil
	if button then claim = Kit.button(button, T.Green, { Name = "Claim", Size = px(250, 70), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), TextSize = 34, Radius = 16, Stroke = 5, ZIndex = 5, Parent = card }) end
	return { root = root, card = card, pic = pic, claim = claim }
end
return M
