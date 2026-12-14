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

local function dump(name) local st = inv("GetInit").state; local f = "return " .. ser(st); print("DUMP_" .. name .. " " .. f) end
dump("new")
D.zone = 21; D.bestZone = 21; D.ascensions = 3; D.coins = 1e29; D.gems = 1e7; D.level = 400; D.finalKills = 4; D.extraPetSlots = 1
D.upgrades = {}; for _, u in Cfg.Upgrades do D.upgrades[u.id] = u.max + 7 end
D.bp.pts = 3000; D.bp.premium = true; D.passes = nil
D.pets = {}; for i, p in Cfg.Pets do table.insert(D.pets, { u = i, id = p.id, t = (i % 3) + 1, sh = i % 5 == 0 or nil }) end
D.petEquip = { 1, 2, 3, 4, 5, 6, 30, 33 }; D.petUid = 100
D.relicEquip = { "galaxy", "katana", "bolt" }; D.relics = { galaxy = 6, katana = 3, bolt = 1, n_duck = 2 }; D.nuggetSkin = "n_duck"
D.digging = true; D.golemHp = 1e20
dump("end")
