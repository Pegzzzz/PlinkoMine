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
		warn("[PickaxeDrop] DataStore unavailable: " .. tostring(err))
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

-- SESSION LOCK: while a server has a player's data open it stamps { job, t } into the save.
-- Another server that loads the same player waits for that lock to clear (or go stale) so a fast
-- rejoin can never read old data and then overwrite newer progress (no lost items, no dupes).
local LOCK_STALE = 150 -- seconds; autosave refreshes the lock every 60s
local JOB = (type(game.JobId) == "string" and game.JobId ~= "") and game.JobId or ("studio_" .. tostring(math.random(1, 1e9)))

local function lockedByOther(old)
	local l = type(old) == "table" and old.lock
	return type(l) == "table" and l.job ~= JOB and type(l.t) == "number" and os.time() - l.t < LOCK_STALE
end

-- Returns data, canSave
function DataService.load(player)
	if not store then
		return DataService.default(), false
	end
	for attempt = 1, 12 do
		local claimed, wasLocked
		local ok, err = pcall(function()
			store:UpdateAsync(keyFor(player), function(old)
				-- after ~45s of waiting, take the lock over: the other server is gone or stuck
				if lockedByOther(old) and attempt < 10 then
					wasLocked = true
					return nil -- cancel the write, try again shortly
				end
				local data = type(old) == "table" and old or DataService.default()
				data.lock = { job = JOB, t = os.time() }
				claimed = data
				return data
			end)
		end)
		if ok and claimed then
			return reconcile(claimed, DataService.default()), true
		end
		if not ok then
			warn(string.format("[PickaxeDrop] Load failed for %s (try %d): %s", player.Name, attempt, tostring(err)))
		end
		if not player.Parent then
			break
		end
		task.wait(wasLocked and 5 or math.min(attempt, 4))
	end
	-- Never save over data we couldn't read.
	return DataService.default(), false
end

-- release = true when the player leaves (clears the lock). Returns ok, reason
-- reason "stolen": another server owns this player's data now; stop saving here.
function DataService.save(player, data, release)
	if not store then
		return false, "nostore"
	end
	for attempt = 1, 3 do
		local stolen = false
		local ok, err = pcall(function()
			store:UpdateAsync(keyFor(player), function(old)
				-- someone else claimed this save after we loaded it: never write over theirs
				if type(old) == "table" and type(old.lock) == "table" and old.lock.job ~= JOB then
					stolen = true
					return nil
				end
				data.lock = (not release) and { job = JOB, t = os.time() } or nil
				return data
			end)
		end)
		if ok then
			if stolen then
				return false, "stolen"
			end
			return true
		end
		warn(string.format("[PickaxeDrop] Save failed for %s (try %d): %s", player.Name, attempt, tostring(err)))
		task.wait(attempt)
	end
	return false, "error"
end

return DataService
