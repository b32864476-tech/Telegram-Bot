-- rays for Soil: besides the floors also the solid bodies that answer rays, the sand under the water and the exact models (bridges, docks ...)
local V = require("@lune/roblox").Vector3.new
return function(E, base, World, Mesh, Places)
	local EXACT = { Bridge = true, RopeBridge = true, Pen = true, Dock = true, Arch = true, Boat = true, Trampoline = true, Treadmill = true, Portal = true, Cave = true }
	return function(from, dir)
		local r = base(from, dir)
		local best, inst = if r then r.Position.Y else nil, r and r.Instance
		local lo = from.Y + dir.Y
		local function take(y, i) if y <= from.Y and y >= lo and (not best or y > best) then best, inst = y, i end end
		for _, q in World.solids do
			if not q.CanQuery or q.ClassName == "WedgePart" or math.abs(q.Position.X - from.X) > q.Size.X + q.Size.Z or math.abs(q.Position.Z - from.Z) > q.Size.X + q.Size.Z then continue end
			local o = q.CFrame:PointToObjectSpace(V(from.X, q.Position.Y, from.Z))
			if math.abs(o.X) <= q.Size.X / 2 and math.abs(o.Z) <= q.Size.Z / 2 then take(q.Position.Y + q.Size.Y / 2, q) end
		end
		for _, q in World.placed do
			if EXACT[q.name] and (q.cf.Position - from).Magnitude < 60 then
				local o = q.cf:PointToObjectSpace(from) / q.sc
				local c, t = Mesh.propColor(q.name, o, 0)
				if c then take(from.Y + (t - o.Y) * q.sc.Y, nil) end
			end
		end
		return if best then { Position = V(from.X, best, from.Z), Instance = inst } else nil
	end
end
