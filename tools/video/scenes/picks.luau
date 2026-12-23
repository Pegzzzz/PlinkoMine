-- same mine, better and better pickaxes (the big hero pickaxe is added in the edit)
PAY = 10
for n, c in { { 1, 0 }, { 2, 2 }, { 4, 3 }, { 7, 4 }, { 14, 7 }, { 11, 10 }, { 21, 14 } } do
	setup(c[1], c[2], n * 5, n * 11); clean()
	app.stats.maxBalls = 6 + n * 2; app.stats.dropInterval = .07; app.auto = true
	warm(45); film("picks", n == 7 and 57 or 28, 1, function() return { n = n } end)
end
