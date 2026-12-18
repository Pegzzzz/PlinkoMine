-- v0.11 screens: INDEX (zones, ores, pickaxes, levels), MINER PASS, PERMANENT UPGRADES,
-- rebirth vs ascend explainer + ascension milestones. Installed onto the UI class.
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
	return Style.fitText(lbl, maxSize or lbl.TextSize, 7)
end

local function rowFrame(parent, h, order)
	return Style.slot({ Size = UDim2.new(1, -4, 0, h), LayoutOrder = order, Parent = parent })
end

local function left(props)
	props.TextXAlignment = Enum.TextXAlignment.Left
	return label(props)
end

local function product(key)
	for _, p in Config.Products do
		if p.key == key then
			return p
		end
	end
	return nil
end

return function(UI)
	---------------------------------------------------------------- INDEX
	function UI:buildIndex()
		local p = self:page("index")
		local bar = make("Frame", { Size = UDim2.new(1, -4, 0, 30), BackgroundTransparency = 1, LayoutOrder = 0, Parent = p })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = bar })
		self.indexTabs = {}
		for _, t in { { "zones", "ZONES" }, { "ores", "ORES" }, { "picks", "PICKAXES" }, { "levels", "LEVELS" } } do
			local _, rc = Style.button({ Size = UDim2.new(0.25, -3, 1, 0), Text = t[2], TextSize = 8, Color = Colors.grey, Parent = bar }, function()
				self.indexTab = t[1]
				self:refreshIndex(true)
			end)
			self.indexTabs[t[1]] = rc
		end
		self.indexList = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = p })
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = self.indexList })
		self.indexTab = "zones"
	end

	local function zoneOfOre(i)
		for z, zone in Config.Zones do
			if zone.maxOre >= i then
				return z
			end
		end
		return #Config.Zones
	end

	function UI:refreshIndex(rebuild)
		local st = self.app.state
		local key = self.indexTab .. ":" .. (st.bestZone or 1) .. ":" .. (st.pick or 0) .. ":" .. (st.level or 1)
		if not rebuild and key == self.indexKey then
			return
		end
		self.indexKey = key
		for id, rc in self.indexTabs do
			rc(id == self.indexTab and Colors.blue or Colors.grey)
		end
		for _, ch in self.indexList:GetChildren() do
			if not ch:IsA("UIListLayout") then
				ch:Destroy()
			end
		end
		local L = self.indexList
		local best = st.bestZone or 1
		if self.indexTab == "zones" then
			for i, z in Config.Zones do
				local seen = i <= best + 1
				local row = rowFrame(L, 64, i)
				local boss = z.boss or "golem"
				Style.image({ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(52, 52), ImageColor3 = seen and C(255, 255, 255) or C(0, 0, 0), Parent = row }, boss, z.tint)
				fit(left({ Position = UDim2.fromOffset(64, 4), Size = UDim2.new(1, -70, 0, 18), Text = i .. ". " .. (seen and z.name or "???"), TextSize = 11, TextColor3 = seen and z.tint or Colors.grey, Parent = row }), 13)
				local bossTxt = seen and (z.golem or "?") or "???"
				fit(left({ Position = UDim2.fromOffset(64, 22), Size = UDim2.new(1, -70, 0, 14), Text = bossTxt, TextSize = 8, TextColor3 = Colors.orange, Parent = row }), 10)
				fit(left({ Position = UDim2.fromOffset(64, 38), Size = UDim2.new(1, -70, 0, 22), Text = seen and ("ORES x" .. Format.num(z.mult) .. "   DIG COST " .. Format.num(z.digCost) .. (i > 1 and ("   BOSS HP " .. Format.num(z.golemHp)) or "")) or "???", TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, Parent = row }), 10)
				if i <= best then
					Style.stroke(row, 2, z.tint)
					if i > 1 and Style.imageId("icon_firstclear") then
						Style.image({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(26, 26), Parent = row }, "icon_firstclear")
					end
				end
			end
		elseif self.indexTab == "ores" then
			for i, o in Config.Ores do
				local found = ((st.oreDex or {})[o.id] or 0) > 0
				local row = rowFrame(L, 48, i)
				Style.image({ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(36, 36), ImageColor3 = found and C(255, 255, 255) or C(0, 0, 0), Parent = row }, "ore_" .. o.id, o.color)
				fit(left({ Position = UDim2.fromOffset(50, 4), Size = UDim2.new(1, -56, 0, 18), Text = found and string.upper(o.name) or "???", TextSize = 11, TextColor3 = found and o.color or Colors.grey, Parent = row }), 13)
				fit(left({ Position = UDim2.fromOffset(50, 24), Size = UDim2.new(1, -56, 0, 18), Text = "VALUE " .. Format.num(o.value) .. "   FROM ZONE " .. zoneOfOre(i) .. "   NEEDS PICK TIER " .. (o.hard + 1) .. (found and ("   MINED " .. Format.num((st.oreDex or {})[o.id])) or ""), TextSize = 8, TextColor3 = Colors.textDim, Parent = row }), 10)
			end
		elseif self.indexTab == "picks" then
			for i, pk in Config.Pickaxes do
				local tier = i - 1
				local owned = (st.pick or 0) >= tier
				local row = rowFrame(L, 58, i)
				Style.image({ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(46, 46), ImageColor3 = owned and C(255, 255, 255) or C(60, 60, 70), Parent = row }, Stats.pickaxeImage(tier), Colors.gold)
				fit(left({ Position = UDim2.fromOffset(58, 4), Size = UDim2.new(1, -64, 0, 18), Text = pk.name .. ": " .. pk.title, TextSize = 11, TextColor3 = owned and Colors.gold or Colors.text, Parent = row }), 13)
				fit(left({ Position = UDim2.fromOffset(58, 22), Size = UDim2.new(1, -64, 0, 32), Text = "COST " .. Format.num(pk.cost) .. "   GOLEM POWER " .. Format.num(pk.power) .. (pk.traitName and ("\nPOWER: " .. pk.traitName .. " - " .. string.upper(pk.traitDesc)) or ""), TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, Parent = row }), 10)
			end
		else
			local lvl = st.level or 1
			local info = rowFrame(L, 70, 0)
			fit(label({ Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 62), Text = "YOU ARE LEVEL " .. lvl .. ".\nEVERY LEVEL: +" .. math.floor(Config.Level.coinBonus * 100) .. "% COINS (NOW +" .. Format.num(math.floor((lvl - 1) * Config.Level.coinBonus * 100)) .. "%).\nEVERY " .. Config.Level.gemsEvery .. " LEVELS: FREE GEMS. LEVELS ALSO UNLOCK TRAILS.\nEARN XP BY MINING NUGGETS AND SMASHING BOSSES.", TextSize = 9, TextWrapped = true, Parent = info }), 11)
			for i, lr in Config.LevelRewards do
				local got = (st.levelRewards or {})[tostring(lr.level)] or lvl >= lr.level
				local row = rowFrame(L, 34, i)
				fit(left({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), Text = "LEVEL " .. lr.level .. ":  " .. lr.text .. (got and "   (GOT IT!)" or ""), TextSize = 10, TextColor3 = got and Colors.xp or Colors.gold, Parent = row }), 12)
			end
		end
	end

	---------------------------------------------------------------- MINER PASS
	local P = Config.Pass

	function UI:passState()
		local st = self.app.state
		local bp = st.bp or {}
		local season = Config.passSeason(workspace:GetServerTimeNow())
		if bp.season ~= season then
			bp = { season = season, pts = 0, free = {}, prem = {}, premium = false }
		end
		return bp, season
	end

	function UI:claimablePass()
		local bp = self:passState()
		local tier = math.floor((bp.pts or 0) / P.perTier)
		for t = 1, math.min(tier, P.tiers) do
			if not (bp.free or {})[tostring(t)] then
				return true
			end
			if bp.premium and not (bp.prem or {})[tostring(t)] then
				return true
			end
		end
		return false
	end

	function UI:buildPass()
		local p = self:page("minerpass")
		local head = rowFrame(p, 112, 0)
		head:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		self.passTitle = fit(label({ Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 20), Text = "", TextSize = 13, TextColor3 = Colors.gold, Parent = head }), 15)
		self.passSub = fit(label({ Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 0, 14), Text = "", TextSize = 8, TextColor3 = Colors.textDim, Parent = head }), 10)
		local back = make("Frame", { Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 0, 14), BackgroundColor3 = C(10, 6, 24), Parent = head })
		Style.corner(back, 6)
		self.passFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Colors.gold, Parent = back })
		Style.corner(self.passFill, 6)
		self.passBuy, self.passBuyRecolor = Style.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(0.62, -8, 0, 40), Text = "", TextSize = 9, Color = Colors.gem, Parent = head }, function()
			self.app:buyProduct("minerpass")
		end)
		Style.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.new(0.38, -8, 0, 40), Text = "+1 TIER R$ 39", TextSize = 8, Color = Colors.blue, Parent = head }, function()
			self.app:buyProduct("bpskip")
		end)
		-- v0.16 what premium gets you
		local perks = rowFrame(p, 92, 1)
		perks:FindFirstChildOfClass("UIStroke").Color = C(255, 120, 255)
		make("UIGradient", { Rotation = 0, Color = ColorSequence.new(C(255, 230, 255), C(200, 170, 255)), Parent = perks })
		local pk = Config.PassPremiumPerks
		fit(label({ Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 18), Text = "PREMIUM: +" .. math.floor(pk.coins * 100) .. "% COINS  +" .. math.floor(pk.gems * 100) .. "% GEMS  +" .. math.floor(pk.points * 100) .. "% PASS POINTS", TextSize = 10, TextColor3 = Colors.gold, Parent = perks }), 12)
		local strip = make("Frame", { Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 0, 64), BackgroundTransparency = 1, Parent = perks })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = strip })
		for _, it in {
			{ Config.petImage(Config.PetById.seasongriffin), "GRIFFIN x2" },
			{ Config.petImage(Config.PetById.champcorgi), "CORGI" },
			{ "relic_pass_karambit", "KARAMBIT" },
			{ "icon_trails", "TRAIL" },
			{ "icon_pets", "+1 SLOT" },
			{ "egg_cosmic", "EGGS" },
		} do
			local f = make("Frame", { Size = UDim2.fromOffset(52, 64), BackgroundTransparency = 1, Parent = strip })
			Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(46, 46), Parent = f }, it[1], Colors.gold)
			fit(label({ Position = UDim2.fromOffset(-6, 46), Size = UDim2.new(1, 12, 0, 16), Text = it[2], TextSize = 7, Parent = f }), 9)
		end
		self.passRows = {}
		for t = 1, P.tiers do
			local row = rowFrame(p, 56, 1 + t)
			fit(label({ Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, 34, 1, 0), Text = tostring(t), TextSize = 14, TextColor3 = Colors.gold, Parent = row }), 16)
			local cells = {}
			for k, premium in { false, true } do
				local r = Config.passReward(t, premium)
				local cell = make("TextButton", { Position = UDim2.new((k - 1) * 0.5, k == 1 and 40 or 4, 0, 4), Size = UDim2.new(0.5, k == 1 and -44 or -8, 1, -8), Text = "", AutoButtonColor = false, BackgroundColor3 = premium and C(60, 30, 90) or C(30, 40, 70), Parent = row })
				Style.corner(cell, 6)
				local stroke = Style.stroke(cell, 2, premium and Colors.gold or Colors.blue)
				Style.image({ Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(40, 40), Parent = cell }, r.icon, Colors.gold)
				local txt = fit(left({ Position = UDim2.fromOffset(48, 2), Size = UDim2.new(1, -52, 0, 26), Text = ((r.kind == "relic" or r.kind == "pet" or r.kind == "skin" or r.kind == "petslot") and "EXCLUSIVE: " or "") .. r.text, TextSize = 8, TextWrapped = true, TextColor3 = (r.kind == "relic" or r.kind == "pet" or r.kind == "skin" or r.kind == "petslot") and Colors.gold or Colors.text, Parent = cell }), 10)
				local status = fit(left({ Position = UDim2.fromOffset(48, 28), Size = UDim2.new(1, -52, 0, 14), Text = "", TextSize = 8, Parent = cell }), 9)
				cell.Activated:Connect(function()
					self.app:claimPass(t, premium)
				end)
				cells[k] = { cell = cell, stroke = stroke, status = status, txt = txt }
			end
			self.passRows[t] = cells
		end
	end

	function UI:refreshPass()
		local bp, season = self:passState()
		local pts = bp.pts or 0
		local tier = math.min(P.tiers, math.floor(pts / P.perTier))
		local seasonEnd = P.epoch + season * P.days * 86400
		local left = math.max(0, seasonEnd - workspace:GetServerTimeNow())
		self.passTitle.Text = "MINER PASS - SEASON " .. season .. "   TIER " .. tier .. "/" .. P.tiers
		self.passSub.Text = (tier >= P.tiers and "MAXED! " or (pts % P.perTier .. "/" .. P.perTier .. " POINTS TO NEXT TIER.  ")) .. "ENDS IN " .. math.floor(left / 86400) .. "D " .. math.floor(left % 86400 / 3600) .. "H"
		self.passFill.Size = UDim2.fromScale(tier >= P.tiers and 1 or (pts % P.perTier) / P.perTier, 1)
		local pr
		for _, p in Config.Products do
			if p.key == "minerpass" then
				pr = p
			end
		end
		self.passBuy.Text = bp.premium and "PREMIUM ACTIVE!" or ("UNLOCK PREMIUM  R$ " .. (pr and pr.price or "?"))
		self.passBuyRecolor(bp.premium and Colors.green or Colors.gem)
		for t, cells in self.passRows do
			for k, c in cells do
				local premium = k == 2
				local claimed = (premium and bp.prem or bp.free or {})[tostring(t)]
				if claimed then
					c.status.Text = "CLAIMED"
					c.status.TextColor3 = Colors.textDim
					c.cell.BackgroundTransparency = 0.5
				elseif t > tier then
					c.status.Text = "TIER " .. t
					c.status.TextColor3 = Colors.textDim
					c.cell.BackgroundTransparency = 0
				elseif premium and not bp.premium then
					c.status.Text = "PREMIUM ONLY"
					c.status.TextColor3 = Colors.orange
					c.cell.BackgroundTransparency = 0
				else
					c.status.Text = "CLAIM!"
					c.status.TextColor3 = Colors.xp
					c.cell.BackgroundTransparency = 0
				end
			end
		end
	end

	---------------------------------------------------------------- PERMANENT UPGRADES (Robux)
	function UI:buildPerm()
		local p = self:page("perm")
		self.permRows = {}
		for i, pu in Config.PermUpgrades do
			local row = rowFrame(p, 58, i)
			Style.image({ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(46, 46), Parent = row }, (product(pu.product) or {}).storeIcon or pu.icon, Colors.gold)
			fit(left({ Position = UDim2.fromOffset(58, 4), Size = UDim2.new(1, -170, 0, 18), Text = pu.name, TextSize = 11, TextColor3 = Colors.gold, Parent = row }), 13)
			local lv = fit(left({ Position = UDim2.fromOffset(58, 24), Size = UDim2.new(1, -170, 0, 28), Text = "", TextSize = 8, TextWrapped = true, Parent = row }), 10)
			local btn, rc = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(100, 44), Text = "", TextSize = 9, Color = Colors.gem, Parent = row }, function()
				local st = self.app.state
				if ((st.perm or {})[pu.id] or 0) >= pu.max then
					self:toast("OWNED", Colors.grey)
					return
				end
				self.app:buyProduct(pu.product)
			end)
			self.permRows[pu.id] = { lv = lv, btn = btn, rc = rc }
		end
	end

	function UI:refreshPerm()
		local st = self.app.state
		for _, pu in Config.PermUpgrades do
			local r = self.permRows[pu.id]
			local n = (st.perm or {})[pu.id] or 0
			n = math.min(n, pu.max)
			local v = pu.kind == "add" and ("+" .. pu.per) or ("x" .. pu.per)
			r.lv.Text = v .. " " .. pu.stat
			local price
			for _, p in Config.Products do
				if p.key == pu.product then
					price = p.price
				end
			end
			r.btn.Text = n >= pu.max and "OWNED" or ("R$ " .. (price or "?"))
			r.rc(n >= pu.max and Colors.grey or Colors.gem)
		end
	end

	---------------------------------------------------------------- REBIRTH vs ASCEND explainer + milestones
	function UI:buildMilestones()
		local ap = self:page("ascend")
		fit(label({ Size = UDim2.new(1, -4, 0, 22), Text = "ASCENSION MILESTONES", TextSize = 10, TextColor3 = C(255, 240, 150), LayoutOrder = 100, Parent = ap }), 14)
		self.milestoneRows = {}
		for i, m in Config.AscendMilestones do
			local row = rowFrame(ap, 40, 100 + i)
			local t = fit(left({ Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4), Text = "", TextSize = 8, TextWrapped = true, Parent = row }), 10)
			self.milestoneRows[i] = t
		end
	end

	function UI:refreshMilestones()
		local asc = self.app.state.ascensions or 0
		for i, m in Config.AscendMilestones do
			local t = self.milestoneRows[i]
			local got = asc >= m.asc
			t.Text = (got and "DONE  " or ("ASCENSION " .. m.asc .. ":  ")) .. string.upper(m.text)
			t.TextColor3 = got and Colors.xp or Colors.text
		end
	end
end
