-- What a journey costs, and the names of Teleporters. Pure Lua, no engine.
local teleporter = { LONGEST_NAME = 24 }

function teleporter.cost(distance, values)
	return math.min(values.most, values.start + values.per_block * math.floor(distance + 0.5))
end

-- A name without colours, line breaks and spaces around it, or nil if nothing is left.
function teleporter.clean_name(name)
	name = (name or ""):gsub("\27%([^)]*%)", ""):gsub("%c", ""):match("^%s*(.-)%s*$")
	local letters = {}
	for letter in name:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		if #letters < teleporter.LONGEST_NAME then letters[#letters + 1] = letter end
	end
	return #letters > 0 and table.concat(letters) or nil
end

-- The lowest number that makes a new name out of `pattern`.
function teleporter.free_number(names, pattern)
	local taken = {}
	for _, name in ipairs(names) do taken[name] = true end
	local number = 1
	while taken[pattern:format(number)] do number = number + 1 end
	return number
end

return teleporter
