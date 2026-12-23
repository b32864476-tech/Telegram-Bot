--!strict
-- Loading screen: a studded blue-violet sky and in the very centre a glossy plate with the progress bar, a little runner on the bar and a tip under it.
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Parent.Parent.Shared.Theme)
local M = {}
M.Tips = {
	"Pets fight on their own. Bring them close to the coins!",
	"A pet can hatch with a mutation. The rarer it is, the stronger its boosts.",
	"Put any five pets into the Fusion Lab and get a new one.",
	"Spin the Lucky Wheel every hour for a free prize.",
	"Better eggs wait in every new zone.",
	"Gifts grow while you play. Take them in Rewards!",
	"Three new quests every day. Finish all for a big prize!",
	"The seventh daily present is a pet with a mutation.",
	"Every ten new pets in the Index give you more coins forever.",
	"A rebirth gives you more coins forever.",
	"A boss falls from the sky every few minutes. Beat it for a rare pet!",
	"Every zone has its own animals. Look how they fight back!",
	"Bosses can drop Secret and Mythic pets. No egg has them.",
	"Jump into the river. The falls are fun!",
}
M.Steps = { { 0, "PAINTING THE SKY" }, { 0.1, "ROLLING OUT THE GRASS" }, { 0.3, "FILLING THE RIVERS" }, { 0.45, "PLANTING TREES" }, { 0.65, "OPENING THE SHOPS" }, { 0.82, "HIDING THE COINS" }, { 0.94, "WAKING UP THE PETS" } }
M.Blue, M.Violet = Color3.fromRGB(46, 132, 255), Color3.fromRGB(134, 54, 236)
function M.build(): any
	local new, px = Kit.new, UDim2.fromOffset
	local root = new("Frame", { Name = "Loading", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1.2, 1.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 60, Active = true }, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, M.Blue), ColorSequenceKeypoint.new(1, M.Violet) }) }),
	})
	local studs = Kit.studs(64)
	studs.Name, studs.Size, studs.Position, studs.ZIndex, studs.ImageTransparency, studs.Parent = "Studs", UDim2.fromScale(1, 1), px(0, 0), 60, 0.35, root
	-- exactly the screen; it does not move when the sky slides away
	local view = new("Frame", { Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 62 })
	local plate = Kit.block(Theme.Blue, { Name = "Plate", Look = "sky", Studs = 26, Size = px(820, 142), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Radius = 13, Stroke = 6, ZIndex = 62, Parent = view })
	local title = Kit.text(M.Steps[1][2] :: string, 30, { Name = "Title", Size = UDim2.new(1, -40, 0, 40), Position = px(20, 14), ZIndex = 63, Parent = plate })
	local bar = Kit.bar(0.03, Theme.Green, "0%", { Name = "Bar", Size = px(760, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), ZIndex = 63, Parent = plate })
	bar.Label.TextSize = 26
	local paw = Kit.icon("Paw", { Name = "Paw", Size = px(64, 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.03, 0.5), ZIndex = 66, Parent = bar })
	local tip = Kit.text(M.Tips[math.random(#M.Tips)], 25, { Name = "Tip", Size = px(1100, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 92), ZIndex = 62, Parent = view })
	return { root = root, view = view, bar = bar, paw = paw, tip = tip, title = title, plate = plate }
end
return M
