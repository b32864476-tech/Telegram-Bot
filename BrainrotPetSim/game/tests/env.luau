-- Loads the game's modules outside Studio (Lune): script.Parent... paths, real Roblox instance classes from Lune's database
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local M = {}
local cache = {}
M.data = serde.decode("json", fs.readFile("data/Data.json"))
local TREE = { Shared = "src/shared", Client = "src/client", ui = "src/client/ui" }
local function node(path: string): any
	return setmetatable({}, { __index = function(_, k)
		if k == "Parent" then
			local up = string.match(path, "^(.*)/[^/]+$") or "."
			if path == "src/client" or path == "src/shared" or path == "src/server" then return node("ROOT") end
			return node(up)
		end
		if path == "ROOT" then return node(TREE[k] or error("no " .. k)) end
		if k == "__path" then return path end
		return node(path .. "/" .. k)
	end })
end
M.globals = {} :: any
function M.load(path: string): any
	if cache[path] then return cache[path].v end
	local env: any = {}
	for k, v in roblox :: any do env[k] = v end
	env.Instance, env.script = roblox.Instance, node(path)
	env.require = function(n) return M.load(n.__path) end
	local quiet = setmetatable({}, { __index = function() return { Connect = function() end } end }) -- services: nobody presses anything here
	env.game = { GetService = function() return quiet end }
	for k, v in M.globals do env[k] = v end
	local f = luau.load(fs.readFile(path .. ".luau"), { debugName = path, environment = env, injectGlobals = true } :: any)
	cache[path] = { v = f() }
	return cache[path].v
end
return M
