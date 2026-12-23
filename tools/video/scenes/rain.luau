-- the downpour
PAY, SPECIAL = 3, .02
setup(5, 6, 22, 45, { st.pets[5], st.pets[9], st.pets[13] }); clean(); st.coins = 1200; app.stats.pickTier = 4
local kinds = { "rain", "rain", "rain", "star", "tnt", "rain" }; local tiers = { 0, 2, 3, 4, 5, 6, 7 }
local function pour(i)
	for _ = 1, i % 2 == 0 and 2 or 1 do
		if #board.picks < 62 then
			app.stats.pickTier = tiers[math.random(#tiers)]
			local p = board:spawnPick(336 + (math.random() - .5) * 150, kinds[math.random(#kinds)], -30 - math.random() * 60); p.vx = (math.random() - .5) * 420; p.energy = 9; p.tier = 4
		end
	end
	app.stats.pickTier = 4
end
warm(26, pour)
film("rain", 226, 1, function(i) pour(i); return {} end)
