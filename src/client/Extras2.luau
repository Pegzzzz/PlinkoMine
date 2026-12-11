-- v0.11 screens: LUCKY WHEEL, the world teaser in DIG DEEPER, "new world unlocked" banner.
-- Installed onto the UI class (see the end of UI.luau).
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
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
		local box = Style.slot({ Size = UDim2.new(1, -4, 0, 330), LayoutOrder = 1, Parent = p })
		local D = 230
		local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(D, D), BackgroundTransparency = 1, Parent = box })
		-- the wheel: one rotated wedge-ish "spoke" per prize, coloured, with its text
		local wheel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(30, 18, 60), Parent = holder })
		Style.corner(wheel, D)
		Style.stroke(wheel, 4, Colors.gold)
		for i, prize in Config.Spin.prizes do
			local ang = (i - 0.5) * SEG
			-- a coloured blade from the centre to the rim
			local arm = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2 * math.tan(math.rad(SEG / 2)) * D * 0.47, 0.47, 0), Rotation = ang, BackgroundColor3 = prize.color, BackgroundTransparency = 0.15, Parent = wheel })
			make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = arm })
			Style.corner(arm, 10)
			local t = fit(label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(1, 6, 0, 30), Text = prize.text, TextSize = 9, TextWrapped = true, TextColor3 = C(255, 255, 255), ZIndex = 2, Parent = arm }), 10)
			t.TextStrokeTransparency = 0
		end
		local hub = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Colors.gold, ZIndex = 3, Parent = wheel })
		Style.corner(hub, 40)
		Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), ZIndex = 4, Parent = hub }, "lucky_star", C(255, 255, 255))
		-- pointer at the top
		local pointer = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(18, 18), Rotation = 45, BackgroundColor3 = C(255, 60, 90), ZIndex = 5, Parent = holder })
		Style.stroke(pointer, 2, C(255, 255, 255))
		self.spinWheel = wheel
		self.spinResult = fit(label({ Position = UDim2.fromOffset(8, D + 18), Size = UDim2.new(1, -16, 0, 20), Text = "", TextSize = 12, TextColor3 = Colors.gold, Parent = box }), 14)
		self.spinBtn, self.spinRecolor = Style.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 48), Text = "SPIN!", TextSize = 13, Color = Colors.green, Parent = box }, function()
			self:doSpin()
		end)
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
			end
		end
	end

	function UI:doSpin()
		if self.spinning then
			return
		end
		self.spinning = true
		self.spinResult.Text = ""
		local ok, res = self.app:spinWheel()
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
		self.spinResult.Text = res.text or prize.text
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
		if total > 0 then
			self.spinBtn.Text = "SPIN!  (" .. total .. " LEFT)"
			self.spinRecolor(Colors.green)
		else
			local left = Config.Spin.every - ((serverTime() - (st.spinMark or 0)) % Config.Spin.every)
			self.spinBtn.Text = string.format("FREE SPIN IN %d:%02d", left // 60, left % 60)
			self.spinRecolor(Colors.grey)
		end
		self.spinInfo.Text = "A FREE SPIN EVERY " .. math.floor(Config.Spin.every / 60) .. " MINUTES (SAVES UP TO " .. Config.Spin.maxFree .. ", EVEN WHILE YOU'RE AWAY)." .. (((st.luckLeft or 0) > 0) and "  2X CRATE LUCK ACTIVE!" or "")
		for _, b in self.spinBuy do
			b.Visible = st.paidRandom ~= false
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
				self:toast(w.desc, w.tint)
				self.app.board:celebrate(w.tint, 50)
			end)
		end
		self.lastTheme = theme or false
	end

	function UI:worldTeaserText()
		local st = self.app.state
		local nz = Config.Zones[(st.zone or 1) + 1]
		if nz and nz.theme then
			local w = Config.WorldById[nz.theme]
			return "THEMED ZONE! " .. w.desc
		end
		local w = self:nextWorld()
		if not w then
			return "ALL THEMED ZONES FOUND!"
		end
		return "NEXT THEMED ZONE: " .. w.name .. " (ZONE " .. w.unlock .. ")"
	end

	function UI:formatGemsShort(n)
		return Format.num(n)
	end
end
