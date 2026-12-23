-- the real menus: every click is a real upgrade
PAY = 40
setup(4, 3, 3, 5, { st.pets[1], st.pets[4] }); st.bestZone, st.level = 6, 38; st.coins = 48000; st.gems = 1240; st.stardust = 0
ui.eqHas = false; ui:show("shop"); ui:show("carts"); ui:show("shop"); ui:show("pets")
local order = { "durability", "veins", "prospect", "balls", "speed", "grinder", "haul" }
app.stats.maxBalls = 9; app.stats.dropInterval = .09; app.auto = true
warm(50); ui:refresh()
local G, F = require({ __module = "Glyph" }), require({ __module = "Format" })
local heads = {}
for _, l in { "coinsLabel", "gemsLabel", "dustLabel" } do local L = ui[l]; for _, c in L:GetChildren() do if c.ClassName == "Frame" then c.Visible = false end end; heads[l] = G.label({ Parent = L, AnchorPoint = Vector2.new(0, .5), Position = UDim2.fromScale(0, .5), Height = l == "coinsLabel" and 44 or 27 }) end
function money() heads.coinsLabel:set(F.num(st.coins), Color3.fromRGB(255, 212, 80)); heads.gemsLabel:set(F.num(st.gems), Color3.fromRGB(255, 120, 230)); heads.dustLabel:set("0", Color3.fromRGB(255, 240, 150)); for l in heads do ui[l].TextTransparency = 1 end end
local Style = require({ __module = "Style" })
film("shop", 114, 1, function(i)
	local out = { row = 0, click = 0 }
	local k = math.floor((i - 1) / 7); local id = order[k % 5 + 1]
	if i % 7 == 1 and i > 6 then
		st.upgrades[id] += 3; out.click = 1
		app:sound("click"); app:sound("buy", 0, 1 + k * .035)
		app.stats = Stats.derive(st, st.passes); app.stats.maxBalls = 9 + k // 2; app.stats.dropInterval = .08; app.stats.autoDrop = true
		board:refreshOres(true); if k % 3 == 0 then for c = 1, 9 do st.carts[c] += 6 end; board:refreshCarts() end
		ui:refresh(); ui:pulseCoins()
		local r = ui.rows[id]; if r then r.btn.BackgroundTransparency = .5; r.val.TextColor3 = Color3.fromRGB(255, 255, 255); task.delay(.09, function() r.btn.BackgroundTransparency = 0 end) end
	end
	st.coins = math.floor(st.coins * 1.045)
	money()
	out.row = k % 5
	return out
end)
