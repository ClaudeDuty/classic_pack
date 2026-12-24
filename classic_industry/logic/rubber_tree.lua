-- Shapes of the Rubber Tree, as Luanti schematics. Pure Lua.
local tree = {}

local TRUNK = 6
local WIDTH, HEIGHT, MIDDLE = 5, 9, 2

-- Height above the ground -> facedir of each wet spot.
local RESIN = {
	{ [2] = 0 },
	{ [1] = 1, [3] = 3 },
	{ [2] = 2, [4] = 1 },
	{ [1] = 0, [2] = 3, [4] = 2 },
}

local function is_leaf(x, y, z)
	local dx, dz = math.abs(x - MIDDLE), math.abs(z - MIDDLE)
	if y == 3 or y == 4 then return dx + dz <= 3 end
	if y == 5 then return dx + dz <= 2 end
	if y == 6 then return dx + dz <= 1 end
	return y > 6 and dx + dz == 0
end

-- names: node names for log, resin and leaves
function tree.shapes(names)
	local shapes = {}
	for i, spots in ipairs(RESIN) do
		local data = {}
		for z = 0, WIDTH - 1 do for y = 0, HEIGHT - 1 do for x = 0, WIDTH - 1 do
			local node = { name = "air", prob = 0 }
			if x == MIDDLE and z == MIDDLE and y < TRUNK then
				if spots[y] then
					node = { name = names.resin, param2 = spots[y], force_place = true }
				else
					node = { name = names.log, force_place = true }
				end
			elseif is_leaf(x, y, z) then
				node = { name = names.leaves }
			end
			data[#data + 1] = node
		end end end
		shapes[i] = { size = { x = WIDTH, y = HEIGHT, z = WIDTH }, data = data }
	end
	return shapes
end

return tree
