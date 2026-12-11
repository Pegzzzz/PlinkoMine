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
	local self = setmetatable({
		app = app,
		rows = {},
		perkRows = {},
		skillButtons = {},
		skillRows = {},
		storeRows = {},
		skinCards = {},
		goalRows = {},
	}, UI)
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
	self:buildPopup(root)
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
	local bgId = Config.Images.bg_cave
	if bgId and bgId ~= "" then
		make("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = bgId,
			ScaleType = Enum.ScaleType.Crop,
			ImageColor3 = C(150, 140, 190),
			ImageTransparency = 0.15,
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
		Position = UDim2.fromOffset(BOARD_X, 0),
		Size = UDim2.fromOffset(frameW, 32),
		Text = "DEPTH 0",
		TextSize = 30,
		Parent = root,
	})
	local barBack = make("Frame", {
		Position = UDim2.fromOffset(BOARD_X + 20, 34),
		Size = UDim2.fromOffset(frameW - 40, 20),
		BackgroundColor3 = Colors.panelDark,
		Parent = root,
	})
	Style.corner(barBack, 10)
	Style.stroke(barBack, 2.5)
	self.depthFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.green, Parent = barBack })
	Style.corner(self.depthFill, 10)
	Style.sheen(self.depthFill, 0.35)
	self.layerLabel = label({
		Size = UDim2.fromScale(1, 1),
		Text = "TOPSOIL",
		TextSize = 13,
		ZIndex = 3,
		Parent = barBack,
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
	-- currency + level card
	local card = Style.panel({ Position = UDim2.fromOffset(RIGHT_X, BOARD_Y), Size = UDim2.fromOffset(RIGHT_W, 118), Parent = root })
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
	self.coinScale = make("UIScale", { Parent = self.coinsLabel })
	Style.gem({ Position = UDim2.fromOffset(16, 52), Size = UDim2.fromOffset(26, 26), Parent = card })
	self.gemsLabel = label({
		Position = UDim2.fromOffset(56, 50),
		Size = UDim2.fromOffset(160, 30),
		Text = "0",
		TextSize = 24,
		TextColor3 = Colors.gem,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	self.rebirthsLabel = label({
		Position = UDim2.fromOffset(200, 50),
		Size = UDim2.fromOffset(186, 30),
		Text = "REBIRTHS 0",
		TextSize = 16,
		TextColor3 = Colors.textDim,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = card,
	})
	-- level + xp bar
	self.levelLabel = label({
		Position = UDim2.fromOffset(14, 86),
		Size = UDim2.fromOffset(80, 22),
		Text = "LV 1",
		TextSize = 18,
		TextColor3 = C(170, 150, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local barBack = make("Frame", { Position = UDim2.fromOffset(96, 90), Size = UDim2.fromOffset(290, 14), BackgroundColor3 = Colors.panelDark, Parent = card })
	Style.stroke(barBack, 2)
	self.xpFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C(150, 130, 255), Parent = barBack })
	make("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C(210, 200, 255), Parent = self.xpFill })
	self.xpLabel = label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 11, ZIndex = 3, Parent = barBack })

	-- tabs: two rows of three
	local tabs = { "SHOP", "REBIRTH", "SKILLS", "TRAILS", "GOALS", "STORE" }
	self.tabButtons = {}
	self.pages = {}
	local tabW = (RIGHT_W - 16) / 3
	local tabsY = BOARD_Y + 126
	for i, name in tabs do
		local col = (i - 1) % 3
		local row = (i - 1) // 3
		local btn, recolor = Style.button({
			Position = UDim2.fromOffset(RIGHT_X + col * (tabW + 8), tabsY + row * 40),
			Size = UDim2.fromOffset(tabW, 34),
			Text = name,
			TextSize = 15,
			Color = Colors.panelLight,
			Parent = root,
		}, function()
			self:selectTab(name)
		end)
		local badge = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = Colors.red,
			Visible = false,
			ZIndex = 5,
			Parent = btn,
		})
		Style.stroke(badge, 2)
		local badgeText = label({ Size = UDim2.fromScale(1, 1), Text = "!", TextSize = 13, ZIndex = 6, Parent = badge })
		self.tabButtons[name] = { btn = btn, recolor = recolor, badge = badge, badgeText = badgeText }
		local pageY = tabsY + 84
		local page = Style.panel({
			Position = UDim2.fromOffset(RIGHT_X, pageY),
			Size = UDim2.fromOffset(RIGHT_W, BOARD_Y + 640 - pageY),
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
	self:buildUpgrades(self.pages.SHOP.scroll)
	self:buildRebirth(self.pages.REBIRTH.scroll)
	self:buildSkillShop(self.pages.SKILLS.scroll)
	self:buildSkins(self.pages.TRAILS.scroll)
	self:buildGoals(self.pages.GOALS.scroll)
	self:buildStore(self.pages.STORE.scroll)
	self:selectTab("SHOP")
end

function UI:setBadge(tab, count)
	local t = self.tabButtons[tab]
	if t then
		t.badge.Visible = count > 0
		t.badgeText.Text = count > 9 and "9+" or tostring(count)
	end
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
	Style.corner(f, 10)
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
	self.autoBuyBtn, self.autoBuyRecolor = Style.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -140, 0, 0),
		Size = UDim2.fromOffset(120, 34),
		Text = "AUTO BUY",
		TextSize = 14,
		Color = Colors.grey,
		Parent = header,
	}, function()
		self.app:toggleAutoBuy()
	end)
	for i, u in Config.Upgrades do
		self.rows[u.id] = self:makeRow(scroll, i, u.color, u.letter, function()
			self.app:buyUpgrade(u.id)
		end)
	end
end

function UI:buildSkillShop(scroll)
	label({ Size = UDim2.new(1, 0, 0, 28), Text = "SKILL UPGRADES (GEMS)", TextSize = 16, LayoutOrder = 0, Parent = scroll })
	for i, sk in Config.Skills do
		self.skillRows[sk.id] = self:makeRow(scroll, i, sk.color, tostring(i), function()
			self.app:upgradeSkill(sk.id)
		end)
	end
end

-- Preview of a pickaxe trail: pickaxe icon with a few trail puffs behind it
local function ballPreview(parent, skin, size)
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = skin.trailColor,
		BackgroundTransparency = 0.6,
		Parent = parent,
	})
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	Style.stroke(f, 2.5, skin.outline)
	for n = 1, 3 do
		local dot = make("Frame", {
			Position = UDim2.fromOffset(-6 - n * 9, size * 0.6 - n * 7),
			Size = UDim2.fromOffset(10 - n * 2, 10 - n * 2),
			BackgroundColor3 = skin.rainbow and Color3.fromHSV(n / 4, 0.8, 1) or skin.trailColor,
			BackgroundTransparency = 0.1 * n,
			Parent = f,
		})
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = dot })
	end
	local pick = Config.Images.pick_golden
	if pick and pick ~= "" then
		make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = pick, Parent = f })
	else
		label({ Size = UDim2.fromScale(1, 1), Text = "⛏", TextSize = 26, TextStrokeTransparency = 1, Parent = f })
	end
	return f
end

function UI:buildSkins(scroll)
	self.skinHeader = label({
		Size = UDim2.new(1, 0, 0, 40),
		Text = "",
		TextSize = 14,
		TextWrapped = true,
		LayoutOrder = 0,
		Parent = scroll,
	})
	local grid = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = scroll })
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(112, 150),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	for i, skin in Config.Skins do
		local card = make("Frame", { BackgroundColor3 = Colors.panelDark, LayoutOrder = i, Parent = grid })
		Style.corner(card, 10)
		local stroke = Style.stroke(card, 2)
		local preview = ballPreview(card, skin, 42)
		label({ Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 20), Text = skin.name, TextSize = 13, Parent = card })
		local req = label({ Position = UDim2.fromOffset(4, 80), Size = UDim2.new(1, -8, 0, 18), Text = "", TextSize = 10, TextColor3 = Colors.textDim, Parent = card })
		local btn, recolor = Style.button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -16, 0, 34),
			Text = "",
			TextSize = 13,
			Parent = card,
		}, function()
			self.app:chooseSkin(skin.id)
		end)
		self.skinCards[skin.id] = { card = card, stroke = stroke, preview = preview, req = req, btn = btn, recolor = recolor, skin = skin }
	end
end

function UI:buildGoals(scroll)
	label({ Size = UDim2.new(1, 0, 0, 28), Text = "GOALS - CLAIM FOR GEMS", TextSize = 16, LayoutOrder = 0, Parent = scroll })
	for i, g in Config.Goals do
		local row = self:makeRow(scroll, i, Colors.gem, "*", function()
			local cur = self.goalRows[g.stat].current
			if cur then
				self.app:claimGoal(cur.key)
			end
		end)
		-- progress bar under the subtitle
		local back = make("Frame", { Position = UDim2.fromOffset(64, 56), Size = UDim2.fromOffset(190, 4), BackgroundColor3 = Colors.outline, Parent = row.frame })
		row.bar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gem, Parent = back })
		self.goalRows[g.stat] = row
	end
end

function UI:buildPopup(root)
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 30, Parent = root })
	local box = Style.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 230),
		ZIndex = 31,
		Parent = shade,
	})
	local title = label({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 34), Text = "", TextSize = 30, TextColor3 = Colors.gold, ZIndex = 32, Parent = box })
	local body = label({ Position = UDim2.fromOffset(20, 60), Size = UDim2.new(1, -40, 0, 90), Text = "", TextSize = 18, TextWrapped = true, ZIndex = 32, Parent = box })
	local ok = Style.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(180, 50),
		Text = "COLLECT",
		TextSize = 22,
		ZIndex = 32,
		Parent = box,
	}, function()
		shade.Visible = false
	end)
	for _, d in ok:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 33
		end
	end
	for _, d in box:GetChildren() do
		if d:IsA("Frame") and (d.Name == "Hl" or d.Name == "Sh") then
			d.ZIndex = 32
		end
	end
	self.popup = { shade = shade, title = title, body = body, ok = ok }
end

function UI:showPopup(titleText, bodyText, buttonText)
	self.popup.title.Text = titleText
	self.popup.body.Text = bodyText
	self.popup.ok.Text = buttonText or "OK"
	self.popup.shade.Visible = true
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
		local lvlLabel = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 32), Size = UDim2.fromOffset(60, 14), Text = "", TextSize = 11, TextColor3 = Colors.gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = btn })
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
		self.skillButtons[s.id] = { btn = btn, recolor = recolor, cover = cover, status = status, def = s, lvl = lvlLabel }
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
		Text = "CLICK OR HOLD THE BOARD TO AIM & DROP\nKEYS: SPACE DROP  1-4 SKILLS  E AUTO  R AUTO-BUY",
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
		self.rebirthInfo.Text = string.format("Reach depth %d (now %d).\nGems grow the deeper you go.\nFirst rebirth unlocks AUTO DROP + a skin.", minD, s.depth)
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
	self:refreshExtras()

	local layer = Mine.layerAt(s.depth)
	self.depthLabel.Text = "DEPTH " .. s.depth .. (s.depth >= minD and "  - REBIRTH READY!" or "")
	self.depthLabel.TextColor3 = s.depth >= minD and Colors.gem or Colors.text
	if Mine.bossActive(s.depth, s.bossDone or 0) then
		self.layerLabel.Text = "BREAK THE BOSS GOLEM TO GO DEEPER!"
		self.depthFill.BackgroundColor3 = Colors.red
		self.depthFill.Size = UDim2.fromScale(1, 1)
	else
		local quota = s.quota or 1
		self.layerLabel.Text = layer.name .. "  " .. (s.progress or 0) .. "/" .. quota .. " ORES"
		self.depthFill.BackgroundColor3 = Colors.green
		self.depthFill.Size = UDim2.fromScale(math.clamp((s.progress or 0) / quota, 0, 1), 1)
	end

	if st.autoDrop then
		self.autoBtn.Text = app.auto and "AUTO\nON" or "AUTO\nOFF"
		self.autoRecolor(app.auto and Colors.blue or Colors.panelLight)
	else
		self.autoBtn.Text = "AUTO\nLOCKED"
		self.autoRecolor(Colors.grey)
	end
end

function UI:refreshExtras()
	local app = self.app
	local s = app.state
	local st = app.stats

	-- level
	self.levelLabel.Text = "LV " .. (s.level or 1)
	local need = s.xpNeed or 1
	self.xpFill.Size = UDim2.fromScale(math.clamp((s.xp or 0) / need, 0, 1), 1)
	self.xpLabel.Text = Format.num(s.xp or 0) .. " / " .. Format.num(need) .. " XP"

	-- auto buy toggle
	if st.autoBuy then
		self.autoBuyBtn.Text = app.autoBuy and "AUTO: ON" or "AUTO: OFF"
		self.autoBuyRecolor(app.autoBuy and Colors.blue or Colors.panelLight)
	else
		self.autoBuyBtn.Text = "AUTO BUY"
		self.autoBuyRecolor(Colors.grey)
	end

	-- skills shop + skill button levels
	local skillLv = s.skillLevels or {}
	for _, sk in Config.Skills do
		local row = self.skillRows[sk.id]
		local lvl = skillLv[sk.id] or 0
		local locked = (s.bestDepth or 0) < sk.unlock
		row.title.Text = sk.name .. "  LV" .. lvl
		if lvl >= sk.maxLevel then
			row.sub.Text = Stats.describeSkill(sk.id, lvl)
			row.btn.Text = "MAX"
			row.recolor(Colors.grey)
		else
			row.sub.Text = (locked and ("UNLOCK AT DEPTH " .. sk.unlock .. " | ") or "") .. Stats.describeSkill(sk.id, lvl) .. " > " .. Stats.describeSkill(sk.id, lvl + 1)
			local cost = Stats.skillUpgradeCost(sk.id, lvl)
			row.btn.Text = cost .. " GEM"
			row.recolor(s.gems >= cost and Colors.gem or Colors.grey)
		end
		local b = self.skillButtons[sk.id]
		if b then
			b.lvl.Text = lvl > 0 and ("LV" .. lvl) or ""
		end
	end

	-- skins
	local owned = 0
	for _, card in self.skinCards do
		local skin = card.skin
		local has = s.skins and s.skins[skin.id]
		if has then
			owned += 1
		end
		card.preview.BackgroundTransparency = has and 0.55 or 0.85
		if s.skin == skin.id then
			card.btn.Text = "EQUIPPED"
			card.recolor(Colors.blue)
			card.stroke.Color = Colors.gold
			card.req.Text = ""
		elseif has then
			card.btn.Text = "EQUIP"
			card.recolor(Colors.green)
			card.stroke.Color = Colors.outline
			card.req.Text = ""
		else
			card.stroke.Color = Colors.outline
			card.req.Text = Stats.skinRequirement(skin)
			if skin.unlock.kind == "gems" then
				card.btn.Text = skin.unlock.value .. " GEM"
				card.recolor(s.gems >= skin.unlock.value and Colors.gem or Colors.grey)
			else
				card.btn.Text = "LOCKED"
				card.recolor(Colors.grey)
			end
		end
	end
	self.skinHeader.Text = string.format("%d/%d TRAILS | COLLECTION BONUS +%d%% COINS", owned, #Config.Skins, math.floor(Config.SkinCollectionBonus * 100 * math.max(0, owned - 1) + 0.5))

	-- goals: show the next unclaimed tier of each goal line
	local claimable = 0
	for _, g in Config.Goals do
		local row = self.goalRows[g.stat]
		local current
		for _, goal in Stats.goals do
			if goal.stat == g.stat and not (s.claimed and s.claimed[goal.key]) then
				current = goal
				break
			end
		end
		row.current = current
		if current then
			local have = Stats.statValue(s, g.stat)
			local done = have >= current.goal
			row.title.Text = current.name
			row.sub.Text = current.desc .. "  (" .. Format.num(math.min(have, current.goal)) .. "/" .. Format.num(current.goal) .. ")"
			row.bar.Size = UDim2.fromScale(math.clamp(have / current.goal, 0, 1), 1)
			row.btn.Text = done and ("+" .. current.reward .. " GEM") or (current.reward .. " GEM")
			row.recolor(done and Colors.gem or Colors.grey)
			if done then
				claimable += 1
			end
		else
			row.title.Text = g.name .. " MAX"
			row.sub.Text = "ALL TIERS COMPLETE!"
			row.bar.Size = UDim2.fromScale(1, 1)
			row.btn.Text = "DONE"
			row.recolor(Colors.grey)
		end
	end
	self:setBadge("GOALS", claimable)
	self:setBadge("REBIRTH", (s.depth >= Config.Rebirth.minDepth) and 1 or 0)
end

function UI:pulseCoins()
	self.coinScale.Scale = 1.12
	TweenService:Create(self.coinScale, TweenInfo.new(0.2), { Scale = 1 }):Play()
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
