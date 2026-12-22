-- v0.19: a save from the 13-cart board must come out as 9 carts without losing a level that matters
PRESET = { coins = 5e6, gems = 900, keys = 0, zone = 7, bestZone = 7, zoneVer = 2, rebirths = 3, upgrades = {}, perks = {}, carts = { 30, 5, 9, 11, 2, 7, 40, 8, 3, 12, 6, 4, 25 }, receipts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
game:GetService("RunService").IsStudio = function() return false end
MAIN()
local Players = game:GetService("Players")
local plr = newInst("Player", "P42")
rawset(plr, "UserId", 42); rawset(plr, "DisplayName", "P"); rawset(plr, "Parent", Players)
rawset(plr, "Chatted", { Connect = function() end })
rawset(plr, "Kick", function(_, m) print("KICK", m) end)
Players.PlayerAdded:Fire(plr)
Players.PlayerRemoving:Fire(plr)
local d = DSTORE.u_42
local got = table.concat(d.carts, ",")
print("carts", got, #d.carts)
assert(got == "30,9,11,7,40,8,12,6,25", got)
print("CARTS OK")
