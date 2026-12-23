--!strict
-- The hint of the tutorial: glossy plate with studs, a picture of what to do, a yellow tag with the number of the step.
local Kit = require(script.Parent.Kit)
local T = Kit.T
local M = {}
local PIC: { [string]: string } = { coins = "Coin", egg = "egg_W1E1", auto = "Sword", menu = "Gift", gate = "Lock", foe = "Sword", power = "Bolt", run = "Boot" }
function M.build(): any
	local px = UDim2.fromOffset
	local box = Kit.block(T.Blue, { Name = "Quest", Look = "plate", Studs = 26, Size = px(640, 88), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -126), Radius = 13, Stroke = 5, ZIndex = 8 })
	local cell = Kit.block(Color3.fromRGB(44, 88, 214), { Name = "Cell", Look = "plate", Size = px(62, 62), Position = px(15, 13), Radius = 12, Stroke = 4, ZIndex = 9, Parent = box })
	Kit.new("Frame", { Name = "Pic", BackgroundTransparency = 1, Size = px(54, 54), Position = px(4, 4), ZIndex = 10, Parent = cell })
	Kit.text("", 27, { Name = "Label", Size = px(530, 72), Position = px(94, 10), TextWrapped = true, ZIndex = 9, Parent = box })
	local tag = Kit.block(T.Yellow, { Name = "Tag", Look = "plate", Size = px(150, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -6), Radius = 10, Stroke = 4, ZIndex = 10, Parent = box })
	Kit.text("", 20, { Name = "N", Size = UDim2.fromScale(1, 1), ZIndex = 11, Parent = tag })
	return box
end
function M.show(box: any, text: string, goal: string, n: number, all: number)
	box.Label.Text = text
	box.Tag.N.Text = if all > 1 then "QUEST " .. n .. "/" .. all else "QUEST"
	Kit.clear(box.Cell.Pic)
	Kit.icon(PIC[goal] or "Coin", { ZIndex = 10, Parent = box.Cell.Pic })
end
return M
