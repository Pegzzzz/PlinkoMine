-- tweens jump straight to their end
rawset(TS, "Create", function(_, o, _, goal) return { Play = function() for k, v in goal do o[k] = v end end, Cancel = function() end, Completed = { Connect = function() end, Once = function() end, Wait = function() end } } end)
local KEEP = { "Name", "Position", "Size", "AnchorPoint", "Rotation", "BackgroundColor3", "BackgroundTransparency", "Visible", "ZIndex", "ClipsDescendants", "Image", "ImageColor3", "ImageTransparency", "ImageRectOffset", "ImageRectSize", "ScaleType", "Text", "TextColor3", "TextSize", "TextTransparency", "TextStrokeTransparency", "TextXAlignment", "TextYAlignment", "TextWrapped", "FontFace", "CornerRadius", "Thickness", "Color", "Transparency", "Scale", "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "LayoutOrder", "CellSize", "CellPadding", "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom", "Enabled", "DisplayOrder", "AutomaticSize", "MaxTextSize", "MinTextSize" }
local function js(v)
	local t = type(v)
	if t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "0" or string.format("%.5g", v) end
	if t == "boolean" then return tostring(v) end
	if t == "string" then return '"' .. string.gsub(string.gsub(string.gsub(string.gsub(v, "\\", "\\\\"), '"', '\\"'), "\n", "\\n"), "%c", " ") .. '"' end
	if t == "table" then
		if rawget(v, "Name") and not rawget(v, "__children") then return js(v.Name) end
		if rawget(v, "R") then return string.format("[%.4g,%.4g,%.4g]", v.R, v.G, v.B) end
		if rawget(v, "X") then return string.format("[%.6g,%.6g]", v.X, v.Y) end
		local o = {}
		for i = 1, #v do o[i] = js(v[i]) end
		return "[" .. table.concat(o, ",") .. "]"
	end
	return "null"
end
local function dump(o)
	if rawget(o, "Visible") == false then return nil end
	local p = { '"c":' .. js(o.ClassName) }
	for _, k in KEEP do
		local v = rawget(o, k)
		if v ~= nil then table.insert(p, '"' .. k .. '":' .. js(v)) end
	end
	local ch = {}
	for _, c in o.__children do
		local d = dump(c)
		if d then table.insert(ch, d) end
	end
	table.insert(p, '"ch":[' .. table.concat(ch, ",") .. "]")
	return "{" .. table.concat(p, ",") .. "}"
end
local guis = {}
do
	local function top(o) while rawget(o, "__par") do o = o.__par end return o end
	local a, b = top(app.ui.world.root), top(app.ui.root)
	guis = { app.ui.world.gui, app.ui.gui }
end
function snap(name)
	local o = {}
	for _, g in guis do table.insert(o, dump(g)) end
	print("@" .. name .. "\t[" .. table.concat(o, ",") .. "]")
end
function run(n, dt)
	for _ = 1, n do
		app.board:update(dt or 1 / 30)
		app.ui.world:step(dt or 1 / 30, (app.board.aimX - 336) / 44)
		require({ __module = "Style" }).step(dt or 1 / 30)
	end
end
app.relicLookImage = function() return nil end
app.active = function() return false end
