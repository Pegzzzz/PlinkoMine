-- Deterministic mine generation: the same seed always gives the same ores,
-- so the server and client agree without sending the whole mine.
local Config = require(script.Parent.Config)

local Mine = {}

local TWO32 = 4294967296

local function mul32(a, b)
	local al = a % 65536
	local ah = (a - al) / 65536
	return (al * b + ((ah * b) % 65536) * 65536) % TWO32
end

local function hash(seed, r, c)
	local h = seed % TWO32
	h = bit32.bxor(h, mul32((r + 1) % TWO32, 0x9E3779B1))
	h = mul32(bit32.bxor(h, bit32.rshift(h, 15)), 0x85EBCA77)
	h = bit32.bxor(h, mul32((c + 7) % TWO32, 0xC2B2AE3D))
	h = mul32(bit32.bxor(h, bit32.rshift(h, 13)), 0x27D4EB2F)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h
end

function Mine.hash(seed, r, c)
	return hash(seed, r, c) / TWO32
end

function Mine.hashInt(seed, r, c)
	return hash(seed, r, c)
end

for _, ore in Config.Ores do
	if ore.chest then
		Mine.Chest = ore
	end
end

local rowCache = {}
local function weightsFor(r)
	local cached = rowCache[r]
	if cached then
		return cached[1], cached[2]
	end
	local list, total = {}, 0
	for _, ore in Config.Ores do
		if r >= ore.from and not ore.chest then
			local w = ore.weight * math.min(1, (r - ore.from + 1) / 8)
			if ore.fade then
				w *= 0.5 ^ ((r - ore.from) / ore.fade)
			end
			if w > 0.0001 then
				total += w
				table.insert(list, { ore = ore, cum = total })
			end
		end
	end
	if r < 5000 then
		rowCache[r] = { list, total }
	end
	return list, total
end

local BOSS = {
	id = "boss",
	name = "BOSS",
	boss = true,
	color = Config.Boss.color,
	speck = Config.Boss.speck,
	hp = 4 * Config.Boss.hpMult,
	value = 2 * Config.Boss.valueMult,
}
Mine.Boss = BOSS

function Mine.isBossCell(r, c)
	return r > 0 and r % Config.Boss.every == 0 and c == Config.Boss.col
end

-- Returns the ore definition at (row, col) or nil for an empty (air) cell.
-- chestMult scales treasure chest odds (server and client pass the same value).
function Mine.oreAt(seed, r, c, chestMult)
	if Mine.isBossCell(r, c) then
		return BOSS
	end
	if r >= 2 and Mine.hash(seed, r, c) < Config.AirChance then
		return nil
	end
	-- treasure is rolled separately so upgrades can change its odds without reshuffling ores
	if r >= 4 and Mine.hash(seed + 4242, r, c) < 0.012 * (chestMult or 1) then
		return Mine.Chest
	end
	local list, total = weightsFor(r)
	local x = Mine.hash(seed + 7777, r, c) * total
	for _, e in list do
		if x < e.cum then
			return e.ore
		end
	end
	return list[#list].ore
end

function Mine.hp(ore, r)
	return math.max(1, math.floor(ore.hp * Config.HpGrowth ^ r + 0.5))
end

function Mine.value(ore, r)
	return ore.value * Config.ValueGrowth ^ r
end

function Mine.layerAt(r)
	local layer = Config.Layers[1]
	for _, l in Config.Layers do
		if r >= l.from then
			layer = l
		end
	end
	return layer
end

function Mine.blockColor(ore, r)
	if ore.color and not ore.useLayer then
		return ore.color
	end
	return Mine.layerAt(r).base
end

return Mine
