--!strict
-- Loading screen: first a studded sky, then the run of the pets (Stage.luau) shows through. Over it the logo, the counter of caught coins,
-- a glossy plate with the progress bar, a little runner on the bar and a tip.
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
	"A boss falls from the sky every few minutes. Beat it for a rare pet!",
	"Every zone has its own animals. Look how they fight back!",
	"Bosses can drop Secret and Mythic pets. No egg has them.",
	"Jump into the river. The falls are fun!",
}
M.Steps = { { 0, "PAINTING THE SKY" }, { 0.1, "ROLLING OUT THE GRASS" }, { 0.3, "FILLING THE RIVERS" }, { 0.45, "PLANTING TREES" }, { 0.65, "OPENING THE SHOPS" }, { 0.82, "HIDING THE COINS" }, { 0.94, "WAKING UP THE PETS" } }
function M.build(): any
	local new, px = Kit.new, UDim2.fromOffset
	local root = new("Frame", { Name = "Loading", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(4, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 60, Active = true }, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(52, 150, 255)), ColorSequenceKeypoint.new(0.38, Color3.fromRGB(52, 150, 255)), ColorSequenceKeypoint.new(0.62, Color3.fromRGB(150, 62, 240)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 62, 240)) }) }),
	})
	local studs = Kit.studs(64)
	studs.Size, studs.Position, studs.ZIndex, studs.ImageTransparency, studs.Parent = UDim2.fromScale(1, 1), px(0, 0), 60, 0.35, root
	-- exactly the screen; it does not move when the sky slides away
	local view = new("Frame", { Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 62 })
	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, Size = px(1100, 260), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.05, 0), ZIndex = 62, Parent = view })
	-- the counter of the run
	local score = Kit.block(Theme.Yellow, { Name = "Score", Look = "plate", Studs = 24, Size = px(230, 78), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0.05, 40), Radius = 13, Stroke = 5, ZIndex = 62, Parent = view })
	new("UIScale", { Scale = 0, Parent = score })
	Kit.icon("Coin", { Name = "Icon", Size = px(62, 62), Position = px(12, 8), ZIndex = 63, Parent = score })
	Kit.text("0", 40, { Name = "N", Size = px(136, 50), Position = px(82, 14), ZIndex = 63, Parent = score })
	local combo = Kit.text("", 30, { Name = "Combo", Size = px(230, 40), Position = px(0, 84), TextColor3 = Color3.fromRGB(255, 232, 70), ZIndex = 63, Parent = score })
	-- what to do
	local hint = Kit.block(Theme.Green, { Name = "Hint", Look = "plate", Studs = 24, Size = px(470, 62), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -246), Radius = 13, Stroke = 5, ZIndex = 62, Parent = view })
	new("UIScale", { Scale = 0, Parent = hint })
	Kit.text("TAP TO JUMP, CATCH COINS!", 27, { Name = "Label", Size = UDim2.fromScale(1, 1), ZIndex = 63, Parent = hint })
	local plate = Kit.block(Theme.Purple, { Name = "Plate", Look = "plate", Studs = 26, Size = px(820, 142), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -82), Radius = 13, Stroke = 6, ZIndex = 62, Parent = view })
	local title = Kit.text(M.Steps[1][2] :: string, 30, { Name = "Title", Size = UDim2.new(1, -40, 0, 40), Position = px(20, 14), ZIndex = 63, Parent = plate })
	local bar = Kit.bar(0.03, Theme.Green, "0%", { Name = "Bar", Size = px(760, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), ZIndex = 63, Parent = plate })
	bar.Label.TextSize = 26
	local paw = Kit.icon("Paw", { Name = "Paw", Size = px(64, 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.03, 0.5), ZIndex = 66, Parent = bar })
	local tip = Kit.text(M.Tips[math.random(#M.Tips)], 25, { Name = "Tip", Size = px(1100, 40), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), ZIndex = 62, Parent = view })
	return { root = root, view = view, logo = logo, bar = bar, paw = paw, tip = tip, title = title, studs = studs, plate = plate, score = score, combo = combo, hint = hint }
end
return M
