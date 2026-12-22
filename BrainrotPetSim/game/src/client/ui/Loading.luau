--!strict
-- Loading picture in the style of the windows: studded sky, glossy plate with the progress bar and a tip under it.
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Parent.Parent.Shared.Theme)
local M = {}
M.Tips = {
	"Pets fight on their own. Bring them close to the coins!",
	"Five equal pets make one Golden pet in the Fusion Lab.",
	"Spin the Lucky Wheel every hour for a free prize.",
	"Better eggs wait in every new zone.",
	"Gifts grow while you play. Do not forget to claim them!",
	"A rebirth gives you more coins forever.",
}
function M.build(): any
	local new, px = Kit.new, UDim2.fromOffset
	local root = new("Frame", { Name = "Loading", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(4, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 60, Active = true }, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(52, 150, 255)), ColorSequenceKeypoint.new(0.38, Color3.fromRGB(52, 150, 255)), ColorSequenceKeypoint.new(0.62, Color3.fromRGB(150, 62, 240)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 62, 240)) }) }),
	})
	local studs = Kit.studs(64)
	studs.Size, studs.Position, studs.ZIndex, studs.ImageTransparency, studs.Parent = UDim2.fromScale(1, 1), px(0, 0), 60, 0.35, root
	local mid = new("Frame", { Name = "Mid", BackgroundTransparency = 1, Size = px(1100, 560), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 61, Parent = root })
	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, Size = px(1100, 260), Position = px(0, 10), ZIndex = 61, Parent = mid })
	local plate = Kit.block(Theme.Purple, { Name = "Plate", Look = "plate", Studs = 26, Size = px(660, 142), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 312), Radius = 13, Stroke = 6, ZIndex = 61, Parent = mid })
	local title = Kit.text("BUILDING THE WORLD", 30, { Name = "Title", Size = UDim2.new(1, -40, 0, 40), Position = px(20, 14), ZIndex = 3, Parent = plate })
	local bar = Kit.bar(0.03, Theme.Green, "0%", { Name = "Bar", Size = px(600, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), ZIndex = 3, Parent = plate })
	bar.Label.TextSize = 26
	local tip = Kit.text(M.Tips[math.random(#M.Tips)], 24, { Name = "Tip", Size = px(1000, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 478), ZIndex = 61, Parent = mid })
	return { root = root, logo = logo, bar = bar, tip = tip, title = title, studs = studs, plate = plate }
end
return M
