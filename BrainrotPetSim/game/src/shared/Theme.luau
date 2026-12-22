--!strict
-- Colours and fonts of the whole interface. Font: letters on the map. Face: letters of the windows and buttons.
return {
	Font = Enum.Font.FredokaOne,
	Face = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold),
	-- fat round letters: coins, gems, shop
	Round = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular),
	Ink = Color3.fromRGB(11, 12, 18),
	Panel = Color3.fromRGB(30, 36, 54),
	Panel2 = Color3.fromRGB(41, 49, 73),
	Cell = Color3.fromRGB(54, 64, 94),
	Text = Color3.fromRGB(255, 255, 255),
	Dim = Color3.fromRGB(232, 238, 255),
	Green = Color3.fromRGB(74, 214, 38),
	Red = Color3.fromRGB(255, 56, 60),
	Blue = Color3.fromRGB(30, 136, 255),
	Yellow = Color3.fromRGB(255, 186, 14),
	Orange = Color3.fromRGB(255, 136, 20),
	Purple = Color3.fromRGB(156, 66, 255),
	Pink = Color3.fromRGB(255, 70, 158),
	Teal = Color3.fromRGB(10, 196, 190),
	Grey = Color3.fromRGB(122, 134, 168),
	Wheel = { Color3.fromRGB(255, 56, 60), Color3.fromRGB(30, 136, 255), Color3.fromRGB(255, 170, 14), Color3.fromRGB(64, 200, 40), Color3.fromRGB(150, 70, 255), Color3.fromRGB(10, 188, 190), Color3.fromRGB(255, 120, 20), Color3.fromRGB(255, 70, 158) },
	Rarity = {
		Common = Color3.fromRGB(150, 164, 196),
		Uncommon = Color3.fromRGB(74, 214, 38),
		Rare = Color3.fromRGB(30, 136, 255),
		Epic = Color3.fromRGB(156, 66, 255),
		Legendary = Color3.fromRGB(255, 170, 14),
		Secret = Color3.fromRGB(46, 47, 60),
		Mythic = Color3.fromRGB(240, 24, 44),
	} :: { [string]: Color3 },
	Glow = { Secret = Color3.fromRGB(176, 170, 226) } :: { [string]: Color3 }, -- black cannot shine: light and sparks of secret pets
	-- what a pet boosts: its colour over the head of the pet
	Boost = {
		dmg = Color3.fromRGB(255, 74, 66),
		crit = Color3.fromRGB(255, 132, 30),
		speed = Color3.fromRGB(255, 92, 190),
		coins = Color3.fromRGB(255, 208, 40),
		offline = Color3.fromRGB(255, 176, 74),
		gems = Color3.fromRGB(70, 214, 255),
		luck = Color3.fromRGB(92, 232, 62),
		magnet = Color3.fromRGB(186, 112, 255),
		walk = Color3.fromRGB(84, 158, 255),
		chest = Color3.fromRGB(226, 146, 82),
	} :: { [string]: Color3 },
}
