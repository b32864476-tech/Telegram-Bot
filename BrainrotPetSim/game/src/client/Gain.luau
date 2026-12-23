--!strict
-- Coins and gems that fly over the screen into the balance, and the number that grows when they arrive.
local Kit, Fx = require(script.Parent.ui.Kit), require(script.Parent.Fx)
local L = require(script.Parent.Parent.Shared.Logic)
local M = {}
M.layer = nil :: any -- full-screen frame with a UIScale
M.hud = nil :: any
M.quiet = false -- the wheel is still turning: the prize waits
M.press, M.pressAt = nil :: Vector2?, 0
local ICON = { coins = "Coin", gems = "Gem", speed = "Boot" }
local hold: { [string]: number } = { coins = 0, gems = 0, speed = 0 }
local pend: { [string]: number } = { coins = 0, gems = 0, speed = 0 }
local lastReward, busy = -10, 0

function M.held(k: string): boolean return M.quiet or os.clock() < hold[k] end
-- the number waits for the first coin, but never longer than a moment: with auto farm coins come all the time
local function wait(k: string, t: number)
	local now = os.clock()
	if now > hold[k] + 1.2 then hold[k] = now + t end
end
function M.rewarded(t: number)
	lastReward = os.clock()
	wait("coins", t)
	wait("gems", t)
end
local function inLayer(p: Vector2): Vector2 -- place on the screen -> units of the layer
	return (p - M.layer.AbsolutePosition) / M.layer.UIScale.Scale
end
-- a point of the world on the screen
function M.at(p: Vector3): Vector2
	local cam = workspace.CurrentCamera
	local v = cam:WorldToViewportPoint(p)
	local k = M.layer.UIScale.Scale
	local size = cam.ViewportSize
	if v.Z < 0 then return Vector2.new(size.X / 2, size.Y * 0.7) / k end
	return Vector2.new(math.clamp(v.X, 0, size.X), math.clamp(v.Y, 0, size.Y)) / k
end
local function jump(pill: any)
	local s = pill:FindFirstChild("Jump") or Kit.new("UIScale", { Name = "Jump", Parent = pill })
	s.Scale = 1.12
	Fx.tween(s, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function plus(k: string, pill: any, amount: number)
	-- right of the number and of the plus button
	local last = pill:FindFirstChild("More") or M.hud[k]
	local p = inLayer(Vector2.new(last.AbsolutePosition.X + last.AbsoluteSize.X, pill.AbsolutePosition.Y + pill.AbsoluteSize.Y / 2))
	local t = Kit.text("+" .. L.fmt(amount), 34, { FontFace = Kit.T.Round, Size = UDim2.fromOffset(170, 40), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(p.X + 14, p.Y), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(150, 255, 110), ZIndex = 26, Parent = M.layer })
	local s = Kit.new("UIScale", { Scale = 0.2, Parent = t })
	Fx.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	Fx.tween(t, 1, { Position = t.Position - UDim2.fromOffset(0, 26) })
	task.delay(0.8, function() Fx.tween(s, 0.2, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end)
	task.delay(1.05, function() t:Destroy() end)
end
-- n pictures jump out of the point and fly in a curve to the balance
function M.pour(k: string, from: Vector2, n: number, amount: number?)
	local hud = M.hud
	if not hud or not M.layer then return end
	local pill = hud[k].Parent.Parent -- the row: picture, number, plus
	if Fx.low then n = math.ceil(n / 2) end
	n = math.min(n, 40 - busy)
	if amount then task.delay(0.55, function() if pill.Parent then plus(k, pill, amount) end end) end
	for i = 1, n do
		busy += 1
		task.spawn(function()
			local side = 40 + math.random() * 10
			local pic = Kit.icon(ICON[k], { Size = UDim2.fromOffset(side, side), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(from.X, from.Y), ZIndex = 25, Parent = M.layer })
			local a, d = math.random() * math.pi * 2, if n > 1 then 34 + math.random() * 84 else 0
			local out = from + Vector2.new(math.cos(a) * d, math.sin(a) * d * 0.8 - 18)
			Fx.run(0.2, function(q)
				local e = 1 - (1 - q) ^ 3
				local p = from:Lerp(out, e)
				pic.Position = UDim2.fromOffset(p.X, p.Y)
			end)
			task.wait(0.03 * i)
			local bend = Vector2.new(math.random(-60, 60), -90 - math.random() * 60)
			Fx.run(0.4, function(q)
				if not pill.Parent then return end
				local goal = inLayer(pill.AbsolutePosition + Vector2.new(pill.AbsoluteSize.Y / 2, pill.AbsoluteSize.Y / 2))
				local e = q * q * (3 - 2 * q)
				local p = out:Lerp(goal, e) + bend * (4 * e * (1 - e)) * 0.7
				pic.Position, pic.Rotation = UDim2.fromOffset(p.X, p.Y), 200 * q
				pic.Size = UDim2.fromOffset(side * (1 - 0.3 * q), side * (1 - 0.3 * q))
			end)
			pic:Destroy()
			busy -= 1
			if pill.Parent then jump(pill) end
			if i % 2 == 1 and i < 10 then Fx.sound("coin", 0.95 + i * 0.05, 0.7) end
		end)
	end
end
local function count(amount: number): number return math.clamp(math.floor(4 + math.log10(amount + 1) * 1.6), 5, 14) end
-- the server says that there is more money now
function M.change(k: string, amount: number)
	if amount <= 0 then return end
	if M.quiet then pend[k] += amount return end
	local now = os.clock()
	if now - lastReward < 1.6 then return end -- these coins fly already, from the broken thing
	if now - M.pressAt < 3 and M.press then
		wait(k, 0.6)
		M.pour(k, inLayer(M.press), count(amount), amount)
	else
		local c = game:GetService("Players").LocalPlayer.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then return end
		wait(k, 0.6)
		M.pour(k, M.at(root.Position), math.min(count(amount), 7), amount)
	end
end
-- the prize card goes away and its coins fly from it
function M.release()
	M.quiet = false
	local size = workspace.CurrentCamera.ViewportSize / M.layer.UIScale.Scale
	for k, amount in pend do
		if amount > 0 then wait(k, 0.6); M.pour(k, size / 2, count(amount), amount) end
		pend[k] = 0
	end
end
return M
