-- Noodle Hub: Siege A Kingdom
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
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

local antiAfkOn = false
local giftEspOn = false
local collectOn = false
local campEspOn = false
local promptsOn = false
local buildOn = false
local armyOn = false
local attackOn = false
local scanCaches = {}
local espTags = {}
local firesignalFn = nil
pcall(function() firesignalFn = firesignal end)

-- ===== KEYS (loaded from keys.txt) =====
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
	return antiAfkOn or giftEspOn or collectOn or campEspOn or promptsOn or buildOn or attackOn or armyOn
end

local function scanNamed(keyword)
	local c = scanCaches[keyword]
	if c and os.clock() - c.at < 2 then return c.list end
	local out, seen = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model")) and d.Name:lower():find(keyword) then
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

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "NoodleHubSiege"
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

local keyScreen = Instance.new("Frame")
keyScreen.Size = UDim2.fromOffset(260, 190)
keyScreen.Position = UDim2.new(0.5, -130, 0.5, -95)
keyScreen.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
keyScreen.Parent = gui
corner(keyScreen, 14)

local keyTitle = Instance.new("TextLabel")
keyTitle.Size = UDim2.new(1, 0, 0, 38)
keyTitle.Position = UDim2.fromOffset(0, 8)
keyTitle.Text = "Noodle Hub: Siege"
keyTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
keyTitle.Font = Enum.Font.GothamBold
keyTitle.TextSize = 18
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

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.fromOffset(130, 42)
toggleBtn.Position = UDim2.new(1, -150, 1, -110)
toggleBtn.Text = "Noodle: Siege"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 14
toggleBtn.Visible = false
toggleBtn.Parent = gui
corner(toggleBtn, 12)

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(230, 440)
panel.Position = UDim2.new(0.5, -115, 0.5, -220)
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
title.Text = "Noodle Hub: Siege"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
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
status.Size = UDim2.new(1, -28, 0, 22)
status.Position = UDim2.fromOffset(14, 42)
status.Text = "Idle"
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(170, 170, 185)
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.BackgroundTransparency = 1
status.Parent = panel

local function mkBtn(text, y)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -28, 0, 40)
	b.Position = UDim2.fromOffset(14, y)
	b.Text = text
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.BackgroundColor3 = Color3.fromRGB(60, 110, 200)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.Parent = panel
	corner(b, 10)
	return b
end

local afkBtn = mkBtn("Anti AFK: OFF", 68)
local espBtn = mkBtn("Gift ESP: OFF", 112)
local collectBtn = mkBtn("Gift Collector: OFF", 156)
local campBtn = mkBtn("Camp ESP: OFF", 200)
local promptBtn = mkBtn("Auto Prompts: OFF", 244)
local buildBtn = mkBtn("Auto Build: OFF", 288)
local armyBtn = mkBtn("Army Attack: OFF", 332)
local attackBtn = mkBtn("Auto Attack: OFF", 376)

local function setBtn(b, name, on)
	b.Text = name .. (on and ": ON" or ": OFF")
	b.BackgroundColor3 = on and Color3.fromRGB(190, 80, 60) or Color3.fromRGB(60, 110, 200)
end

local function setStatus(t)
	status.Text = t
end

local dragging, dragStart, startPos = false, nil, nil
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

toggleBtn.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

closeBtn.Activated:Connect(function()
	panel.Visible = false
end)

local function unlockHub()
	keyScreen.Visible = false
	toggleBtn.Visible = true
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

pcall(function()
	if isfile("NoodleHubKey.txt") and readfile("NoodleHubKey.txt") == "ok" then
		unlockHub()
	end
end)

-- ===== VIRTUAL USER =====
local VU = nil
pcall(function() VU = game:GetService("VirtualUser") end)

-- ===== ANTI AFK =====
local function afkLoop()
	while antiAfkOn do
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

afkBtn.Activated:Connect(function()
	antiAfkOn = not antiAfkOn
	setBtn(afkBtn, "Anti AFK", antiAfkOn)
	if antiAfkOn then task.spawn(afkLoop) end
end)

-- ===== ESP =====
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

espBtn.Activated:Connect(function()
	giftEspOn = not giftEspOn
	setBtn(espBtn, "Gift ESP", giftEspOn)
	if giftEspOn then
		spawnEspLoop("gift_p", "GIFT", Color3.fromRGB(120, 220, 255), function() return giftEspOn end)
	end
end)

campBtn.Activated:Connect(function()
	campEspOn = not campEspOn
	setBtn(campBtn, "Camp ESP", campEspOn)
	if campEspOn then
		spawnEspLoop("BanditCamp", "CAMP", Color3.fromRGB(255, 170, 90), function() return campEspOn end)
	end
end)

-- ===== GIFT COLLECTOR =====
local function collectLoop()
	while collectOn do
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
				walkTo(best.part.Position + Vector3.new(0, 3, 0), 20, function() return collectOn end)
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

collectBtn.Activated:Connect(function()
	collectOn = not collectOn
	setBtn(collectBtn, "Gift Collector", collectOn)
	if collectOn then task.spawn(collectLoop) end
end)

-- ===== AUTO PROMPTS =====
local PROMPT_WORDS = { "gift", "camp", "capture", "chest", "gate", "portal", "reward" }

local function promptLoop()
	while promptsOn do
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

promptBtn.Activated:Connect(function()
	promptsOn = not promptsOn
	setBtn(promptBtn, "Auto Prompts", promptsOn)
	if promptsOn then task.spawn(promptLoop) end
end)

-- ===== AUTO BUILD (real UI flow) =====
local BUILD_CARDS = { "Barracks", "ArcheryRange", "Stable", "GoldMine" }

local function buildLoop()
	if not firesignalFn then
		setStatus("Auto Build needs firesignal")
		buildOn = false
		setBtn(buildBtn, "Auto Build", false)
		return
	end
	while buildOn do
		local place = getGui("KingdomBuildUI.PlaceBar.Place")
		local upgrade = getGui("KingdomBuildUI.BuildingPanel.Upgrade")
		local closePanel = getGui("KingdomBuildUI.BuildingPanel.Close")
		local strip = getGui("KingdomBuildUI.Cards.Strip")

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
			strip = getGui("KingdomBuildUI.Cards.Strip")
			if strip then
				for _, name in ipairs(BUILD_CARDS) do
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

buildBtn.Activated:Connect(function()
	buildOn = not buildOn
	setBtn(buildBtn, "Auto Build", buildOn)
	if buildOn then task.spawn(buildLoop) end
end)

-- ===== ARMY ATTACK ORDER =====
local function armyLoop()
	while armyOn do
		local line = getGui("ArmyHUD.CommandBar.Formations.Line")
		local attack = getGui("ArmyHUD.CommandBar.Orders.Attack")
		if attack then
			press(attack)
			setStatus("Army: Attack order sent")
		end
		task.wait(CFG.ArmyEvery)
	end
	if not anyActive() then setStatus("Idle") end
end

armyBtn.Activated:Connect(function()
	armyOn = not armyOn
	setBtn(armyBtn, "Army Attack", armyOn)
	if armyOn then task.spawn(armyLoop) end
end)

-- ===== AUTO ATTACK =====
local function attackLoop()
	while attackOn do
		if VU then
			pcall(function()
				VU:CaptureController()
				VU:ClickButton1(Vector2.new(0, 0))
			end)
			task.wait(CFG.AttackDelay)
		else
			setStatus("Auto Attack not supported here")
			attackOn = false
			setBtn(attackBtn, "Auto Attack", false)
		end
	end
	if not anyActive() then setStatus("Idle") end
end

attackBtn.Activated:Connect(function()
	attackOn = not attackOn
	setBtn(attackBtn, "Auto Attack", attackOn)
	if attackOn then task.spawn(attackLoop) end
end)

_G.NoodleSiegeStop = function()
	antiAfkOn = false
	giftEspOn = false
	collectOn = false
	campEspOn = false
	promptsOn = false
	buildOn = false
	armyOn = false
	attackOn = false
	clearTags("gift_p")
	clearTags("BanditCamp")
	setBtn(afkBtn, "Anti AFK", false)
	setBtn(espBtn, "Gift ESP", false)
	setBtn(collectBtn, "Gift Collector", false)
	setBtn(campBtn, "Camp ESP", false)
	setBtn(promptBtn, "Auto Prompts", false)
	setBtn(buildBtn, "Auto Build", false)
	setBtn(armyBtn, "Army Attack", false)
	setBtn(attackBtn, "Auto Attack", false)
	setStatus("Idle")
end

print("Noodle Hub: Siege loaded")
