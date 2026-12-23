-- minimal Roblox mocks
NumberSequence = { new = function(...) return {...} end }
NumberSequenceKeypoint = { new = function(...) return {...} end }
local function vec(x, y) return { X = x or 0, Y = y or 0 } end
Vector2 = { new = vec }
UDim2 = { new = function(a,b,c,d) return {a,b,c,d} end, fromOffset = function(x,y) return {0,x,0,y} end, fromScale = function(x,y) return {x,0,y,0} end }
UDim = { new = function(a,b) return {a,b} end }
Color = {}
Color.__index = Color
function Color:Lerp(o, a) return setmetatable({ R = self.R + (o.R-self.R)*a, G = self.G + (o.G-self.G)*a, B = self.B + (o.B-self.B)*a }, Color) end
function Color:ToHSV() return 0.5, 0.5, math.max(self.R, self.G, self.B) end
Color3 = { fromHSV = function(h,s,v) return setmetatable({R=v,G=v,B=v}, Color) end, new = function(r,g,b) return setmetatable({R=r,G=g,B=b}, Color) end, fromRGB = function(r,g,b) return setmetatable({R=r/255,G=g/255,B=b/255}, Color) end }
ColorSequence = { new = function(...) return {...} end }
TweenInfo = { new = function(...) return {} end }
local anyEnum; anyEnum = setmetatable({}, { __index = function(t, k) return anyEnum end })
Enum = anyEnum
local Signal = { Connect = function() return { Disconnect = function() end } end }
local InstMeta = {}
InstMeta.__index = function(t, k)
	local m = rawget(InstMeta, k)
	if m then return m end
	for _, c in rawget(t, "__children") or {} do
		if rawget(c, "Name") == k then return c end
	end
	if k == "Scale" then return 1 end
	if k == "BackgroundTransparency" or k == "ImageTransparency" then return 0 end
	if k == "AbsolutePosition" then return vec(0,0) end
	if k == "AbsoluteSize" then return vec(360,640) end
	return Signal
end
function InstMeta.IsA(self, c) if c == "GuiObject" then local n = rawget(self, "ClassName"); return not (type(n) == "string" and string.sub(n, 1, 2) == "UI") end return true end
function InstMeta.GetChildren(self) return table.clone(self.__children) end
function InstMeta.FindFirstChildOfClass(self, cls) for _, c in self.__children do if c.ClassName == cls then return c end end return nil end
function InstMeta.Destroy() end
function InstMeta.FindFirstChild(self, n) for _, c in self.__children do if rawget(c, 'Name') == n then return c end end return nil end
function InstMeta.GetPropertyChangedSignal() return Signal end
InstMeta.__newindex = function(t, k, v)
	if k == "Parent" and v then table.insert(v.__children, t) end
	rawset(t, k, v)
end
local count = 0
Instance = { new = function(cls) count += 1; return setmetatable({ ClassName = cls, __children = {} }, InstMeta) end }
function instanceCount() return count end
Random = { new = function(seed)
	local s = seed or 1
	return { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end }
end }
task = { delay = function() end, spawn = function(f, ...) f(...) end, wait = function() end }
local services = {}
game = { GetService = function(_, n) services[n] = services[n] or setmetatable({ Name = n, __children = {} }, InstMeta); return services[n] end }
modules = {}
local cache = {}
local function folder(names)
	local f = {}
	f.WaitForChild = function(self, n) return self[n] end
	for _, n in names do f[n] = { __module = n } end
	return f
end
local shared = folder({ "Config", "Mine", "Stats", "Format" })
local client = folder({ "Style", "Board", "UI" })
services.ReplicatedStorage = setmetatable({ __children = {} }, { __index = function(_, k) if k == "WaitForChild" then return function() return shared end end return InstMeta.__index(_, k) end })
function require(m)
	local n = m.__module
	if cache[n] == nil then
		local parent = (n == "Style" or n == "Board" or n == "UI") and client or shared
		cache[n] = modules[n]({ Parent = parent })
	end
	return cache[n]
end
Font = { new = function(...) return { ... } end, fromEnum = function(e) return { e } end }
workspace = Instance.new("Workspace")
rawset(workspace, "GetServerTimeNow", function() return os.time() end)
local cam = Instance.new("Camera"); rawset(cam, "ViewportSize", { X = 1280, Y = 720 }); rawset(workspace, "CurrentCamera", cam)
services.GuiService = Instance.new("Frame"); rawset(services.GuiService, "GetGuiInset", function() return { X = 0, Y = 58 }, { X = 0, Y = 0 } end)
