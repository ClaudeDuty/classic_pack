-- Pump: takes water and lava out of the world and hands it on.
local S = core.get_translator("classic_industry")
local MP = core.get_modpath("classic_industry")
local sources, work = dofile(MP .. "/logic/pump.lua"), dofile(MP .. "/logic/work.lua")
local lib, machine, values = classic_lib, classic_industry.machine, classic_industry.balance.pump
local compat, fluids = lib.compat, lib.fluids
local names, BUCKET = compat.names, fluids.BUCKET
local CI = "classic_industry:"
local NAME = CI .. "pump"
local STATS = { ticks = values.operation / values.power, operation = values.operation }

local function held(meta)
	local amount = meta:get_int("fluid")
	return amount > 0 and meta:get_string("fluid_name") or nil, amount
end

local function set_held(meta, fluid, amount)
	meta:set_int("fluid", amount)
	meta:set_string("fluid_name", amount > 0 and fluid or "")
end

----------------------------------------------------------- finding a source

-- Position of a Pump -> the sources it goes through, the last one first. Kept, so that
-- a lake is searched once and not for every bucket.
local found = {}

-- A function that says whether a position holds a source of `fluid` its owner may take.
local function sources_of(fluid, owner)
	return function(p)
		return fluids.from_source(core.get_node(p).name) == fluid and not core.is_protected(p, owner)
	end
end

-- The source to take next, and its fluid: `fluid`, or any if that is nil.
local function next_source(pos, fluid, owner)
	for _, dir in ipairs(sources.dirs) do
		local start = vector.add(pos, dir)
		local node = core.get_node(start).name
		local here = fluids.from_source(node)
		if here and (not fluid or fluid == here) then
			local is_source = sources_of(here, owner)
			if is_source(start) then
				if core.registered_nodes[node].liquid_renewable ~= false and sources.comes_back(start, is_source) then
					return start, here
				end
				local key = core.hash_node_position(pos)
				local list = found[key]
				if not list or list.fluid ~= here or #list == 0 or not is_source(list[#list]) then
					list = sources.search(start, is_source, values.reach, values.most)
					list.fluid = here
					found[key] = list
				end
				return list[#list], here
			end
		end
	end
end

---------------------------------------------------------------- the block

local container = {
	-- No room for others: only the Pump itself puts something in.
	get = function(pos)
		local fluid, amount = held(core.get_meta(pos))
		return fluid, amount, amount
	end,
	fill = function() return 0 end,
	drain = function(pos, _, fluid, amount)
		local meta = core.get_meta(pos)
		local inside, there = held(meta)
		if inside ~= fluid then return 0 end
		local drained = math.min(amount, there)
		set_held(meta, fluid, there - drained)
		machine.wake(pos)
		return drained
	end,
}
fluids.register_container(NAME, container)
fluids.register_container(NAME .. "_active", container)

local function fill_bucket(meta)
	local fluid, amount = held(meta)
	local full = fluid and fluids.registered[fluid].bucket
	local inv = meta:get_inventory()
	if full and amount >= BUCKET and inv:get_stack("bucket", 1):get_name() == names.bucket_empty then
		inv:set_stack("bucket", 1, full)
		set_held(meta, fluid, amount - BUCKET)
		return true
	end
end

local STATUS = {
	works = S("Pumping"),
	full = S("Full"),
	power = S("Needs energy"),
	dry = S("Nothing to pump"),
}

local function tiles(front)
	local side = "classic_industry_machine_side.png"
	return { "classic_industry_machine_top.png", "classic_industry_machine_bottom.png", side, side, side, front }
end

machine.register(NAME, {
	description = S("Pump"),
	tooltip = S("Pumps water and lava") .. "\n" .. S("Uses @1 EU for each bucket", values.operation),
	longdesc = S("Put it where any of its faces touches water or lava. It empties the whole lake, up to @1 blocks away, "
		.. "beginning at the far end; water that comes back by itself never runs out. It hands everything on to the "
		.. "machines, tanks and Fluid Tubes that touch it, and fills buckets.", values.reach),
	tiles = tiles("classic_industry_pump_front.png"),
	active_tiles = tiles({ name = "classic_industry_pump_front_active.png",
		animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 1 } }),
	groups = { pickaxey = 1, deco_block = 1, classic_fluid_port = 1 },
	sounds = compat.sounds.metal(),
	hardness = 3.5,
	drop = CI .. "machine_block",
	capacity = values.capacity,
	max_input = values.max_input,
	private = { "owner", "done", "fluid", "fluid_name", "status" },
	placed = function(pos, player)
		core.get_meta(pos):set_string("owner", player and player:get_player_name() or "")
	end,
	use = function(pos, stack, player) return fluids.use_bucket(pos, nil, stack, player) end,
	fields = {
		on_destruct = function(pos) found[core.hash_node_position(pos)] = nil end,
	},

	slots = {
		bucket = {
			accepts = function(stack) return stack:get_name() == names.bucket_empty end, from = "top",
			limit = function() return 1 end,
			done = function(stack) return stack:get_name() ~= names.bucket_empty end,
		},
		battery = machine.discharge_slot(values.tier),
	},
	slot_order = { "bucket", "battery" },

	window = function(pos)
		local meta = core.get_meta(pos)
		local fluid, amount = held(meta)
		local tip = fluid and S("@1 / @2 mB of @3", lib.thousands(amount), lib.thousands(values.tank),
			fluids.registered[fluid].description) or S("Empty")
		return machine.small_energy_gauge(0.375, 0.75, meta:get_int("eu"), values.capacity)
			.. machine.slot(pos, "battery", 2.875, 3.25, S("Battery to empty"), "energy")
			.. machine.label(2.875, 1.1, STATUS[meta:get_string("status")] or STATUS.dry)
			.. machine.arrow(4.3, 2, meta:get_int("done") / STATS.ticks)
			.. machine.gauge(6.5, 0.75, 1, 3.5, "classic_industry_gui_" .. (fluid or "water"), amount / values.tank)
			.. ("tooltip[6.5,0.75;1,3.5;%s]"):format(core.formspec_escape(tip))
			.. machine.slot(pos, "bucket", 8, 2, S("Bucket to fill"))
	end,

	tick = function(pos, node, meta, ticks)
		local owner = meta:get_string("owner")
		local state = { eu = meta:get_int("eu"), done = meta:get_int("done") }
		state.eu = state.eu + machine.discharge_item(meta, "battery", math.max(0, values.capacity - state.eu),
			math.huge, ticks, values.tier)

		local source, fluid, answer
		local worked = work.run(state, ticks, STATS, function()
			local inside, amount = held(meta)
			source, fluid = next_source(pos, inside, owner)
			answer = not source and "dry" or amount + BUCKET > values.tank and "full" or "works"
			return answer == "works" and "ready" or answer == "full" and "blocked" or nil
		end, function()
			core.remove_node(source)
			set_held(meta, fluid, select(2, held(meta)) + BUCKET)
		end)
		if worked == 0 and answer == "works" then answer = "power" end

		if fill_bucket(meta) then compat.container_changed(pos) end
		fluids.push(pos, nil, pos, nil, owner ~= "" and owner or nil)
		meta:set_int("eu", state.eu)
		meta:set_int("done", state.done)
		meta:set_string("status", answer or "")
		machine.set_active(pos, node, worked > 0)
		-- Nobody tells it when a lake or room for the fluid turns up.
		return state.eu > 0 or meta:get_int("fluid") > 0
	end,
})

local cell = CI .. "empty_cell"
core.register_craft({ output = NAME, recipe = {
	{ cell, CI .. "electronic_circuit", cell },
	{ cell, CI .. "machine_block", cell },
	{ "", CI .. "treetap", "" },
} })
