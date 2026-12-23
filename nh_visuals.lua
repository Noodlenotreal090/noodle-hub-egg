-- Noodle Hub visuals
local NH=_G.NoodleNH
local CFG=NH.CFG
local flags=NH.flags
local T=NH.Theme
local inst=NH.inst
local gui=NH.gui

local COLORS={Violet=Color3.fromRGB(124,92,255),Cyan=Color3.fromRGB(80,200,255),Lime=Color3.fromRGB(120,230,120),Red=Color3.fromRGB(255,90,90),Gold=Color3.fromRGB(255,200,90)}
local CHESTWORDS={"chest","crate","treasure"}
local RESWORDS={"tree","rock","ore","gold","wood","bush","berry","stone","iron","crystal"}
local NPCWORDS=NH.NPCWORDS or {"npc","villager","citizen","merchant"}

local visFolder=inst("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,ZIndex=2},gui)
local visItems={}
local trItems={}

local function colorFor(kind,base)
	if kind=="player" then return Color3.fromRGB(80,160,255) end
	if kind=="chest" then return Color3.fromRGB(255,200,90) end
	if kind=="resource" then return Color3.fromRGB(120,230,120) end
	return base
end

local function collectESP()
	local _,hrp=NH.getChar()
	local src=hrp and hrp.Position or Vector3.zero
	local out={}
	for _,d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d~=NH.LP.Character then
			local hum=d:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health>0 then
				local pl=NH.Players:GetPlayerFromCharacter(d)
				local kind=nil
				if pl then
					if flags.playerEsp and not (flags.teamCheck and NH.sameTeam(d)) then kind="player" end
				elseif not (flags.teamCheck and NH.sameTeam(d)) then
					if NH.hasWord(d.Name,NPCWORDS) then
						if flags.npcEsp then kind="npc" end
					elseif flags.enemyEsp then
						kind="enemy"
					end
				end
				if kind then
					local part=hum.RootPart or d:FindFirstChildWhichIsA("BasePart",true)
					if part then
						out[#out+1]={key=d,part=part,kind=kind,name=pl and pl.DisplayName or d.Name,hum=hum,hp=hum.Health,maxHp=hum.MaxHealth,dist=(part.Position-src).Magnitude}
					end
				end
			end
		end
	end
	if flags.chestEsp or flags.resourceEsp then
		for _,d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Model") then
				local isChest=flags.chestEsp and NH.hasWord(d.Name,CHESTWORDS)
				local isRes=flags.resourceEsp and not isChest and NH.hasWord(d.Name,RESWORDS)
				if isChest or isRes then
					local part=d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart",true)
					if part and (part.Position-src).Magnitude<=CFG.VisualRange then
						out[#out+1]={key=d,part=part,kind=isChest and "chest" or "resource",name=d.Name,dist=(part.Position-src).Magnitude}
					end
				end
			end
		end
	end
	return out
end

local function clearVisuals()
	for k,item in pairs(visItems) do if item.bb then item.bb:Destroy() end visItems[k]=nil end
	for k,tr in pairs(trItems) do tr:Destroy() trItems[k]=nil end
	visFolder.Visible=false
end

local function updateESP()
	local cam=workspace.CurrentCamera
	if not cam then return end
	local vp=cam.ViewportSize
	local base=COLORS[CFG.EspColor] or COLORS.Violet
	local targets=collectESP()
	local active={}
	visFolder.Visible=flags.tracers and true or false
	for _,t in ipairs(targets) do
		if t.dist<=CFG.VisualRange then
			active[t.key]=true
			local item=visItems[t.key]
			if not item or not item.bb or not item.bb.Parent then
				local bb=Instance.new("BillboardGui")
				bb.Size=UDim2.fromOffset(110,38) bb.AlwaysOnTop=true bb.StudsOffset=Vector3.new(0,3,0) bb.Adornee=t.part bb.Parent=t.part
				local nl=Instance.new("TextLabel")
				nl.Size=UDim2.new(1,0,0,14) nl.BackgroundTransparency=1 nl.Font=Enum.Font.GothamBold nl.TextSize=11 nl.TextStrokeTransparency=0.3 nl.Parent=bb
				local barBg=Instance.new("Frame")
				barBg.Size=UDim2.new(0.8,0,0,5) barBg.Position=UDim2.new(0.1,0,0,16) barBg.BackgroundColor3=Color3.fromRGB(20,20,26) barBg.BorderSizePixel=0 barBg.Parent=bb
				local cap=Instance.new("UICorner") cap.CornerRadius=UDim.new(1,0) cap.Parent=barBg
				local barFill=Instance.new("Frame") barFill.Size=UDim2.new(1,0,1,0) barFill.BackgroundColor3=base barFill.BorderSizePixel=0 barFill.Parent=barBg
				local cap2=Instance.new("UICorner") cap2.CornerRadius=UDim.new(1,0) cap2.Parent=barFill
				item={bb=bb,nl=nl,barBg=barBg,barFill=barFill}
				visItems[t.key]=item
			end
			local c=colorFor(t.kind,base)
			local label
			if flags.nameTags and flags.distance then label=t.name.." "..math.floor(t.dist).."m"
			elseif flags.nameTags then label=t.name
			elseif flags.distance then label=math.floor(t.dist).."m"
			else label="" end
			item.nl.Text=label
			item.nl.TextColor3=c
			item.nl.Visible=label~=""
			local showHp=flags.healthBars and t.hum and t.maxHp and t.maxHp>0
			item.barBg.Visible=showHp and true or false
			if showHp then
				item.barFill.Size=UDim2.new(math.clamp(t.hp/t.maxHp,0,1),0,1,0)
				item.barFill.BackgroundColor3=c
			end
			if flags.tracers then
				local sp,on=cam:WorldToViewportPoint(t.part.Position)
				if on and sp.Z>0 then
					local tr=trItems[t.key]
					if not tr then
						tr=Instance.new("Frame")
						tr.BorderSizePixel=0 tr.AnchorPoint=Vector2.new(0,0.5) tr.Parent=visFolder
						trItems[t.key]=tr
					end
					local x1,y1=vp.X/2,vp.Y
					local dx,dy=sp.X-x1,sp.Y-y1
					local len=math.sqrt(dx*dx+dy*dy)
					tr.Visible=true
					tr.Position=UDim2.fromOffset(x1,y1)
					tr.Size=UDim2.fromOffset(len,2)
					tr.Rotation=math.deg(math.atan2(dy,dx))
					tr.BackgroundColor3=c
					tr.BackgroundTransparency=0.3
				end
			end
		end
	end
	for k,item in pairs(visItems) do
		if not active[k] then if item.bb then item.bb:Destroy() end visItems[k]=nil end
	end
	for k,tr in pairs(trItems) do
		if not active[k] or not flags.tracers then tr:Destroy() trItems[k]=nil end
	end
end

-- hitbox visualizer
local hitboxes={}
local function hitboxLoop()
	while flags.hitbox do
		local _,hrp=NH.getChar()
		local seen={}
		if hrp then
			for _,d in ipairs(workspace:GetDescendants()) do
				if d:IsA("Model") and d~=NH.LP.Character then
					local hum=d:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health>0 and not NH.Players:GetPlayerFromCharacter(d) and not (flags.teamCheck and NH.sameTeam(d)) then
						local part=d:FindFirstChild("HumanoidRootPart") or d:FindFirstChildWhichIsA("BasePart",true)
						if part and (part.Position-hrp.Position).Magnitude<=CFG.AuraRange*2.5 then
							seen[d]=true
							local sb=hitboxes[d]
							if not sb or not sb.Parent then
								sb=Instance.new("SelectionBox")
								sb.Adornee=part sb.LineThickness=0.06 sb.Color3=Color3.fromRGB(255,80,80) sb.Parent=gui
								hitboxes[d]=sb
							end
						end
					end
				end
			end
		end
		for k,sb in pairs(hitboxes) do
			if not seen[k] then sb:Destroy() hitboxes[k]=nil end
		end
		task.wait(0.25)
	end
	for _,sb in pairs(hitboxes) do sb:Destroy() end
	for k in pairs(hitboxes) do hitboxes[k]=nil end
end

-- damage counter
local dmg={total=0,kills=0,prev={}}
local dmgRunning=false
local function updateDmgLabel()
	if NH.dmgLabel then NH.dmgLabel.Text="Damage: "..math.floor(dmg.total).."   Kills: "..dmg.kills end
end
NH.resetDamage=function()
	dmg.total=0 dmg.kills=0
	updateDmgLabel()
end
local function damageLoop()
	while flags.dmgCounter or flags.combatNotif do
		local seen={}
		for _,d in ipairs(workspace:GetDescendants()) do
			if d:IsA("Humanoid") and d.Parent and d.Parent~=NH.LP.Character then
				local model=d.Parent
				seen[model]=true
				local hp=d.Health
				local prev=dmg.prev[model]
				if prev and hp<prev then
					local delta=prev-hp
					if flags.dmgCounter then dmg.total=dmg.total+delta end
					if flags.combatNotif then
						if hp<=0 then dmg.kills=dmg.kills+1 NH.notify("Killed "..model.Name)
						else NH.notify("-"..math.floor(delta).." to "..model.Name) end
					end
				end
				dmg.prev[model]=hp
			end
		end
		for m in pairs(dmg.prev) do if not seen[m] then dmg.prev[m]=nil end end
		updateDmgLabel()
		task.wait(0.2)
	end
end
NH.ensureDamageLoop=function()
	if dmgRunning then return end
	dmgRunning=true
	task.spawn(function()
		damageLoop()
		dmgRunning=false
	end)
end

-- units tab
local UNIT_WORDS={"soldier","troop","unit","knight","archer","guardsman","guard","ranger"}
NH.updateUnits=function()
	local counts,total={},0
	for _,d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") then
			local model=d.Parent
			if not NH.Players:GetPlayerFromCharacter(model) and NH.hasWord(model.Name,UNIT_WORDS) then
				counts[model.Name]=(counts[model.Name] or 0)+1
				total=total+1
			end
		end
	end
	NH.unitsTotalLabel.Text=tostring(total)
	local lines={}
	for name,c in pairs(counts) do table.insert(lines,name..": "..c) end
	table.sort(lines)
	local hud=NH.getGui("ArmyHUD")
	if hud then
		local shown=0
		for _,d in ipairs(hud:GetDescendants()) do
			if shown>=14 then break end
			if d:IsA("TextLabel") and d.Text and string.match(d.Text,"%d") then
				shown=shown+1
				table.insert(lines,"HUD "..d.Name..": "..d.Text)
			end
		end
	end
	if #lines==0 then
		NH.unitsListLabel.Text="No units found yet. Counts show up when your army is on the map."
	else
		NH.unitsListLabel.Text=table.concat(lines,"\n")
	end
end

-- loops
task.spawn(function()
	while true do
		task.wait(0.25)
		if flags.playerEsp or flags.enemyEsp or flags.npcEsp or flags.chestEsp or flags.resourceEsp then
			pcall(updateESP)
		elseif visFolder.Visible or #Object and false then
		elseif visFolder.Visible then
			pcall(clearVisuals)
		end
	end
end)

NH.hitboxLoop=hitboxLoop
-- hook hitbox into setFeature
local oldSet=NH.setFeature
NH.setFeature=function(id,on)
	if id=="hitbox" then
		flags.hitbox=on and true or false
		if on then task.spawn(hitboxLoop) end
		NH.updateStatusDot()
		return
	end
	oldSet(id,on)
end
