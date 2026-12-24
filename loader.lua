-- Noodle Hub loader
local base="https://raw.githubusercontent.com/Noodlenotreal090/noodle-hub-egg/main/"
local id=game.PlaceId
if id==107778070777162 then
	loadstring(game:HttpGet(base.."noodle_hub.lua"))()
elseif id==84083912576274 then
	loadstring(game:HttpGet(base.."noodle_supernations.lua"))()
else
	local files={"nh_core.lua","nh_ui.lua","nh_ui2.lua","nh_ui3.lua","nh_ui4.lua","nh_logic.lua","nh_visuals.lua","nh_extra.lua","nh_extra2.lua","nh_extra3.lua","nh_fix.lua","nh_init.lua"}
	for _,f in ipairs(files) do
		local ok,err=pcall(function()
			local src=game:HttpGet(base..f)
			local fn=loadstring(src)
			if fn then fn() end
		end)
		if not ok then
			warn("Noodle Hub load error in "..f..": "..tostring(err))
		end
	end
end
