-- Runs inside Mineclonia's Lua map generator, not in the main environment.
-- See MAPGEN/mcl_levelgen/API.txt. Ores come from compat.register_ore and
-- trees from compat.register_tree.
local levelgen = mcl_levelgen

-- Every overworld biome has this feature; ours go right before it.
local ANCHOR = "mcl_levelgen:ore_lapis"

local function stage_of(feature)
	for _, biome in pairs(levelgen.registered_biomes) do
		for stage, features in pairs(biome.features) do
			if table.indexof(features, feature) ~= -1 then return stage end
		end
	end
end

local function constant(n)
	return function() return n end
end

local stage = stage_of(ANCHOR)
local biomes = levelgen.build_biome_list({ "#is_overworld" })

for _, ore in ipairs(core.ipc_get("classic_lib:ores") or {}) do
	levelgen.register_configured_feature(ore.name, {
		feature = "mcl_levelgen:ore",
		discard_chance_on_air_exposure = 0.0,
		size = ore.size,
		substitutions = levelgen.construct_ore_substitution_list({
			{ target = "group:stone_ore_target", replacement = ore.stone },
			{ target = "group:deepslate_ore_target", replacement = ore.deepslate },
		}),
	})
	levelgen.register_placed_feature(ore.name, {
		configured_feature = ore.name,
		placement_modifiers = {
			levelgen.build_count(constant(ore.count)),
			levelgen.build_in_square(),
			levelgen.build_height_range(levelgen.uniform_height(ore.y_min, ore.y_max)),
			levelgen.build_in_biome(),
		},
	})
	levelgen.generate_feature(ore.name, ANCHOR, biomes, stage)
end

----------------------------------------------------------------------- trees

local FORESTS = { "Forest", "FlowerForest", "BirchForest", "OldGrowthBirchForest", "DarkForest", "Swamp" }
local CENTERED = { place_center_x = true, place_center_z = true }

-- The game's trees go in as one feature per kind of forest. Ours come right
-- before it, while there is still room between the trunks.
local function first_tree_feature(biome)
	for at_stage, features in pairs(levelgen.registered_biomes[biome].features) do
		for _, feature in ipairs(features) do
			if feature:find("^mcl_trees:") then return feature, at_stage end
		end
	end
end

local function room_for_tree(x, y, z, height)
	for i = 0, height - 1 do
		if levelgen.get_block(x, y + i, z) ~= core.CONTENT_AIR then return false end
	end
	return true
end

levelgen.register_feature("classic_lib:tree", {
	place = function(_, x, y, z, cfg, rng)
		if y < levelgen.placement_run_minp.y or y > levelgen.placement_run_maxp.y
				or not room_for_tree(x, y, z, cfg.height) then
			return false
		end
		local schematic = cfg.schematics[1 + rng:next_within(#cfg.schematics)]
		levelgen.place_schematic(x, y, z, schematic, "random", false, CENTERED, rng)
		return true
	end,
})

for _, tree in ipairs(core.ipc_get("classic_lib:trees") or {}) do
	levelgen.register_configured_feature(tree.name, {
		feature = "classic_lib:tree", schematics = tree.schematics, height = tree.height,
	})
	local sapling = core.get_content_id(tree.sapling)
	for _, biome in ipairs(FORESTS) do
		local anchor, tree_stage = first_tree_feature(biome)
		if anchor then
			local id = tree.name .. "_" .. biome:lower()
			levelgen.register_placed_feature(id, {
				configured_feature = tree.name,
				placement_modifiers = {
					levelgen.build_rarity_filter(tree.one_in),
					levelgen.build_in_square(),
					levelgen.build_surface_water_depth_filter(0),
					levelgen.build_heightmap("motion_blocking"),
					levelgen.build_in_biome(),
					function(x, y, z)
						return levelgen.is_position_hospitable(sapling, x, y, z) and { x, y, z } or nil
					end,
				},
			})
			levelgen.generate_feature(id, anchor, { biome }, tree_stage)
		end
	end
end
