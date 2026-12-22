local Color = {}
Color.__index = Color
function Color:Lerp(o, a) return setmetatable({ R = self.R + (o.R-self.R)*a, G = self.G + (o.G-self.G)*a, B = self.B + (o.B-self.B)*a }, Color) end
Color3 = { fromHSV = function(h,s,v) return setmetatable({R=v,G=v,B=v}, Color) end, new = function(r,g,b) return setmetatable({R=r,G=g,B=b}, Color) end, fromRGB = function(r,g,b) return setmetatable({R=r/255,G=g/255,B=b/255}, Color) end }
-- minimal Roblox mocks to run Main.server.luau
local function Signal()
	local s = { fns = {} }
	function s:Connect(f) table.insert(self.fns, f); return { Disconnect = function() end } end
	function s:Fire(...) for _, f in self.fns do f(...) end end
	return s
end
fired = {}
local Inst = {}
Inst.__index = function(t, k)
	local v = rawget(Inst, k)
	if v then return v end
	if k == "Parent" then return rawget(t, "_parent") end
	local ch = rawget(t, "_children")[k]
	if ch then return ch end
	return nil
end
Inst.__newindex = function(t, k, v)
	if k == "Parent" then
		rawset(t, "_parent", v)
		if v then rawget(v, "_children")[rawget(t, "Name")] = t end
		return
	end
	rawset(t, k, v)
end
function Inst:FindFirstChild(n) return rawget(self, "_children")[n] end
function Inst:WaitForChild(n) return rawget(self, "_children")[n] end
function Inst:SetAttribute() end
function Inst:FireClient(p, ...) table.insert(fired, { rawget(self, "Name"), ... }) end
function Inst:FireAllClients(...) end
function newInst(class, name)
	local t = setmetatable({ _children = {}, ClassName = class, Name = name or class, Value = 0 }, Inst)
	if class == "RemoteEvent" then
		rawset(t, "OnServerEvent", Signal())
	end
	return t
end
Instance = { new = function(c) return newInst(c) end }
local RS = newInst("ReplicatedStorage")
local Shared = newInst("Folder", "Shared"); Shared.Parent = RS
local Server = newInst("Folder", "Server")
SHARED = Shared
SERVER = Server
for _, n in { "Config", "Mine", "Stats", "Format" } do
	local m = newInst("ModuleScript", n); m.Parent = Shared
end
local DS = newInst("ModuleScript", "DataService"); DS.Parent = Server
script = newInst("Script", "Main"); script.Parent = Server
local modules = {}
local cache = {}
function require(m)
	local n = rawget(m, "Name")
	if cache[n] == nil then cache[n] = modules[n]() end
	return cache[n]
end
DSTORE = {}
local store = { GetAsync = function() return PRESET end, UpdateAsync = function(_, key, fn) local cur = DSTORE[key]; if cur == nil then cur = PRESET end; local r = fn(cur); if r ~= nil then DSTORE[key] = r end; return r end, SetAsync = function() end,
	GetSortedAsync = function() return { GetCurrentPage = function() return { { key = "1", value = 5 } } end } end }
local services = {
	Players = { PlayerAdded = Signal(), PlayerRemoving = Signal(), GetPlayers = function() return {} end, GetNameFromUserIdAsync = function(_, id) return "Bob" .. id end },
	ReplicatedStorage = RS,
	MarketplaceService = { PromptGamePassPurchaseFinished = Signal(), UserOwnsGamePassAsync = function() return false end },
	RunService = { IsStudio = function() return true end, Heartbeat = Signal() },
	DataStoreService = { GetDataStore = function() return store end, GetOrderedDataStore = function() return store end },
	TextChatService = {},
	GroupService = {},
}
game = { GetService = function(_, n) return services[n] or {} end, BindToClose = function() end }
local clock = 0
os = setmetatable({ clock = function() return clock end }, { __index = os })
function advance(dt) clock += dt end
local tasks = {}
TASKS = {}
function pump() for _, co in TASKS do if coroutine.status(co) == "suspended" then local ok, e = coroutine.resume(co); if not ok then print("PUMP ERR", e) end end end end
task = {
	spawn = function(f, ...) local co = coroutine.create(f); table.insert(TASKS, co); local ok, e = coroutine.resume(co, ...); if not ok then print("TASK ERR", e) end end,
	delay = function(t, f, ...) end,
	wait = function() coroutine.yield() end,
	defer = function(f, ...) f(...) end,
}
local seed = 12345
local function nr() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
Random = { new = function() return { NextNumber = function() return nr() end, NextInteger = function(_, a, b) return a + math.floor(nr() * (b - a + 1)) end } end }
Vector2 = { new = function(x, y) return { X = x, Y = y } end }
Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return k end }) end })
