-- Noodle Hub UI
local NH=_G.NoodleNH
local T=NH.Theme
local setFeature=function(id,on) NH.setFeature(id,on) end

local tabMain=NH.makeTab()
local tabBuild=NH.makeTab()
local tabCombat=NH.makeTab()
local tabVisuals=NH.makeTab()
local tabUnits=NH.makeTab()
local tabSettings=NH.makeTab()

NH.addSection(tabMain,"General")
NH.addSection(tabBuild,"Kingdom")
NH.addSection(tabCombat,"Army and combat")
NH.addSection(tabVisuals,"ESP and visuals")
NH.addSection(tabUnits,"Your units")
NH.addSection(tabSettings,"Tuning")

-- MAIN
NH.addToggle(tabMain,"afk","Anti AFK","Stops the game from kicking you for being idle",false,function(v) setFeature("afk",v) end)
NH.addToggle(tabMain,"giftEsp","Gift ESP","Shows every Christmas gift with its distance",false,function(v) setFeature("giftEsp",v) end)
NH.addToggle(tabMain,"collect","Gift Collector","Walks to the nearest gift and grabs it",false,function(v) setFeature("collect",v) end)
NH.addToggle(tabMain,"campEsp","Camp ESP","Shows bandit camps with their distance",false,function(v) setFeature("campEsp",v) end)
NH.addToggle(tabMain,"prompts","Auto Prompts","Presses prompts near gifts, camps and gates",false,function(v) setFeature("prompts",v) end)

-- BUILD
NH.addDropdown(tabBuild,"Build choice","Which building Auto Build picks first",{"Barracks","ArcheryRange","Stable","GoldMine"},NH.buildChoice,function(v) NH.buildChoice=v end)
NH.addToggle(tabBuild,"build","Auto Build","Opens the build menu, places a building, then upgrades",false,function(v) setFeature("build",v) end)

-- COMBAT
NH.addToggle(tabCombat,"army","Army Attack","Sends the Attack order to your army every few seconds",false,function(v) setFeature("army",v) end)
NH.addToggle(tabCombat,"attack","Auto Attack","Repeats a click for melee combat",false,function(v) setFeature("attack",v) end)
NH.addToggle(tabCombat,"autoTarget","Auto Target Enemies","Points your camera at the nearest enemy",false,function(v) setFeature("autoTarget",v) end)
NH.addToggle(tabCombat,"killAura","Kill Aura","Attacks every enemy inside your aura range",false,function(v) setFeature("killAura",v) end)
NH.addToggle(tabCombat,"autoBlock","Auto Block","Holds the block key when an enemy is close",false,function(v) setFeature("autoBlock",v) end)
NH.addToggle(tabCombat,"autoDodge","Auto Dodge","Taps the dodge key when an enemy moves close",false,function(v) setFeature("autoDodge",v) end)
NH.addToggle(tabCombat,"autoParry","Auto Parry","Taps the parry key when an enemy is close",false,function(v) setFeature("autoParry",v) end)
NH.addToggle(tabCombat,"hitbox","Hitbox Visualizer","Draws red boxes on enemies near you",false,function(v) setFeature("hitbox",v) end)
NH.addToggle(tabCombat,"dmgCounter","Damage Counter","Counts damage you deal and kills",false,function(v) setFeature("dmgCounter",v) end)
NH.addToggle(tabCombat,"combatNotif","Combat Notifications","Shows damage and kill messages on screen",false,function(v) setFeature("combatNotif",v) end)

do
	local card=NH.inst("Frame",{Size=UDim2.new(1,-8,0,74),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabCombat)
	NH.corner(card,12)
	NH.inst("TextLabel",{Size=UDim2.new(1,-100,0,16),Position=UDim2.fromOffset(14,12),BackgroundTransparency=1,Text="Damage Counter",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},card)
	NH.dmgLabel=NH.inst("TextLabel",{Size=UDim2.new(1,-100,0,28),Position=UDim2.fromOffset(14,34),BackgroundTransparency=1,Text="Damage: 0   Kills: 0",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=18,TextXAlignment=Enum.TextXAlignment.Left},card)
	local reset=NH.inst("TextButton",{Size=UDim2.fromOffset(70,26),Position=UDim2.new(1,-84,0.5,-13),BackgroundColor3=T.cardHover,BorderSizePixel=0,Text="Reset",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=12,AutoButtonColor=false},card)
	NH.corner(reset,8)
	reset.Activated:Connect(function() NH.resetDamage() end)
end

-- VISUALS
NH.addToggle(tabVisuals,"playerEsp","Player ESP","Shows other players with name and distance",false,function(v) setFeature("playerEsp",v) end)
NH.addToggle(tabVisuals,"enemyEsp","Enemy ESP","Shows enemies with name and distance",false,function(v) setFeature("enemyEsp",v) end)
NH.addToggle(tabVisuals,"npcEsp","NPC ESP","Shows NPCs and villagers",false,function(v) setFeature("npcEsp",v) end)
NH.addToggle(tabVisuals,"chestEsp","Chest ESP","Shows chests, crates and treasure",false,function(v) setFeature("chestEsp",v) end)
NH.addToggle(tabVisuals,"resourceEsp","Resource ESP","Shows trees, rocks, ore, gold and wood",false,function(v) setFeature("resourceEsp",v) end)
NH.addToggle(tabVisuals,"distance","Distance Display","Adds the distance in meters to each tag",false,function(v) setFeature("distance",v) end)
NH.addToggle(tabVisuals,"healthBars","Health Bars","Shows a health bar under enemy and player names",false,function(v) setFeature("healthBars",v) end)
NH.addToggle(tabVisuals,"tracers","Tracers","Draws lines from your screen to each target",false,function(v) setFeature("tracers",v) end)
NH.addToggle(tabVisuals,"nameTags","Name Tags","Shows the name of each target",false,function(v) setFeature("nameTags",v) end)
NH.addToggle(tabVisuals,"teamCheck","Team Check","Skips players and units on your own team",false,function(v) setFeature("teamCheck",v) end)
NH.addDropdown(tabVisuals,"ESP color","Changes the color of ESP tags and tracers",{"Violet","Cyan","Lime","Red","Gold"},NH.CFG.EspColor,function(v) NH.CFG.EspColor=v end)

-- UNITS
local unitsTotalLabel,unitsListLabel
do
	local card=NH.inst("Frame",{Size=UDim2.new(1,-8,0,88),LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabUnits)
	NH.corner(card,12)
	NH.inst("TextLabel",{Size=UDim2.new(1,-28,0,16),Position=UDim2.fromOffset(14,12),BackgroundTransparency=1,Text="Units on the map",TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},card)
	unitsTotalLabel=NH.inst("TextLabel",{Size=UDim2.new(1,-28,0,36),Position=UDim2.fromOffset(14,32),BackgroundTransparency=1,Text="0",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=28,TextXAlignment=Enum.TextXAlignment.Left},card)
	NH.inst("TextLabel",{Size=UDim2.new(1,-28,0,14),Position=UDim2.fromOffset(14,66),BackgroundTransparency=1,Text="Refresh every 2s while this tab is open",TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},card)
	local listCard=NH.inst("Frame",{Size=UDim2.new(1,-8,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=NH.nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabUnits)
	NH.corner(listCard,12)
	NH.inst("UIPadding",{PaddingTop=UDim.new(0,12),PaddingBottom=UDim.new(0,12),PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},listCard)
	NH.inst("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder},listCard)
	unitsListLabel=NH.inst("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Text="No units found yet",TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},listCard)
end
NH.unitsTotalLabel=unitsTotalLabel NH.unitsListLabel=unitsListLabel

-- SETTINGS
NH.addSlider(tabSettings,"Prompt range",6,24,NH.CFG.PromptRange,1," m",function(v) NH.CFG.PromptRange=v end)
NH.addSlider(tabSettings,"Attack delay",0.05,0.5,NH.CFG.AttackDelay,0.05," s",function(v) NH.CFG.AttackDelay=v end)
NH.addSlider(tabSettings,"Build delay",0.6,3,NH.CFG.BuildEvery,0.2," s",function(v) NH.CFG.BuildEvery=v end)
NH.addSlider(tabSettings,"Army order delay",1,10,NH.CFG.ArmyEvery,1," s",function(v) NH.CFG.ArmyEvery=v end)
NH.addSlider(tabSettings,"Anti AFK delay",20,90,NH.CFG.AfkEvery,5," s",function(v) NH.CFG.AfkEvery=v end)
NH.addSlider(tabSettings,"Walk step delay",0.05,0.4,NH.CFG.MoveDelay,0.05," s",function(v) NH.CFG.MoveDelay=v end)
NH.addSlider(tabSettings,"Visual range",20,200,NH.CFG.VisualRange,10," m",function(v) NH.CFG.VisualRange=v end)
NH.addSlider(tabSettings,"Target range",5,80,NH.CFG.TargetRange,5," m",function(v) NH.CFG.TargetRange=v end)
NH.addSlider(tabSettings,"Aura range",4,30,NH.CFG.AuraRange,2," m",function(v) NH.CFG.AuraRange=v end)
NH.addSlider(tabSettings,"Block range",3,20,NH.CFG.BlockRange,1," m",function(v) NH.CFG.BlockRange=v end)

-- TABS
local tabButtons={}
local tabDefs={
	{id="main",label="Main",icon="\u{25C8}"},
	{id="build",label="Build",icon="\u{25B2}"},
	{id="combat",label="Combat",icon="\u{2694}"},
	{id="visuals",label="Visuals",icon="\u{25C9}"},
	{id="units",label="Units",icon="\u{25A4}"},
	{id="settings",label="Settings",icon="\u{2699}"},
}
local tabFrames={main=tabMain,build=tabBuild,combat=tabCombat,visuals=tabVisuals,units=tabUnits,settings=tabSettings}
function NH.selectTab(id)
	for tid,b in pairs(tabButtons) do
		local active=tid==id
		NH.tw(b,0.18,{BackgroundTransparency=active and 0 or 1,BackgroundColor3=T.card})
		local bar=b:FindFirstChild("Bar")
		if bar then bar.Visible=active end
		if tabFrames[tid] then tabFrames[tid].Visible=active end
	end
	if id=="units" and NH.updateUnits then pcall(NH.updateUnits) end
end
for i,def in ipairs(tabDefs) do
	local b=NH.inst("TextButton",{Size=UDim2.new(1,0,0,38),LayoutOrder=i,BackgroundColor3=T.card,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false},NH.sidebar)
	NH.corner(b,10)
	local bar=NH.inst("Frame",{Size=UDim2.fromOffset(3,18),Position=UDim2.new(0,-6,0.5,-9),BackgroundColor3=T.accent,BorderSizePixel=0,Visible=false,Name="Bar"},b)
	NH.corner(bar,999)
	NH.inst("TextLabel",{Size=UDim2.fromOffset(20,20),Position=UDim2.fromOffset(10,9),BackgroundTransparency=1,Text=def.icon,TextColor3=T.accent,Font=Enum.Font.SourceSansBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Center},b)
	NH.inst("TextLabel",{Size=UDim2.new(1,-36,1,0),Position=UDim2.fromOffset(34,0),BackgroundTransparency=1,Text=def.label,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},b)
	b.MouseEnter:Connect(function() if not tabFrames[def.id].Visible then NH.tw(b,0.12,{BackgroundTransparency=0.6}) end end)
	b.MouseLeave:Connect(function() if not tabFrames[def.id].Visible then NH.tw(b,0.12,{BackgroundTransparency=1}) end end)
	b.Activated:Connect(function() NH.selectTab(def.id) end)
	tabButtons[def.id]=b
end
NH.tabButtons=tabButtons
NH.selectTab("main")

task.spawn(function()
	while true do
		task.wait(2)
		if tabUnits.Visible and NH.updateUnits then pcall(NH.updateUnits) end
	end
end)
