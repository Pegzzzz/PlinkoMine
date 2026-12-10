-- Plinko Mine server: owns coins, upgrades, depth and purchases.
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
local RewardsEvent = event("Rewards")
local StateEvent = event("State")
local ResyncEvent = event("Resync")
local NotifyEvent = event("Notify")
local GetInit = func("GetInit")
local BuyUpgrade = func("BuyUpgrade")
local UseSkill = func("UseSkill")
local RebirthFn = func("Rebirth")
local BuyPerk = func("BuyPerk")
Remotes.Parent = ReplicatedStorage

---------------------------------------------------------------- sessions
local sessions = {}
local rng = Random.new()

local function key(r, c)
	return r * 100 + c
end

local function budgetRate(s)
	local st = Stats.derive(s.data, s.passes)
	-- upper bound of damage per second: fire 1.5 * power 2 * drill 4, ~14 hits/s per ball
	return st.damage * 12 * (st.maxBalls + 9) * 14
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

local function brokenList(s)
	local list = {}
	for k in s.broken do
		table.insert(list, k)
	end
	return list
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
		seed = d.seed,
		upgrades = d.upgrades,
		perks = d.perks,
		passes = s.passes,
		powerups = pu,
		rush = math.max(0, s.rushUntil - now),
		mega = math.max(0, s.megaUntil - now),
		cooldowns = cds,
		totalMined = d.totalMined,
		canSave = s.canSave,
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
	ls.Rebirths.Value = s.data.rebirths
	s.player:SetAttribute("Rebirths", s.data.rebirths)
end

local function rowCleared(s, r)
	local seed = s.data.seed
	for c = 1, B.Cols do
		if Mine.oreAt(seed, r, c) and not s.broken[key(r, c)] then
			return false
		end
	end
	return true
end

local function advance(s)
	local d = s.data
	local moved = false
	while rowCleared(s, d.depth) do
		d.depth += 1
		moved = true
	end
	if moved then
		local minKey = key(d.depth, 0)
		for k in s.broken do
			if k < minKey then
				s.broken[k] = nil
			end
		end
		if d.depth > d.bestDepth then
			d.bestDepth = d.depth
		end
		updateLeaderstats(s)
	end
end

local function sendResync(s)
	local now = os.clock()
	if now - s.lastResync < 1 then
		s.pendingResync = true
		return
	end
	s.lastResync = now
	s.pendingResync = false
	ResyncEvent:FireClient(s.player, s.data.depth, brokenList(s), s.data.seed)
end

---------------------------------------------------------------- mining
BreakEvent.OnServerEvent:Connect(function(player, list)
	local s = sessions[player]
	if not s or type(list) ~= "table" then
		return
	end
	local now = os.clock()
	refill(s, now)
	local d = s.data
	local st = Stats.derive(d, s.passes)
	local results = {}
	local reject = false
	local count = 0
	for _, item in list do
		count += 1
		if count > 80 then
			break
		end
		if type(item) ~= "table" then
			continue
		end
		local r, c, golden = item[1], item[2], item[3]
		if type(r) ~= "number" or type(c) ~= "number" or r ~= math.floor(r) or c ~= math.floor(c) then
			continue
		end
		if c < 1 or c > B.Cols or r < d.depth or r > d.depth + B.Rows then
			reject = true
			continue
		end
		local k = key(r, c)
		if s.broken[k] then
			continue
		end
		local ore = Mine.oreAt(d.seed, r, c)
		if not ore then
			continue
		end
		local hp = Mine.hp(ore, r)
		if s.budget < hp then
			reject = true
			continue
		end
		s.budget -= hp
		s.broken[k] = true

		local mult = st.coinMult * tempCoinMult(s, now)
		if golden == true and st.specialPegs > 0 then
			mult *= 2
		end
		local luck = 1
		local roll = rng:NextNumber()
		if roll < st.x5Chance then
			luck = 5
		elseif roll < st.x5Chance + st.x2Chance then
			luck = 2
		end
		local coins = math.max(1, math.floor(Mine.value(ore, r) * mult * luck))
		d.coins += coins
		d.totalMined += 1

		local res = { r, c, coins, luck }
		if ore.chest then
			local id = Config.PowerupOrder[rng:NextInteger(1, #Config.PowerupOrder)]
			s.powerups[id] = math.max(now, s.powerups[id] or 0) + Config.Powerups[id].duration
			s.burst += budgetRate(s) * 2
			res[5] = id
		end
		table.insert(results, res)
		advance(s)
	end
	if #results > 0 then
		RewardsEvent:FireClient(player, results)
		s.dirty = true
	end
	if reject then
		sendResync(s)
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
	local st = Stats.derive(s.data, s.passes)
	local cd = def.cooldown * st.cooldownMult
	s.cooldowns[id] = now + cd
	if id == "goldrush" then
		s.rushUntil = now + (def.duration or 15)
	end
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
	local gems = Config.rebirthGems(d.depth)
	d.gems += gems
	d.rebirths += 1
	d.coins = Stats.headStartCoins(d.perks.headstart or 0)
	for id in d.upgrades do
		d.upgrades[id] = 0
	end
	d.depth = 0
	d.seed = rng:NextInteger(1, 2 ^ 31 - 1)
	s.broken = {}
	updateLeaderstats(s)
	push(s)
	ResyncEvent:FireClient(player, d.depth, {}, d.seed)
	return true, gems
end

---------------------------------------------------------------- join / leave
local function snapshot(s)
	s.data.broken = brokenList(s)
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

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local depthV = Instance.new("IntValue")
	depthV.Name = "Depth"
	depthV.Parent = ls
	local rebV = Instance.new("IntValue")
	rebV.Name = "Rebirths"
	rebV.Parent = ls
	ls.Parent = player

	local data, canSave = DataService.load(player)
	if not player.Parent then
		return
	end
	if IS_STUDIO and Config.Studio.StartCoins > 0 and data.coins < Config.Studio.StartCoins then
		data.coins = Config.Studio.StartCoins
	end

	local s = {
		player = player,
		data = data,
		canSave = canSave,
		broken = {},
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
	}
	for _, k in data.broken or {} do
		if type(k) == "number" and k >= key(data.depth, 0) then
			s.broken[k] = true
		end
	end
	sessions[player] = s
	advance(s)
	updateLeaderstats(s)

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
	return { state = buildState(s), broken = brokenList(s) }
end

-- state push + autosave loop
task.spawn(function()
	local lastSave = os.clock()
	while true do
		task.wait(0.2)
		for _, s in sessions do
			if s.dirty then
				push(s)
			end
			if s.pendingResync then
				sendResync(s)
			end
		end
		if os.clock() - lastSave > 60 then
			lastSave = os.clock()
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
		push(s)
		NotifyEvent:FireClient(player, "THANK YOU!")
	end
end)

local productHandlers = {
	coins = function(s)
		local lvl = s.data.upgrades.pickaxe or 0
		s.data.coins += math.max(250, Stats.upgradeCost("pickaxe", lvl) * 4)
	end,
	gems = function(s)
		s.data.gems += 10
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
