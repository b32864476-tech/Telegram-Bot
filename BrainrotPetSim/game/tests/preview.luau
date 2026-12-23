-- lune run tests/preview <out.json> : builds every window from the real UI code with a sample save
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E = require("./env")
local L = E.load("src/shared/Logic")
L.init(E.data)
local Windows, Hud = E.load("src/client/ui/Windows"), E.load("src/client/ui/Hud")
local now = 1000000
local s = L.new(now)
s.coins, s.gems, s.rebirths, s.total = 48250, 640, 1, 2.5e6
s.unlocked = { ["11"] = true, ["12"] = true }
s.up = { slots = 1, power = 4, luck = 2 }
s.boosts = { coins = now + 431, luck = now + 95 }
s.gifts = { ["1"] = true, ["2"] = true }
s.passes = { Triple = true }
s.daily, s.streak = now - 86400, 9
s.quests = { day = L.day(now), n = { ["1"] = 6, ["2"] = 40, ["3"] = 5 }, got = {} }
s.quests.n["2"] = L.quests(s.quests.day)[2].need
s.stats = { foe = 320, chest = 6, boss = 1, mut = 4, play = 40 }
s.eggs, s.goals = 63, { egg = 1, foe = 1, boss = 1 }
local n = 0
local function add(id, k, tier) for _ = 1, k do n += 1; L.give(s, id, string.format("u%03d", n), tier) end end
add("CapybarelloTosterino", 6); s.pets[1].mut, s.pets[1].size = "Ruby", "Large"; s.pets[2].mut = "Galaxy"; s.pets[3].mut, s.pets[3].size = "Magma", "Huge"; s.pets[4].size = "Big"; add("GattinoCactusini", 1); add("GattinoCactusini", 4); add("PinguinoGelatoni", 3); add("ScorpionoEspressono", 5); add("LupoMotorupo", 2); add("CapybarelloTosterino", 1, 2); add("GattinoCactusini", 1, 3); add("MurenaTrombonena", 1); add("RagnoLampadagno", 1); add("RinoceroTamburo", 1); add("MammutoAspirauto", 1); add("GorilloFrigorillo", 1); add("PipistrelloOmbrellello", 1)
L.best(s)
s.pets[2].lock = true
local boards = { Coins = {}, Power = {}, Rebirths = {}, Donated = {} }
for i = 1, 9 do table.insert(boards.Coins, { name = "Player" .. i, value = 9.4e9 / i ^ 2.2 }) end
local ctx: any = { s = s, data = E.data, now = now, session = 560, ui = {}, act = function() end, redraw = function() end, open = function() end, boards = boards, zoneName = "PASTA BEACH", goal = 48250 / 202500, goalText = "48.2K / 202K   Brain Arcade", event = true, eventLeft = "0:42" }
local function val(v)
	local t = typeof(v)
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
	if t == "UDim" then return { v.Scale, v.Offset } end
	if t == "Vector2" then return { v.X, v.Y } end
	if t == "Color3" then return { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) } end
	if t == "ColorSequence" then local r = {}; for i, k in v.Keypoints do r[i] = { k.Time, k.Value.R, k.Value.G, k.Value.B } end return r end
	if t == "NumberSequence" or t == "Font" or t == "userdata" then return nil end
	if t == "EnumItem" then return v.Name end
	return v
end
local KEYS = { "CanvasPosition", "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "ZIndex", "LayoutOrder", "Visible", "Rotation", "ImageTransparency", "ImageColor3", "ClipsDescendants", "Text", "TextSize", "TextColor3", "TextXAlignment", "TextYAlignment", "TextWrapped", "AutomaticSize", "PlaceholderText", "CornerRadius", "Thickness", "Transparency", "Color", "ApplyStrokeMode", "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "CellSize", "CellPadding", "PaddingLeft", "PaddingTop", "PaddingRight", "PaddingBottom", "ImageColor3" }
local function dump(o)
	local r: any = { c = o.ClassName, n = o.Name, k = {}, icon = o:GetAttribute("Icon"), round = o:GetAttribute("Round"), studs = o:GetAttribute("Studs"), shadow = o:GetAttribute("Shadow") }
	for _, k in KEYS do
		local ok, v = pcall(function() return o[k] end)
		if ok and v ~= nil then r[k] = val(v) end
	end
	for _, ch in o:GetChildren() do table.insert(r.k, dump(ch)) end
	return r
end
ctx.waiting = L.waiting(s, now, 560)
local out: any = { hud = dump(Hud.build(ctx).root) }
for name in Windows do
	if name ~= "petCard" then
		for _, tab in if name == "Shop" then { "Top", "Coins", "Gems", "Passes", "Boosts" } else { "" } do
			ctx.ui = { egg = "W1E1", world = 1, pet = "u018" }
			ctx.waiting = L.waiting(s, now, ctx.session)
			local w = Windows[name](ctx)
			E.load("src/client/ui/Rail").add(w, name, ctx, function() end)
			if w.scroll then w.scroll.CanvasPosition = roblox.Vector2.new(0, math.min(w.sections[tab] or 0, w.scroll.CanvasSize.Y.Offset - 440)) end
			out[name .. tab] = dump(w.root)
		end
	end
end
do -- presents taken, a long time in the game
	local keep = table.clone(s)
	local R, Rail = E.load("src/client/ui/Rewards"), E.load("src/client/ui/Rail")
	local function add(name, page) ctx.waiting = L.waiting(s, now, 0); local w = R[page](ctx); Rail.add(w, page, ctx, function() end); out[name] = dump(w.root) return w end
	s.daily, s.streak = now, 10; add("Daily2", "Daily")
	s.streak = 14; add("Daily3", "Daily")
	s.daily, s.streak = 0, 0; s.unlocked = { ["11"] = true }; add("Daily4", "Daily")
	s.daily, s.streak = 0, 76; for w = 1, 5 do for z = 1, 4 do s.unlocked[w .. "" .. z] = true end end; add("Daily5", "Daily")
	s.quests.got = { ["1"] = true, ["2"] = true, ["3"] = true }; for i, q in L.quests(s.quests.day) do s.quests.n[tostring(i)] = q.need end; add("Quests2", "Quests")
	s.goals = { egg = 5, foe = 4, zone = 6, days = 5 }; s.streak = 76; s.eggs, s.rebirths = 5200, 2; add("Goals2", "Goals")
	s.goals, s.stats, s.eggs, s.rebirths, s.streak, s.unlocked = {}, {}, 0, 0, 0, { ["11"] = true }
	local w = add("Goals3", "Goals"); w.body:FindFirstChildOfClass("ScrollingFrame").CanvasPosition = roblox.Vector2.new(0, 160); out.Goals3 = dump(w.root)
	for k in s do s[k] = nil end
	for k, v in keep do s[k] = v end
end
out.Reward3 = dump(E.load("src/client/ui/Reward").build("WELCOME BACK!", "CoinBag", "You got 5.2K coins!", E.load("src/shared/Theme").Orange, "Your pets worked while you were away", "CLAIM").root)
for i, m in { "You got 2.4K coins!", "You got 250 gems!" } do
	local w = E.load("src/shared/Config").Wheel[if i == 1 then 1 else 8]
	out["Reward" .. i] = dump(E.load("src/client/ui/Reward").build("YOU WON!", w.icon, m, E.load("src/shared/Theme").Wheel[if i == 1 then 1 else 8]).root)
end
do -- signs of the map; in the game their letters fit by themselves, here the size is counted
	local G, R = E.load("src/client/ui/Sign"), E.load("src/shared/Theme").Rarity
	local new = E.load("src/client/ui/Kit").new
	local all = new("Frame", { Size = roblox.UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local y = 30
	for i, x in { { G.egg(new("Frame", {}), "Stud Meadow Egg", "100", "Volpino Lampadino", "Legendary"), 680, 256 }, { G.pet(new("Frame", {}), "Cagnolino Burritolo", "Epic", "+23% better egg luck in Stud Island"), 600, 200 }, { new("Frame", {}), 480, 138 } } do
		local f = new("Frame", { Name = "Sign", BackgroundTransparency = 1, Size = roblox.UDim2.fromOffset(x[2], x[3]), Position = roblox.UDim2.fromOffset(460, y), Parent = all })
		if i == 3 then G.price({ f = f, w = 480, h = 138 }, 10, 10, 460, 118, "6.3K") else for _, c in x[1]:GetChildren() do c.Parent = f end end
		y += x[3] + 24
		local function walk(o, w, h)
			for _, c in o:GetChildren() do
				if c:IsA("GuiObject") then
					local cw, ch = c.Size.X.Scale * w, c.Size.Y.Scale * h
					if c:IsA("TextLabel") then c.TextSize = math.min(ch * 0.82, cw / (#c.Text * 0.6)) end
					walk(c, cw, ch)
				elseif c:IsA("UICorner") then c.CornerRadius = roblox.UDim.new(0, c.CornerRadius.Scale * math.min(w, h))
				elseif c:IsA("UIStroke") then c.Thickness = if o:IsA("TextLabel") then o.TextSize * 0.085 elseif o.Name == "Rim" then 4 else 7 end
			end
		end
		walk(f, x[2], x[3])
	end
	out.Signs = dump(all)
end
do
	local q = E.load("src/client/ui/Quest")
	local b = q.build()
	q.show(b, "Go to the spinning egg and open it!", "egg", 1, 1)
	out.Quest = dump(b)
end
do
	local x = E.load("src/client/ui/Loading").build()
	E.load("src/client/ui/Kit").fill(x.bar, 0.64); x.bar.Label.Text = "64%"
	x.view.Parent = x.root; x.view.Size = roblox.UDim2.fromScale(1 / 1.2, 1 / 1.2); x.view.Position = roblox.UDim2.fromScale(0.1 / 1.2, 0.1 / 1.2)
	out.Loading = dump(x.root)
end
-- the wheel pictures as raw dots for tests/shot.js
local Disc = E.load("src/shared/Disc")
for name in Disc.Size do fs.writeFile(process.args[1] .. "." .. name, Disc.draw(name, E.load("src/shared/Theme").Wheel)) end
fs.writeFile(process.args[1], serde.encode("json", out))
print("windows", (function() local c = 0; for _ in out do c += 1 end; return c end)())
