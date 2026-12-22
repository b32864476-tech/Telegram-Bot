-- Writes down everything that happens in the fake engine, frame by frame: new and removed objects, changed properties, moved parts, sounds, particles.
-- One scene = <name>.jsonl (a line per frame) + <name>.bin (moved parts: u32 id + 12 floats).
local fs, serde, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
return function(E: any, dir: string): any
	local raw = E.raw
	local R: any = { on = false, n = 0 }
	local ids, struct, props, emits, sounds = 0, {}, {}, {}, {}
	local known: { [any]: boolean } = {}
	local ghost: { [any]: boolean } = {}
	local tweens: { any } = {}
	local phys: { [any]: any } = {}
	local ROOT: { [any]: boolean } = {}
	local lines, blobs = {}, {}
	local SKIP: { [string]: boolean } = {}
	for _, k in { "CanCollide", "CanQuery", "CanTouch", "Massless", "TopSurface", "BottomSurface", "CustomPhysicalProperties", "Anchored", "AutoButtonColor", "BorderSizePixel", "FontFace", "Font", "ImageContent", "TextureContent", "LineJoinMode", "SortOrder", "ScaleType", "ScrollBarImageColor3", "ScrollBarThickness", "ScrollingDirection", "CanvasSize", "AutomaticCanvasSize", "AssemblyLinearVelocity", "AssemblyAngularVelocity", "Transform", "ResetOnSpawn", "IgnoreGuiInset", "TileSize", "Image", "ImageRectOffset", "ImageRectSize", "Ambient", "LightDirection", "LightColor", "Value", "Text2" } do SKIP[k] = true end
	SKIP.Ambient = nil
	local function id(o: any): number
		local r = raw[o]
		if not r.id then ids += 1; r.id = ids end
		return r.id
	end
	local function val(v: any): any
		local t = E.typeof(v)
		if t == "number" or t == "string" or t == "boolean" then return v end
		if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
		if t == "UDim" then return { v.Scale, v.Offset } end
		if t == "Vector2" then return { v.X, v.Y } end
		if t == "Vector3" then return { v.X, v.Y, v.Z } end
		if t == "Color3" then return { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) } end
		if t == "ColorSequence" then local r = {}; for i, k in v.Keypoints do r[i] = { k.Time, k.Value.R, k.Value.G, k.Value.B } end return r end
		if t == "NumberSequence" then local r = {}; for i, k in v.Keypoints do r[i] = { k.Time, k.Value } end return r end
		if t == "NumberRange" then return { v.Min, v.Max } end
		if t == "EnumItem" then return v.Name end
		if t == "CFrame" then return { v:GetComponents() } end
		if t == "Instance" then return { i = id(v) } end
		return nil
	end
	local function tracked(o: any): boolean
		while o do if ROOT[o] then return true end; o = raw[o].parent end
		return false
	end
	local ops = {}
	local function add(o: any)
		local r = raw[o]
		if known[o] then
			if r.sent ~= r.parent then r.sent = r.parent; table.insert(ops, { "a", id(o), id(r.parent) }) end
			return
		end
		if (r.class == "Part" or r.class == "WedgePart") and r.p.Transparency == 1 and #r.kids == 0 then ghost[o] = true return end
		if r.class == "ModuleScript" or r.class == "Motor6D" then return end
		ghost[o] = nil
		known[o] = true
		r.sent = r.parent
		if r.parent and not ROOT[r.parent] and not known[r.parent] then add(r.parent) end
		local q: any = {}
		for k, v in r.p do if not SKIP[k] and k ~= "Name" then q[k] = val(v) end end
		if next(r.attr) then q.Attr = {}; for k, v in r.attr do q.Attr[k] = val(v) end end
		if r.m then q.Mesh = r.m end
		
		table.insert(ops, { "n", id(o), r.class, r.p.Name, id(r.parent), q })
		for _, c in r.kids do add(c) end
	end
	function R.struct(o) table.insert(struct, o) end
	function R.prop(o, k)
		if k == "AssemblyLinearVelocity" and raw[o].class == "Part" and not raw[o].p.Anchored and raw[o].p.Name ~= "HumanoidRootPart" then phys[o] = true return end
		if SKIP[k] then return end
		local p = props[o]
		if not p then p = {}; props[o] = p end
		p[k] = true
	end
	function R.emit(o, n)
		local r, a = raw[o], raw[o].parent
		if not a then return end
		local q: any = { n = n, pic = r.p.Name, id = id(o) }
		for k, v in r.p do if not SKIP[k] and k ~= "Name" and k ~= "Enabled" then q[k] = val(v) end end
		local base = raw[a]
		q.cf = { (if base.c.supers.BasePart then base.p.CFrame else E.world(a)):GetComponents() }
		if base.c.supers.BasePart then q.box = val(base.p.Size) end
		table.insert(emits, q)
	end
	function R.sound(o) local r = raw[o].p; if r.Looped then r.loop = true elseif true then table.insert(sounds, { R.name1 or r.Name, r.PlaybackSpeed, r.Volume }) end end
	-- tweens really move here
	local pi = math.pi
	local OUT: { [string]: (number) -> number } = {
		Linear = function(k) return k end, Quart = function(k) return 1 - (1 - k) ^ 4 end, Quad = function(k) return 1 - (1 - k) ^ 2 end, Quint = function(k) return 1 - (1 - k) ^ 5 end, Sine = function(k) return math.sin(k * pi / 2) end,
		Back = function(k) return 1 + 2.70158 * (k - 1) ^ 3 + 1.70158 * (k - 1) ^ 2 end,
		Elastic = function(k) return if k <= 0 then 0 elseif k >= 1 then 1 else 2 ^ (-10 * k) * math.sin((k * 10 - 0.75) * 2 * pi / 3) + 1 end,
		Bounce = function(k) local n, d = 7.5625, 2.75; if k < 1 / d then return n * k * k elseif k < 2 / d then k -= 1.5 / d return n * k * k + 0.75 elseif k < 2.5 / d then k -= 2.25 / d return n * k * k + 0.9375 else k -= 2.625 / d return n * k * k + 0.984375 end end,
	}
	function R.tween(t, x)
		local from = {}
		for k in x.props do from[k] = x.o[k] end
		for _, w in tweens do if w.o == x.o then for k in x.props do w.props[k] = nil end end end
		table.insert(tweens, { o = x.o, from = from, props = table.clone(x.props), a = E.now, t = math.max(x.t, 1e-3), f = OUT[x.style] or error("easing " .. x.style), back = x.dir == "In", tween = t })
	end
	function R.step(dt: number)
		for i = #tweens, 1, -1 do
			local w = tweens[i]
			if raw[w.o].dead then table.remove(tweens, i) continue end
			local k = math.clamp((E.now - w.a) / w.t, 0, 1)
			local e = if w.back then 1 - w.f(1 - k) else w.f(k)
			for n, to in w.props do
				local a = w.from[n]
				w.o[n] = if k >= 1 then to elseif type(to) == "number" then a + (to - a) * e elseif E.typeof(to) == "Color3" then a:Lerp(to, math.clamp(e, 0, 1)) else a:Lerp(to, e)
			end
			if k >= 1 then table.remove(tweens, i); E.fire(E.sig(w.tween, "Completed")) end
		end
		for o in phys do -- flying chips
			local r = raw[o]
			if r.dead then phys[o] = nil continue end
			if not r.parent then continue end
			local v = r.p.AssemblyLinearVelocity - roblox.Vector3.new(0, 196.2 * dt, 0)
			r.p.AssemblyLinearVelocity = v
			local a = r.p.AssemblyAngularVelocity * dt
			r.p.CFrame = (r.p.CFrame.Rotation * roblox.CFrame.Angles(a.X, a.Y, a.Z)) + (r.p.CFrame.Position + v * dt)
			R.prop(o, "CFrame")
		end
	end
	function R.tag(model: any, key: string) for i, it in model.items do local r = raw[it.part]; if not r.p.Mesh then r.p.Mesh = key .. "/" .. (i - 1) end end end
	function R.start(name: string)
		R.name, R.on, R.n, lines, blobs = name, true, 0, {}, {}
		table.clear(known); table.clear(ghost); table.clear(struct); table.clear(props); table.clear(emits); table.clear(sounds)
		for _, k in { "Workspace", "Lighting" } do ROOT[E.S(k)] = true end
		ROOT[E.me.PlayerGui] = true
		for o in ROOT do for _, c in raw[o].kids do table.insert(struct, c) end; props[o] = nil end
		local light = {}
		for _, k in { "Ambient", "OutdoorAmbient", "ColorShift_Top", "Brightness", "ClockTime" } do if raw[E.S("Lighting")].p[k] ~= nil then light[k] = true end end
		if next(light) then props[E.S("Lighting")] = light end
	end
	-- extra: anything else for the painter (camera, cursor, titles)
	function R.frame(extra: any)
		if not R.on then table.clear(struct); table.clear(props); table.clear(emits); table.clear(sounds) return end
		ops = {}
		for _, o in struct do
			if tracked(o) then add(o) elseif known[o] then known[o] = nil; table.insert(ops, { "d", id(o) }) end
		end
		local list, moves = {}, {}
		for o, ks in props do
			local r = raw[o]
			if ghost[o] and tracked(o) and ks.Transparency and r.p.Transparency < 1 then add(o) continue end
			if not known[o] and not (r.class == "Lighting") then continue end
			local q, any = {}, false
			for k in ks do
				if k == "CFrame" and r.class ~= "Camera" then table.insert(moves, o) continue end
				if k == "CFrame" or k == "FieldOfView" and r.class == "Camera" then continue end
				if k == "Attr" then q.Attr = {}; for n, v in r.attr do q.Attr[n] = val(v) end else q[k] = val(r.p[k]) end
				if q[k] == nil then q[k] = false end
				any = true
			end
			if any then table.insert(list, { if r.class == "Lighting" then 0 else id(o), q }) end
		end
		local b = buffer.create(#moves * 52)
		for i, o in moves do
			local at = (i - 1) * 52
			buffer.writeu32(b, at, id(o))
			for k, v in { raw[o].p.CFrame:GetComponents() } do buffer.writef32(b, at + k * 4, v) end
		end
		extra.o, extra.p, extra.m, extra.e, extra.s = ops, list, #moves, emits, sounds
		table.insert(lines, serde.encode("json", extra))
		table.insert(blobs, buffer.tostring(b))
		R.n += 1
		struct, props, emits, sounds = {}, {}, {}, {}
	end
	function R.stop()
		if not R.on then return end
		fs.writeFile(dir .. "/" .. R.name .. ".jsonl", table.concat(lines, "\n"))
		fs.writeFile(dir .. "/" .. R.name .. ".bin", table.concat(blobs))
		print(string.format("scene %-10s %5d frames %6.1f s, %.1f MB + %.1f MB", R.name, R.n, R.n / 30, #table.concat(lines, "\n") / 1e6, #table.concat(blobs) / 1e6))
		R.on = false
	end
	return R
end
