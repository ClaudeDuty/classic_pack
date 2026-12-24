local S = core.get_translator("classic_industry")
local names = classic_lib.compat.names
local CI = "classic_industry:"

local function item(id, description, help, smelts_to)
	core.register_craftitem(CI .. id, {
		description = description,
		_doc_items_longdesc = help,
		inventory_image = "classic_industry_" .. id .. ".png",
		groups = { craftitem = 1 },
		_mcl_cooking_output = smelts_to,
	})
end

--------------------------------------------------------------------- metals

item("tin_ingot", S("Tin Ingot"), S("A soft metal for cables, batteries and bronze."))
item("bronze_ingot", S("Bronze Ingot"), S("Copper and tin. As good as iron for tools and armor, and it lasts longer."))
item("refined_iron_ingot", S("Refined Iron Ingot"), S("Iron smelted a second time. Machines are made of it."))
item("mixed_metal_ingot", S("Mixed Metal Ingot"), S("Three layers of metal, to be pressed into an alloy."))

core.register_craft({ type = "cooking", output = CI .. "refined_iron_ingot", recipe = names.iron_ingot, cooktime = 10 })

local iron, bronze, tin = CI .. "refined_iron_ingot", CI .. "bronze_ingot", CI .. "tin_ingot"
core.register_craft({
	output = CI .. "mixed_metal_ingot 2",
	recipe = { { iron, iron, iron }, { bronze, bronze, bronze }, { tin, tin, tin } },
})

item("refined_uranium", S("Refined Uranium"), S("Uranium pressed until only the best is left. "
	.. "With an Empty Cell it makes a Uranium Cell."))

---------------------------------------------------------------------- dusts

item("iron_dust", S("Iron Dust"), S("Ground iron. Smelt it into an ingot."), names.iron_ingot)
item("gold_dust", S("Gold Dust"), S("Ground gold. Smelt it into an ingot."), names.gold_ingot)
item("copper_dust", S("Copper Dust"), S("Ground copper. Smelt it, or mix it with tin."), names.copper_ingot)
item("tin_dust", S("Tin Dust"), S("Ground tin. Smelt it, or mix it with copper."), tin)
item("bronze_dust", S("Bronze Dust"), S("Three parts of copper and one of tin. Smelt it into an ingot."), bronze)
item("coal_dust", S("Coal Dust"), S("Ground coal, the start of everything made of carbon."))
item("diamond_dust", S("Diamond Dust"), S("Ground diamond. It cannot be put together again."))
item("energium_dust", S("Energium Dust"), S("Diamond and redstone. Compress nine into an Energy Crystal."))

local copper_dust = CI .. "copper_dust"
core.register_craft({
	type = "shapeless", output = CI .. "bronze_dust 4",
	recipe = { copper_dust, copper_dust, copper_dust, CI .. "tin_dust" },
})

local diamond_dust, redstone = CI .. "diamond_dust", names.redstone
core.register_craft({
	output = CI .. "energium_dust 9",
	recipe = {
		{ redstone, diamond_dust, redstone },
		{ diamond_dust, redstone, diamond_dust },
		{ redstone, diamond_dust, redstone },
	},
})

---------------------------------------------------------------------- parts

item("sticky_resin", S("Sticky Resin"), S("Drips from Rubber Trees. Smelt it into Rubber."), CI .. "rubber")
item("rubber", S("Rubber"), S("Keeps electricity inside the cable."))
item("electronic_circuit", S("Electronic Circuit"), S("The brain of every simple machine."))
item("advanced_circuit", S("Advanced Circuit"), S("The brain of the better machines."))

item("advanced_alloy", S("Advanced Alloy"), S("Three metals pressed into one plate, stronger than any of them."))
item("carbon_fibre", S("Carbon Fibre"), S("Threads of pure carbon."))
item("carbon_mesh", S("Carbon Mesh"), S("Woven carbon, ready to be pressed."))
item("carbon_plate", S("Carbon Plate"), S("As light as wood and harder than steel."))
local coal_dust, fibre = CI .. "coal_dust", CI .. "carbon_fibre"
core.register_craft({ output = fibre, recipe = { { coal_dust, coal_dust }, { coal_dust, coal_dust } } })
core.register_craft({ output = CI .. "carbon_mesh", recipe = { { fibre, fibre } } })

local cable, red = CI .. "insulated_copper_cable", names.redstone
core.register_craft({
	output = CI .. "electronic_circuit",
	recipe = { { cable, cable, cable }, { red, iron, red }, { cable, cable, cable } },
})
local glow, lapis = names.glowstone_dust, names.lapis
core.register_craft({
	output = CI .. "advanced_circuit",
	recipe = { { red, glow, red }, { lapis, CI .. "electronic_circuit", lapis }, { red, glow, red } },
})

core.register_node(CI .. "machine_block", {
	description = S("Machine Block"),
	_doc_items_longdesc = S("An empty casing of refined iron. All machines start with one."),
	tiles = { "classic_industry_machine_top.png", "classic_industry_machine_bottom.png",
		"classic_industry_machine_side.png" },
	is_ground_content = false,
	groups = { pickaxey = 1, building_block = 1 },
	sounds = classic_lib.compat.sounds.metal(),
	_mcl_hardness = 3.5,
	_mcl_blast_resistance = 6,
})
core.register_node(CI .. "advanced_machine_block", {
	description = S("Advanced Machine Block"),
	_doc_items_longdesc = S("A casing of alloy and carbon, for machines that handle a lot of energy."),
	tiles = { "classic_industry_advanced_machine_top.png", "classic_industry_advanced_machine_top.png",
		"classic_industry_advanced_machine_side.png" },
	is_ground_content = false,
	groups = { pickaxey = 1, building_block = 1 },
	sounds = classic_lib.compat.sounds.metal(),
	_mcl_hardness = 5,
	_mcl_blast_resistance = 12,
})
local plate, alloy = CI .. "carbon_plate", CI .. "advanced_alloy"
core.register_craft({
	output = CI .. "advanced_machine_block",
	recipe = { { iron, plate, iron }, { alloy, CI .. "machine_block", alloy }, { iron, plate, iron } },
})
core.register_craft({
	output = CI .. "machine_block",
	recipe = { { iron, iron, iron }, { iron, "", iron }, { iron, iron, iron } },
})
