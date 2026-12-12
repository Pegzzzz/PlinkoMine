-- v0.16 custom headline font: a pre-rendered glyph atlas (Bungee, SIL OFL) drawn as
-- image tiles, because Roblox can't load font files. White glyphs + baked outline,
-- tinted with ImageColor3 (or a top/bottom gradient).
--   local g = Glyph.label({ Parent = p, Position = ..., AnchorPoint = ..., Height = 40, MaxWidth = 400 })
--   g:set("BOSS DOWN!", color, color2)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Data = require(Shared.GlyphData)

local Glyph = {}
Glyph.__index = Glyph

function Glyph.supports(text)
	for _, cp in utf8.codes(string.upper(text)) do
		local ch = utf8.char(cp)
		if ch ~= " " and ch ~= "\n" and not Data.Glyphs[ch] then
			return false
		end
	end
	return true
end

function Glyph.label(props)
	local self = setmetatable({}, Glyph)
	self.height = props.Height or 32
	self.maxWidth = props.MaxWidth
	self.zIndex = props.ZIndex or 1
	self.frame = Instance.new("Frame")
	self.frame.Name = "Glyphs"
	self.frame.BackgroundTransparency = 1
	self.frame.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	self.frame.Position = props.Position or UDim2.fromScale(0.5, 0.5)
	self.frame.Size = UDim2.fromOffset(0, self.height)
	self.frame.ZIndex = self.zIndex
	self.frame.Parent = props.Parent
	self.tiles = {}
	self.text = nil
	return self
end

function Glyph:set(text, color, color2)
	text = string.upper(text or "")
	color = color or Color3.new(1, 1, 1)
	local img = Config.Images.font_bungee or ""
	local k = self.height / Data.H
	local x = 0
	local n = 0
	if text ~= self.text then
		self.text = text
		for _, cp in utf8.codes(text) do
			local ch = utf8.char(cp)
			local g = Data.Glyphs[ch]
			if g then
				n += 1
				local t = self.tiles[n]
				if not t then
					t = Instance.new("ImageLabel")
					t.BackgroundTransparency = 1
					t.ScaleType = Enum.ScaleType.Stretch
					t.ResampleMode = Enum.ResamplerMode.Default
					t.Parent = self.frame
					self.tiles[n] = t
				end
				t.Image = img
				t.ImageRectOffset = Vector2.new(g[1], g[2])
				t.ImageRectSize = Vector2.new(g[3], Data.H)
				t.Size = UDim2.fromOffset(math.ceil(g[3] * k), self.height)
				t.Position = UDim2.fromOffset(math.floor(x * k), 0)
				t.ZIndex = self.zIndex
				t.ImageTransparency = self.alpha or 0
				t.Visible = true
				x += g[4]
			else
				x += Data.Space
			end
		end
		for i = n + 1, #self.tiles do
			self.tiles[i].Visible = false
		end
		local w = (x + Data.Overhang) * k
		local scale = 1
		if self.maxWidth and w > self.maxWidth then
			scale = self.maxWidth / w
		end
		-- shrink by resizing tiles (UIScale would also scale siblings' strokes)
		if scale < 1 then
			for i = 1, n do
				local t = self.tiles[i]
				t.Size = UDim2.fromOffset(math.ceil(t.Size.X.Offset * scale), math.floor(self.height * scale))
				t.Position = UDim2.fromOffset(math.floor(t.Position.X.Offset * scale), math.floor(self.height * (1 - scale) / 2))
			end
		end
		self.frame.Size = UDim2.fromOffset(math.ceil(w * scale), self.height)
		self.count = n
	end
	self:color(color, color2)
	return self
end

function Glyph:color(color, color2)
	for i = 1, self.count or 0 do
		local t = self.tiles[i]
		local gr = t:FindFirstChildOfClass("UIGradient")
		if color2 then
			t.ImageColor3 = Color3.new(1, 1, 1)
			if not gr then
				gr = Instance.new("UIGradient")
				gr.Rotation = 90
				gr.Parent = t
			end
			gr.Color = ColorSequence.new(color, color2)
		else
			if gr then
				gr:Destroy()
			end
			t.ImageColor3 = color
		end
	end
end

function Glyph:fade(a)
	self.alpha = a
	for i = 1, self.count or 0 do
		self.tiles[i].ImageTransparency = a
	end
end

-- Mirror an existing TextLabel: whatever code sets .Text / .TextColor3 on it, the
-- headline font draws it (falls back to the label for unsupported characters).
function Glyph.attach(lbl, heightMul)
	local left = lbl.TextXAlignment == Enum.TextXAlignment.Left
	local g = Glyph.label({
		Parent = lbl,
		AnchorPoint = Vector2.new(left and 0 or 0.5, 0.5),
		Position = UDim2.fromScale(left and 0 or 0.5, 0.5),
		Height = math.floor(lbl.TextSize * (heightMul or 1.7)),
		ZIndex = lbl.ZIndex,
	})
	local strokes = {}
	for _, ch in lbl:GetChildren() do
		if ch:IsA("UIStroke") then
			table.insert(strokes, ch)
		end
	end
	local function maxWidth()
		local abs = lbl.AbsoluteSize
		local hOff = lbl.Size.Y.Offset
		if abs and abs.X > 0 and abs.Y > 0 and hOff > 0 and lbl.Size.Y.Scale == 0 then
			return math.floor(abs.X * hOff / abs.Y) -- AbsoluteSize includes every UIScale above: undo it
		end
		return lbl.Size.X.Offset > 0 and lbl.Size.X.Offset or nil
	end
	local function sync()
		g.maxWidth = maxWidth()
		local on = (Config.Images.font_bungee or "") ~= "" and lbl.Text ~= "" and Glyph.supports(lbl.Text)
		g.active = on
		g.frame.Visible = on
		lbl.TextTransparency = on and 1 or 0
		lbl.TextStrokeTransparency = on and 1 or 0.2
		for _, st in strokes do
			st.Enabled = not on
		end
		if on then
			g.text = nil
			g:set(lbl.Text, lbl.TextColor3)
		end
	end
	lbl:GetPropertyChangedSignal("Text"):Connect(sync)
	lbl:GetPropertyChangedSignal("TextColor3"):Connect(function()
		if g.active then
			g:color(lbl.TextColor3)
		end
	end)
	lbl:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if g.active and maxWidth() ~= g.maxWidth then
			sync()
		end
	end)
	sync()
	return g
end

function Glyph:setVisible(v)
	self.frame.Visible = v
end

return Glyph
