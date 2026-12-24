--!strict
-- The camera goes back from a cinematic to the player without a jump: the camera of Roblox already works again,
-- but for a moment the picture glides from the last cinematic frame to it.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local World = require(script.Parent.World)
local Block = require(script.Parent.Block)
local M = {}
M.TIME = 0.9
type Glide = { from: CFrame, fov: number, to: number, at: number, real: CFrame, seen: boolean }
local glide: Glide? = nil
local LAST = Enum.RenderPriority.Camera.Value

-- The camera of Roblox looks through everything unseen, and the floors people walk on are unseen: it would sink into the ground.
-- Here it comes closer along its own line and stops above the ground, above the water and in front of a cliff.
local AIR, SEA = 0.9, 1.2 -- studs between the camera and the ground, the water
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local room = 1e4 -- how far from the player the camera may stand now
local function dry(cf: CFrame, focus: Vector3, dt: number): CFrame
	local way = cf.Position - focus
	local far = way.Magnitude
	if far < 0.6 or not World.folder then return cf end
	local dir, free = way / far, far
	if World.sea and focus.Y > World.sea + SEA and dir.Y < 0 then free = math.min(free, (focus.Y - World.sea - SEA) / -dir.Y) end
	ray.FilterDescendantsInstances = { World.folder }
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local runs = root ~= nil and root.Anchored -- on a treadmill: it stands around him
	local from = 0
	for _ = 1, 24 do -- names and thin models are passed by: only the ground, stairs, bridges and caves count, the rest is known to Block
		if from >= free + 3 then break end
		local r = workspace:Raycast(focus + dir * from, dir * (free + 3 - from), ray)
		if not r then break end
		from += r.Distance + 0.05
		local hit = r.Instance
		if hit.Name == "Sand" or hit.CanCollide and not (runs and hit.Name == "Treadmill") then
			free = math.min(free, from - AIR / math.max(math.abs(dir:Dot(r.Normal)), 0.3))
			break
		end
	end
	local ground = math.max(free, 0.6)
	free = math.max(math.min(ground, Block.sight(focus, dir, ground)), 0.6)
	-- never under the ground, quickly out of a tree or a house, softly back
	room = math.min(room, ground, far)
	room = if free < room then free + (room - free) * math.exp(-dt * 30) else room + (free - room) * (1 - math.exp(-dt * 9))
	if free >= far and room > far - 0.05 then room = 1e4 end -- nothing in the way: zooming out is not held back
	return if room < far then cf - way + dir * room else cf
end

-- fov: the field of view of the game; home: the frame the camera of Roblox had before the film, if the film has ended in it
function M.back(fov: number?, home: CFrame?)
	local cam = workspace.CurrentCamera
	local to = fov or 70
	if cam.CameraType == Enum.CameraType.Custom and not glide then cam.FieldOfView = to return end
	if cam.CameraType == Enum.CameraType.Custom then return end -- it is gliding already
	local from = cam.CFrame
	-- the camera of Roblox keeps the direction it finds: the one of the film, but not steeper than a player would look
	local look = from.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then flat = Vector3.new(from.UpVector.X, 0, from.UpVector.Z) end
	local pitch = math.clamp(math.asin(math.clamp(look.Y, -1, 1)), math.rad(-32), math.rad(-8))
	local dir = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	local real = from
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if home then real = home elseif root then
		local focus = root.Position + Vector3.new(0, 1.5, 0)
		real = CFrame.lookAt(focus - dir * 12.5, focus)
	end
	glide = { from = from, fov = cam.FieldOfView, to = to, at = os.clock(), real = real, seen = false }
	cam.CameraType = Enum.CameraType.Custom
end
-- before the camera of Roblox: it gets its own last frame back, not the mixed one
RunS:BindToRenderStep("BPS_GlideA", LAST - 1, function()
	local g = glide
	if not g then return end
	local cam = workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Custom then glide = nil return end -- the next film has begun
	cam.CFrame = g.real
end)
RunS:BindToRenderStep("BPS_GlideB", LAST + 1, function(dt: number)
	local g = glide
	local cam = workspace.CurrentCamera
	if cam.CameraType == Enum.CameraType.Custom then cam.CFrame = dry(cam.CFrame, cam.Focus.Position, dt) end
	if not g then return end
	if cam.CameraType ~= Enum.CameraType.Custom then glide = nil return end
	if not g.seen then g.seen, g.at = true, os.clock() end
	g.real = cam.CFrame
	local x = math.clamp((os.clock() - g.at) / M.TIME, 0, 1)
	local k = x * x * x * (x * (x * 6 - 15) + 10)
	cam.CFrame = g.from:Lerp(g.real, k)
	cam.FieldOfView = g.fov + (g.to - g.fov) * k
	if x >= 1 then glide = nil end
end)
-- Roblox makes the body of the player half transparent when the camera comes close. Here it stays solid; only from inside the head it is hidden
RunS:BindToRenderStep("BPS_Solid", LAST + 2, function()
	local char = Players.LocalPlayer.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not char or not head then return end
	local far = (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude
	if far < 1.2 or far > 8 then return end
	for _, p in char:GetDescendants() do
		if (p:IsA("BasePart") or p:IsA("Decal")) and (p :: any).LocalTransparencyModifier > 0 then (p :: any).LocalTransparencyModifier = 0 end
	end
end)
return M
