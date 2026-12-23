-- Noodle Hub: Siege A Kingdom
-- Redesigned GUI v2.0
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer
local KEY_URL = "https://raw.githubusercontent.com/Noodlenotreal090/noodle-hub-egg/main/keys.txt"

local CFG = {
	MoveDelay = 0.15,
	AttackDelay = 0.15,
	AfkEvery = 40,
	PromptRange = 14,
	BuildEvery = 1.2,
	ArmyEvery = 3,
}

local flags = {
	afk = false, giftEsp = false, collect = false, campEsp = false,
	prompts = false, build = false, army = false, attack = false,
}
local scanCaches = {}
local espTags = {}
local buildChoice = "Barracks"
local firesignalFn = nil
pcall(function() firesignalFn = firesignal end)

local setFeature, setStatus

-- ===== KEYS =====
local keys = {}
pcall(function()
	local txt = tostring(game:HttpGet(KEY_URL))
	for line in txt:gmatch("[^\r\n]+") do
		if line:match("^[A-Z0-9%-]+$") then
			keys[line] = true
		end
	end
end)

local function checkKey(text)
	return keys[(text or ""):upper():gsub("%s", "")] == true
end

-- ===== HELPERS =====
local function getChar()
	local c = LP.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		return c, hrp, hum
	end
end

local function walkTo(pos, timeout, isActive)
	local _, hrp, hum = getChar()
	if not hrp or not hum then return false end
	local t0 = os.clock()
	while isActive() and os.clock() - t0 < (timeout or 15) do
		local _, h2, hu2 = getChar()
		if not h2 then return false end
		local flat = Vector3.new(pos.X, h2.Position.Y, pos.Z)
		if (h2.Position - flat).Magnitude <= 4 then
			return true
		end
		hu2:MoveTo(flat)
		task.wait(CFG.MoveDelay)
	end
	return false
end

local function anyActive()
	for _, v in pairs(flags) do
		if v then return true end
	end
	return false
end

local function scanNamed(keyword)
	local c = scanCaches[keyword]
	if c and os.clock() - c.at < 2 then return c.list end
	local out, seen = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model")) and d.Name:lower():find(keyword:lower()) then
			local part = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true)
			if part and not seen[part] then
				seen[part] = true
				table.insert(out, { part = part, obj = d })
			end
		end
	end
	scanCaches[keyword] = { list = out, at = os.clock() }
	return out
end

local function getGui(path)
	local pg = LP:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local node = pg
	for part in string.gmatch(path, "[^%.]+") do
		node = node and node:FindFirstChild(part)
		if not node then return nil end
	end
	return node
end

local function press(btn)
	if not btn or not firesignalFn then return false end
	pcall(function() firesignalFn(btn.Activated) end)
	return true
end

-- ===== THEME =====
local Theme = {
	bg = Color3.fromRGB(15, 15, 19),
	panel = Color3.fromRGB(22, 22, 28),
	card = Color3.fromRGB(30, 30, 38),
	cardHover = Color3.fromRGB(40, 40, 52),
	stroke = Color3.fromRGB(52, 52, 68),
	text = Color3.fromRGB(240, 240, 246),
	dim = Color3.fromRGB(148, 148, 166),
	accent = Color3.fromRGB(124, 92, 255),
	accent2 = Color3.fromRGB(64, 140, 255),
	off = Color3.fromRGB(52, 52, 66),
}

local function inst(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end

local function addCorner(o, r)
	r = r or 10
	local c = Instance.new("UICorner")
	c.CornerRadius = (r >= 999) and UDim.new(1, 0) or UDim.new(0, r)
	c.Parent = o
	return c
end

local function addStroke(o, color, thickness, trans)
	return inst("UIStroke", {
		Color = color or Theme.stroke,
		Thickness = thickness or 1,
		Transparency = trans or 0.35,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

local function addGradient(o, c1, c2, rot)
	return inst("UIGradient", {
		Color = ColorSequence.new(c1, c2),
		Rotation = rot or 90,
	}, o)
end

local function tween(o, time, props, style)
	local info = TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local t = TweenService:Create(o, info, props)
	t:Play()
	return t
end

local gui = inst("ScreenGui", {
	Name = "NoodleHubSiege",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	IgnoreGuiInset = false,
}, nil)
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then
	gui.Parent = LP:WaitForChild("PlayerGui")
end

local order = 0
local function nextOrder()
	order = order + 1
	return order
end

-- ===== KEY SCREEN =====
local keyScreen = inst("Frame", {
	Size = UDim2.fromOffset(320, 224),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Theme.panel,
	BorderSizePixel = 0,
}, gui)
addCorner(keyScreen, 16)
addStroke(keyScreen)
addGradient(keyScreen, Color3.fromRGB(26, 26, 34), Color3.fromRGB(17, 17, 22), 90)
local keyScale = inst("UIScale", { Scale = 1 }, keyScreen)

inst("TextLabel", {
	Size = UDim2.new(1, -36, 0, 30), Position = UDim2.fromOffset(18, 20),
	BackgroundTransparency = 1, Text = "Noodle Hub", TextColor3 = Theme.text,
	Font = Enum.Font.GothamBold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
}, keyScreen)

local keyAccent = inst("Frame", {
	Size = UDim2.fromOffset(46, 3), Position = UDim2.fromOffset(18, 54),
	BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
}, keyScreen)
addCorner(keyAccent, 999)
addGradient(keyAccent, Theme.accent, Theme.accent2, 0)

inst("TextLabel", {
	Size = UDim2.new(1, -36, 0, 18), Position = UDim2.fromOffset(18, 70),
	BackgroundTransparency = 1, Text = "Enter your key to unlock", TextColor3 = Theme.dim,
	Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
}, keyScreen)

local keyBox = inst("TextBox", {
	Size = UDim2.new(1, -36, 0, 38), Position = UDim2.fromOffset(18, 98),
	BackgroundColor3 = Color3.fromRGB(34, 34, 44), BorderSizePixel = 0,
	PlaceholderText = "Key here", PlaceholderColor3 = Color3.fromRGB(110, 110, 128),
	Text = "", ClearTextOnFocus = false, TextColor3 = Theme.text,
	Font = Enum.Font.Gotham, TextSize = 14,
}, keyScreen)
addCorner(keyBox, 10)
addStroke(keyBox, Theme.stroke, 1, 0.5)
inst("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, keyBox)

local keyMsg = inst("TextLabel", {
	Size = UDim2.new(1, -36, 0, 16), Position = UDim2.fromOffset(18, 142),
	BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(240, 110, 110),
	Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
}, keyScreen)

local keyBtn = inst("TextButton", {
	Size = UDim2.new(1, -36, 0, 40), Position = UDim2.fromOffset(18, 164),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0,
	Text = "Unlock", TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 15,
	AutoButtonColor = false,
}, keyScreen)
addCorner(keyBtn, 12)
addGradient(keyBtn, Theme.accent, Theme.accent2, 0)

-- ===== FLOATING BUTTON =====
local fab = inst("TextButton", {
	Size = UDim2.fromOffset(124, 44), Position = UDim2.new(1, -144, 1, -112),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0,
	Text = "Noodle Hub", TextColor3 = Theme.text, Font = Enum.Font.GothamBold,
	TextSize = 14, Visible = false, AutoButtonColor = false,
}, gui)
addCorner(fab, 999)
addGradient(fab, Theme.accent, Theme.accent2, 0)
inst("UIShadow", { BlurRadius = 14, Spread = 2, Offset = Vector2.new(0, 4), Color = Color3.new(0, 0, 0), Transparency = 0.55, Parent = fab })

-- ===== WINDOW =====
local WIN_W, WIN_H = 560, 400
local window = inst("Frame", {
	Name = "Window",
	Size = UDim2.fromOffset(WIN_W, WIN_H),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Theme.panel,
	BorderSizePixel = 0,
	Visible = false,
	ClipsDescendants = true,
}, gui)
addCorner(window, 16)
addStroke(window)
addGradient(window, Color3.fromRGB(25, 25, 32), Color3.fromRGB(16, 16, 21), 90)
local winScale = inst("UIScale", { Scale = 1 }, window)

local titleBar = inst("Frame", {
	Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Active = true,
}, window)

local titleDot = inst("Frame", {
	Size = UDim2.fromOffset(9, 9), Position = UDim2.fromOffset(18, 19),
	BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
}, titleBar)
addCorner(titleDot, 999)
addGradient(titleDot, Theme.accent, Theme.accent2, 45)

inst("TextLabel", {
	Size = UDim2.fromOffset(140, 24), Position = UDim2.fromOffset(34, 11),
	BackgroundTransparency = 1, Text = "Noodle Hub", TextColor3 = Theme.text,
	Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar).Name = "Title"

local verLabel = inst("TextLabel", {
	Size = UDim2.fromOffset(40, 16), Position = UDim2.fromOffset(150, 16),
	BackgroundTransparency = 1, Text = "v2.0", TextColor3 = Theme.dim,
	Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local function makeWinBtn(text, xpos)
	local b = inst("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, xpos, 0, 9),
		BackgroundColor3 = Theme.card, BorderSizePixel = 0, Text = text, TextColor3 = Theme.dim,
		Font = Enum.Font.GothamBold, TextSize = 15, AutoButtonColor = false,
	}, titleBar)
	addCorner(b, 8)
	b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = Theme.cardHover, TextColor3 = Theme.text }) end)
	b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = Theme.card, TextColor3 = Theme.dim }) end)
	return b
end

local minBtn = makeWinBtn("-", -38)
local closeBtn = makeWinBtn("x", -70)

-- sidebar
local sidebar = inst("Frame", {
	Size = UDim2.fromOffset(136, 1), Position = UDim2.fromOffset(8, 50),
	BackgroundTransparency = 1,
	Size = UDim2.new(0, 136, 1, -58),
}, window)
inst("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

-- content host
local contentHost = inst("Frame", {
	Size = UDim2.new(1, -152, 1, -62), Position = UDim2.fromOffset(150, 50),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
}, window)

-- status bar
local statusDot = inst("Frame", {
	Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(152, 0), AnchorPoint = Vector2.new(0, 0.5),
	BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
}, nil)
statusDot.Parent = window
local statusLabel = inst("TextLabel", {
	BackgroundTransparency = 1, Text = "Idle", TextColor3 = Theme.dim, Font = Enum.Font.Gotham,
	TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -190, 0, 16),
	Position = UDim2.new(0, 164, 1, -20),
}, window)
statusDot.Position = UDim2.new(0, 152, 1, -12)

setStatus = function(text)
	statusLabel.Text = text
end

local statusRunning = false
local function updateStatusDot()
	local on = anyActive()
	if on ~= statusRunning then
		statusRunning = on
		tween(statusDot, 0.2, { BackgroundColor3 = on and Color3.fromRGB(80, 220, 140) or Theme.accent })
	end
end

-- ===== COMPONENTS =====
local toggleSet = {}

local function addSection(parent, text)
	local l = inst("TextLabel", {
		Size = UDim2.new(1, -8, 0, 20), LayoutOrder = nextOrder(),
		BackgroundTransparency = 1, Text = string.upper(text), TextColor3 = Theme.dim,
		Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	return l
end

local function addToggle(parent, id, title, desc, initial, onChange)
	local row = inst("Frame", {
		Size = UDim2.new(1, -8, 0, 58), LayoutOrder = nextOrder(),
		BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, parent)
	addCorner(row, 12)

	inst("TextLabel", {
		Size = UDim2.new(1, -74, 0, 19), Position = UDim2.fromOffset(14, 9),
		BackgroundTransparency = 1, Text = title, TextColor3 = Theme.text,
		Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	inst("TextLabel", {
		Size = UDim2.new(1, -74, 0, 16), Position = UDim2.fromOffset(14, 29),
		BackgroundTransparency = 1, Text = desc, TextColor3 = Theme.dim,
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)

	local sw = inst("TextButton", {
		Size = UDim2.fromOffset(42, 22), Position = UDim2.new(1, -56, 0.5, -11),
		BackgroundColor3 = Theme.off, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
	}, row)
	addCorner(sw, 999)

	local knob = inst("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 3, 0.5, -8),
		BackgroundColor3 = Color3.fromRGB(240, 240, 246), BorderSizePixel = 0,
	}, sw)
	addCorner(knob, 999)

	local state = initial and true or false
	local function render(animate)
		local onPos = UDim2.new(1, -19, 0.5, -8)
		local offPos = UDim2.new(0, 3, 0.5, -8)
		local color = state and Theme.accent or Theme.off
		if animate then
			tween(sw, 0.18, { BackgroundColor3 = color })
			tween(knob, 0.18, { Position = state and onPos or offPos })
		else
			sw.BackgroundColor3 = color
			knob.Position = state and onPos or offPos
		end
	end
	render(false)

	sw.Activated:Connect(function()
		state = not state
		render(true)
		if onChange then onChange(state) end
	end)

	toggleSet[id] = function(v)
		state = v and true or false
		render(true)
	end
	return row
end

local function addSlider(parent, title, min, max, value, step, suffix, onChange)
	local row = inst("Frame", {
		Size = UDim2.new(1, -8, 0, 66), LayoutOrder = nextOrder(),
		BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, parent)
	addCorner(row, 12)

	inst("TextLabel", {
		Size = UDim2.new(1, -110, 0, 18), Position = UDim2.fromOffset(14, 10),
		BackgroundTransparency = 1, Text = title, TextColor3 = Theme.text,
		Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local valLabel = inst("TextLabel", {
		Size = UDim2.fromOffset(86, 18), Position = UDim2.new(1, -100, 0, 10),
		BackgroundTransparency = 1, Text = tostring(value) .. suffix, TextColor3 = Theme.accent,
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
	}, row)

	local track = inst("TextButton", {
		Size = UDim2.new(1, -28, 0, 14), Position = UDim2.fromOffset(14, 38),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, row)

	local rail = inst("Frame", {
		Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3),
		BackgroundColor3 = Theme.off, BorderSizePixel = 0,
	}, track)
	addCorner(rail, 999)

	local fill = inst("Frame", {
		Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
	}, rail)
	addCorner(fill, 999)
	addGradient(fill, Theme.accent, Theme.accent2, 0)

	local handle = inst("Frame", {
		Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 0, 0.5, -7),
		BackgroundColor3 = Color3.fromRGB(240, 240, 246), BorderSizePixel = 0, ZIndex = 3,
	}, track)
	addCorner(handle, 999)
	addStroke(handle, Theme.accent, 2, 0)

	local state = value

	local function render()
		local t = 0
		if max > min then t = (state - min) / (max - min) end
		t = math.clamp(t, 0, 1)
		fill.Size = UDim2.new(t, 0, 1, 0)
		handle.Position = UDim2.new(t, 0, 0.5, -7)
		local txt = state
		if step and step < 1 then txt = string.format("%.2f", state) elseif step and step < 0.01 then txt = string.format("%.2f", state) end
		valLabel.Text = tostring(txt) .. (suffix or "")
	end

	local function setFromX(px)
		local absPos = track.AbsolutePosition
		local absSize = track.AbsoluteSize
		if absSize.X <= 0 then return end
		local rel = math.clamp((px - absPos.X) / absSize.X, 0, 1)
		local raw = min + rel * (max - min)
		if step and step > 0 then
			raw = math.floor(raw / step + 0.5) * step
		end
		state = math.clamp(math.floor(raw * 1000 + 0.5) / 1000, min, max)
		render()
		if onChange then onChange(state) end
	end

	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	render()
	return row
end

local function addDropdown(parent, title, desc, options, value, onChange)
	local baseH = 58
	local optH = 30
	local row = inst("Frame", {
		Size = UDim2.new(1, -8, 0, baseH), LayoutOrder = nextOrder(),
		BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, parent)
	addCorner(row, 12)

	inst("TextLabel", {
		Size = UDim2.new(1, -160, 0, 19), Position = UDim2.fromOffset(14, 9),
		BackgroundTransparency = 1, Text = title, TextColor3 = Theme.text,
		Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	inst("TextLabel", {
		Size = UDim2.new(1, -160, 0, 16), Position = UDim2.fromOffset(14, 29),
		BackgroundTransparency = 1, Text = desc, TextColor3 = Theme.dim,
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)

	local current = value or options[1]
	local open = false

	local btn = inst("TextButton", {
		Size = UDim2.fromOffset(126, 32), Position = UDim2.new(1, -140, 0, 13),
		BackgroundColor3 = Color3.fromRGB(40, 40, 52), BorderSizePixel = 0,
		Text = current .. "  v", TextColor3 = Theme.text, Font = Enum.Font.GothamBold,
		TextSize = 12, AutoButtonColor = false,
	}, row)
	addCorner(btn, 8)
	addStroke(btn, Theme.stroke, 1, 0.4)

	local list = inst("Frame", {
		Size = UDim2.new(1, -28, 0, #options * optH),
		Position = UDim2.fromOffset(14, baseH - 4),
		BackgroundColor3 = Color3.fromRGB(34, 34, 44),
		BorderSizePixel = 0, Visible = false, ZIndex = 4,
	}, row)
	addCorner(list, 8)

	for i, opt in ipairs(options) do
		local ob = inst("TextButton", {
			Size = UDim2.new(1, 0, 0, optH), Position = UDim2.fromOffset(0, (i - 1) * optH),
			BackgroundTransparency = 1, Text = opt, TextColor3 = Theme.text,
			Font = Enum.Font.Gotham, TextSize = 12, AutoButtonColor = false, ZIndex = 5,
		}, list)
		ob.MouseEnter:Connect(function()
			inst("Frame", {}, nil)
			ob.BackgroundTransparency = 0.85
			ob.BackgroundColor3 = Theme.accent
		end)
		ob.MouseLeave:Connect(function()
			ob.BackgroundTransparency = 1
		end)
		ob.Activated:Connect(function()
			current = opt
			btn.Text = current .. "  v"
			list.Visible = false
			open = false
			row.Size = UDim2.new(1, -8, 0, baseH)
			if onChange then onChange(current) end
		end)
	end

	btn.Activated:Connect(function()
		open = not open
		list.Visible = open
		row.Size = UDim2.new(1, -8, 0, open and (baseH + #options * optH + 2) or baseH)
	end)

	return row
end

local function makeTab(id)
	local sf = inst("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.accent,
		ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
		ClipsDescendants = true, Active = true,
	}, contentHost)
	inst("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	inst("UIPadding", {
		PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 6),
	}, sf)
	return sf
end

local tabMain = makeTab("main")
local tabBuild = makeTab("build")
local tabCombat = makeTab("combat")
local tabSettings = makeTab("settings")

local sections = {
	main = addSection(tabMain, "General"),
	build = addSection(tabBuild, "Kingdom"),
	combat = addSection(tabCombat, "Army and combat"),
	settings = addSection(tabSettings, "Tuning"),
}

-- ===== MAIN TAB =====
addToggle(tabMain, "afk", "Anti AFK", "Stops the game from kicking you for being idle", false, function(v)
	setFeature("afk", v)
end)
addToggle(tabMain, "giftEsp", "Gift ESP", "Shows every Christmas gift with its distance", false, function(v)
	setFeature("giftEsp", v)
end)
addToggle(tabMain, "collect", "Gift Collector", "Walks to the nearest gift and grabs it", false, function(v)
	setFeature("collect", v)
end)
addToggle(tabMain, "campEsp", "Camp ESP", "Shows bandit camps with their distance", false, function(v)
	setFeature("campEsp", v)
end)
addToggle(tabMain, "prompts", "Auto Prompts", "Presses prompts near gifts, camps and gates", false, function(v)
	setFeature("prompts", v)
end)

-- ===== BUILD TAB =====
addDropdown(tabBuild, "Build choice", "Which building Auto Build picks first",
	{ "Barracks", "ArcheryRange", "Stable", "GoldMine" }, buildChoice, function(v)
		buildChoice = v
	end)
addToggle(tabBuild, "build", "Auto Build", "Opens the build menu, places a building, then upgrades", false, function(v)
	setFeature("build", v)
end)

-- ===== COMBAT TAB =====
addToggle(tabCombat, "army", "Army Attack", "Sends the Attack order to your army every few seconds", false, function(v)
	setFeature("army", v)
end)
addToggle(tabCombat, "attack", "Auto Attack", "Repeats a click for melee combat", false, function(v)
	setFeature("attack", v)
end)

-- ===== SETTINGS TAB =====
addSlider(tabSettings, "Prompt range", 6, 24, CFG.PromptRange, 1, " m", function(v)
	CFG.PromptRange = v
end)
addSlider(tabSettings, "Attack delay", 0.05, 0.5, CFG.AttackDelay, 0.05, " s", function(v)
	CFG.AttackDelay = v
end)
addSlider(tabSettings, "Build delay", 0.6, 3, CFG.BuildEvery, 0.2, " s", function(v)
	CFG.BuildEvery = v
end)
addSlider(tabSettings, "Army order delay", 1, 10, CFG.ArmyEvery, 1, " s", function(v)
	CFG.ArmyEvery = v
end)
addSlider(tabSettings, "Anti AFK delay", 20, 90, CFG.AfkEvery, 5, " s", function(v)
	CFG.AfkEvery = v
end)
addSlider(tabSettings, "Walk step delay", 0.05, 0.4, CFG.MoveDelay, 0.05, " s", function(v)
	CFG.MoveDelay = v
end)

-- ===== TABS =====
local tabButtons = {}
local tabDefs = {
	{ id = "main", label = "Main", icon = "\u{25C8}" },
	{ id = "build", label = "Build", icon = "\u{25B2}" },
	{ id = "combat", label = "Combat", icon = "\u{2694}" },
	{ id = "settings", label = "Settings", icon = "\u{2699}" },
}
local tabFrames = { main = tabMain, build = tabBuild, combat = tabCombat, settings = tabSettings }

local function selectTab(id)
	for tid, b in pairs(tabButtons) do
		local active = tid == id
		tween(b, 0.18, {
			BackgroundTransparency = active and 0 or 1,
			BackgroundColor3 = Theme.card,
		})
		local bar = b:FindFirstChild("Bar")
		if bar then bar.Visible = active end
		if tabFrames[tid] then tabFrames[tid].Visible = active end
	end
end

for i, def in ipairs(tabDefs) do
	local b = inst("TextButton", {
		Size = UDim2.new(1, 0, 0, 38), LayoutOrder = i,
		BackgroundColor3 = Theme.card, BackgroundTransparency = 1, BorderSizePixel = 0,
		Text = "", AutoButtonColor = false,
	}, sidebar)
	addCorner(b, 10)

	local bar = inst("Frame", {
		Size = UDim2.fromOffset(3, 18), Position = UDim2.new(0, -6, 0.5, -9),
		BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Visible = false, Name = "Bar",
	}, b)
	addCorner(bar, 999)

	inst("TextLabel", {
		Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(10, 9),
		BackgroundTransparency = 1, Text = def.icon, TextColor3 = Theme.accent,
		Font = Enum.Font.SourceSansBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center,
	}, b)
	inst("TextLabel", {
		Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(34, 0),
		BackgroundTransparency = 1, Text = def.label, TextColor3 = Theme.text,
		Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, b)

	b.MouseEnter:Connect(function()
		if not tabFrames[def.id].Visible then
			tween(b, 0.12, { BackgroundTransparency = 0.6 })
		end
	end)
	b.MouseLeave:Connect(function()
		if not tabFrames[def.id].Visible then
			tween(b, 0.12, { BackgroundTransparency = 1 })
		end
	end)
	b.Activated:Connect(function() selectTab(def.id) end)
	tabButtons[def.id] = b
end
selectTab("main")

-- ===== FEATURE LOGIC =====
local VU = nil
pcall(function() VU = game:GetService("VirtualUser") end)

local function afkLoop()
	while flags.afk do
		if VU then
			pcall(function() VU:CaptureController() end)
			pcall(function() VU:ClickButton1(Vector2.new(0, 0)) end)
		else
			local _, _, hum = getChar()
			if hum then hum:MoveTo(hum.RootPart and hum.RootPart.Position or Vector3.zero) end
		end
		task.wait(CFG.AfkEvery)
	end
	if not anyActive() then setStatus("Idle") end
end

local function clearTags(keyword)
	local tags = espTags[keyword]
	if not tags then return end
	for _, tag in pairs(tags) do
		if tag and tag.Parent then tag:Destroy() end
	end
	espTags[keyword] = nil
end

local function spawnEspLoop(keyword, label, color, isOn)
	task.spawn(function()
		while isOn() do
			espTags[keyword] = espTags[keyword] or {}
			local tags = espTags[keyword]
			local _, hrp = getChar()
			local seen = {}
			for _, g in ipairs(scanNamed(keyword)) do
				local part = g.part
				if part.Parent then
					seen[part] = true
					local dist = hrp and math.floor((part.Position - hrp.Position).Magnitude) or 0
					local tag = tags[part]
					if not tag or not tag.Parent then
						local bb = Instance.new("BillboardGui")
						bb.Size = UDim2.fromOffset(90, 22)
						bb.AlwaysOnTop = true
						bb.Adornee = part
						bb.Parent = part
						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.fromScale(1, 1)
						lbl.BackgroundTransparency = 1
						lbl.TextColor3 = color
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 13
						lbl.TextStrokeTransparency = 0.3
						lbl.Text = label
						lbl.Parent = bb
						tags[part] = bb
						tag = bb
					end
					local lbl = tag:FindFirstChildOfClass("TextLabel")
					if lbl then lbl.Text = label .. " " .. dist .. "m" end
				end
			end
			for part, tag in pairs(tags) do
				if not seen[part] then
					if tag.Parent then tag:Destroy() end
					tags[part] = nil
				end
			end
			task.wait(0.5)
		end
		clearTags(keyword)
	end)
end

local function collectLoop()
	while flags.collect do
		local _, hrp = getChar()
		if hrp then
			local best, bd
			for _, g in ipairs(scanNamed("gift_p")) do
				if g.part.Parent then
					local d = (g.part.Position - hrp.Position).Magnitude
					if not bd or d < bd then
						best, bd = g, d
					end
				end
			end
			if best then
				setStatus("Walking to gift...")
				walkTo(best.part.Position + Vector3.new(0, 3, 0), 20, function() return flags.collect end)
				for _, p in ipairs(best.obj:GetDescendants()) do
					if p:IsA("ProximityPrompt") then
						pcall(function() fireproximityprompt(p, 2) end)
					end
				end
				task.wait(0.6)
			else
				setStatus("No gifts found")
				task.wait(2)
			end
		else
			task.wait(0.5)
		end
	end
	if not anyActive() then setStatus("Idle") end
end

local PROMPT_WORDS = { "gift", "camp", "capture", "chest", "gate", "portal", "reward" }

local function promptLoop()
	while flags.prompts do
		local _, hrp = getChar()
		if hrp then
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled and d.Parent and d.Parent:IsA("BasePart") then
					local part = d.Parent
					if (part.Position - hrp.Position).Magnitude <= CFG.PromptRange then
						local anc = part
						local ok = false
						for _ = 1, 3 do
							if anc then
								local n = anc.Name:lower()
								for _, w in ipairs(PROMPT_WORDS) do
									if n:find(w) then ok = true break end
								end
								if ok then break end
								anc = anc.Parent
							end
						end
						if ok then
							pcall(function() fireproximityprompt(d, 1) end)
						end
					end
				end
			end
			setStatus("Auto Prompts running")
		end
		task.wait(0.5)
	end
	if not anyActive() then setStatus("Idle") end
end

local BUILD_FALLBACK = { "Barracks", "ArcheryRange", "Stable", "GoldMine" }

local function buildLoop()
	if not firesignalFn then
		setStatus("Auto Build needs firesignal")
		flags.build = false
		if toggleSet.build then toggleSet.build(false) end
		return
	end
	while flags.build do
		local place = getGui("KingdomBuildUI.PlaceBar.Place")
		local upgrade = getGui("KingdomBuildUI.BuildingPanel.Upgrade")
		local closePanel = getGui("KingdomBuildUI.BuildingPanel.Close")

		if place and place.Visible then
			press(place)
			setStatus("Placing building...")
			task.wait(CFG.BuildEvery)
		elseif upgrade and upgrade.Visible then
			press(upgrade)
			setStatus("Upgrading building...")
			task.wait(CFG.BuildEvery)
			if closePanel and closePanel.Visible then press(closePanel) end
			task.wait(0.4)
		else
			local openBuild = getGui("KingdomUI.Purse.Build") or getGui("KingdomUI.TopBar.Build")
			if openBuild then press(openBuild) end
			task.wait(0.4)
			local strip = getGui("KingdomBuildUI.Cards.Strip")
			if strip then
				local choices = { buildChoice }
				for _, n in ipairs(BUILD_FALLBACK) do
					if n ~= buildChoice then table.insert(choices, n) end
				end
				for _, name in ipairs(choices) do
					local card = strip:FindFirstChild(name)
					if card and card.Visible then
						press(card)
						setStatus("Picked " .. name)
						task.wait(0.5)
						break
					end
				end
			end
			task.wait(CFG.BuildEvery)
		end
	end
	if not anyActive() then setStatus("Idle") end
end

local function armyLoop()
	while flags.army do
		local attack = getGui("ArmyHUD.CommandBar.Orders.Attack")
		if attack then
			press(attack)
			setStatus("Army: Attack order sent")
		end
		task.wait(CFG.ArmyEvery)
	end
	if not anyActive() then setStatus("Idle") end
end

local function attackLoop()
	while flags.attack do
		if VU then
			pcall(function()
				VU:CaptureController()
				VU:ClickButton1(Vector2.new(0, 0))
			end)
			task.wait(CFG.AttackDelay)
		else
			setStatus("Auto Attack not supported here")
			flags.attack = false
			if toggleSet.attack then toggleSet.attack(false) end
		end
	end
	if not anyActive() then setStatus("Idle") end
end

setFeature = function(id, on)
	flags[id] = on and true or false
	if id == "afk" then
		if on then task.spawn(afkLoop) end
	elseif id == "giftEsp" then
		if on then
			spawnEspLoop("gift_p", "GIFT", Color3.fromRGB(120, 220, 255), function() return flags.giftEsp end)
		else
			clearTags("gift_p")
		end
	elseif id == "collect" then
		if on then task.spawn(collectLoop) end
	elseif id == "campEsp" then
		if on then
			spawnEspLoop("BanditCamp", "CAMP", Color3.fromRGB(255, 170, 90), function() return flags.campEsp end)
		else
			clearTags("BanditCamp")
		end
	elseif id == "prompts" then
		if on then task.spawn(promptLoop) end
	elseif id == "build" then
		if on then task.spawn(buildLoop) end
	elseif id == "army" then
		if on then task.spawn(armyLoop) end
	elseif id == "attack" then
		if on then task.spawn(attackLoop) end
	end
	updateStatusDot()
end

-- ===== WINDOW CONTROL =====
local function openWindow()
	window.Visible = true
	window.Size = UDim2.fromOffset(WIN_W - 34, WIN_H - 24)
	tween(window, 0.2, { Size = UDim2.fromOffset(WIN_W, WIN_H) }, Enum.EasingStyle.Back)
	fab.Visible = false
end

local function closeWindow()
	tween(window, 0.15, { Size = UDim2.fromOffset(WIN_W - 34, WIN_H - 24) }, Enum.EasingStyle.Quad)
	task.delay(0.16, function()
		if not window.Visible then return end
		window.Visible = false
		window.Size = UDim2.fromOffset(WIN_W, WIN_H)
		fab.Visible = true
	end)
end

fab.Activated:Connect(openWindow)
closeBtn.Activated:Connect(closeWindow)
minBtn.Activated:Connect(closeWindow)

do
	local dragging = false
	local dragStart, startPos
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = window.Position
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local s = winScale.Scale == 0 and 1 or winScale.Scale
			local delta = (input.Position - dragStart) / s
			window.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- ===== RESPONSIVE SCALE =====
local function updateScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
	if not vp or vp.X <= 0 then return end
	local s = math.clamp(vp.X / 620, 0.62, 1)
	winScale.Scale = s
	keyScale.Scale = math.clamp(vp.X / 420, 0.8, 1)
end
updateScale()
pcall(function()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end)

-- ===== KEY FLOW =====
local function unlockHub()
	keyScreen.Visible = false
	fab.Visible = true
	pcall(function() writefile("NoodleHubKey.txt", "ok") end)
end

keyBtn.Activated:Connect(function()
	if checkKey(keyBox.Text) then
		unlockHub()
	else
		keyMsg.Text = "Wrong key. Try again."
	end
end)

keyBox.FocusLost:Connect(function(enter)
	if enter then
		if checkKey(keyBox.Text) then
			unlockHub()
		else
			keyMsg.Text = "Wrong key. Try again."
		end
	end
end)

keyBtn.MouseEnter:Connect(function() tween(keyBtn, 0.12, { BackgroundColor3 = Color3.fromRGB(236, 236, 240) }) end)
keyBtn.MouseLeave:Connect(function() tween(keyBtn, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 255, 255) }) end)

pcall(function()
	if isfile("NoodleHubKey.txt") and readfile("NoodleHubKey.txt") == "ok" then
		unlockHub()
	end
end)

_G.NoodleSiegeStop = function()
	for id in pairs(flags) do
		flags[id] = false
		if toggleSet[id] then toggleSet[id](false) end
	end
	clearTags("gift_p")
	clearTags("BanditCamp")
	setStatus("Idle")
	updateStatusDot()
end

print("Noodle Hub: Siege v2.0 loaded")
