-- Macerator, Extractor, Compressor, Electric Furnace and Recycler: one input,
-- one output, a battery and two upgrades.
local S = core.get_translator("classic_industry")
local work = dofile(core.get_modpath("classic_industry") .. "/logic/work.lua")
local compat, machine = classic_lib.compat, classic_industry.machine
local balance, upgrades = classic_industry.balance, classic_industry.upgrades
local names = compat.names
local CI = "classic_industry:"
local UPGRADE_SLOTS = { "upgrade_1", "upgrade_2" }

local function stats_at(meta, values)
	local inv, counts = meta:get_inventory(), {}
	for _, list in ipairs(UPGRADE_SLOTS) do
		local stack = inv:get_stack(list, 1)
		local upgrade = upgrades[stack:get_name()]
		if upgrade then counts[upgrade] = (counts[upgrade] or 0) + stack:get_count() end
	end
	return work.stats(values, counts, balance.upgrades)
end

--[[ def: description, longdesc, tooltip, icon tiles come from the id
  process(stack)   what one operation makes out of this input: the result, and
                   the stack that stays behind; nil if it cannot be used
  accepts(stack)   optional; may it go in, even if there is not enough of it yet?
  finish(result)   optional; the result that really comes out ]]
local function register(id, def)
	local values = balance.machines[id]
	local name = CI .. id
	local side = "classic_industry_machine_side.png"
	local function tiles(front)
		return { "classic_industry_machine_top.png", "classic_industry_machine_bottom.png", side, side, side,
			"classic_industry_" .. id .. "_" .. front .. ".png" }
	end
	local upgrade_slot = {
		accepts = function(stack) return upgrades[stack:get_name()] ~= nil end,
		limit = function(stack) return balance.upgrades[upgrades[stack:get_name()]].stack end,
	}

	machine.register(name, {
		description = def.description,
		tooltip = S("Uses @1 EU per tick", values.power),
		longdesc = def.longdesc,
		tiles = tiles("front"),
		active_tiles = tiles("front_active"),
		active_light = def.light,
		groups = { pickaxey = 1, deco_block = 1 },
		sounds = compat.sounds.metal(),
		hardness = 3.5,
		drop = CI .. "machine_block",
		capacity = values.capacity,
		capacity_at = function(pos) return stats_at(core.get_meta(pos), values).capacity end,
		max_input = values.max_input,
		max_input_at = function(pos) return stats_at(core.get_meta(pos), values).max_input end,
		private = { "done", "total" },

		slots = {
			input = { accepts = def.accepts or function(stack) return def.process(stack) ~= nil end, from = "top" },
			output = { accepts = function() return false end, done = function() return true end },
			battery = machine.discharge_slot(values.tier),
			upgrade_1 = upgrade_slot, upgrade_2 = upgrade_slot,
		},
		slot_order = { "input", "output", "battery", "upgrade_1", "upgrade_2" },

		window = function(pos)
			local meta = core.get_meta(pos)
			local eu, capacity = meta:get_int("eu"), stats_at(meta, values).capacity
			return machine.small_energy_gauge(0.375, 0.75, eu, capacity)
				.. machine.slot(pos, "input", 2.875, 0.75, S("Input"), false)
				.. machine.slot(pos, "battery", 2.875, 3.25, S("Battery to empty"), "energy")
				.. machine.arrow(4.3, 2, meta:get_int("done") / math.max(1, meta:get_int("total")))
				.. machine.slot(pos, "output", 6.5, 2, S("Output"), false)
				.. machine.slot(pos, "upgrade_1", 10.375, 0.75, S("Upgrade"), "upgrade")
				.. machine.slot(pos, "upgrade_2", 10.375, 2, S("Upgrade"), "upgrade")
		end,

		tick = function(pos, node, meta, ticks)
			local inv, stats = meta:get_inventory(), stats_at(meta, values)
			local state = { eu = meta:get_int("eu") }
			state.done = work.rescale(meta:get_int("done"), meta:get_int("total"), stats.ticks)
			local from_battery = machine.discharge_item(meta, "battery", math.max(0, stats.capacity - state.eu),
				math.huge, ticks, values.tier)
			state.eu = state.eu + from_battery

			local result, rest
			local worked = work.run(state, ticks, stats, function()
				local stack = inv:get_stack("input", 1)
				result, rest = nil, nil
				if not stack:is_empty() then result, rest = def.process(stack) end
				if not result then return nil end
				return inv:room_for_item("output", result) and "ready" or "blocked"
			end, function()
				inv:set_stack("input", 1, rest)
				if def.finish then result = def.finish(result) end
				if result then inv:add_item("output", result) end
				compat.container_changed(pos)
			end)

			meta:set_int("eu", state.eu)
			meta:set_int("done", state.done)
			meta:set_int("total", stats.ticks)
			machine.set_active(pos, node, worked > 0)
			return worked > 0 or from_battery > 0
		end,
	})
end

-- A machine with a fixed list of recipes: input, with an amount if it takes more
-- than one -> output.
local function with_recipes(id, def, recipes)
	local icon = "classic_industry_" .. id .. "_front.png"
	compat.register_recipe_type(CI .. id, def.description, icon)
	local by_name = {}
	for input, output in pairs(recipes) do
		input = ItemStack(input)
		by_name[input:get_name()] = { count = input:get_count(), output = output }
	end
	def.accepts = function(stack) return by_name[stack:get_name()] ~= nil end
	def.process = function(stack)
		local recipe = by_name[stack:get_name()]
		if not recipe or stack:get_count() < recipe.count then return nil end
		local rest = ItemStack(stack)
		rest:take_item(recipe.count)
		return ItemStack(recipe.output), rest
	end
	register(id, def)
	for input, output in pairs(recipes) do compat.show_recipe(CI .. id, input, output) end
end

with_recipes("macerator", {
	description = S("Macerator"),
	longdesc = S("Grinds ore into two dusts, so that ore gives two ingots. Ingots, coal and diamonds give one dust."),
}, (function()
	local recipes = {
		[names.coal] = CI .. "coal_dust", [names.diamond] = CI .. "diamond_dust",
		[CI .. "refined_iron_ingot"] = CI .. "iron_dust",
	}
	for metal, sources in pairs({
		iron = { names.raw_iron, names.iron_ore, names.deepslate_iron_ore },
		gold = { names.raw_gold, names.gold_ore, names.deepslate_gold_ore },
		copper = { names.raw_copper, names.copper_ore, names.deepslate_copper_ore },
		tin = { CI .. "raw_tin", CI .. "tin_ore", CI .. "deepslate_tin_ore" },
	}) do
		for _, source in ipairs(sources) do recipes[source] = CI .. metal .. "_dust 2" end
	end
	for metal, ingot in pairs({
		iron = names.iron_ingot, gold = names.gold_ingot, copper = names.copper_ingot,
		tin = CI .. "tin_ingot", bronze = CI .. "bronze_ingot",
	}) do
		recipes[ingot] = CI .. metal .. "_dust"
	end
	return recipes
end)())

with_recipes("extractor", {
	description = S("Extractor"),
	longdesc = S("Gets three times as much Rubber out of Sticky Resin as a furnace, and turns water into coolant."),
}, {
	[CI .. "sticky_resin"] = CI .. "rubber 3",
	[CI .. "water_cell"] = CI .. "coolant_cell",
})

with_recipes("compressor", {
	description = S("Compressor"),
	longdesc = S("Presses layers of metal into an alloy, carbon into plates, uranium into fuel and nine "
		.. "Energium Dust into a crystal."),
}, {
	[CI .. "mixed_metal_ingot"] = CI .. "advanced_alloy",
	[CI .. "carbon_mesh"] = CI .. "carbon_plate",
	[CI .. "raw_uranium"] = CI .. "refined_uranium",
	[CI .. "uranium_ore"] = CI .. "refined_uranium",
	[CI .. "deepslate_uranium_ore"] = CI .. "refined_uranium",
	[CI .. "energium_dust 9"] = classic_industry.item_power.empty_stack(CI .. "energy_crystal"),
})

register("electric_furnace", {
	description = S("Electric Furnace"),
	longdesc = S("Smelts and cooks everything a furnace can, faster and without fuel."),
	light = 8,
	process = function(stack)
		local result, rest = core.get_craft_result({ method = "cooking", width = 1, items = { stack } })
		if result.time == 0 or result.item:is_empty() then return nil end
		return result.item, rest.items[1]
	end,
})

register("recycler", {
	description = S("Recycler"),
	longdesc = S("Destroys anything. One thing in @1 leaves a piece of Scrap.", balance.scrap_one_in),
	process = function(stack)
		local rest = ItemStack(stack)
		rest:take_item()
		return ItemStack(CI .. "scrap"), rest
	end,
	finish = function(result) return math.random(balance.scrap_one_in) == 1 and result or nil end,
})

------------------------------------------------------------------- crafting

local block, circuit, iron = CI .. "machine_block", CI .. "electronic_circuit", CI .. "refined_iron_ingot"
local flint, cobble, stone, red = names.flint, names.cobble, names.stone, names.redstone
local tap, glow, dirt = CI .. "treetap", names.glowstone_dust, names.dirt
for id, recipe in pairs({
	macerator = { { flint, flint, flint }, { cobble, block, cobble }, { "", circuit, "" } },
	extractor = { { tap, block, tap }, { tap, circuit, tap } },
	compressor = { { stone, "", stone }, { stone, block, stone }, { stone, circuit, stone } },
	electric_furnace = { { "", circuit, "" }, { red, names.furnace, red }, { "", block, "" } },
	recycler = { { "", glow, "" }, { dirt, CI .. "compressor", dirt }, { iron, dirt, iron } },
}) do
	core.register_craft({ output = CI .. id, recipe = recipe })
end
