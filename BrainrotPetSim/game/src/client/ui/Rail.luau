--!strict
-- Few buttons on the screen, many pages behind them: windows of one group have square tabs on their left side.
-- Rail.add(window, name, ctx, pick) hangs them on a finished window; a red number shows where a present waits.
local Kit = require(script.Parent.Kit)
local T = Kit.T
local M = {}
export type Tab = { win: string, text: string, icon: string, color: Color3 }
M.Groups = {
	Pets = { { win = "Inventory", text = "Pets", icon = "Backpack", color = T.Orange }, { win = "Index", text = "Index", icon = "Book", color = T.Purple } },
	Rewards = {
		{ win = "Daily", text = "Daily", icon = "Calendar", color = T.Red }, { win = "Quests", text = "Quests", icon = "Scroll", color = T.Blue }, { win = "Gifts", text = "Gifts", icon = "Gift", color = T.Green },
		{ win = "Wheel", text = "Wheel", icon = "Wheel", color = T.Purple }, { win = "Goals", text = "Goals", icon = "Medal", color = T.Orange },
	},
	World = { { win = "Teleport", text = "Travel", icon = "Globe", color = T.Blue }, { win = "Rebirth", text = "Rebirth", icon = "Rebirth", color = T.Pink }, { win = "Leaderboards", text = "Top", icon = "Trophy", color = T.Yellow } },
} :: { [string]: { Tab } }
function M.of(name: string): string?
	for g, list in M.Groups do
		for _, t in list do if t.win == name then return g end end
	end
	return nil
end
-- everything that waits behind one button of the screen
function M.count(group: string, waiting: { [string]: number }): number
	local n = 0
	for _, t in M.Groups[group] do n += waiting[t.win] or 0 end
	return n
end
-- the page with a present, else the first one
function M.first(group: string, waiting: { [string]: number }): string
	for _, t in M.Groups[group] do if (waiting[t.win] or 0) > 0 then return t.win end end
	return M.Groups[group][1].win
end
local W, H, GAP = 100, 92, 12
function M.add(w: any, name: string, ctx: any, pick: (string) -> ())
	local g = M.of(name)
	if not g then return end
	for i, t in M.Groups[g] do
		local on = t.win == name
		-- the open one is larger and touches the window
		local b = Kit.block(if on then t.color else Kit.shade(t.color, 0.62), { Class = "TextButton", Text = "", AutoButtonColor = false, Name = "Tab" .. t.win, Look = "plate", Studs = 24, Radius = 12, Stroke = 5, Size = UDim2.fromOffset(if on then W + 12 else W, H), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(if on then -8 else -14, 62 + (i - 1) * (H + GAP)), Parent = w.root }, {
			Kit.icon(t.icon, { Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), ZIndex = 2 }),
			Kit.text(t.text, Kit.fit(t.text, 20, W - 8), { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -30), ZIndex = 3 }),
		})
		b:SetAttribute("Sound", "tab")
		local n = (ctx.waiting or {})[t.win] or 0
		if n > 0 then
			local badge = Kit.block(Color3.fromRGB(255, 48, 62), { Name = "Badge", Look = "plate", Studs = 14, Size = UDim2.fromOffset(44, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(6, 6), Radius = 17, Stroke = 4, ZIndex = 8, Parent = b })
			Kit.text("+" .. n, 21, { Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = badge })
		end
		if Kit.press then Kit.press(b); Kit.click(b, function() if not on then pick(t.win) end end) end
	end
end
return M
