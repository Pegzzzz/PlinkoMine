-- Screens. The HUD stays quiet (coins, gems, level, zone, one "next goal" pill);
-- everything else lives in small panels opened from the icon buttons on the left.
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

local DESIGN_W, DESIGN_H = 1360, 760
local BOARD_X, BOARD_Y = 464, 20
local RIGHT_X, RIGHT_W = 916, 420
local PANEL_Y, PANEL_H = 118, 500

local UI = {}
UI.__index = UI

local TABS = {
	{ id = "shop", name = "SHOP", icon = "icon_coin" },
	{ id = "carts", name = "CARTS", icon = "icon_carts" },
	{ id = "dig", name = "DIG", icon = "icon_dig" },
	{ id = "rebirth", name = "REBIRTH", icon = "icon_rebirth" },
	{ id = "skills", name = "SKILLS", icon = "icon_skills" },
	{ id = "trails", name = "TRAILS", icon = "icon_trails" },
	{ id = "goals", name = "GOALS", icon = "icon_goals" },
	{ id = "daily", name = "DAILY", icon = "icon_daily" },
	{ id = "store", name = "STORE", icon = "icon_store" },
}

function UI.new(app)
	local self = setmetatable({
		app = app,
		pages = {},
		tabButtons = {},
		rows = {},
		cartRows = {},
		perkRows = {},
		skillRows = {},
		hotbar = {},
		trailCards = {},
		goalRows = {},
		storeRows = {},
		open = nil,
		bestCoins = 0,
	}, UI)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", {
		Name = "PlinkoMinerUI",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	self.gui = gui
	make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(18, 16, 20), Parent = gui })
	self.bgWall = Style.image({
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(128, 128),
		ImageTransparency = 0.82,
		Parent = gui,
	}, "bg_wall", C(18, 16, 20))
	self.bgWall.BackgroundTransparency = 1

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
		local v = gui.AbsoluteSize
		if v.X <= 0 then
			v = workspace.CurrentCamera.ViewportSize
		end
		scale.Scale = math.min(v.X / DESIGN_W, v.Y / DESIGN_H)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	self:buildBoard(root)
	self:buildHud(root)
	self:buildMenu(root)
	self:buildRightTop(root)
	self:buildPanel(root)
	self:buildHotbar(root)
	self:buildBanner(root)
	self:buildToast(root)
	self:buildPopup(root)
	return self
end

---------------------------------------------------------------- helpers
local function rowFrame(parent, h, order)
	return Style.slot({ Size = UDim2.new(1, -8, 0, h), LayoutOrder = order, Parent = parent })
end

local function scrolling(parent)
	local s = make("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 44),
		Size = UDim2.new(1, -16, 1, -52),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Colors.panelLight,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = parent,
	})
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = s })
	return s
end

---------------------------------------------------------------- board
function UI:buildBoard(root)
	local W, H = Config.Board.W, Config.Board.H
	Style.panel({
		Position = UDim2.fromOffset(BOARD_X - 8, BOARD_Y - 8),
		Size = UDim2.fromOffset(W + 16, H + 16),
		BackgroundColor3 = C(70, 52, 34),
		Parent = root,
	})
	self.boardFrame = make("Frame", {
		Position = UDim2.fromOffset(BOARD_X, BOARD_Y),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = C(0, 0, 0),
		Parent = root,
	})
end

---------------------------------------------------------------- left HUD
function UI:buildHud(root)
	local box = Style.panel({ Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(420, 110), Parent = root })
	Style.coin({ Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(32, 32), Parent = box })
	self.coinsLabel = label({ Position = UDim2.fromOffset(56, 12), Size = UDim2.fromOffset(240, 36), Text = "0", TextSize = 28, TextColor3 = Colors.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
	self.coinScale = make("UIScale", { Parent = self.coinsLabel })
	self.rateLabel = label({ Position = UDim2.fromOffset(250, 18), Size = UDim2.fromOffset(160, 24), Text = "", TextSize = 10, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Right, Parent = box })
	self.gemIcon = Style.gem({ Position = UDim2.fromOffset(16, 56), Size = UDim2.fromOffset(24, 24), Parent = box })
	self.gemsLabel = label({ Position = UDim2.fromOffset(56, 54), Size = UDim2.fromOffset(160, 28), Text = "0", TextSize = 18, TextColor3 = Colors.gem, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
	-- level + xp
	self.levelLabel = label({ Position = UDim2.fromOffset(230, 56), Size = UDim2.fromOffset(176, 14), Text = "LV 1", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, Parent = box })
	local xpBack = Style.slot({ Position = UDim2.fromOffset(14, 88), Size = UDim2.fromOffset(392, 12), Parent = box })
	self.xpFill = make("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(0, 0, 1, -4), BackgroundColor3 = Colors.xp, Parent = xpBack })
end

function UI:pulseCoins()
	self.coinScale.Scale = 1.08
	TweenService:Create(self.coinScale, TweenInfo.new(0.18), { Scale = 1 }):Play()
end

---------------------------------------------------------------- menu buttons
function UI:buildMenu(root)
	local grid = make("Frame", { Position = UDim2.fromOffset(20, 146), Size = UDim2.fromOffset(420, 300), BackgroundTransparency = 1, Parent = root })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(76, 82), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for i, tab in TABS do
		local btn, recolor = Style.button({ Text = "", LayoutOrder = i, Color = Colors.panel, Parent = grid }, function()
			self:toggle(tab.id)
		end)
		Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(40, 40), Parent = btn }, tab.icon, Colors.gold)
		label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 14), Text = tab.name, TextSize = 9, Parent = btn })
		local badge = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Colors.red, Visible = false, ZIndex = 3, Parent = btn })
		label({ Size = UDim2.fromScale(1, 1), Text = "!", TextSize = 10, ZIndex = 4, Parent = badge })
		self.tabButtons[tab.id] = { btn = btn, recolor = recolor, badge = badge }
	end
	-- drop help under the menu (only until you get auto drop)
	self.hint = label({
		Position = UDim2.fromOffset(20, 640),
		Size = UDim2.fromOffset(420, 90),
		Text = "CLICK THE BOARD TO DROP A PICKAXE\nEVERY HIT DROPS AN ORE NUGGET\nTAP A CART TO UPGRADE IT",
		TextSize = 10,
		TextColor3 = Colors.textDim,
		TextWrapped = true,
		Parent = root,
	})
end

---------------------------------------------------------------- right top: zone + next goal
function UI:buildRightTop(root)
	local box = Style.panel({ Position = UDim2.fromOffset(RIGHT_X, 20), Size = UDim2.fromOffset(RIGHT_W, 88), Parent = root })
	self.zoneLabel = label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 20), Text = "ZONE 1", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
	self.pickLabel = label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 20), Text = "", TextSize = 10, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Right, Parent = box })
	-- next goal pill (tap to open the panel that finishes it)
	local pill = make("TextButton", { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 40), Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, Parent = box })
	Style.stroke(pill, 2)
	self.goalIcon = Style.image({ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(28, 28), Parent = pill }, "icon_goals", Colors.gold)
	self.goalText = label({ Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -50, 0, 16), Text = "", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = pill })
	local barBack = make("Frame", { Position = UDim2.fromOffset(42, 24), Size = UDim2.new(1, -50, 0, 10), BackgroundColor3 = C(20, 20, 24), Parent = pill })
	self.goalFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gold, Parent = barBack })
	pill.Activated:Connect(function()
		if self.goal and self.goal.tab then
			self:show(self.goal.tab)
		end
	end)
end

-- What should the player do next? First unmet rule wins.
function UI:computeGoal()
	local st = self.app.state
	local stats = self.app.stats
	local coins = st.coins
	-- pickaxe too weak for ores on the board
	local hard = false
	for i = 1, Mine.pegCount do
		local ore = Mine.oreFor(st.seed, i, stats.veins, stats.prospect, st.zone)
		if not Mine.canMine(ore, stats.pickTier) then
			hard = true
			break
		end
	end
	local pickCost = Stats.nextPickaxeCost(stats.pickTier)
	if st.digging then
		return { text = "SMASH THE GOLEM!", have = (st.golemMax or 1) - (st.golemHp or 0), need = math.max(1, st.golemMax or 1), icon = "golem", tab = "dig" }
	end
	if st.zone >= Config.Rebirth.minZone and (st.rebirths or 0) == 0 then
		return { text = "REBIRTH FOR +" .. Config.rebirthGems(st.zone, st.runCoins) .. " GEMS", have = 1, need = 1, icon = "icon_rebirth", tab = "rebirth" }
	end
	if hard and pickCost then
		return { text = Stats.pickaxe(stats.pickTier + 1).name .. " PICKAXE", have = coins, need = pickCost, icon = Stats.pickaxeImage(stats.pickTier + 1), tab = "shop" }
	end
	if (st.upgrades.durability or 0) < 2 then
		return { text = "UPGRADE DURABILITY", have = coins, need = Stats.upgradeCost("durability", st.upgrades.durability or 0), icon = "pick_iron", tab = "shop" }
	end
	local nxt = Config.Zones[st.zone + 1]
	if nxt then
		return { text = "DIG TO " .. nxt.name, have = coins, need = nxt.digCost, icon = "icon_dig", tab = "dig" }
	end
	return { text = "REBIRTH FOR +" .. Config.rebirthGems(st.zone, st.runCoins) .. " GEMS", have = 1, need = 1, icon = "icon_rebirth", tab = "rebirth" }
end

function UI:refreshGoal()
	local g = self:computeGoal()
	self.goal = g
	self.goalText.Text = g.need > 1 and (g.text .. "  " .. Format.num(math.min(g.have, g.need)) .. "/" .. Format.num(g.need)) or g.text
	self.goalFill.Size = UDim2.fromScale(math.clamp(g.have / g.need, 0, 1), 1)
	self.goalFill.BackgroundColor3 = g.have >= g.need and Colors.xp or Colors.gold
	Style.setImage(self.goalIcon, g.icon, Colors.gold)
end

---------------------------------------------------------------- panel
function UI:buildPanel(root)
	local panel = Style.panel({ Position = UDim2.fromOffset(RIGHT_X, PANEL_Y), Size = UDim2.fromOffset(RIGHT_W, PANEL_H), Visible = false, ZIndex = 1, Parent = root })
	self.panel = panel
	self.panelScale = make("UIScale", { Parent = panel })
	self.panelTitle = label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -60, 0, 24), Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(28, 28), Text = "X", TextSize = 12, Color = Colors.red, Parent = panel }, function()
		self:close()
	end)
	self.pageHolder = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = panel })
	self:buildShop()
	self:buildCarts()
	self:buildDig()
	self:buildRebirth()
	self:buildSkills()
	self:buildTrails()
	self:buildGoals()
	self:buildDaily()
	self:buildStore()
end

function UI:page(id)
	local p = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = self.pageHolder })
	self.pages[id] = p
	return p
end

function UI:show(id)
	for pid, p in self.pages do
		p.Visible = pid == id
	end
	for tid, t in self.tabButtons do
		t.recolor(tid == id and Colors.panelLight or Colors.panel)
	end
	for _, tab in TABS do
		if tab.id == id then
			self.panelTitle.Text = tab.name
		end
	end
	local was = self.open
	self.open = id
	self.panel.Visible = true
	if not was then
		self.panelScale.Scale = 0.6
		TweenService:Create(self.panelScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	self:refresh()
end

function UI:close()
	self.open = nil
	self.panel.Visible = false
	for _, t in self.tabButtons do
		t.recolor(Colors.panel)
	end
end

function UI:toggle(id)
	if self.open == id then
		self:close()
	else
		self:show(id)
	end
end

---------------------------------------------------------------- shop
function UI:buildShop()
	local p = self:page("shop")
	local top = make("Frame", { Position = UDim2.fromOffset(150, 8), Size = UDim2.fromOffset(220, 28), BackgroundTransparency = 1, Parent = p })
	self.modeBtn = Style.button({ Size = UDim2.fromOffset(80, 28), Text = "BUY x1", TextSize = 9, Color = Colors.blue, Parent = top }, function()
		self.app.buyMode = self.app.buyMode == "max" and "one" or "max"
		self:refresh()
	end)
	self.autoBuyBtn, self.autoBuyRecolor = Style.button({ Position = UDim2.fromOffset(88, 0), Size = UDim2.fromOffset(124, 28), Text = "AUTO BUY", TextSize = 9, Color = Colors.grey, Parent = top }, function()
		self.app:toggleAutoBuy()
	end)
	local s = scrolling(p)
	-- pickaxe tier card
	local card = rowFrame(s, 64, 0)
	self.pickNow = Style.image({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(48, 48), Parent = card }, "pick_wooden", Colors.gold)
	self.pickName = label({ Position = UDim2.fromOffset(64, 8), Size = UDim2.fromOffset(200, 16), Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
	self.pickDesc = label({ Position = UDim2.fromOffset(64, 28), Size = UDim2.fromOffset(190, 28), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
	self.pickBtn, self.pickRecolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(110, 44), Text = "", TextSize = 10, Parent = card }, function()
		self.app:buyPick()
	end)
	for i, u in Config.Upgrades do
		local row = rowFrame(s, 50, i)
		Style.image({ Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(32, 32), Parent = row }, u.icon, Colors.gold)
		local name = label({ Position = UDim2.fromOffset(48, 6), Size = UDim2.fromOffset(210, 14), Text = u.name, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local desc = label({ Position = UDim2.fromOffset(48, 22), Size = UDim2.fromOffset(210, 12), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local val = label({ Position = UDim2.fromOffset(48, 35), Size = UDim2.fromOffset(210, 12), Text = "", TextSize = 8, TextColor3 = Colors.xp, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(110, 36), Text = "", TextSize = 10, Parent = row }, function()
			self.app:buyUpgrade(u.id)
		end)
		self.rows[u.id] = { row = row, name = name, desc = desc, val = val, btn = btn, recolor = recolor }
	end
end

function UI:refreshShop()
	local st = self.app.state
	local coins = st.coins
	self.modeBtn.Text = self.app.buyMode == "max" and "BUY MAX" or "BUY x1"
	self.autoBuyBtn.Text = self.app.stats.autoBuy and (self.app.autoBuy and "AUTO BUY: ON" or "AUTO BUY: OFF") or "AUTO BUY (LOCKED)"
	self.autoBuyRecolor(self.app.autoBuy and Colors.green or Colors.grey)
	-- pickaxe
	local tier = st.pick or 0
	local now = Stats.pickaxe(tier)
	Style.setImage(self.pickNow, Stats.pickaxeImage(tier), Colors.gold)
	local cost = Stats.nextPickaxeCost(tier)
	self.pickName.Text = now.name .. " PICKAXE"
	if cost then
		local nxt = Stats.pickaxe(tier + 1)
		local unlocks = {}
		for _, ore in Config.Ores do
			if ore.hard == tier + 1 then
				table.insert(unlocks, string.upper(ore.name))
			end
		end
		self.pickDesc.Text = "NEXT: " .. nxt.name .. "\nMINES " .. table.concat(unlocks, ", ")
		self.pickBtn.Text = "UPGRADE\n" .. Format.num(cost)
		self.pickRecolor(coins >= cost and Colors.green or Colors.grey)
	else
		self.pickDesc.Text = "THE BEST PICKAXE THERE IS"
		self.pickBtn.Text = "MAX"
		self.pickRecolor(Colors.grey)
	end
	for _, u in Config.Upgrades do
		local r = self.rows[u.id]
		local lvl = st.upgrades[u.id] or 0
		-- reveal upgrades as they become relevant
		r.row.Visible = lvl > 0 or self.bestCoins >= u.baseCost * 0.4
		r.desc.Text = u.desc
		r.val.Text = "LV " .. lvl .. "  " .. Stats.describeUpgrade(u.id, lvl)
		if lvl >= u.max then
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			local c = Stats.upgradeCost(u.id, lvl)
			r.btn.Text = Format.num(c)
			r.recolor(coins >= c and Colors.green or Colors.grey)
		end
	end
end

---------------------------------------------------------------- carts
function UI:buildCarts()
	local p = self:page("carts")
	label({ Position = UDim2.fromOffset(110, 12), Size = UDim2.fromOffset(250, 20), Text = "EDGE CARTS GROW FASTEST", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Right, Parent = p })
	local s = scrolling(p)
	for k = 1, Config.Board.Carts do
		local row = rowFrame(s, 44, k)
		Style.image({ Position = UDim2.fromOffset(6, 8), Size = UDim2.fromOffset(42, 28), Parent = row }, "cart_wood", C(170, 110, 50))
		local name = label({ Position = UDim2.fromOffset(56, 6), Size = UDim2.fromOffset(200, 14), Text = "CART " .. k, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local val = label({ Position = UDim2.fromOffset(56, 24), Size = UDim2.fromOffset(200, 12), Text = "", TextSize = 8, TextColor3 = Colors.xp, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(110, 32), Text = "", TextSize = 10, Parent = row }, function()
			self.app:buyCart(k)
		end)
		self.cartRows[k] = { row = row, name = name, val = val, btn = btn, recolor = recolor }
	end
end

function UI:refreshCarts()
	local st = self.app.state
	local perk = self.app.stats.cartPerk or 0
	for k, r in self.cartRows do
		local lvl = st.carts[k] or 0
		local now = Stats.cartMult(k, lvl, perk)
		if lvl >= Config.Carts.max then
			r.val.Text = string.format("LV %d  x%.3g", lvl, now)
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			local nxt = Stats.cartMult(k, lvl + 1, perk)
			r.val.Text = string.format("LV %d  x%.3g > x%.3g", lvl, now, nxt)
			local c = Stats.cartCost(k, lvl)
			r.btn.Text = Format.num(c)
			r.recolor(st.coins >= c and Colors.green or Colors.grey)
		end
	end
end

---------------------------------------------------------------- dig
function UI:buildDig()
	local p = self:page("dig")
	local box = Style.slot({ Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 1, -60), Parent = p })
	self.digTitle = label({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 20), Text = "", TextSize = 14, TextColor3 = Colors.gold, Parent = box })
	self.digBody = label({ Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 70), Text = "", TextSize = 9, TextWrapped = true, TextColor3 = Colors.textDim, Parent = box })
	self.digOres = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 130), Size = UDim2.fromOffset(340, 40), BackgroundTransparency = 1, Parent = box })
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = self.digOres })
	self.digOreIcons = {}
	for i = 1, 6 do
		self.digOreIcons[i] = Style.image({ Size = UDim2.fromOffset(36, 36), LayoutOrder = i, Visible = false, Parent = self.digOres }, "ore_stone", Colors.grey)
	end
	self.golemImg = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 190), Size = UDim2.fromOffset(96, 96), Parent = box }, "golem", C(110, 100, 120))
	self.digBtn, self.digRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(240, 56), Text = "", TextSize = 12 }, function()
		self.app:dig()
	end)
	self.digBtn.Parent = box
end

function UI:refreshDig()
	local st = self.app.state
	local nxt = Config.Zones[st.zone + 1]
	if not nxt then
		self.digTitle.Text = "DEEPEST ZONE!"
		self.digBody.Text = "YOU REACHED THE BOTTOM OF THE WORLD. REBIRTH TO GO AGAIN, STRONGER."
		self.digBtn.Text = "MAXED"
		self.digRecolor(Colors.grey)
		self.digOres.Visible = false
		return
	end
	self.digOres.Visible = true
	self.digTitle.Text = "NEXT: " .. nxt.name
	if st.digging then
		self.digBody.Text = "A ROCK GOLEM BLOCKS THE WAY! HIT IT WITH PICKAXES. BETTER PICKAXES HIT HARDER.\nHP " .. Format.num(st.golemHp or 0) .. " / " .. Format.num(st.golemMax or 0)
		self.digBtn.Text = "SMASH THE GOLEM!"
		self.digRecolor(Colors.grey)
	else
		self.digBody.Text = "ORES WORTH x" .. Format.num(nxt.mult) .. ". NEW ORES CAN GROW.\nA GOLEM GUARDS THE WAY (" .. Format.num(nxt.golemHp) .. " HP)."
		self.digBtn.Text = "DIG DEEPER\n" .. Format.num(nxt.digCost)
		self.digRecolor(st.coins >= nxt.digCost and Colors.green or Colors.grey)
	end
	-- ores you can find there
	local cur = Mine.zone(st.zone).maxOre
	local n = 0
	for idx = 2, nxt.maxOre do
		if idx > math.max(1, nxt.maxOre - 6) then
			n += 1
			local ore = Config.Ores[idx]
			local icon = self.digOreIcons[n]
			if icon then
				icon.Visible = true
				Style.setImage(icon, "ore_" .. ore.id, ore.color)
				icon.ImageTransparency = idx > cur and 0 or 0.5
			end
		end
	end
	for i = n + 1, #self.digOreIcons do
		self.digOreIcons[i].Visible = false
	end
end

---------------------------------------------------------------- rebirth
function UI:buildRebirth()
	local p = self:page("rebirth")
	local s = scrolling(p)
	local card = rowFrame(s, 120, 0)
	self.rebirthInfo = label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 54), Text = "", TextSize = 9, TextWrapped = true, Parent = card })
	self.rebirthBtn, self.rebirthRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(240, 44), Text = "REBIRTH", TextSize = 12, Color = Colors.purple, Parent = card }, function()
		self.app:rebirth()
	end)
	label({ Size = UDim2.new(1, -8, 0, 22), Text = "GEM PERKS (KEPT FOREVER)", TextSize = 10, TextColor3 = Colors.gem, LayoutOrder = 1, Parent = s })
	for i, pk in Config.Perks do
		local row = rowFrame(s, 46, 1 + i)
		Style.image({ Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(32, 32), Parent = row }, pk.icon, Colors.gem)
		label({ Position = UDim2.fromOffset(48, 6), Size = UDim2.fromOffset(210, 14), Text = pk.name, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local desc = label({ Position = UDim2.fromOffset(48, 24), Size = UDim2.fromOffset(210, 12), Text = pk.desc, TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(100, 32), Text = "", TextSize = 10, Parent = row }, function()
			self.app:buyPerk(pk.id)
		end)
		self.perkRows[pk.id] = { desc = desc, btn = btn, recolor = recolor }
	end
end

function UI:refreshRebirth()
	local st = self.app.state
	local can = st.zone >= Config.Rebirth.minZone
	local gems = Config.rebirthGems(st.zone, st.runCoins)
	if can then
		self.rebirthInfo.Text = "START OVER FOR +" .. gems .. " GEMS AND x" .. string.format("%.2f", 1 + 0.5 * ((st.rebirths or 0) + 1) ^ 0.7) .. " COINS FOREVER.\nGEMS GROW WITH COINS EARNED THIS RUN (" .. Format.num(st.runCoins or 0) .. ")."
		self.rebirthRecolor(Colors.purple)
	else
		self.rebirthInfo.Text = "REACH ZONE " .. Config.Rebirth.minZone .. " (" .. Config.Zones[Config.Rebirth.minZone].name .. ") TO REBIRTH.\nRESETS COINS, UPGRADES, CARTS, PICKAXE AND ZONE. KEEPS GEMS, PERKS, SKILLS, TRAILS."
		self.rebirthRecolor(Colors.grey)
	end
	for _, pk in Config.Perks do
		local r = self.perkRows[pk.id]
		local lvl = st.perks[pk.id] or 0
		if lvl >= pk.max then
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			local c = Stats.perkCost(pk.id, lvl)
			r.btn.Text = c .. " GEMS"
			r.recolor(st.gems >= c and Colors.gem or Colors.grey)
		end
		r.desc.Text = pk.desc .. (lvl > 0 and ("  (LV " .. lvl .. ")") or "")
	end
end

---------------------------------------------------------------- skills
function UI:buildSkills()
	local p = self:page("skills")
	local s = scrolling(p)
	for i, sk in Config.Skills do
		local row = rowFrame(s, 56, i)
		Style.image({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(40, 40), Parent = row }, "skill_" .. sk.id, sk.color)
		label({ Position = UDim2.fromOffset(56, 6), Size = UDim2.fromOffset(200, 14), Text = sk.name .. "  [" .. i .. "]", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local desc = label({ Position = UDim2.fromOffset(56, 24), Size = UDim2.fromOffset(200, 12), Text = sk.desc, TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local val = label({ Position = UDim2.fromOffset(56, 38), Size = UDim2.fromOffset(200, 12), Text = "", TextSize = 8, TextColor3 = Colors.xp, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(100, 34), Text = "", TextSize = 10, Parent = row }, function()
			self.app:upgradeSkill(sk.id)
		end)
		self.skillRows[sk.id] = { desc = desc, val = val, btn = btn, recolor = recolor }
	end
end

function UI:refreshSkills()
	local st = self.app.state
	for _, sk in Config.Skills do
		local r = self.skillRows[sk.id]
		local lvl = (st.skillLevels or {})[sk.id] or 0
		if (st.bestZone or 1) < sk.unlock then
			r.val.Text = "UNLOCKS IN ZONE " .. sk.unlock
			r.btn.Text = "LOCKED"
			r.recolor(Colors.grey)
		elseif lvl >= sk.maxLevel then
			r.val.Text = "LV " .. lvl .. "  " .. Stats.describeSkill(sk.id, lvl)
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			r.val.Text = "LV " .. lvl .. "  " .. Stats.describeSkill(sk.id, lvl) .. " > " .. Stats.describeSkill(sk.id, lvl + 1)
			local c = Stats.skillUpgradeCost(sk.id, lvl)
			r.btn.Text = c .. " GEMS"
			r.recolor(st.gems >= c and Colors.gem or Colors.grey)
		end
	end
end

---------------------------------------------------------------- trails
function UI:buildTrails()
	local p = self:page("trails")
	local s = make("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 44),
		Size = UDim2.new(1, -16, 1, -52),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = p,
	})
	make("UIGridLayout", { CellSize = UDim2.fromOffset(122, 96), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	label({ Position = UDim2.fromOffset(110, 12), Size = UDim2.fromOffset(250, 20), Text = "+3% COINS PER TRAIL OWNED", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Right, Parent = p })
	for i, skin in Config.Skins do
		local btn = make("TextButton", { Text = "", LayoutOrder = i, AutoButtonColor = false, BackgroundColor3 = Colors.slot, Parent = s })
		local stroke = Style.stroke(btn, 2)
		-- preview: a little pickaxe with dots of the trail colour behind it
		for d = 1, 4 do
			make("Frame", { Position = UDim2.fromOffset(20 + d * 8, 40 - d * 5), Size = UDim2.fromOffset(6 - d, 6 - d), BackgroundColor3 = skin.trailColor, BackgroundTransparency = d * 0.15, Parent = btn })
		end
		Style.image({ Position = UDim2.fromOffset(54, 10), Size = UDim2.fromOffset(32, 32), Parent = btn }, "pick_iron", Colors.gold)
		label({ Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 14), Text = skin.name, TextSize = 9, TextColor3 = skin.trailColor, Parent = btn })
		local req = label({ Position = UDim2.fromOffset(4, 70), Size = UDim2.new(1, -8, 0, 16), Text = "", TextSize = 7, TextColor3 = Colors.textDim, Parent = btn })
		btn.Activated:Connect(function()
			self.app:chooseSkin(skin.id)
		end)
		self.trailCards[skin.id] = { btn = btn, stroke = stroke, req = req }
	end
end

function UI:refreshTrails()
	local st = self.app.state
	for _, skin in Config.Skins do
		local c = self.trailCards[skin.id]
		local owned = st.skins[skin.id]
		local equipped = st.skin == skin.id
		c.stroke.Color = equipped and Colors.gold or Colors.outline
		c.stroke.Thickness = equipped and 3 or 2
		if equipped then
			c.req.Text = "EQUIPPED"
		elseif owned then
			c.req.Text = "TAP TO USE"
		else
			c.req.Text = Stats.skinRequirement(skin)
		end
		c.req.TextColor3 = owned and Colors.xp or Colors.textDim
	end
end

---------------------------------------------------------------- goals
function UI:buildGoals()
	local p = self:page("goals")
	local s = scrolling(p)
	for i, g in Stats.goals do
		local row = rowFrame(s, 44, i)
		label({ Position = UDim2.fromOffset(10, 5), Size = UDim2.fromOffset(250, 14), Text = g.name, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		label({ Position = UDim2.fromOffset(10, 20), Size = UDim2.fromOffset(250, 10), Text = g.desc, TextSize = 7, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local back = make("Frame", { Position = UDim2.fromOffset(10, 33), Size = UDim2.fromOffset(250, 6), BackgroundColor3 = C(20, 20, 24), Parent = row })
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gold, Parent = back })
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(100, 32), Text = "", TextSize = 9, Parent = row }, function()
			self.app:claimGoal(g.key)
		end)
		self.goalRows[g.key] = { row = row, fill = fill, btn = btn, recolor = recolor, goal = g }
	end
end

function UI:claimableGoals()
	local st = self.app.state
	local n = 0
	for _, g in Stats.goals do
		if not st.claimed[g.key] and Stats.statValue(st, g.stat) >= g.goal then
			n += 1
		end
	end
	return n
end

function UI:refreshGoals()
	local st = self.app.state
	for key, r in self.goalRows do
		local g = r.goal
		local v = Stats.statValue(st, g.stat)
		local done = v >= g.goal
		local claimed = st.claimed[key]
		r.fill.Size = UDim2.fromScale(math.clamp(v / g.goal, 0, 1), 1)
		r.fill.BackgroundColor3 = done and Colors.xp or Colors.gold
		if claimed then
			r.btn.Text = "DONE"
			r.recolor(Colors.grey)
			r.row.LayoutOrder = 10000 + g.tier
		elseif done then
			r.btn.Text = "+" .. g.reward .. " GEMS"
			r.recolor(Colors.gem)
			r.row.LayoutOrder = g.tier
		else
			r.btn.Text = Format.num(v) .. "/" .. Format.num(g.goal)
			r.recolor(Colors.panel)
			r.row.LayoutOrder = 1000 + g.tier
		end
	end
end

---------------------------------------------------------------- daily
function UI:buildDaily()
	local p = self:page("daily")
	label({ Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -24, 0, 30), Text = "COME BACK EVERY DAY! MISSING ONE DAY KEEPS YOUR STREAK.", TextSize = 8, TextWrapped = true, TextColor3 = Colors.textDim, Parent = p })
	local grid = make("Frame", { Position = UDim2.fromOffset(16, 92), Size = UDim2.new(1, -32, 0, 200), BackgroundTransparency = 1, Parent = p })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(88, 90), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	self.dayCells = {}
	for d = 1, 7 do
		local cell = Style.slot({ LayoutOrder = d, Parent = grid })
		label({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 12), Text = "DAY " .. d, TextSize = 9, Parent = cell })
		Style.gem({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(32, 32), Parent = cell })
		local amt = label({ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 14), Text = "", TextSize = 10, TextColor3 = Colors.gem, Parent = cell })
		self.dayCells[d] = { cell = cell, amt = amt }
	end
	self.dailyBtn, self.dailyRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(240, 52), Text = "CLAIM", TextSize = 12, Color = Colors.gem, Parent = p }, function()
		self.app:claimDaily()
	end)
end

function UI:refreshDaily()
	local st = self.app.state
	local streak = st.dailyStreak or 0
	local nextDay = st.dailyReady and streak + 1 or streak
	local base = math.max(0, math.floor((nextDay - 1) / 7) * 7)
	for d = 1, 7 do
		local c = self.dayCells[d]
		local dayNum = base + d
		c.amt.Text = "+" .. Stats.dailyGems(dayNum)
		c.cell.BackgroundColor3 = (dayNum <= streak) and C(50, 90, 50) or (dayNum == nextDay and st.dailyReady) and C(110, 80, 30) or Colors.slot
	end
	if st.dailyReady then
		self.dailyBtn.Text = "CLAIM DAY " .. nextDay
		self.dailyRecolor(Colors.gem)
	else
		self.dailyBtn.Text = "COME BACK TOMORROW"
		self.dailyRecolor(Colors.grey)
	end
end

---------------------------------------------------------------- store
function UI:buildStore()
	local p = self:page("store")
	local s = scrolling(p)
	local order = 0
	local function add(item, isPass)
		order += 1
		local row = rowFrame(s, 46, order)
		label({ Position = UDim2.fromOffset(10, 7), Size = UDim2.fromOffset(250, 14), Text = item.name, TextSize = 10, TextColor3 = isPass and Colors.gold or Colors.gem, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		label({ Position = UDim2.fromOffset(10, 25), Size = UDim2.fromOffset(250, 12), Text = item.desc, TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(100, 32), Text = item.id == 0 and "SOON" or "BUY", TextSize = 10, Color = item.id == 0 and Colors.grey or Colors.green, Parent = row }, function()
			if item.id == 0 then
				return
			end
			if isPass then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.id)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.id)
			end
		end)
		table.insert(self.storeRows, { item = item, isPass = isPass, btn = btn, recolor = recolor })
	end
	label({ Size = UDim2.new(1, -8, 0, 20), Text = "GAME PASSES", TextSize = 10, LayoutOrder = 0, Parent = s })
	for _, gp in Config.GamePasses do
		add(gp, true)
	end
	order += 1
	label({ Size = UDim2.new(1, -8, 0, 20), Text = "BOOSTS", TextSize = 10, LayoutOrder = order, Parent = s })
	for _, pr in Config.Products do
		add(pr, false)
	end
end

function UI:refreshStore()
	local passes = self.app.state.passes or {}
	for _, r in self.storeRows do
		if r.isPass and passes[r.item.key] then
			r.btn.Text = "OWNED"
			r.recolor(Colors.grey)
		end
	end
end

---------------------------------------------------------------- hotbar
function UI:buildHotbar(root)
	local bar = Style.panel({ Position = UDim2.fromOffset(RIGHT_X, 640), Size = UDim2.fromOffset(RIGHT_W, 100), Parent = root })
	self.autoBtn, self.autoRecolor = Style.button({ Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(72, 72), Text = "AUTO\nOFF", TextSize = 10, Color = Colors.grey, Parent = bar }, function()
		self.app:toggleAuto()
	end)
	for i, sk in Config.Skills do
		local slot = make("TextButton", { Position = UDim2.fromOffset(96 + (i - 1) * 80, 14), Size = UDim2.fromOffset(72, 72), Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, Parent = bar })
		Style.stroke(slot, 2)
		local icon = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(44, 44), Parent = slot }, "skill_" .. sk.id, sk.color)
		local cd = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.4, ZIndex = 2, Parent = slot })
		local key = label({ Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(12, 12), Text = tostring(i), TextSize = 9, ZIndex = 3, Parent = slot })
		local txt = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, 0, 0, 12), Text = "", TextSize = 8, ZIndex = 3, Parent = slot })
		slot.Activated:Connect(function()
			task.spawn(self.app.useSkill, self.app, sk.id)
		end)
		self.hotbar[sk.id] = { slot = slot, icon = icon, cd = cd, key = key, txt = txt }
	end
end

function UI:refreshHotbar()
	local app = self.app
	local st = app.state
	self.autoBtn.Text = app.stats.autoDrop and (app.auto and "AUTO\nON" or "AUTO\nOFF") or "AUTO\nZONE 2"
	self.autoRecolor(app.auto and Colors.green or Colors.grey)
	for _, sk in Config.Skills do
		local h = self.hotbar[sk.id]
		local locked = (st.bestZone or 1) < sk.unlock
		h.icon.ImageTransparency = locked and 0.7 or 0
		if locked then
			h.txt.Text = "ZONE " .. sk.unlock
			h.cd.Size = UDim2.fromScale(1, 1)
		else
			local rem = app:skillRemaining(sk.id)
			local total = app.skillTotal[sk.id] or sk.cooldown
			h.cd.Size = UDim2.fromScale(1, math.clamp(rem / math.max(total, 0.01), 0, 1))
			h.txt.Text = rem > 0 and (math.ceil(rem) .. "s") or "READY"
			h.txt.TextColor3 = rem > 0 and Colors.textDim or Colors.xp
		end
	end
end

---------------------------------------------------------------- banner, toast, popup
function UI:buildBanner(root)
	self.banner = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(BOARD_X + Config.Board.W / 2, 220),
		Size = UDim2.fromOffset(600, 40),
		Text = "",
		TextSize = 22,
		TextStrokeTransparency = 0,
		ZIndex = 20,
		Parent = root,
	})
	self.bannerScale = make("UIScale", { Parent = self.banner })
	self.bannerTime = 0
end

function UI:showBanner(text, color)
	self.banner.Text = text
	self.banner.TextColor3 = color or Colors.gold
	self.banner.TextTransparency = 0
	self.banner.TextStrokeTransparency = 0
	self.bannerTime = 2.2
	self.bannerScale.Scale = 1.5
	TweenService:Create(self.bannerScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UI:buildToast(root)
	self.toastBox = Style.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(BOARD_X + Config.Board.W / 2, BOARD_Y + Config.Board.H - 70),
		Size = UDim2.fromOffset(360, 30),
		BackgroundColor3 = C(90, 30, 30),
		Visible = false,
		ZIndex = 20,
		Parent = root,
	})
	self.toastText = label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 10, ZIndex = 21, Parent = self.toastBox })
	self.toastTime = 0
end

-- short error / info line near the bottom of the board
function UI:toast(text, color)
	self.toastText.Text = text
	self.toastBox.BackgroundColor3 = color or C(90, 30, 30)
	self.toastBox.Visible = true
	self.toastTime = 2
end

function UI:buildPopup(root)
	local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30, Parent = self.gui })
	local box = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 230), ZIndex = 31, Parent = shade })
	local sc = make("UIScale", { Parent = box })
	self.popupTitle = label({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 24), Text = "", TextSize = 18, TextColor3 = Colors.gold, ZIndex = 32, Parent = box })
	self.popupBody = label({ Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -40, 0, 90), Text = "", TextSize = 10, TextWrapped = true, ZIndex = 32, Parent = box })
	local btn = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(200, 44), Text = "OK", TextSize = 12, ZIndex = 32, Parent = box }, function()
		shade.Visible = false
		if self.popupAction then
			local f = self.popupAction
			self.popupAction = nil
			f()
		end
	end)
	self.popupBtn = btn
	self.popup = shade
	self.popupScale = sc
end

function UI:showPopup(title, body, button, action)
	self.popupTitle.Text = title
	self.popupBody.Text = body
	self.popupBtn.Text = button or "OK"
	self.popupAction = action
	self.popup.Visible = true
	self.popupScale.Scale = 0.6
	TweenService:Create(self.popupScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

---------------------------------------------------------------- refresh
function UI:refresh()
	local app = self.app
	local st = app.state
	self.bestCoins = math.max(self.bestCoins, st.coins)
	self.coinsLabel.Text = Format.num(st.coins)
	self.rateLabel.Text = (st.cpm or 0) > 0 and ("+" .. Format.num(st.cpm) .. "/MIN") or ""
	self.gemsLabel.Text = Format.num(st.gems)
	-- gems appear once you have any
	local showGems = (st.gems or 0) > 0 or (st.rebirths or 0) > 0
	self.gemIcon.Visible = showGems
	self.gemsLabel.Visible = showGems
	self.levelLabel.Text = "LV " .. st.level .. "  " .. Format.num(st.xp) .. "/" .. Format.num(st.xpNeed)
	self.xpFill.Size = UDim2.new(math.clamp(st.xp / math.max(1, st.xpNeed), 0, 1), -4, 1, -4)
	local z = Mine.zone(st.zone)
	self.zoneLabel.Text = "ZONE " .. st.zone .. ": " .. z.name
	self.zoneLabel.TextColor3 = Style.lighten(z.tint, 0.4)
	self.pickLabel.Text = Stats.pickaxe(st.pick).name .. " PICK"
	self.hint.Visible = not app.stats.autoDrop

	-- badges: one reason each, only when you can act
	local badges = {}
	local coins = st.coins
	local pc = Stats.nextPickaxeCost(st.pick)
	badges.shop = (pc ~= nil and coins >= pc)
	for _, u in Config.Upgrades do
		local lvl = st.upgrades[u.id] or 0
		if lvl < u.max and coins >= Stats.upgradeCost(u.id, lvl) and (lvl > 0 or self.bestCoins >= u.baseCost * 0.4) then
			badges.shop = true
		end
	end
	for k = 1, Config.Board.Carts do
		if coins >= Stats.cartCost(k, st.carts[k] or 0) and (st.carts[k] or 0) < Config.Carts.max then
			badges.carts = true
		end
	end
	local nxt = Config.Zones[st.zone + 1]
	badges.dig = nxt ~= nil and not st.digging and coins >= nxt.digCost
	badges.rebirth = st.zone >= Config.Rebirth.minZone
	badges.goals = self:claimableGoals() > 0
	badges.daily = st.dailyReady == true
	for id, t in self.tabButtons do
		t.badge.Visible = badges[id] == true
	end

	self:refreshGoal()
	self:refreshHotbar()
	local open = self.open
	if open == "shop" then
		self:refreshShop()
	elseif open == "carts" then
		self:refreshCarts()
	elseif open == "dig" then
		self:refreshDig()
	elseif open == "rebirth" then
		self:refreshRebirth()
	elseif open == "skills" then
		self:refreshSkills()
	elseif open == "trails" then
		self:refreshTrails()
	elseif open == "goals" then
		self:refreshGoals()
	elseif open == "daily" then
		self:refreshDaily()
	elseif open == "store" then
		self:refreshStore()
	end
end

function UI:tick(clock)
	local dt = clock - (self.lastClock or clock)
	self.lastClock = clock
	if self.bannerTime > 0 then
		self.bannerTime -= dt
		if self.bannerTime < 0.5 then
			local a = 1 - math.max(0, self.bannerTime) / 0.5
			self.banner.TextTransparency = a
			self.banner.TextStrokeTransparency = a
		end
	end
	if self.toastTime > 0 then
		self.toastTime -= dt
		if self.toastTime <= 0 then
			self.toastBox.Visible = false
		end
	end
	self.hotT = (self.hotT or 0) - dt
	if self.hotT <= 0 then
		self.hotT = 0.2
		self:refreshHotbar()
	end
end

return UI
