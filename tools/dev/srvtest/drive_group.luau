-- GROUP BONUS: claim only when really in the group (incl. joining mid-game, where IsInGroup is cached),
-- one-time gift once, +10% coins flag follows membership. Likes/favorites give nothing (Roblox rules).
PRESET = { coins = 0, gems = 0, keys = 0, zone = 3, bestZone = 3, upgrades = {}, perks = {}, carts = {}, receipts = {}, stats = { chests = 0, golems = 0, hauls = 0, skills = 0, fevers = 0 } }
game:GetService("RunService").IsStudio = function() return false end
MAIN()
local Players = game:GetService("Players")
local GS = game:GetService("GroupService")
local RS = game:GetService("ReplicatedStorage")
local R = RS.Remotes
local Cfg = require(RS.Shared.Config)
assert(Cfg.GroupId == 710301470, "group id")
local MEMBERS = {}      -- live membership (what GetGroupsAsync sees)
local CACHED = {}       -- what IsInGroup returns (cached at join, like Roblox)
GS.GetGroupsAsync = function(_, uid) return MEMBERS[uid] and { { Id = Cfg.GroupId, Name = "ItsPegz Studio" } } or {} end
local function copy(t) local o = {} for k, v in t do o[k] = type(v) == "table" and copy(v) or v end return o end
local current
Players.GetPlayerByUserId = function() return current end
local function join(uid)
	DSTORE["u_" .. uid] = copy(PRESET)
	local plr = newInst("Player", "P" .. uid)
	rawset(plr, "UserId", uid); rawset(plr, "DisplayName", "P"); rawset(plr, "Parent", Players)
	CACHED[uid] = MEMBERS[uid] == true
	rawset(plr, "IsInGroup", function(_, gid) return gid == Cfg.GroupId and CACHED[uid] end)
	current = plr
	Players.PlayerAdded:Fire(plr)
	pump()
	return plr
end
local function inv(plr, name, ...)
	local r = table.pack(pcall(R[name].OnServerInvoke, plr, ...))
	if not r[1] then print("INVOKE ERROR", name, r[2]) end
	return r[2], r[3]
end
local function st(plr) return inv(plr, "GetInit").state end

-- 1) not in the group
local a = join(2001)
local ok, msg = inv(a, "ClaimGroup", "claim")
print("not member:", ok, msg, "gems", st(a).gems, "inGroup", st(a).inGroup)
assert(not ok and msg == "JOIN THE GROUP FIRST!" and st(a).gems == 0 and not st(a).inGroup)
-- 2) joins mid-game: IsInGroup stays cached false, the fresh lookup sees it
MEMBERS[2001] = true
ok, msg = inv(a, "ClaimGroup", "claim")
local s2 = st(a)
print("joined mid-game:", ok, msg, "gems", s2.gems, "keys", DSTORE["u_2001"] and "" or "", "inGroup", s2.inGroup)
assert(ok and s2.gems > 0 and s2.inGroup and s2.groupClaimed)
local gems = s2.gems
-- 3) can't claim twice
ok, msg = inv(a, "ClaimGroup", "claim")
print("claim again:", ok, msg, "gems", st(a).gems)
assert(not ok and st(a).gems == gems)
-- 4) leaves the group: bonus switches off, rejoin turns it back on, no second gift
MEMBERS[2001] = nil
ok, msg = inv(a, "ClaimGroup", "check")
print("left:", ok, msg, "inGroup", st(a).inGroup)
assert(st(a).inGroup == false)
ok, msg = inv(a, "ClaimGroup", "claim")
print("claim while out:", ok, msg)
MEMBERS[2001] = true
inv(a, "ClaimGroup", "check")
print("rejoined: inGroup", st(a).inGroup, "gems", st(a).gems)
assert(st(a).inGroup == true and st(a).gems == gems)
-- 5) already a member when joining the server: bonus on from the start
MEMBERS[2002] = true
local b = join(2002)
print("member at join: inGroup", st(b).inGroup, "claimed", st(b).groupClaimed)
assert(st(b).inGroup == true and not st(b).groupClaimed)
-- 6) bad input
local bo, bm = inv(b, "ClaimGroup", 123)
print("bad arg:", bo, bm)
assert(not bo and not st(b).groupClaimed)
print("GROUP OK")
