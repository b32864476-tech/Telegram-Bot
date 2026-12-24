--!strict
-- The name and the health over every enemy that is near, always, in the colours of its zone. The letters shine like the names of legendary pets,
-- a light runs over the bar. Bosses have their own sign, see Boss; crates and coins show a bar only in a fight, see Main.
local Players = game:GetService("Players")
local C = script.Parent
local Fx, World = require(C.Fx), require(C.World)
local Kit, Sign = require(C.ui.Kit), require(C.ui.Sign)
local Shared = C.Parent.Shared
local L, Config, Mut = require(Shared.Logic), require(Shared.Config), require(Shared.Mutations)
local WHITE, NIGHT = Color3.new(1, 1, 1), Color3.fromRGB(30, 14, 48)
local W, H = 380, 124
local M = {}
M.mine = nil :: any -- the enemy my pets fight with: its plate is larger
type Plate = { g: BillboardGui, a: Attachment, fill: any, inner: any, glow: any, num: any, k: number, hp: number, size: number, y: number, seed: number, max: number, last: string, mut: string? }
local open: { [any]: Plate } = {}
local box: ScreenGui? = nil
local function colours(w: number, z: number): (string, Color3)
	local id = "Zone" .. w .. z
	local h, s, v = Color3.fromHex(L.zone(w, z).color):ToHSV()
	if s < 0.3 then s = 0.3 end -- pale zones: the letters keep a colour
	local main = Color3.fromHSV(h, s, math.max(v, 0.72))
	Mut.letters(id, Color3.fromHSV((h - 0.035) % 1, s * 0.62, 1), Color3.fromHSV((h + 0.03) % 1, math.min(s * 1.15, 1), math.max(v, 0.86)))
	return id, main
end
local function make(b: any): Plate
	local id, main = colours(World.id, b.zone)
	local g = Instance.new("BillboardGui")
	g.Name, g.AlwaysOnTop, g.LightInfluence, g.MaxDistance, g.Size, g.ClipsDescendants = "Enemy", false, 0, 0, UDim2.fromScale(0.1, 0.03), false
	local a = Instance.new("Attachment")
	a.Name, a.Parent = "Enemy", workspace.Terrain
	local root = { f = g, w = W, h = H }
	local name = Sign.text(root, 0, 0, W, 60, b.foe.title)
	Kit.shine(name, id)
	local look = Mut.get(b.mut)
	if look then Kit.shine(Sign.text(root, 0, -46, W, 50, look.name), look.id) end -- a mutated one says so over its name
	local back = Sign.plate(root, 34, 66, W - 68, 50, NIGHT)
	local fill = Kit.new("Frame", { Name = "Fill", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromScale(0.022, 0.13), Size = UDim2.fromScale(0.956, 0.74), ZIndex = 3, Parent = back.f })
	local inner = Kit.new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = fill }, {
		Kit.new("UICorner", { CornerRadius = UDim.new(0.28, 0) }),
		Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(main:Lerp(WHITE, 0.34), Kit.shade(main, 0.72)) }),
	})
	local s = Kit.studs(24)
	s:SetAttribute("Nx", 12)
	s:SetAttribute("Ny", 1)
	s.TileSize, s.Size, s.Position, s.ZIndex, s.Parent = UDim2.fromScale(1 / 12, 1), UDim2.fromScale(0.97, 0.8), UDim2.fromScale(0.015, 0.1), 4, inner
	Kit.new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, Size = UDim2.fromScale(0.95, 0.17), Position = UDim2.fromScale(0.025, 0.12), ZIndex = 5, Parent = inner }, { Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	-- the light that runs over the bar
	local glow = Kit.new("UIGradient", { Rotation = 18, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) })
	Kit.new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = inner }, { Kit.new("UICorner", { CornerRadius = UDim.new(0.28, 0) }), glow })
	local num = Sign.text(back, 0, 9, W - 68, 32, "")
	num.ZIndex = 8
	if not box then
		box = Kit.new("ScreenGui", { Name = "Enemies", ResetOnSpawn = false, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	end
	g.Adornee, g.Parent = a, box
	return { g = g, a = a, fill = fill, inner = inner, glow = glow, num = num, k = 0, hp = b.hp, size = 1, y = 0, seed = b.i * 1.37 % 5, max = L.zone(World.id, b.zone).hp * Config.Breakables[b.kind].hp * L.foe(World.id, b.zone, b.mut), mut = b.mut, last = "" }
end
local function drop(b: any, q: Plate)
	open[b] = nil
	q.g:Destroy()
	q.a:Destroy()
end
local looked = 0
local near: { [any]: boolean } = {}
-- hidden: a film is on the screen
function M.step(dt: number, t: number, eye: Vector3, hidden: boolean)
	if t - looked > 0.25 then -- who is near enough: the closest ones, a few on a phone
		looked = t
		table.clear(near)
		local list = {}
		local far, many = if Fx.low then 60 else 105, if Fx.low then 5 else 10
		for _, b in World.breaks do
			if b.foe and not b.boss and b.alive and b.parts and not b.grow then
				local d = (b.cf.Position - eye).Magnitude
				if d < (if open[b] then far + 8 else far) then table.insert(list, { b = b, d = if b == M.mine then 0 else d }) end
			end
		end
		table.sort(list, function(x, y) return x.d < y.d end)
		for i = 1, math.min(#list, many) do near[list[i].b] = true end
		for b in near do if not open[b] and not hidden then open[b] = make(b); break end end -- one after the other
	end
	for b, q in open do
		local on = near[b] and b.alive and b.parts and not hidden
		q.k = math.clamp(q.k + dt * (if on then 4 else -5), 0, 1)
		if q.k <= 0 and not on or q.mut ~= b.mut then drop(b, q) continue end
		local mine = b == M.mine
		q.size += ((if mine then 1.22 else 1) - q.size) * (1 - math.exp(-dt * 9))
		q.hp += (b.hp - q.hp) * (1 - math.exp(-dt * 14))
		local x = q.k - 1
		local pop = math.max(1 + 2.7 * x ^ 3 + 1.7 * x ^ 2, 0.01) -- springs open
		local top = b.cf.Position + Vector3.new(0, (b.high or 12.6) * b.s + 0.25 * math.sin(t * 1.9 + q.seed), 0)
		q.a.WorldPosition = top
		pop *= math.clamp((top - eye).Magnitude / 34, 0.55, 1) -- right in front of the camera it does not fill the screen
		q.g.Size = UDim2.fromScale(10.6 * q.size * pop, 10.6 * H / W * q.size * pop)
		local k = math.clamp(q.hp, 0.001, 1)
		q.fill.Size, q.inner.Size = UDim2.fromScale(0.956 * k, 0.74), UDim2.fromScale(1 / k, 1)
		local words = L.fmt(math.max(math.ceil(q.max * b.hp), if b.hp > 0 then 1 else 0))
		if words ~= q.last then q.last = words; q.num.Text = words end
		local run = ((t + q.seed) % 3.2) / 0.9
		if run < 1.1 then q.glow.Offset = Vector2.new(-1 + 2 * Fx.smooth(run), 0) end
	end
end
return M
