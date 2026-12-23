--!strict
-- The camera goes back from a cinematic to the player without a jump: the camera of Roblox already works again,
-- but for a moment the picture glides from the last cinematic frame to it.
local RunS, Players = game:GetService("RunService"), game:GetService("Players")
local M = {}
M.TIME = 0.9
type Glide = { from: CFrame, fov: number, to: number, at: number, real: CFrame, seen: boolean }
local glide: Glide? = nil
local LAST = Enum.RenderPriority.Camera.Value

-- fov: the field of view of the game
function M.back(fov: number?)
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
	if root then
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
RunS:BindToRenderStep("BPS_GlideB", LAST + 1, function()
	local g = glide
	if not g then return end
	local cam = workspace.CurrentCamera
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
