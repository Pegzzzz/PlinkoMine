-- Plinko Miner client entry: wires UI, board and server together.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Style = require(script.Parent.Style)
local UI = require(script.Parent.UI)
local Board = require(script.Parent.Board)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Colors = Style.Colors
local C3 = Color3.fromRGB
local MarketplaceService = game:GetService("MarketplaceService")
local fail -- set below

-- Hide the backpack and reset button; chat + player list stay on.
task.spawn(function()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			break
		end
		task.wait(1)
	end
end)

-- Chat tags: [VIP] [level] [R rebirths]
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local src = message.TextSource
	if src then
		local p = Players:GetPlayerByUserId(src.UserId)
		if p then
			local prefix = ""
			if p:GetAttribute("VIP") then
				prefix ..= "<font color='#FFD63C'>[VIP]</font> "
			end
			local lvl = p:GetAttribute("Level") or 0
			if lvl > 0 then
				prefix ..= "<font color='#78E63C'>[" .. lvl .. "]</font> "
			end
			local reb = p:GetAttribute("Rebirths") or 0
			if reb > 0 then
				prefix ..= "<font color='#FF5AD2'>[R" .. reb .. "]</font> "
			end
			props.PrefixText = prefix .. message.PrefixText
		end
	end
	return props
end

---------------------------------------------------------------- sounds
-- Config.Sounds: free library sounds. ids = takes to pick from (so repeated hits never sound the same),
-- vol = volume, len = fade out after this many seconds, old = our own sound if the library one won't load.
local sounds = {}
local soundNames = {}
local loadList = {}
for name, def in Config.Sounds do
	local takes = {}
	for _, id in def.ids do
		-- two players per take, so a quick repeat doesn't cut the first one off
		for _ = 1, (#def.ids > 1) and 2 or 1 do
			local s = Instance.new("Sound")
			s.Name = name
			s.SoundId = "rbxassetid://" .. id
			s.Volume = def.vol
			s.Parent = SoundService
			soundNames[s] = name
			table.insert(takes, s)
			table.insert(loadList, s)
		end
	end
	sounds[name] = { def = def, takes = takes, i = 0 }
end
-- load them ahead of time; anything that fails goes back to our own version
task.spawn(function()
	for _, s in loadList do
		pcall(function()
			ContentProvider:PreloadAsync({ s }, function(_, status)
				local old = sounds[soundNames[s]].def.old
				if status == Enum.AssetFetchStatus.Failure and old then
					s.SoundId = "rbxassetid://" .. old
				end
			end)
		end)
	end
end)
local lastSound = {}
local soundGap = { hit = 0.11, nugget = 0.12, boom = 0.2, shatter = 0.15, jackpot = 0.4, levelup = 0.4 }

-- background music: one track per zone, crossfaded
local MUSIC_BASE = 0.42
local music = Instance.new("Sound")
music.Name = "ZoneMusic"
music.Looped = true
music.Volume = 0
music.Parent = SoundService
local musicZone = nil

---------------------------------------------------------------- app
local init
repeat
	pcall(function()
		init = Remotes.GetInit:InvokeServer()
	end)
	if not init then
		task.wait(2)
	end
until init

local App = {
	state = init.state,
	stats = Stats.derive(init.state, init.state.passes),
	auto = false,
	autoBuy = false,
	buyMode = "one",
	autoDig = true,
	autoCarts = false,
	autoSkills = false,
	expiry = {},
	cooldownEnd = {},
	skillTotal = {},
	hitQueue = {},
	collectQueue = {},
	landQueue = {},
	golemHits = 0,
	drillHits = 0,
	autoOpen = nil, -- crate id while auto-opening (pass)
}
App.settings = table.clone(Config.DefaultSettings)
for k, v in (init.state.settings or {}) do
	if type(v) == type(Config.DefaultSettings[k]) then
		App.settings[k] = v
	end
end

local SOUND_GROUP = { hit = "pegSounds", boom = "pegSounds", shatter = "pegSounds", drop = "dropSounds", nugget = "coinSounds" }

-- these switches are remembered between visits
App.auto = App.settings.autoDrop and App.stats.autoDrop
App.autoBuy = App.settings.autoBuy
App.autoDig = App.settings.autoDig
App.autoCarts = App.settings.autoCarts
App.autoSkills = App.settings.autoSkills
App.muted = App.settings.muted

-- ask the server something. A lost connection answers "no" instead of breaking the button for good.
function App:call(name, ...)
	local r = table.pack(pcall(function(...)
		return Remotes[name]:InvokeServer(...)
	end, ...))
	if not r[1] then
		return false, "TRY AGAIN IN A MOMENT"
	end
	return table.unpack(r, 2, r.n)
end

local DUCKS = { jackpot = 1.8, zone = 2.2, levelup = 1.2, crit = 0.7, party = 2.4, rainbow = 1.8, fever = 1.6, chest = 1.2, fuse = 1.4 }
local duckUntil, duck = 0, 1
function App:sound(name, pitchVar, speed)
	local s = sounds[name]
	if not s or self.muted then
		return
	end
	local set = self.settings
	local group = SOUND_GROUP[name]
	if group and set[group] == false then
		return
	end
	if set.sfx <= 0 then
		return
	end
	local now = os.clock()
	if now - (lastSound[name] or 0) < (soundGap[name] or 0.06) then
		return
	end
	lastSound[name] = now
	if DUCKS[name] then
		duckUntil = math.max(duckUntil, now + DUCKS[name]) -- the music makes room for the big moments
	end
	-- next take (a random step keeps the order from repeating)
	local n = #s.takes
	s.i = (s.i + (n > 2 and math.random(1, n - 1) or 1) - 1) % n + 1
	local snd = s.takes[s.i]
	local vol = s.def.vol * set.sfx / 0.7
	s.token = (s.token or 0) + 1
	local token = s.token
	snd.Volume = vol
	snd.PlaybackSpeed = speed or (1 + (math.random() - 0.5) * 2 * (pitchVar or 0))
	snd.TimePosition = 0
	snd:Play()
	if s.def.len then
		task.delay(s.def.len, function()
			for i = 5, 0, -1 do
				if s.token ~= token then
					return -- playing again already
				end
				snd.Volume = vol * i / 6
				task.wait(0.06)
			end
			snd:Stop()
		end)
	end
end

function App:onZoneLook(zone)
	local id = (Config.Music or {})[zone]
	if not id or zone == musicZone then
		return
	end
	musicZone = zone
	task.spawn(function()
		if music.IsPlaying then
			TweenService:Create(music, TweenInfo.new(0.8), { Volume = 0 }):Play()
			task.wait(0.8)
		end
		if musicZone ~= zone then
			return
		end
		music.SoundId = "rbxassetid://" .. id
		music.TimePosition = 0
		music:Play()
		TweenService:Create(music, TweenInfo.new(1.5), { Volume = self:musicVolume() }):Play()
		-- library track didn't load? play our own one instead
		task.wait(12)
		local old = (Config.MusicOld or {})[zone]
		if musicZone == zone and old and not music.IsLoaded then
			music.SoundId = "rbxassetid://" .. old
			music:Play()
		end
	end)
end

function App:musicVolume()
	return self.muted and 0 or MUSIC_BASE * (self.settings.music or 0.6)
end

-- settings: applied right away, saved to the server a moment later
function App:setSetting(k, v)
	self.settings[k] = v
	music.Volume = self:musicVolume()
	self.settingsDirty = os.clock()
	task.delay(1.2, function()
		if self.settingsDirty and os.clock() - self.settingsDirty >= 1.1 then
			self.settingsDirty = nil
			Remotes.SaveSettings:FireServer(self.settings)
		end
	end)
end

-- an on/off switch that is remembered (autoDrop is called "auto" in the app)
function App:setToggle(key, on)
	self[key == "autoDrop" and "auto" or key] = on
	self:setSetting(key, on)
end

-- image of the first equipped relic, when the player wants pickaxes to look like it
function App:relicLookImage()
	if not self.settings.relicLook then
		return nil
	end
	-- v0.11: each falling pickaxe looks like one of your equipped relics (random)
	local owned = {}
	for _, id in self.state.relicEquip or {} do
		local r = Stats.relicById[id]
		if r and r.kind ~= "nugget" and ((self.state.relics or {})[id] or 0) > 0 then
			table.insert(owned, r)
		end
	end
	if #owned == 0 then
		return nil
	end
	local r = owned[math.random(1, #owned)]
	return r.img, r
end

function App:openCrate(id, quiet)
	local crate = Stats.crateById(id)
	if not crate then
		return
	end
	if crate.currency == "robux" then
		local pr
		for _, p in Config.Products do
			if p.key == crate.product then
				pr = p
			end
		end
		if pr and pr.id ~= 0 then
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, pr.id)
		else
			fail("COMING SOON TO THE STORE")
		end
		return
	end
	local ok, res = self:call("OpenCrate", id, self.crateCount or 1)
	if not ok and not quiet then
		fail(res)
	end
	return ok
end

function App:buyProduct(key)
	local blocked = Stats.productBlocked(key, self.state)
	if blocked then
		fail(blocked)
		return
	end
	for _, p in Config.Products do
		if p.key == key then
			if p.id ~= 0 then
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, p.id)
			else
				fail("COMING SOON TO THE STORE")
			end
			return
		end
	end
end

function App:claimPass(tier, premium)
	local ok, res = self:call("ClaimPass", tier, premium)
	if ok then
		self:sound("levelup", 0)
		self.board:celebrate(Colors.gold, 30)
		self.ui:showBanner(res or "CLAIMED!", Colors.gold)
	else
		fail(res)
	end
end

function App:spinWheel(count)
	local ok, res = self:call("Spin", count)
	if not ok then
		fail(res)
		return false
	end
	return true, res
end

function App:claimGift(i)
	local ok, res = self:call("ClaimGift", i)
	if ok then
		self:sound("levelup", 0)
		self.board:celebrate(Colors.gold, 30)
		self.ui:showBanner(res or "GIFT!", Colors.gold)
	else
		fail(res)
	end
end

function App:equipRelic(id)
	local ok, res = self:call("EquipRelic", id)
	if ok then
		self:sound("buy", 0.05)
		self:handPicked()
	else
		fail(res)
	end
end

-- v0.15 pets
function App:hatchEgg(id, count)
	if self.hatching then
		return
	end
	self.hatching = true
	local ok, res = self:call("HatchEgg", id, count or 1)
	if ok then
		self.ui:showHatch(id, res, function()
			self.hatching = false
		end)
	else
		self.hatching = false
		fail(res)
	end
end

-- equipping by hand turns AUTO BEST off (the server does the same)
function App:handPicked()
	if self.state.autoBest ~= false then
		self.state.autoBest = false
		self.ui:toast("AUTO BEST OFF (YOU PICKED BY HAND)", Colors.orange)
	end
end

function App:petAction(action, arg)
	local ok, res = self:call("PetAction", action, arg)
	if ok then
		if action == "fuse" then
			self.ui:showFuse(res)
		elseif action == "delete" or action == "trash" then
			self:sound("shatter", 0.1)
		elseif action == "equip" then
			self:sound("click", 0.1)
			self:handPicked()
		elseif action == "autobest" then
			self.state.autoBest = res == true
			self.ui:toast(res and "AUTO BEST ON: ALWAYS WEARING YOUR BEST" or "AUTO BEST OFF", res and Colors.green or Colors.orange)
			self.ui:refresh()
		else
			self:sound("click", 0.1)
		end
	else
		fail(res)
	end
	return ok
end

function App:claimQuest(i)
	local ok, res = self:call("ClaimQuest", i)
	if ok then
		self:sound("levelup", 0)
		self.board:celebrate(Colors.gold, 30)
		self.ui:showBanner(res or "QUEST DONE!", Colors.gold)
	else
		fail(res)
	end
end

function App:setMuted(m)
	self.muted = m
	self:setSetting("muted", m)
	self.ui:toast(m and "SOUND OFF (M)" or "SOUND ON (M)", Style.Colors.text)
end

function App:remaining(id)
	return math.max(0, (self.expiry[id] or 0) - os.clock())
end

function App:active(id)
	return self:remaining(id) > 0
end

function App:skillRemaining(id)
	return math.max(0, (self.cooldownEnd[id] or 0) - os.clock())
end

function App:applyState(st)
	local now = os.clock()
	local old = self.state
	self.state = st
	self.stateClock = now
	self.stats = Stats.derive(st, st.passes)
	for _, id in Config.PowerupOrder do
		local rem = st.powerups[id]
		self.expiry[id] = rem and (now + rem) or 0
	end
	self.expiry.rush = now + (st.rush or 0)
	self.expiry.mega = now + (st.mega or 0)
	self.expiry.party = now + (st.party or 0)
	for _, s in Config.Skills do
		local rem = st.cooldowns[s.id]
		self.cooldownEnd[s.id] = rem and (now + rem) or 0
	end
	if not self.stats.autoDrop then
		self.auto = false
	elseif self.auto ~= self.settings.autoDrop then
		self.auto = self.settings.autoDrop
	end
	if self.stats.autoDrop and old and not Stats.derive(old, old.passes).autoDrop then
		-- just unlocked: switch it on so the player notices
		self:setToggle("autoDrop", true)
		self.ui:showBanner("AUTO DROP UNLOCKED!", Colors.xp)
	end
	-- off while locked, back to the player's own choice once unlocked
	self.autoBuy = self.stats.autoBuy and self.settings.autoBuy or false
	self.autoSkills = self.stats.autoSkills and self.settings.autoSkills or false
	if not self.stats.autoOpen then
		self.autoOpen = nil
		self.autoHatch = nil
	end
	if self.lastCoins and st.coins > self.lastCoins then
		self.ui:pulseCoins()
	end
	self.lastCoins = st.coins
	if old and st.pick > (old.pick or 0) then
		self.ui:showBanner(Stats.pickaxeTitle(st.pick) .. "!", Colors.gold)
		self.board:celebrate(Colors.gold)
	end
	self.board:setFeverProgress(st.fever or 0, st.feverLeft or 0)
	self.expiry.fever = now + (st.feverLeft or 0)
	self.expiry.golden = now + (st.goldenLeft or 0)
	self.board:setZone(st.zone, st.world)
	self.board:setGolem(st.digging, st.golemHp or 0, st.golemMax or 1)
	self.board:refreshOres(old ~= nil)
	self.board:refreshCarts()
	self.board:setPets(Stats.petEquipped(st))
	self.ui:refresh()
end

function App:queueHit(i, id)
	table.insert(self.hitQueue, { i, id })
end

function App:queueCollect(id, cart)
	table.insert(self.collectQueue, { id, cart })
end

function App:queueLand(cart, ids)
	table.insert(self.landQueue, { cart, table.clone(ids) })
end

function App:queueGolemHit(drill)
	if drill then
		self.drillHits += 1
	else
		self.golemHits += 1
	end
end

function App:chestHit(n)
	Remotes.ChestHit:FireServer(n)
end

function App:onGolemSmashed(zone, gems, firstKeys, final)
	self:sound("zone", 0)
	if final then
		task.delay(1.2, function()
			self.ui:firstClear(zone, gems, firstKeys, true)
		end)
		return
	end
	if firstKeys then
		task.delay(1.2, function()
			self.ui:firstClear(zone - 1, gems, firstKeys)
		end)
		-- UPDATE 1: after the very first boss, ask (once) to favorite the game. No reward attached.
		if zone == 2 and (self.state.ascensions or 0) == 0 and (self.state.rebirths or 0) == 0 then
			task.delay(7, function()
				self.ui:favoritePrompt()
			end)
		end
	end
	local z = Config.Zones[zone]
	self.ui:showBanner("ENTERING " .. (z and z.name or ("ZONE " .. zone)) .. "!", z and z.amb or Colors.gold)
	for _, s in Config.Skills do
		if s.unlock == zone and (self.state.bestZone or 1) < zone then
			task.delay(2.4, function()
				self.ui:showBanner("NEW SKILL: " .. s.name, s.color)
			end)
		end
	end
	if zone == Config.Ascend.minZone and (self.state.ascensions or 0) == 0 then
		task.delay(4.8, function()
			self.ui:showBanner("ASCENSION UNLOCKED!", Colors.gold)
		end)
	end
	if (zone == 7 or zone == 14) and (self.state.bestZone or 1) < zone then
		task.delay(3.6, function()
			self.ui:showBanner("NEW PET SLOT!", Color3.fromRGB(120, 230, 140))
		end)
	end
	if zone == Config.Rebirth.minZone and (self.state.rebirths or 0) == 0 then
		task.delay(4.8, function()
			self.ui:showBanner("REBIRTH UNLOCKED!", Colors.gem)
		end)
	end
end

function App:onFever(dur)
	self.expiry.fever = os.clock() + dur
	self:sound("fever", 0)
	self.ui:showBanner("FEVER!!! COINS x" .. Config.Fever.mult, Color3.fromHSV(math.random(), 0.7, 1))
end

function App:equipSkill(id)
	local ok, res = self:call("EquipSkill", id)
	if ok then
		self:sound("buy", 0.05)
	else
		fail(res)
	end
end

function App:buyConstellation(id)
	local ok, res = self:call("BuyConstellation", id)
	if ok then
		self:sound("buy", 0.05)
		self.board:celebrate(Colors.gold, 30)
	else
		fail(res)
	end
end

function App:ascend()
	if self.state.zone < Config.Ascend.minZone then
		fail("REACH ZONE " .. Config.Ascend.minZone .. " TO ASCEND")
		return
	end
	local dust = Config.stardustFor(self.state.ascCoins)
	self.ui:showPopup("ASCEND?", "+" .. dust .. " STARDUST\n\nRESETS COINS, UPGRADES, ZONE, REBIRTHS, GEMS AND PERKS\nKEEPS PETS, GEAR AND SKILLS", "ASCEND!", function()
		local ok, res = self:call("Ascend")
		if ok then
			self.ui:showBanner("ASCENDED! +" .. tostring(res) .. " STARDUST", Colors.gold)
			self.board:celebrate(Colors.gold, 150)
			self.board:flash()
		else
			fail(res)
		end
	end, true)
end

function App:onPowerup(id)
	local def = Config.Powerups[id]
	if def then
		self.expiry[id] = math.max(os.clock(), self.expiry[id] or 0) + def.duration
		self.ui:showBanner(def.name .. "!", def.color)
	end
end

function fail(res)
	App.ui:toast(tostring(res or "CAN'T DO THAT"))
	App.ui:pulseCoins()
end

function App:buyUpgrade(id)
	local ok, res = self:call("BuyUpgrade", id, self.buyMode == "max" and "max" or "one")
	if ok then
		self:sound("buy", 0.05)
		if res and res > 1 then
			self.ui:toast(Stats.upgradeById[id].name .. " +" .. res, C3(40, 90, 40))
		end
	else
		fail(res)
	end
end

function App:buyPick()
	local ok, res = self:call("BuyPick")
	if ok then
		self:sound("buy", 0)
	else
		fail(res)
	end
end

function App:buyCart(k)
	local ok, res = self:call("BuyCart", k, self.buyMode == "max" and "max" or "one")
	if ok then
		self:sound("buy", 0.05)
	else
		fail(res)
	end
end

-- tapping a cart on the board upgrades it
function App:onCartTap(k)
	self:buyCart(k)
end

function App:dig()
	local ok, res = self:call("Dig")
	if ok then
		self:sound("golem", 0)
		local z = Config.Zones[self.state.zone or 1]
		self.ui:showBanner(((z and z.golem) or "A GOLEM") .. " BLOCKS THE WAY!", Color3.fromRGB(255, 90, 160))
	else
		fail(res)
	end
end

function App:upgradeSkill(id)
	local ok, res = self:call("UpgradeSkill", id)
	if ok then
		self:sound("buy", 0.05)
	else
		fail(res)
	end
end

function App:chooseSkin(id)
	local ok, res = self:call("Skin", id)
	if ok then
		self:sound("buy", 0.05)
	else
		fail(res)
	end
end

function App:claimGoal(stat)
	local ok, res = self:call("ClaimGoal", stat)
	if ok then
		local boost = Stats.goalByStat[stat].boost
		self:sound("levelup", 0)
		self.ui:showBanner("+" .. math.floor(res.steps * Config.GoalBoost[boost] * 100 + 0.5) .. "% " .. Config.RelicStatName[boost] .. " FOREVER!", Colors.gold)
		self.ui:toast("+" .. Format.num(res.gems) .. " GEMS", Colors.gem)
		self.board:celebrate(Colors.gold)
	else
		fail(res)
	end
end

function App:claimDaily()
	local ok, res = self:call("ClaimDaily")
	if ok then
		self:sound("levelup", 0)
		self.board:celebrate(Colors.gem)
		self.ui:showBanner("DAY " .. res.streak .. "! +" .. res.gems .. " GEMS", Colors.gem)
	else
		fail(res)
	end
end

function App:buyAllCarts(quiet)
	local ok, res = self:call("BuyAllCarts")
	if ok then
		self:sound("buy", 0.05)
		if not quiet then
			self.ui:toast("CARTS +" .. res .. " LEVELS", C3(40, 90, 40))
		end
	elseif not quiet then
		fail(res)
	end
end

function App:toggleAutoSkills()
	if not self.stats.autoSkills then
		fail("AUTO SKILLS: LOCKED")
		self.ui:show("auto")
		return
	end
	self:setToggle("autoSkills", not self.autoSkills)
	self.ui:refresh()
end

-- lucky star clicked: the server picks a random event
function App:clickStar(n)
	local res = self:call("ClickStar", n)
	if not res then
		return
	end
	local def
	for _, e in Config.Events do
		if e.id == res.id then
			def = e
		end
	end
	self:sound("rainbow", 0)
	self.ui:showBanner(def and def.name or "LUCKY!", Color3.fromHSV(math.random(), 0.6, 1))
	local b = self.board
	b:celebrate(nil, 50)
	if res.id == "golden" then
		self.expiry.golden = os.clock() + (res.duration or 30)
	elseif res.id == "frenzy" then
		self.expiry.frenzy = os.clock() + (res.duration or 20)
	elseif res.id == "meteors" then
		b:meteorShower(6 + math.floor((self.state.zone or 1) / 3))
	elseif res.id == "giant" then
		b:spawnGiant()
	elseif res.id == "goblin" then
		b:showGoblin(res.n, res.duration)
	elseif res.id == "pinata" then
		b:showPinata(res.n, res.duration)
	elseif res.id == "cash" then
		b:cashRain(res.coins)
	elseif res.id == "crate" then
		self.ui:toast("+1 GEM CRATE", C3(120, 40, 140))
	end
end

function App:eventClick(n)
	local res = self:call("EventClick", n)
	if not res then
		return nil
	end
	if res.flakes then
		self.state.flakes = (self.state.flakes or 0) + res.flakes
		if res.done then
			self:sound("jackpot", 0)
			self.ui:showBanner("SNOW CAUGHT! +" .. (3 * res.flakes) .. " FLAKES", Config.Frostfall.color)
		end
		return res
	end
	if res.done then
		self:sound("jackpot", 0)
		local world = self.state.world
		local WORLD_CATCH = { backrooms = "THE ENTITY FLED! +", pixel = "SUPER STAR! +", orbit = "UFO ZAPPED! +" }
		if res.gems then
			self.ui:showBanner((world and WORLD_CATCH[world] or "GOBLIN CAUGHT! +") .. Format.num(res.gems) .. " GEMS", Colors.gem)
		elseif res.coins and not world then
			self.ui:showBanner("PINATA POPPED! +" .. Format.num(res.coins), Colors.gold)
		end
	end
	return res
end

function App:toggleAutoBuy()
	if not self.stats.autoBuy then
		fail("AUTO BUY: LOCKED")
		self.ui:show("auto")
		return
	end
	self:setToggle("autoBuy", not self.autoBuy)
	self.ui:refresh()
end

-- buys everything affordable in one server call (cheapest first); minecarts only if their own switch is on
function App:autoBuyStep()
	local ok, n = self:call("AutoBuy", self.autoCarts == true)
	if ok and n and n > 0 then
		self:sound("buy", 0.05)
	else
		-- nothing affordable: back off so we don't spam the server (coins arrive fast, 1.5s is fine)
		self.nextAutoBuy = math.max(self.nextAutoBuy or 0, os.clock() + 1.5)
	end
end

function App:buyPerk(id)
	local ok, res = self:call("BuyPerk", id)
	if ok then
		self:sound("buy", 0.05)
	else
		fail(res)
	end
end

function App:rebirth()
	local need = math.max(Config.Rebirth.minZone, Stats.rebirthStartZone(self.state.ascensions) + 1)
	if self.state.zone < need then
		fail("REACH ZONE " .. need)
		return
	end
	local gems = Config.rebirthGems(self.state.zone, self.state.runCoins)
	self.ui:showPopup("REBIRTH?", "+" .. Format.num(gems) .. " GEMS\n\nRESETS COINS, UPGRADES, CARTS, PICKAXE AND ZONE\nKEEPS GEMS, PERKS, PETS AND GEAR", "REBIRTH!", function()
		local ok, res = self:call("Rebirth")
		if ok then
			self.ui:showBanner("REBIRTH! +" .. tostring(res) .. " GEMS", Colors.gem)
			self.board:celebrate(Colors.gem)
		else
			fail(res)
		end
	end, true)
end

function App:useSkill(id)
	local def = Stats.skillById[id]
	if not def then
		return
	end
	if (self.state.bestZone or 1) < def.unlock then
		fail("REACH ZONE " .. def.unlock)
		return
	end
	if not Stats.isEquipped(self.state, id) then
		fail("EQUIP " .. def.name .. " FIRST (SKILLS)")
		return
	end
	if self:skillRemaining(id) > 0 then
		return
	end
	self.cooldownEnd[id] = os.clock() + 999
	local ok, res = self:call("UseSkill", id)
	if ok then
		self.cooldownEnd[id] = os.clock() + res
		self.skillTotal[id] = res
		local lvl = (self.state.skillLevels or {})[id]
		if id == "goldrush" then
			self.expiry.rush = os.clock() + Stats.skillPower("goldrush", lvl) * self.stats.durationMult
		elseif id == "magnet" or id == "warp" then
			self.expiry[id] = os.clock() + Stats.skillPower(id, lvl)
		end
		self.board:useSkill(id)
		self:sound("skill", 0)
		self.ui:showBanner(def.name .. "!", def.color)
	else
		self.cooldownEnd[id] = 0
		fail(res)
	end
end

function App:manualDrop()
	if not self.board:tryDrop(self.board.aimX) then
		self.board.shake = math.max(self.board.shake, 1)
	end
end

-- every automatic switch at once (the AUTO menu). Locked ones stay as they are.
function App:setAllAuto(on)
	if self.stats.autoDrop then
		self:setToggle("autoDrop", on)
	end
	if self.stats.autoBuy then
		self:setToggle("autoBuy", on)
	end
	if self.stats.autoSkills then
		self:setToggle("autoSkills", on)
	end
	self:setToggle("autoCarts", on)
	self:setToggle("autoDig", on)
	if not on then
		self.autoHatch, self.autoOpen = nil, nil
	end
	self.ui:refresh()
end

function App:toggleAuto()
	if not self.stats.autoDrop then
		fail("AUTO DROP UNLOCKS IN ZONE 2")
		return
	end
	self:setToggle("autoDrop", not self.auto)
	self.ui:refresh()
end

---------------------------------------------------------------- build
App.ui = UI.new(App)
Style.onClick = function()
	App:sound("click", 0.08)
end
App.board = Board.new(App.ui.boardFrame, App)
App:applyState(init.state)
task.delay(4, function()
	App.ui:whatsNew()
end)
-- show Roblox's live prices in the store (the price the player is actually charged)
task.spawn(function()
	local changed = false
	local function fetch(list, infoType)
		for _, item in list do
			if item.id and item.id ~= 0 then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.id, infoType)
				end)
				if ok and type(info) == "table" and type(info.PriceInRobux) == "number" and info.PriceInRobux ~= item.price then
					item.price = info.PriceInRobux
					changed = true
				end
			end
		end
	end
	fetch(Config.GamePasses, Enum.InfoType.GamePass)
	fetch(Config.Products, Enum.InfoType.Product)
	if changed then
		App.ui:refresh()
	end
end)

Remotes.State.OnClientEvent:Connect(function(st)
	App:applyState(st)
end)

Remotes.Rewards.OnClientEvent:Connect(function(list)
	App.board:showRewards(list)
end)

Remotes.Chest.OnClientEvent:Connect(function(n, peg, life)
	App.board:showChest(n, peg, life)
end)
Remotes.Star.OnClientEvent:Connect(function(n, life)
	App.board:showStar(n, life)
end)

Remotes.WorldEvent.OnClientEvent:Connect(function(kind, n, life, worldId)
	local ev = Config.WorldById[worldId or App.state.world or ""]
	ev = ev and ev.event
	if kind == "entity" then
		App.board:showEntity(n, life, ev)
	elseif kind == "rain" then
		App.board:showRain(n, life, ev)
	elseif kind == "snow" then
		App.board:showRain(n, life, { sprites = { "snowflake", "snowflake", "snowflake" }, text = "FROSTFALL! CATCH THE SNOWFLAKES!", flakes = true })
	end
end)

Remotes.Crate.OnClientEvent:Connect(function(crateId, results)
	App.ui:showCrateReveal(crateId, results)
end)

-- v0.16 a pet from a crate drop or a pass reward: reveal it once the crate popup is gone
Remotes:WaitForChild("PetGift").OnClientEvent:Connect(function(source, results)
	task.spawn(function()
		task.wait(0.3)
		while App.ui.crateBusy or App.hatching do
			task.wait(0.2)
		end
		local egg = source
		if not Config.EggById[source] then
			local crate = Stats.crateById(source)
			egg = { img = crate and crate.icon or "icon_pass", color = Colors.gold }
			App.ui:showBanner("EXCLUSIVE PET!", Color3.fromRGB(255, 120, 255))
		end
		App.hatching = true
		App.ui:showHatch(egg, results, function()
			App.hatching = false
		end)
	end)
end)

Remotes.Notify.OnClientEvent:Connect(function(text)
	App.ui:showBanner(text, Colors.gold)
end)

-- SERVER PARTY: somebody treated the whole server to x2 coins
Remotes.Party.OnClientEvent:Connect(function(name, minutes)
	App:sound("party", 0)
	App.expiry.party = math.max(os.clock(), App.expiry.party or 0) + minutes * 60
	for i = 0, 3 do
		task.delay(i * 0.45, function()
			App.board:celebrate(Color3.fromHSV(i / 4, 0.7, 1), 40)
		end)
	end
	App.ui:showBanner(string.upper(name) .. " STARTED A PARTY! x2 COINS FOR ALL!", Color3.fromRGB(255, 120, 230))
end)

Remotes.LevelUp.OnClientEvent:Connect(function(level, gems)
	App:sound("levelup", 0)
	App.board:celebrate(Colors.xp)
	local extra = (gems and gems > 0) and ("  +" .. Format.num(gems) .. " GEMS") or ""
	App.ui:showBanner("LEVEL " .. level .. "!" .. extra, Colors.xp)
end)

Remotes.Welcome.OnClientEvent:Connect(function(coins, away, capped)
	local hours = math.floor(away / 3600)
	local mins = math.floor((away % 3600) / 60)
	local awayText = hours > 0 and (hours .. "H " .. mins .. "M") or (mins .. "M")
	App.ui:showPopup("WELCOME BACK!", "+" .. Format.num(coins) .. " COINS\n\n" .. awayText .. (capped and " (MAX)" or ""), "COLLECT", function()
		if App.state.dailyReady then
			App.ui:show("daily")
		end
	end)
end)

-- UPDATE 2: remind about an unopened holiday present (never auto-claim)
task.delay(8, function()
	if App.ui:calendarReady() > 0 then
		App.ui:showBanner("A HOLIDAY PRESENT IS WAITING! (FREE TAB)", Colors.gold)
	end
end)

-- daily reward: open the panel once on join if it's ready (never auto-claim)
task.delay(3, function()
	if App.state.dailyReady and not App.ui.popup.Visible then
		App.ui:show("daily")
	end
end)

task.spawn(function()
	while true do
		task.wait(0.4)
		if App.autoBuy and os.clock() >= (App.nextAutoBuy or 0) then
			App.nextAutoBuy = os.clock() + 0.5
			task.spawn(pcall, App.autoBuyStep, App)
		end
		local st = App.state
		-- auto dig: start digging the moment the next zone is affordable
		local nxt = Config.gate(st.zone or 1, st.finalKills)
		if App.autoDig and nxt and not st.digging and st.coins >= nxt.digCost and not App.digBusy then
			App.digBusy = true
			pcall(App.dig, App)
			App.digBusy = false
		end
		-- auto open crates (game pass)
		if App.autoOpen and App.stats.autoOpen and not App.ui.crateBusy and not App.hatching and os.clock() >= (App.nextAutoOpen or 0) then
			App.nextAutoOpen = os.clock() + 1
			task.spawn(function()
				if not App:openCrate(App.autoOpen, true) then
					App.autoOpen = nil
					App.ui:toast("AUTO OPEN STOPPED: CAN'T AFFORD", Colors.red)
				end
			end)
		end
		-- auto hatch (needs the AUTO OPEN pass)
		if App.autoHatch and App.stats.autoOpen and not App.hatching and os.clock() >= (App.nextAutoHatch or 0) then
			App.nextAutoHatch = os.clock() + 0.8
			local egg = Config.EggById[App.autoHatch]
			local cost, cur = Stats.eggCost(egg, st)
			if #(st.pets or {}) >= Config.PetBag then
				App.autoHatch = nil
				App.ui:toast("PET BAG FULL: AUTO HATCH STOPPED", Colors.red)
			elseif (st[cur] or 0) >= cost then
				task.spawn(App.hatchEgg, App, App.autoHatch, (st[cur] or 0) >= cost * 3 and 3 or 1)
			end
			-- not enough yet: keep waiting (the button says SAVING UP)
		end
		-- auto carts
		if App.autoCarts and not App.autoBuy and os.clock() >= (App.nextAutoCarts or 0) then
			App.nextAutoCarts = os.clock() + 1.5
			pcall(App.buyAllCarts, App, true)
		end
		-- auto skills
		if App.autoSkills and App.stats.autoSkills then
			for _, id in st.loadout or {} do
				if id ~= "" and App:skillRemaining(id) <= 0 and Stats.skillById[id] and (st.bestZone or 1) >= Stats.skillById[id].unlock then
					if id ~= "punch" or st.digging then
						task.spawn(App.useSkill, App, id)
						break
					end
				end
			end
		end
	end
end)

-- send hits to the server in small batches (hits first, then catches, then hauls)
task.spawn(function()
	while true do
		task.wait(0.1)
		for _, pair in { { "hitQueue", Remotes.Hit }, { "collectQueue", Remotes.Collect } } do
			local batch = App[pair[1]]
			if #batch > 0 then
				App[pair[1]] = {}
				while #batch > 120 do
					pair[2]:FireServer(table.move(batch, 1, 120, 1, {}))
					batch = table.move(batch, 121, #batch, 1, {})
				end
				pair[2]:FireServer(batch)
			end
		end
		if App.golemHits > 0 or App.drillHits > 0 then
			Remotes.Golem:FireServer(App.golemHits, App.drillHits)
			App.golemHits, App.drillHits = 0, 0
		end
		if #App.landQueue > 0 then
			local lands = App.landQueue
			App.landQueue = {}
			for _, l in lands do
				Remotes.Land:FireServer(l[1], l[2])
			end
		end
	end
end)

---------------------------------------------------------------- input
local skillKeys = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local idx = skillKeys[input.KeyCode]
	local slotSkill = idx and (App.state.loadout or {})[idx]
	if slotSkill and slotSkill ~= "" and idx <= App.stats.skillSlots then
		task.spawn(App.useSkill, App, slotSkill)
	elseif input.KeyCode == Enum.KeyCode.Space then
		App:manualDrop()
	elseif input.KeyCode == Enum.KeyCode.E then
		App:toggleAuto()
	elseif input.KeyCode == Enum.KeyCode.R then
		App:toggleAutoBuy()
	elseif input.KeyCode == Enum.KeyCode.M then
		App:setMuted(not App.muted)
	elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Q then
		if not App.ui.popupCancel() then
			App.ui:close()
		end
	end
end)

---------------------------------------------------------------- loop
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	-- music gets a little livelier in boss fights and fever
	local st = App.state
	local want = ((App.expiry.fever or 0) > os.clock() and 1.08) or (st and st.digging and 1.04) or 1
	music.PlaybackSpeed += (want - music.PlaybackSpeed) * math.min(1, dt * 2)
	local quiet = os.clock() < duckUntil and 0.4 or 1
	if math.abs(quiet - duck) > 0.01 then
		duck += (quiet - duck) * math.min(1, dt * (quiet < duck and 12 or 1.8))
		music.Volume = App:musicVolume() * duck
	end
	App.board:update(dt)
	App.ui:tick(clock)
	local low = App.settings and App.settings.lowFx
	App.ui.world:step(dt, (App.board.aimX - Config.Board.W / 2) / Config.Board.DropSpread, low)
	Style.step(dt, low)
end)
