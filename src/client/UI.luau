-- Screens. The board sits in the middle, big. Both sides hold foldable menus:
-- tap a header to open or close it. Several can be open at once.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Mine = require(Shared.Mine)
local Style = require(script.Parent.Style)
local Glyph = require(script.Parent.Glyph)
local World = require(script.Parent.World)

local make = Style.make
local label = Style.label
local Colors = Style.Colors
local C = Color3.fromRGB

local DESIGN_W, DESIGN_H = 1360, 760
local BW, BH = Config.Board.W, Config.Board.H
local BOARD_X, BOARD_Y = (DESIGN_W - BW) / 2, (DESIGN_H - BH) / 2
local COL_W = 324
local LEFT_X = 10
local RIGHT_X = DESIGN_W - COL_W - 10

local UI = {}
UI.__index = UI

-- Every foldable section. side = which column it lives in.
local SECTIONS = {
	{ id = "shop", name = "UPGRADES", icon = "icon_coin", side = "left", color = C(40, 214, 90) },
	{ id = "carts", name = "MINECARTS", short = "CARTS", icon = "icon_carts", side = "left", color = C(255, 160, 40) },
	{ id = "dig", name = "DIG DEEPER", short = "DIG", icon = "icon_dig", side = "left", color = C(255, 90, 160) },
	-- right side: grouped into tabs
	{ id = "rebirth", name = "REBIRTH", tab = "grow", icon = "icon_rebirth", side = "right", color = C(170, 80, 255) },
	{ id = "skills", name = "SKILLS", tab = "grow", icon = "icon_skills", side = "right", color = C(40, 150, 255) },
	{ id = "ascend", name = "ASCEND", tab = "grow", icon = "icon_ascend", side = "right", color = C(255, 240, 140) },
	{ id = "pets", name = "PETS", tab = "loot", icon = "icon_pets", side = "right", color = C(120, 230, 140) },
	{ id = "crates", name = "CRATES", tab = "loot", icon = "crate_gem", side = "right", color = C(255, 120, 230) },
	{ id = "relics", name = "GEAR", tab = "loot", icon = "relic_katana", side = "right", color = C(255, 170, 90) },
	{ id = "trails", name = "TRAILS", tab = "loot", icon = "icon_trails", side = "right", color = C(110, 240, 255) },
	{ id = "event", name = "FROSTFALL", tab = "free", icon = "icon_flake", side = "right", color = C(150, 220, 255) },
	{ id = "spin", name = "DAILY WHEEL", tab = "free", icon = "icon_spin", side = "right", color = C(255, 90, 200) },
	{ id = "gifts", name = "PLAYTIME GIFTS", tab = "free", icon = "icon_gift", side = "right", color = C(120, 255, 120) },
	{ id = "quests", name = "DAILY QUESTS", tab = "free", icon = "icon_quest", side = "right", color = C(255, 200, 90) },
	{ id = "daily", name = "DAILY GIFT", tab = "free", icon = "icon_daily", side = "right", color = C(255, 70, 220) },
	{ id = "goals", name = "GOALS", tab = "grow", icon = "icon_goals", side = "right", color = C(255, 222, 40) },
	{ id = "friends", name = "FRIENDS", tab = "free", icon = "icon_invite", side = "right", color = C(120, 255, 160) },
	{ id = "minerpass", name = "MINER PASS", tab = "pass", icon = "icon_pass", side = "right", color = C(255, 200, 60) },
	{ id = "store", name = "STORE", tab = "shop", icon = "icon_store", side = "right", color = C(255, 140, 30) },
	{ id = "leaders", name = "LEADERBOARDS", tab = "top", icon = "icon_trophy", side = "right", color = C(255, 210, 60) },
	{ id = "index", name = "INDEX", tab = "top", icon = "icon_dex", side = "right", color = C(120, 200, 255) },
	{ id = "dex", name = "ORE-DEX", tab = "top", icon = "icon_dex", side = "right", color = C(60, 160, 255) },
	-- opened by the AUTO button next to the skills
	{ id = "auto", name = "AUTO", tab = "auto", icon = "icon_auto", side = "right", color = C(120, 255, 120) },
}
local RIGHT_TABS = {
	{ id = "grow", name = "GROW", icon = "icon_rebirth", color = C(170, 80, 255) },
	{ id = "loot", name = "LOOT", icon = "crate_gem", color = C(255, 120, 230) },
	{ id = "free", name = "FREE", icon = "icon_gift", color = C(120, 255, 120) },
	{ id = "pass", name = "PASS", icon = "icon_pass", color = C(255, 200, 60) },
	{ id = "shop", name = "SHOP", icon = "icon_store", color = C(255, 140, 30) },
	{ id = "top", name = "MORE", icon = "icon_trophy", color = C(255, 210, 60) },
}

function UI.new(app)
	local self = setmetatable({
		app = app,
		sections = {},
		rows = {},
		cartRows = {},
		perkRows = {},
		skillRows = {},
		hotbar = {},
		trailCards = {},
		goalRows = {},
		storeRows = {},
		dexCells = {},
		starRows = {},
		openSet = {},
		bestCoins = 0,
	}, UI)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- full-screen background (behind the Roblox top bar too)
	local bgGui = make("ScreenGui", {
		Name = "PlinkoMinerBackground",
		ScreenInsets = Enum.ScreenInsets.None, -- all the way to the edges, under the phone's notch too
		ResetOnSpawn = false,
		DisplayOrder = -1,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	-- the game itself sits below the Roblox top bar so its buttons never cover the coins
	local gui = make("ScreenGui", {
		Name = "PlinkoMinerUI",
		IgnoreGuiInset = false,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	self.gui = gui
	local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), Parent = bgGui })
	self.bgGradient = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(C(46, 16, 96), C(8, 4, 26)),
		Parent = bg,
	})
	self.world = World.new(bgGui)

	local root = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(DESIGN_W, DESIGN_H),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	self.root = root
	local scale = make("UIScale", { Parent = root })
	-- the two side columns; on phones they grow into the unused space left and right of the board
	local function side(name, x, ax)
		local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(ax, 0), Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(COL_W, DESIGN_H), BackgroundTransparency = 1, Parent = root })
		return f, make("UIScale", { Parent = f })
	end
	local leftSide, leftScale = side("LeftSide", LEFT_X + COL_W, 1)
	local rightSide, rightScale = side("RightSide", RIGHT_X, 0)
	self.leftSide, self.rightSide = leftSide, rightSide
	local function rescale()
		local screen = workspace.CurrentCamera.ViewportSize
		-- PHONES: use the whole height. The Roblox buttons are top left, so only the left column moves down.
		local phone = screen.Y > 0 and screen.Y < 520 and screen.X > screen.Y * 1.5
		if gui.IgnoreGuiInset ~= phone then
			gui.IgnoreGuiInset = phone
		end
		local v = gui.AbsoluteSize
		if v.X <= 0 then
			v = screen
		end
		local s = math.max(0.05, math.min(v.X / DESIGN_W, v.Y / DESIGN_H))
		scale.Scale = s
		local grow = phone and math.clamp((v.X / s - DESIGN_W) / 2 / COL_W + 1, 1, 1.22) or 1
		leftScale.Scale, rightScale.Scale = grow, grow
		local h = DESIGN_H / grow
		local top = 0
		if phone then
			local inset = GuiService:GetGuiInset()
			top = math.clamp(inset.Y / s / grow - 6, 0, 130)
		end
		if self.leftCol then
			self.hudBox.Position = UDim2.fromOffset(0, 10 + top)
			self.leftTabs.Position = UDim2.fromOffset(0, 126 + top)
			self.leftCol.Position = UDim2.fromOffset(0, 176 + top)
			self.leftCol.Size = UDim2.fromOffset(COL_W, h - 182 - top)
			self.rightCol.Size = UDim2.fromOffset(COL_W, h - 244)
		end
	end
	self.rescale = rescale
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	self:buildBoard(root)
	self:buildHud(leftSide)
	self:buildRightTop(rightSide)
	self:buildHotbar(rightSide)
	self:buildColumns(root)
	self:buildBanner(root)
	self:buildToast(root)
	self:buildPopup(root)
	self:buildCrateReveal()
	self:buildLootFeed()
	self:buildSettings()
	rescale()
	return self
end

---------------------------------------------------------------- helpers
local function fit(lbl, maxSize)
	return Style.fitText(lbl, maxSize or lbl.TextSize)
end

local function rowFrame(parent, h, order)
	return Style.slot({ Size = UDim2.new(1, -4, 0, h), LayoutOrder = order, Parent = parent })
end

local function list(parent, pad)
	make("UIListLayout", { Padding = UDim.new(0, pad or 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = parent })
end

-- standard row: icon, name, description, value line, buy button on the right
local function buyRow(parent, order, icon, iconColor, name, onClick, h)
	h = h or 66
	local row = rowFrame(parent, h, order)
	local img = Style.image({ Position = UDim2.fromOffset(8, h / 2 - 17), Size = UDim2.fromOffset(34, 34), Parent = row }, icon, iconColor)
	local nameL = fit(label({ Position = UDim2.fromOffset(50, 5), Size = UDim2.new(1, -152, 0, 20), Text = name, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 16)
	local desc = fit(label({ Position = UDim2.fromOffset(50, 25), Size = UDim2.new(1, -152, 0, 15), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 11)
	local val = fit(label({ Position = UDim2.fromOffset(50, 42), Size = UDim2.new(1, -152, 0, 19), Text = "", TextSize = 11, TextColor3 = Colors.xp, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 15)
	local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(92, 40), Text = "", TextSize = 10, Parent = row }, onClick)
	return { row = row, img = img, name = nameL, desc = desc, val = val, btn = btn, recolor = recolor }
end

-- a fourth line under the level: what the next level does ("26 HITS > 27 HITS")
local function effectLine(r, y)
	r.fx = fit(label({ Position = UDim2.fromOffset(50, y), Size = UDim2.new(1, -152, 0, 16), Text = "", TextSize = 9, TextColor3 = Colors.neon, TextXAlignment = Enum.TextXAlignment.Left, Parent = r.row }), 12)
end

---------------------------------------------------------------- board
function UI:buildBoard(root)
	local frame = Style.panel({
		Position = UDim2.fromOffset(BOARD_X - 6, BOARD_Y - 6),
		Size = UDim2.fromOffset(BW + 12, BH + 12),
		BackgroundColor3 = C(20, 12, 44),
		BackgroundTransparency = 1, -- the world shows through the glass board
		Edge = C(200, 110, 255),
		Parent = root,
	})
	self.boardEdge = frame:FindFirstChildOfClass("UIStroke")
	self.boardFrame = make("Frame", {
		Position = UDim2.fromOffset(BOARD_X, BOARD_Y),
		Size = UDim2.fromOffset(BW, BH),
		BackgroundTransparency = 1,
		Parent = root,
	})
	Style.corner(self.boardFrame, 8)
	-- hint at the top of the board until auto drop unlocks
	self.hint = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(BOARD_X + BW / 2, BOARD_Y + 40),
		Size = UDim2.fromOffset(BW - 40, 20),
		Text = "TAP TO DROP",
		TextSize = 11,
		TextColor3 = Colors.neon,
		ZIndex = 5,
		Parent = root,
	})
end

---------------------------------------------------------------- left top: money
function UI:buildHud(root)
	local box = Style.panel({ Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(COL_W, 108), Edge = Colors.gold, Parent = root })
	self.hudBox = box
	Style.coin({ Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(40, 40), Parent = box })
	self.coinsLabel = fit(label({ Position = UDim2.fromOffset(60, 8), Size = UDim2.fromOffset(170, 44), Text = "0", TextSize = 26, TextColor3 = Colors.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = box }), 36)
	Glyph.attach(self.coinsLabel, 1.85)
	self.coinScale = make("UIScale", { Parent = self.coinsLabel })
	self.rateLabel = fit(label({ Position = UDim2.fromOffset(238, 12), Size = UDim2.fromOffset(76, 36), Text = "", TextSize = 9, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Right, Parent = box }), 13)
	self.gemIcon = Style.gem({ Position = UDim2.fromOffset(14, 58), Size = UDim2.fromOffset(26, 26), Parent = box })
	self.gemsLabel = fit(label({ Position = UDim2.fromOffset(48, 56), Size = UDim2.fromOffset(110, 30), Text = "0", TextSize = 16, TextColor3 = Colors.gem, TextXAlignment = Enum.TextXAlignment.Left, Parent = box }), 22)
	Glyph.attach(self.gemsLabel, 1.8)
	self.dustIcon = Style.image({ Position = UDim2.fromOffset(170, 58), Size = UDim2.fromOffset(26, 26), Parent = box }, "icon_ascend", Colors.gold)
	self.dustLabel = fit(label({ Position = UDim2.fromOffset(202, 56), Size = UDim2.fromOffset(110, 30), Text = "0", TextSize = 16, TextColor3 = C(255, 240, 150), TextXAlignment = Enum.TextXAlignment.Left, Parent = box }), 22)
	Glyph.attach(self.dustLabel, 1.8)
	local xpBack = make("Frame", { Position = UDim2.fromOffset(12, 86), Size = UDim2.fromOffset(COL_W - 24, 16), BackgroundColor3 = C(10, 10, 14), Parent = box })
	Style.corner(xpBack, 8)
	self.xpFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.xp, Parent = xpBack })
	Style.corner(self.xpFill, 8)
	self.levelLabel = fit(label({ Size = UDim2.fromScale(1, 1), Text = "LV 1", TextSize = 9, ZIndex = 2, Parent = xpBack }), 13)
end

function UI:pulseCoins()
	self.coinScale.Scale = 1.12
	TweenService:Create(self.coinScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

---------------------------------------------------------------- right top: zone + next goal
function UI:buildRightTop(root)
	local box = Style.panel({ Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(COL_W, 92), Parent = root })
	self.zoneBox = box
	self.zoneLabel = fit(label({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -62, 0, 24), Text = "ZONE 1", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Parent = box }), 20)
	local gear = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(34, 28), Text = "", Color = Colors.blue, Parent = box }, function()
		self:openSettings()
	end)
	Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), Parent = gear }, "icon_gear", Colors.text)
	-- next goal pill (tap to open the section that finishes it)
	local pill = make("TextButton", { Position = UDim2.fromOffset(10, 39), Size = UDim2.new(1, -20, 0, 44), Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, Parent = box })
	Style.corner(pill, 8)
	Style.stroke(pill, 2, Colors.gold)
	self.goalIcon = Style.image({ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(32, 32), Parent = pill }, "icon_goals", Colors.gold)
	self.goalText = fit(label({ Position = UDim2.fromOffset(44, 4), Size = UDim2.new(1, -52, 0, 18), Text = "", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = pill }), 14)
	local barBack = make("Frame", { Position = UDim2.fromOffset(44, 26), Size = UDim2.new(1, -52, 0, 10), BackgroundColor3 = C(10, 10, 14), Parent = pill })
	Style.corner(barBack, 5)
	self.goalFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gold, Parent = barBack })
	Style.corner(self.goalFill, 5)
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
		local z = Config.Zones[st.zone]
		return { text = "BONK " .. ((z and z.golem) or "THE GOLEM") .. "!", have = (st.golemMax or 1) - (st.golemHp or 0), need = math.max(1, st.golemMax or 1), icon = "golem", tab = "dig" }
	end
	if st.zone >= Config.Ascend.minZone and (st.ascensions or 0) == 0 then
		return { text = "ASCEND FOR +" .. Config.stardustFor(st.ascCoins) .. " STARDUST!", have = 1, need = 1, icon = "icon_ascend", tab = "ascend" }
	end
	if st.zone >= Config.Rebirth.minZone and (st.rebirths or 0) == 0 then
		return { text = "REBIRTH FOR +" .. Format.num(Config.rebirthGems(st.zone, st.runCoins)) .. " GEMS", have = 1, need = 1, icon = "icon_rebirth", tab = "rebirth" }
	end
	if hard and pickCost then
		return { text = "GET " .. Stats.pickaxeTitle(stats.pickTier + 1), have = coins, need = pickCost, icon = Stats.pickaxeImage(stats.pickTier + 1), tab = "shop" }
	end
	if (st.upgrades.veins or 0) < 2 then
		return { text = "BUY MORE ORE!", have = coins, need = Stats.upgradeCost("veins", st.upgrades.veins or 0), icon = "ore_coal", tab = "shop" }
	end
	local nxt = Config.Zones[st.zone + 1]
	if not nxt and (st.ascensions or 0) > 0 then
		local fg = Config.gate(st.zone, st.finalKills)
		return { text = "FIGHT THE FINAL BOSS!", have = coins, need = fg.digCost, icon = "icon_dig", tab = "dig" }
	end
	if nxt then
		return { text = "DIG TO " .. nxt.name, have = coins, need = nxt.digCost, icon = "icon_dig", tab = "dig" }
	end
	return { text = "REBIRTH FOR +" .. Format.num(Config.rebirthGems(st.zone, st.runCoins)) .. " GEMS", have = 1, need = 1, icon = "icon_rebirth", tab = "rebirth" }
end

function UI:refreshGoal()
	local g = self:computeGoal()
	self.goal = g
	self.goalText.Text = g.need > 1 and (g.text .. "  " .. Format.num(math.min(g.have, g.need)) .. "/" .. Format.num(g.need)) or g.text
	self.goalFill.Size = UDim2.fromScale(math.clamp(g.have / g.need, 0, 1), 1)
	self.goalFill.BackgroundColor3 = g.have >= g.need and Colors.xp or Colors.gold
	Style.setImage(self.goalIcon, g.icon, Colors.gold)
end

---------------------------------------------------------------- hotbar (right, under the goal)
function UI:buildHotbar(root)
	local bar = Style.panel({ Position = UDim2.fromOffset(0, 110), Size = UDim2.fromOffset(COL_W, 76), Edge = Colors.blue, Parent = root })
	self.hotbarPanel = bar
	self.autoBtn, self.autoRecolor = Style.button({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(56, 60), Text = "AUTO", TextSize = 9, Color = Colors.grey, Parent = bar }, function()
		-- one menu for every automatic switch
		if self:isOpen("auto") then
			self:close("right")
		else
			self:show("auto")
		end
	end)
	self:buildHotbarSlots()
end

-- one slot per skill slot; shows the equipped skill (or + when empty)
function UI:buildHotbarSlots()
	for _, h in self.hotbarSlots or {} do
		h.slot:Destroy()
	end
	self.hotbarSlots = {}
	local n = (self.app.stats and self.app.stats.skillSlots) or Config.SkillSlots
	self.slotCount = n
	local x0, gap = 70, 4
	local w = math.floor((COL_W - x0 - 8 - gap * (n - 1)) / n)
	for i = 1, n do
		local slot = make("TextButton", { Position = UDim2.fromOffset(x0 + (i - 1) * (w + gap), 8), Size = UDim2.fromOffset(w, 60), Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, Parent = self.hotbarPanel })
		Style.corner(slot, 8)
		local stroke = Style.stroke(slot, 2, Colors.panelLight)
		local isz = math.min(36, w - 14)
		local icon = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(isz, isz), Parent = slot }, "icon_skills", Colors.blue)
		local cd = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.4, ZIndex = 2, Parent = slot })
		Style.corner(cd, 8)
		label({ Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(12, 12), Text = tostring(i), TextSize = 8, ZIndex = 3, Parent = slot })
		local txt = fit(label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -4, 0, 14), Text = "", TextSize = 8, ZIndex = 3, Parent = slot }), 11)
		local plus = label({ Size = UDim2.fromScale(1, 1), Text = "+", TextSize = 20, TextColor3 = Colors.textDim, Visible = false, ZIndex = 3, Parent = slot })
		slot.Activated:Connect(function()
			local id = (self.app.state.loadout or {})[i]
			if id and id ~= "" then
				task.spawn(self.app.useSkill, self.app, id)
			else
				self:show("skills")
			end
		end)
		self.hotbarSlots[i] = { slot = slot, icon = icon, cd = cd, txt = txt, stroke = stroke, plus = plus }
	end
end

function UI:refreshHotbar()
	local app = self.app
	local st = app.state
	local on = self:autoCount()
	self.autoBtn.Text = "AUTO\n" .. (on > 0 and (on .. " ON") or "OFF")
	self.autoRecolor(on > 0 and Colors.green or Colors.grey)
	for i, h in self.hotbarSlots or {} do
		local id = (st.loadout or {})[i]
		local sk = id and id ~= "" and Stats.skillById[id]
		h.plus.Visible = not sk
		h.icon.Visible = sk ~= nil and sk ~= false
		if not sk then
			h.txt.Text = ""
			h.cd.Size = UDim2.fromScale(1, 0)
			h.stroke.Color = Colors.panelLight
			h.stroke.Transparency = 0.5
		else
			Style.setImage(h.icon, "skill_" .. sk.id, sk.color)
			h.stroke.Color = sk.color
			local locked = (st.bestZone or 1) < sk.unlock
			h.icon.ImageTransparency = locked and 0.7 or 0
			if locked then
				h.txt.Text = "ZONE " .. sk.unlock
				h.cd.Size = UDim2.fromScale(1, 1)
				h.stroke.Transparency = 0.7
			else
				local rem = app:skillRemaining(sk.id)
				local total = app.skillTotal[sk.id] or sk.cooldown
				h.cd.Size = UDim2.fromScale(1, math.clamp(rem / math.max(total, 0.01), 0, 1))
				h.txt.Text = rem > 0 and (math.ceil(rem) .. "s") or "GO!"
				h.txt.TextColor3 = rem > 0 and Colors.textDim or Colors.xp
				h.stroke.Transparency = rem > 0 and 0.6 or (0.1 + 0.3 * math.sin(os.clock() * 6))
			end
		end
	end
end

---------------------------------------------------------------- foldable columns
function UI:buildColumns(root)
	local function column(parent, y, h)
		local s = make("ScrollingFrame", {
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(COL_W, h),
			BackgroundTransparency = 1,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Colors.neon,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Parent = parent,
		})
		list(s, 6)
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = s })
		return s
	end
	self.leftCol = column(self.leftSide, 176, DESIGN_H - 176 - 6)
	self.rightCol = column(self.rightSide, 238, DESIGN_H - 238 - 6)
	self:buildTabs(self.rightSide)
	self:buildEquipped()
	for i, sec in SECTIONS do
		self:buildSection(sec, i)
	end
	self:buildShop()
	self:buildCarts()
	self:buildDig()
	self:buildRebirth()
	self:buildSkills()
	self:buildDex()
	self:buildAscend()
	self:buildTrails()
	self:buildGoals()
	self:buildDaily()
	self:buildStore()
	self:buildPets()
	self:buildCrates()
	self:buildGear()
	self:buildAuto()
	self:buildQuests()
	self:buildBoards()
	self:buildGifts()
	self:buildSpin()
	self:buildIndex()
	self:buildPass()
	self:buildMilestones()
	self:buildEvent()
	self:buildFriends()
	for id in self.sections do
		self:paintSection(id)
	end
	-- everything starts closed so the game gets the space; brand new players see the upgrades
	local st = self.app.state
	if (st.bestZone or 1) <= 2 and (st.rebirths or 0) == 0 then
		self.openSet.shop = true
		self:paintSection("shop")
	end
	self:layoutSections()
end

-- one tab: picture + name + red dot. returns { btn, stroke, dot, def }
local function tabButton(parent, t, w, side, onClick)
	local btn = make("TextButton", { Size = UDim2.new(w, -4, 1, 0), Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.panel, Parent = parent })
	Style.corner(btn, 8)
	local stroke = Style.stroke(btn, 1.5, t.color:Lerp(Colors.panelLight, 0.5))
	if side then -- picture left, name right
		Style.image({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(28, 28), Parent = btn }, t.icon, t.color)
		fit(label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 35, 0.5, 0), Size = UDim2.new(1, -38, 0, 24), Text = t.short or t.name, TextSize = 9, TextColor3 = Style.lighten(t.color, 0.3), Parent = btn }), 12)
	else
		Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(22, 22), Parent = btn }, t.icon, t.color)
		label({ Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 16), Text = t.name, TextSize = 8, TextColor3 = t.color, Parent = btn })
	end
	local dot = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 3, 0, -3), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Colors.red, Visible = false, ZIndex = 3, Parent = btn })
	Style.corner(dot, 7)
	Style.stroke(dot, 1.5)
	btn.Activated:Connect(onClick)
	return { btn = btn, stroke = stroke, dot = dot, def = t }
end

-- LEFT: one button per menu (UPGRADES, CARTS, DIG). RIGHT: tabs; a tab lists its menus, tap one to open it.
-- Only one menu is open per side, and tapping the button again closes it, so the game stays in view.
function UI:buildTabs(root)
	local function strip(parent, y, h)
		local bar = make("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(COL_W, h), BackgroundTransparency = 1, Parent = parent })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = bar })
		return bar
	end
	self.tabs = {}
	local bar = strip(root, 192, 42)
	for _, t in RIGHT_TABS do
		self.tabs[t.id] = tabButton(bar, t, 1 / #RIGHT_TABS, false, function()
			self:setTab(t.id)
		end)
	end
	self.leftTabs = strip(self.leftSide, 126, 44)
	self.leftBtns = {}
	for _, sec in SECTIONS do
		if sec.side == "left" then
			self.leftBtns[sec.id] = tabButton(self.leftTabs, sec, 1 / 3, true, function()
				self:toggle(sec.id)
			end)
		end
	end
end

-- which headers and pages are on screen right now
function UI:layoutSections()
	local leftOpen, rightOpen = nil, nil
	for id in self.openSet do
		if self.sections[id].def.side == "left" then
			leftOpen = id
		else
			rightOpen = id
		end
	end
	self.leftOpen = leftOpen
	local st = self.app.state
	for id, sec in self.sections do
		if sec.def.side == "left" then
			sec.header.Visible = false
			sec.holder.Visible = id == leftOpen
		else
			local on = sec.def.tab == self.tab and (rightOpen == nil or rightOpen == id)
			if id == "ascend" and not ((st.bestZone or 1) >= 8 or (st.ascensions or 0) > 0) then
				on = false -- the ascend menu appears when it starts to matter
			end
			sec.holder.Visible = on
		end
	end
	for id, t in self.leftBtns do
		t.btn.BackgroundColor3 = id == leftOpen and Style.darken(t.def.color, 0.45) or Colors.panel
		t.stroke.Thickness = id == leftOpen and 2.5 or 1.5
	end
	for id, t in self.tabs do
		t.btn.BackgroundColor3 = id == self.tab and Style.darken(t.def.color, 0.45) or Colors.panel
		t.stroke.Thickness = id == self.tab and 2.5 or 1.5
	end
	if self.eqBox then
		self.eqBox.Visible = self.eqHas == true and leftOpen == nil
	end
end

local function tabSize(id)
	local n, first = 0, nil
	for _, sec in SECTIONS do
		if sec.tab == id then
			n += 1
			first = first or sec.id
		end
	end
	return n, first
end

-- tap a tab: show its list. Tap it again: back to the list, then closed.
function UI:setTab(id)
	local n, first = tabSize(id)
	local open = false
	for sid in self.openSet do
		if self.sections[sid].def.side == "right" then
			open = true
			self.openSet[sid] = nil
			self:paintSection(sid)
		end
	end
	if self.tab == id and (n == 1 or not open) then
		self.tab = nil
	else
		self.tab = id
	end
	self.rightCol.CanvasPosition = Vector2.new(0, 0)
	if self.tab and n == 1 then
		self:show(first)
	else
		self.app:sound("click", 0.1)
		self:layoutSections()
		self:refresh()
	end
end

function UI:buildSection(sec, order)
	local parent = sec.side == "left" and self.leftCol or self.rightCol
	local holder = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
	list(holder, 4)
	local header = make("TextButton", { Size = UDim2.new(1, 0, 0, 40), Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.panel, LayoutOrder = 0, Parent = holder })
	Style.corner(header, 6)
	local stroke = make("UIStroke", { Thickness = 1.5, Color = sec.color:Lerp(Colors.panelLight, 0.45), Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = header })
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 255, 255), C(176, 176, 184)), Parent = header })
	Style.image({ Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(30, 30), Parent = header }, sec.icon, sec.color)
	Glyph.attach(label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.new(1, -118, 0, 22), Text = sec.name, TextSize = 13, TextColor3 = Style.lighten(sec.color, 0.4), TextXAlignment = Enum.TextXAlignment.Left, Parent = header }), 2.1)
	local arrow = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(24, 24), Text = "+", TextSize = 18, Parent = header })
	local badge = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -42, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Colors.red, Visible = false, Parent = header })
	Style.corner(badge, 12)
	Style.stroke(badge, 2)
	label({ Size = UDim2.fromScale(1, 1), Text = "!", TextSize = 12, Parent = badge })
	local badgeScale = make("UIScale", { Parent = badge })
	local body = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, Parent = holder })
	list(body, 5)
	make("UIPadding", { PaddingBottom = UDim.new(0, 4), Parent = body })
	header.Activated:Connect(function()
		self:toggle(sec.id)
	end)
	header.MouseEnter:Connect(function()
		stroke.Thickness = 2.5
	end)
	header.MouseLeave:Connect(function()
		stroke.Thickness = 1.5
	end)
	self.sections[sec.id] = { def = sec, holder = holder, header = header, body = body, arrow = arrow, badge = badge, badgeScale = badgeScale, stroke = stroke, column = parent }
end

function UI:page(id)
	return self.sections[id].body
end

function UI:isOpen(id)
	return self.openSet[id] == true
end

function UI:paintSection(id)
	local sec = self.sections[id]
	local open = self.openSet[id] == true
	sec.body.Visible = open
	sec.arrow.Text = open and "X" or "+"
	sec.header.BackgroundColor3 = open and Colors.panelLight or Colors.panel
end

-- open a menu (and close the other one on that side)
function UI:show(id)
	local sec = self.sections[id]
	if not sec then
		return
	end
	local was = self.openSet[id]
	for other in self.openSet do
		if other ~= id and self.sections[other].def.side == sec.def.side then
			self.openSet[other] = nil
			self:paintSection(other)
		end
	end
	if sec.def.side == "right" then
		self.tab = sec.def.tab
	end
	self.openSet[id] = true
	self:paintSection(id)
	self:layoutSections()
	self:refresh()
	if not was then
		self.app:sound("whoosh", 0.1)
		sec.column.CanvasPosition = Vector2.new(0, 0)
	end
end

-- close a menu; a tab with several menus goes back to its list
function UI:fold(id)
	if self.openSet[id] then
		self.openSet[id] = nil
		self:paintSection(id)
		local tab = self.sections[id].def.tab
		if tab and tab == self.tab and tabSize(tab) == 1 then
			self.tab = nil
		end
		self:layoutSections()
		self:refresh()
	end
end

function UI:toggle(id)
	if self.openSet[id] then
		self:fold(id)
	else
		self:show(id)
	end
end

-- close everything (or only one side)
function UI:close(side)
	for id in table.clone(self.openSet) do
		if not side or self.sections[id].def.side == side then
			self.openSet[id] = nil
			self:paintSection(id)
		end
	end
	if side ~= "left" then
		self.tab = nil
	end
	self:layoutSections()
	self:refresh()
end

---------------------------------------------------------------- shop
function UI:buildShop()
	local p = self:page("shop")
	-- buy mode + auto buy
	local top = make("Frame", { Size = UDim2.new(1, -4, 0, 34), BackgroundTransparency = 1, LayoutOrder = 0, Parent = p })
	self.modeBtn = Style.button({ Size = UDim2.new(0.42, -3, 1, 0), Text = "BUY x1", TextSize = 9, Color = Colors.blue, Parent = top }, function()
		self.app.buyMode = self.app.buyMode == "max" and "one" or "max"
		self:refresh()
	end)
	self.autoBuyBtn, self.autoBuyRecolor = self:autoLink({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.58, -3, 1, 0), Parent = top })
	-- pickaxe tier card
	local card = rowFrame(p, 70, 1)
	card:FindFirstChildOfClass("UIStroke").Color = Colors.gold
	self.pickNow = Style.image({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(52, 52), Parent = card }, "pick_wooden", Colors.gold)
	self.pickName = fit(label({ Position = UDim2.fromOffset(66, 6), Size = UDim2.new(1, -170, 0, 20), Text = "", TextSize = 11, TextColor3 = Colors.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = card }), 15)
	self.pickDesc = fit(label({ Position = UDim2.fromOffset(66, 28), Size = UDim2.new(1, -170, 0, 36), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = card }), 11)
	self.pickBtn, self.pickRecolor = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(96, 54), Text = "", TextSize = 9, Parent = card }, function()
		self.app:buyPick()
	end)
	for i, u in Config.Upgrades do
		self.rows[u.id] = buyRow(p, 1 + i, u.icon, Colors.gold, u.name, function()
			self.app:buyUpgrade(u.id)
		end, 62)
		local r = self.rows[u.id]
		r.val.Position = UDim2.fromOffset(50, 24)
		r.desc.Position = UDim2.fromOffset(50, 43)
	end
end

function UI:refreshShop()
	local st = self.app.state
	local coins = st.coins
	self.modeBtn.Text = self.app.buyMode == "max" and "BUY MAX" or "BUY x1"
	self:paintAutoLink(self.autoBuyBtn, self.autoBuyRecolor, self.app.autoBuy)
	local tier = st.pick or 0
	Style.setImage(self.pickNow, Stats.pickaxeImage(tier), Colors.gold)
	local cost = Stats.nextPickaxeCost(tier)
	self.pickName.Text = Stats.pickaxeTitle(tier)
	if cost then
		local nxt = Stats.pickaxe(tier + 1)
		self.pickDesc.Text = "NEXT: " .. Stats.pickaxeTitle(tier + 1) .. (nxt.traitName and ("\n+ " .. nxt.traitName) or "")
		self.pickBtn.Text = "UPGRADE\n" .. Format.num(cost)
		self.pickRecolor(coins >= cost and Colors.green or Colors.grey)
	else
		self.pickDesc.Text = "MAXED"
		self.pickBtn.Text = "MAX"
		self.pickRecolor(Colors.grey)
	end
	local hidden = 0
	for _, u in Config.Upgrades do
		local r = self.rows[u.id]
		local lvl = st.upgrades[u.id] or 0
		r.row.Visible = lvl > 0 or self.bestCoins >= u.baseCost * 0.4
		if not r.row.Visible then
			hidden += 1
		end
		local cap = Stats.upgradeCap(u.id, st.zone)
		r.val.Text = cap == math.huge and ("LV " .. lvl) or ("LV " .. lvl .. " / " .. cap)
		-- one short line: what it does, and what the next level changes
		local fx = Stats.describeUpgrade(u.id, lvl, cap)
		if lvl > u.max then
			r.desc.Text = string.match(fx, "OVERDRIVE.*") or fx
		else
			r.desc.Text = u.desc .. ((lvl == 0 or string.find(fx, "^LV")) and "" or ("   " .. fx))
		end
		r.val.TextColor3 = lvl > u.max and Color3.fromRGB(255, 120, 255) or Colors.xp
		if lvl > u.max and not r.odBadge then
			r.odBadge = Style.image({ Position = UDim2.fromOffset(22, -4), Size = UDim2.fromOffset(20, 20), ZIndex = 3, Parent = r.img }, "icon_overdrive", Colors.gold)
		end
		if r.odBadge then
			r.odBadge.Visible = lvl > u.max
		end
		if lvl >= cap then
			local nz = Stats.upgradeCapNextZone(u.id, st.zone)
			r.btn.Text = nz and ("MORE AT\nZONE " .. nz) or "MAX"
			r.recolor(Colors.grey)
		else
			local c = Stats.upgradeCost(u.id, lvl)
			r.btn.Text = Format.num(c)
			r.recolor(coins >= c and Colors.green or Colors.grey)
		end
	end
end

---------------------------------------------------------------- carts
local function cartName(k)
	local e = Mine.cartEdge(k)
	local side = k < (Config.Board.Carts + 1) / 2 and "LEFT" or "RIGHT"
	if e == 0 then
		return "MIDDLE CART"
	elseif e >= (Config.Board.Carts - 1) / 2 then
		return side .. " CORNER CART"
	end
	return side .. " CART " .. e
end

function UI:buildCarts()
	local p = self:page("carts")
	local top = make("Frame", { Size = UDim2.new(1, -4, 0, 38), BackgroundTransparency = 1, LayoutOrder = -1, Parent = p })
	self.allCartsBtn, self.allCartsRecolor = Style.button({ Size = UDim2.new(0.62, -3, 1, 0), Text = "UPGRADE ALL", TextSize = 10, Color = Colors.green, Parent = top }, function()
		self.app:buyAllCarts()
	end)
	self.autoCartsBtn, self.autoCartsRecolor = self:autoLink({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.38, -3, 1, 0), Parent = top })
	-- corners first: they are the exciting ones
	local order = {}
	for k = 1, Config.Board.Carts do
		table.insert(order, k)
	end
	table.sort(order, function(a, b)
		local ea, eb = Mine.cartEdge(a), Mine.cartEdge(b)
		if ea ~= eb then
			return ea > eb
		end
		return a < b
	end)
	for i, k in order do
		local r = buyRow(p, i, "cart_wood", C(170, 110, 50), cartName(k), function()
			self.app:buyCart(k)
		end, 54)
		r.desc.Visible = false
		r.val.Position = UDim2.fromOffset(50, 29)
		self.cartRows[k] = r
	end
end

function UI:refreshCarts()
	local st = self.app.state
	self:paintAutoLink(self.autoCartsBtn, self.autoCartsRecolor, self.app.autoCarts)
	local cheapest
	for k = 1, Config.Board.Carts do
		local lvl = st.carts[k] or 0
		if lvl < Config.Carts.max then
			local c = Stats.cartCost(k, lvl)
			cheapest = cheapest and math.min(cheapest, c) or c
		end
	end
	self.allCartsRecolor(cheapest and st.coins >= cheapest and Colors.green or Colors.grey)
	local perk = self.app.stats.cartPerk or 0
	for k, r in self.cartRows do
		local lvl = st.carts[k] or 0
		local now = Stats.cartMult(k, lvl, perk, self.app.stats.cartStar)
		r.name.TextColor3 = self.app.board and self.app.board.multColor(now) or Colors.text
		if lvl >= Config.Carts.max then
			r.val.Text = string.format("LV %d   x%.3g", lvl, now)
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			local nxt = Stats.cartMult(k, lvl + 1, perk, self.app.stats.cartStar)
			r.val.Text = string.format("LV %d   x%.3g > x%.3g", lvl, now, nxt)
			local c = Stats.cartCost(k, lvl)
			r.btn.Text = Format.num(c)
			r.recolor(st.coins >= c and Colors.green or Colors.grey)
		end
	end
end

---------------------------------------------------------------- dig
function UI:buildDig()
	local p = self:page("dig")
	local box = rowFrame(p, 300, 0)
	self.digTitle = fit(label({ Position = UDim2.fromOffset(8, 10), Size = UDim2.new(1, -16, 0, 22), Text = "", TextSize = 13, TextColor3 = Colors.gold, Parent = box }), 18)
	self.digBody = fit(label({ Position = UDim2.fromOffset(12, 36), Size = UDim2.new(1, -24, 0, 60), Text = "", TextSize = 9, TextWrapped = true, TextColor3 = Colors.textDim, Parent = box }), 12)
	self.digOres = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 102), Size = UDim2.new(1, -16, 0, 36), BackgroundTransparency = 1, Parent = box })
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), Parent = self.digOres })
	self.digOreIcons = {}
	for i = 1, 6 do
		self.digOreIcons[i] = Style.image({ Size = UDim2.fromOffset(34, 34), LayoutOrder = i, Visible = false, Parent = self.digOres }, "ore_stone", Colors.grey)
	end
	self.golemImg = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 144), Size = UDim2.fromOffset(80, 80), Parent = box }, "golem", C(110, 100, 120))
	self.digBtn, self.digRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 56), Text = "", TextSize = 11, Parent = box }, function()
		self.app:dig()
	end)
end

function UI:refreshDig()
	local st = self.app.state
	-- v0.16: the boss at the end of THIS zone guards the way down
	local here = Config.Zones[st.zone]
	local nxt = Config.gate(st.zone, st.finalKills)
	self.digOres.Visible = not nxt.final
	self.golemImg.Visible = true
	self.digTitle.Text = nxt.final and ("FINAL BOSS x" .. ((st.finalKills or 0) + 1)) or nxt.name
	if self.golemBoss ~= here.boss then
		self.golemBoss = here.boss
		Style.setImage(self.golemImg, here.boss or "golem", C(255, 255, 255))
		self.golemImg.ImageColor3 = C(255, 255, 255)
	end
	if st.digging then
		self.digBody.Text = (here.golem or "BOSS") .. "\n" .. Format.num(st.golemHp or 0) .. " / " .. Format.num(st.golemMax or 0) .. " HP"
		self.digBtn.Text = "BEAT THE BOSS!"
		self.digRecolor(Colors.grey)
	else
		self.digBody.Text = (nxt.final and "GEMS + STARDUST" or ("ORES x" .. Format.num(nxt.mult))) .. "\n" .. (here.golem or "BOSS") .. "  " .. Format.num(nxt.golemHp) .. " HP"
		self.digBtn.Text = (nxt.final and "FIGHT  " or "DIG  ") .. Format.num(nxt.digCost)
		self.digRecolor(st.coins >= nxt.digCost and Colors.green or Colors.grey)
	end
	if nxt.final then
		return
	end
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
	local card = rowFrame(p, 130, 0)
	card:FindFirstChildOfClass("UIStroke").Color = Colors.purple
	self.rebirthInfo = fit(label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 64), Text = "", TextSize = 9, TextWrapped = true, Parent = card }), 12)
	self.rebirthBtn, self.rebirthRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 46), Text = "REBIRTH", TextSize = 12, Color = Colors.purple, Parent = card }, function()
		self.app:rebirth()
	end)
	fit(label({ Size = UDim2.new(1, -4, 0, 22), Text = "GEM PERKS", TextSize = 10, TextColor3 = Colors.gem, LayoutOrder = 1, Parent = p }), 14)
	for i, pk in Config.Perks do
		local r = buyRow(p, 1 + i, pk.icon, Colors.gem, pk.name, function()
			self.app:buyPerk(pk.id)
		end)
		self.perkRows[pk.id] = r
	end
end

function UI:refreshRebirth()
	local st = self.app.state
	local needZone = math.max(Config.Rebirth.minZone, Stats.rebirthStartZone(st.ascensions) + 1)
	local can = st.zone >= needZone
	local gems = Config.rebirthGems(st.zone, st.runCoins)
	if can then
		self.rebirthInfo.Text = "+" .. Format.num(gems) .. " GEMS\nx" .. string.format("%.2f", 1 + 0.25 * ((st.rebirths or 0) + 1) ^ 0.7) .. " COINS"
		self.rebirthRecolor(Colors.purple)
	else
		self.rebirthInfo.Text = "ZONE " .. needZone .. "\n" .. Config.Zones[needZone].name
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
			r.btn.Text = Format.num(c) .. "\nGEMS"
			r.recolor(st.gems >= c and Colors.gem or Colors.grey)
		end
		r.name.Text = pk.name
		r.val.Text = "LV " .. lvl .. " / " .. pk.max
		r.val.TextColor3 = lvl >= pk.max and Colors.gold or Colors.xp
		r.desc.Text = pk.desc
	end
end

---------------------------------------------------------------- skills
function UI:buildSkills()
	local p = self:page("skills")
	self.slotInfo = fit(label({ Size = UDim2.new(1, -4, 0, 18), Text = "", TextSize = 8, TextColor3 = Colors.textDim, LayoutOrder = 0, Parent = p }), 11)
	for i, sk in Config.Skills do
		local r = buyRow(p, i, "skill_" .. sk.id, sk.color, sk.name, function()
			self.app:upgradeSkill(sk.id)
		end, 90)
		effectLine(r, 70)
		r.name.TextColor3 = sk.color
		r.desc.Text = sk.desc
		r.desc.Size = UDim2.new(1, -152, 0, 25)
		r.desc.TextWrapped = true
		r.val.Position = UDim2.fromOffset(50, 51)
		r.btn.AnchorPoint = Vector2.new(1, 0)
		r.btn.Position = UDim2.new(1, -8, 0, 8)
		r.btn.Size = UDim2.fromOffset(92, 34)
		r.equipBtn, r.equipRecolor = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 48), Size = UDim2.fromOffset(92, 34), Text = "EQUIP", TextSize = 9, Color = Colors.blue, Parent = r.row }, function()
			self.app:equipSkill(sk.id)
		end)
		self.skillRows[sk.id] = r
	end
end

function UI:refreshSkills()
	local st = self.app.state
	local used = 0
	for i, v in st.loadout or {} do
		if i <= self.app.stats.skillSlots and v ~= "" then
			used += 1
		end
	end
	self.slotInfo.Text = "SKILL SLOTS " .. used .. "/" .. self.app.stats.skillSlots
	for _, sk in Config.Skills do
		local r = self.skillRows[sk.id]
		local lvl = (st.skillLevels or {})[sk.id] or 0
		local locked = (st.bestZone or 1) < sk.unlock
		local equipped = Stats.isEquipped(st, sk.id)
		r.equipBtn.Visible = not locked
		r.equipBtn.Text = equipped and "UNEQUIP" or "EQUIP"
		r.equipRecolor(equipped and Colors.orange or Colors.blue)
		r.row:FindFirstChildOfClass("UIStroke").Color = equipped and sk.color or Colors.panelLight
		if locked then
			r.val.Text = "UNLOCKS IN ZONE " .. sk.unlock
			r.fx.Text = ""
			r.btn.Text = "LOCKED"
			r.recolor(Colors.grey)
		elseif lvl >= sk.maxLevel then
			r.val.Text = "LV " .. lvl .. " (MAX)"
			r.fx.Text = Stats.describeSkill(sk.id, lvl)
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			r.val.Text = "LV " .. lvl .. " / " .. sk.maxLevel
			r.fx.Text = Stats.describeSkill(sk.id, lvl) .. " > " .. Stats.describeSkill(sk.id, lvl + 1)
			local c = Stats.skillUpgradeCost(sk.id, lvl)
			r.btn.Text = Format.num(c) .. " GEMS"
			r.recolor(st.gems >= c and Colors.gem or Colors.grey)
		end
	end
end

---------------------------------------------------------------- ore-dex
function UI:buildDex()
	local p = self:page("dex")
	self.dexInfo = fit(label({ Size = UDim2.new(1, -4, 0, 30), Text = "", TextSize = 8, TextWrapped = true, TextColor3 = Colors.textDim, LayoutOrder = 0, Parent = p }), 11)
	local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = p })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(74, 92), CellPadding = UDim2.fromOffset(4, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for i, ore in Config.Ores do
		local cell = Style.slot({ LayoutOrder = i, Parent = grid })
		local icon = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(36, 36), Parent = cell }, "ore_" .. ore.id, ore.color)
		local name = fit(label({ Position = UDim2.fromOffset(2, 42), Size = UDim2.new(1, -4, 0, 14), Text = string.upper(ore.name), TextSize = 7, TextColor3 = ore.color, Parent = cell }), 10)
		local stars = fit(label({ Position = UDim2.fromOffset(2, 56), Size = UDim2.new(1, -4, 0, 14), Text = "", TextSize = 9, TextColor3 = Colors.gold, Parent = cell }), 12)
		local count = fit(label({ Position = UDim2.fromOffset(2, 72), Size = UDim2.new(1, -4, 0, 14), Text = "", TextSize = 7, TextColor3 = Colors.textDim, Parent = cell }), 10)
		self.dexCells[ore.id] = { cell = cell, icon = icon, name = name, stars = stars, count = count }
	end
end

function UI:refreshDex()
	local st = self.app.state
	local dex = st.oreDex or {}
	local total = Stats.totalStars(st)
	self.dexInfo.Text = "STARS " .. total .. "/" .. (#Config.Ores * #Config.Dex.stars) .. "  -  EVERY STAR: +15% VALUE FOR THAT ORE, FOREVER!"
	for _, ore in Config.Ores do
		local c = self.dexCells[ore.id]
		local n = dex[ore.id] or 0
		local stars = Stats.dexStars(n)
		local seen = n > 0
		c.icon.ImageTransparency = seen and 0 or 0.85
		c.name.Text = seen and string.upper(ore.name) or "???"
		c.stars.Text = string.rep("*", stars) .. string.rep(".", #Config.Dex.stars - stars)
		local nextNeed = Config.Dex.stars[stars + 1]
		c.count.Text = nextNeed and (Format.num(n) .. "/" .. Format.num(nextNeed)) or "MASTERED!"
		c.cell:FindFirstChildOfClass("UIStroke").Color = stars >= #Config.Dex.stars and Colors.gold or Colors.panelLight
	end
end

---------------------------------------------------------------- ascend
function UI:buildAscend()
	local p = self:page("ascend")
	local card = rowFrame(p, 150, 0)
	card:FindFirstChildOfClass("UIStroke").Color = Colors.gold
	self.ascendInfo = fit(label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 84), Text = "", TextSize = 9, TextWrapped = true, Parent = card }), 12)
	self.ascendBtn, self.ascendRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 46), Text = "ASCEND", TextSize = 12, Color = Colors.gold, TextColor3 = C(60, 30, 0), Parent = card }, function()
		self.app:ascend()
	end)
	fit(label({ Size = UDim2.new(1, -4, 0, 22), Text = "CONSTELLATIONS", TextSize = 10, TextColor3 = C(255, 240, 150), LayoutOrder = 1, Parent = p }), 14)
	for i, c in Config.Constellations do
		local r = buyRow(p, 1 + i, c.icon, C(255, 240, 150), c.name, function()
			self.app:buyConstellation(c.id)
		end)
		self.starRows[c.id] = r
	end
end

function UI:refreshAscend()
	local st = self.app.state
	local can = st.zone >= Config.Ascend.minZone
	local dust = Config.stardustFor(st.ascCoins)
	if can then
		self.ascendInfo.Text = "+" .. Format.num(dust) .. " STARDUST"
		self.ascendRecolor(Colors.gold)
	else
		self.ascendInfo.Text = "ZONE " .. Config.Ascend.minZone .. "\n" .. Config.Zones[Config.Ascend.minZone].name
		self.ascendRecolor(Colors.grey)
	end
	for _, c in Config.Constellations do
		local r = self.starRows[c.id]
		local lvl = (st.constellations or {})[c.id] or 0
		if lvl >= c.max then
			r.btn.Text = "MAX"
			r.recolor(Colors.grey)
		else
			local cost = Stats.constellationCost(c.id, lvl)
			r.btn.Text = Format.num(cost) .. "\nDUST"
			r.recolor((st.stardust or 0) >= cost and Colors.gold or Colors.grey)
		end
		r.desc.Text = c.desc
		r.val.Text = "LV " .. lvl .. " / " .. c.max
		r.val.TextColor3 = lvl >= c.max and Colors.gold or Colors.xp
	end
end

---------------------------------------------------------------- trails
function UI:buildTrails()
	local p = self:page("trails")
	local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = p })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(98, 92), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for i, skin in Config.Skins do
		local btn = make("TextButton", { Text = "", LayoutOrder = i, AutoButtonColor = false, BackgroundColor3 = Colors.slot, Parent = grid })
		Style.corner(btn, 8)
		local stroke = Style.stroke(btn, 2, Colors.panelLight)
		for d = 1, 4 do
			local dot = make("Frame", { Position = UDim2.fromOffset(14 + d * 8, 38 - d * 5), Size = UDim2.fromOffset(8 - d, 8 - d), BackgroundColor3 = skin.trailColor, BackgroundTransparency = d * 0.15, Parent = btn })
			Style.corner(dot, 4)
		end
		Style.image({ Position = UDim2.fromOffset(50, 8), Size = UDim2.fromOffset(32, 32), Parent = btn }, "pick_iron", Colors.gold)
		fit(label({ Position = UDim2.fromOffset(2, 46), Size = UDim2.new(1, -4, 0, 18), Text = skin.name, TextSize = 9, TextColor3 = skin.trailColor, Parent = btn }), 13)
		local req = fit(label({ Position = UDim2.fromOffset(4, 66), Size = UDim2.new(1, -8, 0, 18), Text = "", TextSize = 7, TextColor3 = Colors.textDim, Parent = btn }), 10)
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
		c.stroke.Color = equipped and Colors.gold or Colors.panelLight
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
-- one row per goal (always the next step). Every step gives a permanent boost.
function UI:buildGoals()
	local p = self:page("goals")
	local info = rowFrame(p, 58, 0)
	info:FindFirstChildOfClass("UIStroke").Color = Colors.gold
	fit(label({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 18), Text = "YOUR GOAL BOOSTS (FOREVER)", TextSize = 10, TextColor3 = Colors.gold, Parent = info }), 13)
	self.goalSum = fit(label({ Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 30), Text = "", TextSize = 10, TextWrapped = true, Parent = info }), 13)
	for i, g in Config.Goals do
		local row = rowFrame(p, 58, i)
		Style.image({ Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(34, 34), Parent = row }, g.icon, Colors.gold)
		local desc = fit(label({ Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -158, 0, 18), Text = "", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 13)
		local back = make("Frame", { Position = UDim2.fromOffset(50, 30), Size = UDim2.new(1, -158, 0, 18), BackgroundColor3 = C(10, 10, 14), Parent = row })
		Style.corner(back, 5)
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gold, Parent = back })
		Style.corner(fill, 5)
		local prog = fit(label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 9, ZIndex = 2, Parent = back }), 12)
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(92, 42), Text = "", TextSize = 9, Parent = row }, function()
			self.app:claimGoal(g.stat)
		end)
		self.goalRows[g.stat] = { row = row, desc = desc, fill = fill, prog = prog, btn = btn, recolor = recolor, goal = g, order = i }
	end
end

function UI:claimableGoals()
	local st = self.app.state
	local n = 0
	for _, g in Config.Goals do
		local _, target = Stats.goalNext(st, g)
		if target and Stats.statValue(st, g.stat) >= target then
			n += 1
		end
	end
	return n
end

function UI:refreshGoals()
	local st = self.app.state
	local t = Stats.goalTotals(st)
	local parts = {}
	for _, k in { "coins", "golem", "gems", "luck", "xp" } do
		if t[k] > 0 then
			table.insert(parts, "+" .. math.floor(t[k] * 100 + 0.5) .. "% " .. Config.RelicStatName[k])
		end
	end
	self.goalSum.Text = #parts > 0 and table.concat(parts, "   ") or "FINISH A GOAL FOR YOUR FIRST ONE!"
	for stat, r in self.goalRows do
		local g = r.goal
		local _, target = Stats.goalNext(st, g)
		local v = Stats.statValue(st, stat)
		local per = "+" .. math.floor(Config.GoalBoost[g.boost] * 100 + 0.5) .. "%\n" .. Config.RelicStatName[g.boost]
		if not target then
			r.desc.Text = g.name
			r.prog.Text = "ALL DONE!"
			r.fill.Size = UDim2.fromScale(1, 1)
			r.fill.BackgroundColor3 = Colors.xp
			r.btn.Text = "DONE"
			r.recolor(Colors.grey)
			r.row.LayoutOrder = 1000 + r.order
		else
			local done = v >= target
			local text = string.format(g.desc, Format.num(target))
			if target == 1 then -- "1 BOSS", not "1 BOSSES"
				text = string.gsub(string.gsub(string.gsub(text, "BOSSES", "BOSS"), "PETS", "PET"), "1 TIMES", "ONCE")
			end
			r.desc.Text = text
			r.prog.Text = Format.num(math.min(v, target)) .. " / " .. Format.num(target)
			r.fill.Size = UDim2.fromScale(math.clamp(v / target, 0, 1), 1)
			r.fill.BackgroundColor3 = done and Colors.xp or Colors.gold
			r.btn.Text = done and "CLAIM!" or per
			r.recolor(done and Colors.green or Colors.panel)
			r.row.LayoutOrder = (done and 0 or 100) + r.order
		end
	end
end

---------------------------------------------------------------- daily
function UI:buildDaily()
	local p = self:page("daily")
	local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = p })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(72, 76), CellPadding = UDim2.fromOffset(5, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	self.dayCells = {}
	for d = 1, 7 do
		local cell = Style.slot({ LayoutOrder = d, Parent = grid })
		fit(label({ Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 14), Text = "DAY " .. d, TextSize = 8, Parent = cell }), 12)
		Style.gem({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(28, 28), Parent = cell })
		local amt = fit(label({ Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, 16), Text = "", TextSize = 10, TextColor3 = Colors.gem, Parent = cell }), 14)
		self.dayCells[d] = { cell = cell, amt = amt }
	end
	self.dailyBtn, self.dailyRecolor = Style.button({ Size = UDim2.new(1, -24, 0, 50), Text = "CLAIM", TextSize = 12, Color = Colors.gem, LayoutOrder = 2, Parent = p }, function()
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
		c.cell.BackgroundColor3 = (dayNum <= streak) and C(30, 110, 60) or (dayNum == nextDay and st.dailyReady) and C(150, 40, 130) or Colors.slot
	end
	if st.dailyReady then
		self.dailyBtn.Text = "CLAIM DAY " .. nextDay .. "!"
		self.dailyRecolor(Colors.gem)
	else
		self.dailyBtn.Text = "COME BACK TOMORROW"
		self.dailyRecolor(Colors.grey)
	end
end

---------------------------------------------------------------- store
-- products with random items inside (odds shown before buying), and money that could buy random items:
-- both are hidden where Roblox does not allow paid random items
local RANDOM_PRODUCTS = { cosmiccrate = "cosmic", cosmiccrate5 = "cosmic", vault = "vault", keys5 = "gem", starter = "cosmic" }
local BUYS_RANDOM = { coins = true, coinsbig = true, gems = true, gemsbig = true }
local PERM_OF = {}
for _, pu in Config.PermUpgrades do
	PERM_OF[pu.product] = pu.id
end
function UI:buildStore()
	local p = self:page("store")
	local order = 0
	local function add(item, isPass)
		order += 1
		local random = RANDOM_PRODUCTS[item.key] ~= nil and not isPass
		local row = rowFrame(p, random and 100 or 54, order)
		Style.image({ Position = UDim2.fromOffset(8, 10), Size = UDim2.fromOffset(34, 34), Parent = row }, item.icon or "icon_store", Colors.gold)
		fit(label({ Position = UDim2.fromOffset(50, 7), Size = UDim2.new(1, -150, 0, 18), Text = item.name, TextSize = 10, TextColor3 = isPass and Colors.gold or Colors.gem, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 14)
		local desc = fit(label({ Position = UDim2.fromOffset(50, 27), Size = UDim2.new(1, -150, 0, 14), Text = item.desc, TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 11)
		local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 10), Size = UDim2.fromOffset(90, 38), Text = item.id == 0 and "SOON" or ("R$ " .. tostring(item.price or "")), TextSize = 10, Color = item.id == 0 and Colors.grey or Colors.green, Parent = row }, function()
			if item.id == 0 then
				return
			end
			if isPass then
				if (self.app.state.passes or {})[item.key] or item.retired then
					self:toast("YOU ALREADY OWN THIS", Colors.blue)
					return
				end
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.id)
			else
				self.app:buyProduct(item.key)
			end
		end)
		local tagText = (Config.StoreTags or {})[item.key]
		if tagText then
			local tag = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, -6), Size = UDim2.fromOffset(84, 15), BackgroundColor3 = Colors.red, ZIndex = 3, Parent = row })
			Style.corner(tag, 5)
			label({ Size = UDim2.fromScale(1, 1), Text = tagText, TextSize = 7, ZIndex = 4, Parent = tag })
		end
		local odds = random and fit(label({ Position = UDim2.fromOffset(8, 52), Size = UDim2.new(1, -16, 0, 44), Text = "", TextSize = 7, TextColor3 = Colors.textDim, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 11) or nil
		table.insert(self.storeRows, { item = item, isPass = isPass, btn = btn, recolor = recolor, row = row, desc = desc, odds = odds, perm = PERM_OF[item.key] })
	end
	label({ Size = UDim2.new(1, -4, 0, 20), Text = "GAME PASSES", TextSize = 10, LayoutOrder = 0, Parent = p })
	for _, gp in Config.GamePasses do
		add(gp, true)
	end
	order += 1
	label({ Size = UDim2.new(1, -4, 0, 20), Text = "BOOSTS", TextSize = 10, LayoutOrder = order, Parent = p })
	local OWN_SECTION = { minerpass = true, bpskip = true } -- sold on the MINER PASS page
	for _, pr in Config.Products do
		if not OWN_SECTION[pr.key] then
			add(pr, false)
		end
	end
	order += 1
end

-- products that give random items (hidden where paid random items aren't allowed)

function UI:refreshStore()
	local st = self.app.state
	local passes = st.passes or {}
	-- must match gemPack() on the server
	local gemScale = (1 + (Config.zoneDepth(st.bestZone or 1) - 1) / 2) * 3 ^ math.min(30, st.ascensions or 0)
	for _, r in self.storeRows do
		local key = r.item.key
		if r.isPass then
			if passes[key] then
				r.btn.Text = "OWNED"
				r.recolor(Colors.grey)
			end
			r.row.Visible = not r.item.retired or passes[key] == true
		end
		if not r.isPass and r.item.id ~= 0 then
			local blocked = Stats.productBlocked(key, st)
			r.btn.Text = blocked and "OWNED" or ("R$ " .. tostring(r.item.price or ""))
			r.recolor(blocked and Colors.grey or Colors.green)
		end
		if not r.isPass then
			r.row.Visible = not ((RANDOM_PRODUCTS[key] or BUYS_RANDOM[key]) and st.paidRandom == false) and not (key == "starter" and st.starterBought)
			if r.item.retired then
				r.row.Visible = r.perm ~= nil and Stats.permLevel(st, r.perm) >= 1 -- old PERMA upgrades: only their owners see them
			end
			-- odds for anything random (shown before buying)
			if r.odds then
				r.odds.Text = "ODDS PER ITEM: " .. Stats.crateOddsText(Stats.crateById(RANDOM_PRODUCTS[key]), st, st.passes, (st.luckLeft or 0) > 0)
			end
			-- show exactly what you get right now
			if key == "coins" then
				r.desc.Text = "+" .. Format.num(Stats.incomeCoins(st, 10)) .. " COINS"
			elseif key == "coinsbig" then
				r.desc.Text = "+" .. Format.num(Stats.incomeCoins(st, 60)) .. " COINS"
			elseif key == "gems" then
				r.desc.Text = "+" .. Format.num(math.floor(Config.GemPacks.gems * gemScale)) .. " GEMS"
			elseif key == "gemsbig" then
				r.desc.Text = "+" .. Format.num(math.floor(Config.GemPacks.gemsbig * gemScale)) .. " GEMS"
			elseif key == "skipgolem" then
				local here = Config.Zones[st.zone or 1]
				local nz = Config.gate(st.zone or 1, st.finalKills)
				r.desc.Text = nz.final and ("BEAT " .. (here.golem or "THE FINAL BOSS")) or ("BEAT " .. (here.golem or "THE BOSS"))
			elseif key == "starter" then
				r.desc.Text = "3 COSMIC CRATES + " .. Format.num(math.floor(Config.GemPacks.starter * gemScale)) .. " GEMS + X2 COINS"
			end
		end
	end
end

---------------------------------------------------------------- banner, toast, popup
function UI:buildBanner(root)
	self.banner = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(BOARD_X + BW / 2, 230),
		Size = UDim2.fromOffset(BW + 100, 50),
		Text = "",
		TextSize = 26,
		TextStrokeTransparency = 0,
		ZIndex = 20,
		Parent = root,
	})
	self.bannerStroke = make("UIStroke", { Thickness = 3, Color = Colors.outline, Parent = self.banner })
	self.banner.Visible = false
	self.bannerScale = make("UIScale", { Parent = self.banner })
	self.bannerGlyph = Glyph.attach(self.banner, 2.2)
	self.bannerTime = 0
end

function UI:showBanner(text, color)
	self.banner.Text = text
	self.banner.TextColor3 = color or Colors.gold
	if self.bannerGlyph.active then
		self.bannerGlyph:fade(0)
	else
		self.banner.TextTransparency = 0
		self.banner.TextStrokeTransparency = 0
		self.bannerStroke.Transparency = 0
	end
	self.banner.Visible = true
	self.banner.Rotation = math.random(-4, 4)
	self.bannerTime = 2.2
	self.bannerScale.Scale = 1.8
	TweenService:Create(self.bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UI:buildToast(root)
	self.toastBox = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(BOARD_X + BW / 2, BOARD_Y + BH - 80),
		Size = UDim2.fromOffset(420, 36),
		BackgroundColor3 = C(140, 30, 60),
		Visible = false,
		ZIndex = 20,
		Parent = root,
	})
	Style.corner(self.toastBox, 10)
	Style.stroke(self.toastBox, 2.5)
	self.toastText = fit(label({ Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), Text = "", TextSize = 11, ZIndex = 21, Parent = self.toastBox }), 15)
	self.toastTime = 0
end

-- short error / info line near the bottom of the board
function UI:toast(text, color)
	self.toastText.Text = text
	self.toastBox.BackgroundColor3 = color or C(140, 30, 60)
	self.toastBox.Visible = true
	self.toastTime = 2
end

function UI:buildPopup(root)
	local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30, Parent = self.gui })
	local box = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(480, 240), ZIndex = 31, Edge = Colors.gem, Parent = shade })
	local sc = make("UIScale", { Parent = box })
	self.popupTitle = label({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 18, TextColor3 = Colors.gold, ZIndex = 32, Parent = box })
	Glyph.attach(self.popupTitle, 2)
	self.popupBody = fit(label({ Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -40, 0, 100), Text = "", TextSize = 11, TextWrapped = true, ZIndex = 32, Parent = box }), 16)
	local function closed(action)
		shade.Visible = false
		self.popupAction = nil
		if action then
			action()
		end
		-- the next message, if one was waiting
		local nxt = table.remove(self.popupQueue, 1)
		if nxt and not shade.Visible then
			self:showPopup(table.unpack(nxt, 1, 5))
		end
	end
	self.popupQueue = {}
	local btn = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(220, 48), Text = "OK", TextSize = 12, ZIndex = 32, Parent = box }, function()
		if shade.Visible then
			closed(self.popupAction)
		end
	end)
	-- "not now": every question (REBIRTH? ASCEND?) can be answered with no
	self.popupNo = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.27, 0, 1, -18), Size = UDim2.fromOffset(190, 48), Text = "NOT NOW", TextSize = 12, Color = Colors.grey, Visible = false, ZIndex = 32, Parent = box }, function()
		if shade.Visible then
			closed(nil)
		end
	end)
	self.popupCancel = function()
		if shade.Visible and self.popupNo.Visible then
			closed(nil)
			return true
		end
		return false
	end
	self.popupBtn = btn
	self.popup = shade
	self.popupScale = sc
end

-- one message at a time: the others wait in line. question = true adds a NOT NOW button.
function UI:showPopup(title, body, button, action, question)
	if self.popup.Visible then
		if self.popupTitle.Text ~= title then
			table.insert(self.popupQueue, { title, body, button, action, question })
		end
		return
	end
	self.popupNo.Visible = question == true
	self.popupBtn.Position = UDim2.new(question and 0.71 or 0.5, 0, 1, -18)
	self.popupTitle.Text = title
	self.popupBody.Text = body
	self.popupBtn.Text = button or "OK"
	self.popupAction = action
	self.popup.Visible = true
	self.popupScale.Scale = 0.6
	TweenService:Create(self.popupScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

---------------------------------------------------------------- refresh
local REFRESH = {
	shop = "refreshShop",
	carts = "refreshCarts",
	dig = "refreshDig",
	rebirth = "refreshRebirth",
	skills = "refreshSkills",
	dex = "refreshDex",
	ascend = "refreshAscend",
	trails = "refreshTrails",
	goals = "refreshGoals",
	daily = "refreshDaily",
	store = "refreshStore",
	crates = "refreshCrates",
	relics = "refreshGear",
	auto = "refreshAuto",
	pets = "refreshPets",
	quests = "refreshQuests",
	leaders = "refreshBoards",
	gifts = "refreshGifts",
	spin = "refreshSpin",
	index = "refreshIndex",
	minerpass = "refreshPass",
	event = "refreshEvent",
	friends = "refreshFriends",
}

function UI:refresh()
	local app = self.app
	local st = app.state
	self.bestCoins = math.max(self.bestCoins, st.coins)
	self.coinsLabel.Text = Format.num(st.coins)
	self.rateLabel.Text = (st.cpm or 0) > 0 and ("+" .. Format.num(st.cpm) .. "\nPER MIN") or ""
	self.gemsLabel.Text = Format.num(st.gems)
	local showGems = (st.gems or 0) > 0 or (st.rebirths or 0) > 0
	self.gemIcon.Visible = showGems
	self.gemsLabel.Visible = showGems
	self.levelLabel.Text = "LEVEL " .. st.level
	local showDust = (st.stardust or 0) > 0 or (st.ascensions or 0) > 0
	self.dustIcon.Visible = showDust
	self.dustLabel.Visible = showDust
	self.dustLabel.Text = Format.num(st.stardust or 0)
	self:refreshEquipped()
	self:layoutSections()
	if self.slotCount ~= app.stats.skillSlots then
		self:buildHotbarSlots()
	end
	self.xpFill.Size = UDim2.fromScale(math.clamp(st.xp / math.max(1, st.xpNeed), 0, 1), 1)
	local z = Mine.zone(st.zone)
	self.zoneLabel.Text = "ZONE " .. st.zone .. ": " .. z.name
	self.zoneLabel.TextColor3 = Style.lighten(z.tint, 0.3)
	self.zoneBox:FindFirstChildOfClass("UIStroke").Color = z.tint
	self.boardEdge.Color = z.tint:Lerp(Colors.panelLight, 0.6)
	self.bgGradient.Color = ColorSequence.new(Style.lighten(z.sky, 0.15), Style.darken(z.sky, 0.75))
	if self.bgZone ~= st.zone then
		self.bgZone = st.zone
		self.world:setZone(z, "bg_zone_" .. st.zone)
		local nz = Config.Zones[st.zone + 1]
		if nz then
			self.world:preload({ nz.bg or ("bg_zone_" .. st.zone + 1) })
		end
	end
	self.hint.Visible = not app.stats.autoDrop
	self:tutorialStep()

	-- badges: one reason each, only when you can act
	local badges = {}
	local coins = st.coins
	-- pets: a free slot with a pet waiting, or an unequipped pet stronger than an equipped one
	do
		local eq = Stats.petEquipped(st)
		local weakest = math.huge
		local on = {}
		for _, e in eq do
			on[e.u] = true
			weakest = math.min(weakest, Stats.petPower(e))
		end
		if #eq < Stats.petSlots(st) then
			weakest = -1
		end
		for _, e in st.pets or {} do
			if not on[e.u] and Stats.petPower(e) > weakest then
				badges.pets = true
				break
			end
		end
		-- no pets yet and the first egg is affordable
		if #(st.pets or {}) == 0 then
			local cost = Stats.eggCost(Config.Eggs[1], st)
			badges.pets = badges.pets or coins >= cost
		end
	end
	local pc = Stats.nextPickaxeCost(st.pick)
	badges.shop = (pc ~= nil and coins >= pc)
	for _, u in Config.Upgrades do
		local lvl = st.upgrades[u.id] or 0
		if lvl < Stats.upgradeCap(u.id, st.zone) and coins >= Stats.upgradeCost(u.id, lvl) and (lvl > 0 or self.bestCoins >= u.baseCost * 0.4) then
			badges.shop = true
		end
	end
	for k = 1, Config.Board.Carts do
		if coins >= Stats.cartCost(k, st.carts[k] or 0) and (st.carts[k] or 0) < Config.Carts.max then
			badges.carts = true
		end
	end
	local nxt = Config.gate(st.zone, st.finalKills)
	badges.dig = not st.digging and coins >= nxt.digCost
	badges.rebirth = st.zone >= math.max(Config.Rebirth.minZone, Stats.rebirthStartZone(st.ascensions) + 1)
	badges.goals = self:claimableGoals() > 0
	badges.daily = st.dailyReady == true
	badges.crates = (st.keys or 0) > 0
	badges.quests = self:claimableQuests() > 0
	badges.gifts = self:claimableGifts() > 0
	badges.spin = self:freeSpins() + (st.spins or 0) > 0
	badges.event = (st.flakes or 0) >= 25 or self:calendarReady() > 0
	badges.minerpass = self:claimablePass()
	self:checkWorldUnlocks()
	badges.ascend = st.zone >= Config.Ascend.minZone
	for _, c in Config.Constellations do
		local lvl = (st.constellations or {})[c.id] or 0
		if lvl < c.max and (st.stardust or 0) >= Stats.constellationCost(c.id, lvl) then
			badges.ascend = true
		end
	end
	-- a freshly unlocked skill sitting unequipped with free slots
	local free = 0
	for i = 1, app.stats.skillSlots do
		if ((st.loadout or {})[i] or "") == "" then
			free += 1
		end
	end
	if free > 0 then
		for _, sk in Config.Skills do
			if (st.bestZone or 1) >= sk.unlock and not Stats.isEquipped(st, sk.id) then
				badges.skills = true
			end
		end
	end
	for id, sec in self.sections do
		sec.badge.Visible = badges[id] == true and not self.openSet[id]
	end
	for id, t in self.leftBtns do
		t.dot.Visible = badges[id] == true and not self.openSet[id]
	end
	if self.tabs then
		for tid, t in self.tabs do
			local on = false
			for _, sec in SECTIONS do
				if sec.tab == tid and badges[sec.id] then
					on = true
				end
			end
			t.dot.Visible = on and self.tab ~= tid
		end
	end

	self:refreshGoal()
	self:refreshHotbar()
	for id in self.openSet do
		local f = REFRESH[id]
		if f then
			self[f](self)
		end
	end
end

function UI:tick(clock)
	local dt = clock - (self.lastClock or clock)
	self.lastClock = clock
	-- once a second: live timers (spin wheel, gifts)
	if clock - (self.lastSecond or 0) >= 1 then
		self.lastSecond = clock
		if self.openSet.spin then
			self:refreshSpin()
		end
		if self.openSet.gifts then
			self:refreshGifts()
		end
	end
	if self.bannerTime > 0 then
		self.bannerTime -= dt
		if self.bannerTime < 0.5 then
			local a = 1 - math.max(0, self.bannerTime) / 0.5
			if self.bannerGlyph.active then
				self.bannerGlyph:fade(a)
			else
				self.banner.TextTransparency = a
				self.banner.TextStrokeTransparency = a
				self.bannerStroke.Transparency = a
			end
		end
		if self.bannerTime <= 0 then
			self.banner.Visible = false
		end
	end
	if self.toastTime > 0 then
		self.toastTime -= dt
		if self.toastTime <= 0 then
			self.toastBox.Visible = false
		end
	end
	-- wobble the "!" badges so they catch the eye
	local wob = 1 + 0.12 * math.sin(clock * 7)
	for _, sec in self.sections do
		if sec.badge.Visible then
			sec.badgeScale.Scale = wob
		end
	end
	self.hotT = (self.hotT or 0) - dt
	if self.hotT <= 0 then
		self.hotT = 0.2
		self:refreshHotbar()
	end
end

require(script.Parent.Extras)(UI)
require(script.Parent.Extras2)(UI)
require(script.Parent.Extras3)(UI)
require(script.Parent.Extras4)(UI)
require(script.Parent.Extras5)(UI)
require(script.Parent.Extras6)(UI)
require(script.Parent.Extras7)(UI)
do
	local orig = UI.refreshAscend
	UI.refreshAscend = function(self)
		orig(self)
		self:refreshMilestones()
	end
end

return UI
