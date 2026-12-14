PRESET = { coins = 0, gems = 0, zone = 1, bestZone = 1, upgrades = {}, perks = {}, carts = {}, stats = {} }
local St = require(SHARED.Stats)
print(St.oddsLine(15)); print(St.oddsLine(60)); print(St.wheelOddsLine())
local o = St.rarityOdds(15); local t = 0 for _, v in o do t += v end print("sum", t)
