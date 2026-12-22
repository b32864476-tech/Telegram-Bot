--!strict
-- All numbers of the game that are not worlds/pets (those are in Data.json).
return {
	IconSheet = "", -- "rbxassetid://..." of out/icons_atlas.png if you upload it; empty = the game draws the icons itself
	StartSlots = 3, StartStorage = 60, StorageStep = 20,
	ClickDamage = 2, HitTime = 0.5, HitRange = 60, HatchTime = 4.2, HatchRange = 30,
	CritMult = 3, EventEvery = 480, EventTime = 60, EventMult = 2,
	RebirthBase = 1e7, RebirthStep = 30, RebirthBonus = 0.5,
	Tiers = { { name = "Normal", mult = 1 }, { name = "Golden", mult = 3 }, { name = "Rainbow", mult = 8 } }, FuseCount = 5,
	-- multipliers of hp and reward
	Breakables = { Coins = { hp = 1, reward = 1, respawn = 6 }, Crate = { hp = 3, reward = 3.3, respawn = 9 }, PiggyBank = { hp = 8, reward = 9.5, respawn = 14 }, Chest = { hp = 25, reward = 32, respawn = 45 }, ChestSecret = { hp = 60, reward = 90, respawn = 120 }, Boss = { hp = 230, reward = 340, respawn = 420 } } :: { [string]: { hp: number, reward: number, respawn: number } },
	-- a boss visits every world with players in it: first after so many seconds, then every so many; it leaves when nobody fights it any more.
	-- secret, mythic: chance of its pet for everybody who did at least `share` of the damage
	Boss = { first = 75, every = 420, stay = 300, secret = 0.12, mythic = 0.02, share = 0.03, gems = 30, size = 2.4 },
	GemChance = 0.05,
	Upgrades = {
		{ id = "power", name = "Pet Power", icon = "Sword", text = "+10% damage", step = 0.10, max = 25, cost = 15, grow = 1.35 },
		{ id = "luck", name = "Egg Luck", icon = "Clover", text = "+6% egg luck", step = 0.06, max = 20, cost = 20, grow = 1.4 },
		{ id = "speed", name = "Walk Speed", icon = "Boot", text = "+5% walk speed", step = 0.05, max = 15, cost = 12, grow = 1.35 },
		{ id = "magnet", name = "Magnet", icon = "Magnet", text = "+15% pickup range", step = 0.15, max = 12, cost = 12, grow = 1.35 },
		{ id = "slots", name = "Pet Slot", icon = "Paw", text = "+1 equipped pet", step = 1, max = 5, cost = 5000, grow = 60, coins = true },
		{ id = "storage", name = "Storage", icon = "Backpack", text = "+20 pet storage", step = 20, max = 20, cost = 25, grow = 1.3 },
	},
	Boosts = {
		{ id = "coins", name = "2x Coins", icon = "PotionCoins", kind = "coins", mult = 2, time = 600, cost = 40 },
		{ id = "luck", name = "2x Luck", icon = "PotionLuck", kind = "luck", mult = 2, time = 600, cost = 50 },
		{ id = "damage", name = "2x Damage", icon = "PotionDamage", kind = "dmg", mult = 2, time = 600, cost = 45 },
		{ id = "speed", name = "Fast Attacks", icon = "PotionSpeed", kind = "speed", mult = 1.5, time = 600, cost = 35 },
	},
	-- Robux. Put the ids from your Creator Dashboard here; while an id is 0 the button says "Soon" and nothing can be bought.
	Passes = {
		{ key = "Coins2", id = 0, robux = 149, name = "2x Coins", text = "Double coins forever", icon = "Coin" },
		{ key = "Luck2", id = 0, robux = 199, name = "2x Luck", text = "Double egg luck forever", icon = "Clover" },
		{ key = "Slots3", id = 0, robux = 249, name = "+3 Pet Slots", text = "Equip three more pets", icon = "Paw" },
		{ key = "Triple", id = 0, robux = 179, name = "Triple Hatch", text = "Open 3 eggs at once", icon = "egg_W1E1" },
		{ key = "Fast", id = 0, robux = 129, name = "Fast Hatch", text = "Eggs open twice as fast", icon = "Bolt" },
		{ key = "VIP", id = 0, robux = 399, name = "VIP", text = "+25% coins, gems and damage", icon = "Crown" },
	},
	Products = {
		{ key = "Gems1", id = 0, robux = 49, name = "150 Gems", gems = 150, icon = "Gem" },
		{ key = "Gems2", id = 0, robux = 199, name = "800 Gems", gems = 800, icon = "GemPile", tag = "+30%" },
		{ key = "Gems3", id = 0, robux = 499, name = "2.5K Gems", gems = 2500, icon = "GemChest", tag = "BEST" },
		{ key = "Donate1", id = 0, robux = 25, name = "Tip 25", donate = true, icon = "Heart" },
		{ key = "Donate2", id = 0, robux = 100, name = "Tip 100", donate = true, icon = "Heart" },
		{ key = "Donate3", id = 0, robux = 500, name = "Tip 500", donate = true, icon = "Heart" },
	},
	Gifts = {
		{ min = 1, coins = 20, gems = 0 }, { min = 3, coins = 60, gems = 5 }, { min = 5, coins = 0, gems = 12 },
		{ min = 10, coins = 200, gems = 15 }, { min = 15, boost = "coins", gems = 10 }, { min = 25, boost = "luck", gems = 40 },
	} :: { { min: number, coins: number?, gems: number, boost: string? } },
	Daily = { coins = 300, gems = 25, wait = 86400 },
	-- lucky wheel: one free spin an hour, it cannot be bought
	Wheel = {
		{ text = "Coins", icon = "Coin", coins = 100, w = 30 }, { text = "10 Gems", icon = "Gem", gems = 10, w = 22 }, { text = "2x Coins", icon = "PotionCoins", boost = "coins", w = 14 }, { text = "Big Coins", icon = "Chest", coins = 500, w = 10 },
		{ text = "2x Luck", icon = "PotionLuck", boost = "luck", w = 10 }, { text = "50 Gems", icon = "GemPile", gems = 50, w = 8 }, { text = "2x Damage", icon = "PotionDamage", boost = "damage", w = 5 }, { text = "250 Gems", icon = "GemChest", gems = 250, w = 1 },
	} :: { { text: string, icon: string, coins: number?, gems: number?, boost: string?, w: number } },
	WheelWait = 3600,
	Settings = { { id = "music", name = "Music" }, { id = "musicVol", name = "Music Volume" }, { id = "sfx", name = "Sounds" }, { id = "fast", name = "Low Graphics" }, { id = "others", name = "Show Other Pets" }, { id = "auto", name = "Auto Farm" }, { id = "skip", name = "Short Egg Animation" } },
	Boards = { { id = "Coins", name = "MOST COINS" }, { id = "Power", name = "STRONGEST TEAM" }, { id = "Rebirths", name = "MOST REBIRTHS" }, { id = "Donated", name = "TOP SUPPORTERS" } },
	-- black outline around pets and things of the map: true = back again
	Outline = false,
	-- light of all worlds: 1 = normal, 0.9 = darker, 1.1 = brighter
	WorldLight = 1,
	-- for testing: only inside Roblox Studio you start with this much and it is filled up again. Players of the published game never get it. 0 = off (then Studio saves progress as usual)
	StudioCoins = 1e27, StudioGems = 1e7,
	-- how big the players are (1 = the usual Roblox size)
	BodyScale = 1.5,
	-- music ids: calm tracks of the official Roblox library (APM Music), free to use in every game. 0 = silent; you can put your own ids here
	-- one track for a whole world (W1..W5), or for one zone of all worlds (Hub, Meadow...), or for one zone of one world (W2Hub, W4Lava...)
	Music = { W1 = 9043887091, W1Beach = 9043853700, W1Arcade = 9043887320, W1Lava = 1839849040, W2 = 9042043110, W3 = 9042042581, W4 = 1839848807, W5 = 1839848843, Hub = 0, Meadow = 0, Beach = 0, Arcade = 0, Lava = 0 } :: { [string]: number },
	-- the tracks are recorded with different loudness, this makes them equal
	MusicVolume = { W1 = 0.15, W1Beach = 0.26, W1Arcade = 0.15, W1Lava = 0.18, W2 = 0.36, W3 = 0.7, W4 = 0.2, W5 = 0.2 } :: { [string]: number },
	-- your own sound effects. 0 = the ones chosen in client/Fx
	Sounds = { click = 0, coin = 0, hit = 0, crack = 0, reveal = 0, rare = 0, buy = 0, error = 0, crit = 0, whoosh = 0, boom = 0, splash = 0, jump = 0, chime = 0, tick = 0, ice = 0 } :: { [string]: number },
	-- uploaded stud textures (out/FloorTile.png). 0 = plain colour
	FloorTexture = 0,
}
