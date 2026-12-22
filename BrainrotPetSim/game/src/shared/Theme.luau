--!strict
-- Colours and fonts of the whole interface. Jelly-like but matte: bubbly font, flat fills, thick 2D outline.
return {
	Font = Enum.Font.FredokaOne,
	Ink = Color3.fromRGB(11, 12, 18),
	Panel = Color3.fromRGB(30, 36, 54),
	Panel2 = Color3.fromRGB(41, 49, 73),
	Cell = Color3.fromRGB(54, 64, 94),
	Text = Color3.fromRGB(255, 255, 255),
	Dim = Color3.fromRGB(176, 188, 220),
	Green = Color3.fromRGB(62, 196, 78),
	Red = Color3.fromRGB(230, 62, 72),
	Blue = Color3.fromRGB(50, 142, 240),
	Yellow = Color3.fromRGB(255, 190, 30),
	Orange = Color3.fromRGB(255, 128, 36),
	Purple = Color3.fromRGB(158, 82, 246),
	Pink = Color3.fromRGB(255, 86, 160),
	Teal = Color3.fromRGB(28, 186, 172),
	Grey = Color3.fromRGB(104, 114, 142),
	Rarity = {
		Common = Color3.fromRGB(150, 162, 188),
		Uncommon = Color3.fromRGB(62, 196, 78),
		Rare = Color3.fromRGB(50, 142, 240),
		Epic = Color3.fromRGB(158, 82, 246),
		Legendary = Color3.fromRGB(255, 170, 20),
		Secret = Color3.fromRGB(255, 58, 92),
		Mythic = Color3.fromRGB(24, 214, 196),
	} :: { [string]: Color3 },
}
