PRESET = { coins = 0, gems = 0, keys = 0, zone = 1, bestZone = 1, upgrades = {}, perks = {}, carts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
MAIN()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local Cfg = require(RS.Shared.Config)
local St = require(RS.Shared.Stats)
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 12345); rawset(plr, "DisplayName", "Tester"); rawset(plr, "Parent", Players)
rawset(plr, "IsInGroup", function() return true end)
rawset(plr, "IsFriendsWith", function() return true end)
Players.PlayerAdded:Fire(plr)
Players.GetPlayerByUserId = function(_, id) return plr end
local function inv(name, ...)
	local r = table.pack(pcall(R[name].OnServerInvoke, plr, ...))
	if not r[1] then print("INVOKE ERROR", name, r[2]) end
	return r[2], r[3]
end
inv("GetInit")
local D = PRESET
print("flakes start", inv("GetInit").state.flakes, "frost active", Cfg.frostfallActive(os.time()))
-- frost crate
print("open no flakes", inv("OpenCrate", "frost", 1))
D.flakes = 130
advance(2)
local ok, res = inv("OpenCrate", "frost", 5)
local ev = 0
for _, r in res or {} do if St.relicById[r.id].event then ev += 1 end end
print("frost x5", ok, #(res or {}), "event relics", ev, "flakes left", D.flakes, "gems", D.gems)
-- stats over many crates
local cnt, tot = {}, 0
for i = 1, 4000 do
	local id = St.rollRelic(St.crateLuck(St.crateById("frost"), D, {}), math.random(), math.random(), "frostfall", 3)
	cnt[id] = (cnt[id] or 0) + 1; tot += 1
end
local evc = 0 for id, n in cnt do if St.relicById[id].event then evc += n end end
print("frost event share", evc / tot)
-- normal crates never give event relics
local bad = 0
for i = 1, 20000 do local id = St.rollRelic(50, math.random(), math.random(), nil) if St.relicById[id].event then bad += 1 end end
print("event relic from normal crate", bad)
-- snow shower
for i = 1, 200 do advance(1); pump() end
print("group claim (GroupId 0)", inv("ClaimGroup", "claim"))
print("seen", inv("ClaimGroup", "seen"), D.seenUpdate)
print("bad args", pcall(R.ClaimGroup.OnServerInvoke, plr, 123), pcall(R.EventClick.OnServerInvoke, plr, "x"))
local snows = {}
for _, f in fired do if f[1] == "WorldEvent" and f[2] == "snow" then table.insert(snows, f) end end
print("snow showers fired", #snows)
if #snows > 0 then
	local last = snows[#snows]
	local f0 = D.flakes
	for k = 1, 5 do advance(0.2); local r = inv("EventClick", last[3]); print("catch", k, r and r.flakes, r and r.done) end
	print("flakes gained", D.flakes - f0)
end
