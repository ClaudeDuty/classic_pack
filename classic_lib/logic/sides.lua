-- Faces of a node and the vanilla rules attached to them. Pure Lua, no engine.
--
-- A "side" is always the unit vector pointing from a node towards the
-- neighbour that is talking to it: { x = 0, y = 1, z = 0 } is its top face.
local sides = {}

sides.dirs = {
	{ x = 1, y = 0, z = 0 }, { x = -1, y = 0, z = 0 },
	{ x = 0, y = 1, z = 0 }, { x = 0, y = -1, z = 0 },
	{ x = 0, y = 0, z = 1 }, { x = 0, y = 0, z = -1 },
}

function sides.opposite(side)
	-- "0 - v" instead of "-v" avoids a negative zero.
	return { x = 0 - side.x, y = 0 - side.y, z = 0 - side.z }
end

function sides.kind(side)
	if side.y > 0 then return "top" end
	if side.y < 0 then return "bottom" end
	return "side"
end

-- Face of `pos` that touches `neighbour`, or nil if they do not touch.
function sides.between(pos, neighbour)
	local x, y, z = neighbour.x - pos.x, neighbour.y - pos.y, neighbour.z - pos.z
	if math.abs(x) + math.abs(y) + math.abs(z) ~= 1 then return nil end
	return { x = x, y = y, z = z }
end

-- Furnaces follow the hopper: items from the top, fuel from the sides, results
-- out of the bottom.
function sides.furnace_insert_list(side)
	local kind = sides.kind(side)
	if kind == "top" then return "src" end
	if kind == "side" then return "fuel" end
	return nil
end

function sides.furnace_can_extract(side)
	return sides.kind(side) == "bottom"
end

return sides
