-- Mining rig UI: dark gunmetal panels with thin edges and muted accents; our 3D rendered sprites.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Anim = require(Shared:WaitForChild("Anim"))

local C = Color3.fromRGB
local Style = {}

-- v0.13 fonts: chunky cartoon display face for buttons/titles, rounded heavy sans for body text
Style.Font = Enum.Font.FredokaOne -- legacy fallback
-- v0.17.4: blocky pixel look everywhere. Headlines use our own PICKAXE BLOCKS glyph atlas (Glyph.luau);
-- every other text uses Roblox's built-in Arcade pixel face (Roblox can't load custom font files).
Style.TitleFont = Font.fromEnum(Enum.Font.Arcade)
Style.BodyFont = Font.fromEnum(Enum.Font.Arcade)
Style.TitleMin = 15 -- base TextSize at/above which labels use the display face
-- PHONES: everything is drawn at about half size there, so small text may grow to fill its box
local cam = workspace.CurrentCamera
Style.Boost = (cam and cam.ViewportSize.Y > 0 and cam.ViewportSize.Y < 520) and 1.45 or 1
Style.TextScale = 1.3 -- sizes in the code were picked for the old pixel font
-- old tiny pixel sprites that should stay crisp; everything else is high-res painted art
Style.PixelArt = {}

-- v0.19: gunmetal panels, muted accents (was purple neon)
Style.Colors = {
	panel = C(30, 31, 38),
	panelLight = C(76, 80, 94),
	panelDark = C(15, 16, 20),
	slot = C(21, 22, 28),
	outline = C(6, 6, 9),
	neon = C(128, 194, 216),
	text = C(255, 255, 255),
	textDim = C(178, 182, 194),
	gold = C(242, 188, 72),
	gem = C(228, 104, 196),
	green = C(54, 150, 82),
	red = C(212, 66, 70),
	blue = C(56, 116, 184),
	grey = C(74, 78, 90),
	purple = C(122, 92, 190),
	orange = C(222, 130, 52),
	xp = C(150, 212, 104),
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
	Style.corner(f, 6)
	make("UIStroke", { Thickness = 1.5, Color = edge:Lerp(Style.Colors.panelLight, 0.5), Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(C(255, 255, 255), C(176, 176, 184)),
		Parent = f,
	})
	return f
end

-- sunken slot (a row inside a panel)
function Style.slot(props)
	props.BackgroundColor3 = props.BackgroundColor3 or Style.Colors.slot
	local f = make("Frame", props)
	Style.corner(f, 5)
	make("UIStroke", { Thickness = 1, Color = Style.Colors.panelLight, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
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
-- The minimum must stay 1: Roblox does NOT shrink it with UIScale, so a bigger minimum on a phone means
-- the text no longer fits, wraps, and its last words (the levels!) disappear.
function Style.fitText(lbl, maxSize)
	lbl.TextScaled = true
	local c = lbl:FindFirstChildOfClass("UITextSizeConstraint") or make("UITextSizeConstraint", { Parent = lbl })
	c.MaxTextSize = math.max(1, math.floor((maxSize or lbl.TextSize) * Style.Boost))
	c.MinTextSize = 1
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
		make("UITextSizeConstraint", { MaxTextSize = math.floor(props.TextSize * Style.Boost), Parent = b })
	end
	Style.corner(b, 5)
	Style.stroke(b, 1.5)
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

-- v0.19: animated sprite sheets (Anim.luau, rendered with tools/art3d). Every picture in the
-- game goes through Style.image / Style.setImage, so buttons, pets, ores and bosses all move.
local V0 = Vector2.new(0, 0)
local FPS = 12
-- how each family moves. loop = cells played while idle, blink = cell shown now and then,
-- rest = seconds to pause on the first cell between loops, others = one-shot moves (Style.play)
local MOVES = {
	{ "^boss_", { loop = { 0, 6 }, blink = 7, hurt = { 8, 9 }, attack = { 10, 15 }, fps = 9 } },
	{ "^golem", { loop = { 0, 6 }, blink = 7, hurt = { 8, 9 }, attack = { 10, 15 }, fps = 9 } },
	{ "^rig", { loop = { 0, 4 }, blink = 5, spit = { 6, 7 }, fps = 8 } },
	{ "^cart_", { loop = { 0, 5 }, gulp = { 6, 7 }, fps = 8 } },
	{ "^pet_", { loop = { 0, 6 }, blink = 7, fps = 9 } },
	{ "^critter_", { loop = { 0, 6 }, blink = 7, fps = 10 } },
	{ "^lucky_star", { loop = { 0, 6 }, blink = 7 } },
	{ "^ore_", { rest = { 1.5, 5 }, fps = 10 } },
	{ "^pick_", { rest = { 1, 3 } } },
	{ "^icon_", { rest = { 3, 9 } } },
	{ "^skill_", { rest = { 2, 6 } } },
	{ "^relic_", { rest = { 1.5, 5 } } },
	{ "^crate_", { rest = { 1, 4 } } },
	{ "^egg_", { rest = { 0.8, 3 } } },
}
local moveCache = {}
local function movesFor(name)
	local m = moveCache[name]
	if m == nil then
		m = {}
		for _, r in MOVES do
			if string.find(name, r[1]) then
				m = r[2]
				break
			end
		end
		moveCache[name] = m
	end
	return m
end

local live = {} -- ImageLabel -> animation state

-- the sheets needed from the first second load first
task.spawn(function()
	local ids = {}
	for _, name in { "ore_stone", "pick_wooden", "cart_wood", "rig", "icon_coin", "icon_store", "boss_2" } do
		local a = Anim.Sprites[name]
		local id = a and Anim.Sheets[a[1]]
		if id then
			table.insert(ids, id)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(ids)
	end)
end)

function Style.sprite(name)
	local a = Anim.Sprites[name]
	if a and Anim.Sheets[a[1]] then
		return a
	end
	return nil
end

function Style.imageId(name)
	if type(name) == "string" and string.sub(name, 1, 13) == "rbxassetid://" then
		return name -- a direct asset id (store icons)
	end
	local a = Style.sprite(name)
	if a then
		return Anim.Sheets[a[1]]
	end
	local id = Config.Images[name]
	if id and id ~= "" then
		return id
	end
	return nil
end

local function showCell(im, st, c)
	if st.cell == c then
		return
	end
	st.cell = c
	local a = st.a
	local k = a[4] + c
	im.ImageRectOffset = Vector2.new((k % a[3]) * a[2], math.floor(k / a[3]) * a[2])
end

-- starts (or stops) the animation of one picture
function Style.animate(im, name)
	local a = Style.sprite(name)
	local st = live[im]
	if not a then
		if st then
			live[im] = nil
			im.ImageRectOffset = V0
			im.ImageRectSize = V0
		end
		return
	end
	if st and st.name == name then
		return
	end
	local m = movesFor(name)
	local fps = m.fps or FPS
	st = { name = name, a = a, m = m, fps = fps, first = 0, last = a[5] - 1, t = 0, wait = 0 }
	if m.loop then
		st.first, st.last = m.loop[1], math.min(m.loop[2], a[5] - 1)
	end
	-- everyone starts at a different moment so the screen never moves in lockstep
	if m.rest then
		st.wait = math.random() * m.rest[2]
	else
		st.t = math.random() * (st.last - st.first + 1) / fps
	end
	st.blinkAt = 1 + math.random() * 4
	im.ImageRectSize = Vector2.new(a[2], a[2])
	showCell(im, st, st.first)
	live[im] = st
end

-- plays a one-shot move ("hurt", "attack", "gulp", "spit"), then goes back to idling
function Style.play(im, move)
	local st = live[im]
	local r = st and st.m[move]
	if not r or r[2] >= st.a[5] then
		return false
	end
	-- a hit never interrupts a bigger move
	if st.once and st.onceName == "attack" and move ~= "attack" then
		return false
	end
	st.once, st.onceName, st.onceT = r, move, 0
	showCell(im, st, r[1])
	return true
end

-- called every frame by the main loop
local acc, sweep = 0, 0
function Style.step(dt, lowFx)
	acc += dt
	local tick = lowFx and 1 / 6 or 1 / 15
	if acc < tick then
		return
	end
	local d = acc
	acc = 0
	sweep += d
	local clean = sweep > 2
	if clean then
		sweep = 0
	end
	for im, st in live do
		if clean and im.Parent == nil then
			live[im] = nil -- destroyed
		elseif st.once then
			st.onceT += d
			local c = st.once[1] + math.floor(st.onceT * (st.onceName == "attack" and 9 or 10))
			if c > st.once[2] then
				st.once = nil
				st.t = 0
				showCell(im, st, st.first)
			else
				showCell(im, st, c)
			end
		elseif st.last > st.first then
			if st.wait > 0 then
				st.wait -= d
			else
				st.t += d
				local n = st.last - st.first + 1
				local c = math.floor(st.t * st.fps)
				local rest = st.m.rest
				if rest and c >= n then
					st.t = 0
					st.wait = rest[1] + math.random() * (rest[2] - rest[1])
					c = 0
				end
				if st.m.blink then
					st.blinkAt -= d
					if st.blinkAt < -0.12 then
						st.blinkAt = 1.5 + math.random() * 4
					end
				end
				showCell(im, st, (st.m.blink and st.blinkAt <= 0) and st.m.blink or st.first + c % n)
			end
		end
	end
end

-- Sprite. If the art isn't uploaded, draws a coloured square instead.
function Style.image(props, name, fallback)
	local id = Style.imageId(name)
	props.BackgroundTransparency = id and 1 or 0
	props.BackgroundColor3 = fallback or C(160, 160, 170)
	props.Image = id or ""
	props.ResampleMode = Style.PixelArt[name] and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
	local im = make("ImageLabel", props)
	Style.animate(im, name)
	return im
end

function Style.setImage(im, name, fallback)
	local st = live[im]
	if st and st.name == name then
		return -- already showing (and animating) this one
	end
	local id = Style.imageId(name)
	im.Image = id or ""
	im.BackgroundTransparency = id and 1 or 0
	if fallback then
		im.BackgroundColor3 = fallback
	end
	Style.animate(im, name)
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
