-- lune run tests/rich : the test money exists only in Studio, is enough for everything and never reaches the saves
print("start")
local process, roblox = require("@lune/process"), require("@lune/roblox")
local E = require("./engine")
E.studio = process.args[1] ~= "live"
E.project()
local me = E.join(101, "You")
E.me = me
E.set(E.S("Players"), "LocalPlayer", me)
print("project ready"); local srv
for _, s in E.scripts do if s.Name == "Main" and not s:IsA("LocalScript") then srv = s end end
E.task.spawn(function() E.run(srv, "src/server/Main.server.luau") end)
E.go(4); print("server ran")
local G = E.S("ServerScriptService").Game
local L, Core, Store = E.module(G.Shared.Logic), E.module(G.Server.Core), E.module(G.Server.Store)
local st
local act = Core.act
Core.act = function(env, s, ...) st = s; return act(env, s, ...) end
local net = E.S("ReplicatedStorage").Net.Act
local function call(...) local a = { ... }; E.task.spawn(function() net:InvokeServer(table.unpack(a)) end); E.go(0.6) end
call("Setting", "sfx", true)
print("studio", E.studio, "coins", L.fmt(st.coins), "gems", L.fmt(st.gems), "separate from saves", Store.rich)
if E.studio then
	assert(st.coins >= 1e24, "poor")
	for w = 1, 5 do for z = 1, 4 do if not st.unlocked[w .. "" .. z] then local ok, why = L.unlock(st, w, z); assert(ok, why) end end end
	st.coins = 0; st.gems = 0
	call("Setting", "sfx", true); E.go(2)
	assert(st.coins >= 1e24 and st.gems >= 1e4, "not filled up")
	print("all 20 zones bought, filled up again:", L.fmt(st.coins))
else assert(st.coins < 1e4 and not Store.rich, "test money in the live game!") end
for e in E.errors do print("ERROR", e) end
process.exit(0)
