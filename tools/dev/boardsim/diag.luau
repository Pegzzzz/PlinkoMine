local Config = require({ __module = "Config" })
local Stats = require({ __module = "Stats" })
local Mine = require({ __module = "Mine" })
local Board = require({ __module = "Board" })
local data = { coins = 0, gems = 0, upgrades = {}, perks = {}, rebirths = 0, level = 1, xp = 0, skins = { classic = true }, zone = 1, bestZone = 1, pick = 0, carts = {}, digging = false, seed = 12345, runCoins = 0, skin = "classic", skillLevels = {} }
for _, u in Config.Upgrades do data.upgrades[u.id] = 0 end
for _, p in Config.Perks do data.perks[p.id] = 0 end
for k = 1, Config.Board.Carts do data.carts[k] = 0 end
data.upgrades.durability = 30
local app = { auto = true, state = data }
app.stats = Stats.derive(data, {}); app.stats.autoDrop = true; app.stats.maxBalls = 1
function app:active() return false end
function app:sound() end
function app:onCartTap() end
local hits, land, coll, drops = 0, {}, {}, 0
for k = 1, Config.Board.Carts do land[k] = 0; coll[k] = 0 end
function app:queueHit() hits += 1 end
function app:queueCollect(id, cart) coll[cart] += 1 end
function app:queueLand(cart) land[cart] += 1 end
function app:queueGolemHit() end
local board = Board.new(Instance.new("Frame"), app)
board:setZone(1); board:refreshOres(false); board:refreshCarts()
local t = 0
local orig = board.spawnPick
board.spawnPick = function(self, ...) drops += 1; return orig(self, ...) end
while t < 600 do
	board.aimX = Mine.CX + (math.random() - 0.5) * 2 * Config.Board.DropSpread
	board:update(1 / 30); t += 1 / 30
end
print("drops", drops, "hits/drop", string.format("%.2f", hits / drops), "drops/min", drops / 10)
local a, b = {}, {}
for k = 1, Config.Board.Carts do table.insert(a, land[k]); table.insert(b, coll[k]) end
print("land", table.concat(a, " "))
print("nuggets", table.concat(b, " "))
