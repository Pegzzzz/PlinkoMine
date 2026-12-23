local Config = require({ __module = "Config" })
local Stats = require({ __module = "Stats" })
local Mine = require({ __module = "Mine" })
local Board = require({ __module = "Board" })
local Format = require({ __module = "Format" })
math.randomseed(tonumber(SEED) or 7)

local data = { oreDex = {}, constellations = {}, stardust = 0, ascensions = 0, ascCoins = 0, coins = 0, gems = 0, upgrades = {}, perks = {}, rebirths = 0, level = 1, xp = 0, skins = { classic = true }, zone = 1, bestZone = 1, pick = 0, carts = {}, digging = false, golemHp = 0, seed = 12345, runCoins = 0, skin = "classic", skillLevels = {} }
for _, u in Config.Upgrades do data.upgrades[u.id] = 0 end
for _, p in Config.Perks do data.perks[p.id] = 0 end
for k = 1, Config.Board.Carts do data.carts[k] = 0 end
local app = { auto = true, state = data }
local PET_IDS = { miner = {}, brawler = {}, lucky = {} }
for _, p in Config.Pets do PET_IDS[p.type][p.rarity] = p.id end
local function simPets()
	-- a typical pet lineup for how deep the player has been (NOPETS=1 disables)
	if NOPETS then data.pets, data.petEquip = {}, {} return end
	local rar = math.clamp(1 + math.floor((data.bestZone or 1) / 4), 1, 8)
	local types = { "miner", "brawler", "lucky" }
	data.pets, data.petEquip = {}, {}
	for k = 1, Stats.petSlots(data) do
		local ty = types[(k - 1) % 3 + 1]
		table.insert(data.pets, { u = k, id = PET_IDS[ty][rar], t = 1 })
		table.insert(data.petEquip, k)
	end
end
local function restat()
	simPets()
	app.stats = Stats.derive(data, {})
	app.stats.autoDrop = true
end
restat()
local counters = { hits = 0, collects = 0, hauls = 0, haulCoins = 0, catchCoins = 0, golems = 0, chests = 0 }
local t = 0
local rushUntil = 0
local feverUntil, feverHits, feverNeed, hitsWin, winStart, fevers = 0, 0, 150, 0, 0, 0
local magnetUntil, warpUntil = 0, 0
function app:active(id)
	if id == "rush" then return t < rushUntil end
	if id == "magnet" then return t < magnetUntil end
	if id == "warp" then return t < warpUntil end
	return false
end
function app:onFever() end
-- v0.21: TAPS = taps per second by hand (0 = idle player). An active player also hits the weak spots.
function app:remaining() return 0 end
rawset(workspace, "GetServerTimeNow", function() return t end)
local function gold(cart) return Mine.goldCart(t, data.bestZone) == cart and Config.GoldCart.mult or 1 end
local function tempMult() return (t < rushUntil and 2 or 1) * (t < feverUntil and Config.Fever.mult or 1) end
function app:sound() end
app.settings = { lowFx = false, popups = true, shake = true, relicLook = true }
function app:relicLookImage() return nil end
function app:onPowerup() end
function app:onCartTap() end
function app:chestHit() counters.chests += 1 end
local milestones = {}
local function mark(name)
	if not milestones[name] then
		milestones[name] = t
		print(string.format("  >> %-26s at %dm%02ds  (lvl %d)", name, t // 60, t % 60, data.level))
	end
end
local board
function app:onGolemSmashed() end
local pending = {}
local pendingOre = {}
function app:queueHit(i, id)
	local st = app.stats
	local ore = Mine.oreFor(data.seed, i, st.veins, st.prospect, data.zone)
	local v, mined = Mine.nuggetValue(ore, st.pickTier, data.zone)
	v *= Stats.dexMult(data.oreDex, mined)
	local _, sm = Stats.specialRoll(st.pickTier, math.random())
	v *= sm
	if math.random() < st.fortune then v *= 2 end
	pending[id] = v
	pendingOre[id] = mined
	counters.hits += 1
	hitsWin += 1
	if t >= feverUntil then
		feverHits += 1
		if feverHits >= feverNeed then
			feverUntil = t + Stats.feverDuration(data)
			feverHits = 0
			fevers += 1
			local hpm = hitsWin / math.max(1, (t - winStart) / 60)
			feverNeed = math.max(Config.Fever.minHits, hpm * Config.Fever.minutes) * 0.93 ^ (data.constellations.feverstar or 0)
		end
	end
	if t - winStart > 60 then hitsWin, winStart = 0, t end
end
local lastC, combo = -10, 0
local function addCoins(c) data.coins += c; data.runCoins += c; data.ascCoins += c end
function app:queueCollect(id, cart)
	local v = pending[id]
	if not v then return end
	local st = app.stats
	if t - lastC <= Config.Combo.window then combo += 1 else combo = 1 end
	lastC = t
	local cm = 1 + math.min(st.comboMax, (combo - 1) * Config.Combo.perCatch)
	local c = math.max(1, math.floor(v * gold(cart) * Stats.cartMult(cart, data.carts[cart], st.cartPerk, st.cartStar) * st.coinMult * cm * tempMult()))
	local od = Config.Ores[pendingOre[id] or 1]
	data.oreDex[od.id] = (data.oreDex[od.id] or 0) + 1
	addCoins(c)
	counters.catchCoins += c
	counters.collects += 1
	data.xp += Config.xpForNugget(data.zone) * st.xpMult
	while data.xp >= Config.xpForLevel(data.level) do data.xp -= Config.xpForLevel(data.level); data.level += 1 end
end
function app:queueLand(cart, ids)
	local total = 0
	for _, k in ids do total += pending[k] or 0 end
	local st = app.stats
	local c = math.floor(total * gold(cart) * Stats.cartMult(cart, data.carts[cart], st.cartPerk, st.cartStar) * st.haulMult * st.coinMult * tempMult())
	addCoins(c)
	counters.hauls += 1
	counters.haulCoins += c
end
function app:queueGolemHit(drill)
	if not data.digging then return end
	data.golemHp -= app.stats.golemDamage
	if data.golemHp <= 0 then
		data.digging = false
		data.zone += 1
		counters.golems += 1
		data.bestZone = math.max(data.bestZone, data.zone)
		data.gems += Config.golemGems(data.zone)
		mark("zone " .. data.zone .. " (R" .. data.rebirths .. ")")
		restat()
		board:setZone(data.zone)
		board:setGolem(false, 0, 1)
		board:refreshOres(true)
	end
end

local container = Instance.new("Frame")
board = Board.new(container, app)
rawset(board.container, "AbsolutePosition", { X = 0, Y = 0 }); rawset(board.container, "AbsoluteSize", { X = Config.Board.W, Y = Config.Board.H })
board:setZone(1)
board:refreshOres(false)
board:refreshCarts()
local dt = 1 / 30
local nextBuy, nextReport, nextChest = 0, 0, 30
local totalMinutes = tonumber(MINUTES) or 60
local runStart, lastRebirthZone = 0, 0
local chestN = 0
local skillReady = {}

local function anyHard()
	for i = 1, Mine.pegCount do
		if not Mine.canMine(Mine.oreFor(data.seed, i, app.stats.veins, app.stats.prospect, data.zone), app.stats.pickTier) then return true end
	end
	return false
end

-- an engaged player: saves for the next pickaxe / dig, otherwise buys the cheapest thing
local function shop()
	for _ = 1, 400 do
		local target
		local pc = Stats.nextPickaxeCost(data.pick)
		if pc then target = pc end
		local nxt = Config.Zones[data.zone + 1]
		if nxt and not data.digging and (not target or nxt.digCost < target) then target = nxt.digCost end
		if target and data.coins >= target then
			data.coins -= target
			if target == pc then
				data.pick += 1
				mark(Stats.pickaxe(data.pick).name .. " pick (R" .. data.rebirths .. ")")
			else
				data.digging = true
				data.golemHp = nxt.golemHp
				board:setGolem(true, data.golemHp, data.golemHp)
			end
			restat()
		else
			local best, bestCost, kind
			for _, u in Config.Upgrades do
				local lvl = data.upgrades[u.id]
				if lvl < Stats.upgradeCap(u.id, data.zone) then
					local c = Stats.upgradeCost(u.id, lvl)
					if not bestCost or c < bestCost then best, bestCost, kind = u.id, c, "u" end
				end
			end
			for k = 1, Config.Board.Carts do
				local lvl = data.carts[k]
				if lvl < Config.Carts.max then
					local c = Stats.cartCost(k, lvl)
					if not bestCost or c < bestCost then best, bestCost, kind = k, c, "c" end
				end
			end
			if not best or data.coins < bestCost or (target and bestCost > target * 0.12) then break end
			data.coins -= bestCost
			if kind == "u" then data.upgrades[best] += 1 else data.carts[best] += 1 end
			restat()
		end
	end
	board:refreshOres(true)
	board:refreshCarts()
end

local function report()
	local up = data.upgrades
	local cl = {}
	for k = 1, Config.Board.Carts do cl[k] = data.carts[k] end
	print(string.format("t=%3dm Z%d R%d lvl%2d %-10s coins=%7s gems=%3d dur=%d veins=%d prosp=%d picks=%d fort=%d carts=[%s] hits=%d hauls=%d(%s) catch=%s",
		t // 60, data.zone, data.rebirths, data.level, Stats.pickaxe(data.pick).name, Format.num(data.coins), data.gems, app.stats.durability, app.stats.veins, up.prospect, app.stats.maxBalls, up.fortune,
		table.concat(cl, ","), counters.hits, counters.hauls, Format.num(counters.haulCoins), Format.num(counters.catchCoins)))
	if data.digging then print(string.format("   digging z%d golemHp=%s dmg=%s golems=%d", data.zone + 1, Format.num(data.golemHp), Format.num(app.stats.golemDamage), counters.golems)) end
end

while t < totalMinutes * 60 do
	board.aimX = Mine.CX + (math.random() - 0.5) * 2 * Config.Board.DropSpread
	board:update(dt)
	t += dt
	if TAPS > 0 then
		local A = Config.Board
		if data.digging then
			if board.weak and board.weak.left < Config.WeakSpot.life - 0.8 and not board.weak.done and math.random() < 0.05 then
				board.weak.left = 0
				board:bonkBoss(Config.WeakSpot.hits, 0, 0, true)
			end
		end
		if t >= (nextTap or 0) then
			nextTap = t + 1 / TAPS
			local peg = data.digging and { x = Mine.golemPos.x, y = Mine.golemPos.y } or board.pegs[(tapN or 0) // 3 % #board.pegs + 1]
			tapN = (tapN or 0) + 1
			board:tapAt(peg.x, peg.y)
		end
	end
	if t >= nextChest then
		chestN += 1
		nextChest = t + Config.Chest.every / app.stats.chestRate
		board:showChest(chestN, Mine.chestPeg(data.seed, chestN), 14)
	end
	-- bot loadout: the best unlocked skills, up to the slot count
	local used = 0
	for _, id in { "punch", "goldrush", "meteor", "multiball", "magnet", "warp", "drill", "tnt" } do
		local s = Stats.skillById[id]
		if data.bestZone >= s.unlock and used < app.stats.skillSlots then
			used += 1
			if t >= (skillReady[s.id] or 0) and (id ~= "punch" or data.digging) then
				skillReady[s.id] = t + s.cooldown * app.stats.cooldownMult
				if s.id == "goldrush" then
					rushUntil = t + Stats.skillPower("goldrush", 0)
				elseif s.id == "punch" then
					for _ = 1, Stats.skillPower("punch", 0) do app:queueGolemHit(false) end
				else
					if s.id == "magnet" then magnetUntil = t + Stats.skillPower("magnet", 0) end
					if s.id == "warp" then warpUntil = t + Stats.skillPower("warp", 0) end
					board:useSkill(s.id)
				end
			end
		end
	end
	if t >= nextBuy then
		nextBuy = t + 2
		shop()
		local runT = t - runStart
		if data.zone >= Config.Ascend.minZone and runT > 1200 and data.zone <= lastRebirthZone then
			local dust = Config.stardustFor(data.ascCoins)
			print(string.format("  ** ASCEND #%d at %dm%02ds zone=%d ascCoins=%s dust+%d stars=%d fevers=%d", data.ascensions + 1, t // 60, t % 60, data.zone, Format.num(data.ascCoins), dust, Stats.totalStars(data), fevers))
			data.stardust += dust
			data.ascensions += 1
			data.ascCoins = 0
			data.rebirths = 0
			data.gems = 0
			for id in data.perks do data.perks[id] = 0 end
			lastRebirthZone = 0
			while true do
				local best, bc
				for _, c in Config.Constellations do
					local lvl = data.constellations[c.id] or 0
					if lvl < c.max then
						local cc = Stats.constellationCost(c.id, lvl)
						if not bc or cc < bc then best, bc = c.id, cc end
					end
				end
				if best and data.stardust >= bc then data.stardust -= bc; data.constellations[best] = (data.constellations[best] or 0) + 1 else break end
			end
		end
		if data.zone >= Config.Rebirth.minZone and (data.zone > lastRebirthZone or runT > 1200) and runT > 300 then
			data.digging = false
			local gems = Config.rebirthGems(data.zone, data.runCoins)
			print(string.format("  ## REBIRTH #%d at %dm%02ds zone=%d runCoins=%s gems+%d level=%d", data.rebirths + 1, t // 60, t % 60, data.zone, Format.num(data.runCoins), gems, data.level))
			data.gems += gems
			data.rebirths += 1
			lastRebirthZone = data.zone
			runStart = t
			for id in data.upgrades do data.upgrades[id] = 0 end
			for k = 1, Config.Board.Carts do data.carts[k] = 0 end
			data.pick, data.zone, data.digging, data.runCoins = math.min(#Config.Pickaxes - 1, data.constellations.warpstart or 0), 1, false, 0
			data.coins = Stats.headStartCoins(data.perks.headstart)
			-- spend gems on perks (cheapest first)
			while true do
				local best, bc
				for _, p in Config.Perks do
					local lvl = data.perks[p.id]
					if lvl < p.max then
						local c = Stats.perkCost(p.id, lvl)
						if not bc or c < bc then best, bc = p.id, c end
					end
				end
				if best and data.gems >= bc then data.gems -= bc; data.perks[best] += 1 else break end
			end
			data.seed = math.random(1, 1e6)
			restat()
			board:setZone(1)
			board:setGolem(false, 0, 1)
			board:refreshOres(false)
		end
	end
	if t >= nextReport then
		nextReport += 300
		report()
	end
end
report()
print("golems", counters.golems, "chests", counters.chests, "particles", #board.particles, "picks", #board.picks, "nuggets", #board.nuggets)
