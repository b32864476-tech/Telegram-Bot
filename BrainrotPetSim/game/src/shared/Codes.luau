--!strict
-- Promo codes. Add your own here. coins are multiplied by the player's best zone, boost = id from Config.Boosts
return {
	RELEASE = { coins = 100, gems = 25 },
	BRAINROT = { gems = 50, boost = "coins" },
	LUCKY = { boost = "luck", gems = 10 },
	STUDS = { coins = 250 },
} :: { [string]: { coins: number?, gems: number?, boost: string? } }
