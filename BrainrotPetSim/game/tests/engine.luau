-- A small fake of the Roblox engine with virtual time. Classes, properties, types and enums come from the official API dump (tests/api.json):
-- a wrong property, wrong value type or unknown method raises an error exactly like in the real engine.
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local M = { errors = {}, warns = {}, now = 0, frames = 0, sounds = 0, meshes = 0 }
local API = serde.decode("json", fs.readFile("tests/api.json"))
local rtype = typeof
-- ---------- enums ----------
local EnumItem, enums = {}, {}
EnumItem.__index, EnumItem.__tostring = EnumItem, function(s) return "Enum." .. s.EnumType .. "." .. s.Name end
local Enum = setmetatable({}, { __index = function(_, k)
	local e = API.e[k] or error("Enum." .. k .. " does not exist", 2)
	local t = enums[k]
	if not t then
		local items = {}
		for n, v in e do items[n] = setmetatable({ Name = n, Value = v, EnumType = k }, EnumItem) end
		t = setmetatable(items, { __index = function(_, n) error(n .. " is not a valid member of Enum." .. k, 2) end })
		enums[k] = t
	end
	return t
end })
M.Enum = Enum
-- ---------- threads ----------
local queue: { { any } } = {}
local function report(th: thread, e: any)
	local s = tostring(e) .. "\n" .. debug.traceback(th)
	M.errors[s] = (M.errors[s] or 0) + 1
end
local function resume(th: thread, ...: any)
	if coroutine.status(th) ~= "suspended" then return end
	local ok, e = coroutine.resume(th, ...)
	if not ok then report(th, e) end
end
local function at(t: number, th: thread, ...: any) table.insert(queue, { t, #queue, th, table.pack(...) }) end
local function mk(f: any): thread return if type(f) == "thread" then f else coroutine.create(f) end
local task = {}
function task.spawn(f, ...) local th = mk(f); resume(th, ...); return th end
function task.defer(f, ...) local th = mk(f); at(M.now, th, ...); return th end
function task.delay(t, f, ...) local th = mk(f); at(M.now + t, th, ...); return th end
function task.wait(t) local a = M.now; at(M.now + math.max(t or 0, 1e-3), coroutine.running()); coroutine.yield(); return M.now - a end
function task.cancel(th) for i = #queue, 1, -1 do if queue[i][3] == th then table.remove(queue, i) end end end
M.task = task
-- ---------- signals ----------
local Signal = {}
Signal.__index = Signal
local function signal() return setmetatable({ list = {}, waiting = {} }, Signal) end
function Signal:Connect(f) assert(type(f) == "function", "Connect needs a function"); local c = { f = f, Connected = true }; c.Disconnect = function() c.Connected = false; local i = table.find(self.list, c); if i then table.remove(self.list, i) end end; table.insert(self.list, c); return c end
function Signal:Once(f) local c; c = self:Connect(function(...) c:Disconnect(); f(...) end); return c end
function Signal:Wait() table.insert(self.waiting, coroutine.running()); return coroutine.yield() end
local function fire(s, ...)
	local w = s.waiting
	s.waiting = {}
	for _, th in w do resume(th, ...) end
	for _, c in table.clone(s.list) do if c.Connected then task.spawn(c.f, ...) end end
end
M.fire = fire
-- ---------- instances ----------
local info: { [string]: any } = {}
local function class(name: string): any
	if info[name] then return info[name] end
	local c = API.c[name] or error("Unable to create an Instance of type " .. name, 3)
	local m = { members = {}, supers = { [name] = true }, creatable = c[3] == 0 }
	if c[1] ~= "<<<ROOT>>>" and API.c[c[1]] then
		local up = class(c[1])
		for k, v in up.members do m.members[k] = v end
		for k in up.supers do m.supers[k] = true end
	end
	for k, v in c[2] do m.members[k] = v end
	info[name] = m
	return m
end
local I = {}
local raw: { [any]: any } = setmetatable({}, { __mode = "k" })
local Methods: { [string]: any } = {}
M.Methods = Methods
local DEF: { [string]: any } = { bool = false, string = "", int = 0, int64 = 0, float = 0, double = 0, Vector3 = roblox.Vector3.zero, Vector2 = roblox.Vector2.zero, CFrame = roblox.CFrame.identity, Color3 = roblox.Color3.new(1, 1, 1), UDim2 = roblox.UDim2.new(), UDim = roblox.UDim.new(), ColorSequence = roblox.ColorSequence.new(roblox.Color3.new(1, 1, 1)), NumberSequence = roblox.NumberSequence.new(0), NumberRange = roblox.NumberRange.new(0) }
local START: { [string]: any } = { CanCollide = true, CanQuery = true, CanTouch = true, CastShadow = true, Visible = true, Enabled = true, FieldOfView = 70, Archivable = true, Volume = 0.5, PlaybackSpeed = 1, WalkSpeed = 16, Health = 100, MaxHealth = 100, Size = nil }
local function isInst(v: any): boolean return raw[v] ~= nil end
local function kindOf(v: any): string
	if isInst(v) then return "Instance" end
	local mt = getmetatable(v)
	if mt == EnumItem then return "EnumItem" end
	if mt == Signal then return "RBXScriptSignal" end
	if type(v) == "table" and rawget(v, "__type") then return v.__type end
	return rtype(v)
end
M.typeof = kindOf
local function new(name: string, force: boolean?): any
	local c = class(name)
	if not c.creatable and not force then error("Unable to create an Instance of type " .. name, 2) end
	local o = setmetatable({}, I)
	raw[o] = { class = name, c = c, p = { Name = name }, kids = {}, sig = {}, attr = {} }
	return o
end
M.new, M.raw = new, raw
local function sig(o: any, k: string): any
	local r = raw[o]
	r.sig[k] = r.sig[k] or signal()
	return r.sig[k]
end
M.sig = sig
I.__tostring = function(o) return raw[o].p.Name end
local function child(o: any, k: string): any
	for _, c in raw[o].kids do if raw[c].p.Name == k then return c end end
	return nil
end
function M.world(o: any): any -- where an attachment is
	local r = raw[o]
	local q = r.parent and raw[r.parent]
	local own = r.p.CFrame or roblox.CFrame.new(r.p.Position or DEF.Vector3)
	return (if q and q.c.supers.BasePart then q.p.CFrame or DEF.CFrame else DEF.CFrame) * own
end
local COMPUTED: { [string]: (any, any) -> any } = {
	Position = function(o, r) if r.c.supers.BasePart then return (r.p.CFrame or DEF.CFrame).Position end return r.p.Position end,
	WorldPosition = function(o, r) return M.world(o).Position end,
	WorldCFrame = function(o, r) return M.world(o) end,
	ClassName = function(_, r) return r.class end,
	AbsoluteCanvasSize = function(o) return roblox.Vector2.new(828, o.CanvasSize.Y.Offset) end,
	AbsoluteWindowSize = function() return roblox.Vector2.new(828, 400) end,
	TextBounds = function() return roblox.Vector2.new(100, 50) end, -- the painter spreads colours over the word itself
	AbsoluteSize = function() return roblox.Vector2.new(100, 50) end,
	ViewportSize = function() return M.viewport or roblox.Vector2.new(1280, 720) end,
	Terrain = function(o) return child(o, "Terrain") end,
	Parent = function(_, r) return r.parent end,
}
I.__index = function(o, k)
	local r = raw[o]
	if COMPUTED[k] then local v = COMPUTED[k](o, r); if v ~= nil or k == "Parent" then return v end end
	local m = r.c.members[k]
	if m then
		if m[1] == "F" then return Methods[r.class .. "." .. k] or Methods[k] or error("[mock] method " .. r.class .. ":" .. k .. " is not faked", 2) end
		if m[1] == "E" then return sig(o, k) end
		if m[1] == "C" then return r.p[k] end
		local v = r.p[k]
		if v ~= nil then return v end
		if START[k] ~= nil then return START[k] end
		local cat, t = string.match(m[2], "^(.):(.*)$")
		if cat == "E" then for _, e in Enum[t] :: any do return e end end
		if k == "Size" and r.c.supers.BasePart then return roblox.Vector3.new(4, 1, 2) end
		return DEF[t]
	end
	local c = child(o, k)
	if c then return c end
	error(k .. " is not a valid member of " .. r.class .. ' "' .. r.p.Name .. '"', 2)
end
local NUM = { int = true, int64 = true, float = true, double = true }
local OK: { [string]: { string } } = { BrickColor = { "BrickColor" }, Content = { "Content" }, ContentId = { "string" }, Font = { "Font" }, Rect = { "Rect" } }
local function check(r: any, k: string, m: any, v: any)
	local cat, t = string.match(m[2], "^(.):(.*)$")
	local got, good = kindOf(v), nil
	if cat == "P" then good = if NUM[t] then got == "number" else got == (if t == "bool" then "boolean" else t)
	elseif cat == "E" then good = got == "EnumItem" and v.EnumType == t
	elseif cat == "C" then good = v == nil or (got == "Instance" and raw[v].c.supers[t] == true)
	else good = got == t or (OK[t] ~= nil and table.find(OK[t], got) ~= nil) or t == "Content" and got == "Content" end
	if not good then error("invalid value for " .. r.class .. "." .. k .. ": " .. t .. " expected, got " .. got .. " " .. tostring(v), 3) end
	if got == "number" and v ~= v then error("NaN in " .. r.class .. "." .. k, 3) end
	if got == "CFrame" or got == "Vector3" then local p = if got == "CFrame" then v.Position else v; if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then error("NaN in " .. r.class .. "." .. k, 3) end end
end
local function setParent(o: any, to: any)
	local r = raw[o]
	if r.dead and to ~= nil then error("The Parent property of " .. r.p.Name .. " is locked (destroyed)", 3) end
	if r.parent then local l = raw[r.parent].kids; local i = table.find(l, o); if i then table.remove(l, i) end end
	r.parent = to
	if to then
		table.insert(raw[to].kids, o)
		local w = raw[to].await
		if w and w[r.p.Name] then for _, th in w[r.p.Name] do at(M.now, th, o) end; w[r.p.Name] = nil end
		fire(sig(to, "ChildAdded"), o)
	end
	if M.rec then M.rec.struct(o) end
end
I.__newindex = function(o, k, v)
	local r = raw[o]
	local m = r.c.members[k]
	if k == "OnServerInvoke" or k == "OnClientInvoke" or k == "ProcessReceipt" then r.p[k] = v return end
	if not m or m[1] ~= "P" then error(k .. " is not a valid member of " .. r.class .. ' "' .. r.p.Name .. '"', 2) end
	if m[3] == 1 and not (k == "WorldPosition" or k == "WorldCFrame") then error("cannot write read-only " .. r.class .. "." .. k, 2) end
	if k == "Parent" then if v ~= nil and not isInst(v) then error("bad Parent " .. tostring(v), 2) end setParent(o, v) return end
	check(r, k, m, v)
	if k == "WorldPosition" or k == "WorldCFrame" then -- an attachment keeps its place relative to the part
		local q = r.parent and raw[r.parent]
		local base = if q and q.c.supers.BasePart then q.p.CFrame or DEF.CFrame else DEF.CFrame
		if k == "WorldPosition" then k, v = "Position", (base:Inverse() * roblox.CFrame.new(v)).Position else k, v = "CFrame", base:Inverse() * v end
	end
	if k == "Position" and r.c.supers.BasePart then local c = r.p.CFrame or DEF.CFrame; r.p.CFrame = c.Rotation + v if M.rec then M.rec.prop(o, "CFrame") end return end
	r.p[k] = v
	if M.rec then M.rec.prop(o, k) end
	local s = r.sig["*" .. k]
	if s then fire(s) end
end
-- common methods
function Methods.Destroy(o) local r = raw[o]; if r.dead then return end; setParent(o, nil); r.dead = true; for _, c in table.clone(r.kids) do Methods.Destroy(c) end end
function Methods.ClearAllChildren(o) for _, c in table.clone(raw[o].kids) do Methods.Destroy(c) end end
function Methods.GetChildren(o) return table.clone(raw[o].kids) end
function Methods.GetDescendants(o) local out = {}; local function go(x) for _, c in raw[x].kids do table.insert(out, c); go(c) end end; go(o); return out end
function Methods.IsDescendantOf(o, a) local p = raw[o].parent; while p do if p == a then return true end p = raw[p] and raw[p].parent end return false end
function Methods.FindFirstChild(o, k, deep)
	assert(type(k) == "string")
	local c = child(o, k)
	if c or not deep then return c end
	for _, x in raw[o].kids do c = Methods.FindFirstChild(x, k, true); if c then return c end end
	return nil
end
function Methods.FindFirstChildOfClass(o, k) assert(API.c[k], k); for _, c in raw[o].kids do if raw[c].class == k then return c end end return nil end
function Methods.FindFirstAncestorWhichIsA(o, k) assert(API.c[k], k); local p = raw[o].parent; while p do if p:IsA(k) then return p end p = raw[p] and raw[p].parent end return nil end
function Methods.WaitForChild(o, k, t)
	local c = child(o, k)
	if c then return c end
	local th = coroutine.running()
	local r = raw[o]
	r.await = r.await or {}
	r.await[k] = r.await[k] or {}
	table.insert(r.await[k], th)
	if t then task.delay(t, function() local l = r.await[k]; local i = l and table.find(l, th); if i then table.remove(l, i); resume(th, nil) end end)
	else task.delay(8, function() if r.await[k] and table.find(r.await[k], th) then M.errors["Infinite yield possible on " .. r.p.Name .. ":WaitForChild(" .. k .. ")"] = 1 end end) end
	return coroutine.yield()
end
function Methods.IsA(o, k) assert(API.c[k], "no class " .. k); return raw[o].c.supers[k] == true end
function Methods.GetFullName(o) local s = raw[o].p.Name; local p = raw[o].parent; while p do s = raw[p].p.Name .. "." .. s; p = raw[p].parent end return s end
function Methods.Clone(o) local r = raw[o]; local n = new(r.class, true); for k, v in r.p do raw[n].p[k] = v end; for _, c in r.kids do Methods.Clone(c).Parent = n end return n end
function Methods.SetAttribute(o, k, v) raw[o].attr[k] = v; if M.rec then M.rec.prop(o, "Attr") end end
function Methods.GetAttribute(o, k) return raw[o].attr[k] end
function Methods.GetPropertyChangedSignal(o, k) assert(raw[o].c.members[k], k); return sig(o, "*" .. k) end
function Methods.GetPivot(o) local r = raw[o]; if r.c.supers.BasePart then return o.CFrame end; local h = child(o, "HumanoidRootPart"); return if h then h.CFrame else DEF.CFrame end
function Methods.PivotTo(o, cf) local h = child(o, "HumanoidRootPart"); local d = cf * h.CFrame:Inverse(); for _, p in raw[o].kids do if raw[p].c.supers.BasePart then p.CFrame = d * p.CFrame end end end
Methods["Sound.Play"] = function(o) M.sounds += 1; if M.rec then M.rec.sound(o) end task.delay(1.5, function() if not raw[o].dead then fire(sig(o, "Ended"), "") end end) end
function Methods.Emit(o, n) assert(type(n) == "number"); if M.rec then M.rec.emit(o, n) end end
M.root = new("DataModel", true)
raw[M.root].p.Name = "Game"
raw[M.root].p.JobId = "job1"
local services: { [string]: any } = {}
function Methods.GetService(_, k)
	if not services[k] then
		assert(API.c[k], "no service " .. k)
		services[k] = new(k, true)
		services[k].Parent = M.root
	end
	return services[k]
end
local function S(k: string): any return Methods.GetService(nil, k) end
M.S = S
M.workspace = S("Workspace")
local terrain = new("Terrain", true); terrain.Parent = M.workspace
local cam = new("Camera"); cam.Parent = M.workspace; raw[M.workspace].p.CurrentCamera = cam
function Methods.BindToClose(_, f) M.close = f end
-- services
function Methods.Create(_, o, inf, props)
	assert(isInst(o), "tween target")
	assert(kindOf(inf) == "TweenInfo", "TweenInfo")
	local r = raw[o]
	for k, v in props do local m = r.c.members[k] or error("TweenService:Create no property named '" .. k .. "' for object '" .. r.p.Name .. "'", 2); check(r, k, m, v) end
	local t = new("Tween", true)
	raw[t].run = { o = o, props = props, t = inf.Time, style = inf.Style, dir = inf.Dir }
	return t
end
Methods["Tween.Play"] = function(t) local x = raw[t].run; if M.rec then M.rec.tween(t, x) return end task.delay(x.t, function() if not raw[x.o].dead then for k, v in x.props do x.o[k] = v end end fire(sig(t, "Completed")) end) end
function Methods.AddItem(_, o, t) assert(isInst(o)); task.delay(t or 10, function() Methods.Destroy(o) end) end
function Methods.JSONDecode(_, s) return serde.decode("json", s) end
local gid = 0
function Methods.GenerateGUID() gid += 1; return string.format("%08x-aaaa-bbbb-cccc-000000000000", gid) end
M.sun = roblox.Vector3.new(1.2, 2.2, -1.3).Unit
function Methods.GetGuiInset() return roblox.Vector2.new(0, 58), roblox.Vector2.new(0, 0) end
function Methods.GetSunDirection() return M.sun end
function Methods.IsStudio() return M.studio == true end
function Methods.BindToRenderStep(_, n, p, f) assert(type(p) == "number"); M.bound = M.bound or {}; table.insert(M.bound, f) end
function Methods.SetCoreGuiEnabled(_, t, b) assert(kindOf(t) == "EnumItem" and type(b) == "boolean") end
function Methods.GetMouseLocation() return M.mouse or roblox.Vector2.new(640, 360) end
function Methods.ViewportPointToRay(c, x, y) return { Origin = c.CFrame.Position, Direction = M.aim or c.CFrame.LookVector } end
function Methods.BulkMoveTo(_, parts, frames, mode)
	assert(#parts == #frames, "BulkMoveTo sizes " .. #parts .. " " .. #frames); assert(kindOf(mode) == "EnumItem")
	M.moved = #parts
	for i, p in parts do if not isInst(p) then error("BulkMoveTo part") end local c = frames[i]; if c.X ~= c.X then error("BulkMoveTo NaN") end raw[p].p.CFrame = c; if M.rec then M.rec.prop(p, "CFrame") end end
end
function Methods.Raycast(_, from, dir, params) return M.ray and M.ray(from, dir) or nil end
-- meshes
function Methods.CreateEditableMesh() M.meshes += 1; return new("EditableMesh", true) end
function Methods.CreateEditableImage(_, o) assert(kindOf(o.Size) == "Vector2"); return new("EditableImage", true) end
function Methods.BatchAdd(em, a, list, alpha) if a.Name == "Vertex" then local lo, hi = list[1], list[1]; for _, v in list do lo, hi = lo:Min(v), hi:Max(v) end; raw[em].size = hi - lo end assert(kindOf(a) == "EnumItem" and a.EnumType == "MeshAttribute"); assert(#list > 0, "empty batch"); local out = table.create(#list); for i = 1, #list do out[i] = i end return out end
function Methods.AddColor(_, c, a) assert(kindOf(c) == "Color3" and type(a) == "number"); return 1 end
function Methods.BatchSetFaceAttributes(_, f, ids) assert(#f == #ids, "faces " .. #f .. " ids " .. #ids); for _, t in ids do assert(t[1] and t[2] and t[3], "missing id") end end
function Methods.WritePixelsBuffer(_, at, size, b) assert(buffer.len(b) >= size.X * size.Y * 4, "pixels do not fill the picture"); end
function Methods.CreateDataModelContentAsync(_, c) assert(kindOf(c) == "Content"); return Enum.CreateContentResult.Success, c end
function Methods.CreateMeshPartAsync(_, c, o) assert(kindOf(c) == "Content"); for k, v in o do assert(k == "CollisionFidelity" or k == "RenderFidelity" or k == "FluidFidelity"); assert(kindOf(v) == "EnumItem" and v.EnumType == k) end local p = new("MeshPart", true); raw[p].p.Size = raw[c.Object].size; return p end
-- data stores
M.stores = {}
local function store(kind) return function(_, n) local s = new(kind, true); M.stores[n] = M.stores[n] or {}; raw[s].name = n; return s end end
Methods.GetDataStore, Methods.GetOrderedDataStore = store("DataStore"), store("OrderedDataStore")
-- where the joints of an R6 body sit
local JOINTS = {
	RootJoint = roblox.CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), Neck = roblox.CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
	["Right Shoulder"] = roblox.CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), ["Left Shoulder"] = roblox.CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
	["Right Hip"] = roblox.CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), ["Left Hip"] = roblox.CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
}
local function clean(v: any, path: string): any
	local t = kindOf(v)
	if t == "table" then
		if getmetatable(v) then error("cannot save a metatable at " .. path) end
		local out, n, s = {}, 0, 0
		for k, x in v do if type(k) == "number" then n += 1 else s += 1 end; out[k] = clean(x, path .. "." .. tostring(k)) end
		if n > 0 and s > 0 then error("mixed table keys at " .. path) end
		if n > 0 and n ~= #v then error("array with holes at " .. path) end
		return out
	end
	if t == "number" or t == "string" or t == "boolean" or t == "nil" then return v end
	if path:sub(1, 3) == "net" and (t == "Instance" or t == "Vector3" or t == "CFrame" or t == "Color3") then return v end
	error("cannot store or send " .. t .. " at " .. path)
end
M.clean = clean
function Methods.UpdateAsync(s, k, f) task.wait(0.1); if M.storeDown then error("store is down") end; local t = M.stores[raw[s].name]; local v = f(clean(t[k], "store")); if v ~= nil then t[k] = clean(v, "store") end return v end
function Methods.SetAsync(s, k, v) task.wait(0.1); assert(v == math.floor(v) and math.abs(v) < 9.2e18, "ordered store needs an integer"); M.stores[raw[s].name][k] = v end
function Methods.GetSortedAsync(s, asc, n) task.wait(0.1); local l = {}; for k, v in M.stores[raw[s].name] do table.insert(l, { key = k, value = v }) end; table.sort(l, function(a, b) return a.value > b.value end); local p = new("DataStorePages", true); raw[p].l = l; return p end
function Methods.GetCurrentPage(p) return raw[p].l end
function Methods.UserOwnsGamePassAsync() return false end
function Methods.PromptGamePassPurchase() end
function Methods.PromptProductPurchase() end
-- players
local players: { any } = {}
function Methods.GetPlayers() return table.clone(players) end
function Methods.GetPlayerByUserId(_, id) for _, p in players do if p.UserId == id then return p end end return nil end
function Methods.GetNameFromUserIdAsync(_, id) return "Player" .. id end
function Methods.GetHumanoidDescriptionFromUserIdAsync() return new("HumanoidDescription") end
function Methods.Kick(p, m) M.errors["kick: " .. tostring(m)] = 1 end
function Methods.CreateHumanoidModelFromDescriptionAsync(_, d, rig)
	assert(raw[d].class == "HumanoidDescription"); assert(rig == Enum.HumanoidRigType.R6)
	local m = new("Model")
	local V = roblox.Vector3.new
	for n, q in { HumanoidRootPart = { V(2, 2, 1), V(0, 0, 0) }, Torso = { V(2, 2, 1), V(0, 0, 0) }, Head = { V(2, 1, 1), V(0, 1.5, 0) }, ["Left Arm"] = { V(1, 2, 1), V(-1.5, 0, 0) }, ["Right Arm"] = { V(1, 2, 1), V(1.5, 0, 0) }, ["Left Leg"] = { V(1, 2, 1), V(-0.5, -2, 0) }, ["Right Leg"] = { V(1, 2, 1), V(0.5, -2, 0) } } do
		local p = new("Part"); p.Name, p.Size, p.CFrame, p.Parent = n, q[1], roblox.CFrame.new(q[2]), m
	end
	local t = child(m, "Torso")
	for _, n in { "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Neck" } do local j = new("Motor6D"); j.Name, j.C0, j.Parent = n, JOINTS[n], t end
	local j = new("Motor6D"); j.Name, j.C0, j.Parent = "RootJoint", JOINTS.RootJoint, child(m, "HumanoidRootPart")
	local h = new("Humanoid"); raw[h].p.FloorMaterial = Enum.Material.Grass; h.Parent = m
	return m
end
Methods["Terrain.Clear"] = function() end
Methods["Trail.Clear"] = function() end
function Methods.FillBlock(_, cf, size, mat) assert(kindOf(cf) == "CFrame" and kindOf(size) == "Vector3" and mat.EnumType == "Material") end
function Methods.ChangeState(_, s) assert(s.EnumType == "HumanoidStateType") end
function Methods.WorldToViewportPoint(c, p) local q = c.CFrame:Inverse() * p; return roblox.Vector3.new(640 + q.X * 10, 360 - q.Y * 10, -q.Z), q.Z < 0 end
Methods.WorldToScreenPoint = Methods.WorldToViewportPoint
Methods["Sound.Pause"] = function(o) M.music[o] = nil end
Methods["Sound.Resume"] = function(o) M.music[o] = true end
M.music = {} :: any -- looped tracks that play now
function Methods.PreloadAsync(_, l) assert(type(l) == "table") end
-- animations: the tracks only remember what is played; joints swing like in the default walk
function Methods.LoadAnimation(a, x) local t = new("AnimationTrack", true); raw[t].p.IsPlaying = false; raw[t].p.Speed = 1; raw[t].id = raw[x].p.AnimationId; raw[t].anim = a; return t end
function Methods.Play(o) if raw[o].class ~= "AnimationTrack" then return end raw[o].p.IsPlaying = true; M.tracks[o] = true end
function Methods.Stop(o) if raw[o].class ~= "AnimationTrack" then return end raw[o].p.IsPlaying = false; M.tracks[o] = nil end
function Methods.AdjustSpeed(o, v) raw[o].p.Speed = v end
M.tracks = {} :: any
function Methods.GetState(h) return if h.FloorMaterial == Enum.Material.Air then Enum.HumanoidStateType.Freefall else Enum.HumanoidStateType.Running end
function Methods.FindFirstAncestor(o, n) local a = raw[o].parent; while a do if raw[a].p.Name == n or a.Name == n then return a end a = raw[a].parent end return nil end
function Methods.GetScale(o) return raw[o].scale or 1 end
function Methods.ScaleTo(o, k)
	local q = k / (raw[o].scale or 1); raw[o].scale = k
	local c = Methods.GetPivot(o)
	for _, p in raw[o].kids do if raw[p].c.supers.BasePart then local r = c:Inverse() * p.CFrame; p.Size *= q; p.CFrame = c * (roblox.CFrame.new(r.Position * q) * r.Rotation) end end
end
function M.join(id: number, name: string): any
	local p = new("Player", true)
	raw[p].p.UserId, raw[p].p.Name, raw[p].p.DisplayName = id, name, name
	p.Parent = S("Players")
	new("PlayerGui", true).Parent = p
	table.insert(players, p)
	local r = raw[p]
	return p
end
function M.quit(p: any) table.remove(players, table.find(players, p)); fire(sig(S("Players"), "PlayerRemoving"), p); Methods.Destroy(p) end
local set = I.__newindex
I.__newindex = function(o, k, v) set(o, k, v); if k == "Character" and v then fire(sig(o, "CharacterAdded"), v) end end
-- network
function Methods.InvokeServer(r, ...) local n = select("#", ...); local a = {}; for i = 1, n do a[i] = clean((select(i, ...)), "net") end; task.wait(0.06); local out = table.pack(raw[r].p.OnServerInvoke(M.me, table.unpack(a, 1, n))); task.wait(0.06); for i = 1, out.n do out[i] = clean(out[i], "net") end return table.unpack(out, 1, out.n) end
function Methods.FireClient(r, p, ...) local n = select("#", ...); local a = {}; for i = 1, n do a[i] = clean((select(i, ...)), "net") end; if p == M.me then task.delay(0.06, function() fire(sig(r, "OnClientEvent"), table.unpack(a, 1, n)) end) end end
function Methods.FireAllClients(r, ...) for _, p in players do Methods.FireClient(r, p, ...) end end
function Methods.FireServer(r, ...) local a, n = { ... }, select("#", ...); task.delay(0.06, function() fire(sig(r, "OnServerEvent"), M.me, table.unpack(a, 1, n)) end) end
-- ---------- running scripts ----------
local G: any = {}
for k, v in roblox :: any do G[k] = v end
-- CFrame.lookAt of Lune is wrong (its matrix is turned over), so it is built here the way Roblox does it
local function lookAt(at, to, up)
	local back = (at - to).Unit
	local right = (up or roblox.Vector3.yAxis):Cross(back)
	if right.Magnitude < 1e-5 then right = (if math.abs(back.Y) > 0.9 then roblox.Vector3.xAxis else roblox.Vector3.yAxis):Cross(back) end
	right = right.Unit
	return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
end
M.lookAt = lookAt
G.CFrame = setmetatable({ lookAt = lookAt }, { __index = roblox.CFrame })
G.Enum, G.game, G.workspace, G.task, G.typeof = Enum, M.root, M.workspace, task, kindOf
G.Instance = { new = function(n, p) local o = new(n); if p then o.Parent = p end return o end }
G.TweenInfo = { new = function(t, s, d) assert(type(t) == "number" and t == t); if s then assert(s.EnumType == "EasingStyle") end; if d then assert(d.EnumType == "EasingDirection") end return { __type = "TweenInfo", Time = t, Style = if s then s.Name else "Quad", Dir = if d then d.Name else "Out" } end }
G.RaycastParams = { new = function() return setmetatable({}, { __newindex = function(t, k, v) assert(k == "FilterType" or k == "FilterDescendantsInstances" or k == "IgnoreWater" or k == "RespectCanCollide", k .. " is not in RaycastParams"); rawset(t, k, v) end }) end }
G.Content = { fromObject = function(o) assert(isInst(o)); return { __type = "Content", Object = o } end }
G.Font = { new = function(f, w) assert(type(f) == "string" and w.EnumType == "FontWeight"); return { __type = "Font", Family = f, Weight = w } end }
G.Random = { new = function() return { NextNumber = function(_, a, b) return (a or 0) + ((b or 1) - (a or 0)) * math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
G.os = { clock = function() return M.now end, time = function() return 1800000000 + math.floor(M.now) end, date = os.date }
G.warn = function(...) local a = { ... }; for i, v in a do a[i] = tostring(v) end table.insert(M.warns, table.concat(a, " ")) end
G.print = print
for _, k in { "assert", "error", "getmetatable", "setmetatable", "ipairs", "pairs", "next", "pcall", "xpcall", "rawget", "rawset", "rawequal", "rawlen", "select", "tonumber", "tostring", "type", "unpack", "_VERSION" } do G[k] = (getfenv() :: any)[k] end
G.math, G.string, G.table, G.coroutine, G.buffer, G.bit32, G.utf8, G.debug, G.vector = math, string, table, coroutine, buffer, bit32, utf8, debug, (getfenv() :: any).vector
local loaded: { [any]: any } = {}
local ready: { [any]: any } = {}
local texts: { [any]: any } = {} -- reading files yields to Lune, so it happens before the game starts
local function prepare(inst: any, path: string)
	local env = table.clone(G)
	env.script = inst
	env.require = function(m)
		if not isInst(m) then error("require needs a ModuleScript, got " .. tostring(m), 2) end
		if loaded[m] == nil then
			local f = raw[m].path or error("not a module: " .. Methods.GetFullName(m), 2)
			loaded[m] = if f:sub(-5) == ".json" then texts[m] else ready[m]()
		end
		return loaded[m]
	end
	M.need = env.require
	-- wrapped into a function, so that it runs on our own threads and may yield
	local src = "return function() " .. fs.readFile(path):gsub("export type", "type") .. "\nend"
	ready[inst] = (luau.load(src, { debugName = path, environment = env, injectGlobals = false, codegenEnabled = true } :: any)())
end
M.run = function(inst) return ready[inst]() end
M.module = function(m) return loaded[m] end
M.path = function(o) return raw[o].path end
-- builds the tree the way Rojo does, from default.project.json
local scripts = {}
M.scripts = scripts
local function file(dir: string, parent: any)
	for _, n in fs.readDir(dir) do
		local p = dir .. "/" .. n
		if fs.isDir(p) then local f = new("Folder"); f.Name = n; file(p, f); f.Parent = parent continue end
		local base, ext = n:match("^(.-)%.(.+)$")
		local cl = if ext == "server.luau" then "Script" elseif ext == "client.luau" then "LocalScript" elseif ext == "luau" or ext == "json" then "ModuleScript" elseif ext == "txt" then "StringValue" else error(n)
		local o = new(cl)
		o.Name = base
		if ext == "txt" then local v = fs.readFile(p); assert(#v < 200000, "StringValue too long " .. p); raw[o].p.Value = v else raw[o].path = p end
		if ext == "json" then texts[o] = serde.decode("json", fs.readFile(p)) end
		if ext:sub(-4) == "luau" then prepare(o, p) end
		if cl == "Script" or cl == "LocalScript" then table.insert(scripts, o) end
		o.Parent = parent
	end
end
local function tree(node: any, inst: any)
	if node["$path"] then file(node["$path"], inst) end
	for k, v in node["$properties"] or {} do assert(raw[inst].c.members[k], "project: no property " .. k .. " in " .. raw[inst].class) end
	for k, v in node do
		if k:sub(1, 1) == "$" then continue end
		local c = child(inst, k)
		if not c then
			if inst == M.root then c = S(k) else c = new(if k == "StarterPlayerScripts" then k else v["$className"] or "Folder", true); c.Name = k; c.Parent = inst end
		end
		tree(v, c)
	end
end
function M.project() tree(serde.decode("json", fs.readFile("default.project.json")).tree, M.root) end
-- ---------- time ----------
function M.step(dt: number)
	M.now += dt
	M.frames += 1
	local due = {}
	for i = #queue, 1, -1 do if queue[i][1] <= M.now then table.insert(due, queue[i]); queue[i] = queue[#queue]; queue[#queue] = nil end end
	table.sort(due, function(a, b) return if a[1] == b[1] then a[2] < b[2] else a[1] < b[1] end)
	for _, q in due do resume(q[3], table.unpack(q[4], 1, q[4].n)) end
	local R = S("RunService")
	fire(sig(R, "PreAnimation"), dt)
	for t in M.tracks do
		local r = raw[t]
		r.time = (r.time or 0) + dt * r.p.Speed
		local char = raw[raw[r.anim].parent].parent
		local torso = char and child(char, "Torso")
		if torso then
			local id, a = r.id, r.time * 2 * math.pi / 0.8
			local function j(n, z) local m = child(torso, n); if m then m.Transform = roblox.CFrame.Angles(0, 0, z) end end
			if string.find(id, "180426354") then j("Right Shoulder", math.sin(a) * 0.8); j("Left Shoulder", math.sin(a) * 0.8); j("Right Hip", -math.sin(a) * 0.8); j("Left Hip", -math.sin(a) * 0.8)
			elseif string.find(id, "180436148") or string.find(id, "125750702") then j("Right Shoulder", 2.6); j("Left Shoulder", -2.6); j("Right Hip", 0); j("Left Hip", 0)
			else for _, n in { "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" } do j(n, 0) end end
		end
	end
	fire(sig(R, "PreSimulation"), dt)
	for _, f in M.bound or {} do task.spawn(f, dt) end
	fire(sig(R, "RenderStepped"), dt)
	fire(sig(R, "Heartbeat"), dt)
end
function M.go(t: number, dt: number?, stop: (() -> boolean)?): boolean
	local e = M.now + t
	while M.now < e do M.step(dt or 1 / 30); if stop and stop() then return true end end
	return false
end
function M.set(o: any, k: string, v: any) raw[o].p[k] = v end
return M
