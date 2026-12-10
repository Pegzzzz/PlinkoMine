-- Plinko Mine: all game tuning lives here. Change numbers, not code.
local C = Color3.fromRGB

local Config = {}

Config.Version = "0.1.0"
Config.DataStoreName = "PlinkoMine_v1"

-- Board geometry (logical pixels; the UI scales to the screen)
Config.Board = {
	W = 360,
	H = 640,
	Cols = 9,
	Rows = 9, -- visible mine rows
	Block = 40,
	MineTop = 280,
	BallRadius = 7,
	Gravity = 900,
	DropY = 22,
	PegRadius = 4,
	PegRows = 6,
	PegTop = 70,
	PegSpacingY = 34,
}

-- How fast blocks get tougher / richer with depth (per row)
Config.HpGrowth = 1.065
Config.ValueGrowth = 1.05
Config.AirChance = 0.05

-- Visual layers (base rock colour changes as you dig)
Config.Layers = {
	{ from = 0, name = "TOPSOIL", base = C(122, 82, 48), dark = C(34, 22, 16) },
	{ from = 20, name = "STONE", base = C(104, 104, 118), dark = C(26, 26, 36) },
	{ from = 45, name = "DEEPSLATE", base = C(64, 66, 86), dark = C(16, 16, 28) },
	{ from = 70, name = "MAGMA", base = C(112, 46, 40), dark = C(38, 10, 12) },
	{ from = 100, name = "THE VOID", base = C(56, 32, 86), dark = C(12, 6, 24) },
}

-- Ores. hp/value are at depth 0 and grow with depth.
-- plain = no specks. useLayer = take colour from current layer.
-- fade = weight halves every `fade` rows after `from`.
Config.Ores = {
	{ id = "dirt", name = "Dirt", plain = true, color = C(122, 82, 48), hp = 2, value = 1, from = 0, weight = 100, fade = 16 },
	{ id = "stone", name = "Stone", plain = true, useLayer = true, hp = 4, value = 2, from = 3, weight = 90, fade = 80 },
	{ id = "coal", name = "Coal", speck = C(30, 28, 34), hp = 5, value = 4, from = 1, weight = 28, fade = 90 },
	{ id = "copper", name = "Copper", speck = C(226, 124, 66), hp = 8, value = 9, from = 6, weight = 20 },
	{ id = "iron", name = "Iron", speck = C(230, 206, 186), hp = 14, value = 18, from = 14, weight = 16 },
	{ id = "gold", name = "Gold", speck = C(255, 206, 60), hp = 22, value = 40, from = 24, weight = 11 },
	{ id = "ruby", name = "Ruby", speck = C(232, 42, 74), hp = 35, value = 85, from = 38, weight = 8 },
	{ id = "emerald", name = "Emerald", speck = C(62, 222, 112), hp = 50, value = 160, from = 52, weight = 6 },
	{ id = "diamond", name = "Diamond", speck = C(112, 232, 255), hp = 80, value = 320, from = 70, weight = 4.5 },
	{ id = "mythril", name = "Mythril", speck = C(204, 122, 255), hp = 130, value = 700, from = 95, weight = 3.5 },
	{ id = "chest", name = "Treasure", chest = true, color = C(146, 90, 42), speck = C(255, 206, 60), hp = 6, value = 30, from = 4, weight = 1.4 },
}

-- Coin upgrades (reset on rebirth)
Config.Upgrades = {
	{ id = "pickaxe", name = "PICKAXE", desc = "Damage per hit", color = C(196, 140, 90), letter = "P", baseCost = 15, growth = 1.24, max = 200 },
	{ id = "balls", name = "BALLS", desc = "Max balls on the board", color = C(220, 225, 240), letter = "B", baseCost = 150, growth = 2.9, max = 11 },
	{ id = "speed", name = "DROP SPEED", desc = "Time between drops", color = C(120, 200, 255), letter = "S", baseCost = 40, growth = 1.55, max = 25 },
	{ id = "durability", name = "DURABILITY", desc = "Hits before a ball breaks", color = C(150, 230, 120), letter = "D", baseCost = 30, growth = 1.45, max = 40 },
	{ id = "value", name = "ORE VALUE", desc = "Coins from every ore", color = C(255, 206, 60), letter = "$", baseCost = 75, growth = 1.3, max = 200 },
	{ id = "luck", name = "LUCK", desc = "Chance of x2 / x5 drops", color = C(90, 230, 140), letter = "L", baseCost = 250, growth = 1.65, max = 25 },
	{ id = "pegs", name = "MAGIC PEGS", desc = "Gold, fire & crystal pegs", color = C(255, 120, 50), letter = "M", baseCost = 300, growth = 1.75, max = 18 },
}

Config.PickaxeTiers = {
	{ level = 0, name = "WOODEN" },
	{ level = 10, name = "STONE" },
	{ level = 25, name = "IRON" },
	{ level = 45, name = "GOLDEN" },
	{ level = 70, name = "DIAMOND" },
	{ level = 100, name = "MYTHRIL" },
	{ level = 140, name = "COSMIC" },
}

-- Active skills (unlock by best depth ever reached; kept through rebirth)
Config.Skills = {
	{ id = "multiball", name = "MULTIBALL", desc = "Drop 6 balls at once", unlock = 5, cooldown = 25, color = C(220, 225, 240) },
	{ id = "tnt", name = "TNT", desc = "Next 4 balls explode", unlock = 12, cooldown = 30, color = C(232, 64, 60) },
	{ id = "goldrush", name = "GOLD RUSH", desc = "x2 coins for 15s", unlock = 25, cooldown = 60, duration = 15, color = C(255, 206, 60) },
	{ id = "drill", name = "DRILL", desc = "Bore straight down", unlock = 38, cooldown = 40, color = C(90, 222, 255) },
}

-- Power-ups from treasure chests
Config.Powerups = {
	power = { name = "POWER x2", duration = 20, color = C(255, 110, 60) },
	frenzy = { name = "FRENZY", duration = 20, color = C(120, 200, 255) },
	lucky = { name = "COINS x2", duration = 25, color = C(255, 206, 60) },
}
Config.PowerupOrder = { "power", "frenzy", "lucky" }

-- Rebirth & gem perks (perks are permanent)
Config.Rebirth = { minDepth = 50 }
function Config.rebirthGems(depth)
	if depth < Config.Rebirth.minDepth then
		return 0
	end
	return math.floor(4 * (depth / Config.Rebirth.minDepth) ^ 1.8)
end

Config.Perks = {
	{ id = "coins", name = "GREED", desc = "+25% coins", color = C(255, 206, 60), letter = "$", baseCost = 2, growth = 1.55, max = 50 },
	{ id = "power", name = "STRENGTH", desc = "+20% damage", color = C(255, 110, 60), letter = "S", baseCost = 2, growth = 1.55, max = 50 },
	{ id = "haste", name = "HASTE", desc = "-6% skill cooldowns", color = C(120, 200, 255), letter = "H", baseCost = 4, growth = 1.8, max = 8 },
	{ id = "fortune", name = "FORTUNE", desc = "+2% lucky drop chance", color = C(90, 230, 140), letter = "F", baseCost = 3, growth = 1.7, max = 10 },
	{ id = "headstart", name = "HEAD START", desc = "Start each rebirth with coins", color = C(204, 122, 255), letter = "+", baseCost = 3, growth = 1.9, max = 10 },
}

-- Monetization. Put your real IDs here after creating them on the Creator Dashboard.
-- An id of 0 shows the item as "SOON" and it can't be bought.
Config.GamePasses = {
	{ key = "x2coins", id = 0, name = "2X COINS", desc = "Double coins forever" },
	{ key = "autodrop", id = 0, name = "AUTO DROP", desc = "Unlock auto-drop right away" },
	{ key = "extraballs", id = 0, name = "+3 BALLS", desc = "Three extra balls on the board" },
	{ key = "vip", id = 0, name = "VIP", desc = "x1.5 coins, +1 ball, gold chat tag" },
}
Config.Products = {
	{ key = "coins", id = 0, name = "COIN BAG", desc = "Big bag of coins (scales with progress)" },
	{ key = "gems", id = 0, name = "10 GEMS", desc = "Spend on permanent perks" },
	{ key = "cooldowns", id = 0, name = "RECHARGE", desc = "Reset all skill cooldowns" },
	{ key = "megarush", id = 0, name = "MEGA RUSH", desc = "x2 coins for 10 minutes" },
}

-- Optional sound asset ids, e.g. "rbxassetid://12345". Empty = silent.
Config.Sounds = {
	drop = "",
	hit = "",
	break_ = "",
	chest = "",
	buy = "",
	skill = "",
	depth = "",
}

-- Testing helpers (only apply inside Roblox Studio)
Config.Studio = {
	GrantAllPasses = false,
	StartCoins = 0,
}

return Config
