local S = core.get_translator("classic_storage")
local compat, window = classic_lib.compat, classic_lib.window
local names = compat.names
local MOD = "classic_storage:"

local bronze = core.get_modpath("classic_industry") and "classic_industry:bronze_ingot" or names.copper_ingot
local iron, gold, obsidian = names.iron_ingot, names.gold_ingot, names.obsidian
local diamond, glass = names.diamond, names.glass

-- From the lowest to the highest. `corner` and `edge` go around the chest of the
-- level before, or around a plank for the kit.
local levels = {
	{ id = "bronze", chest = S("Bronze Chest"), kit = S("Bronze Upgrade Kit"), columns = 9, rows = 5,
		corner = bronze, edge = bronze, hardness = 3, blast = 6 },
	{ id = "iron", chest = S("Iron Chest"), kit = S("Iron Upgrade Kit"), columns = 9, rows = 6,
		corner = iron, edge = iron, hardness = 3, blast = 6 },
	{ id = "gold", chest = S("Gold Chest"), kit = S("Gold Upgrade Kit"), columns = 9, rows = 9,
		corner = gold, edge = gold, hardness = 3, blast = 6 },
	{ id = "diamond", chest = S("Diamond Chest"), kit = S("Diamond Upgrade Kit"), columns = 12, rows = 9,
		corner = glass, edge = diamond, hardness = 3, blast = 6 },
	-- As safe from explosions as obsidian, but quicker to take down.
	{ id = "obsidian", chest = S("Obsidian Chest"), kit = S("Obsidian Upgrade Kit"), columns = 12, rows = 9,
		corner = obsidian, edge = obsidian, hardness = 10, blast = 1200 },
}
classic_storage.levels = levels

local function open(level)
	return function(pos, _, player, stack)
		if not player or not player:is_player() or compat.chest_is_blocked(pos) then return stack end
		local title = core.get_meta(pos):get_string("name")
		compat.open_chest(pos, player)
		window.show(player, MOD .. "chest", window.chest(
			title ~= "" and title or level.chest, window.nodemeta(pos), level.columns, level.rows))
		return stack
	end
end

for i, level in ipairs(levels) do
	local before = levels[i - 1]
	local slots = level.columns * level.rows
	local placed = {
		on_construct = function(pos)
			core.get_meta(pos):get_inventory():set_size("main", slots)
			compat.ensure_chest_lid(pos)
		end,
		on_rightclick = open(level),
		after_dig_node = compat.drop_contents({ "main" }),
	}
	for field, value in pairs(window.protected_slots()) do placed[field] = value end

	compat.register_chest(MOD .. level.id .. "_chest", {
		description = level.chest,
		tooltip = S("@1 slots", slots),
		longdesc = S("A chest with @1 slots in a single block. It never joins the chest beside it.", slots),
		texture = "classic_storage_" .. level.id .. "_chest.png",
		sounds = compat.sounds.metal(),
		groups = { pickaxey = 1 },
		hardness = level.hardness,
		blast = level.blast,
		on_place = function(pos, _, stack)
			core.get_meta(pos):set_string("name", stack:get_meta():get_string("name"))
		end,
		placed = placed,
	})

	-------------------------------------------------------------- upgrade kit

	local from = before and MOD .. before.id .. "_chest_placed" or names.chest_placed
	local from_name = before and before.chest or core.registered_items[names.chest].description
	core.register_craftitem(MOD .. level.id .. "_upgrade_kit", {
		description = level.kit,
		_tt_help = S("Use on: @1", from_name),
		_doc_items_longdesc = S("Turns a placed chest into the next better one, with everything still inside."),
		_doc_items_usagehelp = S("Use it on a chest of the level before. Double chests must be taken apart first."),
		inventory_image = "classic_storage_" .. level.id .. "_upgrade_kit.png",
		groups = { craftitem = 1 },
		on_place = function(stack, player, pointed)
			if not player or pointed.type ~= "node" then return stack end
			local pos = pointed.under
			local node = core.get_node(pos)
			if node.name ~= from then return compat.call_on_rightclick(stack, player, pointed) or stack end
			if not window.may_change(pos, player) then return stack end
			-- Keeps metadata and inventory, so nothing is moved around.
			core.swap_node(pos, { name = MOD .. level.id .. "_chest_placed", param2 = node.param2 })
			core.get_meta(pos):get_inventory():set_size("main", slots)
			compat.ensure_chest_lid(pos)
			compat.container_changed(pos)
			if not core.is_creative_enabled(player:get_player_name()) then stack:take_item() end
			return stack
		end,
	})

	------------------------------------------------------------------ crafting

	local c, e = level.corner, level.edge
	local function around(middle)
		return { { c, e, c }, { e, middle, e }, { c, e, c } }
	end
	core.register_craft({ output = MOD .. level.id .. "_chest",
		recipe = around(before and MOD .. before.id .. "_chest" or names.chest) })
	core.register_craft({ output = MOD .. level.id .. "_upgrade_kit", recipe = around(compat.groups.planks) })
end
