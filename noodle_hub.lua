-- Noodle Hub for Steal An Egg
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local KEYS = {
	["NOODLE-2026"] = true,
	["MVP-EGG-251"] = true,
	["NOODLE-7F3K-92QX"] = true,
	["NOODLE-ALPHA-0001"] = true,
	["NOODLE-BRAVO-2026"] = true,
	["NOODLE-KRAMUS-24"] = true,
	["NOODLE-SANTA-25"] = true,
	["NOODLE-EGGX-1337"] = true,
	["NOODLE-GOLD-8899"] = true,
	["NOODLE-RIFT-4455"] = true,
	["NOODLE-SPIN-7766"] = true,
	["NOODLE-SECRET-99"] = true,
	["NOODLE-KING-2027"] = true,
	["NOODLE-NEO-5150"] = true,
	["NOODLE-WAVE-8080"] = true,
	["NOODLE-LUCKY-4444"] = true,
	["NOODLE-PRO-1010"] = true,
	["NOODLE-MAX-9999"] = true,
	["NOODLE-HUBS-3000"] = true,
	["NOODLE-TRD-2121"] = true,
	["EGG-2026-NOODLE"] = true,
	["EGG-2026-BETA"] = true,
	["EGG-2026-GAMMA"] = true,
	["EGG-2026-OMEGA"] = true,
	["EGG-2026-VIP"] = true,
}

local CFG = {
	MoveDelay = 0.15,
	ReturnDelay = 0.5,
	TrainSeconds = 12,
}

local running = false
local training = false
local espOn = false
local home = nil
local promptCache = {}
local lastScan = 0
local loopThread = nil
local trainThread = nil
local espThread = nil
local espTags = {}

local function getChar()
	local c = LP.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		return c, hrp, hum
	end
end

local function setControls(on)
	pcall(function()
		local pm = LP.PlayerScripts:FindFirstChild("PlayerModule")
		local mod = require(pm)
		if on then
			mod:GetControls():Enable()
		else
			mod:GetControls():Disable()
		end
	end)
end

local function refreshControls()
	setControls(not (running or training))
end

local function scanPrompts()
	if os.clock() - lastScan < 2 then return promptCache end
	promptCache = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Name == "CarryAreaEgg" then
			local part = d.Parent
			if part and part:IsA("BasePart") then
				table.insert(promptCache, { prompt = d, part = part })
			end
		end
	end
	lastScan = os.clock()
	return promptCache
end

local function nearestEgg()
	local _, hrp = getChar()
	if not hrp then return nil end
	local best, bestDist
	for _, e in ipairs(scanPrompts()) do
		if e.prompt.Parent and e.prompt.Enabled then
			local d = (e.part.Position - hrp.Position).Magnitude
			if not bestDist or d < bestDist then
				best, bestDist = e, d
			end
		end
	end
	return best, bestDist
end

local function walkTo(pos, timeout)
	local _, hrp, hum = getChar()
	if not hrp or not hum then return false end
	local t0 = os.clock()
	while (running or training) and os.clock() - t0 < (timeout or 15) do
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

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "NoodleHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then
	gui.Parent = LP:WaitForChild("PlayerGui")
end

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

-- ===== KEY SCREEN =====
local keyScreen = Instance.new("Frame")
keyScreen.Size = UDim2.fromOffset(260, 190)
keyScreen.Position = UDim2.new(0.5, -130, 0.5, -95)
keyScreen.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
keyScreen.Parent = gui
corner(keyScreen, 14)

local keyTitle = Instance.new("TextLabel")
keyTitle.Size = UDim2.new(1, 0, 0, 38)
keyTitle.Position = UDim2.fromOffset(0, 8)
keyTitle.Text = "Noodle Hub"
keyTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
keyTitle.Font = Enum.Font.GothamBold
keyTitle.TextSize = 19
keyTitle.BackgroundTransparency = 1
keyTitle.Parent = keyScreen

local keyHint = Instance.new("TextLabel")
keyHint.Size = UDim2.new(1, -28, 0, 22)
keyHint.Position = UDim2.fromOffset(14, 46)
keyHint.Text = "Enter your key to unlock"
keyHint.TextXAlignment = Enum.TextXAlignment.Left
keyHint.TextColor3 = Color3.fromRGB(170, 170, 185)
keyHint.Font = Enum.Font.Gotham
keyHint.TextSize = 13
keyHint.BackgroundTransparency = 1
keyHint.Parent = keyScreen

local keyBox = Instance.new("TextBox")
keyBox.Size = UDim2.new(1, -28, 0, 38)
keyBox.Position = UDim2.fromOffset(14, 76)
keyBox.PlaceholderText = "Key here"
keyBox.Text = ""
keyBox.ClearTextOnFocus = false
keyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
keyBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 135)
keyBox.BackgroundColor3 = Color3.fromRGB(44, 44, 54)
keyBox.Font = Enum.Font.Gotham
keyBox.TextSize = 14
keyBox.Parent = keyScreen
corner(keyBox, 8)

local keyMsg = Instance.new("TextLabel")
keyMsg.Size = UDim2.new(1, -28, 0, 18)
keyMsg.Position = UDim2.fromOffset(14, 118)
keyMsg.Text = ""
keyMsg.TextXAlignment = Enum.TextXAlignment.Left
keyMsg.TextColor3 = Color3.fromRGB(230, 110, 100)
keyMsg.Font = Enum.Font.Gotham
keyMsg.TextSize = 12
keyMsg.BackgroundTransparency = 1
keyMsg.Parent = keyScreen

local keyBtn = Instance.new("TextButton")
keyBtn.Size = UDim2.new(1, -28, 0, 40)
keyBtn.Position = UDim2.fromOffset(14, 142)
keyBtn.Text = "Unlock"
keyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
keyBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
keyBtn.Font = Enum.Font.GothamBold
keyBtn.TextSize = 15
keyBtn.Parent = keyScreen
corner(keyBtn, 10)

-- ===== MAIN UI =====
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.fromOffset(110, 42)
toggleBtn.Position = UDim2.new(1, -130, 1, -110)
toggleBtn.Text = "Noodle Hub"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 15
toggleBtn.Visible = false
toggleBtn.Parent = gui
corner(toggleBtn, 12)

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(230, 332)
panel.Position = UDim2.new(0.5, -115, 0.5, -166)
panel.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
panel.Visible = false
panel.Parent = gui
corner(panel, 14)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundTransparency = 1
titleBar.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -50, 1, 0)
title.Position = UDim2.fromOffset(14, 0)
title.Text = "Noodle Hub"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.BackgroundTransparency = 1
title.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(34, 34)
closeBtn.Position = UDim2.new(1, -40, 0, 3)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(200, 200, 210)
closeBtn.BackgroundTransparency = 1
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.Parent = titleBar

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -28, 0, 24)
status.Position = UDim2.fromOffset(14, 44)
status.Text = "Idle"
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(170, 170, 185)
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.BackgroundTransparency = 1
status.Parent = panel

local stealBtn = Instance.new("TextButton")
stealBtn.Size = UDim2.new(1, -28, 0, 44)
stealBtn.Position = UDim2.fromOffset(14, 74)
stealBtn.Text = "Auto Steal: OFF"
stealBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
stealBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
stealBtn.Font = Enum.Font.GothamBold
stealBtn.TextSize = 15
stealBtn.Parent = panel
corner(stealBtn, 10)

local espBtn = Instance.new("TextButton")
espBtn.Size = UDim2.new(1, -28, 0, 44)
espBtn.Position = UDim2.fromOffset(14, 124)
espBtn.Text = "Egg ESP: OFF"
espBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
espBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
espBtn.Font = Enum.Font.GothamBold
espBtn.TextSize = 15
espBtn.Parent = panel
corner(espBtn, 10)

local trainBtn = Instance.new("TextButton")
trainBtn.Size = UDim2.new(1, -28, 0, 44)
trainBtn.Position = UDim2.fromOffset(14, 174)
trainBtn.Text = "Auto Train: OFF"
trainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
trainBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
trainBtn.Font = Enum.Font.GothamBold
trainBtn.TextSize = 15
trainBtn.Parent = panel
corner(trainBtn, 10)

local unlockBtn = Instance.new("TextButton")
unlockBtn.Size = UDim2.new(1, -28, 0, 36)
unlockBtn.Position = UDim2.fromOffset(14, 228)
unlockBtn.Text = "Unlock Movement"
unlockBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
unlockBtn.BackgroundColor3 = Color3.fromRGB(54, 54, 64)
unlockBtn.Font = Enum.Font.Gotham
unlockBtn.TextSize = 14
unlockBtn.Parent = panel
corner(unlockBtn, 10)

local eventsBtn = Instance.new("TextButton")
eventsBtn.Size = UDim2.new(1, -28, 0, 36)
eventsBtn.Position = UDim2.fromOffset(14, 274)
eventsBtn.Text = "Events"
eventsBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
eventsBtn.BackgroundColor3 = Color3.fromRGB(54, 54, 64)
eventsBtn.Font = Enum.Font.Gotham
eventsBtn.TextSize = 14
eventsBtn.Parent = panel
corner(eventsBtn, 10)

local eventsFrame = Instance.new("Frame")
eventsFrame.Size = UDim2.fromOffset(260, 260)
eventsFrame.Position = UDim2.new(0.5, -130, 0.5, -130)
eventsFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
eventsFrame.Visible = false
eventsFrame.Parent = gui
corner(eventsFrame, 14)

local evTitle = Instance.new("TextLabel")
evTitle.Size = UDim2.new(1, -28, 0, 32)
evTitle.Position = UDim2.fromOffset(14, 8)
evTitle.Text = "Live Events"
evTitle.TextXAlignment = Enum.TextXAlignment.Left
evTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
evTitle.Font = Enum.Font.GothamBold
evTitle.TextSize = 17
evTitle.BackgroundTransparency = 1
evTitle.Parent = eventsFrame

local evClose = Instance.new("TextButton")
evClose.Size = UDim2.fromOffset(34, 34)
evClose.Position = UDim2.new(1, -40, 0, 4)
evClose.Text = "X"
evClose.TextColor3 = Color3.fromRGB(200, 200, 210)
evClose.BackgroundTransparency = 1
evClose.Font = Enum.Font.GothamBold
evClose.TextSize = 16
evClose.Parent = eventsFrame

local evText = Instance.new("TextLabel")
evText.Size = UDim2.new(1, -28, 1, -52)
evText.Position = UDim2.fromOffset(14, 44)
evText.Text = ""
evText.TextXAlignment = Enum.TextXAlignment.Left
evText.TextYAlignment = Enum.TextYAlignment.Top
evText.TextColor3 = Color3.fromRGB(210, 210, 220)
evText.Font = Enum.Font.Gotham
evText.TextSize = 13
evText.BackgroundTransparency = 1
evText.Parent = eventsFrame

local function setStatus(text)
	status.Text = text
end

do
	local dragging = false
	local dragStart, startPos
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = panel.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			panel.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

toggleBtn.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

closeBtn.Activated:Connect(function()
	panel.Visible = false
end)

unlockBtn.Activated:Connect(function()
	setControls(true)
	setStatus("Movement unlocked")
end)

eventsBtn.Activated:Connect(function()
	eventsFrame.Visible = not eventsFrame.Visible
end)

evClose.Activated:Connect(function()
	eventsFrame.Visible = false
end)

local function unlockHub()
	keyScreen.Visible = false
	toggleBtn.Visible = true
	pcall(function() writefile("NoodleHubKey.txt", "ok") end)
end

local function checkKey(text)
	return KEYS[(text or ""):upper():gsub("%s", "")] == true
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

pcall(function()
	if isfile("NoodleHubKey.txt") and readfile("NoodleHubKey.txt") == "ok" then
		unlockHub()
	end
end)

-- ===== EVENTS =====
local EVENTS = {
	{ name = "Admin Abuse Part 1", at = { 2026, 12, 24, 15, 0 }, stop = { 2026, 12, 24, 16, 0 } },
	{ name = "Krampus Final Showdown", at = { 2026, 12, 25, 15, 0 }, stop = { 2026, 12, 29, 17, 0 } },
	{ name = "Admin Abuse Part 2", at = { 2026, 12, 25, 15, 0 } },
	{ name = "Admin Abuse Part 3", at = { 2026, 12, 26, 15, 0 }, stop = { 2026, 12, 26, 16, 0 } },
	{ name = "Santa Egg leaves shop", at = { 2027, 1, 2, 0, 0 } },
}

local function utcEpoch(t)
	local tbl = os.time({
		year = t[1], month = t[2], day = t[3],
		hour = t[4], min = t[5] or 0, sec = 0,
	})
	local now = os.time()
	local u = os.date("!*t", now)
	local off = os.difftime(now, os.time(u))
	return tbl + off
end

local function fmtLeft(sec)
	if sec <= 0 then return "now" end
	local d = math.floor(sec / 86400)
	local h = math.floor((sec % 86400) / 3600)
	local m = math.floor((sec % 3600) / 60)
	if d > 0 then return d .. "d " .. h .. "h" end
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m"
end

task.spawn(function()
	while true do
		if eventsFrame.Visible then
			local now = os.time()
			local lines = {}
			for _, ev in ipairs(EVENTS) do
				local startT = utcEpoch(ev.at)
				local stopT = ev.stop and utcEpoch(ev.stop) or nil
				local line
				if now >= startT and (not stopT or now < stopT) then
					line = ev.name .. ": LIVE"
					if stopT then
						line = line .. " (" .. fmtLeft(stopT - now) .. " left)"
					end
				elseif now < startT then
					line = ev.name .. ": in " .. fmtLeft(startT - now)
				else
					line = ev.name .. ": ended"
				end
				table.insert(lines, line)
			end
			evText.Text = table.concat(lines, "\n\n")
		end
		task.wait(1)
	end
end)

-- ===== EGG ESP =====
local function setEsp(on)
	espOn = on
	if not on then
		for _, tag in pairs(espTags) do
			if tag and tag.Parent then tag:Destroy() end
		end
		espTags = {}
	end
end

local function espLoop()
	while espOn do
		local _, hrp = getChar()
		local seen = {}
		for _, e in ipairs(scanPrompts()) do
			if e.prompt.Parent and e.prompt.Enabled then
				local part = e.part
				seen[part] = true
				local dist = hrp and math.floor((part.Position - hrp.Position).Magnitude) or 0
				local tag = espTags[part]
				if not tag or not tag.Parent then
					local bb = Instance.new("BillboardGui")
					bb.Size = UDim2.fromOffset(90, 22)
					bb.AlwaysOnTop = true
					bb.Adornee = part
					bb.Parent = part
					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 1
					lbl.TextColor3 = Color3.fromRGB(255, 220, 90)
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 13
					lbl.TextStrokeTransparency = 0.3
					lbl.Text = "EGG"
					lbl.Parent = bb
					espTags[part] = bb
					tag = bb
				end
				local lbl = tag:FindFirstChildOfClass("TextLabel")
				if lbl then lbl.Text = "EGG " .. dist .. "m" end
			end
		end
		for part, tag in pairs(espTags) do
			if not seen[part] then
				if tag.Parent then tag:Destroy() end
				espTags[part] = nil
			end
		end
		task.wait(0.4)
	end
end

-- ===== AUTO STEAL =====
local function stealLoop()
	setControls(false)
	local _, h0 = getChar()
	home = home or (h0 and h0.Position)

	while running do
		if not home then
			local _, h1 = getChar()
			home = h1 and h1.Position
		end

		setStatus("Looking for eggs...")
		local egg = nearestEgg()
		if egg then
			local eggPos = egg.part.Position + Vector3.new(0, 3, 0)
			setStatus("Walking to egg...")
			if walkTo(eggPos, 20) then
				setStatus("Grabbing egg...")
				task.wait(0.2)
				pcall(function() fireproximityprompt(egg.prompt, 1) end)
				task.wait(0.6)
				setStatus("Running to base...")
				walkTo(home, 25)
				task.wait(CFG.ReturnDelay)
			end
		else
			setStatus("No eggs ready, waiting...")
			if home then walkTo(home, 20) end
			task.wait(1)
		end
	end

	refreshControls()
	if not training then setStatus("Idle") end
end

stealBtn.Activated:Connect(function()
	running = not running
	if running then
		stealBtn.Text = "Auto Steal: ON"
		stealBtn.BackgroundColor3 = Color3.fromRGB(190, 80, 60)
		if not loopThread then
			loopThread = task.spawn(function()
				stealLoop()
				loopThread = nil
			end)
		end
	else
		stealBtn.Text = "Auto Steal: OFF"
		stealBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	end
end)

-- ===== AUTO TRAIN =====
local function findTreadmill()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == LP.Name then
			local model = d:FindFirstAncestorOfClass("Model")
			if model then
				for _, x in ipairs(model:GetDescendants()) do
					if x:IsA("BasePart") and x.Name:lower():find("treadmill") then
						return x
					end
				end
			end
		end
	end
	return nil
end

local function trainLoop()
	setControls(false)
	while training do
		local tread = findTreadmill()
		if tread then
			setStatus("Walking to treadmill...")
			walkTo(tread.Position + Vector3.new(0, 3, 0), 20)
			if training then
				setStatus("Training...")
				local t0 = os.clock()
				while training and os.clock() - t0 < CFG.TrainSeconds do
					local _, _, hum = getChar()
					if hum then hum:MoveTo(tread.Position + Vector3.new(0, 3, 0)) end
					task.wait(0.3)
				end
			end
		else
			setStatus("Treadmill not found")
			task.wait(2)
		end
	end
	refreshControls()
	if not running then setStatus("Idle") end
end

trainBtn.Activated:Connect(function()
	training = not training
	if training then
		trainBtn.Text = "Auto Train: ON"
		trainBtn.BackgroundColor3 = Color3.fromRGB(190, 80, 60)
		if not trainThread then
			trainThread = task.spawn(function()
				trainLoop()
				trainThread = nil
			end)
		end
	else
		trainBtn.Text = "Auto Train: OFF"
		trainBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	end
end)

-- ===== ESP TOGGLE =====
espBtn.Activated:Connect(function()
	local on = not espOn
	setEsp(on)
	if on then
		espBtn.Text = "Egg ESP: ON"
		espBtn.BackgroundColor3 = Color3.fromRGB(190, 80, 60)
		if not espThread then
			espThread = task.spawn(function()
				espLoop()
				espThread = nil
			end)
		end
	else
		espBtn.Text = "Egg ESP: OFF"
		espBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	end
end)

_G.NoodleHubStop = function()
	running = false
	training = false
	setEsp(false)
	stealBtn.Text = "Auto Steal: OFF"
	stealBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	trainBtn.Text = "Auto Train: OFF"
	trainBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	espBtn.Text = "Egg ESP: OFF"
	espBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	setControls(true)
end

print("Noodle Hub loaded")
