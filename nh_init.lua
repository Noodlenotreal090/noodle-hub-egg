-- Noodle Hub init
local NH=_G.NoodleNH
local T=NH.Theme
local UIS=NH.UIS
local gui=NH.gui
local window=NH.window
local fab=NH.fab
local KEY_FILE="NoodleHubKey2.txt"

local unlocked=false
local ownerUnlocked=false
local savedKey=nil

local function stopAll()
	for id in pairs(NH.flags) do
		NH.flags[id]=false
		if NH.toggleSet[id] then NH.toggleSet[id](false) end
	end
	pcall(function()
		if NH.clearTags then NH.clearTags("gift_p") NH.clearTags("BanditCamp") end
	end)
	NH.setStatus("Idle")
	NH.updateStatusDot()
end

local function openWindow()
	window.Visible=true
	window.Size=UDim2.fromOffset(NH.WIN_W-34,NH.WIN_H-24)
	NH.tw(window,0.2,{Size=UDim2.fromOffset(NH.WIN_W,NH.WIN_H)},Enum.EasingStyle.Back)
end

local function closeWindow()
	NH.tw(window,0.15,{Size=UDim2.fromOffset(NH.WIN_W-34,NH.WIN_H-24)},Enum.EasingStyle.Quad)
	task.delay(0.16,function()
		if window.Visible and window.Size~=UDim2.fromOffset(NH.WIN_W-34,NH.WIN_H-24) then return end
		window.Visible=false
		window.Size=UDim2.fromOffset(NH.WIN_W,NH.WIN_H)
	end)
end

local function unlockHub(kind,clean)
	unlocked=true
	ownerUnlocked=(kind=="owner")
	savedKey=clean
	NH.keyScreen.Visible=false
	fab.Visible=true
	pcall(function() writefile(KEY_FILE,clean) end)
end

local function lockHub(reason)
	stopAll()
	unlocked=false
	ownerUnlocked=false
	savedKey=nil
	window.Visible=false
	fab.Visible=false
	NH.keyScreen.Visible=true
	NH.keyMsg.TextColor3=Color3.fromRGB(240,110,110)
	NH.keyMsg.Text=reason or ""
	pcall(function() writefile(KEY_FILE,"") end)
end

local function tryKey()
	local kind,info=NH.checkKey(NH.keyBox.Text)
	if kind then
		NH.keyMsg.Text=""
		local clean=string.upper(tostring(NH.keyBox.Text or "")):gsub("%s","")
		unlockHub(kind,clean)
	else
		NH.keyMsg.TextColor3=Color3.fromRGB(240,110,110)
		if info=="expired" then
			NH.keyMsg.Text="Key expired. Get a new key."
		else
			NH.keyMsg.Text="Wrong key. Try again."
		end
	end
end

NH.keyBtn.Activated:Connect(tryKey)
NH.keyBox.FocusLost:Connect(function(enter) if enter then tryKey() end end)
NH.keyBtn.MouseEnter:Connect(function() NH.tw(NH.keyBtn,0.12,{BackgroundColor3=Color3.fromRGB(236,236,240)}) end)
NH.keyBtn.MouseLeave:Connect(function() NH.tw(NH.keyBtn,0.12,{BackgroundColor3=Color3.fromRGB(255,255,255)}) end)

NH.getKeyBtn.Activated:Connect(function()
	local copied=false
	pcall(function() setclipboard(NH.KEY_SITE) copied=true end)
	NH.keyMsg.TextColor3=Color3.fromRGB(80,220,140)
	if copied then NH.keyMsg.Text="Link copied. Open it in your browser."
	else NH.keyMsg.Text="Open this link in your browser." end
end)
NH.getKeyBtn.MouseEnter:Connect(function() NH.tw(NH.getKeyBtn,0.12,{BackgroundColor3=T.cardHover}) NH.getKeyBtn.TextColor3=T.accent end)
NH.getKeyBtn.MouseLeave:Connect(function() NH.tw(NH.getKeyBtn,0.12,{BackgroundColor3=T.card}) NH.getKeyBtn.TextColor3=T.text end)

-- saved key check on load
pcall(function()
	if isfile(KEY_FILE) then
		local k=readfile(KEY_FILE)
		local kind,info=NH.checkKey(k)
		if kind then
			unlockHub(kind,string.upper(tostring(k)):gsub("%s",""))
		else
			writefile(KEY_FILE,"")
		end
	end
end)

-- expiry check every 30s
task.spawn(function()
	while true do
		task.wait(30)
		if unlocked and not ownerUnlocked then
			local kind,info=NH.checkKey(savedKey)
			if not kind then
				lockHub(info=="expired" and "Key expired. Get a new key." or "Key is no longer valid.")
			end
		end
	end
end)

-- draggable toggle button
do
	local dragging=false
	local moved=false
	local startPos,startInput
	local function clampPos(px,py)
		local cam=workspace.CurrentCamera
		local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
		local sz=fab.AbsoluteSize
		local x=math.clamp(px,0,math.max(0,vp.X-sz.X))
		local y=math.clamp(py,0,math.max(0,vp.Y-sz.Y))
		return x,y
	end
	fab.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			dragging=true moved=false
			startPos=fab.AbsolutePosition
			startInput=input.Position
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
			local delta=input.Position-startInput
			if delta.Magnitude>8 then moved=true end
			local x,y=clampPos(startPos.X+delta.X,startPos.Y+delta.Y)
			fab.Position=UDim2.fromOffset(x,y)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
			dragging=false
			if not moved then
				if window.Visible then closeWindow() else openWindow() end
			end
		end
	end)
	fab.MouseEnter:Connect(function() NH.tw(fab,0.12,{Size=UDim2.fromOffset(66,66)},Enum.EasingStyle.Back) end)
	fab.MouseLeave:Connect(function() NH.tw(fab,0.12,{Size=UDim2.fromOffset(60,60)}) end)
end

NH.closeBtn.Activated:Connect(closeWindow)
NH.minBtn.Activated:Connect(closeWindow)

-- window drag
do
	local dragging=false
	local dragStart,startPos
	NH.titleBar.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			dragging=true dragStart=input.Position startPos=window.Position
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
			local s=NH.winScale.Scale==0 and 1 or NH.winScale.Scale
			local delta=(input.Position-dragStart)/s
			window.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
	end)
end

-- responsive scale
local function updateScale()
	local cam=workspace.CurrentCamera
	local vp=cam and cam.ViewportSize
	if not vp or vp.X<=0 then return end
	NH.winScale.Scale=math.clamp(vp.X/620,0.62,1)
	NH.keyScale.Scale=math.clamp(vp.X/420,0.8,1)
end
updateScale()
pcall(function() workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale) end)

_G.NoodleSiegeStop=function()
	stopAll()
	if NH.clearVisuals then pcall(NH.clearVisuals) end
end

print("Noodle Hub: Siege v2.4 loaded")
