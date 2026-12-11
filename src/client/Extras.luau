-- v0.9 screens: RELICS (crates + collection), DAILY QUESTS, LEADERBOARDS,
-- the crate-opening reel and the SETTINGS panel. Installed onto the UI class.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Style = require(script.Parent.Style)

local make = Style.make
local label = Style.label
local Colors = Style.Colors
local C = Color3.fromRGB

local function fit(lbl, maxSize)
	lbl.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = maxSize or lbl.TextSize, MinTextSize = 7, Parent = lbl })
	return lbl
end

local function rowFrame(parent, h, order)
	return Style.slot({ Size = UDim2.new(1, -4, 0, h), LayoutOrder = order, Parent = parent })
end

local function bar(parent, props)
	local back = make("Frame", { BackgroundColor3 = C(10, 6, 24), Parent = parent })
	for k, v in props do
		back[k] = v
	end
	Style.corner(back, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gold, Parent = back })
	Style.corner(fill, 5)
	return back, fill
end

local function product(key)
	for _, p in Config.Products do
		if p.key == key then
			return p
		end
	end
	return nil
end

local STAT_COLOR = { coins = Colors.gold, gems = Colors.gem, golem = C(255, 120, 160), luck = C(120, 255, 120), xp = Colors.xp }

return function(UI)
	---------------------------------------------------------------- RELICS
	function UI:buildRelics()
		local p = self:page("relics")
		self.relicCells = {}
		self.crateRows = {}
		local info = rowFrame(p, 64, 0)
		info:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		self.relicInfo = fit(label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20), Text = "", TextSize = 10, TextColor3 = Colors.gold, Parent = info }), 14)
		self.relicBonus = fit(label({ Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 36), Text = "", TextSize = 9, TextWrapped = true, Parent = info }), 12)

		for i, cr in Config.Crates do
			local row = rowFrame(p, 62, i)
			Style.image({ Position = UDim2.fromOffset(6, 7), Size = UDim2.fromOffset(48, 48), Parent = row }, cr.icon, Colors.gold)
			fit(label({ Position = UDim2.fromOffset(60, 4), Size = UDim2.new(1, -164, 0, 18), Text = cr.name, TextSize = 11, TextColor3 = cr.currency == "robux" and Colors.gem or Colors.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 14)
			local odds = fit(label({ Position = UDim2.fromOffset(60, 22), Size = UDim2.new(1, -164, 0, 14), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Parent = row }), 10)
			local desc = fit(label({ Position = UDim2.fromOffset(60, 38), Size = UDim2.new(1, -164, 0, 14), Text = cr.desc, TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 10)
			local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(96, 44), Text = "OPEN", TextSize = 9, Parent = row }, function()
				self.app:openCrate(cr.id)
			end)
			self.crateRows[cr.id] = { odds = odds, desc = desc, btn = btn, recolor = recolor }
		end

		-- auto open (game pass)
		local autoRow = make("Frame", { Size = UDim2.new(1, -4, 0, 34), BackgroundTransparency = 1, LayoutOrder = 10, Parent = p })
		self.autoOpenBtn, self.autoOpenRecolor = Style.button({ Size = UDim2.new(1, 0, 1, 0), Text = "AUTO OPEN: OFF", TextSize = 9, Color = Colors.grey, Parent = autoRow }, function()
			local passes = self.app.state.passes or {}
			if not passes.autoopen then
				self:show("store")
				self.app.ui:toast("AUTO OPEN IS A GAME PASS", Colors.orange)
				return
			end
			local cycle = { [""] = "miner", miner = "gem", gem = "" }
			local nxt = cycle[self.app.autoOpen or ""]
			self.app.autoOpen = nxt ~= "" and nxt or nil
			self:refreshRelics()
		end)

		fit(label({ Size = UDim2.new(1, -4, 0, 20), Text = "YOUR RELIC PICKAXES (TAP TO EQUIP)", TextSize = 10, TextColor3 = Colors.gem, LayoutOrder = 11, Parent = p }), 13)
		local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 12, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(74, 96), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
		for i, rel in Config.Relics do
			local rar = Config.Rarities[rel.rarity]
			local cell = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, LayoutOrder = i, Parent = grid })
			Style.corner(cell, 8)
			local stroke = Style.stroke(cell, 2.5, rar.color)
			make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 255, 255), C(150, 140, 190)), Parent = cell })
			local img = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(46, 46), Parent = cell }, rel.img, rar.color)
			local name = fit(label({ Position = UDim2.fromOffset(2, 50), Size = UDim2.new(1, -4, 0, 14), Text = rel.name, TextSize = 7, TextColor3 = rar.color, TextWrapped = true, Parent = cell }), 9)
			local stars = fit(label({ Position = UDim2.fromOffset(2, 64), Size = UDim2.new(1, -4, 0, 12), Text = "", TextSize = 7, TextColor3 = Colors.gold, Parent = cell }), 9)
			local bonus = fit(label({ Position = UDim2.fromOffset(2, 77), Size = UDim2.new(1, -4, 0, 14), Text = "", TextSize = 7, TextColor3 = STAT_COLOR[rel.stat], Parent = cell }), 9)
			local tag = make("Frame", { Position = UDim2.fromOffset(-4, -4), Size = UDim2.fromOffset(22, 18), BackgroundColor3 = Colors.green, Visible = false, ZIndex = 3, Parent = cell })
			Style.corner(tag, 6)
			Style.stroke(tag, 2)
			label({ Size = UDim2.fromScale(1, 1), Text = "E", TextSize = 9, ZIndex = 4, Parent = tag })
			cell.Activated:Connect(function()
				if ((self.app.state.relics or {})[rel.id] or 0) > 0 then
					self.app:equipRelic(rel.id)
				else
					self.app.ui:toast("NOT FOUND YET - OPEN CRATES!", Colors.grey)
				end
			end)
			self.relicCells[rel.id] = { cell = cell, img = img, name = name, stars = stars, bonus = bonus, tag = tag, stroke = stroke }
		end
	end

	function UI:refreshRelics()
		local app = self.app
		local st = app.state
		local owned = st.relics or {}
		local equip = st.relicEquip or {}
		local slots = Stats.relicSlots(st, st.passes)
		local uniq = Stats.relicUnique(st)
		self.relicInfo.Text = "FOUND " .. uniq .. "/" .. #Config.Relics .. "   EQUIPPED " .. math.min(#equip, slots) .. "/" .. slots .. "   FREE CRATES: " .. (st.keys or 0)
		local t = Stats.relicTotals(st, st.passes)
		local parts = {}
		for _, k in { "coins", "golem", "gems", "luck", "xp" } do
			if t[k] > 0 then
				table.insert(parts, "+" .. Format.num(math.floor(t[k] * 100)) .. "% " .. Config.RelicStatName[k])
			end
		end
		table.insert(parts, "+" .. math.floor(uniq * Config.RelicCollectionBonus * 100) .. "% COINS (COLLECTION)")
		self.relicBonus.Text = table.concat(parts, "  ")

		for _, cr in Config.Crates do
			local r = self.crateRows[cr.id]
			local odds = Stats.rarityOdds(Stats.crateLuck(cr, st, st.passes))
			local function pct(i)
				local v = odds[i] * 100
				return v >= 1 and string.format("%.1f%%", v) or string.format("%.2f%%", v)
			end
			r.odds.Text = string.format("<font color='#FFBE28'>LEG %s</font>  <font color='#FF3C78'>MYTH %s</font>  <font color='#3CFFC8'>SECRET %s</font>", pct(4), pct(5), pct(6))
			if cr.currency == "robux" then
				local pr = product("cosmiccrate")
				r.btn.Text = (pr and pr.id ~= 0) and ("R$ " .. pr.price) or "SOON"
				r.recolor((pr and pr.id ~= 0) and Colors.gem or Colors.grey)
			elseif cr.currency == "gems" and (st.keys or 0) > 0 then
				r.btn.Text = "FREE! (" .. st.keys .. ")"
				r.recolor(Colors.green)
			else
				local cost, cur = Stats.crateCost(cr, st)
				local have = cur == "coins" and st.coins or st.gems
				r.btn.Text = Format.num(cost) .. (cur == "coins" and " COINS" or " GEMS")
				r.recolor(have >= cost and (cur == "coins" and Colors.green or Colors.gem) or Colors.grey)
			end
		end

		local passes = st.passes or {}
		if not passes.autoopen then
			self.autoOpenBtn.Text = "AUTO OPEN (GAME PASS)"
			self.autoOpenRecolor(Colors.grey)
		elseif app.autoOpen then
			self.autoOpenBtn.Text = "AUTO OPEN: " .. string.upper(app.autoOpen) .. " CRATE"
			self.autoOpenRecolor(Colors.green)
		else
			self.autoOpenBtn.Text = "AUTO OPEN: OFF"
			self.autoOpenRecolor(Colors.blue)
		end

		for _, rel in Config.Relics do
			local c = self.relicCells[rel.id]
			local n = owned[rel.id] or 0
			local rar = Config.Rarities[rel.rarity]
			if n > 0 then
				c.img.ImageColor3 = C(255, 255, 255)
				c.img.ImageTransparency = 0
				c.name.Text = rel.name
				local s = Stats.relicStars(n)
				c.stars.Text = s > 0 and string.rep("*", s) or rar.name
				c.bonus.Text = "+" .. Format.num(math.floor(Stats.relicBonus(rel.id, n) * 100)) .. "% " .. Config.RelicStatName[rel.stat]
			else
				c.img.ImageColor3 = C(0, 0, 0)
				c.img.ImageTransparency = 0.35
				c.name.Text = "???"
				c.stars.Text = rar.name
				c.bonus.Text = ""
			end
			local on = table.find(equip, rel.id) ~= nil
			c.tag.Visible = on
			c.cell.BackgroundColor3 = on and C(30, 70, 50) or Colors.slot
		end
	end

	---------------------------------------------------------------- crate reveal
	function UI:buildCrateReveal()
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.4, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40, Parent = self.gui })
		local box = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 330), ZIndex = 41, Edge = Colors.gold, Parent = shade })
		local sc = make("UIScale", { Parent = box })
		local title = label({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 18, TextColor3 = Colors.gold, ZIndex = 42, Parent = box })
		local window = make("Frame", { Position = UDim2.fromOffset(20, 48), Size = UDim2.new(1, -40, 0, 110), BackgroundColor3 = C(10, 6, 24), ClipsDescendants = true, ZIndex = 42, Parent = box })
		Style.corner(window, 10)
		local reel = make("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 43, Parent = window })
		local marker = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Colors.gold, ZIndex = 46, Parent = window })
		Style.stroke(marker, 1.5)
		local results = make("Frame", { Position = UDim2.fromOffset(20, 166), Size = UDim2.new(1, -40, 0, 100), BackgroundTransparency = 1, ZIndex = 42, Parent = box })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = results })
		local btn = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(200, 44), Text = "NICE!", TextSize = 12, ZIndex = 42, Parent = box }, function()
			self:hideCrateReveal()
		end)
		self.crate = { shade = shade, box = box, sc = sc, title = title, window = window, reel = reel, results = results, btn = btn, stroke = box:FindFirstChildOfClass("UIStroke") }
	end

	function UI:hideCrateReveal()
		self.crate.shade.Visible = false
		self.crateBusy = false
	end

	local CELL = 96
	function UI:showCrateReveal(crateId, list)
		local cr = self.crate
		if not cr then
			return
		end
		local app = self.app
		local crate = Stats.crateById(crateId)
		self.crateBusy = true
		self.crateSeq = (self.crateSeq or 0) + 1
		local seq = self.crateSeq
		local quick = app.autoOpen ~= nil
		cr.title.Text = (crate and crate.name or "CRATE") .. (#list > 1 and (" x" .. #list) or "")
		cr.title.TextColor3 = Colors.gold
		cr.btn.Visible = false
		for _, ch in cr.reel:GetChildren() do
			ch:Destroy()
		end
		for _, ch in cr.results:GetChildren() do
			if not ch:IsA("UIListLayout") then
				ch:Destroy()
			end
		end
		-- fill the reel with random relics weighted like the crate, the winner at slot TARGET
		local best = list[1]
		for _, r in list do
			if Stats.relicById[r.id].rarity > Stats.relicById[best.id].rarity then
				best = r
			end
		end
		local TARGET = quick and 14 or 34
		local luck = crate and Stats.crateLuck(crate, app.state, app.state.passes) or 1
		local rnd = Random.new()
		for i = 1, TARGET + 4 do
			local id = i == TARGET and best.id or Stats.rollRelic(luck, rnd:NextNumber(), rnd:NextNumber())
			local rel = Stats.relicById[id]
			local rar = Config.Rarities[rel.rarity]
			local f = make("Frame", { Position = UDim2.fromOffset((i - 1) * CELL + 4, 6), Size = UDim2.fromOffset(CELL - 8, 98), BackgroundColor3 = Style.darken(rar.color, 0.6), ZIndex = 44, Parent = cr.reel })
			Style.corner(f, 8)
			Style.stroke(f, 2.5, rar.color)
			Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(70, 70), ZIndex = 45, Parent = f }, rel.img, rar.color)
		end
		local w = cr.window.AbsoluteSize.X > 0 and (cr.window.AbsoluteSize.X / (self.root:FindFirstChildOfClass("UIScale").Scale)) or 520
		cr.reel.Position = UDim2.fromOffset(0, 0)
		local jitter = (rnd:NextNumber() - 0.5) * (CELL * 0.6)
		local endX = -((TARGET - 0.5) * CELL - w / 2) + jitter
		cr.shade.Visible = true
		cr.sc.Scale = 0.6
		TweenService:Create(cr.sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local dur = quick and 1.1 or 3
		TweenService:Create(cr.reel, TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(endX, 0) }):Play()
		-- tick sounds while spinning
		task.spawn(function()
			local last = 0
			local t0 = os.clock()
			while os.clock() - t0 < dur and self.crateSeq == seq do
				local x = -cr.reel.Position.X.Offset
				local idx = math.floor((x + w / 2) / CELL)
				if idx ~= last then
					last = idx
					app:sound("hit", 0, 1.4)
				end
				task.wait(0.02)
			end
		end)
		task.delay(dur + 0.1, function()
			if self.crateSeq ~= seq then
				return
			end
			local topRar = Config.Rarities[Stats.relicById[best.id].rarity]
			cr.title.Text = topRar.name .. "!"
			cr.title.TextColor3 = topRar.color
			if Stats.relicById[best.id].rarity >= 4 then
				app:sound("jackpot", 0)
				app.board:celebrate(topRar.color, 60)
			else
				app:sound("levelup", 0)
			end
			for _, r in list do
				local rel = Stats.relicById[r.id]
				local rar = Config.Rarities[rel.rarity]
				local card = make("Frame", { Size = UDim2.fromOffset(#list > 3 and 84 or 140, 98), BackgroundColor3 = Style.darken(rar.color, 0.55), ZIndex = 43, Parent = cr.results })
				Style.corner(card, 8)
				Style.stroke(card, 2.5, rar.color)
				Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(52, 52), ZIndex = 44, Parent = card }, rel.img, rar.color)
				fit(label({ Position = UDim2.fromOffset(3, 54), Size = UDim2.new(1, -6, 0, 18), Text = rel.name, TextSize = 9, TextColor3 = rar.color, TextWrapped = true, ZIndex = 44, Parent = card }), 11)
				local s = Stats.relicStars(r.count)
				fit(label({ Position = UDim2.fromOffset(3, 74), Size = UDim2.new(1, -6, 0, 18), Text = r.count == 1 and "NEW!" or ("STAR UP! " .. string.rep("*", s)), TextSize = 9, TextColor3 = r.count == 1 and Colors.xp or Colors.gold, ZIndex = 44, Parent = card }), 11)
				local cs = make("UIScale", { Scale = 0.3, Parent = card })
				TweenService:Create(cs, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			cr.btn.Visible = true
			if quick then
				task.delay(1.2, function()
					if self.crateSeq == seq then
						self:hideCrateReveal()
					end
				end)
			end
		end)
	end

	---------------------------------------------------------------- QUESTS
	function UI:buildQuests()
		local p = self:page("quests")
		self.questRows = {}
		self.questTimer = fit(label({ Size = UDim2.new(1, -4, 0, 20), Text = "", TextSize = 9, TextColor3 = Colors.textDim, LayoutOrder = 0, Parent = p }), 12)
		for i = 1, 3 do
			local row = rowFrame(p, 58, i)
			Style.image({ Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(34, 34), Parent = row }, "icon_quest", Colors.gold)
			local text = fit(label({ Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -150, 0, 18), Text = "", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 13)
			local back, fill = bar(row, { Position = UDim2.fromOffset(50, 28), Size = UDim2.new(1, -150, 0, 12) })
			local prog = fit(label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 8, ZIndex = 3, Parent = back }), 10)
			local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(92, 40), Text = "CLAIM", TextSize = 10, Parent = row }, function()
				self.app:claimQuest(i)
			end)
			self.questRows[i] = { text = text, fill = fill, prog = prog, btn = btn, recolor = recolor }
		end
		fit(label({ Size = UDim2.new(1, -4, 0, 30), Text = "EACH QUEST: GEMS + 1 FREE GEM CRATE.\nFINISH ALL 3 FOR +" .. Config.QuestReward.bonusKeys .. " BONUS CRATES!", TextSize = 8, TextColor3 = Colors.gem, TextWrapped = true, LayoutOrder = 9, Parent = p }), 11)
	end

	function UI:claimableQuests()
		local q = self.app.state.quests
		local n = 0
		for _, it in (q and q.list) or {} do
			if not it.claimed and it.have >= it.need then
				n += 1
			end
		end
		return n
	end

	function UI:refreshQuests()
		local q = self.app.state.quests
		local left = 86400 - (os.time() % 86400)
		self.questTimer.Text = "NEW QUESTS IN " .. math.floor(left / 3600) .. "H " .. math.floor((left % 3600) / 60) .. "M"
		for i, r in self.questRows do
			local it = q and q.list and q.list[i]
			if it then
				r.text.Text = string.upper(it.text)
				r.fill.Size = UDim2.fromScale(math.clamp(it.have / it.need, 0, 1), 1)
				r.fill.BackgroundColor3 = it.have >= it.need and Colors.xp or Colors.gold
				r.prog.Text = Format.num(math.max(0, it.have)) .. " / " .. Format.num(it.need)
				if it.claimed then
					r.btn.Text = "DONE"
					r.recolor(Colors.grey)
				elseif it.have >= it.need then
					r.btn.Text = "CLAIM!"
					r.recolor(Colors.green)
				else
					r.btn.Text = "CLAIM"
					r.recolor(Colors.grey)
				end
			end
		end
	end

	---------------------------------------------------------------- LEADERBOARDS
	local function boardText(id, v)
		v = v or 0
		if id == "coins" then
			return Format.num(10 ^ (v / 1e6) - 1)
		elseif id == "asc" then
			return math.floor(v / 1000) .. " ASC  " .. (v % 1000) .. " RB"
		elseif id == "relics" then
			return Format.num(v) .. " PTS"
		elseif id == "time" then
			return math.floor(v / 60) .. "H " .. (v % 60) .. "M"
		end
		return tostring(v)
	end

	function UI:buildBoards()
		local p = self:page("leaders")
		self.boardTab = Config.Leaderboards[1].id
		self.boardTabs = {}
		local tabs = make("Frame", { Size = UDim2.new(1, -4, 0, 30), BackgroundTransparency = 1, LayoutOrder = 0, Parent = p })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = tabs })
		local n = #Config.Leaderboards
		for _, b in Config.Leaderboards do
			local btn, recolor = Style.button({ Size = UDim2.new(1 / n, -4, 1, 0), Text = b.name, TextSize = 7, Color = Colors.grey, Parent = tabs }, function()
				self.boardTab = b.id
				self:refreshBoards()
			end)
			self.boardTabs[b.id] = recolor
		end
		self.boardMine = fit(label({ Size = UDim2.new(1, -4, 0, 20), Text = "", TextSize = 9, TextColor3 = Colors.gold, LayoutOrder = 1, Parent = p }), 12)
		self.boardRows = {}
		for i = 1, 25 do
			local row = rowFrame(p, 30, 1 + i)
			local rank = label({ Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(30, 30), Text = "#" .. i, TextSize = 9, TextColor3 = i == 1 and Colors.gold or (i <= 3 and C(220, 220, 240) or Colors.textDim), Parent = row })
			local av = make("ImageLabel", { Position = UDim2.fromOffset(36, 3), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Colors.panelDark, Parent = row })
			Style.corner(av, 12)
			local name = fit(label({ Position = UDim2.fromOffset(66, 0), Size = UDim2.new(1, -176, 1, 0), Text = "", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 12)
			local val = fit(label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(104, 30), Text = "", TextSize = 9, TextColor3 = Colors.gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = row }), 12)
			row.Visible = false
			self.boardRows[i] = { row = row, rank = rank, av = av, name = name, val = val }
		end
		self.boardEmpty = fit(label({ Size = UDim2.new(1, -4, 0, 40), Text = "LOADING... (LEADERBOARDS UPDATE EVERY 2 MINUTES)", TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, LayoutOrder = 40, Parent = p }), 11)
	end

	function UI:refreshBoards()
		if os.clock() - (self.boardsFetched or -999) > 30 then
			self.boardsFetched = os.clock()
			task.spawn(function()
				local ok, data = pcall(function()
					return ReplicatedStorage.Remotes.GetBoards:InvokeServer()
				end)
				if ok and data then
					self.boardData = data
					self:refreshBoards()
				end
			end)
		end
		for id, recolor in self.boardTabs do
			recolor(id == self.boardTab and Colors.blue or Colors.grey)
		end
		local d = self.boardData and self.boardData[self.boardTab]
		local top = d and d.top or {}
		self.boardMine.Text = "YOU: " .. boardText(self.boardTab, d and d.mine or 0)
		for i, r in self.boardRows do
			local e = top[i]
			r.row.Visible = e ~= nil
			if e then
				r.name.Text = e.name
				r.val.Text = boardText(self.boardTab, e.value)
				r.av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. e.userId .. "&w=48&h=48"
				r.row.BackgroundColor3 = e.userId == Players.LocalPlayer.UserId and C(40, 70, 50) or Colors.slot
			end
		end
		self.boardEmpty.Visible = #top == 0
	end

	---------------------------------------------------------------- SETTINGS
	local TOGGLES = {
		{ key = "pegSounds", name = "ORE HIT SOUNDS" },
		{ key = "dropSounds", name = "PICKAXE DROP SOUNDS" },
		{ key = "coinSounds", name = "NUGGET / COIN SOUNDS" },
		{ key = "popups", name = "SMALL NUMBER POPUPS" },
		{ key = "shake", name = "SCREEN SHAKE" },
		{ key = "lowFx", name = "LOW EFFECTS (FASTER)" },
		{ key = "relicLook", name = "PICKAXES LOOK LIKE MY RELIC" },
	}

	function UI:buildSettings()
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 35, Parent = self.gui })
		local box = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 470), ZIndex = 36, Edge = Colors.neon, Parent = shade })
		local sc = make("UIScale", { Parent = box })
		label({ Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 28), Text = "SETTINGS", TextSize = 18, TextColor3 = Colors.neon, ZIndex = 37, Parent = box })
		local y = 48
		self.settingRows = {}
		local function slider(key, name)
			label({ Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(170, 30), Text = name, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 37, Parent = box })
			local back, fill = bar(box, { Position = UDim2.fromOffset(232, y + 8), Size = UDim2.fromOffset(130, 14), ZIndex = 37 })
			fill.ZIndex = 38
			fill.BackgroundColor3 = Colors.neon
			Style.button({ Position = UDim2.fromOffset(196, y + 1), Size = UDim2.fromOffset(30, 28), Text = "-", TextSize = 12, Color = Colors.blue, ZIndex = 37, Parent = box }, function()
				self.app:setSetting(key, math.max(0, math.floor((self.app.settings[key] - 0.1) * 10 + 0.5) / 10))
				self:refreshSettings()
			end)
			Style.button({ Position = UDim2.fromOffset(368, y + 1), Size = UDim2.fromOffset(30, 28), Text = "+", TextSize = 12, Color = Colors.blue, ZIndex = 37, Parent = box }, function()
				self.app:setSetting(key, math.min(1, math.floor((self.app.settings[key] + 0.1) * 10 + 0.5) / 10))
				self:refreshSettings()
			end)
			local pct = label({ Position = UDim2.fromOffset(232, y + 8), Size = UDim2.fromOffset(130, 14), Text = "", TextSize = 7, ZIndex = 39, Parent = box })
			self.settingRows[key] = { fill = fill, pct = pct }
			y += 38
		end
		slider("music", "MUSIC VOLUME")
		slider("sfx", "SOUND FX VOLUME")
		y += 4
		for _, t in TOGGLES do
			label({ Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(280, 30), Text = t.name, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 37, Parent = box })
			local btn, recolor = Style.button({ Position = UDim2.fromOffset(330, y + 1), Size = UDim2.fromOffset(80, 28), Text = "", TextSize = 9, ZIndex = 37, Parent = box }, function()
				self.app:setSetting(t.key, not self.app.settings[t.key])
				self:refreshSettings()
			end)
			self.settingRows[t.key] = { btn = btn, recolor = recolor }
			y += 34
		end
		Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(200, 42), Text = "DONE", TextSize = 12, ZIndex = 37, Parent = box }, function()
			shade.Visible = false
		end)
		self.settingsShade = shade
		self.settingsScale = sc
	end

	function UI:refreshSettings()
		local set = self.app.settings
		for key, r in self.settingRows do
			if r.fill then
				r.fill.Size = UDim2.fromScale(set[key], 1)
				r.pct.Text = math.floor(set[key] * 100 + 0.5) .. "%"
			else
				r.btn.Text = set[key] and "ON" or "OFF"
				r.recolor(set[key] and Colors.green or Colors.grey)
			end
		end
	end

	function UI:openSettings()
		self:refreshSettings()
		self.settingsShade.Visible = true
		self.settingsScale.Scale = 0.6
		TweenService:Create(self.settingsScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

end
