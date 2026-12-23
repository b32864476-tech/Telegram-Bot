--!strict
-- Opening an egg: the camera flies in, the egg fights back, bursts in two, the pet jumps out. No cuts, everything eases.
local RunS, Players, Lighting = game:GetService("RunService"), game:GetService("Players"), game:GetService("Lighting")
local Shared = script.Parent.Parent.Shared
local Puppet, Fx, Pets = require(script.Parent.Puppet), require(script.Parent.Fx), require(script.Parent.Pets)
local Kit = require(script.Parent.ui.Kit)
local Mut = require(Shared.Mutations)
local L, Theme, Config = require(Shared.Logic), require(Shared.Theme), require(Shared.Config)
local Cam = require(script.Parent.Cam)
local H = {}
H.busy = false
H.gui = nil :: Frame?
local smooth = Fx.smooth
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Secret = 6, Mythic = 7 } :: { [string]: number }
local MUT = {}
for i, m in Mut.List do MUT[i] = m.id end
local function glow(g: any): Color3
	local m = Mut.get(g.mut)
	return if m then m.top else Theme.Glow[L.pet(g.id).rarity] or Theme.Rarity[L.pet(g.id).rarity]
end
local function sin(x: number): number return math.sin(x) end

-- draws puppets of one frame
local function show(list: { any })
	local parts, frames = {}, {}
	for _, x in list do
		if x.rig then x.rig:pose(x.cf, x.state or { t = 0, speed = 0, phase = 0, seed = 0 }, parts, frames, x.grow) end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end
local function moveHalf(rig: any, limb: string, cf: CFrame, scale: number)
	for i, p in rig.parts do
		if rig.limb[i] == limb then p.CFrame = cf * CFrame.new(rig.off[i] * scale) end
	end
end

-- plate with the name, rarity and boost of a new pet. returns its UIScale
function H.card(gui: Frame, g: { id: string, new: boolean, mut: string?, size: string?, tier: number? }, i: number, n: number): any
	local tier = g.tier or 1
	local d = L.pet(g.id)
	local col = Theme.Rarity[d.rarity]
	local many = n > 1
	local card = Kit.new("Frame", { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromOffset(if many then 370 else 620, 176), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (i - (n + 1) / 2) * -(if many then 400 else 0), 0.86, 0), ZIndex = 21, Parent = gui })
	local scale = Kit.new("UIScale", { Scale = 0, Parent = card })
	local plate = Kit.block(Kit.shade(col, 0.72), { Name = "Plate", Look = "plate", Studs = 28, Size = UDim2.fromScale(1, 1), Radius = 13, Stroke = 5, ZIndex = 21, Parent = card })
	local wide = if many then 340 else 580
	local boost = L.boostText({ uid = "", id = g.id, tier = tier, mut = g.mut, size = g.size })
	local name = Kit.text(d.name, Kit.fit(d.name, if many then 30 else 44, wide), { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 26), ZIndex = 22, Parent = plate })
	if d.rarity == "Secret" then Kit.shine(name, "SecretLight") else Kit.rare(name, d.rarity) end -- the plate is black already
	Kit.text(boost, Kit.fit(boost, if many then 18 else 25, wide), { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 82), TextColor3 = Color3.fromRGB(170, 255, 236), ZIndex = 22, Parent = plate })
	local power = L.fmt(L.petPower({ uid = "", id = g.id, tier = tier, mut = g.mut, size = g.size }))
	Kit.rarity(d.rarity, 22, { Size = UDim2.fromOffset(160, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -6, 1, -28), ZIndex = 22, Parent = plate })
	Kit.power(power, 23, { Size = UDim2.fromOffset(160, 40), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 6, 1, -28), ZIndex = 22, Parent = plate })
	local up = if g.new then -28 else -10 -- size and mutation stand over the plate
	local grown = Mut.size(g.size)
	if grown then
		Kit.text(grown.name, if many then 30 else 40, { Name = "Size", FontFace = Theme.Round, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, up - 44), ZIndex = 24, Outline = 5, Parent = plate })
		up -= 44
	end
	if g.mut or tier > 1 then
		local label = Mut.label(g.mut, tier) :: string
		local word = Kit.text(label, if many then 46 else Kit.fit(label, 66, 900), { Name = "Mutation", FontFace = Theme.Round, Size = UDim2.new(1, 0, 0, 76), Position = UDim2.fromOffset(0, up - 70), ZIndex = 24, Outline = 6, Parent = plate })
		Kit.shine(word, Mut.look(g.mut, tier) :: string)
	end
	if g.new then
		local tag = Kit.block(Theme.Yellow, { Name = "New", Look = "plate", Size = UDim2.fromOffset(120, 42), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Radius = 10, Stroke = 4, ZIndex = 23, Parent = plate })
		Kit.text("NEW!", 25, { Size = UDim2.fromScale(1, 1), ZIndex = 24, Parent = tag })
	end
	task.delay(0.45, function() Fx.tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back) end)
	return scale
end
function H.play(eggId: string, got: { { id: string, new: boolean, mut: string?, size: string? } }, quick: number)
	if H.busy then return end
	H.busy = true
	local e = L.egg(eggId)
	local stand = Pets.eggs[e.zone]
	local cam = workspace.CurrentCamera
	local gui = H.gui :: Frame
	local n = #got
	local back, backFov = cam.CFrame, cam.FieldOfView
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Hatch", workspace
	local base = if stand then stand.pos else back.Position + back.LookVector * 20
	-- the camera stands on the player's side of the pedestal
	local char = Players.LocalPlayer.Character
	local from = if char then (char:GetPivot().Position - base) * Vector3.new(1, 0, 1) else -back.LookVector * Vector3.new(1, 0, 1)
	from = if from.Magnitude > 1 then from.Unit else Vector3.zAxis
	local center = base + Vector3.new(0, 5.5, 0)
	local dist = if n > 1 then 21 else 15.5
	local side = Vector3.new(-from.Z, 0, from.X)
	local face = math.atan2(-from.X, -from.Z)
	local eye = center + from * dist + Vector3.new(0, 2.2, 0)
	local shot = CFrame.lookAt(eye, center + Vector3.new(0, 0.2, 0))
	local eggs, halves, pets = {}, {}, {}
	for i, g in got do
		local at = center + side * ((i - (n + 1) / 2) * 7.5) - Vector3.new(0, 2.6, 0)
		eggs[i] = { rig = Puppet.new("Eggs", eggId, 1.25, folder), at = at, cf = CFrame.new(at) }
		halves[i] = Puppet.new("Eggs", eggId .. "_open", 1.25, folder)
		for _, p in halves[i].parts do p.CFrame = CFrame.new(0, -5000, 0) end
		-- tall and wide pets are made smaller so that the whole pet is in the frame
		local wide, high = Puppet.reach(g.id, g.mut)
		local fit = math.min(1.5, 5.7 / high, (if n > 1 then 9 else 12.5) / wide)
		pets[i] = { rig = Puppet.new("Pets", g.id, fit * (if n == 1 then 1 + 0.05 * select(2, Mut.size(g.size)) else 1), folder, 1, g.mut), at = at, cf = CFrame.new(0, -5000, 0) }
		for _, p in pets[i].rig.parts do p.CFrame = CFrame.new(0, -5000, 0) end
	end
	local dof = Instance.new("DepthOfFieldEffect")
	dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius, dof.Parent = 0, 0, dist, 9, Lighting
	Fx.tween(dof, 0.6, { FarIntensity = 0.75 })
	Fx.refreshMusic(0.35)
	-- film bars
	local bars = {}
	for i = 0, 1 do
		local b = Kit.new("Frame", { BackgroundColor3 = Theme.Ink, Size = UDim2.new(1, 0, 0.11, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, if i == 0 then -0.12 else 1.25), ZIndex = 20, Parent = gui })
		Kit.edge(b, i)
		Fx.tween(b, 0.5, { Position = UDim2.fromScale(0, i) }, Enum.EasingStyle.Quint)
		bars[i + 1] = b
	end
	local flash = Kit.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 19, Parent = gui })
	if stand then stand.off = true; stand.info.Enabled = false; for _, p in stand.rig.parts do p.CFrame = CFrame.new(0, -5000, 0) end end
	cam.CameraType = Enum.CameraType.Scriptable
	local top = 1
	for _, g in got do top = math.max(top, RANK[L.pet(g.id).rarity], if g.mut then 4 + math.min(3, (table.find(MUT, g.mut) or 1) // 3) else 1) end
	local light = Instance.new("PointLight")
	local lamp = Instance.new("Attachment")
	lamp.Parent, lamp.WorldPosition = workspace.Terrain, center
	light.Range, light.Brightness, light.Color, light.Parent = 26, 0, glow(got[1]), lamp
	-- 1. fly in, eggs float out of the pedestal, three knocks, every one stronger
	local T = Config.HatchTime * quick
	local knocks, knocked = { 0.42, 0.62, 0.8 }, 0
	Fx.sound("whoosh", 1.2, 0.6)
	Fx.run(T * 0.56, function(k)
		local move = smooth(k / 0.34)
		cam.CFrame = back:Lerp(shot, move) * CFrame.Angles(0, 0, sin(k * 5) * 0.012 * k)
		cam.FieldOfView = backFov + (46 - backFov) * move - 6 * smooth((k - 0.4) / 0.6)
		local amp = 0
		for i, a in knocks do
			amp += math.exp(-((k - a) / 0.035) ^ 2) * (0.35 + 0.4 * i)
			if k >= a - 0.02 and knocked < i then
				knocked = i
				Fx.sound("crack", 0.85 + i * 0.16, 0.5 + i * 0.2)
				Fx.shake(0.1 * i)
				for _, x in eggs do Fx.chips(x.at + Vector3.new(0, 3, 0) + from * 1.5, Color3.fromHex(e.color), 3 + i * 2, 16, 0.4) end
			end
		end
		light.Brightness = 5 * smooth((k - 0.35) / 0.65)
		for i, x in eggs do
			local rise = smooth((k - (i - 1) * 0.03) / 0.3)
			local w = os.clock() * 46 + i
			local p = (if n == 1 then base else base:Lerp(x.at, rise)):Lerp(x.at, rise)
			x.cf = CFrame.new(p + Vector3.new(0, math.abs(sin(w)) * amp * 0.25, 0)) * CFrame.Angles(0, face + (1 - rise) * 6, 0) * CFrame.Angles(sin(w * 0.8) * amp * 0.12, 0, sin(w) * amp * 0.2)
			x.grow = 1 + 0.12 * smooth((k - 0.5) / 0.5) + amp * 0.03 * sin(w)
		end
		show(eggs)
	end)
	-- 2. burst
	for _, x in eggs do x.rig:destroy() end
	Fx.sound("boom", 1.5, 0.8)
	Fx.sound(if top >= 5 then "rare" else "reveal")
	Fx.shake(if top >= 5 then 1.1 else 0.6)
	flash.BackgroundTransparency = 0.1
	Fx.tween(flash, 0.5, { BackgroundTransparency = 1 })
	for i, g in got do
		local look = Mut.get(g.mut)
		local col = glow(g)
		if look then Fx.burst(eggs[i].at + Vector3.new(0, 3, 0), look.low, 30, 28, 1.8, "star") end
		Fx.burst(eggs[i].at + Vector3.new(0, 3, 0), col, 34 + top * 10, 34, 1.7)
		Fx.chips(eggs[i].at + Vector3.new(0, 3, 0), Color3.fromHex(e.color), 14, 42, 0.7)
	end
	-- cards with the name, rarity and boost
	local cards = {}
	for i, g in got do
		cards[i] = H.card(gui, g, i, n)
	end
	local rays = {}
	if top >= 4 then -- light beams behind rare pets
		for q = 1, 9 do
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Material, p.Transparency = true, false, false, false, Enum.Material.Neon, 0.72
			p.Color, p.Size, p.Parent = glow(got[1]), Vector3.new(0.9, 26, 0.1), folder
			rays[q] = p
		end
	end
	Fx.run(T * 0.44 + (if top >= 5 then 0.7 else 0), function(k)
		local t = k * (T * 0.44)
		light.Brightness = 0.7 + 4.3 * (1 - smooth(k * 4)) -- the lamp of the burst goes down, light pets (silver, diamond) would be burnt white
		cam.CFrame = shot * CFrame.new(0, (if n > 1 then -1.9 else -1.5) * smooth(k * 2.4), (if n > 1 then 6 else 8) * smooth(k * 2.4) - 0.8 * smooth(k)) -- back and down: the whole pet is seen above its card
		for q, p in rays do
			p.CFrame = CFrame.lookAt(center - from * 5, eye) * CFrame.Angles(0, 0, q / 9 * math.pi * 2 + os.clock() * 0.5) * CFrame.new(0, 14, 0)
			p.Transparency = 0.72 + 0.28 * (1 - smooth(k * 4))
		end
		for i, x in pets do
			-- shell halves fly apart on real arcs and shrink away
			local f = math.min(t / 0.95, 1)
			local s = 1.25
			local up = eggs[i].at + Vector3.new(0, 14 * f - 13 * f * f, 0)
			moveHalf(halves[i], "Top", CFrame.new(up - from * 9 * f + side * 3 * f) * CFrame.Angles(0, face, 0) * CFrame.Angles(3.4 * f, 0, 1.6 * f), s)
			moveHalf(halves[i], "Bot", CFrame.new(eggs[i].at - Vector3.new(0, 11 * f * f, 0)) * CFrame.Angles(0, face, 0) * CFrame.Angles(-0.5 * f, 0, 0.2 * f), s)
			if f >= 1 and halves[i].folder.Parent then halves[i].folder.Parent = nil end
			local j = math.clamp(t / 0.7, 0, 1)
			local pop = 1 + 2.70158 * (j - 1) ^ 3 + 1.70158 * (j - 1) ^ 2
			local jump = 4 * j * (1 - j) * 3.2
			x.spot = x.at + side * ((i - (n + 1) / 2) * 2.3 * smooth(j)) -- as far apart as the cards
			x.cf = CFrame.new(x.spot + Vector3.new(0, jump + 0.2, 0)) * CFrame.Angles(0, face + (1 - smooth(j)) * 7 + 0.25 * sin(t * 1.5), 0)
			x.grow = math.max(pop, 0.05)
			x.state = { t = t + i, speed = 0, phase = 0, seed = i * 1.7, joy = if t > 0.7 and t < 1.7 then t - 0.7 else nil }
		end
		show(pets)
	end)
	-- 3. pets jump into the team, the camera returns
	for _, c in cards do Fx.tween(c, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end
	for i, b in bars do Fx.tween(b, 0.45, { Position = UDim2.fromScale(0, if i == 1 then -0.12 else 1.25) }, Enum.EasingStyle.Quint) end
	Fx.tween(dof, 0.45, { FarIntensity = 0 })
	Fx.sound("whoosh", 1.7, 0.5)
	local start, fov = cam.CFrame, cam.FieldOfView
	local target = if char then char:GetPivot().Position else base
	for _, p in rays do p:Destroy() end
	Fx.run(0.5, function(k)
		local m = smooth(k)
		cam.CFrame = start:Lerp(back, m)
		cam.FieldOfView = fov + (backFov - fov) * m
		light.Brightness = 0.7 * (1 - m)
		for _, x in pets do
			x.cf = CFrame.new((x.spot or x.at):Lerp(target, m) + Vector3.new(0, 4 * k * (1 - k) * 5, 0)) * CFrame.Angles(0, face + m * 5, 0)
			x.grow = math.max(1 - m, 0.03)
		end
		show(pets)
	end)
	Cam.back()
	folder:Destroy()
	flash:Destroy()
	dof:Destroy()
	lamp:Destroy()
	for _, b in bars do b:Destroy() end
	for _, c in cards do (c.Parent :: any):Destroy() end
	if stand then stand.off = false; stand.info.Enabled = true end
	Fx.refreshMusic()
	H.busy = false
end
return H
