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
inv("EnterWorld", "brainrot") -- bestZone 3 -> locked
inv("EnterWorld", "backrooms")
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
inv("EnterWorld", "")
print("---- worlds unlocked")
inv("EnterWorld", "brainrot")
advance(1); inv("OpenCrate", "brainrot")
local st6 = inv("GetInit").state
print("world", st6.world, "coins", st6.coins)
inv("Dig")
inv("EnterWorld", "")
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
inv("EnterWorld", "blocklands")
-- passes and pass relic not in crates
local c3 = {}
for i = 1, 20000 do local id = St.rollRelic(60, math.random(), math.random(), nil); c3[id] = (c3[id] or 0) + 1 end
print("pass relic in crates(nil)", c3.pass_blade, c3.n_trophy, "exotic", (c3.rainbowknife or 0) + (c3.banhammer or 0) + (c3.blackhole or 0) + (c3.n_void or 0))
print("startZone", St.rebirthStartZone(0), St.rebirthStartZone(1), St.rebirthStartZone(2), St.rebirthStartZone(5), St.rebirthStartZone(12))
print("caps z1", St.upgradeCap("durability", 1), St.upgradeCap("balls", 1), "z5", St.upgradeCap("durability", 5), "z10", St.upgradeCap("durability", 10), "next", St.upgradeCapNextZone("balls", 1))
print("passReward", Cfg.passReward(30, false).text, Cfg.passReward(20, true).text, Cfg.passReward(7, true).text)
for _, f in fired do if f[1] == "Notify" then print(" N", f[2]) end end
