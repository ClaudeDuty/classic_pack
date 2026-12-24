-- Blocks that store energy and send it out of their front, the face with the dot.
local S = core.get_translator("classic_industry")
local compat, machine, energy = classic_lib.compat, classic_industry.machine, classic_industry.energy
local sounds, thousands = compat.sounds, classic_lib.thousands
local CI = "classic_industry:"

-- def: description, longdesc, sounds, groups, hardness, drop (optional)
local function register(id, def)
	local values = classic_industry.balance.storage[id]
	local picture = "classic_industry_" .. id
	local side = picture .. "_side.png"
	machine.register(CI .. id, {
		description = def.description,
		tooltip = S("Stores @1 EU", thousands(values.capacity)) .. "\n" .. S("Sends packets of @1 EU", values.packet),
		longdesc = def.longdesc .. " " .. S("It takes energy through five faces and sends it out of the one with the "
			.. "dot. It can also charge batteries, or be charged by them."),
		tiles = { picture .. "_top.png", picture .. "_top.png", side, side, side, picture .. "_front.png" },
		groups = def.groups,
		sounds = def.sounds,
		hardness = def.hardness,
		drop = def.drop,
		capacity = values.capacity,
		max_input = values.packet,
		accepts = function(node, face) return not vector.equals(machine.front(node), face) end,

		slots = { charge = machine.charge_slot(values.tier), discharge = machine.discharge_slot(values.tier) },
		slot_order = { "charge", "discharge" },
		window = function(pos)
			return machine.slot(pos, "charge", 3.5, 1, S("Battery to charge"))
				.. machine.slot(pos, "discharge", 3.5, 3, S("Battery to empty"))
				.. machine.energy_gauge(5.75, 1, energy.get(pos), values.capacity)
		end,

		tick = function(pos, node, meta, ticks)
			local eu, most = meta:get_int("eu"), values.packet * ticks
			local taken = machine.discharge_item(meta, "discharge", values.capacity - eu, most, ticks, values.tier)
			eu = eu + taken
			local given = machine.charge_item(meta, "charge", eu, most, ticks, values.tier)
			eu = eu - given
			eu = eu - energy.send(pos, values.packet, math.min(ticks, math.floor(eu / values.packet)),
				{ machine.front(node) })
			if core.get_node(pos).name ~= node.name then return false end
			meta:set_int("eu", eu)
			return eu >= values.packet or taken > 0 or given > 0
		end,
	})
end

register("batbox", {
	description = S("BatBox"),
	longdesc = S("A wooden box of batteries, for a small workshop."),
	groups = { handy = 1, axey = 1, deco_block = 1 }, sounds = sounds.wood(), hardness = 2,
})
register("cesu", {
	description = S("CESU"),
	longdesc = S("Holds half of what an MFE does, without a single crystal. The cheap way into 128 EU."),
	groups = { pickaxey = 1, deco_block = 1 }, sounds = sounds.metal(), hardness = 3.5,
})
register("mfe", {
	description = S("MFE"),
	longdesc = S("Stores energy in crystals. Most machines need an LV Transformer behind it."),
	groups = { pickaxey = 1, deco_block = 1 }, sounds = sounds.metal(), hardness = 3.5, drop = CI .. "machine_block",
})
register("mfsu", {
	description = S("MFSU"),
	longdesc = S("Holds the energy of a whole factory."),
	groups = { pickaxey = 1, deco_block = 1 }, sounds = sounds.metal(), hardness = 5,
	drop = CI .. "advanced_machine_block",
})

local planks, bronze, circuit = compat.groups.planks, CI .. "bronze_ingot", CI .. "electronic_circuit"
local battery, copper, gold = CI .. "re_battery", CI .. "insulated_copper_cable", CI .. "insulated_gold_cable"
local crystal, lapotron = CI .. "energy_crystal", CI .. "lapotron_crystal"
for id, recipe in pairs({
	batbox = { { planks, copper, planks }, { battery, battery, battery }, { planks, planks, planks } },
	cesu = { { bronze, gold, bronze }, { battery, battery, battery }, { bronze, circuit, bronze } },
	mfe = { { gold, crystal, gold }, { crystal, CI .. "machine_block", crystal }, { gold, crystal, gold } },
	mfsu = { { lapotron, CI .. "advanced_circuit", lapotron }, { lapotron, CI .. "mfe", lapotron },
		{ lapotron, CI .. "advanced_machine_block", lapotron } },
}) do
	core.register_craft({ output = CI .. id, recipe = recipe })
end
