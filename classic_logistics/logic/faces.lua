-- Faces of a block that can point its mouth in six directions. Pure Lua.
--
-- Our blocks use only these six of the engine's 24 facedir values. Names are
-- those of the tiles: "back" is the mouth, where facedir_to_dir points.
local faces = {}

-- facedir -> where the block's own x, y and z axes point
local AXES = {
	[0] = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } },
	[1] = { { 0, 0, -1 }, { 0, 1, 0 }, { 1, 0, 0 } },
	[2] = { { -1, 0, 0 }, { 0, 1, 0 }, { 0, 0, -1 } },
	[3] = { { 0, 0, 1 }, { 0, 1, 0 }, { -1, 0, 0 } },
	[4] = { { 1, 0, 0 }, { 0, 0, 1 }, { 0, -1, 0 } },
	[8] = { { 1, 0, 0 }, { 0, 0, -1 }, { 0, 1, 0 } },
}
local LOCAL = {
	top = { 2, 1 }, bottom = { 2, -1 }, right = { 1, 1 }, left = { 1, -1 }, back = { 3, 1 }, front = { 3, -1 },
}
-- The order of the engine's tiles.
faces.names = { "top", "bottom", "right", "left", "back", "front" }

function faces.dir(facedir, face)
	local axis, sign = (AXES[facedir] or AXES[0])[LOCAL[face][1]], LOCAL[face][2]
	return { x = axis[1] * sign + 0, y = axis[2] * sign + 0, z = axis[3] * sign + 0 }
end

-- The facedir that points the mouth in this direction.
function faces.facing(dir)
	for facedir in pairs(AXES) do
		local mouth = faces.dir(facedir, "back")
		if mouth.x == dir.x and mouth.y == dir.y and mouth.z == dir.z then return facedir end
	end
end

return faces
