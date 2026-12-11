-- Plinko Mine server: owns coins, upgrades, depth, levels, skins, goals and purchases.
-- The client simulates the balls; the server checks every broken block.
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

local B = Config.Board
local IS_STUDIO = RunService:IsStudio()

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
local BreakEvent = event("Break")
local CollectEvent = event("Collect")
local LandEvent = event("Land")
local RewardsEvent = event("Rewards")
local StateEvent = event("State")
local ResyncEvent = event("Resync")
local NotifyEvent = event("Notify")
local LevelUpEvent = event("LevelUp")
local WelcomeEvent = event("Welcome")
local GetInit = func("GetInit")
local BuyUpgrade = func("BuyUpgrade")
local UseSkill = func("UseSkill")
local RebirthFn = func("Rebirth")
local BuyPerk = func("BuyPerk")
local UpgradeSkill = func("UpgradeSkill")
local SkinFn = func("Skin")
local ClaimGoal = func("ClaimGoal")
Remotes.Parent = ReplicatedStorage

---------------------------------------------------------------- sessions
local sessions = {}
local rng = Random.new()

local function derive(s)
	return Stats.derive(s.data, s.passes)
end

local function budgetRate(s)
	local st = derive(s)
	-- generous upper bound of damage per second: crit x3, blast, fire, power x2, drill, TNT
	return st.damage * 60 * (st.maxBalls + 12) * 14
end

local function refill(s, now)
	local rate = budgetRate(s)
	local dt = math.max(0, now - s.lastRefill)
	s.lastRefill = now
	s.budget = math.min(rate * 6 + s.burst, s.budget + rate * dt)
	s.burst = math.max(0, s.burst - rate * dt)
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
	return m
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
		depth = d.depth,
		bestDepth = d.bestDepth,
		rebirths = d.rebirths,
		seed = s.pegSeed,
		progress = d.progress,
		quota = Config.depthQuota(d.depth),
		bossDone = d.bossDone,
		upgrades = d.upgrades,
		perks = d.perks,
		passes = s.passes,
		powerups = pu,
		rush = math.max(0, s.rushUntil - now),
		mega = math.max(0, s.megaUntil - now),
		cooldowns = cds,
		totalMined = d.totalMined,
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
	ls.Depth.Value = s.data.depth
	ls.Level.Value = s.data.level
	ls.Rebirths.Value = s.data.rebirths
	s.player:SetAttribute("Rebirths", s.data.rebirths)
	s.player:SetAttribute("Level", s.data.level)
end

-- Grants every skin whose condition is met (not gem skins). Returns newly unlocked names.
local function refreshSkins(s, announce)
	local d = s.data
	for _, skin in Config.Skins do
		if not d.skins[skin.id] and skin.unlock.kind ~= "gems" and Stats.skinConditionMet(skin, d, s.passes) then
			d.skins[skin.id] = true
			s.dirty = true
			if announce then
				NotifyEvent:FireClient(s.player, "NEW SKIN: " .. skin.name)
			end
		end
	end
end

local function chestMult(s)
	return Stats.upgradeValue("treasure", s.data.upgrades.treasure)
end

-- Fresh board: every peg at spawn 0 for the current depth.
local function resetPegs(s)
	s.pegs = {}
	for i = 1, #Mine.pegs do
		s.pegs[i] = { k = 0, brokenAt = nil, d = s.data.depth }
	end
	s.pending = {}
	s.recent = {}
end

local function sendResync(s)
	ResyncEvent:FireClient(s.player, s.data.depth, s.pegSeed)
end

local function addDepthProgress(s, n)
	local d = s.data
	if Mine.bossActive(d.depth, d.bossDone) then
		return
	end
	d.progress += n
	while d.progress >= Config.depthQuota(d.depth) do
		d.progress -= Config.depthQuota(d.depth)
		d.depth += 1
		if d.depth > d.bestDepth then
			d.bestDepth = d.depth
			refreshSkins(s, true)
		end
		updateLeaderstats(s)
		if Mine.bossActive(d.depth, d.bossDone) then
			d.progress = 0
			break
		end
	end
	s.dirty = true
end

local function addGems(s, amount)
	local n = math.max(1, math.floor(amount * Stats.gemMult(s.data, s.passes) + 0.5))
	s.data.gems += n
	return n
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

local function chunkKey(i, k)
	return i * 100000 + k
end

-- coin multiplier common to every payout
local function payoutMult(s, st, now)
	return st.coinMult * tempCoinMult(s, now)
end

local function rollLuck(s, st)
	local roll = rng:NextNumber()
	if roll < st.x5Chance then
		s.data.stats.lucky += 1
		return 5
	elseif roll < st.x5Chance + st.x2Chance then
		s.data.stats.lucky += 1
		return 2
	end
	return 1
end

local function cartMult(st, cart)
	local base = Config.CartMults[cart]
	if not base then
		return nil
	end
	return base * st.cartScale
end

-- Client broke ores: list of { pegIndex, spawnNumber }. Peg 0 = the boss.
BreakEvent.OnServerEvent:Connect(function(player, list)
	local s = sessions[player]
	if not s or type(list) ~= "table" then
		return
	end
	local now = os.clock()
	refill(s, now)
	local d = s.data
	local st = derive(s)
	local cm = st.chestMult
	local results = {}
	local xp = 0
	local broken = 0
	local count = 0
	for _, item in list do
		count += 1
		if count > 80 then
			break
		end
		if type(item) ~= "table" then
			continue
		end
		local i, k = item[1], item[2]
		if type(i) ~= "number" or type(k) ~= "number" or i ~= math.floor(i) or k ~= math.floor(k) then
			continue
		end
		if i == 0 then
			-- boss
			if Mine.bossActive(d.depth, d.bossDone) and k == d.depth then
				local hp = Mine.hp(Mine.Boss, d.depth)
				if s.budget >= hp * 0.5 then
					s.budget = math.max(0, s.budget - hp)
					d.bossDone = d.depth
					d.stats.bosses += 1
					local coins = math.floor(Mine.value(Mine.Boss, d.depth) * payoutMult(s, st, now))
					d.coins += coins
					s.earned += coins
					local gems = addGems(s, Config.bossGems(d.depth))
					xp += Config.xpForBlock(d.depth) * 50
					s.burst += budgetRate(s) * 2
					table.insert(results, { "boss", coins, gems })
					s.dirty = true
				else
					s.pendingResync = true
				end
			end
			continue
		end
		local peg = s.pegs[i]
		if not peg then
			continue
		end
		-- lazy regrowth (a little tolerance for latency)
		if peg.brokenAt and now >= peg.brokenAt + st.regrowTime * 0.75 then
			peg.k += 1
			peg.brokenAt = nil
			peg.d = d.depth
		end
		if Mine.pegs[i].underBoss and Mine.bossActive(d.depth, d.bossDone) then
			continue
		end
		if peg.brokenAt or k ~= peg.k then
			if k > peg.k then
				s.pendingResync = true
			end
			continue
		end
		local ore = Mine.pegOre(s.pegSeed, i, peg.k, peg.d, cm)
		local hp = Mine.hp(ore, peg.d)
		if s.budget < hp then
			s.pendingResync = true
			continue
		end
		s.budget -= hp
		peg.brokenAt = now
		s.pending[chunkKey(i, k)] = { value = Mine.value(ore, peg.d), t = now }
		d.totalMined += 1
		broken += 1
		xp += Config.xpForBlock(peg.d)
		if ore.chest then
			d.stats.chests += 1
			local id = Config.PowerupOrder[rng:NextInteger(1, #Config.PowerupOrder)]
			s.powerups[id] = math.max(now, s.powerups[id] or 0) + Config.Powerups[id].duration * st.durationMult
			s.burst += budgetRate(s) * 2
			table.insert(results, { "chest", id })
		end
	end
	if broken > 0 then
		addDepthProgress(s, broken)
	end
	if xp > 0 then
		addXp(s, xp * st.xpMult)
	end
	if #results > 0 then
		RewardsEvent:FireClient(player, results)
		s.dirty = true
	end
end)

-- Ore chunks landed in carts: list of { chunkKey, cart }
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
	for _, item in list do
		count += 1
		if count > 80 then
			break
		end
		if type(item) ~= "table" then
			continue
		end
		local key, cart = item[1], item[2]
		local p = s.pending[key]
		local cmult = type(cart) == "number" and cartMult(st, cart)
		if not p or not cmult then
			continue
		end
		s.pending[key] = nil
		if now - p.t > PEND_TTL then
			continue
		end
		s.recent[key] = p
		if now - s.lastBreak <= Config.Combo.window then
			s.combo += 1
		else
			s.combo = 1
		end
		s.lastBreak = now
		local comboMult = 1 + math.min(st.comboMax, (s.combo - 1) * Config.Combo.perBreak)
		local luck = rollLuck(s, st)
		local coins = math.max(1, math.floor(p.value * cmult * payoutMult(s, st, now) * comboMult * luck))
		d.coins += coins
		s.earned += coins
		table.insert(results, { "c", key, coins, luck, comboMult, cart })
	end
	if #results > 0 then
		RewardsEvent:FireClient(player, results)
		s.dirty = true
	end
end)

-- A pickaxe reached a cart: it pays out everything it broke on the way down.
LandEvent.OnServerEvent:Connect(function(player, cart, keys)
	local s = sessions[player]
	if not s or type(keys) ~= "table" or type(cart) ~= "number" then
		return
	end
	local now = os.clock()
	local st = derive(s)
	local cmult = cartMult(st, cart)
	if not cmult then
		return
	end
	local total, n = 0, 0
	for idx, key in keys do
		if idx > 60 then
			break
		end
		local p = s.recent[key] or s.pending[key]
		if p and not p.hauled and now - p.t <= PEND_TTL then
			p.hauled = true
			total += p.value
			n += 1
		end
	end
	if n == 0 then
		return
	end
	local coins = math.max(1, math.floor(total * cmult * st.haulMult * payoutMult(s, st, now)))
	s.data.coins += coins
	s.earned += coins
	RewardsEvent:FireClient(player, { { "haul", coins, n, cart } })
	s.dirty = true
end)

-- tidy old chunk records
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
		return false, (lvl >= u.max) and "MAXED" or "NOT ENOUGH COINS"
	end
	push(s)
	return true, bought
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

UseSkill.OnServerInvoke = function(player, id)
	local s = sessions[player]
	local def = Stats.skillById[id]
	if not s or not def then
		return false, "Not ready"
	end
	if s.data.bestDepth < def.unlock then
		return false, "REACH DEPTH " .. def.unlock
	end
	local now = os.clock()
	if (s.cooldowns[id] or 0) > now + 0.25 then
		return false, "COOLING DOWN"
	end
	local st = derive(s)
	local cd = def.cooldown * st.cooldownMult
	s.cooldowns[id] = now + cd
	if id == "goldrush" then
		s.rushUntil = now + Stats.skillPower("goldrush", s.data.skillLevels.goldrush) * st.durationMult
	end
	s.data.stats.skills += 1
	s.burst += budgetRate(s) * 4
	s.dirty = true
	return true, cd
end

RebirthFn.OnServerInvoke = function(player)
	local s = sessions[player]
	if not s then
		return false, "Not ready"
	end
	local d = s.data
	if d.depth < Config.Rebirth.minDepth then
		return false, "REACH DEPTH " .. Config.Rebirth.minDepth
	end
	local gems = addGems(s, Config.rebirthGems(d.depth))
	d.rebirths += 1
	d.coins = Stats.headStartCoins(d.perks.headstart or 0)
	for id in d.upgrades do
		d.upgrades[id] = 0
	end
	d.depth = 5 * (d.perks.deepstart or 0)
	d.progress = 0
	d.bossDone = 0
	s.pegSeed = rng:NextInteger(1, 2 ^ 31 - 1)
	resetPegs(s)
	s.combo = 0
	refreshSkins(s, true)
	updateLeaderstats(s)
	push(s)
	sendResync(s)
	return true, gems
end

---------------------------------------------------------------- join / leave
local function snapshot(s)
	s.data.broken = nil
	s.data.lastOnline = os.time()
	return s.data
end

local function save(s)
	if s.canSave then
		DataService.save(s.player, snapshot(s))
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
	d.coins += coins
	WelcomeEvent:FireClient(s.player, coins, away, capped < away)
end

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, name in { "Depth", "Level", "Rebirths" } do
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

	local s = {
		player = player,
		data = data,
		canSave = canSave,
		pegSeed = rng:NextInteger(1, 2 ^ 31 - 1),
		budget = 0,
		burst = 0,
		lastRefill = os.clock(),
		lastResync = 0,
		pendingResync = false,
		powerups = {},
		cooldowns = {},
		rushUntil = 0,
		megaUntil = 0,
		passes = {},
		dirty = true,
		combo = 0,
		lastBreak = 0,
		earned = 0,
		welcome = nil,
	}
	data.broken = nil
	resetPegs(s)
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
		NotifyEvent:FireClient(player, IS_STUDIO and "STUDIO: SAVING OFF (enable API access)" or "DATA FAILED TO LOAD - PROGRESS WON'T SAVE")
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
	-- offline earnings are shown once the client is ready to display them
	task.delay(1.5, function()
		if sessions[player] == s and not s.welcomed then
			s.welcomed = true
			grantOffline(s)
			s.dirty = true
		end
	end)
	return { state = buildState(s) }
end

-- state push, coins-per-minute tracking and autosave
task.spawn(function()
	local lastSave = os.clock()
	local lastCpm = os.clock()
	while true do
		task.wait(0.2)
		for _, s in sessions do
			if s.dirty then
				push(s)
			end
			if s.pendingResync and os.clock() - s.lastResync > 2 then
				s.pendingResync = false
				s.lastResync = os.clock()
				-- board drifted from the client's view: start a fresh board
				s.pegSeed = rng:NextInteger(1, 2 ^ 31 - 1)
				resetPegs(s)
				sendResync(s)
			end
		end
		local now = os.clock()
		if now - lastCpm >= 30 then
			local minutes = (now - lastCpm) / 60
			lastCpm = now
			for _, s in sessions do
				local rate = s.earned / minutes
				s.earned = 0
				local d = s.data
				-- moving average; never drop below 0
				d.cpm = math.max(0, (d.cpm or 0) * 0.7 + rate * 0.3)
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

local productHandlers = {
	coins = function(s)
		local lvl = s.data.upgrades.pickaxe or 0
		s.data.coins += math.max(250, Stats.upgradeCost("pickaxe", lvl) * 4, (s.data.cpm or 0) * 15)
	end,
	gems = function(s)
		s.data.gems += 25
	end,
	cooldowns = function(s)
		s.cooldowns = {}
	end,
	megarush = function(s)
		s.megaUntil = math.max(os.clock(), s.megaUntil) + 600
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
		warn("[PlinkoMine] Unknown product " .. tostring(info.ProductId))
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
