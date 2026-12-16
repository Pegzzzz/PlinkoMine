PRESET = nil
-- session-lock tests for DataService (does not start the game server)
local DS = modules["DataService"]()
local plr = newInst("Player", "Tester")
rawset(plr, "UserId", 777); rawset(plr, "Parent", game:GetService("Players"))
local key = "u_777"
local function run(f) local co = coroutine.create(f); local ok, e = coroutine.resume(co); for _ = 1, 40 do if coroutine.status(co) == "dead" then break end advance(5); ok, e = coroutine.resume(co) end; if not ok then print("ERR", e) end end
-- 1. new player: claims lock
local d, can
run(function() d, can = DS.load(plr) end)
print("new player load", can, d and d.lock ~= nil, DSTORE[key] and DSTORE[key].lock ~= nil)
-- 2. save keeps lock, release clears it
print("save", DS.save(plr, d)); print("lock after save", DSTORE[key].lock ~= nil)
print("release", DS.save(plr, d, true)); print("lock after release", DSTORE[key].lock)
-- 3. fresh lock from another server: load waits, then takes over after retries (never returns stale-overwrite)
DSTORE[key] = { coins = 123, lock = { job = "OTHER", t = os.time() } }
local tries = 0
local orig = DSTORE
run(function() d, can = DS.load(plr) end)
print("locked load -> took over after wait", can, d.coins, DSTORE[key].lock.job ~= "OTHER")
-- 4. our save after another server stole the data must NOT overwrite
DSTORE[key] = { coins = 999, lock = { job = "OTHER", t = os.time() } }
d.coins = 1
local ok, why = DS.save(plr, d)
print("stolen save", ok, why, "store coins still", DSTORE[key].coins)
-- 5. stale lock (server crashed long ago) is taken immediately
DSTORE[key] = { coins = 55, lock = { job = "DEAD", t = os.time() - 1000 } }
run(function() d, can = DS.load(plr) end)
print("stale lock load", can, d.coins)
