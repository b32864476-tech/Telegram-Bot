-- lune run tests/anim.luau <out.json> <fps> <seconds> : poses of the packed pets for the preview renderer. Script: stand, walk, run, joy
local env = require("./env")
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local A = env.load("src/shared/Anim")
local out, fps, names = process.args[1], tonumber(process.args[2]) :: number, string.split(process.args[3], ",")
local res = {}
for i, n in names do
	local rig = serde.decode("json", fs.readFile(process.args[4] .. "/" .. n .. ".json"))
	local F, phase, sp = {}, 0, 0
	for f = 0, math.floor(tonumber(process.args[5]) :: number * fps) - 1 do
		local t = f / fps
		local want = if t < 4 then 0 elseif t < 6.5 then 0.35 elseif t < 9.5 then 1 else 0
		sp += (want - sp) * (1 - math.exp(-5 / fps))
		phase += sp * (rig.k == "ride" and 1.6 or 2.3) / fps * (0.55 + 0.45 / math.max(sp, 0.3) * 0.5)
		local joy = if t > 10 and t < 11.5 then math.sin((t - 10) / 1.5 * math.pi) else 0
		local P, R = A.pose(rig.k, rig.r, { t = t, speed = sp < 0.01 and 0 or sp, phase = phase, seed = i * 1.7, joy = joy })
		for l, p in P do for _, x in p do assert(x == x and math.abs(x) < 50 or l == "VF" or l == "VB", n .. l) end end
		table.insert(F, { P = P, R = R, v = sp })
	end
	res[n] = F
end
fs.writeFile(out, serde.encode("json", res))
print("poses", #names)
