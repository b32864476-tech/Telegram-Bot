--!strict
-- Saving. A session lock stops two servers from writing the same save; a failed load is never written back.
local DSS = game:GetService("DataStoreService")
local Run = game:GetService("RunService")
local L = require(script.Parent.Parent.Shared.Logic)
local Config = require(script.Parent.Parent.Shared.Config)
local M = {}
local LOCK = 240
local ME = if game.JobId ~= "" then game.JobId else "studio"
local store: any, offline = nil, false
do
	local ok, r = pcall(function() return DSS:GetDataStore("Brainrot_v1") end)
	if ok then store = r else offline = true end
end
-- rich test players are never written into the real saves and leaderboards
M.rich = Run:IsStudio() and Config.StudioCoins > 0
if M.rich then offline = true end
M.memory = {} :: { [string]: any }
local function try(n: number, f: () -> any): (boolean, any)
	local ok, r
	for i = 1, n do
		ok, r = pcall(f)
		if ok then return true, r end
		if i < n then task.wait(1.5 * i) end
	end
	return false, r
end
-- returns state, canSave | nil, reason
function M.load(id: number, now: number): (any, any)
	local key = "u" .. id
	if offline then return L.new(now), false end
	local taken = false
	local got: any = nil
	for attempt = 1, 5 do
		taken = false
		local ok, err = try(3, function()
			return store:UpdateAsync(key, function(old: any)
				old = old or {}
				if old.lock and old.lock.job ~= ME and os.time() - old.lock.t < LOCK and attempt < 5 then
					taken = true
					return nil
				end
				old.lock = { job = ME, t = os.time() }
				got = old.data
				return old
			end)
		end)
		if not ok then
			if Run:IsStudio() then
				warn("[Save] Studio has no access to data stores (Game Settings > Security > Enable Studio Access to API Services). Progress will not be saved. " .. tostring(err))
				offline = true
				return L.new(now), false
			end
			return nil, "The save could not be loaded. Please rejoin in a minute - your progress is safe."
		end
		if not taken then break end
		task.wait(6)
	end
	return L.repair(got or {}, now), true
end
function M.save(id: number, s: any, release: boolean): boolean
	if offline then return true end
	local lost = false
	local ok = try(3, function()
		return store:UpdateAsync("u" .. id, function(old: any)
			old = old or {}
			if old.lock and old.lock.job ~= ME then lost = true; return nil end
			old.data = s
			old.lock = if release then nil else { job = ME, t = os.time() }
			return old
		end)
	end)
	return ok and not lost
end
-- leaderboards keep log10 because coins do not fit into an integer
local boards: { [string]: any } = {}
local function board(id: string): any
	if offline then return nil end
	if not boards[id] then
		local ok, r = pcall(function() return DSS:GetOrderedDataStore("Board_v1_" .. id) end)
		if ok then boards[id] = r end
	end
	return boards[id]
end
function M.pack(v: number): number return math.floor(math.log10(math.max(v, 0) + 1) * 1e12) end
function M.unpack(v: number): number return 10 ^ (v / 1e12) - 1 end
function M.post(id: string, user: number, v: number)
	local b = board(id)
	if b and v > 0 then pcall(function() b:SetAsync(tostring(user), M.pack(v)) end) end
end
local names: { [number]: string } = {}
function M.top(id: string, n: number): { any }
	local b, out = board(id), {}
	if not b then return out end
	pcall(function()
		for _, r in b:GetSortedAsync(false, n):GetCurrentPage() do
			local uid = tonumber(r.key) or 0
			if not names[uid] then
				local ok, nm = pcall(function() return game:GetService("Players"):GetNameFromUserIdAsync(uid) end)
				names[uid] = if ok then nm else "Player"
			end
			table.insert(out, { name = names[uid], value = M.unpack(r.value), id = uid })
		end
	end)
	return out
end
return M
