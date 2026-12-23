SHOUT = .1
PAY, SPECIAL = 5, .01
local L = { { 9, 5 }, { 16, 9 }, { 4, 4 }, { 8, 7 }, { 3, 3 }, { 15, 8 }, { 6, 6 }, { 14, 11 }, { 18, 10 }, { 13, 12 }, { 17, 13 }, { 20, 9 } }
for n, c in L do
	setup(c[1], c[2], 24, 20 + n * 5, { st.pets[n + 2], st.pets[n + 9], st.pets[n + 16] }); clean()
	app.stats.maxBalls = 16; app.stats.dropInterval = .06; app.auto = true
	warm(60); film("worlds", n <= 4 and 29 or 15, 1, function() return { n = n, zone = c[1] } end)
end
