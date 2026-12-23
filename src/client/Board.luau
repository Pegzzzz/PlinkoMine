-- The mine board. Pickaxes fall through a triangle of round ores. Ores never
-- break: every hit knocks a nugget loose that drops into the minecart below it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Mine = require(Shared.Mine)
local Format = require(Shared.Format)
local Stats = require(Shared.Stats)
local Style = require(script.Parent.Style)

local make = Style.make
local lighten, darken = Style.lighten, Style.darken
local C = Color3.fromRGB

local B = Config.Board
local W, H = B.W, B.H
local PR = B.PickRadius
local PEGR = B.PegRadius
local PICK = 38 -- drawn a bit bigger than its hit circle
local RIG, RIG_Y = 96, 30 -- the drop rig over the board
local NR = B.NuggetSize / 2
local LANE = Mine.LANE
local GS = B.BossSize
local CX = Mine.CX
local LAST_ROW_Y = B.Top + (B.Rows - 1) * B.RowGap
local MAX_PARTICLES = 150
local ROW_PITCH = {}
do
	local penta = { 0, 2, 4, 7, 9 }
	for r = 0, 11 do
		-- top rows high, bottom rows low
		local k = math.floor((11 - r) * 8 / 11 + 0.5)
		local semis = penta[k % 5 + 1] + 12 * (k // 5) - 7
		ROW_PITCH[r + 1] = 2 ^ (semis / 12)
	end
end
local MAX_RINGS = 9
local MAX_TEXTS = 12
local MAX_ZAPS = 4
local DRILL_COLOR = C(90, 222, 255)
local TNT_COLOR = C(255, 80, 60)
local GOLD = Style.Colors.gold
-- glow behind the pickaxe, by tier
local TIER_GLOW = {
	C(200, 160, 100), C(180, 180, 190), C(230, 230, 240), C(255, 220, 60), C(80, 240, 240), C(200, 130, 255),
	C(255, 160, 40), C(255, 80, 220), C(60, 255, 200), C(255, 120, 200), C(255, 60, 40), C(255, 255, 255),
	C(170, 60, 255), C(255, 200, 80), C(255, 140, 230),
}

local Board = {}
Board.__index = Board

function Board.new(container, app)
	local self = setmetatable({}, Board)
	self.app = app
	self.container = container
	self.rng = Random.new()
	self.picks = {}
	self.nuggets = {}
	self.pickPool = {}
	self.nuggetPool = {}
	self.particles = {}
	self.particlePool = {}
	self.texts = {}
	self.textPool = {}
	self.rings = {}
	self.ringPool = {}
	self.meteors = {}
	self.dropCount = 0
	self.fever = false
	self.feverP = 0
	self.nextId = 0
	self.dropTimer = 0
	self.normalCount = 0
	self.aimX = W / 2
	self.holding = false
	self.shake = 0
	self.tntCharges = 0
	self.trailT = 0
	self.ambientT = 0
	self.time = 0
	self.comboValue = 1
	self.comboShow = 0
	self.lastHardText = 0
	self.zone = 0
	self.golem = { alive = false, hp = 0, max = 1 }
	self.chest = nil

	container.ClipsDescendants = true
	local world = make("Frame", { Name = "World", Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = container })
	self.world = world
	-- v0.19: the zone scene fills the whole screen behind the board (World.luau); the board itself is
	-- tinted glass, darker in the middle so the ores stand out
	self.shadeTop = make("Frame", { Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0, Parent = world })
	self.skyGradient = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(C(60, 20, 120), C(10, 4, 30)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.45, 0.24), NumberSequenceKeypoint.new(1, 0.36) }),
		Parent = self.shadeTop,
	})
	-- big slow colour blobs drifting around (lava-lamp aurora)
	self.blobs = {}
	for k = 1, 4 do
		local f = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(420, 420), ImageTransparency = 0.88, Parent = world }, C(255, 255, 255))
		table.insert(self.blobs, { f = f, ph = k * 1.7, sp = 0.13 + k * 0.04, hueOff = k * 0.17 })
	end
	-- big soft spotlight behind the triangle
	self.spot = Style.glow({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CX, B.Top + (B.Rows - 1) * B.RowGap * 0.6),
		Size = UDim2.fromOffset(W * 1.1, H * 0.95),
		ImageTransparency = 0.82,
		Parent = world,
	}, C(200, 120, 255))
	self.flashFrame = make("Frame", { Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 9, Parent = world })
	self.rushOverlay = make("Frame", { Size = UDim2.fromOffset(W, H), BackgroundColor3 = GOLD, BackgroundTransparency = 1, ZIndex = 8, Parent = world })

	local function layer(name, z)
		return make("Frame", { Name = name, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ZIndex = z, Parent = world })
	end
	self.cartLayer = layer("Carts", 2)
	self.pegLayer = layer("Blocks", 3)
	self.nuggetLayer = layer("Nuggets", 4)
	self.pickLayer = layer("Picks", 5)
	self.fxLayer = layer("Fx", 6)
	self.textLayer = layer("Text", 7)
	self:buildStars()
	self:buildWalls()
	self:buildFeverBar()

	self.comboLabel = Style.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(W - 8, 8),
		Size = UDim2.fromOffset(200, 16),
		Text = "",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 9,
		Parent = world,
	})
	self.comboScale = make("UIScale", { Parent = self.comboLabel })

	self:buildCarts()
	self:buildPegs()
	self:buildGolem()
	self:buildChest()
	self:buildAim()
	self:bindInput()
	return self
end

---------------------------------------------------------------- background stars
function Board:buildStars()
	self.stars = {}
	for i = 1, 14 do
		local sz = self.rng:NextInteger(2, 4)
		local f = make("Frame", {
			Position = UDim2.fromOffset(self.rng:NextInteger(4, W - 4), self.rng:NextInteger(4, H - 80)),
			Size = UDim2.fromOffset(sz, sz),
			BackgroundColor3 = C(255, 255, 255),
			BackgroundTransparency = 0.5,
			ZIndex = 1,
			Parent = self.world,
		})
		table.insert(self.stars, { f = f, ph = self.rng:NextNumber() * 6.28, sp = 1 + self.rng:NextNumber() * 2 })
	end
end

---------------------------------------------------------------- fever bar
function Board:buildFeverBar()
	-- one slim gauge left of the triangle
	local function bar(x)
		local b = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, 60), Size = UDim2.fromOffset(10, 190), BackgroundColor3 = C(14, 14, 18), ZIndex = 7, Parent = self.world })
		make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = b })
		make("UIStroke", { Thickness = 1, Color = C(150, 110, 90), Parent = b })
		local fill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = C(255, 120, 50), ZIndex = 8, Parent = b })
		make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = fill })
		Style.image({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(24, 24), ZIndex = 8, Parent = b }, "icon_fever", C(255, 60, 140))
		return fill
	end
	self.feverFills = { bar(26) }
	self.feverLabel = Style.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(26, 254), Size = UDim2.fromOffset(60, 14), Text = "FEVER", TextSize = 8, TextColor3 = C(255, 170, 110), ZIndex = 8, Parent = self.world })
end

function Board:setFeverProgress(p, left)
	self.feverP = p
	if (left or 0) > 0 and not self.fever then
		self:startFever(left)
	end
end

function Board:startFever(dur)
	self.fever = true
	self.feverEnd = self.time + dur
	self.shake = math.max(self.shake, 10)
	self:flash()
	self:celebrate(C(255, 60, 140), 90)
	self:ring(CX, H / 2, C(255, 60, 200), W * 1.4)
	self:ring(CX, H / 2, C(255, 230, 60), W)
end

---------------------------------------------------------------- walls
-- neon lines along both sides of the triangle
function Board:buildWalls()
	self.wallLines = {}
	local function line(x1, y1, x2, y2)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
			Size = UDim2.fromOffset(len + 2, 3),
			Rotation = math.deg(math.atan2(dy, dx)),
			BackgroundColor3 = C(120, 240, 255),
			BackgroundTransparency = 0.1,
			Parent = self.cartLayer,
		})
		local glow = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, 0, 9),
			BackgroundColor3 = C(120, 240, 255),
			BackgroundTransparency = 0.88,
			ZIndex = 0,
			Parent = f,
		})
		table.insert(self.wallLines, { f, glow })
	end
	local y0 = B.Top - B.RowGap * 0.7
	local l0, r0 = Mine.sideAt(y0)
	local l1, r1 = Mine.sideAt(LAST_ROW_Y)
	line(l0, y0, l1, LAST_ROW_Y)
	line(r0, y0, r1, LAST_ROW_Y)
	line(l1, LAST_ROW_Y, Mine.LEFT, B.DividerTop)
	line(r1, LAST_ROW_Y, Mine.RIGHT, B.DividerTop)
end

function Board:setWallColor(c)
	c = c:Lerp(C(120, 124, 136), self.fever and 0 or 0.5)
	for _, w in self.wallLines or {} do
		w[1].BackgroundColor3 = c
		w[2].BackgroundColor3 = c
	end
end

---------------------------------------------------------------- carts
local function cartSprite(level)
	if level >= 80 then
		return "cart_rainbow", Color3.fromHSV((os.clock() * 0.3) % 1, 0.7, 1)
	elseif level >= 60 then
		return "cart_cosmic", C(180, 100, 255)
	elseif level >= 40 then
		return "cart_diamond", C(100, 240, 240)
	elseif level >= 25 then
		return "cart_gold", C(255, 212, 50)
	elseif level >= 12 then
		return "cart_iron", C(220, 224, 232)
	elseif level >= 4 then
		return "cart_stone", C(150, 150, 158)
	end
	return "cart_wood", C(170, 110, 50)
end

-- neon colour for a multiplier (higher = hotter)
function Board.multColor(m)
	if m >= 20 then
		return C(255, 60, 230)
	elseif m >= 8 then
		return C(190, 110, 255)
	elseif m >= 4 then
		return C(60, 220, 255)
	elseif m >= 2 then
		return C(255, 220, 40)
	elseif m > 1.001 then
		return C(120, 255, 90)
	end
	return C(220, 220, 235)
end

function Board:buildCarts()
	self.carts = {}
	local left, right = Mine.LEFT, Mine.RIGHT
	-- rails
	make("Frame", { Position = UDim2.fromOffset(left, H - 12), Size = UDim2.fromOffset(right - left, 4), BackgroundColor3 = C(200, 200, 220), Parent = self.cartLayer })
	make("Frame", { Position = UDim2.fromOffset(left, H - 8), Size = UDim2.fromOffset(right - left, 8), BackgroundColor3 = C(110, 60, 30), Parent = self.cartLayer })
	for k = 0, B.Carts do
		make("Frame", {
			Position = UDim2.fromOffset(left + LANE * k - 2, B.DividerTop),
			Size = UDim2.fromOffset(4, H - B.DividerTop - 12),
			BackgroundColor3 = C(108, 112, 124),
			BackgroundTransparency = 0.15,
			Parent = self.cartLayer,
		})
	end
	for k = 1, B.Carts do
		local cx = Mine.cartX(k)
		local glow = Style.glow({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cx, H - 30),
			Size = UDim2.fromOffset(LANE * 1.6, 70),
			ImageTransparency = 0.8,
			Parent = self.cartLayer,
		}, C(255, 255, 255))
		local holder = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(cx, H - 1),
			Size = UDim2.fromOffset(LANE + 6, LANE + 6),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = self.cartLayer,
		})
		local scale = make("UIScale", { Parent = holder })
		local name, col = cartSprite(0)
		local visual = Style.image({ Size = UDim2.fromScale(1, 1), Parent = holder }, name, col)
		local lbl = Style.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, -4),
			Size = UDim2.fromOffset(LANE - 5, 16),
			Text = "x1",
			TextSize = 13,
			TextStrokeTransparency = 0,
			Parent = holder,
		})
		holder.Activated:Connect(function()
			self.app:onCartTap(k)
		end)
		self.carts[k] = { holder = holder, scale = scale, label = lbl, visual = visual, glow = glow, level = -1, edge = Mine.cartEdge(k), mult = 1 }
	end
end

function Board:refreshCarts()
	local st = self.app.state
	local perk = self.app.stats.cartPerk or 0
	local epoch = self.worldId == "brainrot" and math.floor(workspace:GetServerTimeNow() / Config.ChaosPeriod) or nil
	for k, cart in self.carts do
		local src = epoch and Mine.chaosCart(k, epoch) or k
		local lvl = (st.carts or {})[src] or 0
		local m = Stats.cartMult(src, lvl, perk, self.app.stats.cartStar) * (k == self.goldK and Config.GoldCart.mult or 1)
		cart.mult = m
		cart.label.Text = "x" .. (m >= 100 and Format.num(m) or string.format("%.3g", m))
		local mc = Board.multColor(m)
		cart.label.TextColor3 = mc
		cart.glow.ImageColor3 = mc
		cart.glow.ImageTransparency = m > 1.001 and 0.55 or 0.85
		if cart.level ~= lvl then
			if cart.level >= 0 and lvl > cart.level then
				cart.scale.Scale = 1.45
				self:burst(Mine.cartX(k), H - 22, mc, 14)
				self:ring(Mine.cartX(k), H - 24, mc, 90)
			end
			cart.level = lvl
			local name, c = cartSprite(lvl)
			Style.setImage(cart.visual, name, c)
		end
	end
end

function Board:cartScreenPos(k)
	local cart = self.carts[k]
	if not cart then
		return nil
	end
	return cart.holder.AbsolutePosition + Vector2.new(cart.holder.AbsoluteSize.X / 2, 0)
end

function Board:bumpCart(k, amount)
	local cart = self.carts[k]
	if cart then
		cart.scale.Scale = math.max(cart.scale.Scale, 1 + (amount or 0.1))
		Style.play(cart.visual, "gulp")
	end
end

---------------------------------------------------------------- ores (round pegs)
function Board:buildPegs()
	self.pegs = {}
	self.pegRows = {}
	local D = PEGR * 2 + 18
	for i, p in Mine.pegs do
		local holder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(p.x, p.y),
			Size = UDim2.fromOffset(D, D),
			BackgroundTransparency = 1,
			Parent = self.pegLayer,
		})
		local scale = make("UIScale", { Parent = holder })
		local glow = Style.glow({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(2.4, 2.4),
			ImageTransparency = 1,
			ZIndex = 0,
			Parent = holder,
		}, C(255, 255, 255))
		local im = Style.image({ Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = holder }, "ore_stone", Config.Ores[1].color)
		local hard = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 2, Parent = holder })
		make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hard })
		local lock = Style.image({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1.15, 1.15), Size = UDim2.fromOffset(14, 14), ZIndex = 3, Parent = hard }, "pick_wooden", C(200, 60, 60))
		local flash = Style.glow({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.8, 1.8),
			ImageTransparency = 1,
			ZIndex = 4,
			Parent = holder,
		}, C(255, 255, 255))
		local peg = {
			i = i,
			x = p.x,
			y = p.y,
			row = p.row,
			underGolem = p.underGolem,
			holder = holder,
			scale = scale,
			image = im,
			glow = glow,
			hard = hard,
			lock = lock,
			flash = flash,
			ore = 1,
			canMine = true,
			wob = 0,
			ph = self.rng:NextNumber() * 6.28,
		}
		self.pegs[i] = peg
		self.pegRows[p.row] = self.pegRows[p.row] or {}
		table.insert(self.pegRows[p.row], peg)
	end
end

-- Recomputes every ore. Ores that changed get a sparkle.
function Board:refreshOres(animate)
	local st = self.app.state
	local stats = self.app.stats
	local tier = stats.pickTier or 0
	local nextTier = math.min(#Config.Pickaxes - 1, tier + 1)
	for i, peg in self.pegs do
		local ore = Mine.oreFor(st.seed, i, stats.veins, stats.prospect, st.zone)
		local can = Mine.canMine(ore, tier)
		if ore ~= peg.ore or can ~= peg.canMine or not peg.painted then
			local def = Config.Ores[ore]
			Style.setImage(peg.image, "ore_" .. def.id, def.color)
			peg.hard.Visible = not can
			-- neon halo: brighter for better ores
			peg.glow.ImageColor3 = def.color
			peg.glowBase = ore == 1 and 1 or math.max(0.55, 0.85 - ore * 0.02)
			peg.glow.ImageTransparency = can and peg.glowBase or 1
			if not can then
				Style.setImage(peg.lock, Stats.pickaxeImage(math.max(def.hard, nextTier)), C(200, 60, 60))
			end
			if animate and peg.painted and ore > peg.ore then
				peg.scale.Scale = 1.5
				self:burst(peg.x, peg.y, def.color, 8)
				self:ring(peg.x, peg.y, def.color, 50)
			end
			peg.ore = ore
			peg.canMine = can
			peg.painted = true
		end
	end
end

-- ores rattle when a pickaxe hits them
function Board:animatePegs(dt)
	local t = self.time
	for _, peg in self.pegs do
		if peg.wob > 0 then
			peg.wob = math.max(0, peg.wob - dt)
			peg.holder.Rotation = math.sin(t * 60) * 22 * peg.wob
		elseif peg.holder.Rotation ~= 0 then
			peg.holder.Rotation = 0
		end
	end
end

function Board:pegActive(peg)
	return not (peg.underGolem and self.golem.alive)
end

---------------------------------------------------------------- golem
function Board:buildGolem()
	local g = Mine.golemPos
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(g.x, g.y),
		Size = UDim2.fromOffset(GS, GS),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 2,
		Parent = self.pegLayer,
	})
	local scale = make("UIScale", { Parent = holder })
	-- v0.12: the boss art has its own outline, so no box stroke; drawn a bit bigger than the hit area
	local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(1.85, 1.85), ZIndex = 2, Parent = holder }, "golem", C(110, 100, 120))
	local back = make("Frame", {
		-- in the text layer: ores and chests must never cover the boss's name and health
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(g.x, g.y - GS * 0.94 - 4),
		Size = UDim2.fromOffset(GS * 1.6, 8),
		BackgroundColor3 = C(20, 10, 20),
		Visible = false,
		ZIndex = 1,
		Parent = self.textLayer,
	})
	Style.stroke(back, 2)
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 60, 140), ZIndex = 4, Parent = back })
	local hpText = Style.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(260, 16), Text = "", TextSize = 13, ZIndex = 5, Parent = back })
	self.golemV = { holder = holder, scale = scale, fill = fill, hpText = hpText, im = im, bar = back }
end

-- server state -> golem display. Local hp prediction is reset to the server value.
function Board:setGolem(alive, hp, max)
	local g = self.golem
	local was = g.alive
	g.alive = alive and hp > 0
	if g.alive then
		g.max = math.max(1, max)
		-- keep a slightly lower local prediction so the bar feels instant
		if not was or hp < (g.hp or hp) or math.abs(hp - (g.hp or 0)) > g.max * 0.2 then
			g.hp = hp
		end
	end
	self.golemV.holder.Visible = g.alive
	if g.alive and not was then
		-- v0.11: every zone has its own boss
		local zi = self.app.state.zone or 1
		Style.setImage(self.golemV.im, (Config.Zones[zi] or {}).boss or "golem", C(255, 255, 255))
		self.golemV.im.ImageColor3 = C(255, 255, 255)
		self.golemV.im.ImageTransparency = 0
		self.bossT = 0
		self.bossNext = 4
		local z = Config.Zones[zi]
		if z and z.golem then
			self:floatText(CX, Mine.golemPos.y + 100, "BOSS: " .. z.golem .. "!", C(255, 90, 90), 20)
		end
		self.golemV.scale.Scale = 0.2
		self.shake = math.max(self.shake, 8)
		self:burst(Mine.golemPos.x, Mine.golemPos.y, C(255, 60, 140), 30)
	end
	for _, peg in self.pegs do
		peg.holder.Visible = self:pegActive(peg)
	end
	self:paintGolem()
end

function Board:paintGolem()
	local g = self.golem
	self.golemV.bar.Visible = g.alive == true
	if g.alive then
		self.golemV.fill.Size = UDim2.fromScale(math.clamp(g.hp / g.max, 0, 1), 1)
		local z = Config.Zones[self.app.state.zone or 1]
		self.golemV.hpText.Text = ((z and z.golem) or "GOLEM") .. "  " .. Format.num(math.max(0, g.hp)) .. " HP"
	end
end

---------------------------------------------------------------- chests
function Board:buildChest()
	self.chestV = Style.image({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(PEGR * 2 + 10, PEGR * 2 + 10),
		Visible = false,
		ZIndex = 5,
		Parent = self.pegLayer,
	}, "chest", C(160, 100, 40))
	self.chestScale = make("UIScale", { Parent = self.chestV })
end

function Board:showChest(n, pegIndex, life)
	local peg = self.pegs[pegIndex]
	if not peg then
		return
	end
	self.chest = { n = n, peg = peg, expires = self.time + (life or 14) - 0.5 }
	self.chestV.Position = UDim2.fromOffset(peg.x, peg.y)
	self.chestV.Visible = true
	self.chestScale.Scale = 0.1
	self:burst(peg.x, peg.y, GOLD, 10)
end

function Board:openChest(b)
	local c = self.chest
	if not c then
		return
	end
	self.chest = nil
	self.chestV.Visible = false
	self.app:chestHit(c.n)
	self.shake = math.max(self.shake, 5)
	self:burst(c.peg.x, c.peg.y, GOLD, 24)
	self:floatText(c.peg.x, c.peg.y - 20, "TREASURE!", GOLD, 14)
	self.app:sound("chest", 0)
end

---------------------------------------------------------------- zone look
function Board:setZone(zone, worldId)
	if zone == self.zone and worldId == self.worldId then
		return
	end
	local first = self.zone == 0
	self.zone = zone
	self.worldId = worldId
	local z = Mine.zone(zone)
	local w = worldId and Config.WorldById[worldId]
	if self.darkOverlay then
		self.darkOverlay.BackgroundTransparency = 1
	end
	self.chaosEpoch = nil
	self.specialEpoch = nil
	self:paintSpecials(nil)
	self.gravityMult = w and w.gravity or 1
	for _, bl in self.blobs do
		local h, sat = z.tint:ToHSV()
		bl.f.ImageColor3 = Color3.fromHSV((h + bl.hueOff) % 1, math.max(0.5, sat), 1)
	end
	self.skyGradient.Color = ColorSequence.new(darken(z.sky, 0.35), darken(z.sky, 0.72))
	self.spot.ImageColor3 = z.tint
	self:setWallColor(lighten(z.tint, 0.3))
	if not first then
		self:celebrate(z.amb)
		self:flash()
	end
	if self.app.onZoneLook then
		self.app:onZoneLook(z.music or zone)
	end
	if w and not first then
		self:floatText(CX, H * 0.35, "WELCOME TO " .. w.name .. "!", z.tint, 22)
	end
end

---------------------------------------------------------------- aim + input
function Board:buildAim()
	-- v0.19: a steel winch rig rides over your aim and its jaws let the pickaxes go
	self.rigX, self.rigPop = self.aimX, 0
	self.rigGlow = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(170, 100), ImageTransparency = 0.8, ZIndex = 7, Parent = self.world }, C(120, 240, 255))
	self.aim = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(RIG, RIG), ZIndex = 8, Parent = self.world }, "rig", C(230, 230, 255))
	self.aimScale = make("UIScale", { Parent = self.aim })
	-- the pickaxe it is about to drop, peeking out under it
	self.nextPick = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(PICK, PICK), ZIndex = 7, Parent = self.world }, "pick_wooden", C(200, 160, 100))
	self.boostLabel = Style.label({ Position = UDim2.fromOffset(46, 14), Size = UDim2.fromOffset(180, 34), Text = "", TextSize = 11, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextStrokeTransparency = 0, Visible = false, ZIndex = 6, Parent = self.world })
	self.aimLine = make("Frame", { Size = UDim2.fromOffset(2, B.Top - B.DropY - 14), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.7, ZIndex = 1, Parent = self.world })
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = self.aimLine })
end

function Board:screenToX(px)
	local abs = self.container.AbsolutePosition.X
	local size = self.container.AbsoluteSize.X
	if size <= 0 then
		return self.aimX
	end
	return math.clamp((px - abs) / size * W, CX - B.DropSpread, CX + B.DropSpread)
end

function Board:inCartArea(py)
	local abs = self.container.AbsolutePosition.Y
	local size = self.container.AbsoluteSize.Y
	if size <= 0 then
		return false
	end
	return (py - abs) / size * H > B.DividerTop
end

function Board:bindInput()
	self.container.Active = true
	self.container.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			if self:inCartArea(input.Position.Y) or self.overClickable then
				return
			end
			self.holding = true
			self.aimX = self:screenToX(input.Position.X)
			self:tapAt(input.Position.X, input.Position.Y)
			if self.dropTimer <= 0 then
				self:tryDrop(self.aimX)
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or (t == Enum.UserInputType.Touch and self.holding) then
			local p = input.Position
			local a, s = self.container.AbsolutePosition, self.container.AbsoluteSize
			if t == Enum.UserInputType.Touch or (p.X >= a.X and p.X <= a.X + s.X) then
				self.aimX = self:screenToX(p.X)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			self.holding = false
		end
	end)
end

---------------------------------------------------------------- pickaxes
function Board:maxPicks()
	return self.app.stats.maxBalls + (self.app:active("frenzy") and 3 or 0)
end

function Board:dropInterval()
	return self.app.stats.dropInterval * (self.app:active("frenzy") and 0.4 or 1)
end

function Board:tryDrop(x)
	if self.dropTimer > 0 or self.normalCount >= self:maxPicks() then
		return false
	end
	self.dropTimer = self:dropInterval()
	self.dropCount += 1
	local tier = self.app.stats.pickTier or 0
	local pw = self.app.stats.traitPower or 1
	local kind = "normal"
	if self.tntCharges > 0 then
		self.tntCharges -= 1
		kind = "tnt"
	elseif Stats.hasTrait(tier, "star") and self.dropCount % (pw > 1 and 4 or 8) == 0 then
		kind = "star"
	end
	self.useNext = self.nextImg ~= nil
	local b = self:spawnPick(x, kind)
	self.useNext = false
	if kind == "normal" and self.rng:NextNumber() < 1 / Config.Quirks.every then
		self:makeQuirky(b)
	end
	self.lookT = 0
	self.rigPop = 1
	Style.play(self.aim, "spit")
	if Stats.hasTrait(tier, "twin") then
		local twin = self:spawnPick(x + (self.rng:NextNumber() < 0.5 and -14 or 14), "twin")
		twin.vx = -twin.vx
	end
	self.app:sound("drop", 0.1)
	return true
end

function Board:getPickFrame()
	local f = table.remove(self.pickPool)
	if not f then
		f = Style.image({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(PICK, PICK),
			Parent = self.pickLayer,
		}, "pick_wooden", C(200, 160, 100))
		make("Frame", {
			Name = "Glow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.85, 0.85),
			BackgroundTransparency = 1,
			ZIndex = 0,
			Parent = f,
		})
		make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f.Glow })
		make("UIScale", { Name = "Pop", Parent = f })
	end
	f.Pop.Scale = 0.4
	f.Visible = true
	return f
end

function Board:spawnPick(x, kind, y)
	local st = self.app.stats
	local b = {
		x = math.clamp(x, Mine.LEFT + PR, Mine.RIGHT - PR),
		y = y or B.DropY,
		vx = (self.rng:NextNumber() - 0.5) * 30,
		vy = 0,
		rot = self.rng:NextNumber() * 360,
		energy = st.durability,
		maxEnergy = st.durability,
		kind = kind or "normal",
		hitCd = {},
		mined = {},
		life = 0,
		ids = {},
		skin = Stats.skinById[self.app.state.skin or "classic"] or Config.Skins[1],
	}
	if self.worldId == "backrooms" and b.kind == "normal" and self.rng:NextNumber() < 0.07 then
		b.kind = "drill"
		b.noclip = true
		self:floatText(b.x, b.y + 30, "NOCLIP!", C(255, 240, 150), 11)
	end
	if b.kind == "drill" or b.kind == "star" then
		b.energy = math.huge
	end
	if b.kind == "drill" then
		b.vx = 0
	end
	b.tier = st.pickTier or 0
	b.r = PR
	if b.kind == "giant" then
		b.r = 26
		b.energy = math.huge
		b.vx = 0
	end
	local f = self:getPickFrame()
	f.Size = UDim2.fromOffset(b.kind == "giant" and 110 or PICK, b.kind == "giant" and 110 or PICK)
	local relicImg, relicDef = self.nextImg, self.nextRelic
	if not self.useNext then
		relicImg, relicDef = self.app:relicLookImage()
	end
	b.fx = relicDef and relicDef.fx and Config.RelicFx[relicDef.fx] or nil
	b.shiny = relicDef and (self.app.state.shiny or {})[relicDef.id] or nil
	Style.setImage(f, relicImg or Stats.pickaxeImage(st.pickTier), C(200, 160, 100))
	f.ImageColor3 = C(255, 255, 255)
	local glow = f.Glow
	if b.kind == "tnt" then
		glow.BackgroundColor3 = TNT_COLOR
		glow.BackgroundTransparency = 0.7
	elseif b.kind == "drill" then
		glow.BackgroundColor3 = DRILL_COLOR
		glow.BackgroundTransparency = 0.7
	elseif b.kind == "star" then
		glow.BackgroundColor3 = GOLD
		glow.BackgroundTransparency = 0.6
	elseif (st.pickTier or 0) >= 3 then
		glow.BackgroundColor3 = TIER_GLOW[(st.pickTier or 0) + 1] or GOLD
		glow.BackgroundTransparency = 0.88
	else
		glow.BackgroundTransparency = 1
	end
	f.ImageTransparency = b.noclip and 0.55 or 0
	b.frame = f
	table.insert(self.picks, b)
	return b
end

function Board:shatterPick(b)
	if b.dead then
		return
	end
	b.dead = true
	if Stats.hasTrait(b.tier or 0, "nova") and b.kind ~= "rain" then
		self:explode(nil, b.x, b.y, 50 + 15 * (self.app.stats.traitPower or 1))
		self:floatText(b.x, b.y - 20, "SUPERNOVA!", C(255, 80, 220), 12)
	end
	for _ = 1, 8 do
		self:particle(b.x, b.y, (self.rng:NextNumber() - 0.5) * 200, -self.rng:NextNumber() * 180, self.rng:NextNumber() < 0.5 and C(136, 92, 46) or C(190, 190, 200), 3, 0.5)
	end
	self.app:sound("shatter", 0.2)
end

---------------------------------------------------------------- nuggets
function Board:spawnNugget(peg, id, vx)
	local f = table.remove(self.nuggetPool)
	if not f then
		f = Style.image({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(B.NuggetSize, B.NuggetSize),
			Parent = self.nuggetLayer,
		}, "nugget", C(200, 200, 200))
		Style.glow({ Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.6, 2.6), ImageTransparency = 0.55, ZIndex = 0, Parent = f }, C(255, 255, 255))
	end
	f.Visible = true
	local idx = peg.canMine and peg.ore or 1
	local col = Config.Ores[idx].color
	local skinId = self.app.state.nuggetSkin
	local skin = skinId and Stats.relicById[skinId]
	if skin then
		Style.setImage(f, skin.img, col)
		f.Glow.ImageColor3 = col
		f.ImageColor3 = C(255, 255, 255)
		f.Size = UDim2.fromOffset(B.NuggetSize * 1.35, B.NuggetSize * 1.35)
	else
		Style.setImage(f, "nugget", col)
		local d = idx == 1 and B.NuggetSize - 4 or B.NuggetSize -- plain rubble stays small and dim
		f.Size = UDim2.fromOffset(d, d)
		if Style.imageId("nugget") then
			f.ImageColor3 = col
		else
			f.BackgroundColor3 = col
		end
	end
	f.Glow.ImageColor3 = col
	f.Glow.ImageTransparency = idx == 1 and 1 or 0.75
	f.ImageTransparency = (idx == 1 and not skin) and 0.35 or 0
	-- nuggets pop out under the ore and bounce down through the triangle like a plinko ball
	local n = {
		x = peg.x + (self.rng:NextNumber() - 0.5) * 6,
		y = peg.y + PEGR + NR + 1,
		vx = (vx or 0) + (self.rng:NextNumber() - 0.5) * 70,
		vy = 40,
		id = id,
		frame = f,
		life = 0,
		rot = 0,
		color = col,
		ore = idx,
		fx = skin and skin.fx and Config.RelicFx[skin.fx] or nil,
	}
	-- too many on screen: the extra ones skip the bouncing (keeps the frame rate up)
	if #self.nuggets > 60 then
		n.fast = true
	end
	-- MAGNET skill: fly to the best cart within 2 lanes. MYTHRIL power: sometimes lean one lane richer.
	local lane0 = Mine.cartAt(peg.x)
	local magnetSkill = self.app:active("magnet")
	local reach = magnetSkill and 2 or 1
	local gravity = Stats.hasTrait(self.app.stats.pickTier or 0, "gravity") and self.rng:NextNumber() < 0.3
	if gravity then
		reach = 3
	end
	if magnetSkill or gravity or (Stats.hasTrait(self.app.stats.pickTier or 0, "magnet") and self.rng:NextNumber() < 0.25 * (self.app.stats.traitPower or 1)) then
		local best, bm = lane0, (self.carts[lane0] and self.carts[lane0].mult or 1)
		for k = math.max(1, lane0 - reach), math.min(B.Carts, lane0 + reach) do
			local m = self.carts[k] and self.carts[k].mult or 1
			if m > bm + 0.001 then
				best, bm = k, m
			end
		end
		if best ~= lane0 then
			n.target = Mine.cartX(best)
			n.magnet = true
		end
	end
	table.insert(self.nuggets, n)
	return n
end

---------------------------------------------------------------- physics
-- circle (pickaxe) vs circle (round ore). Pushes out and returns the normal.
local function circleVsCircle(o, cx, cy, r)
	local dx, dy = o.x - cx, o.y - cy
	local rr = r + PEGR
	local d2 = dx * dx + dy * dy
	if d2 >= rr * rr then
		return nil
	end
	local d = math.sqrt(d2)
	if d < 0.001 then
		dx, dy, d = 0, -1, 1
	end
	local nx, ny = dx / d, dy / d
	o.x = cx + nx * rr
	o.y = cy + ny * rr
	return nx, ny
end

local function collideWalls(o, r)
	local left, right
	if o.y < LAST_ROW_Y then
		left, right = Mine.sideAt(o.y)
	else
		left, right = Mine.LEFT, Mine.RIGHT
	end
	if o.x < left + r then
		o.x = left + r
		o.vx = math.abs(o.vx) * 0.6 + 20
	elseif o.x > right - r then
		o.x = right - r
		o.vx = -math.abs(o.vx) * 0.6 - 20
	end
	if o.y > B.DividerTop then
		local k = math.floor((o.x - Mine.LEFT) / LANE + 0.5)
		if k >= 1 and k < B.Carts then
			local wx = Mine.LEFT + LANE * k
			if math.abs(o.x - wx) < r + 2 then
				if o.x < wx then
					o.x = wx - r - 2
					o.vx = -math.abs(o.vx) * 0.5
				else
					o.x = wx + r + 2
					o.vx = math.abs(o.vx) * 0.5
				end
			end
		end
	end
end

-- the (at most two) ores of a row that a body at x can touch
function Board:rowPegs(row, x)
	local list = self.pegRows[row]
	if not list then
		return nil
	end
	local n = #list
	local c0 = math.floor((x - CX) / Mine.GAP + (n - 1) / 2)
	return list[c0 + 1], list[c0 + 2]
end

-- something that hasn't moved for a moment gets a kick toward the middle
local function unstick(o, h, rng)
	o.chkT = (o.chkT or 0) + h
	if o.chkT < 0.35 then
		return
	end
	o.chkT = 0
	local dx, dy = o.x - (o.chkX or -999), o.y - (o.chkY or -999)
	o.chkX, o.chkY = o.x, o.y
	if dx * dx + dy * dy < 36 then
		o.vx = (o.x < CX and 1 or -1) * (150 + rng:NextNumber() * 80)
		o.vy = -160
		o.y -= 3
	end
end

function Board:stepPick(b, h)
	if b.dead then
		return
	end
	b.life += h
	for p, t in b.hitCd do
		if t <= h then
			b.hitCd[p] = nil
		else
			b.hitCd[p] = t - h
		end
	end
	if b.kind == "drill" then
		b.vx = 0
		b.vy = 300
	elseif b.kind == "giant" then
		b.vx = math.sin(b.life * 2) * 60
		b.vy = 230
	else
		local slow = self.app:active("warp")
		local gm = self.gravityMult or 1
		b.vy = math.min(b.vy + B.Gravity * gm * (slow and 0.3 or 1) * h, slow and 260 or (gm < 1 and 520 or 950))
	end
	b.x += b.vx * h
	b.y += b.vy * h
	collideWalls(b, b.r or PR)

	if b.y > B.Top - B.RowGap and b.y < B.CartTop then
		local ri = math.floor((b.y - B.Top) / B.RowGap + 0.5)
		for row = ri - 1, ri + 1 do
			local p1, p2 = self:rowPegs(row, b.x)
			if p1 and self:pegActive(p1) then
				self:pickVsPeg(b, p1)
				if b.dead then
					return
				end
			end
			if p2 and self:pegActive(p2) then
				self:pickVsPeg(b, p2)
				if b.dead then
					return
				end
			end
		end
		if self.golem.alive then
			self:pickVsGolem(b)
		end
	end

	if b.kind ~= "drill" and b.kind ~= "giant" then
		unstick(b, h, self.rng)
	end
	if b.y > B.CartTop then
		self:landPick(b)
	elseif b.life > 12 then
		self:shatterPick(b)
	end
end

function Board:pickVsPeg(b, peg)
	local reach = PEGR + (b.r or PR)
	if math.abs(b.x - peg.x) > reach or math.abs(b.y - peg.y) > reach then
		return
	end
	if b.kind == "drill" or b.kind == "giant" then
		if not b.hitCd[peg] and (b.x - peg.x) ^ 2 + (b.y - peg.y) ^ 2 < reach * reach then
			b.hitCd[peg] = b.kind == "giant" and 99 or 0.5
			self:hitPeg(b, peg)
			if b.kind == "giant" then
				self:mineBlock(peg, b)
				self.shake = math.max(self.shake, 3)
			end
		end
		return
	end
	local nx, ny = circleVsCircle(b, peg.x, peg.y, b.r or PR)
	if not nx then
		return
	end
	-- each pickaxe mines an ore only once (a BOUNCY one can hit it again a moment later)
	local fresh = not b.mined[peg] or (b.quirk == "bouncy" and b.life - b.mined[peg] > 0.3)
	b.mined[peg] = fresh and b.life or b.mined[peg]
	-- bounce off the round ore
	local vn = b.vx * nx + b.vy * ny
	if vn < 0 then
		local e = b.quirk == "bouncy" and 1.9 or 1.35
		b.vx -= e * vn * nx
		b.vy -= e * vn * ny
	end
	-- dead centre on top: nudge so it never balances
	if math.abs(nx) < 0.15 and ny < 0 then
		b.vx += (self.rng:NextNumber() < 0.5 and -1 or 1) * (50 + self.rng:NextNumber() * 40)
	end
	b.vx += (self.rng:NextNumber() - 0.5) * 30
	b.spin = (b.vx > 0 and 1 or -1) * (300 + self.rng:NextNumber() * 300)
	b.frame.Pop.Scale = 1.35
	if fresh then
		self:hitPeg(b, peg)
	end
end

function Board:pickVsGolem(b)
	local g = Mine.golemPos
	local half = GS / 2
	if math.abs(b.x - g.x) > half + PR or math.abs(b.y - g.y) > half + PR then
		return
	end
	local px = math.clamp(b.x, g.x - half, g.x + half)
	local py = math.clamp(b.y, g.y - half, g.y + half)
	local dx, dy = b.x - px, b.y - py
	local d = math.sqrt(dx * dx + dy * dy)
	if d >= PR then
		return
	end
	if b.kind ~= "drill" and b.kind ~= "giant" then
		local nx, ny = 0, -1
		if d > 0.001 then
			nx, ny = dx / d, dy / d
		end
		b.x = px + nx * PR
		b.y = py + ny * PR
		local vn = b.vx * nx + b.vy * ny
		if vn < 0 then
			b.vx -= 1.35 * vn * nx
			b.vy -= 1.35 * vn * ny
		end
		b.vx += (self.rng:NextNumber() - 0.5) * 120
	end
	if not b.hitCd.golem then
		b.hitCd.golem = (b.kind == "drill" or b.kind == "giant") and 0.08 or 0.15
		self:hitGolem(b)
	end
end

function Board:hitGolem(b)
	local g = self.golem
	local mult = 1
	if b.kind == "tnt" then
		mult = 5
	elseif b.kind == "giant" then
		mult = 10
	elseif b.kind == "drill" then
		mult = 1
	end
	for _ = 1, mult do
		self.app:queueGolemHit(b.kind == "drill")
	end
	local dmg = self.app.stats.golemDamage * mult * (self.app:active("power") and 2 or 1)
	g.hp -= dmg
	self:paintGolem()
	self.golemV.scale.Scale = 0.94
	Style.play(self.golemV.im, "hurt")
	self:burst(b.x, b.y, C(255, 70, 160), 4)
	self:tally("boss", Mine.golemPos.x + 58, Mine.golemPos.y - 18, dmg, "-", C(255, 150, 120), 13)
	self.app:sound("golem", 0.15)
	if b.kind == "tnt" then
		self:explode(b, b.x, b.y, 60)
	elseif b.kind ~= "drill" and b.kind ~= "giant" then
		b.energy -= 1
		if b.energy <= 0 then
			self:shatterPick(b)
		end
	end
end

-- a pickaxe hits a block: one nugget drops
function Board:hitPeg(b, peg)
	if self.chest and self.chest.peg == peg then
		self:openChest(b)
	end
	if b and b.kind == "tnt" then
		self:explode(b, peg.x, peg.y, 70)
		return
	end
	self:mineBlock(peg, b)
	if b and b.quirk then
		self:quirkHit(b, peg)
	end
	local sp = self.specials and self.specials[peg.i]
	if sp then
		self:specialHit(sp, peg, b)
	end
	local tier = self.app.stats.pickTier or 0
	local pw = self.app.stats.traitPower or 1
	-- DIAMOND power: split in two on the first hit
	if b and b.kind == "normal" and not b.didSplit and Stats.hasTrait(tier, "split") then
		b.didSplit = true
		local c = self:spawnPick(b.x, "split", b.y)
		c.vx = -b.vx - 40
		c.vy = b.vy
		c.energy = math.max(1, math.ceil(b.energy * 0.5 * pw))
		c.didSplit = true
		c.mined = table.clone(b.mined)
		self:ring(b.x, b.y, C(80, 240, 240), 60)
	end
	-- IRON power: chain to a neighbour
	if Stats.hasTrait(tier, "chain") and self.rng:NextNumber() < 0.15 * pw then
		local best, bd = nil, math.huge
		for _, other in self.pegs do
			if other ~= peg and self:pegActive(other) then
				local d = (other.x - peg.x) ^ 2 + (other.y - peg.y) ^ 2
				if d < bd and d < 70 * 70 and self.rng:NextNumber() < 0.7 then
					best, bd = other, d
				end
			end
		end
		if best then
			self:zapLine(peg.x, peg.y, best.x, best.y, C(255, 240, 120))
			self:mineBlock(best, nil)
		end
	end
	-- PLASMA power: zap random ores
	if Stats.hasTrait(tier, "zap") and self.rng:NextNumber() < 0.08 * pw then
		for _ = 1, 3 do
			local other = self.pegs[self.rng:NextInteger(1, #self.pegs)]
			if self:pegActive(other) then
				self:zapLine(peg.x, peg.y, other.x, other.y, C(80, 255, 220))
				self:mineBlock(other, nil)
			end
		end
		self:floatText(peg.x, peg.y - 16, "ZAP!", C(80, 255, 220), 12)
	end
	-- CHRONO power: the hit echoes a moment later
	if Stats.hasTrait(tier, "echo") and self.rng:NextNumber() < 0.12 then
		task.delay(0.25, function()
			if self:pegActive(peg) then
				self:mineBlock(peg, nil)
				self:ring(peg.x, peg.y, C(255, 200, 80), 46)
			end
		end)
	end
	if b and b.kind ~= "drill" and b.kind ~= "giant" then
		b.energy -= 1
		if b.energy <= 0 then
			self:shatterPick(b)
		end
	end
	if self.rng:NextNumber() < self.app.stats.blastChance then
		self:explode(nil, peg.x, peg.y, 56, peg)
	end
end

function Board:mineBlock(peg, b)
	self.nextId += 1
	local id = self.nextId
	self.app:queueHit(peg.i, id)
	self:spawnNugget(peg, id, b and b.vx * 0.05 or 0)
	if b then
		table.insert(b.ids, id)
	end
	peg.scale.Scale = 1.3
	peg.wob = 0.45
	peg.flash.ImageTransparency = 0.15
	local idx = peg.canMine and peg.ore or 1
	local col = Config.Ores[idx].color
	peg.flash.ImageColor3 = lighten(col, 0.4)
	for _ = 1, 3 + math.min(5, idx // 2) do
		self:particle(peg.x, peg.y, (self.rng:NextNumber() - 0.5) * 180, -40 - self.rng:NextNumber() * 120, col, self.rng:NextInteger(3, 5), 0.45)
	end
	if idx >= 3 then
		self:ring(peg.x, peg.y, col, 34 + idx * 3)
	end
	if not peg.canMine and self.time - self.lastHardText > 1.2 then
		self.lastHardText = self.time
		self:floatText(peg.x, peg.y - 18, "TOO HARD!", C(255, 90, 90), 12)
	end
	-- each row is a note of a pentatonic scale: a falling pickaxe plays a little tune
	self.app:sound("hit", 0, ROW_PITCH[(peg.row or 0) + 1] or 1)
end

-- v0.11 world special blocks --------------------------------------------------
local SPECIAL_LOOK = {
	tnt = { img = "peg_tnt", color = C(255, 80, 60), text = "TNT! x4" },
	qblock = { img = "peg_qblock", color = C(255, 210, 60), text = "? BLOCK x6" },
	checkpoint = { img = "peg_checkpoint", color = C(80, 255, 120), text = "CHECKPOINT! x10" },
	lava = { img = "peg_lava", color = C(255, 60, 40), text = "LAVA! OOF" },
}

-- shows the special overlay on the blocks in `map` (nil clears all)
function Board:paintSpecials(map)
	self.specials = map
	for i, peg in self.pegs do
		local kind = map and map[i]
		if kind then
			local look = SPECIAL_LOOK[kind]
			if not peg.special then
				peg.special = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.25, 1.25), ZIndex = 5, Parent = peg.holder }, look.img, look.color)
			end
			Style.setImage(peg.special, look.img, look.color)
			peg.special.ImageColor3 = C(255, 255, 255)
			peg.special.Visible = true
			peg.glow.ImageColor3 = look.color
			peg.glow.ImageTransparency = 0.15
			peg.scale.Scale = 1.4
		elseif peg.special and peg.special.Visible then
			peg.special.Visible = false
			peg.glow.ImageColor3 = Config.Ores[peg.ore].color
			peg.glow.ImageTransparency = peg.canMine and (peg.glowBase or 1) or 1
		end
	end
end

function Board:specialHit(kind, peg, b)
	local look = SPECIAL_LOOK[kind]
	if self.time - (peg.lastSpecialText or -9) > 0.6 then
		peg.lastSpecialText = self.time
		self:floatText(peg.x, peg.y - 20, look.text, look.color, 14)
	end
	if kind == "tnt" then
		self:ring(peg.x, peg.y, look.color, 120)
		self:explode(nil, peg.x, peg.y, 62, peg)
		self.shake = math.max(self.shake, 4)
	elseif kind == "qblock" then
		for _ = 1, 10 do
			self:particle(peg.x, peg.y - 10, (self.rng:NextNumber() - 0.5) * 160, -160 - self.rng:NextNumber() * 160, GOLD, 5, 0.7)
		end
		self:ring(peg.x, peg.y, GOLD, 70)
	elseif kind == "checkpoint" then
		self:ring(peg.x, peg.y, look.color, 90)
		self:burst(peg.x, peg.y, look.color, 14)
	elseif kind == "lava" then
		self:burst(peg.x, peg.y, look.color, 12)
		if b and b.kind ~= "drill" and b.kind ~= "giant" and not b.dead then
			b.energy = 0
			self:shatterPick(b)
		end
	end
end

function Board:updateSpecials()
	local w = self.worldId and Config.WorldById[self.worldId]
	if not (w and w.special) then
		if self.specials then
			self:paintSpecials(nil)
		end
		return
	end
	local e = math.floor(workspace:GetServerTimeNow() / w.special.period)
	if e ~= self.specialEpoch then
		self.specialEpoch = e
		self:paintSpecials(Mine.worldPegs(w.id, e))
	end
	-- gentle pulse on the special blocks
	local a = 0.5 + 0.5 * math.sin(self.time * 6)
	for i in self.specials or {} do
		local peg = self.pegs[i]
		if peg and peg.special then
			peg.special.Rotation = (w.special.kind == "qblock") and math.sin(self.time * 3) * 6 or 0
			peg.glow.ImageTransparency = 0.05 + 0.3 * a
		end
	end
end

-- TNT / blast: knocks nuggets out of every block in range (and hurts the golem)
function Board:explode(b, x, y, radius, skip)
	self.app:sound("boom", 0.15)
	if b then
		b.dead = true
	end
	local n = 0
	for _, peg in self.pegs do
		if peg ~= skip and self:pegActive(peg) then
			local dx, dy = peg.x - x, peg.y - y
			if dx * dx + dy * dy <= radius * radius then
				self:mineBlock(peg, nil)
				n += 1
				if self.chest and self.chest.peg == peg then
					self:openChest(nil)
				end
			end
		end
	end
	if b and self.golem.alive then
		local g = Mine.golemPos
		if (g.x - x) ^ 2 + (g.y - y) ^ 2 <= (radius + GS / 2) ^ 2 then
			for _ = 1, 3 do
				self.app:queueGolemHit(false)
			end
			self.golem.hp -= self.app.stats.golemDamage * 3
			self:paintGolem()
		end
	end
	self.shake = math.max(self.shake, b and 6 or 2.5)
	for _ = 1, b and 24 or 10 do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 80 + self.rng:NextNumber() * 200
		self:particle(x, y, math.cos(a) * s, math.sin(a) * s - 60, self.rng:NextNumber() < 0.5 and C(255, 210, 60) or C(255, 90, 40), self.rng:NextInteger(3, 6), 0.55)
	end
	self:ring(x, y, C(255, 200, 60), radius * 2.6)
	self:ring(x, y, C(255, 80, 40), radius * 1.8)
	if b then
		self:floatText(x, y - 24, ({ "KABOOM!", "BOOM!", "KAPOW!", "BLAMMO!" })[self.rng:NextInteger(1, 4)], C(255, 140, 40), 18)
	end
	return n
end

function Board:landPick(b)
	b.dead = true
	local cart = Mine.cartAt(b.x)
	self:bumpCart(cart, 0.4)
	local cx = Mine.cartX(cart)
	local c = self.carts[cart]
	local mc = Board.multColor(c and c.mult or 1)
	self:burst(cx, B.CartTop, mc, 16)
	self:ring(cx, B.CartTop + 10, mc, 80)
	if Mine.cartEdge(cart) >= 4 then
		self.shake = math.max(self.shake, 6)
		self.app:sound("jackpot", 0.05)
		self:floatText(cx, B.CartTop - 60, ({ "CORNER!", "WOWZERS!", "MEGA FIND!", "SO LUCKY!" })[self.rng:NextInteger(1, 4)], mc, 18)
		self:celebrate(mc, 25)
	end
	if #b.ids > 0 then
		self.app:queueLand(cart, b.ids)
	end
	if b.quirk == "boomerang" and not b.returned then
		-- paid out once, now it flies back up for another go
		b.returned, b.dead = true, false
		b.x, b.y, b.vx, b.vy, b.life = CX + (self.rng:NextNumber() - 0.5) * 80, B.DropY, 0, 0, 0
		b.energy, b.ids, b.mined = b.maxEnergy, {}, {}
		self:floatText(b.x, b.y + 40, "IT CAME BACK!", C(120, 220, 255), 16)
		self:ring(b.x, b.y, C(120, 220, 255), 90)
		self.app:sound("whoosh", 0.1)
	end
end

---------------------------------------------------------------- v0.21 HANDS ON
-- QUIRKY PICKAXES (Config.Quirks): one drop in 22 is a weird one
function Board:makeQuirky(b)
	local list = Config.Quirks.list
	local q = list[self.rng:NextInteger(1, #list)]
	b.quirk = q.id
	if q.id == "bouncy" then
		b.energy *= 3
		b.maxEnergy = b.energy
	elseif q.id == "chonky" then
		b.r = 15
		b.energy *= 2
		b.maxEnergy = b.energy
		b.frame.Size = UDim2.fromOffset(PICK * 1.75, PICK * 1.75)
	end
	b.frame.Glow.BackgroundColor3 = q.color
	b.frame.Glow.BackgroundTransparency = 0.55
	self:floatText(CX, B.DropY + 84, q.text, q.color, 17)
	self.app:sound("boing", 0.12)
end

function Board:quirkHit(b, peg)
	if b.quirk == "chonky" then
		self:mineBlock(peg, b)
		self.shake = math.max(self.shake, 2)
	elseif b.quirk == "swarm" and not b.hatched then
		b.hatched = true
		for k = -1, 1 do
			local c = self:spawnPick(b.x + k * 10, "split", b.y - 6)
			c.vx, c.vy = k * 170 + (self.rng:NextNumber() - 0.5) * 60, -220
			c.energy, c.maxEnergy, c.didSplit = 4, 4, true
			c.mined[peg] = 0
			c.frame.Size = UDim2.fromOffset(PICK * 0.62, PICK * 0.62)
		end
		self:burst(b.x, b.y, C(255, 140, 220), 14)
	end
end

-- a tap or click on the board: three taps on a rock crack a nugget loose, three on the boss bonk it
function Board:tapAt(px, py)
	local tap = Config.Tap
	local abs, size = self.container.AbsolutePosition, self.container.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 or self.time - (self.lastTap or -9) < tap.gap then
		return
	end
	local x, y = (px - abs.X) / size.X * W, (py - abs.Y) / size.Y * H
	local power = 1 + (self.app.stats.pickTier or 0) // tap.perTier
	local gp = Mine.golemPos
	if self.golem.alive and math.abs(x - gp.x) < 74 and math.abs(y - (gp.y - 8)) < 80 then
		self.lastTap = self.time
		self.bossTaps = (self.bossTaps or 0) + 1
		self.golemV.scale.Scale = 0.95
		self:burst(x, y, C(255, 200, 120), 3)
		if self.bossTaps >= tap.taps then
			self.bossTaps = 0
			self:bonkBoss(power, x, y)
		else
			self.app:sound("tap", 0, 0.8 + 0.12 * self.bossTaps)
		end
		return
	end
	local best, bd = nil, tap.reach * tap.reach
	for _, peg in self.pegs do
		if self:pegActive(peg) then
			local d = (peg.x - x) ^ 2 + (peg.y - y) ^ 2
			if d < bd then
				best, bd = peg, d
			end
		end
	end
	if not best then
		return
	end
	self.lastTap = self.time
	if self.tapPeg ~= best then
		self.tapPeg, self.tapCount = best, 0
	end
	self.tapCount += 1
	best.wob = 0.45
	if self.tapCount < tap.taps then
		best.scale.Scale = 1.1 + 0.07 * self.tapCount
		for _ = 1, 3 do
			self:particle(x, y, (self.rng:NextNumber() - 0.5) * 140, -60 - self.rng:NextNumber() * 80, C(210, 205, 215), 3, 0.35)
		end
		self.app:sound("tap", 0, 0.95 + 0.16 * self.tapCount)
		return
	end
	-- crack!
	self.tapCount = 0
	self.tapped = true
	for _ = 1, power do
		self:mineBlock(best, nil)
	end
	if self.chest and self.chest.peg == best then
		self:openChest(nil)
	end
	local sp = self.specials and self.specials[best.i]
	if sp and sp ~= "lava" then
		self:specialHit(sp, best, nil)
	end
	self:ring(best.x, best.y, C(255, 245, 210), 70)
	self.shake = math.max(self.shake, 1.6)
	self.app:sound("crack2", 0.06)
end

function Board:bonkBoss(hits, x, y, crit)
	local g = self.golem
	if not g.alive then
		return
	end
	for _ = 1, hits do
		self.app:queueGolemHit(false)
	end
	local dmg = self.app.stats.golemDamage * hits * (self.app:active("power") and 2 or 1)
	g.hp -= dmg
	self:paintGolem()
	self.golemV.scale.Scale = crit and 0.7 or 0.86
	Style.play(self.golemV.im, "hurt")
	self:tally("boss", Mine.golemPos.x + 58, Mine.golemPos.y - 18, dmg, "-", C(255, 150, 120), 13)
	self:ring(x, y, crit and C(255, 230, 90) or C(255, 170, 110), crit and 190 or 70)
	self.shake = math.max(self.shake, crit and 9 or 2.5)
	if crit then
		self:burst(x, y, C(255, 230, 90), 30)
		self:floatText(x, y - 40, ({ "CRITICAL!", "RIGHT IN THE SNOOT!", "OUCHIE!", "BULLSEYE!" })[self.rng:NextInteger(1, 4)], C(255, 230, 90), 22)
		self.app:sound("crit", 0.05)
	else
		self.app:sound("bonk", 0.15)
	end
end

-- WEAK SPOT on bosses, GOLD CART, boost timers and the "tap the rocks" hint
function Board:updateHandsOn(dt)
	local ws, W_ = Config.WeakSpot, self.weak
	if not self.golem.alive then
		if W_ then
			W_.btn:Destroy()
			self.weak, self.overClickable = nil, false
		end
		self.weakNext = self.time + 2.5
	elseif W_ then
		W_.left -= dt
		if W_.left <= 0 then
			W_.btn:Destroy()
			self.weak, self.overClickable = nil, false
			self.weakNext = self.time + self.rng:NextNumber(ws.every[1], ws.every[2])
		else
			local h = self.golemV.holder.Position
			W_.btn.Position = UDim2.fromOffset(h.X.Offset + W_.dx, h.Y.Offset + W_.dy)
			W_.btn.Rotation = self.time * 90 % 360
			W_.sc.Scale = (0.9 + 0.14 * math.sin(self.time * 11)) * math.min(1, (ws.life - W_.left) * 6, W_.left * 4)
		end
	elseif self.time >= (self.weakNext or 0) then
		local w = { left = ws.life, dx = self.rng:NextInteger(-44, 44), dy = self.rng:NextInteger(-52, 30) }
		w.btn, w.sc = self:clickable("icon_goals", 46, C(255, 230, 90), function()
			if self.weak ~= w then
				return
			end
			self.weak, self.overClickable = nil, false
			self.weakNext = self.time + self.rng:NextNumber(ws.every[1], ws.every[2])
			local p = w.btn.Position
			w.btn:Destroy()
			self:bonkBoss(ws.hits, p.X.Offset, p.Y.Offset, true)
		end)
		w.sc.Scale = 0
		self.weak = w
	end

	local best = self.app.state.bestZone or 1
	local k, left = Mine.goldCart(workspace:GetServerTimeNow(), best)
	if k ~= self.goldK then
		local old = self.goldK and self.carts[self.goldK]
		self.goldK = k
		if old then
			old.visual.ImageColor3 = C(255, 255, 255)
			old.glow.Size = UDim2.fromOffset(LANE * 1.6, 70)
		end
		self:refreshCarts()
		if k then
			self.app:sound("goldcart", 0)
			self:floatText(Mine.cartX(k), B.DividerTop - 26, "GOLD CART x" .. Config.GoldCart.mult .. "!", GOLD, 17)
			self:ring(Mine.cartX(k), H - 30, GOLD, 170)
		end
	end
	if k then
		local cart = self.carts[k]
		local a = 0.5 + 0.5 * math.sin(self.time * (left < 2.5 and 20 or 8))
		cart.visual.ImageColor3 = C(255, 205, 70):Lerp(C(255, 245, 190), a)
		cart.glow.ImageColor3 = GOLD
		cart.glow.ImageTransparency = 0.05 + 0.3 * a
		cart.glow.Size = UDim2.fromOffset(LANE * 2.4, 120)
		if self.rng:NextNumber() < dt * 14 then
			self:particle(Mine.cartX(k) + (self.rng:NextNumber() - 0.5) * LANE, H - 40, 0, -70 - self.rng:NextNumber() * 70, GOLD, 4, 0.8, 0)
		end
	end

	-- one quiet line in the free corner: what is boosting you, and for how long
	self.boostT = (self.boostT or 0) - dt
	if self.boostT <= 0 then
		self.boostT = 0.5
		local text = ""
		for _, d in { { "party", "PARTY! x2 COINS" }, { "mega", "x2 COINS" } } do
			local r = self.app:remaining(d[1])
			if r > 0 then
				text ..= (text ~= "" and "\n" or "") .. string.format("%s %d:%02d", d[2], r // 60, r % 60)
			end
		end
		self.boostLabel.Text = text
		self.boostLabel.Visible = text ~= ""
	end

	-- nobody told you that you can hit the rocks yourself? now somebody did
	if not self.tapped and best <= 3 and self.time > (self.tapHint or 9) then
		self.tapHint = self.time + 22
		local peg = self.pegs[self.rng:NextInteger(4, 12)]
		if peg and self:pegActive(peg) then
			peg.wob = 0.45
			self:ring(peg.x, peg.y, C(255, 255, 255), 90)
			self:floatText(peg.x, peg.y - 26, "TAP THE ROCKS!", C(255, 255, 255), 16)
		end
	end
end

function Board:nuggetVsPeg(c, peg)
	if not peg or not self:pegActive(peg) then
		return
	end
	local nx, ny = circleVsCircle(c, peg.x, peg.y, NR)
	if not nx then
		return
	end
	local vn = c.vx * nx + c.vy * ny
	if vn < 0 then
		c.vx -= 1.4 * vn * nx
		c.vy -= 1.4 * vn * ny
	end
	if math.abs(nx) < 0.2 and ny < 0 then
		c.vx += (self.rng:NextNumber() < 0.5 and -1 or 1) * (40 + self.rng:NextNumber() * 40)
	end
	c.vx += (self.rng:NextNumber() - 0.5) * 20
	-- the ore it lands on wobbles a little
	if (peg.wob or 0) < 0.2 then
		peg.wob = 0.25
	end
end

function Board:stepNugget(c, h)
	if c.fx and self.rng:NextNumber() < c.fx.rate * 0.12 then
		self:emitFx(c.fx, c.x, c.y, 3)
	end
	if c.dead then
		return
	end
	c.life += h
	c.vy = math.min(c.vy + B.Gravity * h, 700)
	if c.target then
		c.vx = math.clamp((c.target - c.x) * 5, -260, 260)
		if c.magnet and c.life < 0.6 then
			c.vy = math.min(c.vy, 120)
		end
	end
	c.x += c.vx * h
	c.y += c.vy * h
	c.rot += c.vx * 3 * h
	collideWalls(c, NR)
	-- bounce off the ores (magnet nuggets fly straight to their cart)
	if not c.target and not c.fast and c.y > B.Top - B.RowGap and c.y < LAST_ROW_Y + B.RowGap then
		local ri = math.floor((c.y - B.Top) / B.RowGap + 0.5)
		for row = ri - 1, ri + 1 do
			local p1, p2 = self:rowPegs(row, c.x)
			self:nuggetVsPeg(c, p1)
			self:nuggetVsPeg(c, p2)
		end
		-- the golem is a wall for nuggets
		if self.golem.alive then
			local g = Mine.golemPos
			local half = GS / 2
			if math.abs(c.x - g.x) < half + NR and math.abs(c.y - g.y) < half + NR then
				if c.y < g.y - half then
					c.y = g.y - half - NR
					c.vy = -math.abs(c.vy) * 0.3
					c.vx += (c.x < g.x and -1 or 1) * 80
				else
					c.x = c.x < g.x and g.x - half - NR or g.x + half + NR
					c.vx = (c.x < g.x and -1 or 1) * math.abs(c.vx) * 0.5
				end
			end
		end
		unstick(c, h, self.rng)
	end
	if c.y > B.CartTop then
		c.dead = true
		local cart = Mine.cartAt(c.x)
		self:bumpCart(cart, 0.08)
		if c.id then
			self.app:queueCollect(c.id, cart)
		end
		for _ = 1, 3 do
			self:particle(c.x, B.CartTop + 8, (self.rng:NextNumber() - 0.5) * 100, -80 - self.rng:NextNumber() * 80, c.color, 3, 0.4)
		end
	elseif c.life > 14 then
		c.dead = true
	end
end

---------------------------------------------------------------- skills
function Board:useSkill(id)
	local lvl = (self.app.state.skillLevels or {})[id] or 0
	local n = Stats.skillPower(id, lvl)
	if id == "multiball" then
		for k = 1, n do
			local x = CX - B.DropSpread + (k - 1) * ((B.DropSpread * 2) / math.max(1, n - 1))
			self:spawnPick(x, "rain", B.DropY - (k % 3) * 14)
		end
	elseif id == "tnt" then
		self.tntCharges += n
	elseif id == "drill" then
		for k = 1, n do
			local x = n == 1 and self.aimX or (self.aimX + (k - (n + 1) / 2) * LANE)
			self:spawnPick(x, "drill", B.DropY - k * 6)
		end
	elseif id == "punch" then
		local g = Mine.golemPos
		if self.golem.alive then
			self.golem.hp -= n * self.app.stats.golemDamage
			self:paintGolem()
			self.golemV.scale.Scale = 0.6
			Style.play(self.golemV.im, "hurt")
		end
		self.shake = math.max(self.shake, 16)
		self:flash()
		self:ring(g.x, g.y, C(255, 90, 60), 300)
		self:ring(g.x, g.y, C(255, 230, 80), 200)
		self:burst(g.x, g.y, C(255, 120, 60), 40)
		self:floatText(g.x, g.y - 50, ({ "POW!", "KA-POW!", "WHAM!", "BONK!!" })[self.rng:NextInteger(1, 4)], C(255, 200, 60), 26)
	elseif id == "meteor" then
		for k = 1, n do
			table.insert(self.meteors, {
				x = Mine.CX + (self.rng:NextNumber() - 0.5) * 420,
				y = -40 - k * 90,
				ty = B.Top + self.rng:NextInteger(2, B.Rows - 1) * B.RowGap,
			})
		end
	elseif id == "magnet" then
		self:ring(Mine.CX, B.CartTop, C(255, 60, 100), W)
	elseif id == "warp" then
		self:ring(Mine.CX, H / 2, C(150, 130, 255), W * 1.2)
	end
end

-- lightning between two points
-- (v0.19: only a few at once and jagged, so late game powers never cover the board)
function Board:zapLine(x1, y1, x2, y2, color)
	self.zaps = self.zaps or 0
	if self.zaps >= MAX_ZAPS then
		return
	end
	self.zaps += 1
	local dx, dy = x2 - x1, y2 - y1
	local len = math.max(1, math.sqrt(dx * dx + dy * dy))
	local n = math.clamp(math.ceil(len / 45), 2, 6)
	local bolt = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = self.fxLayer })
	local px, py = x1, y1
	for i = 1, n do
		local j = i < n and (self.rng:NextNumber() - 0.5) * 20 or 0
		local qx, qy = x1 + dx * i / n - dy / len * j, y1 + dy * i / n + dx / len * j
		local sx, sy = qx - px, qy - py
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((px + qx) / 2, (py + qy) / 2),
			Size = UDim2.fromOffset(math.sqrt(sx * sx + sy * sy) + 1, 2),
			Rotation = math.deg(math.atan2(sy, sx)),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.15,
			Parent = bolt,
		})
		px, py = qx, qy
	end
	task.delay(0.12, function()
		self.zaps -= 1
		bolt:Destroy()
	end)
end

function Board:stepMeteors(dt)
	for i = #self.meteors, 1, -1 do
		local m = self.meteors[i]
		m.y += 900 * dt
		if not m.frame and m.y > -30 then
			m.frame = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(44, 44), Rotation = 45, ZIndex = 3, Parent = self.fxLayer }, "skill_meteor", C(255, 150, 40))
		end
		if m.frame then
			m.frame.Position = UDim2.fromOffset(m.x, m.y)
			self:particle(m.x + (self.rng:NextNumber() - 0.5) * 10, m.y - 14, (self.rng:NextNumber() - 0.5) * 40, -80, self.rng:NextNumber() < 0.5 and C(255, 200, 60) or C(255, 90, 30), 5, 0.4, 0)
		end
		if m.y >= m.ty then
			if m.frame then
				m.frame:Destroy()
			end
			table.remove(self.meteors, i)
			self:explode({ dead = false }, m.x, m.y, 95)
			self.shake = math.max(self.shake, 12)
		end
	end
end

---------------------------------------------------------------- effects
function Board:particle(x, y, vx, vy, color, size, life, gravity)
	if #self.particles >= MAX_PARTICLES then
		return
	end
	local set = self.app.settings
	if set and set.lowFx and self.rng:NextNumber() < 0.7 then
		return
	end
	local f = table.remove(self.particlePool)
	if not f then
		f = make("Frame", { Parent = self.fxLayer })
	end
	f.Visible = true
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 0
	f.Size = UDim2.fromOffset(size, size)
	table.insert(self.particles, { x = x, y = y, vx = vx, vy = vy, life = life, max = life, frame = f, g = gravity or 500 })
end

function Board:burst(x, y, color, n)
	for _ = 1, n do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 80 + self.rng:NextNumber() * 200
		self:particle(x, y, math.cos(a) * s, math.sin(a) * s, self.rng:NextNumber() < 0.25 and C(255, 255, 255) or color, self.rng:NextInteger(3, 6), 0.6)
	end
end

-- expanding neon ring (shockwave)
function Board:ring(x, y, color, size)
	if #self.rings >= MAX_RINGS then
		return
	end
	local f = table.remove(self.ringPool)
	if not f then
		f = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Parent = self.fxLayer }, C(255, 255, 255), "ring")
	end
	f.Visible = true
	f.ImageColor3 = color
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(size * 0.25, size * 0.25)
	table.insert(self.rings, { frame = f, size = size, life = 0.35, max = 0.35 })
end

function Board:floatText(x, y, text, color, size)
	local set = self.app.settings
	if set and set.popups == false and (size or 10) < 15 then
		return
	end
	-- the same small shout ("ZAP!", "SUPERNOVA!") shows at most once every 2 seconds
	if (size or 10) < 15 and string.sub(text, 1, 1) ~= "+" and string.sub(text, 1, 1) ~= "-" then
		self.said = self.said or {}
		if self.time < (self.said[text] or 0) then
			return
		end
		self.said[text] = self.time + 2
	end
	local lbl = table.remove(self.textPool)
	if not lbl then
		lbl = Style.label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(300, 24), Parent = self.textLayer })
		make("UIScale", { Name = "Pop", Parent = lbl })
	end
	lbl.Visible = true
	lbl.Text = text
	lbl.TextColor3 = color or GOLD
	lbl.TextSize = math.floor((size or 10) * 1.3)
	lbl.TextTransparency = 0
	lbl.TextStrokeTransparency = 0
	lbl.Pop.Scale = 1.6
	if #self.texts >= MAX_TEXTS then
		local old = table.remove(self.texts, 1)
		old.label.Visible = false
		table.insert(self.textPool, old.label)
	end
	table.insert(self.texts, { x = x, y = y, life = 1.0, label = lbl })
end

-- adds up small numbers and shows one total twice a second instead of one label per hit
function Board:tally(key, x, y, amount, sign, color, size)
	self.tallies = self.tallies or {}
	local t = self.tallies[key]
	if not t then
		t = { sum = 0, at = self.time + 0.15 }
		self.tallies[key] = t
	end
	t.x, t.y, t.sign, t.color, t.size = x, y, sign, color, size
	t.sum += amount
end

function Board:flushTallies()
	for _, t in self.tallies or {} do
		if t.sum > 0 and self.time >= t.at then
			self:floatText(t.x, t.y, t.sign .. Format.num(t.sum), t.color, t.size)
			t.sum = 0
			t.at = self.time + 0.6
		end
	end
end

function Board:flash()
	self.flashFrame.BackgroundTransparency = 0.5
end

function Board:celebrate(color, count)
	local cols = { color or GOLD, Style.Colors.gem, Style.Colors.xp, Style.Colors.blue, C(255, 255, 255) }
	for _ = 1, count or 70 do
		local x = self.rng:NextNumber() * W
		self:particle(x, -8, (self.rng:NextNumber() - 0.5) * 80, 60 + self.rng:NextNumber() * 200, cols[self.rng:NextInteger(1, #cols)], self.rng:NextInteger(3, 6), 1.6, 120)
	end
end

function Board:showRewards(list)
	for _, res in list do
		local kind = res[1]
		if kind == "c" then
			local coins, double, combo, cart, special = res[3], res[4], res[5], res[6], res[7]
			local x = Mine.cartX(cart or 5)
			local y = B.CartTop - 36
			local c = self.carts[cart or 5]
			local edge = c and c.edge or 0
			self:tally("cart" .. (cart or 5), x, B.CartTop - 34, coins, "+", edge >= 2 and Board.multColor(c.mult or 1) or GOLD, (double and 13 or 11) + math.min(5, edge))
			-- the coins play a little scale that climbs with your combo
			self.note = (self.time - (self.noteAt or -9) < 1.2) and (self.note or 0) + 1 or 0
			self.noteAt = self.time
			local scale = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 16, 14, 12, 9, 7, 4, 2 }
			self.app:sound("nugget", 0, 0.9 * 2 ^ (scale[self.note % #scale + 1] / 12))
			if special == "gold" then
				self.app:sound("jackpot", 0.1)
				self:floatText(x, y - 32, "GOLDEN x5!", GOLD, 15)
				self:ring(x, B.CartTop, GOLD, 120)
				self:burst(x, B.CartTop, GOLD, 16)
			elseif special == "crit" then
				self:floatText(x, y - 32, "CRIT x10!", C(255, 90, 60), 15)
				self:ring(x, B.CartTop, C(255, 90, 60), 100)
			elseif special == "rainbow" then
				self.app:sound("rainbow", 0)
				self:floatText(x, y - 40, "RAINBOW x25!!", Color3.fromHSV((self.time * 2) % 1, 0.7, 1), 19)
				for k = 0, 4 do
					self:ring(x, B.CartTop, Color3.fromHSV(k / 5, 0.8, 1), 100 + k * 40)
				end
				self:celebrate(nil, 40)
				self.shake = math.max(self.shake, 8)
			end
			if combo and combo > 1.0001 then
				self.comboValue = combo
				self.comboShow = 1.2
				self.comboScale.Scale = 1.2
			end
		elseif kind == "haul" then
			local coins, n, cart = res[2], res[3], res[4]
			local x = math.clamp(Mine.cartX(cart or 5), 120, W - 120)
			self:floatText(x, B.CartTop - 76, "BIG HAUL x" .. n .. "! +" .. Format.num(coins), C(255, 120, 240), 15)
			self:burst(Mine.cartX(cart or 5), B.CartTop, C(255, 120, 240), 26)
			self:ring(Mine.cartX(cart or 5), B.CartTop, C(255, 120, 240), 140)
			self.shake = math.max(self.shake, 5)
		elseif kind == "chest" then
			self.app:onPowerup(res[2])
		elseif kind == "fever" then
			self:startFever(res[2])
			self.app:onFever(res[2])
		elseif kind == "golem" then
			local zone, gems = res[2], res[3]
			local g = Mine.golemPos
			self.shake = math.max(self.shake, 14)
			self:burst(g.x, g.y, C(255, 60, 140), 50)
			self:burst(g.x, g.y, GOLD, 40)
			self:ring(g.x, g.y, C(255, 60, 200), 320)
			self:ring(g.x, g.y, GOLD, 220)
			self:floatText(g.x, g.y - 34, res[5] and "THE END?" or "BOSS DOWN!", C(255, 90, 200), 20)
			self:floatText(g.x, g.y, "+" .. Format.num(gems) .. " GEMS", Style.Colors.gem, 18)
			self.golem.alive = false
			self.golemV.holder.Visible = false
			self.golemV.bar.Visible = false
			self.app:onGolemSmashed(zone, gems, res[4], res[5])
		end
	end
end

---------------------------------------------------------------- v0.15 pets
-- equipped pets hover over the drop spot. MINER pets drop free pickaxes, BRAWLERS dash at
-- the boss, LUCKY pets sparkle. (Their stat bonuses are applied by the server.)
local PET_SIZE = 58
function Board:setPets(list)
	self.petV = self.petV or {}
	local want = {}
	for i, e in list do
		want[e.u] = i
	end
	for uid, v in self.petV do
		if not want[uid] then
			v.holder:Destroy()
			self.petV[uid] = nil
		end
	end
	local miners = {}
	for _, m in (self.app.stats.pets or {}).miners or {} do
		miners[m.u] = m.every
	end
	for i, e in list do
		local p = Config.PetById[e.id]
		local v = self.petV[e.u]
		if not v then
			local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(PET_SIZE, PET_SIZE), Position = UDim2.fromOffset(self.aimX, 20), BackgroundTransparency = 1, ZIndex = 8, Parent = self.world })
			local rar = Config.Rarities[p.rarity]
			local glow = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.9, 1.9), ImageTransparency = (e.t or 1) > 1 and 0.35 or 0.7, ZIndex = 8, Parent = holder }, (e.t or 1) == 2 and GOLD or rar.color)
			local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = holder }, Config.petImage(p), rar.color)
			if (e.t or 1) == 2 then
				im.ImageColor3 = C(255, 225, 130)
			end
			local sc = make("UIScale", { Scale = 0, Parent = holder })
			v = { holder = holder, im = im, glow = glow, sc = sc, x = self.aimX, y = 20, ph = self.rng:NextNumber() * 6, act = 2 + self.rng:NextNumber() * 3, dash = nil }
			self.petV[e.u] = v
		end
		v.e, v.p, v.slot, v.n = e, p, i, #list
		v.every = miners[e.u]
	end
end

function Board:updatePets(dt)
	if not self.petV then
		return
	end
	local g = Mine.golemPos
	for _, v in self.petV do
		local e, p = v.e, v.p
		v.sc.Scale = math.min(1, v.sc.Scale + dt * 3)
		-- formation: a little arc above the aim point
		local side = v.slot % 2 == 0 and 1 or -1 -- half on each side of the rig
		local off = side * (76 + (math.ceil(v.slot / 2) - 1) * 52)
		local tx = math.clamp(self.aimX + off, 24, W - 24)
		local ty = 40 + math.abs(off) * 0.1 + math.sin(self.time * 3 + v.ph) * 4
		if v.dash then
			v.dash.t += dt
			local k = v.dash.t / 0.7
			local out = k < 0.5 and k * 2 or (1 - k) * 2
			tx = tx + (g.x - tx) * out
			ty = ty + (g.y - ty) * out
			if not v.dash.hit and k >= 0.5 then
				v.dash.hit = true
				self:burst(g.x, g.y, Config.PetTypes.brawler.color, 10)
				self:floatText(g.x + self.rng:NextInteger(-20, 20), g.y - 40, "BONK!", Config.PetTypes.brawler.color, 12)
				self.app:sound("bonk", 0.15)
				self.golemV.scale.Scale = 0.9
				Style.play(self.golemV.im, "hurt")
			end
			if k >= 1 then
				v.dash = nil
			end
		end
		v.x += (tx - v.x) * math.min(1, dt * 6)
		v.y += (ty - v.y) * math.min(1, dt * 6)
		v.holder.Position = UDim2.fromOffset(v.x, v.y)
		v.holder.Rotation = math.sin(self.time * 2 + v.ph) * 8 + (v.dash and 25 or 0)
		v.glow.Rotation = self.time * 40
		if (e.t or 1) == 3 then
			local c = Color3.fromHSV((self.time * 0.5 + v.ph) % 1, 0.6, 1)
			v.im.ImageColor3 = c
			v.glow.ImageColor3 = c
		end
		if e.sh and self.rng:NextNumber() < dt * 3 then
			self:particle(v.x + self.rng:NextInteger(-14, 14), v.y + self.rng:NextInteger(-14, 14), 0, -20, C(255, 255, 255), 3, 0.6, 0)
		end
		-- actions
		v.act -= dt
		if v.act <= 0 then
			if p.type == "miner" and v.every then
				v.act = v.every
				self:spawnPick(v.x, "pet", v.y + 10)
				v.sc.Scale = 1.3
				self:particle(v.x, v.y, 0, -30, Config.PetTypes.miner.color, 4, 0.5, 0)
			elseif p.type == "brawler" then
				v.act = 3 + self.rng:NextNumber() * 2
				if self.golem.alive and not v.dash then
					v.dash = { t = 0 }
				end
			else
				v.act = 4 + self.rng:NextNumber() * 3
				for _ = 1, 6 do
					self:particle(v.x, v.y, self.rng:NextInteger(-50, 50), self.rng:NextInteger(-60, -10), Config.PetTypes.lucky.color, 3, 0.7, 60)
				end
				v.sc.Scale = 1.2
			end
		end
		if v.sc.Scale > 1 then
			v.sc.Scale = math.max(1, v.sc.Scale - dt * 1.5)
		end
	end
end

---------------------------------------------------------------- lucky stars & events
-- a clickable sprite on the board; hovering it stops the click from dropping a pickaxe
function Board:clickable(name, size, color, onClick)
	local btn = make("ImageButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Image = Style.imageId(name) or "",
		ResampleMode = Enum.ResamplerMode.Default,
		ZIndex = 10,
		Parent = self.world,
	})
	if not Style.imageId(name) then
		btn.BackgroundTransparency = 0
		btn.BackgroundColor3 = color
	end
	Style.animate(btn, name)
	Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.2, 2.2), ImageTransparency = 0.35, ZIndex = 9, Parent = btn }, color)
	local sc = make("UIScale", { Parent = btn })
	btn.MouseEnter:Connect(function()
		self.overClickable = true
	end)
	btn.MouseLeave:Connect(function()
		self.overClickable = false
	end)
	btn.Activated:Connect(onClick)
	return btn, sc
end

function Board:showStar(n, life)
	if self.star then
		self.star.btn:Destroy()
	end
	local fromLeft = self.rng:NextNumber() < 0.5
	local st = { n = n, t = 0, life = life, fromLeft = fromLeft, y0 = 120 + self.rng:NextNumber() * 260 }
	st.btn, st.sc = self:clickable("lucky_star", 56, GOLD, function()
		if self.star ~= st then
			return
		end
		self.star = nil
		self.overClickable = false
		local x, y = st.btn.Position.X.Offset, st.btn.Position.Y.Offset
		st.btn:Destroy()
		self:burst(x, y, GOLD, 30)
		self:ring(x, y, GOLD, 160)
		self.shake = math.max(self.shake, 6)
		task.spawn(function()
			self.app:clickStar(n)
		end)
	end)
	self.star = st
	self:floatText(fromLeft and 110 or W - 110, st.y0 - 44, "LUCKY STAR!", GOLD, 12)
	self.app:sound("chest", 0)
end

function Board:meteorShower(n)
	for k = 1, n do
		table.insert(self.meteors, {
			x = Mine.CX + (self.rng:NextNumber() - 0.5) * 460,
			y = -40 - k * 70,
			ty = B.Top + self.rng:NextInteger(2, B.Rows - 1) * B.RowGap,
		})
	end
end

function Board:spawnGiant()
	local b = self:spawnPick(CX + (self.rng:NextNumber() - 0.5) * 60, "giant", -40)
	b.frame.Glow.BackgroundColor3 = GOLD
	b.frame.Glow.BackgroundTransparency = 0.5
	self.shake = math.max(self.shake, 10)
end

function Board:cashRain(coins)
	for _ = 1, 60 do
		self:particle(self.rng:NextNumber() * W, -10 - self.rng:NextNumber() * 60, (self.rng:NextNumber() - 0.5) * 40, 200 + self.rng:NextNumber() * 200, self.rng:NextNumber() < 0.7 and GOLD or C(255, 255, 255), self.rng:NextInteger(4, 7), 2.2, 300)
	end
	self:floatText(CX, H * 0.4, "+" .. Format.num(coins or 0), GOLD, 26)
	self.app:sound("jackpot", 0)
end

function Board:endCritter()
	local c = self.critter
	if c and c.btn then
		c.btn:Destroy()
	end
	if c and c.rope then
		c.rope:Destroy()
	end
	self.critter = nil
	self.overClickable = false
end

function Board:showGoblin(n, dur)
	self:endCritter()
	local gb = { n = n, t = 0, life = dur or 8, kind = "goblin", dir = self.rng:NextNumber() < 0.5 and 1 or -1 }
	gb.btn, gb.sc = self:clickable("goblin", 54, C(90, 220, 90), function()
		if self.critter ~= gb then
			return
		end
		local x, y = gb.btn.Position.X.Offset, gb.btn.Position.Y.Offset
		self:endCritter()
		self:burst(x, y, Style.Colors.gem, 40)
		self:ring(x, y, Style.Colors.gem, 180)
		task.spawn(function()
			self.app:eventClick(n)
		end)
	end)
	self.critter = gb
	self:floatText(CX, B.CartTop - 110, "GEM GOBLIN!", C(120, 255, 120), 15)
end

function Board:showPinata(n, dur)
	self:endCritter()
	local pn = { n = n, t = 0, life = dur or 12, kind = "pinata", clicks = 0 }
	pn.btn, pn.sc = self:clickable("pinata", 80, C(255, 120, 200), function()
		if self.critter ~= pn then
			return
		end
		pn.sc.Scale = 1.3
		pn.hitT = 0.3
		local x, y = pn.btn.Position.X.Offset, pn.btn.Position.Y.Offset
		self:burst(x, y, Color3.fromHSV(self.rng:NextNumber(), 0.7, 1), 10)
		self.app:sound("hit", 0, 0.8 + pn.clicks * 0.08)
		task.spawn(function()
			local res = self.app:eventClick(n)
			if self.critter ~= pn or not res then
				return
			end
			if res.clicks then
				pn.clicks = res.clicks
				pn.count.Text = res.clicks .. " / 10"
			end
			if res.done then
				self:endCritter()
				self:celebrate(nil, 120)
				self:ring(x, y, C(255, 120, 200), 260)
				self.shake = math.max(self.shake, 12)
			end
		end)
	end)
	pn.rope = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CX, 75), Size = UDim2.fromOffset(2, 150), BackgroundColor3 = C(240, 230, 210), ZIndex = 9, Parent = self.world })
	pn.count = Style.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4), Size = UDim2.fromOffset(100, 18), Text = "0 / 10", TextSize = 12, ZIndex = 11, Parent = pn.btn })
	self.critter = pn
	self:floatText(CX, 270, "WHACK THE PINATA!", C(255, 150, 220), 15)
end

-- THE BACKROOMS: a shadow that drifts along the bottom. Click it before it fades.
function Board:showEntity(n, life, ev)
	self:endCritter()
	local sprite = ev and ev.sprite or "entity"
	local en = { n = n, t = 0, life = life or 7, kind = "entity", sprite = sprite, dir = self.rng:NextNumber() < 0.5 and 1 or -1 }
	en.btn, en.sc = self:clickable(sprite, 64, C(240, 230, 160), function()
		if self.critter ~= en then
			return
		end
		local x, y = en.btn.Position.X.Offset, en.btn.Position.Y.Offset
		self:endCritter()
		self:burst(x, y, C(240, 230, 160), 40)
		self:ring(x, y, Style.Colors.gem, 180)
		task.spawn(function()
			self.app:eventClick(n)
		end)
	end)
	en.btn.Size = sprite == "entity" and UDim2.fromOffset(48, 72) or UDim2.fromOffset(64, 64)
	self.critter = en
	self:floatText(CX, B.CartTop - 110, ev and ev.text or "CLICK THE ENTITY!", C(240, 230, 160), 14)
end

-- BRAINROT BAY: three silly critters bounce down. Each click pays coins.
function Board:showRain(n, life, ev)
	for _, r in self.rain or {} do
		r.btn:Destroy()
	end
	self.rain = {}
	local names = ev and ev.sprites or { "critter_banana", "critter_rock", "critter_cup" }
	for i = 1, 3 do
		local r = { n = n, t = 0, life = life or 10, x = 90 + (i - 1) * (W - 180) / 2, y = -40 - i * 50, vx = (self.rng:NextNumber() - 0.5) * 120, vy = 0 }
		r.btn, r.sc = self:clickable(names[i], 60, (ev and ev.flakes) and C(220, 240, 255) or Color3.fromHSV(self.rng:NextNumber(), 0.6, 1), function()
			if r.dead then
				return
			end
			r.dead = true
			local x, y = r.x, r.y
			r.btn:Destroy()
			self.overClickable = false
			self:burst(x, y, GOLD, 30)
			self:ring(x, y, GOLD, 160)
			self.app:sound("jackpot", 0.1)
			task.spawn(function()
				local res = self.app:eventClick(n)
				if res and res.coins then
					self:floatText(x, y - 30, "+" .. Format.num(res.coins), GOLD, 18)
				elseif res and res.flakes then
					self:floatText(x, y - 30, "+" .. res.flakes .. " FLAKES", Config.Frostfall.color, 18)
				end
			end)
		end)
		table.insert(self.rain, r)
	end
	self:floatText(CX, 140, ev and ev.text or "BRAINROT RAIN!", C(255, 150, 220), 16)
end

function Board:updateWorld(dt)
	-- falling critters
	if self.rain then
		local alive = 0
		for _, r in self.rain do
			if not r.dead then
				r.t += dt
				if r.t > r.life then
					r.dead = true
					r.btn:Destroy()
				else
					alive += 1
					r.vy = math.min(r.vy + 300 * dt, 260)
					r.x += r.vx * dt
					r.y += r.vy * dt
					if r.x < 40 or r.x > W - 40 then
						r.vx = -r.vx
						r.x = math.clamp(r.x, 40, W - 40)
					end
					if r.y > B.CartTop - 40 then
						r.y = B.CartTop - 40
						r.vy = -math.abs(r.vy) * 0.85 - 120
					end
					r.btn.Position = UDim2.fromOffset(r.x, r.y)
					r.btn.Rotation = math.sin(r.t * 6) * 18
					r.sc.Scale = 1 + 0.08 * math.sin(r.t * 12)
				end
			end
		end
		if alive == 0 then
			self.rain = nil
			self.overClickable = false
		end
	end
	local wid = self.worldId
	-- LIGHTS OUT
	if not self.darkOverlay then
		self.darkOverlay = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, ZIndex = 8, Active = false, Parent = self.world })
	end
	if wid == "backrooms" then
		local lo = Config.LightsOut
		local t = workspace:GetServerTimeNow() % lo.period
		local dark = t < lo.dark
		local a = 1
		if dark then
			a = 0.35
			if t < 0.5 or (t > 1.0 and t < 1.2) then
				a = self.rng:NextNumber() < 0.5 and 0.2 or 0.9 -- flicker
			end
		end
		self.darkOverlay.BackgroundTransparency = a
		if dark and not self.wasDark then
			self:floatText(CX, H * 0.3, "LIGHTS OUT! x" .. lo.mult .. " COINS", C(255, 240, 150), 20)
			self.app:sound("shatter", 0)
		end
		self.wasDark = dark
	else
		self.darkOverlay.BackgroundTransparency = 1
		self.wasDark = false
	end
	-- CHAOS CARTS
	if wid == "brainrot" then
		local e = math.floor(workspace:GetServerTimeNow() / Config.ChaosPeriod)
		if e ~= self.chaosEpoch then
			local first = self.chaosEpoch == nil
			self.chaosEpoch = e
			self:refreshCarts()
			if not first then
				self:floatText(CX, B.CartTop - 90, "SHUFFLE!", C(255, 150, 220), 18)
				for k in self.carts do
					self:bumpCart(k, 0.5)
				end
				self.shake = math.max(self.shake, 6)
			end
		end
	end
end

-- v0.16 boss personality (Config.BossLook, keyed by the boss): idle motion + a signature move
function Board:updateBoss(dt)
	local g = self.golem
	local v = self.golemV
	if not (g and g.alive and v and v.holder.Visible) then
		return
	end
	local z = Config.Zones[self.app.state.zone or 1] or Config.Zones[1]
	local look = Config.BossLook[z.boss] or { color = C(255, 255, 255), taunt = "!", move = "burst" }
	local gp = Mine.golemPos
	self.bossT = (self.bossT or 0) + dt
	local t = self.bossT
	local col = look.color
	-- idle
	local x, y, rot = gp.x, gp.y + math.sin(t * 2) * 3, math.sin(t * 1.5) * 3
	if look.idle == "bounce" then
		y = gp.y - math.abs(math.sin(t * 4)) * 14
	elseif look.idle == "float" then
		y = gp.y + math.sin(t * 0.9) * 10
		rot = math.sin(t * 0.7) * 6
	elseif look.idle == "glitch" then
		if self.rng:NextNumber() < 0.1 then
			x += self.rng:NextInteger(-6, 6)
			v.im.ImageColor3 = self.rng:NextNumber() < 0.5 and C(255, 120, 255) or C(120, 255, 160)
		else
			v.im.ImageColor3 = C(255, 255, 255)
		end
	elseif look.idle == "fade" then
		v.im.ImageTransparency = 0.5 + 0.45 * math.sin(t * 1.3)
	elseif look.idle == "rage" and g.hp < g.max * 0.3 then
		x += self.rng:NextInteger(-2, 2)
		v.im.ImageColor3 = C(255, 150, 150)
	end
	v.holder.Position = UDim2.fromOffset(x, y)
	v.holder.Rotation = rot
	if self.rng:NextNumber() < 0.15 then
		self:particle(x + self.rng:NextInteger(-30, 30), y + self.rng:NextInteger(-30, 30), (self.rng:NextNumber() - 0.5) * 40, -30 - self.rng:NextNumber() * 30, col, 3, 0.8, 0)
	end
	-- signature move
	if t >= (self.bossNext or 4) then
		self.bossNext = t + 5 + self.rng:NextNumber() * 3
		self:floatText(x, y - 70, look.taunt, col, 16)
		v.scale.Scale = 1.12
		Style.play(v.im, "attack")
		local mv = look.move
		if mv == "stomp" then
			self.shake = math.max(self.shake, 7)
			for _, peg in self.pegs do
				peg.wob = 0.3
			end
		elseif mv == "explode" then
			self:explode(nil, x + self.rng:NextInteger(-120, 120), y + self.rng:NextInteger(40, 160), 60)
		elseif mv == "zap" then
			for _ = 1, 3 do
				local peg = self.pegs[self.rng:NextInteger(1, #self.pegs)]
				self:zapLine(x, y, peg.x, peg.y, col)
			end
		elseif mv == "rain" then
			for _ = 1, 8 do
				self:particle(self.rng:NextInteger(40, W - 40), 20, (self.rng:NextNumber() - 0.5) * 100, 300, col, 5, 1.2, 0)
			end
		else
			self:burst(x, y, col, 30)
			self:ring(x, y, col, 140)
		end
	end
end

function Board:updateEvents(dt)
	self:updateWorld(dt)
	self:updateSpecials()
	self:updateBoss(dt)
	local st = self.star
	if st then
		st.t += dt
		local p = st.t / st.life
		if p >= 1 then
			st.btn:Destroy()
			self.star = nil
			self.overClickable = false
		else
			local x = st.fromLeft and (-30 + p * (W + 60)) or (W + 30 - p * (W + 60))
			local y = st.y0 + math.sin(st.t * 2.4) * 40
			st.btn.Position = UDim2.fromOffset(x, y)
			st.btn.Rotation = st.t * 120
			st.sc.Scale = 1 + 0.12 * math.sin(st.t * 10)
			if self.rng:NextNumber() < 0.6 then
				self:particle(x, y, (st.fromLeft and -1 or 1) * 60, (self.rng:NextNumber() - 0.5) * 40, self.rng:NextNumber() < 0.5 and GOLD or C(255, 255, 255), 4, 0.6, 0)
			end
		end
	end
	local c = self.critter
	if not c then
		return
	end
	c.t += dt
	if c.t >= c.life then
		local kind = c.kind
		self:endCritter()
		self:floatText(CX, H * 0.45, kind == "goblin" and "THE GOBLIN GOT AWAY!" or (kind == "entity" and "IT VANISHED..." or "THE PINATA FLEW OFF!"), C(200, 200, 220), 13)
	elseif c.kind == "entity" then
		local p = c.t / c.life
		local x = c.dir > 0 and (60 + p * (W - 120)) or (W - 60 - p * (W - 120))
		if c.sprite == "critter_superstar" then
			-- bounces across the board, spinning, leaving sparkles
			local y = B.CartTop - 60 - math.abs(math.sin(c.t * 4.5)) * 260
			c.btn.Position = UDim2.fromOffset(x, y)
			c.btn.Rotation = c.t * 240 * c.dir
			c.btn.ImageColor3 = Color3.fromHSV((c.t * 1.5) % 1, 0.35, 1)
			if self.rng:NextNumber() < 0.5 then
				self:particle(x, y, (self.rng:NextNumber() - 0.5) * 80, (self.rng:NextNumber() - 0.5) * 80, Color3.fromHSV(self.rng:NextNumber(), 0.6, 1), 4, 0.5, 0)
			end
		elseif c.sprite == "critter_ufo" then
			-- drifts high across the sky with a tractor beam
			local y = 120 + math.sin(c.t * 3) * 30
			c.btn.Position = UDim2.fromOffset(x + math.sin(c.t * 5) * 20, y)
			c.btn.Rotation = math.sin(c.t * 4) * 8
			if self.rng:NextNumber() < 0.4 then
				self:particle(x, y + 24, (self.rng:NextNumber() - 0.5) * 30, 160, C(140, 255, 160), 4, 0.6, 0)
			end
		else
			c.btn.Position = UDim2.fromOffset(x, B.CartTop - 70 + math.sin(c.t * 2) * 6)
			c.btn.ImageTransparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(c.t * 7))
		end
	elseif c.kind == "goblin" then
		-- zig-zags along the bottom, hopping
		local p = c.t / c.life
		local x = c.dir > 0 and (40 + p * (W - 80)) or (W - 40 - p * (W - 80))
		x += math.sin(c.t * 3) * 50
		local y = B.CartTop - 40 - math.abs(math.sin(c.t * 8)) * 26
		c.btn.Position = UDim2.fromOffset(x, y)
		c.btn.Rotation = math.sin(c.t * 16) * 10
		if self.rng:NextNumber() < 0.3 then
			self:particle(x, y + 20, 0, -40, Style.Colors.gem, 3, 0.5)
		end
	else
		-- pinata swings on its rope
		local a = math.sin(c.t * 2.2) * 0.35
		local x, y = CX + math.sin(a) * 190, 190 * math.cos(a)
		-- GUI objects rotate around their centre, so the rope is placed at its midpoint
		c.rope.Position = UDim2.fromOffset(CX + math.sin(a) * 75, 75 * math.cos(a))
		c.rope.Rotation = -math.deg(a)
		c.btn.Position = UDim2.fromOffset(x, y)
		c.btn.Rotation = -math.deg(a) + ((c.hitT or 0) > 0 and math.sin(c.t * 60) * 15 or 0)
		c.hitT = (c.hitT or 0) - dt
		c.sc.Scale = 1 + (c.sc.Scale - 1) * math.exp(-dt * 10)
	end
end

---------------------------------------------------------------- trails & ambience
-- v0.11 relic effects (fire, lightning, rainbow, void...) for the rarest items
function Board:emitFx(fx, x, y, size)
	local r = self.rng
	local col
	if fx.rainbow then
		col = Color3.fromHSV((self.time * 1.2 + r:NextNumber() * 0.2) % 1, 0.75, 1)
	elseif fx.colors then
		col = fx.colors[r:NextInteger(1, #fx.colors)]
	else
		col = fx.color
	end
	if fx.dark and r:NextNumber() < 0.4 then
		col = C(20, 0, 40)
	end
	self:particle(x + (r:NextNumber() - 0.5) * 10, y + (r:NextNumber() - 0.5) * 10, (r:NextNumber() - 0.5) * 50, -20 - r:NextNumber() * 40, col, size or 4, 0.45, -40)
	if fx.zap and r:NextNumber() < 0.08 then
		self:zapLine(x, y, x + (r:NextNumber() - 0.5) * 60, y + (r:NextNumber() - 0.5) * 60, col)
	end
end

function Board:emitTrail(b)
	-- VIP: a golden sparkle behind every pickaxe
	if (self.app.state.passes or {}).vip and self.rng:NextNumber() < 0.6 then
		self:particle(b.x + (self.rng:NextNumber() - 0.5) * 12, b.y, 0, 14, self.rng:NextNumber() < 0.5 and GOLD or C(255, 248, 200), 4, 0.45, 0)
	end
	local x, y = b.x, b.y
	if b.fx and self.rng:NextNumber() < b.fx.rate then
		self:emitFx(b.fx, x, y)
	end
	if b.shiny and self.rng:NextNumber() < 0.3 then
		self:particle(x + (self.rng:NextNumber() - 0.5) * 16, y + (self.rng:NextNumber() - 0.5) * 16, 0, 0, C(255, 255, 255), 3, 0.4, 0)
	end
	if b.kind == "tnt" then
		self:particle(x - 2, y - 2, (self.rng:NextNumber() - 0.5) * 30, -30, self.rng:NextNumber() < 0.5 and C(255, 210, 60) or C(120, 120, 120), 3, 0.35, -40)
		return
	elseif b.kind == "star" then
		self:particle(x - 2 + (self.rng:NextNumber() - 0.5) * 10, y - 2 + (self.rng:NextNumber() - 0.5) * 10, 0, 0, self.rng:NextNumber() < 0.5 and GOLD or C(255, 255, 255), 4, 0.5, 0)
		return
	elseif b.kind == "drill" then
		self:particle(x - 2, y - 10, (self.rng:NextNumber() - 0.5) * 60, -40, DRILL_COLOR, 3, 0.3)
		return
	end
	local skin = b.skin
	local col = skin.trailColor
	local style = skin.trail
	if style == "flame" then
		self:particle(x - 2 + (self.rng:NextNumber() - 0.5) * 6, y - 2, 0, -40, self.rng:NextNumber() < 0.5 and col or C(255, 220, 90), 3, 0.3, -120)
	elseif style == "spark" then
		self:particle(x - 1, y - 1, (self.rng:NextNumber() - 0.5) * 60, (self.rng:NextNumber() - 0.5) * 60, col, 2, 0.35, 0)
	elseif style == "drip" then
		self:particle(x - 2, y + 2, 0, 20, col, 3, 0.5, 400)
	elseif style == "rainbow" then
		self:particle(x - 2, y - 2, 0, 0, Color3.fromHSV((self.time * 1.5) % 1, 0.8, 1), 4, 0.4, 0)
	elseif style == "star" then
		self:particle(x - 1 + (self.rng:NextNumber() - 0.5) * 8, y - 1 + (self.rng:NextNumber() - 0.5) * 8, 0, 0, self.rng:NextNumber() < 0.3 and C(255, 255, 255) or col, 2, 0.6, 0)
	else
		self:particle(x - 2, y - 2, 0, 0, col, 3, 0.16, 0)
	end
end

function Board:updateAmbient(dt)
	local z = Config.Zones[self.zone]
	if not z then
		return
	end
	self.ambientT -= dt
	if self.ambientT > 0 then
		return
	end
	self.ambientT = 0.14
	local kind, col = z.ambient, z.amb
	-- UPDATE 1 FROSTFALL: light snow on every zone during the event
	if kind ~= "snow" and Config.frostfallActive(os.time()) then
		self:particle(self.rng:NextNumber() * W, -4, (self.rng:NextNumber() - 0.5) * 20, 36, C(235, 245, 255), 2, 6, 0)
	end
	local x = self.rng:NextNumber() * W
	if kind == "snow" then
		self:particle(x, -4, (self.rng:NextNumber() - 0.5) * 20, 40, col, 2, 6, 0)
	elseif kind == "ember" then
		self:particle(x, H, (self.rng:NextNumber() - 0.5) * 20, -60 - self.rng:NextNumber() * 40, col, 2, 5, 0)
	elseif kind == "sparkle" or kind == "star" then
		self:particle(x, self.rng:NextNumber() * H, 0, 0, col, 2, 0.8, 0)
	elseif kind == "spore" then
		self:particle(x, self.rng:NextNumber() * H, (self.rng:NextNumber() - 0.5) * 16, -14, col, 2, 3, 0)
	elseif kind == "sand" then
		self:particle(-2, self.rng:NextNumber() * H, 50 + self.rng:NextNumber() * 30, 6, col, 2, 6, 0)
	else
		self:particle(x, self.rng:NextNumber() * H, 4, 6, col, 2, 3, 0)
	end
end

---------------------------------------------------------------- frame update
function Board:update(dt)
	dt = math.min(dt, 1 / 20)
	self.time += dt
	local app = self.app

	-- dropping (rain pickaxes from skills don't count toward the limit)
	local normal = 0
	for _, b in self.picks do
		if b.kind == "normal" or b.kind == "tnt" or b.kind == "star" then
			normal += 1
		end
	end
	self.normalCount = normal
	self.dropTimer -= dt
	if self.dropTimer <= 0 then
		if self.holding then
			self:tryDrop(self.aimX)
		elseif app.auto and app.stats.autoDrop then
			self:tryDrop(self.aimX + (self.rng:NextNumber() - 0.5) * 40)
		end
	end

	-- physics
	local steps = math.max(1, math.ceil(dt / (1 / 240)))
	local h = dt / steps
	for _ = 1, steps do
		for _, b in self.picks do
			self:stepPick(b, h)
		end
	end
	local nsteps = math.max(1, math.ceil(steps / 2))
	local hn = dt / nsteps
	for _ = 1, nsteps do
		for _, c in self.nuggets do
			self:stepNugget(c, hn)
		end
	end
	self:animatePegs(dt)

	-- block bounce-back
	for _, peg in self.pegs do
		local s = peg.scale.Scale
		if s ~= 1 then
			peg.scale.Scale = 1 + (s - 1) * math.exp(-dt * 14)
			if math.abs(peg.scale.Scale - 1) < 0.01 then
				peg.scale.Scale = 1
			end
		end
		local f = peg.flash.ImageTransparency
		if f < 1 then
			peg.flash.ImageTransparency = math.min(1, f + dt * 4)
		end
		-- better ores pulse gently
		if peg.glowBase and peg.glowBase < 1 and peg.canMine then
			peg.glow.ImageTransparency = peg.glowBase + 0.12 * math.sin(self.time * 3 + peg.i)
		end
	end
	local gs = self.golemV.scale.Scale
	if gs < 0.98 then
		self.golemV.scale.Scale = math.min(1, gs + dt * 2.5)
	end

	-- chest
	if self.chest then
		if self.time > self.chest.expires then
			self.chest = nil
			self.chestV.Visible = false
		else
			local s = self.chestScale.Scale
			self.chestScale.Scale = s < 1 and math.min(1, s + dt * 4) or 1 + 0.08 * math.sin(self.time * 8)
		end
	end

	-- pickaxes render + cleanup
	self.trailT -= dt
	local trail = self.trailT <= 0
	if trail then
		self.trailT = 0.035
	end
	for i = #self.picks, 1, -1 do
		local b = self.picks[i]
		if b.dead then
			b.frame.Visible = false
			table.insert(self.pickPool, b.frame)
			table.remove(self.picks, i)
		else
			b.rot += (b.spin or (b.vx * 2 + 220)) * dt
			b.frame.Position = UDim2.fromOffset(b.x, b.y)
			b.frame.Rotation = b.kind == "drill" and 135 or b.rot
			local pop = b.frame.Pop
			pop.Scale = 1 + (pop.Scale - 1) * math.exp(-dt * 12)
			if trail then
				self:emitTrail(b)
			end
			-- last hit left: flash red
			if b.energy == 1 and b.maxEnergy > 1 then
				b.frame.ImageColor3 = (self.time * 8) % 2 < 1 and C(255, 120, 120) or C(255, 255, 255)
			elseif b.kind == "star" then
				b.frame.ImageColor3 = (self.time * 10) % 2 < 1 and C(255, 240, 140) or C(255, 255, 255)
			elseif b.skin.trail == "rainbow" and b.kind ~= "drill" then
				b.frame.ImageColor3 = Color3.fromHSV((self.time * 0.6 + b.life * 0.3) % 1, 0.45, 1)
			end
		end
	end
	for i = #self.nuggets, 1, -1 do
		local c = self.nuggets[i]
		if c.dead then
			c.frame.Visible = false
			table.insert(self.nuggetPool, c.frame)
			table.remove(self.nuggets, i)
		else
			c.frame.Position = UDim2.fromOffset(c.x, c.y)
			c.frame.Rotation = c.rot
		end
	end

	-- carts bounce back
	for _, cart in self.carts do
		if cart.scale.Scale > 1 then
			cart.scale.Scale = 1 + (cart.scale.Scale - 1) * math.exp(-dt * 10)
		end
	end

	self:flushTallies()
	self:updateAmbient(dt)
	self:stepMeteors(dt)
	self:updateEvents(dt)
	self:updatePets(dt)
	self:updateHandsOn(dt)
	for _, bl in self.blobs do
		local a = self.time * bl.sp + bl.ph
		bl.f.Position = UDim2.fromOffset(CX + math.cos(a) * W * 0.35, H * 0.5 + math.sin(a * 1.3) * H * 0.35)
	end
	-- golem breathes
	if self.golem.alive and self.golemV.scale.Scale >= 1 then
		self.golemV.scale.Scale = 1 + 0.035 * math.sin(self.time * 3)
	end
	-- carts rock gently
	for k, cart in self.carts do
		cart.holder.Rotation = math.sin(self.time * 2.5 + k) * 2.5
	end

	-- twinkling stars
	for _, st in self.stars do
		st.f.BackgroundTransparency = 0.35 + 0.5 * (0.5 + 0.5 * math.sin(self.time * st.sp + st.ph))
	end

	-- fever: rainbow walls, confetti, bars
	if self.fever and self.time > (self.feverEnd or 0) then
		self.fever = false
		local z = Mine.zone(self.zone)
		self:setWallColor(lighten(z.tint, 0.3))
		self.spot.ImageColor3 = z.tint
	end
	local fp = self.fever and math.clamp(((self.feverEnd or 0) - self.time) / 10, 0, 1) or self.feverP
	for _, f in self.feverFills do
		f.Size = UDim2.fromScale(1, fp)
		f.BackgroundColor3 = self.fever and Color3.fromHSV((self.time * 1.5) % 1, 0.7, 1) or C(255, 120, 50)
	end
	self.feverLabel.Text = self.fever and "FEVER!" or (math.floor(fp * 100) .. "%")
	if self.fever then
		local hc = Color3.fromHSV((self.time * 0.8) % 1, 0.7, 1)
		self:setWallColor(hc)
		self.spot.ImageColor3 = hc
		if self.rng:NextNumber() < 0.5 then
			self:particle(self.rng:NextNumber() * W, -6, (self.rng:NextNumber() - 0.5) * 60, 160 + self.rng:NextNumber() * 120, Color3.fromHSV(self.rng:NextNumber(), 0.8, 1), self.rng:NextInteger(3, 6), 2, 60)
		end
	end

	-- combo
	if self.comboShow > 0 then
		self.comboShow -= dt
		local v = self.comboValue
		local col = v >= 2.5 and C(255, 70, 70) or v >= 1.8 and Style.Colors.gem or v >= 1.3 and GOLD or Style.Colors.text
		self.comboLabel.Text = string.format("COMBO x%.2f", v)
		self.comboLabel.TextColor3 = col
		self.comboLabel.TextTransparency = math.clamp(1 - self.comboShow / 0.4, 0, 1)
		self.comboScale.Scale = 1 + (self.comboScale.Scale - 1) * math.exp(-dt * 10)
	else
		self.comboLabel.Text = ""
	end

	-- particles
	for i = #self.particles, 1, -1 do
		local p = self.particles[i]
		p.life -= dt
		if p.life <= 0 then
			p.frame.Visible = false
			table.insert(self.particlePool, p.frame)
			table.remove(self.particles, i)
		else
			p.vy += p.g * dt
			p.x += p.vx * dt
			p.y += p.vy * dt
			p.frame.Position = UDim2.fromOffset(math.floor(p.x), math.floor(p.y))
			p.frame.BackgroundTransparency = 1 - math.min(1, p.life / p.max * 1.5)
		end
	end

	-- rings
	for i = #self.rings, 1, -1 do
		local r = self.rings[i]
		r.life -= dt
		if r.life <= 0 then
			r.frame.Visible = false
			table.insert(self.ringPool, r.frame)
			table.remove(self.rings, i)
		else
			local t = 1 - r.life / r.max
			local sz = r.size * (0.25 + 0.75 * (1 - (1 - t) ^ 2))
			r.frame.Size = UDim2.fromOffset(sz, sz)
			r.frame.ImageTransparency = 0.1 + 0.9 * t
		end
	end

	-- floating text
	for i = #self.texts, 1, -1 do
		local t = self.texts[i]
		t.life -= dt
		if t.life <= 0 then
			t.label.Visible = false
			table.insert(self.textPool, t.label)
			table.remove(self.texts, i)
		else
			t.y -= 40 * dt
			t.label.Position = UDim2.fromOffset(t.x, math.floor(t.y))
			local pop = t.label.Pop
			pop.Scale = 1 + (pop.Scale - 1) * math.exp(-dt * 14)
			local a = t.life < 0.35 and (1 - t.life / 0.35) or 0
			t.label.TextTransparency = a
			t.label.TextStrokeTransparency = a
		end
	end

	-- the rig follows the aim, sways into the move and kicks when it lets go
	local ax = self.aimX
	local ready = self.dropTimer <= 0 and self.normalCount < self:maxPicks()
	local before = self.rigX
	self.rigX += (ax - self.rigX) * math.min(1, dt * 16)
	local cy = RIG_Y
	Style.setImage(self.aim, self.fever and "rig_fever" or "rig", C(230, 230, 255))
	self.aim.Position = UDim2.fromOffset(self.rigX, cy)
	self.aim.Rotation = math.clamp((self.rigX - before) / math.max(dt, 0.001) * 0.012, -7, 7)
	self.rigPop = math.max(0, self.rigPop - dt * 4)
	self.aimScale.Scale = 1 + 0.05 * self.rigPop
	self.rigGlow.Position = UDim2.fromOffset(self.rigX, cy)
	self.rigGlow.ImageColor3 = self.fever and Color3.fromHSV((self.time * 0.8) % 1, 0.7, 1) or C(120, 240, 255)
	-- the look of the next pickaxe is picked ahead, so what peeks out is what falls
	self.lookT = (self.lookT or 0) - dt
	if self.lookT <= 0 then
		self.lookT = 1.5
		self.nextImg, self.nextRelic = app:relicLookImage()
	end
	Style.setImage(self.nextPick, self.nextImg or Stats.pickaxeImage(app.stats.pickTier), C(200, 160, 100))
	self.nextPick.Position = UDim2.fromOffset(self.rigX, B.DropY + 26 + (ready and 0 or -14))
	self.nextPick.Rotation = math.sin(self.time * 3) * 14
	self.nextPick.ImageTransparency = ready and 0 or 1
	self.aimLine.Position = UDim2.fromOffset(ax - 1, B.DropY + 14)

	-- overlays
	if self.flashFrame.BackgroundTransparency < 1 then
		self.flashFrame.BackgroundTransparency = math.min(1, self.flashFrame.BackgroundTransparency + dt * 3)
	end
	if app:active("golden") then
		self.rushOverlay.BackgroundTransparency = 0.82 + 0.08 * math.sin(self.time * 8)
		if self.rng:NextNumber() < 0.3 then
			self:particle(self.rng:NextNumber() * W, -6, 0, 120 + self.rng:NextNumber() * 80, GOLD, 4, 2, 40)
		end
	elseif app:active("rush") or app:active("mega") or app:active("lucky") then
		self.rushOverlay.BackgroundTransparency = 0.9 + 0.05 * math.sin(self.time * 6)
	else
		self.rushOverlay.BackgroundTransparency = 1
	end

	-- screen shake (whole pixels)
	if self.app.settings and self.app.settings.shake == false then
		self.shake = 0
	end
	if self.shake > 0.05 then
		self.shake *= math.exp(-dt * 12)
		local s = math.floor(self.shake + 0.5)
		self.world.Position = UDim2.fromOffset(self.rng:NextInteger(-s, s), self.rng:NextInteger(-s, s))
	else
		self.shake = 0
		self.world.Position = UDim2.fromOffset(0, 0)
	end
end

return Board
