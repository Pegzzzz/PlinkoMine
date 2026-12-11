-- Bright, bubbly Roblox-style UI: rounded panels, bold outlines, gradients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local C = Color3.fromRGB
local Style = {}

Style.Font = Enum.Font.FredokaOne

Style.Colors = {
	bgTop = C(70, 40, 150),
	bgBottom = C(14, 30, 70),
	panel = C(50, 36, 104),
	panelLight = C(86, 64, 170),
	panelDark = C(30, 22, 66),
	outline = C(14, 8, 32),
	text = C(255, 255, 255),
	textDim = C(190, 180, 235),
	gold = C(255, 205, 40),
	gem = C(255, 80, 200),
	green = C(70, 220, 90),
	red = C(255, 70, 80),
	blue = C(60, 160, 255),
	grey = C(100, 95, 130),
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
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function Style.corner(parent, px)
	return make("UICorner", { CornerRadius = UDim.new(0, px or 10), Parent = parent })
end

-- top-light / bottom-dark sheen on any frame
function Style.sheen(parent, amount)
	amount = amount or 0.25
	return make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1 - amount, 1 - amount, 1 - amount)),
		Parent = parent,
	})
end

function Style.panel(props)
	props.BackgroundColor3 = props.BackgroundColor3 or Style.Colors.panel
	local f = make("Frame", props)
	Style.corner(f, 12)
	Style.stroke(f, 3)
	Style.sheen(f, 0.2)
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

-- Chunky rounded button with a press bounce. Returns the TextButton and a recolor function.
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
	Style.corner(b, 10)
	Style.stroke(b, 3)
	Style.sheen(b, 0.3)
	local scale = make("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		scale.Scale = 0.92
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b, function(newColor)
		b.BackgroundColor3 = newColor
	end
end

-- Round coloured icon with a letter
function Style.icon(props, color, letter)
	props.BackgroundColor3 = color
	local f = make("Frame", props)
	Style.corner(f, 10)
	Style.stroke(f, 2.5)
	Style.sheen(f, 0.35)
	if letter then
		Style.label({ Size = UDim2.fromScale(1, 1), Text = letter, TextSize = 22, ZIndex = 2, Parent = f })
	end
	return f
end

local function imageIcon(props, name)
	local id = Config.Images[name]
	if id and id ~= "" then
		props.BackgroundTransparency = 1
		props.Image = id
		return make("ImageLabel", props)
	end
	return nil
end

function Style.coin(props)
	local im = imageIcon(props, "icon_coin")
	if im then
		return im
	end
	props.BackgroundColor3 = Style.Colors.gold
	local f = make("Frame", props)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	Style.stroke(f, 2.5, C(140, 80, 0))
	Style.sheen(f, 0.35)
	Style.label({ Size = UDim2.fromScale(1, 1), Text = "$", TextSize = 20, TextColor3 = C(255, 250, 200), Parent = f })
	return f
end

function Style.gem(props)
	local im = imageIcon(props, "icon_gem")
	if im then
		return im
	end
	props.BackgroundColor3 = Style.Colors.gem
	props.Rotation = 45
	local f = make("Frame", props)
	Style.corner(f, 4)
	Style.stroke(f, 2.5, C(100, 0, 70))
	Style.sheen(f, 0.35)
	return f
end

return Style
