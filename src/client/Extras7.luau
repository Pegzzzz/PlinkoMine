-- v0.20 screens: AUTO (every automatic switch in one menu), CRATES (open them) and GEAR (wear what you found).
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
	return Style.fitText(lbl, maxSize or lbl.TextSize)
end

local function rowFrame(parent, h, order)
	return Style.slot({ Size = UDim2.new(1, -4, 0, h), LayoutOrder = order, Parent = parent })
end

local function title(parent, text, color, order)
	return fit(label({ Size = UDim2.new(1, -4, 0, 22), Text = text, TextSize = 10, TextColor3 = color, LayoutOrder = order, Parent = parent }), 14)
end

local function clear(frame)
	for _, ch in frame:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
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
local STAT_ORDER = { "coins", "golem", "gems", "luck", "xp" }

return function(UI)
	---------------------------------------------------------------- AUTO
	-- a small button on other menus that opens the AUTO menu and shows if that part is on
	function UI:autoLink(props)
		props.Text, props.TextSize, props.Color = "AUTO: OFF", 9, Colors.grey
		return Style.button(props, function()
			self:show("auto")
		end)
	end

	function UI:paintAutoLink(btn, recolor, on)
		btn.Text = on and "AUTO: ON" or "AUTO: OFF"
		recolor(on and Colors.green or Colors.grey)
	end

	-- the switches, top to bottom. locked() returns what unlocks it, or nil when it is free to use
	local AUTO = {
		{ id = "drop", name = "MINING", note = "DROPS PICKAXES", icon = "pick_iron", on = function(a)
			return a.auto
		end, locked = function(a)
			return not a.stats.autoDrop and "UNLOCKS IN ZONE 2" or nil
		end, flip = function(a)
			a:toggleAuto()
		end },
		{ id = "skills", name = "SKILLS", note = "USES THEM WHEN READY", icon = "icon_skills", store = true, on = function(a)
			return a.autoSkills
		end, locked = function(a)
			return not a.stats.autoSkills and "PASS, OR ASCEND ONCE" or nil
		end, flip = function(a)
			a:toggleAutoSkills()
		end },
		{ id = "buy", name = "UPGRADES", note = "UPGRADES + PICKAXE", icon = "icon_coin", store = true, on = function(a)
			return a.autoBuy
		end, locked = function(a)
			return not a.stats.autoBuy and "PASS, OR ROBO BUYER PERK" or nil
		end, flip = function(a)
			a:toggleAutoBuy()
		end },
		{ id = "carts", name = "MINECARTS", note = "UPGRADES YOUR CARTS", icon = "icon_carts", on = function(a)
			return a.autoCarts
		end, flip = function(a)
			a:setToggle("autoCarts", not a.autoCarts)
		end },
		{ id = "dig", name = "DIG DEEPER", note = "GOES TO THE NEXT ZONE", icon = "icon_dig", on = function(a)
			return a.autoDig
		end, flip = function(a)
			a:setToggle("autoDig", not a.autoDig)
		end },
		{ id = "best", name = "EQUIP BEST", note = "PETS + GEAR", icon = "icon_pets", on = function(a)
			return a.state.autoBest ~= false
		end, flip = function(a)
			a:petAction("autobest", a.state.autoBest == false)
		end },
		{ id = "eggs", name = "HATCH EGGS", icon = "icon_pets", store = true, pick = "egg", on = function(a)
			return a.autoHatch ~= nil
		end, locked = function(a)
			return not (a.state.passes or {}).autoopen and "NEEDS THE AUTO OPEN PASS" or nil
		end },
		{ id = "crates", name = "OPEN CRATES", icon = "crate_gem", store = true, pick = "crate", on = function(a)
			return a.autoOpen ~= nil
		end, locked = function(a)
			return not (a.state.passes or {}).autoopen and "NEEDS THE AUTO OPEN PASS" or nil
		end },
	}

	function UI:autoCount()
		local n = 0
		for _, d in AUTO do
			if d.id ~= "best" and d.on(self.app) and not (d.locked and d.locked(self.app)) then
				n += 1
			end
		end
		return n
	end

	function UI:buildAuto()
		local p = self:page("auto")
		local top = make("Frame", { Size = UDim2.new(1, -4, 0, 36), BackgroundTransparency = 1, LayoutOrder = 0, Parent = p })
		Style.button({ Size = UDim2.new(0.5, -3, 1, 0), Text = "ALL ON", TextSize = 10, Color = Colors.green, Parent = top }, function()
			self.app:setAllAuto(true)
		end)
		Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -3, 1, 0), Text = "ALL OFF", TextSize = 10, Color = Colors.red, Parent = top }, function()
			self.app:setAllAuto(false)
		end)
		self.autoRows = {}
		for i, d in AUTO do
			local row = rowFrame(p, 50, i * 2)
			Style.image({ Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(32, 32), Parent = row }, d.icon, Colors.gold)
			fit(label({ Position = UDim2.fromOffset(48, 6), Size = UDim2.new(1, -152, 0, 20), Text = d.name, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 15)
			local note = fit(label({ Position = UDim2.fromOffset(48, 27), Size = UDim2.new(1, -152, 0, 16), Text = d.note or "", TextSize = 8, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = row }), 11)
			local drop
			if d.pick then
				drop = Style.slot({ Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = i * 2 + 1, Parent = p })
				make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = drop })
				make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = drop })
			end
			local btn, recolor = Style.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(88, 36), Text = "", TextSize = 10, Parent = row }, function()
				if d.locked and d.locked(self.app) then
					if d.store then
						self:show("store")
					else
						self:toast(d.locked(self.app), Colors.orange)
					end
				elseif d.pick then
					if d.on(self.app) then
						self:pickAuto(d, nil) -- one tap turns it off
					elseif drop.Visible then
						drop.Visible = false
					else
						self:fillAuto(d, drop)
						drop.Visible = true
					end
				else
					d.flip(self.app)
				end
				self:refreshAuto()
			end)
			self.autoRows[d.id] = { def = d, note = note, btn = btn, recolor = recolor, drop = drop }
		end
	end

	-- choose which egg / crate to keep opening (nil = stop)
	function UI:pickAuto(d, id)
		if d.pick == "egg" then
			self.app.autoHatch = id
			self:toast(id and ("AUTO HATCHING " .. Config.EggById[id].name) or "AUTO HATCH OFF", id and Colors.green or Colors.orange)
		else
			self.app.autoOpen = id
			self:toast(id and ("AUTO OPENING " .. Stats.crateById(id).name) or "AUTO OPEN OFF", id and Colors.green or Colors.orange)
		end
		self.autoRows[d.id].drop.Visible = false
		self:refresh()
	end

	function UI:fillAuto(d, drop)
		clear(drop)
		local st = self.app.state
		local function item(order, text, img, id)
			local b = Style.button({ Size = UDim2.new(1, 0, 0, 36), Text = "", Color = Colors.panelLight, LayoutOrder = order, Parent = drop }, function()
				self:pickAuto(d, id)
			end)
			Style.image({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = 3, Parent = b }, img)
			fit(label({ Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -46, 1, 0), Text = text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = b }), 13)
		end
		local function price(cost, cur)
			return "   " .. Format.num(cost) .. " " .. string.upper(cur == "stardust" and "dust" or cur)
		end
		if d.pick == "egg" then
			for i, egg in Config.Eggs do
				if Stats.eggOpen(egg, st) then
					item(i, egg.name .. price(Stats.eggCost(egg, st)), egg.img, egg.id)
				end
			end
		else
			for i, cr in Config.Crates do
				if cr.currency ~= "robux" and Stats.crateOpen(cr, st) then
					item(i, cr.name .. price(Stats.crateCost(cr, st)), cr.icon, cr.id)
				end
			end
		end
	end

	function UI:refreshAuto()
		local app = self.app
		for _, r in self.autoRows do
			local d = r.def
			local locked = d.locked and d.locked(app)
			if locked then
				r.note.Text = locked
				r.btn.Text = d.store and "UNLOCK" or "LOCKED"
				r.recolor(d.store and Colors.gem or Colors.grey)
			else
				local on = d.on(app)
				if d.pick then
					local what = on and (d.pick == "egg" and Config.EggById[app.autoHatch] or Stats.crateById(app.autoOpen))
					r.note.Text = what and what.name or "TAP TO CHOOSE ONE"
					if what and d.pick == "egg" then
						local cost, cur = Stats.eggCost(what, app.state)
						if (app.state[cur] or 0) < cost then
							r.note.Text = what.name .. " (SAVING UP)"
						end
					end
				else
					r.note.Text = d.note
				end
				r.btn.Text = on and "ON" or (d.pick and "CHOOSE" or "OFF")
				r.recolor(on and Colors.green or (d.pick and Colors.blue or Colors.grey))
			end
		end
	end

	---------------------------------------------------------------- CRATES
	function UI:buildCrates()
		local p = self:page("crates")
		self.crateRows = {}
		-- how many to open at once
		local countRow = make("Frame", { Size = UDim2.new(1, -4, 0, 32), BackgroundTransparency = 1, LayoutOrder = -500, Parent = p })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = countRow })
		label({ Size = UDim2.fromOffset(54, 32), Text = "OPEN:", TextSize = 9, Parent = countRow })
		self.countBtns = {}
		for _, n in Config.CrateCounts do
			local _, rc = Style.button({ Size = UDim2.fromOffset(46, 32), Text = "x" .. n, TextSize = 10, Color = Colors.grey, Parent = countRow }, function()
				self.app.crateCount = n
				self:refreshCrates()
			end)
			self.countBtns[n] = rc
		end
		local autoRow = make("Frame", { Size = UDim2.new(1, -4, 0, 32), BackgroundTransparency = 1, LayoutOrder = -499, Parent = p })
		self.crateAutoLink, self.crateAutoLinkRc = self:autoLink({ Size = UDim2.new(0.5, -3, 1, 0), Parent = autoRow })
		self.skipAnimBtn, self.skipAnimRecolor = Style.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -3, 1, 0), Text = "", TextSize = 9, Color = Colors.grey, Parent = autoRow }, function()
			self.app:setSetting("quickCrate", not self.app.settings.quickCrate)
			self:refreshCrates()
		end)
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
	end

	function UI:refreshCrates()
		local app = self.app
		local st = app.state
		local cnt = app.crateCount or 1
		for n, rc in self.countBtns do
			rc(n == cnt and Colors.blue or Colors.grey)
		end
		self:paintAutoLink(self.crateAutoLink, self.crateAutoLinkRc, app.autoOpen ~= nil)
		self.skipAnimBtn.Text = app.settings.quickCrate and "ANIMATION: OFF" or "ANIMATION: ON"
		self.skipAnimRecolor(app.settings.quickCrate and Colors.grey or Colors.green)
		for i, cr in Config.Crates do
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
			r.row.LayoutOrder = (cr.event and -200 or 0) + (cr.world and (st.world == cr.world and -100 or 100) or 0) + i -- this zone's crate first
			if visible then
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
	end

	---------------------------------------------------------------- GEAR (saved as "relics")
	local SHINY = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 120, 220)), ColorSequenceKeypoint.new(0.5, C(255, 255, 160)), ColorSequenceKeypoint.new(1, C(120, 220, 255)) })

	local function isOn(st, rel)
		if rel.kind == "nugget" then
			return st.nuggetSkin == rel.id
		end
		return table.find(st.relicEquip or {}, rel.id) ~= nil
	end

	-- where a missing item comes from
	local function source(rel)
		if rel.pass then
			return "MINER PASS"
		elseif rel.world then
			return Config.WorldById[rel.world].name .. " CRATE"
		elseif rel.event then
			return "FROST CRATE"
		end
		return "ANY CRATE"
	end

	local function gearCell(self, parent, rel, order, st)
		local rar = Config.Rarities[rel.rarity]
		local n = (st.relics or {})[rel.id] or 0
		local on = isOn(st, rel)
		local shiny = (st.shiny or {})[rel.id]
		local cell = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = on and C(30, 70, 50) or Colors.slot, LayoutOrder = order, Parent = parent })
		Style.corner(cell, 8)
		local stroke = Style.stroke(cell, on and 3 or 2, on and Colors.green or rar.color)
		if shiny then
			make("UIGradient", { Color = SHINY, Parent = stroke })
		end
		local img = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(48, 48), Parent = cell }, rel.img, rar.color)
		local a, b
		if n > 0 then
			local s = Stats.relicStars(n)
			a = "+" .. Format.num(math.floor(Stats.relicBonus(rel.id, n, shiny) * 100)) .. "% " .. Config.RelicStatName[rel.stat]
			b = (shiny and "SHINY " or "") .. (s >= Config.RelicMaxStars and "MAX" or (s > 0 and string.rep("*", s) or rar.name))
		else
			img.ImageColor3 = C(0, 0, 0)
			img.ImageTransparency = 0.35
			a = rar.name
			b = source(rel)
		end
		fit(label({ Position = UDim2.fromOffset(2, 52), Size = UDim2.new(1, -4, 0, 14), Text = n > 0 and rel.name or "???", TextSize = 7, TextColor3 = rar.color, Parent = cell }), 10)
		fit(label({ Position = UDim2.fromOffset(2, 66), Size = UDim2.new(1, -4, 0, 16), Text = a, TextSize = 9, TextColor3 = n > 0 and STAT_COLOR[rel.stat] or Colors.textDim, Parent = cell }), 12)
		fit(label({ Position = UDim2.fromOffset(2, 82), Size = UDim2.new(1, -4, 0, 13), Text = b, TextSize = 7, TextColor3 = n > 0 and Colors.gold or Colors.textDim, Parent = cell }), 9)
		if on then
			local tag = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -7), Size = UDim2.fromOffset(46, 14), BackgroundColor3 = Colors.green, ZIndex = 3, Parent = cell })
			Style.corner(tag, 5)
			label({ Size = UDim2.fromScale(1, 1), Text = "ON", TextSize = 7, ZIndex = 4, Parent = tag })
		end
		cell.Activated:Connect(function()
			if n > 0 then
				self.app:equipRelic(rel.id)
			else
				self:toast("NOT FOUND YET: " .. source(rel), Colors.grey)
			end
		end)
	end

	function UI:buildGear()
		local p = self:page("relics")
		-- what you wear, as big slots, with the total underneath
		local info = rowFrame(p, 128, 0)
		info:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		self.gearHead = fit(label({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 18), Text = "", TextSize = 10, TextColor3 = Colors.gold, Parent = info }), 14)
		self.gearStrip = make("Frame", { Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 52), BackgroundTransparency = 1, Parent = info })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = self.gearStrip })
		self.gearSum = fit(label({ Position = UDim2.fromOffset(10, 86), Size = UDim2.new(1, -20, 0, 36), Text = "", TextSize = 9, TextWrapped = true, Parent = info }), 13)
		Style.button({ Size = UDim2.new(1, -4, 0, 38), Text = "EQUIP BEST", TextSize = 11, Color = Colors.green, LayoutOrder = 1, Parent = p }, function()
			self.app:petAction("best")
		end)
		local function grid(order)
			local g = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = p })
			make("UIGridLayout", { CellSize = UDim2.fromOffset(94, 98), CellPadding = UDim2.fromOffset(6, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = g })
			make("UIPadding", { PaddingTop = UDim.new(0, 6), Parent = g })
			return g
		end
		self.gearTitle = title(p, "YOUR GEAR", Colors.gem, 2)
		self.gearGrid = grid(3)
		self.gearEmpty = title(p, "OPEN CRATES TO FIND GEAR!", Colors.textDim, 4)
		self.nugTitle = title(p, "NUGGET SKINS (WEAR 1)", Colors.gold, 5)
		self.nugGrid = grid(6)
		self.gearMissBtn = Style.button({ Size = UDim2.new(1, -4, 0, 34), Text = "", TextSize = 9, Color = Colors.blue, LayoutOrder = 7, Parent = p }, function()
			self.gearMissing = not self.gearMissing
			self.gearSig = nil
			self:refreshGear()
		end)
		self.missGrid = grid(8)
	end

	function UI:refreshGear()
		local st = self.app.state
		local owned = st.relics or {}
		-- rebuild only when something changed
		local parts = { table.concat(st.relicEquip or {}, ","), tostring(st.nuggetSkin), tostring(self.gearMissing), tostring(Stats.relicSlots(st, st.passes)) }
		for _, rel in Config.Relics do
			table.insert(parts, (owned[rel.id] or 0) .. ((st.shiny or {})[rel.id] and "s" or ""))
		end
		local sig = table.concat(parts, "|")
		if sig == self.gearSig then
			return
		end
		self.gearSig = sig

		local have, miss = {}, {}
		for _, rel in Config.Relics do
			table.insert((owned[rel.id] or 0) > 0 and have or miss, rel)
		end
		local function power(rel)
			return (isOn(st, rel) and 1e6 or 0) + rel.rarity * 100 + Stats.relicStars(owned[rel.id]) * 10 + ((st.shiny or {})[rel.id] and 5 or 0)
		end
		table.sort(have, function(a, b)
			local pa, pb = power(a), power(b)
			if pa ~= pb then
				return pa > pb
			end
			return a.id < b.id
		end)

		-- slots
		clear(self.gearStrip)
		local slots = Stats.relicSlots(st, st.passes)
		local used = 0
		local size = math.min(50, math.floor((296 - 5 * (slots - 1)) / slots))
		local function slot(order, rel)
			local b = make("TextButton", { Size = UDim2.fromOffset(size, size), Text = rel and "" or "+", TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = Colors.textDim, AutoButtonColor = false, BackgroundColor3 = Colors.slot, LayoutOrder = order, Parent = self.gearStrip })
			Style.corner(b, 8)
			Style.stroke(b, 2, rel and Config.Rarities[rel.rarity].color or Colors.panelLight)
			if rel then
				Style.image({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), Parent = b }, rel.img, Config.Rarities[rel.rarity].color)
				b.Activated:Connect(function()
					self.app:equipRelic(rel.id)
				end)
			end
		end
		for _, id in st.relicEquip or {} do
			local rel = Stats.relicById[id]
			if rel and rel.kind ~= "nugget" and used < slots then
				used += 1
				slot(used, rel)
			end
		end
		for i = used + 1, slots do
			slot(i, nil)
		end
		self.gearHead.Text = "WEARING " .. used .. " OF " .. slots
		local t = Stats.relicTotals(st, st.passes)
		local sum = {}
		for _, k in STAT_ORDER do
			if t[k] > 0 then
				table.insert(sum, "+" .. Format.num(math.floor(t[k] * 100)) .. "% " .. Config.RelicStatName[k])
			end
		end
		table.insert(sum, "+" .. math.floor(#have * Config.RelicCollectionBonus * 100 + 0.5) .. "% COINS FOR FINDING " .. #have)
		self.gearSum.Text = table.concat(sum, "   ")

		-- grids
		clear(self.gearGrid)
		clear(self.nugGrid)
		clear(self.missGrid)
		local gear, nugs = 0, 0
		for i, rel in have do
			if rel.kind == "nugget" then
				nugs += 1
				gearCell(self, self.nugGrid, rel, i, st)
			else
				gear += 1
				gearCell(self, self.gearGrid, rel, i, st)
			end
		end
		self.gearTitle.Text = "YOUR GEAR (TAP TO WEAR)"
		self.gearTitle.Visible, self.gearGrid.Visible, self.gearEmpty.Visible = gear > 0, gear > 0, gear == 0
		self.nugTitle.Visible, self.nugGrid.Visible = nugs > 0, nugs > 0
		self.gearMissBtn.Text = (self.gearMissing and "HIDE " or "SHOW ") .. #miss .. " STILL TO FIND"
		self.gearMissBtn.Visible = #miss > 0
		self.missGrid.Visible = self.gearMissing == true and #miss > 0
		if self.missGrid.Visible then
			for i, rel in miss do
				gearCell(self, self.missGrid, rel, rel.rarity * 100 + i, st)
			end
		end
	end
end
