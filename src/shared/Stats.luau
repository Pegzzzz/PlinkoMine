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
Stats.constellationById = index(Config.Constellations)

function Stats.constellationCost(id, level)
	local c = Stats.constellationById[id]
	return math.floor(c.baseCost * c.growth ^ level)
end

function Stats.upgradeCost(id, level)
	local u = Stats.upgradeById[id]
	if level >= u.max then
		local od = Config.Overdrive
		return math.floor(u.baseCost * u.growth ^ u.max * od.costMult * od.growth ^ (level - u.max))
	end
	return math.floor(u.baseCost * u.growth ^ level)
end

-- v0.16 total overdrive levels (past each upgrade's normal max)
function Stats.overdriveLevels(data)
	local n = 0
	for _, u in Config.Upgrades do
		n += math.max(0, ((data.upgrades or {})[u.id] or 0) - u.max)
	end
	return n
end

-- v0.11: upgrade caps open up as you dig deeper (full caps at Config.UpgradeCapZone),
-- so every zone has new levels to buy instead of maxing everything in minutes.
function Stats.upgradeCap(id, zone)
	local u = Stats.upgradeById[id]
	local cz = Config.UpgradeCapZone or 10
	local frac = math.clamp(0.25 + 0.75 * ((zone or 1) - 1) / (cz - 1), 0, 1)
	if frac >= 1 then
		return math.huge -- v0.16 OVERDRIVE: no maximum
	end
	return math.max(1, math.min(u.max, math.ceil(u.max * frac)))
end

-- the zone where this upgrade's cap goes up next (nil when fully open)
function Stats.upgradeCapNextZone(id, zone)
	local now = Stats.upgradeCap(id, zone)
	for z = (zone or 1) + 1, Config.UpgradeCapZone or 10 do
		if Stats.upgradeCap(id, z) > now then
			return z
		end
	end
	return nil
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

-- tier at which each pickaxe power unlocks
Stats.traitTier = {}
for i, p in Config.Pickaxes do
	if p.trait then
		Stats.traitTier[p.trait] = i - 1
	end
end

-- does this pickaxe tier have this power? (powers from earlier pickaxes are kept)
function Stats.hasTrait(tier, trait)
	local t = Stats.traitTier[trait]
	return t ~= nil and (tier or 0) >= t
end

-- OMEGA doubles every power, INFINITY triples them
function Stats.traitPower(tier)
	if Stats.hasTrait(tier, "infinity") then
		return 3
	end
	return Stats.hasTrait(tier, "omega") and 2 or 1
end

-- chance of a GOLDEN (x5) or RAINBOW (x25) nugget
function Stats.specialRoll(tier, r, luck)
	local pw = Stats.traitPower(tier) * (luck or 1)
	if Stats.hasTrait(tier, "rainbow") and r < 0.02 * pw then
		return "rainbow", 25
	end
	if Stats.hasTrait(tier, "golden") and r < 0.04 * pw + (Stats.hasTrait(tier, "rainbow") and 0.02 * pw or 0) then
		return "gold", 5
	end
	return nil, 1
end

-- cost of the next tier, or nil at max
function Stats.nextPickaxeCost(tier)
	local nxt = Config.Pickaxes[(tier or 0) + 2]
	return nxt and nxt.cost or nil
end

---------------------------------------------------------------- carts
function Stats.cartMult(k, level, perkLevel, star)
	local e = Mine.cartEdge(k) + 1
	local step = Config.Carts.step[e] or Config.Carts.step[#Config.Carts.step]
	local base = Config.Carts.base[e] or 1
	return (base + (level or 0) * step) * (1 + 0.1 * (perkLevel or 0)) * (star or 1)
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
	elseif id == "grinder" then
		return 1 + 0.15 * level -- golem damage multiplier
	elseif id == "crit" then
		return math.min(25, level) -- % chance of a x10 nugget
	elseif id == "stars" or id == "luck" then
		return 1 + 0.1 * level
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
	elseif id == "haul" or id == "treasure" or id == "grinder" or id == "stars" or id == "luck" then
		return string.format("x%.2f", v)
	elseif id == "fortune" or id == "blast" or id == "crit" then
		return string.format("%d%%", v)
	elseif id == "combo" then
		return string.format("x%.2f", 1 + v)
	end
	return tostring(v)
end

-- "4 HITS > 5 HITS" style text
function Stats.describeUpgrade(id, level, cap)
	local u = Stats.upgradeById[id]
	local now = fmt(id, Stats.upgradeValue(id, math.min(level, u.max)))
	if level >= u.max then
		return now .. "  OVERDRIVE +" .. math.floor((level - u.max) * Config.Overdrive.coins * 100 + 0.5) .. "% COINS"
	end
	if level >= (cap or u.max) then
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
	elseif id == "punch" then
		return 40 + 15 * level -- golem hits in one punch
	elseif id == "magnet" then
		return 6 + level -- seconds
	elseif id == "warp" then
		return 8 + level -- seconds
	elseif id == "meteor" then
		return 3 + math.floor(level / 2) -- meteors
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
	elseif id == "punch" then
		return p .. " HITS OF DAMAGE"
	elseif id == "magnet" or id == "warp" then
		return p .. "s"
	elseif id == "meteor" then
		return p .. " METEORS"
	end
	return ""
end

---------------------------------------------------------------- skill slots
function Stats.skillSlots(data)
	return Config.SkillSlots + ((data.constellations or {}).orion or 0)
end

function Stats.isEquipped(data, id)
	local slots = Stats.skillSlots(data)
	for i, v in data.loadout or {} do
		if i <= slots and v == id then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- ore-dex
function Stats.dexStars(count)
	local n = 0
	for _, need in Config.Dex.stars do
		if (count or 0) >= need then
			n += 1
		end
	end
	return n
end

function Stats.dexMult(dex, oreIdx)
	local ore = Config.Ores[oreIdx]
	if not ore or not dex then
		return 1
	end
	return 1 + Config.Dex.bonus * Stats.dexStars(dex[ore.id])
end

function Stats.totalStars(data)
	local n = 0
	for _, ore in Config.Ores do
		n += Stats.dexStars((data.oreDex or {})[ore.id])
	end
	return n
end

---------------------------------------------------------------- fever
function Stats.feverDuration(data)
	return Config.Fever.duration + 2 * ((data.constellations or {}).feverstar or 0)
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
	elseif u.kind == "ascend" then
		return (data.ascensions or 0) >= u.value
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
	elseif u.kind == "ascend" then
		return "ASCEND " .. u.value .. "x"
	elseif u.kind == "pass" then
		return "VIP PASS"
	elseif u.kind == "reward" then
		return tostring(u.value)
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
	elseif stat == "stars" then
		return Stats.totalStars(data)
	elseif stat == "ascensions" then
		return data.ascensions or 0
	end
	return (data.stats and data.stats[stat]) or 0
end

-- how much step `tier` of a goal asks for (nil = the goal is finished)
function Stats.goalTarget(g, tier)
	local n = #g.goals
	if tier <= n then
		return g.goals[tier]
	end
	return g.grow and math.floor(g.goals[n] * g.grow ^ (tier - n)) or nil
end

-- first step that is not collected yet: tier, target (target nil = all done)
function Stats.goalNext(data, g)
	local claimed = data.claimed or {}
	local tier = 1
	while claimed[g.stat .. "_" .. tier] do
		tier += 1
	end
	return tier, Stats.goalTarget(g, tier)
end

Stats.goalByStat = {}
for _, g in Config.Goals do
	Stats.goalByStat[g.stat] = g
end

-- permanent boosts from every collected step
function Stats.goalTotals(data)
	local t = { coins = 0, golem = 0, luck = 0, xp = 0, gems = 0 }
	for key in data.claimed or {} do
		local g = Stats.goalByStat[string.match(key, "^(%a+)_") or ""]
		if g then
			t[g.boost] += Config.GoalBoost[g.boost]
		end
	end
	return t
end

-- gems for a step (before gem boosts): never less than the old fixed amount, and a slice of a rebirth later on
function Stats.goalGems(data, tier)
	return math.max(Config.goalReward(tier), math.floor(0.1 * Config.rebirthGems(data.zone or 1, data.runCoins)))
end

-- v0.16 Miner Pass premium for the current season
function Stats.passPremium(data)
	local bp = data.bp
	return bp ~= nil and bp.premium == true and bp.season == Config.passSeason(os.time())
end

function Stats.gemMult(data, passes)
	passes = passes or {}
	local pk = data.perks or {}
	local cs = data.constellations or {}
	return (1 + 0.15 * (pk.gemboost or 0)) * (1 + 0.5 * (cs.comet or 0)) * (passes.x2gems and 2 or 1) * (1 + Stats.relicTotals(data, passes).gems) * (1 + Stats.goalTotals(data).gems) * Stats.permValue(data, "gems") * (1 + Stats.petTotals(data).gems) * (Stats.passPremium(data) and (1 + Config.PassPremiumPerks.gems) or 1)
end

function Stats.dailyGems(streak)
	local n = #Config.Daily.gems
	local day = ((streak - 1) % n) + 1
	local week = (streak - 1) // n
	return Config.Daily.gems[day] + week
end

---------------------------------------------------------------- derive
-- data needs: upgrades, perks, rebirths, level, skins, pick. passes = set of owned pass keys.
---------------------------------------------------------------- relics (v0.9)
Stats.relicById = {}
for _, r in Config.Relics do
	Stats.relicById[r.id] = r
end

function Stats.relicStars(count)
	return math.clamp((count or 0) - 1, 0, Config.RelicMaxStars)
end

function Stats.relicBonus(id, count, shiny)
	local r = Stats.relicById[id]
	if not r or (count or 0) <= 0 then
		return 0
	end
	local rar = Config.Rarities[r.rarity]
	return rar.power * (Config.RelicStatScale[r.stat] or 1) * (1 + 0.4 * Stats.relicStars(count)) * (shiny and Config.ShinyMult or 1)
end

function Stats.relicSlots(data, passes)
	passes = passes or {}
	return Config.RelicSlots + (passes.relicslots and 2 or 0) + (((data.ascensions or 0) >= 3) and 1 or 0)
end

function Stats.relicUnique(data)
	local n = 0
	for id, c in data.relics or {} do
		if c > 0 and Stats.relicById[id] then
			n += 1
		end
	end
	return n
end

function Stats.relicTotals(data, passes)
	local t = { coins = 0, gems = 0, golem = 0, luck = 0, xp = 0 }
	local owned = data.relics or {}
	local slots = Stats.relicSlots(data, passes)
	local seen = {}
	local used = 0
	for _, id in data.relicEquip or {} do
		local r = Stats.relicById[id]
		if r and r.kind ~= "nugget" and not seen[id] and (owned[id] or 0) > 0 and used < slots then
			seen[id] = true
			used += 1
			t[r.stat] += Stats.relicBonus(id, owned[id], (data.shiny or {})[id])
		end
	end
	local nk = data.nuggetSkin
	local nr = nk and Stats.relicById[nk]
	if nr and nr.kind == "nugget" and (owned[nk] or 0) > 0 then
		t[nr.stat] += Stats.relicBonus(nk, owned[nk], (data.shiny or {})[nk])
	end
	return t
end

-- score for the COLLECTORS leaderboard
function Stats.relicScore(data)
	local score = 0
	for id, c in data.relics or {} do
		local r = Stats.relicById[id]
		if r and c > 0 then
			score += 5 ^ (r.rarity - 1) * (1 + Stats.relicStars(c)) * ((data.shiny or {})[id] and 2 or 1)
		end
	end
	return math.floor(score)
end

-- chance of each rarity (1..6) for a given luck
-- v0.16.3 odds disclosure: every rarity's chance, shown before any random purchase
local SHORT = { "COMMON", "RARE", "EPIC", "LEGEND", "MYTHIC", "SECRET", "DIVINE", "EXOTIC" }
local function pctText(v)
	v *= 100
	if v >= 10 then
		return string.format("%.0f%%", v)
	elseif v >= 1 then
		return string.format("%.1f%%", v)
	elseif v >= 0.01 then
		return string.format("%.2f%%", v)
	end
	return string.format("%.4f%%", v)
end
function Stats.oddsLine(luck, rich, floor)
	local odds = Stats.rarityOdds(luck, floor)
	local parts = {}
	for i, p in odds do
		if p <= 0 then
			continue
		end
		local name = SHORT[i] or Config.Rarities[i].name
		if rich then
			table.insert(parts, string.format("<font color='#%s'>%s %s</font>", Config.Rarities[i].color:ToHex(), name, pctText(p)))
		else
			table.insert(parts, name .. " " .. pctText(p))
		end
	end
	return table.concat(parts, "  ")
end
function Stats.wheelOddsLine()
	local total = 0
	for _, pz in Config.Spin.prizes do
		total += pz.weight
	end
	local parts = {}
	for _, pz in Config.Spin.prizes do
		table.insert(parts, pz.text .. " " .. pctText(pz.weight / total))
	end
	return table.concat(parts, "  ")
end

-- floor (optional): crates like the FROST CRATE never give less than this rarity;
-- the lower rarities' share is folded into the floor rarity.
function Stats.rarityOdds(luck, floor)
	local w, total = {}, 0
	for i, rar in Config.Rarities do
		w[i] = rar.weight * (math.max(1, luck) ^ ((i - 1) * 0.35))
		total += w[i]
	end
	if floor and floor > 1 then
		for i = 1, floor - 1 do
			w[floor] += w[i]
			w[i] = 0
		end
	end
	for i in w do
		w[i] /= total
	end
	return w
end

-- r in [0,1) -> relic id. world crates mix in (and favour) their exclusives;
-- normal crates never give world exclusives.
function Stats.rollRelic(luck, r, r2, world, floor)
	local odds = Stats.rarityOdds(luck, floor)
	local rarity = #odds
	local acc = 0
	for i, p in odds do
		acc += p
		if r < acc then
			rarity = i
			break
		end
	end
	for rar = rarity, 1, -1 do
		local pool, total = {}, 0
		for _, rel in Config.Relics do
			local tag = rel.world or rel.event
			if rel.rarity == rar and not rel.pass and (tag == nil or tag == world) then
				local w = (world and tag == world) and (rel.event and 8 or 4) or 1
				table.insert(pool, { id = rel.id, w = w })
				total += w
			end
		end
		if total > 0 then
			local x = r2 * total
			for _, e in pool do
				x -= e.w
				if x <= 0 then
					return e.id, rar
				end
			end
			return pool[#pool].id, rar
		end
	end
	return Config.Relics[1].id, 1
end

function Stats.crateById(id)
	for _, c in Config.Crates do
		if c.id == id then
			return c
		end
	end
	return nil
end

-- returns cost, currency
function Stats.crateCost(crate, data)
	local asc = math.min(30, data.ascensions or 0)
	if crate.currency == "coins" then
		local z = math.min((data.zone or 1) + 1, #Config.Zones)
		return math.max(100, math.floor(Config.Zones[z].digCost * (crate.costMult or 0.2))), "coins"
	elseif crate.currency == "gems" then
		return math.floor(crate.cost * 3 ^ asc), "gems"
	elseif crate.currency == "stardust" then
		return math.floor(crate.cost * 2.2 ^ math.max(0, asc - 1)), "stardust"
	elseif crate.currency == "flakes" then
		return crate.cost, "flakes" -- event currency: same price for everyone
	end
	return 0, "robux"
end

-- can this player open this crate right now? (false, reason)
function Stats.crateOpen(crate, data)
	if crate.unlockZone and (data.bestZone or 1) < crate.unlockZone then
		return false, "REACH ZONE " .. crate.unlockZone
	end
	if crate.unlockAsc and (data.ascensions or 0) < crate.unlockAsc then
		return false, "ASCEND FIRST"
	end
	if crate.world and (data.bestZone or 1) < Config.WorldById[crate.world].unlock then
		return false, "REACH " .. Config.WorldById[crate.world].name .. " (ZONE " .. Config.WorldById[crate.world].unlock .. ")"
	end
	return true
end

-- gems you get for a duplicate of a maxed relic
function Stats.refundGems(rarity, data)
	return math.floor(Config.RelicRefundGems * 2 ^ (rarity - 1) * 3 ^ math.min(30, data.ascensions or 0))
end

-- v0.16.5: a maxed duplicate from a crate never pays back the currency the crate costs
-- (no "spend X to maybe win X"). Gem/stardust crates refund coins, everything else gems.
function Stats.crateRefund(crate, rarity, data)
	if crate and (crate.currency == "gems" or crate.currency == "stardust") then
		return Stats.incomeCoins(data, 0.5 * 2 ^ (rarity - 1)), "coins"
	end
	return Stats.refundGems(rarity, data), "gems"
end

-- coins worth `minutes` of income (store coin bags, cash rain...). Never tiny: at least
-- a slice of your next dig, so a bag always matters where you are.
-- v0.16.3: why buying this product right now would be a waste (nil = fine to buy)
function Stats.productBlocked(key, data)
	if key == "starter" and data.starterBought then
		return "YOU ALREADY HAVE THE STARTER PACK"
	end
	if key == "minerpass" and Stats.passPremium(data) then
		return "PREMIUM IS ALREADY ACTIVE THIS SEASON"
	end
	if key == "bpskip" and data.bp and data.bp.season == Config.passSeason(os.time()) and (data.bp.pts or 0) >= Config.Pass.tiers * Config.Pass.perTier then
		return "YOUR MINER PASS IS ALREADY MAXED"
	end
	for _, pu in Config.PermUpgrades do
		if pu.product == key and ((data.perm or {})[pu.id] or 0) >= pu.max then
			return "YOU ALREADY OWN " .. pu.name
		end
	end
	return nil
end

function Stats.incomeCoins(data, minutes)
	local nxt = Config.gate(data.zone or 1, data.finalKills)
	return math.floor(math.max(300, (data.cpm or 0) * minutes, nxt.digCost * 0.02 * minutes))
end

function Stats.crateLuck(crate, data, passes)
	passes = passes or {}
	local l = crate.luck
	if crate.currency == "coins" and not crate.world then
		l *= 1 + Config.CrateZoneLuck * ((data.zone or 1) - 1)
	end
	return l * (passes.lucky and 2 or 1) * Stats.permValue(data, "luck") * (1 + Stats.petTotals(data).luck)
end

-- chance of a crate's exclusive pet, per crate (the shop shows this exact number)
function Stats.cratePetChance(cp, data, passes)
	return cp.chance * ((passes or {}).lucky and 1.5 or 1) * (Stats.passPremium(data) and 1.25 or 1)
end

-- the full odds text for a crate, exactly what the server will roll right now
function Stats.crateOddsText(crate, data, passes, luckBoost)
	local cp = Config.CratePet[crate.id]
	return Stats.oddsLine(Stats.crateLuck(crate, data, passes) * (luckBoost and 2 or 1), true, crate.minRarity)
		.. (cp and string.format("  + %s PET %.2g%%", cp.name, Stats.cratePetChance(cp, data, passes) * 100) or "")
end

---------------------------------------------------------------- v0.15 pets
-- a pet entry in data.pets: { u = uid, id = petId, t = tier (1 normal, 2 golden, 3 rainbow), sh = shiny }
function Stats.petPower(e)
	local p = e and Config.PetById[e.id]
	if not p then
		return 0
	end
	return Config.PetPower[p.rarity] * (p.mult or 1) * (Config.PetTierMult[e.t or 1] or 1) * (e.sh and Config.ShinyMult or 1)
end

function Stats.petSlots(data)
	local b = data.bestZone or 1
	return Config.PetSlots + (b >= 7 and 1 or 0) + (b >= 14 and 1 or 0) + (((data.ascensions or 0) >= 2) and 1 or 0) + math.min(3, data.extraPetSlots or 0)
end

function Stats.petByUid(data, uid)
	for _, e in data.pets or {} do
		if e.u == uid then
			return e
		end
	end
	return nil
end

-- equipped pets (valid, within slots)
function Stats.petEquipped(data)
	local out = {}
	local slots = Stats.petSlots(data)
	for _, uid in data.petEquip or {} do
		local e = Stats.petByUid(data, uid)
		if e and #out < slots then
			table.insert(out, e)
		end
	end
	return out
end

function Stats.petTotals(data)
	local t = { coins = 0, golem = 0, gems = 0, luck = 0, miners = {} }
	for _, e in Stats.petEquipped(data) do
		local p = Config.PetById[e.id]
		local pw = Stats.petPower(e)
		t.coins += pw
		if p.type == "brawler" then
			t.golem += pw * 2
		elseif p.type == "lucky" then
			t.gems += pw * 0.5
			t.luck += pw * 0.3
		elseif p.type == "miner" then
			table.insert(t.miners, { u = e.u, every = Config.PetMinerEvery[p.rarity] / (e.t or 1) ^ 0.5 })
		end
	end
	return t
end

function Stats.rollPet(luck, r, r2, egg)
	-- UPDATE 2: pool eggs (SNOW EGG) use their own fixed odds, shown in full in the egg list
	if egg and type(egg.pool) == "table" then
		local acc = 0
		for _, p in egg.pool do
			acc += p.chance
			if r < acc then
				return p.id, p.rarity
			end
		end
		local p = egg.pool[#egg.pool]
		return p.id, p.rarity
	end
	local odds = Stats.rarityOdds(luck)
	local rarity = #odds
	local acc = 0
	for i, p in odds do
		acc += p
		if r < acc then
			rarity = i
			break
		end
	end
	local pool = {}
	for _, p in Config.Pets do
		if p.rarity == rarity and not p.exclusive then
			table.insert(pool, p)
		end
	end
	local p = pool[math.clamp(math.floor(r2 * #pool) + 1, 1, #pool)]
	return p.id, rarity
end

function Stats.eggCost(egg, data)
	local asc = math.min(30, data.ascensions or 0)
	if egg.currency == "coins" then
		local z = math.min((data.zone or 1) + 1, #Config.Zones)
		return math.max(100, math.floor(Config.Zones[z].digCost * egg.costMult)), "coins"
	elseif egg.currency == "gems" then
		return math.floor(egg.cost * 3 ^ asc), "gems"
	elseif egg.currency == "flakes" then
		return egg.cost, "flakes"
	end
	return math.floor(egg.cost * 2.2 ^ math.max(0, asc - 1)), "stardust"
end

function Stats.eggOpen(egg, data)
	if egg.unlockZone and (data.bestZone or 1) < egg.unlockZone then
		return false, "REACH ZONE " .. egg.unlockZone
	end
	if egg.unlockAsc and (data.ascensions or 0) < egg.unlockAsc then
		return false, "ASCEND FIRST"
	end
	return true
end

function Stats.eggLuck(egg, data, passes)
	local l = egg.luck
	if egg.currency == "coins" then
		l *= 1 + Config.CrateZoneLuck * ((data.zone or 1) - 1)
	end
	return l * ((passes or {}).lucky and 2 or 1) * Stats.permValue(data, "luck") * (1 + Stats.petTotals(data).luck)
end

-- v0.11 ascension milestones
function Stats.rebirthStartZone(asc)
	asc = asc or 0
	if asc >= 10 then
		return 10
	elseif asc >= 5 then
		return 7
	elseif asc >= 2 then
		return 4
	elseif asc >= 1 then
		return 2
	end
	return 1
end

function Stats.permLevel(data, id)
	local pu = Config.PermById[id]
	return math.min((data.perm or {})[id] or 0, pu and pu.max or 0)
end

-- v0.12 permanent Robux upgrades: mult -> per^lvl, add -> per*lvl
function Stats.permValue(data, id)
	local pu = Config.PermById[id]
	local n = Stats.permLevel(data, id)
	if pu.kind == "add" then
		return pu.per * n
	end
	return pu.per ^ n
end

function Stats.derive(data, passes)
	passes = passes or {}
	local up = {}
	for _, u in Config.Upgrades do
		local l = (data.upgrades or {})[u.id]
		up[u.id] = l and math.min(l, u.max) or nil -- overdrive levels don't push effects past max
	end
	local pk = data.perks or {}
	local cs = data.constellations or {}
	local s = {}
	s.overdrive = Stats.overdriveLevels(data)
	s.pickTier = data.pick or 0
	local rel = Stats.relicTotals(data, passes)
	s.relics = rel
	local pet = Stats.petTotals(data)
	s.pets = pet
	local goal = Stats.goalTotals(data)
	s.golemDamage = Stats.pickaxe(s.pickTier).power * (1 + 0.25 * (pk.power or 0)) * 1.6 ^ (cs.hercules or 0) * Stats.upgradeValue("grinder", up.grinder) * (1 + rel.golem) * Stats.permValue(data, "power") * (passes.vip and 1.5 or 1) * (1 + pet.golem) * (1 + goal.golem)
	s.durability = Stats.upgradeValue("durability", up.durability) + (Stats.hasTrait(s.pickTier, "sturdy") and 2 * Stats.traitPower(s.pickTier) or 0)
	s.veins = Mine.veinCount(up.veins, pk.veinstart)
	s.prospect = up.prospect or 0
	s.maxBalls = Stats.upgradeValue("balls", up.balls) + (passes.extraballs and 2 or 0) + Stats.permValue(data, "picks")
	s.dropInterval = Stats.upgradeValue("speed", up.speed)
	s.fortune = Stats.upgradeValue("fortune", up.fortune) / 100
	s.haulMult = Stats.upgradeValue("haul", up.haul)
	s.comboMax = Stats.upgradeValue("combo", up.combo)
	s.blastChance = Stats.upgradeValue("blast", up.blast) / 100
	s.chestRate = Stats.upgradeValue("treasure", up.treasure)
	s.crit = Stats.upgradeValue("crit", up.crit) / 100
	s.luck = Stats.upgradeValue("luck", up.luck) * (passes.lucky and 2 or 1) * (1 + rel.luck) * (1 + goal.luck)
	s.starRate = Stats.upgradeValue("stars", up.stars) * (passes.lucky and 2 or 1)
	s.cartPerk = pk.cartstart or 0
	s.cartStar = 1 + 0.25 * (cs.bigcarts or 0)
	s.traitPower = Stats.traitPower(s.pickTier)
	s.skillSlots = Stats.skillSlots(data)
	s.coinMult = (1 + 0.15 * (pk.coins or 0))
		* (1 + Config.Level.coinBonus * ((data.level or 1) - 1))
		* (1 + Config.SkinCollectionBonus * math.max(0, Stats.countSkins(data.skins) - 1))
		* (1 + 0.25 * (data.rebirths or 0) ^ 0.7)
		* (passes.x2coins and 2 or 1)
		* Stats.permValue(data, "coins")
		* (passes.vip and 1.5 or 1)
		* (1 + ((passes.autobuy and 1 or 0) + (passes.autoskills and 1 or 0)) * Config.SupporterBonus)
		* 1.5 ^ (cs.dipper or 0)
		* (Stats.hasTrait(s.pickTier, "infinity") and 2 or 1)
		* (1 + rel.coins)
		* (1 + goal.coins)
		* (1 + Config.RelicCollectionBonus * Stats.relicUnique(data))
		* (1 + pet.coins)
		* (Stats.passPremium(data) and (1 + Config.PassPremiumPerks.coins) or 1)
		* (1 + Config.Overdrive.coins * s.overdrive)
	s.cooldownMult = 0.94 ^ (pk.haste or 0) * 0.95 ^ (cs.skillstar or 0)
	s.durationMult = 1 + 0.15 * (pk.duration or 0)
	s.xpMult = (1 + 0.25 * (pk.wisdom or 0)) * (1 + rel.xp) * (1 + goal.xp)
	s.autoDrop = (passes.autodrop == true) or ((data.bestZone or 1) >= 2) or ((data.rebirths or 0) >= 1)
	-- v0.21: everything that plays for you is earned free by playing; the passes only give it sooner
	local again = (data.rebirths or 0) >= 1 or (data.ascensions or 0) >= 1
	s.autoBuy = again or (data.bestZone or 1) >= 5 or passes.autobuy == true
	s.autoSkills = again or (data.bestZone or 1) >= 8 or passes.autoskills == true
	s.autoOpen = (data.ascensions or 0) >= 1 or passes.autoopen == true
	return s
end

return Stats
