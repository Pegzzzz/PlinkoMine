-- MAGMA MIKE: 5 beats of beating, then he pops
PAY, SHOUT = 2, .12
setup(7, 7, 24, 40, { st.pets[2], st.pets[8], st.pets[14] }); clean(); st.digging = true; app.stats.golemDamage = 900
warm(20); board:setGolem(true, 58000, 58000); board.bossNext = .55; board.texts = board.texts
board.pegActive = (function(f) return f end)(board.pegActive)
local function atk(i) if i % 3 == 0 and #board.picks < 34 then local p = board:spawnPick(336 + (math.random() - .5) * 120, math.random() < .16 and "tnt" or "rain", 10); p.vx = (math.random() - .5) * 200; p.energy = 9 end end
film("boss", 230, function(i) return i > 141 and i < 159 and .3 or 1 end, function(i)
	if i < 140 then atk(i) end
	local g = board.golem
	if i == 58 then board:meteorShower(6) end
	if i == 86 or i == 128 then board:useSkill("punch"); app:sound("boom") end
	if i == 100 then board:meteorShower(9) end
	if i < 141 then g.hp = math.max(g.hp, 58000 * (1 - (i / 141) ^ 1.1) * .98 + 60); if i > 30 and g.hp > 58000 * (1 - (i / 141) ^ 1.4) then g.hp = 58000 * (1 - (i / 141) ^ 1.4) end; board:paintGolem() end
	if i == 141 then
		for _, t in board.texts do t.life = 0 end
		board:showRewards({ { "golem", 7, 5400 } }); board:cashRain(8.2e6); app:sound("bossdown"); board:explode({ dead = false }, 336, 274, 150)
	end
	return { hp = g.hp / 58000, dead = i >= 141 and 1 or 0 }
end)
