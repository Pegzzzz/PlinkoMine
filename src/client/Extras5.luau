-- v0.15 PETS: eggs, the pet bag, equip / fuse / delete, and the egg-hatch + fuse animations.
-- Installed onto the UI class (see the end of UI.luau).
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

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function hue(t, off)
	return Color3.fromHSV(((t or os.clock()) * 0.6 + (off or 0)) % 1, 0.7, 1)
end

local function rowFrame(parent, h, order)
	return Style.slot({ Size = UDim2.new(1, -4, 0, h), LayoutOrder = order, Parent = parent })
end

local TYPE_STAT = { miner = "PICKAXES", brawler = "BOSS", lucky = "GEMS" }

local function petTitle(e)
	local p = Config.PetById[e.id]
	return (e.sh and "SHINY " or "") .. Config.PetTierName[e.t or 1] .. (p and p.name or "?")
end

local function powerText(e)
	return "+" .. Format.num(math.floor(Stats.petPower(e) * 100 + 0.5)) .. "%"
end

-- little fx helpers that draw on any layer
local function fxRing(layer, pos, color, size, dur)
	local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 72, Parent = layer })
	Style.corner(ring, 999)
	local st = make("UIStroke", { Thickness = 6, Color = color, Parent = ring })
	tween(ring, dur or 0.6, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quart)
	tween(st, dur or 0.6, { Transparency = 1, Thickness = 1 })
	task.delay((dur or 0.6) + 0.05, function()
		ring:Destroy()
	end)
end

local function fxBurst(layer, pos, color, n, dist, rainbow)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local d = dist * (0.5 + math.random() * 0.7)
		local sz = math.random(5, 12)
		local p = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(sz, sz), Rotation = math.random(0, 90), BackgroundColor3 = rainbow and hue(nil, i / n) or (math.random() < 0.7 and color or C(255, 255, 255)), BorderSizePixel = 0, ZIndex = 73, Parent = layer })
		local dur = 0.6 + math.random() * 0.6
		tween(p, dur, { Position = pos + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d + 40), Rotation = p.Rotation + math.random(-360, 360), BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 2) })
		task.delay(dur, function()
			p:Destroy()
		end)
	end
end

local function fxRain(layer, img, color, n, rainbow)
	for i = 1, n do
		task.delay(math.random() * 0.8, function()
			if not layer.Parent then
				return
			end
			local sz = img and math.random(22, 34) or math.random(7, 12)
			local props = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(math.random(), 0, 0, -30), Size = UDim2.fromOffset(sz, img and sz or sz * 1.6), Rotation = math.random(0, 360), ZIndex = 71, Parent = layer }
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

local function fxFlash(layer, color, from, dur)
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = from, BorderSizePixel = 0, ZIndex = 78, Parent = layer })
	tween(f, dur, { BackgroundTransparency = 1 })
	task.delay(dur, function()
		f:Destroy()
	end)
end

return function(UI)
	---------------------------------------------------------------- PETS page
	function UI:buildPets()
		local p = self:page("pets")
		self.petSel = nil
		local info = rowFrame(p, 64, -2)
		info:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		self.petInfo = fit(label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20), Text = "", TextSize = 11, TextColor3 = Colors.gold, Parent = info }), 15)
		self.petBonus = fit(label({ Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 32), Text = "", TextSize = 9, TextWrapped = true, Parent = info }), 12)

		local btnRow = make("Frame", { Size = UDim2.new(1, -4, 0, 34), BackgroundTransparency = 1, LayoutOrder = -1, Parent = p })
		Style.button({ Size = UDim2.new(1 / 3, -3, 1, 0), Text = "EQUIP BEST", TextSize = 9, Color = Colors.green, Parent = btnRow }, function()
			self.app:petAction("best")
		end)
		self.petAutoBest, self.petAutoBestRc = Style.button({ Position = UDim2.new(1 / 3, 1, 0, 0), Size = UDim2.new(1 / 3, -3, 1, 0), Text = "AUTO BEST: ON", TextSize = 8, Color = Colors.green, Parent = btnRow }, function()
			self.app:petAction("autobest", self.app.state.autoBest == false)
		end)
		local trashBtn
		trashBtn = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1 / 3, -3, 1, 0), Text = "TRASH JUNK", TextSize = 9, Color = Colors.red, Parent = btnRow }, function()
			-- tap twice to confirm: deletes unequipped plain COMMON + RARE pets
			if self.trashArmed and os.clock() - self.trashArmed < 3 then
				self.trashArmed = nil
				trashBtn.Text = "TRASH JUNK"
				self.app:petAction("trash", 2)
			else
				self.trashArmed = os.clock()
				trashBtn.Text = "SURE?"
				task.delay(3, function()
					trashBtn.Text = "TRASH JUNK"
				end)
			end
		end)

		-- auto hatch (AUTO OPEN pass): pick the egg from a drop-down list
		local ahWrap = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 0, Parent = p })
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = ahWrap })
		local ahDrop = Style.slot({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = ahWrap })
		make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = ahDrop })
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = ahDrop })
		local function pickEgg(id)
			self.app.autoHatch = id
			ahDrop.Visible = false
			self:toast(id and ("AUTO HATCHING " .. Config.EggById[id].name) or "AUTO HATCH OFF", id and Colors.green or Colors.orange)
			self:refreshPets()
		end
		local function fillEggs()
			for _, ch in ahDrop:GetChildren() do
				if ch:IsA("GuiObject") then
					ch:Destroy()
				end
			end
			local st = self.app.state
			local function item(order, text, img, color, id)
				local b = Style.button({ Size = UDim2.new(1, 0, 0, 34), Text = "", Color = color, LayoutOrder = order, Parent = ahDrop }, function()
					pickEgg(id)
				end)
				if img then
					Style.image({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = 4, Parent = b }, img)
				end
				fit(label({ Position = UDim2.fromOffset(img and 40 or 10, 0), Size = UDim2.new(1, -50, 1, 0), Text = text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = b }), 13)
				if id == self.app.autoHatch then
					Style.stroke(b, 3, Colors.gold)
				end
			end
			item(0, "OFF", nil, self.app.autoHatch and Colors.red or Colors.grey, nil)
			for i, egg in Config.Eggs do
				if Stats.eggOpen(egg, st) then
					local cost, cur = Stats.eggCost(egg, st)
					item(i, egg.name .. "  (" .. Format.num(cost) .. " " .. string.upper(cur == "stardust" and "dust" or cur) .. ")", egg.img, egg.id == self.app.autoHatch and Colors.green or Colors.panelLight, egg.id)
				end
			end
		end
		self.fillAutoHatch = fillEggs
		self.autoHatchBtn, self.autoHatchRc = Style.button({ Size = UDim2.new(1, 0, 0, 32), Text = "AUTO HATCH: OFF  v", TextSize = 9, Color = Colors.grey, LayoutOrder = 1, Parent = ahWrap }, function()
			local st = self.app.state
			if not (st.passes or {}).autoopen then
				self:show("store")
				self:toast("AUTO HATCH COMES WITH AUTO OPEN", Colors.orange)
				return
			end
			if not ahDrop.Visible then
				fillEggs()
			end
			ahDrop.Visible = not ahDrop.Visible
		end)

		-- eggs
		self.eggRows = {}
		for i, egg in Config.Eggs do
			local row = rowFrame(p, 92, i)
			local img = Style.image({ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(50, 50), Parent = row }, egg.img, egg.color)
			fit(label({ Position = UDim2.fromOffset(60, 8), Size = UDim2.new(1, -228, 0, 40), TextWrapped = true, Text = egg.name, TextSize = 11, TextColor3 = egg.color, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 14)
			local odds = fit(label({ Position = UDim2.fromOffset(8, 56), Size = UDim2.new(1, -16, 0, 32), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, TextWrapped = true, Parent = row }), 11)
			local b1, rc1 = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -86, 0, 6), Size = UDim2.fromOffset(78, 44), Text = "", TextSize = 8, Parent = row }, function()
				self.app:hatchEgg(egg.id, 1)
			end)
			local b3, rc3 = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 6), Size = UDim2.fromOffset(78, 44), Text = "", TextSize = 8, Parent = row }, function()
				self.app:hatchEgg(egg.id, 3)
			end)
			self.eggRows[egg.id] = { row = row, img = img, odds = odds, b1 = b1, rc1 = rc1, b3 = b3, rc3 = rc3 }
		end

		-- selected pet card
		local card = rowFrame(p, 96, 20)
		card.Visible = false
		self.petCard = card
		self.petCardImg = Style.image({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(80, 80), Parent = card }, "critter_rock")
		self.petCardName = fit(label({ Position = UDim2.fromOffset(96, 6), Size = UDim2.new(1, -104, 0, 20), Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Parent = card }), 14)
		self.petCardInfo = fit(label({ Position = UDim2.fromOffset(96, 28), Size = UDim2.new(1, -104, 0, 16), Text = "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Parent = card }), 11)
		local bw = UDim2.new(0.333, -38, 0, 36)
		self.petEquipBtn, self.petEquipRc = Style.button({ Position = UDim2.fromOffset(96, 52), Size = bw, Text = "EQUIP", TextSize = 8, Color = Colors.green, Parent = card }, function()
			if self.petSel then
				self.app:petAction("equip", self.petSel)
			end
		end)
		self.petFuseBtn, self.petFuseRc = Style.button({ Position = UDim2.new(0.333, 62, 0, 52), Size = bw, Text = "FUSE", TextSize = 8, Color = Colors.gold, Parent = card }, function()
			if self.petSel then
				self.app:petAction("fuse", self.petSel)
			end
		end)
		Style.button({ Position = UDim2.new(0.666, 28, 0, 52), Size = bw, Text = "DELETE", TextSize = 8, Color = Colors.red, Parent = card }, function()
			if not self.petSel then
				return
			end
			if self.deleteArmed == self.petSel then
				self.deleteArmed = nil
				self.app:petAction("delete", self.petSel)
				self.petSel = nil
			else
				self.deleteArmed = self.petSel
				self:toast("TAP AGAIN TO DELETE", Colors.red)
			end
		end)

		self.petGrid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 21, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(64, 76), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = self.petGrid })
		self.petEmpty = fit(label({ Size = UDim2.new(1, -4, 0, 30), Text = "HATCH AN EGG!", TextSize = 11, TextColor3 = Colors.textDim, LayoutOrder = 22, Parent = p }), 14)

		-- v0.16 exclusive pets: never in eggs. Silhouettes until you own one.
		local exTitle = fit(label({ Size = UDim2.new(1, -4, 0, 24), Text = "EXCLUSIVE PETS", TextSize = 13, TextColor3 = C(255, 120, 255), LayoutOrder = 30, Parent = p }), 16)
		Glyph.attach(exTitle, 1.9)
		fit(label({ Size = UDim2.new(1, -4, 0, 16), Text = "NEVER IN NORMAL EGGS. x1.5 POWER!", TextSize = 8, TextColor3 = Colors.textDim, LayoutOrder = 31, Parent = p }), 10)
		local exGrid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 32, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(84, 104), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = exGrid })
		self.exCells = {}
		for i, pd in Config.ExclusivePets do
			local rar = Config.Rarities[pd.rarity]
			local cell = Style.slot({ LayoutOrder = i, Parent = exGrid })
			local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(56, 56), Parent = cell }, Config.petImage(pd), rar.color)
			fit(label({ Position = UDim2.fromOffset(2, 60), Size = UDim2.new(1, -4, 0, 16), Text = pd.name, TextSize = 8, TextColor3 = rar.color, Parent = cell }), 10)
			local src
			if pd.egg then
				src = Config.EggById[pd.egg].name .. string.format(" %.2g%%", pd.chance * 100)
			elseif pd.gift then
				src = "GIFT CALENDAR"
			elseif pd.crate then
				local cr = Stats.crateById(pd.crate)
				src = (cr and cr.name or "CRATE") .. string.format(" %.2g%%", pd.chance * 100)
			else
				src = "MINER PASS"
			end
			fit(label({ Position = UDim2.fromOffset(2, 78), Size = UDim2.new(1, -4, 0, 22), Text = src, TextSize = 7, TextColor3 = Colors.textDim, TextWrapped = true, Parent = cell }), 9)
			self.exCells[pd.id] = { cell = cell, im = im, rar = rar }
		end
	end

	local function oddsText(luck)
		local odds = Stats.rarityOdds(luck)
		-- show the two rarest tiers that are at least 0.01%
		local parts = {}
		for i = #odds, 1, -1 do
			if odds[i] >= 0.0001 and #parts < 2 then
				local rar = Config.Rarities[i]
				local pc = odds[i] * 100
				table.insert(parts, 1, string.format('<font color="#%s">%s %s%%</font>', rar.color:ToHex(), rar.name, pc >= 1 and string.format("%.0f", pc) or string.format("%.2f", pc)))
			end
		end
		return table.concat(parts, "  ")
	end

	function UI:petSignature(st)
		local parts = {}
		for _, e in st.pets or {} do
			table.insert(parts, e.u .. ":" .. (e.t or 1))
		end
		return table.concat(parts, ",") .. "|" .. table.concat(st.petEquip or {}, ",") .. "|" .. tostring(self.petSel)
	end

	function UI:rebuildPetGrid(st)
		for _, ch in self.petGrid:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		local equipped = {}
		for _, uid in st.petEquip or {} do
			equipped[uid] = true
		end
		local list = table.clone(st.pets or {})
		table.sort(list, function(a, b)
			local ea, eb = equipped[a.u] and 1 or 0, equipped[b.u] and 1 or 0
			if ea ~= eb then
				return ea > eb
			end
			local pa, pb = Stats.petPower(a), Stats.petPower(b)
			if pa ~= pb then
				return pa > pb
			end
			return a.u > b.u
		end)
		for i, e in list do
			local p = Config.PetById[e.id]
			if p then
				local rar = Config.Rarities[p.rarity]
				local cell = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.slot, LayoutOrder = i, Parent = self.petGrid })
				Style.corner(cell, 8)
				local stroke = Style.stroke(cell, self.petSel == e.u and 4 or 2.5, self.petSel == e.u and C(255, 255, 255) or rar.color)
				if (e.t or 1) == 3 or rar.rainbow then
					make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 80, 80)), ColorSequenceKeypoint.new(0.33, C(255, 255, 80)), ColorSequenceKeypoint.new(0.66, C(80, 255, 255)), ColorSequenceKeypoint.new(1, C(255, 80, 255)) }), Parent = stroke })
				end
				local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = cell }, Config.petImage(p), rar.color)
				if (e.t or 1) == 2 then
					im.ImageColor3 = C(255, 225, 130)
					cell.BackgroundColor3 = C(90, 70, 20)
				elseif (e.t or 1) == 3 then
					cell.BackgroundColor3 = C(70, 30, 90)
				end
				fit(label({ Position = UDim2.fromOffset(2, 50), Size = UDim2.new(1, -4, 0, 12), Text = p.name, TextSize = 6, TextColor3 = rar.color, Parent = cell }), 8)
				fit(label({ Position = UDim2.fromOffset(2, 62), Size = UDim2.new(1, -4, 0, 12), Text = powerText(e), TextSize = 7, TextColor3 = Colors.gold, Parent = cell }), 9)
				if equipped[e.u] then
					local tag = make("Frame", { Position = UDim2.fromOffset(-3, -3), Size = UDim2.fromOffset(18, 16), BackgroundColor3 = Colors.green, ZIndex = 3, Parent = cell })
					Style.corner(tag, 6)
					Style.stroke(tag, 2)
					label({ Size = UDim2.fromScale(1, 1), Text = "E", TextSize = 8, ZIndex = 4, Parent = tag })
				end
				if e.sh then
					label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0), Size = UDim2.fromOffset(16, 16), Text = "\u{2726}", TextSize = 9, TextColor3 = C(255, 255, 255), ZIndex = 4, Parent = cell })
				end
				cell.Activated:Connect(function()
					self.app:sound("click", 0.1)
					self.petSel = (self.petSel ~= e.u) and e.u or nil
					self.deleteArmed = nil
					self:refreshPets()
				end)
			end
		end
		self.petEmpty.Visible = #list == 0
	end

	function UI:refreshPets()
		do
			local own = {}
			for _, e in (self.app.state.pets or {}) do
				own[e.id] = true
			end
			for id, c in self.exCells or {} do
				c.im.ImageColor3 = own[id] and Color3.new(1, 1, 1) or Color3.fromRGB(20, 12, 36)
				local st = c.cell:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color = own[id] and c.rar.color or Colors.panelLight
				end
			end
		end
		local app = self.app
		local st = app.state
		local slots = Stats.petSlots(st)
		local eq = Stats.petEquipped(st)
		local t = app.stats.pets or Stats.petTotals(st)
		self.petInfo.Text = "PETS " .. #eq .. "/" .. slots .. "   BAG " .. #(st.pets or {}) .. "/" .. Config.PetBag
		local ah = app.autoHatch and Config.EggById[app.autoHatch]
		local waiting = false
		if ah then
			local cost, cur = Stats.eggCost(ah, app.state)
			waiting = (app.state[cur] or 0) < cost
		end
		local ab = app.state.autoBest ~= false
		self.petAutoBest.Text = ab and "AUTO BEST: ON" or "AUTO BEST: OFF"
		self.petAutoBestRc(ab and Colors.green or Colors.grey)
		local hasAuto = (st.passes or {}).autoopen == true
		self.autoHatchBtn.Text = not hasAuto and "AUTO HATCH (LOCKED)" or (ah and ("AUTO: " .. ah.name .. (waiting and " (SAVING UP)" or "")) or "AUTO HATCH: OFF") .. "  v"
		self.autoHatchRc(ah and Colors.green or Colors.grey)
		self.petBonus.Text = string.format("x%s COINS   x%s BOSS   x%s GEMS   +%d PICKAXES", Format.num(1 + t.coins), Format.num(1 + t.golem), Format.num(1 + t.gems), #t.miners)
		for _, egg in Config.Eggs do
			local r = self.eggRows[egg.id]
			local okOpen, why = Stats.eggOpen(egg, st)
			if okOpen then
				local cost, cur = Stats.eggCost(egg, st)
				local have = st[cur] or 0
				r.odds.Text = egg.pool and self:poolOddsText(egg, true) or oddsText(Stats.eggLuck(egg, st, st.passes))
				r.b1.Text = "x1\n" .. Format.num(cost)
				r.b3.Text = "x3\n" .. Format.num(cost * 3)
				local col = cur == "gems" and Colors.gem or (cur == "stardust" and C(255, 240, 150) or (cur == "flakes" and Colors.blue or Colors.green))
				r.rc1(have >= cost and col or Colors.grey)
				r.rc3(have >= cost * 3 and col or Colors.grey)
				r.img.ImageColor3 = C(255, 255, 255)
			else
				r.odds.Text = why
				r.b1.Text = "LOCKED"
				r.b3.Text = "LOCKED"
				r.rc1(Colors.grey)
				r.rc3(Colors.grey)
				r.img.ImageColor3 = C(60, 60, 70)
			end
		end
		-- selected pet
		local sel = self.petSel and Stats.petByUid(st, self.petSel)
		if not sel then
			self.petSel = nil
		end
		self.petCard.Visible = sel ~= nil
		if sel then
			local p = Config.PetById[sel.id]
			local rar = Config.Rarities[p.rarity]
			local ty = Config.PetTypes[p.type]
			Style.setImage(self.petCardImg, Config.petImage(p), rar.color)
			self.petCardImg.ImageColor3 = (sel.t or 1) == 2 and C(255, 225, 130) or C(255, 255, 255)
			self.petCardName.Text = petTitle(sel)
			self.petCardName.TextColor3 = rar.color
			self.petCardInfo.Text = string.format('<font color="#%s">%s</font>  %s COINS  +%s', ty.color:ToHex(), ty.name, powerText(sel), TYPE_STAT[p.type])
			local on = table.find(st.petEquip or {}, sel.u) ~= nil
			self.petEquipBtn.Text = on and "UNEQUIP" or "EQUIP"
			self.petEquipRc(on and Colors.grey or Colors.green)
			local same = 0
			for _, o in st.pets do
				if o.id == sel.id and (o.t or 1) == (sel.t or 1) then
					same += 1
				end
			end
			if (sel.t or 1) >= #Config.PetTierMult then
				self.petFuseBtn.Text = "MAX"
				self.petFuseRc(Colors.grey)
			else
				self.petFuseBtn.Text = "FUSE " .. math.min(same, Config.PetFuse) .. "/" .. Config.PetFuse
				self.petFuseRc(same >= Config.PetFuse and Colors.gold or Colors.grey)
			end
		end
		local sig = self:petSignature(st)
		if sig ~= self.petSig then
			self.petSig = sig
			self:rebuildPetGrid(st)
		end
	end

	---------------------------------------------------------------- HATCH animation
	-- eggs wobble (more for rarer pets, glowing up through the rarity colours), crack,
	-- and the pet pops out with an effect that grows with its rarity.
	function UI:showHatch(eggId, results, done)
		local app = self.app
		local egg = type(eggId) == "table" and eggId or Config.EggById[eggId]
		local quick = app.settings.quickCrate
		local best = 1
		for _, r in results do
			best = math.max(best, r.rarity)
		end
		local fresh = {}
		for _, r in results do
			fresh[r.u] = true
		end
		local owned = {}
		for _, e in app.state.pets or {} do
			if not fresh[e.u] then
				owned[e.id] = (owned[e.id] or 0) + 1
			end
		end
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 70, Parent = self.gui })
		tween(shade, 0.25, { BackgroundTransparency = 0.4 })
		local layer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 70, Parent = shade })
		local n = #results
		local eggs = {}
		for i = 1, n do
			local x = 0.5 + (i - (n + 1) / 2) * 0.22
			local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.45), Size = UDim2.fromOffset(160, 160), BackgroundTransparency = 1, ZIndex = 74, Parent = layer })
			local glow = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.8, 1.8), ImageTransparency = 0.5, ZIndex = 74, Parent = holder }, egg.color)
			local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 75, Parent = holder }, egg.img, egg.color)
			local sc = make("UIScale", { Scale = 0, Parent = holder })
			tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			eggs[i] = { holder = holder, glow = glow, im = im, sc = sc, x = x, r = results[i] }
		end
		local closed = false
		local finished = false
		local function close()
			if closed then
				return
			end
			closed = true
			tween(shade, 0.25, { BackgroundTransparency = 1 })
			for _, ch in layer:GetChildren() do
				local s = ch:FindFirstChildOfClass("UIScale")
				if s then
					tween(s, 0.2, { Scale = 0 })
				end
			end
			task.delay(0.3, function()
				shade:Destroy()
			end)
			done()
		end
		shade.Activated:Connect(function()
			if finished then
				close()
			end
		end)
		task.spawn(function()
			task.wait(quick and 0.15 or 0.45)
			-- wobbles: 2 for commons up to 6 for the rarest, glow climbing the rarity colours
			local wobbles = quick and 1 or math.min(6, 1 + math.ceil(best * 0.7))
			if best >= 5 and not quick then
				app:sound("drumroll", 0)
				tween(shade, 0.6, { BackgroundTransparency = 0.12 })
			end
			for w = 1, wobbles do
				local col = Config.Rarities[math.max(1, math.ceil(best * w / wobbles))].color
				for _, e in eggs do
					local myCol = Config.Rarities[math.max(1, math.min(e.r.rarity, math.ceil(best * w / wobbles)))].color
					e.glow.ImageColor3 = myCol
					local dir = (w % 2 == 0) and 1 or -1
					tween(e.holder, 0.09, { Rotation = 18 * dir }, Enum.EasingStyle.Sine)
					task.delay(0.09, function()
						tween(e.holder, 0.12, { Rotation = -10 * dir }, Enum.EasingStyle.Sine)
					end)
					task.delay(0.21, function()
						tween(e.holder, 0.1, { Rotation = 0 }, Enum.EasingStyle.Sine)
					end)
					e.sc.Scale = 1 + 0.04 * w
				end
				app:sound("wobble", 0.1, 0.9 + w * 0.06)
				if best >= 5 and w >= wobbles - 1 and not quick then
					fxFlash(layer, col, 0.7, 0.2)
				end
				task.wait(quick and 0.15 or math.max(0.22, 0.42 - w * 0.03))
			end
			-- crack!
			app:sound("crack", 0.05)
			for _, e in eggs do
				local rar = Config.Rarities[e.r.rarity]
				local pos = UDim2.fromScale(e.x, 0.45)
				fxFlash(layer, C(255, 255, 255), 0.35, 0.3)
				fxRing(layer, pos, rar.color, 260 + e.r.rarity * 40, 0.6)
				fxBurst(layer, pos, rar.color, 12 + e.r.rarity * 4, 90 + e.r.rarity * 15, rar.rainbow)
				tween(e.im, 0.18, { ImageTransparency = 1, Size = UDim2.fromScale(1.3, 1.3) })
				-- the pet
				local p = Config.PetById[e.r.id]
				local rays = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.2, 2.2), ImageTransparency = 0.2, ZIndex = 74, Parent = e.holder }, rar.color)
				local pet = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0), Rotation = -180, ZIndex = 76, Parent = e.holder }, Config.petImage(p), rar.color)
				tween(pet, 0.5, { Size = UDim2.fromScale(0.95, 0.95), Rotation = 0 }, Enum.EasingStyle.Back)
				local nm = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4), Size = UDim2.fromOffset(200, 24), Text = (e.r.shiny and "SHINY " or "") .. p.name, TextSize = 14, TextColor3 = rar.color, ZIndex = 77, Parent = e.holder })
				nm.TextStrokeTransparency = 0
				Glyph.attach(nm, 1.9)
				label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 28), Size = UDim2.fromOffset(200, 18), Text = rar.name, TextSize = 10, TextColor3 = rar.color, ZIndex = 77, Parent = e.holder })
				if not owned[e.r.id] then
					owned[e.r.id] = 1
					local tag = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(80, 22), Text = "NEW!", TextSize = 14, TextColor3 = Colors.gold, Rotation = -8, ZIndex = 78, Parent = e.holder })
					tag.TextStrokeTransparency = 0
				end
				task.spawn(function()
					local t0 = os.clock()
					while rays.Parent do
						local t = os.clock() - t0
						rays.Rotation = t * 60
						pet.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 3) * 5)
						if rar.rainbow then
							local c = hue(t)
							rays.ImageColor3 = c
							nm.TextColor3 = c
						elseif e.r.rarity == 6 and math.random() < 0.12 then
							pet.Position += UDim2.fromOffset(math.random(-8, 8), 0)
							pet.ImageColor3 = math.random() < 0.5 and C(120, 255, 220) or C(255, 120, 255)
						else
							pet.ImageColor3 = C(255, 255, 255)
						end
						task.wait()
					end
				end)
			end
			app:sound("petpop", 0.05)
			-- rarity party
			local rar = Config.Rarities[best]
			if best >= 3 then
				fxRain(layer, nil, rar.color, quick and 12 or 30, rar.rainbow)
				app:sound(best >= 4 and "jackpot" or "rainbow", 0)
			end
			if best >= 4 then
				fxRain(layer, "icon_coin", nil, quick and 8 or 22)
			end
			if best >= 5 and not quick then
				app.board.shake = math.max(app.board.shake or 0, 12)
				for k = 1, 3 do
					task.delay(k * 0.25, function()
						if layer.Parent then
							fxFlash(layer, rar.color, 0.5, 0.25)
						end
					end)
				end
			end
			if best >= 7 and not quick then
				for k = 1, 6 do
					task.delay(k * 0.3, function()
						if layer.Parent then
							fxBurst(layer, UDim2.fromScale(0.15 + math.random() * 0.7, 0.15 + math.random() * 0.5), rar.color, 20, 120, rar.rainbow)
						end
					end)
				end
			end
			finished = true
			task.wait(quick and 0.9 or (best >= 5 and 3.2 or 2.2))
			close()
		end)
	end

	---------------------------------------------------------------- FUSE animation
	function UI:showFuse(res)
		local app = self.app
		local p = Config.PetById[res.id]
		if not p then
			return
		end
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 70, Parent = self.gui })
		tween(shade, 0.25, { BackgroundTransparency = 0.35 })
		local layer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 70, Parent = shade })
		app:sound("fuse", 0)
		local center = UDim2.fromScale(0.5, 0.45)
		local col = res.t == 3 and C(255, 120, 255) or Colors.gold
		local minis = {}
		for i = 1, Config.PetFuse do
			local a = (i / Config.PetFuse) * math.pi * 2
			local m = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = center + UDim2.fromOffset(math.cos(a) * 150, math.sin(a) * 150), Size = UDim2.fromOffset(60, 60), ZIndex = 74, Parent = layer }, Config.petImage(p), col)
			table.insert(minis, m)
			tween(m, 0.9, { Position = center, Rotation = 360, Size = UDim2.fromOffset(30, 30) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		task.delay(0.9, function()
			for _, m in minis do
				m:Destroy()
			end
			fxFlash(layer, C(255, 255, 255), 0.1, 0.4)
			fxRing(layer, center, col, 420, 0.7)
			fxBurst(layer, center, col, 40, 180, res.t == 3)
			fxRain(layer, nil, col, 30, res.t == 3)
			local rays = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(340, 340), ImageTransparency = 0.15, ZIndex = 74, Parent = layer }, col)
			local pet = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(0, 0), ZIndex = 76, Parent = layer }, Config.petImage(p), col)
			if res.t == 2 then
				pet.ImageColor3 = C(255, 225, 130)
			end
			tween(pet, 0.5, { Size = UDim2.fromOffset(170, 170) }, Enum.EasingStyle.Back)
			local nm = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(320, 30), Text = Config.PetTierName[res.t] .. p.name .. "!", TextSize = 18, TextColor3 = col, ZIndex = 77, Parent = layer })
			nm.TextStrokeTransparency = 0
			Glyph.attach(nm, 2)
			app:sound("jackpot", 0)
			task.spawn(function()
				local t0 = os.clock()
				while rays.Parent do
					local t = os.clock() - t0
					rays.Rotation = t * 50
					if res.t == 3 then
						local c = hue(t)
						rays.ImageColor3 = c
						pet.ImageColor3 = c
						nm.TextColor3 = c
					end
					task.wait()
				end
			end)
		end)
		local closed = false
		local function close()
			if closed then
				return
			end
			closed = true
			tween(shade, 0.25, { BackgroundTransparency = 1 })
			task.delay(0.3, function()
				shade:Destroy()
			end)
		end
		shade.Activated:Connect(close)
		task.delay(3.5, close)
	end

	---------------------------------------------------------------- v0.16 EQUIPPED strip (top of the left column)
	function UI:buildEquipped()
		local box = Style.slot({ Size = UDim2.new(1, -4, 0, 62), LayoutOrder = -100, Parent = self.leftCol })
		box:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		self.eqBox = box
		self.eqRows = {}
		for i, def in { { "GEAR", "relics" }, { "PETS", "pets" } } do
			local y = 3 + (i - 1) * 29
			local tag = make("TextButton", { Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(46, 27), Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = box })
			fit(label({ Size = UDim2.fromScale(1, 1), Text = def[1], TextSize = 9, TextColor3 = Colors.gold, Parent = tag }), 11)
			tag.Activated:Connect(function()
				self:show(def[2])
			end)
			local strip = make("Frame", { Position = UDim2.fromOffset(52, y), Size = UDim2.new(1, -56, 0, 27), BackgroundTransparency = 1, Parent = box })
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = strip })
			self.eqRows[i] = { strip = strip, section = def[2] }
		end
	end

	local function eqIcon(self, row, order, img, color, size, section, tint)
		local b = make("TextButton", { Size = UDim2.fromOffset(size, size), Text = "", AutoButtonColor = false, BackgroundColor3 = Style.darken(color, 0.65), LayoutOrder = order, Parent = row.strip })
		Style.corner(b, 6)
		Style.stroke(b, 2, color)
		if img == "icon_plus" then
			label({ Size = UDim2.fromScale(1, 1), Text = "+", TextSize = 14, TextColor3 = Colors.textDim, Parent = b })
		else
			local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), Parent = b }, img, color)
			if tint then
				im.ImageColor3 = tint
			end
		end
		b.Activated:Connect(function()
			self:show(section)
		end)
		return b
	end

	function UI:refreshEquipped()
		local st = self.app.state
		if not self.eqBox then
			return
		end
		local sig = table.concat(st.relicEquip or {}, ",") .. "|" .. table.concat(st.petEquip or {}, ",") .. "|" .. tostring(st.nuggetSkin) .. "|" .. tostring(st.skin) .. "|" .. tostring(st.extraPetSlots) .. "|" .. tostring(st.bestZone)
		if sig == self.eqSig then
			return
		end
		self.eqSig = sig
		-- new players: keep the left column clean until there's something to show
		local hasGear = #(st.relicEquip or {}) > 0 or #(st.petEquip or {}) > 0 or st.nuggetSkin ~= nil
		self.eqBox.Visible = hasGear
		if not hasGear then
			return
		end
		for _, row in self.eqRows do
			for _, ch in row.strip:GetChildren() do
				if ch:IsA("GuiObject") then
					ch:Destroy()
				end
			end
		end
		-- gear: pickaxe relics, nugget skin, ball trail
		local gear = {}
		for _, id in st.relicEquip or {} do
			local rel = Stats.relicById[id]
			if rel and rel.kind ~= "nugget" then
				table.insert(gear, { rel.img, Config.Rarities[rel.rarity].color, "relics" })
			end
		end
		local slots = Stats.relicSlots(st, st.passes)
		for _ = #gear + 1, slots do
			table.insert(gear, { "icon_plus", Colors.panelLight, "relics", true })
		end
		local nug = st.nuggetSkin and Stats.relicById[st.nuggetSkin]
		if nug then
			table.insert(gear, { nug.img, Config.Rarities[nug.rarity].color, "relics" })
		end
		local skin = Stats.skinById[st.skin or "classic"]
		if skin then
			table.insert(gear, { "icon_trails", skin.trailColor, "trails", false, skin.trailColor })
		end
		local function fill(row, list)
			local w = row.strip.AbsoluteSize.X
			w = (w and w > 0) and w or 260
			local size = math.clamp(math.floor((w - 3 * (#list - 1)) / math.max(1, #list)), 18, 26)
			for i, it in list do
				if it[4] == true then
					local b = eqIcon(self, row, i, "icon_plus", it[2], size, it[3])
					b.BackgroundTransparency = 0.6
				else
					eqIcon(self, row, i, it[1], it[2], size, it[3], it[5])
				end
			end
		end
		fill(self.eqRows[1], gear)
		-- pets
		local pets = {}
		for _, e in Stats.petEquipped(st) do
			local p = Config.PetById[e.id]
			if p then
				local col = e.sh and Color3.fromRGB(255, 255, 255) or ((e.t or 1) == 3 and Color3.fromRGB(255, 120, 255) or ((e.t or 1) == 2 and Colors.gold or Config.Rarities[p.rarity].color))
				table.insert(pets, { Config.petImage(p), col, "pets" })
			end
		end
		for _ = #pets + 1, Stats.petSlots(st) do
			table.insert(pets, { "icon_plus", Colors.panelLight, "pets", true })
		end
		fill(self.eqRows[2], pets)
	end
end
