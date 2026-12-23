-- Pickaxe Rain (formerly Pickaxe Drop / Plinko Miner): all game tuning lives here. Change numbers, not code.
--
-- Loop: pickaxes fall through a board of ore blocks. Blocks never break: every
-- hit knocks an ore nugget loose, which drops into the minecart below it.
-- Carts multiply what lands in them. Pickaxes wear out after a few hits; one
-- that survives to the bottom pays a haul bonus for everything it mined.
local C = Color3.fromRGB

local Config = {}

Config.Version = "0.21.0"
Config.DataStoreName = "PlinkoMine_v3"

-- Board geometry (design pixels; the UI scales it to the screen).
-- Classic plinko triangle: row r has r + 3 round ores, carts sit under the last row.
Config.Board = {
	W = 672,
	H = 740,
	DropY = 34,
	DropSpread = 60, -- you can aim this far either side of the centre
	PickRadius = 8,
	NuggetSize = 14,
	PegRadius = 14, -- round ores (collision; drawn 18 px bigger)
	Gap = 68, -- distance between ores in a row (= cart width)
	Gravity = 1300,
	Rows = 8, -- v0.19: was 12; fewer, wider spaced ores leave room for the pickaxes
	Top = 116, -- y of the first row
	RowGap = 63,
	Carts = 9,
	CartTop = 680, -- nuggets / pickaxes below this have landed
	DividerTop = 624,
	BossRow = 3, -- golem sits between rows 3 and 4, centre
	BossSize = 92,
}

-- Uploaded sprite ids ("rbxassetid://123"). Empty = drawn with coloured squares instead.
Config.Images = {
	-- v0.19: sprites and zone scenes now come from Anim.luau (our own 3D art). The ids below are only
	-- used when a name is not in there (wheel, font, glow, store) or as a fallback.
	-- v0.12 backgrounds
	bg_lobby = "rbxassetid://140337532716680",
	spin_wheel = "rbxassetid://103963502954858",
	-- v0.12 bosses (Gemini art)
	boss_backrooms = "rbxassetid://118056604465620",
	boss_blocklands = "rbxassetid://79115452806257",
	boss_brainrot = "rbxassetid://132038144391310",
	boss_obby = "rbxassetid://116938446916354",
	boss_orbit = "rbxassetid://78565858942086",
	boss_pixel = "rbxassetid://95959087424102",
	boss_2 = "rbxassetid://80893234596314",
	boss_3 = "rbxassetid://81733484622499",
	boss_4 = "rbxassetid://84564631807462",
	boss_5 = "rbxassetid://92744973340735",
	boss_6 = "rbxassetid://84098683998138",
	boss_7 = "rbxassetid://130822304636156",
	boss_8 = "rbxassetid://81109512142609",
	boss_9 = "rbxassetid://119988719113496",
	boss_10 = "rbxassetid://130509378478717",
	boss_11 = "rbxassetid://140486031148830",
	boss_12 = "rbxassetid://101197672666574",
	boss_13 = "rbxassetid://85464308810778",
	boss_14 = "rbxassetid://83420061578623",
	boss_15 = "rbxassetid://125736615631335",
	relic_pass_pick = "rbxassetid://129971578029857",
	relic_pass_blade = "rbxassetid://86059922042594",
	relic_pass_karambit = "rbxassetid://117499742094080",
	nug_trophy = "rbxassetid://109696172858771",
	icon_pass = "rbxassetid://121043362443315",
	relic_foamsword = "rbxassetid://80785797972877",
	relic_waterblaster = "rbxassetid://119469465611916",
	relic_cutlass = "rbxassetid://106256925588905",
	relic_dartgun = "rbxassetid://138721049895935",
	relic_katana = "rbxassetid://131253763825339",
	relic_laserpistol = "rbxassetid://113565504489658",
	relic_karambit = "rbxassetid://107700770025528",
	relic_saber = "rbxassetid://80826380943570",
	relic_handcannon = "rbxassetid://77641215559394",
	relic_scythe = "rbxassetid://82925391873757",
	relic_dragonkatana = "rbxassetid://90871825169474",
	relic_crystalknife = "rbxassetid://121461911914283",
	relic_rainbowknife = "rbxassetid://91914189359477",
	relic_banhammer = "rbxassetid://110950683205388",
	relic_blackhole = "rbxassetid://80546781507334",
	relic_cubesword = "rbxassetid://107409354256341",
	relic_tntlauncher = "rbxassetid://97751029145958",
	relic_pixelblaster = "rbxassetid://92765151454298",
	relic_pixelsword = "rbxassetid://139245654002213",
	relic_raygun = "rbxassetid://87456918773353",
	relic_astroaxe = "rbxassetid://132264768491725",
	relic_flag = "rbxassetid://75985511769395",
	relic_gravhammer = "rbxassetid://79238786310785",
	nug_heart = "rbxassetid://82556910227250",
	nug_skull = "rbxassetid://119875740392119",
	nug_fire = "rbxassetid://107453548350291",
	nug_bolt = "rbxassetid://112766833881581",
	nug_rainbow = "rbxassetid://91827352599414",
	nug_void = "rbxassetid://134020833265906",
	nug_grass = "rbxassetid://126454093747922",
	nug_pixelcoin = "rbxassetid://78225008907466",
	nug_planet = "rbxassetid://97339948596294",
	nug_brick = "rbxassetid://87729979307815",
	peg_tnt = "rbxassetid://83667713187290",
	peg_qblock = "rbxassetid://90140090515296",
	peg_checkpoint = "rbxassetid://78841559747399",
	peg_lava = "rbxassetid://118901305710135",
	critter_cubeslime = "rbxassetid://81820270870653",
	critter_cubebee = "rbxassetid://84536685088272",
	critter_superstar = "rbxassetid://102400140773779",
	critter_ufo = "rbxassetid://130799308656147",
	critter_buddy = "rbxassetid://100988802246503",
	crate_blocklands = "rbxassetid://75842546098447",
	crate_pixel = "rbxassetid://131046648248485",
	crate_orbit = "rbxassetid://99969837930957",
	crate_obby = "rbxassetid://86783886016177",
	icon_spin = "rbxassetid://122722603892236",
	bg_world_blocklands = "rbxassetid://117991874360861",
	bg_world_pixel = "rbxassetid://116003796861609",
	bg_world_orbit = "rbxassetid://132253109034697",
	bg_world_obby = "rbxassetid://92160008578384",
	nug_goldbar = "rbxassetid://124830630922651",
	nug_candy = "rbxassetid://76352064412264",
	nug_cash = "rbxassetid://125468570880015",
	nug_gummy = "rbxassetid://100111964357987",
	nug_diamond = "rbxassetid://78106588074546",
	nug_tinyduck = "rbxassetid://78247980987243",
	nug_galaxy = "rbxassetid://138108031955751",
	nug_almond = "rbxassetid://126678906667130",
	nug_bananino = "rbxassetid://75318146770058",
	nug_pizza = "rbxassetid://86867321830329",
	relic_toaster = "rbxassetid://96816234893305",
	relic_spoon = "rbxassetid://131533966313870",
	relic_exitsign = "rbxassetid://103230131780983",
	relic_lamp = "rbxassetid://120704012366443",
	relic_croc = "rbxassetid://103048242983439",
	relic_sneaker = "rbxassetid://72989608236619",
	crate_golden = "rbxassetid://138708995320860",
	crate_void = "rbxassetid://114143149822955",
	crate_stardust = "rbxassetid://98848296947169",
	crate_vault = "rbxassetid://133834605294182",
	crate_backrooms = "rbxassetid://100103354256912",
	crate_brainrot = "rbxassetid://116873576459876",
	critter_banana = "rbxassetid://117824920800216",
	critter_rock = "rbxassetid://133224068391408",
	critter_cup = "rbxassetid://72796079263165",
	entity = "rbxassetid://124722445223332",
	bg_world_backrooms = "rbxassetid://84636783199354",
	bg_world_brainrot = "rbxassetid://117475301767149",
	relic_banana = "rbxassetid://107643621869695",
	relic_fish = "rbxassetid://92286376629352",
	relic_baguette = "rbxassetid://114636995656452",
	relic_candy = "rbxassetid://91964687620111",
	relic_bone = "rbxassetid://74182203045185",
	relic_cactus = "rbxassetid://95173641882449",
	relic_bolt = "rbxassetid://118275073015193",
	relic_crystal = "rbxassetid://126267359803433",
	relic_pizza = "rbxassetid://82752730991791",
	relic_fang = "rbxassetid://94469045800511",
	relic_frost = "rbxassetid://85685665598740",
	relic_drill = "rbxassetid://127309353327651",
	relic_galaxy = "rbxassetid://93916407968652",
	relic_phoenix = "rbxassetid://79267549276811",
	relic_duck = "rbxassetid://129974224803274",
	relic_plunger = "rbxassetid://88366292022144",
	crate_miner = "rbxassetid://133588693132591",
	crate_gem = "rbxassetid://124162360580233",
	crate_cosmic = "rbxassetid://94873375035676",
	icon_gear = "rbxassetid://98438405289473",
	icon_trophy = "rbxassetid://110400903874810",
	icon_quest = "rbxassetid://83417996791095",
	goblin = "rbxassetid://94832694744351",
	pinata = "rbxassetid://125063063517574",
	lucky_star = "rbxassetid://74303076458336",
	icon_x2 = "rbxassetid://99529362296920",
	icon_gift = "rbxassetid://125619934437667",
	icon_clover = "rbxassetid://131180838118996",
	icon_skip = "rbxassetid://73772883511923",
	ore_bubblegum = "rbxassetid://88072038110214",
	ore_robotium = "rbxassetid://76285653620215",
	ore_infinitite = "rbxassetid://132679435567251",
	pick_void = "rbxassetid://105366540254988",
	pick_chrono = "rbxassetid://120487853274333",
	pick_infinity = "rbxassetid://106065250924651",
	bg_zone_1 = "rbxassetid://91456557678343",
	bg_zone_2 = "rbxassetid://121290875591509",
	bg_zone_3 = "rbxassetid://105224447582517",
	bg_zone_4 = "rbxassetid://115776157312381",
	bg_zone_5 = "rbxassetid://138877870583670",
	bg_zone_6 = "rbxassetid://120336719914996",
	bg_zone_7 = "rbxassetid://129412731934440",
	bg_zone_8 = "rbxassetid://89601052886846",
	bg_zone_9 = "rbxassetid://137191915512896",
	bg_zone_10 = "rbxassetid://123876217130041",
	bg_zone_11 = "rbxassetid://95231164761923",
	bg_zone_12 = "rbxassetid://128577905595824",
	bg_zone_13 = "rbxassetid://108111794389481",
	bg_zone_14 = "rbxassetid://100208203642705",
	bg_zone_15 = "rbxassetid://108959739454632",
	cart_cosmic = "rbxassetid://118957298638311",
	cart_rainbow = "rbxassetid://119833999366801",
	icon_fever = "rbxassetid://111999900453422",
	icon_dex = "rbxassetid://116892420988487",
	icon_ascend = "rbxassetid://77497041736689",
	skill_meteor = "rbxassetid://92473355163428",
	skill_warp = "rbxassetid://103672263351754",
	skill_magnet = "rbxassetid://116493008376701",
	skill_punch = "rbxassetid://121028433450078",
	ore_omeganite = "rbxassetid://81749073264466",
	ore_chronium = "rbxassetid://139252742340288",
	ore_prismite = "rbxassetid://81458387510749",
	pick_omega = "rbxassetid://77288548783873",
	pick_dragon = "rbxassetid://83551102109247",
	pick_rainbow = "rbxassetid://114652871588533",
	pick_plasma = "rbxassetid://78212506463750",
	ring = "rbxassetid://89234030877205",
	glow = "rbxassetid://85813526374313",
	bg_wall = "rbxassetid://135057671709242",
	cart_diamond = "rbxassetid://95005172823883",
	cart_gold = "rbxassetid://106531537424582",
	cart_iron = "rbxassetid://105068883015370",
	cart_stone = "rbxassetid://117581497265719",
	cart_wood = "rbxassetid://126187804287082",
	chest = "rbxassetid://104505643326306",
	golem = "rbxassetid://84684188857776",
	icon_carts = "rbxassetid://99816272233175",
	icon_coin = "rbxassetid://111871560314323",
	icon_daily = "rbxassetid://90568039421340",
	icon_dig = "rbxassetid://81640758402504",
	icon_gem = "rbxassetid://121712154941001",
	icon_goals = "rbxassetid://79246970077944",
	icon_help = "rbxassetid://107836031872154",
	icon_rebirth = "rbxassetid://129856336855282",
	icon_skills = "rbxassetid://114486472634744",
	icon_store = "rbxassetid://103310624144894",
	icon_trails = "rbxassetid://124963971120361",
	nugget = "rbxassetid://75419192716439",
	ore_amethyst = "rbxassetid://94690555258634",
	ore_coal = "rbxassetid://82899097412828",
	ore_copper = "rbxassetid://75998090924023",
	ore_diamond = "rbxassetid://133668714101050",
	ore_emerald = "rbxassetid://78413696041329",
	ore_gold = "rbxassetid://128192049339888",
	ore_iron = "rbxassetid://122471870958781",
	ore_mythril = "rbxassetid://99426344450532",
	ore_obsidian = "rbxassetid://79213292997693",
	ore_ruby = "rbxassetid://93838839079487",
	ore_sapphire = "rbxassetid://114636555076703",
	ore_starstone = "rbxassetid://127528225188849",
	ore_stone = "rbxassetid://140591725203487",
	ore_voidcrystal = "rbxassetid://109787474411370",
	pick_cosmic = "rbxassetid://105044030093320",
	pick_diamond = "rbxassetid://90988939244560",
	pick_golden = "rbxassetid://121155561596568",
	pick_iron = "rbxassetid://125890254938349",
	pick_mythril = "rbxassetid://82554983821320",
	pick_starforged = "rbxassetid://124733934097525",
	pick_stone = "rbxassetid://122110385627038",
	pick_wooden = "rbxassetid://81089615549205",
	skill_drill = "rbxassetid://116210329572064",
	skill_goldrush = "rbxassetid://76125591704659",
	skill_multiball = "rbxassetid://112708270877253",
	skill_tnt = "rbxassetid://75547557995364",
	-- v0.15 placeholder eggs (tools/make_eggs.py)
	egg_basic = "rbxassetid://125999549381199",
	egg_spotted = "rbxassetid://131867582378581",
	egg_gem = "rbxassetid://131107521220251",
	egg_magma = "rbxassetid://93123626850362",
	egg_cosmic = "rbxassetid://132632724992055",
	egg_star = "rbxassetid://108469626424334",
	-- v0.13 item art (Gemini sheets)
	icon_auto = "rbxassetid://126755142045761",
	icon_check = "rbxassetid://129575004925554",
	icon_coinboost = "rbxassetid://90599252379903",
	icon_gemboost = "rbxassetid://132386243783598",
	icon_lock = "rbxassetid://115150155833921",
	icon_luckboost = "rbxassetid://110598836879121",
	icon_play = "rbxassetid://136070033611034",
	icon_vip = "rbxassetid://118712279011570",
	-- v0.15 pets, eggs, sheet 10 (Gemini)
	chest_boss = "rbxassetid://90735026280371",
	icon_firstclear = "rbxassetid://86608974392976",
	icon_pets = "rbxassetid://112503485704253",
	pet_angelbunny = "rbxassetid://137293495108822",
	pet_cartcat = "rbxassetid://85476252122057",
	pet_cloverbun = "rbxassetid://93140742916284",
	pet_cosmicwhale = "rbxassetid://75214309867686",
	pet_crystalowl = "rbxassetid://121938071096794",
	pet_discosloth = "rbxassetid://79086756663685",
	pet_drillmole = "rbxassetid://99033932596632",
	pet_duckling = "rbxassetid://87442286094961",
	pet_dustbat = "rbxassetid://71041565426144",
	pet_frostbear = "rbxassetid://71730942676400",
	pet_gemfox = "rbxassetid://138945813912244",
	pet_glitchcat = "rbxassetid://86637572499400",
	pet_goldhamster = "rbxassetid://93775222714636",
	pet_infinitaxolotl = "rbxassetid://91713260332196",
	pet_magmapig = "rbxassetid://113622679425659",
	pet_neondragon = "rbxassetid://139613825237980",
	pet_pebblepup = "rbxassetid://115284533222306",
	pet_prismphoenix = "rbxassetid://136495517800377",
	pet_rainbowcorn = "rbxassetid://103455320275921",
	pet_rockcrab = "rbxassetid://81450180640850",
	pet_starjelly = "rbxassetid://130535015468393",
	pet_sunlion = "rbxassetid://83427524988172",
	pet_thunderyak = "rbxassetid://122646096966903",
	pet_voidsquid = "rbxassetid://71280948961915",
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
-- v0.12: 21 zones. The six themed worlds are real zones you dig into (3, 6, 9, 12, 15, 18).
-- old = index in the 15-zone layout (art, music and save migration).
Config.Zones = {
	{ old = 1, boss = "boss_2", golem = "BOULDER BOB", bossDesc = "STOMPS AND SHAKES THE BOARD", bg = "bg_zone_1", music = 1, name = "PEBBLE PIT", maxOre = 5, mult = 1, digCost = 0, golemHp = 0, tint = C(170, 140, 255), sky = C(36, 16, 70), ambient = "dust", amb = C(200, 180, 150) },
	{ old = 2, boss = "boss_gloomy", bg = "bg_zone_2", music = 2, name = "GLOOMY GLOOMS", golem = "GLOOMY GUS", bossDesc = "MAKES IT RAIN ON THE BOARD", maxOre = 6, mult = 1.6, digCost = 1400, golemHp = 70, tint = C(90, 170, 255), sky = C(14, 30, 80), ambient = "dust", amb = C(180, 190, 220) },
	{ name = "BLOCKLANDS", theme = "blocklands", golem = "KING CUBEBEARD", bossDesc = "STACKS BLOCKS AND THROWS TNT", boss = "boss_blocklands", bg = "bg_world_blocklands", music = "world_blocklands", maxOre = 7, mult = 2.6, digCost = 16000, golemHp = 270, tint = C(120, 220, 90), sky = C(110, 180, 255), ambient = "dust", amb = C(200, 255, 170) },
	{ old = 3, boss = "boss_3", bg = "bg_zone_3", music = 3, name = "BRRR-ZONE", golem = "CHILLY GARY", bossDesc = "BLOWS A FREEZING WIND", maxOre = 8, mult = 4.3, digCost = 170000, golemHp = 1100, tint = C(140, 230, 255), sky = C(10, 60, 110), ambient = "snow", amb = C(230, 245, 255) },
	{ old = 4, boss = "boss_4", bg = "bg_zone_4", music = 4, name = "SPARKLE GROTTO", golem = "SHINY STEVE", bossDesc = "BLINDS YOU WITH SPARKLES", maxOre = 8, mult = 7, digCost = 2.4e+6, golemHp = 4100, tint = C(230, 120, 255), sky = C(60, 10, 110), ambient = "sparkle", amb = C(170, 240, 255) },
	{ name = "THE BACKROOMS", theme = "backrooms", golem = "FLICKER FRANK", bossDesc = "TURNS THE LIGHTS OFF", boss = "boss_backrooms", bg = "bg_world_backrooms", music = "world_backrooms", maxOre = 9, mult = 11, digCost = 3.2e+7, golemHp = 15000, tint = C(255, 230, 120), sky = C(70, 60, 20), ambient = "dust", amb = C(255, 240, 160) },
	{ old = 5, boss = "boss_5", bg = "bg_zone_5", music = 5, name = "SPICY MAGMA", golem = "MAGMA MIKE", bossDesc = "ERUPTS IN LAVA EMBERS", maxOre = 10, mult = 18, digCost = 4.2e+8, golemHp = 58000, tint = C(255, 110, 60), sky = C(110, 20, 30), ambient = "ember", amb = C(255, 140, 50) },
	{ old = 6, boss = "boss_6", bg = "bg_zone_6", music = 6, name = "MUSHROOM MADNESS", golem = "SPORE-LORD", bossDesc = "PUFFS CLOUDS OF SPORES", maxOre = 10, mult = 30, digCost = 5.5e+9, golemHp = 210000, tint = C(80, 255, 170), sky = C(10, 80, 60), ambient = "spore", amb = C(140, 255, 200) },
	{ name = "PIXEL KINGDOM", theme = "pixel", golem = "THE PIXEL TYRANT", bossDesc = "STOMPS AND SPITS 8-BIT FIRE", boss = "boss_pixel", bg = "bg_world_pixel", music = "world_pixel", maxOre = 11, mult = 49, digCost = 7.3e+10, golemHp = 760000, tint = C(255, 200, 60), sky = C(90, 140, 255), ambient = "sparkle", amb = C(255, 230, 120) },
	{ old = 7, boss = "boss_7", bg = "bg_zone_7", music = 7, name = "GRANDPA RUINS", golem = "MUMMY ROCK", bossDesc = "KICKS UP A SANDSTORM", maxOre = 12, mult = 79, digCost = 9.7e+11, golemHp = 2.8e+6, tint = C(255, 210, 100), sky = C(90, 60, 10), ambient = "sand", amb = C(255, 220, 150) },
	{ old = 8, boss = "boss_8", bg = "bg_zone_8", music = 8, name = "HOT CORE", golem = "KING KABOOM", bossDesc = "BLOWS UP ORES (FREE NUGGETS!)", maxOre = 12, mult = 130, digCost = 1.3e+13, golemHp = 1e+7, tint = C(255, 150, 40), sky = C(120, 40, 0), ambient = "ember", amb = C(255, 230, 120) },
	{ name = "BRAINROT BAY", theme = "brainrot", golem = "CHEF SHARKUCCINO", bossDesc = "SHUFFLES THE CARTS WITH CHAOS", boss = "boss_brainrot", bg = "bg_world_brainrot", music = "world_brainrot", maxOre = 13, mult = 210, digCost = 1.7e+14, golemHp = 2.2e+7, tint = C(255, 150, 220), sky = C(60, 140, 220), ambient = "spore", amb = C(255, 200, 240) },
	{ old = 9, boss = "boss_9", bg = "bg_zone_9", music = 9, name = "THE VOID-O", golem = "NOTHING NED", bossDesc = "FADES IN AND OUT OF EXISTENCE", maxOre = 14, mult = 340, digCost = 1.3e+15, golemHp = 4.4e+7, tint = C(200, 90, 255), sky = C(40, 0, 80), ambient = "star", amb = C(220, 180, 255) },
	{ old = 10, boss = "boss_10", bg = "bg_zone_10", music = 10, name = "COSMIC DISCO", golem = "GALAXY GUS", bossDesc = "SUMMONS SHOOTING STARS", maxOre = 15, mult = 550, digCost = 7e+15, golemHp = 9.1e+7, tint = C(120, 140, 255), sky = C(10, 0, 50), ambient = "star", amb = C(255, 255, 255) },
	{ name = "ORBIT STATION", theme = "orbit", golem = "COMMANDER ZORP", bossDesc = "BEAMS UP YOUR PICKAXES", boss = "boss_orbit", bg = "bg_world_orbit", music = "world_orbit", maxOre = 16, mult = 890, digCost = 7.6e+16, golemHp = 2.3e+8, tint = C(120, 200, 255), sky = C(8, 8, 36), ambient = "star", amb = C(200, 230, 255) },
	{ old = 11, boss = "boss_11", bg = "bg_zone_11", music = 11, name = "CANDY CAVERNS", golem = "GUMMY GOLIATH", bossDesc = "BOUNCES ALL OVER THE PLACE", maxOre = 17, mult = 1400, digCost = 1.2e+18, golemHp = 7.7e+8, tint = C(255, 140, 220), sky = C(90, 20, 80), ambient = "sparkle", amb = C(255, 200, 240) },
	{ old = 12, boss = "boss_12", bg = "bg_zone_12", music = 12, name = "ROBOT FACTORY", golem = "BEEP-BOOP 3000", bossDesc = "FIRES LASER BEAMS", maxOre = 18, mult = 2400, digCost = 2.3e+19, golemHp = 2.9e+9, tint = C(120, 255, 200), sky = C(10, 40, 50), ambient = "ember", amb = C(120, 255, 220) },
	{ name = "SKY OBBY", theme = "obby", golem = "THE OBBY OVERLORD", bossDesc = "BUILDS LAVA BRICKS", boss = "boss_obby", bg = "bg_world_obby", music = "world_obby", maxOre = 18, mult = 3800, digCost = 4e+20, golemHp = 1e+10, tint = C(255, 110, 110), sky = C(130, 200, 255), ambient = "sparkle", amb = C(255, 220, 220) },
	{ old = 13, boss = "boss_13", bg = "bg_zone_13", music = 13, name = "DREAMLAND", golem = "SNOOZE KING", bossDesc = "FALLS ASLEEP MID-FIGHT", maxOre = 19, mult = 6200, digCost = 7.5e+21, golemHp = 3.5e+10, tint = C(180, 160, 255), sky = C(40, 30, 100), ambient = "spore", amb = C(220, 210, 255) },
	{ old = 14, boss = "boss_14", bg = "bg_zone_14", music = 14, name = "GLITCH ZONE", golem = "ERR0R GOLEM", bossDesc = "GLITCHES THROUGH REALITY", maxOre = 20, mult = 10000, digCost = 1.5e+23, golemHp = 1.2e+11, tint = C(60, 255, 120), sky = C(0, 30, 10), ambient = "sparkle", amb = C(60, 255, 120) },
	{ old = 15, boss = "boss_15", bg = "bg_zone_15", music = 15, name = "THE END?", golem = "THE LAST ROCK", bossDesc = "GOES INTO A RAGE AT LOW HP", maxOre = 20, mult = 16000, digCost = 3e+24, golemHp = 4e+11, tint = C(255, 255, 255), sky = C(30, 30, 40), ambient = "star", amb = C(255, 255, 255) },
}
-- v0.16: every zone ENDS with its own boss (zone.boss / zone.golem = the boss you fight to leave it).
-- The fight uses the next zone's dig cost and HP: Config.gate(zone). The last zone's boss is a
-- repeatable FINAL BOSS that gets tougher (and pays more) every time.
Config.FinalGate = { costMult = 25, hpMult = 10, growth = 1.6 }
function Config.gate(zone, finalKills)
	local nxt = Config.Zones[zone + 1]
	if nxt then
		return nxt
	end
	local last = Config.Zones[#Config.Zones]
	local g = Config.FinalGate.growth ^ (finalKills or 0)
	return { digCost = math.floor(last.digCost * Config.FinalGate.costMult * g), golemHp = math.floor(last.golemHp * Config.FinalGate.hpMult * g), final = true, mult = last.mult, maxOre = last.maxOre }
end
-- each boss's personality on the board: colour, taunt, idle motion and signature move
Config.BossLook = {
	boss_2 = { color = C(150, 145, 160), taunt = "STOMP!", move = "stomp" },
	boss_gloomy = { color = C(140, 160, 200), taunt = "SO GLOOMY...", move = "rain" },
	boss_blocklands = { color = C(120, 220, 90), taunt = "TNT TIME!", move = "explode" },
	boss_3 = { color = C(160, 230, 255), taunt = "BRRRR!", move = "burst" },
	boss_4 = { color = C(230, 160, 255), taunt = "SO SHINY!", move = "zap" },
	boss_backrooms = { color = C(255, 240, 150), taunt = "*FLICKER*", idle = "fade", move = "burst" },
	boss_5 = { color = C(255, 130, 30), taunt = "HOT HOT HOT!", move = "explode" },
	boss_6 = { color = C(255, 140, 180), taunt = "ACHOO!", move = "burst" },
	boss_pixel = { color = C(255, 110, 40), taunt = "RAWR!", move = "rain" },
	boss_7 = { color = C(240, 220, 160), taunt = "SANDSTORM!", move = "rain" },
	boss_8 = { color = C(255, 80, 60), taunt = "KABOOM!", move = "explode" },
	boss_brainrot = { color = C(80, 200, 255), taunt = "CHAOS!", move = "zap" },
	boss_9 = { color = C(140, 60, 255), taunt = "...", idle = "fade", move = "burst" },
	boss_10 = { color = C(120, 140, 255), taunt = "WOOOSH!", move = "rain" },
	boss_orbit = { color = C(120, 255, 140), taunt = "BEAM UP!", move = "zap" },
	boss_11 = { color = C(255, 120, 180), taunt = "BOING!", idle = "bounce", move = "burst" },
	boss_12 = { color = C(80, 255, 220), taunt = "BEEP BOOP!", move = "zap" },
	boss_obby = { color = C(255, 90, 60), taunt = "LAVA BRICKS!", move = "explode" },
	boss_13 = { color = C(190, 170, 255), taunt = "ZZZ...", idle = "float", move = "burst" },
	boss_14 = { color = C(60, 255, 120), taunt = "ERR0R!", idle = "glitch", move = "zap" },
	boss_15 = { color = C(255, 240, 200), taunt = "RAAAGH!", idle = "rage", move = "stomp" },
}

-- v0.15 HARDER: deeper zones cost more and bosses are tougher; pets make up the difference
Config.ZoneHardness = { dig = 1.3, hp = 1.25 }
for i, z in Config.Zones do
	z.digCost = math.floor(z.digCost * Config.ZoneHardness.dig ^ (i - 1))
	z.golemHp = math.floor(z.golemHp * Config.ZoneHardness.hp ^ (i - 1))
end

-- v0.17.5 EARLY PACE: the first worlds take longer so new players actually get to enjoy each one
-- (no-pass target: zone 2 ~4m, zone 3 ~8m, zone 4 ~13m, zone 5 ~19m). Multiplies dig cost and boss HP.
Config.EarlyPace = { [2] = { 8, 4 }, [3] = { 50, 8 }, [4] = { 100, 10 }, [5] = { 80, 10 }, [6] = { 60, 8 }, [7] = { 30, 5 }, [8] = { 12, 3 }, [9] = { 5, 2 }, [10] = { 2.5, 1.5 }, [11] = { 1.5, 1.2 } }
for i, m in Config.EarlyPace do
	local z = Config.Zones[i]
	z.digCost = math.floor(z.digCost * m[1])
	z.golemHp = math.floor(z.golemHp * m[2])
end

function Config.golemGems(zone)
	return 2 + zone
end

-- Coin upgrades (reset on rebirth). cost = baseCost * growth ^ level
Config.Upgrades = {
	{ id = "durability", name = "STURDY STICK", desc = "MORE HITS", icon = "pick_iron", baseCost = 30, growth = 1.8, max = 40 },
	{ id = "veins", name = "MORE ORE!", desc = "MORE ORE", icon = "ore_coal", baseCost = 15, growth = 1.5, max = 32 },
	{ id = "prospect", name = "SHINY SNIFFER", desc = "RARER ORE", icon = "ore_gold", baseCost = 60, growth = 1.75, max = 45 },
	{ id = "balls", name = "MORE PICKAXES", desc = "+1 PICKAXE", icon = "skill_multiball", baseCost = 100, growth = 4, max = 8 },
	{ id = "speed", name = "SPEEDY DROPS", desc = "FASTER DROPS", icon = "icon_skills", baseCost = 50, growth = 1.9, max = 20 },
	{ id = "fortune", name = "DOUBLE TROUBLE", desc = "2X NUGGETS", icon = "ore_emerald", baseCost = 250, growth = 1.85, max = 25 },
	{ id = "haul", name = "BIG HAUL", desc = "CART BONUS", icon = "icon_carts", baseCost = 800, growth = 1.9, max = 30 },
	{ id = "combo", name = "COMBO CRAZE", desc = "BIGGER COMBOS", icon = "icon_trails", baseCost = 1500, growth = 1.9, max = 20 },
	{ id = "blast", name = "KABOOM!", desc = "EXPLOSIONS", icon = "skill_tnt", baseCost = 5000, growth = 2, max = 20 },
	{ id = "treasure", name = "TREASURE NOSE", desc = "MORE CHESTS", icon = "chest", baseCost = 3000, growth = 2, max = 15 },
	{ id = "grinder", name = "GOLEM GRINDER", desc = "BOSS DAMAGE", icon = "skill_punch", baseCost = 2000, growth = 2.4, max = 25 },
	{ id = "crit", name = "CRITICAL BONK", desc = "x10 CRITS", icon = "icon_fever", baseCost = 20000, growth = 2.1, max = 25 },
	{ id = "stars", name = "STAR CATCHER", desc = "MORE STARS", icon = "lucky_star", baseCost = 8000, growth = 2.3, max = 10 },
	{ id = "luck", name = "LUCKY CHARM", desc = "SHINIER NUGGETS", icon = "icon_clover", baseCost = 1e+06, growth = 2.2, max = 20 },
}

Config.UpgradeCapZone = 14 -- upgrade caps: 25% of max at zone 1, growing to 100% at this zone
-- v0.16 OVERDRIVE: once caps are fully open, upgrades have NO maximum. Levels past the
-- normal max keep the upgrade's effect at max and add +5% coins each (all upgrades stack).
Config.Overdrive = { coins = 0.05, costMult = 2, growth = 1.45 }

-- Minecarts: each one is upgraded on its own (tap a cart). Carts are indexed by
-- distance from the centre (0 = middle, 4 = corner). Corners are hard to reach,
-- so they start a bit higher and gain more per level.
Config.Carts = {
	max = 100,
	base = { 1, 1.05, 1.3, 1.8, 2.7 },
	step = { 0.1, 0.13, 0.2, 0.34, 0.56 },
	baseCost = 120,
	growth = 1.75,
	costByEdge = { 1, 1.12, 1.3, 1.6, 2 },
}

-- Active skills: unlocked by reaching a zone (kept through rebirth). Upgrade with gems.
-- Equip the ones you like into your skill slots (4, more with constellations).
Config.Skills = {
	{ id = "multiball", name = "PICKAXE PARTY", desc = "PICKAXE STORM", unlock = 2, cooldown = 25, color = C(220, 225, 240), maxLevel = 10, upBase = 2, upGrowth = 1.5 },
	{ id = "tnt", name = "BOOM BOOM", desc = "EXPLODING PICKAXES", unlock = 4, cooldown = 30, color = C(232, 64, 60), maxLevel = 10, upBase = 3, upGrowth = 1.5 },
	{ id = "goldrush", name = "MONEY MADNESS", desc = "x2 COINS", unlock = 5, cooldown = 60, color = C(255, 206, 60), maxLevel = 10, upBase = 4, upGrowth = 1.5 },
	{ id = "punch", name = "GOLEM PUNCH", desc = "MEGA PUNCH", unlock = 5, cooldown = 35, color = C(255, 90, 60), maxLevel = 10, upBase = 4, upGrowth = 1.5 },
	{ id = "drill", name = "DRILLZILLA", desc = "DRILLS DOWN", unlock = 7, cooldown = 40, color = C(90, 222, 255), maxLevel = 10, upBase = 5, upGrowth = 1.5 },
	{ id = "magnet", name = "MAGNET MANIA", desc = "NUGGET MAGNET", unlock = 8, cooldown = 45, color = C(255, 60, 100), maxLevel = 10, upBase = 6, upGrowth = 1.5 },
	{ id = "warp", name = "SLOW-MO", desc = "FLOATY PICKAXES", unlock = 10, cooldown = 50, color = C(150, 130, 255), maxLevel = 10, upBase = 7, upGrowth = 1.5 },
	{ id = "meteor", name = "METEOR SHOWER", desc = "METEOR SHOWER", unlock = 11, cooldown = 60, color = C(255, 150, 40), maxLevel = 10, upBase = 8, upGrowth = 1.5 },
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
Config.Rebirth = { minZone = 4, gemScale = 3, coinUnit = 1e5 }
-- v0.12: zone index -> "depth" on the old 15-zone scale (keeps gem rewards balanced)
function Config.zoneDepth(z)
	return 1 + ((z or 1) - 1) * 14 / 20
end

-- v0.12: the themed world id of a zone (nil for normal mine zones)
function Config.zoneTheme(z)
	local zz = Config.Zones[z or 1]
	return zz and zz.theme or nil
end

-- old 15-zone index -> new 21-zone index (save migration)
Config.ZoneFromOld = {}
for i, z in Config.Zones do
	if z.old then
		Config.ZoneFromOld[z.old] = i
	end
end

function Config.rebirthGems(zone, runCoins)
	if zone < Config.Rebirth.minZone then
		return 0
	end
	return math.max(1, math.floor(Config.Rebirth.gemScale * ((runCoins or 0) / Config.Rebirth.coinUnit) ^ (1 / 3)))
end

Config.Perks = {
	{ id = "coins", name = "GREEDY GOBLIN", desc = "+15% COINS", icon = "icon_coin", baseCost = 2, growth = 1.6, max = 60 },
	{ id = "power", name = "MEGA MUSCLES", desc = "+25% BOSS DAMAGE", icon = "pick_stone", baseCost = 2, growth = 1.6, max = 40 },
	{ id = "gemboost", name = "GEM MAGNET", desc = "+15% GEMS", icon = "icon_gem", baseCost = 5, growth = 1.7, max = 20 },
	{ id = "veinstart", name = "OLD VEINS", desc = "+2 STARTING ORE", icon = "ore_iron", baseCost = 3, growth = 1.8, max = 10 },
	{ id = "cartstart", name = "GREASY WHEELS", desc = "+10% CARTS", icon = "icon_carts", baseCost = 3, growth = 1.6, max = 30 },
	{ id = "haste", name = "ZOOMIES", desc = "-6% COOLDOWNS", icon = "icon_skills", baseCost = 4, growth = 1.8, max = 8 },
	{ id = "duration", name = "LONGER PARTY", desc = "+15% BOOST TIME", icon = "icon_daily", baseCost = 4, growth = 1.7, max = 10 },
	{ id = "wisdom", name = "BIG BRAIN", desc = "+25% XP", icon = "icon_goals", baseCost = 3, growth = 1.6, max = 20 },
	{ id = "offline", name = "NAP MINER", desc = "+1H OFFLINE", icon = "icon_dig", baseCost = 5, growth = 1.8, max = 10 },
	{ id = "headstart", name = "POCKET MONEY", desc = "STARTING COINS", icon = "icon_store", baseCost = 3, growth = 1.9, max = 10 },
}

-- ASCENSION (endgame): reach zone 14 to ascend. Resets rebirths, gems and perks
-- too, for STARDUST. Stardust buys constellations: huge permanent upgrades.
Config.Ascend = { minZone = 14, unit = 1e15, scale = 3 }
function Config.stardustFor(ascCoins)
	return math.max(1, math.floor(Config.Ascend.scale * ((ascCoins or 0) / Config.Ascend.unit) ^ 0.3))
end
Config.Constellations = {
	{ id = "dipper", name = "BIG DIPPER", desc = "x1.5 COINS", icon = "icon_coin", baseCost = 1, growth = 1.6, max = 50 },
	{ id = "orion", name = "ORION'S BELT", desc = "+1 SKILL SLOT", icon = "icon_skills", baseCost = 3, growth = 4, max = 2 },
	{ id = "comet", name = "GEM COMET", desc = "+50% GEMS", icon = "icon_gem", baseCost = 2, growth = 1.7, max = 20 },
	{ id = "warpstart", name = "WARP START", desc = "BETTER START PICK", icon = "pick_golden", baseCost = 2, growth = 2.5, max = 4 },
	{ id = "bigcarts", name = "STAR CARTS", desc = "+25% CARTS", icon = "icon_carts", baseCost = 1, growth = 1.6, max = 40 },
	{ id = "feverstar", name = "FEVER STAR", desc = "LONGER FEVER", icon = "icon_fever", baseCost = 2, growth = 1.8, max = 10 },
	{ id = "hercules", name = "HERCULES", desc = "x1.6 BOSS DAMAGE", icon = "skill_punch", baseCost = 1, growth = 1.7, max = 30 },
	{ id = "skillstar", name = "SKILL STAR", desc = "-5% COOLDOWNS", icon = "skill_meteor", baseCost = 2, growth = 1.8, max = 8 },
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
	{ id = "frost", name = "FROST", trail = "spark", trailColor = C(220, 245, 255), unlock = { kind = "zone", value = 4 } },
	{ id = "blood", name = "REDSTONE", trail = "square", trailColor = C(230, 40, 40), unlock = { kind = "rebirth", value = 1 } },
	{ id = "nugget", name = "GOLD DUST", trail = "spark", trailColor = C(255, 220, 90), unlock = { kind = "zone", value = 5 } },
	{ id = "crystal", name = "CRYSTAL", trail = "spark", trailColor = C(200, 160, 255), unlock = { kind = "gems", value = 20 } },
	{ id = "toxic", name = "TOXIC", trail = "drip", trailColor = C(140, 255, 120), unlock = { kind = "zone", value = 8 } },
	{ id = "magma", name = "MAGMA", trail = "flame", trailColor = C(255, 90, 20), unlock = { kind = "goal", value = "golems_3" } },
	{ id = "galaxy", name = "GALAXY", trail = "star", trailColor = C(200, 160, 255), unlock = { kind = "rebirth", value = 5 } },
	{ id = "rainbow", name = "RAINBOW", trail = "rainbow", trailColor = C(255, 255, 255), unlock = { kind = "level", value = 40 } },
	{ id = "void", name = "VOID", trail = "star", trailColor = C(255, 60, 220), unlock = { kind = "zone", value = 13 } },
	{ id = "crown", name = "ROYAL", trail = "spark", trailColor = C(255, 230, 120), unlock = { kind = "pass", value = "vip" } },
	{ id = "candy", name = "SPRINKLES", trail = "rainbow", trailColor = C(255, 140, 220), unlock = { kind = "zone", value = 16 } },
	{ id = "stardust", name = "STARDUST", trail = "star", trailColor = C(255, 240, 160), unlock = { kind = "ascend", value = 1 } },
	{ id = "glitch", name = "GLITCH", trail = "spark", trailColor = C(60, 255, 120), unlock = { kind = "zone", value = 20 } },
	{ id = "fever", name = "ON FIRE", trail = "flame", trailColor = C(255, 60, 140), unlock = { kind = "goal", value = "fevers_50" } },
	{ id = "champion", name = "CHAMPION", trail = "rainbow", trailColor = C(255, 215, 90), unlock = { kind = "reward", value = "MINER PASS" } },
}
Config.SkinCollectionBonus = 0.03

-- Goals (achievements). v0.20: every goal gives a PERMANENT boost (so they never stop mattering) plus gems that
-- grow with the player. After the listed steps a goal goes on for ever: each step is `grow` times the last one.
Config.Goals = {
	{ stat = "mined", name = "MINER", desc = "MINE %s NUGGETS", icon = "icon_dex", boost = "coins", grow = 10, goals = { 200, 2000, 20000, 200000, 2000000 } },
	{ stat = "zone", name = "DEEP DIVER", desc = "REACH ZONE %s", icon = "icon_dig", boost = "coins", goals = { 2, 4, 7, 10, 14, 18, 21 } },
	{ stat = "golems", name = "BOSS SMASHER", desc = "BEAT %s BOSSES", icon = "golem", boost = "golem", grow = 3, goals = { 1, 3, 10, 30 } },
	{ stat = "level", name = "VETERAN", desc = "REACH LEVEL %s", icon = "icon_trophy", boost = "coins", grow = 1.5, goals = { 10, 25, 50, 75, 100 } },
	{ stat = "hauls", name = "SURVIVOR", desc = "LAND %s IN CARTS", icon = "icon_carts", boost = "coins", grow = 10, goals = { 10, 100, 1000, 10000 } },
	{ stat = "chests", name = "TREASURE HUNTER", desc = "OPEN %s CHESTS", icon = "crate_gem", boost = "luck", grow = 3, goals = { 5, 25, 100, 400 } },
	{ stat = "hatched", name = "PET PARENT", desc = "HATCH %s PETS", icon = "icon_pets", boost = "golem", grow = 3, goals = { 1, 10, 50, 250, 1000 } },
	{ stat = "skills", name = "SKILLFUL", desc = "USE %s SKILLS", icon = "icon_skills", boost = "xp", grow = 3, goals = { 10, 50, 250, 1000 } },
	{ stat = "fevers", name = "FEVER DREAM", desc = "GET %s FEVERS", icon = "icon_fever", boost = "coins", grow = 3, goals = { 5, 50, 250, 1000 } },
	{ stat = "rebirths", name = "REBORN", desc = "REBIRTH %s TIMES", icon = "icon_rebirth", boost = "gems", grow = 2, goals = { 1, 3, 5, 10, 25 } },
	{ stat = "stars", name = "COLLECTOR", desc = "GET %s ORE-DEX STARS", icon = "icon_dex", boost = "luck", goals = { 5, 15, 30, 50, 85 } },
	{ stat = "ascensions", name = "STARGAZER", desc = "ASCEND %s TIMES", icon = "icon_ascend", boost = "gems", grow = 2, goals = { 1, 3, 10 } },
}
-- permanent boost per finished step
Config.GoalBoost = { coins = 0.05, golem = 0.1, luck = 0.03, xp = 0.1, gems = 0.03 }
function Config.goalReward(tier)
	return 2 + tier * 3
end

-- Combo: nuggets landing within `window` seconds of each other build a combo.
Config.Combo = { window = 1.0, perCatch = 0.01 }

-- Monetization. An id of 0 shows the item as "SOON" and it can't be bought.
-- v0.21 SHOP RULES: every item needs a good reason to exist.
--   1. Whatever plays the game for you can be earned free (AUTO: see Stats.derive). A pass only gives it sooner.
--   2. One item per effect: never sell the same thing twice at two prices.
--   3. No paid wheel spins, no paid skips of a cooldown.
--   4. Random items show their odds, equal the server's odds, and have a guaranteed minimum.
-- `retired = true`: off sale on Roblox and hidden in the shop. Owners keep the effect for ever, and the
-- handlers stay so a late receipt is still granted. Never delete a retired entry.
Config.GamePasses = {
	{ key = "vip", id = 2118296748, price = 99, icon = "icon_vip", name = "VIP", desc = "x1.5 coins + boss damage" },
	{ key = "x2coins", id = 2116922847, price = 49, icon = "icon_coinboost", name = "2X COINS", desc = "x2 coins forever" },
	{ key = "lucky", id = 2118308474, price = 69, icon = "icon_luckboost", name = "LUCKY", desc = "x2 luck on everything" },
	{ key = "extraballs", id = 2116772629, price = 49, icon = "skill_multiball", name = "+2 PICKAXES", desc = "+2 pickaxes at once, forever" },
	{ key = "x2gems", id = 2116646639, price = 39, icon = "icon_gemboost", name = "2X GEMS", desc = "x2 gems forever" },
	{ key = "autoopen", id = 2118356544, price = 49, icon = "crate_miner", name = "AUTO OPEN", desc = "opens crates + eggs" },
	{ key = "relicslots", id = 2118032543, price = 59, icon = "relic_galaxy", name = "+2 GEAR SLOTS", desc = "wear 2 more gear, forever" },
	{ key = "autobuy", id = 2118266664, price = 49, icon = "icon_auto", name = "AUTO BUY", desc = "thank you: +25% coins", retired = true },
	{ key = "autoskills", id = 2117450587, price = 49, icon = "icon_skills", name = "AUTO SKILLS", desc = "thank you: +25% coins", retired = true },
	{ key = "tripleopen", id = 2118200700, price = 69, icon = "crate_gem", name = "BONUS CRATE", desc = "+1 item per 3+ crates", retired = true },
}
-- AUTO BUY and AUTO SKILLS became free in v0.21: whoever paid for one gets this instead (each)
Config.SupporterBonus = 0.25
Config.Products = {
	{ key = "starter", id = 3743356931, price = 29, icon = "icon_gift", name = "STARTER PACK", desc = "3 crates + gems + x2" },
	{ key = "megarush", id = 3743342399, price = 19, icon = "icon_fever", name = "SERVER PARTY", desc = "x2 coins for ALL, 15 min" },
	{ key = "coins", id = 3743342110, price = 9, icon = "icon_coin", name = "COIN BAG", desc = "10 min of coins" },
	{ key = "coinsbig", id = 3743342376, price = 29, icon = "icon_x2", name = "COIN STASH", desc = "1 hour of coins" },
	{ key = "gems", id = 3743342480, price = 15, icon = "icon_gem", name = "GEM POUCH", desc = "gems" },
	{ key = "gemsbig", id = 3743342505, price = 49, icon = "icon_gift", name = "GEM CHEST", desc = "5x gems" },
	{ key = "keys5", id = 3743342675, price = 15, icon = "crate_gem", name = "5 GEM CRATES", desc = "5 gem crates" },
	{ key = "cosmiccrate", id = 3743342625, price = 15, icon = "crate_cosmic", name = "COSMIC CRATE", desc = "always epic or better" },
	{ key = "cosmiccrate5", id = 3743342650, price = 59, icon = "crate_cosmic", name = "5 COSMIC CRATES", desc = "always epic or better" },
	{ key = "vault", id = 3743356911, price = 49, icon = "crate_vault", name = "MYTHIC CHEST", desc = "always legendary or better" },
	{ key = "skipgolem", id = 3743342425, price = 9, icon = "golem", name = "SKIP BOSS", desc = "beat the boss now" },
	{ key = "minerpass", id = 3743379763, price = 149, icon = "icon_pass", name = "MINER PASS PREMIUM", desc = "premium rewards" },
	{ key = "bpskip", id = 3743379789, price = 9, icon = "icon_pass", name = "+1 PASS TIER", desc = "+1 tier" },
	{ key = "skipzone", id = 3743342454, price = 35, icon = "icon_skip", name = "SKIP ZONE", desc = "next zone now", retired = true },
	{ key = "fever", id = 3743342529, price = 9, icon = "icon_fever", name = "FEVER NOW", desc = "fever now", retired = true },
	{ key = "star", id = 3743342561, price = 5, icon = "lucky_star", name = "LUCKY STAR", desc = "lucky star now", retired = true },
	{ key = "cooldowns", id = 3743342592, price = 5, icon = "icon_skills", name = "RECHARGE", desc = "reset skills", retired = true },
	{ key = "spins3", id = 3743379621, price = 10, icon = "icon_spin", name = "3 WHEEL SPINS", desc = "3 spins", retired = true },
	{ key = "spins10", id = 3743379647, price = 29, icon = "icon_spin", name = "10 WHEEL SPINS", desc = "10 spins", retired = true },
	{ key = "perm_coins", id = 3743379670, price = 49, icon = "icon_coin", name = "PERMA COINS", desc = "x3 coins", retired = true },
	{ key = "perm_power", id = 3743603735, price = 39, icon = "skill_punch", name = "PERMA POWER", desc = "x3 boss damage", retired = true },
	{ key = "perm_picks", id = 3743603714, price = 49, icon = "skill_multiball", name = "PERMA PICKAXES", desc = "+2 pickaxes", retired = true },
	{ key = "perm_luck", id = 3743379703, price = 39, icon = "icon_clover", name = "PERMA LUCK", desc = "x2 crate luck", retired = true },
	{ key = "perm_gems", id = 3743379736, price = 39, icon = "icon_gem", name = "PERMA GEMS", desc = "x2 gems", retired = true },
}
Config.GemPacks = { gems = 150, gemsbig = 750, starter = 400 } -- before the progress scale (gemPack on the server)
Config.PartySeconds = 900 -- SERVER PARTY
-- PERMANENT upgrades (never reset). Off sale since v0.21 (they doubled the passes); owners keep them.
-- v0.12: one-time Robux buys, each a big boost that never resets.
Config.PermUpgrades = {
	{ id = "coins", product = "perm_coins", name = "PERMA COINS", kind = "mult", per = 3, max = 1, icon = "icon_coin", stat = "COINS" },
	{ id = "power", product = "perm_power", name = "PERMA POWER", kind = "mult", per = 3, max = 1, icon = "skill_punch", stat = "BOSS DAMAGE" },
	{ id = "picks", product = "perm_picks", name = "PERMA PICKAXES", kind = "add", per = 2, max = 1, icon = "skill_multiball", stat = "PICKAXES" },
	{ id = "gems", product = "perm_gems", name = "PERMA GEMS", kind = "mult", per = 2, max = 1, icon = "icon_gem", stat = "GEMS" },
	{ id = "luck", product = "perm_luck", name = "PERMA LUCK", kind = "mult", per = 2, max = 1, icon = "icon_clover", stat = "CRATE LUCK" },
}
Config.PermById = {}
for _, pu in Config.PermUpgrades do
	Config.PermById[pu.id] = pu
end
-- store labels (honest: no fake "was" prices)
Config.StoreTags = { x2coins = "MOST POPULAR", vip = "BEST VALUE", starter = "ONE TIME!", megarush = "FOR EVERYONE", minerpass = "SEASON" }

---------------------------------------------------------------- v0.11 MINER PASS (battle pass)
-- 30 tiers per 30-day season. Earn pass points by playing; the free track is for everyone,
-- the premium track needs MINER PASS PREMIUM for the current season.
Config.Pass = {
	epoch = 1796083200, -- 2026-12-01 UTC: season 1 starts here
	days = 30,
	tiers = 30,
	perTier = 100,
	points = { quest = 60, golem = 15, crate = 2, star = 5, rebirth = 20, halfMinute = 1, event = 5 },
}
function Config.passSeason(now)
	return math.floor((now - Config.Pass.epoch) / (Config.Pass.days * 86400)) + 1
end
-- reward for a tier on a track: { kind, amount, text, icon, relic }
function Config.passReward(tier, premium)
	if not premium then
		if tier == Config.Pass.tiers then
			return { kind = "relic", relic = "pass_pick", text = "SEASON PICK", icon = "relic_pass_pick" }
		elseif tier == 15 then
			return { kind = "pet", pet = "tickettoad", text = "TICKET TOAD PET", icon = Config.petImage(Config.PetById.tickettoad) }
		elseif tier % 10 == 0 then
			return { kind = "golden", amount = 1, text = "GOLDEN CRATE", icon = "crate_golden" }
		elseif tier % 5 == 0 then
			return { kind = "keys", amount = 2, text = "2 GEM CRATES", icon = "crate_gem" }
		end
		return { kind = "gems", amount = 8 + tier * 2, text = "GEMS", icon = "icon_gem" }
	end
	-- premium: the best stuff in the game, most of it found nowhere else
	if tier == 1 then
		return { kind = "skin", skin = "champion", text = "CHAMPION TRAIL", icon = "icon_trails" }
	elseif tier == 8 then
		return { kind = "egg", egg = "magma", amount = 3, text = "3 MAGMA EGGS", icon = "egg_magma" }
	elseif tier == 10 then
		return { kind = "relic", relic = "n_trophy", text = "TROPHY NUGGETS", icon = "nug_trophy" }
	elseif tier == 12 then
		return { kind = "pet", pet = "champcorgi", text = "CHAMP CORGI PET", icon = Config.petImage(Config.PetById.champcorgi) }
	elseif tier == 18 then
		return { kind = "egg", egg = "cosmic", amount = 3, text = "3 COSMIC EGGS", icon = "egg_cosmic" }
	elseif tier == 20 then
		return { kind = "relic", relic = "pass_blade", text = "SEASON SABER", icon = "relic_pass_blade" }
	elseif tier == 22 then
		return { kind = "petslot", amount = 1, text = "+1 PET SLOT FOREVER", icon = "icon_pets" }
	elseif tier == 25 then
		return { kind = "pet", pet = "seasongriffin", text = "SEASON GRIFFIN PET", icon = Config.petImage(Config.PetById.seasongriffin) }
	elseif tier == 28 then
		return { kind = "vault", amount = 1, text = "MYTHIC CHEST", icon = "crate_vault" }
	elseif tier == 30 then
		return { kind = "relic", relic = "pass_karambit", text = "CHAMPION KARAMBIT", icon = "relic_pass_karambit" }
	elseif tier % 5 == 0 then
		return { kind = "cosmic", amount = 1, text = "COSMIC CRATE", icon = "crate_cosmic" }
	elseif tier % 3 == 0 then
		return { kind = "boost", amount = 900, text = "2X COINS 15M", icon = "icon_x2" }
	elseif tier % 4 == 0 then
		return { kind = "luck", amount = 1200, text = "2X LUCK 20M", icon = "icon_clover" }
	end
	return { kind = "gems", amount = 60 + tier * 10, text = "GEMS", icon = "icon_gem" }
end
-- premium also gives these while the season lasts
Config.PassPremiumPerks = { coins = 0.25, gems = 0.25, points = 0.5 }

---------------------------------------------------------------- v0.11 ASCENSION MILESTONES
-- Ascending is the BIG reset: it changes how every future rebirth starts.
Config.AscendMilestones = {
	{ asc = 1, text = "Rebirths start at ZONE 2. AUTO OPEN for crates and eggs. Stardust crate unlocked." },
	{ asc = 2, text = "Rebirths start at ZONE 4 and every minecart starts at level 5." },
	{ asc = 3, text = "+1 gear slot." },
	{ asc = 4, text = "Rebirths KEEP your pickaxe." },
	{ asc = 5, text = "Rebirths start at ZONE 7." },
	{ asc = 7, text = "Golems drop DOUBLE gems." },
	{ asc = 10, text = "Rebirths start at ZONE 10." },
}

---------------------------------------------------------------- v0.11 LEVEL REWARDS
-- every level: +2% coins. every 5 levels: gems. These milestones give extra loot.
Config.LevelRewards = {
	{ level = 10, kind = "keys", amount = 2, text = "2 GEM CRATES" },
	{ level = 25, kind = "golden", amount = 1, text = "GOLDEN CRATE" },
	{ level = 50, kind = "keys", amount = 5, text = "5 GEM CRATES" },
	{ level = 75, kind = "spins", amount = 3, text = "3 WHEEL SPINS" },
	{ level = 100, kind = "cosmic", amount = 1, text = "COSMIC CRATE" },
	{ level = 150, kind = "keys", amount = 10, text = "10 GEM CRATES" },
	{ level = 200, kind = "vault", amount = 1, text = "MYTHIC CHEST" },
	{ level = 300, kind = "spins", amount = 10, text = "10 WHEEL SPINS" },
	{ level = 400, kind = "cosmic", amount = 3, text = "3 COSMIC CRATES" },
	{ level = 500, kind = "vault", amount = 2, text = "2 MYTHIC CHESTS" },
}

Config.CrateCounts = { 1, 2, 3, 5, 10 }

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
	{ id = "exotic", name = "EXOTIC", color = C(255, 120, 255), weight = 0.003, power = 50, rainbow = true },
}
-- SHINY: any relic you pull has this chance to be SHINY (x1.5 bonus, sparkly frame)
Config.ShinyChance = 1 / 30
Config.ShinyMult = 1.5
-- fx: special look for the rarest items (trail behind the falling pickaxe / glow on nuggets)
Config.RelicFx = {
	shine = { color = C(255, 255, 255), rate = 0.25 },
	laser = { color = C(255, 60, 80), rate = 0.5 },
	fade = { colors = { C(255, 90, 200), C(255, 220, 80), C(80, 200, 255) }, rate = 0.6 },
	electric = { color = C(120, 220, 255), rate = 0.7, zap = true },
	gold = { color = C(255, 210, 60), rate = 0.6 },
	ice = { color = C(170, 240, 255), rate = 0.6 },
	fire = { colors = { C(255, 80, 30), C(255, 180, 40), C(255, 240, 120) }, rate = 0.9 },
	rainbow = { rainbow = true, rate = 1 },
	void = { color = C(170, 60, 255), rate = 0.9, dark = true },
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
	-- v0.11 WEAPONS & very rare uniques
	{ id = "foamsword", name = "FOAM SWORD", rarity = 2, stat = "coins", img = "relic_foamsword" },
	{ id = "waterblaster", name = "WATER BLASTER", rarity = 2, stat = "gems", img = "relic_waterblaster" },
	{ id = "cutlass", name = "PIRATE CUTLASS", rarity = 3, stat = "golem", img = "relic_cutlass" },
	{ id = "dartgun", name = "FOAM DART BLASTER", rarity = 3, stat = "luck", img = "relic_dartgun" },
	{ id = "katana", name = "KATANA", rarity = 4, stat = "coins", img = "relic_katana", fx = "shine" },
	{ id = "laserpistol", name = "LASER PISTOL", rarity = 4, stat = "golem", img = "relic_laserpistol", fx = "laser" },
	{ id = "karambit", name = "FADE KARAMBIT", rarity = 5, stat = "coins", img = "relic_karambit", fx = "fade" },
	{ id = "saber", name = "PLASMA SABER", rarity = 5, stat = "golem", img = "relic_saber", fx = "electric" },
	{ id = "handcannon", name = "GOLDEN HAND CANNON", rarity = 6, stat = "coins", img = "relic_handcannon", fx = "gold" },
	{ id = "scythe", name = "FROST SCYTHE", rarity = 6, stat = "luck", img = "relic_scythe", fx = "ice" },
	{ id = "dragonkatana", name = "DRAGON KATANA", rarity = 7, stat = "golem", img = "relic_dragonkatana", fx = "fire" },
	{ id = "crystalknife", name = "CRYSTAL KARAMBIT", rarity = 7, stat = "coins", img = "relic_crystalknife", fx = "ice" },
	{ id = "rainbowknife", name = "RAINBOW FADE KARAMBIT", rarity = 8, stat = "coins", img = "relic_rainbowknife", fx = "rainbow" },
	{ id = "banhammer", name = "THE BAN HAMMER", rarity = 8, stat = "golem", img = "relic_banhammer", fx = "electric" },
	{ id = "blackhole", name = "BLACK HOLE BLASTER", rarity = 8, stat = "luck", img = "relic_blackhole", fx = "void" },
	-- v0.11 world exclusives
	{ id = "cubesword", name = "CUBE CLEAVER", rarity = 4, stat = "coins", img = "relic_cubesword", world = "blocklands" },
	{ id = "tntlauncher", name = "TNT LAUNCHER", rarity = 5, stat = "golem", img = "relic_tntlauncher", world = "blocklands", fx = "fire" },
	{ id = "pixelblaster", name = "8-BIT BLASTER", rarity = 4, stat = "luck", img = "relic_pixelblaster", world = "pixel" },
	{ id = "pixelsword", name = "HERO'S PIXEL BLADE", rarity = 5, stat = "coins", img = "relic_pixelsword", world = "pixel", fx = "shine" },
	{ id = "raygun", name = "RAY GUN", rarity = 4, stat = "gems", img = "relic_raygun", world = "orbit", fx = "laser" },
	{ id = "astroaxe", name = "ASTRO AXE", rarity = 5, stat = "coins", img = "relic_astroaxe", world = "orbit", fx = "electric" },
	{ id = "flag", name = "CHECKPOINT FLAG", rarity = 4, stat = "luck", img = "relic_flag", world = "obby" },
	{ id = "gravhammer", name = "GRAVITY HAMMER", rarity = 5, stat = "golem", img = "relic_gravhammer", world = "obby", fx = "void" },
	-- v0.11 MINER PASS exclusives (never in crates)
	{ id = "pass_pick", name = "SEASON PICK", rarity = 3, stat = "coins", img = "relic_pass_pick", pass = true },
	{ id = "pass_blade", name = "SEASON SABER", rarity = 5, stat = "coins", img = "relic_pass_blade", pass = true, fx = "fire" },
	{ id = "pass_karambit", name = "CHAMPION KARAMBIT", rarity = 6, stat = "coins", img = "relic_pass_karambit", pass = true, fx = "gold" },
	{ id = "n_trophy", name = "TROPHY NUGGETS", rarity = 4, stat = "coins", img = "nug_trophy", kind = "nugget", pass = true },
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
	{ id = "n_heart", name = "LOVE HEARTS", rarity = 3, stat = "xp", img = "nug_heart", kind = "nugget" },
	{ id = "n_skull", name = "SPOOKY SKULLS", rarity = 4, stat = "golem", img = "nug_skull", kind = "nugget" },
	{ id = "n_fire", name = "FIREBALLS", rarity = 5, stat = "coins", img = "nug_fire", kind = "nugget", fx = "fire" },
	{ id = "n_bolt", name = "LIGHTNING ORBS", rarity = 6, stat = "luck", img = "nug_bolt", kind = "nugget", fx = "electric" },
	{ id = "n_rainbow", name = "RAINBOW STARS", rarity = 7, stat = "coins", img = "nug_rainbow", kind = "nugget", fx = "rainbow" },
	{ id = "n_void", name = "MINI BLACK HOLES", rarity = 8, stat = "coins", img = "nug_void", kind = "nugget", fx = "void" },
	{ id = "n_grass", name = "GRASS CUBES", rarity = 3, stat = "coins", img = "nug_grass", kind = "nugget", world = "blocklands" },
	{ id = "n_pixelcoin", name = "PIXEL COINS", rarity = 3, stat = "coins", img = "nug_pixelcoin", kind = "nugget", world = "pixel" },
	{ id = "n_planet", name = "TINY PLANETS", rarity = 4, stat = "gems", img = "nug_planet", kind = "nugget", world = "orbit" },
	{ id = "n_brick", name = "OBBY BRICKS", rarity = 3, stat = "luck", img = "nug_brick", kind = "nugget", world = "obby" },
	-- UPDATE 1: FROSTFALL event exclusives (only from the FROST CRATE)
	{ id = "snowlauncher", name = "SNOWBALL LAUNCHER", rarity = 3, stat = "coins", img = "relic_snowlauncher", event = "frostfall" },
	{ id = "iciclepick", name = "ICICLE PICK", rarity = 3, stat = "golem", img = "relic_iciclepick", event = "frostfall", fx = "ice" },
	{ id = "gingerhammer", name = "GINGERBREAD HAMMER", rarity = 4, stat = "coins", img = "relic_gingerhammer", event = "frostfall" },
	{ id = "peppermint", name = "PEPPERMINT BLADE", rarity = 5, stat = "luck", img = "relic_peppermint", event = "frostfall", fx = "shine" },
	{ id = "auroraaxe", name = "AURORA AXE", rarity = 6, stat = "coins", img = "relic_auroraaxe", event = "frostfall", fx = "ice" },
	{ id = "northstar", name = "NORTH STAR SCEPTER", rarity = 7, stat = "golem", img = "relic_northstar", event = "frostfall", fx = "ice" },
	{ id = "n_snowball", name = "SNOWBALLS", rarity = 4, stat = "coins", img = "nug_snowball", kind = "nugget", event = "frostfall" },
}
-- how strong each stat is per point of rarity power
Config.RelicStatScale = { coins = 1, golem = 1.5, gems = 0.4, luck = 0.3, xp = 1 }
Config.RelicStatName = { coins = "COINS", golem = "BOSS DMG", gems = "GEMS", luck = "LUCK", xp = "XP" }
Config.RelicSlots = 3
Config.RelicMaxStars = 5
-- a duplicate of a maxed relic turns into gems instead: this many x 2^(rarity-1), scaled like gem prices
Config.RelicRefundGems = 8
Config.RelicCollectionBonus = 0.03 -- +3% coins per different relic you own
-- crates: luck pushes the odds toward rarer relics
Config.Crates = {
	-- coins: costMult x (cost of your next dig). luck grows +12% per zone for coin crates.
	{ id = "miner", name = "MINER CRATE", currency = "coins", costMult = 0.2, icon = "crate_miner", luck = 1 },
	{ id = "golden", name = "GOLDEN CRATE", currency = "coins", costMult = 1.5, icon = "crate_golden", luck = 4, unlockZone = 8 },
	{ id = "gem", name = "GEM CRATE", currency = "gems", cost = 120, icon = "crate_gem", luck = 3 },
	{ id = "void", name = "VOID CRATE", currency = "gems", cost = 1500, icon = "crate_void", luck = 12, unlockZone = 14 },
	{ id = "stardust", name = "STARDUST CRATE", currency = "stardust", cost = 8, icon = "crate_stardust", luck = 30, unlockAsc = 1 },
	{ id = "backrooms", name = "BACKROOMS CRATE", currency = "coins", costMult = 0.5, icon = "crate_backrooms", luck = 3, world = "backrooms" },
	{ id = "brainrot", name = "BRAINROT CRATE", currency = "coins", costMult = 0.5, icon = "crate_brainrot", luck = 3, world = "brainrot" },
	{ id = "blocklands", name = "BLOCK CRATE", currency = "coins", costMult = 0.5, icon = "crate_blocklands", luck = 3, world = "blocklands" },
	{ id = "pixel", name = "PIXEL CRATE", currency = "coins", costMult = 0.5, icon = "crate_pixel", luck = 3, world = "pixel" },
	{ id = "orbit", name = "ORBIT CRATE", currency = "coins", costMult = 0.5, icon = "crate_orbit", luck = 3, world = "orbit" },
	{ id = "obby", name = "OBBY CRATE", currency = "coins", costMult = 0.5, icon = "crate_obby", luck = 3, world = "obby" },
	{ id = "frost", name = "FROST CRATE", currency = "flakes", cost = 25, icon = "crate_frost", luck = 8, event = "frostfall", minRarity = 3 },
	{ id = "cosmic", name = "COSMIC CRATE", currency = "robux", product = "cosmiccrate", icon = "crate_cosmic", luck = 15, minRarity = 3 },
	{ id = "vault", name = "MYTHIC CHEST", currency = "robux", product = "vault", icon = "crate_vault", luck = 60, minRarity = 4 },
}
---------------------------------------------------------------- v0.21 HANDS ON
-- tap an ore: every `taps` taps crack a nugget loose (more with better pickaxes). Tap the boss to hurt it.
Config.Tap = { taps = 3, gap = 0.11, perTier = 4, reach = 44 }
-- a glowing WEAK SPOT shows up on bosses: tap it in time for a critical hit worth `hits` hits
Config.WeakSpot = { every = { 3.5, 6 }, life = 2.4, hits = 12 }
-- GOLD CART: every `period` seconds one of the middle carts turns gold for `life` seconds and pays x`mult`. Aim for it!
Config.GoldCart = { period = 26, life = 9, mult = 3, zone = 2 }
-- QUIRKY PICKAXES: one drop in `every` is a weird one
Config.Quirks = {
	every = 22,
	list = {
		{ id = "bouncy", text = "BOING! BOUNCY PICK!", color = C(120, 255, 140) }, -- super bouncy, lasts 3x longer
		{ id = "boomerang", text = "BOOMERANG PICK!", color = C(120, 220, 255) }, -- flies back up and falls again
		{ id = "chonky", text = "CHONKY PICK!", color = C(255, 180, 90) }, -- fat: hits everything twice
		{ id = "swarm", text = "IT HAD BABIES!", color = C(255, 140, 220) }, -- splits into tiny ones
	},
}

Config.CrateZoneLuck = 0.085 -- +8.5% miner-crate luck per zone (21 zones)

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
Config.QuestReward = { gems = 15, keys = 1, bonusKeys = 2, bonusSpins = 3 } -- per quest; bonus when all 3 are done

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
	quickCrate = false, -- v0.12 (replaces skipCrate so everyone sees the new animations again)
	tutorial = false, -- v0.12: finished the 4-step tutorial
	-- v0.19.1: the automatic switches and mute are remembered between visits
	autoDrop = true,
	autoBuy = false,
	autoDig = true,
	autoCarts = false,
	autoSkills = false,
	muted = false,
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

-- FREE LIBRARY SOUNDS (Roblox Creator Store: Pro Sound Effects, APM Music and Roblox's own UI sounds,
-- licensed for every Roblox game). ids = takes, vol = volume, len = fade out after this many seconds,
-- old = our own uploaded sound, used only if the library one fails to load. See docs/AUDIO.md.
Config.Sounds = {
	drop = { ids = { 9126283592 }, vol = 0.18, old = 115453624058521 },
	hit = { ids = { 9118628772, 9118629282, 9118622391 }, vol = 0.16, old = 139001411877589 },
	zone = { ids = { 9114630316 }, vol = 0.35, len = 3.5, old = 129013504988891 },
	golem = { ids = { 9113980319 }, vol = 0.35, len = 2.6, old = 131523415293856 },
	jackpot = { ids = { 1844692556 }, vol = 0.35, len = 2.4, old = 137812645976271 },
	buy = { ids = { 10066947742 }, vol = 0.3, old = 118500551393563 },
	shatter = { ids = { 9125869504 }, vol = 0.2, len = 1, old = 116425585951086 },
	levelup = { ids = { 9119447936 }, vol = 0.35, len = 2.2, old = 87510076415454 },
	rainbow = { ids = { 9116395089 }, vol = 0.4, len = 2.5, old = 123742373701875 },
	nugget = { ids = { 9113849910, 9113849827 }, vol = 0.1, len = 0.5, old = 134970652550748 },
	fever = { ids = { 1839901345 }, vol = 0.35, len = 2.6, old = 116231075158977 },
	chest = { ids = { 9120873624 }, vol = 0.4, len = 1.8, old = 121446535534170 },
	skill = { ids = { 9116384485 }, vol = 0.35, len = 2, old = 73404155582185 },
	boom = { ids = { 9125577419 }, vol = 0.3, len = 1.8, old = 139528595193826 },
	wobble = { ids = { 9119529711 }, vol = 0.3, old = 80563309151724 },
	crack = { ids = { 9113959343 }, vol = 0.45, old = 99570915523889 },
	petpop = { ids = { 9119669074 }, vol = 0.45, old = 123742476888066 },
	fuse = { ids = { 9117886786 }, vol = 0.35, len = 1.8, old = 84182045388495 },
	drumroll = { ids = { 1846267750 }, vol = 0.35, old = 75430230282321 },
	click = { ids = { 15675032796 }, vol = 0.3, old = 114732380059484 },
	whoosh = { ids = { 15675037413 }, vol = 0.25, old = 93429532664915 },
	bonk = { ids = { 9118617342 }, vol = 0.35, len = 0.9, old = 73238111274115 },
	-- v0.21, our own (tools/make_sfx_hands.py)
	tap = { ids = { 75178391326522 }, vol = 0.34 },
	crack2 = { ids = { 123486757591532 }, vol = 0.4 },
	crit = { ids = { 88956325206871 }, vol = 0.45 },
	goldcart = { ids = { 103387141151819 }, vol = 0.2 },
	boing = { ids = { 92948093883766 }, vol = 0.2 },
	party = { ids = { 99161773487086 }, vol = 0.45 },
}

-- Background music: one free APM Music library track per zone / special world (see docs/AUDIO.md)
Config.Music = { 9043990074, 9044793992, 1837101327, 9039618534, 9044794763, 1840033883, 1841821367, 1842842210, 1842960025, 1846818203, 9038209092, 1841609664, 9047785119, 9039497222, 9045934037 }
Config.Music.world_blocklands = 9038622066
Config.Music.world_backrooms = 1841647093
Config.Music.world_pixel = 9039445224
Config.Music.world_brainrot = 1837465295
Config.Music.world_orbit = 9043992047
Config.Music.world_obby = 9045437523
-- our own older loops (tools/make_ambient.py): only used if a library track fails to load
Config.MusicOld = { 102983802510365, 82149542031552, 79006166144697, 95778301521880, 97731846176308, 95604119096644, 77889762638643, 133094995292366, 129894904236403, 135213750580012, 138580393592610, 82415418682242, 114303116832442, 96537532845573, 116874523379471 }
Config.MusicOld.world_backrooms = 97337738688672
Config.MusicOld.world_brainrot = 81968860628808
Config.MusicOld.world_obby = 75539992875152
Config.MusicOld.world_orbit = 97552832413122
Config.MusicOld.world_pixel = 70921195866839
Config.MusicOld.world_blocklands = 76852279790270

-- Testing helpers (only apply inside Roblox Studio)
Config.Studio = { GrantAllPasses = false, StartCoins = 0 }
-- the game owner can type !resetme twice in chat to wipe their own progress (to test the new-player experience)
Config.OwnerIds = { 5093315778 }


---------------------------------------------------------------- v0.10 WORLDS
-- Special worlds you can visit any time once unlocked. Your zone progress waits for you.
-- No golem there: you farm the world's bonus and its exclusive crate.
-- v0.11: six worlds spread along the whole journey (unlock = best zone reached).
-- special: glowing blocks that move every `period` seconds (same on client + server)
-- event: "entity" = one thing to click (gems), "rain" = critters to click (coins)
Config.Worlds = {
	{
		id = "blocklands", name = "BLOCKLANDS", unlock = 3, crate = "blocklands",
		sky = C(110, 180, 255), tint = C(120, 220, 90), music = "world_blocklands", blocky = true,
		special = { kind = "tnt", count = 6, mult = 4, period = 15 },
		event = { kind = "rain", sprites = { "critter_cubeslime", "critter_cubebee", "critter_cubeslime" }, text = "CUBE CRITTERS! CLICK THEM!" },
		desc = "A blocky voxel land. TNT BLOCKS explode and blast the ores around them (x4 nuggets!). Click the falling CUBE CRITTERS for coins.",
	},
	{
		id = "backrooms", name = "THE BACKROOMS", unlock = 6, crate = "backrooms",
		sky = C(70, 60, 20), tint = C(255, 230, 120), music = "world_backrooms",
		event = { kind = "entity", sprite = "entity", text = "THE ENTITY IS HERE... CLICK IT!" },
		desc = "Endless yellow rooms. LIGHTS OUT every 30s: x3 coins in the dark! Pickaxes sometimes NOCLIP through ores. Click THE ENTITY for gems.",
	},
	{
		id = "pixel", name = "PIXEL KINGDOM", unlock = 9, crate = "pixel",
		sky = C(90, 140, 255), tint = C(255, 200, 60), music = "world_pixel",
		special = { kind = "qblock", count = 5, mult = 6, period = 12 },
		event = { kind = "entity", sprite = "critter_superstar", text = "SUPER STAR! CATCH IT!" },
		desc = "A retro 8-bit platformer kingdom. Hit the glowing ? BLOCKS for x6 nuggets. Catch the bouncing SUPER STAR for gems!",
	},
	{
		id = "brainrot", name = "BRAINROT BAY", unlock = 12, crate = "brainrot",
		sky = C(60, 140, 220), tint = C(255, 150, 220), music = "world_brainrot",
		event = { kind = "rain", sprites = { "critter_banana", "critter_rock", "critter_cup" }, text = "BRAINROT RAIN! CLICK THEM!" },
		desc = "Pure chaos. CHAOS CARTS shuffle their multipliers every 20s. Brainrot critters rain down: click them for coins!",
	},
	{
		id = "orbit", name = "ORBIT STATION", unlock = 15, crate = "orbit",
		sky = C(8, 8, 36), tint = C(120, 200, 255), music = "world_orbit", gravity = 0.6,
		event = { kind = "entity", sprite = "critter_ufo", text = "A UFO! CLICK IT FOR GEMS!" },
		desc = "Space station in orbit. LOW GRAVITY: pickaxes float down and smash way more ores. Click the passing UFO for gems.",
	},
	{
		id = "obby", name = "SKY OBBY", unlock = 18, crate = "obby",
		sky = C(130, 200, 255), tint = C(255, 110, 110), music = "world_obby",
		special = { kind = "obby", count = 8, mult = 10, period = 10 },
		event = { kind = "rain", sprites = { "critter_buddy", "critter_buddy", "critter_buddy" }, text = "BLOCK BUDDIES FELL OFF THE OBBY!" },
		desc = "A floating obstacle course in the sky. Green CHECKPOINTS pay x10, but red LAVA BRICKS snap your pickaxe! Click falling block buddies for coins.",
	},
}
Config.WorldById = {}
for _, w in Config.Worlds do
	Config.WorldById[w.id] = w
end
Config.LightsOut = { period = 30, dark = 6, mult = 3 }
Config.ChaosPeriod = 20

---------------------------------------------------------------- v0.11 LUCKY WHEEL
-- one free spin every `every` seconds (real time, even offline), up to maxFree saved
Config.Spin = {
	every = 900,
	maxFree = 5,
	prizes = {
		{ kind = "gems", amount = 20, weight = 26, text = "GEMS", color = C(90, 220, 255) },
		{ kind = "coins", minutes = 5, weight = 24, text = "COINS", color = C(255, 210, 60) },
		{ kind = "keys", amount = 1, weight = 18, text = "GEM CRATE", color = C(190, 90, 255) },
		{ kind = "boost", amount = 300, weight = 12, text = "2X COINS 5M", color = C(255, 140, 40) },
		{ kind = "luck", amount = 600, weight = 9, text = "2X LUCK 10M", color = C(80, 255, 140) },
		{ kind = "keys", amount = 3, weight = 6, text = "3 CRATES", color = C(255, 90, 200) },
		{ kind = "gems", amount = 120, weight = 4, text = "GEM PILE", color = C(60, 140, 255) },
		{ kind = "vault", weight = 1, text = "MYTHIC CHEST", color = C(255, 60, 90) },
	},
}

Config.SpinCounts = { 1, 2, 3, 5 } -- v0.16.7 multi-spin

---------------------------------------------------------------- UPDATE 1 (v0.17)
-- FROSTFALL winter event: snowflakes fall on the board, catch them for FLAKES,
-- spend FLAKES on the FROST CRATE (event relics + the FROSTY YETI pet).
-- FLAKES you keep after the event ends, so the crate stays open.
Config.Frostfall = {
	id = "frostfall",
	name = "FROSTFALL",
	startTime = 1797206400, -- 14 Dec 2026 00:00 UTC
	endTime = 1800316800, -- 19 Jan 2027 00:00 UTC
	every = { 35, 55 }, -- seconds between snow showers
	life = 10,
	perCatch = 2, -- flakes per snowflake (3 per shower)
	bossFlakes = 3, -- per boss smashed
	crate = "frost",
	color = C(150, 220, 255),
}
function Config.frostfallActive(t)
	return t >= Config.Frostfall.startTime and t < Config.Frostfall.endTime
end

-- FRIENDS: coins bonus per friend playing in your server
Config.FriendBonus = { per = 0.1, max = 3 }
-- Roblox group for the JOIN THE GROUP reward (0 = hidden until the group exists)
-- the owner's Roblox group (ItsPegz Studio). Members get the one-time gift AND +10% coins while they stay in it.
-- (Allowed by Roblox: rewards for joining a group are fine. Rewards for likes/favorites are NOT, so those stay reward-free.)
Config.GroupId = 710301470
Config.GroupName = "ITSPEGZ STUDIO"
Config.GroupReward = { gems = 150, keys = 3, coinBonus = 0.1 }

-- UPDATE 2: HOLIDAY GIFT CALENDAR - one free present per day from 18 Dec to 1 Jan (UTC days).
-- A present opens on its day and stays openable until the calendar closes (missed days can be caught up).
Config.GiftCalendar = {
	firstDay = 20805, -- 18 Dec 2026 (os.time() // 86400)
	closeDay = 20825, -- presents can be opened until the end of 7 Jan 2027
	gifts = {
		{ kind = "flakes", amount = 20, text = "20 FLAKES", icon = "icon_flake" },
		{ kind = "gems", amount = 25, text = "GEMS", icon = "icon_gem" },
		{ kind = "keys", amount = 2, text = "2 GEM CRATES", icon = "crate_gem" },
		{ kind = "egg", egg = "snow", amount = 2, text = "2 SNOW EGGS", icon = "egg_snow" },
		{ kind = "spins", amount = 3, text = "3 WHEEL SPINS", icon = "icon_spin" },
		{ kind = "flakes", amount = 30, text = "30 FLAKES", icon = "icon_flake" },
		{ kind = "golden", amount = 1, text = "GOLDEN CRATE", icon = "crate_golden" },
		{ kind = "egg", egg = "snow", amount = 3, text = "3 SNOW EGGS", icon = "egg_snow" },
		{ kind = "boost", amount = 900, text = "2X COINS 15M", icon = "icon_x2" },
		{ kind = "gems", amount = 50, text = "BIG GEM PILE", icon = "icon_gem" },
		{ kind = "flakes", amount = 40, text = "40 FLAKES", icon = "icon_flake" },
		{ kind = "keys", amount = 3, text = "3 GEM CRATES", icon = "crate_gem" },
		{ kind = "luck", amount = 900, text = "2X LUCK 15M", icon = "icon_clover" },
		{ kind = "cosmic", amount = 1, text = "COSMIC CRATE", icon = "crate_cosmic" },
		{ kind = "pet", pet = "confettipenguin", text = "CONFETTI PENGUIN", icon = "pet_confettipenguin" },
	},
}
do
	local gc = Config.GiftCalendar
	gc.months = {} -- "DEC 18" ... "JAN 1"
	for i = 1, #gc.gifts do
		local day = gc.firstDay + i - 1
		local t = os.date("!*t", day * 86400)
		gc.months[i] = (t.month == 12 and "DEC " or "JAN ") .. t.day
	end
end
-- which present (1..15) unlocks on a UTC day, and whether the calendar is open
function Config.calendarOpen(day)
	local gc = Config.GiftCalendar
	return day >= gc.firstDay and day <= gc.closeDay
end
function Config.calendarUnlocked(day)
	local gc = Config.GiftCalendar
	return math.clamp(day - gc.firstDay + 1, 0, #gc.gifts)
end

-- what's new popup (shown once per version)
Config.UpdateName = "UPDATE 5: HANDS ON!"
Config.UpdateNotes = "- TAP THE ROCKS: 3 taps crack a nugget loose. Tap the BOSS too!\n- WEAK SPOTS glow on bosses: hit them for a CRITICAL\n- GOLD CART: aim for the glowing cart, it pays x3\n- WEIRD PICKAXES: bouncy, chonky, boomerang... and one has babies\n- AUTO UPGRADES (zone 5) and AUTO POWERS (zone 8) are now FREE FOR EVERYONE\n- FAIRER SHOP: lower prices, fewer items, no more paid wheel spins\n- MORE FREE SPINS: one every 15 minutes, 3 more for doing all quests"

---------------------------------------------------------------- v0.10 PLAYTIME GIFTS (per session)
Config.PlaytimeGifts = {
	{ minutes = 3, kind = "gems", amount = 10, text = "GEMS" },
	{ minutes = 8, kind = "crate", amount = 1, text = "GEM CRATE" },
	{ minutes = 15, kind = "boost", amount = 300, text = "2X COINS 5 MIN" },
	{ minutes = 25, kind = "crate", amount = 2, text = "2 GEM CRATES" },
	{ minutes = 40, kind = "gems", amount = 60, text = "BIG GEM PILE" },
	{ minutes = 60, kind = "golden", amount = 1, text = "FREE GOLDEN CRATE" },
}


---------------------------------------------------------------- v0.15 PETS
-- Hatch pets from eggs. Equipped pets float on the board and help:
--   every pet: +power coins | MINER: also drops free pickaxes | BRAWLER: also hits bosses (+2x power dmg)
--   LUCKY: also +gems (0.5x) and egg/crate luck (0.3x). Fuse 5 of the same pet -> GOLDEN (x3), 5 golden -> RAINBOW (x8).
Config.PetPower = { 0.15, 0.4, 1, 2.5, 6, 15, 40, 100 } -- by rarity (Config.Rarities)
Config.PetTierMult = { 1, 3, 8 } -- normal, golden, rainbow
Config.PetTierName = { "", "GOLDEN ", "RAINBOW " }
Config.PetFuse = 5
Config.PetShinyChance = 1 / 40
Config.PetBag = 120
Config.PetSlots = 3 -- +1 at zone 7, +1 at zone 14, +1 at 2 ascensions
Config.PetMinerEvery = { 12, 11, 10, 9, 8, 7, 6, 5 } -- seconds between free pickaxes, by rarity
Config.PetTypes = {
	miner = { name = "MINER", color = C(255, 200, 60), icon = "skill_multiball" },
	brawler = { name = "BRAWLER", color = C(255, 90, 90), icon = "skill_punch" },
	lucky = { name = "LUCKY", color = C(80, 230, 120), icon = "icon_clover" },
}
Config.Pets = {
	{ id = "pebblepup", name = "PEBBLE PUP", rarity = 1, type = "miner" },
	{ id = "dustbat", name = "DUSTY BAT", rarity = 1, type = "brawler" },
	{ id = "cloverbun", name = "CLOVER BUN", rarity = 1, type = "lucky" },
	{ id = "cartcat", name = "CART CAT", rarity = 2, type = "miner" },
	{ id = "rockcrab", name = "ROCK CRAB", rarity = 2, type = "brawler" },
	{ id = "duckling", name = "LUCKY DUCKLING", rarity = 2, type = "lucky" },
	{ id = "drillmole", name = "DRILL MOLE", rarity = 3, type = "miner" },
	{ id = "magmapig", name = "MAGMA PIG", rarity = 3, type = "brawler" },
	{ id = "gemfox", name = "GEM FOX", rarity = 3, type = "lucky" },
	{ id = "crystalowl", name = "CRYSTAL OWL", rarity = 4, type = "miner" },
	{ id = "thunderyak", name = "THUNDER YAK", rarity = 4, type = "brawler" },
	{ id = "goldhamster", name = "GOLDEN HAMSTER", rarity = 4, type = "lucky" },
	{ id = "neondragon", name = "NEON DRAGON", rarity = 5, type = "miner" },
	{ id = "frostbear", name = "FROST BEAR", rarity = 5, type = "brawler" },
	{ id = "starjelly", name = "STAR JELLY", rarity = 5, type = "lucky" },
	{ id = "glitchcat", name = "GLITCH CAT", rarity = 6, type = "miner" },
	{ id = "voidsquid", name = "VOID SQUID", rarity = 6, type = "brawler" },
	{ id = "discosloth", name = "DISCO SLOTH", rarity = 6, type = "lucky" },
	{ id = "cosmicwhale", name = "COSMIC WHALE", rarity = 7, type = "miner" },
	{ id = "sunlion", name = "SUN LION", rarity = 7, type = "brawler" },
	{ id = "angelbunny", name = "ANGEL BUNNY", rarity = 7, type = "lucky" },
	{ id = "infinitaxolotl", name = "INFINITY AXOLOTL", rarity = 8, type = "miner" },
	{ id = "prismphoenix", name = "PRISM PHOENIX", rarity = 8, type = "brawler" },
	{ id = "rainbowcorn", name = "RAINBOW UNICORN", rarity = 8, type = "lucky" },
}
-- v0.16 EXCLUSIVE PETS: never in eggs. Crates have a small chance to drop their pet
-- (on top of the relics); the Miner Pass gives the rest. Exclusives are x1.5 power
-- (the season legend is x2).
Config.ExclusivePets = {
	{ id = "blockpup", name = "BLOCKY PUP", rarity = 6, type = "miner", crate = "blocklands", chance = 1 / 120 },
	{ id = "pixelbat", name = "8-BIT BAT", rarity = 6, type = "brawler", crate = "pixel", chance = 1 / 120 },
	{ id = "liminalmoth", name = "LIMINAL MOTH", rarity = 6, type = "lucky", crate = "backrooms", chance = 1 / 120 },
	{ id = "noodlenewt", name = "NOODLE NEWT", rarity = 6, type = "lucky", crate = "brainrot", chance = 1 / 120 },
	{ id = "astropup", name = "ASTRO PUP", rarity = 6, type = "miner", crate = "orbit", chance = 1 / 120 },
	{ id = "jumpycube", name = "JUMPY CUBE", rarity = 6, type = "brawler", crate = "obby", chance = 1 / 120 },
	{ id = "minecrow", name = "MINER CROW", rarity = 4, type = "miner", crate = "miner", chance = 1 / 400 },
	{ id = "gemgecko", name = "GEM GECKO", rarity = 5, type = "lucky", crate = "gem", chance = 1 / 250 },
	{ id = "midasmole", name = "MIDAS MOLE", rarity = 6, type = "lucky", crate = "golden", chance = 1 / 200 },
	{ id = "voidwisp", name = "VOID WISP", rarity = 7, type = "brawler", crate = "void", chance = 1 / 150 },
	{ id = "stardrake", name = "STARDUST DRAKE", rarity = 8, type = "miner", crate = "stardust", chance = 1 / 200 },
	{ id = "frostyeti", name = "FROSTY YETI", rarity = 7, type = "miner", crate = "frost", chance = 1 / 60 },
	{ id = "tickettoad", name = "TICKET TOAD", rarity = 5, type = "lucky", pass = true },
	{ id = "champcorgi", name = "CHAMP CORGI", rarity = 7, type = "brawler", pass = true },
	{ id = "seasongriffin", name = "SEASON GRIFFIN", rarity = 8, type = "miner", pass = true, mult = 2 },
	-- UPDATE 2: SNOW EGG pets (only from the SNOW EGG, fixed odds = weight / total)
	{ id = "snowseal", name = "SNOWY SEAL", rarity = 3, type = "lucky", egg = "snow", weight = 60 },
	{ id = "mittenmouse", name = "MITTEN MOUSE", rarity = 4, type = "miner", egg = "snow", weight = 28 },
	{ id = "cocoaotter", name = "COCOA OTTER", rarity = 5, type = "brawler", egg = "snow", weight = 10 },
	{ id = "auroramoose", name = "AURORA MOOSE", rarity = 6, type = "lucky", egg = "snow", weight = 2 },
	-- UPDATE 2: the last HOLIDAY GIFT CALENDAR present (1 Jan)
	{ id = "confettipenguin", name = "CONFETTI PENGUIN", rarity = 6, type = "lucky", gift = true },
}
Config.CratePet = {}
for _, p in Config.ExclusivePets do
	p.exclusive = true
	p.mult = p.mult or 1.5
	table.insert(Config.Pets, p)
	if p.crate then
		Config.CratePet[p.crate] = p
	end
end
Config.PetById = {}
for _, p in Config.Pets do
	p.img = "pet_" .. p.id
	Config.PetById[p.id] = p
end
-- v0.16 sheet 13: exclusive pets, GLOOMY GUS, overdrive icon
Config.Images.boss_gloomy = "rbxassetid://115759362348407"
Config.Images.icon_overdrive = "rbxassetid://88918540334747"
-- UPDATE 1 (v0.17) FROSTFALL art (Sheet 14)
Config.Images.crate_frost = "rbxassetid://86853574277551"
Config.Images.icon_flake = "rbxassetid://120473537886851"
Config.Images.icon_invite = "rbxassetid://91502677830876"
Config.Images.nug_snowball = "rbxassetid://140521108730410"
Config.Images.pet_frostyeti = "rbxassetid://139184191601945"
Config.Images.relic_auroraaxe = "rbxassetid://72542068568928"
Config.Images.relic_gingerhammer = "rbxassetid://104241968821250"
Config.Images.relic_iciclepick = "rbxassetid://121452760395651"
Config.Images.relic_northstar = "rbxassetid://96356406728565"
Config.Images.relic_peppermint = "rbxassetid://105726045318941"
Config.Images.relic_snowlauncher = "rbxassetid://130565407055093"
Config.Images.snowflake = "rbxassetid://139189448907093"
Config.Images.pet_astropup = "rbxassetid://140303873334793"
Config.Images.pet_blockpup = "rbxassetid://84464802537021"
Config.Images.pet_champcorgi = "rbxassetid://111520795869978"
Config.Images.pet_gemgecko = "rbxassetid://87205531708502"
Config.Images.pet_jumpycube = "rbxassetid://92880820732421"
Config.Images.pet_liminalmoth = "rbxassetid://128401432184931"
Config.Images.pet_midasmole = "rbxassetid://82941553169960"
Config.Images.pet_minecrow = "rbxassetid://133230837802547"
Config.Images.pet_noodlenewt = "rbxassetid://85999466703623"
Config.Images.pet_pixelbat = "rbxassetid://134610751125910"
Config.Images.pet_seasongriffin = "rbxassetid://91426934375051"
Config.Images.pet_stardrake = "rbxassetid://108590811215565"
Config.Images.pet_tickettoad = "rbxassetid://120997639397555"
Config.Images.pet_voidwisp = "rbxassetid://82066874367713"
Config.Images.font_glyphs = "rbxassetid://119074359682223" -- v0.17.4 PICKAXE BLOCKS pixel font atlas (art/glyphs.png, tools/dev/make_pixel_font.py)
Config.Images.icon_pets = Config.Images.icon_pets or Config.Images.critter_cubebee
Config.Images.boss_gloomy = Config.Images.boss_gloomy or Config.Images.boss_9
-- until the pet art is uploaded, pets borrow a critter sprite
local PET_FALLBACK = { "critter_rock", "critter_cubeslime", "critter_cubebee", "critter_banana", "critter_cup", "critter_ufo", "critter_superstar", "critter_buddy" }
function Config.petImage(p)
	if Config.Images[p.img] then
		return p.img
	end
	return PET_FALLBACK[p.rarity] or "critter_rock"
end
-- eggs: coins eggs cost costMult x your next dig (like crates) and get luckier each zone
Config.Eggs = {
	{ id = "basic", name = "PEBBLE EGG", currency = "coins", costMult = 0.25, luck = 1, img = "egg_basic", color = C(200, 190, 170) },
	{ id = "spotted", name = "SPOTTED EGG", currency = "coins", costMult = 1, luck = 4, img = "egg_spotted", color = C(120, 220, 120), unlockZone = 5 },
	{ id = "gem", name = "GEM EGG", currency = "gems", cost = 150, luck = 3, img = "egg_gem", color = C(255, 80, 220) },
	{ id = "magma", name = "MAGMA EGG", currency = "coins", costMult = 2.5, luck = 10, img = "egg_magma", color = C(255, 110, 40), unlockZone = 10 },
	{ id = "cosmic", name = "COSMIC EGG", currency = "gems", cost = 2000, luck = 18, img = "egg_cosmic", color = C(120, 100, 255), unlockZone = 15 },
	{ id = "star", name = "STARDUST EGG", currency = "stardust", cost = 10, luck = 45, img = "egg_star", color = C(255, 240, 150), unlockAsc = 1 },
}
-- UPDATE 2: SNOW EGG costs FLAKES and hatches only its own 4 winter pets (fixed odds, luck does not change them)
table.insert(Config.Eggs, { id = "snow", name = "SNOW EGG", currency = "flakes", cost = 20, luck = 1, img = "egg_snow", color = C(170, 230, 255), pool = true })
Config.EggById = {}
for _, e in Config.Eggs do
	Config.EggById[e.id] = e
	if e.pool then
		e.pool = {}
		local tot = 0
		for _, p in Config.ExclusivePets do
			if p.egg == e.id then
				table.insert(e.pool, p)
				tot += p.weight
			end
		end
		for _, p in e.pool do
			p.chance = p.weight / tot
		end
	end
end
-- UPDATE 2 art: Sheet 15 (owner's Gemini art)
Config.Images.egg_snow = "rbxassetid://97679996027934"
Config.Images.gift_box = "rbxassetid://101720906333749"
Config.Images.icon_calendar = "rbxassetid://116340291188729"
Config.Images.pet_auroramoose = "rbxassetid://79392378981797"
Config.Images.pet_cocoaotter = "rbxassetid://89770778217814"
Config.Images.pet_confettipenguin = "rbxassetid://106352373338984"
Config.Images.pet_mittenmouse = "rbxassetid://139924257421504"
Config.Images.pet_snowseal = "rbxassetid://127843498363246"
Config.EggCounts = { 1, 3 }

return Config
