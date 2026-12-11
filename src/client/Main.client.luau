-- Plinko Mine client entry: wires UI, board and server together.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Style = require(script.Parent.Style)
local UI = require(script.Parent.UI)
local Board = require(script.Parent.Board)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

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

-- Chat tags: [VIP] and rebirth count
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local src = message.TextSource
	if src then
		local p = Players:GetPlayerByUserId(src.UserId)
		if p then
			local prefix = ""
			if p:GetAttribute("VIP") then
				prefix ..= "<font color='#FFCE3C'>[VIP]</font> "
			end
			local lvl = p:GetAttribute("Level") or 0
			if lvl > 0 then
				prefix ..= "<font color='#AA96FF'>[" .. lvl .. "]</font> "
			end
			local reb = p:GetAttribute("Rebirths") or 0
			if reb > 0 then
				prefix ..= "<font color='#FF5CBA'>[R" .. reb .. "]</font> "
			end
			props.PrefixText = prefix .. message.PrefixText
		end
	end
	return props
end

---------------------------------------------------------------- sounds
local sounds = {}
for name, id in Config.Sounds do
	if id ~= "" then
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = 0.5
		s.Parent = SoundService
		sounds[name] = s
	end
end
local lastSound = {}

---------------------------------------------------------------- app
local init
repeat
	init = Remotes.GetInit:InvokeServer()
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
	expiry = {},
	cooldownEnd = {},
	skillTotal = {},
	breakQueue = {},
	collectQueue = {},
	landQueue = {},
}

function App:sound(name, pitchVar)
	local s = sounds[name]
	if not s then
		return
	end
	local now = os.clock()
	if now - (lastSound[name] or 0) < 0.06 then
		return
	end
	lastSound[name] = now
	s.PlaybackSpeed = 1 + (math.random() - 0.5) * 2 * (pitchVar or 0)
	SoundService:PlayLocalSound(s)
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
	self.state = st
	self.stats = Stats.derive(st, st.passes)
	for _, id in Config.PowerupOrder do
		local rem = st.powerups[id]
		self.expiry[id] = rem and (now + rem) or 0
	end
	self.expiry.rush = now + (st.rush or 0)
	self.expiry.mega = now + (st.mega or 0)
	for _, s in Config.Skills do
		local rem = st.cooldowns[s.id]
		self.cooldownEnd[s.id] = rem and (now + rem) or 0
	end
	if not self.stats.autoDrop then
		self.auto = false
	end
	if not self.stats.autoBuy then
		self.autoBuy = false
	end
	if self.lastCoins and st.coins > self.lastCoins and self.ui then
		self.ui:pulseCoins()
	end
	self.lastCoins = st.coins
	if self.board then
		self.board.chestMult = self.stats.chestMult
		local oldDepth = self.board.depth
		if self.board:setDepthState(st.depth, st.bossDone) and st.depth > oldDepth then
			self.board:flash()
			self:onDepth(st.depth)
		end
		self.board:refreshCarts()
	end
	if self.ui then
		self.ui:refresh()
	end
end

function App:queueBreak(i, k)
	table.insert(self.breakQueue, { i, k })
end

function App:queueCollect(key, cart)
	table.insert(self.collectQueue, { key, cart })
end

function App:queueLand(cart, keys)
	table.insert(self.landQueue, { cart, table.clone(keys) })
end

function App:onDepth(depth)
	self:sound("depth", 0)
	if depth % 10 == 0 then
		self.ui:showBanner("DEPTH " .. depth .. "!", Style.Colors.gold)
	end
	for _, s in Config.Skills do
		if depth == s.unlock and self.state.bestDepth < s.unlock then
			self.ui:showBanner("NEW SKILL: " .. s.name, s.color)
		end
	end
	if depth == Config.Rebirth.minDepth then
		self.ui:showBanner("REBIRTH UNLOCKED!", Style.Colors.gem)
	end
end

function App:onBossAhead(row)
	self:sound("boss", 0)
	self.ui:showBanner("BOSS AHEAD! DEPTH " .. row, Style.Colors.red)
end

function App:onBossDefeated()
	self.board:celebrate(Style.Colors.red)
	self.ui:showBanner("BOSS DEFEATED!", Style.Colors.gold)
end

function App:onZone(layer)
	self.ui:showBanner("ENTERING " .. layer.name, layer.amb)
	self.board:celebrate(layer.amb)
end

function App:onPowerup(id)
	local def = Config.Powerups[id]
	if def then
		self.expiry[id] = math.max(os.clock(), self.expiry[id] or 0) + def.duration
		self.ui:showBanner(def.name .. "!", def.color)
	end
end

function App:buyUpgrade(id)
	local ok, res = Remotes.BuyUpgrade:InvokeServer(id, self.buyMode == "max" and "max" or "one")
	if ok then
		self:sound("buy", 0.05)
		local u = Stats.upgradeById[id]
		if id == "pickaxe" then
			local lvl = self.state.upgrades.pickaxe or 0
			for _, t in Config.PickaxeTiers do
				if t.level > 0 and lvl >= t.level and lvl - res < t.level then
					self.ui:showBanner(t.name .. " PICKAXE!", Style.Colors.gold)
				end
			end
		elseif res and res > 1 then
			self.ui:showBanner(u.name .. " +" .. res, Style.Colors.green)
		end
	else
		self.ui:showBanner(tostring(res or "CAN'T BUY"), Style.Colors.red)
	end
end

function App:upgradeSkill(id)
	local ok, res = Remotes.UpgradeSkill:InvokeServer(id)
	if ok then
		self:sound("buy", 0.05)
		self.ui:showBanner(Stats.skillById[id].name .. " UPGRADED!", Stats.skillById[id].color)
	else
		self.ui:showBanner(tostring(res or "CAN'T BUY"), Style.Colors.red)
	end
end

function App:chooseSkin(id)
	local ok, res = Remotes.Skin:InvokeServer(id)
	if ok then
		self:sound("buy", 0.05)
	else
		self.ui:showBanner(tostring(res or "LOCKED"), Style.Colors.red)
	end
end

function App:claimGoal(key)
	local ok, res = Remotes.ClaimGoal:InvokeServer(key)
	if ok then
		self:sound("buy", 0)
		self.ui:showBanner("+" .. tostring(res) .. " GEMS!", Style.Colors.gem)
		self.board:celebrate(Style.Colors.gem)
	else
		self.ui:showBanner(tostring(res or "NOT YET"), Style.Colors.red)
	end
end

function App:toggleAutoBuy()
	if not self.stats.autoBuy then
		self.ui:showBanner("UNLOCK AUTO BUY WITH GEMS (REBIRTH TAB)", Style.Colors.red)
		return
	end
	self.autoBuy = not self.autoBuy
	self.ui:refresh()
end

-- buys the cheapest affordable upgrade; called on a timer when auto buy is on
function App:autoBuyStep()
	local best, bestCost
	for _, u in Config.Upgrades do
		local lvl = self.state.upgrades[u.id] or 0
		if lvl < u.max then
			local cost = Stats.upgradeCost(u.id, lvl)
			if not bestCost or cost < bestCost then
				best, bestCost = u.id, cost
			end
		end
	end
	if best and self.state.coins >= bestCost then
		Remotes.BuyUpgrade:InvokeServer(best, "one")
	end
end

function App:buyPerk(id)
	local ok, res = Remotes.BuyPerk:InvokeServer(id)
	if ok then
		self:sound("buy", 0.05)
	else
		self.ui:showBanner(tostring(res or "CAN'T BUY"), Style.Colors.red)
	end
end

function App:rebirth()
	local ok, res = Remotes.Rebirth:InvokeServer()
	if ok then
		self.ui:showBanner("REBIRTH! +" .. tostring(res) .. " GEMS", Style.Colors.gem)
	else
		self.ui:showBanner(tostring(res or "NOT YET"), Style.Colors.red)
	end
end

function App:useSkill(id)
	local def = Stats.skillById[id]
	if not def then
		return
	end
	if self.state.bestDepth < def.unlock then
		self.ui:showBanner("REACH DEPTH " .. def.unlock, Style.Colors.red)
		return
	end
	if self:skillRemaining(id) > 0 then
		return
	end
	-- optimistic: start cooldown now so double-clicks don't double-fire
	self.cooldownEnd[id] = os.clock() + 999
	local ok, res = Remotes.UseSkill:InvokeServer(id)
	if ok then
		self.cooldownEnd[id] = os.clock() + res
		self.skillTotal[id] = res
		if id == "goldrush" then
			self.expiry.rush = os.clock() + Stats.skillPower("goldrush", (self.state.skillLevels or {}).goldrush) * self.stats.durationMult
		end
		self.board:useSkill(id)
		self:sound("skill", 0)
		self.ui:showBanner(def.name .. "!", def.color)
	else
		self.cooldownEnd[id] = 0
		self.ui:showBanner(tostring(res or "NOT READY"), Style.Colors.red)
	end
end

function App:manualDrop()
	if not self.board:tryDrop(self.board.aimX) then
		-- nudge feedback when the board is full
		self.board.shake = math.max(self.board.shake, 1)
	end
end

function App:toggleAuto()
	if not self.stats.autoDrop then
		self.ui:showBanner("REBIRTH ONCE OR GET AUTO DROP PASS", Style.Colors.red)
		return
	end
	self.auto = not self.auto
	self.ui:refresh()
end

---------------------------------------------------------------- build
App.ui = UI.new(App)
App.board = Board.new(App.ui.boardFrame, App)
App.board.chestMult = App.stats.chestMult
App.board:resetBoard(init.state.depth, init.state.seed)
App:applyState(init.state)

Remotes.State.OnClientEvent:Connect(function(st)
	App:applyState(st)
end)

Remotes.Rewards.OnClientEvent:Connect(function(list)
	App.board:showRewards(list)
end)

Remotes.Resync.OnClientEvent:Connect(function(depth, seed)
	App.board.bossDone = 0
	App.board:resetBoard(depth, seed)
end)

Remotes.Notify.OnClientEvent:Connect(function(text)
	App.ui:showBanner(text, Style.Colors.gold)
end)

Remotes.LevelUp.OnClientEvent:Connect(function(level, gems)
	App:sound("levelup", 0)
	App.board:celebrate(Color3.fromRGB(170, 150, 255))
	local extra = (gems and gems > 0) and ("  +" .. gems .. " GEMS") or ""
	App.ui:showBanner("LEVEL " .. level .. "!" .. extra, Color3.fromRGB(190, 170, 255))
end)

Remotes.Welcome.OnClientEvent:Connect(function(coins, away, capped)
	local hours = math.floor(away / 3600)
	local mins = math.floor((away % 3600) / 60)
	local awayText = hours > 0 and (hours .. "h " .. mins .. "m") or (mins .. "m")
	App.ui:showPopup(
		"WELCOME BACK!",
		"Your miners kept digging for " .. awayText .. (capped and " (max reached)" or "") .. ".\n+" .. Format.num(coins) .. " COINS",
		"COLLECT"
	)
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if App.autoBuy then
			pcall(App.autoBuyStep, App)
		end
	end
end)

-- send broken blocks to the server in small batches
task.spawn(function()
	while true do
		task.wait(0.1)
		-- order matters: breaks first, then chunks landing, then pickaxe hauls
		for _, pair in { { "breakQueue", Remotes.Break }, { "collectQueue", Remotes.Collect } } do
			local batch = App[pair[1]]
			if #batch > 0 then
				App[pair[1]] = {}
				while #batch > 80 do
					pair[2]:FireServer(table.move(batch, 1, 80, 1, {}))
					batch = table.move(batch, 81, #batch, 1, {})
				end
				pair[2]:FireServer(batch)
			end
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
}
-- R = toggle auto buy
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local idx = skillKeys[input.KeyCode]
	if idx and Config.Skills[idx] then
		task.spawn(App.useSkill, App, Config.Skills[idx].id)
	elseif input.KeyCode == Enum.KeyCode.Space then
		App:manualDrop()
	elseif input.KeyCode == Enum.KeyCode.E then
		App:toggleAuto()
	elseif input.KeyCode == Enum.KeyCode.R then
		App:toggleAutoBuy()
	end
end)

---------------------------------------------------------------- loop
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	App.board:update(dt)
	App.ui:tick(clock)
end)
