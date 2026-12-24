-- Breadth-first search over cables and tubes. Pure Lua, no engine.
local graph = {}

local DIRS = {
	{ x = 1, y = 0, z = 0 }, { x = -1, y = 0, z = 0 },
	{ x = 0, y = 1, z = 0 }, { x = 0, y = -1, z = 0 },
	{ x = 0, y = 0, z = 1 }, { x = 0, y = 0, z = -1 },
}
graph.dirs = DIRS

-- Same value as core.hash_node_position.
function graph.hash(pos)
	return (pos.z + 32768) * 4294967296 + (pos.y + 32768) * 65536 + pos.x + 32768
end
local hash = graph.hash

-- Remembers one position per mapblock crossed, as a linked list shared by all
-- routes that go the same way. at: anything with bx, by, bz and pos.
local function track_block(parent, at)
	if parent and parent.bx == at.bx and parent.by == at.by and parent.bz == at.bz then
		return parent
	end
	return { bx = at.bx, by = at.by, bz = at.bz, pos = at.pos, parent = parent }
end

local function place(pos)
	return { pos = pos, bx = math.floor(pos.x / 16), by = math.floor(pos.y / 16), bz = math.floor(pos.z / 16) }
end

-- One position inside every mapblock a route goes through, destination included.
function graph.blocks(route)
	local list = {}
	local block = route.block
	while block do
		list[#list + 1] = block.pos
		block = block.parent
	end
	return list
end

-- What `node` at `pos` touches: conductors, and destinations with the face reached.
-- The second value says whether everything around is loaded. node is nil for the
-- source of a search.
local function look_around(pos, node, dirs, opts)
	local list, complete = {}, true
	for _, dir in ipairs(dirs) do
		local next_pos = { x = pos.x + dir.x, y = pos.y + dir.y, z = pos.z + dir.z }
		local next_node = opts.get_node(next_pos)
		if not next_node then
			complete = false
		else
			local side
			local conductor = opts.is_conductor(next_node, next_pos)
			if not conductor then side = { x = 0 - dir.x, y = 0 - dir.y, z = 0 - dir.z } end
			if (conductor or opts.is_endpoint(next_node, next_pos, side))
					and (not opts.connects or opts.connects(pos, node, dir, next_pos, next_node)) then
				local link = place(next_pos)
				link.key, link.node, link.dir, link.side = hash(next_pos), next_node, dir, side
				list[#list + 1] = link
			end
		end
	end
	return list, complete
end

--[[ Finds every destination reachable from `source`.

opts:
  get_node(pos)                   node table, or nil when it is not loaded
  is_conductor(node, pos)         is this a cable/tube of the network?
  is_endpoint(node, pos, side)    does it accept a connection on this face?
  connects(pos_a, node_a, dir, pos_b, node_b)   optional; may a and b touch?
                                  node_a is nil when a is the source
  initial, step(acc, node, pos)   optional; value accumulated over conductors
  dirs                            optional; faces of the source to leave from
  max_conductors                  optional; size limit
  every_side                      optional; list a destination once for each face
                                  reached, not only for the nearest
  links                           optional; a table shared by searches with the same
                                  rules, which keeps what they read. Call
                                  graph.forget(links, pos) when a node changes.

Destinations never pass anything on, so they separate networks.

returns:
  routes      nearest first: { pos, side, distance, acc, block }
  visited     hash -> true for the source, conductors and destinations
  conductors  how many were visited
  truncated   the size limit was hit
  incomplete  part of the network is not loaded
]]
function graph.search(source, opts)
	local step, limit, links = opts.step, opts.max_conductors or math.huge, opts.links or {}

	local result = { routes = {}, visited = {}, conductors = 0, truncated = false, incomplete = false }
	local visited, reached = result.visited, {}
	visited[hash(source)] = true

	local queue = { { distance = 0, acc = opts.initial, block = track_block(nil, place(source)) } }
	local head, tail = 1, 1

	while queue[head] do
		local from = queue[head]
		queue[head] = false
		head = head + 1

		local at = from.at -- nil for the source
		local around, complete = at and links[at.key], true
		if not around then
			around, complete = look_around(at and at.pos or source, at and at.node, at and DIRS or opts.dirs or DIRS, opts)
			if at and complete then links[at.key] = around end
		end
		if not complete then result.incomplete = true end

		for _, link in ipairs(around) do
			local key = link.key
			if not link.side then
				if not visited[key] and result.conductors >= limit then
					result.truncated = true
				elseif not visited[key] then
					visited[key] = true
					result.conductors = result.conductors + 1
					tail = tail + 1
					queue[tail] = {
						at = link,
						distance = from.distance + 1,
						acc = step and step(from.acc, link.node, link.pos) or from.acc,
						block = track_block(from.block, link),
					}
				end
			elseif not visited[key] and (not reached[key] or opts.every_side and not reached[key][link.dir]) then
				reached[key] = reached[key] or {}
				reached[key][link.dir] = true
				result.routes[#result.routes + 1] = {
					pos = link.pos, side = link.side,
					distance = from.distance,
					acc = from.acc,
					block = track_block(from.block, link),
				}
			end
		end
	end

	for key in pairs(reached) do visited[key] = true end
	return result
end

-- The node at `pos` changed, and with it what its neighbours touch.
function graph.forget(links, pos)
	links[hash(pos)] = nil
	for _, dir in ipairs(DIRS) do links[hash({ x = pos.x + dir.x, y = pos.y + dir.y, z = pos.z + dir.z })] = nil end
end

return graph
