-- v0.20: goals (permanent boosts, endless steps, no double claims) and AUTO BUY leaving minecarts alone
PRESET = { coins = 1e6, gems = 0, keys = 0, zone = 3, bestZone = 3, upgrades = {}, perks = { robo = 1 }, carts = {}, receipts = {}, claimed = { hauls_1 = true }, stats = { chests = 0, golems = 200, hauls = 0, skills = 0, fevers = 0 } }
MAIN()
local R = game:GetService("ReplicatedStorage").Remotes
local Cfg = require(game:GetService("ReplicatedStorage").Shared.Config)
local St = require(game:GetService("ReplicatedStorage").Shared.Stats)
local Players, MPS = game:GetService("Players"), game:GetService("MarketplaceService")
MPS.UserOwnsGamePassAsync = function() return true end
local function copy(t) local o = {} for k, v in t do o[k] = type(v) == "table" and copy(v) or v end return o end
DSTORE["u_77"] = copy(PRESET)
local plr = newInst("Player", "P77")
rawset(plr, "UserId", 77); rawset(plr, "DisplayName", "P"); rawset(plr, "Parent", Players)
rawset(plr, "Chatted", { Connect = function() end }); rawset(plr, "Kick", function(_, m) print("KICK", m) end)
Players.GetPlayerByUserId = function() return plr end
Players.PlayerAdded:Fire(plr); pump()
local function inv(n, ...) local r = table.pack(pcall(R[n].OnServerInvoke, plr, ...)); assert(r[1], tostring(r[2])); return r[2], r[3] end
local function state() return inv("GetInit").state end
local before = St.goalTotals(state())
assert(math.abs(before.coins - Cfg.GoalBoost.coins) < 1e-9, "old claims must count")
local g0 = state().gems
local dmg0 = St.derive(state(), {}).golemDamage
local ok, res = inv("ClaimGoal", "golems")
assert(ok and res.steps == 5, "200 bosses = 1,3,10,30 + endless 90: got " .. tostring(ok and res.steps or res))
assert(state().gems == g0 + res.gems and res.gems > 0, "gems paid")
assert(math.abs(St.derive(state(), {}).golemDamage / dmg0 - (1 + 5 * Cfg.GoalBoost.golem)) < 1e-6, "boss damage boost")
assert(select(1, inv("ClaimGoal", "golems")) == false, "double claim")
for _, bad in { "nope", 5, {}, "golems_1", 0 / 0 } do assert(select(1, inv("ClaimGoal", bad)) == false, "bad input") end
assert(select(1, inv("ClaimGoal", nil)) == false)
-- auto buy
local function carts() local n = 0 for _, v in state().carts or {} do n += v end return n end
local c0 = carts()
local ok2, why = inv("AutoBuy"); assert(ok2, tostring(why)); assert(carts() == c0, "AUTO UPGRADES bought minecarts")
for _, bad in { "x", 1, {} } do inv("AutoBuy", bad); assert(carts() == c0, "only true may buy carts") end
assert(next(state().upgrades) ~= nil, "bought no upgrades")
inv("AutoBuy", true)
print("carts after switch on:", carts(), "coins left", state().coins)
print("GOALS OK")
