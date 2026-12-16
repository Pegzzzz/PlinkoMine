-- v0.11 screens: LUCKY WHEEL, the world teaser in DIG DEEPER, "new world unlocked" banner.
-- Installed onto the UI class (see the end of UI.luau).
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Style = require(script.Parent.Style)
local Glyph = require(script.Parent.Glyph)

local make = Style.make
local label = Style.label
local Colors = Style.Colors
local C = Color3.fromRGB

local function fit(lbl, maxSize)
	return Style.fitText(lbl, maxSize or lbl.TextSize, 7)
end

local function serverTime()
	return workspace:GetServerTimeNow()
end

return function(UI)
	---------------------------------------------------------------- LUCKY WHEEL
	local N = #Config.Spin.prizes
	local SEG = 360 / N

	function UI:freeSpins()
		local st = self.app.state
		local sp = Config.Spin
		return math.clamp(math.floor((serverTime() - (st.spinMark or 0)) / sp.every), 0, sp.maxFree)
	end

	function UI:buildSpin()
		local p = self:page("spin")
		local box = Style.slot({ Size = UDim2.new(1, -4, 0, 390), LayoutOrder = 1, Parent = p })
		local D = 230
		local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(D, D), BackgroundTransparency = 1, Parent = box })
		-- the wheel: one image with the 8 coloured wedges (tools/make_wheel.py), labels on top.
		-- GUI rotation turns a frame around its own centre, so every label sits in a
		-- full-size transparent layer rotated to its wedge.
		local wheel = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = holder }, "spin_wheel", C(30, 18, 60))
		wheel.ResampleMode = Enum.ResamplerMode.Default
		if not Style.imageId("spin_wheel") then
			Style.corner(wheel, D)
		end
		self.spinLabels = {}
		for i, prize in Config.Spin.prizes do
			local layer = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = (i - 0.5) * SEG, BackgroundTransparency = 1, ZIndex = 2, Parent = wheel })
			-- wedge is 45 deg: at 0.06-0.24 of the diameter from the rim it is >= 50px wide, so a 46px box never crosses a line
			local t = fit(label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.06, 0), Size = UDim2.new(0, 46, 0.18, 0), Text = prize.text, TextSize = 10, TextWrapped = true, TextColor3 = C(255, 255, 255), ZIndex = 2, Parent = layer }), 10)
			t.TextStrokeTransparency = 0
			self.spinLabels[i] = { label = t, scale = make("UIScale", { Parent = t }) }
		end
		local hub = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Colors.gold, ZIndex = 3, Parent = wheel })
		Style.corner(hub, 40)
		Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), ZIndex = 4, Parent = hub }, "lucky_star", C(255, 255, 255))
		-- pointer at the top
		local pointer = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(18, 18), Rotation = 45, BackgroundColor3 = C(255, 60, 90), ZIndex = 5, Parent = holder })
		Style.stroke(pointer, 2, C(255, 255, 255))
		self.spinWheel = wheel
		self.spinResult = fit(label({ Position = UDim2.fromOffset(8, D + 16), Size = UDim2.new(1, -16, 0, 40), Text = "", TextSize = 11, TextWrapped = true, TextColor3 = Colors.gold, Parent = box }), 13)
		self.spinLeft = fit(label({ Position = UDim2.fromOffset(8, D + 60), Size = UDim2.new(1, -16, 0, 18), Text = "", TextSize = 10, Parent = box }), 12)
		-- spin 1 / 2 / 3 / 5 at once
		local row = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -16, 0, 44), BackgroundTransparency = 1, Parent = box })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = row })
		self.spinBtns = {}
		for _, n in Config.SpinCounts do
			local b, rc = Style.button({ Size = UDim2.new(1 / #Config.SpinCounts, -6, 1, 0), Text = "SPIN x" .. n, TextSize = 10, Color = Colors.green, Parent = row }, function()
				self:doSpin(n)
			end)
			table.insert(self.spinBtns, { n = n, btn = b, rc = rc })
		end
		self.spinInfo = fit(label({ Size = UDim2.new(1, -4, 0, 28), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextWrapped = true, LayoutOrder = 2, Parent = p }), 10)
		self.spinBuy = {}
		for i, key in { "spins3", "spins10" } do
			local prod
			for _, pr in Config.Products do
				if pr.key == key then
					prod = pr
				end
			end
			if prod then
				local b = Style.button({ Size = UDim2.new(1, -4, 0, 32), Text = prod.name .. "  R$ " .. prod.price, TextSize = 9, Color = Colors.gem, LayoutOrder = 2 + i, Parent = p }, function()
					self.app:buyProduct(key)
				end)
				table.insert(self.spinBuy, b)
				self.spinBuyProd = self.spinBuyProd or {}
				self.spinBuyProd[b] = prod
			end
		end
	end

	function UI:doSpin(count)
		if self.spinning then
			return
		end
		self.spinning = true
		self.spinResult.Text = ""
		local ok, res = self.app:spinWheel(count or 1)
		if not ok then
			self.spinning = false
			return
		end
		local wheel = self.spinWheel
		-- land the chosen segment under the pointer, a bit off-centre so it feels real
		local jitter = (math.random() - 0.5) * SEG * 0.6
		local target = -((res.index - 0.5) * SEG + jitter)
		local start = wheel.Rotation % 360
		wheel.Rotation = start
		local final = target - 360 * 6
		while final > start - 360 * 5 do
			final -= 360
		end
		local tw = TweenService:Create(wheel, TweenInfo.new(4.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = final })
		tw:Play()
		-- ticking while it spins
		task.spawn(function()
			local last = math.floor(wheel.Rotation / SEG)
			while self.spinning and tw.PlaybackState == Enum.PlaybackState.Playing do
				local cur = math.floor(wheel.Rotation / SEG)
				if cur ~= last then
					last = cur
					self.app:sound("hit", 0, 1.6)
				end
				task.wait()
			end
		end)
		tw.Completed:Wait()
		self.spinning = false
		local prize = Config.Spin.prizes[res.index]
		-- make it obvious where it stopped: the winning label pops, the others dim
		for i, l in self.spinLabels do
			l.label.TextTransparency = i == res.index and 0 or 0.6
			if i == res.index then
				l.scale.Scale = 1.6
				TweenService:Create(l.scale, TweenInfo.new(0.6, Enum.EasingStyle.Elastic), { Scale = 1.25 }):Play()
			end
		end
		task.delay(3, function()
			for _, l in self.spinLabels do
				l.label.TextTransparency = 0
				l.scale.Scale = 1
			end
		end)
		local all = res.all or { res }
		if #all > 1 then
			local lines = {}
			for _, r in all do
				table.insert(lines, r.text or Config.Spin.prizes[r.index].text)
			end
			self.spinResult.Text = "x" .. #all .. ":  " .. table.concat(lines, "  |  ")
		else
			self.spinResult.Text = res.text or prize.text
		end
		self.spinResult.TextColor3 = prize.color
		self.app:sound(res.index >= 6 and "jackpot" or "levelup", 0)
		self.app.board:celebrate(prize.color, res.index >= 6 and 60 or 24)
		self:showBanner(res.text or prize.text, prize.color)
		self:refresh()
	end

	function UI:refreshSpin()
		local st = self.app.state
		local free = self:freeSpins()
		local paid = st.spins or 0
		local total = free + paid
		if self.spinning then
			return
		end
		local nextFree = ""
		if free < Config.Spin.maxFree then
			local left = Config.Spin.every - ((serverTime() - (st.spinMark or 0)) % Config.Spin.every)
			nextFree = string.format("   NEXT FREE IN %d:%02d", left // 60, left % 60)
		end
		self.spinLeft.Text = total .. " SPIN" .. (total == 1 and "" or "S") .. " LEFT" .. nextFree
		self.spinLeft.TextColor3 = total > 0 and Colors.green or Colors.textDim
		for _, sb in self.spinBtns do
			sb.rc(total >= sb.n and Colors.green or Colors.grey)
		end
		self.spinInfo.Text = ((st.luckLeft or 0) > 0) and ("2X LUCK  " .. Format.time(st.luckLeft)) or ""
		for _, b in self.spinBuy do
			b.Visible = st.paidRandom ~= false
			local prod = self.spinBuyProd and self.spinBuyProd[b]
			if prod then
				b.Text = prod.name .. "  R$ " .. prod.price
			end
		end
	end

	---------------------------------------------------------------- WORLD TEASER + UNLOCK BANNER
	function UI:nextWorld()
		local best = self.app.state.zone or 1
		for _, w in Config.Worlds do
			if best < w.unlock then
				return w
			end
		end
		return nil
	end

	-- v0.12: themed worlds are zones. When you arrive in one, explain its gimmick.
	function UI:checkWorldUnlocks()
		local st = self.app.state
		local theme = Config.zoneTheme(st.zone)
		if self.lastTheme ~= nil and theme and theme ~= self.lastTheme then
			local w = Config.WorldById[theme]
			task.delay(2.6, function()
				self:showBanner("THEMED ZONE: " .. w.name .. "!", w.tint)
				self.app.board:celebrate(w.tint, 50)
			end)
		end
		self.lastTheme = theme or false
	end

	---------------------------------------------------------------- v0.12 TUTORIAL (4 steps, no walls of text)
	-- a pointing hand on the thing to press + 2 words on the board. Done once, saved in settings.
	local TUTORIAL = {
		{ text = "TAP TO DROP", target = "board", done = function(st) return (st.totalMined or 0) > 0 end },
		{ text = "UPGRADE!", target = "shop", done = function(st)
			for _, v in st.upgrades or {} do
				if v > 0 then
					return true
				end
			end
			return false
		end },
		{ text = "DIG DEEPER!", target = "dig", done = function(st) return st.digging or (st.zone or 1) >= 2 end },
		{ text = "BEAT THE BOSS!", target = "boss", done = function(st) return (st.zone or 1) >= 2 end },
	}

	function UI:tutorialHand()
		if not self.tutHand then
			self.tutHand = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), ZIndex = 50 }, "icon_play", Colors.text)
			self.tutScale = make("UIScale", { Parent = self.tutHand })
			task.spawn(function()
				local t = 0
				while self.tutHand do
					t += task.wait()
					self.tutScale.Scale = 1 + 0.15 * math.sin(t * 7)
				end
			end)
		end
		return self.tutHand
	end

	function UI:tutorialStep()
		local app = self.app
		local st = app.state
		if not st or not app.settings or app.settings.tutorial then
			return
		end
		-- veterans skip it
		if (st.bestZone or 1) > 2 or (st.rebirths or 0) > 0 then
			app:setSetting("tutorial", true)
			return
		end
		local step
		for i, s in TUTORIAL do
			if not s.done(st) then
				step = i
				break
			end
		end
		local hand = self:tutorialHand()
		if not step then
			hand:Destroy()
			self.tutHand = nil
			self.hint.Text = "TAP TO DROP"
			self.hint.Visible = not app.stats.autoDrop
			app:setSetting("tutorial", true)
			self:showBanner("YOU GOT IT!", Colors.neon)
			return
		end
		local s = TUTORIAL[step]
		self.hint.Text = s.text
		self.hint.Visible = true
		if s.target == "board" then
			hand.Rotation = 180
			hand.Parent = self.boardFrame
			hand.Position = UDim2.new(0.5, 0, 0, 34)
			hand.Visible = not app.stats.autoDrop
		elseif s.target == "boss" then
			hand.Rotation = 180
			hand.Parent = self.boardFrame
			hand.Position = UDim2.new(0.5, 0, 0.32, 0)
			hand.Visible = true
		else
			local sec = self.sections[s.target]
			hand.Rotation = 90
			hand.Parent = sec and sec.header or nil
			hand.Position = UDim2.new(1, -70, 0.5, 0)
			hand.Visible = true
		end
	end

	function UI:formatGemsShort(n)
		return Format.num(n)
	end

	---------------------------------------------------------------- v0.14 FIRST CLEAR
	-- first time a boss goes down: the boss pops over a loot chest, gems + crate counter
	function UI:firstClear(zone, gems, keys, final)
		local beaten = Config.Zones[zone]
		local holder = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(250, 250), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 60, Parent = self.gui })
		local sc = make("UIScale", { Scale = 0, Parent = holder })
		local glow = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 300), ImageTransparency = 0.25, ZIndex = 60, Parent = holder }, Colors.gold)
		local chest = Style.image({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(130, 130), ZIndex = 62, Parent = holder }, Style.imageId("chest_boss") and "chest_boss" or "crate_gem", Colors.gold)
		local boss = Style.image({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), Size = UDim2.fromOffset(110, 110), ZIndex = 61, Parent = holder }, beaten and beaten.boss or "golem", Colors.text)
		local title = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, 40, 0, 34), Text = final and "FINAL BOSS DOWN!" or "FIRST CLEAR!", TextSize = 22, TextColor3 = Colors.gold, ZIndex = 63, Parent = holder })
		Glyph.attach(title, 2)
		title.TextStrokeTransparency = 0
		local reward = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 40, 0, 34), Text = "+" .. Format.num(gems) .. " GEMS   +" .. keys .. " CRATE" .. (keys > 1 and "S" or ""), TextSize = 15, TextColor3 = Colors.gem, ZIndex = 63, Parent = holder })
		reward.TextStrokeTransparency = 0
		TweenService:Create(sc, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		self.app:sound("jackpot", 0)
		self.app.board:celebrate(Colors.gold, 40)
		local alive = true
		local function close()
			if not alive then
				return
			end
			alive = false
			TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
			task.delay(0.3, function()
				holder:Destroy()
			end)
		end
		holder.Activated:Connect(close)
		task.spawn(function()
			local t0 = os.clock()
			while alive and holder.Parent do
				local t = os.clock() - t0
				glow.Rotation = t * 50
				chest.Rotation = math.sin(t * 9) * (t < 1 and 10 or 3)
				boss.Position = UDim2.new(0.5, 0, 1, -120 - math.abs(math.sin(t * 4)) * 14)
				boss.Rotation = math.sin(t * 4) * 8
				if t > 3.2 then
					close()
				end
				task.wait()
			end
		end)
	end

end
