PRESET = { coins = 1000, gems = 50, keys = 0, zone = 3, bestZone = 3, upgrades = {}, perks = {}, carts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
MAIN()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 12345); rawset(plr, "DisplayName", "Tester"); rawset(plr, "Parent", Players)
Players.PlayerAdded:Fire(plr)
Players.GetPlayerByUserId = function(_, id) return plr end
R.GetInit.OnServerInvoke(plr)
local D = PRESET
local bad = { nil, 0/0, math.huge, -math.huge, -1, 0, 1e308, 2.5, "x", "", "coins", true, {}, { 1, 2 }, { x = 1 }, 1, 3, 30, 1000, function() end }
local NB = 20
local errors = 0
local function snapshot() return { coins = D.coins, gems = D.gems, keys = D.keys or 0, stardust = D.stardust or 0, zone = D.zone } end
local start = snapshot()
local names = {}
for name, inst in rawget(R, "_children") do table.insert(names, name) end
table.sort(names)
for _, name in names do
	local inst = R[name]
	for i = 1, NB do
		for j = 1, 4 do
			local a, b = bad[i], bad[((i + j * 7) % NB) + 1]
			advance(0.7)
			local ok, err
			if rawget(inst, "OnServerInvoke") then
				ok, err = pcall(inst.OnServerInvoke, plr, a, b)
			elseif rawget(inst, "OnServerEvent") then
				ok, err = pcall(inst.OnServerEvent.Fire, inst.OnServerEvent, plr, a, b)
			else
				ok = true
			end
			if not ok then
				errors += 1
				if errors <= 25 then print("ERROR", name, tostring(a), tostring(b), err) end
			end
			if D.coins ~= D.coins or D.gems ~= D.gems or D.coins == math.huge or D.gems == math.huge or (D.coins or 0) < 0 or (D.gems or 0) < 0 then
				print("BROKEN CURRENCY after", name, tostring(a), tostring(b), D.coins, D.gems)
				D.coins = 1000; D.gems = 50
			end
		end
	end
end
local fin = snapshot()
for k, v in fin do print("delta", k, start[k], "->", v) end
print("fuzz errors", errors)
