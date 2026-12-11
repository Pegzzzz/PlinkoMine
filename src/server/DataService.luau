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
	return {
		version = 1,
		coins = 0,
		gems = 0,
		depth = 0,
		bestDepth = 0,
		rebirths = 0,
		seed = math.random(1, 2 ^ 31 - 1),
		upgrades = upgrades,
		perks = perks,
		progress = 0,
		bossDone = 0,
		totalMined = 0,
		receipts = {},
		level = 1,
		xp = 0,
		skins = { classic = true },
		skin = "classic",
		skillLevels = {},
		stats = { chests = 0, bosses = 0, lucky = 0, skills = 0 },
		claimed = {},
		lastOnline = 0,
		cpm = 0,
	}
end

local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = v
		elseif type(v) == "table" and type(data[k]) == "table" and k ~= "broken" and k ~= "receipts" and k ~= "skins" and k ~= "claimed" then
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
