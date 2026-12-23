-- Plinko Miner server: owns coins, upgrades, zones, levels, trails, goals and purchases.
-- The client simulates the pickaxes; the server checks every hit against a rate budget
-- and works out what each nugget is worth from the shared Mine/Stats formulas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Mine = require(Shared.Mine)
local Format = require(Shared.Format)
local DataStoreService = game:GetService("DataStoreService")
local PolicyService = game:GetService("PolicyService")
local GroupService = game:GetService("GroupService")
local DataService = require(script.Parent.DataService)

Players.CharacterAutoLoads = false

local IS_STUDIO = RunService:IsStudio()
local NCARTS = Config.Board.Carts

---------------------------------------------------------------- remotes
local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
local function event(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = Remotes
	return r
end
local function func(name)
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = Remotes
	return r
end
local HitEvent = event("Hit")
local CollectEvent = event("Collect")
local LandEvent = event("Land")
local GolemEvent = event("Golem")
local ChestHitEvent = event("ChestHit")
local ChestEvent = event("Chest")
local RewardsEvent = event("Rewards")
local StateEvent = event("State")
local NotifyEvent = event("Notify")
local LevelUpEvent = event("LevelUp")
local WelcomeEvent = event("Welcome")
local GetInit = func("GetInit")
local BuyUpgrade = func("BuyUpgrade")
local BuyPick = func("BuyPick")
local BuyCart = func("BuyCart")
local DigFn = func("Dig")
local UseSkill = func("UseSkill")
local RebirthFn = func("Rebirth")
local BuyPerk = func("BuyPerk")
local UpgradeSkill = func("UpgradeSkill")
local SkinFn = func("Skin")
local ClaimGoal = func("ClaimGoal")
local ClaimDaily = func("ClaimDaily")
local EquipSkill = func("EquipSkill")
local AscendFn = func("Ascend")
local BuyConstellation = func("BuyConstellation")
local BuyAllCarts = func("BuyAllCarts")
local AutoBuyFn = func("AutoBuy")
local ClickStar = func("ClickStar")
local EventClick = func("EventClick")
local StarEvent = event("Star")
local OpenCrate = func("OpenCrate")
local EquipRelic = func("EquipRelic")
local ClaimQuest = func("ClaimQuest")
local GetBoards = func("GetBoards")
local SaveSettings = event("SaveSettings")
local CrateEvent = event("Crate")
local ClaimGift = func("ClaimGift")
local SpinFn = func("Spin")
local ClaimPassFn = func("ClaimPass")
local WorldEvent = event("WorldEvent")
local HatchEgg = func("HatchEgg")
local PetAction = func("PetAction")
local ClaimGroupFn = func("ClaimGroup") -- UPDATE 1
local PetGiftEvent = event("PetGift") -- v0.16: pets from crates / pass rewards
local PartyEvent = event("Party") -- v0.21: SERVER PARTY started
local ClaimCalendarFn = func("ClaimCalendar") -- UPDATE 2: holiday gift calendar
Remotes.Parent = ReplicatedStorage

local spawnStar
local questState
---------------------------------------------------------------- sessions
local sessions = {}
local rng = Random.new()

local function derive(s)
	return Stats.derive(s.data, s.passes)
end

local function today()
	return math.floor(os.time() / 86400)
end

-- generous upper bound of hits per second (blast + skills included)
local function hitRate(s)
	local st = derive(s)
	local twin = Stats.hasTrait(st.pickTier, "twin") and 2 or 1
	local echo = Stats.hasTrait(st.pickTier, "echo") and 1.4 or 1
	return (st.maxBalls + 6 + #st.pets.miners) * 60 * twin * echo
end

local function refill(s, now)
	local rate = hitRate(s)
	local dt = math.max(0, now - s.lastRefill)
	s.lastRefill = now
	s.budget = math.min(rate * 4 + s.burst, s.budget + rate * dt)
	s.burst = math.max(0, s.burst - rate * dt * 0.5)
end

---------------------------------------------------------------- worlds (v0.10)
-- v0.12: worlds are zones now; the theme comes from the zone you are in
local function worldOf(s)
	local t = Config.zoneTheme(s.data.zone)
	return t and Config.WorldById[t] or nil
end

local function lightsOut()
	local lo = Config.LightsOut
	return (os.time() % lo.period) < lo.dark + 1 -- +1s grace for clock skew
end

-- the multiplier of the cart a nugget actually landed in (CHAOS CARTS shuffle them)
local function cartMultFor(s, st, cart)
	local d = s.data
	local k = cart
	if Config.zoneTheme(d.zone) == "brainrot" then
		k = Mine.chaosCart(cart, math.floor(os.time() / Config.ChaosPeriod))
	end
	return Stats.cartMult(k, d.carts[k], st.cartPerk, st.cartStar)
end

-- v0.11 world special blocks (TNT, ? blocks, checkpoints): a hit on one is worth more.
-- Accept this epoch and the previous one (clock skew / the block moved mid-fall).
local function specialMultFor(d, pegIndex)
	local w = Config.WorldById[Config.zoneTheme(d.zone) or ""]
	if not w or not w.special then
		return 1
	end
	local e = math.floor(os.time() / w.special.period)
	for _, ep in { e, e - 1 } do
		local map = Mine.worldPegs(w.id, ep)
		local kind = map and map[pegIndex]
		if kind then
			return Mine.SpecialMult[kind] or 1
		end
	end
	return 1
end

-- v0.21 SERVER PARTY: one player starts it, everybody on the server gets x2 coins
local partyUntil, partyBy = 0, ""

-- v0.21 GOLD CART: pays x3 while it glows (2 s of grace: the nugget was already on its way)
local function goldMultFor(s, cart)
	local t = os.time()
	local z = s.data.bestZone
	if Mine.goldCart(t, z) == cart or Mine.goldCart(t - 2, z) == cart then
		return Config.GoldCart.mult
	end
	return 1
end

local function tempCoinMult(s, now)
	local m = 1
	local w = worldOf(s)
	if w then
		if w.id == "backrooms" and lightsOut() then
			m *= Config.LightsOut.mult
		end
	end
	if (s.powerups.lucky or 0) > now then
		m *= 2
	end
	if s.rushUntil > now then
		m *= 2
	end
	if s.megaUntil > now then
		m *= 2
	end
	if partyUntil > now then
		m *= 2
	end
	if s.feverUntil > now then
		m *= Config.Fever.mult
	end
	if (s.goldenUntil or 0) > now then
		m *= 3
	end
	-- UPDATE 1: play with friends
	m *= 1 + Config.FriendBonus.per * math.min(Config.FriendBonus.max, s.friendCount or 0)
	if s.inGroup then
		m *= 1 + Config.GroupReward.coinBonus -- group member bonus
	end
	return m
end

-- UPDATE 1 FROSTFALL: flakes for bosses while the event runs
local function frostOn()
	return Config.frostfallActive(os.time())
end
local function giveBossFlakes(s)
	if frostOn() then
		s.data.flakes = (s.data.flakes or 0) + Config.Frostfall.bossFlakes
	end
end

local function dailyReady(d)
	return (d.daily.claimed or 0) < today()
end

---------------------------------------------------------------- daily quests
local function questStat(d, stat)
	return (d.stats or {})[stat] or 0
end

local function ensureQuests(d, userId)
	local day = today()
	local q = d.quests
	if type(q) ~= "table" or q.day ~= day then
		local r = Random.new(day * 7919 + (userId or 0) % 100000)
		local pool = table.clone(Config.Quests)
		local list = {}
		for _ = 1, 3 do
			local i = r:NextInteger(1, #pool)
			local def = table.remove(pool, i)
			-- later zones ask for a bit more
			local scale = 1 + math.floor(Config.zoneDepth(d.bestZone) / 5) * 0.5
			table.insert(list, { stat = def.stat, n = math.max(1, math.floor(def.n * scale)), text = def.text, base = questStat(d, def.stat), claimed = false })
		end
		d.quests = { day = day, list = list, bonus = false }
	end
	return d.quests
end

questState = function(d)
	local q = d.quests
	if type(q) ~= "table" or not q.list then
		return nil
	end
	local out = { bonus = q.bonus, list = {} }
	for _, it in q.list do
		table.insert(out.list, { text = string.format(it.text, it.n), have = math.min(it.n, questStat(d, it.stat) - it.base), need = it.n, claimed = it.claimed })
	end
	return out
end

local function buildState(s)
	local now = os.clock()
	local d = s.data
	local pu = {}
	for id, t in s.powerups do
		if t > now then
			pu[id] = t - now
		end
	end
	local cds = {}
	for id, t in s.cooldowns do
		if t > now then
			cds[id] = t - now
		end
	end
	return {
		coins = d.coins,
		gems = d.gems,
		zone = d.zone,
		bestZone = d.bestZone,
		digging = d.digging,
		golemHp = d.golemHp or 0,
		golemMax = d.digging and Config.gate(d.zone, d.finalKills).golemHp or 0,
		finalKills = d.finalKills or 0,
		pick = d.pick,
		carts = d.carts,
		rebirths = d.rebirths,
		seed = d.seed,
		upgrades = d.upgrades,
		perks = d.perks,
		passes = s.passes,
		powerups = pu,
		rush = math.max(0, s.rushUntil - now),
		mega = math.max(0, s.megaUntil - now),
		party = math.max(0, partyUntil - now),
		partyBy = partyBy,
		flakes = d.flakes or 0,
		giftCal = d.giftCal or 0,
		day = today(),
		friends = s.friendCount or 0,
		groupClaimed = d.groupClaimed == true,
		inGroup = s.inGroup == true,
		seenUpdate = d.seenUpdate,
		cooldowns = cds,
		totalMined = d.totalMined,
		runCoins = d.runCoins,
		canSave = s.canSave,
		level = d.level,
		xp = d.xp,
		xpNeed = Config.xpForLevel(d.level),
		skins = d.skins,
		skin = d.skin,
		skillLevels = d.skillLevels,
		stats = d.stats,
		claimed = d.claimed,
		cpm = d.cpm,
		dailyStreak = d.daily.streak,
		dailyReady = dailyReady(d),
		loadout = d.loadout,
		oreDex = d.oreDex,
		stardust = d.stardust,
		ascensions = d.ascensions,
		ascCoins = d.ascCoins,
		constellations = d.constellations,
		fever = s.feverUntil > now and 1 or math.clamp(s.feverHits / s.feverNeed, 0, 1),
		feverLeft = math.max(0, s.feverUntil - now),
		goldenLeft = math.max(0, (s.goldenUntil or 0) - now),
		relics = d.relics,
		shiny = d.shiny,
		relicEquip = d.relicEquip,
		pets = d.pets,
		petEquip = d.petEquip,
		extraPetSlots = d.extraPetSlots or 0,
		keys = d.keys or 0,
		quests = questState(d),
		settings = d.settings,
		lifeCoins = d.lifeCoins or 0,
		world = Config.zoneTheme(d.zone),
		nuggetSkin = d.nuggetSkin,
		autoBest = d.autoBest ~= false,
		playSeconds = now - (s.joinTime or now),
		gifts = s.gifts,
		spins = d.spins or 0,
		perm = d.perm,
		bp = d.bp,
		spinMark = d.spinMark or 0,
		luckLeft = math.max(0, (s.luckUntil or 0) - now),
		starterBought = d.starterBought == true,
		paidRandom = s.paidRandom ~= false,
	}
end

local function push(s)
	s.dirty = false
	StateEvent:FireClient(s.player, buildState(s))
end

local function updateLeaderstats(s)
	local ls = s.player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	ls.Zone.Value = s.data.zone
	ls.Level.Value = s.data.level
	ls.Rebirths.Value = s.data.rebirths
	ls.Ascended.Value = s.data.ascensions or 0
	s.player:SetAttribute("Rebirths", s.data.rebirths)
	s.player:SetAttribute("Level", s.data.level)
end

-- Grants every trail whose condition is met (not gem trails).
local function refreshSkins(s, announce)
	local d = s.data
	for _, skin in Config.Skins do
		if not d.skins[skin.id] and skin.unlock.kind ~= "gems" and Stats.skinConditionMet(skin, d, s.passes) then
			d.skins[skin.id] = true
			s.dirty = true
			if announce then
				NotifyEvent:FireClient(s.player, "NEW TRAIL: " .. skin.name)
			end
		end
	end
end

local function addGems(s, amount)
	local n = math.max(1, math.floor(amount * Stats.gemMult(s.data, s.passes) + 0.5))
	s.data.gems += n
	return n
end

local function addCoins(s, n)
	s.data.coins += n
	s.data.runCoins += n
	s.data.ascCoins = (s.data.ascCoins or 0) + n
	s.data.lifeCoins = (s.data.lifeCoins or 0) + n
	s.earned += n
end

local openCrateFor -- defined below
local addPet, equipBestPets, rollHatch -- v0.15 pets, defined below
local autoBest -- v0.16.7 auto equip best, defined below
-- v0.11 MINER PASS points (resets every season)
local function bpState(d)
	local season = Config.passSeason(os.time())
	local bp = d.bp
	if bp.season ~= season then
		bp.season = season
		bp.pts = 0
		bp.free = {}
		bp.prem = {}
		bp.premium = false
	end
	return bp
end

local function bpAdd(s, kind, mult)
	local bp = bpState(s.data)
	local n = (Config.Pass.points[kind] or 0) * (mult or 1) * (Stats.passPremium(s.data) and (1 + Config.PassPremiumPerks.points) or 1)
	bp.pts = math.min(Config.Pass.tiers * Config.Pass.perTier, (bp.pts or 0) + n)
	s.dirty = true
end


-- gives one relic (from the pass / rewards) like a crate would
local function giveRelic(s, id)
	local d = s.data
	local rel = Stats.relicById[id]
	if not rel then
		return
	end
	local before = d.relics[id] or 0
	if before >= Config.RelicMaxStars + 1 then
		addGems(s, Stats.refundGems(rel.rarity, d))
	else
		d.relics[id] = before + 1
	end
	if rel.kind == "nugget" then
		d.nuggetSkin = d.nuggetSkin or id
	elseif #d.relicEquip < Stats.relicSlots(d, s.passes) and not table.find(d.relicEquip, id) then
		table.insert(d.relicEquip, id)
	end
	autoBest(s)
end

-- shared reward granting (pass, level milestones). returns a message
local function grantReward(s, r)
	local d = s.data
	local now = os.clock()
	if r.kind == "gems" then
		return "+" .. Format.num(addGems(s, r.amount * (1 + math.floor(Config.zoneDepth(d.bestZone) / 3)))) .. " GEMS"
	elseif r.kind == "flakes" then
		d.flakes = (d.flakes or 0) + r.amount
		return "+" .. r.amount .. " FLAKES"
	elseif r.kind == "keys" then
		d.keys = (d.keys or 0) + r.amount
		return "+" .. r.amount .. " GEM CRATES"
	elseif r.kind == "spins" then
		d.spins = (d.spins or 0) + r.amount
		return "+" .. r.amount .. " WHEEL SPINS"
	elseif r.kind == "boost" then
		s.megaUntil = math.max(now, s.megaUntil) + r.amount
		return "2X COINS FOR " .. math.floor(r.amount / 60) .. " MIN!"
	elseif r.kind == "luck" then
		s.luckUntil = math.max(now, s.luckUntil or 0) + r.amount
		return "2X CRATE LUCK FOR " .. math.floor(r.amount / 60) .. " MIN!"
	elseif r.kind == "golden" or r.kind == "cosmic" or r.kind == "vault" then
		task.defer(openCrateFor, s, r.kind, r.amount or 1)
		return (r.text or "CRATE") .. "!"
	elseif r.kind == "relic" then
		giveRelic(s, r.relic)
		return "YOU GOT " .. Stats.relicById[r.relic].name .. "!"
	elseif r.kind == "pet" then
		local p = Config.PetById[r.pet]
		local hadFree = #d.petEquip < Stats.petSlots(d)
		local e = addPet(d, r.pet, 1, false)
		if hadFree then
			equipBestPets(d)
		end
		autoBest(s)
		PetGiftEvent:FireClient(s.player, "pass", { { u = e.u, id = r.pet, rarity = p.rarity } })
		return "EXCLUSIVE PET: " .. p.name .. "!"
	elseif r.kind == "egg" then
		local egg = Config.EggById[r.egg]
		local results = rollHatch(s, egg, r.amount or 1)
		PetGiftEvent:FireClient(s.player, r.egg, results)
		return (r.text or "EGGS") .. "!"
	elseif r.kind == "petslot" then
		d.extraPetSlots = math.min(3, (d.extraPetSlots or 0) + (r.amount or 1))
		equipBestPets(d)
		return "+1 PET SLOT FOREVER!"
	elseif r.kind == "skin" then
		d.skins[r.skin] = true
		return "NEW TRAIL: " .. (r.text or r.skin)
	end
	return "?"
end

local function addXp(s, amount)
	local d = s.data
	d.xp += amount
	local leveled = false
	while d.xp >= Config.xpForLevel(d.level) do
		d.xp -= Config.xpForLevel(d.level)
		d.level += 1
		leveled = true
		local gems = 0
		if d.level % Config.Level.gemsEvery == 0 then
			gems = addGems(s, Config.Level.gemsAmount + d.level // 10)
		end
		LevelUpEvent:FireClient(s.player, d.level, gems)
		for _, lr in Config.LevelRewards do
			if d.level >= lr.level and not d.levelRewards[tostring(lr.level)] then
				d.levelRewards[tostring(lr.level)] = true
				local msg = grantReward(s, lr)
				NotifyEvent:FireClient(s.player, "LEVEL " .. lr.level .. " REWARD: " .. msg)
			end
		end
	end
	if leveled then
		refreshSkins(s, true)
		updateLeaderstats(s)
	end
end

---------------------------------------------------------------- mining
local PEND_TTL = 20
local damageGolem

local function golemAlive(d)
	return d.digging and (d.golemHp or 0) > 0
end

-- Client hit blocks: list of { pegIndex, nuggetId }. Each hit drops one nugget.
HitEvent.OnServerEvent:Connect(function(player, list)
	local s = sessions[player]
	if not s or type(list) ~= "table" then
		return
	end
	local now = os.clock()
	refill(s, now)
	local d = s.data
	local st = derive(s)
	local count = 0
	for _, item in list do
		count += 1
		if count > 120 then
			break
		end
		if type(item) ~= "table" then
			continue
		end
		local i, n = item[1], item[2]
		if type(i) ~= "number" or type(n) ~= "number" or n ~= math.floor(n) then
			continue
		end
		local peg = Mine.pegs[i]
		if not peg or s.pending[n] then
			continue
		end
		if peg.underGolem and golemAlive(d) then
			continue
		end
		if s.budget < 1 then
			continue
		end
		s.budget -= 1
		local ore = Mine.oreFor(d.seed, i, st.veins, st.prospect, d.zone)
		local value, mined = Mine.nuggetValue(ore, st.pickTier, d.zone)
		value *= Stats.dexMult(d.oreDex, mined)
		local special, smult = Stats.specialRoll(st.pickTier, rng:NextNumber(), st.luck)
		if not special and rng:NextNumber() < st.crit then
			special, smult = "crit", 10
		end
		value *= specialMultFor(d, i)
		local double = rng:NextNumber() < st.fortune
		if (s.powerups.power or 0) > now then
			double = true
		end
		s.pending[n] = { value = value * smult * (double and 2 or 1), t = now, double = double, ore = mined, special = special }
		s.hitCount += 1
		-- fever bar
		if s.feverUntil <= now then
			s.feverHits += 1
			if s.feverHits >= s.feverNeed then
				local dur = Stats.feverDuration(d)
				s.feverUntil = now + dur
				s.feverHits = 0
				s.feverNeed = math.max(Config.Fever.minHits, s.hitsPerMin * Config.Fever.minutes) * 0.93 ^ ((d.constellations or {}).feverstar or 0)
				d.stats.fevers = (d.stats.fevers or 0) + 1
				RewardsEvent:FireClient(player, { { "fever", dur } })
			end
		end
	end
	s.dirty = true
end)

-- Nuggets landed in carts: list of { nuggetId, cart }
CollectEvent.OnServerEvent:Connect(function(player, list)
	local s = sessions[player]
	if not s or type(list) ~= "table" then
		return
	end
	local now = os.clock()
	local d = s.data
	local st = derive(s)
	local results = {}
	local count = 0
	local xp = 0
	for _, item in list do
		count += 1
		if count > 120 then
			break
		end
		if type(item) ~= "table" then
			continue
		end
		local n, cart = item[1], item[2]
		local p = s.pending[n]
		if not p or type(cart) ~= "number" or cart ~= math.floor(cart) or cart < 1 or cart > NCARTS then
			continue
		end
		s.pending[n] = nil
		if now - p.t > PEND_TTL then
			continue
		end
		s.recent[n] = p
		if now - s.lastCatch <= Config.Combo.window then
			s.combo += 1
		else
			s.combo = 1
		end
		s.lastCatch = now
		local comboMult = 1 + math.min(st.comboMax, (s.combo - 1) * Config.Combo.perCatch)
		-- ore-dex
		local oreDef = Config.Ores[p.ore or 1]
		if oreDef then
			local before = d.oreDex[oreDef.id] or 0
			d.oreDex[oreDef.id] = before + 1
			local sb, sa = Stats.dexStars(before), Stats.dexStars(before + 1)
			if sa > sb then
				local gems = addGems(s, Config.Dex.gems[sa] or 1)
				NotifyEvent:FireClient(player, string.upper(oreDef.name) .. " " .. string.rep("*", sa) .. "  +" .. Format.num(gems) .. " GEMS")
			end
		end
		local cm = cartMultFor(s, st, cart)
		local coins = math.max(1, math.floor(p.value * cm * goldMultFor(s, cart) * st.coinMult * tempCoinMult(s, now) * comboMult))
		addCoins(s, coins)
		d.totalMined += 1
		xp += Config.xpForNugget(d.zone)
		table.insert(results, { "c", n, coins, p.double, comboMult, cart, p.special })
	end
	if xp > 0 then
		addXp(s, xp * st.xpMult)
	end
	if #results > 0 then
		RewardsEvent:FireClient(player, results)
		s.dirty = true
	end
end)

-- A pickaxe reached a cart: it pays out everything it mined on the way down, again.
LandEvent.OnServerEvent:Connect(function(player, cart, ids)
	local s = sessions[player]
	if not s or type(ids) ~= "table" or type(cart) ~= "number" or cart ~= math.floor(cart) or cart < 1 or cart > NCARTS then
		return
	end
	local now = os.clock()
	local d = s.data
	local st = derive(s)
	local total, n = 0, 0
	for idx, id in ids do
		if idx > 80 then
			break
		end
		local p = s.recent[id] or s.pending[id]
		if p and not p.hauled and now - p.t <= PEND_TTL then
			p.hauled = true
			total += p.value
			n += 1
		end
	end
	if n == 0 then
		return
	end
	local cm = cartMultFor(s, st, cart)
	local coins = math.max(1, math.floor(total * cm * goldMultFor(s, cart) * st.haulMult * st.coinMult * tempCoinMult(s, now)))
	addCoins(s, coins)
	d.stats.hauls += 1
	RewardsEvent:FireClient(player, { { "haul", coins, n, cart } })
	s.dirty = true
end)

-- hurts the golem; smashing it moves you to the next zone
damageGolem = function(s, dmg)
	local d = s.data
	local player = s.player
	if not golemAlive(d) then
		return
	end
	local now = os.clock()
	local st = derive(s)
	if (s.powerups.power or 0) > now then
		dmg *= 2
	end
	d.golemHp = math.max(0, d.golemHp - dmg)
	if d.golemHp <= 0 and d.zone >= #Config.Zones then
		-- v0.16 FINAL BOSS: stays in the last zone, comes back tougher, pays a lot
		d.digging = false
		d.finalKills = (d.finalKills or 0) + 1
		d.stats.golems += 1
		local gems = addGems(s, Config.golemGems(d.zone) * 25 * Config.FinalGate.growth ^ (d.finalKills - 1))
		d.keys = (d.keys or 0) + 3
		d.stardust = (d.stardust or 0) + 2 * d.finalKills
		addXp(s, 2000 * d.zone * st.xpMult)
		bpAdd(s, "golem")
		giveBossFlakes(s)
		updateLeaderstats(s)
		RewardsEvent:FireClient(player, { { "golem", d.zone, gems, 3, true } })
		NotifyEvent:FireClient(player, "THE LAST ROCK FALLS... FOR NOW! (x" .. d.finalKills .. ")")
		s.dirty = true
		return
	end
	if d.golemHp <= 0 then
		d.digging = false
		d.zone += 1
		d.stats.golems += 1
		-- v0.14 FIRST CLEAR: the first time you beat a boss you get a boss chest (x3 gems + gem crate)
		local first = d.zone > d.bestZone and (d.firstClears or 0) < d.zone
		if d.zone > d.bestZone then
			d.bestZone = d.zone
		end
		if first then
			d.firstClears = d.zone
			d.keys = (d.keys or 0) + (Config.zoneTheme(d.zone) and 2 or 1)
		end
		local gems = addGems(s, Config.golemGems(d.zone) * (((d.ascensions or 0) >= 7) and 2 or 1) * (first and 3 or 1))
		bpAdd(s, "golem")
		giveBossFlakes(s)
		addXp(s, 200 * d.zone * st.xpMult)
		s.burst += hitRate(s) * 2
		refreshSkins(s, true)
		updateLeaderstats(s)
		RewardsEvent:FireClient(player, { { "golem", d.zone, gems, first and (Config.zoneTheme(d.zone) and 2 or 1) or nil } })
		if rng:NextNumber() < 0.25 then
			d.keys = (d.keys or 0) + 1
			NotifyEvent:FireClient(player, "+1 GEM CRATE!")
		end
	end
	s.dirty = true
end

-- Hits on the golem (count of hits since the last report)
GolemEvent.OnServerEvent:Connect(function(player, hits, drillHits)
	local s = sessions[player]
	if not s or type(hits) ~= "number" or hits ~= hits then
		return
	end
	local d = s.data
	if not golemAlive(d) then
		return
	end
	local now = os.clock()
	refill(s, now)
	hits = math.clamp(math.floor(hits), 0, 200)
	drillHits = type(drillHits) == "number" and math.clamp(math.floor(drillHits), 0, 200) or 0
	local allowed = math.min(hits + drillHits, math.floor(s.budget))
	if allowed <= 0 then
		return
	end
	s.budget -= allowed
	local st = derive(s)
	damageGolem(s, allowed * st.golemDamage)
	s.dirty = true
end)

-- chests: the server decides when one appears and on which block
local function scheduleChest(s, now)
	local st = derive(s)
	local gap = math.max(Config.Chest.minEvery, Config.Chest.every / st.chestRate)
	s.nextChest = now + gap * (0.75 + rng:NextNumber() * 0.5)
end

ChestHitEvent.OnServerEvent:Connect(function(player, n)
	local s = sessions[player]
	if not s or type(n) ~= "number" or not s.chest or s.chest.n ~= n then
		return
	end
	local now = os.clock()
	s.chest = nil
	local st = derive(s)
	s.data.stats.chests += 1
	local id = Config.PowerupOrder[rng:NextInteger(1, #Config.PowerupOrder)]
	s.powerups[id] = math.max(now, s.powerups[id] or 0) + Config.Powerups[id].duration * st.durationMult
	s.burst += hitRate(s) * 2
	RewardsEvent:FireClient(player, { { "chest", id } })
	s.dirty = true
end)

---------------------------------------------------------------- lucky stars & events
local eventById = {}
local eventWeight = 0
for _, e in Config.Events do
	eventById[e.id] = e
	eventWeight += e.weight
end

spawnStar = function(s, now, life)
	local st = derive(s)
	life = life or Config.Stars.life
	s.starCount += 1
	s.star = { n = s.starCount, expires = now + life + 1 }
	local gap = Config.Stars.minGap + rng:NextNumber() * (Config.Stars.maxGap - Config.Stars.minGap)
	s.nextStar = now + gap / st.starRate
	StarEvent:FireClient(s.player, s.starCount, life)
end

-- coins worth `minutes` of the player's current income (never tiny)
local function incomeCoins(s, minutes)
	return Stats.incomeCoins(s.data, minutes)
end

local function startEvent(s, id)
	local now = os.clock()
	local e = eventById[id]
	local res = { id = id }
	if id == "golden" then
		s.goldenUntil = math.max(now, s.goldenUntil) + e.duration
		res.duration = e.duration
	elseif id == "frenzy" then
		s.powerups.frenzy = math.max(now, s.powerups.frenzy or 0) + e.duration
		res.duration = e.duration
	elseif id == "cash" then
		local c = incomeCoins(s, 3)
		addCoins(s, c)
		res.coins = c
	elseif id == "crate" then
		s.data.keys = (s.data.keys or 0) + 1
	elseif id == "goblin" or id == "pinata" then
		s.starCount += 1
		s.event = { n = s.starCount, id = id, expires = now + e.duration + 1, clicks = 0, last = 0 }
		res.n = s.starCount
		res.duration = e.duration
	end
	s.burst += hitRate(s) * 2
	s.dirty = true
	return res
end

local function rollEvent()
	local r = rng:NextNumber() * eventWeight
	for _, e in Config.Events do
		r -= e.weight
		if r <= 0 then
			return e.id
		end
	end
	return Config.Events[1].id
end

ClickStar.OnServerInvoke = function(player, n)
	local s = sessions[player]
	if not s or type(n) ~= "number" or not s.star or s.star.n ~= n or os.clock() > s.star.expires then
		return nil
	end
	s.star = nil
	s.data.stats.luckyStars = (s.data.stats.luckyStars or 0) + 1
	bpAdd(s, "star")
	return startEvent(s, rollEvent())
end

EventClick.OnServerInvoke = function(player, n)
	local s = sessions[player]
	local ev = s and s.event
	local now = os.clock()
	if not ev or type(n) ~= "number" or ev.n ~= n or now > ev.expires then
		return nil
	end
	if ev.id == "goblin" then
		s.event = nil
		local gems = addGems(s, 3 + math.floor(s.data.zone / 2))
		s.dirty = true
		return { done = true, gems = gems }
	elseif ev.id == "pinata" then
		if now - ev.last < 0.05 then
			return { clicks = ev.clicks }
		end
		ev.last = now
		ev.clicks += 1
		if ev.clicks >= eventById.pinata.clicks then
			s.event = nil
			local c = incomeCoins(s, 6)
			addCoins(s, c)
			s.dirty = true
			return { done = true, coins = c, clicks = ev.clicks }
		end
		return { clicks = ev.clicks }
	elseif ev.id == "entity" then
		s.event = nil
		local gems = addGems(s, 5 + math.floor(s.data.zone / 2))
		s.dirty = true
		return { done = true, gems = gems }
	elseif ev.id == "snow" then
		if now - ev.last < 0.08 or ev.clicks >= 3 then
			return { clicks = ev.clicks }
		end
		ev.last = now
		ev.clicks += 1
		local f = Config.Frostfall.perCatch * (Stats.passPremium(s.data) and 2 or 1)
		s.data.flakes = (s.data.flakes or 0) + f
		s.dirty = true
		if ev.clicks >= 3 then
			s.event = nil
		end
		return { flakes = f, clicks = ev.clicks, done = ev.clicks >= 3 }
	elseif ev.id == "rain" then
		if now - ev.last < 0.08 or ev.clicks >= 3 then
			return { clicks = ev.clicks }
		end
		ev.last = now
		ev.clicks += 1
		local c = incomeCoins(s, 1)
		addCoins(s, c)
		s.dirty = true
		if ev.clicks >= 3 then
			s.event = nil
		end
		return { coins = c, clicks = ev.clicks, done = ev.clicks >= 3 }
	end
	return nil
end

-- spends coins on whichever cart is cheapest, over and over
BuyAllCarts.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	local bought = 0
	for _ = 1, 5000 do
		local best, bc
		for k = 1, NCARTS do
			local lvl = d.carts[k] or 0
			if lvl < Config.Carts.max then
				local c = Stats.cartCost(k, lvl)
				if not bc or c < bc then
					best, bc = k, c
				end
			end
		end
		if not best or d.coins < bc then
			break
		end
		d.coins -= bc
		d.carts[best] = (d.carts[best] or 0) + 1
		bought += 1
	end
	if bought == 0 then
		return false, "NOT ENOUGH COINS"
	end
	push(s)
	return true, bought
end

-- v0.11 AUTO BUY: one call spends everything on the cheapest upgrades + pickaxe.
-- v0.20: minecarts only when their own switch is on too (withCarts)
-- (the old client loop bought one thing per 0.4s, which felt slow)
AutoBuyFn.OnServerInvoke = function(player, withCarts)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	if not derive(s).autoBuy then
		return false, "LOCKED"
	end
	local bought = 0
	for _ = 1, 400 do
		local best, bestCost, kind
		for _, u in Config.Upgrades do
			local lvl = d.upgrades[u.id] or 0
			if lvl < Stats.upgradeCap(u.id, d.zone) then
				local c = Stats.upgradeCost(u.id, lvl)
				if not bestCost or c < bestCost then
					best, bestCost, kind = u.id, c, "u"
				end
			end
		end
		for k = 1, withCarts == true and NCARTS or 0 do
			local lvl = d.carts[k] or 0
			if lvl < Config.Carts.max then
				local c = Stats.cartCost(k, lvl)
				if not bestCost or c < bestCost then
					best, bestCost, kind = k, c, "c"
				end
			end
		end
		local pc = Stats.nextPickaxeCost(d.pick)
		if pc and d.coins >= pc and (not bestCost or pc < bestCost * 3) then
			d.coins -= pc
			d.pick += 1
			bought += 1
			continue
		end
		if not best or d.coins < bestCost then
			break
		end
		d.coins -= bestCost
		if kind == "u" then
			d.upgrades[best] = (d.upgrades[best] or 0) + 1
		else
			d.carts[best] = (d.carts[best] or 0) + 1
		end
		bought += 1
	end
	if bought > 0 then
		push(s)
	end
	return true, bought
end

-- tidy old nugget records
task.spawn(function()
	while true do
		task.wait(5)
		local now = os.clock()
		for _, s in sessions do
			for key, p in s.pending do
				if now - p.t > PEND_TTL then
					s.pending[key] = nil
				end
			end
			for key, p in s.recent do
				if now - p.t > PEND_TTL then
					s.recent[key] = nil
				end
			end
		end
	end
end)

---------------------------------------------------------------- shop
BuyUpgrade.OnServerInvoke = function(player, id, mode)
	local s = sessions[player]
	local u = Stats.upgradeById[id]
	if not s or not u then
		return false, "Not ready"
	end
	local d = s.data
	local limit = (mode == "max") and 500 or 1
	local bought = 0
	local cap = Stats.upgradeCap(id, d.zone)
	for _ = 1, limit do
		local lvl = d.upgrades[id] or 0
		if lvl >= cap then
			break
		end
		local cost = Stats.upgradeCost(id, lvl)
		if d.coins < cost then
			break
		end
		d.coins -= cost
		d.upgrades[id] = lvl + 1
		bought += 1
	end
	if bought == 0 then
		local lvl = d.upgrades[id] or 0
		local nz = Stats.upgradeCapNextZone(id, d.zone)
		return false, (lvl >= cap) and (nz and ("MORE LEVELS AT ZONE " .. nz) or "MAXED") or ("MISSING " .. Format.num(math.ceil(Stats.upgradeCost(id, lvl) - d.coins)) .. " COINS")
	end
	push(s)
	return true, bought
end

BuyPick.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	local cost = Stats.nextPickaxeCost(d.pick)
	if not cost then
		return false, "MAXED"
	end
	if d.coins < cost then
		return false, "MISSING " .. Format.num(math.ceil(cost - d.coins)) .. " COINS"
	end
	d.coins -= cost
	d.pick += 1
	push(s)
	return true, d.pick
end

BuyCart.OnServerInvoke = function(player, k, mode)
	local s = sessions[player]
	if not s or type(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > NCARTS then
		return false, "Not ready"
	end
	local d = s.data
	local limit = (mode == "max") and 500 or 1
	local bought = 0
	for _ = 1, limit do
		local lvl = d.carts[k] or 0
		if lvl >= Config.Carts.max then
			break
		end
		local cost = Stats.cartCost(k, lvl)
		if d.coins < cost then
			break
		end
		d.coins -= cost
		d.carts[k] = lvl + 1
		bought += 1
	end
	if bought == 0 then
		local lvl = d.carts[k] or 0
		return false, (lvl >= Config.Carts.max) and "MAXED" or ("MISSING " .. Format.num(math.ceil(Stats.cartCost(k, lvl) - d.coins)) .. " COINS")
	end
	push(s)
	return true, bought
end

DigFn.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	local nxt = Config.gate(d.zone, d.finalKills)
	if d.digging then
		return false, "SMASH THE GOLEM FIRST"
	end
	if d.coins < nxt.digCost then
		return false, "MISSING " .. Format.num(math.ceil(nxt.digCost - d.coins)) .. " COINS"
	end
	d.coins -= nxt.digCost
	d.digging = true
	d.golemHp = nxt.golemHp
	push(s)
	return true
end

BuyPerk.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local p = Stats.perkById[id]
	if not s or not p then
		return false, "Not ready"
	end
	local d = s.data
	local lvl = d.perks[id] or 0
	if lvl >= p.max then
		return false, "MAXED"
	end
	local cost = Stats.perkCost(id, lvl)
	if d.gems < cost then
		return false, "MISSING " .. Format.num(cost - d.gems) .. " GEMS"
	end
	d.gems -= cost
	d.perks[id] = lvl + 1
	push(s)
	return true
end

UpgradeSkill.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local def = Stats.skillById[id]
	if not s or not def then
		return false, "Not ready"
	end
	local d = s.data
	local lvl = d.skillLevels[id] or 0
	if lvl >= def.maxLevel then
		return false, "MAXED"
	end
	local cost = Stats.skillUpgradeCost(id, lvl)
	if d.gems < cost then
		return false, "MISSING " .. Format.num(cost - d.gems) .. " GEMS"
	end
	d.gems -= cost
	d.skillLevels[id] = lvl + 1
	push(s)
	return true
end

SkinFn.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local skin = Stats.skinById[id]
	if not s or not skin then
		return false, "Not ready"
	end
	local d = s.data
	if not d.skins[id] then
		if skin.unlock.kind == "gems" then
			if d.gems < skin.unlock.value then
				return false, "MISSING " .. Format.num(skin.unlock.value - d.gems) .. " GEMS"
			end
			d.gems -= skin.unlock.value
			d.skins[id] = true
		elseif Stats.skinConditionMet(skin, d, s.passes) then
			d.skins[id] = true
		else
			return false, "LOCKED: " .. Stats.skinRequirement(skin)
		end
	end
	d.skin = id
	push(s)
	return true
end

-- collects every finished step of one goal at once (stat = "mined", "zone", ...)
ClaimGoal.OnServerInvoke = function(player, stat)
	local s = sessions[player]
	if not s or type(stat) ~= "string" then
		return false, "Not ready"
	end
	local g = Stats.goalByStat[stat]
	if not g then
		return false, "UNKNOWN GOAL"
	end
	local d = s.data
	local have = Stats.statValue(d, stat)
	local steps, gems = 0, 0
	for _ = 1, 60 do
		local tier, target = Stats.goalNext(d, g)
		if not target or have < target then
			break
		end
		gems += addGems(s, Stats.goalGems(d, tier))
		d.claimed[stat .. "_" .. tier] = true
		steps += 1
	end
	if steps == 0 then
		return false, "NOT DONE YET"
	end
	refreshSkins(s, true)
	push(s)
	return true, { gems = gems, steps = steps }
end

ClaimDaily.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	local day = today()
	if (d.daily.claimed or 0) >= day then
		return false, "COME BACK TOMORROW"
	end
	-- missing one day keeps the streak; missing more starts over
	if (d.daily.claimed or 0) >= day - 2 and d.daily.claimed > 0 then
		d.daily.streak += 1
	else
		d.daily.streak = 1
	end
	d.daily.claimed = day
	local gems = addGems(s, Stats.dailyGems(d.daily.streak))
	local coins = math.floor(math.max(100, (d.cpm or 0) * Config.Daily.coinMinutes))
	addCoins(s, coins)
	push(s)
	return true, { gems = gems, coins = coins, streak = d.daily.streak }
end

UseSkill.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local def = Stats.skillById[id]
	if not s or not def then
		return false, "Not ready"
	end
	if s.data.bestZone < def.unlock then
		return false, "REACH ZONE " .. def.unlock
	end
	if not Stats.isEquipped(s.data, id) then
		return false, "EQUIP IT FIRST (SKILLS)"
	end
	local now = os.clock()
	if (s.cooldowns[id] or 0) > now + 0.25 then
		return false, "COOLING DOWN"
	end
	if id == "punch" and not golemAlive(s.data) then
		return false, "DIG FIRST!"
	end
	local st = derive(s)
	if id == "punch" then
		damageGolem(s, Stats.skillPower("punch", s.data.skillLevels.punch) * st.golemDamage)
	end
	local cd = def.cooldown * st.cooldownMult
	s.cooldowns[id] = now + cd
	if id == "goldrush" then
		s.rushUntil = now + Stats.skillPower("goldrush", s.data.skillLevels.goldrush) * st.durationMult
	end
	s.data.stats.skills += 1
	s.burst += hitRate(s) * 4
	s.dirty = true
	return true, cd
end

RebirthFn.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	local need = math.max(Config.Rebirth.minZone, Stats.rebirthStartZone(d.ascensions) + 1)
	if d.zone < need then
		return false, "REACH ZONE " .. need
	end
	local gems = addGems(s, Config.rebirthGems(d.zone, d.runCoins))
	d.rebirths += 1
	d.stats.rebirths = (d.stats.rebirths or 0) + 1
	d.coins = Stats.headStartCoins(d.perks.headstart or 0)
	d.runCoins = 0
	for id in d.upgrades do
		d.upgrades[id] = 0
	end
	for k = 1, NCARTS do
		d.carts[k] = 0
	end
	local keepPick = (d.ascensions or 0) >= 4 and d.pick or 0
	d.pick = math.max(keepPick, math.min(#Config.Pickaxes - 1, (d.constellations or {}).warpstart or 0))
	d.zone = math.min(Stats.rebirthStartZone(d.ascensions), d.bestZone or 1)
	if (d.ascensions or 0) >= 2 then
		for k = 1, NCARTS do
			d.carts[k] = 5
		end
	end
	d.digging = false
	d.golemHp = 0
	d.seed = rng:NextInteger(1, 2 ^ 31 - 1)
	s.pending = {}
	s.recent = {}
	s.combo = 0
	bpAdd(s, "rebirth")
	refreshSkins(s, true)
	updateLeaderstats(s)
	push(s)
	return true, gems
end

---------------------------------------------------------------- skills loadout
EquipSkill.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local def = Stats.skillById[id]
	if not s or not def then
		return false, "Not ready"
	end
	local d = s.data
	if d.bestZone < def.unlock then
		return false, "REACH ZONE " .. def.unlock
	end
	local slots = Stats.skillSlots(d)
	for i = 1, 6 do
		d.loadout[i] = d.loadout[i] or ""
	end
	for i = 1, 6 do
		if d.loadout[i] == id then
			d.loadout[i] = ""
			push(s)
			return true, "off"
		end
	end
	for i = 1, slots do
		if d.loadout[i] == "" then
			d.loadout[i] = id
			push(s)
			return true, "on"
		end
	end
	return false, "SLOTS FULL!"
end

---------------------------------------------------------------- ascension
AscendFn.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	if d.zone < Config.Ascend.minZone then
		return false, "REACH ZONE " .. Config.Ascend.minZone .. " FIRST"
	end
	local dust = Config.stardustFor(d.ascCoins)
	d.stardust += dust
	d.ascensions += 1
	d.ascCoins = 0
	d.rebirths = 0
	d.gems = 0
	for id in d.perks do
		d.perks[id] = 0
	end
	d.coins = 0
	d.runCoins = 0
	for id in d.upgrades do
		d.upgrades[id] = 0
	end
	for k = 1, NCARTS do
		d.carts[k] = 0
	end
	d.pick = math.min(#Config.Pickaxes - 1, (d.constellations or {}).warpstart or 0)
	d.zone = math.min(Stats.rebirthStartZone(d.ascensions), d.bestZone or 1)
	if d.ascensions >= 2 then
		for k = 1, NCARTS do
			d.carts[k] = 5
		end
	end
	d.digging = false
	d.golemHp = 0
	d.seed = rng:NextInteger(1, 2 ^ 31 - 1)
	s.pending = {}
	s.recent = {}
	s.combo = 0
	refreshSkins(s, true)
	updateLeaderstats(s)
	push(s)
	return true, dust
end

BuyConstellation.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local c = Stats.constellationById[id]
	if not s or not c then
		return false, "Not ready"
	end
	local d = s.data
	local lvl = d.constellations[id] or 0
	if lvl >= c.max then
		return false, "MAXED"
	end
	local cost = Stats.constellationCost(id, lvl)
	if d.stardust < cost then
		return false, "MISSING " .. Format.num(cost - d.stardust) .. " STARDUST"
	end
	d.stardust -= cost
	d.constellations[id] = lvl + 1
	push(s)
	return true
end

---------------------------------------------------------------- join / leave
-- returns true when the data is safely in the DataStore
local function save(s, release)
	if not s.canSave then
		return false
	end
	s.data.lastOnline = os.time()
	-- what is left of a x2 coins boost (or of the party this player paid for) waits for the next visit
	s.data.boostLeft = math.max(0, math.floor(math.max(s.megaUntil or 0, s.partyOwn or 0) - os.clock()))
	local ok, why = DataService.save(s.player, s.data, release)
	if why == "stolen" then
		-- this player's data was opened by another server: stop saving here, never overwrite it
		s.canSave = false
		pcall(function()
			s.player:Kick("Your progress was opened in another server. Please rejoin!")
		end)
	end
	return ok
end

local passKeyById = {}
for _, p in Config.GamePasses do
	if p.id ~= 0 then
		passKeyById[p.id] = p.key
	end
end

local function applyPassAttributes(s)
	s.player:SetAttribute("VIP", s.passes.vip == true)
end

local function grantOffline(s)
	local d = s.data
	if (d.lastOnline or 0) <= 0 or (d.cpm or 0) <= 0 then
		return
	end
	local away = os.time() - d.lastOnline
	if away < 120 then
		return
	end
	local lvl = d.perks.offline or 0
	local capped = math.min(away, (2 + lvl) * 3600)
	local coins = math.floor(d.cpm * (capped / 60) * (0.2 + 0.05 * lvl))
	if coins <= 0 then
		return
	end
	addCoins(s, coins)
	WelcomeEvent:FireClient(s.player, coins, away, capped < away)
end

-- Is the player in the owner's group? IsInGroup is cached per server, so someone who joins mid-game
-- would still read "no": fall back to a fresh GetGroupsAsync lookup. Returns ok, inGroup.
local function checkInGroup(player)
	if Config.GroupId == 0 then
		return true, false
	end
	local ok, yes = pcall(function()
		return player:IsInGroup(Config.GroupId)
	end)
	if ok and yes then
		return true, true
	end
	local ok2, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if ok2 and type(groups) == "table" then
		for _, g in groups do
			if type(g) == "table" and g.Id == Config.GroupId then
				return true, true
			end
		end
		return true, false
	end
	return ok, false
end

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, name in { "Zone", "Level", "Rebirths", "Ascended" } do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = ls
	end
	ls.Parent = player

	local data, canSave = DataService.load(player)
	if not player.Parent then
		return
	end
	if IS_STUDIO and Config.Studio.StartCoins > 0 and data.coins < Config.Studio.StartCoins then
		data.coins = Config.Studio.StartCoins
	end
	for _, u in Config.Upgrades do
		data.upgrades[u.id] = data.upgrades[u.id] or 0
	end
	-- v0.19 save migration: 13 carts -> 9 wider carts. Each new cart keeps the best level of the
	-- old carts it replaces, so nobody loses anything.
	if #data.carts > NCARTS then
		local old, from = data.carts, { { 1 }, { 2, 3 }, { 4 }, { 5, 6 }, { 7 }, { 8, 9 }, { 10 }, { 11, 12 }, { 13 } }
		data.carts = {}
		for k, src in from do
			local best = 0
			for _, i in src do
				best = math.max(best, tonumber(old[i]) or 0)
			end
			data.carts[k] = best
		end
	end
	for k = 1, NCARTS do
		data.carts[k] = data.carts[k] or 0
	end
	data.relics = type(data.relics) == "table" and data.relics or {}
	data.shiny = type(data.shiny) == "table" and data.shiny or {}
	data.spins = type(data.spins) == "number" and data.spins or 0
	data.perm = type(data.perm) == "table" and data.perm or {}
	data.bp = type(data.bp) == "table" and data.bp or {}
	data.levelRewards = type(data.levelRewards) == "table" and data.levelRewards or {}
	-- v0.12 save migration: 15 zones -> 21 zones (the six worlds became zones 3/6/9/12/15/18)
	if data.zoneVer == nil then
		data.zone = Config.ZoneFromOld[data.zone or 1] or 1
		data.bestZone = Config.ZoneFromOld[data.bestZone or 1] or data.zone
		if data.digging then
			local nxt = Config.Zones[data.zone + 1]
			data.golemHp = nxt and math.min(data.golemHp or 0, nxt.golemHp) or 0
			data.digging = nxt ~= nil and data.golemHp > 0
		end
		data.world = nil
		data.zoneVer = 2
	end
	data.zone = math.clamp(data.zone or 1, 1, #Config.Zones)
	data.bestZone = math.clamp(math.max(data.bestZone or 1, data.zone), 1, #Config.Zones)
	data.spinMark = type(data.spinMark) == "number" and data.spinMark or (os.time() - Config.Spin.every) -- first spin is free
	data.relicEquip = type(data.relicEquip) == "table" and data.relicEquip or {}
	data.flakes = math.max(0, tonumber(data.flakes) or 0)
	data.giftCal = math.clamp(math.floor(tonumber(data.giftCal) or 0), 0, 2 ^ 20 - 1) -- UPDATE 2: opened presents (bit i-1 = present i)
	data.pets = type(data.pets) == "table" and data.pets or {}
	data.petEquip = type(data.petEquip) == "table" and data.petEquip or {}
	data.petUid = tonumber(data.petUid) or #data.pets
	data.settings = type(data.settings) == "table" and data.settings or {}
	for k, v in Config.DefaultSettings do
		if type(data.settings[k]) ~= type(v) then
			data.settings[k] = v
		end
	end
	ensureQuests(data, player.UserId)
	-- v0.21: AUTO BUY is free now, so the ROBO BUYER perk is gone. Give the gems back.
	if (data.perks.autobuy or 0) > 0 then
		data.gems += 12
	end
	data.perks.autobuy = nil

	local s = {
		player = player,
		data = data,
		canSave = canSave,
		budget = 0,
		burst = 0,
		lastRefill = os.clock(),
		powerups = {},
		cooldowns = {},
		rushUntil = 0,
		megaUntil = os.clock() + math.clamp(tonumber(data.boostLeft) or 0, 0, 86400),
		passes = {},
		dirty = true,
		combo = 0,
		lastCatch = 0,
		earned = 0,
		pending = {},
		recent = {},
		chestCount = 0,
		chest = nil,
		feverHits = 0,
		feverNeed = Config.Fever.minHits,
		feverUntil = 0,
		hitCount = 0,
		hitsPerMin = 0,
		nextChest = os.clock() + 20,
		nextStar = os.clock() + 40,
		starCount = 0,
		goldenUntil = 0,
		joinTime = os.clock(),
		gifts = {},
		nextWorldEvent = os.clock() + 25,
	}
	sessions[player] = s
	-- UPDATE 1: count friends in this server (both ways)
	task.spawn(function()
		for other, os2 in sessions do
			if other ~= player then
				local ok, yes = pcall(function()
					return player:IsFriendsWith(other.UserId)
				end)
				if ok and yes and sessions[player] == s and sessions[other] == os2 then
					s.friendSet = s.friendSet or {}
					os2.friendSet = os2.friendSet or {}
					s.friendSet[other] = true
					os2.friendSet[player] = true
					s.friendCount = (s.friendCount or 0) + 1
					os2.friendCount = (os2.friendCount or 0) + 1
					NotifyEvent:FireClient(other, player.DisplayName .. " (YOUR FRIEND) JOINED! +10% COINS")
					NotifyEvent:FireClient(player, "PLAYING WITH " .. other.DisplayName .. "! +10% COINS")
				end
			end
		end
	end)
	task.spawn(function()
		-- group member bonus (+10% coins while in the owner's group)
		local ok, inGroup = checkInGroup(player)
		if ok and inGroup and sessions[player] == s then
			s.inGroup = true
			s.dirty = true
		end
	end)
	task.spawn(function()
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" and info.ArePaidRandomItemsRestricted then
			s.paidRandom = false
			s.dirty = true
		end
	end)

	-- OWNER TEST MODE: Roblox counts a game's creator as owning every one of its passes. While
	-- test mode is on, the owner plays exactly like a player who bought nothing (see !testmode).
	local testMode = s.data.ownerTest == true and table.find(Config.OwnerIds, player.UserId) ~= nil
	if testMode then
		NotifyEvent:FireClient(player, "TEST MODE: YOUR PASSES ARE OFF (TYPE !testmode TO TURN BACK ON)")
	end
	for _, p in Config.GamePasses do
		if testMode then
			s.passes[p.key] = nil
		elseif IS_STUDIO and Config.Studio.GrantAllPasses then
			s.passes[p.key] = true
		elseif p.id ~= 0 then
			for attempt = 1, 3 do
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.id)
				end)
				if ok then
					if owns then
						s.passes[p.key] = true
					end
					break
				end
				task.wait(attempt) -- Roblox web call failed: retry so buyers never lose a pass
			end
		end
	end
	applyPassAttributes(s)
	refreshSkins(s, false)
	autoBest(s)
	updateLeaderstats(s)
	s.dirty = true

	if not canSave then
		NotifyEvent:FireClient(player, IS_STUDIO and "STUDIO: SAVING OFF" or "DATA FAILED TO LOAD - NOT SAVING")
	end
end

-- OWNER TOOLS: "!resetme" twice within 20s wipes the owner's own progress (and turns test mode on).
-- "!testmode" toggles ignoring the owner's game passes (the creator owns them all on Roblox).
-- Keeps purchase receipts (so nothing paid is ever granted twice). Game passes stay owned on Roblox.
local function hookOwnerCommands(player)
	if not table.find(Config.OwnerIds, player.UserId) then
		return
	end
	local armed = 0
	player.Chatted:Connect(function(msg)
		local cmd = string.lower(msg)
		if cmd == "!testmode" then
			local s = sessions[player]
			if not s or not s.canSave and not IS_STUDIO then
				NotifyEvent:FireClient(player, "TEST MODE UNAVAILABLE (DATA NOT LOADED)")
				return
			end
			s.data.ownerTest = not s.data.ownerTest
			local on = s.data.ownerTest
			save(s, true)
			s.canSave = false
			player:Kick(on and "TEST MODE ON: your passes are ignored. Rejoin to play like a new player." or "TEST MODE OFF: your passes are back. Rejoin.")
			return
		end
		if cmd ~= "!resetme" then
			return
		end
		local s = sessions[player]
		if not s or not s.canSave and not IS_STUDIO then
			NotifyEvent:FireClient(player, "RESET UNAVAILABLE (DATA NOT LOADED)")
			return
		end
		if os.clock() - armed > 20 then
			armed = os.clock()
			NotifyEvent:FireClient(player, "TYPE !resetme AGAIN TO WIPE YOUR PROGRESS")
			return
		end
		local fresh = DataService.default()
		fresh.receipts = s.data.receipts
		fresh.ownerTest = true -- a reset is for seeing the new-player game: passes off until !testmode
		s.data = fresh
		save(s, true)
		s.canSave = false -- don't let the leaving save write anything else
		player:Kick("Progress reset! Rejoin to start as a new player.")
	end)
end
Players.PlayerAdded:Connect(hookOwnerCommands)
for _, p in Players:GetPlayers() do
	hookOwnerCommands(p)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if s then
		sessions[player] = nil
		for other in s.friendSet or {} do
			local os2 = sessions[other]
			if os2 and os2.friendSet and os2.friendSet[player] then
				os2.friendSet[player] = nil
				os2.friendCount = math.max(0, (os2.friendCount or 1) - 1)
			end
		end
		save(s, true)
	end
end)

game:BindToClose(function()
	local threads = 0
	for _, s in sessions do
		threads += 1
		task.spawn(function()
			save(s, true)
			threads -= 1
		end)
	end
	local t = os.clock()
	while threads > 0 and os.clock() - t < 25 do
		task.wait(0.2)
	end
end)

GetInit.OnServerInvoke = function(player)
	local t = os.clock()
	while not sessions[player] and os.clock() - t < 30 do
		task.wait(0.1)
	end
	local s = sessions[player]
	if not s then
		return nil
	end
	s.dirty = false
	task.delay(1.5, function()
		if sessions[player] == s and not s.welcomed then
			s.welcomed = true
			grantOffline(s)
			s.dirty = true
		end
	end)
	return { state = buildState(s) }
end

-- state push, chests, coins-per-minute tracking and autosave
task.spawn(function()
	local lastSave = os.clock()
	local lastCpm = os.clock()
	while true do
		task.wait(0.2)
		local now = os.clock()
		for _, s in sessions do
			s.data.playtime = (s.data.playtime or 0) + 0.2
			if s.data.quests and s.data.quests.day ~= today() then
				ensureQuests(s.data, s.player.UserId)
				s.dirty = true
			end
			if s.dirty then
				push(s)
			end
			if s.chest and now > s.chest.expires then
				s.chest = nil
			end
			if not s.chest and now >= s.nextChest then
				s.chestCount += 1
				local peg = Mine.chestPeg(s.data.seed, s.chestCount)
				s.chest = { n = s.chestCount, peg = peg, expires = now + 14 }
				ChestEvent:FireClient(s.player, s.chestCount, peg, 14)
				scheduleChest(s, now)
			end
			if now >= s.nextStar then
				spawnStar(s, now)
			end
			-- UPDATE 1 FROSTFALL snow showers (their own timer)
			if frostOn() and now >= (s.nextSnow or 0) and not (s.event and now < s.event.expires) then
				if s.nextSnow then
					s.starCount += 1
					local ff = Config.Frostfall
					s.event = { n = s.starCount, id = "snow", expires = now + ff.life + 1, clicks = 0, last = 0 }
					WorldEvent:FireClient(s.player, "snow", s.starCount, ff.life)
					s.nextWorldEvent = math.max(s.nextWorldEvent, now + 15)
				end
				s.nextSnow = now + rng:NextNumber(Config.Frostfall.every[1], Config.Frostfall.every[2])
			end
			local w = Config.zoneTheme(s.data.zone)
			if w and now >= s.nextWorldEvent and not (s.event and now < s.event.expires) then
				s.starCount += 1
				local ev = Config.WorldById[w] and Config.WorldById[w].event
				if ev and ev.kind == "entity" then
					s.event = { n = s.starCount, id = "entity", expires = now + 8, clicks = 0, last = 0 }
					WorldEvent:FireClient(s.player, "entity", s.starCount, 7, w)
					s.nextWorldEvent = now + rng:NextNumber(35, 55)
				elseif ev and ev.kind == "rain" then
					s.event = { n = s.starCount, id = "rain", expires = now + 11, clicks = 0, last = 0 }
					WorldEvent:FireClient(s.player, "rain", s.starCount, 10, w)
					s.nextWorldEvent = now + rng:NextNumber(30, 45)
				else
					s.nextWorldEvent = now + 60
				end
			end
		end
		if now - lastCpm >= 30 then
			local minutes = (now - lastCpm) / 60
			lastCpm = now
			for _, s in sessions do
				bpAdd(s, "halfMinute")
				local rate = s.earned / minutes
				s.earned = 0
				s.hitsPerMin = s.hitsPerMin * 0.5 + (s.hitCount / minutes) * 0.5
				s.hitCount = 0
				s.data.cpm = math.max(0, (s.data.cpm or 0) * 0.7 + rate * 0.3)
			end
		end
		if now - lastSave > 60 then
			lastSave = now
			for _, s in sessions do
				task.spawn(save, s)
			end
		end
	end
end)

---------------------------------------------------------------- purchases
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local s = sessions[player]
	local k = passKeyById[passId]
	if purchased and s and k then
		s.passes[k] = true
		applyPassAttributes(s)
		refreshSkins(s, true)
		autoBest(s)
		push(s)
		NotifyEvent:FireClient(player, "THANK YOU!")
	end
end)

local function skipGolem(s)
	local d = s.data
	if not golemAlive(d) then
		return false
	end
	d.golemHp = 0.0001
	local p = s.powerups.power
	s.powerups.power = nil
	damageGolem(s, math.huge)
	s.powerups.power = p
	return true
end

-- v0.16.3: a purchase must never give nothing. These scale with progress.
local function gemPack(s, base)
	local d = s.data
	local n = math.floor(base * (1 + (Config.zoneDepth(d.bestZone) - 1) / 2) * 3 ^ math.min(30, d.ascensions or 0))
	d.gems += n
	return n
end

-- start (or finish) the fight that's in front of you and win it: next zone, or the final boss
local function winNextFight(s)
	if skipGolem(s) then
		return
	end
	local d = s.data
	local nxt = Config.gate(d.zone, d.finalKills)
	d.digging = true
	d.golemHp = nxt.golemHp
	skipGolem(s)
end

-- NOTE: some of these are off sale (retired in Config). Keep the handlers: a late receipt must still pay out.
local productHandlers = {
	cosmiccrate = function(s)
		openCrateFor(s, "cosmic", 1, true)
	end,
	cosmiccrate5 = function(s)
		openCrateFor(s, "cosmic", 5, true)
	end,
	keys5 = function(s)
		s.data.keys = (s.data.keys or 0) + 5
	end,
	vault = function(s)
		openCrateFor(s, "vault", 1, true)
	end,
	minerpass = function(s)
		local bp = bpState(s.data)
		if bp.premium then
			-- already premium: 5 free tiers instead (gems if the pass is maxed)
			local maxPts = Config.Pass.tiers * Config.Pass.perTier
			if (bp.pts or 0) >= maxPts then
				NotifyEvent:FireClient(s.player, "+" .. Format.num(gemPack(s, 500)) .. " GEMS")
			else
				bp.pts = math.min(maxPts, (bp.pts or 0) + 5 * Config.Pass.perTier)
				NotifyEvent:FireClient(s.player, "+5 PASS TIERS!")
			end
			return
		end
		bp.premium = true
	end,
	bpskip = function(s)
		local bp = bpState(s.data)
		local maxPts = Config.Pass.tiers * Config.Pass.perTier
		if (bp.pts or 0) >= maxPts then
			NotifyEvent:FireClient(s.player, "PASS MAXED: +" .. Format.num(gemPack(s, 40)) .. " GEMS")
			return
		end
		bp.pts = math.min(maxPts, (bp.pts or 0) + Config.Pass.perTier)
	end,
	spins3 = function(s)
		s.data.spins = (s.data.spins or 0) + 3
	end,
	spins10 = function(s)
		s.data.spins = (s.data.spins or 0) + 10
	end,
	starter = function(s)
		local d = s.data
		d.starterBought = true
		gemPack(s, Config.GemPacks.starter)
		s.megaUntil = math.max(os.clock(), s.megaUntil) + 1800
		openCrateFor(s, "cosmic", 3, true)
	end,
	coins = function(s)
		addCoins(s, incomeCoins(s, 10))
	end,
	coinsbig = function(s)
		addCoins(s, incomeCoins(s, 60))
	end,
	gems = function(s)
		gemPack(s, Config.GemPacks.gems)
	end,
	gemsbig = function(s)
		gemPack(s, Config.GemPacks.gemsbig)
	end,
	-- beat the boss in front of you (free dig if you weren't digging; the final boss at the bottom)
	skipgolem = function(s)
		winNextFight(s)
	end,
	-- same, plus a head start (coins) in the new zone
	skipzone = function(s)
		winNextFight(s)
		addCoins(s, incomeCoins(s, 10))
	end,
	fever = function(s)
		local dur = Stats.feverDuration(s.data)
		s.feverUntil = math.max(os.clock(), s.feverUntil) + dur
		s.feverHits = 0
		RewardsEvent:FireClient(s.player, { { "fever", dur } })
	end,
	star = function(s)
		-- a bought star stays up much longer so it can't be missed
		spawnStar(s, os.clock(), 40)
	end,
	cooldowns = function(s)
		local now = os.clock()
		local any = false
		for _, t in s.cooldowns do
			if t > now then
				any = true
			end
		end
		s.cooldowns = {}
		if not any then
			-- nothing was recharging: a fever instead, so the purchase always does something
			local dur = Stats.feverDuration(s.data)
			s.feverUntil = math.max(now, s.feverUntil) + dur
			s.feverHits = 0
			RewardsEvent:FireClient(s.player, { { "fever", dur } })
		end
	end,
	megarush = function(s)
		local now = os.clock()
		partyUntil = math.max(now, partyUntil) + Config.PartySeconds
		partyBy = s.player.DisplayName
		s.partyOwn = math.max(now, s.partyOwn or 0) + Config.PartySeconds
		for _, other in sessions do
			other.dirty = true
			PartyEvent:FireClient(other.player, partyBy, math.floor(Config.PartySeconds / 60))
		end
	end,
}
-- v0.12 permanent upgrades: one level per purchase, capped
for _, pu in Config.PermUpgrades do
	productHandlers[pu.product] = function(s)
		if (s.data.perm[pu.id] or 0) >= pu.max then
			-- already owned (bought twice somehow): a big gem pack instead
			NotifyEvent:FireClient(s.player, "ALREADY OWNED: +" .. Format.num(gemPack(s, 250)) .. " GEMS")
			return
		end
		s.data.perm[pu.id] = (s.data.perm[pu.id] or 0) + 1
	end
end
local productKeyById = {}
for _, p in Config.Products do
	if p.id ~= 0 then
		productKeyById[p.id] = p.key
	end
end

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local s = player and sessions[player]
	if not s then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- data didn't load (or is owned by another server): don't grant into a save we can't keep.
	-- Roblox retries the receipt the next time the player joins.
	if not s.canSave and not IS_STUDIO then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = s.data.receipts
	if table.find(receipts, info.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local k = productKeyById[info.ProductId]
	local handler = k and productHandlers[k]
	if not handler then
		warn("[PickaxeDrop] Unknown product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local okGrant, err = pcall(handler, s)
	if not okGrant then
		warn("[PickaxeDrop] Product handler failed " .. tostring(k) .. ": " .. tostring(err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(receipts, info.PurchaseId)
	while #receipts > 50 do
		table.remove(receipts, 1)
	end
	push(s)
	NotifyEvent:FireClient(player, "THANK YOU!")
	-- only confirm the purchase once it is saved. If the save fails we say "not yet": the item and
	-- the receipt id stay in this session, so a retry here can't grant twice, and a crash can't
	-- lose a paid item (Roblox retries on the next join).
	if not IS_STUDIO and not save(s) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

---------------------------------------------------------------- relic crates (v0.9)
local RARE_ANNOUNCE = 5 -- mythic and up gets shouted to the whole server

-- opens `count` crates of kind `crateId` (already paid for).
-- duplicates add stars; a duplicate of a maxed relic turns into gems.
openCrateFor = function(s, crateId, count)
	local d = s.data
	local crate = Stats.crateById(crateId)
	if not crate then
		return false, "UNKNOWN CRATE"
	end
	local luck = Stats.crateLuck(crate, d, s.passes)
	if (s.luckUntil or 0) > os.clock() then
		luck *= 2 -- SPIN WHEEL lucky boost
	end
	local results = {}
	local cap = Config.RelicMaxStars + 1
	for _ = 1, count do
		local id, rarity = Stats.rollRelic(luck, rng:NextNumber(), rng:NextNumber(), crate.world or crate.event, crate.minRarity)
		local rel = Stats.relicById[id]
		local before = d.relics[id] or 0
		local res = { id = id, rarity = rarity }
		if before >= cap then
			local amount, cur = Stats.crateRefund(crate, rarity, d)
			if cur == "coins" then
				addCoins(s, amount)
				res.refund = amount
				res.refundCur = "coins"
			else
				res.refund = addGems(s, amount)
			end
			res.count = before
		else
			d.relics[id] = before + 1
			res.count = before + 1
		end
		-- SHINY roll (v0.11)
		if rng:NextNumber() < Config.ShinyChance and not d.shiny[id] then
			d.shiny[id] = true
			res.shiny = true
		end
		d.stats.crates = (d.stats.crates or 0) + 1
		bpAdd(s, "crate")
		table.insert(results, res)
		-- auto-equip: free pickaxe slot, or the first nugget skin
		if rel.kind == "nugget" then
			if not d.nuggetSkin then
				d.nuggetSkin = id
			end
		elseif #d.relicEquip < Stats.relicSlots(d, s.passes) and not table.find(d.relicEquip, id) then
			table.insert(d.relicEquip, id)
		end
		if rarity >= RARE_ANNOUNCE or (res.shiny and rarity >= 4) then
			for _, other in sessions do
				NotifyEvent:FireClient(other.player, s.player.DisplayName .. " FOUND " .. (res.shiny and "SHINY " or "") .. Config.Rarities[rarity].name .. " " .. rel.name .. "!")
			end
		end
	end
	CrateEvent:FireClient(s.player, crateId, results)
	-- v0.16: this crate's exclusive pet (one roll per crate opened)
	local cp = Config.CratePet[crateId]
	if cp then
		local chance = Stats.cratePetChance(cp, d, s.passes)
		for _ = 1, count do
			if rng:NextNumber() < chance then
				local hadFree = #d.petEquip < Stats.petSlots(d)
				local shiny = rng:NextNumber() < Config.PetShinyChance
				local e = addPet(d, cp.id, 1, shiny)
				if hadFree then
					equipBestPets(d)
				end
				PetGiftEvent:FireClient(s.player, crateId, { { u = e.u, id = cp.id, rarity = cp.rarity, shiny = shiny } })
				for _, other in sessions do
					NotifyEvent:FireClient(other.player, s.player.DisplayName .. " FOUND THE EXCLUSIVE " .. cp.name .. "!")
				end
				break
			end
		end
	end
	autoBest(s)
	s.dirty = true
	return true, results
end

OpenCrate.OnServerInvoke = function(player, crateId, count)
	local s = sessions[player]
	if not s or type(crateId) ~= "string" then
		return false, "Not ready"
	end
	local now = os.clock()
	if now - (s.lastCrate or -1e9) < 0.6 then
		return false, "SLOW DOWN"
	end
	local d = s.data
	local crate = Stats.crateById(crateId)
	if not crate or crate.currency == "robux" then
		return false, "BUY IT IN THE STORE"
	end
	local okOpen, why = Stats.crateOpen(crate, d)
	if not okOpen then
		return false, why
	end
	local want = table.find(Config.CrateCounts, count) and count or 1
	-- AUTO OPEN pass (and the old BONUS CRATE pass): +1 free item when opening 3 or more
	local bonus = ((s.passes.autoopen or s.passes.tripleopen) and want >= 3) and 1 or 0
	if crate.id == "gem" and (d.keys or 0) > 0 then
		local n = math.min(want, d.keys)
		d.keys -= n
		s.lastCrate = now
		return openCrateFor(s, crateId, n + ((n >= 3) and bonus or 0))
	end
	local cost, cur = Stats.crateCost(crate, d)
	local field = cur
	local have = d[field] or 0
	local n = math.min(want, math.floor(have / cost))
	if n < 1 then
		return false, "MISSING " .. Format.num(cost - have) .. " " .. string.upper(cur)
	end
	d[field] -= cost * n
	s.lastCrate = now
	return openCrateFor(s, crateId, n + ((n >= 3) and bonus or 0))
end

---------------------------------------------------------------- v0.15 pets
addPet = function(d, id, tier, shiny)
	d.petUid = (d.petUid or 0) + 1
	local e = { u = d.petUid, id = id, t = tier or 1, sh = shiny or nil }
	table.insert(d.pets, e)
	return e
end

local function removePet(d, uid)
	for i, e in d.pets do
		if e.u == uid then
			table.remove(d.pets, i)
			local k = table.find(d.petEquip, uid)
			if k then
				table.remove(d.petEquip, k)
			end
			return e
		end
	end
	return nil
end

-- fill empty pet slots with the strongest pets
equipBestPets = function(d)
	local list = table.clone(d.pets)
	table.sort(list, function(a, b)
		return Stats.petPower(a) > Stats.petPower(b)
	end)
	d.petEquip = {}
	for i = 1, math.min(#list, Stats.petSlots(d)) do
		table.insert(d.petEquip, list[i].u)
	end
end

-- strongest gear in every slot + the strongest nugget skin
local function equipBestRelics(s)
	local d = s.data
	local gear, bestNug, bestNugV = {}, nil, -1
	for id, c in d.relics do
		local r = Stats.relicById[id]
		if r and c > 0 then
			local v = Stats.relicBonus(id, c, (d.shiny or {})[id])
			if r.kind == "nugget" then
				if v > bestNugV then
					bestNug, bestNugV = id, v
				end
			else
				table.insert(gear, { id = id, v = v })
			end
		end
	end
	table.sort(gear, function(a, b)
		if a.v ~= b.v then
			return a.v > b.v
		end
		return a.id < b.id
	end)
	d.relicEquip = {}
	for i = 1, math.min(#gear, Stats.relicSlots(d, s.passes)) do
		table.insert(d.relicEquip, gear[i].id)
	end
	if bestNug then
		d.nuggetSkin = bestNug
	end
end

-- AUTO BEST (on unless the player turned it off): re-equip after anything new
autoBest = function(s, force)
	if force or s.data.autoBest ~= false then
		equipBestPets(s.data)
		equipBestRelics(s)
		s.dirty = true
	end
end

HatchEgg.OnServerInvoke = function(player, eggId, count)
	local s = sessions[player]
	if not s or type(eggId) ~= "string" then
		return false, "Not ready"
	end
	local egg = Config.EggById[eggId]
	if not egg then
		return false, "Not ready"
	end
	local now = os.clock()
	if now - (s.lastHatch or -1e9) < 0.5 then
		return false, "SLOW DOWN"
	end
	local d = s.data
	local okOpen, why = Stats.eggOpen(egg, d)
	if not okOpen then
		return false, why
	end
	local want = table.find(Config.EggCounts, count) and count or 1
	local room = Config.PetBag - #d.pets
	if room <= 0 then
		return false, "PET BAG FULL!"
	end
	local cost, cur = Stats.eggCost(egg, d)
	local field = cur
	local n = math.min(want, room, math.floor((d[field] or 0) / cost))
	if n < 1 then
		return false, "MISSING " .. Format.num(cost - (d[field] or 0)) .. " " .. string.upper(cur)
	end
	d[field] -= cost * n
	s.lastHatch = now
	return true, rollHatch(s, egg, n)
end

-- hatch n eggs (already paid for / free reward)
rollHatch = function(s, egg, n)
	local d = s.data
	local player = s.player
	local luck = Stats.eggLuck(egg, d, s.passes)
	local results = {}
	local hadFree = #d.petEquip < Stats.petSlots(d)
	for _ = 1, n do
		local id, rar = Stats.rollPet(luck, rng:NextNumber(), rng:NextNumber(), egg)
		local shiny = rng:NextNumber() < Config.PetShinyChance
		local e = addPet(d, id, 1, shiny)
		d.stats.hatched = (d.stats.hatched or 0) + 1
		table.insert(results, { u = e.u, id = id, rarity = rar, shiny = shiny })
		if rar >= 5 then
			local p = Config.PetById[id]
			for _, other in Players:GetPlayers() do
				if other ~= player then
					NotifyEvent:FireClient(other, player.DisplayName .. " HATCHED " .. p.name .. "!")
				end
			end
		end
	end
	if hadFree then
		equipBestPets(d)
	end
	autoBest(s)
	s.dirty = true
	return results
end

PetAction.OnServerInvoke = function(player, action, arg)
	local s = sessions[player]
	if not s or type(action) ~= "string" then
		return false, "Not ready"
	end
	local d = s.data
	if action == "best" then
		autoBest(s, true)
	elseif action == "autobest" then
		d.autoBest = arg == true
		autoBest(s)
		s.dirty = true
		return true, d.autoBest
	elseif action == "equip" then
		d.autoBest = false -- picking by hand turns AUTO BEST off
		local e = type(arg) == "number" and Stats.petByUid(d, arg)
		if not e then
			return false, "Not ready"
		end
		local i = table.find(d.petEquip, arg)
		if i then
			table.remove(d.petEquip, i)
		else
			if #d.petEquip >= Stats.petSlots(d) then
				return false, "SLOTS FULL!"
			end
			table.insert(d.petEquip, arg)
		end
	elseif action == "delete" then
		if type(arg) ~= "number" or not removePet(d, arg) then
			return false, "Not ready"
		end
	elseif action == "fuse" then
		-- fuse 5 copies of this pet (same tier) into the next tier; keeps shiny if any was shiny
		local e = type(arg) == "number" and Stats.petByUid(d, arg)
		if not e or (e.t or 1) >= #Config.PetTierMult then
			return false, "MAXED"
		end
		local same = {}
		for _, o in d.pets do
			if o.id == e.id and (o.t or 1) == (e.t or 1) then
				table.insert(same, o)
			end
		end
		if #same < Config.PetFuse then
			return false, "NEED " .. Config.PetFuse
		end
		local shiny, wasEquipped = false, false
		for i = 1, Config.PetFuse do
			shiny = shiny or same[i].sh == true
			wasEquipped = wasEquipped or table.find(d.petEquip, same[i].u) ~= nil
			removePet(d, same[i].u)
		end
		local ne = addPet(d, e.id, (e.t or 1) + 1, shiny)
		if wasEquipped then
			table.insert(d.petEquip, ne.u)
		end
		autoBest(s)
		s.dirty = true
		return true, { u = ne.u, id = ne.id, t = ne.t, shiny = shiny }
	elseif action == "trash" then
		-- delete every unequipped pet of rarity <= arg (normal tier, not shiny)
		local r = type(arg) == "number" and math.floor(arg) or 0
		local keep = {}
		for _, o in d.pets do
			local p = Config.PetById[o.id]
			if table.find(d.petEquip, o.u) or (o.t or 1) > 1 or o.sh or not p or p.exclusive or p.rarity > r then
				table.insert(keep, o)
			end
		end
		d.pets = keep
	else
		return false, "Not ready"
	end
	s.dirty = true
	return true
end

EquipRelic.OnServerInvoke = function(player, id)
	local s = sessions[player]
	if not s or type(id) ~= "string" or not Stats.relicById[id] then
		return false, "Not ready"
	end
	local d = s.data
	if (d.relics[id] or 0) <= 0 then
		return false, "YOU DON'T OWN THAT"
	end
	d.autoBest = false -- picking by hand turns AUTO BEST off
	if Stats.relicById[id].kind == "nugget" then
		d.nuggetSkin = (d.nuggetSkin ~= id) and id or nil
		s.dirty = true
		return true
	end
	local i = table.find(d.relicEquip, id)
	if i then
		table.remove(d.relicEquip, i)
	else
		if #d.relicEquip >= Stats.relicSlots(d, s.passes) then
			return false, "SLOTS FULL!"
		end
		table.insert(d.relicEquip, id)
	end
	s.dirty = true
	return true
end

ClaimQuest.OnServerInvoke = function(player, i)
	local s = sessions[player]
	if not s or type(i) ~= "number" then
		return false, "Not ready"
	end
	local d = s.data
	local q = ensureQuests(d, player.UserId)
	local it = q.list[i]
	if not it then
		return false, "UNKNOWN QUEST"
	end
	if it.claimed then
		return false, "ALREADY CLAIMED"
	end
	if questStat(d, it.stat) - it.base < it.n then
		return false, "NOT DONE YET"
	end
	it.claimed = true
	local gems = addGems(s, Config.QuestReward.gems * (1 + math.floor(Config.zoneDepth(d.bestZone) / 3)))
	d.keys = (d.keys or 0) + Config.QuestReward.keys
	local msg = "+" .. Format.num(gems) .. " GEMS  +1 GEM CRATE"
	local all = true
	for _, o in q.list do
		all = all and o.claimed
	end
	if all and not q.bonus then
		q.bonus = true
		d.keys += Config.QuestReward.bonusKeys
		d.spins = (d.spins or 0) + Config.QuestReward.bonusSpins
		msg ..= "  ALL DONE: +" .. Config.QuestReward.bonusKeys .. " CRATES +" .. Config.QuestReward.bonusSpins .. " WHEEL SPINS!"
	end
	s.dirty = true
	bpAdd(s, "quest")
	return true, msg
end

local SETTING_RANGE = { music = true, sfx = true }
SaveSettings.OnServerEvent:Connect(function(player, t)
	local s = sessions[player]
	if not s or type(t) ~= "table" then
		return
	end
	for k, def in Config.DefaultSettings do
		local v = t[k]
		if type(v) == type(def) and v == v then -- (v ~= v: not a number)
			if SETTING_RANGE[k] then
				v = math.clamp(v, 0, 1)
			end
			s.data.settings[k] = v
		end
	end
end)

---------------------------------------------------------------- leaderboards (v0.9)
local boards = {}
for _, b in Config.Leaderboards do
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(b.store)
	end)
	boards[b.id] = { def = b, store = ok and store or nil, top = {} }
end

local function boardValue(id, d)
	if id == "coins" then
		return math.floor(math.log10(1 + (d.lifeCoins or 0)) * 1e6)
	elseif id == "asc" then
		return (d.ascensions or 0) * 1000 + math.min(999, d.rebirths or 0)
	elseif id == "relics" then
		return Stats.relicScore(d)
	elseif id == "time" then
		return math.floor((d.playtime or 0) / 60)
	end
	return 0
end

local nameCache = {}
local function nameFor(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = ok and n or ("#" .. userId)
	return nameCache[userId]
end

local function writeBoards(s)
	if not s.canSave or IS_STUDIO then
		return
	end
	for id, b in boards do
		if b.store then
			local v = boardValue(id, s.data)
			if v > 0 then
				pcall(function()
					b.store:SetAsync(tostring(s.player.UserId), v)
				end)
			end
		end
	end
end

local function readBoards()
	for _, b in boards do
		if b.store then
			local ok, pages = pcall(function()
				return b.store:GetSortedAsync(false, 25)
			end)
			if ok and pages then
				local top = {}
				for rank, e in pages:GetCurrentPage() do
					local uid = tonumber(e.key) or 0
					table.insert(top, { rank = rank, userId = uid, name = nameFor(uid), value = e.value })
				end
				b.top = top
			end
		end
	end
end

task.spawn(function()
	task.wait(10)
	while true do
		for _, s in sessions do
			writeBoards(s)
			task.wait(1)
		end
		readBoards()
		task.wait(120)
	end
end)

GetBoards.OnServerInvoke = function(player)
	local out = {}
	local s = sessions[player]
	for _, def in Config.Leaderboards do
		local b = boards[def.id]
		out[def.id] = { top = b.top, mine = s and boardValue(def.id, s.data) or 0 }
	end
	return out
end

---------------------------------------------------------------- worlds + playtime gifts (v0.10)
ClaimGift.OnServerInvoke = function(player, i)
	local s = sessions[player]
	local g = type(i) == "number" and Config.PlaytimeGifts[i]
	if not s or not g then
		return false, "Not ready"
	end
	if s.gifts[i] then
		return false, "ALREADY CLAIMED"
	end
	if os.clock() - s.joinTime < g.minutes * 60 then
		return false, "NOT YET"
	end
	s.gifts[i] = true
	local d = s.data
	local msg
	if g.kind == "gems" then
		msg = "+" .. Format.num(addGems(s, g.amount * (1 + math.floor(Config.zoneDepth(d.bestZone) / 3)))) .. " GEMS"
	elseif g.kind == "crate" then
		d.keys = (d.keys or 0) + g.amount
		msg = "+" .. g.amount .. " GEM CRATE" .. (g.amount > 1 and "S" or "")
	elseif g.kind == "boost" then
		s.megaUntil = math.max(os.clock(), s.megaUntil) + g.amount
		msg = "2X COINS FOR " .. math.floor(g.amount / 60) .. " MIN!"
	elseif g.kind == "golden" then
		openCrateFor(s, "golden", 1)
		msg = "GOLDEN CRATE OPENED!"
	end
	s.dirty = true
	return true, msg
end

---------------------------------------------------------------- lucky wheel (v0.11)
local function freeSpins(d)
	local sp = Config.Spin
	return math.clamp(math.floor((os.time() - (d.spinMark or 0)) / sp.every), 0, sp.maxFree)
end

-- one wheel prize; vaultDelay staggers several jackpots in a multi-spin
local function spinOnce(s, vaultDelay)
	local d = s.data
	local player = s.player
	local now = os.clock()
	local sp = Config.Spin
	local total = 0
	for _, p in sp.prizes do
		total += p.weight
	end
	local x = rng:NextNumber() * total
	local idx = #sp.prizes
	for i, p in sp.prizes do
		x -= p.weight
		if x <= 0 then
			idx = i
			break
		end
	end
	local p = sp.prizes[idx]
	local msg
	if p.kind == "gems" then
		msg = "+" .. Format.num(addGems(s, p.amount * (1 + math.floor(Config.zoneDepth(d.bestZone) / 3)))) .. " GEMS"
	elseif p.kind == "coins" then
		local c = incomeCoins(s, p.minutes)
		addCoins(s, c)
		msg = "+" .. Format.num(c) .. " COINS"
	elseif p.kind == "keys" then
		d.keys = (d.keys or 0) + p.amount
		msg = "+" .. p.amount .. " GEM CRATE" .. (p.amount > 1 and "S" or "")
	elseif p.kind == "boost" then
		s.megaUntil = math.max(now, s.megaUntil) + p.amount
		msg = "2X COINS FOR " .. math.floor(p.amount / 60) .. " MIN!"
	elseif p.kind == "luck" then
		s.luckUntil = math.max(now, s.luckUntil or 0) + p.amount
		msg = "2X CRATE LUCK FOR " .. math.floor(p.amount / 60) .. " MIN!"
	elseif p.kind == "vault" then
		msg = "MEGA FIND! A FREE MYTHIC CHEST!"
		task.delay(vaultDelay, function()
			if sessions[player] == s then
				openCrateFor(s, "vault", 1)
			end
		end)
	end
	return { index = idx, text = msg }
end

-- spin 1 / 2 / 3 / 5 at once (uses paid spins first, then free ones)
SpinFn.OnServerInvoke = function(player, count)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local now = os.clock()
	if now - (s.lastSpin or -1e9) < 1 then
		return false, "SLOW DOWN"
	end
	local d = s.data
	local sp = Config.Spin
	local want = table.find(Config.SpinCounts, count) and count or 1
	local results = {}
	local vaults = 0
	for _ = 1, want do
		if (d.spins or 0) > 0 then
			d.spins -= 1
		elseif freeSpins(d) > 0 then
			d.spinMark = math.max(d.spinMark or 0, os.time() - sp.maxFree * sp.every) + sp.every
		else
			break
		end
		local r = spinOnce(s, 4.5 + vaults * 6)
		if sp.prizes[r.index].kind == "vault" then
			vaults += 1
		end
		table.insert(results, r)
	end
	if #results == 0 then
		return false, "NO SPINS LEFT"
	end
	s.lastSpin = now
	-- the wheel lands on the best prize; the list shows them all
	local best = results[1]
	for _, r in results do
		if r.index > best.index then
			best = r
		end
	end
	s.dirty = true
	push(s)
	return true, { index = best.index, text = best.text, all = results }
end

---------------------------------------------------------------- UPDATE 1: group reward + what's new
-- UPDATE 2: HOLIDAY GIFT CALENDAR. Present i opens on firstDay + i - 1 and can be
-- opened (once) until closeDay. Free, no purchase involved.
ClaimCalendarFn.OnServerInvoke = function(player, index)
	local s = sessions[player]
	if not s or type(index) ~= "number" or index ~= index then
		return false, "Not ready"
	end
	local gc = Config.GiftCalendar
	index = math.floor(index)
	local gift = gc.gifts[index]
	if not gift then
		return false, "Not ready"
	end
	local day = today()
	if not Config.calendarOpen(day) then
		return false, day < gc.firstDay and "THE CALENDAR OPENS 18 DEC!" or "THE CALENDAR IS CLOSED"
	end
	if index > Config.calendarUnlocked(day) then
		return false, "OPENS ON " .. gc.months[index] .. "!"
	end
	local d = s.data
	local bit = 2 ^ (index - 1)
	if math.floor((d.giftCal or 0) / bit) % 2 == 1 then
		return false, "ALREADY OPENED"
	end
	local now = os.clock()
	if now - (s.lastCal or -1e9) < 0.5 then
		return false, "SLOW DOWN"
	end
	s.lastCal = now
	d.giftCal = (d.giftCal or 0) + bit
	local msg = grantReward(s, gift)
	s.dirty = true
	return true, msg, d.giftCal
end

ClaimGroupFn.OnServerInvoke = function(player, what)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	if what == "seen" then
		d.seenUpdate = Config.Version
		s.dirty = true
		return true
	end
	if what ~= "claim" and what ~= "check" then
		return false, "BAD REQUEST"
	end
	if Config.GroupId == 0 then
		return false, "COMING SOON"
	end
	if what == "check" or d.groupClaimed then
		local ok, inGroup = checkInGroup(player)
		if ok and inGroup ~= (s.inGroup == true) then
			s.inGroup = inGroup
			s.dirty = true
			push(s)
		end
		if what == "check" then
			return true, inGroup
		end
		return false, inGroup and "ALREADY CLAIMED" or "REJOIN THE GROUP FOR +10% COINS"
	end
	local ok, inGroup = checkInGroup(player)
	if not ok then
		return false, "TRY AGAIN IN A MOMENT"
	end
	if not inGroup then
		return false, "JOIN THE GROUP FIRST!"
	end
	if not s.inGroup then
		s.inGroup = true -- the +10% coins starts right away
		s.dirty = true
	end
	d.groupClaimed = true
	local g = addGems(s, Config.GroupReward.gems * (1 + math.floor(Config.zoneDepth(d.bestZone) / 3)))
	d.keys = (d.keys or 0) + Config.GroupReward.keys
	s.dirty = true
	push(s)
	return true, "THANKS FOR JOINING! +" .. Format.num(g) .. " GEMS +" .. Config.GroupReward.keys .. " GEM CRATES"
end

---------------------------------------------------------------- MINER PASS claims (v0.11)
ClaimPassFn.OnServerInvoke = function(player, tier, premium)
	local s = sessions[player]
	if not s or type(tier) ~= "number" or tier ~= math.floor(tier) or tier < 1 or tier > Config.Pass.tiers then
		return false, "Not ready"
	end
	local d = s.data
	local bp = bpState(d)
	if math.floor((bp.pts or 0) / Config.Pass.perTier) < tier then
		return false, "REACH TIER " .. tier .. " FIRST"
	end
	local track = premium and bp.prem or bp.free
	if premium and not bp.premium then
		return false, "NEEDS MINER PASS PREMIUM"
	end
	if track[tostring(tier)] then
		return false, "ALREADY CLAIMED"
	end
	track[tostring(tier)] = true
	local msg = grantReward(s, Config.passReward(tier, premium == true))
	s.dirty = true
	push(s)
	return true, msg
end
