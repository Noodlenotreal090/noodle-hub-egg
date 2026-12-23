-- Noodle Hub extra: Kingdom and Movement
local NH=_G.NoodleNH
local CFG=NH.CFG
local flags=NH.flags
local LP=NH.LP
local UIS=NH.UIS

CFG.WalkSpeed=CFG.WalkSpeed or 16
CFG.JumpPower=CFG.JumpPower or 50
CFG.SprintKey=CFG.SprintKey or "LeftShift"

local toastToken=0
local function toast(text)
	local lbl=NH.notifLabel
	if not lbl then return end
	toastToken=toastToken+1
	local my=toastToken
	lbl.Text=text
	lbl.Visible=true
	lbl.TextTransparency=0
	task.delay(2,function()
		if my~=toastToken then return end
		NH.tw(lbl,0.4,{TextTransparency=1})
		task.delay(0.4,function() if my==toastToken then lbl.Visible=false end end)
	end)
end

-- stats readers
local function getStats(pl)
	local t={}
	local ls=pl:FindFirstChild("leaderstats")
	if ls then
		for _,v in ipairs(ls:GetChildren()) do
			local n=tonumber(v.Value)
			if n then t[v.Name]=n end
		end
	end
	for k,v in pairs(pl:GetAttributes()) do
		if type(v)=="number" then t[k]=v end
	end
	return t
end

local function findStat(stats,names)
	for _,want in ipairs(names) do
		for k,v in pairs(stats) do
			if string.lower(k)==string.lower(want) then return v,k end
		end
	end
end

local LEVEL_NAMES={"Level","KingdomLevel","kingdomLevel","Stage","Tier"}
local RES_NAMES={"Gold","Wood","Food","Stone","Iron","Gems","Coins","Mana","Crystal","Population","Pop"}

-- kingdom loop
local kingdomRunning=false
local lastLevel=nil
local seenEvents={}
local function kingdomLoop()
	if kingdomRunning then return end
	kingdomRunning=true
	task.spawn(function()
		while flags.kingdomStatus or flags.levelTracker or flags.territoryInfo or flags.allianceInfo or flags.resourceTracker or flags.upgradeNotif or flags.leaderboard or flags.eventAlerts do
			local ok,err=pcall(function()
				local stats=getStats(LP)
				local level=findStat(stats,LEVEL_NAMES)
				if flags.upgradeNotif then
					if lastLevel and level and level>lastLevel then toast("Level up! Now level "..tostring(level)) end
					if level then lastLevel=level end
				end
				if flags.kingdomStatus then
					local name=LP:GetAttribute("KingdomName") or LP:GetAttribute("Kingdom") or (LP.Team and LP.Team.Name) or LP.DisplayName
					local out={"Kingdom: "..tostring(name)}
					if level then out[#out+1]="Level: "..tostring(level) end
					local lines={}
					for k,v in pairs(stats) do
						if not NH.hasWord(k,LEVEL_NAMES) then lines[#lines+1]=k..": "..tostring(v) end
					end
					table.sort(lines)
					for i=1,math.min(#lines,3) do out[#out+1]=lines[i] end
					NH.kingdomStatusText.Text=table.concat(out,"\n")
				else
					NH.kingdomStatusText.Text="Off"
				end
				if flags.levelTracker then
					NH.kingdomStatusText.Text=(NH.kingdomStatusText.Text=="Off" and "" or NH.kingdomStatusText.Text.."\n").."Level: "..tostring(level or "?")
				end
				if flags.territoryInfo then
					local _,hrp=NH.getChar()
					local src=hrp and hrp.Position or Vector3.zero
					local words={"territory","flag","castle","landmark"}
					local count,best,bd=0,nil,math.huge
					for _,d in ipairs(workspace:GetDescendants()) do
						if (d:IsA("Model") or d:IsA("BasePart")) and NH.hasWord(d.Name,words) then
							count=count+1
							local part=d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart",true)
							if part then
								local dist=(part.Position-src).Magnitude
								if dist<bd then bd=dist best=d.Name end
							end
						end
					end
					if best then NH.territoryText.Text="Found "..count.." territories\nNearest: "..best.." ("..math.floor(bd).."m)"
					else NH.territoryText.Text="No territories found" end
				else
					NH.territoryText.Text="Off"
				end
				if flags.allianceInfo then
					local team=LP.Team and LP.Team.Name or "None"
					local extra={}
					for k,v in pairs(LP:GetAttributes()) do
						if NH.hasWord(k,{"alliance","clan","guild","faction"}) then extra[#extra+1]=k..": "..tostring(v) end
					end
					NH.allianceText.Text="Team: "..tostring(team)..(#extra>0 and ("\n"..table.concat(extra,"\n")) or "\nNo alliance data found") 
				else
					NH.allianceText.Text="Off"
				end
				if flags.resourceTracker then
					local out={}
					for _,rn in ipairs(RES_NAMES) do
						local v=findStat(stats,{rn})
						if v then out[#out+1]=rn..": "..tostring(v) end
					end
					if #out==0 then
						for k,v in pairs(stats) do
							if not NH.hasWord(k,LEVEL_NAMES) then out[#out+1]=k..": "..tostring(v) end
						end
						table.sort(out)
					end
					NH.resourceText.Text=(#out>0 and table.concat(out,"   ") or "No resource stats found")
				else
					NH.resourceText.Text="Off"
				end
				if flags.leaderboard then
					local rows={}
					for _,pl in ipairs(NH.Players:GetPlayers()) do
						local s=getStats(pl)
						local lv=findStat(s,LEVEL_NAMES)
						local score=lv or findStat(s,{"Gold","Coins","Score","Wins","Power"}) or 0
						rows[#rows+1]={name=pl.DisplayName,score=score,isLevel=lv~=nil}
					end
					table.sort(rows,function(a,b) return a.score>b.score end)
					local out={}
					for i=1,math.min(#rows,5) do out[#out+1]=i..". "..rows[i].name.." - "..tostring(rows[i].score) end
					NH.leaderboardText.Text=#out>0 and table.concat(out,"\n") or "No players"
				else
					NH.leaderboardText.Text="Off"
				end
				if flags.eventAlerts then
					local words={"event","boss","raid","christmas","krampus","santa","siege"}
					for _,d in ipairs(workspace:GetDescendants()) do
						if (d:IsA("Model") or d:IsA("BasePart")) and not seenEvents[d] and NH.hasWord(d.Name,words) then
							seenEvents[d]=true
							toast("Event: "..d.Name)
							break
						end
					end
				end
			end)
			if not ok then warn("Noodle Hub kingdom: "..tostring(err)) end
			task.wait(2)
		end
		kingdomRunning=false
	end)
end
NH.kingdomLoop=kingdomLoop

-- movement helpers
local function setSpeed(v)
	local _,_,hum=NH.getChar()
	if hum then hum.WalkSpeed=v end
end
local function setJump(v)
	local _,_,hum=NH.getChar()
	if hum then pcall(function() hum.UseJumpPower=true end) hum.JumpPower=v end
end
NH.applySpeed=function()
	if flags.walkSpeed then setSpeed(CFG.WalkSpeed) end
end
NH.applyJump=function()
	if flags.jumpPower then setJump(CFG.JumpPower) end
end
NH.applyPreset=function(name)
	local presets={Normal={16,50},Fast={40,70},["Very Fast"]={80,110},Slow={8,40}}
	local p=presets[name]
	if not p then return end
	CFG.WalkSpeed=p[1]
	CFG.JumpPower=p[2]
	if flags.walkSpeed then setSpeed(p[1]) end
	if flags.jumpPower then setJump(p[2]) end
	NH.setStatus("Preset: "..name)
end

local function walkLoop()
	while flags.walkSpeed do
		setSpeed(CFG.WalkSpeed)
		task.wait(0.3)
	end
	if not flags.sprint then setSpeed(16) end
end
local function jumpLoop()
	while flags.jumpPower do
		setJump(CFG.JumpPower)
		task.wait(0.3)
	end
	setJump(50)
end
local function sprintLoop()
	while flags.sprint do
		local down=false
		pcall(function() down=UIS:IsKeyDown(Enum.KeyCode[CFG.SprintKey]) end)
		local base=flags.walkSpeed and CFG.WalkSpeed or 16
		setSpeed(down and base*1.6 or base)
		task.wait(0.1)
	end
	setSpeed(CFG.WalkSpeed or 16)
end
local STAMINA_NAMES={"Stamina","MaxStamina","Energy","MaxEnergy"}
local function staminaLoop()
	while flags.infStamina do
		local stats=getStats(LP)
		for _,n in ipairs(STAMINA_NAMES) do
			for k,v in pairs(stats) do
				if string.lower(k)==string.lower(n) then
					local maxV=findStat(stats,{n=="Stamina" and "MaxStamina" or (n=="Energy" and "MaxEnergy" or n)})
					if string.lower(k):find("max",1,true) then
						pcall(function() LP:SetAttribute(k,v) end)
					else
						local target=maxV or 100
						pcall(function() LP:SetAttribute(k,target) end)
						local ls=LP:FindFirstChild("leaderstats")
						local lv=ls and ls:FindFirstChild(k)
						if lv then pcall(function() lv.Value=target end) end
					end
				end
			end
		end
		task.wait(0.2)
	end
end

local moveMap={walkSpeed=walkLoop,jumpPower=jumpLoop,sprint=sprintLoop,infStamina=staminaLoop}
local kingdomIds={kingdomStatus=true,levelTracker=true,territoryInfo=true,allianceInfo=true,resourceTracker=true,upgradeNotif=true,leaderboard=true,eventAlerts=true}

local oldSet=NH.setFeature
NH.setFeature=function(id,on)
	if kingdomIds[id] then
		flags[id]=on and true or false
		kingdomLoop()
		NH.updateStatusDot()
		return
	end
	if moveMap[id] then
		flags[id]=on and true or false
		if on then task.spawn(moveMap[id]) end
		NH.updateStatusDot()
		return
	end
	oldSet(id,on)
end
