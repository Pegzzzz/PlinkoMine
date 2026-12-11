-- Turns saved levels into gameplay numbers. Used by both server and client.
local Config = require(script.Parent.Config)
local Format = require(script.Parent.Format)
local Mine = require(script.Parent.Mine)

local Stats = {}

local function index(list)
	local t = {}
	for _, v in list do
		t[v.id] = v
	end
	return t
end
Stats.upgradeById = index(Config.Upgrades)
Stats.perkById = index(Config.Perks)
Stats.skillById = index(Config.Skills)
Stats.skinById = index(Config.Skins)

function Stats.upgradeCost(id, level)
	local u = Stats.upgradeById[id]
	return math.floor(u.baseCost * u.growth ^ level)
end

function Stats.perkCost(id, level)
	local p = Stats.perkById[id]
	return math.floor(p.baseCost * p.growth ^ level)
end

function Stats.skillUpgradeCost(id, level)
	local s = Stats.skillById[id]
	return math.floor(s.upBase * s.upGrowth ^ level)
end

---------------------------------------------------------------- pickaxe tier
function Stats.pickaxe(tier)
	return Config.Pickaxes[(tier or 0) + 1] or Config.Pickaxes[1]
end

-- the funny display name ("ROCK BONKER")
function Stats.pickaxeTitle(tier)
	local p = Stats.pickaxe(tier)
	return p.title or (p.name .. " PICKAXE")
end

function Stats.pickaxeImage(tier)
	return "pick_" .. string.lower(Stats.pickaxe(tier).name)
end

-- cost of the next tier, or nil at max
function Stats.nextPickaxeCost(tier)
	local nxt = Config.Pickaxes[(tier or 0) + 2]
	return nxt and nxt.cost or nil
end

---------------------------------------------------------------- carts
function Stats.cartMult(k, level, perkLevel)
	local e = Mine.cartEdge(k) + 1
	local step = Config.Carts.step[e] or Config.Carts.step[#Config.Carts.step]
	local base = Config.Carts.base[e] or 1
	return (base + (level or 0) * step) * (1 + 0.1 * (perkLevel or 0))
end

function Stats.cartCost(k, level)
	local e = Mine.cartEdge(k) + 1
	return math.floor(Config.Carts.baseCost * Config.Carts.costByEdge[e] * Config.Carts.growth ^ (level or 0))
end

---------------------------------------------------------------- upgrades
function Stats.upgradeValue(id, level)
	level = level or 0
	if id == "durability" then
		return 5 + level
	elseif id == "veins" then
		return Mine.veinCount(level, 0)
	elseif id == "prospect" then
		return level
	elseif id == "balls" then
		return 1 + level
	elseif id == "speed" then
		return math.max(0.15, 1.2 * 0.88 ^ level)
	elseif id == "fortune" then
		return math.min(75, 3 * level) -- % double nugget
	elseif id == "haul" then
		return 1 + 0.35 * level -- haul payout multiplier
	elseif id == "combo" then
		return 0.05 * level -- max extra multiplier
	elseif id == "blast" then
		return math.min(40, 2 * level) -- % chance
	elseif id == "treasure" then
		return 1 + 0.2 * level -- chest rate multiplier
	end
	return 0
end

local function fmt(id, v)
	if id == "durability" then
		return tostring(v) .. " HITS"
	elseif id == "veins" then
		return tostring(v) .. " VEINS"
	elseif id == "prospect" then
		return "LV " .. tostring(v)
	elseif id == "balls" then
		return tostring(v)
	elseif id == "speed" then
		return string.format("%.2fs", v)
	elseif id == "haul" or id == "treasure" then
		return string.format("x%.2f", v)
	elseif id == "fortune" or id == "blast" then
		return string.format("%d%%", v)
	elseif id == "combo" then
		return string.format("x%.2f", 1 + v)
	end
	return tostring(v)
end

-- "4 HITS > 5 HITS" style text
function Stats.describeUpgrade(id, level)
	local u = Stats.upgradeById[id]
	local now = fmt(id, Stats.upgradeValue(id, level))
	if level >= u.max then
		return now
	end
	return now .. " > " .. fmt(id, Stats.upgradeValue(id, level + 1))
end

---------------------------------------------------------------- skills
function Stats.skillPower(id, level)
	level = level or 0
	if id == "multiball" then
		return 6 + level -- pickaxes
	elseif id == "tnt" then
		return 4 + level -- charges
	elseif id == "goldrush" then
		return 15 + 2 * level -- seconds
	elseif id == "drill" then
		return 1 + math.floor(level / 3) -- drills
	end
	return 0
end

function Stats.describeSkill(id, level)
	local p = Stats.skillPower(id, level)
	if id == "multiball" then
		return p .. " PICKAXES"
	elseif id == "tnt" then
		return p .. " DYNAMITE"
	elseif id == "goldrush" then
		return "x2 FOR " .. p .. "s"
	elseif id == "drill" then
		return p .. " DRILL" .. (p > 1 and "S" or "")
	end
	return ""
end

function Stats.headStartCoins(level)
	if (level or 0) <= 0 then
		return 0
	end
	return math.floor(100 * 3 ^ level)
end

function Stats.countSkins(skins)
	local n = 0
	for _ in skins or {} do
		n += 1
	end
	return n
end

---------------------------------------------------------------- skins & goals
function Stats.skinConditionMet(skin, data, passes)
	local u = skin.unlock
	if u.kind == "default" then
		return true
	elseif u.kind == "level" then
		return (data.level or 1) >= u.value
	elseif u.kind == "zone" then
		return (data.bestZone or 1) >= u.value
	elseif u.kind == "rebirth" then
		return (data.rebirths or 0) >= u.value
	elseif u.kind == "pass" then
		return passes ~= nil and passes[u.value] == true
	elseif u.kind == "goal" then
		local stat, n = string.match(u.value, "^(%a+)_(%d+)$")
		return stat ~= nil and Stats.statValue(data, stat) >= tonumber(n)
	end
	return false
end

function Stats.skinRequirement(skin)
	local u = skin.unlock
	if u.kind == "gems" then
		return u.value .. " GEMS"
	elseif u.kind == "level" then
		return "LEVEL " .. u.value
	elseif u.kind == "zone" then
		return "ZONE " .. u.value
	elseif u.kind == "rebirth" then
		return u.value .. " REBIRTH" .. (u.value > 1 and "S" or "")
	elseif u.kind == "pass" then
		return "VIP PASS"
	elseif u.kind == "goal" then
		local stat, n = string.match(u.value, "^(%a+)_(%d+)$")
		return string.upper(tostring(stat)) .. " " .. tostring(n)
	end
	return ""
end

function Stats.statValue(data, stat)
	if stat == "zone" then
		return data.bestZone or 1
	elseif stat == "rebirths" then
		return data.rebirths or 0
	elseif stat == "level" then
		return data.level or 1
	elseif stat == "mined" then
		return data.totalMined or 0
	end
	return (data.stats and data.stats[stat]) or 0
end

Stats.goals = {}
for _, g in Config.Goals do
	for tier, goal in g.goals do
		table.insert(Stats.goals, {
			key = g.stat .. "_" .. tier,
			name = g.name .. " " .. tier,
			desc = string.format(g.desc, Format.num(goal)),
			stat = g.stat,
			goal = goal,
			tier = tier,
			reward = Config.goalReward(tier),
		})
	end
end

function Stats.gemMult(data, passes)
	passes = passes or {}
	local pk = data.perks or {}
	return (1 + 0.15 * (pk.gemboost or 0)) * (passes.x2gems and 2 or 1)
end

function Stats.dailyGems(streak)
	local n = #Config.Daily.gems
	local day = ((streak - 1) % n) + 1
	local week = (streak - 1) // n
	return Config.Daily.gems[day] + week
end

---------------------------------------------------------------- derive
-- data needs: upgrades, perks, rebirths, level, skins, pick. passes = set of owned pass keys.
function Stats.derive(data, passes)
	passes = passes or {}
	local up = data.upgrades or {}
	local pk = data.perks or {}
	local s = {}
	s.pickTier = data.pick or 0
	s.golemDamage = Stats.pickaxe(s.pickTier).power * (1 + 0.25 * (pk.power or 0))
	s.durability = Stats.upgradeValue("durability", up.durability)
	s.veins = Mine.veinCount(up.veins, pk.veinstart)
	s.prospect = up.prospect or 0
	s.maxBalls = Stats.upgradeValue("balls", up.balls) + (passes.extraballs and 2 or 0)
	s.dropInterval = Stats.upgradeValue("speed", up.speed)
	s.fortune = Stats.upgradeValue("fortune", up.fortune) / 100
	s.haulMult = Stats.upgradeValue("haul", up.haul)
	s.comboMax = Stats.upgradeValue("combo", up.combo)
	s.blastChance = Stats.upgradeValue("blast", up.blast) / 100
	s.chestRate = Stats.upgradeValue("treasure", up.treasure)
	s.cartPerk = pk.cartstart or 0
	s.coinMult = (1 + 0.15 * (pk.coins or 0))
		* (1 + Config.Level.coinBonus * ((data.level or 1) - 1))
		* (1 + Config.SkinCollectionBonus * math.max(0, Stats.countSkins(data.skins) - 1))
		* (1 + 0.25 * (data.rebirths or 0) ^ 0.7)
		* (passes.x2coins and 2 or 1)
		* (passes.vip and 1.5 or 1)
	s.cooldownMult = 0.94 ^ (pk.haste or 0)
	s.durationMult = 1 + 0.15 * (pk.duration or 0)
	s.xpMult = 1 + 0.25 * (pk.wisdom or 0)
	s.autoDrop = (passes.autodrop == true) or ((data.bestZone or 1) >= 2) or ((data.rebirths or 0) >= 1)
	s.autoBuy = (pk.autobuy or 0) >= 1
	return s
end

return Stats
