-- v0.19: full-screen animated zone scenery behind the board. Each zone is a little 3D diorama
-- (tools/art3d/worlds.py) cut into far / middle / near layers that slide against each other
-- as you aim, with drifting light and weather in front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Anim = require(Shared:WaitForChild("Anim"))
local Style = require(script.Parent.Style)

local ContentProvider = game:GetService("ContentProvider")
local make = Style.make
local C = Color3.fromRGB
local World = {}
World.__index = World

-- how far each layer slides (share of the screen height) and how much bigger than the screen it is
local LAYERS = {
	{ key = "far", slide = 0.02, grow = 1.08, z = 1 },
	{ key = "mid", slide = 0.05, grow = 1.12, z = 3 },
	{ key = "near", slide = 0.11, grow = 1.2, z = 5 },
}
local WEATHER = {
	-- vx, vy (screen heights per second), size, life, sway
	snow = { vx = 0.01, vy = 0.09, size = { 5, 11 }, sway = 0.03, n = 46 },
	ember = { vx = 0.01, vy = -0.12, size = { 4, 9 }, sway = 0.03, n = 36 },
	spore = { vx = 0.01, vy = -0.035, size = { 5, 12 }, sway = 0.04, n = 34 },
	sand = { vx = 0.2, vy = 0.015, size = { 3, 6 }, sway = 0.01, n = 40 },
	sparkle = { vx = 0, vy = -0.01, size = { 4, 9 }, sway = 0.01, n = 30, twinkle = true },
	star = { vx = 0.005, vy = 0, size = { 3, 8 }, sway = 0, n = 34, twinkle = true },
	dust = { vx = 0.012, vy = 0.01, size = { 3, 7 }, sway = 0.02, n = 28 },
}

function World.new(gui)
	local self = setmetatable({ gui = gui, layers = {}, motes = {}, lean = 0, t = 0 }, World)
	self.root = make("Frame", { Name = "World", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, Parent = gui })
	for _, l in LAYERS do
		local holder = make("Frame", { Name = l.key, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = l.z, Parent = self.root })
		local parts = {}
		if l.key == "mid" then
			parts.midl = make("ImageLabel", { Size = UDim2.new(0.5, 1, 1, 0), BackgroundTransparency = 1, ZIndex = l.z, Parent = holder })
			parts.midr = make("ImageLabel", { Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, ZIndex = l.z, Parent = holder })
		else
			parts[l.key] = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = l.z, Parent = holder })
		end
		table.insert(self.layers, { def = l, holder = holder, parts = parts })
	end
	-- breathing light between the layers
	self.glows = {}
	for k = 1, 3 do
		local g = Style.glow({ AnchorPoint = Vector2.new(0.5, 0.5), ImageTransparency = 0.8, ZIndex = k == 3 and 4 or 2, Parent = self.root }, C(255, 255, 255))
		table.insert(self.glows, { f = g, ph = k * 2.1 })
	end
	self.sky = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 9, Parent = self.root })
	return self
end

function World:setZone(z, key)
	key = z.bg or key
	if key == self.key then
		return
	end
	local first = self.key == nil
	self.key = key
	local w = Anim.Worlds[key] or {}
	local flat = not w.far -- scene not uploaded: the old painted picture still works
	for _, l in self.layers do
		for part, im in l.parts do
			im.Image = w[part] or ""
			im.Visible = w[part] ~= nil
		end
	end
	if flat then
		local im = self.layers[1].parts.far
		im.Image = Style.imageId(key) or ""
		im.Visible = true
	end
	for _, g in self.glows do
		g.f.ImageColor3 = z.tint
	end
	-- weather
	local kind = WEATHER[z.ambient] or WEATHER.dust
	self.kind = kind
	for i = 1, 46 do
		local m = self.motes[i]
		if not m then
			local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(255, 255, 255), Parent = self.root })
			make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
			m = { f = f, x = math.random(), y = math.random(), ph = math.random() * 6.28, d = 0.5 + math.random() }
			self.motes[i] = m
		end
		m.f.Visible = i <= kind.n
		m.f.BackgroundColor3 = z.amb
		m.f.ZIndex = m.d > 1.1 and 6 or 4
		m.size = kind.size[1] + (kind.size[2] - kind.size[1]) * math.clamp(m.d - 0.5, 0, 1)
	end
	if not first then
		self.sky.BackgroundTransparency = 0 -- white flash that melts into the new world
	end
end

-- fetches the pictures of upcoming zones early so they never pop in
function World:preload(keys)
	local ids = {}
	for _, key in keys do
		for _, id in Anim.Worlds[key] or {} do
			table.insert(ids, id)
		end
	end
	if #ids > 0 then
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(ids)
			end)
		end)
	end
end

-- lean = -1..1 (where you aim)
function World:step(dt, lean, lowFx)
	self.t += dt
	local t = self.t
	self.lean += (lean - self.lean) * math.min(1, dt * 3)
	local size = self.root.AbsoluteSize
	local w, h = size.X, size.Y
	if w <= 0 or h <= 0 then
		return
	end
	for _, l in self.layers do
		local d = l.def
		-- scenes are 2:1; always cover the screen with room to slide
		local lh = math.max(h * d.grow, (w + 2 * d.slide * h) * 0.5 * 1.02)
		if l.h ~= lh then
			l.h = lh
			l.holder.Size = UDim2.fromOffset(lh * 2, lh)
		end
		local room = (lh - h) / 2
		l.holder.Position = UDim2.new(0.5, -self.lean * d.slide * h, 0.5, math.sin(t * 0.35 + d.z) * room * 0.5)
	end
	for k, g in self.glows do
		local a = t * 0.12 + g.ph
		g.f.Position = UDim2.fromScale(0.5 + 0.42 * math.cos(a), 0.45 + 0.3 * math.sin(a * 1.7))
		g.f.Size = UDim2.fromOffset(h * (0.8 + 0.1 * k), h * (0.8 + 0.1 * k))
		g.f.ImageTransparency = 0.84 + 0.07 * math.sin(t * 0.9 + g.ph)
	end
	if self.sky.BackgroundTransparency < 1 then
		self.sky.BackgroundTransparency = math.min(1, self.sky.BackgroundTransparency + dt * 1.6)
	end
	local kind = self.kind
	if not kind then
		return
	end
	local aspect = h / w
	local s = h / 760
	for i = 1, kind.n do
		local m = self.motes[i]
		if lowFx then
			m.f.Visible = false
		else
			m.f.Visible = true
			m.x = (m.x + kind.vx * m.d * aspect * dt) % 1
			m.y = (m.y + kind.vy * m.d * dt) % 1
			local px = m.x + math.sin(t * 0.8 + m.ph) * kind.sway * aspect - self.lean * 0.04 * m.d * aspect
			local tw = kind.twinkle and (0.5 + 0.5 * math.sin(t * 2.2 + m.ph)) or 1
			m.f.Position = UDim2.fromScale(px, m.y)
			m.f.Size = UDim2.fromOffset(m.size * s * tw, m.size * s * tw)
			m.f.BackgroundTransparency = 0.35 + 0.25 * math.sin(t + m.ph)
		end
	end
end

return World
