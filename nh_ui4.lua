-- Noodle Hub UI part 4: Advanced
local NH=_G.NoodleNH
local T=NH.Theme
local inst=NH.inst
local setFeature=function(id,on) NH.setFeature(id,on) end

local tabAdv=NH.makeTab()
NH.addSection(tabAdv,"Profiles")

NH.addDropdown(tabAdv,"Feature profile","Applies a ready-made set of features",{"Custom","Farming","Combat","ESP Only","Full","Low End"},"Custom",function(v) NH.applyProfile(v) end)

NH.addSection(tabAdv,"Farming route")
local btnRow=inst("Frame",{Size=UDim2.new(1,-8,0,40),LayoutOrder=NH.nextOrder(),BackgroundTransparency=1},tabAdv)
local function mkBtn(parent,text,x,fn)
	local b=inst("TextButton",{Size=UDim2.new(0.5,-5,0,38),Position=UDim2.fromOffset(x,0),BackgroundColor3=T.cardHover,BorderSizePixel=0,Text=text,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=12,AutoButtonColor=false},parent)
	NH.corner(b,10)
	NH.stroke(b,T.stroke,1,0.4)
	b.MouseEnter:Connect(function() NH.tw(b,0.12,{BackgroundColor3=T.accent}) end)
	b.MouseLeave:Connect(function() NH.tw(b,0.12,{BackgroundColor3=T.cardHover}) end)
	b.Activated:Connect(fn)
	return b
end
local addBtn=mkBtn(btnRow,"Add Point Here",0,function() NH.addRoutePoint() end)
local clearBtn=mkBtn(btnRow,"Clear Route",0,function() NH.clearRoute() end)
clearBtn.Position=UDim2.new(0.5,5,0,0)
NH.addToggle(tabAdv,"routeRecord","Auto Record Route","Adds a point every 1.5s while you walk",false,function(v) setFeature("routeRecord",v) end)
NH.addToggle(tabAdv,"farmRoute","Follow Route","Walks your saved farming route in a loop",false,function(v) setFeature("farmRoute",v) end)
NH.routeLabel=inst("TextLabel",{Size=UDim2.new(1,-28,0,18),LayoutOrder=NH.nextOrder(),BackgroundTransparency=1,Text="Route points: 0",TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},tabAdv)

NH.addSection(tabAdv,"Target selection")
NH.addToggle(tabAdv,"smartTarget","Smart Target Selection","Picks targets with the rule below and points your camera",false,function(v) setFeature("smartTarget",v) end)
NH.addDropdown(tabAdv,"Target mode","How Smart Target picks the enemy",{"Nearest","Lowest Health","Highest Health","Players First"},NH.CFG.TargetMode or "Nearest",function(v) NH.CFG.TargetMode=v end)

NH.addSection(tabAdv,"Detection filters")
NH.addSlider(tabAdv,"Min distance",0,50,NH.CFG.MinDist or 0,1," m",function(v) NH.CFG.MinDist=v end)
NH.addToggle(tabAdv,"onlyPlayers","Only Players","Target only player characters",false,function(v) setFeature("onlyPlayers",v) end)
NH.nameFilterBox=inst("TextBox",{Size=UDim2.new(1,-8,0,34),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0,PlaceholderText="Ignore names (comma list)",PlaceholderColor3=Color3.fromRGB(110,110,128),Text=NH.CFG.NameFilter or "",ClearTextOnFocus=false,TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12},tabAdv)
NH.corner(NH.nameFilterBox,10)
NH.stroke(NH.nameFilterBox,T.stroke,1,0.5)
inst("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)},NH.nameFilterBox)
NH.nameFilterBox:GetPropertyChangedSignal("Text"):Connect(function() NH.CFG.NameFilter=NH.nameFilterBox.Text end)

NH.addSection(tabAdv,"Health")
NH.addToggle(tabAdv,"errorRecovery","Automatic Error Recovery","If a feature breaks, turns it off and tells you",false,function(v) setFeature("errorRecovery",v) end)
NH.addToggle(tabAdv,"debugMode","Debug Mode","Prints what the hub does and shows a log",false,function(v) setFeature("debugMode",v) end)

local statsCard=inst("Frame",{Size=UDim2.new(1,-8,0,96),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabAdv)
NH.corner(statsCard,12)
inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text="REAL-TIME STATISTICS",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},statsCard)
NH.statsText=inst("TextLabel",{Size=UDim2.new(1,-28,0,62),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Loading...",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},statsCard)

local conflictCard=inst("Frame",{Size=UDim2.new(1,-8,0,70),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabAdv)
NH.corner(conflictCard,12)
inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text="FEATURE CONFLICT CHECK",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},conflictCard)
NH.conflictText=inst("TextLabel",{Size=UDim2.new(1,-28,0,36),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="No conflicts",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},conflictCard)

local dbgCard=inst("Frame",{Size=UDim2.new(1,-8,0,110),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabAdv)
NH.corner(dbgCard,12)
inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text="DEBUG LOG",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},dbgCard)
NH.debugText=inst("TextLabel",{Size=UDim2.new(1,-28,0,76),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Debug mode is off",TextColor3=T.text,Font=Enum.Font.Code,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},dbgCard)

-- tab button and selectTab chain
local ourFrame={adv=tabAdv}
local ourBtn=nil
local oldSelect=NH.selectTab
NH.selectTab=function(id)
	oldSelect(id)
	ourFrame.adv.Visible=(id=="adv")
	if ourBtn then NH.tw(ourBtn,0.18,{BackgroundTransparency=(id=="adv") and 0 or 1}) end
end
local b=inst("TextButton",{Size=UDim2.new(1,0,0,32),LayoutOrder=10,BackgroundColor3=T.card,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false},NH.sidebar)
NH.corner(b,10)
inst("TextLabel",{Size=UDim2.fromOffset(20,20),Position=UDim2.new(0,10,0.5,-10),BackgroundTransparency=1,Text="\u{25C6}",TextColor3=T.accent,Font=Enum.Font.SourceSansBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Center},b)
inst("TextLabel",{Size=UDim2.new(1,-36,0,20),Position=UDim2.new(0,34,0.5,-10),BackgroundTransparency=1,Text="Adv",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},b)
b.MouseEnter:Connect(function() if not ourFrame.adv.Visible then NH.tw(b,0.12,{BackgroundTransparency=0.6}) end end)
b.MouseLeave:Connect(function() if not ourFrame.adv.Visible then NH.tw(b,0.12,{BackgroundTransparency=1}) end end)
b.Activated:Connect(function() NH.selectTab("adv") end)
ourBtn=b
NH.selectTab("main")
