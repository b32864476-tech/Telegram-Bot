--!strict
-- Whoever stands in the way melts away softly and comes back softly: all players and their pets while an egg opens,
-- the pets and the other players while one runs on a treadmill (the runner himself stays). Only on this screen.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local Pets = require(script.Parent.Pets)
local Hatch, Treadmill = require(script.Parent.Hatch), require(script.Parent.Treadmill)
local World = require(script.Parent.World)
local M = {}
M.OUT, M.IN = 0.4, 0.6 -- seconds
M.auto = false -- eggs are opened one after another: nobody comes back for the moment between two of them
local me = Players.LocalPlayer
local own, others, team = 0, 0, 0 -- 0 seen, 1 gone
local lastEgg, lastRun = -1e9, -1e9
local faded: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local was: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any -- what light, particles and names were before

local function go(x: number, on: boolean, dt: number): number
	return math.clamp(x + (if on then dt / M.OUT else -dt / M.IN), 0, 1)
end
local function ease(x: number): number return x * x * (3 - 2 * x) end
local function switch(o: any, key: string, off: boolean, value: any)
	if off then
		if was[o] == nil then was[o] = o[key] end
		o[key] = value
	elseif was[o] ~= nil then
		o[key] = was[o]
		was[o] = nil
	end
end
local function paint(o: any, k: number)
	if o:IsA("BasePart") or o:IsA("Decal") then
		o.LocalTransparencyModifier = k
	elseif o:IsA("ParticleEmitter") or o:IsA("Beam") or o:IsA("Trail") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles") then
		switch(o, "Enabled", k > 0.25, false)
	elseif o:IsA("Light") then
		local full = if was[o] ~= nil then was[o] else o.Brightness
		switch(o, "Brightness", k > 0, full * (1 - k))
	elseif o:IsA("Humanoid") then
		switch(o, "DisplayDistanceType", k > 0.4, Enum.HumanoidDisplayDistanceType.None)
	end
end
local function person(p: Player, k: number)
	local c = p.Character
	if c then for _, o in c:GetDescendants() do paint(o, k) end end
end
local function pets(k: number)
	Pets.veil = k
	for _, p in Players:GetPlayers() do
		for _, x in Pets.team(p) do
			for _, o in x.rig.folder:GetDescendants() do
				if x.trail == o then continue end -- Pets.step looks after it
				if o:IsA("TextLabel") then o.TextTransparency = k elseif o:IsA("UIStroke") then o.Transparency = k else paint(o, k) end
			end
		end
	end
end
-- a pet that walks through a tree or a rock is half transparent for that moment
local function through(p: Player, k: number)
	for _, x in Pets.team(p) do
		local q = x.through or 0
		if q <= 0 and not faded[x] then continue end
		local a = math.max(k, 0.6 * ease(q))
		for _, o in x.rig.parts do o.LocalTransparencyModifier = a end
		for _, g in x.rig.gear or {} do g.part.LocalTransparencyModifier = a end
		faded[x] = if q > 0 then true else nil
	end
end
-- several players on one treadmill stand in the same place: only the first of them is seen, never two bodies in each other
local behind: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(p) behind[p] = nil end)
local function queue(dt: number)
	local back: { [Player]: boolean } = {}
	for _, x in World.toys do
		if x.kind ~= "Treadmill" then continue end
		local here: { Player } = {}
		for _, p in Players:GetPlayers() do
			local root = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and Treadmill.holds(x, root) then table.insert(here, p) end
		end
		local first = if Treadmill.mine(x) then me elseif x.first and table.find(here, x.first) then x.first else here[1]
		x.first = first
		for _, p in here do if p ~= first then back[p] = true end end
	end
	for p in back do behind[p] = behind[p] or 0 end
	for p, k in behind do
		local new = go(k, back[p] == true, dt)
		behind[p] = if new > 0 or back[p] then new else nil
		if others <= 0 or new > others then person(p, ease(new)) end
	end
end
-- after the camera scripts of Roblox and BPS_Solid, which write the same property
RunS:BindToRenderStep("BPS_Veil", Enum.RenderPriority.Camera.Value + 3, function(dt: number)
	local now = os.clock()
	if Hatch.busy then lastEgg = now end
	local egg = now - lastEgg < (if M.auto then 1.2 else 0.05)
	if Treadmill.running() then lastRun = now end
	local run = now - lastRun < 1.25 -- they come back when he has landed: before that they would run through the picture of his jump
	local o1, o2, o3 = own, others, team
	own, others, team = go(own, egg, dt), go(others, egg or run, dt), go(team, egg or run, dt)
	-- the last write at 0 gives everything back as it was
	if own > 0 or o1 > 0 then person(me, ease(own)) end
	if others > 0 or o2 > 0 then for _, p in Players:GetPlayers() do if p ~= me then person(p, ease(others)) end end end
	queue(dt)
	if team > 0 or o3 > 0 then pets(ease(team)) end
	for _, p in Players:GetPlayers() do through(p, ease(team)) end
end)
return M
