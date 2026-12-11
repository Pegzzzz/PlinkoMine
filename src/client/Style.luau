-- Blocky pixel UI: square stone panels with a 2px bevel, pixel font, crisp sprites.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local C = Color3.fromRGB
local Style = {}

Style.Font = Enum.Font.Arcade

Style.Colors = {
	panel = C(62, 62, 68),
	panelLight = C(104, 104, 112),
	panelDark = C(34, 34, 38),
	slot = C(46, 46, 52),
	outline = C(10, 10, 12),
	text = C(255, 255, 255),
	textDim = C(176, 176, 186),
	gold = C(255, 214, 60),
	gem = C(255, 90, 210),
	green = C(76, 176, 60),
	red = C(200, 50, 50),
	blue = C(60, 120, 210),
	grey = C(110, 110, 118),
	purple = C(150, 80, 220),
	xp = C(120, 230, 60),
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
		LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

-- 2px light edge on top/left, dark edge on bottom/right (classic block look).
-- Returns a function that recolours the bevel for a new base colour.
function Style.bevel(frame, base, px)
	px = px or 2
	local z = frame.ZIndex
	local hi = make("Frame", { Name = "BevelHi", Size = UDim2.new(1, 0, 0, px), BackgroundColor3 = Style.lighten(base, 0.3), ZIndex = z, Parent = frame })
	local hiL = make("Frame", { Name = "BevelHiL", Size = UDim2.new(0, px, 1, 0), BackgroundColor3 = Style.lighten(base, 0.3), ZIndex = z, Parent = frame })
	local lo = make("Frame", { Name = "BevelLo", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, px), BackgroundColor3 = Style.darken(base, 0.4), ZIndex = z, Parent = frame })
	local loR = make("Frame", { Name = "BevelLoR", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, px, 1, 0), BackgroundColor3 = Style.darken(base, 0.4), ZIndex = z, Parent = frame })
	return function(c)
		frame.BackgroundColor3 = c
		hi.BackgroundColor3 = Style.lighten(c, 0.3)
		hiL.BackgroundColor3 = Style.lighten(c, 0.3)
		lo.BackgroundColor3 = Style.darken(c, 0.4)
		loR.BackgroundColor3 = Style.darken(c, 0.4)
	end
end

function Style.panel(props)
	props.BackgroundColor3 = props.BackgroundColor3 or Style.Colors.panel
	local f = make("Frame", props)
	Style.stroke(f, 2)
	Style.bevel(f, props.BackgroundColor3, 3)
	return f
end

-- sunken slot (like an inventory square)
function Style.slot(props)
	props.BackgroundColor3 = props.BackgroundColor3 or Style.Colors.slot
	local f = make("Frame", props)
	local base = props.BackgroundColor3
	make("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Style.darken(base, 0.5), ZIndex = f.ZIndex, Parent = f })
	make("Frame", { Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Style.darken(base, 0.5), ZIndex = f.ZIndex, Parent = f })
	make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Style.lighten(base, 0.18), ZIndex = f.ZIndex, Parent = f })
	make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Style.lighten(base, 0.18), ZIndex = f.ZIndex, Parent = f })
	return f
end

function Style.label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Style.Font
	props.TextColor3 = props.TextColor3 or Style.Colors.text
	props.TextStrokeTransparency = props.TextStrokeTransparency or 0.35
	props.TextStrokeColor3 = props.TextStrokeColor3 or Style.Colors.outline
	props.TextSize = props.TextSize or 12
	return make("TextLabel", props)
end

-- Blocky button. Returns the TextButton and a recolour function.
function Style.button(props, onClick)
	local color = props.Color or Style.Colors.green
	props.Color = nil
	props.BackgroundColor3 = color
	props.AutoButtonColor = false
	props.Font = Style.Font
	props.TextColor3 = props.TextColor3 or Style.Colors.text
	props.TextStrokeTransparency = 0.35
	props.TextStrokeColor3 = Style.Colors.outline
	props.TextSize = props.TextSize or 12
	local b = make("TextButton", props)
	Style.stroke(b, 2)
	local recolor = Style.bevel(b, color, 2)
	local scale = make("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		scale.Scale = 0.93
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b, recolor
end

function Style.imageId(name)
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
	props.ResampleMode = Enum.ResamplerMode.Pixelated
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

function Style.coin(props)
	return Style.image(props, "icon_coin", Style.Colors.gold)
end

function Style.gem(props)
	return Style.image(props, "icon_gem", Style.Colors.gem)
end

return Style
