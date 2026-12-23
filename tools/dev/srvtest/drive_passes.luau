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
local function report(tag, plr)
	local init = inv(plr, "GetInit")
	local st = init.state
	local n = 0
	for _, v in st.passes or {} do if v then n += 1 end end
	local s = St.derive(st, st.passes or {})
	local okBuy, why = inv(plr, "AutoBuy")
	print(string.format("%s passes=%d autoBuy=%s autoSkills=%s maxBalls=%d relicSlots=%d autoopen=%s AutoBuy->%s %s",
		tag, n, tostring(s.autoBuy), tostring(s.autoSkills), s.maxBalls, St.relicSlots(st, st.passes or {}), tostring((st.passes or {}).autoopen == true), tostring(okBuy), tostring(why)))
	return n, s
end

OWNS = false
local n1, s1 = report("NO PASSES  ", join(1001))
assert(n1 == 0 and not s1.autoBuy and not s1.autoSkills, "free player got a paid perk!")
OWNS = true
local n2, s2 = report("ALL PASSES ", join(1002))
assert(n2 == #Cfg.GamePasses and s2.autoBuy and s2.autoSkills, "buyer missing a pass")
assert(s2.autoOpen and not s1.autoOpen, "auto open pass")
-- v0.21: automation is earned free
assert(select(2, report("FREE ZONE 4 ", (function() OWNS = false return join(1010, { zoneVer = 2, zone = 4, bestZone = 4 }) end)())).autoBuy == false)
assert(select(2, report("FREE ZONE 5 ", join(1011, { zoneVer = 2, zone = 5, bestZone = 5 }))).autoBuy, "auto buy is free in zone 5")
assert(select(2, report("FREE ZONE 8 ", join(1012, { zoneVer = 2, zone = 8, bestZone = 8 }))).autoSkills, "auto skills are free in zone 8")
assert(select(2, report("FREE REBIRTH", join(1013, { zoneVer = 2, zone = 1, bestZone = 4, rebirths = 1 }))).autoBuy, "auto buy stays after a rebirth")
assert(select(2, report("FREE ASCEND ", join(1014, { zoneVer = 2, zone = 1, bestZone = 4, ascensions = 1 }))).autoOpen, "auto open is free after ascending")
OWNS = true
assert(s2.maxBalls == s1.maxBalls + 2, "+2 pickaxes pass")
-- the owner owns every pass (Roblox does this for creators); test mode hides them
local OWNER = Cfg.OwnerIds[1]
local n3 = report("OWNER NORMAL", join(OWNER))
assert(n3 == #Cfg.GamePasses)
local o = join(OWNER, { ownerTest = true })
local n4, s4 = report("OWNER TEST ", o)
assert(n4 == 0 and not s4.autoBuy, "test mode leaked a pass")
-- a stranger can't switch test mode on to dodge anything, and their flag is ignored
local n5 = report("STRANGER+FLAG", join(1003, { ownerTest = true }))
assert(n5 == #Cfg.GamePasses, "ownerTest flag must only work for the owner")
-- !testmode toggles and persists
o.say("!testmode")
print("after !testmode saved flag =", DSTORE["u_" .. OWNER].ownerTest)
local o2 = join(OWNER, { ownerTest = DSTORE["u_" .. OWNER].ownerTest })
o2.say("!resetme"); o2.say("!resetme")
local sv = DSTORE["u_" .. OWNER]
print("after !resetme: zone", sv.zone, "coins", sv.coins, "ownerTest", sv.ownerTest)
assert(sv.ownerTest == true and sv.zone == 1)
print("PASS GATING OK")
