-- Noodle Hub extra 2: UI extras and utilities
local NH=_G.NoodleNH
local CFG=NH.CFG
local flags=NH.flags
local LP=NH.LP
local Players=NH.Players
local UIS=NH.UIS
local gui=NH.gui
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local TeleportService=game:GetService("TeleportService")
local CONFIG_FILE="NoodleConfig.json"
local DISCORD_URL=""

-- toast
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

-- AMOLED theme
local COLOR_MAP={
	[Color3.fromRGB(22,22,28)]=Color3.fromRGB(0,0,0),
	[Color3.fromRGB(30,30,38)]=Color3.fromRGB(12,12,16),
	[Color3.fromRGB(40,40,52)]=Color3.fromRGB(24,24,32),
	[Color3.fromRGB(52,52,66)]=Color3.fromRGB(24,24,32),
	[Color3.fromRGB(34,34,44)]=Color3.fromRGB(14,14,18),
	[Color3.fromRGB(20,20,26)]=Color3.fromRGB(8,8,10),
	[Color3.fromRGB(26,26,34)]=Color3.fromRGB(0,0,0),
	[Color3.fromRGB(25,25,32)]=Color3.fromRGB(0,0,0),
	[Color3.fromRGB(16,16,21)]=Color3.fromRGB(0,0,0),
	[Color3.fromRGB(17,17,22)]=Color3.fromRGB(0,0,0),
}
local REVERSE_MAP={}
for a,b in pairs(COLOR_MAP) do
	REVERSE_MAP[b]=REVERSE_MAP[b] or a
end
local function applyAmoled(on)
	local map=on and COLOR_MAP or REVERSE_MAP
	for _,d in ipairs(gui:GetDescendants()) do
		if d:IsA("GuiObject") then
			local c=map[d.BackgroundColor3]
			if c then pcall(function() d.BackgroundColor3=c end) end
		end
	end
	for _,frame in ipairs({NH.window,NH.keyScreen}) do
		local g=frame:FindFirstChildOfClass("UIGradient")
		if g then
			if on then
				g.Color=ColorSequence.new(Color3.fromRGB(4,4,6),Color3.fromRGB(0,0,0))
			else
				g.Color=ColorSequence.new(Color3.fromRGB(25,25,32),Color3.fromRGB(17,17,22))
			end
		end
	end
end

-- search filter
local function applyFilter(q)
	q=string.lower(q or "")
	for _,sf in ipairs(gui:GetDescendants()) do
		if sf:IsA("ScrollingFrame") then
			for _,row in ipairs(sf:GetChildren()) do
				if row:IsA("Frame") and row.LayoutOrder>0 then
					local isSection=(row.BackgroundTransparency==1 and row.Size.Y.Offset<=20)
					if q=="" then
						row.Visible=true
					elseif isSection then
						row.Visible=false
					else
						local text=""
						for _,d in ipairs(row:GetDescendants()) do
							if d:IsA("TextLabel") then text=text.." "..string.lower(d.Text or "") end
						end
						row.Visible=string.find(text,q,1,true)~=nil
					end
				end
			end
		end
	end
end
if NH.searchBox then
	NH.searchBox:GetPropertyChangedSignal("Text"):Connect(function() applyFilter(NH.searchBox.Text) end)
end

-- config
local function snapshot()
	local f={}
	for k,v in pairs(flags) do if type(v)=="boolean" then f[k]=v end end
	return {CFG=CFG,flags=f,buildChoice=NH.buildChoice}
end
NH.saveConfig=function()
	local ok,res=pcall(function()
		writefile(CONFIG_FILE,HttpService:JSONEncode(snapshot()))
	end)
	if ok then toast("Config saved") else toast("Could not save config") end
end
NH.loadConfig=function()
	local ok,data=pcall(function()
		if not isfile(CONFIG_FILE) then return nil end
		return HttpService:JSONDecode(readfile(CONFIG_FILE))
	end)
	if not ok or not data or not data.CFG then toast("No saved config found") return end
	for k,v in pairs(data.CFG) do
		if CFG[k]~=nil and type(v)==type(CFG[k]) then CFG[k]=v end
	end
	NH.buildChoice=data.buildChoice or NH.buildChoice
	for id,want in pairs(data.flags or {}) do
		local w=want and true or false
		if NH.flags[id]~=w and NH.setFeature then
			if NH.toggleSet[id] then NH.toggleSet[id](w) end
			NH.setFeature(id,w)
		end
	end
	toast("Config loaded")
end

NH.openDiscord=function()
	if DISCORD_URL=="" then
		toast("No Discord link set yet")
		NH.setStatus("Ask Buffy to add your Discord link")
		return
	end
	local ok=pcall(function() setclipboard(DISCORD_URL) end)
	NH.setStatus(ok and "Discord link copied" or "Discord: "..DISCORD_URL)
end

-- perf and low graphics
NH.visualInterval=0.25
local oldShadows=nil
local oldQuality=nil
local function applyLowGraphics(on)
	pcall(function()
		if on then
			if oldShadows==nil then oldShadows=Lighting.GlobalShadows end
			Lighting.GlobalShadows=false
			local ug=game:GetService("UserGameSettings")
			if oldQuality==nil then oldQuality=ug.SavedQualityLevel end
			ug.SavedQualityLevel=Enum.SavedQualitySetting.QualityLevel1
		else
			if oldShadows~=nil then Lighting.GlobalShadows=oldShadows end
			local ug=game:GetService("UserGameSettings")
			if oldQuality~=nil then ug.SavedQualityLevel=oldQuality end
		end
	end)
end

-- reconnect
local function reconnectNow()
	local ok=pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId,game.JobId,LP)
	end)
	if ok then NH.setStatus("Reconnecting...") else NH.setStatus("Auto Reconnect not supported here") end
end

-- menu keybind
UIS.InputBegan:Connect(function(input,gp)
	if gp then return end
	if input.UserInputType~=Enum.UserInputType.Keyboard then return end
	local mk=CFG.MenuKey
	if not mk or mk=="None" then return end
	if input.KeyCode==Enum.KeyCode[mk] then
		local w=NH.window
		if w.Visible then w.Visible=false else w.Visible=true w.Size=UDim2.fromOffset(NH.WIN_W,NH.WIN_H) end
	end
end)

-- fps
local fpsFrames=0
RunService.RenderStepped:Connect(function() fpsFrames=fpsFrames+1 end)
local startTime=os.time()
local function fmtTime(sec)
	sec=math.floor(sec)
	local h=math.floor(sec/3600)
	local m=math.floor((sec%3600)/60)
	local s=sec%60
	if h>0 then return string.format("%dh %dm %ds",h,m,s) end
	return string.format("%dm %ds",m,s)
end

-- hook setFeature
local oldSet=NH.setFeature
NH.setFeature=function(id,on)
	if id=="amoled" then
		flags.amoled=on and true or false
		applyAmoled(flags.amoled)
		NH.updateStatusDot()
		return
	end
	if id=="perfMode" then
		flags.perfMode=on and true or false
		NH.visualInterval=flags.perfMode and 0.75 or 0.25
		NH.updateStatusDot()
		return
	end
	if id=="lowGraphics" then
		flags.lowGraphics=on and true or false
		applyLowGraphics(flags.lowGraphics)
		NH.updateStatusDot()
		return
	end
	if id=="autoReconnect" then
		flags.autoReconnect=on and true or false
		if on then reconnectNow() end
		return
	end
	if id=="serverInfo" or id=="fpsCounter" or id=="pingDisplay" or id=="playerCounter" or id=="sessionTimer" then
		flags[id]=on and true or false
		NH.updateStatusDot()
		return
	end
	oldSet(id,on)
end

-- live UI loop
task.spawn(function()
	while true do
		task.wait(1)
		local fps=fpsFrames fpsFrames=0
		local parts={}
		if flags.serverInfo then
			local job=game.JobId or ""
			parts[#parts+1]="Place: "..tostring(game.PlaceId).."   Job: "..(job~="" and string.sub(job,1,8) or "private")
		end
		if flags.fpsCounter then parts[#parts+1]="FPS: "..tostring(fps) end
		if flags.pingDisplay then
			local ping=0
			pcall(function() ping=math.floor(LP:GetNetworkPing()*1000) end)
			parts[#parts+1]="Ping: "..ping.." ms"
		end
		if flags.playerCounter then
			parts[#parts+1]="Players: "..#Players:GetPlayers().."/"..Players.MaxPlayers
		end
		if flags.sessionTimer then parts[#parts+1]="Session: "..fmtTime(os.time()-startTime) end
		if NH.utilInfoText then
			if #parts>0 then NH.utilInfoText.Text=table.concat(parts,"\n") NH.utilInfoText.TextColor3=NH.Theme.text
			else NH.utilInfoText.Text="Turn on utilities to see live info" NH.utilInfoText.TextColor3=NH.Theme.dim end
		end
		if NH.configStatusText then
			NH.configStatusText.Text="Block "..tostring(CFG.BlockKey).." | Parry "..tostring(CFG.ParryKey).." | Dodge "..tostring(CFG.DodgeKey).." | Sprint "..tostring(CFG.SprintKey).."\nMenu: "..tostring(CFG.MenuKey or "None")
		end
	end
end)

-- apply AMOLED on load
flags.amoled=true
applyAmoled(true)
