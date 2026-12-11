-- Plinko Miner: all game tuning lives here. Change numbers, not code.
--
-- Loop: pickaxes fall through a board of ore blocks. Blocks never break: every
-- hit knocks an ore nugget loose, which drops into the minecart below it.
-- Carts multiply what lands in them. Pickaxes wear out after a few hits; one
-- that survives to the bottom pays a haul bonus for everything it mined.
local C = Color3.fromRGB

local Config = {}

Config.Version = "0.10.0"
Config.DataStoreName = "PlinkoMine_v3"

-- Board geometry (design pixels; the UI scales it to the screen).
-- Classic plinko triangle: row r has r + 3 round ores, carts sit under the last row.
Config.Board = {
	W = 672,
	H = 740,
	DropY = 34,
	DropSpread = 44, -- you can aim this far either side of the centre
	PickRadius = 6,
	NuggetSize = 12,
	PegRadius = 10, -- round ores (collision; drawn a bit bigger)
	Gap = 48, -- distance between ores in a row (= cart width)
	Gravity = 1300,
	Rows = 12,
	Top = 104, -- y of the first row
	RowGap = 44,
	Carts = 13,
	CartTop = 680, -- nuggets / pickaxes below this have landed
	DividerTop = 636,
	BossRow = 5, -- golem sits between rows 5 and 6, centre
	BossSize = 76,
}

-- Uploaded sprite ids ("rbxassetid://123"). Empty = drawn with coloured squares instead.
Config.Images = {
	nug_goldbar = "rbxassetid://132951892831509",
	nug_candy = "rbxassetid://88353322542583",
	nug_cash = "rbxassetid://72409106499429",
	nug_gummy = "rbxassetid://86173503373833",
	nug_diamond = "rbxassetid://108216543250574",
	nug_tinyduck = "rbxassetid://132494576701373",
	nug_galaxy = "rbxassetid://119253492465248",
	nug_almond = "rbxassetid://94010513294310",
	nug_bananino = "rbxassetid://73368492669120",
	nug_pizza = "rbxassetid://135654701661465",
	relic_toaster = "rbxassetid://94252027596518",
	relic_spoon = "rbxassetid://71345051295084",
	relic_exitsign = "rbxassetid://78002561968844",
	relic_lamp = "rbxassetid://108407016232165",
	relic_croc = "rbxassetid://115434680857919",
	relic_sneaker = "rbxassetid://112095229172649",
	crate_golden = "rbxassetid://79163318674974",
	crate_void = "rbxassetid://74360392681733",
	crate_stardust = "rbxassetid://93854318653829",
	crate_vault = "rbxassetid://79919500202876",
	crate_backrooms = "rbxassetid://73952425284311",
	crate_brainrot = "rbxassetid://139415082399576",
	critter_banana = "rbxassetid://130137592226410",
	critter_rock = "rbxassetid://70905667970999",
	critter_cup = "rbxassetid://140348525556133",
	entity = "rbxassetid://139500170989493",
	bg_world_backrooms = "rbxassetid://95260649122770",
	bg_world_brainrot = "rbxassetid://100614952442813",
	relic_banana = "rbxassetid://85861124546937",
	relic_fish = "rbxassetid://86990832453679",
	relic_baguette = "rbxassetid://80942715202757",
	relic_candy = "rbxassetid://131099127655118",
	relic_bone = "rbxassetid://96508486500938",
	relic_cactus = "rbxassetid://98456287389316",
	relic_bolt = "rbxassetid://104639700870931",
	relic_crystal = "rbxassetid://86562168584557",
	relic_pizza = "rbxassetid://118496446384663",
	relic_fang = "rbxassetid://85344973251210",
	relic_frost = "rbxassetid://122424036026602",
	relic_drill = "rbxassetid://80768109225983",
	relic_galaxy = "rbxassetid://101106664996212",
	relic_phoenix = "rbxassetid://129249513184311",
	relic_duck = "rbxassetid://98444408569196",
	relic_plunger = "rbxassetid://115408059556649",
	crate_miner = "rbxassetid://85512030608320",
	crate_gem = "rbxassetid://106434896785745",
	crate_cosmic = "rbxassetid://134790384398992",
	icon_gear = "rbxassetid://134151722254865",
	icon_trophy = "rbxassetid://126821182278731",
	icon_quest = "rbxassetid://116131338054723",
	goblin = "rbxassetid://132386172552653",
	pinata = "rbxassetid://81912780013714",
	lucky_star = "rbxassetid://125334616647156",
	icon_x2 = "rbxassetid://86587698099213",
	icon_gift = "rbxassetid://108451727746848",
	icon_clover = "rbxassetid://111047383278494",
	icon_skip = "rbxassetid://90176831888265",
	ore_bubblegum = "rbxassetid://125292897068382",
	ore_robotium = "rbxassetid://102418833179326",
	ore_infinitite = "rbxassetid://114091232509934",
	pick_void = "rbxassetid://113142514959453",
	pick_chrono = "rbxassetid://81394959032255",
	pick_infinity = "rbxassetid://121566178290248",
	bg_zone_1 = "rbxassetid://106704345293155",
	bg_zone_2 = "rbxassetid://139425404950339",
	bg_zone_3 = "rbxassetid://119556739904453",
	bg_zone_4 = "rbxassetid://104447428250875",
	bg_zone_5 = "rbxassetid://123906973092397",
	bg_zone_6 = "rbxassetid://71422638532071",
	bg_zone_7 = "rbxassetid://103601408339067",
	bg_zone_8 = "rbxassetid://80731533391356",
	bg_zone_9 = "rbxassetid://104854852490508",
	bg_zone_10 = "rbxassetid://97927992588110",
	bg_zone_11 = "rbxassetid://94551760772257",
	bg_zone_12 = "rbxassetid://102614100152029",
	bg_zone_13 = "rbxassetid://122753391689925",
	bg_zone_14 = "rbxassetid://92562955121944",
	bg_zone_15 = "rbxassetid://91680381406243",
	cart_cosmic = "rbxassetid://90757627147027",
	cart_rainbow = "rbxassetid://122532988054603",
	icon_fever = "rbxassetid://73068948175429",
	icon_dex = "rbxassetid://76390043398843",
	icon_ascend = "rbxassetid://95548277041847",
	skill_meteor = "rbxassetid://98637421656231",
	skill_warp = "rbxassetid://140531534428954",
	skill_magnet = "rbxassetid://78314737520235",
	skill_punch = "rbxassetid://71028862166256",
	ore_omeganite = "rbxassetid://132869450385375",
	ore_chronium = "rbxassetid://88199110235868",
	ore_prismite = "rbxassetid://73026855220572",
	pick_omega = "rbxassetid://128785500387711",
	pick_dragon = "rbxassetid://117523317746591",
	pick_rainbow = "rbxassetid://74925949660241",
	pick_plasma = "rbxassetid://136560524421128",
	ring = "rbxassetid://89234030877205",
	glow = "rbxassetid://85813526374313",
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
	ore_amethyst = "rbxassetid://136235276923295",
	ore_coal = "rbxassetid://88304740123382",
	ore_copper = "rbxassetid://126491143567076",
	ore_diamond = "rbxassetid://126479173481722",
	ore_emerald = "rbxassetid://118772805970150",
	ore_gold = "rbxassetid://128589798417324",
	ore_iron = "rbxassetid://119358567878879",
	ore_mythril = "rbxassetid://107608058130916",
	ore_obsidian = "rbxassetid://81383997878774",
	ore_ruby = "rbxassetid://107305064175628",
	ore_sapphire = "rbxassetid://71004318759407",
	ore_starstone = "rbxassetid://86087891272709",
	ore_stone = "rbxassetid://96047085186155",
	ore_voidcrystal = "rbxassetid://113086408783468",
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
	{ id = "stone", name = "Plain Rock", value = 1, hard = 0, color = C(170, 165, 190) },
	{ id = "coal", name = "Sooty Coal", value = 3, hard = 0, color = C(90, 90, 120) },
	{ id = "copper", name = "Copperoni", value = 7, hard = 1, color = C(255, 130, 40) },
	{ id = "iron", name = "Ironic Iron", value = 16, hard = 1, color = C(255, 200, 170) },
	{ id = "gold", name = "Bling Gold", value = 40, hard = 2, color = C(255, 225, 40) },
	{ id = "sapphire", name = "Sapphire Splash", value = 95, hard = 2, color = C(40, 120, 255) },
	{ id = "ruby", name = "Ruby Dooby", value = 230, hard = 3, color = C(255, 30, 80) },
	{ id = "emerald", name = "Emerald Goblin", value = 520, hard = 3, color = C(30, 240, 110) },
	{ id = "diamond", name = "Diamond Drip", value = 1200, hard = 4, color = C(60, 250, 255) },
	{ id = "amethyst", name = "Amethyst Mist", value = 2800, hard = 4, color = C(190, 100, 255) },
	{ id = "obsidian", name = "Obsidi-YUM", value = 6500, hard = 5, color = C(140, 80, 255) },
	{ id = "mythril", name = "Mythril Thrill", value = 15000, hard = 5, color = C(230, 150, 255) },
	{ id = "starstone", name = "Starstone Sparkle", value = 36000, hard = 6, color = C(255, 250, 150) },
	{ id = "voidcrystal", name = "Void Noodle", value = 90000, hard = 7, color = C(255, 40, 230) },
	{ id = "prismite", name = "Prismite Pop", value = 220000, hard = 8, color = C(90, 255, 220) },
	{ id = "chronium", name = "Chronium Tick-Tock", value = 550000, hard = 9, color = C(255, 170, 40) },
	{ id = "omeganite", name = "Omeganite", value = 1400000, hard = 10, color = C(255, 240, 255) },
	{ id = "bubblegum", name = "Bubblegumite", value = 3600000, hard = 11, color = C(255, 110, 200) },
	{ id = "robotium", name = "Robotium Beep", value = 9000000, hard = 12, color = C(80, 255, 160) },
	{ id = "infinitite", name = "Infinitite", value = 24000000, hard = 13, color = C(255, 230, 80) },
}

-- Pickaxe tiers (bought in the shop). Tier n mines ores with hard <= n.
-- power = damage to the boss golem per hit. Every pickaxe also unlocks a POWER,
-- and you keep the powers of all the pickaxes before it.
Config.Pickaxes = {
	{ name = "WOODEN", title = "TWIG TAPPER", cost = 0, power = 1 },
	{ name = "STONE", title = "ROCK BONKER", cost = 300, power = 3, trait = "sturdy", traitName = "STURDY", traitDesc = "+2 hits per pickaxe" },
	{ name = "IRON", title = "IRON CHOMPER", cost = 5000, power = 8, trait = "chain", traitName = "CHAIN HIT", traitDesc = "Hits can also mine a neighbour ore" },
	{ name = "GOLDEN", title = "GOLDEN SMACKER", cost = 400000, power = 22, trait = "golden", traitName = "GOLDEN TOUCH", traitDesc = "4% of nuggets turn GOLDEN (x5)" },
	{ name = "DIAMOND", title = "DIAMOND DRILLY", cost = 3e+07, power = 60, trait = "split", traitName = "SPLIT", traitDesc = "Splits in two on its first hit" },
	{ name = "MYTHRIL", title = "MYTHRIL MASHER", cost = 2e+09, power = 170, trait = "magnet", traitName = "ORE MAGNET", traitDesc = "Nuggets lean toward richer carts" },
	{ name = "STARFORGED", title = "STAR SMASHER", cost = 1.2e+11, power = 480, trait = "star", traitName = "STAR DROP", traitDesc = "1 in 8 drops is a STAR that never breaks" },
	{ name = "COSMIC", title = "COSMIC CRUNCHER", cost = 8e+12, power = 1400, trait = "nova", traitName = "SUPERNOVA", traitDesc = "Pickaxes explode when they break" },
	{ name = "PLASMA", title = "PLASMA ZAPPER", cost = 5e+14, power = 4000, trait = "zap", traitName = "ZAP!", traitDesc = "Hits can zap 3 random ores" },
	{ name = "RAINBOW", title = "RAINBOW RAKER", cost = 4e+16, power = 11000, trait = "rainbow", traitName = "RAINBOW LUCK", traitDesc = "2% of nuggets are RAINBOW (x25)" },
	{ name = "DRAGON", title = "DRAGON DIGGER", cost = 3e+18, power = 30000, trait = "twin", traitName = "TWIN DROP", traitDesc = "Every drop throws 2 pickaxes" },
	{ name = "OMEGA", title = "OMEGA OBLITERATOR", cost = 2e+20, power = 85000, trait = "omega", traitName = "OMEGA", traitDesc = "All powers twice as strong" },
	{ name = "VOID", title = "VOID BREAKER", cost = 1.5e+22, power = 240000, trait = "gravity", traitName = "BLACK HOLE", traitDesc = "Nuggets get sucked into the best cart nearby" },
	{ name = "CHRONO", title = "CHRONO CHOPPER", cost = 1.2e+24, power = 700000, trait = "echo", traitName = "ECHO HIT", traitDesc = "12% of hits happen twice" },
	{ name = "INFINITY", title = "INFINITY PICK", cost = 1e+26, power = 2000000, trait = "infinity", traitName = "INFINITY", traitDesc = "All powers x3 and coins x2" },
}

-- Zones. Dig deeper (coins) -> a golem blocks the board -> break it -> new zone.
-- maxOre = best ore that can appear here. mult = value multiplier for every nugget.
Config.Zones = {
	{ name = "PEBBLE PIT", maxOre = 5, mult = 1, digCost = 0, golemHp = 0, tint = C(170, 140, 255), sky = C(36, 16, 70), ambient = "dust", amb = C(200, 180, 150) },
	{ name = "GLOOMY GLOOMS", golem = "BOULDER BOB", maxOre = 6, mult = 2, digCost = 3000, golemHp = 120, tint = C(90, 170, 255), sky = C(14, 30, 80), ambient = "dust", amb = C(180, 190, 220) },
	{ name = "BRRR-ZONE", golem = "CHILLY GARY", maxOre = 7, mult = 4, digCost = 120000, golemHp = 900, tint = C(140, 230, 255), sky = C(10, 60, 110), ambient = "snow", amb = C(230, 245, 255) },
	{ name = "SPARKLE GROTTO", golem = "SHINY STEVE", maxOre = 8, mult = 8, digCost = 5e+06, golemHp = 6000, tint = C(230, 120, 255), sky = C(60, 10, 110), ambient = "sparkle", amb = C(170, 240, 255) },
	{ name = "SPICY MAGMA", golem = "MAGMA MIKE", maxOre = 9, mult = 16, digCost = 2e+08, golemHp = 40000, tint = C(255, 110, 60), sky = C(110, 20, 30), ambient = "ember", amb = C(255, 140, 50) },
	{ name = "MUSHROOM MADNESS", golem = "SPORE-LORD", maxOre = 10, mult = 32, digCost = 8e+09, golemHp = 250000, tint = C(80, 255, 170), sky = C(10, 80, 60), ambient = "spore", amb = C(140, 255, 200) },
	{ name = "GRANDPA RUINS", golem = "MUMMY ROCK", maxOre = 11, mult = 64, digCost = 3.2e+11, golemHp = 1.6e+06, tint = C(255, 210, 100), sky = C(90, 60, 10), ambient = "sand", amb = C(255, 220, 150) },
	{ name = "HOT CORE", golem = "KING KABOOM", maxOre = 12, mult = 128, digCost = 1.3e+13, golemHp = 1e+07, tint = C(255, 150, 40), sky = C(120, 40, 0), ambient = "ember", amb = C(255, 230, 120) },
	{ name = "THE VOID-O", golem = "NOTHING NED", maxOre = 13, mult = 256, digCost = 5e+14, golemHp = 3e+07, tint = C(200, 90, 255), sky = C(40, 0, 80), ambient = "star", amb = C(220, 180, 255) },
	{ name = "COSMIC DISCO", golem = "GALAXY GUS", maxOre = 14, mult = 512, digCost = 5e+15, golemHp = 8e+07, tint = C(120, 140, 255), sky = C(10, 0, 50), ambient = "star", amb = C(255, 255, 255) },
	-- endgame zones (after the first ascension most players live here)
	{ name = "CANDY CAVERNS", golem = "GUMMY GOLIATH", maxOre = 16, mult = 1024, digCost = 1.5e+17, golemHp = 3e+08, tint = C(255, 140, 220), sky = C(90, 20, 80), ambient = "sparkle", amb = C(255, 200, 240) },
	{ name = "ROBOT FACTORY", golem = "BEEP-BOOP 3000", maxOre = 17, mult = 2048, digCost = 1e+19, golemHp = 2e+09, tint = C(120, 255, 200), sky = C(10, 40, 50), ambient = "ember", amb = C(120, 255, 220) },
	{ name = "DREAMLAND", golem = "SNOOZE KING", maxOre = 18, mult = 4096, digCost = 6e+20, golemHp = 1.2e+10, tint = C(180, 160, 255), sky = C(40, 30, 100), ambient = "spore", amb = C(220, 210, 255) },
	{ name = "GLITCH ZONE", golem = "ERR0R GOLEM", maxOre = 19, mult = 8192, digCost = 4e+22, golemHp = 7e+10, tint = C(60, 255, 120), sky = C(0, 30, 10), ambient = "sparkle", amb = C(60, 255, 120) },
	{ name = "THE END?", golem = "THE LAST ROCK", maxOre = 20, mult = 16384, digCost = 3e+24, golemHp = 4e+11, tint = C(255, 255, 255), sky = C(30, 30, 40), ambient = "star", amb = C(255, 255, 255) },
}
function Config.golemGems(zone)
	return 2 + zone
end

-- Coin upgrades (reset on rebirth). cost = baseCost * growth ^ level
Config.Upgrades = {
	{ id = "durability", name = "STURDY STICK", desc = "More hits before a pickaxe snaps", icon = "pick_iron", baseCost = 30, growth = 1.8, max = 40 },
	{ id = "veins", name = "MORE ORE!", desc = "Turn plain rocks into ore", icon = "ore_coal", baseCost = 15, growth = 1.5, max = 32 },
	{ id = "prospect", name = "SHINY SNIFFER", desc = "Ores get fancier", icon = "ore_gold", baseCost = 60, growth = 1.75, max = 45 },
	{ id = "balls", name = "MORE PICKAXES", desc = "Pickaxes falling at once", icon = "skill_multiball", baseCost = 100, growth = 4, max = 8 },
	{ id = "speed", name = "SPEEDY DROPS", desc = "Less wait between drops", icon = "icon_skills", baseCost = 50, growth = 1.9, max = 20 },
	{ id = "fortune", name = "DOUBLE TROUBLE", desc = "Chance of a double nugget", icon = "ore_emerald", baseCost = 250, growth = 1.85, max = 25 },
	{ id = "haul", name = "BIG HAUL", desc = "A pickaxe that lands pays again", icon = "icon_carts", baseCost = 800, growth = 1.9, max = 30 },
	{ id = "combo", name = "COMBO CRAZE", desc = "Fast catches build a combo", icon = "icon_trails", baseCost = 1500, growth = 1.9, max = 20 },
	{ id = "blast", name = "KABOOM!", desc = "Hits can blow up nearby ores", icon = "skill_tnt", baseCost = 5000, growth = 2, max = 20 },
	{ id = "treasure", name = "TREASURE NOSE", desc = "Chests pop up more often", icon = "chest", baseCost = 3000, growth = 2, max = 15 },
	{ id = "grinder", name = "GOLEM GRINDER", desc = "Hit golems harder", icon = "skill_punch", baseCost = 2000, growth = 2.4, max = 25 },
	{ id = "crit", name = "CRITICAL BONK", desc = "Chance a nugget is worth x10", icon = "icon_fever", baseCost = 20000, growth = 2.1, max = 25 },
	{ id = "stars", name = "STAR CATCHER", desc = "Lucky stars fly by more often", icon = "lucky_star", baseCost = 8000, growth = 2.3, max = 10 },
	{ id = "luck", name = "LUCKY CHARM", desc = "More golden & rainbow nuggets", icon = "icon_clover", baseCost = 1e+06, growth = 2.2, max = 20 },
}

-- Minecarts: each one is upgraded on its own (tap a cart). Carts are indexed by
-- distance from the centre (0 = middle, 6 = corner). Corners are hard to reach,
-- so they start a bit higher and gain more per level.
Config.Carts = {
	max = 100,
	base = { 1, 1, 1.2, 1.5, 2, 2.5, 3 },
	step = { 0.08, 0.1, 0.13, 0.18, 0.25, 0.35, 0.5 },
	baseCost = 50,
	growth = 1.75,
	costByEdge = { 1, 1.08, 1.18, 1.3, 1.45, 1.7, 2 },
}

-- Active skills: unlocked by reaching a zone (kept through rebirth). Upgrade with gems.
-- Equip the ones you like into your skill slots (4, more with constellations).
Config.Skills = {
	{ id = "multiball", name = "PICKAXE PARTY", desc = "Drop a whole bunch of pickaxes", unlock = 2, cooldown = 25, color = C(220, 225, 240), maxLevel = 10, upBase = 2, upGrowth = 1.5 },
	{ id = "tnt", name = "BOOM BOOM", desc = "Next pickaxes explode", unlock = 3, cooldown = 30, color = C(232, 64, 60), maxLevel = 10, upBase = 3, upGrowth = 1.5 },
	{ id = "goldrush", name = "MONEY MADNESS", desc = "x2 coins for a while", unlock = 4, cooldown = 60, color = C(255, 206, 60), maxLevel = 10, upBase = 4, upGrowth = 1.5 },
	{ id = "punch", name = "GOLEM PUNCH", desc = "One mega punch to the golem", unlock = 4, cooldown = 35, color = C(255, 90, 60), maxLevel = 10, upBase = 4, upGrowth = 1.5 },
	{ id = "drill", name = "DRILLZILLA", desc = "Grinds straight down, never breaks", unlock = 5, cooldown = 40, color = C(90, 222, 255), maxLevel = 10, upBase = 5, upGrowth = 1.5 },
	{ id = "magnet", name = "MAGNET MANIA", desc = "Nuggets fly to the best cart nearby", unlock = 6, cooldown = 45, color = C(255, 60, 100), maxLevel = 10, upBase = 6, upGrowth = 1.5 },
	{ id = "warp", name = "SLOW-MO", desc = "Pickaxes float down, hitting more", unlock = 7, cooldown = 50, color = C(150, 130, 255), maxLevel = 10, upBase = 7, upGrowth = 1.5 },
	{ id = "meteor", name = "METEOR SHOWER", desc = "Meteors smash the whole board", unlock = 8, cooldown = 60, color = C(255, 150, 40), maxLevel = 10, upBase = 8, upGrowth = 1.5 },
}
Config.SkillSlots = 4

-- FEVER: every hit fills the fever bar. When full: coins x3 for a few seconds.
-- The bar needs about a minute of your current hit speed to fill.
Config.Fever = { mult = 3, duration = 10, minHits = 150, minutes = 1.1 }

-- ORE-DEX: collect nuggets of each ore to master it. Every mastery star gives
-- that ore +15% value forever (kept through rebirth and ascension) and a few gems.
Config.Dex = { stars = { 50, 500, 5000, 50000, 500000 }, bonus = 0.15, gems = { 1, 2, 4, 8, 15 } }

-- Treasure chests pop up on a random block; hit one to open it.
Config.Chest = { every = 40, minEvery = 10 }
Config.Powerups = {
	power = { name = "NUGGET STORM", duration = 20, color = C(255, 110, 60) },
	frenzy = { name = "PICKAXE FRENZY", duration = 20, color = C(120, 200, 255) },
	lucky = { name = "LUCKY COINS x2", duration = 25, color = C(255, 206, 60) },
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
	{ id = "coins", name = "GREEDY GOBLIN", desc = "+15% coins", icon = "icon_coin", baseCost = 2, growth = 1.6, max = 60 },
	{ id = "power", name = "MEGA MUSCLES", desc = "+25% golem damage", icon = "pick_stone", baseCost = 2, growth = 1.6, max = 40 },
	{ id = "gemboost", name = "GEM MAGNET", desc = "+15% gems from all sources", icon = "icon_gem", baseCost = 5, growth = 1.7, max = 20 },
	{ id = "veinstart", name = "OLD VEINS", desc = "Start each rebirth with +3 veins", icon = "ore_iron", baseCost = 3, growth = 1.8, max = 10 },
	{ id = "cartstart", name = "GREASY WHEELS", desc = "+10% to every cart, forever", icon = "icon_carts", baseCost = 3, growth = 1.6, max = 30 },
	{ id = "haste", name = "ZOOMIES", desc = "-6% skill cooldowns", icon = "icon_skills", baseCost = 4, growth = 1.8, max = 8 },
	{ id = "duration", name = "LONGER PARTY", desc = "+15% power-up & rush time", icon = "icon_daily", baseCost = 4, growth = 1.7, max = 10 },
	{ id = "wisdom", name = "BIG BRAIN", desc = "+25% XP", icon = "icon_goals", baseCost = 3, growth = 1.6, max = 20 },
	{ id = "offline", name = "NAP MINER", desc = "+1h offline earnings, more coins", icon = "icon_dig", baseCost = 5, growth = 1.8, max = 10 },
	{ id = "headstart", name = "POCKET MONEY", desc = "Start each rebirth with coins", icon = "icon_store", baseCost = 3, growth = 1.9, max = 10 },
	{ id = "autobuy", name = "ROBO BUYER", desc = "Unlock automatic upgrades", icon = "icon_rebirth", baseCost = 12, growth = 1, max = 1 },
}

-- ASCENSION (endgame): reach zone 10 to ascend. Resets rebirths, gems and perks
-- too, for STARDUST. Stardust buys constellations: huge permanent upgrades.
Config.Ascend = { minZone = 10, unit = 1e15, scale = 3 }
function Config.stardustFor(ascCoins)
	return math.max(1, math.floor(Config.Ascend.scale * ((ascCoins or 0) / Config.Ascend.unit) ^ 0.3))
end
Config.Constellations = {
	{ id = "dipper", name = "BIG DIPPER", desc = "x1.5 coins per level", icon = "icon_coin", baseCost = 1, growth = 1.6, max = 50 },
	{ id = "orion", name = "ORION'S BELT", desc = "+1 skill slot", icon = "icon_skills", baseCost = 3, growth = 4, max = 2 },
	{ id = "comet", name = "GEM COMET", desc = "+50% gems", icon = "icon_gem", baseCost = 2, growth = 1.7, max = 20 },
	{ id = "warpstart", name = "WARP START", desc = "Start rebirths with a better pickaxe", icon = "pick_golden", baseCost = 2, growth = 2.5, max = 4 },
	{ id = "bigcarts", name = "STAR CARTS", desc = "+25% to every cart", icon = "icon_carts", baseCost = 1, growth = 1.6, max = 40 },
	{ id = "feverstar", name = "FEVER STAR", desc = "Fever lasts +2s and fills faster", icon = "icon_fever", baseCost = 2, growth = 1.8, max = 10 },
	{ id = "hercules", name = "HERCULES", desc = "x1.6 golem damage per level", icon = "skill_punch", baseCost = 1, growth = 1.7, max = 30 },
	{ id = "skillstar", name = "SKILL STAR", desc = "-5% skill cooldowns", icon = "skill_meteor", baseCost = 2, growth = 1.8, max = 8 },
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
	{ id = "candy", name = "SPRINKLES", trail = "rainbow", trailColor = C(255, 140, 220), unlock = { kind = "zone", value = 11 } },
	{ id = "stardust", name = "STARDUST", trail = "star", trailColor = C(255, 240, 160), unlock = { kind = "ascend", value = 1 } },
	{ id = "glitch", name = "GLITCH", trail = "spark", trailColor = C(60, 255, 120), unlock = { kind = "zone", value = 14 } },
	{ id = "fever", name = "ON FIRE", trail = "flame", trailColor = C(255, 60, 140), unlock = { kind = "goal", value = "fevers_50" } },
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
	{ stat = "fevers", name = "FEVER DREAM", desc = "Go into FEVER %s times", goals = { 5, 50, 250, 1000 } },
	{ stat = "stars", name = "COLLECTOR", desc = "Earn %s Ore-Dex stars", goals = { 5, 15, 30, 50, 85 } },
	{ stat = "ascensions", name = "STARGAZER", desc = "Ascend %s times", goals = { 1, 3, 10 } },
}
function Config.goalReward(tier)
	return 2 + tier * 3
end

-- Combo: nuggets landing within `window` seconds of each other build a combo.
Config.Combo = { window = 1.0, perCatch = 0.01 }

-- Monetization. Put your real IDs here after creating them on the Creator Dashboard.
-- An id of 0 shows the item as "SOON" and it can't be bought.
Config.GamePasses = {
	{ key = "x2coins", id = 2116922847, price = 249, icon = "icon_x2", name = "2X COINS", desc = "Double coins forever" },
	{ key = "vip", id = 2118296748, price = 399, icon = "icon_ascend", name = "VIP", desc = "x1.5 coins, ROYAL trail, chat tag" },
	{ key = "lucky", id = 2118308474, price = 299, icon = "icon_clover", name = "LUCKY", desc = "x2 rare nuggets, x2 stars, luckier crates" },
	{ key = "extraballs", id = 2116772629, price = 199, icon = "skill_multiball", name = "+2 PICKAXES", desc = "Two extra pickaxes on the board" },
	{ key = "x2gems", id = 2116646639, price = 199, icon = "icon_gem", name = "2X GEMS", desc = "Double gems from everything" },
	{ key = "autobuy", id = 2118266664, price = 149, icon = "icon_coin", name = "AUTO BUY", desc = "Auto-buys upgrades from the start" },
	{ key = "autoskills", id = 2117450587, price = 149, icon = "icon_skills", name = "AUTO SKILLS", desc = "Uses your skills when ready" },
	{ key = "tripleopen", id = 2118200700, price = 199, icon = "crate_gem", name = "TRIPLE OPEN", desc = "Open 3 crates at once" },
	{ key = "relicslots", id = 2118032543, price = 249, icon = "relic_galaxy", name = "+2 RELIC SLOTS", desc = "Equip 2 more relic pickaxes" },
	{ key = "autoopen", id = 2118356544, price = 149, icon = "crate_miner", name = "AUTO OPEN", desc = "Keeps opening crates for you" },
}
Config.Products = {
	{ key = "starter", id = 3743356931, price = 99, icon = "icon_gift", name = "STARTER PACK", desc = "ONE TIME: 3 cosmic crates, gem chest, 2x coins 30 min" },
	{ key = "coins", id = 3743342110, price = 25, icon = "icon_coin", name = "COIN BAG", desc = "10 minutes of coins" },
	{ key = "coinsbig", id = 3743342376, price = 99, icon = "icon_x2", name = "COIN VAULT", desc = "1 hour of coins" },
	{ key = "megarush", id = 3743342399, price = 49, icon = "icon_fever", name = "2X COINS 15 MIN", desc = "Stacks with everything" },
	{ key = "skipgolem", id = 3743342425, price = 29, icon = "golem", name = "SKIP GOLEM", desc = "Smash the golem right now" },
	{ key = "skipzone", id = 3743342454, price = 79, icon = "icon_skip", name = "SKIP ZONE", desc = "Jump straight to the next zone" },
	{ key = "gems", id = 3743342480, price = 49, icon = "icon_gem", name = "GEM POUCH", desc = "Gems for perks & crates (grows as you go)" },
	{ key = "gemsbig", id = 3743342505, price = 299, icon = "icon_gift", name = "GEM CHEST", desc = "10x the gem pouch!" },
	{ key = "fever", id = 3743342529, price = 25, icon = "icon_fever", name = "FEVER NOW", desc = "Start a FEVER right away" },
	{ key = "star", id = 3743342561, price = 19, icon = "lucky_star", name = "LUCKY STAR", desc = "Summon a lucky star" },
	{ key = "cooldowns", id = 3743342592, price = 15, icon = "icon_skills", name = "RECHARGE", desc = "Reset all skill cooldowns" },
	{ key = "cosmiccrate", id = 3743342625, price = 49, icon = "crate_cosmic", name = "COSMIC CRATE", desc = "Best odds: Mythic & Secret relics!" },
	{ key = "cosmiccrate5", id = 3743342650, price = 199, icon = "crate_cosmic", name = "5 COSMIC CRATES", desc = "Five of the luckiest crate" },
	{ key = "vault", id = 3743356911, price = 149, icon = "crate_vault", name = "MYTHIC VAULT", desc = "Best crate odds in the game!" },
	{ key = "keys5", id = 3743342675, price = 39, icon = "crate_gem", name = "5 GEM CRATES", desc = "Five free gem crates" },
}

---------------------------------------------------------------- v0.9 RELIC PICKAXES
-- Unique collectible pickaxes from crates. Equip a few for big bonuses.
-- Duplicates add a star (max 5): every star is +40% of the relic's bonus.
Config.Rarities = {
	{ id = "common", name = "COMMON", color = C(205, 205, 215), weight = 600, power = 0.1 },
	{ id = "rare", name = "RARE", color = C(80, 170, 255), weight = 280, power = 0.25 },
	{ id = "epic", name = "EPIC", color = C(190, 90, 255), weight = 95, power = 0.5 },
	{ id = "legendary", name = "LEGENDARY", color = C(255, 190, 40), weight = 20, power = 1.2 },
	{ id = "mythic", name = "MYTHIC", color = C(255, 60, 120), weight = 4, power = 3 },
	{ id = "secret", name = "SECRET", color = C(60, 255, 200), weight = 0.5, power = 8 },
	{ id = "divine", name = "DIVINE", color = C(255, 250, 200), weight = 0.04, power = 20 },
}
-- stat: coins | gems | golem | luck | xp
Config.Relics = {
	{ id = "banana", name = "BANANA BONKER", rarity = 1, stat = "coins", img = "relic_banana" },
	{ id = "fish", name = "FISHY SLAPPER", rarity = 1, stat = "golem", img = "relic_fish" },
	{ id = "baguette", name = "BAGUETTE BASHER", rarity = 1, stat = "xp", img = "relic_baguette" },
	{ id = "candy", name = "CANDY CANE CRUSHER", rarity = 2, stat = "coins", img = "relic_candy" },
	{ id = "bone", name = "BONE BREAKER", rarity = 2, stat = "golem", img = "relic_bone" },
	{ id = "cactus", name = "CACTUS POKER", rarity = 2, stat = "gems", img = "relic_cactus" },
	{ id = "bolt", name = "LIGHTNING LICKER", rarity = 3, stat = "coins", img = "relic_bolt" },
	{ id = "crystal", name = "CRYSTAL CLEAVER", rarity = 3, stat = "luck", img = "relic_crystal" },
	{ id = "pizza", name = "PIZZA PICK", rarity = 3, stat = "gems", img = "relic_pizza" },
	{ id = "fang", name = "DRAGON TOOTH", rarity = 4, stat = "golem", img = "relic_fang" },
	{ id = "frost", name = "FROSTBITE AXE", rarity = 4, stat = "coins", img = "relic_frost" },
	{ id = "drill", name = "ROBO DRILL 3000", rarity = 4, stat = "luck", img = "relic_drill" },
	{ id = "galaxy", name = "GALAXY BRAIN", rarity = 5, stat = "coins", img = "relic_galaxy" },
	{ id = "phoenix", name = "PHOENIX FEATHER", rarity = 5, stat = "gems", img = "relic_phoenix" },
	{ id = "duck", name = "SIR QUACKS-A-LOT", rarity = 6, stat = "coins", img = "relic_duck" },
	{ id = "plunger", name = "THE GOLDEN PLUNGER", rarity = 6, stat = "golem", img = "relic_plunger" },
	{ id = "toaster", name = "THE DIVINE TOASTER", rarity = 7, stat = "golem", img = "relic_toaster" },
	{ id = "spoon", name = "COSMIC SPOON", rarity = 7, stat = "coins", img = "relic_spoon" },
	-- world exclusives (only from that world's crate)
	{ id = "exitsign", name = "EXIT SIGN AXE", rarity = 4, stat = "luck", img = "relic_exitsign", world = "backrooms" },
	{ id = "lamp", name = "BUZZING LAMP", rarity = 5, stat = "coins", img = "relic_lamp", world = "backrooms" },
	{ id = "sneaker", name = "SNEAKERINI SMACKERINI", rarity = 4, stat = "coins", img = "relic_sneaker", world = "brainrot" },
	{ id = "croc", name = "PICKAXINO CROCODILLO", rarity = 5, stat = "golem", img = "relic_croc", world = "brainrot" },
	-- NUGGET SKINS: change how every nugget looks (one equipped at a time)
	{ id = "n_goldbar", name = "GOLD BARS", rarity = 1, stat = "coins", img = "nug_goldbar", kind = "nugget" },
	{ id = "n_pizza", name = "PIZZA SLICES", rarity = 2, stat = "coins", img = "nug_pizza", kind = "nugget" },
	{ id = "n_candy", name = "CANDY DROPS", rarity = 2, stat = "gems", img = "nug_candy", kind = "nugget" },
	{ id = "n_cash", name = "CASH STACKS", rarity = 3, stat = "coins", img = "nug_cash", kind = "nugget" },
	{ id = "n_gummy", name = "GUMMY BEARS", rarity = 3, stat = "xp", img = "nug_gummy", kind = "nugget" },
	{ id = "n_diamond", name = "DIAMONDS", rarity = 4, stat = "coins", img = "nug_diamond", kind = "nugget" },
	{ id = "n_duck", name = "TINY DUCKIES", rarity = 5, stat = "coins", img = "nug_tinyduck", kind = "nugget" },
	{ id = "n_galaxy", name = "GALAXY ORBS", rarity = 6, stat = "coins", img = "nug_galaxy", kind = "nugget" },
	{ id = "n_almond", name = "MYSTERY WATER", rarity = 3, stat = "luck", img = "nug_almond", kind = "nugget", world = "backrooms" },
	{ id = "n_banana", name = "BANANINO BONKOLINO", rarity = 4, stat = "coins", img = "nug_bananino", kind = "nugget", world = "brainrot" },
}
-- how strong each stat is per point of rarity power
Config.RelicStatScale = { coins = 1, golem = 1.5, gems = 0.4, luck = 0.3, xp = 1 }
Config.RelicStatName = { coins = "COINS", golem = "GOLEM DMG", gems = "GEMS", luck = "LUCK", xp = "XP" }
Config.RelicSlots = 3
Config.RelicMaxStars = 5
-- a duplicate of a maxed relic turns into gems instead: this many x 2^(rarity-1), scaled like gem prices
Config.RelicRefundGems = 8
Config.RelicCollectionBonus = 0.03 -- +3% coins per different relic you own
-- crates: luck pushes the odds toward rarer relics
Config.Crates = {
	-- coins: costMult x (cost of your next dig). luck grows +12% per zone for coin crates.
	{ id = "miner", name = "MINER CRATE", currency = "coins", costMult = 0.2, icon = "crate_miner", luck = 1, desc = "Cheap. Deeper zones = luckier." },
	{ id = "golden", name = "GOLDEN CRATE", currency = "coins", costMult = 1.5, icon = "crate_golden", luck = 4, unlockZone = 6, desc = "Pricey but much luckier." },
	{ id = "gem", name = "GEM CRATE", currency = "gems", cost = 120, icon = "crate_gem", luck = 3, desc = "Free crates you earn open this one." },
	{ id = "void", name = "VOID CRATE", currency = "gems", cost = 1500, icon = "crate_void", luck = 12, unlockZone = 10, desc = "Lots of gems, lots of luck." },
	{ id = "stardust", name = "STARDUST CRATE", currency = "stardust", cost = 8, icon = "crate_stardust", luck = 30, unlockAsc = 1, desc = "Ascended miners only. Divine odds!" },
	{ id = "backrooms", name = "BACKROOMS CRATE", currency = "coins", costMult = 0.5, icon = "crate_backrooms", luck = 3, world = "backrooms", desc = "Only in THE BACKROOMS. Exclusive loot!" },
	{ id = "brainrot", name = "BRAINROT CRATE", currency = "coins", costMult = 0.5, icon = "crate_brainrot", luck = 3, world = "brainrot", desc = "Only in BRAINROT BAY. Exclusive loot!" },
	{ id = "cosmic", name = "COSMIC CRATE", currency = "robux", product = "cosmiccrate", icon = "crate_cosmic", luck = 15, desc = "Store crate: great Mythic & Secret odds." },
	{ id = "vault", name = "MYTHIC VAULT", currency = "robux", product = "vault", icon = "crate_vault", luck = 60, desc = "The best odds in the game. Divine hunters!" },
}
Config.CrateZoneLuck = 0.12 -- +12% miner-crate luck per zone

---------------------------------------------------------------- v0.9 DAILY QUESTS
Config.Quests = {
	{ stat = "luckyStars", n = 3, text = "Click %d lucky stars" },
	{ stat = "golems", n = 3, text = "Smash %d golems" },
	{ stat = "crates", n = 5, text = "Open %d crates" },
	{ stat = "hauls", n = 300, text = "Fill %d minecarts" },
	{ stat = "fevers", n = 4, text = "Start %d fevers" },
	{ stat = "chests", n = 6, text = "Open %d treasure chests" },
	{ stat = "skills", n = 25, text = "Use skills %d times" },
	{ stat = "rebirths", n = 2, text = "Rebirth %d times" },
}
Config.QuestReward = { gems = 15, keys = 1, bonusKeys = 2 } -- per quest; bonus when all 3 are done

---------------------------------------------------------------- v0.9 LEADERBOARDS
Config.Leaderboards = {
	{ id = "coins", name = "RICHEST", store = "LB_LifeCoins_v1", log = true },
	{ id = "asc", name = "ASCENDED", store = "LB_Ascensions_v1" },
	{ id = "relics", name = "COLLECTORS", store = "LB_RelicScore_v1" },
	{ id = "time", name = "PLAY TIME", store = "LB_PlayMinutes_v1" },
}

---------------------------------------------------------------- v0.9 SETTINGS (per player, saved)
Config.DefaultSettings = {
	music = 0.6, -- 0..1
	sfx = 0.7,
	pegSounds = true,
	dropSounds = false,
	coinSounds = true,
	popups = true,
	shake = true,
	relicLook = true,
	lowFx = false,
	skipCrate = false,
}

-- LUCKY STARS fly across the board every so often. Click one for a random event.
Config.Stars = { minGap = 70, maxGap = 140, life = 9 }
Config.Events = {
	{ id = "golden", name = "GOLDEN HOUR!", desc = "Coins x3 for 30s", weight = 3, duration = 30 },
	{ id = "frenzy", name = "PICKAXE FRENZY!", desc = "Way more pickaxes", weight = 3, duration = 20 },
	{ id = "meteors", name = "METEOR SHOWER!", desc = "Meteors smash the ores", weight = 2 },
	{ id = "giant", name = "GIANT PICKAXE!", desc = "A huge pickaxe crashes down", weight = 2 },
	{ id = "goblin", name = "GEM GOBLIN!", desc = "Catch him for gems!", weight = 2, duration = 8 },
	{ id = "pinata", name = "PINATA!", desc = "Click it 10 times!", weight = 2, duration = 12, clicks = 10 },
	{ id = "cash", name = "CASH RAIN!", desc = "Free coins!", weight = 2 },
	{ id = "crate", name = "FREE CRATE!", desc = "A free gem crate!", weight = 2 },
}

-- Optional sound asset ids, e.g. "rbxassetid://12345". Empty = silent.
Config.Sounds = {
	drop = "rbxassetid://97417073417324",
	hit = "rbxassetid://113041114166295",
	zone = "rbxassetid://94206846198327",
	golem = "rbxassetid://114769261392274",
	jackpot = "rbxassetid://115874470010021",
	buy = "rbxassetid://99370032284168",
	shatter = "rbxassetid://126169160978037",
	levelup = "rbxassetid://119818950624123",
	rainbow = "rbxassetid://93889795578865",
	nugget = "rbxassetid://91255647316196",
	fever = "rbxassetid://105020708541260",
	chest = "rbxassetid://77113337133801",
	skill = "rbxassetid://125459139067328",
	boom = "rbxassetid://91506261923833",
}

-- Background music, one original chiptune loop per zone (tools/make_music.py)
-- calm, relaxing loops (tools/make_ambient.py): one per zone + one per world
Config.Music = {
	"rbxassetid://102983802510365",
	"rbxassetid://82149542031552",
	"rbxassetid://79006166144697",
	"rbxassetid://95778301521880",
	"rbxassetid://97731846176308",
	"rbxassetid://95604119096644",
	"rbxassetid://77889762638643",
	"rbxassetid://133094995292366",
	"rbxassetid://129894904236403",
	"rbxassetid://135213750580012",
	"rbxassetid://138580393592610",
	"rbxassetid://82415418682242",
	"rbxassetid://114303116832442",
	"rbxassetid://96537532845573",
	"rbxassetid://116874523379471",
}
Config.Music.world_backrooms = "rbxassetid://97337738688672"
Config.Music.world_brainrot = "rbxassetid://81968860628808"

-- Testing helpers (only apply inside Roblox Studio)
Config.Studio = { GrantAllPasses = false, StartCoins = 0 }


---------------------------------------------------------------- v0.10 WORLDS
-- Special worlds you can visit any time once unlocked. Your zone progress waits for you.
-- No golem there: you farm the world's bonus and its exclusive crate.
Config.Worlds = {
	{
		id = "backrooms", name = "THE BACKROOMS", unlock = 5, mult = 1.5, crate = "backrooms",
		sky = C(70, 60, 20), tint = C(255, 230, 120), music = "world_backrooms",
		desc = "Endless yellow rooms. LIGHTS OUT every 30s: x3 coins in the dark! Pickaxes sometimes NOCLIP straight into a cart. Click THE ENTITY for gems.",
	},
	{
		id = "brainrot", name = "BRAINROT BAY", unlock = 8, mult = 2, crate = "brainrot",
		sky = C(60, 140, 220), tint = C(255, 150, 220), music = "world_brainrot",
		desc = "Pure chaos. CHAOS CARTS shuffle their multipliers every 20s. Brainrot critters rain down: click them for coins!",
	},
}
Config.WorldById = {}
for _, w in Config.Worlds do
	Config.WorldById[w.id] = w
end
Config.LightsOut = { period = 30, dark = 6, mult = 3 }
Config.ChaosPeriod = 20

---------------------------------------------------------------- v0.10 PLAYTIME GIFTS (per session)
Config.PlaytimeGifts = {
	{ minutes = 3, kind = "gems", amount = 10, text = "GEMS" },
	{ minutes = 8, kind = "crate", amount = 1, text = "GEM CRATE" },
	{ minutes = 15, kind = "boost", amount = 300, text = "2X COINS 5 MIN" },
	{ minutes = 25, kind = "crate", amount = 2, text = "2 GEM CRATES" },
	{ minutes = 40, kind = "gems", amount = 60, text = "BIG GEM PILE" },
	{ minutes = 60, kind = "golden", amount = 1, text = "FREE GOLDEN CRATE" },
}

return Config
