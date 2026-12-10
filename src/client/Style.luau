-- Pixel-art look: hard edges, chunky outlines, Arcade font.
local TweenService = game:GetService("TweenService")

local C = Color3.fromRGB
local Style = {}

Style.Font = Enum.Font.Arcade

Style.Colors = {
	bgTop = C(38, 22, 66),
	bgBottom = C(10, 8, 20),
	panel = C(42, 33, 64),
	panelLight = C(62, 49, 92),
	panelDark = C(28, 22, 44),
	outline = C(10, 8, 18),
	text = C(244, 236, 216),
	textDim = C(160, 150, 190),
	gold = C(255, 206, 60),
	gem = C(255, 92, 186),
	green = C(84, 214, 92),
	red = C(224, 72, 60),
	blue = C(90, 170, 255),
	grey = C(90, 84, 110),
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
		Thickness = thickness or 3,
		Color = color or Style.Colors.outline,
		LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

-- Bevelled pixel panel
function Style.panel(props)
	local color = props.BackgroundColor3 or Style.Colors.panel
	props.BackgroundColor3 = color
	local f = make("Frame", props)
	Style.stroke(f, 3)
	make("Frame", { Name = "Hl", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Style.lighten(color, 0.18), Parent = f })
	make("Frame", {
		Name = "Sh",
		Position = UDim2.new(0, 0, 1, -3),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Style.darken(color, 0.3),
		Parent = f,
	})
	return f
end

function Style.label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Style.Font
	props.TextColor3 = props.TextColor3 or Style.Colors.text
	props.TextStrokeTransparency = props.TextStrokeTransparency or 0
	props.TextStrokeColor3 = props.TextStrokeColor3 or Style.Colors.outline
	props.TextSize = props.TextSize or 18
	return make("TextLabel", props)
end

-- Chunky button with a press bounce. Returns the TextButton.
function Style.button(props, onClick)
	local color = props.Color or Style.Colors.green
	props.Color = nil
	props.BackgroundColor3 = color
	props.AutoButtonColor = false
	props.Font = Style.Font
	props.TextColor3 = props.TextColor3 or Style.Colors.text
	props.TextStrokeTransparency = 0
	props.TextStrokeColor3 = Style.Colors.outline
	props.TextSize = props.TextSize or 18
	local b = make("TextButton", props)
	Style.stroke(b, 3)
	local hl = make("Frame", { Name = "Hl", Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Style.lighten(color, 0.3), Parent = b })
	local sh = make("Frame", {
		Name = "Sh",
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = Style.darken(color, 0.35),
		Parent = b,
	})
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
	return b, function(newColor)
		b.BackgroundColor3 = newColor
		hl.BackgroundColor3 = Style.lighten(newColor, 0.3)
		sh.BackgroundColor3 = Style.darken(newColor, 0.35)
	end
end

-- Little pixel icon: coloured square with bevel and a letter
function Style.icon(props, color, letter)
	props.BackgroundColor3 = color
	local f = make("Frame", props)
	Style.stroke(f, 2)
	make("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Style.lighten(color, 0.35), Parent = f })
	make("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Style.lighten(color, 0.35), Parent = f })
	make("Frame", { Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Style.darken(color, 0.35), Parent = f })
	make("Frame", { Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Style.darken(color, 0.35), Parent = f })
	if letter then
		Style.label({ Size = UDim2.fromScale(1, 1), Text = letter, TextSize = 20, ZIndex = 2, Parent = f })
	end
	return f
end

-- Pixel coin
function Style.coin(props)
	props.BackgroundTransparency = 1
	local f = make("Frame", props)
	local g = Style.Colors.gold
	make("Frame", { Position = UDim2.fromScale(0.2, 0), Size = UDim2.fromScale(0.6, 1), BackgroundColor3 = Style.darken(g, 0.3), Parent = f })
	make("Frame", { Position = UDim2.fromScale(0, 0.2), Size = UDim2.fromScale(1, 0.6), BackgroundColor3 = Style.darken(g, 0.3), Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.2, 0.12), Size = UDim2.fromScale(0.6, 0.76), BackgroundColor3 = g, Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.12, 0.2), Size = UDim2.fromScale(0.76, 0.6), BackgroundColor3 = g, Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.3, 0.25), Size = UDim2.fromScale(0.15, 0.3), BackgroundColor3 = Style.lighten(g, 0.6), Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.45, 0.3), Size = UDim2.fromScale(0.12, 0.4), BackgroundColor3 = Style.darken(g, 0.25), Parent = f })
	return f
end

-- Pixel gem
function Style.gem(props)
	props.BackgroundTransparency = 1
	local f = make("Frame", props)
	local g = Style.Colors.gem
	make("Frame", { Position = UDim2.fromScale(0.25, 0), Size = UDim2.fromScale(0.5, 0.25), BackgroundColor3 = Style.lighten(g, 0.3), Parent = f })
	make("Frame", { Position = UDim2.fromScale(0, 0.25), Size = UDim2.fromScale(1, 0.25), BackgroundColor3 = g, Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.12, 0.5), Size = UDim2.fromScale(0.76, 0.25), BackgroundColor3 = Style.darken(g, 0.15), Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.3, 0.75), Size = UDim2.fromScale(0.4, 0.25), BackgroundColor3 = Style.darken(g, 0.35), Parent = f })
	make("Frame", { Position = UDim2.fromScale(0.3, 0.05), Size = UDim2.fromScale(0.15, 0.15), BackgroundColor3 = C(255, 255, 255), Parent = f })
	return f
end

return Style
