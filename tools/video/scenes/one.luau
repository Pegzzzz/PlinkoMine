-- one lonely pickaxe, slow motion, then the payout: 1 coin
SHOUT = 1
setup(1, 0, 0, 0); st.upgrades.veins = 2; app.stats.veins = 2; board:refreshOres(); clean(); board.shadeTop.Visible = true; st.coins = 0
app.queueCollect = function() end
warm(30)
local b = board:spawnPick(330, "rain"); b.energy = 99; b.vx = 12
local lx, ly = b.x, b.y
app.queueLand = function(_, cart) st.coins = 1; board:floatText(require({ __module = "Mine" }).cartX(cart), 600, "+1 COIN", Color3.fromRGB(255, 220, 60), 22) end
board.landPick = function(self, p) p.dead = true; local c = require({ __module = "Mine" }).cartAt(p.x); self:bumpCart(c, .4); self.app:queueLand(c, p.ids); self.app:sound("nugget") end
film("one", 226, function(i) return b.dead and 1 or i < 110 and 1.3 or 1.3 end, function() if not b.dead then lx, ly = b.x, b.y end return { x = lx, y = ly, land = b.dead and 1 or 0 } end)
