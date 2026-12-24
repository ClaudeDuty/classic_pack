local S = core.get_translator("classic_industry")
local names, sounds = classic_lib.compat.names, classic_lib.compat.sounds
local balance = classic_industry.balance
local CI = "classic_industry:"

-- half: half of the cable's thickness, in blocks
local function cable(id, description, half, sound)
	local values = balance.cables[id]
	classic_industry.energy.register_cable(CI .. id, values)
	core.register_node(CI .. id, {
		description = description,
		_tt_help = S("Carries packets of up to @1 EU", classic_lib.thousands(values.max)) .. "\n"
			.. S("Loses @1 EU per block", values.loss / 1000) .. "\n"
			.. (values.insulation >= values.max and S("Safe to touch") or S("Do not touch it while in use")),
		_doc_items_longdesc = S("Carries energy between machines. It melts if a packet is stronger than it can take. "
			.. "Bare cables hurt whoever comes too close."),
		drawtype = "nodebox",
		node_box = {
			type = "connected",
			fixed = { -half, -half, -half, half, half, half },
			connect_top = { -half, half, -half, half, 0.5, half },
			connect_bottom = { -half, -0.5, -half, half, -half, half },
			connect_front = { -half, -half, -0.5, half, half, -half },
			connect_back = { -half, -half, half, half, half, 0.5 },
			connect_left = { -0.5, -half, -half, -half, half, half },
			connect_right = { half, -half, -half, 0.5, half, half },
		},
		connects_to = { "group:classic_cable", "group:classic_eu" },
		tiles = { "classic_industry_" .. id .. ".png" },
		inventory_image = "classic_industry_" .. id .. "_item.png",
		wield_image = "classic_industry_" .. id .. "_item.png",
		paramtype = "light",
		sunlight_propagates = true,
		is_ground_content = false,
		groups = {
			handy = 1, pickaxey = 1, deco_block = 1, classic_cable = 1,
			classic_bare_cable = values.insulation < values.max and 1 or nil,
		},
		sounds = sound(),
		_mcl_hardness = 0.3,
		_mcl_blast_resistance = 0.5,
	})
end

cable("tin_cable", S("Tin Cable"), 1 / 8, sounds.metal)
cable("copper_cable", S("Copper Cable"), 1 / 8, sounds.metal)
cable("insulated_copper_cable", S("Insulated Copper Cable"), 3 / 16, sounds.wood)
cable("gold_cable", S("Gold Cable"), 1 / 8, sounds.metal)
cable("insulated_gold_cable", S("Insulated Gold Cable"), 3 / 16, sounds.wood)
cable("glass_fibre_cable", S("Glass Fibre Cable"), 1 / 8, sounds.glass)
cable("hv_cable", S("HV Cable"), 3 / 16, sounds.metal)
cable("insulated_hv_cable", S("Insulated HV Cable"), 1 / 4, sounds.wood)

for id, metal in pairs({
	tin_cable = CI .. "tin_ingot", copper_cable = names.copper_ingot, gold_cable = names.gold_ingot,
	hv_cable = CI .. "refined_iron_ingot",
}) do
	core.register_craft({ output = CI .. id .. " 6", recipe = { { metal, metal, metal } } })
end
-- More voltage needs more rubber.
for id, layers in pairs({ copper_cable = 1, gold_cable = 2, hv_cable = 3 }) do
	local recipe = { CI .. id }
	for _ = 1, layers do recipe[#recipe + 1] = CI .. "rubber" end
	core.register_craft({ type = "shapeless", output = CI .. "insulated_" .. id, recipe = recipe })
end
local glass, red = names.glass, names.redstone
core.register_craft({
	output = CI .. "glass_fibre_cable 6",
	recipe = { { glass, glass, glass }, { red, names.diamond, red }, { glass, glass, glass } },
})
