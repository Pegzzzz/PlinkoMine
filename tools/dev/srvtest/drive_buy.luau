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
local n = 0
local function buy(key)
	local id
	for _, p in Cfg.Products do if p.key == key then id = p.id end end
	n += 1
	local before = snap()
	local nf = #fired
	clock = (clock or 0)
	local ok, res = pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = id, PurchaseId = "p" .. n })
	advance(2)
	local after = snap()
	local diff = {}
	for k, v in after do
		if v ~= before[k] then table.insert(diff, k .. " " .. tostring(before[k]) .. "->" .. tostring(v)) end
	end
	local evs = {}
	for i = nf + 1, #fired do
		local f = fired[i]
		if f[1] ~= "State" then table.insert(evs, tostring(f[1]) .. (f[1] == "Notify" and (":" .. tostring(f[2])) or "")) end
	end
	local blocked = St.productBlocked(key, D)
	print(string.format("%-12s %s | %s | %s%s", key, ok and tostring(res) or ("ERR " .. tostring(res)), #diff > 0 and table.concat(diff, ", ") or "NO DATA CHANGE", table.concat(evs, " "), blocked and ("  [client blocks: " .. blocked .. "]") or ""))
end
local function all(title)
	print("==== " .. title)
	for _, p in Cfg.Products do buy(p.key) end
end
all("NEW PLAYER zone 1")
D.zone = 9; D.bestZone = 9; D.digging = false
all("MID zone 9 (everything bought once already)")
D.zone = 21; D.bestZone = 21; D.ascensions = 3; D.digging = false; D.bp.pts = 3000
all("ENDGAME zone 21, ascended x3, pass maxed")
