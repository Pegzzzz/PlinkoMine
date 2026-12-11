-- Loads and saves player data with retries.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DataService = {}

local store
do
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if not ok then
		warn("[PlinkoMine] DataStore unavailable: " .. tostring(err))
	end
end

function DataService.default()
	local upgrades = {}
	for _, u in Config.Upgrades do
		upgrades[u.id] = 0
	end
	local perks = {}
	for _, p in Config.Perks do
		perks[p.id] = 0
	end
	local carts = {}
	for k = 1, Config.Board.Carts do
		carts[k] = 0
	end
	return {
		version = 2,
		coins = 0,
		gems = 0,
		zone = 1,
		bestZone = 1,
		digging = false, -- paid to dig deeper; golem is on the board
		pick = 0,
		carts = carts,
		rebirths = 0,
		seed = math.random(1, 2 ^ 31 - 1),
		upgrades = upgrades,
		perks = perks,
		totalMined = 0,
		runCoins = 0,
		receipts = {},
		level = 1,
		xp = 0,
		skins = { classic = true },
		skin = "classic",
		skillLevels = {},
		stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 },
		claimed = {},
		lastOnline = 0,
		cpm = 0,
		daily = { lastDay = 0, streak = 0, claimed = 0 },
		-- v0.6
		loadout = { "multiball", "tnt", "goldrush", "drill", "", "" },
		oreDex = {},
		stardust = 0,
		ascensions = 0,
		ascCoins = 0,
		constellations = {},
	}
end

local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = v
		elseif type(v) == "table" and type(data[k]) == "table" and k ~= "receipts" and k ~= "skins" and k ~= "claimed" and k ~= "loadout" and k ~= "oreDex" then
			reconcile(data[k], v)
		end
	end
	return data
end

local function keyFor(player)
	return "u_" .. player.UserId
end

-- Returns data, canSave
function DataService.load(player)
	if not store then
		return DataService.default(), false
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:GetAsync(keyFor(player))
		end)
		if ok then
			if type(result) == "table" then
				return reconcile(result, DataService.default()), true
			end
			return DataService.default(), true
		end
		warn(string.format("[PlinkoMine] Load failed for %s (try %d): %s", player.Name, attempt, tostring(result)))
		task.wait(attempt)
	end
	-- Never save over data we couldn't read.
	return DataService.default(), false
end

function DataService.save(player, data)
	if not store then
		return false
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(keyFor(player), function()
				return data
			end)
		end)
		if ok then
			return true
		end
		warn(string.format("[PlinkoMine] Save failed for %s (try %d): %s", player.Name, attempt, tostring(err)))
		task.wait(attempt)
	end
	return false
end

return DataService
