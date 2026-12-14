PRESET = { coins = 0, gems = 0, keys = 0, zone = 1, bestZone = 1, upgrades = {}, perks = {}, carts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
MAIN()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local Cfg = require(RS.Shared.Config)
local St = require(RS.Shared.Stats)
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
print("autoBest state", inv("GetInit").state.autoBest)
D.zone = 9; D.bestZone = 9; D.gems = 1e6; D.coins = 1e15; D.stardust = 1e5
for i = 1, 6 do advance(2); inv("OpenCrate", "gem", 5) end
local function eqStr() local t = {} for _, id in D.relicEquip do table.insert(t, id .. "=" .. string.format("%.2f", St.relicBonus(id, D.relics[id], (D.shiny or {})[id]))) end return table.concat(t, " ") end
print("gear equipped", #D.relicEquip, eqStr())
-- check it's truly the best
local best = 0 for id, c in D.relics do local r = St.relicById[id] if r and r.kind ~= "nugget" and c > 0 then best = math.max(best, St.relicBonus(id, c, (D.shiny or {})[id])) end end
print("max owned gear", best, "nugget", D.nuggetSkin)
for i = 1, 4 do advance(2); inv("HatchEgg", "basic", 3) end
print("pets", #D.pets, "equipped", #D.petEquip)
-- manual equip turns it off
local first = D.relicEquip[1]
inv("EquipRelic", first)
print("after manual unequip autoBest", D.autoBest, "#gear", #D.relicEquip)
advance(2); inv("OpenCrate", "gem", 5)
print("auto off -> still", #D.relicEquip)
print("toggle on", inv("PetAction", "autobest", true), "#gear", #D.relicEquip)
-- multi spin
D.spins = 4; D.spinMark = os.time()
for _, n in { 5, 3, 1, 7 } do
	advance(2)
	local ok, res = inv("Spin", n)
	print("spin", n, ok, type(res) == "table" and #res.all or res, type(res) == "table" and res.text or "", "spins left", D.spins)
end
advance(1300)
local ok, res = inv("Spin", 2)
print("after wait", ok, type(res) == "table" and #res.all or res)
