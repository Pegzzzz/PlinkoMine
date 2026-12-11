-- Plinko Miner: all game tuning lives here. Change numbers, not code.
--
-- Loop: pickaxes fall through a board of ore blocks. Blocks never break: every
-- hit knocks an ore nugget loose, which drops into the minecart below it.
-- Carts multiply what lands in them. Pickaxes wear out after a few hits; one
-- that survives to the bottom pays a haul bonus for everything it mined.
local C = Color3.fromRGB

local Config = {}

Config.Version = "0.4.0"
Config.DataStoreName = "PlinkoMine_v2"

-- Board geometry (design pixels; the UI scales it to the screen)
Config.Board = {
	W = 432,
	H = 720,
	DropY = 30,
	PickRadius = 7,
	NuggetSize = 10,
	Block = 24, -- block size (square)
	Gravity = 760,
	Rows = 12,
	Top = 92, -- y of the first block row
	RowGap = 40,
	Carts = 9,
	CartTop = 652, -- nuggets / pickaxes below this have landed
	DividerTop = 616,
	BossRow = 5, -- golem sits between rows 5 and 6, centre
	BossSize = 64,
}

-- Uploaded sprite ids ("rbxassetid://123"). Empty = drawn with coloured squares instead.
Config.Images = {
	bg_wall = "rbxassetid://135057671709242",
	cart_diamond = "rbxassetid://95557422269952",
	cart_gold = "rbxassetid://96695114341747",
	cart_iron = "rbxassetid://88757837065603",
	cart_stone = "rbxassetid://117567715714393",
	cart_wood = "rbxassetid://118369452562072",
	chest = "rbxassetid://135871090055541",
	golem = "rbxassetid://107075352480235",
	icon_carts = "rbxassetid://77481248636788",
	icon_coin = "rbxassetid://89530632271416",
	icon_daily = "rbxassetid://112847320002111",
	icon_dig = "rbxassetid://91828839668527",
	icon_gem = "rbxassetid://93333804578621",
	icon_goals = "rbxassetid://139703521599326",
	icon_help = "rbxassetid://87726681265228",
	icon_rebirth = "rbxassetid://92655522882987",
	icon_skills = "rbxassetid://79791763317515",
	icon_store = "rbxassetid://123088682549176",
	icon_trails = "rbxassetid://85865636140959",
	nugget = "rbxassetid://86390228370321",
	ore_amethyst = "rbxassetid://93433439047617",
	ore_coal = "rbxassetid://96717301791991",
	ore_copper = "rbxassetid://112284713756279",
	ore_diamond = "rbxassetid://118406268799365",
	ore_emerald = "rbxassetid://107180167876938",
	ore_gold = "rbxassetid://124677774772134",
	ore_iron = "rbxassetid://71928612515208",
	ore_mythril = "rbxassetid://125553713231869",
	ore_obsidian = "rbxassetid://122926457871996",
	ore_ruby = "rbxassetid://91859390622828",
	ore_sapphire = "rbxassetid://109458212277297",
	ore_starstone = "rbxassetid://139960781037788",
	ore_stone = "rbxassetid://123601400356169",
	ore_voidcrystal = "rbxassetid://106737278389730",
	pick_cosmic = "rbxassetid://101760979169561",
	pick_diamond = "rbxassetid://79030282249786",
	pick_golden = "rbxassetid://106018040204658",
	pick_iron = "rbxassetid://112941444875028",
	pick_mythril = "rbxassetid://74773227807187",
	pick_starforged = "rbxassetid://138221350436034",
	pick_stone = "rbxassetid://99268854170931",
	pick_wooden = "rbxassetid://106870821155643",
	skill_drill = "rbxassetid://91211089221806",
	skill_goldrush = "rbxassetid://76048767678009",
	skill_multiball = "rbxassetid://105471554621289",
	skill_tnt = "rbxassetid://118329172354389",
}

-- Ores, from worst to best. hard = pickaxe tier needed to mine it.
-- A block too hard for your pickaxe only gives stone.
Config.Ores = {
	{ id = "stone", name = "Stone", value = 1, hard = 0, color = C(150, 150, 156) },
	{ id = "coal", name = "Coal", value = 3, hard = 0, color = C(70, 70, 80) },
	{ id = "copper", name = "Copper", value = 7, hard = 1, color = C(232, 128, 70) },
	{ id = "iron", name = "Iron", value = 16, hard = 1, color = C(226, 190, 164) },
	{ id = "gold", name = "Gold", value = 40, hard = 2, color = C(255, 212, 50) },
	{ id = "sapphire", name = "Sapphire", value = 95, hard = 2, color = C(70, 120, 255) },
	{ id = "ruby", name = "Ruby", value = 230, hard = 3, color = C(240, 40, 76) },
	{ id = "emerald", name = "Emerald", value = 520, hard = 3, color = C(50, 220, 110) },
	{ id = "diamond", name = "Diamond", value = 1200, hard = 4, color = C(100, 240, 240) },
	{ id = "amethyst", name = "Amethyst", value = 2800, hard = 4, color = C(180, 100, 250) },
	{ id = "obsidian", name = "Obsidian", value = 6500, hard = 5, color = C(130, 80, 210) },
	{ id = "mythril", name = "Mythril", value = 15000, hard = 5, color = C(210, 150, 255) },
	{ id = "starstone", name = "Starstone", value = 36000, hard = 6, color = C(255, 244, 170) },
	{ id = "voidcrystal", name = "Void Crystal", value = 90000, hard = 7, color = C(255, 60, 220) },
}

-- Pickaxe tiers (bought in the shop). Tier n mines ores with hard <= n.
-- power = damage to the boss golem per hit.
Config.Pickaxes = {
	{ name = "WOODEN", cost = 0, power = 1 },
	{ name = "STONE", cost = 300, power = 3 },
	{ name = "IRON", cost = 5000, power = 8 },
	{ name = "GOLDEN", cost = 400000, power = 22 },
	{ name = "DIAMOND", cost = 3e+07, power = 60 },
	{ name = "MYTHRIL", cost = 2e+09, power = 170 },
	{ name = "STARFORGED", cost = 1.2e+11, power = 480 },
	{ name = "COSMIC", cost = 8e+12, power = 1400 },
}

-- Zones. Dig deeper (coins) -> a golem blocks the board -> break it -> new zone.
-- maxOre = best ore that can appear here. mult = value multiplier for every nugget.
Config.Zones = {
	{ name = "SHALLOW MINE", maxOre = 5, mult = 1, digCost = 0, golemHp = 0, tint = C(140, 130, 120), sky = C(40, 34, 30), ambient = "dust", amb = C(200, 180, 150) },
	{ name = "DEEP CAVERNS", maxOre = 6, mult = 2, digCost = 3000, golemHp = 120, tint = C(110, 115, 135), sky = C(24, 26, 40), ambient = "dust", amb = C(180, 190, 220) },
	{ name = "FROZEN DEPTHS", maxOre = 7, mult = 4, digCost = 120000, golemHp = 900, tint = C(130, 175, 210), sky = C(18, 34, 56), ambient = "snow", amb = C(230, 245, 255) },
	{ name = "CRYSTAL GROTTO", maxOre = 8, mult = 8, digCost = 5e+06, golemHp = 6000, tint = C(150, 110, 200), sky = C(30, 16, 50), ambient = "sparkle", amb = C(170, 240, 255) },
	{ name = "MAGMA VEINS", maxOre = 9, mult = 16, digCost = 2e+08, golemHp = 40000, tint = C(200, 90, 60), sky = C(50, 12, 10), ambient = "ember", amb = C(255, 140, 50) },
	{ name = "FUNGAL HOLLOW", maxOre = 10, mult = 32, digCost = 8e+09, golemHp = 250000, tint = C(80, 170, 140), sky = C(10, 34, 30), ambient = "spore", amb = C(140, 255, 200) },
	{ name = "ANCIENT RUINS", maxOre = 11, mult = 64, digCost = 3.2e+11, golemHp = 1.6e+06, tint = C(200, 170, 110), sky = C(44, 32, 16), ambient = "sand", amb = C(255, 220, 150) },
	{ name = "THE CORE", maxOre = 12, mult = 128, digCost = 1.3e+13, golemHp = 1e+07, tint = C(230, 120, 50), sky = C(60, 20, 4), ambient = "ember", amb = C(255, 230, 120) },
	{ name = "THE VOID", maxOre = 13, mult = 256, digCost = 5e+14, golemHp = 6e+07, tint = C(120, 80, 170), sky = C(12, 6, 24), ambient = "star", amb = C(220, 180, 255) },
	{ name = "COSMOS", maxOre = 14, mult = 512, digCost = 2e+16, golemHp = 4e+08, tint = C(90, 90, 160), sky = C(4, 4, 14), ambient = "star", amb = C(255, 255, 255) },
}
function Config.golemGems(zone)
	return 2 + zone
end

-- Coin upgrades (reset on rebirth). cost = baseCost * growth ^ level
Config.Upgrades = {
	{ id = "durability", name = "DURABILITY", desc = "Hits before a pickaxe breaks", icon = "pick_iron", baseCost = 30, growth = 1.8, max = 40 },
	{ id = "veins", name = "ORE VEINS", desc = "Turn more stone into ore", icon = "ore_coal", baseCost = 15, growth = 1.5, max = 32 },
	{ id = "prospect", name = "PROSPECTING", desc = "Ore veins get richer", icon = "ore_gold", baseCost = 60, growth = 1.75, max = 45 },
	{ id = "balls", name = "MORE PICKAXES", desc = "Pickaxes falling at once", icon = "skill_multiball", baseCost = 100, growth = 4, max = 8 },
	{ id = "speed", name = "DROP SPEED", desc = "Time between drops", icon = "icon_skills", baseCost = 50, growth = 1.9, max = 20 },
	{ id = "fortune", name = "FORTUNE", desc = "Chance of a double nugget", icon = "ore_emerald", baseCost = 250, growth = 1.85, max = 25 },
	{ id = "haul", name = "HAUL BONUS", desc = "A pickaxe that reaches a cart pays again", icon = "icon_carts", baseCost = 800, growth = 1.9, max = 30 },
	{ id = "combo", name = "COMBO", desc = "Fast catches build a coin combo", icon = "icon_trails", baseCost = 1500, growth = 1.9, max = 20 },
	{ id = "blast", name = "BLAST", desc = "Chance a hit knocks nearby blocks too", icon = "skill_tnt", baseCost = 5000, growth = 2, max = 20 },
	{ id = "treasure", name = "TREASURE", desc = "Treasure chests appear more often", icon = "chest", baseCost = 3000, growth = 2, max = 15 },
}

-- Minecarts: each one is upgraded on its own (tap a cart).
-- Edge carts are hard to reach, so each level gives them more.
Config.Carts = {
	max = 60,
	-- multiplier gained per level, by distance from the centre cart (0..4)
	step = { 0.1, 0.15, 0.25, 0.4, 0.6 },
	baseCost = 50,
	growth = 1.75,
	-- edge carts cost a little more per level
	costByEdge = { 1, 1.15, 1.35, 1.6, 2 },
}

-- Active skills: unlocked by reaching a zone (kept through rebirth). Upgrade with gems.
Config.Skills = {
	{ id = "multiball", name = "PICKAXE RAIN", desc = "Drop a burst of pickaxes", unlock = 2, cooldown = 25, color = C(220, 225, 240), maxLevel = 10, upBase = 2, upGrowth = 1.5 },
	{ id = "tnt", name = "DYNAMITE", desc = "Next pickaxes explode", unlock = 3, cooldown = 30, color = C(232, 64, 60), maxLevel = 10, upBase = 3, upGrowth = 1.5 },
	{ id = "goldrush", name = "GOLD RUSH", desc = "x2 coins for a while", unlock = 4, cooldown = 60, color = C(255, 206, 60), maxLevel = 10, upBase = 4, upGrowth = 1.5 },
	{ id = "drill", name = "DRILL", desc = "Grinds straight down, never breaks", unlock = 5, cooldown = 40, color = C(90, 222, 255), maxLevel = 10, upBase = 5, upGrowth = 1.5 },
}

-- Treasure chests pop up on a random block; hit one to open it.
Config.Chest = { every = 40, minEvery = 10 }
Config.Powerups = {
	power = { name = "DOUBLE NUGGETS", duration = 20, color = C(255, 110, 60) },
	frenzy = { name = "FRENZY", duration = 20, color = C(120, 200, 255) },
	lucky = { name = "COINS x2", duration = 25, color = C(255, 206, 60) },
}
Config.PowerupOrder = { "power", "frenzy", "lucky" }

-- Rebirth: needs zone `minZone`. Gems grow with the cube root of coins earned this run,
-- so going further always pays more (but with diminishing returns).
Config.Rebirth = { minZone = 3, gemScale = 3, coinUnit = 1e5 }
function Config.rebirthGems(zone, runCoins)
	if zone < Config.Rebirth.minZone then
		return 0
	end
	return math.max(1, math.floor(Config.Rebirth.gemScale * ((runCoins or 0) / Config.Rebirth.coinUnit) ^ (1 / 3)))
end

Config.Perks = {
	{ id = "coins", name = "GREED", desc = "+15% coins", icon = "icon_coin", baseCost = 2, growth = 1.6, max = 60 },
	{ id = "power", name = "STRENGTH", desc = "+25% golem damage", icon = "pick_stone", baseCost = 2, growth = 1.6, max = 40 },
	{ id = "gemboost", name = "GEM HUNTER", desc = "+15% gems from all sources", icon = "icon_gem", baseCost = 5, growth = 1.7, max = 20 },
	{ id = "veinstart", name = "OLD VEINS", desc = "Start each rebirth with +3 veins", icon = "ore_iron", baseCost = 3, growth = 1.8, max = 10 },
	{ id = "cartstart", name = "OILED CARTS", desc = "+10% to every cart, forever", icon = "icon_carts", baseCost = 3, growth = 1.6, max = 30 },
	{ id = "haste", name = "HASTE", desc = "-6% skill cooldowns", icon = "icon_skills", baseCost = 4, growth = 1.8, max = 8 },
	{ id = "duration", name = "LINGER", desc = "+15% power-up & rush time", icon = "icon_daily", baseCost = 4, growth = 1.7, max = 10 },
	{ id = "wisdom", name = "WISDOM", desc = "+25% XP", icon = "icon_goals", baseCost = 3, growth = 1.6, max = 20 },
	{ id = "offline", name = "IDLE MINER", desc = "+1h offline earnings, more coins", icon = "icon_dig", baseCost = 5, growth = 1.8, max = 10 },
	{ id = "headstart", name = "HEAD START", desc = "Start each rebirth with coins", icon = "icon_store", baseCost = 3, growth = 1.9, max = 10 },
	{ id = "autobuy", name = "AUTO BUY", desc = "Unlock automatic upgrades", icon = "icon_rebirth", baseCost = 12, growth = 1, max = 1 },
}

-- Player level (permanent). Each level: +2% coins. Every 5 levels: bonus gems.
Config.Level = { coinBonus = 0.02, gemsEvery = 5, gemsAmount = 2 }
function Config.xpForLevel(level)
	return math.floor(40 * level ^ 1.6 + 30)
end
function Config.xpForNugget(zone)
	return zone
end

-- Daily streak: come back each day. Missing a single day doesn't reset it.
Config.Daily = {
	gems = { 2, 2, 3, 3, 4, 5, 12 }, -- day 1..7, then repeats with +1 per week
	coinMinutes = 5, -- also pays this many minutes of your recent earnings
}

-- Pickaxe trails. Every one you own adds +3% coins (collection bonus).
-- unlock: { kind = "default" | "gems" | "level" | "zone" | "rebirth" | "pass" | "goal", value = ... }
Config.Skins = {
	{ id = "classic", name = "DUST", trail = "square", trailColor = C(200, 200, 210), unlock = { kind = "default" } },
	{ id = "ember", name = "EMBER", trail = "flame", trailColor = C(255, 140, 40), unlock = { kind = "level", value = 5 } },
	{ id = "slime", name = "SLIME", trail = "drip", trailColor = C(90, 220, 90), unlock = { kind = "gems", value = 5 } },
	{ id = "frost", name = "FROST", trail = "spark", trailColor = C(220, 245, 255), unlock = { kind = "zone", value = 3 } },
	{ id = "blood", name = "REDSTONE", trail = "square", trailColor = C(230, 40, 40), unlock = { kind = "rebirth", value = 1 } },
	{ id = "nugget", name = "GOLD DUST", trail = "spark", trailColor = C(255, 220, 90), unlock = { kind = "zone", value = 4 } },
	{ id = "crystal", name = "CRYSTAL", trail = "spark", trailColor = C(200, 160, 255), unlock = { kind = "gems", value = 20 } },
	{ id = "toxic", name = "TOXIC", trail = "drip", trailColor = C(140, 255, 120), unlock = { kind = "zone", value = 6 } },
	{ id = "magma", name = "MAGMA", trail = "flame", trailColor = C(255, 90, 20), unlock = { kind = "goal", value = "golems_3" } },
	{ id = "galaxy", name = "GALAXY", trail = "star", trailColor = C(200, 160, 255), unlock = { kind = "rebirth", value = 5 } },
	{ id = "rainbow", name = "RAINBOW", trail = "rainbow", trailColor = C(255, 255, 255), unlock = { kind = "level", value = 40 } },
	{ id = "void", name = "VOID", trail = "star", trailColor = C(255, 60, 220), unlock = { kind = "zone", value = 9 } },
	{ id = "crown", name = "ROYAL", trail = "spark", trailColor = C(255, 230, 120), unlock = { kind = "pass", value = "vip" } },
}
Config.SkinCollectionBonus = 0.03

-- Goals (achievements). Rewards are gems.
Config.Goals = {
	{ stat = "mined", name = "MINER", desc = "Mine %s nuggets", goals = { 200, 2000, 20000, 200000, 2000000 } },
	{ stat = "zone", name = "DEEP DIVER", desc = "Reach zone %s", goals = { 2, 3, 5, 7, 10 } },
	{ stat = "rebirths", name = "REBORN", desc = "Rebirth %s times", goals = { 1, 3, 5, 10, 25 } },
	{ stat = "chests", name = "TREASURE HUNTER", desc = "Open %s chests", goals = { 5, 25, 100, 400 } },
	{ stat = "golems", name = "GOLEM SMASHER", desc = "Smash %s golems", goals = { 1, 3, 10, 30 } },
	{ stat = "hauls", name = "SURVIVOR", desc = "Land %s pickaxes in carts", goals = { 10, 100, 1000, 10000 } },
	{ stat = "skills", name = "SKILLFUL", desc = "Use skills %s times", goals = { 10, 50, 250, 1000 } },
	{ stat = "level", name = "VETERAN", desc = "Reach level %s", goals = { 10, 25, 50, 75, 100 } },
}
function Config.goalReward(tier)
	return 2 + tier * 3
end

-- Combo: nuggets landing within `window` seconds of each other build a combo.
Config.Combo = { window = 1.0, perCatch = 0.01 }

-- Monetization. Put your real IDs here after creating them on the Creator Dashboard.
-- An id of 0 shows the item as "SOON" and it can't be bought.
Config.GamePasses = {
	{ key = "x2coins", id = 0, name = "2X COINS", desc = "Double coins forever" },
	{ key = "autodrop", id = 0, name = "AUTO DROP", desc = "Auto-drop from the start" },
	{ key = "extraballs", id = 0, name = "+2 PICKAXES", desc = "Two extra pickaxes on the board" },
	{ key = "vip", id = 0, name = "VIP", desc = "x1.5 coins, ROYAL trail, chat tag" },
	{ key = "x2gems", id = 0, name = "2X GEMS", desc = "Double gems from everything" },
}
Config.Products = {
	{ key = "coins", id = 0, name = "COIN BAG", desc = "Coins (scales with progress)" },
	{ key = "gems", id = 0, name = "25 GEMS", desc = "Spend on perks, skills & trails" },
	{ key = "cooldowns", id = 0, name = "RECHARGE", desc = "Reset all skill cooldowns" },
	{ key = "megarush", id = 0, name = "MEGA RUSH", desc = "x2 coins for 10 minutes" },
}

-- Optional sound asset ids, e.g. "rbxassetid://12345". Empty = silent.
Config.Sounds = { drop = "", hit = "", nugget = "", chest = "", buy = "", skill = "", zone = "", levelup = "", golem = "", shatter = "" }

-- Testing helpers (only apply inside Roblox Studio)
Config.Studio = { GrantAllPasses = false, StartCoins = 0 }

return Config
