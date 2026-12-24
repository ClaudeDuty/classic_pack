-- The network of tubes and the way items take through it.
local S = core.get_translator("classic_logistics")
local lib = classic_lib
local items = lib.items
local deliver = classic_logistics.deliver

local tubes = {}
classic_logistics.tubes = tubes

local net = lib.networks.new({
	name = "items",
	is_conductor = function(node) return core.get_item_group(node.name, "classic_tube") > 0 end,
	is_endpoint = function(node, _, side)
		local def = items.container_of(node)
		return def ~= nil and (not def.accepts_side or def.accepts_side(node, side))
	end,
	connects = lib.colors.joins,
	-- A furnace takes fuel and ore from different faces, so all of them count.
	every_side = true,
	watches = function(name)
		return core.get_item_group(name, "classic_tube") > 0 or items.container_of({ name = name }) ~= nil
	end,
})

-- What can be reached through these faces of the block at `pos`, nearest first:
-- { distance =, id =, routes = one for each face it can be reached at }
function tubes.destinations(pos, dirs)
	local list, by_id = {}, {}
	for _, route in ipairs((net:routes(pos, dirs))) do
		local id = items.identity(route.pos)
		if not by_id[id] then
			by_id[id] = { id = id, distance = route.distance, routes = {} }
			list[#list + 1] = by_id[id]
		end
		table.insert(by_id[id].routes, route)
	end
	return list
end

local function takes_any(kinds, full)
	for _, kind in ipairs(kinds) do
		if not full[kind] then return true end
	end
	return false
end

--[[ Takes up to `budget` items out of the container at src_pos and hands them out
to what can be reached through the faces `dirs` of the block at `from`.
opts: filter(stack), actor, turn. Returns how many were moved. ]]
function tubes.pull(src_pos, src_side, from, dirs, budget, opts)
	local kinds = items.kinds(src_pos, src_side, opts.filter, opts.actor)
	if #kinds == 0 then return 0 end
	local source, others = items.identity(src_pos), {}
	for _, destination in ipairs(tubes.destinations(from, dirs)) do
		if destination.id ~= source then others[#others + 1] = destination end
	end
	return deliver.run(others, budget, opts.turn, function(destination, most)
		local moved = 0
		for _, route in ipairs(destination.routes) do
			local full = lib.refusals.at(route.pos, route.side)
			local def = takes_any(kinds, full) and items.get_container(route.pos)
			if def and def.fickle then full = {} end
			while def and moved < most and takes_any(kinds, full) do
				-- One kind of item at a time.
				local count = items.transfer(src_pos, src_side, route.pos, route.side,
					{ filter = opts.filter, max = most - moved, actor = opts.actor, full = full })
				if count == 0 then break end
				moved = moved + count
			end
		end
		return moved
	end)
end

-- Hands out a stack and returns what is left of it.
function tubes.push(stack, destinations, opts)
	stack = ItemStack(stack)
	deliver.run(destinations, stack:get_count(), opts.turn, function(destination, most)
		local moved = 0
		for _, route in ipairs(destination.routes) do
			if moved == most then break end
			local part = ItemStack(stack)
			part:set_count(most - moved)
			local count = most - moved - items.insert(route.pos, route.side, part, opts.actor):get_count()
			stack:take_item(count)
			moved = moved + count
		end
		return moved
	end)
	return stack
end

-- How much of a stack fits into at least one of the destinations.
function tubes.room(stack, destinations, opts)
	local most = 0
	for _, destination in ipairs(destinations) do
		for _, route in ipairs(destination.routes) do
			most = math.max(most, items.room(route.pos, route.side, stack, opts.actor))
			if most >= stack:get_count() then return stack:get_count() end
		end
	end
	return most
end

------------------------------------------------------------------- the block

local HALF = 3 / 16

-- color: one of lib.colors.list, or nil for a tube without colour
local function register(name, def, color)
	local own, tile, item = name, def.picture .. ".png", def.picture .. "_item.png"
	local connects_to = { "group:" .. def.group }
	if color then
		own = name .. "_" .. color.id
		tile = ("%s^(classic_logistics_tube_paint.png^[multiply:%s)"):format(tile, color.hex)
		item = ("%s^(classic_logistics_tube_item_paint.png^[multiply:%s)"):format(item, color.hex)
		connects_to = { name, own }
	end
	table.insert_all(connects_to, def.connects_to)

	core.register_node(own, {
		description = color and S("@1 (@2)", def.description, color.name) or def.description,
		_tt_help = def.tooltip .. "\n" .. S("Tubes of different colors do not connect"),
		_doc_items_longdesc = def.longdesc,
		_doc_items_usagehelp = def.usagehelp .. " " .. S("Use a dye on a tube to paint its rings, or craft eight tubes "
			.. "around one dye. Tubes of different colors do not connect, so lines can run side by side. A tube without "
			.. "color connects to all of them. Alone in the crafting grid, a painted tube loses its color."),
		_doc_items_create_entry = not color,
		drawtype = "nodebox",
		node_box = {
			type = "connected",
			fixed = { -HALF, -HALF, -HALF, HALF, HALF, HALF },
			connect_top = { -HALF, HALF, -HALF, HALF, 0.5, HALF },
			connect_bottom = { -HALF, -0.5, -HALF, HALF, -HALF, HALF },
			connect_front = { -HALF, -HALF, -0.5, HALF, HALF, -HALF },
			connect_back = { -HALF, -HALF, HALF, HALF, HALF, 0.5 },
			connect_left = { -0.5, -HALF, -HALF, -HALF, HALF, HALF },
			connect_right = { HALF, -HALF, -HALF, 0.5, HALF, HALF },
		},
		connects_to = connects_to,
		tiles = { tile },
		use_texture_alpha = "clip",
		inventory_image = item,
		wield_image = item,
		paramtype = "light",
		sunlight_propagates = true,
		is_ground_content = false,
		groups = { handy = 1, pickaxey = 1, deco_block = 1, [def.group] = 1 },
		sounds = lib.compat.sounds.glass(),
		_mcl_hardness = 0.3,
		_mcl_blast_resistance = 0.5,
		_classic_color = color and color.id,
		_classic_on_dye = function(pos, node, color_id)
			local painted = name .. "_" .. color_id
			if node.name == painted then return false end
			core.swap_node(pos, { name = painted, param1 = node.param1, param2 = node.param2 })
			lib.networks.notify(pos)
			return true
		end,
	})
	if color then
		local any = "group:" .. def.group
		core.register_craft({
			output = own .. " 8",
			recipe = { { any, any, any }, { any, color.dye, any }, { any, any, any } },
		})
		core.register_craft({ type = "shapeless", output = name, recipe = { own } })
	end
end

-- The tube and its sixteen colours, named <name>_<color id>. def: description, tooltip,
-- longdesc, usagehelp, picture, group, connects_to (what is not a tube)
function tubes.register(name, def)
	register(name, def)
	for _, color in ipairs(lib.colors.list) do register(name, def, color) end
end

tubes.register("classic_logistics:item_tube", {
	description = S("Item Tube"),
	tooltip = S("Connects extractors and sorters to containers"),
	longdesc = S("Leads items from an Item Extractor or a Sorter to chests, machines and other containers. "
		.. "Items never stay inside, so breaking a tube loses nothing."),
	usagehelp = S("Lead a line of tubes from an extractor to the containers. The nearest one is filled first."),
	picture = "classic_logistics_item_tube",
	group = "classic_tube",
	connects_to = { "group:classic_item_port", "group:container" },
})

local glass, copper = lib.compat.names.glass, lib.compat.names.copper_ingot
core.register_craft({
	output = "classic_logistics:item_tube 8",
	recipe = { { glass, glass, glass }, { copper, "", copper }, { glass, glass, glass } },
})
