-- Noodle Hub for SuperNations (Siege style UI)
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local TS=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local LP=Players.LocalPlayer
local VERSION="1.2"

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

-- theme
local T={panel=Color3.fromRGB(22,22,28),card=Color3.fromRGB(30,30,38),cardHover=Color3.fromRGB(40,40,52),stroke=Color3.fromRGB(52,52,68),text=Color3.fromRGB(240,240,246),dim=Color3.fromRGB(148,148,166),accent=Color3.fromRGB(124,92,255),accent2=Color3.fromRGB(64,140,255),off=Color3.fromRGB(52,52,66),good=Color3.fromRGB(80,220,140)}

-- helpers
local function inst(class,props,parent)
	local o=Instance.new(class)
	for k,v in pairs(props or {}) do o[k]=v end
	o.Parent=parent
	return o
end
local function corner(o,r)
	local c=Instance.new("UICorner")
	c.CornerRadius=((r or 10)>=999) and UDim.new(1,0) or UDim.new(0,r or 10)
	c.Parent=o
	return c
end
local function stroke(o,color,th,tr)
	return inst("UIStroke",{Color=color or T.stroke,Thickness=th or 1,Transparency=tr or 0.35,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o)
end
local function grad(o,c1,c2,rot)
	return inst("UIGradient",{Color=ColorSequence.new(c1,c2),Rotation=rot or 90},o)
end
local function tw(o,time,props)
	local t=TS:Create(o,TweenInfo.new(time,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
	t:Play()
	return t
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
local S={gather=false,autoAll=false,infJump=false,playerEsp=false,objEsp=false}
local Cfg={Range=16,Speed=16,Jump=50,
	Keywords="harvest,pick,collect,corn,carrot,wheat,berry,berries,fiber,water,log",
	ObjKeywords="berry bush,corn plant,carrot plant,wheat,water well,anvil,furnace,crafting table,storage box,town hall,cow,plant fiber,gate,wagon",
	EspRange=150}
local threads={}
local function startThread(id,fn)
	if threads[id] then return end
	threads[id]=true
	task.spawn(function()
		pcall(fn)
		threads[id]=nil
	end)
end
local function anyActive()
	for _,v in pairs(S) do if v then return true end end
	return false
end

-- loops
local function firePrompt(p)
	if not p or not p.Parent or not p.Enabled then return end
	pcall(function() fireproximityprompt(p) end)
end
local function promptLoop(filtered)
	local nextScan=0
	local cache={}
	while (filtered and S.gather) or ((not filtered) and S.autoAll) do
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
	while S.playerEsp do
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
	while S.objEsp do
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
LP.CharacterAdded:Connect(function()
	task.wait(0.5)
	applyStats()
end)
UIS.JumpRequest:Connect(function()
	if S.infJump then
		local _,_,hum=getChar()
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

-- gui
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,true)
local gui=inst("ScreenGui",{Name="NoodleHubSN",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},nil)
pcall(function() gui.Parent=game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent=LP:WaitForChild("PlayerGui") end

-- key screen
local keyScreen=inst("Frame",{Size=UDim2.fromOffset(320,272),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=T.panel,BorderSizePixel=0},gui)
corner(keyScreen,16)
stroke(keyScreen)
grad(keyScreen,Color3.fromRGB(26,26,34),Color3.fromRGB(17,17,22),90)
inst("UIScale",{Scale=1},keyScreen)
inst("TextLabel",{Size=UDim2.fromOffset(34,34),Position=UDim2.fromOffset(18,14),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=26},keyScreen)
inst("TextLabel",{Size=UDim2.new(1,-70,0,30),Position=UDim2.fromOffset(58,20),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=20,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local ka=inst("Frame",{Size=UDim2.fromOffset(46,3),Position=UDim2.fromOffset(18,54),BackgroundColor3=T.accent,BorderSizePixel=0},keyScreen)
corner(ka,999)
grad(ka,T.accent,T.accent2,0)
inst("TextLabel",{Size=UDim2.new(1,-36,0,18),Position=UDim2.fromOffset(18,70),BackgroundTransparency=1,Text="Enter your key to unlock",TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local keyBox=inst("TextBox",{Size=UDim2.new(1,-36,0,38),Position=UDim2.fromOffset(18,98),BackgroundColor3=Color3.fromRGB(34,34,44),BorderSizePixel=0,PlaceholderText="Key here",PlaceholderColor3=Color3.fromRGB(110,110,128),Text="",ClearTextOnFocus=false,TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=14},keyScreen)
corner(keyBox,10)
stroke(keyBox,T.stroke,1,0.5)
inst("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},keyBox)
local keyMsg=inst("TextLabel",{Size=UDim2.new(1,-36,0,16),Position=UDim2.fromOffset(18,140),BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(240,110,110),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},keyScreen)
local keyBtn=inst("TextButton",{Size=UDim2.new(1,-36,0,38),Position=UDim2.fromOffset(18,158),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,Text="Unlock",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=15,AutoButtonColor=false},keyScreen)
corner(keyBtn,12)
grad(keyBtn,T.accent,T.accent2,0)
local getKeyBtn=inst("TextButton",{Size=UDim2.new(1,-36,0,34),Position=UDim2.fromOffset(18,204),BackgroundColor3=T.card,BorderSizePixel=0,Text="Get a Key",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,AutoButtonColor=false},keyScreen)
corner(getKeyBtn,10)
stroke(getKeyBtn,T.stroke,1,0.3)
inst("TextLabel",{Size=UDim2.new(1,-36,0,16),Position=UDim2.fromOffset(18,246),BackgroundTransparency=1,Text=KEY_SITE,TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd},keyScreen)

-- toggle button
local fab=inst("TextButton",{Name="ToggleButton",Size=UDim2.fromOffset(60,60),Position=UDim2.new(1,-84,1,-110),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,Text="",Visible=false,AutoButtonColor=false},gui)
corner(fab,999)
grad(fab,T.accent,T.accent2,45)
stroke(fab,Color3.fromRGB(255,255,255),2,0.5)
inst("TextLabel",{Name="Icon",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=30,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center},fab)
inst("TextLabel",{Size=UDim2.fromOffset(120,20),Position=UDim2.new(0.5,0,1,4),AnchorPoint=Vector2.new(0.5,0),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=12,TextStrokeTransparency=0.4},fab)

-- window
local WIN_W,WIN_H=560,400
local window=inst("Frame",{Name="Window",Size=UDim2.fromOffset(WIN_W,WIN_H),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=T.panel,BorderSizePixel=0,Visible=false,ClipsDescendants=true},gui)
corner(window,16)
stroke(window)
grad(window,Color3.fromRGB(25,25,32),Color3.fromRGB(16,16,21),90)
local winScale=inst("UIScale",{Scale=1},window)
local titleBar=inst("Frame",{Size=UDim2.new(1,0,0,46),BackgroundTransparency=1},window)
inst("TextLabel",{Size=UDim2.fromOffset(24,24),Position=UDim2.fromOffset(14,11),BackgroundTransparency=1,Text="\u{1F35C}",Font=Enum.Font.SourceSansBold,TextSize=17},titleBar)
inst("TextLabel",{Size=UDim2.fromOffset(110,24),Position=UDim2.fromOffset(40,11),BackgroundTransparency=1,Text="Noodle Hub",TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left},titleBar)
inst("TextLabel",{Size=UDim2.fromOffset(130,16),Position=UDim2.fromOffset(150,16),BackgroundTransparency=1,Text="v"..VERSION.."  SuperNations",TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},titleBar)
local function makeWinBtn(text,xpos)
	local b=inst("TextButton",{Size=UDim2.fromOffset(28,28),Position=UDim2.new(1,xpos,0,9),BackgroundColor3=T.card,BorderSizePixel=0,Text=text,TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=15,AutoButtonColor=false},titleBar)
	corner(b,8)
	b.MouseEnter:Connect(function() tw(b,0.12,{BackgroundColor3=T.cardHover,TextColor3=T.text}) end)
	b.MouseLeave:Connect(function() tw(b,0.12,{BackgroundColor3=T.card,TextColor3=T.dim}) end)
	return b
end
local minBtn=makeWinBtn("-",-38)
local closeBtn=makeWinBtn("x",-70)
local sidebar=inst("Frame",{Size=UDim2.new(0,136,1,-58),Position=UDim2.fromOffset(8,50),BackgroundTransparency=1},window)
inst("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},sidebar)
local contentHost=inst("Frame",{Size=UDim2.new(1,-152,1,-62),Position=UDim2.fromOffset(150,50),BackgroundTransparency=1,ClipsDescendants=true},window)
local statusDot=inst("Frame",{Size=UDim2.fromOffset(6,6),Position=UDim2.new(0,152,1,-12),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=T.accent,BorderSizePixel=0},window)
local statusLabel=inst("TextLabel",{BackgroundTransparency=1,Text="Idle",TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,-190,0,16),Position=UDim2.new(0,164,1,-20)},window)
local statusRunning=false
local function updateStatus()
	local on=anyActive()
	if on~=statusRunning then
		statusRunning=on
		tw(statusDot,0.2,{BackgroundColor3=on and T.good or T.accent})
	end
end

-- components
local order=0
local function nextOrder() order=order+1 return order end
local function makeTab()
	local pg=inst("ScrollingFrame",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=T.stroke,Visible=false},contentHost)
	inst("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},pg)
	inst("UIPadding",{PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,10)},pg)
	return pg
end
local function addSection(parent,text)
	return inst("TextLabel",{Size=UDim2.new(1,-8,0,20),LayoutOrder=nextOrder(),BackgroundTransparency=1,Text=string.upper(text),TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},parent)
end
local function addToggle(parent,id,title,desc,initial,onChange)
	local card=inst("Frame",{Size=UDim2.new(1,-8,0,58),LayoutOrder=nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},parent)
	corner(card,12)
	inst("TextLabel",{Size=UDim2.new(1,-74,0,19),Position=UDim2.fromOffset(14,9),BackgroundTransparency=1,Text=title,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},card)
	inst("TextLabel",{Size=UDim2.new(1,-74,0,16),Position=UDim2.fromOffset(14,30),BackgroundTransparency=1,Text=desc,TextColor3=T.dim,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},card)
	local sw=inst("TextButton",{Size=UDim2.fromOffset(40,22),Position=UDim2.new(1,-54,0.5,-11),BackgroundColor3=T.off,BorderSizePixel=0,Text="",AutoButtonColor=false},card)
	corner(sw,999)
	local knob=inst("Frame",{Size=UDim2.fromOffset(16,16),Position=UDim2.fromOffset(3,3),BackgroundColor3=T.text,BorderSizePixel=0},sw)
	corner(knob,999)
	local on=initial and true or false
	local function paint()
		tw(sw,0.15,{BackgroundColor3=on and T.accent or T.off})
		tw(knob,0.15,{Position=on and UDim2.new(1,-19,0,3) or UDim2.fromOffset(3,3)})
	end
	paint()
	sw.Activated:Connect(function()
		on=not on
		paint()
		onChange(on)
		updateStatus()
	end)
	return sw
end
local function addSlider(parent,title,min,max,value,step,unit,onChange)
	local card=inst("Frame",{Size=UDim2.new(1,-8,0,62),LayoutOrder=nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},parent)
	corner(card,12)
	inst("TextLabel",{Size=UDim2.new(1,-100,0,18),Position=UDim2.fromOffset(14,8),BackgroundTransparency=1,Text=title,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},card)
	local val=inst("TextLabel",{Size=UDim2.fromOffset(86,18),Position=UDim2.new(1,-100,0,8),BackgroundTransparency=1,Text=tostring(value)..unit,TextColor3=T.dim,Font=Enum.Font.GothamBold,TextSize=12,TextXAlignment=Enum.TextXAlignment.Right},card)
	local track=inst("Frame",{Size=UDim2.new(1,-28,0,6),Position=UDim2.fromOffset(14,40),BackgroundColor3=Color3.fromRGB(44,44,56),BorderSizePixel=0},card)
	corner(track,999)
	local fill=inst("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=T.accent,BorderSizePixel=0},track)
	corner(fill,999)
	grad(fill,T.accent,T.accent2,0)
	local knob=inst("Frame",{Size=UDim2.fromOffset(14,14),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0,0,0.5,0),BackgroundColor3=T.text,BorderSizePixel=0},track)
	corner(knob,999)
	local function apply(v)
		v=math.clamp(v,min,max)
		v=math.floor((v-min)/step+0.5)*step+min
		local a=(v-min)/(max-min)
		fill.Size=UDim2.new(a,0,1,0)
		knob.Position=UDim2.new(a,0,0.5,0)
		val.Text=tostring(v)..unit
		onChange(v)
	end
	apply(value)
	local dragS=false
	track.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			dragS=true
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragS and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
			local rel=(input.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X
			apply(min+(max-min)*rel)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			dragS=false
		end
	end)
	return card
end
local function addTextBox(parent,placeholder,text,onDone)
	local box=inst("TextBox",{Size=UDim2.new(1,-8,0,38),LayoutOrder=nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0,PlaceholderText=placeholder,PlaceholderColor3=Color3.fromRGB(110,110,128),Text=text or "",ClearTextOnFocus=false,TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=12},parent)
	corner(box,10)
	stroke(box,T.stroke,1,0.5)
	inst("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)},box)
	box.FocusLost:Connect(function() onDone(box.Text) end)
	return box
end

-- tabs
local tabMain=makeTab()
local tabMove=makeTab()
local tabVisuals=makeTab()
local tabInfo=makeTab()

addSection(tabMain,"General")
addToggle(tabMain,"gather","Auto Gather","Fires harvest and pick prompts near you",false,function(v) S.gather=v if v then startThread("gather",function() promptLoop(true) end) end end)
addToggle(tabMain,"autoAll","Auto Prompt","Fires every prompt near you, like gates and storage",false,function(v) S.autoAll=v if v then startThread("autoAll",function() promptLoop(false) end) end end)
addSection(tabMain,"Settings")
addSlider(tabMain,"Prompt range",6,30,Cfg.Range,1," m",function(v) Cfg.Range=v end)
addTextBox(tabMain,"harvest,pick,collect...",Cfg.Keywords,function(txt) Cfg.Keywords=txt end)

addSection(tabMove,"Movement")
addSlider(tabMove,"Walk speed",16,200,Cfg.Speed,2,"",function(v) Cfg.Speed=v applyStats() end)
addSlider(tabMove,"Jump power",50,400,Cfg.Jump,10,"",function(v) Cfg.Jump=v applyStats() end)
addSection(tabMove,"Extras")
addToggle(tabMove,"infJump","Infinite Jump","Lets you jump again in mid air",false,function(v) S.infJump=v end)

addSection(tabVisuals,"ESP and visuals")
addToggle(tabVisuals,"playerEsp","Player ESP","Shows other players with name, health and distance",false,function(v) S.playerEsp=v if v then startThread("playerEsp",playerEspLoop) end end)
addToggle(tabVisuals,"objEsp","Prompt ESP","Shows objects with prompts, like anvil, well and crops",false,function(v) S.objEsp=v if v then startThread("objEsp",objEspLoop) end end)
addSection(tabVisuals,"Settings")
addSlider(tabVisuals,"ESP range",40,600,Cfg.EspRange,10," m",function(v) Cfg.EspRange=v end)
addTextBox(tabVisuals,"berry bush,corn plant...",Cfg.ObjKeywords,function(txt) Cfg.ObjKeywords=txt end)

-- info cards
local infoByKey={}
local function addInfo(key,text)
	local card=inst("Frame",{Size=UDim2.new(1,-8,0,62),LayoutOrder=nextOrder(),BackgroundColor3=T.card,BorderSizePixel=0},tabInfo)
	corner(card,12)
	local l=inst("TextLabel",{Size=UDim2.new(1,-28,0,40),Position=UDim2.fromOffset(14,11),BackgroundTransparency=1,Text=text,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center},card)
	infoByKey[key]=l
	return card
end
addSection(tabInfo,"Live stats")
addInfo("Job","Job: --")
addInfo("Credits","Credits: --   Town Lv: --")
addInfo("Vitals","Hunger: --   Stamina: --")
addInfo("Age","Age: --   Powers: --")
addSection(tabInfo,"Session")
addInfo("Perf","FPS: --   Players: --")
addInfo("Game","SuperNations  v"..VERSION.."  Place "..tostring(game.PlaceId))

-- sidebar tabs
local tabButtons={}
local tabDefs={
	{id="main",label="Main",icon="\u{25C8}",frame=tabMain},
	{id="move",label="Move",icon="\u{25B2}",frame=tabMove},
	{id="visuals",label="Visuals",icon="\u{25C9}",frame=tabVisuals},
	{id="info",label="Info",icon="\u{2699}",frame=tabInfo},
}
local tabFrames={}
for _,def in ipairs(tabDefs) do tabFrames[def.id]=def.frame end
local function selectTab(id)
	for tid,b in pairs(tabButtons) do
		local active=tid==id
		tw(b,0.18,{BackgroundTransparency=active and 0 or 1})
		local bar=b:FindFirstChild("Bar")
		if bar then bar.Visible=active end
		if tabFrames[tid] then tabFrames[tid].Visible=active end
	end
end
for i,def in ipairs(tabDefs) do
	local b=inst("TextButton",{Size=UDim2.new(1,0,0,38),LayoutOrder=i,BackgroundColor3=T.card,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false},sidebar)
	corner(b,10)
	local bar=inst("Frame",{Size=UDim2.fromOffset(3,18),Position=UDim2.new(0,-6,0.5,-9),BackgroundColor3=T.accent,BorderSizePixel=0,Visible=false,Name="Bar"},b)
	corner(bar,999)
	inst("TextLabel",{Size=UDim2.fromOffset(20,20),Position=UDim2.fromOffset(10,9),BackgroundTransparency=1,Text=def.icon,TextColor3=T.accent,Font=Enum.Font.SourceSansBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Center},b)
	inst("TextLabel",{Size=UDim2.new(1,-36,1,0),Position=UDim2.fromOffset(34,0),BackgroundTransparency=1,Text=def.label,TextColor3=T.text,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},b)
	b.MouseEnter:Connect(function() if not tabFrames[def.id].Visible then tw(b,0.12,{BackgroundTransparency=0.6}) end end)
	b.MouseLeave:Connect(function() if not tabFrames[def.id].Visible then tw(b,0.12,{BackgroundTransparency=1}) end end)
	b.Activated:Connect(function() selectTab(def.id) end)
	tabButtons[def.id]=b
end
selectTab("main")

-- unlock
local unlocked=false
local keyValue=""
local function unlockHub(save)
	if unlocked then return end
	unlocked=true
	keyScreen.Visible=false
	window.Visible=true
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
	keyMsg.TextColor3=T.good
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

-- window drag
local dragging,dragStart,startPos=false,nil,nil
titleBar.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		dragging=true
		dragStart=input.Position
		startPos=window.Position
		input.Changed:Connect(function()
			if input.UserInputState==Enum.UserInputState.End then dragging=false end
		end)
	end
end)
UIS.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
		local delta=input.Position-dragStart
		window.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
	end
end)
fab.Activated:Connect(function() window.Visible=not window.Visible end)
minBtn.Activated:Connect(function() window.Visible=false end)
closeBtn.Activated:Connect(function()
	window.Visible=false
	for k in pairs(S) do S[k]=false end
	updateStatus()
end)

-- info loop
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
		if infoByKey.Perf then infoByKey.Perf.Text="FPS: "..fps.."   Players: "..#Players:GetPlayers() end
		updateStatus()
		task.wait(0.5)
	end
end)

_G.NoodleSNStop=function()
	for k in pairs(S) do S[k]=false end
	closeBtn.Activated:Fire()
end

print("Noodle Hub SuperNations loaded")
