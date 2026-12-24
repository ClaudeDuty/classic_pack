-- Moves fluids through Fluid Tubes, and into blocks that touch the source. The
-- tubes belong to Classic Logistics, but whatever pushes a fluid can use them:
-- any node in the group classic_fluid_tube is one.
local fluids, networks, deliver = classic_lib.fluids, classic_lib.networks, classic_lib.deliver

fluids.PER_SECOND = 1000 -- mB that a Fluid Extractor or an open valve moves
local SHARE = 50 -- mB that destinations at the same distance get in turn

local function is_tube(name) return core.get_item_group(name, "classic_fluid_tube") > 0 end

local net = networks.new({
	name = "fluids",
	is_conductor = function(node) return is_tube(node.name) end,
	is_endpoint = function(node) return fluids.container_of(node) ~= nil end,
	connects = classic_lib.colors.joins,
	watches = function(name) return is_tube(name) or fluids.container_of({ name = name }) ~= nil end,
})

local turns = {} -- position hash -> deliveries so far, for destinations that take turns

--[[ Empties a container into the others within reach, for one second.
from    the block that pushes; `dirs` are the faces it may use, all by default
source  the container, which may be the same block, and `side`, the face used
actor   optional; the player whose rights it has
returns how much was moved ]]
function fluids.push(from, dirs, source, side, actor)
	local def = fluids.get_container(source)
	local fluid = def and def.get(source, side)
	if not fluid then return 0 end
	-- A column of tanks is one destination, at its nearest tank.
	local destinations, seen = {}, { [fluids.identity(source)] = true }
	for _, route in ipairs((net:routes(from, dirs))) do
		local id = fluids.identity(route.pos)
		if not seen[id] then
			seen[id] = true
			route = { pos = route.pos, side = route.side, distance = route.distance,
				full = classic_lib.refusals.at(route.pos, route.side) }
			destinations[#destinations + 1] = route
		end
	end
	local key = core.hash_node_position(from)
	local moved = deliver.run(destinations, fluids.PER_SECOND, turns[key] or 0, function(route, most)
		if route.full[fluid] then return 0 end
		local given = fluids.transfer(source, side, route.pos, route.side, most, actor)
		if given == 0 then route.full[fluid] = fluids.room(route.pos, route.side, fluid) == 0 or nil end
		return given
	end, SHARE)
	if moved > 0 then turns[key] = (turns[key] or 0) + 1 end
	return moved
end
