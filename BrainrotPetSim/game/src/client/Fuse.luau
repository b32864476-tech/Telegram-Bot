--!strict
-- The Fusion Lab. F.sign: the board and the steam of the machine show what it is doing. F.play: the new pet comes out:
-- dark figures of many pets spin in front of the lab, one after another, then slower and slower; the last one stays, gets its colours and flies into the bag.
local Players, Lighting = game:GetService("Players"), game:GetService("Lighting")
local Shared = script.Parent.Parent.Shared
local L, Theme, Config = require(Shared.Logic), require(Shared.Theme), require(Shared.Config)
local Mut = require(Shared.Mutations)
local Puppet, Fx, World = require(script.Parent.Puppet), require(script.Parent.Fx), require(script.Parent.World)
local Hatch, Cam, Kit = require(script.Parent.Hatch), require(script.Parent.Cam), require(script.Parent.ui.Kit)
local F = {}
F.gui = nil :: Frame?
F.show = nil :: (() -> ())? -- the interface comes back
F.bag = nil :: (() -> Vector2?)? -- where the button of the pets is
F.landed = nil :: (() -> ())?
local V, CF, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local FAR, BLACK, GREY, WHITE = CF(0, -5000, 0), C(8, 8, 12), C(214, 250, 255), Color3.new(1, 1, 1)
local smooth, pi, sin = Fx.smooth, math.pi, math.sin
local SMALL = 0.782 -- size of the lab on the map
local WORDS: { any } = { { "ALMOST THE SAME", Theme.Blue }, { "BETTER!", Theme.Green }, { "MUCH BETTER!", Theme.Yellow } }

-- ---------- the machine on the map ----------
-- left: nil = empty, seconds = it works, 0 = the new pet waits
function F.sign(left: number?)
	local q = World.lab
	if not q then return end
	local words = if not left then "ANY 5 PETS = 1 NEW PET" elseif left > 0 then "MIXING  " .. L.clock(left) else "READY! CLAIM YOUR PET"
	if q.text.Text ~= words then
		q.text.Text = words
		q.text.TextColor3 = if not left then WHITE elseif left > 0 then C(255, 226, 90) else C(120, 255, 120)
	end
	if not q.air then -- bubbles over the two glass tubes, smoke over the chimney, sparks when it is done
		q.air = {}
		local function at(x: number, y: number, z: number, o: any)
			local a = Instance.new("Attachment")
			a.Parent = q.anchor
			a.WorldPosition = (q.cf * CF(V(x, y, z) * SMALL)).Position
			local rate = o.Rate * (if Fx.low then 0.4 else 1)
			o.Rate = 0
			local ready = o.ready
			o.ready = nil
			table.insert(q.air, { e = Fx.emitter(a, o), rate = rate, ready = ready })
		end
		for i, x in { -8, 8 } do
			local col = if i == 1 then C(125, 255, 176) else C(255, 110, 205)
			at(x, 9.4, 7.8, { Pic = "drop", Color = ColorSequence.new(col), LightEmission = 0.3, Rate = 7, Size = Fx.puff(0.7), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(25, 25), Lifetime = NumberRange.new(0.6, 1.1), Acceleration = V(0, 1, 0) })
		end
		at(-10, 28.4, -5, { Pic = "cloud", Color = ColorSequence.new(C(190, 240, 214)), LightEmission = 0, LightInfluence = 0.8, Rate = 5, Size = NumberSequence.new(1.4, 4.6), Transparency = NumberSequence.new(0.35, 1), Speed = NumberRange.new(5, 7), SpreadAngle = Vector2.new(8, 8), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(2, 3) })
		at(0, 6.8, 9, { ready = true, Pic = "star", Color = ColorSequence.new(C(255, 226, 90)), LightEmission = 0.4, Rate = 6, Size = Fx.puff(1.1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(70, 70), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.9, 1.5) })
	end
	for _, x in q.air do x.e.Rate = if left and (left == 0) == (x.ready == true) then x.rate else 0 end
end
-- the five pets have gone in
function F.start()
	local q = World.lab
	if not q then return end
	local ball = (q.cf * CF(V(0, 6.4, 9) * SMALL)).Position
	Fx.sound("rise", 1.2, 0.7)
	Fx.sound("splash", 1.3, 0.6)
	for i, x in { -8, 8 } do Fx.burst((q.cf * CF(V(x, 8, 8.6) * SMALL)).Position, if i == 1 then C(125, 255, 176) else C(255, 110, 205), 24, 16, 1.3, "drop") end
	Fx.burst(ball, C(184, 97, 255), 30, 20, 1.4)
end

-- ---------- the film ----------
local SPIN, UP, DOWN, TURNS, STEP = 7.8, 1.6, 4.9, 9, pi * 0.6 -- seconds, seconds to get fast, seconds to get slow, whole turns, a new figure after every STEP of the turn
local function pace(t: number): number return smooth(t / UP) * (1 - smooth((t - SPIN + DOWN) / DOWN)) end
local way: { number } = {} -- how much of the whole turn is done, 0..1, in 400 steps
do
	local sum = 0
	for i = 1, 400 do
		sum += pace((i - 0.5) / 400 * SPIN)
		way[i] = sum
	end
	for i = 1, 400 do way[i] /= sum end
end
local function turned(t: number): number -- radians that are still missing until it stands still
	local x = math.clamp(t / SPIN, 0, 1) * 400
	local i = math.floor(x)
	local a, b = if i > 0 then way[i] else 0, way[math.min(i + 1, 400)]
	return (a + (b - a) * (x - i) - 1) * TURNS * 2 * pi
end
local function glow(id: string, look: any): Color3
	local r = L.pet(id).rarity
	return if look then look.top else Theme.Glow[r] or Theme.Rarity[r]
end
function F.play(got: any)
	local q = World.lab
	if not q or Hatch.busy then return end
	Hatch.busy = true -- everybody who stands in the way melts away
	local cam, gui = workspace.CurrentCamera, F.gui :: Frame
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Fusion", workspace
	local trash: { Instance } = { folder }
	local ok, err = pcall(function()
		local from = (q.cf.LookVector * V(-1, 0, -1)).Unit -- out of the lab, to the camera
		local side = V(-from.Z, 0, from.X)
		local stage = q.cf.Position + from * 20 + V(0, 1.6, 0)
		local ball = (q.cf * CF(V(0, 6.4, 9) * SMALL)).Position
		local look = CFrame.lookAt(V(), from)
		local key, colour = Mut.look(got.mut, got.tier), Mut.get(Mut.look(got.mut, got.tier))
		local shine = glow(got.id, colour)
		local model = Instance.new("Model")
		model.Parent = folder
		-- the figures: what these five pets could have become and the five themselves
		local ids, seen, rnd = {}, { [got.id] = true }, Random.new()
		local all = {}
		for _, pool in L.fusion(got.from).pools do for _, x in pool do if not seen[x.id] then seen[x.id] = true; table.insert(all, x.id) end end end
		while #all > 0 and #ids < (if Fx.low then 5 else 9) do table.insert(ids, table.remove(all, rnd:NextInteger(1, #all)) :: string) end
		for _, p in got.from do if not seen[p.id] then seen[p.id] = true; table.insert(ids, p.id) end end
		local function size(id: string, mut: string?): number
			local wide, high = Puppet.reach(id, mut)
			return math.min(1.5, 5.7 / high, 9.5 / wide)
		end
		local function dark(rig: any): any
			for _, p in rig.folder:GetDescendants() do
				if p:IsA("BasePart") then p.Color, p.Material, p.Reflectance = BLACK, Enum.Material.SmoothPlastic, 0
				elseif p:IsA("ParticleEmitter") or p:IsA("Light") or p:IsA("Trail") then (p :: any).Enabled = false end
			end
			return rig
		end
		local function away(rig: any)
			for _, p in rig.parts do p.CFrame = FAR end
			for _, g in rig.gear or {} do g.part.CFrame = FAR end
		end
		local grown = 1 + 0.05 * select(2, Mut.size(got.size))
		local real = Puppet.new("Pets", got.id, size(got.id, key) * grown, model, got.tier, got.mut)
		local last = dark(Puppet.new("Pets", got.id, size(got.id, key) * grown, model, got.tier, got.mut))
		away(real); away(last)
		local figures: { any } = {}
		for _, id in ids do
			local rig = Puppet.new("Pets", id, size(id), model, 1)
			if rig then away(dark(rig)); table.insert(figures, rig) end
		end
		local mark = Instance.new("Highlight")
		mark.FillColor, mark.FillTransparency, mark.OutlineColor, mark.OutlineTransparency, mark.DepthMode = BLACK, 0, GREY, 0, Enum.HighlightDepthMode.AlwaysOnTop
		mark.Adornee, mark.Parent = model, model
		local now: any = nil
		local function show(rig: any, cf: CFrame, t: number, grow: number, joy: number?)
			if now and now ~= rig then away(now) end
			now = rig
			local parts, frames = {}, {}
			rig:pose(cf, { t = t, speed = 0, phase = 0, seed = 1, joy = joy }, parts, frames, grow)
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- light, blur behind, film bars
		local lamp = Instance.new("Attachment")
		lamp.Parent, lamp.WorldPosition = workspace.Terrain, stage + V(0, 3, 0) + from * 3
		table.insert(trash, lamp)
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color, light.Parent = 24, 0, Theme.Teal, lamp
		local motes = Fx.emitter(lamp, { Pic = "glint", Color = ColorSequence.new(C(125, 255, 210), C(200, 120, 255)), Rate = 0, Size = Fx.puff(0.6), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.6, 1.2) })
		local dof = Instance.new("DepthOfFieldEffect")
		table.insert(trash, dof)
		dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius, dof.Parent = 0, 0, 14, 9, Lighting
		Fx.tween(dof, 0.8, { FarIntensity = 0.55 })
		Fx.refreshMusic(0.35)
		local bars = {}
		for i = 0, 1 do
			local b = Kit.new("Frame", { BackgroundColor3 = Theme.Ink, Size = UDim2.new(1, 0, 0.11, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, if i == 0 then -0.12 else 1.25), ZIndex = 20, Parent = gui })
			Kit.edge(b, i)
			Fx.tween(b, 0.6, { Position = UDim2.fromScale(0, i) }, Enum.EasingStyle.Quint)
			bars[i + 1] = b
			table.insert(trash, b)
		end
		local flash = Kit.new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 19, Parent = gui })
		table.insert(trash, flash)
		-- 1. out of the ball on the counter, a dark figure that spins; the figures change with the turn, so both get slower together
		local back, fov = cam.CFrame, cam.FieldOfView
		cam.CameraType = Enum.CameraType.Scriptable
		local core = stage + V(0, 2.7, 0)
		local shot = CFrame.lookAt(core + from * 14.5 + V(0, 1.6, 0), core)
		local LAST = -2.2 -- the chosen figure appears so much of the turn before the end
		local n0, pulse = 0, -9
		Fx.sound("rise", 1, 0.7); Fx.sound("whoosh", 1, 0.6)
		Fx.run(SPIN, function(k)
			local t = k * SPIN
			local a, v = turned(t), pace(t)
			local n = math.max(math.ceil((LAST - a) / STEP), 0) -- how many changes are still to come
			if n ~= n0 then
				n0, pulse = n, t
				Fx.sound("tick", 0.9 + 0.5 * v, 0.55)
				if n == 0 then Fx.sound("chime", 0.8, 0.8); Fx.burst(core, shine, 14, 16, 1.2) end
			end
			local rig = if n == 0 or #figures == 0 then last else figures[(n - 1) % #figures + 1]
			local out = smooth(t / 1.5)
			local at = ball:Lerp(stage, out) + V(0, 3.2 * sin(pi * out) + 0.25 * sin(t * 2.1) * out, 0)
			show(rig, CF(at) * look * A(0, a, 0), t, (0.08 + 0.92 * out) * (1 - 0.13 * math.exp(-(t - pulse) * 11)))
			local late = smooth((t - SPIN + 2) / 2)
			mark.OutlineColor = GREY:Lerp(shine:Lerp(WHITE, 0.35), late)
			light.Brightness, motes.Rate = 1.6 * out, 8 + 26 * v
			local m = smooth(t / 1.7)
			local round = A(0, 0.16 * sin((k - 0.5) * pi), 0) -- a slow walk around it
			local eye = core + round * (shot.Position - core) * (1 - 0.12 * smooth(k))
			cam.CFrame = back:Lerp(CFrame.lookAt(eye, core), m)
			cam.FieldOfView = fov + (48 - fov) * m
		end)
		-- 2. a moment of silence, then the colours
		local c1 = cam.CFrame
		Fx.sound("charge", 1.2, 0.7)
		Fx.run(0.55, function(k)
			show(last, CF(stage + V(0, 0.25 * sin((SPIN + k * 0.55) * 2.1), 0)) * look, SPIN + k * 0.55, 1 - 0.07 * smooth(k))
			mark.OutlineColor = shine:Lerp(WHITE, 0.35 + 0.65 * k)
			cam.CFrame = c1 * CF(0, 0, -0.5 * smooth(k))
		end)
		local d = L.pet(got.id)
		local great = got.rank == 3 or key ~= nil or d.rarity == "Legendary" or d.rarity == "Secret" or d.rarity == "Mythic"
		Fx.sound("boom", 1.6, 0.6); Fx.sound(if great then "rare" else "reveal")
		Fx.shake(if great then 0.7 else 0.35)
		flash.BackgroundTransparency = 0.35
		Fx.tween(flash, 0.5, { BackgroundTransparency = 1 })
		Fx.burst(core, shine, 40 + 25 * got.rank, 34, 1.7)
		Fx.burst(core, C(255, 236, 120), 10 * got.rank, 24, 1.4, "star")
		Fx.chips(core, shine, 8 + 6 * got.rank, 40, 0.6)
		motes.Rate = 6
		light.Color = shine
		local rays = {}
		if great then
			for i = 1, 9 do
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Transparency = true, false, false, false, false, Enum.Material.Neon, 1
				p.Color, p.Size, p.CFrame, p.Parent = shine, V(0.9, 26, 0.1), FAR, folder
				rays[i] = p
			end
		end
		local card = Hatch.card(gui, got, 1, 1)
		table.insert(trash, card.Parent :: Instance)
		local word = WORDS[got.rank]
		local banner = Kit.text(word[1], 62, { Name = "Rank", FontFace = Theme.Round, Size = UDim2.new(1, 0, 0, 80), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.18), TextColor3 = word[2], Outline = 6, ZIndex = 24, Parent = gui })
		table.insert(trash, banner)
		local grow = Kit.new("UIScale", { Scale = 0, Parent = banner })
		task.delay(0.25, function() Fx.tween(grow, 0.5, { Scale = 1 }, Enum.EasingStyle.Back) end)
		local c2, T2 = cam.CFrame, if great then 3.6 else 3
		Fx.run(T2, function(k)
			local t = k * T2
			local pop = 1 + 0.22 * math.exp(-t * 5) * math.cos(t * 16)
			show(real, CF(stage + V(0, 0.25 * sin((SPIN + 0.55 + t) * 2.1), 0)) * look * A(0, 0.3 * sin(t * 1.3), 0), SPIN + 0.55 + t, pop, if t > 0.6 and t < 1.6 then t - 0.6 else nil)
			mark.FillTransparency = smooth(t / 0.5)
			mark.OutlineTransparency = smooth((t - 0.3) / 0.7)
			if t > 1.05 then mark.Enabled = false end
			light.Brightness = 0.7 + 3.5 * (1 - smooth(t / 0.9))
			cam.CFrame = c2 * CF(0, -1.5 * smooth(t / 0.9), 7.5 * smooth(t / 0.9) - 0.8 * smooth(k)) -- back and down: the whole pet is seen above its card
			for i, p in rays do
				p.CFrame = CFrame.lookAt(core - from * 5, c2.Position) * A(0, 0, i / 9 * pi * 2 + t * 0.5) * CF(0, 14, 0)
				p.Transparency = 1 - 0.28 * smooth(t / 0.6) * (1 - smooth((t - T2 + 0.5) / 0.5))
			end
		end)
		-- 3. it flies into the pets while the camera goes back to the player
		Fx.tween(card, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Fx.tween(grow, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		for i, b in bars do Fx.tween(b, 0.5, { Position = UDim2.fromScale(0, if i == 1 then -0.12 else 1.25) }, Enum.EasingStyle.Quint) end
		Fx.tween(dof, 0.5, { FarIntensity = 0 })
		Fx.sound("whoosh", 1.5, 0.6)
		motes.Rate = 0
		if F.show then F.show() end
		Cam.back()
		Fx.run(1.15, function(k)
			local b = (F.bag and F.bag()) or Vector2.new(cam.ViewportSize.X * 0.05, cam.ViewportSize.Y * 0.3)
			local ray = cam:ViewportPointToRay(b.X, b.Y)
			local e = k * k * (3 - 2 * k)
			local p = stage:Lerp(ray.Origin + ray.Direction * 7, e) + V(0, 3.4 * sin(pi * k), 0)
			show(real, CF(p) * look * A(0, 7 * e, 0), SPIN + 0.55 + T2 + k, math.max(1 - e, 0.04))
			light.Brightness = 0.7 * (1 - k)
		end)
		away(real)
		Fx.sound("pop", 1, 1.2); Fx.sound("chime", 1.2, 0.8)
		if F.landed then F.landed() end
	end)
	for _, x in trash do x:Destroy() end
	Fx.refreshMusic()
	Hatch.busy = false
	if not ok then
		warn("[Brainrot Pet Simulator] The film of the Fusion Lab was cut off: " .. tostring(err))
		Cam.back()
	end
end
return F
