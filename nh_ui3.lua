-- Noodle Hub UI part 3: Extras, search, interface
local NH=_G.NoodleNH
local T=NH.Theme
local inst=NH.inst
local window=NH.window
local setFeature=function(id,on) NH.setFeature(id,on) end

-- search bar and layout
do
	local host=NH.contentHost
	host.Position=UDim2.fromOffset(150,84)
	host.Size=UDim2.new(1,-152,1,-96)
	local box=inst("TextBox",{Size=UDim2.new(1,-166,0,26),Position=UDim2.fromOffset(152,52),BackgroundColor3=Color3.fromRGB(30,30,38),BorderSizePixel=0,PlaceholderText="Search features...",PlaceholderColor3=Color3.fromRGB(110,110,128),Text="",ClearTextOnFocus=false,TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12},window)
	NH.corner(box,8)
	NH.stroke(box,T.stroke,1,0.5)
	inst("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},box)
	NH.searchBox=box
end

do
	local tabExtra=NH.makeTab()
	NH.addSection(tabExtra,"Interface")
	NH.addToggle(tabExtra,"amoled","AMOLED Black Theme","Pure black background with purple and cyan accents",true,function(v) setFeature("amoled",v) end)

	local infoCard=inst("Frame",{Size=UDim2.new(1,-8,0,120),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabExtra)
	NH.corner(infoCard,12)
	inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text="SCRIPT INFORMATION",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},infoCard)
	NH.scriptInfoText=inst("TextLabel",{Size=UDim2.new(1,-28,0,84),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Noodle Hub v2.5\nGame: Siege A Kingdom\nOwner key: NEVER EXPIRES\nKey site: noodlenotreal090.github.io/noodle-hub-egg",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},infoCard)

	NH.addSection(tabExtra,"Configuration")
	local btnRow=inst("Frame",{Size=UDim2.new(1,-8,0,40),LayoutOrder=NH.nextOrder(),BackgroundTransparency=1},tabExtra)
	local function mkBtn(text,x,w,fn)
		local b=inst("TextButton",{Size=UDim2.new(0.5,-5,0,38),Position=UDim2.fromOffset(x,0),BackgroundColor3=T.cardHover,BorderSizePixel=0,Text=text,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,AutoButtonColor=false},btnRow)
		NH.corner(b,10)
		NH.stroke(b,T.stroke,1,0.4)
		b.MouseEnter:Connect(function() NH.tw(b,0.12,{BackgroundColor3=T.accent}) end)
		b.MouseLeave:Connect(function() NH.tw(b,0.12,{BackgroundColor3=T.cardHover}) end)
		b.Activated:Connect(fn)
		return b
	end
	mkBtn("Save Config",0,0,function() NH.saveConfig() end)
	mkBtn("Load Config",0,0,function() NH.loadConfig() end)
	btnRow:FindFirstChildWhichIsA("TextButton",true).Position=UDim2.fromOffset(0,0)
	local _,b2=pcall(function() return nil end)
	local btns={}
	for _,b in ipairs(btnRow:GetChildren()) do if b:IsA("TextButton") then btns[#btns+1]=b end end
	if btns[2] then btns[2].Position=UDim2.new(0.5,5,0,0) btns[2].Size=UDim2.new(0.5,-5,0,38) end
	if btns[1] then btns[1].Size=UDim2.new(0.5,-5,0,38) end

	local keyCard=inst("Frame",{Size=UDim2.new(1,-8,0,74),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabExtra)
	NH.corner(keyCard,12)
	inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text="KEYBIND MANAGER",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},keyCard)
	NH.configStatusText=inst("TextLabel",{Size=UDim2.new(1,-28,0,36),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Block F | Parry E | Dodge Q | Sprint LeftShift",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},keyCard)
	NH.addDropdown(tabExtra,"Menu keybind","Key that opens and closes the hub",{"RightShift","F2","F3","F4","F5","P","K","J","B","None"},"None",function(v) NH.CFG.MenuKey=v end)

	NH.addSection(tabExtra,"Extra utilities")
	NH.addToggle(tabExtra,"serverInfo","Server Information","Shows place id, job id and server uptime",false,function(v) setFeature("serverInfo",v) end)
	NH.addToggle(tabExtra,"fpsCounter","FPS Counter","Shows your frames per second",false,function(v) setFeature("fpsCounter",v) end)
	NH.addToggle(tabExtra,"pingDisplay","Ping Display","Shows your network ping in ms",false,function(v) setFeature("pingDisplay",v) end)
	NH.addToggle(tabExtra,"playerCounter","Player Counter","Shows players in this server",false,function(v) setFeature("playerCounter",v) end)
	NH.addToggle(tabExtra,"sessionTimer","Session Timer","Shows how long you have been in this session",false,function(v) setFeature("sessionTimer",v) end)
	NH.addToggle(tabExtra,"autoReconnect","Auto Reconnect","Rejoins the same server when you get kicked or drop out",false,function(v) setFeature("autoReconnect",v) end)
	NH.addToggle(tabExtra,"perfMode","Performance Mode","Slows ESP updates to save CPU",false,function(v) setFeature("perfMode",v) end)
	NH.addToggle(tabExtra,"lowGraphics","Low Graphics Mode","Turns off shadows and lowers render quality",false,function(v) setFeature("lowGraphics",v) end)

	local utilCard=inst("Frame",{Size=UDim2.new(1,-8,0,96),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabExtra)
	NH.corner(utilCard,12)
	inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text="LIVE INFO",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},utilCard)
	NH.utilInfoText=inst("TextLabel",{Size=UDim2.new(1,-28,0,62),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Turn on utilities to see live info",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},utilCard)

	local dcRow=inst("Frame",{Size=UDim2.new(1,-8,0,40),LayoutOrder=NH.nextOrder(),BackgroundTransparency=1},tabExtra)
	local dcBtn=inst("TextButton",{Size=UDim2.new(1,0,0,38),BackgroundColor3=T.accent,BorderSizePixel=0,Text="Discord Community",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,AutoButtonColor=false},dcRow)
	NH.corner(dcBtn,10)
	NH.grad(dcBtn,T.accent,T.accent2,0)
	dcBtn.Activated:Connect(function() NH.openDiscord() end)

	local ourFrame={extra=tabExtra}
	local ourBtn=nil
	local oldSelect=NH.selectTab
	NH.selectTab=function(id)
		oldSelect(id)
		ourFrame.extra.Visible=(id=="extra")
		if ourBtn then NH.tw(ourBtn,0.18,{BackgroundTransparency=(id=="extra") and 0 or 1}) end
	end
	local b=inst("TextButton",{Size=UDim2.new(1,0,0,38),LayoutOrder=9,BackgroundColor3=T.card,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false},NH.sidebar)
	NH.corner(b,10)
	inst("TextLabel",{Size=UDim2.fromOffset(20,20),Position=UDim2.fromOffset(10,9),BackgroundTransparency=1,Text="\u{2726}",TextColor3=T.accent,Font=Enum.Font.SourceSansBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Center},b)
	inst("TextLabel",{Size=UDim2.new(1,-36,1,0),Position=UDim2.fromOffset(34,0),BackgroundTransparency=1,Text="Extra",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},b)
	b.MouseEnter:Connect(function() if not ourFrame.extra.Visible then NH.tw(b,0.12,{BackgroundTransparency=0.6}) end end)
	b.MouseLeave:Connect(function() if not ourFrame.extra.Visible then NH.tw(b,0.12,{BackgroundTransparency=1}) end end)
	b.Activated:Connect(function() NH.selectTab("extra") end)
	ourBtn=b
	NH.selectTab("main")
end
