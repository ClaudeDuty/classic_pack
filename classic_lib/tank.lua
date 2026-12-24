-- Tanks: full blocks with windows, through which the fluid can be seen.
--
-- One tank is several nodes: <name> is empty, and the item; <name>_water_1 to
-- <name>_water_16 hold a fluid that high. Their models come from tools/models.py,
-- and param2 says where the front is.
local fluids, compat = classic_lib.fluids, classic_lib.compat

local tank = {}
classic_lib.tank = tank

local LEVELS = 16
local parts = {} -- node name -> { name =, fluid =, level = }

--[[ def: description, tooltip, longdesc, usagehelp
  texture         32x32 pixels: a side with its window, the top to its right, the front below
  groups, fields  optional; more groups, and more fields for all of its nodes
  container       see fluids.lua ]]
function tank.register(name, def)
	local function register(node_name, fluid, level)
		parts[node_name] = { name = name, fluid = fluid, level = level }
		local groups = {
			pickaxey = 1, deco_block = 1, classic_fluid_port = 1, unmovable_by_piston = 1,
			not_in_creative_inventory = fluid and 1 or nil,
		}
		for group, value in pairs(def.groups or {}) do groups[group] = value end
		local source = fluid and core.registered_nodes[fluids.registered[fluid].source]

		-- For a click with a bucket. Other items are placed against the tank.
		local function use_bucket(stack, player, pointed)
			return (select(2, fluids.use_bucket(pointed.under, nil, stack, player)))
		end
		local node = {
			description = def.description,
			_tt_help = def.tooltip,
			_doc_items_longdesc = def.longdesc,
			_doc_items_usagehelp = def.usagehelp,
			_doc_items_create_entry = not fluid,
			drawtype = "mesh",
			mesh = ("classic_lib_tank_%d.obj"):format(level),
			tiles = { def.texture, source and source.tiles[1] },
			use_texture_alpha = "clip",
			paramtype = "light",
			paramtype2 = "facedir",
			light_source = source and source.light_source or 0,
			sunlight_propagates = true,
			is_ground_content = false,
			groups = groups,
			sounds = compat.sounds.glass(),
			drop = name,
			on_rotate = false,
			_mcl_hardness = 2,
			_mcl_blast_resistance = 3,
			_on_bucket_place = use_bucket,
			_on_bucket_place_empty = use_bucket,
		}
		for field, value in pairs(def.fields or {}) do node[field] = value end
		core.register_node(node_name, node)
		fluids.register_container(node_name, def.container)
	end

	register(name, nil, 0)
	for fluid in pairs(fluids.registered) do
		for level = 1, LEVELS do register(("%s_%s_%d"):format(name, fluid, level), fluid, level) end
	end
end

-- The tank that this node is part of, the fluid it shows, and how high, up to 16.
function tank.of(node)
	local part = parts[node.name]
	if part then return part.name, part.fluid, part.level end
end

-- Draws the contents. Does nothing if they look the same as before.
function tank.show(pos, fluid, amount, capacity)
	local node = core.get_node(pos)
	local name = tank.of(node)
	if not name then return end
	local wanted = name
	if fluid and amount > 0 then
		wanted = ("%s_%s_%d"):format(name, fluid, math.ceil(LEVELS * amount / capacity))
	end
	if node.name ~= wanted then
		core.swap_node(pos, { name = wanted, param1 = node.param1, param2 = node.param2 })
	end
end
