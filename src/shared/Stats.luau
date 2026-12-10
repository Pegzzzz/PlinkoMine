-- Turns saved levels into gameplay numbers. Used by both server and client.
local Config = require(script.Parent.Config)

local Stats = {}

Stats.upgradeById = {}
for _, u in Config.Upgrades do
	Stats.upgradeById[u.id] = u
end
Stats.perkById = {}
for _, p in Config.Perks do
	Stats.perkById[p.id] = p
end
Stats.skillById = {}
for _, s in Config.Skills do
	Stats.skillById[s.id] = s
end

function Stats.upgradeCost(id, level)
	local u = Stats.upgradeById[id]
	return math.floor(u.baseCost * u.growth ^ level)
end

function Stats.perkCost(id, level)
	local p = Stats.perkById[id]
	return math.floor(p.baseCost * p.growth ^ level)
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
		return 4 + level
	elseif id == "value" then
		return 1 + 0.15 * level
	elseif id == "luck" then
		return 2.5 * level -- percent chance of x2
	elseif id == "pegs" then
		return level
	end
	return 0
end

local function fmt(id, v)
	if id == "pickaxe" then
		return tostring(v) .. " DMG"
	elseif id == "balls" then
		return tostring(v) .. " BALLS"
	elseif id == "speed" then
		return string.format("%.2fs", v)
	elseif id == "durability" then
		return tostring(v) .. " HITS"
	elseif id == "value" then
		return string.format("x%.2f", v)
	elseif id == "luck" then
		return string.format("%.1f%%", math.min(50, v))
	elseif id == "pegs" then
		return tostring(v) .. " PEGS"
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

function Stats.headStartCoins(level)
	if (level or 0) <= 0 then
		return 0
	end
	return math.floor(100 * 3 ^ level)
end

-- data needs: upgrades, perks, rebirths. passes is a set of owned pass keys.
function Stats.derive(data, passes)
	passes = passes or {}
	local up = data.upgrades or {}
	local pk = data.perks or {}
	local s = {}
	s.damage = Stats.upgradeValue("pickaxe", up.pickaxe) * (1 + 0.2 * (pk.power or 0))
	s.maxBalls = Stats.upgradeValue("balls", up.balls) + (passes.vip and 1 or 0) + (passes.extraballs and 3 or 0)
	s.dropInterval = Stats.upgradeValue("speed", up.speed)
	s.durability = Stats.upgradeValue("durability", up.durability)
	s.x2Chance = math.min(0.5, 0.025 * (up.luck or 0) + 0.02 * (pk.fortune or 0))
	s.x5Chance = math.min(0.15, 0.005 * (up.luck or 0))
	s.specialPegs = up.pegs or 0
	s.coinMult = Stats.upgradeValue("value", up.value)
		* (1 + 0.25 * (pk.coins or 0))
		* (passes.x2coins and 2 or 1)
		* (passes.vip and 1.5 or 1)
	s.cooldownMult = 0.94 ^ (pk.haste or 0)
	s.autoDrop = (passes.autodrop == true) or ((data.rebirths or 0) >= 1)
	return s
end

return Stats
