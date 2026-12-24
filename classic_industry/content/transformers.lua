-- Turn one strong packet into four weak ones, or back with a redstone signal.
-- The strong side is the front; the other five faces are the weak side.
local S = core.get_translator("classic_industry")
local lib = classic_lib
local compat, machine, energy = lib.compat, classic_industry.machine, classic_industry.energy
local CI = "classic_industry:"
local SECONDS = 2 -- what fits inside, in seconds of full use

local function steps_up(node) return node.name:sub(-7) == "_active" end

local function weak_faces(front)
	local list = {}
	for _, dir in ipairs(lib.sides.dirs) do
		if not vector.equals(dir, front) then list[#list + 1] = dir end
	end
	return list
end

-- Follows the redstone signal. The block that steps up is another node, because
-- energy then enters through other faces.
local function follow_redstone(pos)
	local node, up = core.get_node(pos), compat.is_powered(pos)
	if steps_up(node) ~= up then
		machine.set_active(pos, node, up)
		lib.networks.notify(pos)
	end
	return core.get_node(pos), up
end

-- def: description, groups, sounds, hardness, drop
local function register(id, def)
	local values = classic_industry.balance.transformers[id]
	local high, low = values.high, values.low
	local capacity = high * energy.math.ticks(SECONDS)
	local picture = "classic_industry_" .. id
	local function tiles(suffix)
		local side = picture .. "_side" .. suffix .. ".png"
		return { side, side, side, side, side, picture .. "_front" .. suffix .. ".png" }
	end

	machine.register(CI .. id, {
		description = def.description,
		tooltip = S("Turns @1 EU into 4 x @2 EU", high, low) .. "\n" .. S("With a redstone signal: the other way round"),
		longdesc = S("Changes the voltage. Packets of @1 EU go in through the front, the face with the big ring, and "
			.. "come out of the other five as packets of @2 EU. A redstone signal turns it around: weak packets go in "
			.. "through the five faces and leave through the front as strong ones.", high, low),
		tiles = tiles(""),
		active_tiles = tiles("_up"),
		groups = def.groups,
		sounds = def.sounds,
		hardness = def.hardness,
		drop = def.drop,
		capacity = capacity,
		max_input = high,
		max_input_at = function(pos) return steps_up(core.get_node(pos)) and low or high end,
		accepts = function(node, face)
			return vector.equals(machine.front(node), face) ~= steps_up(node)
		end,
		fields = {
			_mcl_redstone = compat.redstone_input(function(pos) follow_redstone(pos) end),
		},

		slots = {}, slot_order = {},
		window = function(pos)
			local up = steps_up(core.get_node(pos))
			return machine.energy_gauge(3.5, 1, energy.get(pos), capacity)
				.. machine.label(4.85, 3.2, up and S("Steps up: @1 to @2 EU", low, high)
					or S("Steps down: @1 to @2 EU", high, low))
				.. machine.label(4.85, 3.7, up and S("Without redstone it steps down.")
					or S("With redstone it steps up."))
		end,

		tick = function(pos, _, meta, ticks)
			local node, up = follow_redstone(pos)
			local front, eu = machine.front(node), meta:get_int("eu")
			local packet = up and high or low
			local count = math.min(ticks * (up and 1 or high / low), math.floor(eu / packet))
			eu = eu - energy.send(pos, packet, count, up and { front } or weak_faces(front))
			if core.get_node(pos).name ~= node.name then return false end
			meta:set_int("eu", eu)
			return eu >= packet
		end,
	})
end

register("lv_transformer", {
	description = S("LV Transformer"),
	groups = { handy = 1, axey = 1, deco_block = 1 }, sounds = compat.sounds.wood(), hardness = 2,
})
local metal = { pickaxey = 1, deco_block = 1 }
register("mv_transformer", {
	description = S("MV Transformer"),
	groups = metal, sounds = compat.sounds.metal(), hardness = 3.5, drop = CI .. "machine_block",
})
register("hv_transformer", {
	description = S("HV Transformer"),
	groups = metal, sounds = compat.sounds.metal(), hardness = 3.5, drop = CI .. "machine_block",
})

local planks, copper, coil = compat.groups.planks, compat.names.copper_ingot, CI .. "insulated_copper_cable"
local gold, hv = CI .. "insulated_gold_cable", CI .. "insulated_hv_cable"
for id, recipe in pairs({
	lv_transformer = { { planks, coil, planks }, { copper, copper, copper }, { planks, coil, planks } },
	mv_transformer = { { gold }, { CI .. "machine_block" }, { gold } },
	hv_transformer = { { "", hv, "" }, { CI .. "electronic_circuit", CI .. "mv_transformer", CI .. "energy_crystal" },
		{ "", hv, "" } },
}) do
	core.register_craft({ output = CI .. id, recipe = recipe })
end
