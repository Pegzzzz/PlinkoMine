-- Films the real game code: simulated clock, real tweens, sound log. Appended before each scene.
SIM = 0
do local real = os; os = setmetatable({ clock = function() return SIM end }, { __index = real }) end
math.randomseed(SEED or 7)
Color3.fromHSV = function(h, s, v)
	h = (h % 1) * 6; local i = math.floor(h); local f = h - i
	local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
	local c = ({ { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } })[i % 6 + 1]
	return Color3.new(c[1], c[2], c[3])
end
function Color:ToHSV()
	local a, b = math.max(self.R, self.G, self.B), math.min(self.R, self.G, self.B); local d = a - b
	local h = d == 0 and 0 or a == self.R and ((self.G - self.B) / d) % 6 or a == self.G and (self.B - self.R) / d + 2 or (self.R - self.G) / d + 4
	return h / 6, a == 0 and 0 or d / a, a
end
-- scheduler on the simulated clock
local WAIT = {}
local function go(co, ...)
	local ok, w = coroutine.resume(co, ...)
	if not ok then print("CO", w) elseif coroutine.status(co) ~= "dead" then table.insert(WAIT, { co, SIM + math.max(w or 0, 1 / 240) }) end
	return co
end
task = { spawn = function(f, ...) return go(coroutine.create(f), ...) end, wait = function(t) coroutine.yield(t or 0); return t or 0 end }
task.defer = task.spawn
task.delay = function(t, f, ...) local a = { ... }; return go(coroutine.create(function() coroutine.yield(t); f(table.unpack(a)) end)) end
-- tweens
local TW = {}
TweenInfo = { new = function(d, style, dir) return { d = d or 1, s = style and style.Name or "Quad", r = dir and dir.Name or "Out" } end }
local function ease(s, r, k)
	local function f(x)
		if s == "Linear" then return x elseif s == "Back" then return x * x * (2.70158 * x - 1.70158) elseif s == "Sine" then return 1 - math.cos(x * math.pi / 2) elseif s == "Cubic" then return x ^ 3 end
		return x * x
	end
	if r == "In" then return f(k) elseif r == "InOut" then return k < .5 and f(k * 2) / 2 or 1 - f(2 - k * 2) / 2 end
	return 1 - f(1 - k)
end
local function mixv(a, b, k)
	if type(b) == "number" then return a + (b - a) * k end
	if rawget(b, "R") then return a:Lerp(b, k) end
	return UDim2.new(a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k)
end
rawset(TS, "Create", function(_, o, info, goal)
	return { Cancel = function() end, Completed = { Connect = function() end, Once = function() end, Wait = function() coroutine.yield(info.d) end }, Play = function()
		for k, v in goal do table.insert(TW, { o = o, k = k, a = rawget(o, k) or (k == "Rotation" or k:find("Transp")) and 0 or v, b = v, t = SIM, i = info }) end
	end }
end)
local function clock(dt)
	SIM += dt
	for i = #TW, 1, -1 do
		local w = TW[i]; local k = math.clamp((SIM - w.t) / math.max(w.i.d or 1, .001), 0, 1)
		w.o[w.k] = mixv(w.a, w.b, ease(w.i.s, w.i.r, k)); if k >= 1 then table.remove(TW, i) end
	end
	local due = {}
	for i = #WAIT, 1, -1 do if WAIT[i][2] <= SIM then table.insert(due, table.remove(WAIT, i)) end end
	for i = #due, 1, -1 do go(due[i][1]) end
end
-- the server's answer: every nugget that lands pays out
local st, board, ui = app.state, app.board, app.ui
FRAME, REC, LOG = 0, false, {}
app.sound = function(_, n, vol, pitch) if REC then print(string.format("#%.4f\t%s\t%.3f", FRAME / 60, n, pitch or 1)) end end
local ores = {}
app.queueHit = function(_, i, id) local p = board.pegs[i]; ores[id] = p and p.canMine and p.ore or 1 end
app.queueCollect = function(_, id, cart)
	local v = Config.Ores[ores[id] or 1].value * Config.Zones[st.zone].mult * (board.carts[cart].mult or 1) * (PAY or 1)
	v = math.max(1, math.floor(v)); st.coins += v
	COMBO = math.min(3, (COMBO or 1) + .01)
	board:showRewards({ { "c", id, v, false, COMBO, cart, math.random() < (SPECIAL or 0) and "gold" or nil } })
end
app.queueLand = function(_, cart, ids) st.coins += #ids * Config.Zones[st.zone].mult end
app.onFever = function() end; app.onGolemSmashed = function() end; app.queueGolemHit = function() end
app.active = function() return false end; app.skillRemaining = function() return 0 end
app.auto = false
board.flash = function() end; ui.showBanner = function() end; ui.toast = function() end
local shout = board.floatText
board.floatText = function(self, x, y, t, c, s) local num = t:find("^[%+%-]"); if num or math.random() < (SHOUT or .35) then shout(self, x, y, t, c, s) end end
function setup(z, tier, up, carts, pets)
	st.zone, st.bestZone, st.pick, st.digging, st.seed = z, math.max(z, 2), tier, false, SEED or 7
	for k in st.upgrades do st.upgrades[k] = up end
	st.relicEquip = {}; st.nuggetSkin = nil; for k = 1, 9 do st.carts[k] = carts end
	app.stats = Stats.derive(st, st.passes); app.stats.pickTier = tier; app.stats.autoDrop = true
	ui.bgZone = nil; ui:refresh(); board:setZone(z, (Config.Zones[z] or {}).world); board:setGolem(false, 0, 1); board:refreshOres(); board:refreshCarts()
	board.flashFrame.BackgroundTransparency = 1; ui.world.sky.BackgroundTransparency = 1
	board:setPets(pets or {}); ui.hint.Visible = false
	for _, t in board.texts do t.life = 0 end
end
function clean() -- only the board and the world, no menus
	ui.leftSide.Visible, ui.rightSide.Visible = false, false
	for _, f in board.feverFills do f.Parent.Visible = false end; board.feverLabel.Visible = false
	board.shadeTop.Visible = false
	if ui.boardEdge then ui.boardEdge.Transparency = 1 end
end
function warm(n, each) for i = 1, n do if each then each(i) end; clock(1 / 60); run(1, 1 / 60) end end
-- records n frames; speed < 1 = slow motion; each(i) may return extra numbers for the camera
function film(name, n, speed, each)
	REC = true
	for i = 1, n do
		local s = type(speed) == "function" and speed(i) or speed or 1
		local m = each and each(i, s) or {}
		clock(s / 60); run(1, s / 60); FRAME += 1; m.coins = st.coins
		local o = {}
		for _, g in guis do table.insert(o, dump(g)) end
		local mm = {}; for k, v in m do table.insert(mm, '"' .. k .. '":' .. js(v)) end
		print("@" .. name .. "\t{" .. table.concat(mm, ",") .. "}\t[" .. table.concat(o, ",") .. "]")
	end
	REC = false
end
