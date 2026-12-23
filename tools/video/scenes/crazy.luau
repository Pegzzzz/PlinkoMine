-- everything at once, three times
SHOUT = .15
PAY, SPECIAL = 60, .05
for n, c in { { 14, 11, 1 }, { 11, 9, 2 }, { 21, 14, 3 } } do
	setup(c[1], c[2], 32, 85, { st.pets[13], st.pets[19], st.pets[23], st.pets[24] }); clean()
	board:startFever(9); board.flashFrame.BackgroundTransparency = 1
	local function mad(i) if #board.picks < 55 then local p = board:spawnPick(336 + (math.random() - .5) * 150, math.random() < .12 and "tnt" or math.random() < .2 and "star" or "rain", -10); p.vx = (math.random() - .5) * 420; p.energy = 9; p.tier = 4 end if i % 26 == 5 then board:meteorShower(3) end end
	board.meteors = {}; warm(40, mad)
	if n == 3 then board:spawnGiant() end
	film("crazy", n < 3 and 29 or 58, 1, function(i) mad(i); return { n = n } end)
end
