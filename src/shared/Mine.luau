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
-- Plinko triangle: row r (0-based) has r + 3 round ores, centred on the board.
-- The carts sit under the last row, one per gap between its ores.
local B = Config.Board
local GAP = B.Gap
local CX = B.W / 2
local LEFT = CX - B.Carts * GAP / 2 -- left edge of cart 1
Mine.GAP = GAP
Mine.LANE = GAP
Mine.CX = CX
Mine.LEFT = LEFT
Mine.RIGHT = LEFT + B.Carts * GAP

Mine.pegs = {}
do
	for row = 0, B.Rows - 1 do
		local n = row + 3
		local y = B.Top + row * B.RowGap
		for c = 0, n - 1 do
			table.insert(Mine.pegs, { x = CX + (c - (n - 1) / 2) * GAP, y = y, row = row })
		end
	end
	local gx, gy = CX, B.Top + B.BossRow * B.RowGap + B.RowGap / 2
	Mine.golemPos = { x = gx, y = gy }
	local reach = B.BossSize / 2 + B.PegRadius + 4
	for i, p in Mine.pegs do
		p.i = i
		p.underGolem = math.abs(p.x - gx) < reach and math.abs(p.y - gy) < reach
	end
end
Mine.pegCount = #Mine.pegs

-- x of the centre of cart k
function Mine.cartX(k)
	return LEFT + (k - 0.5) * GAP
end

function Mine.cartAt(x)
	return math.clamp(math.floor((x - LEFT) / GAP) + 1, 1, B.Carts)
end

-- left/right edge of the triangle at height y (pickaxes bounce off these)
function Mine.sideAt(y)
	local t = math.clamp((y - B.Top) / ((B.Rows - 1) * B.RowGap), 0, 1)
	local half = (1 + t * (B.Rows - 1)) * GAP / 2 + GAP * 0.95
	return CX - half, CX + half
end

-- distance of cart k from the centre cart: 0 (centre) .. 4 (corner)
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
	return math.min(Mine.pegCount, math.floor(3 + 1.5 * (veinsLevel or 0)) + 2 * (veinStartPerk or 0))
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
	if g > z.maxOre then
		-- v0.14: once prospect outgrows the zone, spread over the zone's top 3 ores instead of
		-- piling everything onto the hardest one (that locked whole boards behind the next pickaxe)
		local h = Mine.hash(seed, i, 41)
		g = z.maxOre - (h < 0.5 and 0 or h < 0.8 and 1 or 2)
	end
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

-- BRAINROT BAY "chaos carts": which cart's multiplier physical cart k uses in this epoch
local permCache = { epoch = nil, perm = nil }
function Mine.chaosCart(k, epoch)
	if permCache.epoch ~= epoch then
		local perm = {}
		for i = 1, B.Carts do
			perm[i] = i
		end
		for i = B.Carts, 2, -1 do
			local j = 1 + math.floor(Mine.hash(epoch, i, 99) * i)
			perm[i], perm[j] = perm[j], perm[i]
		end
		permCache.epoch, permCache.perm = epoch, perm
	end
	return permCache.perm[k] or k
end

-- v0.21 GOLD CART: the cart that pays extra at server time t (nil = none right now), and the seconds left
function Mine.goldCart(t, zone)
	local g = Config.GoldCart
	if (zone or 1) < g.zone then
		return nil, 0
	end
	local e = math.floor(t / g.period)
	local into = t - e * g.period
	if into >= g.life then
		return nil, 0
	end
	local mid = (B.Carts + 1) // 2
	return mid - 2 + math.min(4, math.floor(Mine.hash(e, 5, 41) * 5)), g.life - into
end

-- v0.11 world special blocks: { [pegIndex] = kind } for a world + epoch.
-- kinds: tnt | qblock | checkpoint | lava (obby worlds mix checkpoints and lava)
local specialCache = {}
function Mine.worldPegs(worldId, epoch)
	local w = Config.WorldById[worldId]
	if not w or not w.special then
		return nil
	end
	local key = worldId .. ":" .. epoch
	if specialCache.key == key then
		return specialCache.map
	end
	local map, n, tries = {}, 0, 0
	local salt = #worldId * 131 + string.byte(worldId, 1)
	local count = math.ceil(w.special.count * 0.55) -- counts were tuned for the old 102 ore board
	while n < count and tries < 200 do
		tries += 1
		local i = 1 + math.floor(Mine.hash(epoch, salt, tries) * Mine.pegCount)
		if not map[i] and Mine.pegs[i] and Mine.pegs[i].row > 0 then
			n += 1
			local kind = w.special.kind
			if kind == "obby" then
				kind = (n % 2 == 1) and "checkpoint" or "lava"
			end
			map[i] = kind
		end
	end
	specialCache.key, specialCache.map = key, map
	return map
end

Mine.SpecialMult = { tnt = 4, qblock = 6, checkpoint = 10, lava = 1 }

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
