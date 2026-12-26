--!strict
-- All numbers of the game that are not worlds/pets (those are in Data.json).
return {
	IconSheet = "", -- "rbxassetid://..." of out/icons_atlas.png if you upload it; empty = the game draws the icons itself
	StartSlots = 3, StartStorage = 60, StorageStep = 20,
	ClickDamage = 2, HitTime = 0.5, HitRange = 60, HatchTime = 4.2, HatchRange = 30,
	-- speed from the treadmills: points for one reward in the worlds 1-5, the most one can have, studs per second for all of them; bend: the first points give more than the last (8 points = +6, 100 = +30);
	-- top: nobody walks faster than this
	Speed = { base = 26, step = { 2, 3, 4, 5, 6 }, max = 1500, gain = 150, bend = 0.6, top = 200 },
	-- how long the way through the game is. coins: every fight pays so many times more; zone: part of the price of a gate from the data; world: price of a whole world.
	-- With these numbers a zone takes about 6 to 40 minutes and a world 40 to 60 (before it was up to 11 hours)
	-- gift: the same for everything that is not a fight (presents, treadmills, quests, wheel, codes, packs, coins after a break)
	Ease = { coins = 3, gift = 2, zone = 0.6, world = { 0, 4e7, 2.2e11, 1.3e15, 8e18 } },
	CritMult = 3, EventEvery = 480, EventTime = 60, EventMult = 2,
	RebirthBase = 1e7, RebirthStep = 30, RebirthBonus = 0.5,
	Tiers = { { name = "Normal", mult = 1 }, { name = "Golden", mult = 3 }, { name = "Rainbow", mult = 8 } }, FuseCount = 5,
	-- levels of the treadmills: the highest level in every world; price: rewards of a zone of this world, step: how many times more for every level; coins: more for every level, speed: more points for every level;
	-- time: seconds of running for one reward, fast: so much quicker with every level
	Mill = { max = { 4, 5, 6, 7, 8 }, price = 120, step = 1.6, coins = 0.8, speed = { 2, 2, 3, 3, 3 }, time = 15, fast = 0.25 },
	-- a win in an arena pays what the team earns in so many seconds of fighting in the best open zone; least and most: times the reward of that zone
	Arena = { time = 10, least = 4, most = 24, wait = 60 },
	-- the Fusion Lab: seconds every pet adds to the work; gem: so many seconds are skipped for one gem; how strong the new pet is compared with the strongest one put in: from low to same, to better, to much;
	-- the chances grow from the first number to the second: weak pets around one strong pet help little, five equal ones help most. All of it stands in the window
	Fuse = { time = { Common = 12, Uncommon = 30, Rare = 60, Epic = 150, Legendary = 360, Secret = 720, Mythic = 1200 }, gem = 12, low = 0.85, same = 1.5, better = 4, much = 12, oddsBetter = { 18, 48 }, oddsMuch = { 2, 12 } } :: any,
	-- multipliers of hp and reward
	Breakables = { Coins = { hp = 1, reward = 1, respawn = 6 }, Crate = { hp = 3, reward = 3.3, respawn = 9 }, PiggyBank = { hp = 8, reward = 9.5, respawn = 14 }, Chest = { hp = 25, reward = 32, respawn = 45 }, ChestSecret = { hp = 60, reward = 90, respawn = 120 }, Boss = { hp = 300, reward = 500, respawn = 420 } } :: { [string]: { hp: number, reward: number, respawn: number } },
	-- ordinary enemies walk (studs per second) up to `roam` studs around their place. Now and then one hunts a player within `see` studs: chance every half second, for `time` seconds,
	-- never faster than the player; `rest`: quiet seconds afterwards. A blow takes `damage` of 100 HP, who is beaten loses the part `lose` of his coins.
	-- After `bites` blows it leaves him alone. Nobody is hunted before he has beaten `after` enemies. heal: HP per half second when `calm` seconds passed without a blow
	Hunt = { walk = 9, run = 21, roam = 32, back = 9, see = 38, leash = 88, chance = 0.2, time = 14, bites = 5, rest = { 10, 20 }, damage = 14, lose = 0.05, after = 3, heal = 4, calm = 5 },
	-- a boss visits every world with players in it: first after so many seconds, then every so many; it leaves when nobody fights it any more.
	-- the whole loot goes to the player who did the most damage. secret, mythic: chance of its pet
	Boss = { first = 600, every = 1800, stay = 300, hits = 300, secret = 0.12, mythic = 0.02, gems = 30, size = 2.4 },
	-- what the bosses of the five worlds do while players are around (client/BossActs), seconds between two attacks, how far they see, how long somebody is dizzy
	BossActs = { list = { { "Stomp", "Charge", "Rain", "Roar", "Quake" }, { "Spin", "Quake", "Leap", "Rain", "Stomp" }, { "Leap", "Roar", "Rain", "Spin", "Stomp" }, { "Breath", "Rain", "Stomp", "Roar", "Leap" }, { "Charge", "Quake", "Roar", "Leap", "Rain" } } :: { { string } }, from = 5, to = 7.5, range = 80, stun = 2 },
	-- special attacks of rare pets in a fight with a boss (client/PetPower): seconds between two of one pet, seconds until it lands, times the power of the pet; gap = seconds between two of one team
	Special = { Legendary = { every = 12, hit = 2.2, mult = 8 }, Secret = { every = 16, hit = 3, mult = 15 }, gap = 3 } :: any,
	-- how tough the enemies of every zone are: times the health of Breakables, and the coins grow with it. An average team needs 5 to 10 seconds for one;
	-- first: the enemies a new player beats before the usual health counts. mut: how often one comes back mutated; tough: how much of the strength of a mutation goes into its health
	Foe = { k = { { 2.5, 4, 5, 5.5 }, { 5.5, 6, 6, 6.5 }, { 6.5, 6.5, 7, 7 }, { 4.4, 4.4, 4.4, 4.4 }, { 3.5, 3.4, 3.2, 3.1 } }, first = 3, hits = 12, bonus = 0.6, mut = 0.09, tough = 0.35 },
	GemChance = 0.05,
	-- everything here costs coins; the price of the next level is `grow` times higher
	Upgrades = {
		{ id = "power", name = "Pet Power", icon = "Sword", text = "+10% damage", step = 0.10, max = 25, cost = 250, grow = 4.2 },
		{ id = "luck", name = "Egg Luck", icon = "Clover", text = "+6% egg luck", step = 0.06, max = 20, cost = 1000, grow = 5 },
		{ id = "magnet", name = "Magnet", icon = "Magnet", text = "+15% pickup range", step = 0.15, max = 12, cost = 400, grow = 6 },
		{ id = "slots", name = "Pet Slot", icon = "Paw", text = "+1 equipped pet", step = 1, max = 5, cost = 5000, grow = 60 },
		{ id = "storage", name = "Storage", icon = "Backpack", text = "+20 pet storage", step = 20, max = 20, cost = 800, grow = 4 },
	},
	-- never sold for gems: only the packs of the shop, presents and codes give them
	Boosts = {
		{ id = "coins", name = "2x Coins", icon = "PotionCoins", kind = "coins", mult = 2, time = 600 },
		{ id = "luck", name = "2x Luck", icon = "PotionLuck", kind = "luck", mult = 2, time = 600 },
		{ id = "damage", name = "2x Damage", icon = "PotionDamage", kind = "dmg", mult = 2, time = 600 },
		{ id = "speed", name = "Fast Attacks", icon = "PotionSpeed", kind = "speed", mult = 1.5, time = 600 },
	},
	-- Robux. Put the ids from your Creator Dashboard here; while an id is 0 the price button can be pressed but nothing happens and nothing is given.
	-- badge: small yellow letters on the picture. The starter pack is a pass too: its things are given once
	Passes = {
		{ key = "Starter", id = 2129127680, robux = 99, name = "Starter Pack", text = "2.5K gems, a mountain of coins and every boost for 1 hour. Only once!", icon = "StarterPack", gems = 2500, coins = 12000, boosts = { "coins", "luck", "damage", "speed" }, time = 3600 },
		{ key = "Coins2", id = 2129609752, robux = 299, name = "2X Coins", text = "Double coins from everything, forever", icon = "PassCoins", badge = "x2" },
		{ key = "GemsX2", id = 2132108159, robux = 299, name = "2X Gems", text = "Double gems from every fight, forever", icon = "PassGems", badge = "x2" },
		{ key = "Damage2", id = 2128957682, robux = 349, name = "2X Damage", text = "All your pets hit twice as hard, forever", icon = "PassDamage", badge = "x2" },
		{ key = "Luck2", id = 2130817793, robux = 349, name = "2X Luck", text = "Double luck for every egg, forever", icon = "PassLuck", badge = "x2" },
		{ key = "Slots3", id = 2132593258, robux = 249, name = "+3 Pet Slots", text = "Equip three more pets, forever", icon = "PassSlots", badge = "+3" },
		{ key = "Triple", id = 2130133950, robux = 199, name = "3X Hatch", text = "Open 3 eggs at once", icon = "PassTriple", badge = "x3" },
		{ key = "Fast", id = 2128981730, robux = 129, name = "2X Hatch Speed", text = "Eggs open twice as fast", icon = "PassFast" },
		{ key = "VIP", id = 2130733943, robux = 449, name = "VIP", text = "+25% coins, gems and damage, forever", icon = "PassVIP" },
	} :: { { key: string, id: number, robux: number, name: string, text: string, icon: string, badge: string?, gems: number?, coins: number?, boosts: { string }?, time: number? } },
	-- coins: this many times the reward of the best open zone (Logic.scale), so a pack is worth the same in every world. main: the big card with turning rays
	Products = {
		{ key = "CoinPack1", id = 3750793218, robux = 49, name = "Coins Pack 1", coins = 1000, icon = "CoinFew" },
		{ key = "CoinPack2", id = 3750793506, robux = 149, name = "Coins Pack 2", coins = 4000, icon = "CoinStack", tag = "Good Value" },
		{ key = "CoinPack3", id = 3750793813, robux = 349, name = "Coins Pack 3", coins = 12000, icon = "CoinBag", tag = "Great Value" },
		{ key = "CoinPack4", id = 3750794139, robux = 749, name = "Coins Pack 4", coins = 36000, icon = "CoinChest", tag = "Most Value" },
		{ key = "CoinPack5", id = 3750794773, robux = 1499, name = "Coins Pack 5", coins = 120000, icon = "CoinKing", tag = "Best Deal", main = true },
		{ key = "GemPack1", id = 3750795431, robux = 49, name = "Gems Pack 1", gems = 150, icon = "GemFew" },
		{ key = "GemPack2", id = 3750795671, robux = 149, name = "Gems Pack 2", gems = 500, icon = "GemStack", tag = "Good Value" },
		{ key = "GemPack3", id = 3750796508, robux = 399, name = "Gems Pack 3", gems = 1500, icon = "GemBag", tag = "Great Value" },
		{ key = "GemPack4", id = 3750796799, robux = 899, name = "Gems Pack 4", gems = 4000, icon = "GemChestOpen", tag = "Most Value" },
		{ key = "GemPack5", id = 3750797160, robux = 1799, name = "Gems Pack 5", gems = 10000, icon = "GemKing", tag = "Best Deal", main = true },
		{ key = "BoostCoins", id = 3750797433, robux = 69, name = "2X Coins 1 Hour", boosts = { "coins" }, time = 3600, text = "Double coins", icon = "BoostCoins" },
		{ key = "BoostLuck", id = 3750797804, robux = 79, name = "2X Luck 1 Hour", boosts = { "luck" }, time = 3600, text = "Double egg luck", icon = "BoostLuck" },
		{ key = "BoostPower", id = 3750798074, robux = 99, name = "2X Damage 1 Hour", boosts = { "damage", "speed" }, time = 3600, text = "Plus fast attacks", icon = "BoostPower" },
		{ key = "BoostParty", id = 3750798389, robux = 249, name = "All Boosts 2 Hours", boosts = { "coins", "luck", "damage", "speed" }, time = 7200, text = "All four boosts", icon = "BoostParty", tag = "Best Deal" },
	} :: { { key: string, id: number, robux: number, name: string, icon: string, tag: string?, text: string?, main: boolean?, gems: number?, coins: number?, boosts: { string }?, time: number? } },
	Gifts = {
		{ min = 1, coins = 20, gems = 0 }, { min = 3, coins = 60, gems = 5 }, { min = 5, coins = 0, gems = 12 },
		{ min = 10, coins = 200, gems = 15 }, { min = 15, boost = "coins", gems = 10 }, { min = 25, boost = "luck", gems = 40 },
	} :: { { min: number, coins: number?, gems: number, boost: string? } },
	-- one present a day, seven in a row, then a new week with 10% more gems (at most twice as many). A missed day takes nothing away: the calendar waits.
	-- pet: comes from the best open egg and always has a mutation
	Calendar = {
		{ coins = 300, gems = 25, icon = "Coin" }, { gems = 40, icon = "Gem" }, { boost = "coins", gems = 20, icon = "PotionCoins" }, { coins = 1500, gems = 20, icon = "CoinBag" },
		{ boost = "luck", gems = 40, icon = "PotionLuck" }, { gems = 100, icon = "GemPile" }, { pet = true, gems = 75, icon = "egg" },
	} :: { { coins: number?, gems: number, boost: string?, pet: boolean?, icon: string } },
	-- three quests a day, one from every row; the same for everybody. kind: what is counted (Logic.bump)
	Quests = {
		{ { kind = "play", need = 10, text = "Play for 10 minutes", icon = "Clock", coins = 100, gems = 10 }, { kind = "spin", need = 1, text = "Spin the Lucky Wheel", icon = "Wheel", coins = 100, gems = 10 }, { kind = "toy", need = 3, text = "Try 3 toys on the map", icon = "Boot", coins = 100, gems = 10 } },
		{ { kind = "foe", need = 40, text = "Defeat 40 enemies", icon = "Sword", coins = 300, gems = 15 }, { kind = "chest", need = 5, text = "Break 5 treasure chests", icon = "Chest", coins = 300, gems = 15 }, { kind = "boss", need = 1, text = "Help to defeat a boss", icon = "Crown", coins = 300, gems = 15 }, { kind = "smash", need = 80, text = "Break 80 things", icon = "PassDamage", coins = 300, gems = 15 } },
		{ { kind = "egg", need = 8, text = "Open 8 eggs", icon = "egg", coins = 400, gems = 20 }, { kind = "mut", need = 1, text = "Get a pet with a mutation", icon = "Paw", coins = 400, gems = 20 }, { kind = "egg", need = 15, text = "Open 15 eggs", icon = "egg", coins = 500, gems = 25 } },
	} :: { { { kind: string, need: number, text: string, icon: string, coins: number, gems: number } } },
	QuestBonus = { coins = 800, gems = 30, boost = "luck" }, -- for all three
	-- long goals with steps. count: Logic.value
	Goals = {
		{ id = "days", name = "Daily Visitor", text = "Take %s daily presents", icon = "Calendar", steps = { 3, 7, 14, 30, 60, 100 } },
		{ id = "foe", name = "Enemy Hunter", text = "Defeat %s enemies", icon = "Sword", steps = { 50, 250, 1000, 5000, 20000 } },
		{ id = "egg", name = "Egg Opener", text = "Open %s eggs", icon = "egg", steps = { 10, 50, 250, 1000, 5000 } },
		{ id = "boss", name = "Boss Slayer", text = "Defeat %s bosses", one = "Help to defeat a boss", icon = "Crown", steps = { 1, 5, 20, 60, 150 } },
		{ id = "mut", name = "Mutant Finder", text = "Get %s mutated pets", one = "Get a mutated pet", icon = "Paw", steps = { 1, 10, 50, 200, 1000 } },
		{ id = "chest", name = "Treasure Hunter", text = "Break %s chests", icon = "Chest", steps = { 5, 25, 100, 400, 1500 } },
		{ id = "zone", name = "Explorer", text = "Open %s zones", icon = "Globe", steps = { 2, 4, 8, 12, 16, 20 } },
		{ id = "rebirth", name = "Reborn", text = "Do %s rebirths", one = "Do your first rebirth", icon = "Rebirth", steps = { 1, 3, 5, 10, 20 } },
	} :: { { id: string, name: string, text: string, one: string?, icon: string, steps: { number } } },
	GoalGems = { 20, 40, 80, 150, 300, 500 },
	-- every so many different pets in the index: gems and more coins forever
	Book = { every = 10, gems = 40, coins = 0.05 },
	-- lucky wheel: one free spin an hour, it cannot be bought
	Wheel = {
		{ text = "Coins", icon = "Coin", coins = 100, w = 30 }, { text = "10 Gems", icon = "Gem", gems = 10, w = 22 }, { text = "2x Coins", icon = "PotionCoins", boost = "coins", w = 14 }, { text = "Big Coins", icon = "Chest", coins = 500, w = 10 },
		{ text = "2x Luck", icon = "PotionLuck", boost = "luck", w = 10 }, { text = "50 Gems", icon = "GemPile", gems = 50, w = 8 }, { text = "2x Damage", icon = "PotionDamage", boost = "damage", w = 5 }, { text = "250 Gems", icon = "GemChest", gems = 250, w = 1 },
	} :: { { text: string, icon: string, coins: number?, gems: number?, boost: string?, w: number } },
	WheelWait = 3600,
	Settings = { { id = "music", name = "Music" }, { id = "musicVol", name = "Music Volume" }, { id = "sfx", name = "Sounds" }, { id = "fast", name = "Low Graphics" }, { id = "others", name = "Show Other Pets" }, { id = "auto", name = "Auto Farm" }, { id = "skip", name = "Short Egg Animation" } },
	Boards = { { id = "Coins", name = "MOST COINS" }, { id = "Rebirths", name = "MOST REBIRTHS" }, { id = "Donated", name = "TOP SUPPORTERS" } },
	-- black outline around pets and things of the map: true = back again
	Outline = false,
	-- light of all worlds: 1 = normal, 0.9 = darker, 1.1 = brighter
	WorldLight = 0.82,
	-- for testing: only inside Roblox Studio you start with this much and it is filled up again. Players of the published game never get it. 0 = off (then Studio saves progress as usual)
	StudioCoins = 1e27, StudioGems = 1e7,
	-- a player comes back: coins the pets have earned (rate: share of what they earn while playing, for at most `most` seconds). After at least `away` seconds the card
	-- WELCOME BACK shows them, or, with the chance `secret` and instead of the coins, a secret pet of the player's world comes down in a meteor (client/Meteor).
	-- After a shorter time (from 5 minutes) the coins just fly into the balance, without a card and never with a secret pet
	Return = { rate = 1, secret = 0.03, away = 10 * 3600, most = 12 * 3600 },
	-- only inside Roblox Studio, where nobody ever comes back: what every start shows. "secret" = the meteor, "coins" = the card with coins, "" = neither
	StudioReturn = "secret",
	-- the starter pack shows itself once in a life, on the first visit of a new player after this many seconds (0 = never)
	StarterOffer = 120,
	-- how big the players are (1 = the usual Roblox size)
	BodyScale = 1.5,
	-- music ids: calm tracks of the official Roblox library (APM Music), free to use in every game. 0 = silent; you can put your own ids here
	-- one track for a whole world (W1..W5), or for one zone of all worlds (Hub, Meadow...), or for one zone of one world (W2Hub, W4Lava...)
	Music = { W1 = 9043887091, W1Beach = 9043853700, W1Arcade = 9043887320, W1Lava = 1839849040, W2 = 9042043110, W3 = 9042042581, W4 = 1839848807, W5 = 1839848843, Hub = 0, Meadow = 0, Beach = 0, Arcade = 0, Lava = 0 } :: { [string]: number },
	-- quiet track beside the dancing top supporter (APM: Move To The Beat), and its loudness
	DanceMusic = 9039306951, DanceVolume = 0.22,
	-- the tracks are recorded with different loudness, this makes them equal
	MusicVolume = { W1 = 0.15, W1Beach = 0.26, W1Arcade = 0.15, W1Lava = 0.18, W2 = 0.36, W3 = 0.7, W4 = 0.2, W5 = 0.2 } :: { [string]: number },
	-- your own sound effects. 0 = the ones chosen in client/Fx
	Sounds = { click = 0, coin = 0, hit = 0, crack = 0, reveal = 0, rare = 0, buy = 0, error = 0, crit = 0, whoosh = 0, boom = 0, splash = 0, jump = 0, chime = 0, tick = 0, ice = 0 } :: { [string]: number },
	-- uploaded stud textures (out/FloorTile.png). 0 = plain colour
	FloorTexture = 0,
}
