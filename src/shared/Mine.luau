-- Board layout and which ore sits on each block. Deterministic from the player's
-- seed + upgrade levels, so the server and client agree without sending the board.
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

-- 0 <= result < 1
function Mine.hash(seed, a, b)
	return hash(seed, a, b) / TWO32
end

Mine.Ores = Config.Ores
Mine.Stone = Config.Ores[1]
Mine.oreIndex = {}
for i, ore in Config.Ores do
	Mine.oreIndex[ore.id] = i
end

---------------------------------------------------------------- layout
local B = Config.Board
local LANE = B.W / B.Carts
Mine.LANE = LANE

Mine.pegs = {}
do
	for row = 0, B.Rows - 1 do
		local y = B.Top + row * B.RowGap
		if row % 2 == 0 then
			for k = 0, B.Carts - 1 do
				table.insert(Mine.pegs, { x = LANE * (k + 0.5), y = y, row = row })
			end
		else
			for k = 1, B.Carts - 1 do
				table.insert(Mine.pegs, { x = LANE * k, y = y, row = row })
			end
		end
	end
	local gx, gy = B.W / 2, B.Top + B.BossRow * B.RowGap + B.RowGap / 2
	Mine.golemPos = { x = gx, y = gy }
	local reach = B.BossSize / 2 + B.Block / 2 + 6
	for i, p in Mine.pegs do
		p.i = i
		p.underGolem = math.abs(p.x - gx) < reach and math.abs(p.y - gy) < reach
	end
end
Mine.pegCount = #Mine.pegs

function Mine.cartAt(x)
	return math.clamp(math.floor(x / LANE) + 1, 1, B.Carts)
end

-- distance of cart k from the centre cart: 0 (centre) .. 4 (edge)
function Mine.cartEdge(k)
	return math.abs(k - (B.Carts + 1) / 2)
end

---------------------------------------------------------------- veins
-- Order in which stone blocks turn into ore as you buy veins.
-- Upper rows first a little more often, so early veins get hit a lot.
local orderCache = {}
function Mine.veinOrder(seed)
	local cached = orderCache[seed]
	if cached then
		return cached
	end
	local list = {}
	for i, p in Mine.pegs do
		local r = Mine.hash(seed, i, 11) + p.row * 0.04
		table.insert(list, { i = i, r = r })
	end
	table.sort(list, function(a, b)
		return a.r < b.r
	end)
	local rank = {}
	for n, e in list do
		rank[e.i] = n
	end
	orderCache[seed] = rank
	return rank
end

function Mine.veinCount(veinsLevel, veinStartPerk)
	return math.min(Mine.pegCount, 6 + 3 * (veinsLevel or 0) + 3 * (veinStartPerk or 0))
end

-- Ore index (into Config.Ores) for block i.
-- veins = how many blocks are ore; prospect = richness level; zone = 1-based zone index.
function Mine.oreFor(seed, i, veins, prospect, zone)
	local rank = Mine.veinOrder(seed)[i]
	if not rank or rank > veins then
		return 1
	end
	local z = Config.Zones[zone] or Config.Zones[1]
	local r = Mine.hash(seed, i, 23)
	local g = 2 + math.floor((prospect or 0) / 3 + r * 3)
	return math.clamp(g, 2, z.maxOre)
end

-- Can this pickaxe tier (0-based) mine this ore?
function Mine.canMine(oreIdx, pickTier)
	local ore = Config.Ores[oreIdx]
	return ore ~= nil and ore.hard <= (pickTier or 0)
end

-- Base coin value of one nugget from block with this ore, before multipliers.
function Mine.nuggetValue(oreIdx, pickTier, zone)
	local idx = Mine.canMine(oreIdx, pickTier) and oreIdx or 1
	local z = Config.Zones[zone] or Config.Zones[1]
	return Config.Ores[idx].value * z.mult, idx
end

-- The block a chest pops up on (changes every chest)
function Mine.chestPeg(seed, n)
	local tries = 0
	while true do
		local i = 1 + math.floor(Mine.hash(seed + 777, n, tries) * Mine.pegCount)
		if not Mine.pegs[i].underGolem or tries > 20 then
			return i
		end
		tries += 1
	end
end

function Mine.zone(zone)
	return Config.Zones[zone] or Config.Zones[1]
end

return Mine
