-- Noodle Hub info dump for SuperNations
local Players=game:GetService("Players")
local LP=Players.LocalPlayer
local out={}
local function add(s) table.insert(out,tostring(s)) end
local KEYWORDS={"wood","stone","tree","rock","ore","iron","copper","gold","town","hall","shop","house","wall","farm","job","craft","gate"}
local function hasKeyword(name)
	local n=string.lower(name or "")
	for _,w in ipairs(KEYWORDS) do
		if string.find(n,w,1,true) then return true end
	end
	return false
end

add("Place ID: "..game.PlaceId)
pcall(function()
	local info=game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	add("Game: "..tostring(info and info.Name))
end)

add("")
add("=== PROXIMITY PROMPTS ===")
local prompts={}
for _,d in ipairs(workspace:GetDescendants()) do
	if d:IsA("ProximityPrompt") then
		local parent=d.Parent and d.Parent.Name or "?"
		local key=parent.." / prompt: "..d.Name.." / action: "..tostring(d.ActionText).." / obj: "..tostring(d.ObjectText)
		prompts[key]=(prompts[key] or 0)+1
	end
end
local pkeys={}
for k,v in pairs(prompts) do table.insert(pkeys,k.."  x"..v) end
table.sort(pkeys)
if #pkeys==0 then add("none found") end
for i,k in ipairs(pkeys) do
	if i>120 then add("... more hidden") break end
	add(k)
end

add("")
add("=== LEADERSTATS ===")
local ls=LP:FindFirstChild("leaderstats")
if ls then
	for _,v in ipairs(ls:GetChildren()) do add(v.Name.." = "..tostring(v.Value)) end
else
	add("none")
end

add("")
add("=== PLAYER ATTRIBUTES ===")
local anyAttr=false
for k,v in pairs(LP:GetAttributes()) do anyAttr=true add(tostring(k).." = "..tostring(v)) end
if not anyAttr then add("none") end

add("")
add("=== CHARACTER ATTRIBUTES ===")
local ch=LP.Character
if ch then
	local anyCh=false
	for k,v in pairs(ch:GetAttributes()) do anyCh=true add(tostring(k).." = "..tostring(v)) end
	if not anyCh then add("none") end
else
	add("no character")
end

add("")
add("=== SCREEN TEXT ===")
local pg=LP:FindFirstChild("PlayerGui")
if pg then
	local seen={}
	local count=0
	for _,d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			local t=tostring(d.Text or ""):gsub("%s+"," ")
			if #t>0 and #t<=70 and not seen[t] then
				seen[t]=true
				count=count+1
				if count<=150 then add(t) end
			end
		end
	end
	if count==0 then add("none") end
else
	add("no PlayerGui")
end

add("")
add("=== OBJECTS WITH KEYWORDS ===")
local objs={}
for _,d in ipairs(workspace:GetDescendants()) do
	if d:IsA("BasePart") and hasKeyword(d.Name) then
		objs[d.Name]=(objs[d.Name] or 0)+1
	end
end
local okeys={}
for k,v in pairs(objs) do table.insert(okeys,k.."  x"..v) end
table.sort(okeys)
if #okeys==0 then add("none found") end
for i,k in ipairs(okeys) do
	if i>80 then add("... more hidden") break end
	add(k)
end

add("")
add("=== WORKSPACE CHILDREN ===")
local wkeys={}
for _,c in ipairs(workspace:GetChildren()) do table.insert(wkeys,c.Name) end
table.sort(wkeys)
for i,k in ipairs(wkeys) do
	if i>60 then add("... more hidden") break end
	add(k)
end

local text=table.concat(out,"\n")
print("=== NOODLE DUMP START ===")
print(text)
print("=== NOODLE DUMP END ===")
pcall(function() setclipboard(text) end)

local gui=Instance.new("ScreenGui")
gui.Name="NoodleDump"
gui.ResetOnSpawn=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent=game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent=LP:WaitForChild("PlayerGui") end

local frame=Instance.new("Frame")
frame.Size=UDim2.fromOffset(320,440)
frame.AnchorPoint=Vector2.new(0.5,0.5)
frame.Position=UDim2.fromScale(0.5,0.5)
frame.BackgroundColor3=Color3.fromRGB(22,22,28)
frame.Parent=gui
local fc=Instance.new("UICorner")
fc.CornerRadius=UDim.new(0,12)
fc.Parent=frame

local title=Instance.new("TextLabel")
title.Size=UDim2.new(1,-50,0,34)
title.Position=UDim2.fromOffset(12,6)
title.BackgroundTransparency=1
title.Text="Noodle Dump (copied)"
title.TextColor3=Color3.fromRGB(255,255,255)
title.Font=Enum.Font.GothamBold
title.TextSize=15
title.TextXAlignment=Enum.TextXAlignment.Left
title.Parent=frame

local close=Instance.new("TextButton")
close.Size=UDim2.fromOffset(32,32)
close.Position=UDim2.new(1,-40,0,5)
close.BackgroundColor3=Color3.fromRGB(54,54,64)
close.Text="X"
close.TextColor3=Color3.fromRGB(220,220,230)
close.Font=Enum.Font.GothamBold
close.TextSize=14
close.Parent=frame
local cc=Instance.new("UICorner")
cc.CornerRadius=UDim.new(0,8)
cc.Parent=close
close.Activated:Connect(function() frame.Visible=false end)

local box=Instance.new("TextBox")
box.Size=UDim2.new(1,-20,1,-78)
box.Position=UDim2.fromOffset(10,44)
box.BackgroundColor3=Color3.fromRGB(30,30,38)
box.TextColor3=Color3.fromRGB(230,230,240)
box.Font=Enum.Font.Code
box.TextSize=11
box.TextWrapped=true
box.MultiLine=true
box.TextEditable=false
box.ClearTextOnFocus=false
box.Text=text
box.Parent=frame
local bc=Instance.new("UICorner")
bc.CornerRadius=UDim.new(0,8)
bc.Parent=box

local copyBtn=Instance.new("TextButton")
copyBtn.Size=UDim2.new(1,-20,0,30)
copyBtn.Position=UDim2.new(0,10,1,-36)
copyBtn.BackgroundColor3=Color3.fromRGB(60,110,200)
copyBtn.Text="Copy again"
copyBtn.TextColor3=Color3.fromRGB(255,255,255)
copyBtn.Font=Enum.Font.GothamBold
copyBtn.TextSize=13
copyBtn.Parent=frame
local c2=Instance.new("UICorner")
c2.CornerRadius=UDim.new(0,8)
c2.Parent=copyBtn
copyBtn.Activated:Connect(function()
	pcall(function() setclipboard(text) end)
	copyBtn.Text="Copied"
end)

print("Noodle dump ready")
