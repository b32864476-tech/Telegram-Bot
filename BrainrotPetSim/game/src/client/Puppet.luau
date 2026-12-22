--!strict
-- A pet (or an egg) made of limbs that the animation code moves every frame.
local RS = game:GetService("ReplicatedStorage")
local Mesh, Spark = require(script.Parent.Mesh), require(script.Parent.Spark)
local Anim = require(script.Parent.Parent.Shared.Anim)
local Limits: any = require(RS:WaitForChild("Data"):WaitForChild("Limits") :: ModuleScript) -- how far a limb may turn before it sinks into the body
local P = {}
P.__index = P
local TIER = { nil, Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 120, 230) } :: { Color3? }
local RAD = CFrame.fromOrientation

-- free inside the borders, softer and softer near them, never outside
local function soft(v: number, lo: number, hi: number): number
	local m = if v < 0 then lo else hi
	local a = math.abs(v)
	if a <= 0.6 * m then return v end
	return math.sign(v) * m * (0.6 + 0.4 * math.tanh((a / m - 0.6) / 0.4))
end
function P.new(folder: string, name: string, scale: number, parent: Instance, tier: number?): any
	local m = Mesh.get(folder, name)
	if not m then return nil end
	local self: any = setmetatable({ parts = {}, off = {}, limb = {}, size = {}, rows = m.rig or { { "B", "", 0, 0, 0 } }, kind = m.kind or "none", scale = scale, limits = if folder == "Pets" then Limits[name] else nil, wide = math.max(m.size.X, m.size.Z) * 0.45 * scale, height = (m.center.Y + m.size.Y / 2) * scale, model = m, tier = tier or 1, extra = {} }, P)
	local folderI = Instance.new("Folder")
	folderI.Name = name
	for _, it in m.items do
		local p = it.part:Clone()
		p.Size = it.part.Size * scale
		if (tier or 1) > 1 and not it.neon then
			p.Color = if tier == 2 then Color3.fromRGB(255, 214, 96) else Color3.fromRGB(255, 190, 255)
			p.Reflectance = 0.12
		end
		p.Parent = folderI
		table.insert(self.parts, p)
		table.insert(self.off, it.offset)
		table.insert(self.limb, it.limb or "B")
		table.insert(self.size, p.Size)
	end
	if (tier or 1) > 1 and self.parts[1] then
		local s = Instance.new("ParticleEmitter")
		s.Color, s.LightEmission, s.Rate, s.Lifetime, s.Speed = ColorSequence.new(TIER[tier :: number] :: Color3), 1, 7, NumberRange.new(0.6, 1.1), NumberRange.new(0.5, 1.5)
		s.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.5), NumberSequenceKeypoint.new(1, 0) })
		local pic = Spark.get("glint")
		if pic then (s :: any).TextureContent = pic end
		s.Parent = self.parts[1]
	end
	folderI.Parent = parent
	self.folder = folderI
	return self
end
-- fills the shared lists used by one BulkMoveTo call per frame
function P.pose(self: any, cf: CFrame, state: any, parts: { BasePart }, frames: { CFrame }, grow: number?)
	local pose, R = Anim.pose(self.kind, self.rows, state)
	-- limbs follow the wanted pose with a small delay: no jerks when the action changes
	local old, dt = self.pose0, state.t - (self.t0 or -1e9)
	self.t0 = state.t
	local k0 = if old and dt >= 0 and dt < 0.25 then 1 - math.exp(-dt * 17) else 1
	for l, p in pose do
		if string.sub(l, 1, 1) == "V" then continue end -- wheels turn freely
		local q = self.limits and self.limits[l]
		if q then p[1], p[2], p[3] = soft(p[1], q[1], q[2]), soft(p[2], q[3], q[4]), soft(p[3], q[5], q[6]) + q[7] end
		if k0 < 1 then
			local o = old[l]
			for i = 1, 6 do p[i] = o[i] + (p[i] - o[i]) * k0 end
		end
	end
	if k0 < 1 then for i = 1, 5 do R[i] = self.root0[i] + (R[i] - self.root0[i]) * k0 end end
	self.pose0, self.root0 = pose, R
	local k = self.scale * (grow or 1)
	local sy, sx = R[5], 1 - 0.5 * (R[5] - 1)
	local root = cf * CFrame.new(0, R[1] * k, 0) * RAD(R[2], R[3], R[4])
	local M: { [string]: CFrame } = {}
	for _, r in self.rows do -- parents always come before their children or are resolved here
		local function get(row: any): CFrame
			local done = M[row[1]]
			if done then return done end
			local up = root
			if row[2] ~= "" then
				for _, q in self.rows do
					if q[1] == row[2] then up = get(q) break end
				end
			end
			local p = pose[row[1]]
			local x, y, z = row[3] * k * sx, row[4] * k * sy, row[5] * k * sx
			local c = up * CFrame.new(x + p[4] * k, y + p[5] * k, z + p[6] * k) * RAD(p[1], p[2], p[3]) * CFrame.new(-x, -y, -z)
			M[row[1]] = c
			return c
		end
		get(r)
	end
	local squash = Vector3.new(sx, sy, sx) * k
	local resize = math.abs(sy - (self.lastSy or 1)) > 0.004 or grow ~= self.lastGrow
	if resize then self.lastSy, self.lastGrow = sy, grow end
	for i, part in self.parts do
		if resize then part.Size = self.size[i] * Vector3.new(sx, sy, sx) * (grow or 1) end
		table.insert(parts, part)
		table.insert(frames, (M[self.limb[i]] or root) * CFrame.new(self.off[i] * squash))
	end
end
function P.destroy(self: any)
	self.folder:Destroy()
	table.clear(self.parts)
end
return P
