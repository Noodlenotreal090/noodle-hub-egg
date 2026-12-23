-- Noodle Hub core
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local TS=game:GetService("TweenService")
local LP=Players.LocalPlayer
local NH={}
_G.NoodleNH=NH
NH.Players=Players NH.UIS=UIS NH.TS=TS NH.LP=LP
NH.KEY_SITE="https://noodlenotreal090.github.io/noodle-hub-egg/"
NH.OWNER_KEY="NOODLE-OWNER-251-7Q9X"
NH.CFG={MoveDelay=0.15,AttackDelay=0.15,AfkEvery=40,PromptRange=14,BuildEvery=1.2,ArmyEvery=3,VisualRange=80,TargetRange=30,AuraRange=12,BlockRange=10,EspColor="Violet",BlockKey="F",ParryKey="E",DodgeKey="Q"}
NH.flags={}
NH.scanCaches={}
NH.espTags={}
NH.buildChoice="Barracks"
NH.firesignal=nil
pcall(function() NH.firesignal=firesignal end)

-- keys
local ALPHA="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local BASE_MIN=29453760
local SECRET=0x1F3B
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
NH.decodeKey=decodeKey
function NH.checkKey(text)
	local clean=string.upper(tostring(text or "")):gsub("%s","")
	if clean=="" then return nil,"empty" end
	if clean==NH.OWNER_KEY then return "owner" end
	local exp=decodeKey(clean)
	if not exp then return nil,"invalid" end
	local nowOff=math.floor(os.time()/60)-BASE_MIN
	if nowOff>exp then return nil,"expired" end
	return "user",exp
end
function NH.keyInfo(text)
	local clean=string.upper(tostring(text or "")):gsub("%s","")
	if clean==NH.OWNER_KEY then return "owner" end
	local exp=decodeKey(clean)
	if not exp then return nil end
	local nowOff=math.floor(os.time()/60)-BASE_MIN
	if nowOff>exp then return "expired" end
	return "user",(exp-nowOff)*60
end

-- helpers
function NH.getChar()
	local c=LP.Character
	local hrp=c and c:FindFirstChild("HumanoidRootPart")
	local hum=c and c:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health>0 then return c,hrp,hum end
end
function NH.walkTo(pos,timeout,isActive)
	local _,hrp,hum=NH.getChar()
	if not hrp or not hum then return false end
	local t0=os.clock()
	while isActive() and os.clock()-t0<(timeout or 15) do
		local _,h2,hu2=NH.getChar()
		if not h2 then return false end
		local flat=Vector3.new(pos.X,h2.Position.Y,pos.Z)
		if (h2.Position-flat).Magnitude<=4 then return true end
		hu2:MoveTo(flat)
		task.wait(NH.CFG.MoveDelay)
	end
	return false
end
function NH.anyActive()
	for _,v in pairs(NH.flags) do if v then return true end end
	return false
end
function NH.scanNamed(keyword)
	local c=NH.scanCaches[keyword]
	if c and os.clock()-c.at<2 then return c.list end
	local out,seen={},{}
	for _,d in ipairs(workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model")) and d.Name:lower():find(keyword:lower(),1,true) then
			local part=d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart",true)
			if part and not seen[part] then seen[part]=true table.insert(out,{part=part,obj=d}) end
		end
	end
	NH.scanCaches[keyword]={list=out,at=os.clock()}
	return out
end
function NH.getGui(path)
	local pg=LP:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local node=pg
	for part in string.gmatch(path,"[^%.]+") do
		node=node and node:FindFirstChild(part)
		if not node then return nil end
	end
	return node
end
function NH.press(btn)
	if not btn or not NH.firesignal then return false end
	pcall(function() NH.firesignal(btn.Activated) end)
	return true
end
function NH.sameTeam(model)
	local ok,res=pcall(function()
		if model.Team~=nil and LP.Team~=nil then return model.Team==LP.Team end
		if model:GetAttribute("Team")~=nil then return model:GetAttribute("Team")==LP:GetAttribute("Team") end
		return false
	end)
	return ok and res
end
function NH.hasWord(n,list)
	n=string.lower(n)
	for _,w in ipairs(list) do if string.find(n,w,1,true) then return true end end
	return false
end

-- theme/ui helpers
local Theme={panel=Color3.fromRGB(22,22,28),card=Color3.fromRGB(30,30,38),cardHover=Color3.fromRGB(40,40,52),stroke=Color3.fromRGB(52,52,68),text=Color3.fromRGB(240,240,246),dim=Color3.fromRGB(148,148,166),accent=Color3.fromRGB(124,92,255),accent2=Color3.fromRGB(64,140,255),off=Color3.fromRGB(52,52,66)}
NH.Theme=Theme
local function inst(class,props,parent)
	local o=Instance.new(class)
	for k,v in pairs(props or {}) do o[k]=v end
	o.Parent=parent
	return o
end
NH.inst=inst
NH.corner=function(o,r)
	local c=Instance.new("UICorner")
	c.CornerRadius=((r or 10)>=999) and UDim.new(1,0) or UDim.new(0,r or 10)
	c.Parent=o
	return c
end
NH.stroke=function(o,color,th,tr)
	return inst("UIStroke",{Color=color or Theme.stroke,Thickness=th or 1,Transparency=tr or 0.35,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o)
end
NH.grad=function(o,c1,c2,rot)
	return inst("UIGradient",{Color=ColorSequence.new(c1,c2),Rotation=rot or 90},o)
end
NH.tw=function(o,time,props,style)
	local t=TS:Create(o,TweenInfo.new(time,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
	t:Play()
	return t
end

local gui=inst("ScreenGui",{Name="NoodleHubSiege",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},nil)
pcall(function() gui.Parent=game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent=LP:WaitForChild("PlayerGui") end
NH.gui=gui
local order=0
NH.nextOrder=function() order=order+1 return order end

-- key screen
local keyScreen=inst("Frame",{Size=UDim2.fromOffset(320,272),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=Theme.panel,BorderSizePixel=0},gui)
NH.corner(keyScreen,16) NH.stroke(keyScreen) NH.grad(keyScreen,Color3.fromRGB(26,26,34),Color3.fromRGB(17,17,22),90)
NH.keyScale=inst("UIScale",{Scale=1},keyScreen)
NH.keyScreen=keyScreen
inst("TextLabel",{Size=UDim2.fromOffset(34,34),Position=UDim2.fromOffset(18,14),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=26},keyScreen)
inst("TextLabel",{Size=UDim2.new(1,-70,0,30),Position=UDim2.fromOffset(58,20),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=20,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local ka=inst("Frame",{Size=UDim2.fromOffset(46,3),Position=UDim2.fromOffset(18,54),BackgroundColor3=Theme.accent,BorderSizePixel=0},keyScreen)
NH.corner(ka,999) NH.grad(ka,Theme.accent,Theme.accent2,0)
inst("TextLabel",{Size=UDim2.new(1,-36,0,18),Position=UDim2.fromOffset(18,70),BackgroundTransparency=1,Text="Enter your key to unlock",TextColor3=Theme.dim,Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local keyBox=inst("TextBox",{Size=UDim2.new(1,-36,0,38),Position=UDim2.fromOffset(18,98),BackgroundColor3=Color3.fromRGB(34,34,44),BorderSizePixel=0,PlaceholderText="Key here",PlaceholderColor3=Color3.fromRGB(110,110,128),Text="",ClearTextOnFocus=false,TextColor3=Theme.text,Font=Enum.Font.Gotham,TextSize=14},keyScreen)
NH.corner(keyBox,10) NH.stroke(keyBox,Theme.stroke,1,0.5)
inst("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},keyBox)
local keyMsg=inst("TextLabel",{Size=UDim2.new(1,-36,0,16),Position=UDim2.fromOffset(18,140),BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(240,110,110),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local keyBtn=inst("TextButton",{Size=UDim2.new(1,-36,0,38),Position=UDim2.fromOffset(18,158),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,Text="Unlock",TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=15,AutoButtonColor=false},keyScreen)
NH.corner(keyBtn,12) NH.grad(keyBtn,Theme.accent,Theme.accent2,0)
local getKeyBtn=inst("TextButton",{Size=UDim2.new(1,-36,0,34),Position=UDim2.fromOffset(18,204),BackgroundColor3=Theme.card,BorderSizePixel=0,Text="Get a Key",TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=13,AutoButtonColor=false},keyScreen)
NH.corner(getKeyBtn,10) NH.stroke(getKeyBtn,Theme.stroke,1,0.3)
inst("TextLabel",{Size=UDim2.new(1,-36,0,16),Position=UDim2.fromOffset(18,246),BackgroundTransparency=1,Text=NH.KEY_SITE,TextColor3=Theme.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd},keyScreen)
NH.keyBox=keyBox NH.keyMsg=keyMsg NH.keyBtn=keyBtn NH.getKeyBtn=getKeyBtn

-- toggle button
local fab=inst("TextButton",{Name="ToggleButton",Size=UDim2.fromOffset(60,60),Position=UDim2.new(1,-84,1,-110),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,Text="",Visible=false,AutoButtonColor=false},gui)
NH.corner(fab,999) NH.grad(fab,Theme.accent,Theme.accent2,45) NH.stroke(fab,Color3.fromRGB(255,255,255),2,0.5)
inst("TextLabel",{Name="Icon",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=30,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center},fab)
inst("TextLabel",{Size=UDim2.fromOffset(120,20),Position=UDim2.new(0.5,0,1,4),AnchorPoint=Vector2.new(0.5,0),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=12,TextStrokeTransparency=0.4},fab)
NH.fab=fab

-- window
local WIN_W,WIN_H=560,400
local window=inst("Frame",{Name="Window",Size=UDim2.fromOffset(WIN_W,WIN_H),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=Theme.panel,BorderSizePixel=0,Visible=false,ClipsDescendants=true},gui)
NH.corner(window,16) NH.stroke(window) NH.grad(window,Color3.fromRGB(25,25,32),Color3.fromRGB(16,16,21),90)
NH.winScale=inst("UIScale",{Scale=1},window)
NH.WIN_W=WIN_W NH.WIN_H=WIN_H NH.window=window
local titleBar=inst("Frame",{Size=UDim2.new(1,0,0,46),BackgroundTransparency=1},window)
NH.titleBar=titleBar
inst("TextLabel",{Size=UDim2.fromOffset(24,24),Position=UDim2.fromOffset(14,11),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=17},titleBar)
inst("TextLabel",{Size=UDim2.fromOffset(110,24),Position=UDim2.fromOffset(40,11),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left},titleBar)
inst("TextLabel",{Size=UDim2.fromOffset(40,16),Position=UDim2.fromOffset(150,16),BackgroundTransparency=1,Text="v2.4",TextColor3=Theme.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},titleBar)
local function makeWinBtn(text,xpos)
	local b=inst("TextButton",{Size=UDim2.fromOffset(28,28),Position=UDim2.new(1,xpos,0,9),BackgroundColor3=Theme.card,BorderSizePixel=0,Text=text,TextColor3=Theme.dim,Font=Enum.Font.GothamBold,TextSize=15,AutoButtonColor=false},titleBar)
	NH.corner(b,8)
	b.MouseEnter:Connect(function() NH.tw(b,0.12,{BackgroundColor3=Theme.cardHover,TextColor3=Theme.text}) end)
	b.MouseLeave:Connect(function() NH.tw(b,0.12,{BackgroundColor3=Theme.card,TextColor3=Theme.dim}) end)
	return b
end
NH.minBtn=makeWinBtn("-",-38) NH.closeBtn=makeWinBtn("x",-70)
local sidebar=inst("Frame",{Size=UDim2.new(0,136,1,-58),Position=UDim2.fromOffset(8,50),BackgroundTransparency=1},window)
NH.sidebar=sidebar
inst("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},sidebar)
NH.contentHost=inst("Frame",{Size=UDim2.new(1,-152,1,-62),Position=UDim2.fromOffset(150,50),BackgroundTransparency=1,ClipsDescendants=true},window)
local statusDot=inst("Frame",{Size=UDim2.fromOffset(6,6),Position=UDim2.new(0,152,1,-12),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=Theme.accent,BorderSizePixel=0},window)
local statusLabel=inst("TextLabel",{BackgroundTransparency=1,Text="Idle",TextColor3=Theme.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,-190,0,16),Position=UDim2.new(0,164,1,-20)},window)
NH.setStatus=function(text) statusLabel.Text=text end
local statusRunning=false
NH.updateStatusDot=function()
	local on=NH.anyActive()
	if on~=statusRunning then
		statusRunning=on
		NH.tw(statusDot,0.2,{BackgroundColor3=on and Color3.fromRGB(80,220,140) or Theme.accent})
	end
end

-- notification label
local notifLabel=inst("TextLabel",{Size=UDim2.fromOffset(400,28),Position=UDim2.new(0.5,0,0,70),AnchorPoint=Vector2.new(0.5,0),BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(255,220,140),Font=Enum.Font.GothamBold,TextSize=15,TextStrokeTransparency=0.3,Visible=false,ZIndex=60},gui)
NH.notifLabel=notifLabel
local notifToken=0
NH.notify=function(text)
	if not NH.flags.combatNotif then return end
	notifToken=notifToken+1
	local my=notifToken
	notifLabel.Text=text
	notifLabel.Visible=false
	task.defer(function() if my~=notifToken then return end notifLabel.Visible=true notifLabel.TextTransparency=0 end)
	task.delay(1.6,function()
		if my~=notifToken then return end
		NH.tw(notifLabel,0.4,{TextTransparency=1})
		task.delay(0.4,function() if my==notifToken then notifLabel.Visible=false end end)
	end)
end

-- components
NH.toggleSet={}
function NH.addSection(parent,text)
	return inst("TextLabel",{Size=UDim2.new(1,-8,0,20),LayoutOrder=NH.nextOrder(),BackgroundTransparency=1,Text=string.upper(text),TextColor3=Theme.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},parent)
end
function NH.addToggle(parent,id,title,desc,initial,onChange)
	local row=inst("Frame",{Size=UDim2.new(1,-8,0,58),LayoutOrder=NH.nextOrder(),BackgroundColor3=Theme.card,BorderSizePixel=0},parent)
	NH.corner(row,12)
	inst("TextLabel",{Size=UDim2.new(1,-74,0,19),Position=UDim2.fromOffset(14,9),BackgroundTransparency=1,Text=title,TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},row)
	inst("TextLabel",{Size=UDim2.new(1,-74,0,16),Position=UDim2.fromOffset(14,29),BackgroundTransparency=1,Text=desc,TextColor3=Theme.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},row)
	local sw=inst("TextButton",{Size=UDim2.fromOffset(42,22),Position=UDim2.new(1,-56,0.5,-11),BackgroundColor3=Theme.off,BorderSizePixel=0,Text="",AutoButtonColor=false},row)
	NH.corner(sw,999)
	local knob=inst("Frame",{Size=UDim2.fromOffset(16,16),Position=UDim2.new(0,3,0.5,-8),BackgroundColor3=Color3.fromRGB(240,240,246),BorderSizePixel=0},sw)
	NH.corner(knob,999)
	local state=initial and true or false
	local function render(animate)
		local onPos=UDim2.new(1,-19,0.5,-8)
		local offPos=UDim2.new(0,3,0.5,-8)
		local color=state and Theme.accent or Theme.off
		if animate then NH.tw(sw,0.18,{BackgroundColor3=color}) NH.tw(knob,0.18,{Position=state and onPos or offPos}) else sw.BackgroundColor3=color knob.Position=state and onPos or offPos end
	end
	render(false)
	sw.Activated:Connect(function() state=not state render(true) if onChange then onChange(state) end end)
	NH.toggleSet[id]=function(v) state=v and true or false render(true) end
	return row
end
function NH.addSlider(parent,title,min,max,value,step,suffix,onChange)
	local row=inst("Frame",{Size=UDim2.new(1,-8,0,66),LayoutOrder=NH.nextOrder(),BackgroundColor3=Theme.card,BorderSizePixel=0},parent)
	NH.corner(row,12)
	inst("TextLabel",{Size=UDim2.new(1,-110,0,18),Position=UDim2.fromOffset(14,10),BackgroundTransparency=1,Text=title,TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},row)
	local valLabel=inst("TextLabel",{Size=UDim2.fromOffset(86,18),Position=UDim2.new(1,-100,0,10),BackgroundTransparency=1,Text="",TextColor3=Theme.accent,Font=Enum.Font.GothamBold,TextSize=12,TextXAlignment=Enum.TextXAlignment.Right},row)
	local track=inst("TextButton",{Size=UDim2.new(1,-28,0,14),Position=UDim2.fromOffset(14,38),BackgroundTransparency=1,Text="",AutoButtonColor=false},row)
	local rail=inst("Frame",{Size=UDim2.new(1,0,0,6),Position=UDim2.new(0,0,0.5,-3),BackgroundColor3=Theme.off,BorderSizePixel=0},track)
	NH.corner(rail,999)
	local fill=inst("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=Theme.accent,BorderSizePixel=0},rail)
	NH.corner(fill,999) NH.grad(fill,Theme.accent,Theme.accent2,0)
	local handle=inst("Frame",{Size=UDim2.fromOffset(14,14),Position=UDim2.new(0,0,0.5,-7),BackgroundColor3=Color3.fromRGB(240,240,246),BorderSizePixel=0,ZIndex=3},track)
	NH.corner(handle,999) NH.stroke(handle,Theme.accent,2,0)
	local state=value
	local function render()
		local t=0
		if max>min then t=(state-min)/(max-min) end
		t=math.clamp(t,0,1)
		fill.Size=UDim2.new(t,0,1,0)
		handle.Position=UDim2.new(t,0,0.5,-7)
		local txt=state
		if step and step<1 then txt=string.format("%.2f",state) end
		valLabel.Text=tostring(txt)..(suffix or "")
	end
	local function setFromX(px)
		local absPos=track.AbsolutePosition
		local absSize=track.AbsoluteSize
		if absSize.X<=0 then return end
		local rel=math.clamp((px-absPos.X)/absSize.X,0,1)
		local raw=min+rel*(max-min)
		if step and step>0 then raw=math.floor(raw/step+0.5)*step end
		state=math.clamp(math.floor(raw*1000+0.5)/1000,min,max)
		render()
		if onChange then onChange(state) end
	end
	local dragging=false
	track.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true setFromX(input.Position.X) end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then setFromX(input.Position.X) end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
	end)
	render()
	return row
end
function NH.addDropdown(parent,title,desc,options,value,onChange)
	local baseH=58 local optH=30
	local row=inst("Frame",{Size=UDim2.new(1,-8,0,baseH),LayoutOrder=NH.nextOrder(),BackgroundColor3=Theme.card,BorderSizePixel=0},parent)
	NH.corner(row,12)
	inst("TextLabel",{Size=UDim2.new(1,-160,0,19),Position=UDim2.fromOffset(14,9),BackgroundTransparency=1,Text=title,TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},row)
	inst("TextLabel",{Size=UDim2.new(1,-160,0,16),Position=UDim2.fromOffset(14,29),BackgroundTransparency=1,Text=desc,TextColor3=Theme.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},row)
	local current=value or options[1]
	local open=false
	local btn=inst("TextButton",{Size=UDim2.fromOffset(126,32),Position=UDim2.new(1,-140,0,13),BackgroundColor3=Color3.fromRGB(40,40,52),BorderSizePixel=0,Text=current.."  v",TextColor3=Theme.text,Font=Enum.Font.GothamBold,TextSize=12,AutoButtonColor=false},row)
	NH.corner(btn,8) NH.stroke(btn,Theme.stroke,1,0.4)
	local list=inst("Frame",{Size=UDim2.new(1,-28,0,#options*optH),Position=UDim2.fromOffset(14,baseH-4),BackgroundColor3=Color3.fromRGB(34,34,44),BorderSizePixel=0,Visible=false,ZIndex=4},row)
	NH.corner(list,8)
	for i,opt in ipairs(options) do
		local ob=inst("TextButton",{Size=UDim2.new(1,0,0,optH),Position=UDim2.fromOffset(0,(i-1)*optH),BackgroundTransparency=1,Text=opt,TextColor3=Theme.text,Font=Enum.Font.Gotham,TextSize=12,AutoButtonColor=false,ZIndex=5},list)
		ob.MouseEnter:Connect(function() ob.BackgroundColor3=Theme.accent ob.BackgroundTransparency=0.8 end)
		ob.MouseLeave:Connect(function() ob.BackgroundTransparency=1 end)
		ob.Activated:Connect(function()
			current=opt btn.Text=current.."  v" list.Visible=false open=false
			row.Size=UDim2.new(1,-8,0,baseH)
			if onChange then onChange(current) end
		end)
	end
	btn.Activated:Connect(function()
		open=not open list.Visible=open
		row.Size=UDim2.new(1,-8,0,open and (baseH+#options*optH+2) or baseH)
	end)
	return row
end
function NH.makeTab()
	local sf=inst("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=Theme.accent,ScrollingDirection=Enum.ScrollingDirection.Y,Visible=false,ClipsDescendants=true,Active=true},NH.contentHost)
	inst("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},sf)
	inst("UIPadding",{PaddingTop=UDim.new(0,2),PaddingBottom=UDim.new(0,12),PaddingRight=UDim.new(0,6)},sf)
	return sf
end
