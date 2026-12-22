-- lune run tests/sky <outdir> : paints all skies with the real code, writes raw pixels for a picture and measures the time
local fs, luau, process, roblox, task = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox"), require("@lune/task")
local out, only = process.args[1], tonumber(process.args[2])
local R = {}
function R.new(seed) local s = seed * 7919 % 233280 + 1 return { NextNumber = function(_, a, b) s = (s * 9301 + 49297) % 233280 local k = s / 233280 return if a then a + (b - a) * k else k end } end
local M = luau.load(fs.readFile("src/client/Sky.luau"), { environment = { game = { GetService = function() return {} end }, Color3 = roblox.Color3, task = { wait = function() end }, Random = R, Vector2 = roblox.Vector2, Enum = roblox.Enum } })()
for w = 1, 5 do
	if only and only ~= w then continue end
	local t = os.clock()
	for f = 1, 5 do
		local n, b = M.paint(w, f, 512)
		fs.writeFile(out .. "/sky" .. w .. "_" .. f .. ".rgba", b)
	end
	print("sky", w, "painted in", math.floor((os.clock() - t) * 1000), "ms")
end
