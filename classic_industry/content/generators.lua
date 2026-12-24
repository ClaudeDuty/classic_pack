-- Energy out of lava, water, sun and wind. The Generator has its own file.
local S = core.get_translator("classic_industry")
local renewable = dofile(core.get_modpath("classic_industry") .. "/logic/renewable.lua")
local lib, balance = classic_lib, classic_industry.balance
local compat, machine, energy, fluids = lib.compat, classic_industry.machine, classic_industry.energy, lib.fluids
local names = compat.names
local CI = "classic_industry:"
local TIER = 1

-- What a block with a tank for one fluid adds to a machine.
local function with_tank(name, fluid, values)
	local function room(pos) return values.tank - core.get_meta(pos):get_int("fluid") end
	local container = {
		get = function(pos) return fluid, core.get_meta(pos):get_int("fluid"), values.tank end,
		fill = function(pos, _, poured, amount)
			local accepted = poured == fluid and math.min(amount, room(pos)) or 0
			if accepted > 0 then
				local meta = core.get_meta(pos)
				meta:set_int("fluid", meta:get_int("fluid") + accepted)
				machine.wake(pos)
			end
			return accepted
		end,
		drain = function() return 0 end,
	}
	fluids.register_container(name, container)
	fluids.register_container(name .. "_active", container)

	local full = fluids.registered[fluid].bucket
	return {
		slot = {
			accepts = function(stack) return stack:get_name() == full end, from = "top",
			limit = function() return 1 end,
			done = function(stack) return stack:get_name() == names.bucket_empty end,
		},
		-- Empties the bucket in the slot as soon as all of it fits.
		pour = function(pos, inv)
			if inv:get_stack("bucket", 1):get_name() == full and room(pos) >= fluids.BUCKET then
				container.fill(pos, nil, fluid, fluids.BUCKET)
				inv:set_stack("bucket", 1, names.bucket_empty)
			end
		end,
		use = function(pos, stack, player)
			if fluids.from_bucket(stack:get_name()) ~= fluid then return false end
			return fluids.use_bucket(pos, nil, stack, player)
		end,
		window = function(pos)
			local amount = core.get_meta(pos):get_int("fluid")
			return machine.slot(pos, "bucket", 2.25, 1, fluids.registered[fluid].description)
				.. machine.gauge(3.5, 1, 1, 3, "classic_industry_gui_" .. fluid, amount / values.tank)
				.. ("tooltip[3.5,1;1,3;%s]"):format(core.formspec_escape(S("@1 / @2 mB of @3",
					classic_lib.thousands(amount), classic_lib.thousands(values.tank),
					fluids.registered[fluid].description)))
		end,
	}
end

--[[ def: description, tooltip, longdesc, tiles, active_tiles, active_light
  fluid             optional; what its tank takes
  natural(pos)      optional; what it makes by itself, in hundredths of EU per tick
  fields            optional; more fields for the node ]]
local function register(id, def)
	local name, values = CI .. id, balance[id]
	local tank = def.fluid and with_tank(name, def.fluid, values)

	local function next_fuel(meta)
		return function()
			local left = meta:get_int("fluid") - values.fluid_step
			if left < 0 then return nil end
			meta:set_int("fluid", left)
			return values.step_eu
		end
	end

	machine.register(name, {
		description = def.description,
		tooltip = def.tooltip,
		longdesc = def.longdesc,
		tiles = def.tiles, active_tiles = def.active_tiles, active_light = def.active_light,
		groups = { pickaxey = 1, deco_block = 1, classic_fluid_port = tank and 1 or nil },
		sounds = compat.sounds.metal(),
		hardness = 3.5,
		drop = CI .. "machine_block",
		capacity = values.capacity,
		max_input = 0,
		private = { "fluid", "rest", "rate" },
		use = tank and tank.use,
		fields = def.fields,

		slots = { bucket = tank and tank.slot, charge = machine.charge_slot(TIER) },
		slot_order = tank and { "bucket", "charge" } or { "charge" },
		window = function(pos)
			local meta = core.get_meta(pos)
			return (tank and tank.window(pos) or "")
				.. machine.slot(pos, "charge", tank and 2.25 or 3.5, tank and 3 or 1, S("Battery to charge"))
				.. machine.energy_gauge(5.75, 1, meta:get_int("eu"), values.capacity)
				.. machine.label(7.1, 3.2, S("Makes @1 EU per tick", meta:get_int("rate") / 100))
		end,

		tick = function(pos, node, meta, ticks)
			local rate = def.natural and def.natural(pos) or 0
			local whole, rest = renewable.collect(meta:get_int("rest"), rate, ticks)
			local state = { eu = math.min(values.capacity, meta:get_int("eu") + whole), fuel = meta:get_int("fuel") }
			if tank then
				tank.pour(pos, meta:get_inventory())
				local made = energy.math.burn(state, ticks, values, next_fuel(meta))
				rate = rate + math.floor(made / ticks * 100 + 0.5)
			end
			state.eu = state.eu - machine.charge_item(meta, "charge", state.eu, math.huge, ticks, TIER)
			local packet = tank and values.output or renewable.packet(rate)
			state.eu = state.eu - energy.send(pos, packet, math.min(ticks, math.floor(state.eu / packet)))
			if core.get_node(pos).name ~= node.name then return false end
			meta:set_int("eu", state.eu)
			meta:set_int("fuel", state.fuel)
			meta:set_int("rest", rest)
			meta:set_int("rate", rate)
			if def.active_tiles then machine.set_active(pos, node, rate > 0) end
			-- Sun, wind and water come back by themselves, so these never sleep.
			return def.natural ~= nil or rate > 0 or state.eu >= packet
		end,
	})
end

local TOP, BOTTOM, SIDE = "classic_industry_machine_top.png", "classic_industry_machine_bottom.png",
	"classic_industry_machine_side.png"
-- A front that turns: four pictures, one above the other.
local function turning(picture, seconds)
	return { name = picture, animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = seconds } }
end

register("geothermal_generator", {
	description = S("Geothermal Generator"),
	tooltip = S("Makes @1 EU per tick out of lava", balance.geothermal_generator.output),
	longdesc = S("Every bucket of lava gives 20,000 EU. Click it with a bucket, put one inside, or lead lava to it "
		.. "with Fluid Tubes. It stops while there is nowhere to put the energy."),
	tiles = { TOP, BOTTOM, SIDE, SIDE, SIDE, "classic_industry_geothermal_generator_front.png" },
	active_tiles = { TOP, BOTTOM, SIDE, SIDE, SIDE, "classic_industry_geothermal_generator_front_active.png" },
	active_light = 13,
	fluid = "lava",
})

register("solar_panel", {
	description = S("Solar Panel"),
	tooltip = S("Makes @1 EU per tick in the sun", balance.solar_panel.output),
	longdesc = S("Makes a little energy for free, by day, under an open sky, while it does not rain. "
		.. "Its weak packets travel best through Tin Cable."),
	tiles = { "classic_industry_solar_panel_top.png", BOTTOM, "classic_industry_solar_panel_side.png" },
	natural = function(pos) return compat.sun_shines_on(pos) and balance.solar_panel.output * 100 or 0 end,
})

register("water_mill", {
	description = S("Water Mill"),
	tooltip = S("Makes energy from the water around it"),
	longdesc = S("Every block of water that touches it, corners included, gives 0.01 EU per tick. "
		.. "A bucket of water poured inside gives 500 EU, at 1 EU per tick."),
	tiles = { TOP, BOTTOM, SIDE, SIDE, "classic_industry_water_mill_front.png" },
	active_tiles = { TOP, BOTTOM, SIDE, SIDE, turning("classic_industry_water_mill_front_active.png", 2) },
	fluid = "water",
	natural = function(pos)
		local water = core.find_nodes_in_area(vector.offset(pos, -1, -1, -1), vector.offset(pos, 1, 1, 1),
			compat.groups.water)
		return renewable.water(#water, balance.water_mill)
	end,
})

-- Counting what is in the way takes a while, so it is done now and then.
local COUNT_EVERY = 15 -- seconds
local counted = {} -- position -> { blocked =, due = }

local function blocked_around(pos)
	local key, now = core.hash_node_position(pos), core.get_us_time() / 1e6
	if not counted[key] or now >= counted[key].due then
		local r, h = balance.wind_mill.radius, balance.wind_mill.height
		local air = core.find_nodes_in_area(vector.offset(pos, -r, -h, -r), vector.offset(pos, r, h, r), "air")
		local around = (2 * r + 1) ^ 2 * (2 * h + 1) - 1 -- all but the Wind Mill
		counted[key] = { blocked = around - #air, due = now + COUNT_EVERY }
	end
	return counted[key].blocked
end

register("wind_mill", {
	description = S("Wind Mill"),
	tooltip = S("Makes up to @1 EU per tick, the higher the better", balance.wind_mill.output),
	longdesc = S("The higher it stands, the stronger the wind: nothing at sea level, all of it 100 blocks above. "
		.. "Each block within 4 blocks to the sides and 3 up or down counts as one block less of height."),
	tiles = { TOP, BOTTOM, SIDE, SIDE, "classic_industry_wind_mill_front.png" },
	active_tiles = { TOP, BOTTOM, SIDE, SIDE, turning("classic_industry_wind_mill_front_active.png", 1) },
	natural = function(pos) return renewable.wind(pos.y, blocked_around(pos), balance.wind_mill) end,
	fields = {
		on_destruct = function(pos) counted[core.hash_node_position(pos)] = nil end,
	},
})

local glass, cell, iron = names.glass, CI .. "empty_cell", CI .. "refined_iron_ingot"
local generator, circuit, coal_dust = CI .. "generator", CI .. "electronic_circuit", CI .. "coal_dust"
local stick, planks = names.stick, compat.groups.planks
for id, recipe in pairs({
	geothermal_generator = { { glass, cell, glass }, { glass, cell, glass }, { iron, generator, iron } },
	solar_panel = { { coal_dust, glass, coal_dust }, { glass, coal_dust, glass }, { circuit, generator, circuit } },
	water_mill = { { stick, planks, stick }, { planks, generator, planks }, { stick, planks, stick } },
	wind_mill = { { iron, "", iron }, { "", generator, "" }, { iron, "", iron } },
}) do
	core.register_craft({ output = CI .. id, recipe = recipe })
end
