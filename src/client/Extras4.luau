-- v0.12 crate reveal FX: every rarity gets its own moment.
--   COMMON     little puff on the reel
--   RARE       blue shockwave + sparkles
--   EPIC       hero card pops out, purple rings, confetti
--   LEGENDARY  gold rays, coin shower, flash
--   MYTHIC     drumroll blackout, lightning, heavy shake, double shockwave
--   SECRET     glitch: the card jitters and flickers between colours
--   DIVINE     god rays, white flash, sparkles rising like a halo
--   EXOTIC     blackout, rainbow everything, fireworks all over the screen
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Style = require(script.Parent.Style)
local Glyph = require(script.Parent.Glyph)

local make = Style.make
local label = Style.label
local Colors = Style.Colors
local C = Color3.fromRGB

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function hue(t, off)
	return Color3.fromHSV(((t or os.clock()) * 0.6 + (off or 0)) % 1, 0.7, 1)
end

return function(UI)
	-- a layer on top of the crate popup that we clear after every reveal
	function UI:fxLayer()
		local cr = self.crate
		if not cr.fx then
			cr.fx = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = cr.shade })
		end
		return cr.fx
	end

	function UI:clearFx()
		local cr = self.crate
		self.fxSeq = (self.fxSeq or 0) + 1
		if cr and cr.fx then
			for _, ch in cr.fx:GetChildren() do
				ch:Destroy()
			end
		end
		if cr and cr.box then
			cr.box.Position = UDim2.fromScale(0.5, 0.5)
		end
	end

	-- expanding ring
	function UI:fxRing(pos, color, size, dur, thick)
		local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 52, Parent = self:fxLayer() })
		Style.corner(ring, 999)
		local st = make("UIStroke", { Thickness = thick or 6, Color = color, Parent = ring })
		tween(ring, dur or 0.6, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quart)
		tween(st, dur or 0.6, { Transparency = 1, Thickness = 1 })
		task.delay((dur or 0.6) + 0.05, function()
			ring:Destroy()
		end)
	end

	-- particles flying out from a point
	function UI:fxBurst(pos, color, n, dist, rainbow)
		local layer = self:fxLayer()
		for i = 1, n do
			local a = (i / n) * math.pi * 2 + math.random() * 0.4
			local d = dist * (0.5 + math.random() * 0.7)
			local sz = math.random(5, 12)
			local p = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(sz, sz), Rotation = math.random(0, 90), BackgroundColor3 = rainbow and hue(nil, i / n) or (math.random() < 0.7 and color or C(255, 255, 255)), BorderSizePixel = 0, ZIndex = 53, Parent = layer })
			local dur = 0.6 + math.random() * 0.6
			tween(p, dur, { Position = pos + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d + 40), Rotation = p.Rotation + math.random(-360, 360), BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 2) }, Enum.EasingStyle.Quad)
			task.delay(dur, function()
				p:Destroy()
			end)
		end
	end

	-- things raining from the top (coins, confetti)
	function UI:fxRain(img, color, n, rainbow)
		local layer = self:fxLayer()
		for i = 1, n do
			task.delay(math.random() * 0.8, function()
				local sz = img and math.random(22, 34) or math.random(7, 12)
				local props = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(math.random(), 0, 0, -30), Size = UDim2.fromOffset(sz, img and sz or sz * 1.6), Rotation = math.random(0, 360), ZIndex = 51, Parent = layer }
				local f
				if img then
					f = Style.image(props, img, color)
				else
					props.BackgroundColor3 = rainbow and hue(nil, i / n) or color
					props.BorderSizePixel = 0
					f = make("Frame", props)
				end
				local dur = 1.3 + math.random()
				tween(f, dur, { Position = UDim2.new(f.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0), Rotation = f.Rotation + math.random(-540, 540) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(dur, function()
					f:Destroy()
				end)
			end)
		end
	end

	-- sparkles drifting upward (divine halo)
	function UI:fxRise(color, n)
		local layer = self:fxLayer()
		for _ = 1, n do
			task.delay(math.random() * 1.5, function()
				local s = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.3 + math.random() * 0.4, 0, 0.75, 0), Size = UDim2.fromOffset(5, 5), Rotation = 45, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 51, Parent = layer })
				tween(s, 1.6, { Position = s.Position - UDim2.fromScale((math.random() - 0.5) * 0.1, 0.6), BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12) })
				task.delay(1.6, function()
					s:Destroy()
				end)
			end)
		end
	end

	-- jagged lightning bolt across the screen
	function UI:fxLightning(color)
		local layer = self:fxLayer()
		local x = 0.15 + math.random() * 0.7
		local y = 0
		local parts = {}
		while y < 1 do
			local nx = math.clamp(x + (math.random() - 0.5) * 0.12, 0.02, 0.98)
			local ny = y + 0.08 + math.random() * 0.08
			local cx, cy = (x + nx) / 2, (y + ny) / 2
			local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			local dx, dy = (nx - x) * vp.X, (ny - y) * vp.Y
			local seg = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx, cy), Size = UDim2.fromOffset(5, math.sqrt(dx * dx + dy * dy) + 4), Rotation = math.deg(math.atan2(-dx, dy)), BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, ZIndex = 54, Parent = layer })
			make("UIStroke", { Thickness = 3, Color = color, Parent = seg })
			table.insert(parts, seg)
			x, y = nx, ny
		end
		task.delay(0.12, function()
			for _, s in parts do
				tween(s, 0.25, { BackgroundTransparency = 1 })
			end
			task.delay(0.3, function()
				for _, s in parts do
					s:Destroy()
				end
			end)
		end)
	end

	function UI:fxShake(power, dur)
		local cr = self.crate
		local seq = self.fxSeq
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < dur and self.fxSeq == seq do
				local k = 1 - (os.clock() - t0) / dur
				cr.box.Position = UDim2.new(0.5, math.random(-power, power) * k, 0.5, math.random(-power, power) * k)
				if cr.hero then
					cr.hero.Position = UDim2.new(0.5, math.random(-power, power) * k * 0.6, 0.5, math.random(-power, power) * k * 0.6)
				end
				task.wait(0.025)
			end
			cr.box.Position = UDim2.fromScale(0.5, 0.5)
		end)
		self.app.board.shake = math.max(self.app.board.shake or 0, power)
	end

	function UI:fxFlash(color, from, dur)
		local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = from, BorderSizePixel = 0, ZIndex = 58, Parent = self:fxLayer() })
		tween(f, dur, { BackgroundTransparency = 1 })
		task.delay(dur, function()
			f:Destroy()
		end)
	end

	-- dark curtain before a huge pull
	function UI:fxBlackout(t)
		local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50, Parent = self:fxLayer() })
		tween(f, t, { BackgroundTransparency = 0.15 })
		return f
	end

	-- the best item, big, in the middle of the screen
	function UI:fxHero(r, rel, rar, tier)
		local cr = self.crate
		local layer = self:fxLayer()
		local hero = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(230, 280), BackgroundColor3 = Style.darken(rar.color, 0.65), Text = "", AutoButtonColor = false, ZIndex = 55, Parent = layer })
		Style.corner(hero, 14)
		local st = make("UIStroke", { Thickness = 5, Color = rar.color, Parent = hero })
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 255, 255), C(150, 150, 170)), Parent = hero })
		local glow = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(260, 260), ImageTransparency = 0.3, ZIndex = 55, Parent = hero }, rar.color)
		local img = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(150, 150), ZIndex = 56, Parent = hero }, rel.img, rar.color)
		local rname = label({ Position = UDim2.new(0, 0, 1, -78), Size = UDim2.new(1, 0, 0, 26), Text = rar.name .. (r.shiny and "  SHINY" or ""), TextSize = 18, TextColor3 = rar.color, ZIndex = 57, Parent = hero })
		rname.TextStrokeTransparency = 0
		Glyph.attach(rname, 2)
		local iname = label({ Position = UDim2.new(0, 10, 1, -50), Size = UDim2.new(1, -20, 0, 40), Text = rel.name, TextSize = 13, TextWrapped = true, ZIndex = 57, Parent = hero })
		iname.TextStrokeTransparency = 0
		local sc = make("UIScale", { Scale = 0, Parent = hero })
		hero.Rotation = tier >= 5 and -540 or -180
		tween(sc, tier >= 5 and 0.9 or 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(hero, tier >= 5 and 0.9 or 0.55, { Rotation = 0 }, Enum.EasingStyle.Back)
		cr.hero = hero
		hero.Activated:Connect(function()
			self:closeHero()
		end)
		-- idle life: float, glow pulse, colour games for the top tiers
		local seq = self.fxSeq
		task.spawn(function()
			local t0 = os.clock()
			while hero.Parent and self.fxSeq == seq do
				local t = os.clock() - t0
				img.Position = UDim2.new(0.5, 0, 0.4, math.sin(t * 3) * 6)
				img.Rotation = math.sin(t * 2) * 6
				glow.Size = UDim2.fromOffset(250 + math.sin(t * 5) * 30, 250 + math.sin(t * 5) * 30)
				glow.Rotation = t * 40
				if tier >= 8 or rar.rainbow then
					local c = hue(t)
					st.Color = c
					rname.TextColor3 = c
					glow.ImageColor3 = c
					hero.BackgroundColor3 = Style.darken(c, 0.6)
				elseif tier == 6 then
					-- glitch
					if math.random() < 0.15 then
						img.Position += UDim2.fromOffset(math.random(-10, 10), 0)
						st.Color = math.random() < 0.5 and C(255, 40, 80) or C(40, 255, 220)
					else
						st.Color = rar.color
					end
				end
				task.wait()
			end
		end)
		return hero
	end

	function UI:closeHero()
		local cr = self.crate
		local hero = cr.hero
		if not hero then
			return
		end
		cr.hero = nil
		local sc = hero:FindFirstChildOfClass("UIScale")
		if sc then
			tween(sc, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		task.delay(0.22, function()
			self:clearFx()
		end)
	end

	-- suspense while the reels spin: the box edge climbs through the rarity colours up to the best one
	function UI:crateTease(best, dur)
		local cr = self.crate
		local seq = self.crateSeq
		if best < 3 or not cr.boxStroke then
			return
		end
		task.spawn(function()
			for t = 1, best do
				if self.crateSeq ~= seq or not cr.spinning then
					return
				end
				cr.boxStroke.Color = Config.Rarities[t].color
				cr.sc.Scale = 1 + 0.015 * t
				tween(cr.sc, 0.2, { Scale = 1 })
				task.wait(dur / best)
			end
		end)
	end

	-- the moment the reels stop: big, rarity-shaped celebration for the best pull
	function UI:crateFx(bestR)
		local cr = self.crate
		local app = self.app
		self:clearFx()
		local rel = Stats.relicById[bestR.id]
		local tier = rel.rarity
		local rar = Config.Rarities[tier]
		local col = rar.color
		local center = UDim2.fromScale(0.5, 0.5)
		local rainbow = rar.rainbow == true
		local auto = cr.auto
		local seq = self.fxSeq
		if bestR.shiny and tier < 4 then
			tier = 4 -- a shiny always gets a real moment
		end
		if tier <= 1 then
			self:fxBurst(center, col, 10, 120)
			app:sound("levelup", 0, 1.2)
			return
		elseif tier == 2 then
			self:fxRing(center, col, 500, 0.6)
			self:fxBurst(center, col, 22, 220)
			app:sound("levelup", 0, 1.1)
			return
		end
		local hold = ({ [3] = 1.4, [4] = 2.2, [5] = 2.8, [6] = 2.8, [7] = 3.2, [8] = 4.2 })[tier] or 2
		local function reveal()
			if self.fxSeq ~= seq then
				return
			end
			self:fxHero(bestR, rel, rar, tier)
			self:fxFlash(tier >= 7 and C(255, 255, 255) or col, tier >= 5 and 0 or 0.4, tier >= 5 and 0.9 or 0.4)
			self:fxRing(center, col, 700, 0.7, 8)
			self:fxBurst(center, col, 20 + tier * 8, 260 + tier * 30, rainbow)
			cr.rays.Visible = tier >= 4
			cr.rainbow = rainbow or tier >= 8
			for _, rp in cr.rayParts do
				rp.BackgroundColor3 = col
				rp.BackgroundTransparency = tier >= 6 and 0.3 or 0.55
			end
			if tier == 3 then
				self:fxRain(nil, col, 30)
				app:sound("jackpot", 0, 1.15)
			elseif tier == 4 then
				self:fxRain("icon_coin", Colors.gold, 40)
				self:fxRain(nil, col, 30)
				self:fxShake(6, 0.4)
				app:sound("jackpot", 0)
			elseif tier == 5 then
				task.delay(0.15, function()
					self:fxRing(center, C(255, 255, 255), 900, 0.8, 10)
				end)
				for k = 1, 5 do
					task.delay(k * 0.18, function()
						if self.fxSeq == seq then
							self:fxLightning(col)
						end
					end)
				end
				self:fxShake(14, 0.8)
				self:fxRain(nil, col, 60)
				app:sound("boom", 0)
				app:sound("jackpot", 0, 0.9)
			elseif tier == 6 then
				for k = 1, 8 do
					task.delay(k * 0.1, function()
						if self.fxSeq == seq then
							self:fxFlash(k % 2 == 0 and C(255, 40, 80) or C(40, 255, 220), 0.6, 0.12)
						end
					end)
				end
				self:fxShake(10, 0.9)
				self:fxRain(nil, col, 50)
				app:sound("rainbow", 0, 0.8)
				app:sound("jackpot", 0)
			elseif tier == 7 then
				self:fxRise(C(255, 250, 200), 60)
				self:fxRain(nil, C(255, 240, 160), 60)
				self:fxShake(8, 0.6)
				app:sound("rainbow", 0)
				app:sound("jackpot", 0, 0.85)
			else
				-- EXOTIC: fireworks everywhere, rainbow rain, lightning, the works
				for k = 1, 10 do
					task.delay(k * 0.25, function()
						if self.fxSeq ~= seq then
							return
						end
						local p = UDim2.fromScale(0.1 + math.random() * 0.8, 0.1 + math.random() * 0.6)
						self:fxRing(p, hue(nil, k / 10), 260, 0.5, 5)
						self:fxBurst(p, col, 26, 160, true)
						app:sound("boom", 0, 1 + math.random() * 0.4)
					end)
				end
				for k = 1, 4 do
					task.delay(0.3 + k * 0.4, function()
						if self.fxSeq == seq then
							self:fxLightning(hue(nil, k / 4))
						end
					end)
				end
				self:fxRain(nil, col, 90, true)
				self:fxShake(16, 1.2)
				app:sound("rainbow", 0)
				app:sound("jackpot", 0, 0.8)
			end
			if tier >= 4 then
				app.board:celebrate(col, 60)
			end
			-- auto opening: don't block the next crate for long
			task.delay(auto and math.min(hold, 1.6) or hold, function()
				if self.fxSeq == seq then
					self:closeHero()
				end
			end)
		end
		if tier >= 5 then
			-- drumroll: the screen goes dark, a heartbeat, then BOOM
			local curtain = self:fxBlackout(0.35)
			app:sound("golem", 0, 0.7)
			task.delay(auto and 0.25 or (tier >= 8 and 0.9 or 0.6), function()
				if self.fxSeq ~= seq then
					return
				end
				tween(curtain, 0.6, { BackgroundTransparency = tier >= 8 and 0.35 or 0.6 })
				reveal()
			end)
		else
			reveal()
		end
	end
end
