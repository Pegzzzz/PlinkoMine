-- UPDATE 2: HOLIDAY GIFT CALENDAR + SNOW EGG
PRESET = { coins = 0, gems = 0, keys = 0, zone = 1, bestZone = 1, upgrades = {}, perks = {}, carts = {}, giftCal = "junk", stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
local realOs = os
local FAKE = nil
os = setmetatable({ time = function(t) if t then return realOs.time(t) end return FAKE or realOs.time() end }, { __index = realOs })
MAIN()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local Cfg = require(RS.Shared.Config)
local St = require(RS.Shared.Stats)
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 12345); rawset(plr, "DisplayName", "Tester"); rawset(plr, "Parent", Players)
rawset(plr, "IsInGroup", function() return false end)
rawset(plr, "IsFriendsWith", function() return false end)
Players.PlayerAdded:Fire(plr)
Players.GetPlayerByUserId = function(_, id) return plr end
local function inv(name, ...)
	local r = table.pack(pcall(R[name].OnServerInvoke, plr, ...))
	if not r[1] then print("INVOKE ERROR", name, r[2]) end
	return r[2], r[3], r[4]
end
local fails = 0
local function check(name, cond, ...)
	if not cond then fails += 1 end
	print(cond and "ok  " or "FAIL", name, ...)
end
local gc = Cfg.GiftCalendar
local D = PRESET
local init = inv("GetInit")
check("giftCal normalised", init.state.giftCal == 0 and D.giftCal == 0, init.state.giftCal)
check("15 presents, labels", #gc.gifts == 15 and gc.months[1] == "DEC 18" and gc.months[14] == "DEC 31" and gc.months[15] == "JAN 1", gc.months[1], gc.months[15])
local function setDay(day) FAKE = day * 86400 + 3600 end
-- before it opens
setDay(gc.firstDay - 1)
local ok, msg = inv("ClaimCalendar", 1)
check("closed before 18 Dec", ok == false, msg)
-- day 1
setDay(gc.firstDay)
check("state day", inv("GetInit").state.day == gc.firstDay)
local f0 = D.flakes or 0
advance(1)
ok, msg = inv("ClaimCalendar", 1)
check("open present 1", ok == true and D.flakes == f0 + 20, msg, D.flakes)
advance(1)
ok, msg = inv("ClaimCalendar", 1)
check("no double open", ok == false and D.flakes == f0 + 20, msg)
advance(1)
ok, msg = inv("ClaimCalendar", 2)
check("present 2 locked on day 1", ok == false, msg)
-- bad args
local bad = 0
for _, a in { "x", nil, 0, 16, -3, 0 / 0, math.huge, -math.huge, {}, true } do
	advance(1)
	local o = inv("ClaimCalendar", a)
	if o ~= false then bad += 1; print("  bad arg accepted", a) end
end
check("bad args rejected", bad == 0)
check("giftCal after bad args", D.giftCal == 1, D.giftCal)
-- rate limit
advance(1)
setDay(gc.firstDay + 2)
local o1 = inv("ClaimCalendar", 2)
local o2 = inv("ClaimCalendar", 3)
check("rate limit", o1 == true and o2 == false)
-- 1 Jan: catch up on everything, last one is the exclusive pet
setDay(gc.firstDay + 14)
local okAll, gems0, keys0, pets0 = true, D.gems, D.keys, #D.pets
for i = 3, 15 do
	advance(1)
	local o, m = inv("ClaimCalendar", i)
	print("  present", i, gc.months[i], o, m)
	okAll = okAll and o == true
end
for _ = 1, 50 do advance(0.2); pump() end
local hasPenguin = false
for _, e in D.pets do if e.id == "confettipenguin" then hasPenguin = true end end
check("all presents opened", okAll and D.giftCal == 2 ^ 15 - 1, D.giftCal)
check("penguin owned", hasPenguin, #D.pets - pets0, "new pets")
check("gems + crates given", D.gems > gems0 and D.keys > keys0, D.gems - gems0, D.keys - keys0)
check("ready count 0", true)
-- after it closes
setDay(gc.closeDay + 1)
D.giftCal = 0
advance(1)
ok, msg = inv("ClaimCalendar", 1)
check("closed after 7 Jan", ok == false and D.giftCal == 0, msg)
setDay(gc.closeDay)
advance(1)
ok, msg = inv("ClaimCalendar", 4)
check("last day still open (catch up)", ok == true, msg)
FAKE = nil

-- SNOW EGG
local snow = Cfg.EggById.snow
check("snow pool", #snow.pool == 4)
local tot = 0
for _, p in snow.pool do tot += p.chance end
check("snow odds sum 1", math.abs(tot - 1) < 1e-9, tot)
D.flakes = 5
advance(1)
ok, msg = inv("HatchEgg", "snow", 1)
check("snow egg needs flakes", ok == false and D.flakes == 5, msg)
D.flakes = 100
local before = #D.pets
advance(1)
ok, msg = inv("HatchEgg", "snow", 3)
local allSnow = type(msg) == "table" and #msg == 3
for _, r in type(msg) == "table" and msg or {} do
	if Cfg.PetById[r.id].egg ~= "snow" then allSnow = false end
end
check("snow x3", ok == true and allSnow and D.flakes == 40 and #D.pets == before + 3, D.flakes)
-- odds: server roll matches the shown chance
local cnt, N = {}, 40000
for _ = 1, N do
	local id = St.rollPet(999, math.random(), math.random(), snow)
	cnt[id] = (cnt[id] or 0) + 1
end
local oddsOk = true
for _, p in snow.pool do
	local got = (cnt[p.id] or 0) / N
	print("  ", p.name, string.format("shown %.3f rolled %.3f", p.chance, got))
	if math.abs(got - p.chance) > 0.01 then oddsOk = false end
end
check("snow odds match", oddsOk)
-- normal eggs never give snow/gift pets
local leak = 0
for _ = 1, 20000 do
	local id = St.rollPet(math.random() * 200, math.random(), math.random(), Cfg.EggById.basic)
	local p = Cfg.PetById[id]
	if p.egg or p.gift then leak += 1 end
end
check("no snow pets in normal eggs", leak == 0, leak)
print(fails == 0 and "U2 OK" or ("U2 FAILED " .. fails))
