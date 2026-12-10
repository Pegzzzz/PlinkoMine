-- All screens: currency, upgrades, rebirth, store, skills, drop controls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Mine = require(Shared.Mine)
local Style = require(script.Parent.Style)

local make = Style.make
local label = Style.label
local Colors = Style.Colors
local C = Color3.fromRGB

local DESIGN_W, DESIGN_H = 1280, 720
local BOARD_X, BOARD_Y = 460, 72
local RIGHT_X, RIGHT_W = 850, 400
local LEFT_X, LEFT_W = 30, 400

local UI = {}
UI.__index = UI

function UI.new(app)
	local self = setmetatable({ app = app, rows = {}, perkRows = {}, skillButtons = {}, storeRows = {} }, UI)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = make("ScreenGui", {
		Name = "PlinkoMineUI",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	self.gui = gui
	self:buildBackground(gui)

	local root = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(DESIGN_W, DESIGN_H),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	self.root = root
	local scale = make("UIScale", { Parent = root })
	local function rescale()
		local v = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(v.X / DESIGN_W, v.Y / DESIGN_H)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	self:buildBoard(root)
	self:buildRight(root)
	self:buildLeft(root)
	self:buildBanner(root)
	return self
end

---------------------------------------------------------------- background
function UI:buildBackground(gui)
	local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), ZIndex = 0, Parent = gui })
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Colors.bgTop, Colors.bgBottom), Parent = bg })
	self.stars = {}
	local rng = Random.new(42)
	for _ = 1, 70 do
		local s = rng:NextInteger(1, 2) * 2
		local star = make("Frame", {
			Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber() * 0.85),
			Size = UDim2.fromOffset(s, s),
			BackgroundColor3 = C(255, 255, 255),
			BackgroundTransparency = 0.5,
			Parent = bg,
		})
		table.insert(self.stars, { f = star, p = rng:NextNumber() * 6, s = 1 + rng:NextNumber() * 2 })
	end
	-- pixel hills at the bottom
	for i = 0, 40 do
		local h = 30 + math.floor((math.sin(i * 0.7) + 1) * 20 + (i % 3) * 8)
		make("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(i / 40, 0, 1, 0),
			Size = UDim2.new(1 / 40, 1, 0, h),
			BackgroundColor3 = C(24, 16, 40),
			Parent = bg,
		})
	end
end

---------------------------------------------------------------- board + header
function UI:buildBoard(root)
	local frameW, frameH = Config.Board.W, Config.Board.H
	Style.panel({
		Position = UDim2.fromOffset(BOARD_X - 8, BOARD_Y - 8),
		Size = UDim2.fromOffset(frameW + 16, frameH + 16),
		BackgroundColor3 = Colors.panelDark,
		Parent = root,
	})
	self.boardFrame = make("Frame", {
		Position = UDim2.fromOffset(BOARD_X, BOARD_Y),
		Size = UDim2.fromOffset(frameW, frameH),
		BackgroundColor3 = C(0, 0, 0),
		Parent = root,
	})

	self.depthLabel = label({
		Position = UDim2.fromOffset(BOARD_X, 6),
		Size = UDim2.fromOffset(frameW, 36),
		Text = "DEPTH 0",
		TextSize = 34,
		Parent = root,
	})
	self.layerLabel = label({
		Position = UDim2.fromOffset(BOARD_X, 40),
		Size = UDim2.fromOffset(frameW, 18),
		Text = "TOPSOIL",
		TextSize = 14,
		TextColor3 = Colors.textDim,
		Parent = root,
	})
end

function UI:buildBanner(root)
	self.banner = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(BOARD_X + Config.Board.W / 2, BOARD_Y + 150),
		Size = UDim2.fromOffset(500, 40),
		Text = "",
		TextSize = 30,
		ZIndex = 20,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		Parent = root,
	})
	self.bannerScale = make("UIScale", { Parent = self.banner })
end

function UI:showBanner(text, color)
	local b = self.banner
	b.Text = text
	b.TextColor3 = color or Colors.text
	b.TextTransparency = 0
	b.TextStrokeTransparency = 0
	self.bannerScale.Scale = 1.6
	TweenService:Create(self.bannerScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	self.bannerToken = (self.bannerToken or 0) + 1
	local token = self.bannerToken
	task.delay(1.4, function()
		if self.bannerToken == token then
			TweenService:Create(b, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------- right column
function UI:buildRight(root)
	-- currency card
	local card = Style.panel({ Position = UDim2.fromOffset(RIGHT_X, BOARD_Y), Size = UDim2.fromOffset(RIGHT_W, 92), Parent = root })
	Style.coin({ Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(32, 32), Parent = card })
	self.coinsLabel = label({
		Position = UDim2.fromOffset(56, 10),
		Size = UDim2.fromOffset(330, 36),
		Text = "0",
		TextSize = 34,
		TextColor3 = Colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	Style.gem({ Position = UDim2.fromOffset(16, 54), Size = UDim2.fromOffset(26, 26), Parent = card })
	self.gemsLabel = label({
		Position = UDim2.fromOffset(56, 52),
		Size = UDim2.fromOffset(160, 30),
		Text = "0",
		TextSize = 24,
		TextColor3 = Colors.gem,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	self.rebirthsLabel = label({
		Position = UDim2.fromOffset(200, 52),
		Size = UDim2.fromOffset(186, 30),
		Text = "REBIRTHS 0",
		TextSize = 16,
		TextColor3 = Colors.textDim,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = card,
	})

	-- tabs
	local tabs = { "UPGRADES", "REBIRTH", "STORE" }
	self.tabButtons = {}
	self.pages = {}
	local tabW = (RIGHT_W - 16) / 3
	for i, name in tabs do
		local btn, recolor = Style.button({
			Position = UDim2.fromOffset(RIGHT_X + (i - 1) * (tabW + 8), BOARD_Y + 104),
			Size = UDim2.fromOffset(tabW, 40),
			Text = name,
			TextSize = 16,
			Color = Colors.panelLight,
			Parent = root,
		}, function()
			self:selectTab(name)
		end)
		self.tabButtons[name] = { btn = btn, recolor = recolor }
		local page = Style.panel({
			Position = UDim2.fromOffset(RIGHT_X, BOARD_Y + 154),
			Size = UDim2.fromOffset(RIGHT_W, 640 - 154),
			Visible = false,
			Parent = root,
		})
		local scroll = make("ScrollingFrame", {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 1, -16),
			BackgroundTransparency = 1,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Colors.textDim,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = page,
		})
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 8), Parent = scroll })
		self.pages[name] = { frame = page, scroll = scroll }
	end
	self:buildUpgrades(self.pages.UPGRADES.scroll)
	self:buildRebirth(self.pages.REBIRTH.scroll)
	self:buildStore(self.pages.STORE.scroll)
	self:selectTab("UPGRADES")
end

function UI:selectTab(name)
	for n, t in self.tabButtons do
		local on = n == name
		t.recolor(on and Colors.blue or Colors.panelLight)
		self.pages[n].frame.Visible = on
	end
end

-- Generic shop row: icon, title, subtitle, buy button
function UI:makeRow(parent, order, color, letter, onBuy)
	local f = make("Frame", {
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundColor3 = Colors.panelDark,
		LayoutOrder = order,
		Parent = parent,
	})
	Style.stroke(f, 2)
	Style.icon({ Position = UDim2.fromOffset(10, 11), Size = UDim2.fromOffset(44, 44) }, color, letter).Parent = f
	local title = label({
		Position = UDim2.fromOffset(64, 8),
		Size = UDim2.fromOffset(190, 22),
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Parent = f,
	})
	local sub = label({
		Position = UDim2.fromOffset(64, 34),
		Size = UDim2.fromOffset(190, 22),
		TextSize = 13,
		TextColor3 = Colors.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Parent = f,
	})
	local btn, recolor = Style.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(102, 44),
		Text = "",
		TextSize = 16,
		Parent = f,
	}, onBuy)
	return { frame = f, title = title, sub = sub, btn = btn, recolor = recolor }
end

function UI:buildUpgrades(scroll)
	local header = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 0, Parent = scroll })
	label({ Size = UDim2.fromOffset(200, 36), Text = "SHOP", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local modeBtn
	modeBtn = Style.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.fromOffset(120, 34),
		Text = "BUY x1",
		TextSize = 15,
		Color = Colors.panelLight,
		Parent = header,
	}, function()
		self.app.buyMode = self.app.buyMode == "max" and "one" or "max"
		modeBtn.Text = self.app.buyMode == "max" and "BUY MAX" or "BUY x1"
	end)
	for i, u in Config.Upgrades do
		self.rows[u.id] = self:makeRow(scroll, i, u.color, u.letter, function()
			self.app:buyUpgrade(u.id)
		end)
	end
end

function UI:buildRebirth(scroll)
	local card = make("Frame", { Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = Colors.panelDark, LayoutOrder = 0, Parent = scroll })
	Style.stroke(card, 2)
	label({ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 28), Text = "REBIRTH", TextSize = 26, TextColor3 = Colors.gem, Parent = card })
	self.rebirthInfo = label({
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(1, -24, 0, 54),
		Text = "",
		TextSize = 14,
		TextWrapped = true,
		TextColor3 = Colors.textDim,
		Parent = card,
	})
	self.rebirthBtn, self.rebirthRecolor = Style.button({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 104),
		Size = UDim2.fromOffset(260, 50),
		Text = "REBIRTH",
		TextSize = 20,
		Color = Colors.gem,
		Parent = card,
	}, function()
		self.app:rebirth()
	end)
	label({
		Size = UDim2.new(1, 0, 0, 28),
		Text = "GEM PERKS (PERMANENT)",
		TextSize = 16,
		LayoutOrder = 1,
		Parent = scroll,
	})
	for i, p in Config.Perks do
		self.perkRows[p.id] = self:makeRow(scroll, 1 + i, p.color, p.letter, function()
			self.app:buyPerk(p.id)
		end)
	end
end

function UI:buildStore(scroll)
	local order = 0
	local function header(text)
		order += 1
		label({ Size = UDim2.new(1, 0, 0, 28), Text = text, TextSize = 18, LayoutOrder = order, Parent = scroll })
	end
	local function add(item, isPass)
		order += 1
		local row = self:makeRow(scroll, order, isPass and Colors.gold or Colors.gem, isPass and "P" or "+", function()
			if item.id == 0 then
				self:showBanner("COMING SOON", Colors.textDim)
			elseif isPass then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.id)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.id)
			end
		end)
		row.title.Text = item.name
		row.sub.Text = item.desc
		row.btn.Text = item.id == 0 and "SOON" or "BUY"
		row.isPass = isPass
		row.item = item
		self.storeRows[item.key] = row
		if item.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.id, isPass and Enum.InfoType.GamePass or Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					row.price = "R$" .. info.PriceInRobux
					self:refreshStore()
				end
			end)
		end
	end
	header("GAME PASSES")
	for _, p in Config.GamePasses do
		add(p, true)
	end
	header("BOOSTS")
	for _, p in Config.Products do
		add(p, false)
	end
end

---------------------------------------------------------------- left column
function UI:buildLeft(root)
	local y = 296
	self.powerBar = make("Frame", {
		Position = UDim2.fromOffset(LEFT_X, y),
		Size = UDim2.fromOffset(LEFT_W, 44),
		BackgroundTransparency = 1,
		Parent = root,
	})
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = self.powerBar,
	})
	self.powerChips = {}
	local chipDefs = {
		{ id = "power", name = "POWER x2", color = Config.Powerups.power.color },
		{ id = "frenzy", name = "FRENZY", color = Config.Powerups.frenzy.color },
		{ id = "lucky", name = "COINS x2", color = Config.Powerups.lucky.color },
		{ id = "rush", name = "RUSH", color = Colors.gold },
		{ id = "mega", name = "MEGA", color = Colors.gem },
	}
	for i, def in chipDefs do
		local chip = make("Frame", { Size = UDim2.fromOffset(74, 40), BackgroundColor3 = def.color, LayoutOrder = i, Visible = false, Parent = self.powerBar })
		Style.stroke(chip, 2)
		label({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 2), Text = def.name, TextSize = 11, Parent = chip })
		local t = label({ Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 20), Text = "", TextSize = 14, Parent = chip })
		self.powerChips[def.id] = { frame = chip, timer = t }
	end

	y += 54
	local bw, bh = (LEFT_W - 10) / 2, 98
	for i, s in Config.Skills do
		local col = (i - 1) % 2
		local row = (i - 1) // 2
		local btn, recolor = Style.button({
			Position = UDim2.fromOffset(LEFT_X + col * (bw + 10), y + row * (bh + 10)),
			Size = UDim2.fromOffset(bw, bh),
			Text = "",
			Color = Colors.panelLight,
			Parent = root,
		}, function()
			self.app:useSkill(s.id)
		end)
		Style.icon({ Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(30, 30) }, s.color, tostring(i)).Parent = btn
		label({ Position = UDim2.fromOffset(48, 10), Size = UDim2.new(1, -56, 0, 22), Text = s.name, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Parent = btn })
		label({
			Position = UDim2.fromOffset(10, 46),
			Size = UDim2.new(1, -20, 0, 40),
			Text = s.desc,
			TextSize = 12,
			TextWrapped = true,
			TextColor3 = Colors.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = btn,
		})
		local cover = make("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = C(0, 0, 0),
			BackgroundTransparency = 0.45,
			ZIndex = 3,
			Parent = btn,
		})
		local status = label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 22, ZIndex = 4, Parent = btn })
		self.skillButtons[s.id] = { btn = btn, recolor = recolor, cover = cover, status = status, def = s }
	end

	y += 2 * (bh + 10) + 4
	self.dropBtn = Style.button({
		Position = UDim2.fromOffset(LEFT_X, y),
		Size = UDim2.fromOffset(LEFT_W - 130, 64),
		Text = "DROP!",
		TextSize = 30,
		Color = Colors.green,
		Parent = root,
	}, function()
		self.app:manualDrop()
	end)
	self.autoBtn, self.autoRecolor = Style.button({
		Position = UDim2.fromOffset(LEFT_X + LEFT_W - 120, y),
		Size = UDim2.fromOffset(120, 64),
		Text = "AUTO\nOFF",
		TextSize = 18,
		Color = Colors.grey,
		Parent = root,
	}, function()
		self.app:toggleAuto()
	end)
	label({
		Position = UDim2.fromOffset(LEFT_X, y + 72),
		Size = UDim2.fromOffset(LEFT_W, 36),
		Text = "CLICK OR HOLD THE BOARD TO AIM & DROP\nKEYS: SPACE DROP  1-4 SKILLS  E AUTO",
		TextSize = 11,
		TextColor3 = Colors.textDim,
		Parent = root,
	})
end

---------------------------------------------------------------- refresh
function UI:refresh()
	local app = self.app
	local s = app.state
	local st = app.stats
	self.coinsLabel.Text = Format.num(s.coins)
	self.gemsLabel.Text = Format.num(s.gems)
	self.rebirthsLabel.Text = "REBIRTHS " .. s.rebirths

	for _, u in Config.Upgrades do
		local row = self.rows[u.id]
		local lvl = s.upgrades[u.id] or 0
		local name = u.name
		if u.id == "pickaxe" then
			name = Stats.pickaxeName(lvl) .. " PICK"
		end
		row.title.Text = name .. "  LV" .. lvl
		row.sub.Text = Stats.describeUpgrade(u.id, lvl)
		if lvl >= u.max then
			row.btn.Text = "MAX"
			row.recolor(Colors.grey)
		else
			local cost = Stats.upgradeCost(u.id, lvl)
			row.btn.Text = Format.num(cost)
			row.recolor(s.coins >= cost and Colors.green or Colors.grey)
		end
	end

	local minD = Config.Rebirth.minDepth
	local gems = Config.rebirthGems(s.depth)
	if s.depth >= minD then
		self.rebirthInfo.Text = string.format("GET +%d GEMS NOW!\nResets coins, upgrades and depth.\nKeeps gems, perks and skills.", gems)
		self.rebirthRecolor(Colors.gem)
	else
		self.rebirthInfo.Text = string.format("Reach depth %d (now %d).\nGems grow the deeper you go.\nFirst rebirth unlocks AUTO DROP.", minD, s.depth)
		self.rebirthRecolor(Colors.grey)
	end
	self.rebirthBtn.Text = s.depth >= minD and ("REBIRTH +" .. gems) or "REBIRTH"

	for _, p in Config.Perks do
		local row = self.perkRows[p.id]
		local lvl = s.perks[p.id] or 0
		row.title.Text = p.name .. "  LV" .. lvl
		row.sub.Text = p.desc
		if lvl >= p.max then
			row.btn.Text = "MAX"
			row.recolor(Colors.grey)
		else
			local cost = Stats.perkCost(p.id, lvl)
			row.btn.Text = cost .. " GEM"
			row.recolor(s.gems >= cost and Colors.gem or Colors.grey)
		end
	end

	self:refreshStore()

	local layer = Mine.layerAt(s.depth)
	self.depthLabel.Text = "DEPTH " .. s.depth
	self.layerLabel.Text = layer.name .. "   BEST " .. s.bestDepth .. (s.depth >= minD and "   REBIRTH READY!" or "")
	self.layerLabel.TextColor3 = s.depth >= minD and Colors.gem or Colors.textDim

	if st.autoDrop then
		self.autoBtn.Text = app.auto and "AUTO\nON" or "AUTO\nOFF"
		self.autoRecolor(app.auto and Colors.blue or Colors.panelLight)
	else
		self.autoBtn.Text = "AUTO\nLOCKED"
		self.autoRecolor(Colors.grey)
	end
end

function UI:refreshStore()
	local passes = self.app.state.passes or {}
	for _, row in self.storeRows do
		if row.isPass and passes[row.item.key] then
			row.btn.Text = "OWNED"
			row.recolor(Colors.grey)
		elseif row.item.id == 0 then
			row.btn.Text = "SOON"
			row.recolor(Colors.grey)
		else
			row.btn.Text = row.price or "BUY"
			row.recolor(row.isPass and Colors.gold or Colors.gem)
		end
	end
end

-- Called every frame for timers and twinkles
function UI:tick(t)
	local app = self.app
	for _, s in self.stars do
		s.f.BackgroundTransparency = 0.45 + 0.4 * (0.5 + 0.5 * math.sin(t * s.s + s.p))
	end
	for id, b in self.skillButtons do
		local def = b.def
		if app.state.bestDepth < def.unlock then
			b.cover.Size = UDim2.fromScale(1, 1)
			b.status.Text = "DEPTH " .. def.unlock
		else
			local rem = app:skillRemaining(id)
			if rem > 0 then
				local total = app.skillTotal[id] or def.cooldown
				b.cover.Size = UDim2.fromScale(1, math.clamp(rem / total, 0, 1))
				b.status.Text = Format.time(rem)
			else
				b.cover.Size = UDim2.fromScale(1, 0)
				b.status.Text = ""
			end
		end
	end
	for id, chip in self.powerChips do
		local rem = app:remaining(id)
		chip.frame.Visible = rem > 0
		if rem > 0 then
			chip.timer.Text = Format.time(rem)
		end
	end
end

return UI
