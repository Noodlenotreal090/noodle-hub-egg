-- Noodle Hub for SuperNations
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local LP=Players.LocalPlayer
local VERSION="1.1"

-- keys
local ALPHA="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local BASE_MIN=29453760
local SECRET=0x1F3B
local OWNER_KEY="NOODLE-OWNER-251-7Q9X"
local KEY_SITE="https://noodlenotreal090.github.io/noodle-hub-egg/"
local function idxOf(ch)
	local p=ALPHA:find(ch,1,true)
	if not p then return -1 end
	return p-1
end
local function keyChecksum(exp)
	local x=bit32.band(exp,0xFFFFFF)
	local t=bit32.band(x*40503,0xFFFFFFFF)
	return bit32.band(bit32.bxor(t,bit32.rshift(x,7),0x5A3C,SECRET),0xFFFF)
end
local function decodeKey(k)
	local a,b=string.match(k,"^NOODLE%-(%w%w%w%w)%-(%w%w%w%w)$")
	if not a then return nil end
	local chars=a..b
	local value=0
	for i=1,8 do
		local idx=idxOf(chars:sub(i,i))
		if idx<0 then return nil end
		value=value*32+idx
	end
	local exp=math.floor(value/65536)
	local c=value-exp*65536
	if exp<=0 or exp>=16777216 then return nil end
	if keyChecksum(exp)~=c then return nil end
	return exp
end
local function checkKey(text)
	local clean=string.upper(tostring(text or "")):gsub("%s","")
	if clean=="" then return nil,"empty" end
	if clean==OWNER_KEY then return "owner" end
	local exp=decodeKey(clean)
	if not exp then return nil,"invalid" end
	local nowOff=math.floor(os.time()/60)-BASE_MIN
	if nowOff>exp then return nil,"expired" end
	return "user",exp
end

-- helpers
local function mk(class,props,parent)
	local o=Instance.new(class)
	for k,v in pairs(props or {}) do o[k]=v end
	o.Parent=parent
	return o
end
local function corner(o,r)
	local c=Instance.new("UICorner")
	c.CornerRadius=UDim.new(0,r or 10)
	c.Parent=o
	return c
end
local function getChar()
	local c=LP.Character
	local hrp=c and c:FindFirstChild("HumanoidRootPart")
	local hum=c and c:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health>0 then return c,hrp,hum end
end
local function wordList(s)
	local out={}
	for w in string.gmatch(string.lower(s or ""),"([^,%s]+)") do
		if #w>0 then table.insert(out,w) end
	end
	return out
end
local function matchesAny(name,words)
	if #words==0 then return true end
	local n=string.lower(name or "")
	for _,w in ipairs(words) do
		if string.find(n,w,1,true) then return true end
	end
	return false
end
local function clearTags(tagmap)
	for k,v in pairs(tagmap) do
		if v and v.Parent then v:Destroy() end
		tagmap[k]=nil
	end
end
local function attr(name,default)
	local v=LP:GetAttribute(name)
	if v==nil then return default end
	return v
end

-- state
local T={gather=false,autoAll=false,infJump=false,playerEsp=false,objEsp=false}
local Cfg={Range=16,Speed=16,Jump=50,
	Keywords="harvest,pick,collect,corn,carrot,wheat,berry,berries,fiber,water,log",
	ObjKeywords="berry bush,corn plant,carrot plant,wheat,water well,anvil,furnace,crafting table,storage box,town hall,cow,plant fiber,gate,wagon",
	EspRange=150}
local threads={}
local infoByKey={}
local function startThread(id,fn)
	if threads[id] then return end
	threads[id]=true
	task.spawn(function()
		pcall(fn)
		threads[id]=nil
	end)
end

-- loops
local function firePrompt(p)
	if not p or not p.Parent or not p.Enabled then return end
	pcall(function() fireproximityprompt(p) end)
end
local function promptLoop(filtered)
	local nextScan=0
	local cache={}
	while (filtered and T.gather) or ((not filtered) and T.autoAll) do
		local _,hrp=getChar()
		if hrp then
			if os.clock()>=nextScan then
				nextScan=os.clock()+0.6
				cache={}
				local words=wordList(Cfg.Keywords)
				for _,d in ipairs(workspace:GetDescendants()) do
					if d:IsA("ProximityPrompt") and d.Enabled then
						local parent=d.Parent
						if parent and parent:IsA("BasePart") then
							local dist=(parent.Position-hrp.Position).Magnitude
							local hit=(not filtered) or matchesAny(d.Name,words) or matchesAny(parent.Name,words) or matchesAny(d.ActionText,words) or matchesAny(d.ObjectText,words)
							if dist<=Cfg.Range and hit then
								table.insert(cache,{p=d,dist=dist})
							end
						end
					end
				end
				table.sort(cache,function(a,b) return a.dist<b.dist end)
			end
			for _,e in ipairs(cache) do firePrompt(e.p) end
		end
		task.wait(0.35)
	end
end
local function playerEspLoop()
	local tags={}
	while T.playerEsp do
		local seen={}
		local _,myHrp=getChar()
		for _,pl in ipairs(Players:GetPlayers()) do
			if pl~=LP and pl.Character then
				local hrp=pl.Character:FindFirstChild("HumanoidRootPart")
				local hum=pl.Character:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health>0 then
					seen[pl]=true
					local tag=tags[pl]
					if not tag or not tag.Parent then
						tag=Instance.new("BillboardGui")
						tag.Size=UDim2.fromOffset(140,30)
						tag.AlwaysOnTop=true
						tag.Adornee=hrp
						tag.Parent=hrp
						local lbl=Instance.new("TextLabel")
						lbl.Size=UDim2.fromScale(1,1)
						lbl.BackgroundTransparency=1
						lbl.TextColor3=Color3.fromRGB(255,90,90)
						lbl.Font=Enum.Font.GothamBold
						lbl.TextSize=13
						lbl.TextStrokeTransparency=0.3
						lbl.Parent=tag
						tags[pl]=tag
					end
					local lbl=tag:FindFirstChildOfClass("TextLabel")
					local dist=myHrp and math.floor((hrp.Position-myHrp.Position).Magnitude) or 0
					if lbl then lbl.Text=pl.Name.." ["..math.floor(hum.Health).."] "..dist.."m" end
				end
			end
		end
		for pl,tag in pairs(tags) do
			if not seen[pl] then
				if tag and tag.Parent then tag:Destroy() end
				tags[pl]=nil
			end
		end
		task.wait(0.4)
	end
	clearTags(tags)
end
local function objEspLoop()
	local tags={}
	while T.objEsp do
		local seen={}
		local _,hrp=getChar()
		if hrp then
			local words=wordList(Cfg.ObjKeywords)
			local count=0
			for _,d in ipairs(workspace:GetDescendants()) do
				if count>=140 then break end
				if d:IsA("ProximityPrompt") and d.Enabled then
					local part=d.Parent
					if part and part:IsA("BasePart") and not seen[part] then
						local hit=matchesAny(d.ObjectText,words) or matchesAny(d.ActionText,words) or matchesAny(part.Name,words)
						if hit then
							local dist=(part.Position-hrp.Position).Magnitude
							if dist<=Cfg.EspRange then
								count=count+1
								seen[part]=true
								local tag=tags[part]
								if not tag or not tag.Parent then
									tag=Instance.new("BillboardGui")
									tag.Size=UDim2.fromOffset(130,30)
									tag.AlwaysOnTop=true
									tag.Adornee=part
									tag.Parent=part
									local lbl=Instance.new("TextLabel")
									lbl.Size=UDim2.fromScale(1,1)
									lbl.BackgroundTransparency=1
									lbl.TextColor3=Color3.fromRGB(255,220,90)
									lbl.Font=Enum.Font.GothamBold
									lbl.TextSize=11
									lbl.TextStrokeTransparency=0.3
									lbl.Parent=tag
									tags[part]=tag
								end
								local lbl=tag:FindFirstChildOfClass("TextLabel")
								local nm=tostring(d.ObjectText or "")
								if nm=="" then nm=part.Name end
								local act=tostring(d.ActionText or "")
								if lbl then lbl.Text=nm.." "..dist.."m\n"..act end
							end
						end
					end
				end
			end
		end
		for part,tag in pairs(tags) do
			if not seen[part] then
				if tag and tag.Parent then tag:Destroy() end
				tags[part]=nil
			end
		end
		task.wait(1)
	end
	clearTags(tags)
end
local function applyStats()
	local _,_,hum=getChar()
	if hum then
		hum.UseJumpPower=true
		hum.WalkSpeed=Cfg.Speed
		hum.JumpPower=Cfg.Jump
	end
end
local function startGather() startThread("gather",function() promptLoop(true) end) end
local function startAutoAll() startThread("autoAll",function() promptLoop(false) end) end
local function startPlayerEsp() startThread("playerEsp",playerEspLoop) end
local function startObjEsp() startThread("objEsp",objEspLoop) end

-- gui
local gui=mk("ScreenGui",{Name="NoodleHubSN",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},nil)
pcall(function() gui.Parent=game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent=LP:WaitForChild("PlayerGui") end
local OFFCOL=Color3.fromRGB(52,52,66)
local ONCOL=Color3.fromRGB(190,80,60)

-- key screen
local keyScreen=mk("Frame",{Size=UDim2.fromOffset(300,226),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=Color3.fromRGB(24,24,30)},gui)
corner(keyScreen,14)
mk("TextLabel",{Size=UDim2.new(1,0,0,34),Position=UDim2.fromOffset(0,10),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=Color3.fromRGB(255,255,255),Font=Enum.Font.GothamBold,TextSize=20},keyScreen)
mk("TextLabel",{Size=UDim2.new(1,0,0,18),Position=UDim2.fromOffset(0,44),BackgroundTransparency=1,Text="SuperNations",TextColor3=Color3.fromRGB(170,170,185),Font=Enum.Font.Gotham,TextSize=13},keyScreen)
local keyBox=mk("TextBox",{Size=UDim2.new(1,-32,0,38),Position=UDim2.fromOffset(16,72),BackgroundColor3=Color3.fromRGB(44,44,54),PlaceholderText="Key here",PlaceholderColor3=Color3.fromRGB(120,120,135),Text="",ClearTextOnFocus=false,TextColor3=Color3.fromRGB(255,255,255),Font=Enum.Font.Gotham,TextSize=14},keyScreen)
corner(keyBox,8)
local keyMsg=mk("TextLabel",{Size=UDim2.new(1,-32,0,16),Position=UDim2.fromOffset(16,114),BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(230,110,100),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local keyBtn=mk("TextButton",{Size=UDim2.new(1,-32,0,40),Position=UDim2.fromOffset(16,136),BackgroundColor3=Color3.fromRGB(60,110,200),Text="Unlock",TextColor3=Color3.fromRGB(255,255,255),Font=Enum.Font.GothamBold,TextSize=15},keyScreen)
corner(keyBtn,10)
local getKeyBtn=mk("TextButton",{Size=UDim2.new(1,-32,0,28),Position=UDim2.fromOffset(16,184),BackgroundColor3=Color3.fromRGB(54,54,64),Text="Get a Key (copies link)",TextColor3=Color3.fromRGB(220,220,230),Font=Enum.Font.Gotham,TextSize=12},keyScreen)
corner(getKeyBtn,8)

-- fab
local fab=mk("TextButton",{Name="ToggleButton",Size=UDim2.fromOffset(58,58),Position=UDim2.new(1,-78,1,-104),BackgroundColor3=Color3.fromRGB(100,64,200),Text="",Visible=false},gui)
corner(fab,999)
mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=28},fab)

-- panel
local panel=mk("Frame",{Size=UDim2.fromOffset(300,430),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=Color3.fromRGB(22,22,28),Visible=false},gui)
corner(panel,14)
local header=mk("Frame",{Size=UDim2.new(1,0,0,42),BackgroundTransparency=1},panel)
mk("TextLabel",{Size=UDim2.new(1,-50,0,42),Position=UDim2.fromOffset(14,0),BackgroundTransparency=1,Text="Noodle Hub  SuperNations",TextColor3=Color3.fromRGB(255,255,255),Font=Enum.Font.GothamBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left},header)
local closeBtn=mk("TextButton",{Size=UDim2.fromOffset(32,32),Position=UDim2.new(1,-40,0,5),BackgroundColor3=Color3.fromRGB(54,54,64),Text="X",TextColor3=Color3.fromRGB(220,220,230),Font=Enum.Font.GothamBold,TextSize=14},header)
corner(closeBtn,8)
local status=mk("TextLabel",{Size=UDim2.new(1,-28,0,18),Position=UDim2.fromOffset(14,42),BackgroundTransparency=1,Text="Ready",TextColor3=Color3.fromRGB(150,150,170),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},panel)

-- tabs
local tabNames={"Gather","Move","Visuals","Info"}
local tabs={}
local pages={}
for i,name in ipairs(tabNames) do
	local tb=mk("TextButton",{Size=UDim2.fromOffset(66,28),Position=UDim2.fromOffset(10+(i-1)*70,64),BackgroundColor3=OFFCOL,Text=name,TextColor3=Color3.fromRGB(220,220,230),Font=Enum.Font.GothamBold,TextSize=12},panel)
	corner(tb,8)
	tabs[name]=tb
	local pg=mk("ScrollingFrame",{Size=UDim2.new(1,-20,1,-108),Position=UDim2.fromOffset(10,98),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,Visible=false},panel)
	mk("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},pg)
	pages[name]=pg
end
local function showTab(name)
	for n,pg in pairs(pages) do pg.Visible=(n==name) end
	for n,tb in pairs(tabs) do tb.BackgroundColor3=(n==name) and Color3.fromRGB(60,110,200) or OFFCOL end
end
for name,tb in pairs(tabs) do
	tb.Activated:Connect(function() showTab(name) end)
end

local function addSection(pg,text)
	return mk("TextLabel",{Size=UDim2.new(1,-6,0,18),BackgroundTransparency=1,Text=string.upper(text),TextColor3=Color3.fromRGB(148,148,166),Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},pg)
end
local function addToggle(pg,id,text)
	local b=mk("TextButton",{Size=UDim2.new(1,-6,0,38),BackgroundColor3=OFFCOL,Text=text..": OFF",TextColor3=Color3.fromRGB(240,240,246),Font=Enum.Font.GothamBold,TextSize=13},pg)
	corner(b,10)
	b.Activated:Connect(function()
		T[id]=not T[id]
		b.Text=text..(T[id] and ": ON" or ": OFF")
		b.BackgroundColor3=T[id] and ONCOL or OFFCOL
		if id=="gather" then startGather() end
		if id=="autoAll" then startAutoAll() end
		if id=="playerEsp" then startPlayerEsp() end
		if id=="objEsp" then startObjEsp() end
	end)
	return b
end
local function addButtonRow(pg,labels,onPick)
	local row=mk("Frame",{Size=UDim2.new(1,-6,0,34),BackgroundTransparency=1},pg)
	mk("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},row)
	for i,label in ipairs(labels) do
		local b=mk("TextButton",{Size=UDim2.fromOffset(84,32),BackgroundColor3=OFFCOL,Text=label,TextColor3=Color3.fromRGB(240,240,246),Font=Enum.Font.GothamBold,TextSize=12},row)
		corner(b,8)
		b.Activated:Connect(function() onPick(i,label) end)
	end
	return row
end
local function addTextBox(pg,placeholder,text,onDone)
	local box=mk("TextBox",{Size=UDim2.new(1,-6,0,34),BackgroundColor3=Color3.fromRGB(34,34,44),PlaceholderText=placeholder,PlaceholderColor3=Color3.fromRGB(110,110,128),Text=text or "",ClearTextOnFocus=false,TextColor3=Color3.fromRGB(240,240,246),Font=Enum.Font.Gotham,TextSize=12},pg)
	corner(box,8)
	box.FocusLost:Connect(function() onDone(box.Text) end)
	return box
end

-- gather page
local gpage=pages.Gather
addSection(gpage,"auto")
addToggle(gpage,"gather","Auto Gather")
addToggle(gpage,"autoAll","Auto Prompt (all)")
addSection(gpage,"prompt keywords (harvest, pick, water...)")
addTextBox(gpage,"harvest,pick,collect...",Cfg.Keywords,function(txt) Cfg.Keywords=txt end)
addSection(gpage,"range")
local rngLbl=mk("TextLabel",{Size=UDim2.new(1,-6,0,18),BackgroundTransparency=1,Text="Range: "..Cfg.Range,TextColor3=Color3.fromRGB(170,170,185),Font=Enum.Font.Gotham,TextSize=12},gpage)
addButtonRow(gpage,{"8","16","30","50"},function(i,label)
	Cfg.Range=tonumber(label) or 16
	rngLbl.Text="Range: "..Cfg.Range
	status.Text="Prompt range set to "..Cfg.Range
end)

-- move page
local mpage=pages.Move
addSection(mpage,"walk speed")
addButtonRow(mpage,{"16","40","80","150"},function(i,label)
	Cfg.Speed=tonumber(label) or 16
	applyStats()
	status.Text="WalkSpeed set to "..Cfg.Speed
end)
addSection(mpage,"jump power")
addButtonRow(mpage,{"50","120","250","400"},function(i,label)
	Cfg.Jump=tonumber(label) or 50
	applyStats()
	status.Text="JumpPower set to "..Cfg.Jump
end)
addSection(mpage,"extras")
addToggle(mpage,"infJump","Infinite Jump")
LP.CharacterAdded:Connect(function()
	task.wait(0.5)
	applyStats()
end)
UIS.JumpRequest:Connect(function()
	if T.infJump then
		local _,_,hum=getChar()
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

-- visuals page
local vpage=pages.Visuals
addSection(vpage,"esp")
addToggle(vpage,"playerEsp","Player ESP")
addToggle(vpage,"objEsp","Prompt ESP (objects)")
addSection(vpage,"object keywords (berry bush, anvil...)")
addTextBox(vpage,"berry bush,corn plant...",Cfg.ObjKeywords,function(txt) Cfg.ObjKeywords=txt end)
addSection(vpage,"esp range")
local espLbl=mk("TextLabel",{Size=UDim2.new(1,-6,0,18),BackgroundTransparency=1,Text="Range: "..Cfg.EspRange,TextColor3=Color3.fromRGB(170,170,185),Font=Enum.Font.Gotham,TextSize=12},vpage)
addButtonRow(vpage,{"80","150","300","600"},function(i,label)
	Cfg.EspRange=tonumber(label) or 150
	espLbl.Text="Range: "..Cfg.EspRange
	status.Text="ESP range set to "..Cfg.EspRange
end)

-- info page
local ipage=pages.Info
addSection(ipage,"live stats")
local function addInfo(key,text)
	local l=mk("TextLabel",{Size=UDim2.new(1,-6,0,30),BackgroundColor3=Color3.fromRGB(30,30,38),Text=text,TextColor3=Color3.fromRGB(230,230,240),Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Center},ipage)
	corner(l,8)
	infoByKey[key]=l
	return l
end
addInfo("Job","Job: --")
addInfo("Credits","Credits: --   Town Lv: --")
addInfo("Vitals","Hunger: --   Stamina: --")
addInfo("Age","Age: --   Powers: --")
addInfo("FPS","FPS: --")
addInfo("Players","Players: --")
addInfo("Game","SuperNations  v"..VERSION)
addInfo("Place","Place ID: "..tostring(game.PlaceId))

showTab("Gather")

-- unlock
local unlocked=false
local keyValue=""
local function unlockHub(save)
	if unlocked then return end
	unlocked=true
	keyScreen.Visible=false
	panel.Visible=true
	fab.Visible=true
	if save then
		pcall(function() writefile("NoodleHubKey2.txt",keyValue) end)
	end
end
local function tryKey()
	local clean=string.upper(tostring(keyBox.Text or "")):gsub("%s","")
	local kind,res=checkKey(clean)
	if kind then
		keyValue=clean
		unlockHub(true)
	elseif res=="expired" then
		keyMsg.Text="Key expired. Get a new one."
	else
		keyMsg.Text="Wrong key. Try again."
	end
end
keyBtn.Activated:Connect(tryKey)
keyBox.FocusLost:Connect(function(enter) if enter then tryKey() end end)
getKeyBtn.Activated:Connect(function()
	pcall(function() setclipboard(KEY_SITE) end)
	keyMsg.TextColor3=Color3.fromRGB(120,220,140)
	keyMsg.Text="Link copied. Open it in a browser."
end)
pcall(function()
	if isfile("NoodleHubKey2.txt") then
		local saved=string.upper(tostring(readfile("NoodleHubKey2.txt") or "")):gsub("%s","")
		if checkKey(saved) then
			keyValue=saved
			keyBox.Text=saved
			unlockHub(false)
		end
	end
end)

-- drag
local dragging,dragStart,startPos=false,nil,nil
header.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		dragging=true
		dragStart=input.Position
		startPos=panel.Position
		input.Changed:Connect(function()
			if input.UserInputState==Enum.UserInputState.End then dragging=false end
		end)
	end
end)
UIS.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
		local delta=input.Position-dragStart
		panel.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
	end
end)
fab.Activated:Connect(function() panel.Visible=not panel.Visible end)
closeBtn.Activated:Connect(function() panel.Visible=false end)

-- fps and info loop
task.spawn(function()
	local frames=0
	local fps=60
	local lastT=os.clock()
	RunService.RenderStepped:Connect(function()
		frames=frames+1
		local now=os.clock()
		if now-lastT>=1 then
			fps=math.floor(frames/(now-lastT)+0.5)
			frames=0
			lastT=now
		end
	end)
	while true do
		if infoByKey.Job then infoByKey.Job.Text="Job: "..tostring(attr("Job","?")) end
		if infoByKey.Credits then infoByKey.Credits.Text="Credits: "..tostring(attr("Credits",0)).."   Town Lv: "..tostring(attr("TownLevel",1)) end
		if infoByKey.Vitals then infoByKey.Vitals.Text="Hunger: "..tostring(math.floor(tonumber(attr("Hunger",0)) or 0)).."   Stamina: "..tostring(math.floor(tonumber(attr("LocalStamina",0)) or 0)) end
		if infoByKey.Age then infoByKey.Age.Text="Age: "..tostring(attr("AgeYears",0)).."   Powers: "..(attr("PowersUnlocked",false) and "yes" or "no") end
		if infoByKey.FPS then infoByKey.FPS.Text="FPS: "..fps end
		if infoByKey.Players then infoByKey.Players.Text="Players: "..#Players:GetPlayers() end
		task.wait(0.5)
	end
end)

_G.NoodleSNStop=function()
	for k in pairs(T) do T[k]=false end
end

print("Noodle Hub SuperNations loaded")
