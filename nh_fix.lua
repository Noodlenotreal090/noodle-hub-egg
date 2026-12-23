-- Noodle Hub layout fix: fit all tabs in sidebar
local NH=_G.NoodleNH
for _,b in ipairs(NH.sidebar:GetChildren()) do
	if b:IsA("TextButton") then
		b.Size=UDim2.new(1,0,0,32)
		for _,l in ipairs(b:GetChildren()) do
			if l:IsA("TextLabel") then
				if l.Size.Y.Offset==20 then
					l.Position=UDim2.new(0,10,0.5,-10)
				else
					l.Size=UDim2.new(1,-36,0,20)
					l.Position=UDim2.new(0,34,0.5,-10)
				end
			end
		end
	end
end
local layout=NH.sidebar:FindFirstChildOfClass("UIListLayout")
if layout then layout.Padding=UDim.new(0,2) end
