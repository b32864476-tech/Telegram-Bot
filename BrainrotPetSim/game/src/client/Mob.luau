--!strict
-- Living enemies: they breathe and look around, turn to the attackers and fight back, every kind in its own way (ACTS),
-- and every kind has its own end (DIE). Pieces, joints and names come from gen/foes.py and gen/props.py (pig).
local Fx, World, Mesh = require(script.Parent.Fx), require(script.Parent.World), require(script.Parent.Mesh)
local M = {}
M.foe = nil :: ((any, number) -> any)? -- a pet that is attacking this breakable
M.struck = nil :: ((any) -> ())? -- a blow against a player lands, see Roam
M.eyes = nil :: ((any) -> Vector3?)? -- the player a boss looks at, see BossActs
local sin, abs, clamp, A, V3 = math.sin, math.abs, math.clamp, CFrame.Angles, Vector3.new
local function bump(x: number, a: number, b: number, c: number): number -- 0 at a, 1 at b, 0 at c, soft
	return if x <= a or x >= c then 0 elseif x < b then Fx.smooth((x - a) / (b - a)) else 1 - Fx.smooth((x - b) / (c - b))
end
local function dust(at: Vector3, n: number) Fx.burst(at, Color3.fromRGB(214, 200, 170), n, 13, 2.2, true) end
-- a flat ring that runs over the ground
function M.ring(at: Vector3, color: Color3, size: number)
	local p = Instance.new("Part")
	p.Shape, p.Material, p.Color, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Enum.PartType.Cylinder, Enum.Material.Neon, color, true, false, false, false, false
	p.Size, p.CFrame, p.Transparency = Vector3.new(0.16, 2, 2), CFrame.new(at) * A(0, 0, math.pi / 2), 0.35
	p.Parent = workspace.CurrentCamera
	Fx.tween(p, 0.42, { Size = Vector3.new(0.16, size, size), Transparency = 1 }, Enum.EasingStyle.Quart)
	game:GetService("Debris"):AddItem(p, 0.5)
end
function M.hit(b: any, crit: boolean)
	b.hurt, b.fight = if crit then 1.5 else 1, os.clock()
end

-- one blow: function(x 0..1, c = pose of the body, t) and the moment it lands
type Act = { hit: number, long: number, f: (number, any, number) -> (), ring: boolean?, shot: string? }
local ACTS: { [string]: Act } = {}
ACTS.Ram = { hit = 0.44, long = 1.35, f = function(x: number, c: any, _t: number)
	local back, hit = bump(x, 0, 0.3, 0.44), bump(x, 0.32, 0.46, 0.85)
	c.z += -1.1 * back + 3.1 * hit
	c.nod += -0.16 * back + 0.13 * hit
	c.hx += 0.3 * back - 0.5 * hit
	c.fl -= 0.5 * back - 0.7 * hit; c.fr -= 0.5 * back - 0.4 * hit; c.bl += 0.4 * back - 0.7 * hit; c.br += 0.4 * back - 0.5 * hit
end }
ACTS.Stomp = { hit = 0.52, long = 1.35, ring = true, f = function(x: number, c: any, t: number)
	local up = bump(x, 0.05, 0.36, 0.52)
	c.nod -= 0.62 * up; c.y += 1.7 * up
	c.hx += 0.25 * up
	c.fl -= (0.9 + 0.5 * sin(t * 22)) * up; c.fr -= (0.9 - 0.5 * sin(t * 22)) * up; c.bl += 0.55 * up; c.br += 0.55 * up
	c.y -= 0.28 * bump(x, 0.5, 0.56, 0.72)
	c.wing += 1.1 * up - 0.9 * bump(x, 0.42, 0.54, 0.9)
end }
ACTS.Kick = { hit = 0.45, long = 1.35, f = function(x: number, c: any, _t: number)
	c.turn = math.pi * bump(x, 0, 0.3, 0.95)
	local kick = bump(x, 0.34, 0.46, 0.66)
	c.nod += 0.5 * kick; c.y += 1.3 * kick
	c.bl += 1.35 * kick; c.br += 1.2 * kick; c.fl -= 0.45 * kick; c.fr -= 0.45 * kick
	c.hx -= 0.3 * kick
end }
-- a bull digs with its hoof, storms forward with lowered horns and throws the head up
ACTS.Charge = { hit = 0.56, long = 1.7, f = function(x: number, c: any, t: number)
	local dig, run, toss = bump(x, 0, 0.16, 0.36), bump(x, 0.34, 0.56, 0.95), bump(x, 0.5, 0.62, 0.9)
	c.hx += 0.55 * dig + 0.62 * bump(x, 0.2, 0.45, 0.58) - 0.85 * toss
	c.fr -= (0.5 + 0.55 * sin(t * 19)) * dig
	c.z += -1.4 * dig + 4.6 * run
	local gait = sin(t * 34) * run * 0.75
	c.fl += gait; c.br += gait; c.fr -= gait; c.bl -= gait
	c.y += abs(sin(t * 34)) * 0.35 * run + 0.6 * toss
	c.nod -= 0.22 * toss
end }
-- up on the hind legs like a tower, then all the weight falls into the horns
ACTS.Butt = { hit = 0.5, long = 1.45, f = function(x: number, c: any, _t: number)
	local up, down = bump(x, 0.02, 0.3, 0.5), bump(x, 0.38, 0.52, 0.88)
	c.nod += -0.85 * up + 0.24 * down; c.y += 2 * up
	c.z += -0.6 * up + 3.2 * down
	c.hx += 0.7 * up + 0.35 * down
	c.fl -= 1.15 * up; c.fr -= 0.8 * up; c.bl += 0.75 * up - 0.35 * down; c.br += 0.75 * up - 0.35 * down
end }
ACTS.Bite = { hit = 0.4, long = 1.05, f = function(x: number, c: any, t: number)
	local back, snap = bump(x, 0, 0.24, 0.4), bump(x, 0.28, 0.41, 0.75)
	c.z += -0.8 * back + 2.6 * snap
	c.hx += -0.5 * back + 0.25 * snap; c.hz += 0.35 * back - 0.5 * snap * sin(x * 60)
	c.nod += 0.08 * snap; c.y -= 0.35 * back
	c.fl += 0.35 * back - 0.6 * snap; c.fr += 0.35 * back - 0.3 * snap; c.bl += 0.5 * snap; c.br += 0.35 * snap
end }
-- crouches, flies over and lands with both paws
ACTS.Pounce = { hit = 0.55, long = 1.4, ring = true, f = function(x: number, c: any, _t: number)
	local low, fly = bump(x, 0, 0.2, 0.32), bump(x, 0.26, 0.42, 0.58)
	c.y += -0.8 * low + 4.4 * fly; c.z += -0.8 * low + 3.6 * bump(x, 0.26, 0.55, 0.98)
	c.nod += 0.16 * low - 0.4 * bump(x, 0.26, 0.36, 0.48) + 0.4 * bump(x, 0.42, 0.54, 0.7)
	c.fl += 0.5 * low - 1.2 * fly; c.fr += 0.5 * low - 1.2 * fly; c.bl += -0.5 * low + 1.1 * fly; c.br += -0.5 * low + 1.1 * fly
	c.hx -= 0.3 * fly
	c.wing += 0.9 * fly
end }
ACTS.Claw = { hit = 0.42, long = 1.15, f = function(x: number, c: any, _t: number)
	local up, hit = bump(x, 0, 0.27, 0.42), bump(x, 0.3, 0.44, 0.8)
	c.fr -= 1.75 * up + 0.35 * hit; c.frz += 0.8 * up - 1.0 * hit
	c.nod -= 0.28 * up; c.roll += 0.2 * up - 0.24 * hit; c.turn += -0.35 * up + 0.6 * hit
	c.z += 1.7 * hit; c.y += 0.5 * up; c.hy += 0.3 * up - 0.3 * hit
	c.bl += 0.25 * up; c.br += 0.25 * up
end }
ACTS.Whip = { hit = 0.5, long = 1.4, f = function(x: number, c: any, _t: number)
	local k = Fx.smooth(clamp((x - 0.2) / 0.56, 0, 1))
	c.turn = k * math.pi * 2
	local mid = bump(x, 0.2, 0.48, 0.78)
	c.tail += -0.9 * bump(x, 0, 0.18, 0.36) + 1.1 * mid
	c.y -= 0.4 * mid; c.roll -= 0.14 * mid
	c.fl -= 0.35 * mid; c.br += 0.35 * mid
	c.hy -= 0.5 * mid
end }
-- a turtle pulls everything in and spins like a top
ACTS.Shell = { hit = 0.55, long = 1.9, ring = true, f = function(x: number, c: any, _t: number)
	local tuck = bump(x, 0, 0.22, 1)
	local k = Fx.smooth(clamp((x - 0.16) / 0.62, 0, 1))
	c.tuck = math.min(tuck * 1.6, 1)
	c.turn = k * math.pi * 6
	c.y -= 2.5 * c.tuck
	c.z += 2.4 * bump(x, 0.3, 0.55, 0.85)
	c.roll += 0.1 * sin(x * 50) * tuck
end }
ACTS.Snap = { hit = 0.42, long = 1.2, f = function(x: number, c: any, _t: number)
	local open, shut = bump(x, 0, 0.26, 0.42), bump(x, 0.3, 0.43, 0.8)
	c.flz += 0.55 * open - 0.3 * shut; c.frz -= 0.55 * open - 0.3 * shut
	c.fl -= 0.5 * open + 0.1 * shut; c.fr -= 0.5 * open + 0.1 * shut
	c.z += -0.9 * open + 2.9 * shut; c.y += 0.4 * open
end }
ACTS.Slam = { hit = 0.5, long = 1.4, ring = true, f = function(x: number, c: any, _t: number)
	local up, hit = bump(x, 0, 0.32, 0.5), bump(x, 0.42, 0.52, 0.86)
	c.fl -= 1.5 * up - 0.25 * hit; c.fr -= 1.5 * up - 0.25 * hit
	c.nod += -0.35 * up + 0.2 * hit; c.y += 0.9 * up - 0.4 * hit
	c.hx -= 0.3 * up
end }
ACTS.Pinch = { hit = 0.42, long = 1.1, f = function(x: number, c: any, _t: number)
	local back, hit = bump(x, 0, 0.26, 0.42), bump(x, 0.3, 0.43, 0.82)
	c.turn += 0.6 * back - 0.55 * hit; c.fl -= 0.9 * back + 0.2 * hit; c.flz += 0.5 * back - 0.6 * hit
	c.z += 1.8 * hit; c.roll += 0.12 * back - 0.12 * hit
end }
-- a drake breathes in and lets the fire out over everybody in front
ACTS.Breath = { hit = 0.46, long = 2, f = function(x: number, c: any, t: number)
	local suck, blow = bump(x, 0, 0.32, 0.46), bump(x, 0.4, 0.5, 0.95)
	c.hx += -0.75 * suck + 0.3 * blow; c.hy += 0.35 * sin(t * 5) * blow
	c.nod -= 0.24 * suck - 0.1 * blow; c.y += 0.6 * suck; c.z -= 0.5 * blow
	c.wing += 0.8 * suck + 0.15 * sin(t * 40) * blow
	c.fl -= 0.3 * suck; c.fr -= 0.3 * suck
	c.fire = blow
end }
-- the second animals: blobs, birds, spiders, ghosts, golems, mushrooms
ACTS.Leap = { hit = 0.6, long = 1.6, ring = true, f = function(x: number, c: any, _t: number) -- a blob: down like a spring, a high jump, lands flat
	local low, fly = bump(x, 0, 0.22, 0.34), bump(x, 0.28, 0.45, 0.62)
	c.sq += 0.42 * low - 0.3 * bump(x, 0.26, 0.36, 0.52) + 0.55 * bump(x, 0.56, 0.63, 0.86)
	c.y += 7 * fly; c.z += -0.6 * low + 4.2 * bump(x, 0.28, 0.6, 1)
end }
ACTS.Spit = { hit = 0.5, long = 1.4, shot = "goo", f = function(x: number, c: any, t: number)
	local suck, out = bump(x, 0, 0.36, 0.5), bump(x, 0.44, 0.54, 0.85)
	c.sq += -0.3 * suck + 0.32 * out + 0.03 * sin(t * 40) * suck; c.hx += -0.35 * suck + 0.3 * out
	c.z += -0.9 * suck - 0.7 * out; c.nod += -0.2 * suck + 0.12 * out
end }
ACTS.Bounce = { hit = 0.66, long = 1.5, f = function(x: number, c: any, _t: number) -- three quick hops, the last one hits
	local w = x * 3 / 0.95
	if w < 3 then c.y += 2.4 * sin(w % 1 * math.pi); c.sq += 0.22 * math.cos(w % 1 * 2 * math.pi) end
	c.z += 3.4 * bump(x, 0.1, 0.68, 1); c.roll += 0.16 * sin(w * math.pi)
end }
ACTS.Swoop = { hit = 0.54, long = 1.6, f = function(x: number, c: any, t: number) -- up, folds its wings and dives with the claws in front
	local up, down = bump(x, 0, 0.3, 0.5), bump(x, 0.36, 0.55, 0.9)
	c.y += 4.4 * up - 1.6 * down; c.z += -1.8 * up + 4.8 * down
	c.nod += -0.35 * up + 0.55 * bump(x, 0.34, 0.45, 0.56) - 0.5 * bump(x, 0.5, 0.58, 0.85)
	c.wing += 0.7 * sin(t * 26) * up + 1.1 * down; c.bl -= 1.7 * down; c.br -= 1.5 * down
end }
ACTS.Peck = { hit = 0.36, long = 1.2, f = function(x: number, c: any, _t: number)
	local go = bump(x, 0, 0.3, 0.95)
	local k = go * abs(sin(clamp(x * 1.5, 0, 1) * math.pi * 3))
	c.z += 1.6 * go; c.nod += 0.36 * k; c.hx += 0.55 * k - 0.3 * go; c.wing += 0.5 * go; c.tail += 0.5 * k
end }
ACTS.Gust = { hit = 0.55, long = 1.7, shot = "wind", f = function(x: number, c: any, t: number)
	local k = bump(x, 0, 0.45, 0.95)
	c.y += 1.6 * k; c.nod -= 0.4 * k; c.z -= 1 * k; c.wing += 1.15 * sin(t * 24) * k; c.bl += 0.5 * k; c.br += 0.5 * k; c.hx += 0.35 * k
end }
ACTS.Jab = { hit = 0.42, long = 1.15, f = function(x: number, c: any, _t: number) -- a spider rears and stabs with the front legs
	local up, hit = bump(x, 0, 0.27, 0.42), bump(x, 0.3, 0.43, 0.8)
	c.nod += -0.5 * up + 0.16 * hit; c.y += 1.3 * up; c.fl -= 0.9 * up - 0.35 * hit; c.fr -= 0.9 * up - 0.35 * hit
	c.flz += -0.3 * up - 0.35 * hit; c.frz += 0.3 * up + 0.35 * hit; c.z += -0.7 * up + 2.4 * hit; c.hx += -0.3 * up + 0.4 * hit
end }
ACTS.Web = { hit = 0.48, long = 1.4, shot = "web", f = function(x: number, c: any, t: number)
	local low, out = bump(x, 0, 0.32, 0.48), bump(x, 0.42, 0.52, 0.85)
	c.y -= 1.1 * low; c.nod += 0.2 * low - 0.32 * out; c.hx += 0.25 * low - 0.45 * out; c.roll += 0.05 * sin(t * 44) * low; c.z -= 0.8 * out
end }
ACTS.Fright = { hit = 0.46, long = 1.5, f = function(x: number, c: any, t: number) -- a ghost makes itself small, then it is all arms and mouth
	local low, boo = bump(x, 0, 0.3, 0.44), bump(x, 0.34, 0.48, 0.92)
	c.sq += 0.24 * low - 0.26 * boo; c.y += -0.9 * low + 1.5 * boo; c.z += -1.4 * low + 3 * boo
	c.fl -= 0.5 * low + 2 * boo; c.fr -= 0.5 * low + 2 * boo; c.flz += 0.35 * boo; c.frz -= 0.35 * boo
	c.hx += 0.3 * low - 0.25 * boo; c.roll += 0.05 * sin(t * 38) * boo
end }
ACTS.Drill = { hit = 0.55, long = 1.7, f = function(x: number, c: any, _t: number)
	local k = bump(x, 0.08, 0.52, 0.94)
	c.turn = Fx.smooth(clamp((x - 0.12) / 0.72, 0, 1)) * math.pi * 6
	c.fl -= 1.5 * k; c.fr -= 1.5 * k; c.z += 3 * bump(x, 0.25, 0.56, 0.95); c.y += 0.9 * k; c.sq -= 0.14 * k
end }
ACTS.Hammer = { hit = 0.52, long = 1.6, ring = true, f = function(x: number, c: any, _t: number) -- both fists over the head and down
	local up, hit = bump(x, 0, 0.34, 0.5), bump(x, 0.42, 0.53, 0.88)
	c.fl -= 2.9 * up + 0.75 * hit; c.fr -= 2.9 * up + 0.75 * hit; c.flz -= 0.25 * up; c.frz += 0.25 * up
	c.nod += -0.24 * up + 0.42 * hit; c.y += 0.4 * up - 0.7 * hit; c.z += -0.5 * up + 1.7 * hit; c.hx += -0.25 * up + 0.2 * hit
end }
ACTS.Punch = { hit = 0.42, long = 1.15, f = function(x: number, c: any, _t: number)
	local back, hit = bump(x, 0, 0.27, 0.42), bump(x, 0.31, 0.43, 0.8)
	c.turn += 0.6 * back - 0.55 * hit; c.fr += 0.75 * back - 1.7 * hit; c.fl -= 0.5 * back - 0.4 * hit
	c.z += -0.6 * back + 2.6 * hit; c.nod += 0.12 * hit; c.br += 0.35 * hit; c.bl -= 0.35 * hit
end }
ACTS.Throw = { hit = 0.5, long = 1.5, shot = "rock", f = function(x: number, c: any, _t: number)
	local dig, up, out = bump(x, 0, 0.14, 0.28), bump(x, 0.16, 0.38, 0.5), bump(x, 0.43, 0.53, 0.85)
	c.fr += -0.3 * dig - 3 * up - 1.2 * out; c.nod += 0.4 * dig - 0.25 * up + 0.28 * out; c.turn += 0.3 * up - 0.3 * out; c.y -= 0.7 * dig; c.z += 1.1 * out; c.fl += 0.5 * out
end }
ACTS.Spores = { hit = 0.5, long = 1.6, ring = true, shot = "spore", f = function(x: number, c: any, t: number)
	local k, out = bump(x, 0, 0.4, 0.54), bump(x, 0.46, 0.55, 0.9)
	c.sq += 0.28 * k - 0.24 * out; c.roll += 0.09 * sin(t * 42) * k; c.hx += 0.2 * k - 0.2 * out; c.y += 1.1 * out
	c.fl -= 0.8 * k; c.fr -= 0.8 * k; c.flz -= 0.4 * k; c.frz += 0.4 * k
end }
ACTS.Spin = { hit = 0.52, long = 1.5, f = function(x: number, c: any, _t: number) -- arms out, round and round
	local k = bump(x, 0.05, 0.5, 0.95)
	c.turn = Fx.smooth(clamp((x - 0.1) / 0.76, 0, 1)) * math.pi * 4
	c.flz += 0.9 * k; c.frz -= 0.9 * k; c.fl -= 1.2 * k; c.fr -= 1.2 * k; c.z += 2.6 * bump(x, 0.25, 0.54, 0.95); c.y += 0.5 * k; c.roll += 0.12 * k
end }
-- the third animals (gen/foes300.py): snakes, snails, walking fish, flyers, scorpions, apes and things with a face
ACTS.Lash = { hit = 0.44, long = 1.25, f = function(x: number, c: any, t: number) -- a snake sways, draws itself back and strikes
	local back, hit = bump(x, 0, 0.3, 0.44), bump(x, 0.33, 0.45, 0.85)
	c.hx += -0.6 * back + 0.75 * hit; c.hy += 0.35 * sin(t * 9) * back; c.nod += -0.12 * back + 0.2 * hit
	c.z += -0.7 * back + 3 * hit; c.tail += 0.5 * back + 0.12 * sin(t * 40) * back; c.y += 0.3 * back
end }
ACTS.Flop = { hit = 0.55, long = 1.5, ring = true, f = function(x: number, c: any, t: number) -- up into the air and down on the belly
	local low, fly = bump(x, 0, 0.18, 0.3), bump(x, 0.22, 0.4, 0.57)
	c.y += -0.6 * low + 4.6 * fly - 0.9 * bump(x, 0.54, 0.6, 0.85); c.z += 3 * bump(x, 0.22, 0.56, 1)
	c.nod += -0.3 * bump(x, 0.2, 0.32, 0.46) + 0.45 * bump(x, 0.4, 0.57, 0.9); c.sq += 0.2 * low + 0.3 * bump(x, 0.54, 0.6, 0.85)
	c.fl -= 1.1 * fly; c.fr -= 1.1 * fly; c.bl += 0.9 * fly; c.br += 0.9 * fly; c.tail += 0.5 * fly * sin(t * 24)
end }
ACTS.Sting = { hit = 0.46, long = 1.3, f = function(x: number, c: any, _t: number) -- the tail goes back and shoots over the head
	local back, hit = bump(x, 0, 0.3, 0.45), bump(x, 0.34, 0.47, 0.85)
	c.tail += -0.45 * back + 0.75 * hit; c.nod += -0.1 * back + 0.24 * hit; c.y += -0.4 * back + 0.5 * hit
	c.z += -0.9 * back + 2.5 * hit; c.fl -= 0.3 * back; c.fr -= 0.3 * back; c.hx += 0.2 * back - 0.2 * hit
end }
ACTS.Flurry = { hit = 0.6, long = 1.5, f = function(x: number, c: any, _t: number) -- left, right, left and one big one
	local k, last = bump(x, 0, 0.25, 0.56), bump(x, 0.46, 0.61, 0.95)
	local w = sin(clamp(x / 0.5, 0, 1) * math.pi * 4)
	c.fl -= (0.9 + 0.9 * w) * k - 0.4 * last; c.fr -= (0.9 - 0.9 * w) * k + 1.8 * last
	c.turn += 0.28 * w * k - 0.45 * last; c.z += 1.4 * k + 2.8 * last; c.nod += 0.08 * k + 0.12 * last; c.y += 0.25 * abs(w) * k
end }
local STYLE: { [string]: { string } } = {
	ape = { "Hammer", "Punch", "Claw", "Stomp" }, thing = { "Flurry", "Spin", "Bounce", "Punch" }, snake = { "Lash", "Spit", "Lash", "Whip" }, snail = { "Ram", "Spit", "Flop" },
	fish = { "Bite", "Flop", "Whip" }, fly = { "Swoop", "Fright", "Gust" }, scorpion = { "Sting", "Snap", "Sting", "Jab" },
	hop = { "Leap", "Spit", "Bounce" }, bird = { "Swoop", "Peck", "Gust" }, spider = { "Jab", "Web", "Pounce" }, ghost = { "Fright", "Drill", "Claw" }, golem = { "Hammer", "Punch", "Throw", "Stomp" }, shroom = { "Spores", "Ram", "Spin" },
	pig = { "Ram", "Stomp", "Kick" }, bull = { "Charge", "Stomp", "Butt", "Charge" }, goat = { "Butt", "Kick", "Ram" }, crab = { "Snap", "Slam", "Pinch" },
	rat = { "Bite", "Pounce", "Whip" }, turtle = { "Shell", "Ram", "Stomp" }, lizard = { "Whip", "Bite", "Pounce" }, wolf = { "Pounce", "Claw", "Bite" },
	drake = { "Breath", "Whip", "Stomp", "Bite" }, bear = { "Claw", "Stomp", "Bite" },
}
local function act(b: any, m: any): Act
	local list = STYLE[b.foe.act]
	return ACTS[list[m.n % #list + 1]]
end
-- the short voice of the boss: with every blow, always a little different
-- it never shouts all the time: one voice for everything, seconds of silence in between (b.quiet = until when)
function M.roar(b: any, name: string, pitch: number, volume: number, must: boolean?)
	if b.duel then return end -- a pet in a duel has no voice of a boss
	local now = os.clock()
	if now < (b.quiet or 0) and not must then return end
	b.quiet = now + 9
	Fx.sound(name, pitch, volume)
end
function M.grunt(b: any, volume: number?)
	if b.duel then return end
	local now = os.clock()
	if now < (b.quiet or 0) then return end
	b.quiet = now + 5 + 3 * math.random()
	b.said = (b.said or 0) + 1
	local far = (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude
	local v = (volume or 1) * clamp(1.25 - far / 160, 0, 1)
	if v > 0.04 then Fx.sound("grunt" .. World.id, 0.92 + 0.07 * (b.said * 2 % 5) / 2, v) end
end
-- every kind of enemy has a voice of its own when it strikes; quiet, only near, and never two at once
local VOICE: { [string]: { any } } = {
	pig = { "grunt5", 1.5, 0.4 }, bull = { "steam", 1.1, 0.5 }, goat = { "grunt4", 1.7, 0.4 }, crab = { "crack", 1.5, 0.5 }, rat = { "grunt2", 2, 0.35 }, turtle = { "stones", 1.6, 0.5 }, lizard = { "steam", 1.9, 0.5 }, wolf = { "grunt3", 1.3, 0.5 }, drake = { "flame", 1.4, 0.5 }, bear = { "grunt1", 1.1, 0.45 },
	ape = { "grunt1", 1.5, 0.4 }, thing = { "pop", 0.8, 0.9 }, snake = { "steam", 2.1, 0.5 }, snail = { "splash", 1.5, 0.4 }, fish = { "splash", 1.1, 0.5 }, fly = { "grunt2", 2.8, 0.3 }, scorpion = { "rattle", 1.3, 0.6 },
	hop = { "jump", 0.75, 0.6 }, bird = { "grunt2", 2.5, 0.35 }, spider = { "rattle", 1.7, 0.6 }, ghost = { "howl", 1.7, 0.4 }, golem = { "stones", 0.8, 0.8 }, shroom = { "pop", 0.6, 1 },
}
local spoke = 0
local function speak(b: any, m: any)
	local now, v = os.clock(), VOICE[b.foe.act]
	if not v or b.duel or now - spoke < 0.9 or now - (m.spoke or 0) < 3 then return end
	local near = clamp(1.15 - (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude / 90, 0, 1)
	if near < 0.1 then return end
	spoke, m.spoke = now, now
	Fx.sound(v[1], v[2] * (0.94 + 0.12 * math.random()), v[3] * near)
end
-- every world has its own sound for whatever its boss does: a step, taking a swing, the swing, the blow, standing around, calming down
local FEEL: { any } = {
	{ step = { "thump", 0.5, 1.2 }, wind = { "flame", 1.35, 0.6 }, swing = { "whoosh", 0.6, 0.9 }, hit = { "stones", 1, 0.6 }, idle = { "steam", 1.3, 0.5 }, rest = { "steam", 0.9, 0.5 } }, -- magma
	{ step = { "thump", 1.3, 0.9 }, wind = { "zap2", 1.3, 0.5 }, swing = { "whoosh", 1.15, 0.8 }, hit = { "zap", 0.7, 0.6 }, idle = { "crack", 1.25, 0.6 }, rest = { "crack", 0.9, 0.6 } }, -- claws and current
	{ step = { "thump", 0.8, 1 }, wind = { "ice", 1.6, 0.45 }, swing = { "whoosh", 0.85, 0.9 }, hit = { "ice", 0.75, 0.8 }, idle = { "steam", 1.7, 0.4 }, rest = { "ice", 1.25, 0.35 } }, -- ice
	{ step = { "thump", 0.42, 1.3 }, wind = { "flame", 0.75, 0.8 }, swing = { "pass", 1.7, 0.5 }, hit = { "thunder", 1.7, 0.4 }, idle = { "steam", 0.75, 0.6 }, rest = { "flame", 0.6, 0.5 } }, -- fire and wings
	{ step = { "thump", 0.95, 1 }, wind = { "rise", 1.8, 0.4 }, swing = { "whoosh", 0.95, 0.9 }, hit = { "chime", 0.55, 1.3 }, idle = { "chime", 1.15, 0.45 }, rest = { "chime", 0.8, 0.6 } }, -- bells
}
local GAP: { [string]: number } = { step = 0.2, wind = 6, swing = 1.5, hit = 0.5, idle = 7, rest = 6 } -- seconds between two sounds of the same kind
function M.feel(b: any, what: string, volume: number?)
	local now, heard = os.clock(), b.heard or {}
	b.heard = heard
	if now - (heard[what] or 0) < GAP[what] then return end
	heard[what] = now
	local q = (FEEL[World.id] or FEEL[1])[what]
	local v = (volume or 1) * clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude / 150, 0, 1)
	if v > 0.04 then Fx.sound(q[1], q[2] * (0.95 + 0.1 * math.random()), q[3] * v) end
end
function M.hurtVoice(b: any) -- cries out under the special attacks, not at every blow
	local now = os.clock()
	if now - (b.cried or 0) < 6 then return end
	b.cried = now
	M.grunt(b, 0.7)
end
-- heavy bodies do not jump from pose to pose: everything follows on a spring, swings over a little and comes to rest
local function settle(m: any, c: any, dt: number, heavy: boolean, ease: number)
	if not m.sp then m.sp, m.sv = table.clone(c), {} return end
	local n = math.max(1, math.ceil(dt / 0.008))
	local h = dt / n
	for key, to in c do
		if key == "fire" or key == "tuck" then continue end
		local x, s = m.sp[key], m.sv[key] or 0
		if key == "turn" then x = to - ((to - x + math.pi) % (2 * math.pi) - math.pi) end -- a whole turn is no way back
		local loose = key == "tail" or key == "wing" -- tail and wings swing longer
		local w, soft = (if loose then 15 elseif heavy then 25 else 36) * ease, if loose then 0.5 else 0.72 + 0.28 * (1 - ease)
		for _ = 1, n do
			s += (w * w * (to - x) - 2 * soft * w * s) * h
			x += s * h
		end
		m.sp[key], m.sv[key], c[key] = x, s, x
	end
end
-- the pose of a blow, as strong as m.with
local function blow(a: Act, m: any, c: any, t: number)
	local k = m.with
	if k > 0.985 then a.f(m.act, c, t) return end
	local to = table.clone(c)
	a.f(m.act, to, t)
	to.turn = (to.turn + math.pi) % (2 * math.pi) - math.pi
	for key, v in to do c[key] += (v - c[key]) * k end
end
local function pose(b: any, dt: number, t: number)
	local m = b.mob
	if not m then
		m = { yaw = 0, act = 0, n = b.i % 3, seed = b.i * 1.7, hurt = 0, done = true, calm = 0 }
		b.mob = m
	end
	local now = os.clock()
	local prey = if b.fight ~= nil and now - b.fight < 1.6 then nil else b.prey -- a player it hunts; pets come first
	local fight = prey ~= nil or b.fight ~= nil and now - b.fight < 1.6
	local seed, weak = m.seed, fight and b.hp < 0.35
	local big = if b.boss then 0.72 else 1 -- heavy ones are slower
	m.calm += ((if fight then 0 else 1) - m.calm) * (1 - math.exp(-dt * 6))
	-- a boss turns to the players: always while it waits, every second blow in a fight goes to them, the others to the pets. b.aim = the goal of a big attack
	local eyes: Vector3? = b.aim or if b.boss and M.eyes and not (fight and m.n % 4 ~= 3) then M.eyes(b) else nil
	-- somebody else to fight with (the player, the pets, nobody): the blow it is in fades away, it takes a breath, turns, and only then begins a new one
	local who = if prey then 1 elseif fight then 2 else 0
	if who ~= m.who then
		if not b.boss and (m.who or 0) ~= 0 then m.gap, m.done = 0.5, true end
		m.who, m.mark = who, nil
	end
	m.gap = math.max((m.gap or 0) - dt, 0)
	if who == 2 and M.foe and not eyes and (b.boss or m.act < 0.05 or not m.mark) then m.mark = M.foe(b, m.n // 2) end -- one blow, one pet
	local foe = if prey then prey elseif who == 2 and not eyes then m.mark else nil
	local steps = 0 -- it lifts its feet while it turns
	local goal: Vector3? = eyes or if b.face then b.face elseif foe then foe.pos else nil
	local pace = b.pace or 0 -- 0 stands, 1 walks, 2 runs
	if goal then -- turn there, smoothly
		local to = b.cf:PointToObjectSpace(goal)
		local want = math.atan2(to.X, to.Z)
		local d = (want - m.yaw + math.pi) % (2 * math.pi) - math.pi
		if b.boss then -- a heavy body gets going slowly and comes to rest slowly
			m.rate = (m.rate or 0) + (clamp(d * 5, -5, 5) - (m.rate or 0)) * (1 - math.exp(-dt * 7))
			steps = clamp(abs(m.rate) * 0.45, 0, 1)
		else m.rate = (m.rate or 0) + (clamp(d * 6, -6, 6) - (m.rate or 0)) * (1 - math.exp(-dt * 15)) end -- the turn begins and ends softly too
	end
	if not goal then m.rate = (m.rate or 0) * math.exp(-dt * 7) end
	m.yaw += (m.rate or 0) * dt
	local crab = b.foe.act == "crab"
	-- the body: height, forward, nod, roll; then every limb
	local c = { y = 0.05 * sin(t * 2.1 + seed), z = 0, nod = 0, roll = 0, turn = 0, tuck = 0, sq = 0, tail = 0, fire = 0, flz = 0, frz = 0, wing = 0.16 * sin(t * 2.4 + seed),
		hx = 0.05 * sin(t * 1.6 + seed), hy = 0.42 * sin(t * 0.7 + seed) * m.calm, hz = 0.06 * sin(t * 1.1 + seed), fl = 0, fr = 0, bl = 0, br = 0 }
	local ty, tz = 0.45 * sin(t * 6 + seed), 0.2 * sin(t * 4.1 + seed)
	-- calm: now and then it scrapes the ground with a hoof and sniffs; a crab steps from side to side and snaps
	local q = (t * 0.13 + seed) % 1
	local kind = b.foe.act
	local crawl = kind == "spider" or kind == "scorpion"
	if kind == "thing" then c.sq += 0.03 * sin(t * 2.7 + seed); c.fl -= 0.12 + 0.1 * sin(t * 2.1 + seed); c.fr -= 0.12 + 0.1 * sin(t * 2.1 + seed + 1.6); c.hy *= 0.25; c.roll += 0.03 * sin(t * 1.4 + seed)
	elseif kind == "ape" then c.fl += 0.1 * sin(t * 1.7 + seed); c.fr -= 0.1 * sin(t * 1.7 + seed); c.sq = 0
	elseif kind == "snake" then c.y = 0; c.hy += 0.22 * sin(t * 1.9 + seed); c.hz += 0.1 * sin(t * 1.3 + seed); ty *= 0.8
	elseif kind == "snail" then c.y = 0; c.sq += 0.035 * sin(t * 2 + seed); ty = 0
	elseif kind == "fish" then ty *= 1.3; c.roll += 0.04 * sin(t * 2 + seed)
	elseif kind == "scorpion" then ty *= 0.35; tz *= 0.5; c.y *= 0.5
	elseif kind == "fly" then -- always in the air
		c.y += 1.3 + 0.55 * sin(t * 2.2 + seed); c.wing = 0.12 + 0.62 * sin(t * 15 + seed); c.nod += 0.14 * math.min(pace, 2); c.roll += 0.05 * sin(t * 1.7 + seed)
	elseif kind == "hop" then c.sq += 0.045 * sin(t * 3.1 + seed); c.y = 0; c.hx *= 0.5; c.hy *= 0.5 -- a blob wobbles and never leaves the ground
	elseif kind == "shroom" then c.sq += 0.03 * sin(t * 2.4 + seed); c.hz *= 1.6; c.hy = 0
	elseif kind == "ghost" then -- hangs in the air, leans into its way
		c.y += 0.9 + 0.5 * sin(t * 1.9 + seed); c.nod += 0.16 * math.min(pace, 2); c.fl -= 0.35 + 0.22 * sin(t * 2.2 + seed); c.fr -= 0.35 + 0.22 * sin(t * 2.2 + seed + 1.3); c.tail += 0.2 * sin(t * 2.6 + seed) - 0.25 * math.min(pace, 2)
	elseif kind == "golem" then c.fl += 0.05 * sin(t * 1.5 + seed); c.fr -= 0.05 * sin(t * 1.5 + seed)
	elseif kind == "bird" then -- on the ground it walks; to hunt and to fight it takes off
		m.air = (m.air or 0) + ((if fight or b.hunt then 1 else 0) - (m.air or 0)) * (1 - math.exp(-dt * 4))
		local air = m.air
		c.y += (3 + 0.45 * sin(t * 13)) * air; c.wing += (0.25 + 0.95 * sin(t * 13)) * air + (1 - air) * 1.0 * bump(q, 0.3, 0.36, 0.44) * sin(t * 26); c.bl += 0.8 * air; c.br += 0.8 * air; c.nod += 0.12 * air * math.min(pace, 1)
	end
	if pace > 0.03 and not b.boss then -- the legs go two and two, the body rocks with them
		local k, run = math.min(pace, 1), clamp(pace - 1, 0, 1)
		m.gait = (m.gait or 0) + dt * (6.5 * k + 8 * run) * (b.way or 1) -- backwards the legs go backwards
		local w = sin(m.gait)
		local wide = (0.5 + 0.35 * run) * k
		if kind == "hop" then -- blobs: whole jumps, stretched in the air and flat on the ground
			local up = abs(sin(m.gait * 0.6))
			c.y += (1.7 + 1.2 * run) * up * k; c.nod += (0.1 - 0.2 * up) * k; c.sq += (0.26 - 0.42 * up) * k
		elseif kind == "snake" then -- winds its way
			c.turn += 0.2 * w * k; c.hy -= 0.3 * w * k; c.z += 0.25 * sin(m.gait * 2) * k; c.sq += 0.04 * sin(m.gait * 2) * k
		elseif kind == "snail" then -- long, short, long
			c.sq += (0.02 - 0.11 * sin(m.gait * 0.9)) * k; c.hx += 0.08 * sin(m.gait * 0.9 + 1) * k
		elseif kind == "fly" then c.roll += 0.09 * w * k
		elseif kind == "thing" then -- a waddle with swinging arms
			c.fl += 1.1 * wide * w; c.fr -= 1.1 * wide * w; c.br += 1.2 * wide * w; c.bl -= 1.2 * wide * w
			c.y += (0.3 + 0.35 * run) * abs(w) * k; c.roll += 0.09 * w * k; c.sq += (0.05 - 0.1 * abs(w)) * k; c.nod += 0.08 * run
		elseif crawl then -- the legs swing on the sides, see below
			c.y += 0.14 * abs(w) * k; c.roll += 0.03 * w * k; c.hx += 0.05 * sin(m.gait * 2) * k
		elseif kind == "ghost" then c.roll += 0.07 * w * k
		elseif kind == "bird" and (m.air or 0) > 0.5 then c.roll += 0.06 * w * k
		else
			c.fl += wide * w; c.br += wide * w; c.fr -= wide * w; c.bl -= wide * w
			c.y += (0.16 + 0.3 * run) * abs(w) * k; c.roll += 0.035 * w * k; c.nod += 0.05 * run * sin(m.gait * 2)
			c.hx += 0.06 * sin(m.gait * 2) * k - 0.1 * run; c.wing += 0.35 * run * sin(m.gait * 1.5)
		end
		if crab then c.roll += 0.06 * w * k; c.y += 0.12 * abs(w) * k end
		ty *= 1 + 0.6 * k
		local foot = math.floor(m.gait / math.pi)
		if foot ~= m.foot and run > 0.25 and b.hunt and not string.find("ghost bird fly snake snail", kind) then -- one hears it coming
			local near = clamp(1 - (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude / 70, 0, 1)
			if near > 0.1 then Fx.sound("thump", 0.9, 0.7 * near) end
			dust(b.cf.Position + Vector3.new(0, 0.4, 0), 2)
		end
		m.foot = foot
	end
	if crab then
		c.y += 0.12 * sin(t * 4 + seed); c.roll += 0.05 * sin(t * 2 + seed) * m.calm
		c.fl -= 0.25 + 0.2 * sin(t * 1.9 + seed); c.fr -= 0.25 + 0.2 * sin(t * 1.9 + seed + 1.4)
		c.hy *= 0.4
	elseif q > 0.8 and not string.find("hop ghost spider scorpion snake snail fly", kind) then
		local k = bump(q, 0.8, 0.86, 1) * m.calm * clamp(1 - pace * 2, 0, 1)
		c.hx += 0.42 * k + 0.06 * sin(t * 15) * k
		c.fr -= (0.35 + 0.4 * sin(t * 9)) * k
		c.nod += 0.05 * k
	end
	if b.boss then
		local breath = sin(t * 1.7 + seed)
		c.y += 0.1 * breath; c.nod += 0.014 * breath; c.wing += 0.07 * breath; c.hx -= 0.03 * breath
		m.steps = (m.steps or 0) + (steps - (m.steps or 0)) * (1 - math.exp(-dt * 8))
		local w = 0.42 * m.steps * sin(t * 11)
		c.fl += w; c.br += w; c.fr -= w; c.bl -= w
		local foot = math.floor(t * 11 / math.pi)
		if m.steps > 0.25 and foot ~= m.foot then M.feel(b, "step", 0.8 * m.steps) end
		m.foot = foot
		local round = math.floor(t * 0.13 + seed)
		if q > 0.8 and m.round ~= round and not b.move and not fight then m.round = round; M.feel(b, "idle"); M.grunt(b, 0.35) end -- snorts, snaps, rings
		if q > 0.82 and m.calm > 0.5 and not crab and not b.move then -- the hoof scrapes the ground
			local scrape = math.floor(t * 9 / (2 * math.pi))
			if scrape ~= m.scrape then m.scrape = scrape; M.feel(b, "step", 0.5) end
		end
		c.y += 0.16 * m.steps * abs(sin(t * 11)); c.roll += 0.035 * m.steps * sin(t * 11)
	end
	if b.move then -- a big attack of a boss has the whole body, see BossActs
		b.move(c)
		m.act, m.done = 0, true
	elseif fight and m.gap <= 0 then
		local a = act(b, m)
		m.act += dt * big / (a.long * (if weak then 0.72 else 1))
		if m.act >= 1 then
			m.act = 0; m.n += 1; m.done = false
			m.swung = false
			if b.boss then M.grunt(b, 0.5); M.feel(b, "wind", 0.7) end
			a = act(b, m)
		end
		m.with = if b.boss then 1 else (m.with or 0) + (1 - (m.with or 0)) * (1 - math.exp(-dt * 10))
		blow(a, m, c, t)
		if not m.swung and m.act > a.hit - 0.14 then
			m.swung = true
			if b.boss then M.feel(b, "swing") else speak(b, m) end
		end
		if m.act > a.hit and not m.done then
			m.done = true
			if a.shot and foe then M.shoot(b, m, foe, a.shot, a.ring == true) else M.strike(b, m, foe, a.ring == true) end
		end
		if weak then -- almost broken: it shivers and staggers
			c.roll += 0.05 * sin(t * 47) + 0.09 * sin(t * 5)
			c.y += 0.05 * sin(t * 53)
		end
	elseif (m.with or 0) > 0.03 and m.act > 0 and not b.boss then -- the last blow swings out
		m.with *= math.exp(-dt * 8)
		local a = act(b, m)
		m.act = math.min(m.act + dt / a.long, 0.999)
		blow(a, m, c, t)
	else
		m.act, m.done, m.with = 0, true, 0
	end
	if b.react then b.react(c, t - (b.reactAt or t)) end -- under a special attack of a pet, see PetPower
	-- a hit throws it back a little
	if b.hurt then m.hurt = math.min(m.hurt + b.hurt, 1.6); b.hurt = nil end
	m.hurt *= math.exp(-dt * 9)
	local h = m.hurt * (if b.boss then 0.35 else 1)
	c.z -= 0.55 * h; c.nod -= 0.13 * h; c.hx -= 0.25 * h; c.roll += 0.1 * h * sin(seed + m.n * 2)
	-- when one thing ends and another begins the spring is soft for a moment: the body flows from the attack back into standing
	local doing = if b.react then 1 elseif b.move then 2 elseif fight then 3 else 4
	if doing ~= m.doing then m.doing, m.ease = doing, 0 end
	m.ease = math.min((m.ease or 1) + dt / 0.6, 1)
	settle(m, c, dt, b.boss == true, 0.34 + 0.66 * Fx.smooth(m.ease))
	local s = b.s
	local mid = CFrame.new(0, 4.4 * s, 0)
	local root = (if b.shift then b.cf + b.shift else b.cf) * A(0, m.yaw + c.turn, 0) * CFrame.new(0, c.y * s, c.z * s) * mid * A(c.nod, 0, c.roll) * mid:Inverse()
	local limb = { Head = A(c.hx, c.hy, c.hz), Tail = A(tz + c.tail, ty, 0), FL = A(c.fl, c.flz, 0), FR = A(c.fr, c.frz, 0), BL = A(c.bl, 0, 0), BR = A(c.br, 0, 0), WL = A(0, 0.25 * c.wing, c.wing), WR = A(0, -0.25 * c.wing, -c.wing) }
	if crab then -- the legs of a crab go up and down on the sides
		limb.BL, limb.BR = A(c.bl, 0, 0.07 * sin(t * 8 + seed)), A(c.br, 0, 0.07 * sin(t * 8 + seed + 2))
	elseif crawl then -- its legs reach forward, press down and pull, two and two
		local k = math.min(pace, 1)
		local function leg(side: number, ph: number, x: number, z: number): CFrame
			local w = (m.gait or 0) * 1.4 + ph
			return A(x, z - side * 0.32 * k * sin(w), side * (0.2 * k * math.max(math.cos(w), 0) + 0.03 * sin(t * 3 + seed + ph)))
		end
		limb.FL, limb.BR, limb.FR, limb.BL = leg(1, 0, c.fl, c.flz), leg(-1, 0, c.br, 0), leg(-1, math.pi, c.fr, c.frz), leg(1, math.pi, c.bl, 0)
	end
	m.tuck, m.sq = c.tuck, clamp(c.sq, -0.45, 0.6)
	if c.fire > 0.05 and now - (m.fire or 0) > (if Fx.low then 0.12 else 0.05) then -- the breath
		m.fire = now
		local j = b.foe.j.Head
		local mouth = root * CFrame.new(Vector3.new(j[1], j[2], j[3]) * s) * limb.Head * CFrame.new(0, 0.5 * s, 4.6 * s)
		b.mouth = mouth.Position
		M.breath(mouth, Color3.fromHex(b.foe.light), s)
	end
	return root, limb
end
-- one puff of fire that flies out of the mouth
local jaws: Attachment? = nil
local flames: { ParticleEmitter } = {}
function M.breath(mouth: CFrame, color: Color3, s: number)
	if not jaws or not jaws.Parent then
		jaws = Instance.new("Attachment")
		;(jaws :: Attachment).Parent = workspace.Terrain
		local N, K = NumberSequence.new, NumberSequenceKeypoint.new
		flames = {}
		for i, pic in { "flame", "smoke2", "dot" } do
			flames[i] = Fx.emitter(jaws :: Attachment, { Pic = pic, LightEmission = if i == 2 then 0.1 else 1, Brightness = if i == 2 then 1 else 2.5, EmissionDirection = Enum.NormalId.Top, Size = N({ K(0, if i == 3 then 0.5 else 1.4), K(0.5, if i == 3 then 0.4 else 5), K(1, if i == 3 then 0 else 7) }), Transparency = N({ K(0, if i == 2 then 0.8 else 0.1), K(0.6, 0.5), K(1, 1) }), Speed = NumberRange.new(26, 44), Drag = 1.6, Lifetime = NumberRange.new(0.4, 0.8), SpreadAngle = Vector2.new(13, 13), Rotation = NumberRange.new(0, 360) })
		end
	end
	(jaws :: Attachment).WorldCFrame = mouth * A(math.pi / 2 + 0.2, 0, 0)
	for i, e in flames do
		if i ~= 2 then e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4), color) end
		e:Emit(if i == 1 then 3 else 1)
	end
end
-- a blow from afar: goo, a web, a rock, wind or spores fly over and hit when they arrive
function M.shoot(b: any, m: any, foe: any, what: string, ring: boolean)
	local s, c = b.s, Color3.fromHex(b.foe.light)
	local j = b.foe.j.Head
	local from = (b.cf * A(0, m.yaw, 0) * CFrame.new(V3(j[1], j[2] + (if what == "rock" then 3 else 0) + 3 * (m.air or 0), j[3] + 2) * s)).Position
	local near = clamp(1.2 - (workspace.CurrentCamera.CFrame.Position - from).Magnitude / 100, 0, 1)
	Fx.sound(if what == "wind" then "whoosh" elseif what == "rock" then "whoosh" elseif what == "web" then "steam" else "splash", if what == "goo" then 1.7 elseif what == "web" then 2 else 1, 0.45 * near)
	if what == "wind" or what == "spore" then
		for i = 1, 5 do task.delay(i * 0.04, function() local to = foe.pos + V3(0, 1.5, 0); Fx.burst(from:Lerp(to, i / 5), if what == "wind" then Color3.new(1, 1, 1) else c, 4, 9, 2 + i * 0.3, if what == "wind" then true else nil) end) end
		task.delay(0.2, function() if b.alive then M.strike(b, m, foe, ring) end end)
		return
	end
	local p = Instance.new("Part")
	p.Shape = if what == "rock" then Enum.PartType.Block else Enum.PartType.Ball
	p.Material, p.Color, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Enum.Material.SmoothPlastic, (if what == "web" then Color3.fromRGB(240, 244, 250) elseif what == "rock" then Color3.fromHex(b.foe.chip) else c), true, false, false, false, false
	local size = V3(1, 1, 1) * (if what == "rock" then 2 else 1.6) * s
	p.Size, p.CFrame, p.Parent = size * 0.4, CFrame.new(from), workspace.CurrentCamera
	task.spawn(function()
		Fx.run(0.32, function(k)
			local to = foe.pos + V3(0, 1.5, 0)
			p.CFrame = CFrame.new(from:Lerp(to, k) + V3(0, 5 * sin(k * math.pi), 0)) * A(k * 9, k * 5, 0)
			p.Size = size * math.min(0.4 + k * 3, 1)
		end)
		Fx.chips(p.Position, p.Color, 6, 20, 0.6)
		p:Destroy()
		if b.alive then M.strike(b, m, foe, ring) end
	end)
end
function M.strike(b: any, m: any, foe: any, ring: boolean)
	local light = Color3.fromHex(b.foe.light)
	if ring then
		M.ring(b.cf.Position + Vector3.new(0, 0.3, 0), light, 22 * b.s)
		dust(b.cf.Position + Vector3.new(0, 0.6, 0), if b.boss then 20 else 9)
	end
	if b.boss then
		local far = (workspace.CurrentCamera.CFrame.Position - b.cf.Position).Magnitude
		Fx.shake(0.35 * clamp(1.3 - far / 90, 0, 1))
		local v = clamp(1.2 - far / 130, 0, 1)
		Fx.sound(if ring then "boom" else "whoosh", if ring then 1.3 else 0.7, 0.7 * v)
		M.feel(b, "hit", 0.8)
		if ring then Fx.sound("stones", 1.3, 0.4 * v) else Fx.sound("thump", 0.55, 0.9 * v) end
		if m.fire and os.clock() - m.fire < 0.3 then Fx.sound("flame", 0.9, 0.9 * v) end
	end
	if not foe then return end
	if foe == b.prey and foe.me and M.struck then M.struck(b) end
	local at = foe.pos + Vector3.new(0, 1.5, 0)
	local away = foe.pos - b.cf.Position
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude > 0.1 then foe.push = away.Unit * (if b.boss then 38 else 26) end
	foe.hop = 1
	Fx.burst(at, light, if b.boss then 16 else 8, 18, if b.boss then 1.7 else 1.1)
	Fx.sound("thump", 0.6, 0.6)
end
-- where every piece stands for this pose. k: size, a number or one for every direction
local function put(b: any, items: { any }, root: CFrame, limb: { [string]: CFrame }, k: any, each: (number, CFrame) -> ())
	local s = k * b.s
	local J = b.joint
	if not J then
		J = {}
		for n, j in b.foe.j do J[n] = Vector3.new(j[1], j[2], j[3]) end
		b.joint = J
	end
	local tuck = if b.mob then b.mob.tuck or 0 else 0
	for i, it in items do
		local j = J[it.limb or ""]
		if j then
			local home = if tuck > 0 then j:Lerp(Vector3.new(0, 5, 0), tuck * 0.62) else j
			each(i, root * CFrame.new(home * s) * limb[it.limb] * CFrame.new((it.offset - j) * s))
		else each(i, root * CFrame.new(it.offset * s)) end
	end
end
M.pose, M.put = pose, put
function M.step(dt: number, t: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	local far = if Fx.low then 60 else 150
	for _, b in World.breaks do
		if b.foe and b.parts and b.items and not b.grow and not b.held and (b.cf.Position - eye).Magnitude < (if b.boss then 420 else far) then
			local root, limb = pose(b, dt, t)
			local k: any = 1
			local act_ = b.foe.act
			if string.find("hop ghost shroom thing snake snail fish", act_) then -- soft bodies: flat and wide or thin and tall
				if b.fullOf ~= b.parts then
					b.fullOf, b.full, b.flat = b.parts, {}, 0
					for i, p in b.parts do b.full[i] = p.Size end
				end
				local q = b.mob.sq or 0
				k = Vector3.new(1 + 0.55 * q, 1 - q, 1 + 0.55 * q)
				if abs(q - b.flat) > 0.012 then
					b.flat = q
					for i, p in b.parts do p.Size = b.full[i] * k end
				end
			end
			put(b, b.items, root, limb, k, function(i, cf)
				table.insert(parts, b.parts[i])
				table.insert(frames, cf)
			end)
		end
	end
end

-- ---------- the ends. Every one gets d = { b, s, parts, items, size, root, limb, at, flash, box, c = middle } and calls seen() when it is over with the enemy
local V, WHITE = Vector3.new, Color3.new(1, 1, 1)
local function draw(d: any, root: CFrame, limb: any, k: any)
	local flat = typeof(k) == "Vector3"
	put(d.b, d.items, root, limb, k, function(i, cf)
		d.parts[i].Size, d.parts[i].CFrame = d.size[i] * (if flat then V(k.X, k.Y, k.Z) else k), cf
		d.at[i] = cf
	end)
end
local function turned(d: any, x: number, z: number, up: number): CFrame -- the body turns around its middle
	local mid = CFrame.new(0, 4.4 * d.s, 0)
	return d.root * CFrame.new(0, up, 0) * mid * A(x, 0, z) * mid:Inverse()
end
local function shiver(d: any, w: number, far: number): any
	local l = {}
	for n, c in d.limb do l[n] = c end
	l.Head = A(-0.3 * far + 0.2 * w, 0, 0.25 * w)
	l.FL, l.FR, l.BL, l.BR = A(-0.9 * far + 0.5 * w, 0, 0), A(-0.9 * far - 0.5 * w, 0, 0), A(0.9 * far - 0.5 * w, 0, 0), A(0.9 * far + 0.5 * w, 0, 0)
	return l
end
-- the pieces fly apart, bounce on the ground and shrink. push: how strongly, slow: time runs slower (films)
local function scatter(d: any, push: number, up: number, life: number, slow: ((number) -> number)?)
	local v, spin, floor = {}, {}, d.b.cf.Position.Y + 0.5 * d.s
	for i, cf in d.at do
		local o = cf.Position - d.c
		o = if o.Magnitude > 0.2 then o.Unit else Vector3.yAxis
		v[i] = V(o.X * push + math.random(-9, 9) * push / 24, up + o.Y * up * 0.8 + math.random() * up * 0.7, o.Z * push + math.random(-9, 9) * push / 24)
		spin[i] = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16
	end
	local last = os.clock()
	Fx.run(life, function(k)
		local now = os.clock()
		local h = math.min(now - last, 0.05) * (if slow then slow(k) else 1)
		last = now
		local small = math.max(1 - Fx.smooth((k - 0.55) / 0.45), 0.02)
		for i, p in d.parts do
			v[i] -= V(0, 78 * h, 0)
			local n = d.at[i].Position + v[i] * h
			if n.Y < floor and v[i].Y < 0 then
				n = V(n.X, floor, n.Z)
				v[i] = V(v[i].X * 0.6, -v[i].Y * 0.45, v[i].Z * 0.6)
				spin[i] *= 0.7
			end
			d.at[i] = CFrame.new(n) * d.at[i].Rotation * A(spin[i].X * h, spin[i].Y * h, spin[i].Z * h)
			p.CFrame, p.Size = d.at[i], d.size[i] * small
		end
	end)
end
M.scatter, M.draw = scatter, draw
local function light(d: any): Color3 return Color3.fromHex(d.b.foe.light) end
local DIE: { [string]: (any, () -> ()) -> () } = {}
function DIE.burst(d: any, seen: () -> ()) -- a pig: thrown up, turns over, swells, bursts
	local s = d.s
	Fx.sound("jump", 0.7, 0.6)
	Fx.run(0.62, function(k)
		local w = sin(k * 44) * (1 - k * 0.5)
		draw(d, turned(d, -Fx.smooth(k / 0.85) * math.pi * 2, 0.12 * w, sin(math.min(k / 0.92, 1) * math.pi * 0.62) * 6.5 * s), shiver(d, w, k), 1 + 0.42 * Fx.smooth((k - 0.45) / 0.55) + 0.05 * sin(k * 60) * k)
		d.flash.FillTransparency = 1 - 0.95 * clamp((k - 0.5) / 0.5, 0, 1)
	end)
	seen()
	d.c = d.b.cf.Position + V(0, 10.4 * s, 0)
	M.ring(d.b.cf.Position + V(0, 0.3, 0), light(d), 34 * s)
	Fx.burst(d.c, light(d), 34, 34, 1.7)
	Fx.burst(d.c, WHITE, 10, 14, 4.4, true)
	Fx.tween(d.flash, 0.16, { FillTransparency = 1 })
	scatter(d, 24, 16, 0.95)
end
function DIE.splat(d: any, seen: () -> ()) -- soft food: jumps and is squashed flat like dough
	local s = d.s
	Fx.sound("jump", 1, 0.6)
	Fx.run(0.5, function(k)
		local up = sin(k * math.pi) * 7 * s
		draw(d, turned(d, 0, 0.3 * sin(k * 20), up), shiver(d, sin(k * 40), 0.4), V(1 - 0.18 * sin(k * math.pi), 1 + 0.3 * sin(k * math.pi), 1 - 0.18 * sin(k * math.pi)))
	end)
	seen()
	Fx.sound("splash", 1.3, 0.35)
	M.ring(d.b.cf.Position + V(0, 0.3, 0), light(d), 30 * s)
	Fx.burst(d.b.cf.Position + V(0, 1.5, 0), light(d), 24, 26, 2)
	Fx.run(0.9, function(k)
		local q = math.exp(-k * 5) * math.cos(k * 26)
		local flat = 0.14 + 0.12 * q
		local end_ = 1 - Fx.smooth((k - 0.6) / 0.4)
		draw(d, d.root, d.limb, V((1.55 - 0.25 * q) * end_ + 0.01, flat * end_ + 0.01, (1.55 - 0.25 * q) * end_ + 0.01))
	end)
end
function DIE.glitch(d: any, seen: () -> ()) -- a broken game figure: jumps between places, flickers, falls into pixels
	local c = light(d)
	local next_ = 0
	Fx.run(0.62, function(k)
		if k < next_ then return end
		next_ = k + 0.07
		Fx.sound("zap2", 1.5 + math.random(), 0.12)
		local r = V(math.random() - 0.5, 0, math.random() - 0.5) * 5 * d.s * k
		draw(d, d.root * CFrame.new(r), shiver(d, math.random() * 2 - 1, k), V(0.7 + math.random() * 0.7, 0.7 + math.random() * 0.7, 0.7 + math.random() * 0.7))
		for i, p in d.parts do
			p.Transparency = if math.random() < 0.35 * k + 0.1 then 0.8 else 0
			if i % 2 == 0 then p.CFrame *= CFrame.new((math.random() - 0.5) * 3 * d.s * k, 0, 0) end
		end
		d.flash.FillColor, d.flash.FillTransparency = (if math.random() < 0.5 then c else Color3.fromRGB(255, 60, 160)), 0.35 + 0.5 * math.random()
	end)
	seen()
	for i, p in d.parts do
		p.Transparency = 1
		if i <= 8 then Fx.chips(d.at[i].Position, if i % 2 == 0 then c else Color3.fromRGB(255, 60, 160), 5, 24, 0.9) end
	end
	Fx.burst(d.c, c, 24, 26, 1.2, "stud")
	task.wait(0.2)
end
function DIE.burn(d: any, seen: () -> ()) -- glows up, turns to coal, the ash sinks and smokes
	local s, c = d.s, light(d)
	Fx.sound("flame", 1.1, 0.6)
	local full = {}
	for i, p in d.parts do full[i] = p.Color end
	d.flash.FillColor = c
	Fx.run(0.66, function(k)
		draw(d, turned(d, -0.25 * sin(k * math.pi), 0.06 * sin(k * 70), 0.8 * s * sin(k * math.pi)), shiver(d, sin(k * 50) * 0.5, 0.3 * k), 1 + 0.06 * sin(k * 40))
		d.flash.FillTransparency = 1 - 0.75 * sin(k * math.pi)
		for i, p in d.parts do p.Color = full[i]:Lerp(Color3.fromRGB(34, 28, 32), Fx.smooth(k * 1.2)) end
		if math.random() < 0.5 then Fx.burst(d.b.cf.Position + V((math.random() - 0.5) * 6, 2 + math.random() * 6, (math.random() - 0.5) * 6) * s, c, 2, 9, 2) end
	end)
	seen()
	Fx.burst(d.c, Color3.fromRGB(70, 62, 70), 16, 12, 4, true)
	Fx.burst(d.c, c, 26, 20, 0.9)
	Fx.sound("steam", 1.2, 0.35)
	Fx.run(0.95, function(k)
		local m = Fx.smooth(k)
		draw(d, d.root * CFrame.new(0, -1.2 * s * m, 0), shiver(d, 0, -0.6 * m), V(1 + 0.25 * m, math.max(1 - m, 0.02), 1 + 0.25 * m))
		for _, p in d.parts do p.Transparency = Fx.smooth((k - 0.4) / 0.6) end
	end)
end
function DIE.freeze(d: any, seen: () -> ()) -- ice runs over it, it stands still, a crack, and it flies apart as ice
	local c = light(d)
	Fx.sound("ice", 1.2, 0.6)
	d.flash.FillColor = Color3.fromRGB(150, 226, 255)
	for _, p in d.parts do Fx.tween(p, 0.4, { Color = p.Color:Lerp(Color3.fromRGB(150, 220, 255), 0.8) }) end
	Fx.run(0.64, function(k)
		draw(d, d.root * CFrame.new(if k > 0.55 then 0.12 * sin(k * 150) else 0, 0, 0), d.limb, 1 + 0.05 * Fx.smooth(k * 2))
		d.flash.FillTransparency = 1 - 0.55 * Fx.smooth(k * 2.4)
		if k > 0.55 and not d.cracked then d.cracked = true; Fx.sound("crack", 1.3, 1) end
	end)
	seen()
	Fx.sound("ice", 0.85, 0.7)
	for i = 1, math.min(#d.at, 8) do Fx.chips(d.at[i].Position, Color3.fromRGB(190, 238, 255), 4, 30, 1.1) end
	Fx.burst(d.c, c, 26, 26, 1.4, "glint")
	M.ring(d.b.cf.Position + V(0, 0.3, 0), c, 30 * d.s)
	scatter(d, 30, 9, 0.85)
end
function DIE.implode(d: any, seen: () -> ()) -- a hole in space swallows it
	local s, c = d.s, light(d)
	Fx.sound("rise", 1.5, 0.5)
	d.flash.FillColor = Color3.fromRGB(60, 10, 110)
	Fx.run(0.66, function(k)
		local m = k * k * k
		draw(d, d.b.cf * CFrame.new(0, 5 * s * Fx.smooth(k * 1.3), 0) * A(0.6 * k, k * k * 22, 0.4 * k) * CFrame.new(0, -4.4 * s * (1 - m) * 0.4 * k, 0), shiver(d, sin(k * 40) * 0.6, k), V(math.max(1 - m, 0.02), math.max(1 - m, 0.02) * (1 + 0.8 * m), math.max(1 - m, 0.02)))
		d.flash.FillTransparency = 1 - 0.9 * k
	end)
	seen()
	local at = d.b.cf.Position + V(0, 6 * s, 0)
	for _, p in d.parts do p.Transparency = 1 end
	M.ring(at, c, 40 * s)
	Fx.sound("sonic", 1.7, 0.3)
	Fx.burst(at, c, 40, 40, 1.5)
	Fx.burst(at, Color3.fromRGB(40, 10, 80), 12, 16, 4, true)
	task.wait(0.3)
end
function DIE.float(d: any, seen: () -> ()) -- loses its weight, turns slowly in the air and pops like a bubble
	local s, c = d.s, light(d)
	Fx.sound("chime", 0.8, 0.5)
	d.flash.FillColor = c
	Fx.run(0.7, function(k)
		draw(d, turned(d, -0.9 * k, 0.5 * k, 8 * s * Fx.smooth(k)), shiver(d, sin(k * 12) * 0.7, 0.5 * k), 1 + 0.2 * k * k)
		d.flash.FillTransparency = 1 - 0.7 * k * k
	end)
	seen()
	d.c = d.b.cf.Position + V(0, 12 * s, 0)
	Fx.sound("pop", 0.8, 1)
	Fx.burst(d.c, c, 34, 22, 1.5, "star")
	Fx.burst(d.c, WHITE, 16, 30, 1)
	for i, p in d.parts do Fx.tween(p, 0.5, { Size = p.Size * 0.02, CFrame = CFrame.new(d.c + (d.at[i].Position - d.c) * 2.6) * A(i, i * 2, 0), Transparency = 1 }, Enum.EasingStyle.Quart) end
	task.wait(0.5)
end
function DIE.heaven(d: any, seen: () -> ()) -- a beam of light takes it up
	local s, c = d.s, light(d)
	Fx.sound("chime", 1.1, 0.7)
	local beam = Instance.new("Part")
	beam.Shape, beam.Material, beam.Color, beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = Enum.PartType.Cylinder, Enum.Material.Neon, c, true, false, false, false, false
	beam.Size, beam.CFrame, beam.Transparency = V(90, 0.4, 0.4) * s, d.b.cf * CFrame.new(0, 44 * s, 0) * A(0, 0, math.pi / 2), 0.55
	beam.Parent = d.box
	Fx.tween(beam, 0.4, { Size = V(90, 11, 11) * s, Transparency = 0.72 }, Enum.EasingStyle.Back)
	d.flash.FillColor = c
	local calm = shiver(d, 0, 0.25)
	Fx.run(0.66, function(k)
		draw(d, d.root * CFrame.new(0, 5 * s * Fx.smooth(k), 0) * A(0, k * k * 3, 0), calm, 1)
		d.flash.FillTransparency = 1 - 0.7 * k
	end)
	seen()
	Fx.sound("reveal", 1.3, 0.4)
	Fx.burst(d.c, c, 26, 16, 1.3, "star")
	Fx.tween(beam, 0.9, { Size = V(90, 0.1, 0.1) * s, Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Fx.run(0.95, function(k)
		draw(d, d.root * CFrame.new(0, (5 + 34 * k * k) * s, 0) * A(0, 3 + 7 * k, 0), calm, math.max(1 - Fx.smooth((k - 0.5) / 0.5), 0.02))
		for _, p in d.parts do p.Transparency = 0.85 * k end
	end)
end
function DIE.crumble(d: any, seen: () -> ()) -- a rock on legs: sinks to its knees and falls into stones
	local s, c = d.s, light(d)
	Fx.sound("stones", 1.3, 0.5)
	Fx.run(0.62, function(k)
		local m = Fx.smooth(k)
		draw(d, d.root * CFrame.new(0.1 * s * sin(k * 60), -2 * s * m, 0) * A(0.12 * m, 0, 0.16 * m), shiver(d, 0.2 * sin(k * 50), 1.2 * m), 1)
	end)
	seen()
	Fx.sound("smash", 0.7, 0.7)
	Fx.burst(d.b.cf.Position + V(0, 2 * s, 0), Color3.fromRGB(190, 180, 176), 18, 18, 4.4, true)
	Fx.burst(d.c, c, 14, 24, 1.1)
	for i = 1, math.min(#d.at, 7) do Fx.chips(d.at[i].Position, Color3.fromHex(d.b.foe.chip), 5, 22, 1.5) end
	scatter(d, 12, 5, 1.1)
end
function DIE.collapse(d: any, seen: () -> ()) -- bones and armour: one piece after the other drops off
	local s = d.s
	local fall = {}
	Fx.run(0.72, function(k)
		put(d.b, d.items, d.root * CFrame.new(0.05 * s * sin(k * 70), 0, 0), shiver(d, 0.15 * sin(k * 60), 0), 1, function(i, cf)
			local start = (i - 1) / #d.parts * 0.6
			local q = math.max(k - start, 0) * 0.72
			if q > 0 and not fall[i] then fall[i] = true; Fx.sound("crack", 1.1 + 0.08 * i, 0.4) end
			local y = math.max(cf.Position.Y - 60 * q * q, d.b.cf.Position.Y + 0.8 * s)
			d.at[i] = CFrame.new(cf.Position.X, y, cf.Position.Z) * cf.Rotation * A(q * 3, 0, q * (if i % 2 == 0 then 4 else -4))
			d.parts[i].CFrame = d.at[i]
		end)
	end)
	seen()
	dust(d.b.cf.Position + V(0, 1, 0), 16)
	Fx.burst(d.b.cf.Position + V(0, 2 * s, 0), light(d), 16, 20, 1.2)
	d.c = d.b.cf.Position
	scatter(d, 16, 13, 0.95)
end
function DIE.party(d: any, seen: () -> ()) -- blown up like a balloon until it pops into confetti
	local s = d.s
	Fx.sound("rise", 1.7, 0.5)
	Fx.run(0.68, function(k)
		local g = Fx.smooth(k)
		draw(d, turned(d, 0, 0.16 * sin(k * 22), 2.4 * s * g), shiver(d, 0.3 * sin(k * 30), 0.9 * g), V(1 + 0.75 * g + 0.05 * sin(k * 50), 1 + 0.6 * g, 1 + 0.75 * g - 0.05 * sin(k * 50)))
	end)
	seen()
	Fx.sound("pop", 0.7, 1.2); Fx.sound("reveal", 1.6, 0.35)
	for _, p in d.parts do p.Transparency = 1 end
	for i, c in { Color3.fromRGB(255, 84, 120), Color3.fromRGB(255, 214, 70), Color3.fromRGB(90, 220, 255), Color3.fromRGB(150, 240, 110), Color3.fromRGB(210, 120, 255) } do
		Fx.chips(d.c + V(0, 2 * s, 0), c, 6, 44, 0.8)
		Fx.burst(d.c + V(0, 2 * s, 0), c, 7, 30, 1.2, if i % 2 == 0 then "star" else "stud")
	end
	task.wait(0.3)
end
-- ---------- the ends of the second animals
local function chip(d: any): Color3 return Color3.fromHex(d.b.foe.chip) end
local function box(d: any, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Shape, p.Material, p.Color, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = shape, Enum.Material.SmoothPlastic, color, true, false, false, false, false
	p.Size, p.CFrame, p.Parent = size, cf, d.box
	return p
end
function DIE.spores(d: any, seen: () -> ()) -- the cap shoots off like a cork, sails round and bursts into spores
	local s, c = d.s, light(d)
	Fx.sound("steam", 1.6, 0.4)
	Fx.run(0.5, function(k) draw(d, d.root, shiver(d, sin(k * 60) * 0.5, 0.4 * k), V(1 + 0.3 * k, 1 - 0.42 * Fx.smooth(k), 1 + 0.3 * k)) end)
	seen()
	Fx.sound("pop", 0.6, 1.3); Fx.sound("jump", 0.8, 0.5)
	Fx.burst(d.c, c, 22, 24, 1.6)
	local l = shiver(d, 0, 0.5)
	Fx.run(1, function(k)
		local up = 13 * Fx.smooth(math.min(k * 1.7, 1)) - 2.5 * math.max(k - 0.6, 0)
		l.Head = CFrame.new(2.4 * s * sin(k * 9) * k, up * s, 2.4 * s * math.cos(k * 9) * k) * A(0.24 * sin(k * 8), k * 16, 0.24 * math.cos(k * 8))
		draw(d, d.root, l, V(1, 1, 1))
		for i, it in d.items do if it.limb ~= "Head" then d.parts[i].Size *= math.max(1 - Fx.smooth(k * 2.4), 0.01) end end
		if math.random() < 0.3 then Fx.burst(d.root.Position + V(0, (up + 4) * s, 0), c, 2, 5, 1.4) end
	end)
	local at = d.root.Position + V(0, 16 * s, 0)
	for _, p in d.parts do p.Transparency = 1 end
	Fx.sound("pop", 0.9, 1)
	Fx.burst(at, c, 34, 20, 1.6, "star"); Fx.chips(at, chip(d), 12, 26, 1)
	task.wait(0.2)
end
function DIE.deflate(d: any, seen: () -> ()) -- a balloon that is let go: swells, whistles through the air and is gone
	local s, c = d.s, light(d)
	Fx.sound("rise", 1.9, 0.4)
	Fx.run(0.42, function(k) draw(d, d.root, shiver(d, sin(k * 50) * 0.4, 0.2), 1 + 0.45 * Fx.smooth(k) + 0.03 * sin(k * 70)) end)
	seen()
	Fx.sound("steam", 1.9, 0.8)
	Fx.run(1.05, function(k)
		local w = k * 15
		local r = 5.5 * s * math.min(k * 3, 1) * (1 - 0.4 * k)
		local at = d.b.cf.Position + V(sin(w) * r, (4 + 9 * k + 2.4 * sin(w * 1.7)) * s, math.cos(w) * r - r * (1 - math.min(k * 3, 1)))
		local n = math.max(1.45 * (1 - k) ^ 0.7, 0.03)
		draw(d, CFrame.new(at) * A(w * 1.3, w, 0.5 * sin(w * 2)) * CFrame.new(0, -4 * s * n, 0), d.limb, V(n * (1 + 0.16 * sin(k * 70)), n, n * (1 - 0.16 * sin(k * 70))))
		if math.random() < 0.7 then Fx.burst(at, c, 2, 8, 1.6, true) end
		d.c = at
	end)
	Fx.sound("pop", 1.3, 0.9); Fx.burst(d.c, c, 16, 20, 1.1)
end
function DIE.topple(d: any, seen: () -> ()) -- a tower of stone: sways, tips over backwards and breaks on the ground
	local s, c = d.s, light(d)
	Fx.sound("stones", 0.8, 0.6)
	local l = d.limb
	Fx.run(0.95, function(k)
		local sway = 0.09 * sin(k * 22) * (1 - k)
		l = shiver(d, 0, -1.5 * Fx.smooth((k - 0.35) / 0.65))
		l.BL, l.BR = A(0, 0, 0), A(0, 0, 0)
		draw(d, d.root * A(-math.pi / 2 * math.max((k - 0.25) / 0.75, 0) ^ 2.6 + sway, 0, sway), l, 1)
	end)
	seen()
	local floor = d.root * CFrame.new(0, 0.5, -6 * s)
	Fx.sound("boom", 1.5, 0.5); Fx.sound("smash", 0.6, 0.8)
	Fx.shake(0.2 * clamp(1.2 - (workspace.CurrentCamera.CFrame.Position - floor.Position).Magnitude / 60, 0, 1))
	M.ring(floor.Position, c, 34 * s); dust(floor.Position, 22)
	for i = 1, math.min(#d.at, 6) do Fx.chips(d.at[i].Position, chip(d), 5, 24, 1.5) end
	Fx.burst(floor.Position, c, 18, 22, 1.2)
	d.c = floor.Position - V(0, 3, 0)
	scatter(d, 11, 9, 1.05)
end
function DIE.curl(d: any, seen: () -> ()) -- a spider: jumps, lands on its back, the legs fold in and twitch
	local s = d.s
	Fx.sound("rattle", 1.6, 0.6)
	local l: any = {}
	for n, cf in d.limb do l[n] = cf end
	local function legs(q: number, w: number)
		l.FL, l.BL = A(0, -0.2 * q, 1.15 * q + w), A(0, 0.2 * q, 1.15 * q - w)
		l.FR, l.BR = A(0, 0.2 * q, -1.15 * q - w), A(0, -0.2 * q, -1.15 * q + w)
	end
	Fx.run(0.5, function(k)
		legs(-0.25 * sin(k * math.pi), 0.12 * sin(k * 50))
		draw(d, turned(d, 0, math.pi * Fx.smooth(k), sin(k * math.pi) * 7 * s), l, 1)
	end)
	seen()
	Fx.sound("thump", 0.7, 0.8); dust(d.b.cf.Position + V(0, 0.6, 0), 12)
	Fx.run(0.85, function(k)
		legs(Fx.smooth(k * 1.6), 0.14 * sin(k * 70) * (1 - k))
		draw(d, turned(d, 0, math.pi + 0.05 * sin(k * 30) * (1 - k), -0.4 * s), l, 1)
	end)
	Fx.sound("crack", 0.9, 0.8)
	Fx.burst(d.c, light(d), 20, 22, 1.2)
	for i = 1, math.min(#d.at, 7) do Fx.chips(d.at[i].Position, chip(d), 5, 26, 1) end
	scatter(d, 15, 9, 0.7)
end
function DIE.disco(d: any, seen: () -> ()) -- the last dance: faster and faster in all colours, then the ball bursts
	local s = d.s
	Fx.sound("rise", 1.5, 0.5)
	local rays = {}
	for i = 1, 6 do rays[i] = box(d, Enum.PartType.Block, V(0.3, 0.3, 13) * s, d.root, Color3.fromHSV(i / 6, 0.7, 1)); rays[i].Material, rays[i].Transparency = Enum.Material.Neon, 1 end
	Fx.run(0.95, function(k)
		local up = 5 * s * Fx.smooth(k)
		draw(d, d.root * CFrame.new(0, up, 0) * A(0, k * k * 26, 0.12 * sin(k * 30)), shiver(d, sin(k * 30), 1.4 * k), V(1, 1 + 0.12 * sin(k * 40), 1))
		d.flash.FillColor, d.flash.FillTransparency = Color3.fromHSV(k * 4 % 1, 0.75, 1), 1 - 0.6 * Fx.smooth(k * 2)
		for i, r in rays do
			r.CFrame = CFrame.new(d.root.Position + V(0, up + 8 * s, 0)) * A(0.5 * sin(k * 7 + i), i / 6 * 2 * math.pi - k * 9, 0) * CFrame.new(0, 0, -7 * s)
			r.Transparency = 1 - 0.5 * Fx.smooth(k * 3)
		end
	end)
	seen()
	local at = d.root.Position + V(0, 11 * s, 0)
	for _, p in d.parts do p.Transparency = 1 end
	for _, r in rays do Fx.tween(r, 0.25, { Transparency = 1 }) end
	Fx.sound("chime", 1.3, 0.8); Fx.sound("pop", 0.8, 1)
	for i = 1, 5 do Fx.burst(at, Color3.fromHSV(i / 5, 0.7, 1), 9, 32, 1.3, if i % 2 == 0 then "star" else "stud"); Fx.chips(at, Color3.fromHSV(i / 5, 0.7, 1), 4, 36, 0.8) end
	task.wait(0.35)
end
function DIE.feathers(d: any, seen: () -> ()) -- a bird: flutters up, loses its strength and leaves nothing but feathers
	local s, c = d.s, light(d)
	Fx.sound("grunt2", 2.4, 0.4)
	local l = shiver(d, 0, 0.4)
	Fx.run(0.8, function(k)
		local w = 1.2 * sin(k * 60)
		l.WL, l.WR = A(0, 0, w), A(0, 0, -w)
		draw(d, turned(d, 0.3 * sin(k * 20), 0.4 * sin(k * 16), 9 * s * Fx.smooth(k)) * A(0, k * 7, 0), l, 1)
		if math.random() < 0.4 then Fx.chips(d.root.Position + V(0, 9 * s * k + 4, 0), chip(d), 1, 10, 0.7) end
	end)
	seen()
	local at = d.root.Position + V(0, 13 * s, 0)
	Fx.sound("pop", 0.8, 1); Fx.sound("whoosh", 1.4, 0.4)
	Fx.burst(at, WHITE, 14, 16, 3.6, true); Fx.burst(at, c, 20, 24, 1.3)
	for _, p in d.parts do p.Transparency = 1 end
	local f = {}
	for i = 1, 12 do f[i] = box(d, Enum.PartType.Block, V(0.16, 1.9, 0.75) * s, CFrame.new(at), if i % 3 == 0 then c else chip(d)) end
	Fx.run(1.5, function(k) -- they rock down like real ones
		local out = 1 - (1 - math.min(k * 3, 1)) ^ 3
		for i, p in f do
			local a = i * 2.4
			local w = k * 11 + i
			p.CFrame = CFrame.new(at + V(math.cos(a) * (3 + i % 4) * s * out + 1.1 * sin(w) * s, (2 * out - 13 * k) * s, sin(a) * (3 + i % 4) * s * out)) * A(0, a, 0.9 * math.cos(w) + math.pi / 2)
			p.Transparency = Fx.smooth((k - 0.7) / 0.3)
		end
	end)
end
function DIE.hammer(d: any, seen: () -> ()) -- three blows of a great hammer drive it into the ground
	local s, c = d.s, light(d)
	local head = box(d, Enum.PartType.Block, V(4.4, 3.4, 3.4) * s, d.root, Color3.fromHex("#747d90"))
	local grip = box(d, Enum.PartType.Block, V(0.8, 11, 0.8) * s, d.root, Color3.fromHex("#8a5a2e"))
	local stud = Mesh.studImage()
	if stud then
		for _, f in Enum.NormalId:GetEnumItems() do
			pcall(function()
				local tx = Instance.new("Texture") :: any
				tx.Face, tx.StudsPerTileU, tx.StudsPerTileV, tx.ColorMapContent, tx.Color3, tx.Parent = f, 1.1 * s, 1.13 * s, stud, Color3.new(0.6, 0.64, 0.73), head
			end)
		end
	end
	local high, from = 11.5, 1
	for n, to in { 0.72, 0.42, 0.12 } do
		local function swing(a: number, top: number)
			local pivot = d.root * CFrame.new(11 * s, top * s, 0) * A(0, 0, -a)
			grip.CFrame = pivot * A(0, 0, math.pi / 2) * CFrame.new(0, 5.5 * s, 0)
			head.CFrame = pivot * CFrame.new(-11 * s, 1.7 * s, 0) * A(0, 0, math.pi / 2)
		end
		Fx.run(0.24, function(k) swing(1.5 * (1 - k * k * k), high * from + 0.2); draw(d, d.root, shiver(d, 0.3 * sin(k * 40), 0), V(1 + 0.4 * (1 - from), from, 1 + 0.4 * (1 - from))) end)
		if n == 3 then seen() end
		Fx.sound("bat2", 0.8 + 0.1 * n, 0.6); Fx.sound("thump", 0.6, 0.8)
		M.ring(d.b.cf.Position + V(0, 0.3, 0), c, (18 + 7 * n) * s); Fx.burst(d.root.Position + V(0, high * to * s, 0), c, 12, 26, 0.9)
		Fx.run(0.2, function(k)
			local e = to + (from - to) * math.exp(-k * 6) * math.cos(k * 14)
			swing(1.5 * Fx.smooth(k) * (if n == 3 then 0.35 else 1), high * to + 0.2)
			draw(d, d.root, d.limb, V(1 + 0.4 * (1 - e), e, 1 + 0.4 * (1 - e)))
		end)
		from = to
	end
	Fx.chips(d.root.Position + V(0, 1, 0), chip(d), 14, 26, 1.1)
	local a, b = head.Size, grip.Size
	Fx.run(0.35, function(k) local q = math.max(1 - Fx.smooth(k), 0.02); head.Size, grip.Size = a * q, b * q; draw(d, d.root, d.limb, V(1.35 * q, 0.12 * q, 1.35 * q)) end)
end
function DIE.vanish(d: any, seen: () -> ()) -- a ghost: pulled long and thin, twists like smoke and is blown away
	local s, c = d.s, light(d)
	Fx.sound("howl", 1.9, 0.45)
	local l = shiver(d, 0, 0)
	Fx.run(0.7, function(k)
		local m = Fx.smooth(k)
		l.FL, l.FR = A(-2.6 * m, 0, 0.3 * sin(k * 30)), A(-2.6 * m, 0, -0.3 * sin(k * 30))
		draw(d, d.root * A(0, k * k * 12, 0.1 * sin(k * 24)), l, V(1 - 0.55 * m, 1 + 0.9 * m, 1 - 0.55 * m))
	end)
	seen()
	Fx.sound("whoosh", 0.8, 0.5)
	Fx.run(0.7, function(k)
		local q = math.max(0.45 * (1 - k), 0.01)
		draw(d, d.root * CFrame.new(0, 10 * s * k * k, 0) * A(0, 12 + k * 14, 0), l, V(q, 1.9 - 0.6 * k, q))
		for _, p in d.parts do p.Transparency = k * k end
		if math.random() < 0.6 then Fx.burst(d.root.Position + V(0, (4 + 14 * k) * s, 0), c, 2, 6, 2.4, true) end
	end)
	Fx.burst(d.root.Position + V(0, 20 * s, 0), c, 18, 18, 1.4, "star")
end
function DIE.rain(d: any, seen: () -> ()) -- a cloud: turns grey, thunder, and it rains itself away
	local s = d.s
	local full = {}
	for i, p in d.parts do full[i] = p.Color end
	Fx.run(0.6, function(k)
		draw(d, d.root * CFrame.new(0, 7 * s * Fx.smooth(k), 0), shiver(d, 0.2 * sin(k * 30), 0), V(1 + 0.2 * k, 1 - 0.1 * k, 1 + 0.2 * k))
		for i, p in d.parts do p.Color = full[i]:Lerp(Color3.fromRGB(110, 122, 150), Fx.smooth(k)) end
	end)
	seen()
	Fx.sound("thunder", 1.9, 0.35); Fx.sound("splash", 1.4, 0.4)
	d.flash.FillColor, d.flash.FillTransparency = WHITE, 0.1
	Fx.tween(d.flash, 0.3, { FillTransparency = 1 })
	local drops = {}
	for i = 1, 16 do drops[i] = box(d, Enum.PartType.Block, V(0.2, 1.5, 0.2) * s, d.root, Color3.fromRGB(120, 196, 255)) end
	Fx.run(1.15, function(k)
		local q = math.max(1 - Fx.smooth(k), 0.02)
		draw(d, d.root * CFrame.new(0, (7 + 3 * k) * s, 0), d.limb, V(1.2 * q, 0.9 * q, 1.2 * q))
		for i, p in drops do
			local f = (k * 2.6 + i * 0.37) % 1
			local a = i * 2.4
			p.CFrame = CFrame.new(d.root.Position + V(math.cos(a) * i * 0.2 * s, (8 * (1 - f * f) + 0.7) * s, sin(a) * i * 0.2 * s))
			p.Transparency = if k > 0.75 then Fx.smooth((k - 0.75) * 4) else 0
		end
	end)
end
function DIE.eaten(d: any, seen: () -> ()) -- somebody is hungry: four bites and only crumbs are left
	local s, from = d.s, 1
	for n, to in { 0.78, 0.54, 0.3, 0.02 } do
		Fx.sound("crack", 0.8 + 0.12 * n, 0.8)
		if n == 3 then seen() end
		local at = d.root.Position + V(sin(n * 2.4) * 3 * from, 5 * from, math.cos(n * 2.4) * 3 * from) * s
		Fx.chips(at, chip(d), 8, 22, 0.8); Fx.burst(at, light(d), 7, 16, 1.2)
		Fx.run(0.24, function(k)
			local e = to + (from - to) * math.exp(-k * 7) * math.cos(k * 13)
			draw(d, d.root * CFrame.new(0.3 * s * sin(k * 50) * (1 - k), 0, 0) * A(0, 0, 0.14 * sin(k * 12) * (1 - k)), shiver(d, sin(k * 60) * 0.4, 0.2), V(math.max(e, 0.02), math.max(e, 0.02), math.max(e, 0.02)))
		end)
		from = to
	end
	Fx.sound("grunt1", 1.3, 0.35)
end
function DIE.thaw(d: any, seen: () -> ()) -- melts from above into a puddle that dries up
	local s, c = d.s, light(d)
	Fx.sound("steam", 1, 0.5)
	local pool = box(d, Enum.PartType.Cylinder, V(0.2, 1, 1), d.root * CFrame.new(0, 0.16, 0) * A(0, 0, math.pi / 2), c)
	Fx.run(1.1, function(k)
		local m = Fx.smooth(k)
		draw(d, d.root * A(0.05 * sin(k * 14), 0, 0.09 * sin(k * 10)), shiver(d, 0.1 * sin(k * 20), -0.5 * m), V(1 + 0.28 * m, math.max(1 - m, 0.02), 1 + 0.28 * m))
		pool.Size = V(0.2, 13 * s * m + 1, 13 * s * m + 1)
		if math.random() < 0.25 then Fx.burst(d.root.Position + V((math.random() - 0.5) * 5, 7 * (1 - m), 2) * s, c, 2, 5, 1.2) end
		if k > 0.6 and not d.told then d.told = true; Fx.sound("splash", 1.6, 0.3); seen() end
	end)
	if not d.told then seen() end
	for _, p in d.parts do p.Transparency = 1 end
	Fx.run(0.7, function(k) local q = math.max(1 - Fx.smooth(k), 0.02); pool.Size = V(0.2, (13 * s + 1) * q, (13 * s + 1) * q) end)
end
M.DIE = DIE
-- takes the model out of the world and gets it ready for its end
function M.take(b: any): any
	local parts, items = b.parts, b.items
	b.parts = nil -- the world does not own them any more
	if not parts or not items then return nil end
	b.move, b.shift, b.aim = nil, nil, nil
	if b.fullOf == parts then for i, p in parts do p.Size = b.full[i] end end
	b.fullOf, b.full = nil, nil
	local root, limb = pose(b, 0, os.clock())
	put(b, items, root, limb, 1, function(i, cf) parts[i].CFrame = cf end)
	b.fight, b.hurt = nil, nil
	if b.mob then b.mob.tuck = 0 end
	local box = Instance.new("Model")
	local size = {}
	box.Parent = workspace.CurrentCamera -- first the box, then the pieces: a piece without a place in the world is gone for a frame
	for i, p in parts do size[i] = p.Size; p.Parent = box end
	local flash = Instance.new("Highlight")
	flash.FillColor, flash.FillTransparency, flash.OutlineTransparency, flash.DepthMode = WHITE, 1, 1, Enum.HighlightDepthMode.Occluded
	flash.Parent = box
	return { b = b, s = b.s, parts = parts, items = items, size = size, root = root, limb = limb, at = {}, flash = flash, box = box, c = b.cf.Position + V(0, 4.4 * b.s, 0) }
end
function M.burst(b: any, seen: () -> ())
	local d = M.take(b)
	if not d then return end
	task.spawn(function()
		local ok, err = pcall(DIE[b.foe.die] or DIE.burst, d, seen)
		if not ok then warn(err) end
		b.mob = nil
		d.box:Destroy()
	end)
end
-- crates and coins: a short squeeze and a jump before they fall to pieces
function M.pop(b: any, seen: () -> ())
	local parts = b.parts
	b.parts = nil
	if not parts then return end
	local from, size = {}, {}
	for i, p in parts do from[i], size[i] = b.cf:ToObjectSpace(p.CFrame), p.Size; p.Parent = workspace.CurrentCamera end
	task.spawn(function()
		Fx.run(0.2, function(k)
			local y = if k < 0.45 then 1 - 0.3 * Fx.smooth(k / 0.45) else 0.7 + 0.65 * Fx.smooth((k - 0.45) / 0.55)
			local x = 1 + (1 - y) * 0.6
			for i, p in parts do
				local o = from[i]
				local w = Vector3.new(x, y, x)
				p.CFrame = b.cf * CFrame.new(o.Position * w) * o.Rotation
				p.Size = size[i] * (if abs(o.UpVector.Y) > 0.9 then w else Vector3.one)
			end
		end)
		seen()
		for _, p in parts do p:Destroy() end
	end)
end
return M
