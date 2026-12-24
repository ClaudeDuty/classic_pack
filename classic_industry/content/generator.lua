-- Burns furnace fuel into 10 EU/t.
local S = core.get_translator("classic_industry")
local compat, machine, energy = classic_lib.compat, classic_industry.machine, classic_industry.energy
local values = classic_industry.balance.generator
local TIER = 1
local NAME = "classic_industry:generator"
local TOP, BOTTOM, SIDE = "classic_industry_machine_top.png", "classic_industry_machine_bottom.png",
	"classic_industry_machine_side.png"

local function next_fuel(meta)
	return function()
		local inv = meta:get_inventory()
		local stack = inv:get_stack("fuel", 1)
		local eu = energy.math.fuel_value(compat.fuel_time(stack), values)
		if eu <= 0 then return nil end
		stack:take_item()
		inv:set_stack("fuel", 1, stack)
		meta:set_int("fuel_total", eu)
		return eu
	end
end

machine.register(NAME, {
	description = S("Generator"),
	tooltip = S("Makes @1 EU per tick out of furnace fuel", values.output),
	longdesc = S("Burns coal, wood and any other furnace fuel except lava, and sends the energy to the cables and "
		.. "machines around it. It stops burning while there is nowhere to put the energy."),
	tiles = { TOP, BOTTOM, SIDE, SIDE, SIDE, "classic_industry_generator_front.png" },
	active_tiles = { TOP, BOTTOM, SIDE, SIDE, SIDE, "classic_industry_generator_front_active.png" },
	active_light = 13,
	groups = { pickaxey = 1, deco_block = 1 },
	sounds = compat.sounds.metal(),
	hardness = 3.5,
	drop = "classic_industry:machine_block",
	capacity = values.capacity,
	max_input = 0,

	slots = {
		fuel = { accepts = function(stack) return compat.fuel_time(stack) > 0 end, from = "top" },
		charge = machine.charge_slot(TIER),
	},
	slot_order = { "fuel", "charge" },
	window = function(pos)
		local meta = core.get_meta(pos)
		return machine.slot(pos, "charge", 3.5, 0.75, S("Battery to charge"))
			.. machine.gauge(3.5, 2, 1, 1, compat.textures.fire,
				meta:get_int("fuel") / math.max(1, meta:get_int("fuel_total")))
			.. machine.slot(pos, "fuel", 3.5, 3.25, S("Fuel"))
			.. machine.energy_gauge(5.75, 1, meta:get_int("eu"), values.capacity)
	end,

	tick = function(pos, node, meta, ticks)
		local state = { eu = meta:get_int("eu"), fuel = meta:get_int("fuel") }
		local made = energy.math.burn(state, ticks, values, next_fuel(meta))
		state.eu = state.eu - machine.charge_item(meta, "charge", state.eu, math.huge, ticks, TIER)
		state.eu = state.eu - energy.send(pos, values.output, math.min(ticks, math.floor(state.eu / values.output)))
		-- The block may be gone: its own explosion can reach it.
		if core.get_node(pos).name ~= node.name then return false end
		meta:set_int("eu", state.eu)
		meta:set_int("fuel", state.fuel)
		machine.set_active(pos, node, made > 0)
		return made > 0 or state.eu > 0
	end,
})

core.register_craft({
	output = NAME,
	recipe = {
		{ "classic_industry:re_battery" },
		{ "classic_industry:machine_block" },
		{ compat.names.furnace },
	},
})
