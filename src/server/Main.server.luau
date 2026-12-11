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
local ClickStar = func("ClickStar")
local EventClick = func("EventClick")
local StarEvent = event("Star")
Remotes.Parent = ReplicatedStorage

local spawnStar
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
	return (st.maxBalls + 6) * 60 * twin * echo
end

local function refill(s, now)
	local rate = hitRate(s)
	local dt = math.max(0, now - s.lastRefill)
	s.lastRefill = now
	s.budget = math.min(rate * 4 + s.burst, s.budget + rate * dt)
	s.burst = math.max(0, s.burst - rate * dt * 0.5)
end

local function tempCoinMult(s, now)
	local m = 1
	if (s.powerups.lucky or 0) > now then
		m *= 2
	end
	if s.rushUntil > now then
		m *= 2
	end
	if s.megaUntil > now then
		m *= 2
	end
	if s.feverUntil > now then
		m *= Config.Fever.mult
	end
	if (s.goldenUntil or 0) > now then
		m *= 3
	end
	return m
end

local function dailyReady(d)
	return (d.daily.claimed or 0) < today()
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
		golemMax = d.digging and Mine.zone(d.zone + 1).golemHp or 0,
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
	s.earned += n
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
				NotifyEvent:FireClient(player, string.upper(oreDef.name) .. " " .. string.rep("*", sa) .. "  +" .. gems .. " GEMS")
			end
		end
		local cm = Stats.cartMult(cart, d.carts[cart], st.cartPerk, st.cartStar)
		local coins = math.max(1, math.floor(p.value * cm * st.coinMult * tempCoinMult(s, now) * comboMult))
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
	local cm = Stats.cartMult(cart, d.carts[cart], st.cartPerk, st.cartStar)
	local coins = math.max(1, math.floor(total * cm * st.haulMult * st.coinMult * tempCoinMult(s, now)))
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
	if d.golemHp <= 0 then
		d.digging = false
		d.zone += 1
		d.stats.golems += 1
		if d.zone > d.bestZone then
			d.bestZone = d.zone
		end
		local gems = addGems(s, Config.golemGems(d.zone))
		addXp(s, 200 * d.zone * st.xpMult)
		s.burst += hitRate(s) * 2
		refreshSkins(s, true)
		updateLeaderstats(s)
		RewardsEvent:FireClient(player, { { "golem", d.zone, gems } })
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

spawnStar = function(s, now)
	local st = derive(s)
	s.starCount += 1
	s.star = { n = s.starCount, expires = now + Config.Stars.life + 1 }
	local gap = Config.Stars.minGap + rng:NextNumber() * (Config.Stars.maxGap - Config.Stars.minGap)
	s.nextStar = now + gap / st.starRate
	StarEvent:FireClient(s.player, s.starCount, Config.Stars.life)
end

-- coins worth `minutes` of the player's current income (never tiny)
local function incomeCoins(s, minutes)
	local nxt = Config.Zones[s.data.zone + 1]
	return math.floor(math.max(300, (s.data.cpm or 0) * minutes, nxt and nxt.digCost * 0.02 * minutes or 0))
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
	for _ = 1, limit do
		local lvl = d.upgrades[id] or 0
		if lvl >= u.max then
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
		return false, (lvl >= u.max) and "MAXED" or ("NEED " .. tostring(math.ceil(Stats.upgradeCost(id, lvl) - d.coins)) .. " MORE")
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
		return false, "NEED " .. tostring(math.ceil(cost - d.coins)) .. " MORE"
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
		return false, (lvl >= Config.Carts.max) and "MAXED" or ("NEED " .. tostring(math.ceil(Stats.cartCost(k, lvl) - d.coins)) .. " MORE")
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
	local nxt = Config.Zones[d.zone + 1]
	if not nxt then
		return false, "DEEPEST ZONE REACHED"
	end
	if d.digging then
		return false, "SMASH THE GOLEM FIRST"
	end
	if d.coins < nxt.digCost then
		return false, "NEED " .. tostring(math.ceil(nxt.digCost - d.coins)) .. " MORE"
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
		return false, "NOT ENOUGH GEMS"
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
		return false, "NOT ENOUGH GEMS"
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
				return false, "NOT ENOUGH GEMS"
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

ClaimGoal.OnServerInvoke = function(player, goalKey)
	local s = sessions[player]
	if not s or type(goalKey) ~= "string" then
		return false, "Not ready"
	end
	local d = s.data
	if d.claimed[goalKey] then
		return false, "ALREADY CLAIMED"
	end
	for _, g in Stats.goals do
		if g.key == goalKey then
			if Stats.statValue(d, g.stat) < g.goal then
				return false, "NOT DONE YET"
			end
			d.claimed[goalKey] = true
			local gems = addGems(s, g.reward)
			refreshSkins(s, true)
			push(s)
			return true, gems
		end
	end
	return false, "UNKNOWN GOAL"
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
		return false, "NO GOLEM TO PUNCH! DIG FIRST"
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
	if d.zone < Config.Rebirth.minZone then
		return false, "REACH ZONE " .. Config.Rebirth.minZone
	end
	local gems = addGems(s, Config.rebirthGems(d.zone, d.runCoins))
	d.rebirths += 1
	d.coins = Stats.headStartCoins(d.perks.headstart or 0)
	d.runCoins = 0
	for id in d.upgrades do
		d.upgrades[id] = 0
	end
	for k = 1, NCARTS do
		d.carts[k] = 0
	end
	d.pick = math.min(#Config.Pickaxes - 1, (d.constellations or {}).warpstart or 0)
	d.zone = 1
	d.digging = false
	d.golemHp = 0
	d.seed = rng:NextInteger(1, 2 ^ 31 - 1)
	s.pending = {}
	s.recent = {}
	s.combo = 0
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
	return false, "SLOTS FULL - UNEQUIP ONE FIRST"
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
	d.zone = 1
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
		return false, "NEED " .. (cost - d.stardust) .. " MORE STARDUST"
	end
	d.stardust -= cost
	d.constellations[id] = lvl + 1
	push(s)
	return true
end

---------------------------------------------------------------- join / leave
local function save(s)
	if s.canSave then
		s.data.lastOnline = os.time()
		DataService.save(s.player, s.data)
	end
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
	for k = 1, NCARTS do
		data.carts[k] = data.carts[k] or 0
	end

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
		megaUntil = 0,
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
	}
	sessions[player] = s

	for _, p in Config.GamePasses do
		if IS_STUDIO and Config.Studio.GrantAllPasses then
			s.passes[p.key] = true
		elseif p.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.id)
			end)
			if ok and owns then
				s.passes[p.key] = true
			end
		end
	end
	applyPassAttributes(s)
	refreshSkins(s, false)
	updateLeaderstats(s)
	s.dirty = true

	if not canSave then
		NotifyEvent:FireClient(player, IS_STUDIO and "STUDIO: SAVING OFF" or "DATA FAILED TO LOAD - NOT SAVING")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if s then
		sessions[player] = nil
		save(s)
	end
end)

game:BindToClose(function()
	local threads = 0
	for _, s in sessions do
		threads += 1
		task.spawn(function()
			save(s)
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
		end
		if now - lastCpm >= 30 then
			local minutes = (now - lastCpm) / 60
			lastCpm = now
			for _, s in sessions do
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

local productHandlers = {
	coins = function(s)
		addCoins(s, incomeCoins(s, 10))
	end,
	coinsbig = function(s)
		addCoins(s, incomeCoins(s, 60))
	end,
	gems = function(s)
		s.data.gems += 25
	end,
	gemsbig = function(s)
		s.data.gems += 200
	end,
	skipgolem = function(s)
		if not skipGolem(s) then
			-- no golem right now: dig for free, then smash it
			local nxt = Config.Zones[s.data.zone + 1]
			if nxt then
				s.data.digging = true
				s.data.golemHp = nxt.golemHp
				skipGolem(s)
			else
				addCoins(s, incomeCoins(s, 30))
			end
		end
	end,
	skipzone = function(s)
		local d = s.data
		local nxt = Config.Zones[d.zone + 1]
		if not nxt then
			addCoins(s, incomeCoins(s, 90))
			return
		end
		if not golemAlive(d) then
			d.digging = true
			d.golemHp = nxt.golemHp
		end
		skipGolem(s)
		-- a little head start in the new zone
		addCoins(s, incomeCoins(s, 5))
	end,
	fever = function(s)
		local dur = Stats.feverDuration(s.data)
		s.feverUntil = math.max(os.clock(), s.feverUntil) + dur
		s.feverHits = 0
		RewardsEvent:FireClient(s.player, { { "fever", dur } })
	end,
	star = function(s)
		spawnStar(s, os.clock())
	end,
	cooldowns = function(s)
		s.cooldowns = {}
	end,
	megarush = function(s)
		s.megaUntil = math.max(os.clock(), s.megaUntil) + 900
	end,
}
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
	local receipts = s.data.receipts
	if table.find(receipts, info.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local k = productKeyById[info.ProductId]
	local handler = k and productHandlers[k]
	if not handler then
		warn("[PlinkoMiner] Unknown product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	handler(s)
	table.insert(receipts, info.PurchaseId)
	while #receipts > 50 do
		table.remove(receipts, 1)
	end
	push(s)
	NotifyEvent:FireClient(player, "THANK YOU!")
	if s.canSave then
		task.spawn(save, s)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
