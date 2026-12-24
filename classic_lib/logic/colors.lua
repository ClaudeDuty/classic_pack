-- Colour rules shared by tubes and linked containers. Pure Lua, no engine.
local colors = {}

-- Different colours never connect; no colour connects to everything.
function colors.connects(a, b)
	return a == nil or b == nil or a == b
end

-- { id = { palette_index = n, ... } } -> list sorted by palette index.
function colors.ordered(source)
	local list = {}
	for id, def in pairs(source) do
		list[#list + 1] = { id = id, index = def.palette_index, hex = def.rgb, name = def.readable_name }
	end
	table.sort(list, function(a, b) return a.index < b.index end)
	return list
end

return colors
