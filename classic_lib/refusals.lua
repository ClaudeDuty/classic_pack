-- Remembers for up to a second what a full container had no room for, so that a
-- hundred extractors do not all ask a hundred full chests about the same item.
local refusals = {}
classic_lib.refusals = refusals

local SECOND = 1
local by_place = {}

-- For the block at `pos` and one of its faces: a table where anyone may set
-- [item or fluid] = true after hearing no.
function refusals.at(pos, side)
	local key = core.hash_node_position(pos)
	local faces = by_place[key]
	if not faces then
		faces = {}
		by_place[key] = faces
	end
	local face = side and side.x + 3 * side.y + 9 * side.z or 0
	faces[face] = faces[face] or {}
	return faces[face]
end

function refusals.clear() by_place = {} end

local since = 0
core.register_globalstep(function(dtime)
	since = since + dtime
	if since < SECOND then return end
	since = 0
	refusals.clear()
end)
