-- v0.21 rules (party, saved boosts, gold cart, floors, refunds). Setup as in drive_passes.
-- PASS GATING: a player who bought nothing gets none of the paid perks (server side), a buyer gets
-- all of them, and the owner's TEST MODE hides the passes Roblox gives the creator automatically.
PRESET = { coins = 1e6, gems = 500, keys = 0, zone = 3, bestZone = 3, upgrades = {}, perks = {}, carts = {}, receipts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
game:GetService("RunService").IsStudio = function() return false end
MAIN()
local Players = game:GetService("Players")
local MPS = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local Cfg = require(RS.Shared.Config)
local St = require(RS.Shared.Stats)
local OWNS = false
MPS.UserOwnsGamePassAsync = function() return OWNS end
local function copy(t) local o = {} for k, v in t do o[k] = type(v) == "table" and copy(v) or v end return o end
local current
Players.GetPlayerByUserId = function() return current end
local function join(uid, extra)
	local d = copy(PRESET)
	for k, v in extra or {} do d[k] = v end
	DSTORE["u_" .. uid] = d
	local plr = newInst("Player", "P" .. uid)
	local handlers = {}
	rawset(plr, "UserId", uid); rawset(plr, "DisplayName", "P"); rawset(plr, "Parent", Players)
	rawset(plr, "Chatted", { Connect = function(_, f) table.insert(handlers, f) end })
	rawset(plr, "Kick", function(_, m) print("  KICK", m) end)
	rawset(plr, "say", function(m) for _, f in handlers do f(m) end end)
	current = plr
	Players.PlayerAdded:Fire(plr)
	pump()
	return plr
end
local function inv(plr, name, ...)
	local r = table.pack(pcall(R[name].OnServerInvoke, plr, ...))
	if not r[1] then print("INVOKE ERROR", name, r[2]) end
	return r[2], r[3]
end

local function buy(plr, key, n)
	for _, p in Cfg.Products do
		if p.key == key then
			return MPS.ProcessReceipt({ PlayerId = plr.UserId, ProductId = p.id, PurchaseId = key .. plr.UserId .. (n or "") })
		end
	end
end
local function st(plr) return inv(plr, "GetInit").state end
local a, b = join(2001), join(2002)
current = a
local r = buy(a, "megarush")
assert(tostring(r):find("PurchaseGranted"), tostring(r))
assert(st(a).party > 890 and st(b).party > 890, "the whole server gets the party")
assert(st(b).partyBy == a.DisplayName)
Players.PlayerRemoving:Fire(a); pump()
local left = DSTORE["u_2001"].boostLeft
assert(left and left > 880, "the buyer keeps what is left of the party: " .. tostring(left))
assert((DSTORE["u_2002"].boostLeft or 0) == 0)
local a2 = join(2001, { boostLeft = 600 })
assert(math.abs(st(a2).mega - 600) < 5, "a paid boost waits for the next visit " .. st(a2).mega)
-- refund of the removed perk
local c = join(2003, { gems = 5, perks = { autobuy = 1 } })
assert(st(c).gems == 17 and not st(c).perks.autobuy, "ROBO BUYER refund")
-- every item off sale still pays out a late receipt
for _, p in Cfg.Products do
	current = c
	local ok = MPS.ProcessReceipt({ PlayerId = 2003, ProductId = p.id, PurchaseId = "late" .. p.key })
	assert(tostring(ok):find("PurchaseGranted"), p.key .. " " .. tostring(ok))
	pump()
end
-- guaranteed minimum + displayed odds add up to 100
for id, floor in { cosmic = 3, vault = 4 } do
	local cr = St.crateById(id)
	local odds, sum = St.rarityOdds(St.crateLuck(cr, st(c), {}), cr.minRarity), 0
	for i, o in odds do
		sum += o
		assert(i >= floor or o == 0, id .. " rolled below its floor")
	end
	assert(math.abs(sum - 1) < 1e-6)
	print(id, St.oddsLine(St.crateLuck(cr, st(c), {}), false, cr.minRarity))
end
local v0 = #(st(c).relics or {})
-- gold cart: same on both sides, right lanes, right share of the time
local Mine = require(RS.Shared.Mine)
local on, seen = 0, {}
for t = 1, 20000 do
	local k, lf = Mine.goldCart(1.79e9 + t, 5)
	if k then on += 1; seen[k] = (seen[k] or 0) + 1; assert(lf > 0 and lf <= Cfg.GoldCart.life) end
	assert(Mine.goldCart(1.79e9 + t, 1) == nil)
end
local ks = {}
for k, n in seen do table.insert(ks, k .. ":" .. n) end
print("gold cart share", on / 20000, table.concat(ks, " "))
assert(math.abs(on / 20000 - Cfg.GoldCart.life / Cfg.GoldCart.period) < 0.03)
print("V21 OK")
