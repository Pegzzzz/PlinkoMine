-- The plinko mine board: pickaxes fall through ore pegs, break them,
-- and the ore chunks tumble into minecarts that multiply their value.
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
local CR = B.ChunkRadius
local OR = B.OreRadius
local BR = B.BossRadius
local LANE = W / B.Carts
local MAX_PARTICLES = 320
local DRILL_COLOR = C(90, 222, 255)
local TNT_COLOR = C(255, 80, 60)

local function img(name)
	local id = Config.Images[name]
	return (id and id ~= "") and id or nil
end

local function chunkKey(i, k)
	return i * 100000 + k
end

local Board = {}
Board.__index = Board

function Board.new(container, app)
	local self = setmetatable({}, Board)
	self.app = app
	self.container = container
	self.rng = Random.new()
	self.picks = {}
	self.chunks = {}
	self.pickPool = {}
	self.chunkPool = {}
	self.particles = {}
	self.particlePool = {}
	self.texts = {}
	self.textPool = {}
	self.depth = 0
	self.seed = 1
	self.chestMult = 1
	self.dropTimer = 0
	self.aimX = W / 2
	self.holding = false
	self.shake = 0
	self.tntCharges = 0
	self.trailT = 0
	self.ambientT = 0
	self.time = 0
	self.comboValue = 1
	self.comboShow = 0
	self.bossDone = 0

	container.ClipsDescendants = true
	local world = make("Frame", { Name = "World", Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(40, 24, 80), Parent = container })
	self.world = world
	self.skyGradient = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(C(70, 40, 130), C(16, 40, 70)),
		Parent = world,
	})
	if img("bg_cave") then
		self.bgImage = make("ImageLabel", {
			Size = UDim2.fromOffset(W, H),
			BackgroundTransparency = 1,
			Image = img("bg_cave"),
			ScaleType = Enum.ScaleType.Crop,
			Parent = world,
		})
	end
	self.tint = make("Frame", { Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.8, Parent = world })
	self.flashFrame = make("Frame", { Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 9, Parent = world })
	self.rushOverlay = make("Frame", { Size = UDim2.fromOffset(W, H), BackgroundColor3 = Style.Colors.gold, BackgroundTransparency = 1, ZIndex = 8, Parent = world })

	local function layer(name, z)
		return make("Frame", { Name = name, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ZIndex = z, Parent = world })
	end
	self.cartLayer = layer("Carts", 2)
	self.pegLayer = layer("Pegs", 3)
	self.chunkLayer = layer("Chunks", 4)
	self.pickLayer = layer("Picks", 5)
	self.fxLayer = layer("Fx", 6)
	self.textLayer = layer("Text", 7)

	self.comboLabel = Style.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(W - 8, 6),
		Size = UDim2.fromOffset(180, 26),
		Text = "",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 9,
		Parent = world,
	})
	self.comboScale = make("UIScale", { Parent = self.comboLabel })

	self:buildCarts()
	self:buildPegs()
	self:buildBoss()
	self:buildAim()
	self:bindInput()
	return self
end

---------------------------------------------------------------- carts
local function cartStyle(mult)
	if mult >= 8 then
		return "cart_ruby", C(240, 60, 90)
	elseif mult >= 3 then
		return "cart_gold", C(255, 200, 50)
	elseif mult >= 1.5 then
		return "cart_iron", C(170, 180, 200)
	end
	return "cart_wood", C(190, 120, 60)
end

function Board:buildCarts()
	self.carts = {}
	-- rails
	make("Frame", { Position = UDim2.fromOffset(0, H - 6), Size = UDim2.fromOffset(W, 4), BackgroundColor3 = C(120, 110, 130), Parent = self.cartLayer })
	make("Frame", { Position = UDim2.fromOffset(0, H - 2), Size = UDim2.fromOffset(W, 2), BackgroundColor3 = C(50, 40, 60), Parent = self.cartLayer })
	for k = 1, B.Carts - 1 do
		local post = make("Frame", {
			Position = UDim2.fromOffset(LANE * k - 2, B.DividerTop),
			Size = UDim2.fromOffset(4, H - B.DividerTop),
			BackgroundColor3 = C(150, 100, 60),
			Parent = self.cartLayer,
		})
		Style.stroke(post, 1.5)
		make("Frame", { Size = UDim2.fromOffset(2, H - B.DividerTop), BackgroundColor3 = C(200, 150, 100), Parent = post })
	end
	for k = 1, B.Carts do
		local cx = LANE * (k - 0.5)
		local holder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(cx, H - 2),
			Size = UDim2.fromOffset(LANE - 6, 40),
			BackgroundTransparency = 1,
			Parent = self.cartLayer,
		})
		local scale = make("UIScale", { Parent = holder })
		local name, col = cartStyle(Config.CartMults[k])
		local visual
		if img(name) then
			visual = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = img(name), Parent = holder })
		else
			visual = make("Frame", { Position = UDim2.fromScale(0, 0.15), Size = UDim2.fromScale(1, 0.7), BackgroundColor3 = col, Parent = holder })
			make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = visual })
			Style.stroke(visual, 2)
		end
		local lbl = Style.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, -2),
			Size = UDim2.fromOffset(LANE, 20),
			Text = "x" .. Config.CartMults[k],
			TextSize = 17,
			TextColor3 = col,
			Parent = holder,
		})
		self.carts[k] = { holder = holder, scale = scale, label = lbl, color = col }
	end
end

function Board:refreshCarts()
	local scale = self.app.stats.cartScale or 1
	for k, cart in self.carts do
		local m = Config.CartMults[k] * scale
		cart.label.Text = "x" .. (m >= 10 and Format.num(m) or string.format("%.3g", m))
	end
end

function Board:bumpCart(k, amount)
	local cart = self.carts[k]
	if cart then
		cart.scale.Scale = math.max(cart.scale.Scale, 1 + (amount or 0.12))
	end
end

---------------------------------------------------------------- pegs (ores)
function Board:oreVisual(parent, size)
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local scale = make("UIScale", { Parent = holder })
	local image = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })
	-- fallback look when sprites aren't uploaded: a glossy coloured gem
	local disc = make("Frame", { Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.8), Parent = holder })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = disc })
	local discStroke = Style.stroke(disc, 2.5)
	local shine = make("Frame", { Position = UDim2.fromScale(0.2, 0.15), Size = UDim2.fromScale(0.3, 0.25), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.35, Parent = disc })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = shine })
	local hpBack = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = C(20, 10, 20),
		Visible = false,
		ZIndex = 2,
		Parent = holder,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = hpBack })
	local hpFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(90, 255, 120), ZIndex = 3, Parent = hpBack })
	make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = hpFill })
	return { holder = holder, scale = scale, image = image, disc = disc, discStroke = discStroke, hpBack = hpBack, hpFill = hpFill }
end

function Board:paintOre(v, ore, depth)
	local name = "ore_" .. ore.id
	if img(name) then
		v.image.Visible = true
		v.image.Image = img(name)
		v.disc.Visible = false
	else
		v.image.Visible = false
		v.disc.Visible = true
		local col = Mine.oreColor(ore, depth)
		v.disc.BackgroundColor3 = col
		v.discStroke.Color = darken(col, 0.6)
	end
end

function Board:buildPegs()
	self.pegs = {}
	self.pegRows = {}
	for i, p in Mine.pegs do
		local v = self:oreVisual(self.pegLayer, OR * 2 + 8)
		v.holder.Position = UDim2.fromOffset(p.x, p.y)
		local peg = { i = i, x = p.x, y = p.y, row = p.row, underBoss = p.underBoss, v = v, alive = true, k = 0, hp = 1, maxHp = 1, pop = 0, grow = 1 }
		self.pegs[i] = peg
		self.pegRows[p.row] = self.pegRows[p.row] or {}
		table.insert(self.pegRows[p.row], peg)
	end
end

function Board:rollPeg(peg)
	peg.ore = Mine.pegOre(self.seed, peg.i, peg.k, self.depth, self.chestMult)
	peg.d = self.depth
	peg.maxHp = Mine.hp(peg.ore, self.depth)
	peg.hp = peg.maxHp
	self:paintOre(peg.v, peg.ore, self.depth)
	peg.v.hpBack.Visible = false
end

function Board:bossActive()
	return Mine.bossActive(self.depth, self.bossDone)
end

function Board:pegActive(peg)
	return peg.alive and not (peg.underBoss and self:bossActive())
end

function Board:resetBoard(depth, seed)
	self.depth = depth
	self.seed = seed
	for _, peg in self.pegs do
		peg.k = 0
		peg.alive = true
		peg.grow = 1
		self:rollPeg(peg)
	end
	for _, c in self.chunks do
		c.dead = true
	end
	self:refreshBoss()
	self:refreshZone()
end

---------------------------------------------------------------- boss
function Board:buildBoss()
	local v = self:oreVisual(self.pegLayer, BR * 2 + 16)
	v.holder.Position = UDim2.fromOffset(Mine.bossPos.x, Mine.bossPos.y)
	v.hpBack.Size = UDim2.new(1.3, 0, 0, 8)
	v.hpFill.BackgroundColor3 = C(255, 60, 120)
	self:paintOre(v, Mine.Boss, 0)
	self.boss = { v = v, hp = 1, maxHp = 1, depth = -1 }
	v.holder.Visible = false
end

function Board:refreshBoss()
	local active = self:bossActive()
	local boss = self.boss
	boss.v.holder.Visible = active
	if active and boss.depth ~= self.depth then
		boss.depth = self.depth
		boss.maxHp = Mine.hp(Mine.Boss, self.depth)
		boss.hp = boss.maxHp
		boss.v.hpBack.Visible = true
		boss.v.hpFill.Size = UDim2.fromScale(1, 1)
		self.app:onBossAhead(self.depth)
	end
	for _, peg in self.pegs do
		peg.v.holder.Visible = self:pegActive(peg)
	end
end

function Board:setDepthState(depth, bossDone)
	local changed = depth ~= self.depth
	self.depth = depth
	self.bossDone = math.max(self.bossDone, bossDone or 0)
	if changed then
		self:refreshZone()
	end
	self:refreshBoss()
	return changed
end

function Board:refreshZone()
	local layer = Mine.layerAt(self.depth)
	self.skyGradient.Color = ColorSequence.new(layer.sky, darken(layer.sky, 0.6))
	if self.bgImage then
		self.bgImage.ImageColor3 = lighten(layer.sky, 0.55)
	end
	if layer ~= self.layer then
		local first = self.layer == nil
		self.layer = layer
		if not first then
			self.app:onZone(layer)
		end
	end
end

---------------------------------------------------------------- aim + input
function Board:buildAim()
	self.aim = make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1,
		ImageTransparency = 0.25,
		ZIndex = 8,
		Parent = self.world,
	})
	self.aimArrow = Style.label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), Text = "v", TextSize = 26, ZIndex = 8, Parent = self.world })
	self.aimLine = make("Frame", { Size = UDim2.fromOffset(2, B.PegTop - 30), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.8, ZIndex = 1, Parent = self.world })
end

function Board:screenToX(px)
	local abs = self.container.AbsolutePosition.X
	local size = self.container.AbsoluteSize.X
	if size <= 0 then
		return self.aimX
	end
	return math.clamp((px - abs) / size * W, PR + 2, W - PR - 2)
end

function Board:bindInput()
	self.container.Active = true
	self.container.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			self.holding = true
			self.aimX = self:screenToX(input.Position.X)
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

function Board:pickImageName()
	local lvl = self.app.state.upgrades.pickaxe or 0
	return "pick_" .. string.lower(Stats.pickaxeName(lvl))
end

function Board:tryDrop(x)
	if self.dropTimer > 0 or #self.picks >= self:maxPicks() then
		return false
	end
	self.dropTimer = self:dropInterval()
	local kind = "normal"
	if self.tntCharges > 0 then
		self.tntCharges -= 1
		kind = "tnt"
	end
	self:spawnPick(x, kind)
	self.app:sound("drop", 0.1)
	return true
end

function Board:getPickFrame()
	local f = table.remove(self.pickPool)
	if not f then
		f = make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(30, 30),
			BackgroundTransparency = 1,
			Parent = self.pickLayer,
		})
		local glow = make("Frame", {
			Name = "Glow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(26, 26),
			BackgroundTransparency = 1,
			ZIndex = 0,
			Parent = f,
		})
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = glow })
		Style.label({ Name = "Fallback", Size = UDim2.fromScale(1, 1), Text = "⛏", TextSize = 24, TextStrokeTransparency = 1, Parent = f })
	end
	f.Visible = true
	return f
end

function Board:spawnPick(x, kind, y)
	local st = self.app.stats
	local b = {
		x = math.clamp(x, PR + 1, W - PR - 1),
		y = y or B.DropY,
		vx = (self.rng:NextNumber() - 0.5) * 40,
		vy = 0,
		rot = self.rng:NextNumber() * 360,
		energy = st.durability,
		kind = kind or "normal",
		hitCd = {},
		life = 0,
		keys = {},
		skin = Stats.skinById[self.app.state.skin or "classic"] or Config.Skins[1],
	}
	if b.kind == "drill" then
		b.energy = 999
		b.vx = 0
	end
	local f = self:getPickFrame()
	local name = self:pickImageName()
	local hasImg = img(name) ~= nil
	f.Image = hasImg and img(name) or ""
	f.Fallback.Visible = not hasImg
	f.ImageColor3 = C(255, 255, 255)
	local glow = f.Glow
	if b.kind == "tnt" then
		glow.BackgroundColor3 = TNT_COLOR
		glow.BackgroundTransparency = 0.45
	elseif b.kind == "drill" then
		glow.BackgroundColor3 = DRILL_COLOR
		glow.BackgroundTransparency = 0.45
	else
		glow.BackgroundTransparency = 1
	end
	b.frame = f
	table.insert(self.picks, b)
	return b
end

function Board:shatterPick(b)
	if b.dead then
		return
	end
	b.dead = true
	for _ = 1, 8 do
		self:particle(b.x, b.y, (self.rng:NextNumber() - 0.5) * 220, -self.rng:NextNumber() * 200, self.rng:NextNumber() < 0.5 and C(150, 100, 60) or C(200, 200, 215), 4, 0.6)
	end
	self.app:sound("hit", 0.2)
end

function Board:damageFor(b)
	local d = self.app.stats.damage
	if self.app:active("power") then
		d *= 2
	end
	if b.kind == "drill" then
		d *= 4 * (1 + 0.1 * ((self.app.state.skillLevels or {}).drill or 0))
	end
	return d
end

---------------------------------------------------------------- chunks
function Board:spawnChunk(x, y, ore, key, vx, vy)
	local f = table.remove(self.chunkPool)
	if not f then
		f = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(CR * 2 + 6, CR * 2 + 6), BackgroundTransparency = 1, Parent = self.chunkLayer })
		local dot = make("Frame", { Name = "Dot", Size = UDim2.fromScale(1, 1), Parent = f })
		make("UICorner", { CornerRadius = UDim.new(0.3, 0), Parent = dot })
		Style.stroke(dot, 1.5)
	end
	f.Visible = true
	local name = "ore_" .. ore.id
	if img(name) then
		f.Image = img(name)
		f.Dot.Visible = false
	else
		f.Image = ""
		f.Dot.Visible = true
		f.Dot.BackgroundColor3 = Mine.oreColor(ore, self.depth)
	end
	local c = { x = x, y = y, vx = vx or 0, vy = vy or -120, ore = ore, key = key, frame = f, life = 0, rot = 0 }
	table.insert(self.chunks, c)
	return c
end

---------------------------------------------------------------- physics
local function collideCircle(o, cx, cy, rr, rest)
	local dx, dy = o.x - cx, o.y - cy
	local d2 = dx * dx + dy * dy
	if d2 >= rr * rr then
		return false
	end
	local d = math.sqrt(d2)
	local nx, ny
	if d < 0.001 then
		nx, ny = 0, -1
	else
		nx, ny = dx / d, dy / d
	end
	o.x = cx + nx * rr
	o.y = cy + ny * rr
	local vn = o.vx * nx + o.vy * ny
	if vn < 0 and rest then
		o.vx -= (1 + rest) * vn * nx
		o.vy -= (1 + rest) * vn * ny
	end
	return true, nx, ny
end

local function collideWalls(o, r)
	if o.x < r then
		o.x = r
		o.vx = math.abs(o.vx) * 0.6
	elseif o.x > W - r then
		o.x = W - r
		o.vx = -math.abs(o.vx) * 0.6
	end
	if o.y > B.DividerTop then
		-- cart dividers
		local k = math.floor(o.x / LANE + 0.5)
		if k >= 1 and k < B.Carts then
			local wx = LANE * k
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

function Board:nearbyPegs(y)
	local ri = math.floor((y - B.PegTop) / B.PegSpacingY + 0.5)
	return ri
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
		b.vy = 360
	else
		b.vy = math.min(b.vy + B.Gravity * h, 900)
	end
	b.x += b.vx * h
	b.y += b.vy * h
	collideWalls(b, PR)

	if b.y > B.PegTop - B.PegSpacingY and b.y < B.CartTop then
		local ri = self:nearbyPegs(b.y)
		for row = ri - 1, ri + 1 do
			local list = self.pegRows[row]
			if list then
				for _, peg in list do
					if self:pegActive(peg) then
						self:pickVsPeg(b, peg)
						if b.dead then
							return
						end
					end
				end
			end
		end
		if self:bossActive() then
			self:pickVsBoss(b)
		end
	end

	if b.y > B.CartTop + 8 then
		self:landPick(b)
	elseif b.life > 15 then
		self:shatterPick(b)
	end
end

function Board:pickVsPeg(b, peg)
	local hit = false
	local rr = OR + PR
	local dx, dy = b.x - peg.x, b.y - peg.y
	if dx * dx + dy * dy >= rr * rr then
		return
	end
	if b.kind == "drill" then
		-- drills grind through without bouncing
		if not b.hitCd[peg] then
			b.hitCd[peg] = 0.05
			self:hitPeg(b, peg)
		end
		if peg.alive then
			b.y = math.min(b.y, peg.y - rr * 0.6)
		end
		return
	end
	local ok, _, ny = collideCircle(b, peg.x, peg.y, rr, nil)
	if not ok then
		return
	end
	if not b.hitCd[peg] then
		b.hitCd[peg] = 0.12
		hit = true
	end
	local broke = false
	if hit then
		broke = self:hitPeg(b, peg)
	end
	if broke or b.dead then
		b.vx *= 0.85
		b.vy *= 0.8
		return
	end
	-- bounce
	local nx = (b.x - peg.x) / rr
	ny = (b.y - peg.y) / rr
	local vn = b.vx * nx + b.vy * ny
	if vn < 0 then
		b.vx -= 1.45 * vn * nx
		b.vy -= 1.45 * vn * ny
	end
	b.vx += (self.rng:NextNumber() - 0.5) * 70
	b.spin = (b.vx > 0 and 1 or -1) * (300 + self.rng:NextNumber() * 300)
end

function Board:pickVsBoss(b)
	local p = Mine.bossPos
	local rr = BR + PR
	local dx, dy = b.x - p.x, b.y - p.y
	if dx * dx + dy * dy >= rr * rr then
		return
	end
	collideCircle(b, p.x, p.y, rr, b.kind ~= "drill" and 0.5 or nil)
	if b.kind == "drill" then
		b.y = math.min(b.y, p.y - rr * 0.6)
	end
	if not b.hitCd.boss then
		b.hitCd.boss = b.kind == "drill" and 0.05 or 0.12
		self:hitBoss(b)
		b.vx += (self.rng:NextNumber() - 0.5) * 120
	end
end

function Board:critRoll(dmg, x, y)
	if self.rng:NextNumber() < self.app.stats.critChance then
		self:floatText(x, y - 18, "CRIT!", C(255, 70, 70), 18)
		self.shake = math.max(self.shake, 2.5)
		return dmg * 3
	end
	return dmg
end

function Board:hitPeg(b, peg)
	if b.kind == "tnt" then
		self:explode(b, peg.x, peg.y, 80, self:damageFor(b) * 3)
		return true
	end
	local dmg = self:critRoll(self:damageFor(b), peg.x, peg.y)
	local broke = self:damagePeg(peg, dmg, b)
	if b.kind ~= "drill" then
		b.energy -= 1
	end
	if self.rng:NextNumber() < self.app.stats.blastChance then
		self:explode(nil, peg.x, peg.y, 60, dmg)
	end
	if b.energy <= 0 then
		self:shatterPick(b)
	end
	return broke
end

function Board:hitBoss(b)
	local boss = self.boss
	local p = Mine.bossPos
	local dmg = self:critRoll(self:damageFor(b) * (b.kind == "tnt" and 3 or 1), p.x, p.y - BR)
	boss.hp -= dmg
	boss.v.scale.Scale = 0.92
	boss.v.hpFill.Size = UDim2.fromScale(math.clamp(boss.hp / boss.maxHp, 0, 1), 1)
	self:burst(b.x, b.y, Mine.Boss.speck, 4)
	if b.kind == "tnt" then
		self:explode(b, b.x, b.y, 60, 0)
	elseif b.kind ~= "drill" then
		b.energy -= 1
		if b.energy <= 0 then
			self:shatterPick(b)
		end
	end
	if boss.hp <= 0 then
		self:breakBoss()
	end
end

function Board:breakBoss()
	self.bossDone = self.depth
	self.app:queueBreak(0, self.depth)
	local p = Mine.bossPos
	self.shake = math.max(self.shake, 12)
	self:burst(p.x, p.y, Mine.Boss.speck, 40)
	self:burst(p.x, p.y, Style.Colors.gold, 30)
	-- shower of cosmetic chunks
	for _ = 1, 14 do
		self:spawnChunk(p.x, p.y, Mine.Boss, nil, (self.rng:NextNumber() - 0.5) * 300, -150 - self.rng:NextNumber() * 200)
	end
	self:refreshBoss()
end

-- damage a peg; returns true if it broke
function Board:damagePeg(peg, dmg, b)
	if not self:pegActive(peg) then
		return false
	end
	peg.hp -= dmg
	peg.v.scale.Scale = 0.85
	local col = Mine.oreColor(peg.ore, peg.d)
	for _ = 1, 3 do
		self:particle(peg.x, peg.y, (self.rng:NextNumber() - 0.5) * 160, -60 - self.rng:NextNumber() * 100, lighten(col, 0.2), 3, 0.35)
	end
	if peg.hp <= 0 then
		self:breakPeg(peg, b)
		return true
	end
	peg.v.hpBack.Visible = true
	peg.v.hpFill.Size = UDim2.fromScale(math.clamp(peg.hp / peg.maxHp, 0, 1), 1)
	self.app:sound("hit", 0.15)
	return false
end

function Board:breakPeg(peg, b)
	peg.alive = false
	peg.respawnAt = self.time + self.app.stats.regrowTime
	peg.grow = 0
	peg.v.holder.Visible = false
	local key = chunkKey(peg.i, peg.k)
	self.app:queueBreak(peg.i, peg.k)
	local vx = (b and b.vx or 0) * 0.3 + (self.rng:NextNumber() - 0.5) * 80
	self:spawnChunk(peg.x, peg.y, peg.ore, key, vx, -90 - self.rng:NextNumber() * 60)
	if b then
		table.insert(b.keys, key)
	end
	local col = Mine.oreColor(peg.ore, peg.d)
	for _ = 1, 10 do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 60 + self.rng:NextNumber() * 180
		self:particle(peg.x, peg.y, math.cos(a) * s, math.sin(a) * s - 60, self.rng:NextNumber() < 0.5 and col or C(140, 130, 150), self.rng:NextInteger(3, 6), 0.6)
	end
	self:particle(peg.x - OR, peg.y - OR, 0, 0, C(255, 255, 255), OR * 2, 0.08, 0)
	if peg.ore.chest then
		self.shake = math.max(self.shake, 4)
		self:burst(peg.x, peg.y, Style.Colors.gold, 16)
		self.app:sound("chest", 0)
	else
		self.shake = math.max(self.shake, 1.2)
		self.app:sound("break_", 0.15)
	end
end

function Board:explode(b, x, y, radius, dmg)
	if b then
		b.dead = true
	end
	if dmg > 0 then
		for _, peg in self.pegs do
			if self:pegActive(peg) then
				local dx, dy = peg.x - x, peg.y - y
				if dx * dx + dy * dy <= radius * radius then
					self:damagePeg(peg, dmg, b)
				end
			end
		end
		if self:bossActive() then
			local p = Mine.bossPos
			if (p.x - x) ^ 2 + (p.y - y) ^ 2 <= (radius + BR) ^ 2 then
				self.boss.hp -= dmg
				self.boss.v.hpFill.Size = UDim2.fromScale(math.clamp(self.boss.hp / self.boss.maxHp, 0, 1), 1)
				if self.boss.hp <= 0 then
					self:breakBoss()
				end
			end
		end
	end
	self.shake = math.max(self.shake, b and 7 or 3)
	for _ = 1, b and 26 or 12 do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 80 + self.rng:NextNumber() * 220
		self:particle(x, y, math.cos(a) * s, math.sin(a) * s - 60, self.rng:NextNumber() < 0.5 and C(255, 210, 60) or C(255, 90, 40), self.rng:NextInteger(4, 8), 0.6)
	end
	local flash = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(radius * 2, radius * 2),
		BackgroundColor3 = C(255, 240, 180),
		BackgroundTransparency = 0.3,
		Parent = self.fxLayer,
	})
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = flash })
	task.delay(0.07, function()
		flash.BackgroundTransparency = 0.65
		task.delay(0.07, function()
			flash:Destroy()
		end)
	end)
	self.app:sound("break_", 0.05)
end

function Board:landPick(b)
	b.dead = true
	b.landed = true
	local cart = Mine.cartAt(b.x)
	self:bumpCart(cart, 0.3)
	local cx = LANE * (cart - 0.5)
	self:burst(cx, B.CartTop, Style.Colors.gold, 14)
	if #b.keys > 0 then
		self.app:queueLand(cart, b.keys)
	end
	self:floatText(cx, B.CartTop - 40, "LANDED!", Style.Colors.gold, 18)
end

function Board:stepChunk(c, h)
	if c.dead then
		return
	end
	c.life += h
	c.vy = math.min(c.vy + B.Gravity * h, 900)
	c.x += c.vx * h
	c.y += c.vy * h
	c.rot += c.vx * h * 3
	collideWalls(c, CR)
	if c.y < B.CartTop and c.y > B.PegTop - B.PegSpacingY then
		local ri = self:nearbyPegs(c.y)
		for row = ri - 1, ri + 1 do
			local list = self.pegRows[row]
			if list then
				for _, peg in list do
					if self:pegActive(peg) then
						if collideCircle(c, peg.x, peg.y, OR + CR, 0.45) then
							c.vx += (self.rng:NextNumber() - 0.5) * 60
						end
					end
				end
			end
		end
		if self:bossActive() then
			collideCircle(c, Mine.bossPos.x, Mine.bossPos.y, BR + CR, 0.45)
		end
	end
	if c.y > B.CartTop + 6 then
		c.dead = true
		local cart = Mine.cartAt(c.x)
		self:bumpCart(cart, 0.12)
		if c.key then
			self.app:queueCollect(c.key, cart)
		end
		local col = Mine.oreColor(c.ore, self.depth)
		for _ = 1, 4 do
			self:particle(c.x, B.CartTop, (self.rng:NextNumber() - 0.5) * 100, -80 - self.rng:NextNumber() * 80, col, 3, 0.4)
		end
	elseif c.life > 12 then
		c.dead = true
	end
end

---------------------------------------------------------------- skills
function Board:useSkill(id)
	local lvl = (self.app.state.skillLevels or {})[id] or 0
	local n = Stats.skillPower(id, lvl)
	if id == "multiball" then
		for k = 1, n do
			local x = 20 + (k - 1) * (320 / math.max(1, n - 1))
			self:spawnPick(x, "normal", B.DropY - (k % 2) * 10)
		end
	elseif id == "tnt" then
		self.tntCharges += n
	elseif id == "drill" then
		for k = 1, n do
			local x = n == 1 and self.aimX or (self.aimX + (k - (n + 1) / 2) * LANE)
			self:spawnPick(x, "drill", B.DropY - k * 6)
		end
	end
end

---------------------------------------------------------------- effects
function Board:particle(x, y, vx, vy, color, size, life, gravity)
	if #self.particles >= MAX_PARTICLES then
		return
	end
	local f = table.remove(self.particlePool)
	if not f then
		f = make("Frame", { Parent = self.fxLayer })
		make("UICorner", { CornerRadius = UDim.new(0.3, 0), Parent = f })
	end
	f.Visible = true
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 0
	f.Size = UDim2.fromOffset(size, size)
	table.insert(self.particles, { x = x, y = y, vx = vx, vy = vy, life = life, max = life, frame = f, size = size, g = gravity or 500 })
end

function Board:burst(x, y, color, n)
	for _ = 1, n do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 60 + self.rng:NextNumber() * 160
		self:particle(x, y, math.cos(a) * s, math.sin(a) * s, color, 4, 0.5)
	end
end

function Board:floatText(x, y, text, color, size)
	local lbl = table.remove(self.textPool)
	if not lbl then
		lbl = Style.label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(220, 26), Parent = self.textLayer })
	end
	lbl.Visible = true
	lbl.Text = text
	lbl.TextColor3 = color or Style.Colors.gold
	lbl.TextSize = size or 16
	lbl.TextTransparency = 0
	lbl.TextStrokeTransparency = 0
	if #self.texts > 40 then
		local old = table.remove(self.texts, 1)
		old.label.Visible = false
		table.insert(self.textPool, old.label)
	end
	table.insert(self.texts, { x = x, y = y, life = 1.1, label = lbl })
end

function Board:flash()
	self.flashFrame.BackgroundTransparency = 0.5
end

function Board:celebrate(color)
	local cols = { color or Style.Colors.gold, Style.Colors.gem, Style.Colors.green, Style.Colors.blue, C(255, 255, 255) }
	for _ = 1, 60 do
		local x = self.rng:NextNumber() * W
		self:particle(x, -8, (self.rng:NextNumber() - 0.5) * 80, 60 + self.rng:NextNumber() * 200, cols[self.rng:NextInteger(1, #cols)], self.rng:NextInteger(4, 7), 1.6, 120)
	end
end

function Board:showRewards(list)
	for _, res in list do
		local kind = res[1]
		if kind == "c" then
			local coins, luck, combo, cart = res[3], res[4], res[5], res[6]
			local x = LANE * ((cart or 4) - 0.5)
			local y = B.CartTop - 24 - self.rng:NextNumber() * 20
			self:floatText(x, y, "+" .. Format.num(coins), Style.Colors.gold, luck > 1 and 22 or 17)
			if luck > 1 then
				self:floatText(x, y - 24, "LUCKY x" .. luck .. "!", Style.Colors.green, 18)
				self:burst(x, B.CartTop, Style.Colors.green, 10)
			end
			if combo and combo > 1.0001 then
				self.comboValue = combo
				self.comboShow = 1.4
				self.comboScale.Scale = 1.25
			end
		elseif kind == "haul" then
			local coins, n, cart = res[2], res[3], res[4]
			local x = LANE * ((cart or 4) - 0.5)
			self:floatText(math.clamp(x, 80, W - 80), B.CartTop - 80, "HAUL x" .. n .. "! +" .. Format.num(coins), C(255, 120, 220), 24)
			self:burst(x, B.CartTop, C(255, 120, 220), 24)
			self.shake = math.max(self.shake, 5)
		elseif kind == "chest" then
			self.app:onPowerup(res[2])
		elseif kind == "boss" then
			local coins, gems = res[2], res[3]
			self:floatText(W / 2, Mine.bossPos.y - 30, "+" .. Format.num(coins), Style.Colors.gold, 26)
			self:floatText(W / 2, Mine.bossPos.y, "+" .. gems .. " GEMS", Style.Colors.gem, 24)
			self.app:onBossDefeated()
		end
	end
end

---------------------------------------------------------------- trails & ambience
function Board:emitTrail(b)
	local x, y = b.x, b.y
	if b.kind == "tnt" then
		self:particle(x - 2, y - 2, (self.rng:NextNumber() - 0.5) * 30, -30, self.rng:NextNumber() < 0.5 and C(255, 210, 60) or C(120, 120, 120), 4, 0.35, -40)
		return
	elseif b.kind == "drill" then
		self:particle(x - 2, y - 10, (self.rng:NextNumber() - 0.5) * 60, -40, DRILL_COLOR, 4, 0.3)
		return
	end
	local skin = b.skin
	local col = skin.trailColor
	local style = skin.trail
	if style == "flame" then
		self:particle(x - 2 + (self.rng:NextNumber() - 0.5) * 6, y - 2, 0, -40, self.rng:NextNumber() < 0.5 and col or C(255, 220, 90), 4, 0.3, -120)
	elseif style == "spark" then
		self:particle(x - 1, y - 1, (self.rng:NextNumber() - 0.5) * 60, (self.rng:NextNumber() - 0.5) * 60, col, 3, 0.35, 0)
	elseif style == "drip" then
		self:particle(x - 2, y + 2, 0, 20, col, 4, 0.5, 400)
	elseif style == "rainbow" then
		self:particle(x - 2, y - 2, 0, 0, Color3.fromHSV((self.time * 1.5) % 1, 0.8, 1), 5, 0.4, 0)
	elseif style == "star" then
		self:particle(x - 1 + (self.rng:NextNumber() - 0.5) * 8, y - 1 + (self.rng:NextNumber() - 0.5) * 8, 0, 0, self.rng:NextNumber() < 0.3 and C(255, 255, 255) or col, 3, 0.6, 0)
	else
		self:particle(x - 2, y - 2, 0, 0, col, 4, 0.18, 0)
	end
end

function Board:updateAmbient(dt)
	local layer = self.layer
	if not layer then
		return
	end
	self.ambientT -= dt
	if self.ambientT > 0 then
		return
	end
	self.ambientT = 0.12
	local kind, col = layer.ambient, layer.amb
	local x = self.rng:NextNumber() * W
	if kind == "snow" then
		self:particle(x, -4, (self.rng:NextNumber() - 0.5) * 20, 40, col, 3, 6, 0)
	elseif kind == "ember" then
		self:particle(x, H, (self.rng:NextNumber() - 0.5) * 20, -60 - self.rng:NextNumber() * 40, col, 3, 5, 0)
	elseif kind == "sparkle" or kind == "star" then
		self:particle(x, self.rng:NextNumber() * H, 0, 0, col, 3, 0.8, 0)
	elseif kind == "spore" then
		self:particle(x, self.rng:NextNumber() * H, (self.rng:NextNumber() - 0.5) * 16, -14, col, 3, 3, 0)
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

	-- dropping
	self.dropTimer -= dt
	if self.dropTimer <= 0 then
		if self.holding then
			self:tryDrop(self.aimX)
		elseif app.auto and app.stats.autoDrop then
			self:tryDrop(self.aimX + (self.rng:NextNumber() - 0.5) * 80)
		end
	end

	-- physics
	local steps = math.max(1, math.ceil(dt / (1 / 240)))
	local h = dt / steps
	for _ = 1, steps do
		for _, b in self.picks do
			self:stepPick(b, h)
		end
		for _, c in self.chunks do
			self:stepChunk(c, h)
		end
	end

	-- regrow ores
	for _, peg in self.pegs do
		if not peg.alive and self.time >= peg.respawnAt then
			peg.alive = true
			peg.k += 1
			peg.grow = 0
			self:rollPeg(peg)
			peg.v.holder.Visible = self:pegActive(peg)
		end
		if peg.alive and peg.grow < 1 then
			peg.grow = math.min(1, peg.grow + dt * 4)
			peg.v.scale.Scale = peg.grow
		elseif peg.alive and peg.v.scale.Scale < 1 then
			peg.v.scale.Scale = math.min(1, peg.v.scale.Scale + dt * 2)
		end
	end
	if self.boss.v.scale.Scale < 1 then
		self.boss.v.scale.Scale = math.min(1, self.boss.v.scale.Scale + dt * 1.5)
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
			if trail then
				self:emitTrail(b)
			end
			if b.skin.rainbow and b.kind == "normal" then
				b.frame.ImageColor3 = Color3.fromHSV((self.time * 0.6 + b.life * 0.3) % 1, 0.45, 1)
			end
		end
	end
	for i = #self.chunks, 1, -1 do
		local c = self.chunks[i]
		if c.dead then
			c.frame.Visible = false
			table.insert(self.chunkPool, c.frame)
			table.remove(self.chunks, i)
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

	self:updateAmbient(dt)

	-- combo
	if self.comboShow > 0 then
		self.comboShow -= dt
		local v = self.comboValue
		local col = v >= 3 and C(255, 70, 70) or v >= 2 and Style.Colors.gem or v >= 1.5 and Style.Colors.gold or Style.Colors.text
		self.comboLabel.Text = string.format("COMBO x%.2f", v)
		self.comboLabel.TextColor3 = col
		self.comboLabel.TextTransparency = math.clamp(1 - self.comboShow / 0.4, 0, 1)
		self.comboLabel.TextStrokeTransparency = self.comboLabel.TextTransparency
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
			p.frame.Position = UDim2.fromOffset(p.x, p.y)
			p.frame.BackgroundTransparency = 1 - math.min(1, p.life / p.max * 1.5)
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
			t.label.Position = UDim2.fromOffset(t.x, t.y)
			local a = t.life < 0.4 and (1 - t.life / 0.4) or 0
			t.label.TextTransparency = a
			t.label.TextStrokeTransparency = a
		end
	end

	-- aim indicator: ghost of the next pickaxe
	local ax = self.aimX
	local ready = self.dropTimer <= 0 and #self.picks < self:maxPicks()
	local name = self:pickImageName()
	self.aim.Image = img(name) or ""
	self.aim.Position = UDim2.fromOffset(ax, 14)
	self.aim.ImageTransparency = ready and 0.15 or 0.65
	self.aimArrow.Visible = img(name) == nil
	self.aimArrow.Position = UDim2.fromOffset(ax, 14)
	self.aimArrow.TextTransparency = ready and 0 or 0.6
	self.aimLine.Position = UDim2.fromOffset(ax - 1, 30)

	-- overlays
	if self.flashFrame.BackgroundTransparency < 1 then
		self.flashFrame.BackgroundTransparency = math.min(1, self.flashFrame.BackgroundTransparency + dt * 3)
	end
	if app:active("rush") or app:active("mega") or app:active("lucky") then
		self.rushOverlay.BackgroundTransparency = 0.9 + 0.05 * math.sin(self.time * 6)
	else
		self.rushOverlay.BackgroundTransparency = 1
	end

	-- screen shake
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
