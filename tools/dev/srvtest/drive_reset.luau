PRESET = { coins = 5e6, gems = 900, keys = 0, zone = 7, bestZone = 7, rebirths = 3, upgrades = {}, perks = {}, carts = {}, receipts = { "R1" }, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
game:GetService("RunService").IsStudio = function() return false end
MAIN()
local Players = game:GetService("Players")
local function mk(uid)
	local plr = newInst("Player", "P" .. uid)
	local handlers = {}
	rawset(plr, "UserId", uid); rawset(plr, "DisplayName", "P"); rawset(plr, "Parent", Players)
	rawset(plr, "Chatted", { Connect = function(_, f) table.insert(handlers, f) end })
	rawset(plr, "Kick", function(_, m) print("KICK", m) end)
	rawset(plr, "say", function(m) for _, f in handlers do f(m) end end)
	return plr
end
local stranger = mk(42)
Players.PlayerAdded:Fire(stranger)
stranger.say("!resetme"); stranger.say("!resetme")
print("stranger data untouched", PRESET.coins)
local owner = mk(5093315778)
Players.PlayerAdded:Fire(owner)
owner.say("!resetme")
owner.say("!resetme")
local saved = DSTORE.u_5093315778
print("owner saved", saved and saved.coins, saved and saved.zone, saved and saved.rebirths, "receipts kept", saved and table.concat(saved.receipts, ","), "lock", saved and saved.lock)
