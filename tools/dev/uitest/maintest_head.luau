
CALLS, FIRED, HANDLERS, BROKEN = {}, {}, {}, {}
REPLY = {}
local STATE_ = STATE
STATE_.passes = STATE_.passes or {}
local Remotes = setmetatable({}, { __index = function(t, name)
	local r = { InvokeServer = function(_, ...)
		table.insert(CALLS, name)
		if BROKEN[name] then error("network down") end
		if name == "GetInit" then return { state = STATE_ } end
		if REPLY[name] then return REPLY[name](...) end
		return false, "NOPE"
	end, FireServer = function(_, ...) FIRED[name] = { ... } end, OnClientEvent = { Connect = function(_, f) HANDLERS[name] = f end } }
	t[name] = r
	return r
end })
rawset(Remotes, "WaitForChild", function(self, n) return self[n] end)
services.ReplicatedStorage = { WaitForChild = function(_, n) return n == "Remotes" and Remotes or shared end, Remotes = Remotes, Shared = shared }
rawset(game:GetService("TweenService"), "Create", function(_, o, _, goal) return { Play = function() for k, v in goal do o[k] = v end end, Cancel = function() end, Completed = { Connect = function() end, Wait = function() end } } end)
local lp = Instance.new("Player"); lp.WaitForChild = function() return Instance.new("Folder") end
rawset(game:GetService("Players"), "LocalPlayer", lp)
PLAYED = {}
local realNew = Instance.new
Instance.new = function(cls)
	local o = realNew(cls)
	if cls == "Sound" then
		o.PlaybackSpeed = 1
		rawset(o, "Play", function(s) rawset(s, "IsPlaying", true); table.insert(PLAYED, s.Name) end)
		rawset(o, "Stop", function(s) rawset(s, "IsPlaying", false) end)
		rawset(o, "IsPlaying", false); rawset(o, "IsLoaded", false)
	end
	return o
end
rawset(game:GetService("RunService"), "RenderStepped", { Connect = function(_, f) STEP = f end })
rawset(game:GetService("UserInputService"), "InputBegan", { Connect = function(_, f) KEY = f end })
rawset(game:GetService("ContentProvider"), "PreloadAsync", function(_, l, f) f(l[1].SoundId, PRELOAD) end)
