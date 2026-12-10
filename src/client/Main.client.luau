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
	buyMode = "one",
	expiry = {},
	cooldownEnd = {},
	skillTotal = {},
	breakQueue = {},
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
	if self.board then
		self.board:layoutPegs()
	end
	if self.ui then
		self.ui:refresh()
	end
end

function App:queueBreak(r, c, golden)
	table.insert(self.breakQueue, { r, c, golden == true })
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
			self.expiry.rush = os.clock() + (def.duration or 15)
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
App.board:setMine(init.state.depth, init.broken, init.state.seed)
App:applyState(init.state)

Remotes.State.OnClientEvent:Connect(function(st)
	App:applyState(st)
end)

Remotes.Rewards.OnClientEvent:Connect(function(list)
	App.board:showRewards(list)
end)

Remotes.Resync.OnClientEvent:Connect(function(depth, broken, seed)
	App.board:setMine(depth, broken, seed)
end)

Remotes.Notify.OnClientEvent:Connect(function(text)
	App.ui:showBanner(text, Style.Colors.gold)
end)

-- send broken blocks to the server in small batches
task.spawn(function()
	while true do
		task.wait(0.1)
		if #App.breakQueue > 0 then
			local batch = App.breakQueue
			App.breakQueue = {}
			while #batch > 80 do
				local chunk = table.move(batch, 1, 80, 1, {})
				Remotes.Break:FireServer(chunk)
				batch = table.move(batch, 81, #batch, 1, {})
			end
			Remotes.Break:FireServer(batch)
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
	end
end)

---------------------------------------------------------------- loop
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	App.board:update(dt)
	App.ui:tick(clock)
end)
