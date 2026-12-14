-- UPDATE 1 (v0.17): FROSTFALL event page, FRIENDS page (invite, friend bonus, group reward,
-- favorite), the WHAT'S NEW popup and the one-time favorite prompt.
-- Installed onto the UI class (see the end of UI.luau).
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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

local function remote(name)
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name)
end

local function timeLeft(sec)
	sec = math.max(0, math.floor(sec))
	local d, h, m = sec // 86400, (sec % 86400) // 3600, (sec % 3600) // 60
	if d > 0 then
		return d .. "D " .. h .. "H"
	end
	return h .. "H " .. m .. "M"
end

return function(UI)
	---------------------------------------------------------------- FROSTFALL event
	function UI:buildEvent()
		local ff = Config.Frostfall
		local p = self:page("event")
		local top = rowFrame(p, 92, 1)
		top:FindFirstChildOfClass("UIStroke").Color = ff.color
		Style.image({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(60, 60), Parent = top }, "icon_flake", ff.color)
		fit(label({ Position = UDim2.fromOffset(76, 6), Size = UDim2.new(1, -84, 0, 22), Text = ff.name .. " WINTER EVENT", TextSize = 13, TextColor3 = ff.color, TextXAlignment = Enum.TextXAlignment.Left, Parent = top }), 16)
		self.eventTimer = fit(label({ Position = UDim2.fromOffset(76, 28), Size = UDim2.new(1, -84, 0, 16), Text = "", TextSize = 9, TextColor3 = Colors.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = top }), 11)
		self.eventFlakes = fit(label({ Position = UDim2.fromOffset(76, 46), Size = UDim2.new(1, -84, 0, 22), Text = "", TextSize = 13, TextColor3 = C(255, 255, 255), TextXAlignment = Enum.TextXAlignment.Left, Parent = top }), 16)
		fit(label({ Position = UDim2.fromOffset(8, 70), Size = UDim2.new(1, -16, 0, 18), Text = "CATCH FALLING SNOWFLAKES +" .. ff.perCatch .. "   SMASH BOSSES +" .. ff.bossFlakes, TextSize = 8, TextColor3 = Colors.textDim, Parent = top }), 10)

		self.eventOpenBtn, self.eventOpenRc = Style.button({ Size = UDim2.new(1, -4, 0, 40), Text = "OPEN FROST CRATE", TextSize = 11, Color = Colors.blue, LayoutOrder = 2, Parent = p }, function()
			local crate = Stats.crateById(ff.crate)
			if (self.app.state.flakes or 0) < crate.cost then
				self:toast("NEED " .. crate.cost .. " FLAKES - CATCH SNOWFLAKES!", Colors.orange)
				return
			end
			self.app:openCrate(ff.crate)
		end)

		fit(label({ Size = UDim2.new(1, -4, 0, 18), Text = "EVENT EXCLUSIVES", TextSize = 10, TextColor3 = ff.color, LayoutOrder = 3, Parent = p }), 12)
		local grid = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4, Parent = p })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(66, 84), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
		self.eventCells = {}
		local function cell(i, img, name, rarity, isPet, id)
			local rar = Config.Rarities[rarity]
			local c = Style.slot({ LayoutOrder = i, Parent = grid })
			c:FindFirstChildOfClass("UIStroke").Color = rar.color
			local im = Style.image({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(48, 48), Parent = c }, img, rar.color)
			fit(label({ Position = UDim2.fromOffset(2, 54), Size = UDim2.new(1, -4, 0, 14), Text = name, TextSize = 6, TextWrapped = true, Parent = c }), 8)
			fit(label({ Position = UDim2.fromOffset(2, 68), Size = UDim2.new(1, -4, 0, 12), Text = isPet and "PET " .. rar.name or rar.name, TextSize = 6, TextColor3 = rar.color, Parent = c }), 8)
			table.insert(self.eventCells, { img = im, id = id, pet = isPet })
		end
		local i = 0
		for _, rel in Config.Relics do
			if rel.event == ff.id then
				i += 1
				cell(i, rel.img, rel.name, rel.rarity, false, rel.id)
			end
		end
		local pet = Config.CratePet[ff.crate]
		if pet then
			cell(i + 1, Config.petImage(pet), pet.name, pet.rarity, true, pet.id)
		end
	end

	function UI:refreshEvent()
		local st = self.app.state
		local ff = Config.Frostfall
		local now = os.time()
		if now < ff.startTime then
			self.eventTimer.Text = "STARTS IN " .. timeLeft(ff.startTime - now)
		elseif now < ff.endTime then
			self.eventTimer.Text = "ENDS IN " .. timeLeft(ff.endTime - now)
		else
			self.eventTimer.Text = "EVENT OVER - SPEND YOUR FLAKES!"
		end
		self.eventFlakes.Text = Format.num(st.flakes or 0) .. " FLAKES"
		local crate = Stats.crateById(ff.crate)
		local cnt = math.max(1, math.min(self.app.crateCount or 1, math.floor((st.flakes or 0) / crate.cost)))
		self.eventOpenBtn.Text = "OPEN FROST CRATE" .. (cnt > 1 and (" x" .. cnt) or "") .. "  (" .. crate.cost * cnt .. " FLAKES)"
		self.eventOpenRc((st.flakes or 0) >= crate.cost and Colors.blue or Colors.grey)
		local owned = st.relics or {}
		local pets = {}
		for _, e in st.pets or {} do
			pets[e.id] = true
		end
		for _, c in self.eventCells do
			local have = c.pet and pets[c.id] or (owned[c.id] or 0) > 0
			c.img.ImageColor3 = have and C(255, 255, 255) or C(20, 20, 30)
		end
	end

	---------------------------------------------------------------- FRIENDS
	function UI:buildFriends()
		local p = self:page("friends")
		local player = Players.LocalPlayer

		local bonus = rowFrame(p, 58, 1)
		bonus:FindFirstChildOfClass("UIStroke").Color = Colors.green
		fit(label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20), Text = "PLAY WITH FRIENDS", TextSize = 12, TextColor3 = Colors.green, Parent = bonus }), 14)
		self.friendBonus = fit(label({ Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 28), Text = "", TextSize = 9, TextWrapped = true, Parent = bonus }), 11)

		Style.button({ Size = UDim2.new(1, -4, 0, 40), Text = "INVITE FRIENDS", TextSize = 12, Color = Colors.green, LayoutOrder = 2, Parent = p }, function()
			local ok, can = pcall(function()
				return SocialService:CanSendGameInviteAsync(player)
			end)
			if ok and can then
				pcall(function()
					SocialService:PromptGameInvite(player)
				end)
			else
				self:toast("INVITES ARE NOT AVAILABLE ON THIS ACCOUNT", Colors.grey)
			end
		end)

		-- JOIN THE GROUP (only once the group exists)
		self.groupRow = rowFrame(p, 70, 3)
		self.groupRow.Visible = Config.GroupId ~= 0
		self.groupRow:FindFirstChildOfClass("UIStroke").Color = Colors.gold
		fit(label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 18), Text = "JOIN THE PICKAXE DROP GROUP", TextSize = 10, TextColor3 = Colors.gold, Parent = self.groupRow }), 12)
		fit(label({ Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 14), Text = "GET GEMS + " .. Config.GroupReward.keys .. " GEM CRATES (ONCE)", TextSize = 8, TextColor3 = Colors.textDim, Parent = self.groupRow }), 10)
		self.groupBtn, self.groupRc = Style.button({ Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 28), Text = "CLAIM", TextSize = 10, Color = Colors.gold, Parent = self.groupRow }, function()
			local ok, res = remote("ClaimGroup"):InvokeServer("claim")
			if ok then
				self.app:sound("levelup", 0)
				self.app.board:celebrate(Colors.gold, 30)
				self:showBanner(res, Colors.gold)
				self.app.state.groupClaimed = true
				self:refreshFriends()
			else
				self:toast(res or "TRY AGAIN", Colors.orange)
			end
		end)

		Style.button({ Size = UDim2.new(1, -4, 0, 36), Text = "FAVORITE THE GAME", TextSize = 11, Color = Colors.gold, LayoutOrder = 4, Parent = p }, function()
			self:promptFavorite()
		end)
		fit(label({ Size = UDim2.new(1, -4, 0, 30), Text = "LIKING + FAVORITING HELPS MORE PLAYERS FIND THE GAME. THANK YOU!", TextSize = 8, TextWrapped = true, TextColor3 = Colors.textDim, LayoutOrder = 5, Parent = p }), 10)
	end

	function UI:refreshFriends()
		local st = self.app.state
		local fb = Config.FriendBonus
		local n = math.min(fb.max, st.friends or 0)
		self.friendBonus.Text = "+" .. math.floor(fb.per * 100) .. "% COINS PER FRIEND IN YOUR SERVER (UP TO +" .. math.floor(fb.per * fb.max * 100) .. "%)\nRIGHT NOW: +" .. math.floor(n * fb.per * 100) .. "% (" .. (st.friends or 0) .. " FRIEND" .. ((st.friends or 0) == 1 and "" or "S") .. ")"
		self.groupRow.Visible = Config.GroupId ~= 0
		if st.groupClaimed then
			self.groupBtn.Text = "CLAIMED - THANKS!"
			self.groupRc(Colors.grey)
		else
			self.groupBtn.Text = "CLAIM"
			self.groupRc(Colors.gold)
		end
	end

	function UI:promptFavorite()
		local ok = pcall(function()
			AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
		if not ok then
			self:toast("TAP THE STAR ON THE GAME PAGE TO FAVORITE!", Colors.gold)
		end
	end

	-- once, after the very first boss: a friendly ask, no reward attached
	function UI:favoritePrompt()
		self:showPopup("ENJOYING IT?", "If you like Pickaxe Drop, add it to your FAVORITES so you can find it again, and give it a thumbs up on the game page. It really helps!", "FAVORITE", function()
			self:promptFavorite()
		end)
	end

	---------------------------------------------------------------- WHAT'S NEW
	function UI:whatsNew()
		local st = self.app.state
		if st.seenUpdate == Config.Version then
			return
		end
		-- brand-new players don't need a changelog, just mark it seen
		local veteran = (st.rebirths or 0) > 0 or (st.bestZone or 1) > 2 or (st.ascensions or 0) > 0
		task.spawn(function()
			pcall(function()
				remote("ClaimGroup"):InvokeServer("seen")
			end)
		end)
		st.seenUpdate = Config.Version
		if veteran then
			self:showPopup(Config.UpdateName, Config.UpdateNotes, "LET'S GO!", function()
				self:show("event")
			end)
		end
	end

	-- a gentle pulse on the snowflake counter is enough; keep TweenService referenced for later effects
	UI._tween = TweenService
end
