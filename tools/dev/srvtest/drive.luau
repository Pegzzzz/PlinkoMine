PRESET = { coins = 1e6, gems = 5000, keys = 2, zone = 9, bestZone = 9, upgrades = {}, perks = {}, carts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
MAIN()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 12345); rawset(plr, "DisplayName", "Tester"); rawset(plr, "Parent", Players)
Players.PlayerAdded:Fire(plr)
local function inv(name, ...)
	local f = R[name]
	assert(f, "no remote " .. name)
	local r = table.pack(pcall(f.OnServerInvoke, plr, ...))
	print(name, ...,  "->", r[1], r[2], typeof and r[3] or r[3])
	return r[2], r[3]
end
local init = inv("GetInit")
local st = init.state
print("keys", st.keys, "quests", st.quests and #st.quests.list, "settings.music", st.settings.music)
for i, q in st.quests.list do print(" quest", i, q.text, q.have, q.need) end
inv("OpenCrate", "miner") -- no coins
inv("OpenCrate", "cosmic")
inv("OpenCrate", "bogus")
inv("OpenCrate", 5)
-- give currency through the products path
local Config = require(RS.Shared.Config)
local Stats = require(RS.Shared.Stats)
-- reach into data via a crate product
local s
for _, pr in Config.Products do end
-- simulate: give keys via event crate
advance(1)
inv("OpenCrate", "gem") -- no gems / no keys
-- equip / quest
inv("EquipRelic", "banana")
inv("ClaimQuest", 1)
inv("ClaimQuest", 9)
-- settings
R.SaveSettings.OnServerEvent:Fire(plr, { music = 5, sfx = "x", pegSounds = false, evil = true })
local st2 = inv("GetInit").state
print("music", st2.settings.music, "sfx", st2.settings.sfx, "peg", st2.settings.pegSounds, "evil", st2.settings.evil)
print("boards", inv("GetBoards"))
-- relic math
for _, l in { 1, 3, 12 } do
	local o = Stats.rarityOdds(l)
	print("luck", l, string.format("%.3f %.3f %.3f %.4f %.4f %.5f", o[1], o[2], o[3], o[4], o[5], o[6]))
end
local fake = { relics = { galaxy = 3, banana = 1, duck = 6 }, relicEquip = { "galaxy", "duck", "banana", "nope" }, ascensions = 0 }
local t = Stats.relicTotals(fake, {})
print("totals coins", t.coins, "score", Stats.relicScore(fake), "uniq", Stats.relicUnique(fake))
print("crate cost z1", Stats.crateCost(Config.Crates[1], { zone = 1 }), "z15", Stats.crateCost(Config.Crates[1], { zone = 15 }), "gem asc5", Stats.crateCost(Config.Crates[2], { ascensions = 5 }))
local d = Stats.derive({ upgrades = {}, perks = {}, relics = fake.relics, relicEquip = fake.relicEquip, level = 1 }, {})
print("coinMult", d.coinMult, "golem", d.golemDamage)
print("FIRED", #fired)
for _, f in fired do if f[1] == "Crate" or f[1] == "Notify" then print(" ", f[1], f[2]) end end

print("---- with currency")
advance(5); inv("OpenCrate", "gem")
advance(5); inv("OpenCrate", "gem")
advance(5); inv("OpenCrate", "gem")
advance(0.1); inv("OpenCrate", "gem")
advance(5); for i = 1, 6 do advance(1); inv("OpenCrate", "miner") end
local st3 = inv("GetInit").state
print("keys", st3.keys, "gems", st3.gems, "coins", st3.coins)
for id, n in st3.relics do print(" relic", id, n) end
print(" equip", table.concat(st3.relicEquip, ","))
for i, q in st3.quests.list do print(" quest", i, q.text, q.have, q.need, q.claimed) end
local first = st3.relicEquip[1]
inv("EquipRelic", first)
inv("EquipRelic", first)
for _, f in fired do if f[1] == "Crate" then local ids = {} for _, r in f[3] do table.insert(ids, r.id .. "#" .. r.count) end print(" CRATE", f[2], table.concat(ids, " ")) end end
print("---- receipts")
local MS = game:GetService("MarketplaceService")
local Cfg = require(RS.Shared.Config)
local function pid(key) for _, p in Cfg.Products do if p.key == key then return p.id end end end
Players.GetPlayerByUserId = function(_, id) return plr end
fired = {}
for i, key in { "cosmiccrate", "gems", "keys5", "cosmiccrate5" } do
	local ok, r = pcall(MS.ProcessReceipt, { PlayerId = 12345, ProductId = pid(key), PurchaseId = "p" .. i })
	print(key, ok, r)
end
local st4 = inv("GetInit").state
print("keys", st4.keys, "gems", st4.gems)
for _, f in fired do if f[1] == "Crate" then local ids = {} for _, r in f[3] do table.insert(ids, r.id .. "#" .. r.count) end print(" CRATE", f[2], table.concat(ids, " ")) end end
print("---- v0.10")
-- EnterWorld removed in v0.12 -- bestZone 3 -> locked
-- EnterWorld removed in v0.12
inv("OpenCrate", "brainrot")
inv("OpenCrate", "stardust")
inv("OpenCrate", "golden")
inv("Dig")
inv("ClaimGift", 1)
advance(200); inv("ClaimGift", 1); inv("ClaimGift", 1)
advance(400); inv("ClaimGift", 2)
-- world crate exclusives frequency
local cnt, n = {}, 4000
local St = require(RS.Shared.Stats)
for i = 1, n do local id = St.rollRelic(3, math.random(), math.random(), "backrooms"); cnt[id] = (cnt[id] or 0) + 1 end
print("backrooms exitsign", cnt.exitsign, "lamp", cnt.lamp, "almond", cnt.n_almond, "croc(should be nil)", cnt.croc)
local c2 = {}
for i = 1, 20000 do local id = St.rollRelic(1, math.random(), math.random(), nil); c2[id] = (c2[id] or 0) + 1 end
print("normal crate exitsign(nil)", c2.exitsign, "divine", (c2.toaster or 0) + (c2.spoon or 0))
local M = require(RS.Shared.Mine)
local seen = {} for k = 1, 13 do seen[M.chaosCart(k, 77)] = true end
local c = 0 for _ in seen do c += 1 end
print("chaos perm unique", c, M.chaosCart(1, 77), M.chaosCart(1, 78))
-- refund path: force max
fired = {}
local st5 = inv("GetInit").state
print("world", st5.world, "playSeconds", math.floor(st5.playSeconds), "paidRandom", st5.paidRandom, "starter", st5.starterBought)
local MS2 = game:GetService("MarketplaceService")
for i = 1, 3 do pcall(MS2.ProcessReceipt, { PlayerId = 12345, ProductId = pid("vault") or 0, PurchaseId = "v" .. i }) end
for i = 1, 40 do pcall(MS2.ProcessReceipt, { PlayerId = 12345, ProductId = pid("cosmiccrate5"), PurchaseId = "c" .. i }) end
local refunds, maxc = 0, 0
for _, f in fired do if f[1] == "Crate" then for _, r in f[3] do if r.refund then refunds += 1 end; maxc = math.max(maxc, r.count) end end end
print("refunds", refunds, "max count", maxc)
-- EnterWorld removed in v0.12
print("---- worlds unlocked")
-- EnterWorld removed in v0.12
advance(1); inv("OpenCrate", "brainrot")
local st6 = inv("GetInit").state
print("world", st6.world, "coins", st6.coins)
inv("Dig")
-- EnterWorld removed in v0.12
print("---- v0.11")
advance(2)
inv("AutoBuy") -- locked (no perk)
inv("Spin"); advance(2); inv("Spin") -- first free, then none
for i = 1, 2 do pcall(MS.ProcessReceipt, { PlayerId = 12345, ProductId = pid("spins3"), PurchaseId = "s" .. i }) end
for i = 1, 6 do advance(1.5); inv("Spin") end
for i = 1, 25 do pcall(MS.ProcessReceipt, { PlayerId = 12345, ProductId = pid("perm_coins"), PurchaseId = "pc" .. i }) end
pcall(MS.ProcessReceipt, { PlayerId = 12345, ProductId = pid("perm_luck"), PurchaseId = "pl1" })
local s7 = inv("GetInit").state
print("perm", s7.perm.coins, s7.perm.luck, "spins left", s7.spins)
-- pass
inv("ClaimPass", 1, false)
for i = 1, 3 do pcall(MS.ProcessReceipt, { PlayerId = 12345, ProductId = pid("bpskip"), PurchaseId = "b" .. i }) end
inv("ClaimPass", 1, false); inv("ClaimPass", 1, false); inv("ClaimPass", 1, true)
pcall(MS.ProcessReceipt, { PlayerId = 12345, ProductId = pid("minerpass"), PurchaseId = "mp" })
inv("ClaimPass", 1, true); inv("ClaimPass", 3, true); inv("ClaimPass", 4, false)
local s8 = inv("GetInit").state
print("bp", s8.bp.season, s8.bp.pts, s8.bp.premium)
-- bulk crates
advance(2); inv("OpenCrate", "miner", 10)
advance(2); inv("OpenCrate", "miner", 7)
advance(2); inv("OpenCrate", "gem", 5)
local nres = 0
for _, f in fired do if f[1] == "Crate" then nres = #f[3] end end
print("last crate result count", nres)
-- world specials
local M2 = require(RS.Shared.Mine)
local map = M2.worldPegs("blocklands", 123)
local n2 = 0 for i, k in map do n2 += 1 end
print("blocklands specials", n2, "obby", (function() local a = {} for i, k in M2.worldPegs("obby", 5) do a[k] = (a[k] or 0) + 1 end return (a.checkpoint or 0) .. "/" .. (a.lava or 0) end)())
-- EnterWorld removed in v0.12
-- passes and pass relic not in crates
local c3 = {}
for i = 1, 20000 do local id = St.rollRelic(60, math.random(), math.random(), nil); c3[id] = (c3[id] or 0) + 1 end
print("pass relic in crates(nil)", c3.pass_blade, c3.n_trophy, "exotic", (c3.rainbowknife or 0) + (c3.banhammer or 0) + (c3.blackhole or 0) + (c3.n_void or 0))
print("startZone", St.rebirthStartZone(0), St.rebirthStartZone(1), St.rebirthStartZone(2), St.rebirthStartZone(5), St.rebirthStartZone(12))
print("caps z1", St.upgradeCap("durability", 1), St.upgradeCap("balls", 1), "z5", St.upgradeCap("durability", 5), "z10", St.upgradeCap("durability", 10), "next", St.upgradeCapNextZone("balls", 1))
print("passReward", Cfg.passReward(30, false).text, Cfg.passReward(20, true).text, Cfg.passReward(7, true).text)
for _, f in fired do if f[1] == "Notify" then print(" N", f[2]) end end
print("---- v0.12 zones")
local s12 = inv("GetInit").state
print("migrated zone", s12.zone, "best", s12.bestZone, "name", Cfg.Zones[s12.zone].name, "world", s12.world, "#zones", #Cfg.Zones)
advance(2); inv("OpenCrate", "blocklands"); advance(2); inv("OpenCrate", "brainrot"); advance(2); inv("OpenCrate", "orbit")
print("themes", Cfg.zoneTheme(3), Cfg.zoneTheme(6), Cfg.zoneTheme(9), Cfg.zoneTheme(12), Cfg.zoneTheme(15), Cfg.zoneTheme(18), Cfg.zoneTheme(13))
print("fromOld", Cfg.ZoneFromOld[1], Cfg.ZoneFromOld[3], Cfg.ZoneFromOld[10], Cfg.ZoneFromOld[15])
print("depth", Cfg.zoneDepth(1), Cfg.zoneDepth(21), "start zones", St.rebirthStartZone(1), St.rebirthStartZone(2), St.rebirthStartZone(5), St.rebirthStartZone(10))
for i, z in Cfg.Zones do assert(Cfg.Images[z.boss] or i == 1, "missing boss art " .. tostring(z.boss)); assert(Cfg.Images[z.bg], "missing bg " .. z.bg); assert(Cfg.Music[z.music], "missing music " .. tostring(z.music)) end
print("all zone art + music present")
print("---- v0.12 perm")
local MSp = game:GetService("MarketplaceService")
local before = inv("GetInit").state
for i = 1, 7 do pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = pid("perm_coins"), PurchaseId = "pc" .. i }) end
for i = 1, 4 do pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = pid("perm_picks"), PurchaseId = "pp" .. i }) end
pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = pid("perm_power"), PurchaseId = "pw1" })
local after = inv("GetInit").state
print("perm", after.perm.coins, after.perm.picks, after.perm.power, after.perm.gems, after.perm.luck)
print("permValue coins", St.permValue(after, "coins"), "picks", St.permValue(after, "picks"), "power", St.permValue(after, "power"), "gems", St.permValue(after, "gems"))
local saved = after.perm; after.perm = {}; local d1 = St.derive(after, after.passes or {}); after.perm = saved; local d2 = St.derive(after, after.passes or {})
print("coinMult x", d2.coinMult / d1.coinMult, "balls", d1.maxBalls, "->", d2.maxBalls, "dmg x", d2.golemDamage / d1.golemDamage)
print("tutorial default", Cfg.DefaultSettings.tutorial, after.settings.tutorial)
print("---- v0.14 first clear")
local b0 = inv("GetInit").state
for i = 1, 6 do pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = pid("coinsbig"), PurchaseId = "cb" .. i }) end
local s0 = inv("GetInit").state
print("zone", s0.zone, "best", s0.bestZone, "coins", s0.coins, "keys", s0.keys)
inv("Dig")
local nf = #fired
pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = pid("skipgolem"), PurchaseId = "sg1" })
for i = nf + 1, #fired do local f = fired[i]; if f[1] == "Rewards" then for _, r in f[2] do if r[1] == "golem" then print(" golem reward zone", r[2], "gems", r[3], "firstKeys", r[4]) end end end end
local s1 = inv("GetInit").state
print("after zone", s1.zone, "best", s1.bestZone, "keys", s1.keys, "firstClears", s1.firstClears)
print("---- v0.15 pets")
advance(2)
local okH, res = inv("HatchEgg", "basic", 3)
if okH then for _, r in res do print(" hatched", r.id, r.rarity, r.shiny) end end
advance(1)
local sp = inv("GetInit").state
print("pets", #sp.pets, "equipped", #sp.petEquip, "slots", St.petSlots(sp))
local t = St.petTotals(sp)
print("totals coins", t.coins, "golem", t.golem, "gems", t.gems, "miners", #t.miners)
advance(1); inv("HatchEgg", "gem", 3)
advance(1); inv("HatchEgg", "cosmic", 1)
advance(1); inv("HatchEgg", "star", 1)
advance(1); inv("HatchEgg", "bogus", 1)
-- fuse: give 5 pebble pups directly
local s5 = inv("GetInit").state
local sessData
for i = 1, 5 do table.insert(s5.pets, { u = 1000 + i, id = "pebblepup", t = 1 }) end
print("fuse", inv("PetAction", "fuse", 1001))
local s6 = inv("GetInit").state
local gold = 0 for _, e in s6.pets do if e.t == 2 then gold += 1 end end
print("golden pets", gold, "pets", #s6.pets)
print("equip toggle", inv("PetAction", "equip", s6.pets[1].u))
print("best", inv("PetAction", "best"))
print("trash", inv("PetAction", "trash", 2))
local s7 = inv("GetInit").state
print("after trash", #s7.pets, "equipped", #s7.petEquip)
local d0 = St.derive(s7, s7.passes or {})
print("coinMult with pets", d0.coinMult, "pets.coins", d0.pets.coins)
print("---- v0.16")
local cEx = 0
for i = 1, 20000 do local id = St.rollPet(100, math.random(), math.random()); if Cfg.PetById[id].exclusive then cEx += 1 end end
print("exclusive pets from eggs (want 0)", cEx)
local probe = inv("GetInit").state
print("PRESET shared with session?", PRESET and PRESET.pets == probe.pets)
-- forced crate pet drop
Cfg.CratePet.gem.chance = 1
local nf2 = #fired
probe.keys = 0
for i = 1, 3 do pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = pid("gemsbig"), PurchaseId = "gb16" .. i }) end
advance(2)
print("open gem crate", inv("OpenCrate", "gem", 1))
Cfg.CratePet.gem.chance = 1 / 250
for i = nf2 + 1, #fired do local f = fired[i]; if f[1] == "PetGift" then print(" PetGift", f[2], f[3][1].id, f[3][1].rarity) end end
-- pass rewards
local bp = probe.bp
bp.pts = 3000; bp.premium = true
print("premium?", St.passPremium(probe), "champion before", probe.skins.champion, "prem1", bp.prem and bp.prem["1"])
local nf3 = #fired
for _, c in { { 25, true }, { 22, true }, { 1, true }, { 8, true }, { 12, true }, { 15, false }, { 30, true } } do
	advance(1)
	print(" claim", c[1], c[2], inv("ClaimPass", c[1], c[2]))
end
for i = nf3 + 1, #fired do local f = fired[i]; if f[1] == "PetGift" then print(" PetGift", f[2], #f[3], f[3][1].id) end end
local sp16 = inv("GetInit").state
print("extraPetSlots", sp16.extraPetSlots, "slots", St.petSlots(sp16), "champion trail", sp16.skins and sp16.skins.champion)
local g = St.petPower({ id = "seasongriffin", t = 1 }) / St.petPower({ id = "rainbowcorn", t = 1 })
print("griffin vs unicorn power", g)
print("gate 21", Cfg.gate(21, 0).digCost, Cfg.gate(21, 2).golemHp, "last", Cfg.Zones[21].digCost)
-- dump a full client state for the UI smoke test
local function ser(v, ind)
	local t = type(v)
	if t == "string" then return string.format("%q", v)
	elseif t == "number" then if v ~= v then return "0" elseif v == math.huge then return "math.huge" elseif v == -math.huge then return "-math.huge" end return tostring(v)
	elseif t == "boolean" or t == "nil" then return tostring(v)
	elseif t == "table" then
		local parts = {}
		for k, x in v do
			local key = type(k) == "string" and ("[" .. string.format("%q", k) .. "]") or ("[" .. tostring(k) .. "]")
			if type(x) ~= "function" and type(x) ~= "userdata" then table.insert(parts, key .. "=" .. ser(x)) end
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "nil"
end
local fin = inv("GetInit")
print("STATEDUMP " .. ser(fin.state))
