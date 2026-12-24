-- Networks of cables and tubes: finds routes and remembers them.
local MP = core.get_modpath("classic_lib")
local graph = dofile(MP .. "/logic/graph.lua")
local route_cache = dofile(MP .. "/logic/route_cache.lua")

local networks = { MAX_CONDUCTORS = 4096 }
classic_lib.networks = networks

local SHARED_FOR = 2e6 -- microseconds
local all = {}
local network_class = {}
network_class.__index = network_class

--[[ def: name, plus is_conductor, is_endpoint, connects, initial, step,
max_conductors and every_side as described in logic/graph.lua, and
  watches(node_name, node_def)   which nodes change the network when they are
                                 placed, removed or turned ]]
function networks.new(def)
	local net = setmetatable({ name = def.name, watches = def.watches, links = {}, links_since = 0 }, network_class)
	net.cache = route_cache.new({
		hash = graph.hash,
		search = function(source, dirs)
			-- One change makes every device of a network search anew. They share what
			-- they read of the map, but not for long: some changes come without a word.
			local now = core.get_us_time()
			if now - net.links_since > SHARED_FOR then net.links, net.links_since = {}, now end
			local found = graph.search(source, {
				get_node = core.get_node_or_nil,
				is_conductor = def.is_conductor,
				is_endpoint = def.is_endpoint,
				connects = def.connects,
				initial = def.initial,
				step = def.step,
				dirs = dirs,
				max_conductors = def.max_conductors or networks.MAX_CONDUCTORS,
				every_side = def.every_side,
				links = net.links,
			})
			-- The game expects real vectors.
			for _, route in ipairs(found.routes) do
				route.pos, route.side = vector.copy(route.pos), vector.copy(route.side)
			end
			return found
		end,
	})
	all[#all + 1] = net
	return net
end

local function variant(dirs)
	if not dirs then return "all" end
	local parts = {}
	for i, dir in ipairs(dirs) do parts[i] = dir.x .. "," .. dir.y .. "," .. dir.z end
	return table.concat(parts, ";")
end

-- Routes from `pos`, nearest first, leaving out those that cross a part of the
-- map that is not loaded right now. `dirs` limits the faces of the source.
-- The second value has the flags `truncated` and `incomplete`.
function network_class:routes(pos, dirs)
	local found = self.cache:get(pos, variant(dirs), core.get_us_time() / 1e6, dirs)
	local loaded, usable = {}, {}
	for _, route in ipairs(found.routes) do
		local block, ok = route.block, true
		while block do
			-- Routes share these records, so each mapblock is checked once.
			if loaded[block] == nil then
				-- Not compare_block_status: Luanti 5.18 calls a block active before it is in memory.
				loaded[block] = core.get_node_or_nil(block.pos) ~= nil
			end
			if not loaded[block] then
				ok = false
				break
			end
			block = block.parent
		end
		if ok then usable[#usable + 1] = route end
	end
	return usable, found
end

-- Search results that crossed `pos`; the second values routes() gave out.
function network_class:searches_through(pos)
	return self.cache:through(pos)
end

function network_class:invalidate(pos)
	graph.forget(self.links, pos)
	self.cache:invalidate(pos)
end

-- Something at `pos` changed without a callback, for example by swap_node.
function networks.notify(pos)
	for _, net in ipairs(all) do net:invalidate(pos) end
end

-- Digging, set_node and Mineclonia's explosions all end in these callbacks.
core.register_on_mods_loaded(function()
	for name, node_def in pairs(core.registered_nodes) do
		local watching = {}
		for _, net in ipairs(all) do
			if net.watches and net.watches(name, node_def) then watching[#watching + 1] = net end
		end
		if #watching > 0 then
			local changes = {}
			for _, callback in ipairs({ "on_construct", "after_destruct", "after_rotate" }) do
				local original = node_def[callback]
				changes[callback] = function(pos, ...)
					for _, net in ipairs(watching) do net:invalidate(pos) end
					if original then return original(pos, ...) end
				end
			end
			core.override_item(name, changes)
		end
	end
end)
