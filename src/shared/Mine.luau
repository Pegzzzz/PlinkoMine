-- Deterministic ore rolls: the same seed + peg + spawn number + depth always gives
-- the same ore, so the server and client agree without sending the board.
local Config = require(script.Parent.Config)

local Mine = {}

local TWO32 = 4294967296

local function mul32(a, b)
	local al = a % 65536
	local ah = (a - al) / 65536
	return (al * b + ((ah * b) % 65536) * 65536) % TWO32
end

local function hash(seed, a, b)
	local h = seed % TWO32
	h = bit32.bxor(h, mul32((a + 1) % TWO32, 0x9E3779B1))
	h = mul32(bit32.bxor(h, bit32.rshift(h, 15)), 0x85EBCA77)
	h = bit32.bxor(h, mul32((b + 7) % TWO32, 0xC2B2AE3D))
	h = mul32(bit32.bxor(h, bit32.rshift(h, 13)), 0x27D4EB2F)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h
end

function Mine.hash(seed, a, b)
	return hash(seed, a, b) / TWO32
end

for _, ore in Config.Ores do
	if ore.chest then
		Mine.Chest = ore
	end
end

Mine.Boss = {
	id = "boss",
	name = "BOSS GOLEM",
	boss = true,
	color = Config.Boss.color,
	speck = Config.Boss.speck,
	hp = 4 * Config.Boss.hpMult,
	value = 2 * Config.Boss.valueMult,
}

local depthCache = {}
local function weightsFor(d)
	local cached = depthCache[d]
	if cached then
		return cached[1], cached[2]
	end
	local list, total = {}, 0
	for _, ore in Config.Ores do
		if d >= ore.from and not ore.chest then
			local w = ore.weight * math.min(1, (d - ore.from + 1) / 6)
			if ore.fade then
				w *= 0.5 ^ ((d - ore.from) / ore.fade)
			end
			if w > 0.0001 then
				total += w
				table.insert(list, { ore = ore, cum = total })
			end
		end
	end
	if d < 5000 then
		depthCache[d] = { list, total }
	end
	return list, total
end

-- The ore growing on peg `i` for its `k`-th spawn at depth `d`.
function Mine.pegOre(seed, i, k, d, chestMult)
	local slot = k * 64 + i
	if d >= 2 and Mine.hash(seed + 4242, slot, d) < 0.03 * (chestMult or 1) then
		return Mine.Chest
	end
	local list, total = weightsFor(d)
	local x = Mine.hash(seed, slot, d) * total
	for _, e in list do
		if x < e.cum then
			return e.ore
		end
	end
	return list[#list].ore
end

function Mine.hp(ore, d)
	return math.max(1, math.floor(ore.hp * Config.HpGrowth ^ d + 0.5))
end

function Mine.value(ore, d)
	return ore.value * Config.ValueGrowth ^ d
end

function Mine.layerAt(d)
	local layer = Config.Layers[1]
	for _, l in Config.Layers do
		if d >= l.from then
			layer = l
		end
	end
	return layer
end

-- A bright colour that represents the ore (for chunks, text and fallback drawing)
function Mine.oreColor(ore, d)
	if ore.speck and not ore.plain then
		return ore.speck
	end
	if ore.color and not ore.useLayer then
		return ore.color
	end
	return Mine.layerAt(d or 0).base
end

function Mine.bossActive(depth, bossDone)
	return depth > 0 and depth % Config.Boss.every == 0 and bossDone ~= depth
end

-- Board layout: peg positions (index -> x, y). Shared so server and client agree on ids.
local B = Config.Board
Mine.pegs = {}
do
	local laneW = B.W / B.Carts
	for row = 0, B.PegRows - 1 do
		local y = B.PegTop + row * B.PegSpacingY
		if row % 2 == 0 then
			for k = 0, B.Carts - 1 do
				table.insert(Mine.pegs, { x = laneW * (k + 0.5), y = y, row = row })
			end
		else
			for k = 1, B.Carts - 1 do
				table.insert(Mine.pegs, { x = laneW * k, y = y, row = row })
			end
		end
	end
	-- pegs hidden behind the boss while it is alive
	local bx, by = B.W / 2, B.PegTop + B.BossRow * B.PegSpacingY + B.PegSpacingY / 2
	Mine.bossPos = { x = bx, y = by }
	for _, p in Mine.pegs do
		local dx, dy = p.x - bx, p.y - by
		p.underBoss = math.sqrt(dx * dx + dy * dy) < B.BossRadius + B.OreRadius + 14
	end
end

function Mine.cartAt(x)
	return math.clamp(math.floor(x / (B.W / B.Carts)) + 1, 1, B.Carts)
end

return Mine
