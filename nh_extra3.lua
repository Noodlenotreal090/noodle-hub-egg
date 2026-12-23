-- Noodle Hub extra 3: Advanced logic
local NH=_G.NoodleNH
local CFG=NH.CFG
local flags=NH.flags
local LP=NH.LP
local Players=NH.Players
local HttpService=game:GetService("HttpService")
local ROUTE_FILE="NoodleRoute.json"

CFG.TargetMode=CFG.TargetMode or "Nearest"
CFG.MinDist=CFG.MinDist or 0
CFG.NameFilter=CFG.NameFilter or ""
NH.recoveredErrors=NH.recoveredErrors or 0

local toastToken=0
local function toast(text)
	local lbl=NH.notifLabel
	if not lbl then return end
	toastToken=toastToken+1
	local my=toastToken
	lbl.Text=text lbl.Visible=true lbl.TextTransparency=0
	task.delay(1.8,function()
		if my~=toastToken then return end
		NH.tw(lbl,0.4,{TextTransparency=1})
		task.delay(0.4,function() if my==toastToken then lbl.Visible=false end end)
	end)
end

local logLines={}
local function log(msg)
	table.insert(logLines,1,os.date("%H:%M:%S").." "..msg)
	if #logLines>6 then table.remove(logLines) end
	if flags.debugMode then pcall(function() print("[NoodleHub] "..msg) end) end
	if NH.debugText and flags.debugMode then NH.debugText.Text=table.concat(logLines,"\n") end
end
NH.debugLog=log

-- detection filters over enemy finder
local origEnemyList=NH.enemyList
NH.enemyList=function(range)
	local list=origEnemyList(range)
	local out={}
	local excl={}
	for w in string.gmatch(string.lower(CFG.NameFilter or ""),"[^,%s]+") do excl[#excl+1]=w end
	for _,t in ipairs(list) do
		local ok=true
		if (CFG.MinDist or 0)>0 and t.dist<CFG.MinDist then ok=false end
		if ok and flags.onlyPlayers and not Players:GetPlayerFromCharacter(t.model) then ok=false end
		if ok and #excl>0 then
			local nm=string.lower(t.name)
			for _,w in ipairs(excl) do if string.find(nm,w,1,true) then ok=false break end end
		end
		if ok then out[#out+1]=t end
	end
	return out
end

-- smart target
local function pickTarget(list)
	if #list==0 then return nil end
	if CFG.TargetMode=="Lowest Health" then
		table.sort(list,function(a,b) return (a.hum and a.hum.Health or 0)<(b.hum and b.hum.Health or 0) end)
		return list[1]
	elseif CFG.TargetMode=="Highest Health" then
		table.sort(list,function(a,b) return (a.hum and a.hum.Health or 0)>(b.hum and b.hum.Health or 0) end)
		return list[1]
	elseif CFG.TargetMode=="Players First" then
		for _,t in ipairs(list) do if Players:GetPlayerFromCharacter(t.model) then return t end end
		return list[1]
	end
	return list[1]
end
local function smartTargetLoop()
	while flags.smartTarget do
		local t=pickTarget(NH.enemyList(CFG.TargetRange))
		_G.NoodleTarget=t
		if t then
			local cam=workspace.CurrentCamera
			if cam then
				local pos=t.part.Position+Vector3.new(0,1,0)
				cam.CFrame=cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position,pos),0.3)
			end
			NH.setStatus("Smart target: "..t.name)
		end
		task.wait(0.2)
	end
	_G.NoodleTarget=nil
	if not NH.anyActive() then NH.setStatus("Idle") end
end

-- farming route
local route={}
local function saveRoute()
	pcall(function() writefile(ROUTE_FILE,HttpService:JSONEncode(route)) end)
end
pcall(function()
	if isfile(ROUTE_FILE) then
		local data=HttpService:JSONDecode(readfile(ROUTE_FILE))
		if type(data)=="table" then
			for _,p in ipairs(data) do
				if type(p)=="table" and p[1] and p[2] and p[3] then route[#route+1]=Vector3.new(p[1],p[2],p[3]) end
			end
		end
	end
end)
local function updateRouteLabel()
	if NH.routeLabel then NH.routeLabel.Text="Route points: "..#route end
end
updateRouteLabel()
NH.addRoutePoint=function()
	local _,hrp=NH.getChar()
	if not hrp then toast("No character found") return end
	route[#route+1]=hrp.Position
	saveRoute() updateRouteLabel()
	toast("Point "..#route.." added")
	log("route point added ("..#route..")")
end
NH.clearRoute=function()
	route={}
	saveRoute() updateRouteLabel()
	toast("Route cleared")
	log("route cleared")
end
local function recordLoop()
	while flags.routeRecord do
		local _,hrp=NH.getChar()
		if hrp then
			local last=route[#route]
			if not last or (hrp.Position-last).Magnitude>3 then
				route[#route+1]=hrp.Position
				saveRoute() updateRouteLabel()
			end
		end
		task.wait(1.5)
	end
end
local function routeLoop()
	if #route==0 then toast("Route is empty. Add points first.") end
	while flags.farmRoute and #route>0 do
		for i,point in ipairs(route) do
			if not flags.farmRoute then break end
			NH.setStatus("Route point "..i.."/"..#route)
			NH.walkTo(Vector3.new(point.X,point.Y,point.Z)+Vector3.new(0,3,0),25,function() return flags.farmRoute end)
			task.wait(0.2)
		end
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

-- profiles
local PROFILES={
	Farming={"afk","giftEsp","collect","campEsp","prompts","enemyEsp","distance","healthBars","resourceEsp","chestEsp"},
	Combat={"attack","killAura","autoTarget","autoBlock","autoParry","autoDodge","enemyEsp","healthBars","combatNotif","dmgCounter","teamCheck"},
	["ESP Only"]={"playerEsp","enemyEsp","npcEsp","chestEsp","resourceEsp","distance","healthBars","tracers","nameTags"},
	Full={"afk","giftEsp","collect","campEsp","prompts","attack","killAura","autoTarget","autoBlock","autoParry","autoDodge","enemyEsp","playerEsp","chestEsp","resourceEsp","distance","healthBars","nameTags","combatNotif","dmgCounter","hitbox"},
	["Low End"]={"perfMode","lowGraphics","enemyEsp","distance","healthBars"},
}
NH.applyProfile=function(name)
	local list=PROFILES[name]
	if not list then return end
	log("profile: "..name)
	for id,v in pairs(flags) do
		if id~="amoled" and v==true and id~="debugMode" and id~="errorRecovery" then
			if NH.toggleSet[id] then NH.toggleSet[id](false) end
			NH.setFeature(id,false)
		end
	end
	for _,id in ipairs(list) do
		if NH.toggleSet[id] then NH.toggleSet[id](true) end
		NH.setFeature(id,true)
	end
	toast("Profile: "..name)
end

-- conflicts and stats
local startT=os.time()
local lastConflict=""
local CONFLICTS={
	{"autoTarget","smartTarget","Auto Target and Smart Target are both on. Use one of them."},
	{"autoBlock","autoParry","Auto Block and Auto Parry are both on. They may fight each other."},
	{"collect","killAura","Gift Collector and Kill Aura are both on. Movement may conflict."},
}
local function fmtTime(sec)
	sec=math.floor(sec)
	local m=math.floor(sec/60)
	local s=sec%60
	if m>0 then return m.."m "..s.."s" end
	return s.."s"
end
task.spawn(function()
	while true do
		task.wait(1)
		pcall(function()
			local found={}
			for _,c in ipairs(CONFLICTS) do
				if flags[c[1]] and flags[c[2]] then found[#found+1]=c[3] end
			end
			if flags.lowGraphics and CFG.VisualRange>120 then found[#found+1]="Low Graphics is on with a large visual range. This may lag." end
			if NH.conflictText then
				if #found==0 then NH.conflictText.Text="No conflicts" else NH.conflictText.Text=table.concat(found,"\n") end
			end
			local joined=table.concat(found,"|")
			if #found>0 and joined~=lastConflict then lastConflict=joined toast(found[1])
			elseif #found==0 then lastConflict="" end
			if NH.statsText then
				local list=NH.enemyList(CFG.TargetRange)
				local active=0
				for _,v in pairs(flags) do if v==true then active=active+1 end end
				local lines={}
				lines[#lines+1]="Targets in filter: "..#list..(list[1] and ("   Nearest: "..math.floor(list[1].dist).."m") or "")
				lines[#lines+1]="Active features: "..active.."   Recovered errors: "..NH.recoveredErrors
				lines[#lines+1]="Session: "..fmtTime(os.time()-startT)
				NH.statsText.Text=table.concat(lines,"\n")
			end
			if NH.debugText then
				if flags.debugMode then NH.debugText.Text=(#logLines>0 and table.concat(logLines,"\n") or "No log yet")
				else NH.debugText.Text="Debug mode is off" end
			end
		end)
	end
end)

-- setFeature with error recovery and logging
local oldSet=NH.setFeature
NH.setFeature=function(id,on)
	if id=="smartTarget" then
		flags.smartTarget=on and true or false
		if on then task.spawn(smartTargetLoop) end
		NH.updateStatusDot() log("smartTarget "..tostring(on)) return
	end
	if id=="farmRoute" then
		flags.farmRoute=on and true or false
		if on then task.spawn(routeLoop) end
		log("farmRoute "..tostring(on)) return
	end
	if id=="routeRecord" then
		flags.routeRecord=on and true or false
		if on then task.spawn(recordLoop) end
		log("routeRecord "..tostring(on)) return
	end
	if id=="onlyPlayers" then
		flags.onlyPlayers=on and true or false
		NH.updateStatusDot() log("onlyPlayers "..tostring(on)) return
	end
	if id=="errorRecovery" then
		flags.errorRecovery=on and true or false
		log("errorRecovery "..tostring(on)) return
	end
	if id=="debugMode" then
		flags.debugMode=on and true or false
		if NH.debugText then NH.debugText.Text=flags.debugMode and (#logLines>0 and table.concat(logLines,"\n") or "No log yet") or "Debug mode is off" end
		log("debugMode "..tostring(on))
		return
	end
	log((on and "ON " or "OFF ")..tostring(id))
	local ok,err=pcall(oldSet,id,on)
	if not ok then
		NH.recoveredErrors=NH.recoveredErrors+1
		log("ERROR "..tostring(id)..": "..tostring(err))
		flags[id]=false
		pcall(function() if NH.toggleSet[id] then NH.toggleSet[id](false) end end)
		if flags.errorRecovery then toast("Recovered: "..tostring(id).." failed and was turned off") end
		NH.updateStatusDot()
	end
end
