--!strict
-- The air of every world: light things that float around the camera and low mist that crawls over the ground.
local Fx = require(script.Parent.Fx)
local M = {}
local C, R, V = Color3.fromRGB, NumberRange.new, Vector3.new
type Set = { pic: { string }, mote: { any }, big: { any }, mist: Color3, glow: number }
-- { colour, colour, how many, size, acceleration, life }
local AIR: { Set } = {
	{ pic = { "glint", "petal" }, mote = { C(255, 250, 214), C(255, 232, 150), 34, 0.34, V(0.5, 0.25, 0.3), 7 }, big = { C(255, 190, 220), C(150, 220, 110), 9, 0.62, V(1.6, -0.9, 0.7), 9 }, mist = C(226, 240, 250), glow = 0.7 },
	{ pic = { "glint", "star" }, mote = { C(190, 170, 255), C(110, 220, 255), 42, 0.36, V(0, 0.5, 0), 7 }, big = { C(255, 150, 240), C(150, 120, 255), 8, 0.8, V(0.3, 0.8, 0.3), 8 }, mist = C(120, 92, 190), glow = 1 },
	{ pic = { "flake", "flake" }, mote = { C(255, 255, 255), C(214, 238, 255), 70, 0.42, V(0.8, -1.6, 0.4), 8 }, big = { C(255, 255, 255), C(190, 230, 255), 16, 0.75, V(1.4, -2.2, 0.6), 7 }, mist = C(236, 246, 255), glow = 0.4 },
	{ pic = { "ember", "cloud" }, mote = { C(255, 170, 60), C(255, 80, 20), 46, 0.38, V(0.5, 2.6, 0.3), 5 }, big = { C(120, 104, 104), C(84, 70, 72), 14, 0.6, V(1.1, -0.7, 0.6), 9 }, mist = C(150, 74, 58), glow = 1 },
	{ pic = { "glint", "petal" }, mote = { C(255, 246, 200), C(255, 220, 120), 44, 0.4, V(0.2, 0.7, 0.2), 7 }, big = { C(255, 255, 255), C(255, 240, 220), 9, 0.9, V(0.9, -0.7, 0.5), 9 }, mist = C(255, 246, 236), glow = 0.9 },
}
local folder: Folder? = nil
local box: { BasePart } = {}
local function part(size: Vector3): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = true, false, false, false, false, 1, size
	p.Parent = folder
	table.insert(box, p)
	return p
end
local function soft(a: number): NumberSequence -- appears and goes slowly
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, a), NumberSequenceKeypoint.new(0.7, a), NumberSequenceKeypoint.new(1, 1) })
end
function M.set(w: number)
	if folder then folder:Destroy() end
	folder, box = Instance.new("Folder"), {}
	local f = folder :: Folder
	f.Name, f.Parent = "Air", workspace
	local a = AIR[w]
	local k = if Fx.low then 0.3 else 1
	local near = part(V(150, 60, 150))
	for i, q in { a.mote, a.big } do
		Fx.emitter(near, { Pic = a.pic[i], Color = ColorSequence.new(q[1], q[2]), Rate = q[3] * k, Lifetime = R(q[6] * 0.7, q[6]), Speed = R(0.4, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = q[5], Size = NumberSequence.new(q[4], q[4] * 0.6), Transparency = soft(if i == 1 then 0.1 else 0.2), Rotation = R(0, 360), RotSpeed = R(-70, 70), LightEmission = if i == 1 then a.glow else a.glow * 0.4, LightInfluence = 0, Drag = 0.4 })
	end
	local low = part(V(260, 4, 260))
	Fx.emitter(low, { Pic = "soft", Color = ColorSequence.new(a.mist), Rate = 7 * k, Lifetime = R(9, 14), Speed = R(0.5, 2), SpreadAngle = Vector2.new(180, 20), Acceleration = V(0.3, 0, 0.15), Size = NumberSequence.new(16, 30), Transparency = soft(0.86), Rotation = R(0, 360), RotSpeed = R(-6, 6), LightEmission = 0.15, LightInfluence = 0.4 })
end
-- the boxes follow the camera, everything that is already in the air stays where it is
function M.step(eye: Vector3, look: Vector3, floor: number)
	if not box[2] then return end
	local flat = V(look.X, 0, look.Z)
	local at = eye + (if flat.Magnitude > 0.1 then flat.Unit else Vector3.zero) * 45
	box[1].Position = V(at.X, math.max(eye.Y, floor + 24), at.Z)
	box[2].Position = V(at.X, floor + 3, at.Z)
end
return M
