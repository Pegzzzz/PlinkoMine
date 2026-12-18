-- Neon arcade UI: dark glossy panels with glowing edges, chunky rounded buttons,
-- bubbly font, crisp pixel sprites.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local C = Color3.fromRGB
local Style = {}

-- v0.13 fonts: chunky cartoon display face for buttons/titles, rounded heavy sans for body text
Style.Font = Enum.Font.FredokaOne -- legacy fallback
-- v0.17.4: blocky pixel look everywhere. Headlines use our own PICKAXE BLOCKS glyph atlas (Glyph.luau);
-- every other text uses Roblox's built-in Arcade pixel face (Roblox can't load custom font files).
Style.TitleFont = Font.fromEnum(Enum.Font.Arcade)
Style.BodyFont = Font.fromEnum(Enum.Font.Arcade)
Style.TitleMin = 15 -- base TextSize at/above which labels use the display face
Style.TextScale = 1.3 -- sizes in the code were picked for the old pixel font
-- old tiny pixel sprites that should stay crisp; everything else is high-res painted art
Style.PixelArt = {}

Style.Colors = {
	panel = C(34, 22, 72),
	panelLight = C(80, 50, 150),
	panelDark = C(16, 10, 36),
	slot = C(24, 16, 52),
	outline = C(8, 4, 22),
	neon = C(110, 240, 255),
	text = C(255, 255, 255),
	textDim = C(196, 186, 236),
	gold = C(255, 222, 40),
	gem = C(255, 70, 220),
	green = C(40, 214, 90),
	red = C(255, 60, 100),
	blue = C(40, 150, 255),
	grey = C(86, 80, 120),
	purple = C(170, 80, 255),
	orange = C(255, 140, 30),
	xp = C(120, 255, 80),
}

function Style.lighten(c, a)
	return c:Lerp(Color3.new(1, 1, 1), a)
end

function Style.darken(c, a)
	return c:Lerp(Color3.new(0, 0, 0), a)
end

function Style.make(class, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") and (props == nil or props.BorderSizePixel == nil) then
		o.BorderSizePixel = 0
	end
	local parent
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local make = Style.make

function Style.stroke(parent, thickness, color)
	return make("UIStroke", {
		Thickness = thickness or 2,
		Color = color or Style.Colors.outline,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function Style.corner(parent, r)
	return make("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = parent })
end

-- glossy top highlight
local function gloss(frame)
	return make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, C(225, 225, 235)),
			ColorSequenceKeypoint.new(1, C(160, 160, 180)),
		}),
		Parent = frame,
	})
end

-- kept for older call sites: returns a recolour function
function Style.bevel(frame, base)
	return function(c)
		frame.BackgroundColor3 = c
	end
end

-- dark panel with a glowing neon edge
function Style.panel(props)
	local edge = props.Edge or Style.Colors.neon
	props.Edge = nil
	props.BackgroundColor3 = props.BackgroundColor3 or Style.Colors.panel
	local f = make("Frame", props)
	Style.corner(f, 10)
	make("UIStroke", { Thickness = 3, Color = edge, Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(C(255, 255, 255), C(170, 160, 200)),
		Parent = f,
	})
	return f
end

-- sunken slot (a row inside a panel)
function Style.slot(props)
	props.BackgroundColor3 = props.BackgroundColor3 or Style.Colors.slot
	local f = make("Frame", props)
	Style.corner(f, 8)
	make("UIStroke", { Thickness = 1.5, Color = Style.Colors.panelLight, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	return f
end

function Style.label(props)
	props.BackgroundTransparency = 1
	local base = props.TextSize or 12
	if props.Font == nil and props.FontFace == nil then
		props.FontFace = base >= Style.TitleMin and Style.TitleFont or Style.BodyFont
	end
	props.TextColor3 = props.TextColor3 or Style.Colors.text
	props.TextStrokeTransparency = props.TextStrokeTransparency or 0.2
	props.TextStrokeColor3 = props.TextStrokeColor3 or Style.Colors.outline
	props.TextSize = math.floor(base * Style.TextScale)
	local lbl = make("TextLabel", props)
	-- never spill out of the box: shrink long text to fit (labels that grow with their text excluded)
	if not lbl.TextScaled and props.AutomaticSize == nil then
		Style.fitText(lbl, lbl.TextSize)
	end
	return lbl
end

-- shrink-to-fit with a max (and min) text size; reuses the label's constraint if it has one
function Style.fitText(lbl, maxSize, minSize)
	lbl.TextScaled = true
	local c = lbl:FindFirstChildOfClass("UITextSizeConstraint") or make("UITextSizeConstraint", { Parent = lbl })
	c.MaxTextSize = math.max(1, math.floor(maxSize or lbl.TextSize))
	c.MinTextSize = math.min(c.MaxTextSize, minSize or 6)
	return lbl
end

-- Chunky glossy button. Returns the TextButton and a recolour function.
function Style.button(props, onClick)
	local color = props.Color or Style.Colors.green
	props.Color = nil
	props.BackgroundColor3 = color
	props.AutoButtonColor = false
	props.FontFace = Style.TitleFont
	props.TextColor3 = props.TextColor3 or Style.Colors.text
	props.TextStrokeTransparency = 0.1
	props.TextStrokeColor3 = Style.Colors.outline
	props.TextSize = math.floor((props.TextSize or 12) * Style.TextScale)
	local b = make("TextButton", props)
	-- display face is wide: shrink to fit narrow buttons instead of overflowing
	if not b.TextScaled then
		b.TextScaled = true
		make("UITextSizeConstraint", { MaxTextSize = props.TextSize, Parent = b })
	end
	Style.corner(b, 8)
	Style.stroke(b, 2.5)
	gloss(b)
	local scale = make("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		scale.Scale = 0.9
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1.05 }):Play()
	end)
	b.Activated:Connect(function()
		if Style.onClick then
			Style.onClick()
		end
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b, function(c)
		b.BackgroundColor3 = c
	end
end

function Style.imageId(name)
	if type(name) == "string" and string.sub(name, 1, 13) == "rbxassetid://" then
		return name -- a direct asset id (store icons)
	end
	local id = Config.Images[name]
	if id and id ~= "" then
		return id
	end
	return nil
end

-- Pixel sprite. If the art isn't uploaded, draws a coloured square instead.
function Style.image(props, name, fallback)
	local id = Style.imageId(name)
	props.BackgroundTransparency = id and 1 or 0
	props.BackgroundColor3 = fallback or C(160, 160, 170)
	props.Image = id or ""
	props.ResampleMode = Style.PixelArt[name] and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
	local im = make("ImageLabel", props)
	return im
end

function Style.setImage(im, name, fallback)
	local id = Style.imageId(name)
	im.Image = id or ""
	im.BackgroundTransparency = id and 1 or 0
	if fallback then
		im.BackgroundColor3 = fallback
	end
end

-- Soft glow / ring texture (smooth, not pixelated). Invisible if not uploaded.
function Style.glow(props, color, name)
	local id = Style.imageId(name or "glow")
	props.BackgroundTransparency = 1
	props.Image = id or ""
	props.ImageColor3 = color or C(255, 255, 255)
	props.ResampleMode = Enum.ResamplerMode.Default
	return make("ImageLabel", props)
end

function Style.coin(props)
	return Style.image(props, "icon_coin", Style.Colors.gold)
end

function Style.gem(props)
	return Style.image(props, "icon_gem", Style.Colors.gem)
end

return Style
