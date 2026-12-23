--!strict
-- The stands of the spawn: the best supporter dances to quiet music, the leaders of the other tables greet, the secret pet of the world turns slowly.
-- The server makes the bodies (ReplicatedStorage.Leaders), here they are placed and moved; every player only sees those of his own world.
local RS = game:GetService("ReplicatedStorage")
local C = script.Parent
local Shared = C.Parent.Shared
local Body, Fx, World, Puppet = require(C.Body), require(C.Fx), require(C.World), require(C.Puppet)
local Sign = require(C.ui.Sign)
local L, Places, Config = require(Shared.Logic), require(Shared.Places), require(Shared.Config)
local M = {}
type Star = { kind: string, char: Model?, pose: any, at: CFrame, tag: Attachment?, rig: any, sound: Sound?, seed: number }
local stars: { Star } = {}
local folder: Folder? = nil
local BIG = 1.7
local ROBUX = utf8.char(0xE002) -- Roblox draws its own sign for this letter, so it gets the colours and the light of the text

local function wipe(s: Star)
	if s.char then Body.others[s.char] = nil; s.char:Destroy(); s.char = nil end
	if s.tag then s.tag:Destroy(); s.tag = nil end
end
function M.clear()
	for _, s in stars do
		wipe(s)
		if s.rig then s.rig:destroy() end
		if s.sound and s.sound.Parent then s.sound.Parent:Destroy() end -- the point in the air it hangs on
	end
	stars = {}
	Fx.party = 1
	if folder then folder:Destroy(); folder = nil end
end
local function hang(p: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = workspace.Terrain
	a.WorldPosition = p
	return a
end
-- the body of the player who leads this table now, or a plain one while nobody does
local function dress(s: Star, rows: { any })
	local all = RS:FindFirstChild("Leaders")
	local top = rows[1]
	local model = all and (top and all:FindFirstChild(s.kind) or all:FindFirstChild("Nobody"))
	wipe(s)
	if model and folder then
		local c = model:Clone() :: Model
		c:ScaleTo(BIG)
		local root, hum = c:FindFirstChild("HumanoidRootPart") :: BasePart?, c:FindFirstChildOfClass("Humanoid")
		if root and hum then
			hum.DisplayDistanceType, hum.HealthDisplayType, hum.EvaluateStateMachine = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff, false
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") then p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true elseif p:IsA("LuaSourceContainer") then p:Destroy() end
			end
			root.Anchored = true
			root.CFrame = s.at
			c.Parent = folder
			s.char = c
			s.pose = { k = 1, pose = Body.POSE.stand }
			Body.others[c] = s.pose
		end
	end
	local tag = hang(s.at.Position + Vector3.new(0, 3.9 * BIG, 0))
	s.tag = tag
	local name = if top then top.name else "NOBODY YET"
	local v = if top then L.fmt(top.value) else "0"
	Sign.star(tag, "Stand" .. s.kind, if s.kind == "Donated" then "TOP SUPPORTER" elseif s.kind == "Coins" then "TOP COINS" else "TOP REBIRTHS", name, if s.kind == "Donated" then ROBUX .. " " .. v else v .. " " .. string.upper(s.kind))
end
local last: any = {}
function M.show(boards: any)
	last = boards
	for _, s in stars do
		if s.kind ~= "Secret" then dress(s, boards[s.kind] or {}) end
	end
end
function M.fill(data: any)
	M.clear()
	local w = World.data
	local O = Places.Offset[World.id]
	local f = Instance.new("Folder")
	f.Name, f.Parent = "Stars", workspace
	folder = f
	for i, q in w.leaders do
		local p = O + Vector3.new(q[2], q[3], q[4])
		if q[1] == "Secret" then
			for _, d in data.pets do
				if d.world == World.id and d.rarity == "Secret" then
					local rig = Puppet.new("Pets", d.id, 2.1, f)
					if folder ~= f then if rig then rig:destroy() end return end -- the next world came while it was built
					if rig then
						local tag = hang(p + Vector3.new(0, rig.height + 3.4, 0))
						Sign.star(tag, "StandSecret", "SECRET PET", d.name, d.boost.text)
						table.insert(stars, { kind = "Secret", at = CFrame.new(p), rig = rig, tag = tag, pose = nil, seed = i })
					end
					break
				end
			end
		else
			local mid = O + Vector3.new(0, q[3], 0)
			local s: Star = { kind = q[1], at = CFrame.lookAt(p, mid) + Vector3.new(0, 3 * BIG, 0), pose = nil, seed = i * 1.3 }
			if q[1] == "Donated" and Config.DanceMusic ~= 0 then
				local a = hang(p + Vector3.new(0, 4, 0))
				local m = Instance.new("Sound")
				m.Name, m.SoundId, m.Looped, m.Volume = "Dance", "rbxassetid://" .. Config.DanceMusic, true, 0
				m.RollOffMode, m.RollOffMinDistance, m.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, 75
				m.Parent = a
				s.sound = m
			end
			table.insert(stars, s)
		end
	end
	M.show(last)
end

-- time in seconds; every dance is a closed ring of poses: its end flows into its beginning
function M.step(t: number, dt: number, parts: { BasePart }, frames: { CFrame })
	local eye = workspace.CurrentCamera.CFrame.Position
	local party = 1
	for _, s in stars do
		local far = (s.at.Position - eye).Magnitude
		if s.rig then
			if far < 260 then s.rig:pose(s.at * CFrame.new(0, 0.5 + 0.35 * math.sin(t * 1.6), 0) * CFrame.Angles(0, t * 0.7, 0), { t = t + s.seed, speed = 0, phase = 0, seed = s.seed }, parts, frames) end
			continue
		end
		local snd = s.sound
		if snd then
			local near = math.clamp((75 - far) / 40, 0, 1)
			local want = if Fx.music and not Fx.silent then Config.DanceVolume * Fx.volume * near else 0
			snd.Volume += (want - snd.Volume) * math.min(dt * 3, 1)
			if near > 0 and not snd.Playing then snd:Play() elseif near == 0 and snd.Playing and snd.Volume < 0.01 then snd:Pause() end
			if Fx.music then party = 1 - 0.85 * near end -- the music of the world steps back beside the dancer
		end
		local c = s.char
		if c and far < 260 then
			local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
			local list = if s.kind == "Donated" then Body.DANCE else Body.GREET
			local p, turn, side = Body.ring(list, t + s.seed)
			s.pose.pose = p
			if root then root.CFrame = s.at * CFrame.new(side * BIG, 0, 0) * CFrame.Angles(0, turn, 0) end
		end
	end
	Fx.party += (party - Fx.party) * math.min(dt * 2, 1)
end
return M
