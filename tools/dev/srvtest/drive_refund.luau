PRESET = { coins = 0, gems = 0, keys = 0, zone = 1, bestZone = 1, upgrades = {}, perks = {}, carts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
MAIN()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local Cfg = require(RS.Shared.Config)
local St = require(RS.Shared.Stats)
local MSp = game:GetService("MarketplaceService")
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 12345); rawset(plr, "DisplayName", "Tester"); rawset(plr, "Parent", Players)
Players.PlayerAdded:Fire(plr)
Players.GetPlayerByUserId = function(_, id) return plr end
local function inv(name, ...)
	local r = table.pack(pcall(R[name].OnServerInvoke, plr, ...))
	if not r[1] then print("INVOKE ERROR", name, r[2]) end
	return r[2], r[3]
end
inv("GetInit")
local D = PRESET
local function count(t) local n = 0 for _ in t or {} do n += 1 end return n end
local function relicSum() local n = 0 for _, v in D.relics or {} do n += v end return n end
local function snap()
	local st = inv("GetInit").state
	return { coins = D.coins, gems = D.gems, keys = D.keys or 0, spins = D.spins or 0, relics = relicSum(), zone = D.zone, final = D.finalKills or 0,
		pts = D.bp and D.bp.pts or 0, prem = D.bp and D.bp.premium and 1 or 0, perm = count(D.perm) > 0 and (function() local n = 0 for _, v in D.perm do n += v end return n end)() or 0,
		mega = st.mega or 0, pets = #(D.pets or {}), stardust = D.stardust or 0 }
end

D.relics = {}; for _, r in Cfg.Relics do D.relics[r.id] = Cfg.RelicMaxStars + 1 end
D.zone = 9; D.bestZone = 9; D.gems = 100000; D.coins = 1e15; D.stardust = 1000; D.ascensions = 1
for _, c in { "gem", "miner", "stardust", "void" } do
	advance(2)
	local g0, c0, s0 = D.gems, D.coins, D.stardust
	local ok, res = inv("OpenCrate", c, 3)
	local cur = {}
	for _, r in (type(res) == "table" and res or {}) do cur[r.refundCur or "gems"] = (cur[r.refundCur or "gems"] or 0) + 1 end
	print(c, ok, "gems", g0, "->", D.gems, "coins", string.format("%.3g -> %.3g", c0, D.coins), "dust", s0, "->", D.stardust, "refunds", cur.coins or 0, "coin /", cur.gems or 0, "gem")
end
