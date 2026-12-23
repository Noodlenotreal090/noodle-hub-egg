-- Noodle Hub UI part 2: Kingdom and Movement
local NH=_G.NoodleNH
local T=NH.Theme
local inst=NH.inst
local setFeature=function(id,on) NH.setFeature(id,on) end

local tabKingdom=NH.makeTab()
local tabMovement=NH.makeTab()

NH.addSection(tabKingdom,"Kingdom")
NH.addSection(tabMovement,"Movement")

local function card(parent,height,title)
	local c=inst("Frame",{Size=UDim2.new(1,-8,0,height),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},parent)
	NH.corner(c,12)
	if title then
		inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text=title,TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},c)
	end
	return c
end

-- KINGDOM
NH.kingdomStatusLabel=card(tabKingdom,92,"Kingdom status")
inst("TextLabel",{Size=UDim2.new(1,-28,0,58),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Turn on Kingdom Status Display",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},NH.kingdomStatusLabel)
NH.kingdomStatusText=NH.kingdomStatusLabel:FindFirstChildOfClass("TextLabel")

NH.addToggle(tabKingdom,"kingdomStatus","Kingdom Status Display","Shows your kingdom name, level and main stats",false,function(v) setFeature("kingdomStatus",v) end)
NH.addToggle(tabKingdom,"levelTracker","Kingdom Level Tracker","Shows your level and time played",false,function(v) setFeature("levelTracker",v) end)
NH.addToggle(tabKingdom,"upgradeNotif","Upgrade Notifications","Pops up a message when your level or stats go up",false,function(v) setFeature("upgradeNotif",v) end)

NH.addToggle(tabKingdom,"territoryInfo","Territory Information","Shows territory names and distance",false,function(v) setFeature("territoryInfo",v) end)
NH.territoryCard=card(tabKingdom,70,"Territory")
NH.territoryText=inst("TextLabel",{Size=UDim2.new(1,-28,0,36),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Off",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},NH.territoryCard)

NH.addToggle(tabKingdom,"allianceInfo","Alliance Information","Shows your team and alliance data",false,function(v) setFeature("allianceInfo",v) end)
NH.allianceCard=card(tabKingdom,70,"Alliance")
NH.allianceText=inst("TextLabel",{Size=UDim2.new(1,-28,0,36),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Off",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},NH.allianceCard)

NH.addToggle(tabKingdom,"resourceTracker","Kingdom Resource Tracker","Shows gold, wood, food and other resources",false,function(v) setFeature("resourceTracker",v) end)
NH.resourceCard=card(tabKingdom,96,"Resources")
NH.resourceText=inst("TextLabel",{Size=UDim2.new(1,-28,0,62),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Off",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},NH.resourceCard)

NH.addToggle(tabKingdom,"leaderboard","Kingdom Leaderboard","Shows the top players by main stat",false,function(v) setFeature("leaderboard",v) end)
NH.leaderboardCard=card(tabKingdom,110,"Leaderboard")
NH.leaderboardText=inst("TextLabel",{Size=UDim2.new(1,-28,0,76),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text="Off",TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},NH.leaderboardCard)

NH.addToggle(tabKingdom,"eventAlerts","Kingdom Event Alerts","Pops up a message when an event shows up in the map",false,function(v) setFeature("eventAlerts",v) end)

-- MOVEMENT
NH.addToggle(tabMovement,"walkSpeed","WalkSpeed Adjustment","Uses the WalkSpeed slider value",false,function(v) setFeature("walkSpeed",v) end)
NH.addSlider(tabMovement,"WalkSpeed",8,120,16,1,"",function(v) NH.CFG.WalkSpeed=v if NH.applySpeed then NH.applySpeed() end end)
NH.addToggle(tabMovement,"jumpPower","JumpPower Adjustment","Uses the JumpPower slider value",false,function(v) setFeature("jumpPower",v) end)
NH.addSlider(tabMovement,"JumpPower",40,200,50,5,"",function(v) NH.CFG.JumpPower=v if NH.applyJump then NH.applyJump() end end)
NH.addToggle(tabMovement,"sprint","Sprint Toggle","Hold the sprint key to run faster",false,function(v) setFeature("sprint",v) end)
NH.addToggle(tabMovement,"infStamina","Infinite Stamina","Keeps stamina full if the game has stamina",false,function(v) setFeature("infStamina",v) end)
NH.addDropdown(tabMovement,"Movement preset","Quick speed and jump values",{"Normal","Fast","Very Fast","Slow"},"Normal",function(v)
	NH.applyPreset(v)
end)
NH.addDropdown(tabMovement,"Block keybind","Key for Auto Block",{"F","E","Q","R","G","X","C","V","LeftShift","LeftControl"},NH.CFG.BlockKey,function(v) NH.CFG.BlockKey=v end)
NH.addDropdown(tabMovement,"Parry keybind","Key for Auto Parry",{"E","F","Q","R","G","X","C","V","LeftShift","LeftControl"},NH.CFG.ParryKey,function(v) NH.CFG.ParryKey=v end)
NH.addDropdown(tabMovement,"Dodge keybind","Key for Auto Dodge",{"Q","E","F","R","G","X","C","V","LeftShift","LeftControl"},NH.CFG.DodgeKey,function(v) NH.CFG.DodgeKey=v end)
NH.addDropdown(tabMovement,"Sprint keybind","Hold this key to sprint",{"LeftShift","LeftControl","F","E","Q","R","G","X","C","V"},"LeftShift",function(v) NH.CFG.SprintKey=v end)

-- add tab buttons and extend selectTab
local ourFrames={kingdom=tabKingdom,movement=tabMovement}
local ourButtons={}
local oldSelect=NH.selectTab
NH.selectTab=function(id)
	oldSelect(id)
	for tid,frame in pairs(ourFrames) do frame.Visible=(tid==id) end
	for tid,b in pairs(ourButtons) do NH.tw(b,0.18,{BackgroundTransparency=(tid==id) and 0 or 1}) end
end
local defs={
	{id="kingdom",label="Kingdom",icon="\u{2655}",order=7},
	{id="movement",label="Move",icon="\u{27A4}",order=8},
}
for _,def in ipairs(defs) do
	local b=inst("TextButton",{Size=UDim2.new(1,0,0,38),LayoutOrder=def.order,BackgroundColor3=T.card,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false},NH.sidebar)
	NH.corner(b,10)
	local bar=inst("Frame",{Size=UDim2.fromOffset(3,18),Position=UDim2.new(0,-6,0.5,-9),BackgroundColor3=T.accent,BorderSizePixel=0,Visible=false,Name="Bar"},b)
	NH.corner(bar,999)
	inst("TextLabel",{Size=UDim2.fromOffset(20,20),Position=UDim2.fromOffset(10,9),BackgroundTransparency=1,Text=def.icon,TextColor3=T.accent,Font=Enum.Font.SourceSansBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Center},b)
	inst("TextLabel",{Size=UDim2.new(1,-36,1,0),Position=UDim2.fromOffset(34,0),BackgroundTransparency=1,Text=def.label,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},b)
	b.MouseEnter:Connect(function() if not ourFrames[def.id].Visible then NH.tw(b,0.12,{BackgroundTransparency=0.6}) end end)
	b.MouseLeave:Connect(function() if not ourFrames[def.id].Visible then NH.tw(b,0.12,{BackgroundTransparency=1}) end end)
	b.Activated:Connect(function() NH.selectTab(def.id) end)
	ourButtons[def.id]=b
end
NH.selectTab("main")
