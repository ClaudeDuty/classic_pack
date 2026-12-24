-- Which sources a Pump takes. Pure Lua; is_source(pos) answers for the map.
local pump = {}

-- Down first: what falls comes last.
local DIRS = {
	{ x = 0, y = -1, z = 0 }, { x = 1, y = 0, z = 0 }, { x = -1, y = 0, z = 0 },
	{ x = 0, y = 0, z = 1 }, { x = 0, y = 0, z = -1 }, { x = 0, y = 1, z = 0 },
}
pump.dirs = DIRS

local function beside(pos, dir) return { x = pos.x + dir.x, y = pos.y + dir.y, z = pos.z + dir.z } end

-- The game brings a source of water back between two others on its level.
function pump.comes_back(pos, is_source)
	local beside_it = 0
	for _, dir in ipairs(DIRS) do
		if dir.y == 0 and is_source(beside(pos, dir)) then beside_it = beside_it + 1 end
	end
	return beside_it >= 2
end

-- The sources that hang together with the one at `start`, the nearest first: at
-- most `most`, and none further than `reach` along any axis.
function pump.search(start, is_source, reach, most)
	if not is_source(start) then return {} end
	local list, seen = { start }, { [start.x .. "," .. start.y .. "," .. start.z] = true }
	local i = 1
	while list[i] and #list < most do
		for _, dir in ipairs(DIRS) do
			local p = beside(list[i], dir)
			local key = p.x .. "," .. p.y .. "," .. p.z
			if not seen[key] and #list < most and math.abs(p.x - start.x) <= reach
					and math.abs(p.y - start.y) <= reach and math.abs(p.z - start.z) <= reach then
				seen[key] = true
				if is_source(p) then list[#list + 1] = p end
			end
		end
		i = i + 1
	end
	return list
end

return pump
