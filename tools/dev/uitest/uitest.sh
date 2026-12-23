T=$(cd "$(dirname "$0")" && pwd); TOOLS=${TOOLS:-$HOME/plinko-tools}
cd $T && T=$T python3 - <<'PY'
import os
T=os.environ["T"]; base=os.path.join(T,"..","..","..","src")
head=open(T+"/harness_head.luau").read()
head=head.replace('local shared = folder({ "Config", "Mine", "Stats", "Format" })','local shared = folder({ "Config", "Mine", "Stats", "Format", "GlyphData", "Anim" })')
head=head.replace('local client = folder({ "Style", "Board", "UI" })','local client = folder({ "Style", "Board", "UI", "Extras", "Extras2", "Extras3", "Extras4", "Extras5", "Extras6", "Extras7", "Glyph", "World" })')
head=head.replace('local parent = (n == "Style" or n == "Board" or n == "UI") and client or shared','local parent = (n == "Style" or n == "Board" or n == "UI" or n == "Glyph" or n == "World" or string.sub(n,1,6) == "Extras") and client or shared')
head=head.replace('task = { delay = function() end, spawn = function(f, ...) f(...) end, wait = function() end }','''CO = {}
local function start(f, ...)
	local co = coroutine.create(f)
	table.insert(CO, co)
	local ok, err = coroutine.resume(co, ...)
	if not ok then print("CO ERROR", err, debug.traceback(co)) end
	return co
end
task = { spawn = start, defer = start, delay = function(t, f, ...) local a = { ... }; return start(function() coroutine.yield(); f(table.unpack(a)) end) end,
	wait = function(t) if coroutine.isyieldable() then coroutine.yield() end return 0.03 end }
function runCoroutines(n)
	for _ = 1, n do
		for i = #CO, 1, -1 do
			local co = CO[i]
			if coroutine.status(co) == "dead" then table.remove(CO, i)
			else local ok, err = coroutine.resume(co); if not ok then print("CO ERROR", err); table.remove(CO, i) end end
		end
	end
end''')
out=head+"""
ColorSequenceKeypoint = { new = function(...) return {...} end }
Rect = { new = function(...) return {...} end }
PhysicalProperties = { new = function(...) return {...} end }
DateTime = { now = function() return { UnixTimestamp = os.time() } end }
local _ud = UDim2
local udmeta = { __add = function(a, b) return setmetatable({ a[1] + b[1], a[2] + b[2], a[3] + b[3], a[4] + b[4] }, getmetatable(a)) end, __sub = function(a, b) return setmetatable({ a[1] - b[1], a[2] - b[2], a[3] - b[3], a[4] - b[4] }, getmetatable(a)) end }
udmeta.__index = function(t, k) if k == "X" then return { Scale = t[1], Offset = t[2] } elseif k == "Y" then return { Scale = t[3], Offset = t[4] } end end
UDim2 = { new = function(a,b,c,d) return setmetatable({a or 0,b or 0,c or 0,d or 0}, udmeta) end, fromOffset = function(x,y) return setmetatable({0,x or 0,0,y or 0}, udmeta) end, fromScale = function(x,y) return setmetatable({x or 0,0,y or 0,0}, udmeta) end }
Color.ToHex = function() return "FFFFFF" end
"""
mods=[("Config","shared/Config.luau"),("Mine","shared/Mine.luau"),("Stats","shared/Stats.luau"),("Format","shared/Format.luau"),("GlyphData","shared/GlyphData.luau"),("Anim","shared/Anim.luau"),("Glyph","client/Glyph.luau"),("Style","client/Style.luau"),("World","client/World.luau"),("Board","client/Board.luau"),("UI","client/UI.luau")]+[("Extras"+s,"client/Extras%s.luau"%s) for s in ["","2","3","4","5","6","7"]]
for name,path in mods:
    out+=f'\nmodules["{name}"] = function(script)\n{open(os.path.join(base,path)).read()}\nend\n'
out+="\nlocal STATE = (function()\n"+open(os.environ.get("UISTATE", T+"/uistate.luau")).read()+"\nend)()\n"+open(T+"/uitest.luau").read()
open(T+"/bundle_ui.luau","w").write(out)
PY
[ -n "$BUILD_ONLY" ] || timeout 120 $TOOLS/luau bundle_ui.luau 2>&1 | tail -30
