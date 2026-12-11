-- Plinko Mine: all game tuning lives here. Change numbers, not code.
local C = Color3.fromRGB

local Config = {}

Config.Version = "0.2.0"
Config.DataStoreName = "PlinkoMine_v1"

-- Board geometry (logical pixels; the UI scales to the screen)
-- Pegs are ores. Pickaxes fall through them, break them, and the ore chunks
-- tumble into minecarts at the bottom that multiply their value.
Config.Board = {
	W = 360,
	H = 640,
	DropY = 24,
	PickRadius = 8, -- collision radius of a falling pickaxe
	ChunkRadius = 5,
	OreRadius = 15,
	Gravity = 820,
	PegRows = 10,
	PegTop = 78,
	PegSpacingY = 46,
	Carts = 7,
	CartTop = 566,
	DividerTop = 548,
	BossRow = 4, -- the boss sits in the middle of this row
	BossRadius = 30,
}

-- Minecart multipliers, left to right (outer carts are harder to reach)
Config.CartMults = { 8, 3, 1.5, 1, 1.5, 3, 8 }

-- Ores needed to dig one level deeper
function Config.depthQuota(depth)
	return 25 + math.floor(depth * 4)
end

-- Uploaded sprite ids ("rbxassetid://123"). Empty = drawn with coloured shapes instead.
Config.Images = {
	bg_cave = "rbxassetid://92142462384231",
	cart_diamond = "rbxassetid://104823351584121",
	cart_gold = "rbxassetid://86718522362296",
	cart_iron = "rbxassetid://93055857373967",
	cart_ruby = "rbxassetid://86391869771790",
	cart_wood = "rbxassetid://70821199400244",
	icon_coin = "rbxassetid://70994810178152",
	icon_gem = "rbxassetid://88178360855603",
	ore_amethyst = "rbxassetid://116418012873068",
	ore_boss = "rbxassetid://84405553614731",
	ore_chest = "rbxassetid://86403984531977",
	ore_coal = "rbxassetid://100810278008757",
	ore_copper = "rbxassetid://104874221490281",
	ore_diamond = "rbxassetid://132577138525777",
	ore_dirt = "rbxassetid://97143264463886",
	ore_emerald = "rbxassetid://108551682393834",
	ore_gold = "rbxassetid://133139006637518",
	ore_iron = "rbxassetid://102449088895108",
	ore_mythril = "rbxassetid://129264295804055",
	ore_obsidian = "rbxassetid://89138833737401",
	ore_ruby = "rbxassetid://113621860858556",
	ore_sapphire = "rbxassetid://89022519282341",
	ore_starstone = "rbxassetid://136841331755491",
	ore_stone = "rbxassetid://75412696767712",
	ore_topaz = "rbxassetid://91883750344827",
	ore_voidcrystal = "rbxassetid://102581421897084",
	pick_cosmic = "rbxassetid://101846650087448",
	pick_diamond = "rbxassetid://127297358107151",
	pick_golden = "rbxassetid://93430319348778",
	pick_iron = "rbxassetid://89505569583438",
	pick_mythril = "rbxassetid://79237170020630",
	pick_starforged = "rbxassetid://79003456957659",
	pick_stone = "rbxassetid://139875021250545",
	pick_wooden = "rbxassetid://89240987248197",
}

-- How fast blocks get tougher / richer with depth (per row)
Config.HpGrowth = 1.11
Config.ValueGrowth = 1.05

-- Zones: base rock colour, background, sky tint and ambient particles change as you dig.
-- ambient: "dust" | "snow" | "sparkle" | "ember" | "spore" | "sand" | "star"
Config.Layers = {
	{ from = 0, name = "TOPSOIL", base = C(122, 82, 48), dark = C(34, 22, 16), sky = C(70, 46, 110), ambient = "dust", amb = C(200, 170, 130) },
	{ from = 15, name = "STONE CAVERNS", base = C(104, 104, 118), dark = C(26, 26, 36), sky = C(52, 44, 96), ambient = "dust", amb = C(180, 180, 200) },
	{ from = 30, name = "FROZEN DEPTHS", base = C(120, 170, 210), dark = C(18, 34, 56), sky = C(40, 70, 120), ambient = "snow", amb = C(230, 245, 255) },
	{ from = 50, name = "CRYSTAL GROTTO", base = C(96, 70, 140), dark = C(22, 12, 40), sky = C(70, 36, 120), ambient = "sparkle", amb = C(160, 240, 255) },
	{ from = 75, name = "MAGMA VEINS", base = C(112, 46, 40), dark = C(38, 10, 12), sky = C(110, 34, 30), ambient = "ember", amb = C(255, 140, 50) },
	{ from = 100, name = "FUNGAL HOLLOW", base = C(52, 96, 88), dark = C(10, 28, 26), sky = C(30, 80, 76), ambient = "spore", amb = C(140, 255, 200) },
	{ from = 130, name = "ANCIENT RUINS", base = C(170, 140, 90), dark = C(40, 30, 16), sky = C(110, 80, 40), ambient = "sand", amb = C(255, 220, 150) },
	{ from = 165, name = "THE CORE", base = C(150, 70, 30), dark = C(50, 16, 4), sky = C(160, 70, 20), ambient = "ember", amb = C(255, 230, 120) },
	{ from = 200, name = "THE VOID", base = C(56, 32, 86), dark = C(12, 6, 24), sky = C(30, 14, 60), ambient = "star", amb = C(220, 180, 255) },
	{ from = 260, name = "COSMOS", base = C(30, 30, 70), dark = C(4, 4, 14), sky = C(14, 10, 40), ambient = "star", amb = C(255, 255, 255) },
}

-- Ores. hp/value are at depth 0 and grow with depth.
-- plain = no specks. useLayer = take colour from current zone.
-- fade = weight halves every `fade` rows after `from`.
Config.Ores = {
	{ id = "dirt", name = "Dirt", plain = true, color = C(122, 82, 48), hp = 2, value = 1, from = 0, weight = 100, fade = 16 },
	{ id = "stone", name = "Stone", plain = true, useLayer = true, hp = 4, value = 2, from = 3, weight = 90, fade = 80 },
	{ id = "coal", name = "Coal", speck = C(30, 28, 34), hp = 5, value = 4, from = 1, weight = 28, fade = 90 },
	{ id = "copper", name = "Copper", speck = C(226, 124, 66), hp = 8, value = 9, from = 6, weight = 20, fade = 140 },
	{ id = "iron", name = "Iron", speck = C(230, 206, 186), hp = 14, value = 18, from = 14, weight = 16, fade = 160 },
	{ id = "topaz", name = "Topaz", speck = C(255, 170, 40), hp = 18, value = 28, from = 20, weight = 12 },
	{ id = "gold", name = "Gold", speck = C(255, 206, 60), hp = 22, value = 40, from = 24, weight = 11 },
	{ id = "sapphire", name = "Sapphire", speck = C(60, 110, 255), hp = 28, value = 60, from = 32, weight = 9 },
	{ id = "ruby", name = "Ruby", speck = C(232, 42, 74), hp = 35, value = 85, from = 40, weight = 8 },
	{ id = "amethyst", name = "Amethyst", speck = C(180, 90, 255), hp = 42, value = 115, from = 48, weight = 7 },
	{ id = "emerald", name = "Emerald", speck = C(62, 222, 112), hp = 50, value = 160, from = 56, weight = 6 },
	{ id = "diamond", name = "Diamond", speck = C(112, 232, 255), hp = 80, value = 320, from = 75, weight = 4.5 },
	{ id = "obsidian", name = "Obsidian", speck = C(70, 30, 110), hp = 110, value = 480, from = 90, weight = 4 },
	{ id = "mythril", name = "Mythril", speck = C(204, 122, 255), hp = 130, value = 700, from = 110, weight = 3.5 },
	{ id = "starstone", name = "Starstone", speck = C(255, 250, 200), hp = 200, value = 1300, from = 150, weight = 3 },
	{ id = "voidcrystal", name = "Void Crystal", speck = C(255, 60, 220), hp = 320, value = 2600, from = 210, weight = 2.5 },
	{ id = "chest", name = "Treasure", chest = true, color = C(146, 90, 42), speck = C(255, 206, 60), hp = 6, value = 30, from = 4, weight = 1.4 },
}

-- Boss golems: every `every` depth a boss blocks the way until you break it.
Config.Boss = {
	every = 25,
	hpMult = 60, -- x stone hp at that depth
	valueMult = 150, -- x stone value at that depth
	color = C(160, 40, 120),
	speck = C(255, 70, 160),
}
function Config.bossGems(row)
	return 2 + math.floor(row / 25)
end

-- Coin upgrades (reset on rebirth)
Config.Upgrades = {
	{ id = "pickaxe", name = "PICKAXE POWER", desc = "Damage per hit", color = C(255, 200, 40), letter = "P", baseCost = 15, growth = 1.33, max = 250 },
	{ id = "durability", name = "DURABILITY", desc = "Hits before a pickaxe breaks", color = C(120, 230, 90), letter = "D", baseCost = 60, growth = 1.85, max = 40 },
	{ id = "balls", name = "PICKAXES", desc = "Pickaxes falling at once", color = C(90, 200, 255), letter = "#", baseCost = 120, growth = 2.7, max = 11 },
	{ id = "speed", name = "DROP SPEED", desc = "Time between drops", color = C(80, 160, 255), letter = "S", baseCost = 40, growth = 1.55, max = 25 },
	{ id = "value", name = "ORE VALUE", desc = "Coins from every ore", color = C(255, 170, 30), letter = "$", baseCost = 60, growth = 1.4, max = 250 },
	{ id = "carts", name = "CART BOOST", desc = "Bigger minecart multipliers", color = C(240, 60, 90), letter = "C", baseCost = 200, growth = 1.65, max = 50 },
	{ id = "haul", name = "HAUL BONUS", desc = "Pickaxe that lands pays its haul", color = C(255, 120, 200), letter = "H", baseCost = 500, growth = 1.75, max = 40 },
	{ id = "regrowth", name = "ORE REGROWTH", desc = "Broken ores grow back faster", color = C(60, 220, 140), letter = "R", baseCost = 200, growth = 1.6, max = 25 },
	{ id = "crit", name = "CRITICAL", desc = "Chance to hit for x3", color = C(255, 70, 70), letter = "!", baseCost = 250, growth = 1.6, max = 25 },
	{ id = "combo", name = "COMBO", desc = "Fast catches build a coin combo", color = C(255, 110, 230), letter = "X", baseCost = 400, growth = 1.6, max = 25 },
	{ id = "luck", name = "LUCK", desc = "Chance of x2 / x5 ore", color = C(90, 255, 120), letter = "L", baseCost = 300, growth = 1.65, max = 25 },
	{ id = "blast", name = "BLAST", desc = "Chance a hit explodes nearby ores", color = C(255, 120, 40), letter = "B", baseCost = 1500, growth = 1.85, max = 20 },
	{ id = "treasure", name = "TREASURE", desc = "More treasure chests", color = C(200, 130, 60), letter = "T", baseCost = 600, growth = 1.9, max = 15 },
}

Config.PickaxeTiers = {
	{ level = 0, name = "WOODEN" },
	{ level = 10, name = "STONE" },
	{ level = 25, name = "IRON" },
	{ level = 45, name = "GOLDEN" },
	{ level = 70, name = "DIAMOND" },
	{ level = 100, name = "MYTHRIL" },
	{ level = 140, name = "STARFORGED" },
	{ level = 190, name = "COSMIC" },
}

-- Active skills (unlock by best depth ever; kept through rebirth). Upgrade with gems.
Config.Skills = {
	{ id = "multiball", name = "PICKAXE RAIN", desc = "Drop a burst of pickaxes", unlock = 5, cooldown = 25, color = C(220, 225, 240), maxLevel = 10, upBase = 2, upGrowth = 1.5 },
	{ id = "tnt", name = "DYNAMITE", desc = "Next pickaxes explode", unlock = 12, cooldown = 30, color = C(232, 64, 60), maxLevel = 10, upBase = 3, upGrowth = 1.5 },
	{ id = "goldrush", name = "GOLD RUSH", desc = "x2 coins for a while", unlock = 25, cooldown = 60, duration = 15, color = C(255, 206, 60), maxLevel = 10, upBase = 4, upGrowth = 1.5 },
	{ id = "drill", name = "DRILL", desc = "Smash straight down", unlock = 38, cooldown = 40, color = C(90, 222, 255), maxLevel = 10, upBase = 5, upGrowth = 1.5 },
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
	{ id = "coins", name = "GREED", desc = "+25% coins", color = C(255, 206, 60), letter = "$", baseCost = 2, growth = 1.55, max = 60 },
	{ id = "power", name = "STRENGTH", desc = "+20% damage", color = C(255, 110, 60), letter = "S", baseCost = 2, growth = 1.55, max = 60 },
	{ id = "gemboost", name = "GEM HUNTER", desc = "+15% gems from all sources", color = C(255, 92, 186), letter = "G", baseCost = 5, growth = 1.7, max = 20 },
	{ id = "deepstart", name = "DEEP START", desc = "Rebirth starts 5 rows deeper", color = C(120, 170, 210), letter = "V", baseCost = 6, growth = 1.9, max = 8 },
	{ id = "haste", name = "HASTE", desc = "-6% skill cooldowns", color = C(120, 200, 255), letter = "H", baseCost = 4, growth = 1.8, max = 8 },
	{ id = "duration", name = "LINGER", desc = "+15% power-up & rush time", color = C(255, 180, 90), letter = "L", baseCost = 4, growth = 1.7, max = 10 },
	{ id = "fortune", name = "FORTUNE", desc = "+2% lucky drop chance", color = C(90, 230, 140), letter = "F", baseCost = 3, growth = 1.7, max = 10 },
	{ id = "wisdom", name = "WISDOM", desc = "+25% XP", color = C(160, 140, 255), letter = "W", baseCost = 3, growth = 1.6, max = 20 },
	{ id = "offline", name = "IDLE MINER", desc = "+1h offline earnings, more coins", color = C(150, 150, 170), letter = "Z", baseCost = 5, growth = 1.8, max = 10 },
	{ id = "headstart", name = "HEAD START", desc = "Start each rebirth with coins", color = C(204, 122, 255), letter = "+", baseCost = 3, growth = 1.9, max = 10 },
	{ id = "autobuy", name = "AUTO BUY", desc = "Unlock automatic upgrades", color = C(84, 214, 92), letter = "A", baseCost = 15, growth = 1, max = 1 },
}

-- Player level (permanent). Each level: +2% coins. Every 5 levels: bonus gems.
Config.Level = {
	coinBonus = 0.02,
	gemsEvery = 5,
	gemsAmount = 2,
}
function Config.xpForLevel(level)
	return math.floor(30 * level ^ 1.55 + 20)
end
function Config.xpForBlock(row)
	return 1 + math.floor(row / 8)
end

-- Pickaxe trails ("skins"). Every one you own adds +3% coins (collection bonus).
-- unlock: { kind = "default" | "gems" | "level" | "depth" | "rebirth" | "pass" | "goal", value = ... }
-- dots: detail pixels {x, y, w, h, color} on a 14x14 ball. trail: "square" | "spark" | "rainbow" | "drip" | "flame" | "star"
Config.Skins = {
	{ id = "classic", name = "CLASSIC", body = C(226, 230, 244), outline = C(10, 8, 18), dots = { { 2, 2, 4, 4, C(255, 255, 255) } }, trail = "square", trailColor = C(226, 230, 244), unlock = { kind = "default" } },
	{ id = "ember", name = "EMBER", body = C(255, 120, 40), outline = C(90, 20, 10), dots = { { 2, 2, 4, 4, C(255, 230, 120) }, { 8, 8, 4, 4, C(200, 50, 20) } }, trail = "flame", trailColor = C(255, 140, 40), unlock = { kind = "level", value = 5 } },
	{ id = "slime", name = "SLIME", body = C(90, 220, 90), outline = C(20, 70, 20), dots = { { 2, 2, 4, 4, C(200, 255, 200) }, { 9, 6, 2, 2, C(40, 140, 40) } }, trail = "drip", trailColor = C(90, 220, 90), unlock = { kind = "gems", value = 5 } },
	{ id = "frost", name = "FROSTBITE", body = C(170, 225, 255), outline = C(30, 70, 120), dots = { { 2, 2, 4, 4, C(255, 255, 255) }, { 6, 6, 2, 2, C(255, 255, 255) }, { 10, 4, 2, 2, C(90, 160, 230) } }, trail = "spark", trailColor = C(220, 245, 255), unlock = { kind = "depth", value = 30 } },
	{ id = "eyeball", name = "EYEBALL", body = C(245, 240, 235), outline = C(120, 20, 30), dots = { { 4, 4, 6, 6, C(60, 120, 220) }, { 6, 6, 2, 2, C(10, 10, 10) }, { 2, 10, 2, 2, C(220, 40, 40) } }, trail = "square", trailColor = C(220, 60, 60), unlock = { kind = "rebirth", value = 1 } },
	{ id = "nugget", name = "GOLD NUGGET", body = C(255, 206, 60), outline = C(120, 80, 10), dots = { { 2, 2, 4, 4, C(255, 250, 200) }, { 8, 8, 4, 2, C(200, 140, 20) } }, trail = "spark", trailColor = C(255, 220, 90), unlock = { kind = "depth", value = 75 } },
	{ id = "crystal", name = "CRYSTAL", body = C(160, 240, 255), outline = C(60, 40, 140), dots = { { 2, 2, 4, 4, C(255, 255, 255) }, { 8, 2, 4, 8, C(200, 140, 255) } }, trail = "spark", trailColor = C(200, 160, 255), unlock = { kind = "gems", value = 20 } },
	{ id = "skull", name = "PIXEL SKULL", body = C(235, 230, 215), outline = C(20, 20, 20), dots = { { 3, 4, 3, 3, C(20, 20, 20) }, { 8, 4, 3, 3, C(20, 20, 20) }, { 5, 10, 4, 2, C(20, 20, 20) } }, trail = "square", trailColor = C(140, 255, 120), unlock = { kind = "depth", value = 120 } },
	{ id = "magma", name = "MAGMA CORE", body = C(60, 20, 20), outline = C(255, 120, 30), dots = { { 3, 3, 2, 6, C(255, 140, 30) }, { 7, 6, 4, 2, C(255, 200, 60) } }, trail = "flame", trailColor = C(255, 90, 20), unlock = { kind = "goal", value = "bosses_3" } },
	{ id = "galaxy", name = "GALAXY", body = C(60, 30, 120), outline = C(10, 4, 30), dots = { { 3, 3, 2, 2, C(255, 255, 255) }, { 9, 5, 2, 2, C(255, 200, 255) }, { 5, 9, 2, 2, C(150, 220, 255) } }, trail = "star", trailColor = C(200, 160, 255), unlock = { kind = "rebirth", value = 5 } },
	{ id = "rainbow", name = "RAINBOW", body = C(255, 80, 80), outline = C(10, 8, 18), dots = { { 2, 2, 4, 4, C(255, 255, 255) } }, trail = "rainbow", trailColor = C(255, 255, 255), rainbow = true, unlock = { kind = "level", value = 40 } },
	{ id = "void", name = "VOID ORB", body = C(20, 0, 30), outline = C(255, 60, 220), dots = { { 5, 5, 4, 4, C(255, 60, 220) } }, trail = "star", trailColor = C(255, 60, 220), unlock = { kind = "depth", value = 200 } },
	{ id = "crown", name = "ROYAL", body = C(255, 206, 60), outline = C(120, 20, 120), dots = { { 2, 2, 2, 4, C(255, 60, 120) }, { 6, 2, 2, 4, C(80, 200, 255) }, { 10, 2, 2, 4, C(90, 230, 140) } }, trail = "spark", trailColor = C(255, 230, 120), unlock = { kind = "pass", value = "vip" } },
}
Config.SkinCollectionBonus = 0.03

-- Goals (achievements). Tiers are generated from `goals`. Rewards are gems.
Config.Goals = {
	{ stat = "mined", name = "MINER", desc = "Break %s blocks", goals = { 100, 1000, 5000, 25000, 100000, 500000 } },
	{ stat = "depth", name = "DEEP DIVER", desc = "Reach depth %s", goals = { 25, 50, 100, 150, 200, 300 } },
	{ stat = "rebirths", name = "REBORN", desc = "Rebirth %s times", goals = { 1, 3, 5, 10, 25, 50 } },
	{ stat = "chests", name = "TREASURE HUNTER", desc = "Open %s chests", goals = { 5, 25, 100, 400 } },
	{ stat = "bosses", name = "BOSS SLAYER", desc = "Defeat %s bosses", goals = { 1, 3, 10, 30, 100 } },
	{ stat = "lucky", name = "LUCKY STRIKE", desc = "Get %s lucky drops", goals = { 10, 100, 1000, 5000 } },
	{ stat = "skills", name = "SKILLFUL", desc = "Use skills %s times", goals = { 10, 50, 250, 1000 } },
	{ stat = "level", name = "VETERAN", desc = "Reach level %s", goals = { 10, 25, 50, 75, 100 } },
}
function Config.goalReward(tier)
	return 2 + tier * 3
end

-- Combo: breaks within `window` seconds of each other build a combo.
Config.Combo = { window = 1.2, perBreak = 0.02 }

-- Monetization. Put your real IDs here after creating them on the Creator Dashboard.
-- An id of 0 shows the item as "SOON" and it can't be bought.
Config.GamePasses = {
	{ key = "x2coins", id = 0, name = "2X COINS", desc = "Double coins forever" },
	{ key = "autodrop", id = 0, name = "AUTO DROP", desc = "Unlock auto-drop right away" },
	{ key = "extraballs", id = 0, name = "+3 BALLS", desc = "Three extra balls on the board" },
	{ key = "vip", id = 0, name = "VIP", desc = "x1.5 coins, +1 ball, ROYAL skin, chat tag" },
	{ key = "x2gems", id = 0, name = "2X GEMS", desc = "Double gems from everything" },
}
Config.Products = {
	{ key = "coins", id = 0, name = "COIN BAG", desc = "Big bag of coins (scales with progress)" },
	{ key = "gems", id = 0, name = "25 GEMS", desc = "Spend on perks, skills & skins" },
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
	levelup = "",
	boss = "",
}

-- Testing helpers (only apply inside Roblox Studio)
Config.Studio = {
	GrantAllPasses = false,
	StartCoins = 0,
}

return Config
