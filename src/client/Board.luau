-- The 2D plinko + mine board: physics, pixel rendering and effects.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Mine = require(Shared.Mine)
local Format = require(Shared.Format)
local Style = require(script.Parent.Style)

local make = Style.make
local lighten, darken = Style.lighten, Style.darken
local C = Color3.fromRGB

local B = Config.Board
local W, H, COLS, ROWS, BS, TOP = B.W, B.H, B.Cols, B.Rows, B.Block, B.MineTop
local R = B.BallRadius
local PR = B.PegRadius
local REST_PEG = 0.5
local REST_BLOCK = 0.35
local MAX_PARTICLES = 320

-- 5x5 grid (8px pixels) speck patterns for ores
local SPECKS = {
	{ { 1, 1 }, { 3, 1 }, { 2, 3 } },
	{ { 0, 1 }, { 2, 2 }, { 3, 0 }, { 1, 3 } },
	{ { 1, 0 }, { 3, 2 }, { 0, 3 }, { 2, 4 } },
	{ { 2, 1 }, { 1, 2 }, { 3, 3 } },
	{ { 0, 0 }, { 2, 1 }, { 4, 2 }, { 1, 3 } },
}
local PLAIN = { { 1, 1 }, { 3, 3 } }
local CHEST = { { 0, 2 }, { 1, 2 }, { 3, 2 }, { 4, 2 } }
local MAX_SPECKS = 4

local PEG_COLORS = {
	normal = C(176, 166, 208),
	gold = C(255, 206, 60),
	fire = C(255, 110, 44),
	crystal = C(110, 232, 255),
}
local PEG_TYPES = { "gold", "fire", "crystal" }

local BALL_COLORS = {
	normal = C(226, 230, 244),
	golden = C(255, 214, 72),
	fire = C(255, 124, 52),
	tnt = C(232, 64, 60),
	drill = C(90, 222, 255),
}

local Board = {}
Board.__index = Board

function Board.new(container, app)
	local self = setmetatable({}, Board)
	self.app = app
	self.container = container
	self.rng = Random.new()
	self.balls = {}
	self.ballPool = {}
	self.particles = {}
	self.particlePool = {}
	self.texts = {}
	self.textPool = {}
	self.broken = {}
	self.hp = {}
	self.oreCache = {}
	self.dirtyRows = {}
	self.depth = 0
	self.seed = 1
	self.dropTimer = 0
	self.aimX = W / 2
	self.holding = false
	self.shake = 0
	self.tntCharges = 0
	self.trailT = 0
	self.time = 0
	self.specialPegCount = -1

	container.ClipsDescendants = true
	local world = make("Frame", { Name = "World", Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(24, 16, 40), Parent = container })
	self.world = world
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(C(58, 36, 96), C(20, 14, 36)),
		Parent = world,
	})
	-- faint pixel grid dots in the sky
	for i = 1, 40 do
		make("Frame", {
			Position = UDim2.fromOffset(self.rng:NextInteger(0, W // 4) * 4, self.rng:NextInteger(0, (TOP - 20) // 4) * 4),
			Size = UDim2.fromOffset(2, 2),
			BackgroundColor3 = C(255, 255, 255),
			BackgroundTransparency = 0.6 + self.rng:NextNumber() * 0.3,
			Parent = world,
		})
	end
	self.mineBg = make("Frame", {
		Position = UDim2.fromOffset(0, TOP),
		Size = UDim2.fromOffset(W, H - TOP),
		BackgroundColor3 = C(34, 22, 16),
		Parent = world,
	})
	self.rushOverlay = make("Frame", {
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = Style.Colors.gold,
		BackgroundTransparency = 1,
		ZIndex = 8,
		Parent = world,
	})

	local function layer(name, z)
		return make("Frame", { Name = name, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ZIndex = z, Parent = world })
	end
	self.blockLayer = layer("Blocks", 2)
	self.pegLayer = layer("Pegs", 3)
	self.ballLayer = layer("Balls", 4)
	self.fxLayer = layer("Fx", 5)
	self.textLayer = layer("Text", 6)

	self:buildCells()
	self:buildPegs()
	self:buildAim()
	self:bindInput()
	return self
end

---------------------------------------------------------------- mine data
local function key(r, c)
	return r * 100 + c
end

function Board:oreAt(r, c)
	local k = key(r, c)
	local o = self.oreCache[k]
	if o == nil then
		o = Mine.oreAt(self.seed, r, c) or false
		self.oreCache[k] = o
	end
	return o or nil
end

function Board:isSolid(r, c)
	if r < self.depth or c < 1 or c > COLS then
		return false
	end
	if self.broken[key(r, c)] then
		return false
	end
	return self:oreAt(r, c) ~= nil
end

function Board:rowCleared(r)
	for c = 1, COLS do
		if self:isSolid(r, c) then
			return false
		end
	end
	return true
end

function Board:setMine(depth, brokenList, seed)
	if seed and seed ~= self.seed then
		self.seed = seed
		self.oreCache = {}
		self.specialPegCount = -1
	end
	self.depth = depth
	self.broken = {}
	self.hp = {}
	for _, k in brokenList or {} do
		self.broken[k] = true
	end
	self:advance(true)
	self:redrawAll()
	self:layoutPegs()
end

---------------------------------------------------------------- cells
function Board:buildCells()
	self.cells = {}
	for i = 0, ROWS - 1 do
		self.cells[i] = {}
		for c = 1, COLS do
			local root = make("Frame", {
				Position = UDim2.fromOffset((c - 1) * BS, TOP + i * BS),
				Size = UDim2.fromOffset(BS, BS),
				Parent = self.blockLayer,
			})
			local cell = { root = root, specks = {}, speckHl = {}, cracks = {} }
			cell.hlT = make("Frame", { Size = UDim2.fromOffset(BS, 4), Parent = root })
			cell.hlL = make("Frame", { Size = UDim2.fromOffset(4, BS), Parent = root })
			cell.shB = make("Frame", { Position = UDim2.fromOffset(0, BS - 4), Size = UDim2.fromOffset(BS, 4), Parent = root })
			cell.shR = make("Frame", { Position = UDim2.fromOffset(BS - 4, 0), Size = UDim2.fromOffset(4, BS), Parent = root })
			for j = 1, MAX_SPECKS do
				local s = make("Frame", { Size = UDim2.fromOffset(8, 8), Parent = root })
				cell.specks[j] = s
				cell.speckHl[j] = make("Frame", { Size = UDim2.fromOffset(4, 4), Parent = s })
			end
			local crackColor = C(12, 8, 10)
			cell.cracks[1] = make("Frame", { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(4, 12), BackgroundColor3 = crackColor, Parent = root })
			cell.cracks[2] = make("Frame", { Position = UDim2.fromOffset(16, 20), Size = UDim2.fromOffset(12, 4), BackgroundColor3 = crackColor, Parent = root })
			cell.cracks[3] = make("Frame", { Position = UDim2.fromOffset(24, 24), Size = UDim2.fromOffset(4, 10), BackgroundColor3 = crackColor, Parent = root })
			self.cells[i][c] = cell
		end
	end
end

function Board:drawCell(i, c)
	local cell = self.cells[i][c]
	local r = self.depth + i
	if not self:isSolid(r, c) then
		cell.root.Visible = false
		return
	end
	local ore = self:oreAt(r, c)
	cell.root.Visible = true
	local base = Mine.blockColor(ore, r)
	-- subtle per-block shade variation for a hand-made pixel feel
	local v = (Mine.hash(self.seed + 31, r, c) - 0.5) * 0.12
	base = v > 0 and lighten(base, v) or darken(base, -v)
	cell.root.BackgroundColor3 = base
	local hl, sh = lighten(base, 0.22), darken(base, 0.35)
	cell.hlT.BackgroundColor3 = hl
	cell.hlL.BackgroundColor3 = hl
	cell.shB.BackgroundColor3 = sh
	cell.shR.BackgroundColor3 = sh

	local pattern, speckColor
	if ore.chest then
		pattern, speckColor = CHEST, ore.speck
	elseif ore.plain then
		pattern, speckColor = PLAIN, darken(base, 0.18)
	else
		pattern = SPECKS[(Mine.hashInt(self.seed, r, c) % #SPECKS) + 1]
		speckColor = ore.speck
	end
	for j = 1, MAX_SPECKS do
		local s = cell.specks[j]
		local p = pattern[j]
		if p then
			s.Visible = true
			s.Position = UDim2.fromOffset(p[1] * 8, p[2] * 8)
			s.BackgroundColor3 = speckColor
			cell.speckHl[j].BackgroundColor3 = ore.plain and speckColor or lighten(speckColor, 0.5)
		else
			s.Visible = false
		end
	end

	local k = key(r, c)
	local stage = 0
	local cur = self.hp[k]
	if cur then
		local frac = cur / Mine.hp(ore, r)
		stage = frac < 0.34 and 3 or frac < 0.67 and 2 or 1
	end
	for j = 1, 3 do
		cell.cracks[j].Visible = j <= stage
	end
end

function Board:redrawAll()
	for i = 0, ROWS - 1 do
		for c = 1, COLS do
			self:drawCell(i, c)
		end
	end
	local layer = Mine.layerAt(self.depth)
	self.mineBg.BackgroundColor3 = layer.dark
end

function Board:markDirty(r)
	self.dirtyRows[r - self.depth] = true
end

---------------------------------------------------------------- pegs
function Board:buildPegs()
	self.pegs = {}
	self.pegRows = {}
	for row = 0, B.PegRows - 1 do
		local y = B.PegTop + row * B.PegSpacingY
		local list = {}
		local xs = {}
		if row % 2 == 0 then
			for k = 0, 8 do
				table.insert(xs, 20 + 40 * k)
			end
		else
			for k = 1, 8 do
				table.insert(xs, 40 * k)
			end
		end
		for _, x in xs do
			local glow = make("Frame", {
				Position = UDim2.fromOffset(x - 8, y - 8),
				Size = UDim2.fromOffset(16, 16),
				BackgroundTransparency = 1,
				Parent = self.pegLayer,
			})
			local f = make("Frame", {
				Position = UDim2.fromOffset(x - 4, y - 4),
				Size = UDim2.fromOffset(8, 8),
				BackgroundColor3 = PEG_COLORS.normal,
				Parent = self.pegLayer,
			})
			make("Frame", { Size = UDim2.fromOffset(4, 4), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.4, Parent = f })
			local peg = { x = x, y = y, kind = "normal", frame = f, glow = glow, flash = 0 }
			table.insert(list, peg)
			table.insert(self.pegs, peg)
		end
		self.pegRows[row] = list
	end
end

function Board:layoutPegs()
	local n = self.app.stats and self.app.stats.specialPegs or 0
	if n == self.specialPegCount then
		return
	end
	self.specialPegCount = n
	local order = {}
	for idx, p in self.pegs do
		p.kind = "normal"
		table.insert(order, { p = p, h = Mine.hash(self.seed, 5000 + idx, 3) })
	end
	table.sort(order, function(a, b)
		return a.h < b.h
	end)
	for i = 1, math.min(n, #order) do
		order[i].p.kind = PEG_TYPES[(i - 1) % #PEG_TYPES + 1]
	end
	for _, p in self.pegs do
		local col = PEG_COLORS[p.kind]
		p.frame.BackgroundColor3 = col
		p.glow.BackgroundColor3 = col
		p.glow.BackgroundTransparency = p.kind == "normal" and 1 or 0.65
	end
end

---------------------------------------------------------------- aim + input
function Board:buildAim()
	self.aim = make("Frame", { Size = UDim2.fromOffset(16, 12), BackgroundTransparency = 1, ZIndex = 7, Parent = self.world })
	local col = C(255, 255, 255)
	make("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(16, 4), BackgroundColor3 = col, Parent = self.aim })
	make("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(8, 4), BackgroundColor3 = col, Parent = self.aim })
	make("Frame", { Position = UDim2.fromOffset(6, 8), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = col, Parent = self.aim })
	-- drop line guide
	self.aimLine = make("Frame", { Size = UDim2.fromOffset(2, TOP - 30), BackgroundColor3 = col, BackgroundTransparency = 0.88, ZIndex = 1, Parent = self.world })
end

function Board:screenToX(px)
	local abs = self.container.AbsolutePosition.X
	local size = self.container.AbsoluteSize.X
	if size <= 0 then
		return self.aimX
	end
	return math.clamp((px - abs) / size * W, R + 2, W - R - 2)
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

---------------------------------------------------------------- balls
function Board:maxBalls()
	local st = self.app.stats
	return st.maxBalls + (self.app:active("frenzy") and 3 or 0)
end

function Board:dropInterval()
	return self.app.stats.dropInterval * (self.app:active("frenzy") and 0.4 or 1)
end

function Board:tryDrop(x)
	if self.dropTimer > 0 or #self.balls >= self:maxBalls() then
		return false
	end
	self.dropTimer = self:dropInterval()
	local kind = "normal"
	if self.tntCharges > 0 then
		self.tntCharges -= 1
		kind = "tnt"
	end
	self:spawnBall(x, kind)
	self.app:sound("drop", 0.1)
	return true
end

function Board:getBallFrame()
	local f = table.remove(self.ballPool)
	if not f then
		f = make("Frame", { Size = UDim2.fromOffset(R * 2, R * 2), Parent = self.ballLayer })
		Style.stroke(f, 2)
		make("Frame", { Name = "Hl", Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = C(255, 255, 255), Parent = f })
	end
	f.Visible = true
	return f
end

function Board:ballColor(b)
	if b.kind == "tnt" or b.kind == "drill" then
		return BALL_COLORS[b.kind]
	elseif b.golden then
		return BALL_COLORS.golden
	elseif b.fire then
		return BALL_COLORS.fire
	end
	return BALL_COLORS.normal
end

function Board:refreshBallLook(b)
	b.frame.BackgroundColor3 = self:ballColor(b)
	local stroke = b.frame:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = (b.golden and b.fire) and BALL_COLORS.fire or Style.Colors.outline
	end
end

function Board:spawnBall(x, kind, y)
	local st = self.app.stats
	local b = {
		x = math.clamp(x, R + 1, W - R - 1),
		y = y or B.DropY,
		vx = (self.rng:NextNumber() - 0.5) * 30,
		vy = 0,
		energy = st.durability,
		kind = kind or "normal",
		golden = false,
		fire = false,
		hitCd = 0,
		life = 0,
		touched = {},
	}
	if b.kind == "drill" then
		b.energy = 30
		b.vx = 0
	end
	b.frame = self:getBallFrame()
	self:refreshBallLook(b)
	table.insert(self.balls, b)
	return b
end

function Board:killBall(b, silent)
	if b.dead then
		return
	end
	b.dead = true
	if not silent then
		local col = self:ballColor(b)
		for _ = 1, 6 do
			self:particle(b.x, b.y, (self.rng:NextNumber() - 0.5) * 160, -self.rng:NextNumber() * 160, col, 4, 0.5)
		end
	end
end

function Board:damageFor(b)
	local d = self.app.stats.damage
	if b.fire then
		d *= 1.5
	end
	if self.app:active("power") then
		d *= 2
	end
	if b.kind == "drill" then
		d *= 4
	end
	return d
end

---------------------------------------------------------------- physics
function Board:collidePeg(b, p)
	local dx, dy = b.x - p.x, b.y - p.y
	local rr = R + PR
	local d2 = dx * dx + dy * dy
	if d2 >= rr * rr then
		return
	end
	local d = math.sqrt(d2)
	local nx, ny
	if d < 0.001 then
		nx, ny = 0, -1
	else
		nx, ny = dx / d, dy / d
	end
	b.x = p.x + nx * rr
	b.y = p.y + ny * rr
	local vn = b.vx * nx + b.vy * ny
	if vn < 0 then
		b.vx -= (1 + REST_PEG) * vn * nx
		b.vy -= (1 + REST_PEG) * vn * ny
		b.vx += (self.rng:NextNumber() - 0.5) * 50
	end
	if p.flash <= 0 then
		p.flash = 1
	end
	if not b.touched[p] then
		b.touched[p] = true
		if p.kind == "gold" and not b.golden then
			b.golden = true
			self:refreshBallLook(b)
			self:burst(p.x, p.y, PEG_COLORS.gold, 6)
		elseif p.kind == "fire" and not b.fire then
			b.fire = true
			self:refreshBallLook(b)
			self:burst(p.x, p.y, PEG_COLORS.fire, 6)
		elseif p.kind == "crystal" then
			b.energy += 2
			self:burst(p.x, p.y, PEG_COLORS.crystal, 6)
		end
	end
end

function Board:bounceBlock(b, nx, ny)
	if b.kind == "drill" then
		return
	end
	local vn = b.vx * nx + b.vy * ny
	if vn < 0 then
		b.vx -= (1 + REST_BLOCK) * vn * nx
		b.vy -= (1 + REST_BLOCK) * vn * ny
	end
	if ny < -0.5 then
		-- little digging hop
		b.vy = math.min(b.vy, -170 - self.rng:NextNumber() * 70)
		b.vx += (self.rng:NextNumber() - 0.5) * 140
	end
end

function Board:collideBlocks(b)
	local i0 = math.max(0, math.floor((b.y - R - TOP) / BS))
	local i1 = math.min(ROWS - 1, math.floor((b.y + R - TOP) / BS))
	local c0 = math.max(1, math.floor((b.x - R) / BS) + 1)
	local c1 = math.min(COLS, math.floor((b.x + R) / BS) + 1)
	for i = i0, i1 do
		for c = c0, c1 do
			if b.dead then
				return
			end
			local r = self.depth + i
			if self:isSolid(r, c) then
				local bx0, by0 = (c - 1) * BS, TOP + i * BS
				local px = math.clamp(b.x, bx0, bx0 + BS)
				local py = math.clamp(b.y, by0, by0 + BS)
				local dx, dy = b.x - px, b.y - py
				local d2 = dx * dx + dy * dy
				if d2 < R * R then
					local nx, ny
					if d2 < 0.0001 then
						nx, ny = 0, -1
						b.y = by0 - R
					else
						local d = math.sqrt(d2)
						nx, ny = dx / d, dy / d
						b.x = px + nx * R
						b.y = py + ny * R
					end
					local broke = false
					if b.hitCd <= 0 then
						b.hitCd = b.kind == "drill" and 0.05 or 0.07
						broke = self:hitBlock(b, r, c)
					end
					if broke then
						b.vx *= 0.9
						b.vy *= 0.85
					elseif not b.dead then
						self:bounceBlock(b, nx, ny)
					end
				end
			end
		end
	end
end

function Board:stepBall(b, h)
	if b.dead then
		return
	end
	b.life += h
	if b.hitCd > 0 then
		b.hitCd -= h
	end
	if b.kind == "drill" then
		b.vx = 0
		b.vy = 420
	else
		b.vy += B.Gravity * h
		if b.vy > 900 then
			b.vy = 900
		end
	end
	b.x += b.vx * h
	b.y += b.vy * h
	if b.x < R then
		b.x = R
		b.vx = math.abs(b.vx) * 0.6
	elseif b.x > W - R then
		b.x = W - R
		b.vx = -math.abs(b.vx) * 0.6
	end
	if b.y < TOP and b.y > B.PegTop - B.PegSpacingY then
		local ri = math.floor((b.y - B.PegTop) / B.PegSpacingY + 0.5)
		for row = ri - 1, ri + 1 do
			local list = self.pegRows[row]
			if list then
				for _, p in list do
					self:collidePeg(b, p)
				end
			end
		end
	end
	if b.y + R > TOP then
		self:collideBlocks(b)
	end
	if b.y > H + R then
		self:killBall(b, true)
	elseif b.life > 14 then
		self:killBall(b)
	end
end

---------------------------------------------------------------- mining
function Board:damageBlock(r, c, dmg, golden)
	if not self:isSolid(r, c) or r >= self.depth + ROWS then
		return false
	end
	local ore = self:oreAt(r, c)
	local k = key(r, c)
	local hp = (self.hp[k] or Mine.hp(ore, r)) - dmg
	if hp <= 0 then
		self:breakBlock(r, c, ore, golden)
		return true
	end
	self.hp[k] = hp
	self:markDirty(r)
	return false
end

function Board:cellCenter(r, c)
	return (c - 1) * BS + BS / 2, TOP + (r - self.depth) * BS + BS / 2
end

function Board:hitBlock(b, r, c)
	if b.kind == "tnt" then
		self:explode(b, r, c)
		return true
	end
	local ore = self:oreAt(r, c)
	local col = ore.plain and Mine.blockColor(ore, r) or (ore.speck or C(200, 200, 200))
	for _ = 1, 2 do
		self:particle(b.x, b.y + R, (self.rng:NextNumber() - 0.5) * 120, -60 - self.rng:NextNumber() * 80, lighten(col, 0.2), 4, 0.3)
	end
	local broke = self:damageBlock(r, c, self:damageFor(b), b.golden)
	if not broke then
		self.app:sound("hit", 0.15)
	end
	b.energy -= 1
	if b.energy <= 0 then
		self:killBall(b)
	end
	return broke
end

function Board:explode(b, r, c)
	local dmg = self:damageFor(b) * 3
	local cx, cy = self:cellCenter(r, c)
	for dr = -1, 1 do
		for dc = -1, 1 do
			self:damageBlock(r + dr, c + dc, dmg, b.golden)
		end
	end
	self:killBall(b, true)
	self.shake = math.max(self.shake, 7)
	for _ = 1, 24 do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 80 + self.rng:NextNumber() * 220
		local col = self.rng:NextNumber() < 0.5 and C(255, 200, 60) or C(255, 90, 40)
		self:particle(cx, cy, math.cos(a) * s, math.sin(a) * s - 60, col, self.rng:NextInteger(4, 8), 0.6)
	end
	-- pixel flash ring
	local flash = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(BS * 3, BS * 3),
		BackgroundColor3 = C(255, 240, 180),
		BackgroundTransparency = 0.2,
		Parent = self.fxLayer,
	})
	task.delay(0.08, function()
		flash.BackgroundTransparency = 0.6
		task.delay(0.08, function()
			flash:Destroy()
		end)
	end)
	self.app:sound("break_", 0.05)
end

function Board:breakBlock(r, c, ore, golden)
	local k = key(r, c)
	self.broken[k] = true
	self.hp[k] = nil
	self:markDirty(r)
	self.needAdvance = true
	self.app:queueBreak(r, c, golden)
	local x, y = self:cellCenter(r, c)
	local base = Mine.blockColor(ore, r)
	for _ = 1, 8 do
		self:particle(
			x + (self.rng:NextNumber() - 0.5) * BS,
			y + (self.rng:NextNumber() - 0.5) * BS,
			(self.rng:NextNumber() - 0.5) * 200,
			-80 - self.rng:NextNumber() * 160,
			self.rng:NextNumber() < 0.5 and base or darken(base, 0.3),
			self.rng:NextInteger(4, 8),
			0.7
		)
	end
	if not ore.plain then
		for _ = 1, 6 do
			self:particle(x, y, (self.rng:NextNumber() - 0.5) * 240, -120 - self.rng:NextNumber() * 160, ore.speck, 4, 0.8)
		end
	end
	if ore.chest then
		self.shake = math.max(self.shake, 4)
		self:burst(x, y, Style.Colors.gold, 16)
		self.app:sound("chest", 0)
	else
		self.shake = math.max(self.shake, 1.5)
		self.app:sound("break_", 0.15)
	end
end

function Board:advance(silent)
	local moved = 0
	while self:rowCleared(self.depth) do
		self.depth += 1
		moved += 1
	end
	if moved == 0 then
		return
	end
	local shift = moved * BS
	for _, b in self.balls do
		if b.y > TOP - R then
			b.y -= shift
		end
	end
	for _, p in self.particles do
		if p.y > TOP then
			p.y -= shift
		end
	end
	local minKey = key(self.depth, 0)
	for k in self.broken do
		if k < minKey then
			self.broken[k] = nil
		end
	end
	for k in self.hp do
		if k < minKey then
			self.hp[k] = nil
		end
	end
	for k in self.oreCache do
		if k < minKey then
			self.oreCache[k] = nil
		end
	end
	self:redrawAll()
	if not silent then
		self.app:onDepth(self.depth, moved)
	end
end

---------------------------------------------------------------- skills
function Board:useSkill(id)
	if id == "multiball" then
		for k = 1, 6 do
			self:spawnBall(30 + (k - 1) * 60, "normal", B.DropY - (k % 2) * 10)
		end
	elseif id == "tnt" then
		self.tntCharges += 4
	elseif id == "drill" then
		self:spawnBall(self.aimX, "drill")
	end
end

---------------------------------------------------------------- effects
function Board:particle(x, y, vx, vy, color, size, life)
	if #self.particles >= MAX_PARTICLES then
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
	table.insert(self.particles, { x = x, y = y, vx = vx, vy = vy, life = life, max = life, frame = f, size = size })
end

function Board:burst(x, y, color, n)
	for _ = 1, n do
		local a = self.rng:NextNumber() * math.pi * 2
		local s = 60 + self.rng:NextNumber() * 140
		self:particle(x, y, math.cos(a) * s, math.sin(a) * s, color, 4, 0.5)
	end
end

function Board:floatText(x, y, text, color, size)
	local lbl = table.remove(self.textPool)
	if not lbl then
		lbl = Style.label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(200, 24), Parent = self.textLayer })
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
	table.insert(self.texts, { x = x, y = y, life = 1, label = lbl })
end

function Board:showRewards(list)
	for _, res in list do
		local r, c, coins, luck, pu = res[1], res[2], res[3], res[4], res[5]
		local x, y = self:cellCenter(r, c)
		y = math.clamp(y, TOP + 10, H - 10)
		local ore = Mine.oreAt(self.seed, r, c)
		local col = (ore and not ore.plain and ore.speck) or Style.Colors.gold
		self:floatText(x, y, "+" .. Format.num(coins), col, luck > 1 and 20 or 15)
		if luck > 1 then
			self:floatText(x, y - 22, "LUCKY x" .. luck .. "!", Style.Colors.green, 18)
			self:burst(x, y, Style.Colors.green, 10)
		end
		if pu then
			self.app:onPowerup(pu)
		end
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
		for _, b in self.balls do
			self:stepBall(b, h)
		end
	end
	if self.needAdvance then
		self.needAdvance = false
		self:advance(false)
	end

	-- balls render + cleanup
	self.trailT -= dt
	local trail = self.trailT <= 0
	if trail then
		self.trailT = 0.035
	end
	for i = #self.balls, 1, -1 do
		local b = self.balls[i]
		if b.dead then
			b.frame.Visible = false
			table.insert(self.ballPool, b.frame)
			table.remove(self.balls, i)
		else
			b.frame.Position = UDim2.fromOffset(b.x - R, b.y - R)
			if trail and (b.golden or b.fire or b.kind ~= "normal") then
				self:particle(b.x - 2, b.y - 2, 0, 0, self:ballColor(b), 4, 0.25)
			end
		end
	end

	-- pegs flash
	for _, p in self.pegs do
		if p.flash > 0 then
			p.flash -= dt * 5
			local base = PEG_COLORS[p.kind]
			p.frame.BackgroundColor3 = base:Lerp(C(255, 255, 255), math.max(0, p.flash))
		end
		if p.kind ~= "normal" then
			p.glow.BackgroundTransparency = 0.55 + 0.25 * math.sin(self.time * 4 + p.x)
		end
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
			p.vy += 500 * dt
			p.x += p.vx * dt
			p.y += p.vy * dt
			-- snap to a 2px grid for a crunchy pixel feel
			p.frame.Position = UDim2.fromOffset(math.floor(p.x / 2) * 2, math.floor(p.y / 2) * 2)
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
			t.label.Position = UDim2.fromOffset(t.x, math.floor(t.y))
			local a = t.life < 0.4 and (1 - t.life / 0.4) or 0
			t.label.TextTransparency = a
			t.label.TextStrokeTransparency = a
		end
	end

	-- dirty cells
	for i in self.dirtyRows do
		if i >= 0 and i < ROWS then
			for c = 1, COLS do
				self:drawCell(i, c)
			end
		end
	end
	table.clear(self.dirtyRows)

	-- aim indicator
	local ax = math.floor(self.aimX)
	self.aim.Position = UDim2.fromOffset(ax - 8, 2)
	self.aimLine.Position = UDim2.fromOffset(ax - 1, 16)
	local ready = self.dropTimer <= 0 and #self.balls < self:maxBalls()
	if ready ~= self.aimReady then
		self.aimReady = ready
		for _, ch in self.aim:GetChildren() do
			ch.BackgroundColor3 = ready and C(255, 255, 255) or C(120, 110, 150)
		end
	end

	-- gold rush tint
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
