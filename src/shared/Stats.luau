-- Turns saved levels into gameplay numbers. Used by both server and client.
local Config = require(script.Parent.Config)
local Format = require(script.Parent.Format)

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

function Stats.pickaxeName(level)
	local name = Config.PickaxeTiers[1].name
	for _, t in Config.PickaxeTiers do
		if level >= t.level then
			name = t.name
		end
	end
	return name
end

function Stats.upgradeValue(id, level)
	level = level or 0
	if id == "pickaxe" then
		return math.floor((1 + level) * 1.05 ^ level)
	elseif id == "balls" then
		return 1 + level
	elseif id == "speed" then
		return math.max(0.12, 1.0 * 0.9 ^ level)
	elseif id == "durability" then
		return 3 + level
	elseif id == "value" then
		return 1 + 0.15 * level
	elseif id == "carts" then
		return 1 + 0.2 * level -- cart multiplier scale
	elseif id == "haul" then
		return 0.25 + 0.15 * level -- haul payout multiplier
	elseif id == "regrowth" then
		return math.max(0.6, 4 * 0.92 ^ level) -- seconds
	elseif id == "crit" then
		return 2 * level -- % chance
	elseif id == "combo" then
		return 0.25 * level -- max extra multiplier
	elseif id == "luck" then
		return 2.5 * level -- % chance of x2
	elseif id == "blast" then
		return 1.5 * level -- % chance
	elseif id == "treasure" then
		return 1 + 0.25 * level -- chest odds multiplier
	end
	return 0
end

local function fmt(id, v)
	if id == "pickaxe" then
		return Format.num(v) .. " DMG"
	elseif id == "balls" then
		return tostring(v) .. " PICKS"
	elseif id == "speed" or id == "regrowth" then
		return string.format("%.2fs", v)
	elseif id == "durability" then
		return tostring(v) .. " HITS"
	elseif id == "value" or id == "treasure" or id == "carts" or id == "haul" then
		return string.format("x%.2f", v)
	elseif id == "crit" or id == "blast" then
		return string.format("%.1f%%", v)
	elseif id == "combo" then
		return string.format("MAX x%.2f", 1 + v)
	elseif id == "luck" then
		return string.format("%.1f%%", math.min(50, v))
	end
	return tostring(v)
end

-- "1 DMG > 2 DMG" style text
function Stats.describeUpgrade(id, level)
	local u = Stats.upgradeById[id]
	local now = fmt(id, Stats.upgradeValue(id, level))
	if level >= u.max then
		return now
	end
	return now .. " > " .. fmt(id, Stats.upgradeValue(id, level + 1))
end

-- What each skill level does, as text
function Stats.skillPower(id, level)
	level = level or 0
	if id == "multiball" then
		return 6 + level -- balls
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
		return p .. " DRILL" .. (p > 1 and "S" or "") .. ", +" .. (level * 10) .. "% DMG"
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

-- Is a skin's unlock condition met? (gems skins need buying instead)
function Stats.skinConditionMet(skin, data, passes)
	local u = skin.unlock
	if u.kind == "default" then
		return true
	elseif u.kind == "level" then
		return (data.level or 1) >= u.value
	elseif u.kind == "depth" then
		return (data.bestDepth or 0) >= u.value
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
	elseif u.kind == "depth" then
		return "DEPTH " .. u.value
	elseif u.kind == "rebirth" then
		return u.value .. " REBIRTH" .. (u.value > 1 and "S" or "")
	elseif u.kind == "pass" then
		return "VIP PASS"
	elseif u.kind == "goal" then
		local stat, n = string.match(u.value, "^(%a+)_(%d+)$")
		if stat == "bosses" then
			return "BEAT " .. n .. " BOSSES"
		end
		return string.upper(tostring(stat)) .. " " .. tostring(n)
	end
	return ""
end

-- Goal stats
function Stats.statValue(data, stat)
	if stat == "depth" then
		return data.bestDepth or 0
	elseif stat == "rebirths" then
		return data.rebirths or 0
	elseif stat == "level" then
		return data.level or 1
	elseif stat == "mined" then
		return data.totalMined or 0
	end
	return (data.stats and data.stats[stat]) or 0
end

-- Flat list of goals: { key, name, desc, stat, goal, tier, reward }
Stats.goals = {}
for _, g in Config.Goals do
	for tier, goal in g.goals do
		table.insert(Stats.goals, {
			key = g.stat .. "_" .. tier,
			name = g.name .. " " .. string.rep("I", math.min(tier, 3)) .. (tier > 3 and ("+" .. (tier - 3)) or ""),
			desc = string.format(g.desc, tostring(goal)),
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

-- data needs: upgrades, perks, rebirths, level, skins. passes is a set of owned pass keys.
function Stats.derive(data, passes)
	passes = passes or {}
	local up = data.upgrades or {}
	local pk = data.perks or {}
	local s = {}
	s.damage = Stats.upgradeValue("pickaxe", up.pickaxe) * (1 + 0.2 * (pk.power or 0))
	s.maxBalls = Stats.upgradeValue("balls", up.balls) + (passes.vip and 1 or 0) + (passes.extraballs and 3 or 0)
	s.dropInterval = Stats.upgradeValue("speed", up.speed)
	s.durability = Stats.upgradeValue("durability", up.durability)
	s.cartScale = Stats.upgradeValue("carts", up.carts)
	s.haulMult = Stats.upgradeValue("haul", up.haul)
	s.regrowTime = Stats.upgradeValue("regrowth", up.regrowth)
	s.critChance = Stats.upgradeValue("crit", up.crit) / 100
	s.blastChance = Stats.upgradeValue("blast", up.blast) / 100
	s.comboMax = Stats.upgradeValue("combo", up.combo)
	s.x2Chance = math.min(0.5, 0.025 * (up.luck or 0) + 0.02 * (pk.fortune or 0))
	s.x5Chance = math.min(0.15, 0.005 * (up.luck or 0))
	s.chestMult = Stats.upgradeValue("treasure", up.treasure)
	s.coinMult = Stats.upgradeValue("value", up.value)
		* (1 + 0.25 * (pk.coins or 0))
		* (1 + Config.Level.coinBonus * ((data.level or 1) - 1))
		* (1 + Config.SkinCollectionBonus * math.max(0, Stats.countSkins(data.skins) - 1))
		* (passes.x2coins and 2 or 1)
		* (passes.vip and 1.5 or 1)
	s.cooldownMult = 0.94 ^ (pk.haste or 0)
	s.durationMult = 1 + 0.15 * (pk.duration or 0)
	s.xpMult = 1 + 0.25 * (pk.wisdom or 0)
	s.autoDrop = (passes.autodrop == true) or ((data.rebirths or 0) >= 1)
	s.autoBuy = (pk.autobuy or 0) >= 1
	return s
end

return Stats
