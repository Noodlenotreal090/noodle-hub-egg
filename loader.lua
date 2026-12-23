-- Noodle Loader: detects the game and loads the right script
local BASE = "https://raw.githubusercontent.com/Noodlenotreal090/noodle-hub-egg/main/"

local SCRIPTS = {
	[107778070777162] = { name = "Steal An Egg", file = "noodle_hub.lua" },
	[106246892239234] = { name = "Siege A Kingdom", file = "noodle_siege.lua" },
}

local place = game.PlaceId
local pick = SCRIPTS[place]
if not pick then
	warn("Noodle Loader: no script for place " .. tostring(place))
	return
end

print("Noodle Loader: " .. pick.name)

local ok, src = pcall(function()
	return game:HttpGet(BASE .. pick.file)
end)
if not ok or not src or #src == 0 then
	warn("Noodle Loader: download failed for " .. pick.file)
	return
end

local fn, err = loadstring(src)
if not fn then
	warn("Noodle Loader: " .. tostring(err))
	return
end
fn()
