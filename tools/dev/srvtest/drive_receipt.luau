PRESET = { coins = 0, gems = 0, keys = 0, zone = 3, bestZone = 3, upgrades = {}, perks = {}, carts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
game:GetService("RunService").IsStudio = function() return false end -- behave like a live server
MAIN()
local Players = game:GetService("Players")
local Cfg = require(game:GetService("ReplicatedStorage").Shared.Config)
local MSp = game:GetService("MarketplaceService")
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 12345); rawset(plr, "DisplayName", "Tester"); rawset(plr, "Parent", Players)
Players.PlayerAdded:Fire(plr)
Players.GetPlayerByUserId = function(_, id) return plr end
local D = PRESET
local gemsId
for _, p in Cfg.Products do if p.key == "gems" then gemsId = p.id end end
local function buy(pid) local ok, r = pcall(MSp.ProcessReceipt, { PlayerId = 12345, ProductId = gemsId, PurchaseId = pid }); return ok and r or ("ERR " .. tostring(r)) end
local g0 = D.gems
print("buy 1", buy("A"), "gems +", D.gems - g0, "saved receipt", DSTORE.u_12345 and table.find(DSTORE.u_12345.receipts, "A") ~= nil)
local g1 = D.gems
print("same receipt again", buy("A"), "gems +", D.gems - g1)
-- DataStore down: purchase must not be confirmed
warn = function() end
local tw = task.wait; task.wait = function() end
local st = game:GetService("DataStoreService"):GetDataStore("x")
local orig = st.UpdateAsync
st.UpdateAsync = function() error("503 DataStore down") end
local g2 = D.gems
print("store down", buy("B"), "gems +", D.gems - g2)
st.UpdateAsync = orig
local g3 = D.gems
print("retry after recovery", buy("B"), "gems + (no double grant)", D.gems - g3)
