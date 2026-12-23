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
local Glyph = require(script.Parent.Glyph)

local make = Style.make
local label = Style.label
local Colors = Style.Colors
local C = Color3.fromRGB

local function fit(lbl, maxSize)
	return Style.fitText(lbl, maxSize or lbl.TextSize)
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
	local function relicCell(self, parent, rel, order)
		local rar = Config.Rarities[rel.rarity]
		local cell = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, LayoutOrder = order, Parent = parent })
		Style.corner(cell, 8)
		local stroke = Style.stroke(cell, 2.5, rar.color)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 255, 255), C(150, 140, 190)), Parent = cell })
		local img = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = cell }, rel.img, rar.color)
		local name = fit(label({ Position = UDim2.fromOffset(2, 48), Size = UDim2.new(1, -4, 0, 14), Text = rel.name, TextSize = 7, TextColor3 = rar.color, TextWrapped = true, Parent = cell }), 9)
		local stars = fit(label({ Position = UDim2.fromOffset(2, 63), Size = UDim2.new(1, -4, 0, 12), Text = "", TextSize = 7, TextColor3 = Colors.gold, Parent = cell }), 9)
		local bonus = fit(label({ Position = UDim2.fromOffset(2, 76), Size = UDim2.new(1, -4, 0, 14), Text = "", TextSize = 7, TextColor3 = STAT_COLOR[rel.stat], Parent = cell }), 9)
		local tag = make("Frame", { Position = UDim2.fromOffset(-4, -4), Size = UDim2.fromOffset(22, 18), BackgroundColor3 = Colors.green, Visible = false, ZIndex = 3, Parent = cell })
		Style.corner(tag, 6)
		Style.stroke(tag, 2)
		label({ Size = UDim2.fromScale(1, 1), Text = "E", TextSize = 9, ZIndex = 4, Parent = tag })
		if rel.pass or rar.rainbow then
			local wt = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -4), Size = UDim2.fromOffset(30, 14), BackgroundColor3 = rel.pass and Colors.gold or C(255, 120, 255), ZIndex = 3, Parent = cell })
			Style.corner(wt, 5)
			label({ Size = UDim2.fromScale(1, 1), Text = rel.pass and "PASS" or "EXOTIC", TextSize = 5, ZIndex = 4, Parent = wt })
			if rar.rainbow then
				make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 80, 80)), ColorSequenceKeypoint.new(0.33, C(255, 255, 80)), ColorSequenceKeypoint.new(0.66, C(80, 255, 255)), ColorSequenceKeypoint.new(1, C(255, 80, 255)) }), Parent = stroke })
			end
		end
		if rel.world or rel.event then
			local wt = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -4), Size = UDim2.fromOffset(30, 14), BackgroundColor3 = rel.world and Config.WorldById[rel.world].tint or Config.Frostfall.color, ZIndex = 3, Parent = cell })
			Style.corner(wt, 5)
			label({ Size = UDim2.fromScale(1, 1), Text = rel.world and "WORLD" or "EVENT", TextSize = 5, ZIndex = 4, Parent = wt })
		end
		cell.Activated:Connect(function()
			if ((self.app.state.relics or {})[rel.id] or 0) > 0 then
				self.app:equipRelic(rel.id)
			else
				self.app.ui:toast("NOT FOUND YET - " .. (rel.pass and "MINER PASS EXCLUSIVE" or (rel.world and ("FROM THE " .. Config.WorldById[rel.world].name .. " CRATE") or (rel.event and "FROSTFALL EVENT: FROM THE FROST CRATE" or "OPEN CRATES!"))), Colors.grey)
			end
		end)
		self.relicCells[rel.id] = { cell = cell, img = img, name = name, stars = stars, bonus = bonus, tag = tag, stroke = stroke }
	end

	function UI:buildRelics()
		local p = self:page("relics")
		self.relicCells = {}
		self.crateRows = {}
		local info = rowFrame(p, 64, 0)
		info:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		self.relicInfo = fit(label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20), Text = "", TextSize = 10, TextColor3 = Colors.gold, Parent = info }), 14)
		self.relicBonus = fit(label({ Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 36), Text = "", TextSize = 9, TextWrapped = true, Parent = info }), 12)

		-- how many to open at once: 1 / 2 / 3 / 5 / 10
		local countRow = make("Frame", { Size = UDim2.new(1, -4, 0, 30), BackgroundTransparency = 1, LayoutOrder = 0, Parent = p })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = countRow })
		label({ Size = UDim2.fromOffset(54, 30), Text = "OPEN:", TextSize = 9, Parent = countRow })
		self.countBtns = {}
		for _, n in Config.CrateCounts do
			local b, rc = Style.button({ Size = UDim2.fromOffset(46, 30), Text = "x" .. n, TextSize = 10, Color = Colors.grey, Parent = countRow }, function()
				self.app.crateCount = n
				self:refreshRelics()
			end)
			self.countBtns[n] = rc
		end
		info.LayoutOrder = -1

		for i, cr in Config.Crates do
			local row = rowFrame(p, 98, i)
			Style.image({ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(48, 48), Parent = row }, cr.icon, Colors.gold)
			fit(label({ Position = UDim2.fromOffset(60, 16), Size = UDim2.new(1, -164, 0, 22), Text = cr.name, TextSize = 11, TextColor3 = cr.currency == "robux" and Colors.gem or (cr.world and Config.WorldById[cr.world].tint or Colors.text), TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 14)
			local odds = fit(label({ Position = UDim2.fromOffset(8, 55), Size = UDim2.new(1, -16, 0, 40), TextWrapped = true, Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Parent = row }), 11)
			local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(96, 44), Text = "OPEN", TextSize = 9, Parent = row }, function()
				self.app:openCrate(cr.id)
			end)
			self.crateRows[cr.id] = { row = row, odds = odds, btn = btn, recolor = recolor }
		end

		-- auto open (game pass): a drop-down list of crates + skip animation
		local autoWrap = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 20, Parent = p })
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = autoWrap })
		local autoRow = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 1, Parent = autoWrap })
		local drop = Style.slot({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = autoWrap })
		make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = drop })
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = drop })
		self.autoDrop = drop
		local function pick(id)
			self.app.autoOpen = id
			drop.Visible = false
			self:refreshRelics()
			self:toast(id and ("AUTO OPENING " .. Stats.crateById(id).name) or "AUTO OPEN STOPPED", id and Colors.green or Colors.orange)
		end
		local function fillDrop()
			for _, ch in drop:GetChildren() do
				if ch:IsA("GuiObject") then
					ch:Destroy()
				end
			end
			local order = 0
			local function item(text, icon, color, id)
				order += 1
				local b = Style.button({ Size = UDim2.new(1, 0, 0, 34), Text = "", Color = color, LayoutOrder = order, Parent = drop }, function()
					pick(id)
				end)
				if icon then
					Style.image({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = b.ZIndex + 1, Parent = b }, icon)
				end
				fit(label({ Position = UDim2.fromOffset(icon and 40 or 10, 0), Size = UDim2.new(1, -50, 1, 0), Text = text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = b.ZIndex + 1, Parent = b }), 13)
				if id == self.app.autoOpen then
					Style.stroke(b, 3, Colors.gold)
				end
			end
			item("OFF", nil, self.app.autoOpen and Colors.red or Colors.grey, nil)
			for _, cr in Config.Crates do
				if cr.currency ~= "robux" and Stats.crateOpen(cr, self.app.state) then
					item(cr.name, cr.icon, cr.id == self.app.autoOpen and Colors.green or Colors.panelLight, cr.id)
				end
			end
		end
		self.autoOpenBtn, self.autoOpenRecolor = Style.button({ Size = UDim2.new(0.62, -2, 1, 0), Text = "AUTO OPEN: OFF  v", TextSize = 9, Color = Colors.grey, Parent = autoRow }, function()
			local passes = self.app.state.passes or {}
			if not passes.autoopen then
				self:show("store")
				self.app.ui:toast("AUTO OPEN IS A GAME PASS", Colors.orange)
				return
			end
			if not drop.Visible then
				fillDrop()
			end
			drop.Visible = not drop.Visible
		end)
		self.skipAnimBtn, self.skipAnimRecolor = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.38, -2, 1, 0), Text = "", TextSize = 9, Color = Colors.grey, Parent = autoRow }, function()
			self.app:setSetting("quickCrate", not self.app.settings.quickCrate)
			self:refreshRelics()
		end)

		fit(label({ Size = UDim2.new(1, -4, 0, 20), Text = "RELICS", TextSize = 10, TextColor3 = Colors.gem, LayoutOrder = 21, Parent = p }), 13)
		-- v0.16.7 equip best / AUTO BEST (pets + gear + nugget skin)
		local bestRow = make("Frame", { Size = UDim2.new(1, -4, 0, 32), BackgroundTransparency = 1, LayoutOrder = 22, Parent = p })
		Style.button({ Size = UDim2.new(0.5, -2, 1, 0), Text = "EQUIP BEST", TextSize = 9, Color = Colors.green, Parent = bestRow }, function()
			self.app:petAction("best")
		end)
		self.relicAutoBest, self.relicAutoBestRc = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -2, 1, 0), Text = "AUTO BEST: ON", TextSize = 9, Color = Colors.green, Parent = bestRow }, function()
			self.app:petAction("autobest", self.app.state.autoBest == false)
		end)
		local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 25, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(74, 94), CellPadding = UDim2.fromOffset(4, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
		fit(label({ Size = UDim2.new(1, -4, 0, 20), Text = "NUGGET SKINS", TextSize = 9, TextColor3 = Colors.gold, TextWrapped = true, LayoutOrder = 26, Parent = p }), 12)
		local grid2 = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 27, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(74, 94), CellPadding = UDim2.fromOffset(4, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid2 })
		for i, rel in Config.Relics do
			relicCell(self, rel.kind == "nugget" and grid2 or grid, rel, rel.rarity * 100 + i)
		end
	end

	function UI:refreshRelics()
		local app = self.app
		local st = app.state
		local owned = st.relics or {}
		local equip = st.relicEquip or {}
		local slots = Stats.relicSlots(st, st.passes)
		local uniq = Stats.relicUnique(st)
		local ab = st.autoBest ~= false
		self.relicAutoBest.Text = ab and "AUTO BEST: ON" or "AUTO BEST: OFF"
		self.relicAutoBestRc(ab and Colors.green or Colors.grey)
		local used = 0
		for _, id in equip do
			local r = Stats.relicById[id]
			if r and r.kind ~= "nugget" then
				used += 1
			end
		end
		self.relicInfo.Text = "FOUND " .. uniq .. "/" .. #Config.Relics .. "   EQUIPPED " .. math.min(used, slots) .. "/" .. slots .. "   FREE CRATES: " .. (st.keys or 0)
		local t = Stats.relicTotals(st, st.passes)
		local parts = {}
		for _, k in { "coins", "golem", "gems", "luck", "xp" } do
			if t[k] > 0 then
				table.insert(parts, "+" .. Format.num(math.floor(t[k] * 100)) .. "% " .. Config.RelicStatName[k])
			end
		end
		table.insert(parts, "+" .. math.floor(uniq * Config.RelicCollectionBonus * 100) .. "% COINS (COLLECTION)")
		self.relicBonus.Text = table.concat(parts, "  ")
		local cnt = self.app.crateCount or 1
		for n, rc in self.countBtns do
			rc(n == cnt and Colors.blue or Colors.grey)
		end

		for _, cr in Config.Crates do
			local r = self.crateRows[cr.id]
			local visible = true
			if cr.world and (st.bestZone or 1) < Config.WorldById[cr.world].unlock then
				visible = false -- themed-zone crates unlock once you reach that zone
			end
			if cr.currency == "robux" and st.paidRandom == false then
				visible = false -- paid random items are not allowed for this player
			end
			if cr.event and not Config.frostfallActive(os.time()) and (st.flakes or 0) < (cr.cost or 1) then
				visible = false -- event over and no flakes left
			end
			r.row.Visible = visible
			r.row.LayoutOrder = (cr.event and -200 or 0) + (cr.world and (st.world == cr.world and -100 or 100) or 0) + table.find(Config.Crates, cr) -- this zone's crate first
			if visible then
				local odds = Stats.rarityOdds(Stats.crateLuck(cr, st, st.passes), cr.minRarity)
				local function pct(i)
					local v = odds[i] * 100
					return v >= 1 and string.format("%.1f%%", v) or (v >= 0.01 and string.format("%.2f%%", v) or string.format("%.3f%%", v))
				end
				local cp = Config.CratePet[cr.id]
				r.odds.Text = Stats.oddsLine(Stats.crateLuck(cr, st, st.passes), true, cr.minRarity) .. (cp and string.format("  + %s PET %.2g%%", cp.name, cp.chance * 100) or "")
				local can, why = Stats.crateOpen(cr, st)
				if cr.currency == "robux" then
					local pr = product(cr.product)
					r.btn.Text = (pr and pr.id ~= 0) and ("R$ " .. pr.price) or "SOON"
					r.recolor((pr and pr.id ~= 0) and Colors.gem or Colors.grey)
				elseif not can then
					r.btn.Text = why
					r.recolor(Colors.grey)
				elseif cr.id == "gem" and (st.keys or 0) > 0 then
					r.btn.Text = "FREE x" .. math.min(cnt, st.keys) .. " (" .. st.keys .. ")"
					r.recolor(Colors.green)
				else
					local cost, cur = Stats.crateCost(cr, st)
					local have = st[cur] or 0
					r.btn.Text = (cnt > 1 and ("x" .. cnt .. " ") or "") .. Format.num(cost * cnt) .. " " .. string.upper(cur == "stardust" and "dust" or cur)
					r.recolor(have >= cost * cnt and Colors.green or (have >= cost and Colors.orange or Colors.grey))
				end
			end
		end

		local passes = st.passes or {}
		if not passes.autoopen then
			self.autoOpenBtn.Text = "AUTO OPEN (LOCKED)"
			self.autoOpenRecolor(Colors.grey)
		elseif app.autoOpen then
			self.autoOpenBtn.Text = "AUTO: " .. Stats.crateById(app.autoOpen).name .. "  v"
			self.autoOpenRecolor(Colors.green)
		else
			self.autoOpenBtn.Text = "AUTO OPEN: OFF  v"
			self.autoOpenRecolor(Colors.blue)
		end
		self.skipAnimBtn.Text = app.settings.quickCrate and "ANIMATION: OFF" or "ANIMATION: ON"
		self.skipAnimRecolor(app.settings.quickCrate and Colors.grey or Colors.green)

		for _, rel in Config.Relics do
			local c = self.relicCells[rel.id]
			local n = owned[rel.id] or 0
			local rar = Config.Rarities[rel.rarity]
			if n > 0 then
				c.img.ImageColor3 = C(255, 255, 255)
				c.img.ImageTransparency = 0
				c.name.Text = rel.name
				local s = Stats.relicStars(n)
				local shiny = (st.shiny or {})[rel.id]
				c.stars.Text = (shiny and "SHINY " or "") .. (s >= Config.RelicMaxStars and "MAX *****" or (s > 0 and string.rep("*", s) or rar.name))
				c.stars.TextColor3 = shiny and C(255, 255, 255) or Colors.gold
				c.bonus.Text = "+" .. Format.num(math.floor(Stats.relicBonus(rel.id, n, shiny) * 100)) .. "% " .. Config.RelicStatName[rel.stat]
				if shiny and not c.shinyGrad then
					c.shinyGrad = make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 120, 220)), ColorSequenceKeypoint.new(0.5, C(255, 255, 160)), ColorSequenceKeypoint.new(1, C(120, 220, 255)) }), Parent = c.stroke })
				end
			else
				c.img.ImageColor3 = C(0, 0, 0)
				c.img.ImageTransparency = 0.35
				c.name.Text = "???"
				c.stars.Text = rar.name
				c.bonus.Text = ""
			end
			local on
			if rel.kind == "nugget" then
				on = st.nuggetSkin == rel.id
			else
				on = table.find(equip, rel.id) ~= nil
			end
			c.tag.Visible = on
			c.cell.BackgroundColor3 = on and C(30, 70, 50) or Colors.slot
		end
	end

	---------------------------------------------------------------- loot feed (quick / auto opening)
	function UI:buildLootFeed()
		local feed = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -96), Size = UDim2.fromOffset(190, 260), BackgroundTransparency = 1, ZIndex = 30, Parent = self.boardFrame })
		make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3), Parent = feed })
		self.lootFeed = feed
		self.lootOrder = 0
	end

	function UI:pushLoot(r)
		local rel = Stats.relicById[r.id]
		local rar = Config.Rarities[rel.rarity]
		self.lootOrder += 1
		local row = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Style.darken(rar.color, 0.65), BackgroundTransparency = 0.1, LayoutOrder = self.lootOrder, ZIndex = 30, Parent = self.lootFeed })
		Style.corner(row, 6)
		Style.stroke(row, 2, rar.color)
		Style.image({ Position = UDim2.fromOffset(3, 1), Size = UDim2.fromOffset(28, 28), ZIndex = 31, Parent = row }, rel.img, rar.color)
		local status = r.refund and ("+" .. Format.num(r.refund) .. (r.refundCur == "coins" and " COINS" or " GEMS")) or (r.count == 1 and "NEW!" or ("STAR " .. Stats.relicStars(r.count) .. "!"))
		fit(label({ Position = UDim2.fromOffset(34, 1), Size = UDim2.new(1, -38, 0, 15), Text = rel.name, TextSize = 8, TextColor3 = rar.color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31, Parent = row }), 10)
		fit(label({ Position = UDim2.fromOffset(34, 15), Size = UDim2.new(1, -38, 0, 13), Text = rar.name .. "  " .. status, TextSize = 7, TextColor3 = r.count == 1 and Colors.xp or Colors.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31, Parent = row }), 9)
		local kids = {}
		for _, ch in self.lootFeed:GetChildren() do
			if ch:IsA("Frame") then
				table.insert(kids, ch)
			end
		end
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		while #kids > 7 do
			table.remove(kids, 1):Destroy()
		end
		task.delay(5, function()
			if row.Parent then
				row:Destroy()
			end
		end)
	end

	---------------------------------------------------------------- crate reveal: one reel per item, click to skip
	local CELL = 84
	function UI:buildCrateReveal()
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(4, 0, 14), BackgroundTransparency = 0.3, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40, Parent = self.gui })
		local box = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(660, 300), BackgroundColor3 = C(30, 16, 58), ZIndex = 41, Edge = Colors.gold, Parent = shade })
		local sc = make("UIScale", { Parent = box })
		-- soft halo behind the panel
		local halo = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 220, 1, 220), ImageTransparency = 0.55, ZIndex = 40, Parent = box }, Colors.gold)
		-- diagonal stripes for texture
		local stripes = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 41, Parent = box })
		Style.corner(stripes, 10)
		for k = -6, 14 do
			make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, k * 56, 0.5, 0), Size = UDim2.new(0, 16, 2, 0), Rotation = 30, BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.96, BorderSizePixel = 0, ZIndex = 41, Parent = stripes })
		end
		-- ribbon header with the crate on it
		local ribbon = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -20), Size = UDim2.fromOffset(400, 48), BackgroundColor3 = Colors.gold, ZIndex = 43, Parent = box })
		Style.corner(ribbon, 14)
		Style.stroke(ribbon, 3)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 255, 255)), ColorSequenceKeypoint.new(0.5, C(235, 235, 235)), ColorSequenceKeypoint.new(0.51, C(185, 185, 185)), ColorSequenceKeypoint.new(1, C(140, 140, 140)) }), Parent = ribbon })
		local crateIcon = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0.5, -4), Size = UDim2.fromOffset(76, 76), Rotation = -10, ZIndex = 45, Parent = ribbon }, "crate_miner")
		local title = label({ Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -54, 1, 0), Text = "", TextSize = 20, TextColor3 = C(255, 255, 255), TextScaled = true, ZIndex = 44, Parent = ribbon })
		title.TextScaled = false
		Glyph.attach(title, 2.2)
		local hint = label({ Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 16), Text = "TAP TO SKIP", TextSize = 9, TextColor3 = Colors.textDim, ZIndex = 42, Parent = box })
		local rows = make("Frame", { Position = UDim2.fromOffset(16, 54), Size = UDim2.new(1, -32, 1, -112), BackgroundTransparency = 1, ZIndex = 42, Parent = box })
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rows })
		local okBtn = Style.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -6, 1, -10), Size = UDim2.fromOffset(180, 44), Text = "NICE!", TextSize = 14, ZIndex = 42, Parent = box }, function()
			self:hideCrateReveal()
		end)
		local againBtn = Style.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 6, 1, -10), Size = UDim2.fromOffset(180, 44), Text = "OPEN AGAIN", TextSize = 13, Color = Colors.blue, ZIndex = 42, Parent = box }, function()
			local id = self.crate.lastId
			self:hideCrateReveal()
			if id then
				self.app:openCrate(id)
			end
		end)
		-- always-there controls: stop auto opening, skip the animation from now on
		local stopBtn = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(112, 24), Text = "STOP AUTO", TextSize = 9, Color = Colors.red, ZIndex = 44, Visible = false, Parent = box }, function()
			self.app.autoOpen = nil
			self.crate.auto = false
			self.crate.stopBtn.Visible = false
			self:toast("AUTO OPEN STOPPED", Colors.orange)
			self:refreshRelics()
		end)
		local animBtn, animRecolor = Style.button({ AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(112, 24), Text = "SKIP ANIM", TextSize = 9, Color = Colors.grey, ZIndex = 44, Parent = box }, function()
			local on = not self.app.settings.quickCrate
			self.app:setSetting("quickCrate", on)
			self:toast(on and "CRATE ANIMATION HIDDEN" or "CRATE ANIMATION ON", Colors.blue)
			if on then
				-- finish this one now: the rest go straight to the loot feed
				if self.crate.spinning then
					self:finishReels()
				end
				self:hideCrateReveal()
			end
			self:refreshRelics()
		end)
		shade.Activated:Connect(function()
			if self.crate.spinning then
				self:finishReels()
			elseif self.crate.hero then
				self:closeHero()
			end
		end)
		-- spinning light rays behind the box for big pulls
		local rays = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, Visible = false, ZIndex = 40, Parent = shade })
		local rayParts = {}
		for i = 1, 12 do
			local r = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 1400), Rotation = i * 15, BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 40, Parent = rays })
			make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = r })
			table.insert(rayParts, r)
		end
		local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 49, Active = false, Parent = shade })
		local boxStroke = box:FindFirstChildOfClass("UIStroke")
		self.crate = { ribbon = ribbon, crateIcon = crateIcon, halo = halo, stopBtn = stopBtn, animBtn = animBtn, animRecolor = animRecolor, shade = shade, box = box, sc = sc, title = title, hint = hint, rows = rows, okBtn = okBtn, againBtn = againBtn, rays = rays, rayParts = rayParts, flash = flash, boxStroke = boxStroke, reels = {} }
		game:GetService("RunService").RenderStepped:Connect(function(dt)
			local cr = self.crate
			if cr.rays.Visible then
				cr.rays.Rotation += dt * 25
				if cr.rainbow then
					local h = (os.clock() * 0.5) % 1
					for i, rp in cr.rayParts do
						rp.BackgroundColor3 = Color3.fromHSV((h + i / 12) % 1, 0.6, 1)
					end
					cr.ribbon.BackgroundColor3 = Color3.fromHSV(h, 0.6, 1)
					if cr.boxStroke then
						cr.boxStroke.Color = Color3.fromHSV(h, 0.7, 1)
					end
				end
			end
		end)
	end

	function UI:hideCrateReveal()
		local cr = self.crate
		self:clearFx()
		cr.hero = nil
		cr.shade.Visible = false
		cr.spinning = false
		cr.rays.Visible = false
		cr.rainbow = false
		if cr.boxStroke then
			cr.boxStroke.Color = Colors.gold
		end
		self.crateBusy = false
	end

	-- confetti burst across the whole screen
	function UI:confetti(color, n)
		local shade = self.crate.shade
		for _ = 1, n do
			local col = color and (math.random() < 0.6 and color or C(255, 255, 255)) or Color3.fromHSV(math.random(), 0.7, 1)
			local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(math.random(), 0, 0, -20), Size = UDim2.fromOffset(math.random(6, 12), math.random(10, 18)), Rotation = math.random(0, 360), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 48, Parent = shade })
			local dur = 1.6 + math.random() * 1.4
			TweenService:Create(f, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(f.Position.X.Scale + (math.random() - 0.5) * 0.3, 0, 1.1, 0), Rotation = f.Rotation + math.random(-720, 720) }):Play()
			task.delay(dur, function()
				f:Destroy()
			end)
		end
	end

	function UI:finishReels()
		local cr = self.crate
		if not cr.spinning then
			return
		end
		cr.spinning = false
		self.crateSeq = (self.crateSeq or 0) + 1
		for _, rl in cr.reels do
			if rl.tween then
				rl.tween:Cancel()
			end
			rl.strip.Position = UDim2.fromOffset(rl.endX, 0)
		end
		self:revealResults()
	end

	function UI:revealResults()
		local cr = self.crate
		local app = self.app
		local best = 1
		local anyShiny = false
		for _, rl in cr.reels do
			local r = rl.result
			local rel = Stats.relicById[r.id]
			local rar = Config.Rarities[rel.rarity]
			best = math.max(best, rel.rarity)
			rl.name.Text = rel.name
			rl.name.TextColor3 = rar.color
			if r.refund then
				rl.status.Text = "MAXED: +" .. Format.num(r.refund) .. (r.refundCur == "coins" and " COINS" or " GEMS")
				rl.status.TextColor3 = r.refundCur == "coins" and Colors.gold or Colors.gem
			elseif r.count == 1 then
				rl.status.Text = rar.name .. "  NEW!"
				rl.status.TextColor3 = Colors.xp
			else
				local s = Stats.relicStars(r.count)
				rl.status.Text = "UPGRADED! " .. string.rep("*", s) .. "  +" .. math.floor(40 * s) .. "%"
				rl.status.TextColor3 = Colors.gold
			end
			if r.shiny then
				anyShiny = true
				rl.status.Text = "SHINY! x" .. Config.ShinyMult .. " BONUS   " .. rl.status.Text
				rl.status.TextColor3 = C(255, 255, 255)
				rl.name.Text = "SHINY " .. rel.name
				local g = make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 120, 220)), ColorSequenceKeypoint.new(0.5, C(255, 255, 160)), ColorSequenceKeypoint.new(1, C(120, 220, 255)) }), Parent = rl.name })
				task.spawn(function()
					while g.Parent do
						g.Rotation = (g.Rotation + 6) % 360
						task.wait(0.03)
					end
				end)
			end
			rl.window.BackgroundColor3 = Style.darken(rar.color, 0.7)
			local cs = rl.card:FindFirstChildOfClass("UIStroke")
			if cs then
				cs.Color = rar.color
				cs.Transparency = 0
			end
			if rel.rarity >= 4 then
				local st = Style.stroke(rl.window, 3, rar.color)
				TweenService:Create(st, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 6 }):Play()
			end
		end
		local topRar = Config.Rarities[best]
		-- v0.12: the big rarity moment (Extras4)
		local bestR
		for _, rl in cr.reels do
			local r = rl.result
			local rr = Stats.relicById[r.id].rarity + (r.shiny and 0.5 or 0)
			if not bestR or rr > bestR.rr then
				bestR = { r = r, rr = rr }
			end
		end
		if bestR then
			self:crateFx(bestR.r)
		end
		cr.title.Text = (best >= 6 and (topRar.name .. "!!!") or (topRar.name .. "!")) .. (anyShiny and "  + SHINY!" or "")
		cr.ribbon.BackgroundColor3 = topRar.color
		cr.halo.ImageColor3 = topRar.color
		TweenService:Create(cr.crateIcon, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 10 }):Play()
		cr.hint.Visible = false
		cr.okBtn.Visible = true
		cr.againBtn.Visible = cr.lastId ~= nil and Stats.crateById(cr.lastId).currency ~= "robux"
	end

	function UI:showCrateReveal(crateId, list)
		local cr = self.crate
		if not cr then
			return
		end
		local app = self.app
		local crate = Stats.crateById(crateId)
		-- quick mode (animation hidden): no popup, just the loot feed
		if app.settings.quickCrate then
			for _, r in list do
				self:pushLoot(r)
				local rel = Stats.relicById[r.id]
				if rel.rarity >= 4 or r.shiny then
					self:showBanner((r.shiny and "SHINY " or "") .. Config.Rarities[rel.rarity].name .. ": " .. rel.name .. "!", Config.Rarities[rel.rarity].color)
					app:sound("jackpot", 0)
				end
			end
			self:refresh()
			return
		end
		self.crateBusy = true
		self.crateSeq = (self.crateSeq or 0) + 1
		local seq = self.crateSeq
		cr.lastId = crateId
		cr.title.Text = (crate and crate.name or "CRATE") .. (#list > 1 and (" x" .. #list) or "")
		cr.ribbon.BackgroundColor3 = Colors.gold
		cr.halo.ImageColor3 = Colors.gold
		cr.crateIcon.Rotation = -10
		Style.setImage(cr.crateIcon, crate and crate.icon or "crate_miner")
		cr.hint.Visible = true
		cr.okBtn.Visible = false
		cr.againBtn.Visible = false
		cr.rays.Visible = false
		cr.rainbow = false
		if cr.boxStroke then
			cr.boxStroke.Color = Colors.gold
		end
		local auto = app.autoOpen ~= nil
		cr.auto = auto
		cr.stopBtn.Visible = auto
		cr.animBtn.Text = "SKIP ANIM"
		for _, ch in cr.rows:GetChildren() do
			if not ch:IsA("UIListLayout") then
				ch:Destroy()
			end
		end
		cr.reels = {}
		list = table.clone(list)
		table.sort(list, function(a, b)
			return Stats.relicById[a.id].rarity > Stats.relicById[b.id].rarity
		end)
		for k = 6, #list do
			self:pushLoot(list[k])
		end
		local n = math.min(#list, 5)
		local rowH = n == 1 and 104 or (n <= 3 and 82 or 62)
		cr.box.Size = UDim2.fromOffset(660, 54 + n * (rowH + 6) + 62)
		local luck = crate and Stats.crateLuck(crate, app.state, app.state.passes) or 1
		local rnd = Random.new()
		local cell = math.floor(rowH * 0.9)
		local winW = 440
		for i = 1, n do
			local r = list[i]
			local row = make("Frame", { Size = UDim2.new(1, 0, 0, rowH), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 42, Parent = cr.rows })
			local window = make("Frame", { Size = UDim2.fromOffset(winW, rowH), BackgroundColor3 = C(10, 6, 24), ClipsDescendants = true, ZIndex = 42, Parent = row })
			Style.corner(window, 8)
			Style.stroke(window, 2, C(90, 70, 150))
			local card = Style.slot({ Position = UDim2.fromOffset(winW + 6, 2), Size = UDim2.new(1, -winW - 6, 1, -4), ZIndex = 42, Parent = row })
			card.BackgroundColor3 = C(16, 8, 34)
			local strip = make("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 43, Parent = window })
			local marker = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Colors.gold, ZIndex = 46, Parent = window })
			Style.stroke(marker, 1)
			-- pointer notches top and bottom
			for _, top in { true, false } do
				make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, top and 0 or 1, 0), Size = UDim2.fromOffset(14, 14), Rotation = 45, BackgroundColor3 = Colors.gold, ZIndex = 46, Parent = window })
			end
			-- dark edges so items fade in from the sides
			make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 0.6) }), Parent = window })
			local TARGET = 22 + i * 3
			for k = 1, TARGET + 3 do
				local id = k == TARGET and r.id or Stats.rollRelic(luck, rnd:NextNumber(), rnd:NextNumber(), crate and (crate.world or crate.event), crate and crate.minRarity)
				local rel = Stats.relicById[id]
				local rar = Config.Rarities[rel.rarity]
				local f = make("Frame", { Position = UDim2.fromOffset((k - 1) * cell + 3, 3), Size = UDim2.fromOffset(cell - 6, rowH - 6), BackgroundColor3 = Style.darken(rar.color, 0.6), ZIndex = 44, Parent = strip })
				Style.corner(f, 6)
				Style.stroke(f, 2, rar.color)
				Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(cell * 0.7, cell * 0.7), ZIndex = 45, Parent = f }, rel.img, rar.color)
				if rel.rarity >= 6 then
					make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rar.color), ColorSequenceKeypoint.new(0.5, C(255, 255, 255)), ColorSequenceKeypoint.new(1, rar.color) }), Rotation = 45, Parent = f })
				end
			end
			local name = fit(label({ Position = UDim2.fromOffset(winW + 14, rowH / 2 - 20), Size = UDim2.new(1, -winW - 20, 0, 20), Text = "...", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = row }), 13)
			local status = fit(label({ Position = UDim2.fromOffset(winW + 14, rowH / 2 + 2), Size = UDim2.new(1, -winW - 20, 0, 16), Text = "", TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = row }), 11)
			local jitter = (rnd:NextNumber() - 0.5) * cell * 0.5
			local endX = -((TARGET - 0.5) * cell - winW / 2) + jitter
			table.insert(cr.reels, { card = card, result = r, strip = strip, window = window, endX = endX, name = name, status = status })
		end
		if #list > n then
			cr.title.Text ..= "  (BEST 5 SHOWN, +" .. (#list - n) .. " IN THE FEED)"
		end
		cr.shade.Visible = true
		cr.spinning = true
		cr.sc.Scale = 0.6
		TweenService:Create(cr.sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local longest = 0
		for i, rl in cr.reels do
			-- rare pulls spin longer: suspense!
			local rr = Stats.relicById[rl.result.id].rarity
			local dur = auto and (1.1 + i * 0.2) or (2.2 + i * 0.45 + (rr >= 5 and 1.0 or 0) + (rr >= 7 and 0.8 or 0))
			longest = math.max(longest, dur)
			rl.tween = TweenService:Create(rl.strip, TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(rl.endX, 0) })
			rl.tween:Play()
		end
		do
			local best = 1
			for _, rl in cr.reels do
				best = math.max(best, Stats.relicById[rl.result.id].rarity)
			end
			self:crateTease(best, longest)
		end
		-- ticks while the first reel spins
		task.spawn(function()
			local last = 0
			local t0 = os.clock()
			local first = cr.reels[1]
			while os.clock() - t0 < longest and self.crateSeq == seq do
				local idx = math.floor(-first.strip.Position.X.Offset / cell)
				if idx ~= last then
					last = idx
					app:sound("hit", 0, 1.4)
				end
				task.wait(0.03)
			end
		end)
		task.delay(longest + 0.05, function()
			if self.crateSeq == seq and cr.spinning then
				cr.spinning = false
				self:revealResults()
			end
		end)
		-- auto opening: close by itself so the next crate can roll (longer pause for big pulls)
		if auto then
			task.spawn(function()
				while self.crateSeq == seq and cr.spinning do
					task.wait(0.1)
				end
				local best = 1
				for _, rl in cr.reels do
					best = math.max(best, Stats.relicById[rl.result.id].rarity)
				end
				task.wait(best >= 5 and 3 or 1.1)
				if self.crateSeq == seq and cr.shade.Visible then
					self:hideCrateReveal()
				end
			end)
		end
	end

	---------------------------------------------------------------- PLAYTIME GIFTS
	function UI:buildGifts()
		local p = self:page("gifts")
		self.giftCells = {}
		local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(98, 92), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
		for i, g in Config.PlaytimeGifts do
			local cell = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, LayoutOrder = i, Parent = grid })
			Style.corner(cell, 8)
			local stroke = Style.stroke(cell, 2.5, Colors.gold)
			local icon = g.kind == "gems" and "icon_gem" or (g.kind == "boost" and "icon_x2" or (g.kind == "golden" and "crate_golden" or "crate_gem"))
			Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(38, 38), Parent = cell }, icon, Colors.gold)
			fit(label({ Position = UDim2.fromOffset(3, 44), Size = UDim2.new(1, -6, 0, 18), Text = g.text, TextSize = 8, TextWrapped = true, Parent = cell }), 10)
			local timer = fit(label({ Position = UDim2.fromOffset(3, 66), Size = UDim2.new(1, -6, 0, 20), Text = "", TextSize = 9, TextColor3 = Colors.gold, Parent = cell }), 12)
			cell.Activated:Connect(function()
				self.app:claimGift(i)
			end)
			self.giftCells[i] = { cell = cell, timer = timer, stroke = stroke }
		end
	end

	function UI:giftState(i)
		local st = self.app.state
		local g = Config.PlaytimeGifts[i]
		local played = (st.playSeconds or 0) + (os.clock() - (self.app.stateClock or os.clock()))
		local claimed = (st.gifts or {})[i] == true
		return claimed, played >= g.minutes * 60, g.minutes * 60 - played
	end

	function UI:claimableGifts()
		local n = 0
		for i in Config.PlaytimeGifts do
			local claimed, ready = self:giftState(i)
			if ready and not claimed then
				n += 1
			end
		end
		return n
	end

	function UI:refreshGifts()
		for i, c in self.giftCells do
			local claimed, ready, left = self:giftState(i)
			if claimed then
				c.timer.Text = "CLAIMED"
				c.timer.TextColor3 = Colors.textDim
				c.cell.BackgroundColor3 = Colors.panelDark
			elseif ready then
				c.timer.Text = "CLAIM!"
				c.timer.TextColor3 = Colors.xp
				c.cell.BackgroundColor3 = C(30, 80, 40)
			else
				c.timer.Text = Format.time(left)
				c.timer.TextColor3 = Colors.gold
				c.cell.BackgroundColor3 = Colors.slot
			end
		end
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
		self.boardEmpty = fit(label({ Size = UDim2.new(1, -4, 0, 40), Text = "LOADING...", TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, LayoutOrder = 40, Parent = p }), 11)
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
		{ key = "relicLook", name = "SHOW RELIC LOOK" },
		{ key = "quickCrate", name = "SKIP CRATE ANIMATION" },
	}

	function UI:buildSettings()
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 35, Parent = self.gui })
		local box = Style.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 504), ZIndex = 36, Edge = Colors.neon, Parent = shade })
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
		-- tapping outside the window closes it too
		shade.Activated:Connect(function()
			shade.Visible = false
		end)
		box.Active = true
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
		-- never taller than the screen (on phones DONE was below the edge)
		local fit = math.min(1, workspace.CurrentCamera.ViewportSize.Y * 0.92 / 504)
		self.settingsScale.Scale = fit * 0.6
		TweenService:Create(self.settingsScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()
	end

end
