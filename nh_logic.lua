-- Noodle Hub logic
local NH=_G.NoodleNH
local CFG=NH.CFG
local flags=NH.flags
local VU=nil
pcall(function() VU=game:FindService("VirtualUser") end)
NH.VU=VU
local NPCWORDS={"npc","villager","citizen","merchant"}
NH.NPCWORDS=NPCWORDS

local function tapKey(k)
	pcall(function() keypress(k) task.wait(0.08) keyrelease(k) end)
end
local function holdKey(k) pcall(function() keypress(k) end) end
local function releaseKey(k) pcall(function() keyrelease(k) end) end
NH.tapKey=tapKey

local function afkLoop()
	while flags.afk do
		if VU then
			pcall(function() VU:CaptureController() VU:ClickButton1(Vector2.new(0,0)) end)
		else
			local _,_,hum=NH.getChar()
			if hum then hum:MoveTo(hum.RootPart and hum.RootPart.Position or Vector3.zero) end
		end
		task.wait(CFG.AfkEvery)
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local function clearTags(keyword)
	local tags=NH.espTags[keyword]
	if not tags then return end
	for _,tag in pairs(tags) do if tag and tag.Parent then tag:Destroy() end end
	NH.espTags[keyword]=nil
end
NH.clearTags=clearTags

local function spawnEspLoop(keyword,label,color,isOn)
	task.spawn(function()
		while isOn() do
			NH.espTags[keyword]=NH.espTags[keyword] or {}
			local tags=NH.espTags[keyword]
			local _,hrp=NH.getChar()
			local seen={}
			for _,g in ipairs(NH.scanNamed(keyword)) do
				local part=g.part
				if part.Parent then
					seen[part]=true
					local dist=hrp and math.floor((part.Position-hrp.Position).Magnitude) or 0
					local tag=tags[part]
					if not tag or not tag.Parent then
						local bb=Instance.new("BillboardGui")
						bb.Size=UDim2.fromOffset(90,22) bb.AlwaysOnTop=true bb.Adornee=part bb.Parent=part
						local lbl=Instance.new("TextLabel")
						lbl.Size=UDim2.fromScale(1,1) lbl.BackgroundTransparency=1 lbl.TextColor3=color
						lbl.Font=Enum.Font.GothamBold lbl.TextSize=13 lbl.TextStrokeTransparency=0.3 lbl.Text=label
						lbl.Parent=bb
						tags[part]=bb tag=bb
					end
					local lbl=tag:FindFirstChildOfClass("TextLabel")
					if lbl then lbl.Text=label.." "..dist.."m" end
				end
			end
			for part,tag in pairs(tags) do
				if not seen[part] then if tag.Parent then tag:Destroy() end tags[part]=nil end
			end
			task.wait(0.5)
		end
		clearTags(keyword)
	end)
end

local function collectLoop()
	while flags.collect do
		local _,hrp=NH.getChar()
		if hrp then
			local best,bd
			for _,g in ipairs(NH.scanNamed("gift_p")) do
				if g.part.Parent then
					local d=(g.part.Position-hrp.Position).Magnitude
					if not bd or d<bd then best,bd=g,d end
				end
			end
			if best then
				NH.setStatus("Walking to gift...")
				NH.walkTo(best.part.Position+Vector3.new(0,3,0),20,function() return flags.collect end)
				for _,p in ipairs(best.obj:GetDescendants()) do
					if p:IsA("ProximityPrompt") then pcall(function() fireproximityprompt(p,2) end) end
				end
				task.wait(0.6)
			else
				NH.setStatus("No gifts found")
				task.wait(2)
			end
		else
			task.wait(0.5)
		end
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local PROMPT_WORDS={"gift","camp","capture","chest","gate","portal","reward"}
local function promptLoop()
	while flags.prompts do
		local _,hrp=NH.getChar()
		if hrp then
			for _,d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled and d.Parent and d.Parent:IsA("BasePart") then
					local part=d.Parent
					if (part.Position-hrp.Position).Magnitude<=CFG.PromptRange then
						local anc=part
						local ok=false
						for _=1,3 do
							if anc then
								if NH.hasWord(anc.Name,PROMPT_WORDS) then ok=true break end
								anc=anc.Parent
							end
						end
						if ok then pcall(function() fireproximityprompt(d,1) end) end
					end
				end
			end
			NH.setStatus("Auto Prompts running")
		end
		task.wait(0.5)
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local BUILD_FALLBACK={"Barracks","ArcheryRange","Stable","GoldMine"}
local function buildLoop()
	if not NH.firesignal then
		NH.setStatus("Auto Build needs firesignal")
		flags.build=false
		if NH.toggleSet.build then NH.toggleSet.build(false) end
		return
	end
	while flags.build do
		local place=NH.getGui("KingdomBuildUI.PlaceBar.Place")
		local upgrade=NH.getGui("KingdomBuildUI.BuildingPanel.Upgrade")
		local closePanel=NH.getGui("KingdomBuildUI.BuildingPanel.Close")
		if place and place.Visible then
			NH.press(place) NH.setStatus("Placing building...") task.wait(CFG.BuildEvery)
		elseif upgrade and upgrade.Visible then
			NH.press(upgrade) NH.setStatus("Upgrading building...") task.wait(CFG.BuildEvery)
			if closePanel and closePanel.Visible then NH.press(closePanel) end
			task.wait(0.4)
		else
			local openBuild=NH.getGui("KingdomUI.Purse.Build") or NH.getGui("KingdomUI.TopBar.Build")
			if openBuild then NH.press(openBuild) end
			task.wait(0.4)
			local strip=NH.getGui("KingdomBuildUI.Cards.Strip")
			if strip then
				local choices={NH.buildChoice}
				for _,n in ipairs(BUILD_FALLBACK) do if n~=NH.buildChoice then table.insert(choices,n) end end
				for _,name in ipairs(choices) do
					local card=strip:FindFirstChild(name)
					if card and card.Visible then NH.press(card) NH.setStatus("Picked "..name) task.wait(0.5) break end
				end
			end
			task.wait(CFG.BuildEvery)
		end
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local function armyLoop()
	while flags.army do
		local attack=NH.getGui("ArmyHUD.CommandBar.Orders.Attack")
		if attack then NH.press(attack) NH.setStatus("Army: Attack order sent") end
		task.wait(CFG.ArmyEvery)
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local function attackLoop()
	while flags.attack do
		if VU then
			pcall(function() VU:CaptureController() VU:ClickButton1(Vector2.new(0,0)) end)
			task.wait(CFG.AttackDelay)
		else
			NH.setStatus("Auto Attack not supported here")
			flags.attack=false
			if NH.toggleSet.attack then NH.toggleSet.attack(false) end
		end
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

-- enemy finder
function NH.enemyList(range)
	local _,hrp=NH.getChar()
	local out={}
	if not hrp then return out end
	for _,d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d~=NH.LP.Character then
			local hum=d:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health>0 then
				local pl=NH.Players:GetPlayerFromCharacter(d)
				local ok=true
				if pl and pl==NH.LP then ok=false end
				if ok and flags.teamCheck and NH.sameTeam(d) then ok=false end
				if ok and not pl and NH.hasWord(d.Name,NPCWORDS) then ok=false end
				if ok then
					local part=hum.RootPart or d:FindFirstChildWhichIsA("BasePart",true)
					if part then
						local dist=(part.Position-hrp.Position).Magnitude
						if dist<=range then out[#out+1]={model=d,hum=hum,part=part,dist=dist,name=pl and pl.DisplayName or d.Name} end
					end
				end
			end
		end
	end
	table.sort(out,function(a,b) return a.dist<b.dist end)
	return out
end

local function autoTargetLoop()
	while flags.autoTarget do
		local t=NH.enemyList(CFG.TargetRange)[1]
		_G.NoodleTarget=t
		if t then
			local cam=workspace.CurrentCamera
			if cam then
				local pos=t.part.Position+Vector3.new(0,1,0)
				cam.CFrame=cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position,pos),0.3)
			end
			NH.setStatus("Target: "..t.name)
		end
		task.wait(0.2)
	end
	_G.NoodleTarget=nil
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local function killAuraLoop()
	while flags.killAura do
		local list=NH.enemyList(CFG.AuraRange)
		local char,hrp=NH.getChar()
		local tool=char and char:FindFirstChildOfClass("Tool")
		for _,t in ipairs(list) do
			if tool then pcall(function() tool:Activate() end) end
			pcall(function() firetouchinterest(t.part,hrp,0) firetouchinterest(t.part,hrp,1) end)
		end
		if #list>0 then
			if VU then pcall(function() VU:CaptureController() VU:ClickButton1(Vector2.new(0,0)) end) end
			NH.setStatus("Kill Aura: "..#list.." in range")
		end
		task.wait(CFG.AttackDelay)
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local blocking=false
local function blockLoop()
	while flags.autoBlock do
		local t=NH.enemyList(CFG.BlockRange)[1]
		if t and not blocking then blocking=true holdKey(CFG.BlockKey) NH.setStatus("Auto Block: holding") end
		if not t and blocking then blocking=false releaseKey(CFG.BlockKey) end
		task.wait(0.15)
	end
	if blocking then blocking=false releaseKey(CFG.BlockKey) end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local function dodgeLoop()
	while flags.autoDodge do
		local t=NH.enemyList(CFG.BlockRange)[1]
		if t then
			tapKey(CFG.DodgeKey)
			if flags.combatNotif then NH.notify("Dodged "..t.name) end
			task.wait(0.6)
		else
			task.wait(0.2)
		end
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local function parryLoop()
	while flags.autoParry do
		local t=NH.enemyList(CFG.BlockRange)[1]
		if t then
			tapKey(CFG.ParryKey)
			if flags.combatNotif then NH.notify("Parry "..t.name) end
			task.wait(0.45)
		else
			task.wait(0.2)
		end
	end
	if not NH.anyActive() then NH.setStatus("Idle") end
end

local startMap={afk=afkLoop,collect=collectLoop,prompts=promptLoop,build=buildLoop,army=armyLoop,attack=attackLoop,autoTarget=autoTargetLoop,killAura=killAuraLoop,autoBlock=blockLoop,autoDodge=dodgeLoop,autoParry=parryLoop}

NH.setFeature=function(id,on)
	flags[id]=on and true or false
	if id=="giftEsp" then
		if on then spawnEspLoop("gift_p","GIFT",Color3.fromRGB(120,220,255),function() return flags.giftEsp end) else clearTags("gift_p") end
	elseif id=="campEsp" then
		if on then spawnEspLoop("BanditCamp","CAMP",Color3.fromRGB(255,170,90),function() return flags.campEsp end) else clearTags("BanditCamp") end
	elseif startMap[id] then
		if on then task.spawn(startMap[id]) end
	end
	if (id=="dmgCounter" or id=="combatNotif") and NH.ensureDamageLoop then NH.ensureDamageLoop() end
	NH.updateStatusDot()
end
